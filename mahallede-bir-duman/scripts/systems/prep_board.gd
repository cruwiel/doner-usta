extends Control
class_name PrepBoard
## Live cutting board: drag toppings OR shaved meat from the tray directly onto the bread.

signal topping_added(topping_name: String, total_count: int)
signal meat_requested_from_tray(meat_type: String, norm_pos: Vector2)

const MIN_STAMP_DISTANCE: float = 28.0
const MAX_STAMPS_PER_TOPPING: int = 10

var bread_type: String = "Lavaş"
var active_tool: String = "" # topping name, "Tavuk", "Et", or ""
var meat_items: Array[Dictionary] = [] # { "meat_type", "cook", "thickness", "pos": Vector2 }
var placed_items: Array[Dictionary] = []
var sauce_strokes: Array[Array] = []

var _is_painting: bool = false
var _last_stamp_pos: Vector2 = Vector2(-999, -999)
var _pointer_pos: Vector2 = Vector2(-999, -999)
var _pointer_inside: bool = false
var _current_stroke: Array[Vector2] = []
var _wrap_flash: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(240, 175)
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_bread(p_bread: String) -> void:
	bread_type = p_bread
	queue_redraw()


func set_active_tool(p_tool: String) -> void:
	active_tool = p_tool
	_is_painting = false
	_current_stroke = []
	queue_redraw()


func add_meat_piece(piece: Dictionary, norm_pos: Vector2) -> void:
	var item: Dictionary = piece.duplicate(true)
	item["pos"] = norm_pos
	meat_items.append(item)
	queue_redraw()


func clear_all() -> void:
	meat_items.clear()
	placed_items.clear()
	sauce_strokes.clear()
	_current_stroke = []
	_is_painting = false
	queue_redraw()


func get_meat_slices() -> Array[Dictionary]:
	return meat_items.duplicate(true)


func get_topping_counts() -> Dictionary:
	var counts: Dictionary = {}
	for item in placed_items:
		var t: String = str(item["type"])
		counts[t] = int(counts.get(t, 0)) + 1
	if not sauce_strokes.is_empty():
		var sauce_score: int = 0
		for st in sauce_strokes:
			sauce_score += maxi(1, int(floor(float(st.size()) / 4.0)))
		counts["Acı Sos"] = mini(MAX_STAMPS_PER_TOPPING, sauce_score)
	return counts


func trigger_wrap_flash() -> void:
	_wrap_flash = 0.25
	queue_redraw()


func _process(delta: float) -> void:
	if _wrap_flash > 0.0:
		_wrap_flash = maxf(0.0, _wrap_flash - delta)
		queue_redraw()


func _get_bread_rect() -> Rect2:
	var w: float = size.x
	var h: float = size.y
	var cx: float = w * 0.5
	var cy: float = h * 0.52
	var paper_w: float = minf(w * 0.78, 300.0)
	var paper_h: float = minf(h * 0.72, 140.0)
	return Rect2(cx - paper_w * 0.42, cy - paper_h * 0.38, paper_w * 0.84, paper_h * 0.76)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer_pos = event.position
		_pointer_inside = true
		if event.pressed:
			_begin_paint(event.position)
		else:
			_end_paint()
	elif event is InputEventMouseMotion:
		_pointer_pos = event.position
		_pointer_inside = true
		if _is_painting:
			_continue_paint(event.position)
		else:
			queue_redraw()
	elif event is InputEventScreenTouch:
		_pointer_pos = event.position
		_pointer_inside = event.pressed
		if event.pressed:
			_begin_paint(event.position)
		else:
			_end_paint()
	elif event is InputEventScreenDrag:
		_pointer_pos = event.position
		_pointer_inside = true
		if _is_painting:
			_continue_paint(event.position)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_pointer_inside = false
		queue_redraw()


func _begin_paint(pos: Vector2) -> void:
	if active_tool == "":
		return
	var bread_rect: Rect2 = _get_bread_rect()
	if not bread_rect.has_point(pos):
		return
	_is_painting = true
	_last_stamp_pos = Vector2(-999, -999)
	if active_tool == "Acı Sos":
		_current_stroke = []
		sauce_strokes.append(_current_stroke)
		_add_sauce_point(pos, bread_rect)
	elif active_tool == "Tavuk" or active_tool == "Et":
		_try_drop_meat(pos, bread_rect)
	else:
		_try_stamp_item(pos, bread_rect)
	queue_redraw()


func _continue_paint(pos: Vector2) -> void:
	var bread_rect: Rect2 = _get_bread_rect()
	if not bread_rect.has_point(pos):
		return
	if active_tool == "Acı Sos":
		_add_sauce_point(pos, bread_rect)
	elif active_tool == "Tavuk" or active_tool == "Et":
		_try_drop_meat(pos, bread_rect)
	else:
		_try_stamp_item(pos, bread_rect)
	queue_redraw()


