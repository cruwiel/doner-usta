extends Control
class_name DonerSpit
## Pixel-art jagged stacked rotating doner spit: ONLY the right-side burner cooks;
## all other angles keep their exact cook level as they rotate.

signal slice_dropped_in_tray(meat_type: String, cook_state: String, thickness: String)
signal tray_clicked(meat_type: String)
signal spit_emptied()

enum HeatLevel {
	OFF,
	LOW,
	MEDIUM,
	HIGH,
}

const FACE_COUNT: int = 16
const LAYER_ROWS: int = 24
const SLICE_MIN_DRAG: float = 42.0
const HEAT_RATES: Array[float] = [0.0, 0.045, 0.09, 0.165]
const ROTATION_SPEED: float = 0.78

var meat_type: String = "chicken"
var heat_level: HeatLevel = HeatLevel.MEDIUM
var knife_equipped: bool = true
var rotation_angle: float = 0.0
var meat_remaining: float = 100.0
var face_cook: Array[float] = []
var face_burn_reported: Array[bool] = []
var tray_items_preview: Array[Dictionary] = []

var _is_dragging: bool = false
var _drag_start_y: float = 0.0
var _drag_start_time: float = 0.0
var _drag_points: PackedVector2Array = PackedVector2Array()
var _face_speckles: Array[Array] = []
var _layer_overhangs: Array[float] = []
var _layer_bumps_r: Array[float] = []
var _pointer_pos: Vector2 = Vector2(-999, -999)
var _pointer_inside: bool = false
var _slice_flash_timer: float = 0.0
var _steam_puffs: Array[Dictionary] = []
var _flying_slices: Array[Dictionary] = []
var _spawn_steam_timer: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(210, 235)
	reset_spit()


func set_meat_type(p_type: String) -> void:
	meat_type = p_type
	queue_redraw()


func set_knife_equipped(equipped: bool) -> void:
	knife_equipped = equipped
	if not equipped:
		_is_dragging = false
	queue_redraw()


func set_tray_items(items: Array[Dictionary]) -> void:
	tray_items_preview = items.duplicate(true)
	queue_redraw()


func reset_spit() -> void:
	meat_remaining = 100.0
	rotation_angle = 0.0
	face_cook.clear()
	face_burn_reported.clear()
	_face_speckles.clear()
	_layer_overhangs.clear()
	_layer_bumps_r.clear()
	_drag_points = PackedVector2Array()
	_steam_puffs.clear()
	_flying_slices.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 202604 if meat_type == "chicken" else 991207
	for i in range(FACE_COUNT):
		face_cook.append(0.14 + float(i % 3) * 0.03)
		face_burn_reported.append(false)
		var specks: Array = []
		for _si in range(6):
			specks.append({
				"row": rng.randi_range(1, LAYER_ROWS - 2),
				"u": rng.randf_range(0.12, 0.88),
				"dark": rng.randf() < 0.62,
			})
		_face_speckles.append(specks)
	for ri in range(LAYER_ROWS):
		# Distinct organic jagged overhang protrusions per meat slice layer!
		_layer_overhangs.append(rng.randf_range(-5.0, 9.0))
		_layer_bumps_r.append(rng.randf_range(-5.0, 9.0))
	queue_redraw()


func set_heat_level(level: int) -> void:
	heat_level = level as HeatLevel
	EventBus.heat_level_changed.emit(meat_type + "_doner", int(level))
	queue_redraw()


func _face_world_angle(face_idx: int) -> float:
	var local_angle: float = (float(face_idx) + 0.5) / float(FACE_COUNT) * TAU
	return fposmod(local_angle + rotation_angle, TAU)


func get_front_face_index() -> int:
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


func get_max_cook_level() -> float:
	var best: float = 0.0
	for v in face_cook:
		if v > best:
			best = v
	return best


func is_heat_on() -> bool:
	return heat_level != HeatLevel.OFF and meat_remaining > 0.0


func _get_tray_rect() -> Rect2:
	var cx: float = floor(size.x * 0.57)
	var bot_y: float = size.y - 48.0
	return Rect2(cx - 64, bot_y + 4, 128, 22)


