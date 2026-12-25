extends Control
class_name BreadTray
## Visual bread basket on the left side of the prep board (Lavas, Yarim Ekmek, Tombik).

signal bread_selected(bread_name: String)

const BREAD_ITEMS: Array[Dictionary] = [
	{"id": "Lavaş", "label": "Lavaş"},
	{"id": "Ekmek", "label": "Yarım"},
	{"id": "Tombik", "label": "Tombik"},
]

var selected_bread: String = ""
var _bread_textures: Dictionary = {}


func _ready() -> void:
	custom_minimum_size = Vector2(82, 180)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_textures()


func _load_textures() -> void:
	var paths: Dictionary = {
		"Lavaş": "res://assets/art/bread_lavas_closed.png",
		"Ekmek": "res://assets/art/bread_ekmek_closed.png",
		"Tombik": "res://assets/art/bread_tombik_closed.png",
	}
	for k in paths.keys():
		if ResourceLoader.exists(paths[k]):
			var res: Resource = load(paths[k])
			if res is Texture2D:
				_bread_textures[k] = res


func set_selected_bread(p_bread: String) -> void:
	selected_bread = p_bread
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	# Ignore emulated mouse events from touch on iOS so each tap fires once.
	var is_tap: bool = false
	var tap_pos: Vector2 = Vector2.ZERO
	if event is InputEventScreenTouch and event.pressed:
		is_tap = true
		tap_pos = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION:
		is_tap = true
		tap_pos = event.position
	if not is_tap:
		return
	accept_event()
	var slot_h: float = (size.y - 12.0) / float(BREAD_ITEMS.size())
	var idx: int = clampi(int((tap_pos.y - 6.0) / slot_h), 0, BREAD_ITEMS.size() - 1)
	var picked: String = str(BREAD_ITEMS[idx]["id"])
	selected_bread = picked
	bread_selected.emit(picked)
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y

	# Wooden bread basket frame
	draw_rect(Rect2(0, 0, w, h), Color(0.46, 0.30, 0.16), true)
	draw_rect(Rect2(4, 5, w - 8, h - 10), Color(0.88, 0.81, 0.68), true)
	draw_rect(Rect2(0, 0, w, h), Color(0.18, 0.11, 0.06), false, 2.5)

	var slot_h: float = (h - 12.0) / float(BREAD_ITEMS.size())
	var fnt: Font = ThemeDB.fallback_font
	for i in range(BREAD_ITEMS.size()):
		var item: Dictionary = BREAD_ITEMS[i]
		var sy: float = 6.0 + float(i) * slot_h
		var r := Rect2(6, sy + 2, w - 12, slot_h - 4)
		var is_sel: bool = selected_bread == str(item["id"])
		if is_sel:
			draw_rect(r, Color(0.96, 0.78, 0.32, 0.65), true)
			draw_rect(r, Color(0.80, 0.44, 0.08), false, 2.0)

		var cx: float = floor(w * 0.5)
		var cy: float = floor(sy + slot_h * 0.42)
		var b_id: String = str(item["id"])
		if _bread_textures.has(b_id):
			var tex: Texture2D = _bread_textures[b_id]
			var max_w: float = w - 18.0
			var max_h: float = slot_h - 20.0
			var tw: float = float(tex.get_width())
			var th: float = float(tex.get_height())
			var sc: float = minf(max_w / maxf(1.0, tw), max_h / maxf(1.0, th))
			var draw_sz := Vector2(tw * sc, th * sc)
			draw_texture_rect(tex, Rect2(Vector2(cx, cy) - draw_sz * 0.5, draw_sz), false)
		else:
			match b_id:
				"Lavaş":
					draw_rect(Rect2(cx - 22, cy - 8, 44, 10), Color(0.90, 0.78, 0.56), true)
				"Ekmek":
					draw_rect(Rect2(cx - 23, cy - 10, 46, 18), Color(0.80, 0.54, 0.26), true)
				_:
					draw_circle(Vector2(cx, cy - 1), 15.0, Color(0.84, 0.60, 0.30))

		draw_string(fnt, Vector2(6, sy + slot_h - 6), str(item["label"]), HORIZONTAL_ALIGNMENT_CENTER, w - 12, 9, Color(0.16, 0.10, 0.06))
