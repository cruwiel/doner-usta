extends Control
class_name DrinkFridge
## Visual mini beverage fridge with 4 shelves (Ayran, Salgam, Kola, Gazoz) and tight labels right underneath.

signal drink_selected(drink_name: String)

const SHELVES: Array[Dictionary] = [
	{"name": "Ayran", "cost": 8, "color": Color(0.95, 0.97, 0.99), "accent": Color(0.24, 0.52, 0.80)},
	{"name": "Şalgam", "cost": 9, "color": Color(0.46, 0.12, 0.24), "accent": Color(0.84, 0.24, 0.36)},
	{"name": "Kola", "cost": 12, "color": Color(0.22, 0.10, 0.08), "accent": Color(0.82, 0.16, 0.14)},
	{"name": "Gazoz", "cost": 9, "color": Color(0.76, 0.92, 0.84), "accent": Color(0.20, 0.58, 0.34)},
]

var selected_drink: String = ""


func _ready() -> void:
	custom_minimum_size = Vector2(82, 180)
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_selected_drink(drink_name: String) -> void:
	selected_drink = drink_name
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	# Prevent iOS double-fire (ScreenTouch + emulated MouseButton immediately deselecting the drink!)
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
	var shelf_h: float = (size.y - 12.0) / float(SHELVES.size())
	var idx: int = clampi(int((tap_pos.y - 6.0) / shelf_h), 0, SHELVES.size() - 1)
	var picked: String = str(SHELVES[idx]["name"])
	selected_drink = "" if selected_drink == picked else picked
	drink_selected.emit(selected_drink)
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y

	draw_rect(Rect2(0, 0, w, h), Color(0.30, 0.34, 0.38), true)
	draw_rect(Rect2(4, 5, w - 8, h - 10), Color(0.82, 0.90, 0.94), true)
	draw_rect(Rect2(0, 0, w, h), Color(0.14, 0.17, 0.20), false, 2.5)

	var shelf_h: float = (h - 12.0) / float(SHELVES.size())
	var fnt: Font = ThemeDB.fallback_font
	for i in range(SHELVES.size()):
		var sh: Dictionary = SHELVES[i]
		var sy: float = 6.0 + float(i) * shelf_h
		var shelf_rect := Rect2(6, sy + 1, w - 12, shelf_h - 2)
		var is_sel: bool = selected_drink == str(sh["name"])

		if is_sel:
			draw_rect(shelf_rect, Color(0.96, 0.78, 0.32, 0.60), true)
			draw_rect(shelf_rect, Color(0.80, 0.48, 0.10), false, 2.0)

		# Shelf metal strip right beneath the bottles & above label
		var label_band_y: float = sy + shelf_h - 12.0
		draw_rect(Rect2(6, label_band_y, w - 12, 11), Color(0.24, 0.28, 0.32), true)
		draw_string(fnt, Vector2(6, label_band_y + 9), str(sh["name"]), HORIZONTAL_ALIGNMENT_CENTER, w - 12, 9, Color(0.96, 0.95, 0.90))

		# 2 chunky bottles sitting tightly right above the label band!
		var bot_h: float = maxf(14.0, minf(22.0, shelf_h - 18.0))
		var by: float = floor(label_band_y - bot_h - 1.0)
		for bi in range(2):
			var bx: float = floor(w * 0.5 - 18.0 + float(bi) * 20.0)
			draw_rect(Rect2(bx, by, 14, bot_h), sh["color"], true)
			draw_rect(Rect2(bx, by + floor(bot_h * 0.32), 14, 6), sh["accent"], true)
			draw_rect(Rect2(bx, by, 14, bot_h), Color(0.14, 0.16, 0.18), false, 1.2)
