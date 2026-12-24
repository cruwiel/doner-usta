extends Control
class_name DonerSpit
## Interactive rotating chicken doner spit with heater coils, steam, slice ribbons, and swipe-down slicing.

signal slice_produced(cook_state: String, thickness: String, amount: int)
signal spit_emptied()

enum HeatLevel {
	LOW,
	MEDIUM,
	HIGH,
}

const FACE_COUNT: int = 6
const SLICE_MIN_DRAG: float = 42.0
const HEAT_RATES: Array[float] = [0.045, 0.095, 0.175]
const ROTATION_SPEED: float = 0.85

var heat_level: HeatLevel = HeatLevel.MEDIUM
var rotation_angle: float = 0.0
var meat_remaining: float = 100.0
var face_cook: Array[float] = []
var face_burn_reported: Array[bool] = []

var _is_dragging: bool = false
var _drag_start_y: float = 0.0
var _drag_start_time: float = 0.0
var _last_pointer_pos: Vector2 = Vector2.ZERO
var _slice_flash_timer: float = 0.0
var _steam_puffs: Array[Dictionary] = []
var _flying_slices: Array[Dictionary] = []
var _spawn_steam_timer: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(230, 310)
	reset_spit()


func reset_spit() -> void:
	meat_remaining = 100.0
	rotation_angle = 0.0
	face_cook.clear()
	face_burn_reported.clear()
	_steam_puffs.clear()
	_flying_slices.clear()
	for i in range(FACE_COUNT):
		face_cook.append(0.18 + float(i % 2) * 0.12)
		face_burn_reported.append(false)
	queue_redraw()


func set_heat_level(level: HeatLevel) -> void:
	heat_level = level
	EventBus.heat_level_changed.emit("chicken_doner", int(level))
	queue_redraw()


func get_front_face_index() -> int:
	var norm: float = fposmod(rotation_angle, TAU) / TAU
	return int(floor(norm * float(FACE_COUNT))) % FACE_COUNT


func get_cook_state(cook_val: float) -> String:
	if cook_val < 0.35:
		return "raw"
	elif cook_val < 0.70:
		return "juicy"
	elif cook_val <= 1.05:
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


func _process(delta: float) -> void:
	if _slice_flash_timer > 0.0:
		_slice_flash_timer = maxf(0.0, _slice_flash_timer - delta)

	# Update rising steam/smoke puffs
	for i in range(_steam_puffs.size() - 1, -1, -1):
		var p: Dictionary = _steam_puffs[i]
		p["pos"] = (p["pos"] as Vector2) + Vector2(float(p["vx"]), float(p["vy"])) * delta
		p["life"] = float(p["life"]) - delta
		p["radius"] = float(p["radius"]) + 10.0 * delta
		if float(p["life"]) <= 0.0:
			_steam_puffs.remove_at(i)

	# Update flying meat ribbons after slicing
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
	var front_idx: int = get_front_face_index()
	var any_burned: bool = false
	for i in range(FACE_COUNT):
		var dist: int = mini(absi(i - front_idx), FACE_COUNT - absi(i - front_idx))
		var exposure: float = 1.0 if dist == 0 else (0.52 if dist == 1 else 0.18)
		face_cook[i] = minf(1.35, face_cook[i] + base_rate * exposure * delta)
		if face_cook[i] > 1.05:
			any_burned = true
			if not face_burn_reported[i]:
				face_burn_reported[i] = true
				EventBus.meat_burned.emit("chicken_doner")

	# Spawn steam or dark smoke if burned
	var spawn_interval: float = 0.16 if any_burned else (0.28 if heat_level == HeatLevel.HIGH else 0.45)
	_spawn_steam_timer += delta
	if _spawn_steam_timer >= spawn_interval:
		_spawn_steam_timer = 0.0
		_steam_puffs.append({
			"pos": Vector2(size.x * 0.5 + randf_range(-28.0, 28.0), randf_range(50.0, size.y * 0.45)),
			"vx": randf_range(-10.0, 14.0),
			"vy": randf_range(-52.0, -30.0),
			"radius": randf_range(6.0, 11.0),
			"life": randf_range(0.7, 1.2),
			"max_life": 1.2,
			"smoke": any_burned,
		})

	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if meat_remaining <= 0.0:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin_drag(event.position)
		else:
			_end_drag(event.position)
	elif event is InputEventMouseMotion and _is_dragging:
		_last_pointer_pos = event.position
		queue_redraw()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_begin_drag(event.position)
		else:
			_end_drag(event.position)
	elif event is InputEventScreenDrag and _is_dragging:
		_last_pointer_pos = event.position
		queue_redraw()


