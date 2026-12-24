extends RefCounted
class_name EsnafTheme
## Builds a cohesive warm flat neighborhood doner-shop UI theme (no default gray widgets).

const CREAM := Color(0.96, 0.92, 0.84)
const PARCHMENT := Color(0.93, 0.87, 0.75)
const WOOD_DARK := Color(0.24, 0.14, 0.08)
const WOOD_MID := Color(0.39, 0.24, 0.14)
const TERRACOTTA := Color(0.68, 0.26, 0.15)
const TERRACOTTA_DARK := Color(0.50, 0.18, 0.10)
const MUSTARD := Color(0.84, 0.60, 0.18)
const OLIVE := Color(0.35, 0.48, 0.26)
const INK := Color(0.18, 0.11, 0.07)


static func make_box(bg: Color, border: Color, border_w: int = 2, radius: int = 4, pad_h: int = 12, pad_v: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


static func build_theme() -> Theme:
	var t := Theme.new()

	# Panels
	t.set_stylebox("panel", "PanelContainer", make_box(Color(CREAM.r, CREAM.g, CREAM.b, 0.94), WOOD_DARK, 2, 4, 14, 10))

	# Buttons (warm parchment normal, mustard pressed/active, crisp dark border)
	t.set_stylebox("normal", "Button", make_box(PARCHMENT, WOOD_MID, 2, 4, 12, 8))
	t.set_stylebox("hover", "Button", make_box(Color(0.97, 0.91, 0.80), WOOD_DARK, 2, 4, 12, 8))
	t.set_stylebox("pressed", "Button", make_box(MUSTARD, WOOD_DARK, 2, 4, 12, 8))
	t.set_stylebox("focus", "Button", make_box(PARCHMENT, TERRACOTTA, 2, 4, 12, 8))
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", WOOD_DARK)

	# Labels
	t.set_color("font_color", "Label", INK)

	# Patience progress bar
	t.set_stylebox("background", "ProgressBar", make_box(Color(0.84, 0.77, 0.65), WOOD_DARK, 2, 3, 0, 0))
	t.set_stylebox("fill", "ProgressBar", make_box(OLIVE, WOOD_DARK, 0, 2, 0, 0))

	return t


static func style_primary_action(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", make_box(TERRACOTTA, WOOD_DARK, 2, 4, 16, 10))
	btn.add_theme_stylebox_override("hover", make_box(TERRACOTTA.lightened(0.08), WOOD_DARK, 2, 4, 16, 10))
	btn.add_theme_stylebox_override("pressed", make_box(TERRACOTTA_DARK, WOOD_DARK, 2, 4, 16, 10))
	btn.add_theme_color_override("font_color", CREAM)
	btn.add_theme_color_override("font_hover_color", CREAM)
	btn.add_theme_color_override("font_pressed_color", CREAM)
