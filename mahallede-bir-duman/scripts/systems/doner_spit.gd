extends Control
class_name DonerSpit
## Realistic rotating vertical doner spit: ONLY the side facing the right-side burner cooks;
## all other angles keep their exact cook level as they rotate around the axis.

signal slice_dropped_in_tray(meat_type: String, cook_state: String, thickness: String)
signal tray_clicked(meat_type: String)
signal spit_emptied()

enum HeatLevel {
	OFF,
	LOW,
	MEDIUM,
	HIGH,
}

# Higher segment count creates a smooth, continuous cylindrical wrap around the spit.
const FACE_COUNT: int = 16
const SLICE_MIN_DRAG: float = 42.0
# Balanced heat rates: LOW is genuinely gentle, MEDIUM is steady, HIGH requires attention.
const HEAT_RATES: Array[float] = [0.0, 0.045, 0.09, 0.165]
const ROTATION_SPEED: float = 0.78
# Right-side burner direction in local spit angle (0 = front, +PI/2 = right burner side).
const BURNER_ANGLE: float = PI * 0.5

var meat_type: String = "chicken" # "chicken" or "beef"
var heat_level: HeatLevel = HeatLevel.MEDIUM
var knife_equipped: bool = true
var rotation_angle: float = 0.0
var meat_remaining: float = 100.0
var face_cook: Array[float] = []
var face_burn_reported: Array[bool] = []
var tray_count_preview: int = 0

var _is_dragging: bool = false
var _drag_start_y: float = 0.0
var _drag_start_time: float = 0.0
var _pointer_pos: Vector2 = Vector2(-999, -999)
var _pointer_inside: bool = false
var _slice_flash_timer: float = 0.0
var _steam_puffs: Array[Dictionary] = []
var _flying_slices: Array[Dictionary] = []
var _spawn_steam_timer: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(230, 310)
	reset_spit()


func set_meat_type(p_type: String) -> void:
	meat_type = p_type
	queue_redraw()


func set_knife_equipped(equipped: bool) -> void:
	knife_equipped = equipped
	if not equipped:
		_is_dragging = false
	queue_redraw()


func set_tray_count_preview(count: int) -> void:
	tray_count_preview = maxi(0, count)
	queue_redraw()


func reset_spit() -> void:
	meat_remaining = 100.0
	rotation_angle = 0.0
	face_cook.clear()
	face_burn_reported.clear()
	_steam_puffs.clear()
	_flying_slices.clear()
	for i in range(FACE_COUNT):
		# Start uniformly raw with subtle organic variation across marinated layers.
		face_cook.append(0.14 + float(i % 3) * 0.03)
		face_burn_reported.append(false)
	queue_redraw()


func set_heat_level(level: int) -> void:
	heat_level = level as HeatLevel
	EventBus.heat_level_changed.emit(meat_type + "_doner", int(level))
	queue_redraw()


func _face_world_angle(face_idx: int) -> float:
	var local_angle: float = (float(face_idx) + 0.5) / float(FACE_COUNT) * TAU
	return fposmod(local_angle + rotation_angle, TAU)


func get_front_face_index() -> int:
	# Closest face to angle 0 (straight toward the player).
	var best_idx: int = 0
	var best_cos: float = -2.0
	for i in range(FACE_COUNT):
		var c: float = cos(_face_world_angle(i))
		if c > best_cos:
			best_cos = c
			best_idx = i
	return best_idx


func get_cook_state(cook_val: float) -> String:
	if cook_val < 0.34:
		return "raw"
	elif cook_val < 0.62:
		return "juicy"
	elif cook_val <= 1.12:
		return "crispy"
	return "burned"


func get_cook_label_tr(state: String) -> String:
	match state:
		"raw":
			return "Çiğ"
		"juicy":
			return "Sulu"
		"crispy":
			return "Çıtır"
		"burned":
			return "Yanık"
	return "Çiğ"


func get_front_cook_state() -> String:
	return get_cook_state(face_cook[get_front_face_index()])