func _end_paint() -> void:
	if not _is_painting:
		return
	_is_painting = false
	# Rebind instead of clear() so the stroke stored in sauce_strokes stays visible!
	_current_stroke = []
	queue_redraw()


func _try_drop_meat(pos: Vector2, bread_rect: Rect2) -> void:
	if pos.distance_to(_last_stamp_pos) < MIN_STAMP_DISTANCE + 8.0:
		return
	var norm: Vector2 = (pos - bread_rect.position) / bread_rect.size
	norm.x = clampf(norm.x, 0.10, 0.90)
	norm.y = clampf(norm.y, 0.16, 0.84)
	_last_stamp_pos = pos
	var m_type: String = "beef" if active_tool == "Et" else "chicken"
	meat_requested_from_tray.emit(m_type, norm)


func _add_sauce_point(pos: Vector2, bread_rect: Rect2) -> void:
	if pos.distance_to(_last_stamp_pos) < 10.0:
		return
	var norm: Vector2 = (pos - bread_rect.position) / bread_rect.size
	norm.x = clampf(norm.x, 0.05, 0.95)
	norm.y = clampf(norm.y, 0.08, 0.92)
	_current_stroke.append(norm)
	_last_stamp_pos = pos
	var counts: Dictionary = get_topping_counts()
	topping_added.emit("Acı Sos", int(counts.get("Acı Sos", 1)))


func _try_stamp_item(pos: Vector2, bread_rect: Rect2) -> void:
	if pos.distance_to(_last_stamp_pos) < MIN_STAMP_DISTANCE:
		return
	var counts: Dictionary = get_topping_counts()
	var current_count: int = int(counts.get(active_tool, 0))
	if current_count >= MAX_STAMPS_PER_TOPPING:
		return
	var norm: Vector2 = (pos - bread_rect.position) / bread_rect.size
	norm.x = clampf(norm.x, 0.08, 0.92)
	norm.y = clampf(norm.y, 0.12, 0.88)
	placed_items.append({
		"type": active_tool,
		"pos": norm,
	})
	_last_stamp_pos = pos
	topping_added.emit(active_tool, current_count + 1)


func _meat_color(m_type: String, state: String) -> Color:
	if m_type == "beef":
		match state:
			"raw":
				return Color(0.68, 0.32, 0.28)
			"juicy":
				return Color(0.52, 0.26, 0.16)
			"crispy":
				return Color(0.36, 0.18, 0.11)
			"burned":
				return Color(0.14, 0.08, 0.06)
	match state:
		"raw":
			return Color(0.92, 0.72, 0.67)
		"juicy":
			return Color(0.84, 0.56, 0.29)
		"crispy":
			return Color(0.62, 0.34, 0.14)
		"burned":
			return Color(0.22, 0.13, 0.08)
	return Color(0.84, 0.56, 0.29)


