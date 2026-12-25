extends Control
class_name PrepBoard
## Pixel-art interactive cutting board: drag toppings, shaved meat, and 3 sauces (Ketcap, Mayonez, Aci Sos).

signal topping_added(topping_name: String, total_count: int)
signal meat_requested_from_tray(meat_type: String, norm_pos: Vector2)

const MIN_STAMP_DISTANCE: float = 38.0
const MAX_STAMPS_PER_TOPPING: int = 10
const SAUCE_COLORS: Dictionary = {
	"Ketçap": Color(0.82, 0.14, 0.12, 0.94),
	"Mayonez": Color(0.97, 0.95, 0.84, 0.95),
	"Acı Sos": Color(0.92, 0.28, 0.06, 0.95),
}

var bread_type: String = "" # "" means empty board until player picks bread from BreadTray!
var double_lavas: bool = false
var active_tool: String = ""
var meat_items: Array[Dictionary] = []
var placed_items: Array[Dictionary] = []
# Array of { "type": String, "pts": Array[Vector2] }
var sauce_strokes: Array[Dictionary] = []
var hygiene_level: float = 85.0

var _is_painting: bool = false
var _last_stamp_pos: Vector2 = Vector2(-999, -999)
var _pointer_pos: Vector2 = Vector2(-999, -999)
var _pointer_inside: bool = false
var _current_stroke_pts: Array[Vector2] = []
var _wrap_flash: float = 0.0
var _bread_textures: Dictionary = {}
var _topping_textures: Dictionary = {}


func _ready() -> void:
	custom_minimum_size = Vector2(240, 130)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var paths: Dictionary = {
		"Lavaş": "res://assets/art/bread_lavas_open.png",
		"Ekmek": "res://assets/art/bread_ekmek_open.png",
		"Tombik": "res://assets/art/bread_tombik_open.png",
	}
	for k in paths.keys():
		if ResourceLoader.exists(paths[k]):
			var res: Resource = load(paths[k])
			if res is Texture2D:
				_bread_textures[k] = res
	var t_paths: Dictionary = {
		"Domates": "res://assets/art/topping_domates.png",
	}
	for tk in t_paths.keys():
		if ResourceLoader.exists(t_paths[tk]):
			var tres: Resource = load(t_paths[tk])
			if tres is Texture2D:
				_topping_textures[tk] = tres


func set_bread(p_bread: String) -> void:
	bread_type = p_bread
	queue_redraw()


func set_active_tool(p_tool: String) -> void:
	active_tool = p_tool
	_is_painting = false
	_current_stroke_pts = []
	queue_redraw()


func set_hygiene_level(h: float) -> void:
	hygiene_level = clampf(h, 0.0, 100.0)
	queue_redraw()


func set_double_lavas(enabled: bool) -> void:
	double_lavas = enabled and bread_type == "Lavaş"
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
	_current_stroke_pts = []
	_is_painting = false
	double_lavas = false
	queue_redraw()


func get_meat_slices() -> Array[Dictionary]:
	return meat_items.duplicate(true)


func get_topping_counts() -> Dictionary:
	var counts: Dictionary = {}
	for item in placed_items:
		var t: String = str(item["type"])
		counts[t] = int(counts.get(t, 0)) + 1
	for st in sauce_strokes:
		var s_type: String = str(st["type"])
		var pts: Array = st["pts"]
		var score: int = maxi(1, int(floor(float(pts.size()) / 4.0)))
		counts[s_type] = mini(MAX_STAMPS_PER_TOPPING, int(counts.get(s_type, 0)) + score)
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
	var cx: float = floor(w * 0.5)
	var cy: float = floor(h * 0.52)
	var board_w: float = w - 24.0
	var board_h: float = h - 20.0
	if bread_type != "" and _bread_textures.has(bread_type):
		var btex: Texture2D = _bread_textures[bread_type]
		var tw: float = float(btex.get_width())
		var th: float = float(btex.get_height())
		var sc: float = minf(board_w / maxf(1.0, tw), board_h / maxf(1.0, th))
		var bsz := Vector2(floor(tw * sc), floor(th * sc))
		return Rect2(Vector2(cx, cy) - bsz * 0.5, bsz)
	return Rect2(floor(cx - 100), floor(cy - 55), 200, 110)