func _get_tray_rect() -> Rect2:
	var cx: float = size.x * 0.56
	var bot_y: float = size.y - 56.0
	return Rect2(cx - 68, bot_y + 4, 136, 24)


func _process(delta: float) -> void:
	if _slice_flash_timer > 0.0:
		_slice_flash_timer = maxf(0.0, _slice_flash_timer - delta)

	for i in range(_steam_puffs.size() - 1, -1, -1):
		var p: Dictionary = _steam_puffs[i]
		p["pos"] = (p["pos"] as Vector2) + Vector2(float(p["vx"]), float(p["vy"])) * delta
		p["life"] = float(p["life"]) - delta
		p["radius"] = float(p["radius"]) + 10.0 * delta
		if float(p["life"]) <= 0.0:
			_steam_puffs.remove_at(i)

	for i in range(_flying_slices.size() - 1, -1, -1):
		var fs: Dictionary = _flying_slices[i]
		var vel: Vector2 = fs["vel"]
		vel.y += 520.0 * delta
		fs["vel"] = vel
		fs["pos"] = (fs["pos"] as Vector2) + vel * delta
		fs["life"] = float(fs["life"]) - delta
		if float(fs["life"]) <= 0.0:
			_flying_slices.remove_at(i)

	if meat_remaining <= 0.0:
		queue_redraw()
		return

	rotation_angle = fposmod(rotation_angle + ROTATION_SPEED * delta, TAU)

	var base_rate: float = HEAT_RATES[int(heat_level)]
	if meat_type == "beef":
		base_rate *= 0.82

	var right_burned: bool = false
	if base_rate > 0.0:
		for i in range(FACE_COUNT):
			var world_ang: float = _face_world_angle(i)
			# sin(world_ang) == +1.0 faces the RIGHT burner directly; <= 0 faces away and does NOT cook at all!
			var facing_burner: float = sin(world_ang)
			if facing_burner > 0.35:
				var intensity: float = pow((facing_burner - 0.35) / 0.65, 1.4)
				face_cook[i] = minf(1.35, face_cook[i] + base_rate * intensity * delta)
				if face_cook[i] > 1.12:
					right_burned = true
					if not face_burn_reported[i]:
						face_burn_reported[i] = true
						EventBus.meat_burned.emit(meat_type + "_doner")

		var spawn_interval: float = 0.14 if right_burned else (0.28 if heat_level == HeatLevel.HIGH else 0.48)
		_spawn_steam_timer += delta
		if _spawn_steam_timer >= spawn_interval:
			_spawn_steam_timer = 0.0
			# Steam rises primarily from the heated right side facing the burner!
			_steam_puffs.append({
				"pos": Vector2(size.x * 0.5 + randf_range(12.0, 44.0), randf_range(48.0, size.y * 0.62)),
				"vx": randf_range(-6.0, 12.0),
				"vy": randf_range(-56.0, -32.0),
				"radius": randf_range(5.5, 10.5),
				"life": randf_range(0.65, 1.15),
				"max_life": 1.15,
				"smoke": right_burned,
			})

	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_pointer_inside = false
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer_pos = event.position
		_pointer_inside = true
		if event.pressed:
			if _get_tray_rect().has_point(event.position):
				tray_clicked.emit(meat_type)
				return
			if knife_equipped and meat_remaining > 0.0:
				_begin_drag(event.position)
		else:
			_end_drag(event.position)
	elif event is InputEventMouseMotion:
		_pointer_pos = event.position
		_pointer_inside = true
		queue_redraw()
	elif event is InputEventScreenTouch:
		_pointer_pos = event.position
		_pointer_inside = event.pressed
		if event.pressed:
			if _get_tray_rect().has_point(event.position):
				tray_clicked.emit(meat_type)
				return
			if knife_equipped and meat_remaining > 0.0:
				_begin_drag(event.position)
		else:
			_end_drag(event.position)
	elif event is InputEventScreenDrag:
		_pointer_pos = event.position
		_pointer_inside = true
		queue_redraw()


