extends RefCounted
class_name EsnafTheme
## Crisp retro pixel-art inspired flat neighborhood shop UI theme (sharp 0px corners, chunky borders).

const CREAM := Color(0.95, 0.90, 0.80)
const PARCHMENT := Color(0.91, 0.84, 0.70)
const WOOD_DARK := Color(0.18, 0.11, 0.06)
const WOOD_MID := Color(0.35, 0.22, 0.12)
const TERRACOTTA := Color(0.72, 0.25, 0.14)
const TERRACOTTA_DARK := Color(0.48, 0.16, 0.09)
const MUSTARD := Color(0.88, 0.62, 0.16)
const OLIVE := Color(0.34, 0.50, 0.24)
const INK := Color(0.14, 0.09, 0.06)


static func make_box(bg: Color, border: Color, border_w: int = 3, pad_h: int = 10, pad_v: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	# Sharp 0px corners for crisp pixel-art aesthetic
	sb.set_corner_radius_all(0)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


static func build_theme() -> Theme:
	var t := Theme.new()

	t.set_stylebox("panel", "PanelContainer", make_box(Color(CREAM.r, CREAM.g, CREAM.b, 0.84), WOOD_DARK, 3, 12, 8))

	t.set_stylebox("normal", "Button", make_box(PARCHMENT, WOOD_DARK, 2, 10, 6))
	t.set_stylebox("hover", "Button", make_box(Color(0.97, 0.92, 0.78), WOOD_DARK, 2, 10, 6))
	t.set_stylebox("pressed", "Button", make_box(MUSTARD, WOOD_DARK, 3, 10, 6))
	t.set_stylebox("focus", "Button", make_box(PARCHMENT, TERRACOTTA, 2, 10, 6))
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", WOOD_DARK)

	t.set_color("font_color", "Label", INK)

	t.set_stylebox("background", "ProgressBar", make_box(Color(0.80, 0.72, 0.60), WOOD_DARK, 2, 0, 0))
	t.set_stylebox("fill", "ProgressBar", make_box(OLIVE, WOOD_DARK, 0, 0, 0))

	return t


static func style_primary_action(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", make_box(TERRACOTTA, WOOD_DARK, 3, 14, 8))
	btn.add_theme_stylebox_override("hover", make_box(TERRACOTTA.lightened(0.08), WOOD_DARK, 3, 14, 8))
	btn.add_theme_stylebox_override("pressed", make_box(TERRACOTTA_DARK, WOOD_DARK, 3, 14, 8))
	btn.add_theme_color_override("font_color", CREAM)
	btn.add_theme_color_override("font_hover_color", CREAM)
	btn.add_theme_color_override("font_pressed_color", CREAM)