func _gui_input(event: InputEvent) -> void:
	# Ignore emulated mouse events generated from touch on iOS to prevent double-stamping.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		_pointer_pos = event.position
		_pointer_inside = true
		if event.pressed:
			_begin_paint(event.position)
		else:
			_end_paint()
	elif event is InputEventMouseMotion:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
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


func _is_sauce(tool_name: String) -> bool:
	return SAUCE_COLORS.has(tool_name)


const BREAD_POLYGONS: Dictionary = {
	# Normalized 0..1 polygons traced directly from the user's red outlines inside each opened bread sprite.
	"Ekmek": [
		Vector2(0.19, 0.72), Vector2(0.24, 0.62), Vector2(0.35, 0.54),
		Vector2(0.49, 0.45), Vector2(0.64, 0.37), Vector2(0.81, 0.36),
		Vector2(0.87, 0.42), Vector2(0.85, 0.54), Vector2(0.74, 0.65),
		Vector2(0.57, 0.74), Vector2(0.39, 0.80), Vector2(0.24, 0.78),
	],
	"Tombik": [
		Vector2(0.16, 0.56), Vector2(0.28, 0.46), Vector2(0.44, 0.37),
		Vector2(0.60, 0.36), Vector2(0.77, 0.40), Vector2(0.84, 0.46),
		Vector2(0.83, 0.56), Vector2(0.72, 0.64), Vector2(0.54, 0.70),
		Vector2(0.36, 0.70), Vector2(0.21, 0.64),
	],
	"Lavaş": [
		Vector2(0.08, 0.48), Vector2(0.18, 0.25), Vector2(0.32, 0.14),
		Vector2(0.68, 0.14), Vector2(0.84, 0.24), Vector2(0.92, 0.46),
		Vector2(0.90, 0.66), Vector2(0.76, 0.84), Vector2(0.50, 0.90),
		Vector2(0.24, 0.84), Vector2(0.10, 0.66),
	],
}


func _is_inside_bread(pos: Vector2, bread_rect: Rect2) -> bool:
	var n: Vector2 = (pos - bread_rect.position) / bread_rect.size
	if BREAD_POLYGONS.has(bread_type):
		var poly := PackedVector2Array(BREAD_POLYGONS[bread_type])
		return Geometry2D.is_point_in_polygon(n, poly)
	return bread_rect.has_point(pos)


func _begin_paint(pos: Vector2) -> void:
	if active_tool == "" or bread_type == "":
		return
	var bread_rect: Rect2 = _get_bread_rect()
	if not _is_inside_bread(pos, bread_rect):
		return
	_is_painting = true
	_last_stamp_pos = Vector2(-999, -999)
	if _is_sauce(active_tool):
		_current_stroke_pts = []
		sauce_strokes.append({"type": active_tool, "pts": _current_stroke_pts})
		_add_sauce_point(pos, bread_rect)
	elif active_tool == "Tavuk" or active_tool == "Et":
		_try_drop_meat(pos, bread_rect)
	else:
		_try_stamp_item(pos, bread_rect)
	queue_redraw()


