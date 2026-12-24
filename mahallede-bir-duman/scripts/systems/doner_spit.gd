extends Control
class_name DonerSpit
## Interactive rotating chicken doner spit with heat control and swipe-down slicing.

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


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(220, 300)
	reset_spit()


func reset_spit() -> void:
	meat_remaining = 100.0
	rotation_angle = 0.0
	face_cook.clear()
	face_burn_reported.clear()
	for i in range(FACE_COUNT):
		# Start slightly pale/raw so the player immediately sees heating matters.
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

	if meat_remaining <= 0.0:
		queue_redraw()
		return

	rotation_angle = fposmod(rotation_angle + ROTATION_SPEED * delta, TAU)

	var base_rate: float = HEAT_RATES[int(heat_level)]
	var front_idx: int = get_front_face_index()
	for i in range(FACE_COUNT):
		# Distance from the burner side (front).
		var dist: int = mini(absi(i - front_idx), FACE_COUNT - absi(i - front_idx))
		var exposure: float = 1.0 if dist == 0 else (0.52 if dist == 1 else 0.18)
		face_cook[i] = minf(1.35, face_cook[i] + base_rate * exposure * delta)
		if face_cook[i] > 1.05 and not face_burn_reported[i]:
			face_burn_reported[i] = true
			EventBus.meat_burned.emit("chicken_doner")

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

	# Sweet spot swipe speed produces thin slices; rushing cuts thick/rough pieces.
	var sharpness_bonus: float = 0.0 if GameState.knife_sharpness >= 50 else 120.0
	var thickness: String = "thin" if speed <= (720.0 - sharpness_bonus) else "thick"

	var used: float = 4.0 if thickness == "thin" else 6.0
	meat_remaining = maxf(0.0, meat_remaining - used)
	# Slicing exposes less-cooked meat underneath.
	face_cook[idx] = maxf(0.10, cook_val - 0.32)
	face_burn_reported[idx] = false
	_slice_flash_timer = 0.14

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
	var top_y: float = 38.0
	var bot_y: float = h - 56.0
	var meat_h: float = bot_y - top_y

	# Back metal frame
	draw_rect(Rect2(14, 12, w - 28, h - 24), Color(0.22, 0.20, 0.18), true)
	draw_rect(Rect2(14, 12, w - 28, h - 24), Color(0.38, 0.34, 0.30), false, 2.0)

	# Heater glow strip on the right edge inside the cabinet
	var heat_color: Color
	match heat_level:
		HeatLevel.LOW:
			heat_color = Color(0.85, 0.42, 0.18, 0.55)
		HeatLevel.MEDIUM:
			heat_color = Color(0.96, 0.46, 0.12, 0.80)
		_:
			heat_color = Color(1.0, 0.28, 0.08, 0.98)
	draw_rect(Rect2(w - 30, top_y + 10, 10, meat_h - 20), heat_color, true)

	# Metal skewer rod
	draw_rect(Rect2(cx - 4, 14, 8, h - 28), Color(0.76, 0.76, 0.74), true)

	# Tapered rotating meat body drawn as vertical rotational stripes
	if meat_remaining > 0.0:
		var width_scale: float = clampf(0.42 + (meat_remaining / 100.0) * 0.58, 0.42, 1.0)
		var max_half_w: float = minf(w * 0.30, 68.0) * width_scale
		var top_half_w: float = max_half_w
		var bot_half_w: float = max_half_w * 0.48
		var front_idx: int = get_front_face_index()

		var stripe_offsets: Array[int] = [-1, 0, 1]
		var total_w_top: float = top_half_w * 2.0
		var total_w_bot: float = bot_half_w * 2.0
		var stripe_w_top: float = total_w_top / 3.0
		var stripe_w_bot: float = total_w_bot / 3.0

		for s_i in range(3):
			var face_idx: int = (front_idx + stripe_offsets[s_i] + FACE_COUNT) % FACE_COUNT
			var col: Color = _color_for_cook(face_cook[face_idx])
			if _slice_flash_timer > 0.0 and s_i == 1:
				col = col.lightened(0.28)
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

		# Subtle horizontal meat-layer lines
		var layer_count: int = 8
		for li in range(1, layer_count):
			var t: float = float(li) / float(layer_count)
			var ly: float = lerpf(top_y, bot_y, t)
			var half_w: float = lerpf(top_half_w, bot_half_w, t)
			draw_line(Vector2(cx - half_w, ly), Vector2(cx + half_w, ly), Color(0.18, 0.09, 0.04, 0.25), 1.5)

	# Bottom drip tray
	draw_rect(Rect2(cx - 58, bot_y + 6, 116, 16), Color(0.68, 0.67, 0.64), true)
	draw_rect(Rect2(cx - 58, bot_y + 6, 116, 16), Color(0.35, 0.33, 0.30), false, 1.5)

	# Knife swipe preview line while dragging
	if _is_dragging:
		var line_x: float = clampf(_last_pointer_pos.x, cx - 50, cx + 50)
		draw_line(Vector2(line_x, _drag_start_y), Vector2(line_x, _last_pointer_pos.y), Color(0.95, 0.96, 0.98, 0.9), 3.0)