func _begin_drag(pos: Vector2) -> void:
	_is_dragging = true
	_drag_start_y = pos.y
	_drag_start_time = Time.get_ticks_msec() / 1000.0


func _end_drag(pos: Vector2) -> void:
	if not _is_dragging:
		return
	_is_dragging = false
	var dy: float = pos.y - _drag_start_y
	if dy >= SLICE_MIN_DRAG:
		var elapsed: float = maxf(0.05, (Time.get_ticks_msec() / 1000.0) - _drag_start_time)
		var speed: float = dy / elapsed
		_perform_slice(speed)
	queue_redraw()


func _perform_slice(speed: float) -> void:
	var idx: int = get_front_face_index()
	var cook_val: float = face_cook[idx]
	var state: String = get_cook_state(cook_val)

	var sharpness_bonus: float = 0.0 if GameState.knife_sharpness >= 50 else 120.0
	var thickness: String = "thin" if speed <= (720.0 - sharpness_bonus) else "thick"

	var used: float = 3.5 if thickness == "thin" else 5.5
	meat_remaining = maxf(0.0, meat_remaining - used)
	# Slicing exposes fresh rawer meat underneath on the sliced front strip and its immediate neighbors.
	face_cook[idx] = maxf(0.12, cook_val - 0.34)
	face_burn_reported[idx] = false
	var left_i: int = (idx - 1 + FACE_COUNT) % FACE_COUNT
	var right_i: int = (idx + 1) % FACE_COUNT
	face_cook[left_i] = maxf(0.12, face_cook[left_i] - 0.14)
	face_cook[right_i] = maxf(0.12, face_cook[right_i] - 0.14)
	_slice_flash_timer = 0.14

	var slice_col: Color = _color_for_cook(cook_val)
	for ri in range(2):
		_flying_slices.append({
			"pos": Vector2(size.x * 0.5 + randf_range(-14.0, 14.0), size.y * 0.45 + float(ri) * 14.0),
			"vel": Vector2(randf_range(-18.0, 22.0), randf_range(-40.0, -10.0)),
			"color": slice_col,
			"size": Vector2(28.0 if thickness == "thick" else 20.0, 11.0 if thickness == "thick" else 7.0),
			"life": 0.46,
		})

	EventBus.meat_sliced.emit(meat_type + "_doner", state, 1)
	slice_dropped_in_tray.emit(meat_type, state, thickness)
	if meat_remaining <= 0.0:
		spit_emptied.emit()


func _color_for_cook(cook_val: float) -> Color:
	if meat_type == "beef":
		if cook_val < 0.34:
			return Color(0.68, 0.32, 0.28).lerp(Color(0.56, 0.28, 0.20), cook_val / 0.34)
		elif cook_val < 0.62:
			return Color(0.56, 0.28, 0.20).lerp(Color(0.45, 0.23, 0.14), (cook_val - 0.34) / 0.28)
		elif cook_val <= 1.12:
			return Color(0.45, 0.23, 0.14).lerp(Color(0.30, 0.15, 0.09), (cook_val - 0.62) / 0.50)
		else:
			return Color(0.30, 0.15, 0.09).lerp(Color(0.14, 0.08, 0.06), clampf((cook_val - 1.12) / 0.23, 0.0, 1.0))

	if cook_val < 0.34:
		return Color(0.92, 0.74, 0.68).lerp(Color(0.88, 0.66, 0.42), cook_val / 0.34)
	elif cook_val < 0.62:
		return Color(0.88, 0.66, 0.42).lerp(Color(0.76, 0.46, 0.19), (cook_val - 0.34) / 0.28)
	elif cook_val <= 1.12:
		return Color(0.76, 0.46, 0.19).lerp(Color(0.54, 0.28, 0.11), (cook_val - 0.62) / 0.50)
	else:
		return Color(0.54, 0.28, 0.11).lerp(Color(0.18, 0.10, 0.06), clampf((cook_val - 1.12) / 0.23, 0.0, 1.0))


