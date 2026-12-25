extends Control
class_name IngredientBin
## Chunky pixel-art FULL stainless pans (Patates/Tursu/Domates/Soğan) & sauce bottles (Ketcap/Mayonez/Glass Aci Sos).

signal bin_selected(ingredient_name: String)

@export var ingredient_name: String = "Patates"
var is_selected: bool = false
var unit_cost: int = 2


func _ready() -> void:
	custom_minimum_size = Vector2(62, 74)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "%s (%d TL)" % [ingredient_name, unit_cost]


func set_selected(selected: bool) -> void:
	is_selected = selected
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	# Prevent iOS double-fire (ScreenTouch + emulated MouseButton toggling item right back off!)
	if event is InputEventScreenTouch and event.pressed:
		accept_event()
		bin_selected.emit(ingredient_name)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION:
		accept_event()
		bin_selected.emit(ingredient_name)


func _draw_pixel_rect(x: float, y: float, w: float, h: float, col: Color, outline: bool = false) -> void:
	var r := Rect2(floor(x), floor(y), floor(w), floor(h))
	draw_rect(r, col, true)
	if outline:
		draw_rect(r, Color(0.14, 0.09, 0.06), false, 1.5)


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var cx: float = floor(w * 0.5)
	var bg_col: Color = Color(0.95, 0.80, 0.42) if is_selected else Color(0.86, 0.80, 0.68)
	var border_col: Color = Color(0.80, 0.40, 0.08) if is_selected else Color(0.18, 0.11, 0.06)

	# Crisp pixel-art square outer cell
	draw_rect(Rect2(1, 1, w - 2, h - 2), bg_col, true)
	draw_rect(Rect2(1, 1, w - 2, h - 2), border_col, false, 3.0 if is_selected else 2.0)

	if ingredient_name == "Acı Sos":
		# Classic glass Coca-Cola-style curved waist bottle + flame icon!
		var glass_dark := Color(0.46, 0.10, 0.08)
		var glass_mid := Color(0.76, 0.18, 0.10)
		var glass_hi := Color(0.96, 0.68, 0.48, 0.72)
		# Bottle cap
		_draw_pixel_rect(cx - 5, 6, 10, 4, Color(0.22, 0.18, 0.14), true)
		# Slim neck
		_draw_pixel_rect(cx - 4, 10, 8, 9, glass_mid, true)
		# Flared upper shoulder
		_draw_pixel_rect(cx - 10, 18, 20, 8, glass_mid, true)
		# Pinched Coca-Cola waist
		_draw_pixel_rect(cx - 8, 26, 16, 10, glass_dark, true)
		# Wide bottom skirt
		_draw_pixel_rect(cx - 11, 36, 22, 11, glass_mid, true)
		# Glass shine pixels
		_draw_pixel_rect(cx - 8, 20, 3, 6, glass_hi)
		_draw_pixel_rect(cx - 8, 38, 3, 7, glass_hi)
		# Pixel FLAME icon on the waist label!
		_draw_pixel_rect(cx - 6, 27, 12, 8, Color(0.98, 0.90, 0.72))
		_draw_pixel_rect(cx - 2, 28, 4, 6, Color(0.94, 0.36, 0.08))
		_draw_pixel_rect(cx - 3, 30, 6, 4, Color(0.98, 0.68, 0.12))
		_draw_pixel_rect(cx - 1, 31, 2, 3, Color(1.0, 0.94, 0.56))
	elif ingredient_name == "Ketçap" or ingredient_name == "Mayonez":
		var is_ketchup: bool = ingredient_name == "Ketçap"
		var body_col: Color = Color(0.80, 0.16, 0.14) if is_ketchup else Color(0.97, 0.95, 0.86)
		var label_col: Color = Color(0.98, 0.92, 0.78) if is_ketchup else Color(0.88, 0.74, 0.32)
		# Squeeze nozzle
		_draw_pixel_rect(cx - 2, 6, 4, 7, body_col, true)
		# Screw cap
		_draw_pixel_rect(cx - 6, 13, 12, 5, Color(0.94, 0.88, 0.76) if is_ketchup else Color(0.24, 0.42, 0.68), true)
		# Chunky squeeze body
		_draw_pixel_rect(cx - 11, 18, 22, 29, body_col, true)
		_draw_pixel_rect(cx - 9, 27, 18, 10, label_col)
		# Small crisp dot icon
		_draw_pixel_rect(cx - 3, 30, 6, 4, Color(0.76, 0.14, 0.12) if is_ketchup else Color(0.92, 0.82, 0.48))
	else:
		# FULL edge-to-edge stainless steel gastronorm pan!
		var inner := Rect2(5, 5, w - 10, h - 22)
		draw_rect(inner, Color(0.26, 0.22, 0.18), true)
		draw_rect(inner, Color(0.56, 0.54, 0.50), false, 2.0)

		var ix: float = inner.position.x + 1.0
		var iy: float = inner.position.y + 1.0
		var iw: float = inner.size.x - 2.0
		var ih: float = inner.size.y - 2.0

		match ingredient_name:
			"Patates":
				# Packed golden textured pixel fries with toasted ends & salt specks!
				draw_rect(Rect2(ix, iy, iw, ih), Color(0.70, 0.44, 0.12), true)
				for row in range(6):
					for col_i in range(3):
						var fx: float = clampf(ix + float(col_i) * (iw / 3.0) + (2.0 if row % 2 == 0 else -1.0), ix, ix + iw - 15)
						var fy: float = iy + float(row) * (ih / 6.0)
						var fcol: Color = Color(0.98, 0.80, 0.24) if (row + col_i) % 2 == 0 else Color(0.90, 0.68, 0.16)
						_draw_pixel_rect(fx, fy, 16, 6, fcol, true)
						# Toasted end + butter highlight + salt dot
						_draw_pixel_rect(fx + 1, fy + 1, 3, 4, Color(0.74, 0.44, 0.10))
						_draw_pixel_rect(fx + 4, fy + 1, 9, 1, Color(1.0, 0.92, 0.56))
						if (row + col_i) % 2 == 0:
							_draw_pixel_rect(fx + 8, fy + 3, 1, 1, Color(1.0, 0.98, 0.94))
			"Turşu":
				# Packed overlapping green pickle chips edge-to-edge!
				draw_rect(Rect2(ix, iy, iw, ih), Color(0.24, 0.40, 0.14), true)
				for row in range(4):
					for col_i in range(4):
						var px: float = ix + 2.0 + float(col_i) * ((iw - 12.0) / 3.0)
						var py: float = iy + 2.0 + float(row) * ((ih - 10.0) / 3.0)
						_draw_pixel_rect(px, py, 12, 10, Color(0.46, 0.68, 0.26), true)
						_draw_pixel_rect(px + 3, py + 3, 6, 4, Color(0.62, 0.80, 0.40))
			"Domates":
				# Full bright red layered tomato slices!
				draw_rect(Rect2(ix, iy, iw, ih), Color(0.58, 0.14, 0.12), true)
				for row in range(3):
					for col_i in range(3):
						var dx: float = ix + 1.0 + float(col_i) * ((iw - 14.0) / 2.0)
						var dy: float = iy + 1.0 + float(row) * ((ih - 12.0) / 2.0)
						_draw_pixel_rect(dx, dy, 15, 13, Color(0.86, 0.22, 0.18), true)
						_draw_pixel_rect(dx + 3, dy + 3, 9, 7, Color(0.95, 0.46, 0.36))
			"Soğan":
				# Crescent sliced white/purple onion arcs (NOT sushi!)
				draw_rect(Rect2(ix, iy, iw, ih), Color(0.68, 0.60, 0.66), true)
				for row in range(3):
					for col_i in range(3):
						var ox: float = ix + 9.0 + float(col_i) * ((iw - 18.0) / 2.0)
						var oy: float = iy + 11.0 + float(row) * ((ih - 18.0) / 2.0)
						draw_arc(Vector2(ox, oy), 8.0, PI * 0.15, PI * 0.95, 10, Color(0.97, 0.96, 0.98), 3.0)
						draw_arc(Vector2(ox, oy), 9.5, PI * 0.15, PI * 0.95, 10, Color(0.56, 0.28, 0.48), 1.2)

	var fnt: Font = ThemeDB.fallback_font
	var short_name: String = ingredient_name.substr(0, 6)
	var txt: String = "%s %d₺" % [short_name, unit_cost]
	draw_string(fnt, Vector2(2, h - 5), txt, HORIZONTAL_ALIGNMENT_CENTER, w - 4, 9, Color(0.14, 0.09, 0.06))