func _begin_drag(pos: Vector2) -> void:
	_is_dragging = true
	_drag_start_y = pos.y
	_drag_start_time = Time.get_ticks_msec() / 1000.0
	_last_pointer_pos = pos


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

	var used: float = 4.0 if thickness == "thin" else 6.0
	meat_remaining = maxf(0.0, meat_remaining - used)
	face_cook[idx] = maxf(0.10, cook_val - 0.32)
	face_burn_reported[idx] = false
	_slice_flash_timer = 0.14

	var slice_col: Color = _color_for_cook(cook_val)
	for ri in range(2):
		_flying_slices.append({
			"pos": Vector2(size.x * 0.5 + randf_range(-16.0, 16.0), size.y * 0.45 + float(ri) * 14.0),
			"vel": Vector2(randf_range(35.0, 95.0), randf_range(-80.0, -25.0)),
			"color": slice_col,
			"size": Vector2(30.0 if thickness == "thick" else 22.0, 12.0 if thickness == "thick" else 8.0),
			"life": 0.48,
		})

	EventBus.meat_sliced.emit("chicken_doner", state, 1)
	slice_produced.emit(state, thickness, 1)
	if meat_remaining <= 0.0:
		spit_emptied.emit()


func _color_for_cook(cook_val: float) -> Color:
	if cook_val < 0.35:
		return Color(0.92, 0.72, 0.68).lerp(Color(0.88, 0.67, 0.44), cook_val / 0.35)
	elif cook_val < 0.70:
		return Color(0.88, 0.67, 0.44).lerp(Color(0.76, 0.47, 0.21), (cook_val - 0.35) / 0.35)
	elif cook_val <= 1.05:
		return Color(0.76, 0.47, 0.21).lerp(Color(0.55, 0.29, 0.12), (cook_val - 0.70) / 0.35)
	else:
		return Color(0.55, 0.29, 0.12).lerp(Color(0.20, 0.11, 0.07), clampf((cook_val - 1.05) / 0.30, 0.0, 1.0))


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var cx: float = w * 0.5
	var top_y: float = 42.0
	var bot_y: float = h - 56.0
	var meat_h: float = bot_y - top_y

	# Steel oven body with dark outline
	var cab_rect: Rect2 = Rect2(14, 12, w - 28, h - 24)
	draw_rect(Rect2(cab_rect.position + Vector2(0, 4), cab_rect.size), Color(0.12, 0.07, 0.04, 0.22), true)
	draw_rect(cab_rect, Color(0.30, 0.28, 0.26), true)
	draw_rect(Rect2(24, 22, w - 48, h - 44), Color(0.19, 0.16, 0.14), true)
	draw_rect(cab_rect, Color(0.16, 0.11, 0.08), false, 3.0)

	# Heater backplate with 4 ceramic burner bars
	var burner_x: float = w - 44.0
	var burner_col: Color
	match heat_level:
		HeatLevel.LOW:
			burner_col = Color(0.82, 0.36, 0.14)
		HeatLevel.MEDIUM:
			burner_col = Color(0.96, 0.45, 0.12)
		_:
			burner_col = Color(1.0, 0.24, 0.08)

	draw_rect(Rect2(burner_x - 4, top_y + 2, 18, meat_h - 4), Color(0.24, 0.21, 0.19), true)
	var bar_count: int = 4
	var bar_gap: float = (meat_h - 24.0) / float(bar_count)
	for bi in range(bar_count):
		var by: float = top_y + 12.0 + float(bi) * bar_gap
		draw_rect(Rect2(burner_x - 1, by, 12, bar_gap - 10.0), burner_col, true)
		draw_rect(Rect2(burner_x + 2, by + 4, 6, maxf(4.0, bar_gap - 18.0)), Color(1.0, 0.88, 0.56, 0.7), true)

	# Subtle steel skewer & top collar
	draw_rect(Rect2(cx - 5, 16, 10, h - 32), Color(0.78, 0.78, 0.75), true)
	draw_rect(Rect2(cx - 24, top_y - 10, 48, 12), Color(0.62, 0.60, 0.56), true)
	draw_rect(Rect2(cx - 24, top_y - 10, 48, 12), Color(0.24, 0.20, 0.18), false, 2.0)

	# Rotating tapered chicken cone
	if meat_remaining > 0.0:
		var width_scale: float = clampf(0.42 + (meat_remaining / 100.0) * 0.58, 0.42, 1.0)
		var max_half_w: float = minf(w * 0.28, 70.0) * width_scale
		var top_half_w: float = max_half_w
		var bot_half_w: float = max_half_w * 0.46
		var front_idx: int = get_front_face_index()

		var stripe_offsets: Array[int] = [-1, 0, 1]
		var total_w_top: float = top_half_w * 2.0
		var total_w_bot: float = bot_half_w * 2.0
		var stripe_w_top: float = total_w_top / 3.0
		var stripe_w_bot: float = total_w_bot / 3.0

		for s_i in range(3):
			var face_idx: int = (front_idx + stripe_offsets[s_i] + FACE_COUNT) % FACE_COUNT
			var col: Color = _color_for_cook(face_cook[face_idx])
			if s_i == 0:
				col = col.darkened(0.14)
			elif s_i == 2:
				col = col.lightened(0.06)
			if _slice_flash_timer > 0.0 and s_i == 1:
				col = col.lightened(0.30)
			var x_t0: float = cx - top_half_w + stripe_w_top * float(s_i)
			var x_t1: float = x_t0 + stripe_w_top
			var x_b0: float = cx - bot_half_w + stripe_w_bot * float(s_i)
			var x_b1: float = x_b0 + stripe_w_bot
			var pts: PackedVector2Array = PackedVector2Array([
				Vector2(x_t0, top_y),
				Vector2(x_t1, top_y),
				Vector2(x_b1, bot_y),
				Vector2(x_b0, bot_y),
			])
			draw_colored_polygon(pts, col)

		# Meat silhouette outline
		var outline_pts: PackedVector2Array = PackedVector2Array([
			Vector2(cx - top_half_w, top_y),
			Vector2(cx + top_half_w, top_y),
			Vector2(cx + bot_half_w, bot_y),
			Vector2(cx - bot_half_w, bot_y),
			Vector2(cx - top_half_w, top_y),
		])
		draw_polyline(outline_pts, Color(0.20, 0.11, 0.06), 2.5)

		# Layered stacked meat creases
		var layer_count: int = 10
		for li in range(1, layer_count):
			var t: float = float(li) / float(layer_count)
			var ly: float = lerpf(top_y, bot_y, t)
			var half_w: float = lerpf(top_half_w, bot_half_w, t)
			draw_line(Vector2(cx - half_w + 2, ly), Vector2(cx + half_w - 2, ly), Color(0.18, 0.09, 0.04, 0.30), 1.6)

		# Downward swipe guide chevron
		var guide_y: float = top_y + 18.0
		draw_line(Vector2(cx - 10, guide_y), Vector2(cx, guide_y + 9), Color(1.0, 0.96, 0.86, 0.55), 2.0)
		draw_line(Vector2(cx + 10, guide_y), Vector2(cx, guide_y + 9), Color(1.0, 0.96, 0.86, 0.55), 2.0)

	# Stainless steel bottom drip tray
	draw_rect(Rect2(cx - 64, bot_y + 6, 128, 18), Color(0.74, 0.72, 0.68), true)
	draw_rect(Rect2(cx - 64, bot_y + 6, 128, 18), Color(0.22, 0.18, 0.14), false, 2.0)

	# Rising steam / smoke puffs
	for p in _steam_puffs:
		var alpha: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var p_col: Color = Color(0.22, 0.18, 0.16, alpha * 0.48) if bool(p["smoke"]) else Color(0.98, 0.95, 0.90, alpha * 0.34)
		draw_circle(p["pos"] as Vector2, float(p["radius"]), p_col)

	# Flying shaved meat slices
	for fs in _flying_slices:
		var fpos: Vector2 = fs["pos"]
		var fsize: Vector2 = fs["size"]
		var fcol: Color = fs["color"]
		draw_rect(Rect2(fpos - fsize * 0.5, fsize), fcol, true)
		draw_rect(Rect2(fpos - fsize * 0.5, fsize), Color(0.22, 0.12, 0.06), false, 1.5)

	# Knife swipe preview glint while dragging
	if _is_dragging:
		var line_x: float = clampf(_last_pointer_pos.x, cx - 50, cx + 50)
		draw_line(Vector2(line_x, _drag_start_y), Vector2(line_x, _last_pointer_pos.y), Color(0.95, 0.97, 1.0, 0.95), 4.0)
		draw_line(Vector2(line_x + 2, _drag_start_y), Vector2(line_x + 2, _last_pointer_pos.y), Color(0.55, 0.58, 0.64, 0.7), 2.0)