func _process(delta: float) -> void:
	if _slice_flash_timer > 0.0:
		_slice_flash_timer = maxf(0.0, _slice_flash_timer - delta)

	for i in range(_steam_puffs.size() - 1, -1, -1):
		var p: Dictionary = _steam_puffs[i]
		p["pos"] = (p["pos"] as Vector2) + Vector2(float(p["vx"]), float(p["vy"])) * delta
		p["life"] = float(p["life"]) - delta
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

	if not _is_dragging:
		rotation_angle = fposmod(rotation_angle + ROTATION_SPEED * delta, TAU)

	var base_rate: float = HEAT_RATES[int(heat_level)]
	if meat_type == "beef":
		base_rate *= 0.82

	var right_burned: bool = false
	if base_rate > 0.0:
		for i in range(FACE_COUNT):
			var world_ang: float = _face_world_angle(i)
			var facing_burner: float = sin(world_ang)
			if facing_burner > 0.35:
				var intensity: float = pow((facing_burner - 0.35) / 0.65, 1.4)
				face_cook[i] = minf(1.35, face_cook[i] + base_rate * intensity * delta)
				if face_cook[i] > 1.12:
					right_burned = true
					if not face_burn_reported[i]:
						face_burn_reported[i] = true
						EventBus.meat_burned.emit(meat_type + "_doner")

		var spawn_interval: float = 0.16 if right_burned else (0.32 if heat_level == HeatLevel.HIGH else 0.52)
		_spawn_steam_timer += delta
		if _spawn_steam_timer >= spawn_interval:
			_spawn_steam_timer = 0.0
			_steam_puffs.append({
				"pos": Vector2(floor(size.x * 0.57 + randf_range(12.0, 38.0)), floor(randf_range(44.0, size.y * 0.62))),
				"vx": randf_range(-6.0, 10.0),
				"vy": randf_range(-52.0, -30.0),
				"size": 8.0 if right_burned else 6.0,
				"life": randf_range(0.65, 1.1),
				"max_life": 1.1,
				"smoke": right_burned,
			})

	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_pointer_inside = false
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	# Ignore emulated mouse events generated from touch on iOS to prevent double-firing.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		_pointer_pos = event.position
		_pointer_inside = true
		if event.pressed:
			if _get_tray_rect().has_point(event.position):
				accept_event()
				tray_clicked.emit(meat_type)
				return
			if knife_equipped and meat_remaining > 0.0:
				accept_event()
				_begin_drag(event.position)
		else:
			_end_drag(event.position)
	elif event is InputEventMouseMotion:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		_pointer_pos = event.position
		_pointer_inside = true
		if _is_dragging:
			_append_drag_point(event.position)
		queue_redraw()
	elif event is InputEventScreenTouch:
		_pointer_pos = event.position
		_pointer_inside = event.pressed
		if event.pressed:
			if _get_tray_rect().has_point(event.position):
				accept_event()
				tray_clicked.emit(meat_type)
				return
			if knife_equipped and meat_remaining > 0.0:
				accept_event()
				_begin_drag(event.position)
		else:
			_end_drag(event.position)
	elif event is InputEventScreenDrag:
		_pointer_pos = event.position
		_pointer_inside = true
		if _is_dragging:
			_append_drag_point(event.position)
		queue_redraw()


func _begin_drag(pos: Vector2) -> void:
	_is_dragging = true
	_drag_start_y = pos.y
	_drag_start_time = Time.get_ticks_msec() / 1000.0
	_drag_points = PackedVector2Array([pos])


func _append_drag_point(pos: Vector2) -> void:
	if _drag_points.is_empty() or _drag_points[_drag_points.size() - 1].distance_to(pos) >= 6.0:
		_drag_points.append(pos)


func _end_drag(pos: Vector2) -> void:
	if not _is_dragging:
		return
	_is_dragging = false
	var dy: float = pos.y - _drag_start_y
	if dy >= SLICE_MIN_DRAG:
		var elapsed: float = maxf(0.05, (Time.get_ticks_msec() / 1000.0) - _drag_start_time)
		var speed: float = dy / elapsed
		_perform_slice(speed)
	_drag_points = PackedVector2Array()
	queue_redraw()