func _draw_cook_meter(top_y: float, bot_y: float) -> void:
	var bar_x: float = 30.0
	var bar_w: float = 14.0
	var bar_h: float = bot_y - top_y
	var steps: int = 24
	var step_h: float = bar_h / float(steps)

	# Background frame
	draw_rect(Rect2(bar_x - 2, top_y - 2, bar_w + 4, bar_h + 4), Color(0.12, 0.09, 0.07), true)
	for si in range(steps):
		# Top = burned (1.35), bottom = raw (0.0)
		var frac: float = 1.0 - (float(si) + 0.5) / float(steps)
		var cook_v: float = frac * 1.35
		draw_rect(Rect2(bar_x, top_y + float(si) * step_h, bar_w, step_h + 0.5), _color_for_cook(cook_v), true)

	# Emoji + short zone labels to the right of the meter
	var fnt: Font = ThemeDB.fallback_font
	var zones: Array[Dictionary] = [
		{"v": 1.24, "txt": "🤢 Yanık"},
		{"v": 0.87, "txt": "😋 Çıtır"},
		{"v": 0.48, "txt": "🙂 Sulu"},
		{"v": 0.17, "txt": "🤮 Çiğ"},
	]
	zones[0]["txt"] = "😡 Yanık"
	zones[3]["txt"] = "🤢 Çiğ"
	for z in zones:
		var zy: float = bot_y - (float(z["v"]) / 1.35) * bar_h + 4.0
		draw_string(fnt, Vector2(bar_x + bar_w + 5.0, zy), str(z["txt"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.95, 0.90, 0.82))

	# Live front-face pointer marker
	var cur_val: float = clampf(face_cook[get_front_face_index()], 0.0, 1.35)
	var marker_y: float = bot_y - (cur_val / 1.35) * bar_h
	var tri := PackedVector2Array([
		Vector2(bar_x - 2.0, marker_y),
		Vector2(bar_x - 9.0, marker_y - 5.0),
		Vector2(bar_x - 9.0, marker_y + 5.0),
	])
	draw_colored_polygon(tri, Color(1.0, 0.95, 0.72))


func _draw_knife(pos: Vector2) -> void:
	var blade := PackedVector2Array([
		pos + Vector2(-36, -4),
		pos + Vector2(6, -8),
		pos + Vector2(6, 4),
		pos + Vector2(-30, 3),
	])
	draw_colored_polygon(blade, Color(0.86, 0.89, 0.92))
	draw_polyline(blade, Color(0.25, 0.28, 0.32), 1.6)
	draw_rect(Rect2(pos + Vector2(6, -6), Vector2(22, 10)), Color(0.32, 0.18, 0.10), true)
	draw_rect(Rect2(pos + Vector2(6, -6), Vector2(22, 10)), Color(0.16, 0.09, 0.05), false, 1.4)


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var cx: float = w * 0.56
	var top_y: float = 44.0
	var bot_y: float = h - 56.0
	var meat_h: float = bot_y - top_y

	# Steel oven cabinet
	var cab_rect := Rect2(12, 12, w - 24, h - 24)
	draw_rect(Rect2(cab_rect.position + Vector2(0, 4), cab_rect.size), Color(0.12, 0.07, 0.04, 0.24), true)
	draw_rect(cab_rect, Color(0.31, 0.29, 0.27), true)
	draw_rect(Rect2(22, 22, w - 44, h - 44), Color(0.17, 0.14, 0.12), true)
	draw_rect(cab_rect, Color(0.16, 0.11, 0.08), false, 3.0)

	# Radiant heat wash projected onto the right half of the oven interior
	var burner_x: float = w - 42.0
	if heat_level != HeatLevel.OFF:
		var glow_alpha: float = 0.08 if heat_level == HeatLevel.LOW else (0.15 if heat_level == HeatLevel.MEDIUM else 0.24)
		draw_rect(Rect2(cx + 12, top_y - 6, burner_x - (cx + 12), meat_h + 12), Color(1.0, 0.42, 0.12, glow_alpha), true)

	# 4 Ceramic burner bars on the RIGHT side
	var burner_col: Color
	match heat_level:
		HeatLevel.OFF:
			burner_col = Color(0.30, 0.27, 0.25)
		HeatLevel.LOW:
			burner_col = Color(0.82, 0.36, 0.14)
		HeatLevel.MEDIUM:
			burner_col = Color(0.96, 0.45, 0.12)
		_:
			burner_col = Color(1.0, 0.24, 0.08)

	draw_rect(Rect2(burner_x - 4, top_y, 20, meat_h), Color(0.24, 0.21, 0.19), true)
	draw_rect(Rect2(burner_x - 4, top_y, 20, meat_h), Color(0.12, 0.10, 0.08), false, 1.5)
	var bar_count: int = 4
	var bar_gap: float = (meat_h - 20.0) / float(bar_count)
	for bi in range(bar_count):
		var by: float = top_y + 10.0 + float(bi) * bar_gap
		draw_rect(Rect2(burner_x, by, 12, bar_gap - 10.0), burner_col, true)
		if heat_level != HeatLevel.OFF:
			draw_rect(Rect2(burner_x + 2, by + 4, 6, maxf(4.0, bar_gap - 18.0)), Color(1.0, 0.90, 0.62, 0.78), true)

	# Vertical spindle rod + top flange plate
	draw_rect(Rect2(cx - 5, 16, 10, h - 32), Color(0.78, 0.78, 0.75), true)
	draw_rect(Rect2(cx - 28, top_y - 12, 56, 12), Color(0.64, 0.62, 0.58), true)
	draw_rect(Rect2(cx - 28, top_y - 12, 56, 12), Color(0.22, 0.18, 0.15), false, 2.0)

	# Cylindrical tapered doner rendered by projecting visible front-facing strips
	if meat_remaining > 0.0:
		var width_scale: float = clampf(0.42 + (meat_remaining / 100.0) * 0.58, 0.42, 1.0)
		var top_half_w: float = minf(w * 0.27, 68.0) * width_scale
		var bot_half_w: float = top_half_w * 0.48
		var half_step: float = PI / float(FACE_COUNT)
		var front_idx: int = get_front_face_index()

		for i in range(FACE_COUNT):
			var center_ang: float = _face_world_angle(i)
			# Only draw the front hemisphere facing the player (cos > -0.15)
			if cos(center_ang) <= -0.12:
				continue
			var a0: float = center_ang - half_step
			var a1: float = center_ang + half_step
			var s0: float = clampf(sin(a0), -1.0, 1.0)
			var s1: float = clampf(sin(a1), -1.0, 1.0)
			if s1 <= s0:
				continue

			var base_col: Color = _color_for_cook(face_cook[i])
			# Cylindrical shading: darker away from burner (left), warm bounce light toward burner (right)
			var cyl_shade: float = 0.72 + 0.28 * maxf(0.0, cos(center_ang))
			var col: Color = Color(base_col.r * cyl_shade, base_col.g * cyl_shade, base_col.b * cyl_shade)
			var burner_side: float = maxf(0.0, sin(center_ang))
			if heat_level != HeatLevel.OFF and burner_side > 0.25:
				var warm_t: float = burner_side * (0.14 if heat_level == HeatLevel.LOW else (0.24 if heat_level == HeatLevel.MEDIUM else 0.36))
				col = col.lerp(Color(1.0, 0.56, 0.20), warm_t)
			if _slice_flash_timer > 0.0 and i == front_idx:
				col = col.lightened(0.28)

			var x_t0: float = cx + s0 * top_half_w
			var x_t1: float = cx + s1 * top_half_w
			var x_b0: float = cx + s0 * bot_half_w
			var x_b1: float = cx + s1 * bot_half_w
			var pts := PackedVector2Array([
				Vector2(x_t0, top_y),
				Vector2(x_t1, top_y),
				Vector2(x_b1, bot_y),
				Vector2(x_b0, bot_y),
			])
			draw_colored_polygon(pts, col)

		# Curved organic stacked meat layer seams across the cone
		var layer_count: int = 12
		for li in range(1, layer_count):
			var t: float = float(li) / float(layer_count)
			var ly: float = lerpf(top_y, bot_y, t)
			var hw: float = lerpf(top_half_w, bot_half_w, t)
			var seam_pts := PackedVector2Array()
			for si in range(9):
				var frac: float = float(si) / 8.0
				var sx: float = lerpf(cx - hw + 1.0, cx + hw - 1.0, frac)
				var curve_drop: float = sin(frac * PI) * 4.5
				seam_pts.append(Vector2(sx, ly + curve_drop))
			draw_polyline(seam_pts, Color(0.16, 0.08, 0.04, 0.26), 1.5)

		# Outer silhouette outline
		var outline_pts := PackedVector2Array([
			Vector2(cx - top_half_w, top_y),
			Vector2(cx + top_half_w, top_y),
			Vector2(cx + bot_half_w, bot_y),
			Vector2(cx - bot_half_w, bot_y),
			Vector2(cx - top_half_w, top_y),
		])
		draw_polyline(outline_pts, Color(0.20, 0.11, 0.06), 2.5)

		if knife_equipped:
			var guide_y: float = top_y + 18.0
			draw_line(Vector2(cx - 10, guide_y), Vector2(cx, guide_y + 9), Color(1.0, 0.96, 0.86, 0.58), 2.0)
			draw_line(Vector2(cx + 10, guide_y), Vector2(cx, guide_y + 9), Color(1.0, 0.96, 0.86, 0.58), 2.0)

	# Stainless steel bottom drip tray (clickable to grab shaved meat)
	var tray_rect: Rect2 = _get_tray_rect()
	draw_rect(tray_rect, Color(0.74, 0.72, 0.68), true)
	draw_rect(tray_rect, Color(0.22, 0.18, 0.14), false, 2.0)

	if tray_count_preview > 0:
		var pile_col: Color = Color(0.46, 0.24, 0.14) if meat_type == "beef" else Color(0.78, 0.49, 0.22)
		var shown: int = mini(tray_count_preview, 8)
		for pi in range(shown):
			var px: float = tray_rect.position.x + 14.0 + float(pi) * 14.0
			var py: float = tray_rect.position.y + 8.0 + float(pi % 2) * 3.0
			draw_rect(Rect2(px, py, 16, 8), pile_col, true)
			draw_rect(Rect2(px, py, 16, 8), Color(0.24, 0.13, 0.06), false, 1.0)

	# Left-side cook color legend meter (Yanik -> Citir -> Sulu -> Cig)
	_draw_cook_meter(top_y + 6.0, bot_y - 6.0)

	# Steam / smoke rising from the heated right side
	for p in _steam_puffs:
		var alpha: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var p_col: Color = Color(0.22, 0.18, 0.16, alpha * 0.48) if bool(p["smoke"]) else Color(0.98, 0.95, 0.90, alpha * 0.34)
		draw_circle(p["pos"] as Vector2, float(p["radius"]), p_col)

	# Flying slices falling into tray
	for fs in _flying_slices:
		var fpos: Vector2 = fs["pos"]
		var fsize: Vector2 = fs["size"]
		draw_rect(Rect2(fpos - fsize * 0.5, fsize), fs["color"], true)
		draw_rect(Rect2(fpos - fsize * 0.5, fsize), Color(0.22, 0.12, 0.06), false, 1.5)

	if _is_dragging:
		var line_x: float = clampf(_pointer_pos.x, cx - 50, cx + 50)
		draw_line(Vector2(line_x, _drag_start_y), Vector2(line_x, _pointer_pos.y), Color(0.95, 0.97, 1.0, 0.95), 4.0)

	if knife_equipped and _pointer_inside:
		_draw_knife(_pointer_pos)