func _draw_tool_shape(tool_name: String, center: Vector2, alpha: float = 1.0) -> void:
	match tool_name:
		"Tavuk":
			draw_rect(Rect2(center - Vector2(20, 7), Vector2(40, 14)), Color(0.76, 0.47, 0.21, alpha), true)
			draw_rect(Rect2(center - Vector2(20, 7), Vector2(40, 14)), Color(0.34, 0.18, 0.08, alpha), false, 1.4)
		"Et":
			draw_rect(Rect2(center - Vector2(20, 7), Vector2(40, 14)), Color(0.45, 0.22, 0.13, alpha), true)
			draw_rect(Rect2(center - Vector2(20, 7), Vector2(40, 14)), Color(0.20, 0.10, 0.06, alpha), false, 1.4)
		"Patates":
			var r := Rect2(center - Vector2(13, 3.5), Vector2(26, 7))
			draw_rect(r, Color(0.95, 0.76, 0.24, alpha), true)
			draw_rect(r, Color(0.62, 0.43, 0.10, alpha), false, 1.2)
		"Domates":
			draw_circle(center, 11.0, Color(0.84, 0.22, 0.18, alpha))
			draw_arc(center, 11.0, 0.0, TAU, 16, Color(0.48, 0.10, 0.08, alpha), 1.5)
			draw_circle(center, 6.0, Color(0.92, 0.44, 0.36, alpha * 0.5))
		"Turşu":
			draw_circle(center, 8.5, Color(0.42, 0.62, 0.24, alpha))
			draw_arc(center, 8.5, 0.0, TAU, 14, Color(0.22, 0.36, 0.12, alpha), 1.5)
		"Soğan":
			draw_arc(center, 10.0, 0.0, TAU, 16, Color(0.96, 0.93, 0.96, alpha), 2.5)
			draw_arc(center, 11.0, 0.0, TAU, 16, Color(0.56, 0.28, 0.46, alpha), 1.0)
		"Acı Sos":
			draw_circle(center, 5.0, Color(0.80, 0.14, 0.10, alpha))


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var pad: float = 8.0
	var board_rect := Rect2(pad, pad, w - pad * 2.0, h - pad * 2.0)

	draw_rect(Rect2(board_rect.position + Vector2(0, 4), board_rect.size), Color(0.18, 0.10, 0.05, 0.22), true)
	draw_rect(board_rect, Color(0.76, 0.58, 0.38), true)
	draw_rect(board_rect, Color(0.38, 0.24, 0.13), false, 3.0)

	for gi in range(1, 6):
		var gy: float = board_rect.position.y + board_rect.size.y * (float(gi) / 6.0)
		draw_line(
			Vector2(board_rect.position.x + 12.0, gy),
			Vector2(board_rect.end.x - 12.0, gy),
			Color(0.55, 0.38, 0.22, 0.28),
			1.5
		)

	var cx: float = w * 0.5
	var cy: float = h * 0.52
	var paper_w: float = minf(w * 0.78, 300.0)
	var paper_h: float = minf(h * 0.72, 140.0)
	var paper_rect := Rect2(cx - paper_w * 0.5, cy - paper_h * 0.5, paper_w, paper_h)
	draw_rect(paper_rect, Color(0.98, 0.96, 0.90), true)
	draw_rect(paper_rect, Color(0.72, 0.66, 0.55), false, 1.5)

	var bread_rect: Rect2 = _get_bread_rect()
	match bread_type:
		"Lavaş":
			draw_rect(bread_rect, Color(0.93, 0.82, 0.62), true)
			draw_rect(bread_rect, Color(0.66, 0.50, 0.29), false, 2.5)
			for sp in [Vector2(-48, -14), Vector2(36, 18), Vector2(-10, 26), Vector2(52, -20)]:
				draw_circle(Vector2(cx, cy) + sp, 5.0, Color(0.70, 0.46, 0.22, 0.35))
		"Ekmek":
			var ek_rect := Rect2(bread_rect.position.x, cy - bread_rect.size.y * 0.38, bread_rect.size.x, bread_rect.size.y * 0.76)
			draw_rect(ek_rect, Color(0.84, 0.60, 0.32), true)
			draw_rect(ek_rect, Color(0.50, 0.30, 0.14), false, 2.5)
			draw_rect(Rect2(ek_rect.position + Vector2(10, 12), ek_rect.size - Vector2(20, 24)), Color(0.97, 0.92, 0.79), true)
		_:
			var r: float = minf(bread_rect.size.x * 0.36, bread_rect.size.y * 0.54)
			draw_circle(Vector2(cx, cy), r, Color(0.86, 0.64, 0.36))
			draw_arc(Vector2(cx, cy), r, 0.0, TAU, 32, Color(0.50, 0.31, 0.15), 2.5)
			draw_circle(Vector2(cx, cy), r * 0.82, Color(0.96, 0.90, 0.76))

	# Meat slices dragged onto the bread
	for s in meat_items:
		var norm_p: Vector2 = s["pos"]
		var draw_p: Vector2 = bread_rect.position + norm_p * bread_rect.size
		var col: Color = _meat_color(str(s.get("meat_type", "chicken")), str(s.get("cook", "juicy")))
		var is_thick: bool = str(s.get("thickness", "thin")) == "thick"
		var sw: float = 48.0 if is_thick else 38.0
		var sh: float = 18.0 if is_thick else 12.0
		draw_rect(Rect2(draw_p - Vector2(sw * 0.5, sh * 0.5), Vector2(sw, sh)), col, true)
		draw_rect(Rect2(draw_p - Vector2(sw * 0.5, sh * 0.5), Vector2(sw, sh)), col.darkened(0.35), false, 1.5)

	# Placed toppings
	for item in placed_items:
		var norm_p: Vector2 = item["pos"]
		var draw_p: Vector2 = bread_rect.position + norm_p * bread_rect.size
		_draw_tool_shape(str(item["type"]), draw_p)

	# Sauce drizzle strokes
	for st in sauce_strokes:
		if st.size() < 2:
			continue
		var pts := PackedVector2Array()
		for np in st:
			pts.append(bread_rect.position + (np as Vector2) * bread_rect.size)
		draw_polyline(pts, Color(0.80, 0.14, 0.10, 0.92), 4.5)

	# Live preview ghost under pointer
	if active_tool != "" and _pointer_inside:
		_draw_tool_shape(active_tool, _pointer_pos, 0.65)

	if _wrap_flash > 0.0:
		draw_rect(board_rect, Color(1.0, 0.95, 0.80, _wrap_flash * 1.6), true)