func _perform_slice(speed: float) -> void:
	var idx: int = get_front_face_index()
	var cook_val: float = face_cook[idx]
	var state: String = get_cook_state(cook_val)

	var thickness: String = "thin" if speed <= 720.0 else "thick"

	var used: float = 3.5 if thickness == "thin" else 5.5
	meat_remaining = maxf(0.0, meat_remaining - used)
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
			"pos": Vector2(size.x * 0.57 + randf_range(-14.0, 14.0), size.y * 0.45 + float(ri) * 12.0),
			"vel": Vector2(randf_range(-16.0, 18.0), randf_range(-38.0, -10.0)),
			"color": slice_col,
			"size": Vector2(24.0 if thickness == "thick" else 18.0, 9.0 if thickness == "thick" else 6.0),
			"life": 0.44,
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
	var bar_x: float = 20.0
	var bar_w: float = 12.0
	var bar_h: float = bot_y - top_y
	var steps: int = 18
	var step_h: float = bar_h / float(steps)

	draw_rect(Rect2(bar_x - 2, top_y - 2, bar_w + 4, bar_h + 4), Color(0.10, 0.07, 0.05), true)
	for si in range(steps):
		var frac: float = 1.0 - (float(si) + 0.5) / float(steps)
		draw_rect(Rect2(bar_x, top_y + float(si) * step_h, bar_w, step_h + 0.5), _color_for_cook(frac * 1.35), true)

	var fnt: Font = ThemeDB.fallback_font
	var zones: Array[Dictionary] = [
		{"v": 1.24, "txt": "😡 Yanık"},
		{"v": 0.87, "txt": "😋 Çıtır"},
		{"v": 0.48, "txt": "🙂 Sulu"},
		{"v": 0.17, "txt": "🤢 Çiğ"},
	]
	for z in zones:
		var zy: float = bot_y - (float(z["v"]) / 1.35) * bar_h + 4.0
		draw_string(fnt, Vector2(bar_x + bar_w + 4.0, zy), str(z["txt"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.95, 0.90, 0.82))

	var cur_val: float = clampf(face_cook[get_front_face_index()], 0.0, 1.35)
	var marker_y: float = floor(bot_y - (cur_val / 1.35) * bar_h)
	draw_rect(Rect2(bar_x - 8, marker_y - 3, 6, 6), Color(1.0, 0.92, 0.54), true)


func _draw_knife(pos: Vector2) -> void:
	draw_rect(Rect2(floor(pos.x - 32), floor(pos.y - 4), 38, 8), Color(0.86, 0.89, 0.92), true)
	draw_rect(Rect2(floor(pos.x - 32), floor(pos.y - 4), 38, 8), Color(0.22, 0.25, 0.30), false, 1.5)
	draw_rect(Rect2(floor(pos.x + 6), floor(pos.y - 6), 20, 12), Color(0.32, 0.18, 0.10), true)
	draw_rect(Rect2(floor(pos.x + 6), floor(pos.y - 6), 20, 12), Color(0.14, 0.08, 0.04), false, 1.5)


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var cx: float = floor(w * 0.57)
	var top_y: float = 34.0
	var bot_y: float = h - 48.0
	var meat_h: float = bot_y - top_y

	# Pixel-art steel cabinet
	draw_rect(Rect2(8, 8, w - 16, h - 16), Color(0.28, 0.26, 0.24), true)
	draw_rect(Rect2(14, 14, w - 28, h - 28), Color(0.16, 0.13, 0.11), true)
	draw_rect(Rect2(8, 8, w - 16, h - 16), Color(0.12, 0.08, 0.05), false, 3.0)

	var burner_x: float = w - 34.0
	if heat_level != HeatLevel.OFF:
		var glow_alpha: float = 0.08 if heat_level == HeatLevel.LOW else (0.16 if heat_level == HeatLevel.MEDIUM else 0.26)
		draw_rect(Rect2(cx + 8, top_y - 4, burner_x - (cx + 8), meat_h + 8), Color(1.0, 0.42, 0.12, glow_alpha), true)

	var burner_col: Color
	match heat_level:
		HeatLevel.OFF:
			burner_col = Color(0.30, 0.27, 0.25)
		HeatLevel.LOW:
			burner_col = Color(0.84, 0.36, 0.14)
		HeatLevel.MEDIUM:
			burner_col = Color(0.98, 0.46, 0.12)
		_:
			burner_col = Color(1.0, 0.22, 0.08)

	draw_rect(Rect2(burner_x - 3, top_y, 16, meat_h), Color(0.22, 0.19, 0.17), true)
	var bar_count: int = 4
	var bar_gap: float = (meat_h - 16.0) / float(bar_count)
	for bi in range(bar_count):
		var by: float = floor(top_y + 8.0 + float(bi) * bar_gap)
		draw_rect(Rect2(burner_x, by, 10, floor(bar_gap - 8.0)), burner_col, true)
		if heat_level != HeatLevel.OFF:
			draw_rect(Rect2(burner_x + 2, by + 3, 5, maxf(4.0, floor(bar_gap - 14.0))), Color(1.0, 0.92, 0.56, 0.8), true)

	# Spindle & heavy top plate
	draw_rect(Rect2(cx - 4, 12, 8, h - 24), Color(0.76, 0.76, 0.72), true)
	draw_rect(Rect2(cx - 24, top_y - 8, 48, 8), Color(0.60, 0.58, 0.54), true)
	draw_rect(Rect2(cx - 24, top_y - 8, 48, 8), Color(0.16, 0.12, 0.10), false, 2.0)

	# Pixel-art JAGGED STACKED LAYERS rotating around the cylinder!
	if meat_remaining > 0.0:
		var width_scale: float = clampf(0.42 + (meat_remaining / 100.0) * 0.58, 0.42, 1.0)
		var top_half_w: float = minf(w * 0.28, 68.0) * width_scale
		# Classic real doner inverted-cone taper: broad shoulders at top, sharply narrow at bottom!
		var bot_half_w: float = top_half_w * 0.28
		var half_step: float = PI / float(FACE_COUNT)
		var front_idx: int = get_front_face_index()
		var row_h: float = meat_h / float(LAYER_ROWS)

		for ri in range(LAYER_ROWS):
			var t: float = (float(ri) + 0.5) / float(LAYER_ROWS)
			# Subtle convex fullness on upper half, tapering tighter toward bottom skewer
			var taper_t: float = pow(t, 1.25)
			var base_hw: float = lerpf(top_half_w, bot_half_w, taper_t)
			var bump_scale: float = lerpf(1.0, 0.30, t)
			var ry: float = floor(top_y + float(ri) * row_h)
			var rh: float = ceil(row_h) + 0.5
			var ov_l: float = (_layer_overhangs[ri] if ri < _layer_overhangs.size() else 0.0) * bump_scale
			var ov_r: float = (_layer_bumps_r[ri] if ri < _layer_bumps_r.size() else 0.0) * bump_scale

			var shift_l: float = ov_l + sin(rotation_angle * 2.0 + float(ri) * 0.9) * (2.6 * bump_scale)
			var shift_r: float = ov_r + cos(rotation_angle * 2.0 + float(ri) * 0.8) * (2.6 * bump_scale)
			var left_edge: float = floor(cx - base_hw - shift_l)
			var right_edge: float = floor(cx + base_hw + shift_r)

			# Crisp dark pixel outer border behind this stacked meat slice
			draw_rect(Rect2(left_edge - 2, ry, (right_edge - left_edge) + 4, rh), Color(0.14, 0.08, 0.05), true)

			for i in range(FACE_COUNT):
				var center_ang: float = _face_world_angle(i)
				if cos(center_ang) <= -0.10:
					continue
				var s0: float = clampf(sin(center_ang - half_step), -1.0, 1.0)
				var s1: float = clampf(sin(center_ang + half_step), -1.0, 1.0)
				if s1 <= s0:
					continue

				var base_col: Color = _color_for_cook(face_cook[i])
				var cyl_shade: float = 0.72 + 0.28 * maxf(0.0, cos(center_ang))
				# Alternate layer shade so stacked marinated strips pop!
				var layer_alt: float = 0.90 if ri % 2 == 0 else 1.06
				var col := Color(
					clampf(base_col.r * cyl_shade * layer_alt, 0.0, 1.0),
					clampf(base_col.g * cyl_shade * layer_alt, 0.0, 1.0),
					clampf(base_col.b * cyl_shade * layer_alt, 0.0, 1.0)
				)
				var burner_side: float = maxf(0.0, sin(center_ang))
				if heat_level != HeatLevel.OFF and burner_side > 0.25:
					var warm_t: float = burner_side * (0.14 if heat_level == HeatLevel.LOW else (0.24 if heat_level == HeatLevel.MEDIUM else 0.36))
					col = col.lerp(Color(1.0, 0.54, 0.18), warm_t)
				if _slice_flash_timer > 0.0 and i == front_idx:
					col = col.lightened(0.28)

				var x0: float = floor(lerpf(left_edge, right_edge, (s0 + 1.0) * 0.5))
				var x1: float = ceil(lerpf(left_edge, right_edge, (s1 + 1.0) * 0.5))
				draw_rect(Rect2(x0, ry, maxf(2.0, x1 - x0), rh), col, true)

				# Pixel char/spice specks rotating with this face
				if i < _face_speckles.size():
					for sp in _face_speckles[i]:
						if int(sp["row"]) == ri:
							var spx: float = floor(lerpf(x0, x1, float(sp["u"])))
							var spcol: Color = col.darkened(0.36) if bool(sp["dark"]) else col.lightened(0.22)
							draw_rect(Rect2(spx, ry + 1, 3, 3), spcol, true)

		# Pixel top cap
		draw_rect(Rect2(floor(cx - top_half_w), top_y - 3, floor(top_half_w * 2.0), 5), _color_for_cook(0.45).lightened(0.10), true)

	# Bottom stainless steel drip tray
	var tray_rect: Rect2 = _get_tray_rect()
	draw_rect(tray_rect, Color(0.72, 0.70, 0.66), true)
	draw_rect(tray_rect, Color(0.16, 0.12, 0.10), false, 2.0)

	if not tray_items_preview.is_empty():
		var shown: int = mini(tray_items_preview.size(), 8)
		var start_idx: int = maxi(0, tray_items_preview.size() - shown)
		for pi in range(shown):
			var item: Dictionary = tray_items_preview[start_idx + pi]
			var state: String = str(item.get("cook", "juicy"))
			var cv: float = 0.18 if state == "raw" else (0.48 if state == "juicy" else (0.86 if state == "crispy" else 1.24))
			var pcol: Color = _color_for_cook(cv)
			var is_cold: bool = bool(item.get("cold", false))
			if is_cold:
				# Slightly desaturated/muted look so the player visually sees cooled meat!
				pcol = pcol.lerp(Color(0.55, 0.56, 0.60), 0.35)
			var px: float = floor(tray_rect.position.x + 12.0 + float(pi) * 13.0)
			var py: float = floor(tray_rect.position.y + 7.0 + float(pi % 2) * 3.0)
			_draw_pixel_meat_strip(Vector2(px + 7.0, py + 3.0), pcol, 16.0, 6.0)
			if is_cold:
				draw_rect(Rect2(px + 5.0, py - 2.0, 3.0, 3.0), Color(0.56, 0.84, 1.0), true)

	_draw_cook_meter(top_y + 4.0, bot_y - 4.0)

	# Blocky pixel steam / smoke puffs
	for p in _steam_puffs:
		var alpha: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var p_col: Color = Color(0.20, 0.16, 0.14, alpha * 0.52) if bool(p["smoke"]) else Color(0.98, 0.95, 0.88, alpha * 0.36)
		var sz: float = float(p["size"])
		var pos: Vector2 = p["pos"]
		draw_rect(Rect2(floor(pos.x), floor(pos.y), sz, sz), p_col, true)

	for fs in _flying_slices:
		var fpos: Vector2 = fs["pos"]
		var fsize: Vector2 = fs["size"]
		_draw_pixel_meat_strip(fpos, fs["color"], fsize.x, fsize.y)

	if _is_dragging and _drag_points.size() >= 2:
		draw_polyline(_drag_points, Color(0.98, 0.98, 1.0, 0.92), 4.0, false)

	if knife_equipped and _pointer_inside:
		_draw_knife(_pointer_pos)


func _draw_pixel_meat_strip(center: Vector2, base_col: Color, sw: float, sh: float) -> void:
	# Organic curled pixel-art shaved doner ribbon with crispy charred edge!
	var x: float = floor(center.x - sw * 0.5)
	var y: float = floor(center.y - sh * 0.5)
	var outline := Color(0.16, 0.09, 0.05)
	var edge_col: Color = base_col.darkened(0.28)
	var inner_col: Color = base_col.lightened(0.14)
	# Stepped S-wave ribbon segments
	draw_rect(Rect2(x - 1, y + 1, sw * 0.38 + 2, sh), outline, true)
	draw_rect(Rect2(x + sw * 0.30 - 1, y - 1, sw * 0.42 + 2, sh), outline, true)
	draw_rect(Rect2(x + sw * 0.62 - 1, y + 1, sw * 0.38 + 2, sh), outline, true)

	draw_rect(Rect2(x, y + 2, sw * 0.38, sh - 2), edge_col, true)
	draw_rect(Rect2(x + sw * 0.30, y, sw * 0.42, sh - 2), inner_col, true)
	draw_rect(Rect2(x + sw * 0.62, y + 2, sw * 0.38, sh - 2), base_col, true)