func _continue_paint(pos: Vector2) -> void:
	var bread_rect: Rect2 = _get_bread_rect()
	if not _is_inside_bread(pos, bread_rect):
		# End active sauce stroke cleanly when leaving the bread crumb so no straight jump lines appear!
		if _is_sauce(active_tool):
			_current_stroke_pts = []
		return
	if _is_sauce(active_tool):
		if _current_stroke_pts.is_empty():
			_current_stroke_pts = []
			sauce_strokes.append({"type": active_tool, "pts": _current_stroke_pts})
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
	_current_stroke_pts = []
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
	if pos.distance_to(_last_stamp_pos) < 9.0:
		return
	var norm: Vector2 = (pos - bread_rect.position) / bread_rect.size
	_current_stroke_pts.append(norm)
	_last_stamp_pos = pos
	var counts: Dictionary = get_topping_counts()
	topping_added.emit(active_tool, int(counts.get(active_tool, 1)))


func _try_stamp_item(pos: Vector2, bread_rect: Rect2) -> void:
	if pos.distance_to(_last_stamp_pos) < MIN_STAMP_DISTANCE:
		return
	var counts: Dictionary = get_topping_counts()
	var current_count: int = int(counts.get(active_tool, 0))
	if current_count >= MAX_STAMPS_PER_TOPPING:
		return
	var norm: Vector2 = (pos - bread_rect.position) / bread_rect.size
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


func _draw_pixel_meat_strip(center: Vector2, base_col: Color, sw: float, sh: float, alpha: float = 1.0) -> void:
	var x: float = floor(center.x - sw * 0.5)
	var y: float = floor(center.y - sh * 0.5)
	var outline := Color(0.16, 0.09, 0.05, alpha)
	var edge_col: Color = base_col.darkened(0.28)
	edge_col.a = alpha
	var inner_col: Color = base_col.lightened(0.15)
	inner_col.a = alpha
	var mid_col: Color = base_col
	mid_col.a = alpha
	# Stepped curled pixel-art shaved doner ribbon
	draw_rect(Rect2(x - 1, y + 2, floor(sw * 0.36) + 2, sh - 2), outline, true)
	draw_rect(Rect2(x + floor(sw * 0.28) - 1, y, floor(sw * 0.44) + 2, sh - 1), outline, true)
	draw_rect(Rect2(x + floor(sw * 0.64) - 1, y + 2, floor(sw * 0.36) + 2, sh - 2), outline, true)
	draw_rect(Rect2(x, y + 3, floor(sw * 0.36), sh - 4), edge_col, true)
	draw_rect(Rect2(x + floor(sw * 0.28), y + 1, floor(sw * 0.44), sh - 3), inner_col, true)
	draw_rect(Rect2(x + floor(sw * 0.64), y + 3, floor(sw * 0.36), sh - 4), mid_col, true)
	# Tiny crispy sear dot
	draw_rect(Rect2(x + floor(sw * 0.44), y + 2, 3, 2), edge_col, true)


func _draw_tool_shape(tool_name: String, center: Vector2, alpha: float = 1.0) -> void:
	var x: float = floor(center.x)
	var y: float = floor(center.y)
	if SAUCE_COLORS.has(tool_name):
		var sc: Color = SAUCE_COLORS[tool_name]
		sc.a = alpha
		draw_rect(Rect2(x - 4, y - 4, 8, 8), sc, true)
		return
	if _topping_textures.has(tool_name):
		var ttex: Texture2D = _topping_textures[tool_name]
		var tsz := Vector2(46, 46)
		draw_texture_rect(ttex, Rect2(Vector2(x, y) - tsz * 0.5, tsz), false, Color(1, 1, 1, alpha))
		return
	match tool_name:
		"Tavuk":
			_draw_pixel_meat_strip(Vector2(x, y), Color(0.76, 0.47, 0.21), 50.0, 16.0, alpha)
		"Et":
			_draw_pixel_meat_strip(Vector2(x, y), Color(0.45, 0.22, 0.13), 50.0, 16.0, alpha)
		"Patates":
			# Textured crispy pixel-art French fry (golden body, toasted ends, highlight & salt!)
			draw_rect(Rect2(x - 20, y - 4, 40, 9), Color(0.24, 0.14, 0.05, alpha), true)
			draw_rect(Rect2(x - 19, y - 3, 38, 7), Color(0.95, 0.76, 0.22, alpha), true)
			draw_rect(Rect2(x - 19, y - 3, 5, 7), Color(0.76, 0.46, 0.12, alpha), true)
			draw_rect(Rect2(x + 14, y - 3, 5, 7), Color(0.76, 0.46, 0.12, alpha), true)
			draw_rect(Rect2(x - 14, y - 3, 28, 2), Color(1.0, 0.90, 0.48, alpha), true)
			draw_rect(Rect2(x - 8, y + 1, 16, 2), Color(0.84, 0.58, 0.12, alpha), true)
			draw_rect(Rect2(x - 6, y - 2, 2, 2), Color(0.99, 0.97, 0.92, alpha), true)
			draw_rect(Rect2(x + 5, y, 2, 2), Color(0.99, 0.97, 0.92, alpha), true)
		"Domates":
			draw_circle(Vector2(x, y), 18.0, Color(0.84, 0.22, 0.16, alpha))
			draw_arc(Vector2(x, y), 18.0, 0.0, TAU, 16, Color(0.42, 0.09, 0.07, alpha), 1.8)
			draw_circle(Vector2(x, y), 11.0, Color(0.95, 0.44, 0.34, alpha * 0.85))
			draw_circle(Vector2(x - 5, y - 3), 1.8, Color(0.98, 0.84, 0.56, alpha))
			draw_circle(Vector2(x + 5, y + 3), 1.8, Color(0.98, 0.84, 0.56, alpha))
		"Turşu":
			draw_circle(Vector2(x, y), 13.0, Color(0.40, 0.62, 0.22, alpha))
			draw_arc(Vector2(x, y), 13.0, 0.0, TAU, 16, Color(0.18, 0.34, 0.10, alpha), 1.8)
			draw_circle(Vector2(x, y), 7.5, Color(0.62, 0.80, 0.38, alpha * 0.9))
		"Soğan":
			draw_arc(Vector2(x, y), 14.0, PI * 0.12, PI * 0.96, 12, Color(0.97, 0.95, 0.98, alpha), 4.0)
			draw_arc(Vector2(x, y), 16.0, PI * 0.12, PI * 0.96, 12, Color(0.56, 0.28, 0.48, alpha), 1.6)


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var pad: float = 6.0
	var board_rect := Rect2(pad, pad, w - pad * 2.0, h - pad * 2.0)

	# Pixel-art oak board
	draw_rect(board_rect, Color(0.72, 0.52, 0.32), true)
	draw_rect(board_rect, Color(0.18, 0.11, 0.06), false, 3.0)

	for gi in range(1, 6):
		var gy: float = floor(board_rect.position.y + board_rect.size.y * (float(gi) / 6.0))
		draw_rect(Rect2(board_rect.position.x + 8.0, gy, board_rect.size.x - 16.0, 2.0), Color(0.50, 0.34, 0.18, 0.30), true)

	# Visible progressive mess: grease puddles, sauce specks, and crumbs scaled by hygiene!
	var dirt: float = 100.0 - hygiene_level
	var stain_count: int = int(floor(dirt / 9.0))
	var stain_spots: Array[Vector2] = [
		Vector2(0.10, 0.20), Vector2(0.88, 0.22), Vector2(0.08, 0.78),
		Vector2(0.90, 0.80), Vector2(0.24, 0.88), Vector2(0.76, 0.14),
		Vector2(0.48, 0.91), Vector2(0.16, 0.46), Vector2(0.84, 0.52),
		Vector2(0.34, 0.12), Vector2(0.64, 0.86),
	]
	for sti in range(mini(stain_count, stain_spots.size())):
		var sp: Vector2 = board_rect.position + stain_spots[sti] * board_rect.size
		if sti % 3 == 0:
			# Oily grease puddle
			draw_circle(sp, 12.0, Color(0.38, 0.22, 0.06, 0.42))
			draw_circle(sp + Vector2(9, 4), 7.0, Color(0.30, 0.16, 0.04, 0.34))
		elif sti % 3 == 1:
			# Sauce splatter drip
			draw_circle(sp, 6.0, Color(0.72, 0.18, 0.10, 0.45))
			draw_circle(sp + Vector2(-7, 5), 3.0, Color(0.72, 0.18, 0.10, 0.38))
		else:
			# Scattered bread crumbs
			draw_rect(Rect2(floor(sp.x), floor(sp.y), 4, 4), Color(0.88, 0.74, 0.46, 0.75), true)
			draw_rect(Rect2(floor(sp.x + 7), floor(sp.y - 3), 3, 3), Color(0.80, 0.64, 0.38, 0.70), true)

	var cx: float = floor(w * 0.5)
	var cy: float = floor(h * 0.52)
	var bread_rect: Rect2 = _get_bread_rect()
	if bread_type == "":
		draw_string(ThemeDB.fallback_font, Vector2(board_rect.position.x + 8, cy + 4), "Soldan ekmek seç", HORIZONTAL_ALIGNMENT_CENTER, board_rect.size.x - 16, 13, Color(0.28, 0.18, 0.10))
		return
	if _bread_textures.has(bread_type):
		if double_lavas and bread_type == "Lavaş":
			# Subtle second flatbread peek offset beneath the top lavas
			draw_texture_rect(_bread_textures[bread_type], Rect2(bread_rect.position + Vector2(8, 6), bread_rect.size), false, Color(0.92, 0.85, 0.72, 0.92))
		draw_texture_rect(_bread_textures[bread_type], bread_rect, false)
	else:
		match bread_type:
			"Lavaş":
				draw_rect(bread_rect, Color(0.92, 0.80, 0.58), true)
			"Ekmek":
				draw_rect(bread_rect, Color(0.82, 0.58, 0.30), true)
			_:
				draw_rect(bread_rect, Color(0.84, 0.62, 0.34), true)

	for s in meat_items:
		var norm_p: Vector2 = s["pos"]
		var draw_p: Vector2 = bread_rect.position + norm_p * bread_rect.size
		var col: Color = _meat_color(str(s.get("meat_type", "chicken")), str(s.get("cook", "juicy")))
		var is_thick: bool = str(s.get("thickness", "thin")) == "thick"
		_draw_pixel_meat_strip(draw_p, col, 56.0 if is_thick else 46.0, 18.0 if is_thick else 13.0)

	for item in placed_items:
		var norm_p: Vector2 = item["pos"]
		_draw_tool_shape(str(item["type"]), bread_rect.position + norm_p * bread_rect.size)

	# Realistic glossy squeezed sauce beads with subtle shadow & specular highlight!
	for st in sauce_strokes:
		var pts_arr: Array = st["pts"]
		if pts_arr.is_empty():
			continue
		var s_col: Color = SAUCE_COLORS.get(str(st["type"]), Color(0.80, 0.14, 0.10))
		var rim_col: Color = s_col.darkened(0.35)
		var hi_col: Color = s_col.lightened(0.45)
		hi_col.a = 0.72
		for pi in range(pts_arr.size()):
			var p: Vector2 = bread_rect.position + (pts_arr[pi] as Vector2) * bread_rect.size
			var rad: float = 4.6 + float(pi % 3) * 0.9
			# Soft drop outline + creamy squeeze bead + tiny highlight dot
			draw_circle(p + Vector2(0.8, 1.2), rad + 0.8, rim_col)
			draw_circle(p, rad, s_col)
			draw_circle(p + Vector2(-1.4, -1.6), maxf(1.2, rad * 0.32), hi_col)

	if active_tool != "" and _pointer_inside:
		_draw_tool_shape(active_tool, _pointer_pos, 0.72)

	if _wrap_flash > 0.0:
		draw_rect(board_rect, Color(1.0, 0.95, 0.80, _wrap_flash * 1.6), true)
