extends Control

@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var play_btn: Button = %PlayBtn
@onready var settings_btn: Button = %SettingsBtn

@onready var settings_panel: PanelContainer = %SettingsPanel
@onready var settings_title: Label = %SettingsTitle
@onready var music_toggle_btn: Button = %MusicToggleBtn
@onready var sfx_toggle_btn: Button = %SfxToggleBtn
@onready var lang_label: Label = %LangLabel
@onready var lang_tr_btn: Button = %LangTrBtn
@onready var lang_en_btn: Button = %LangEnBtn
@onready var close_settings_btn: Button = %CloseSettingsBtn


func _ready() -> void:
	_apply_stardew_style()
	play_btn.pressed.connect(_on_play_pressed)
	settings_btn.pressed.connect(_on_settings_pressed)
	close_settings_btn.pressed.connect(_on_close_settings_pressed)
	music_toggle_btn.pressed.connect(_on_music_toggled)
	sfx_toggle_btn.pressed.connect(_on_sfx_toggled)
	lang_tr_btn.pressed.connect(func() -> void: _set_lang("tr"))
	lang_en_btn.pressed.connect(func() -> void: _set_lang("en"))
	_refresh_texts()


func _make_stardew_box(bg: Color, border: Color, bevel: Color, border_w: int = 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.border_width_top = border_w
	sb.border_width_left = border_w
	sb.set_corner_radius_all(0)
	sb.shadow_color = Color(0.10, 0.05, 0.02, 0.45)
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb


func _style_wood_button(btn: Button, bg: Color, hover_bg: Color, font_col: Color) -> void:
	var dark := Color(0.24, 0.12, 0.05)
	var bevel := Color(0.99, 0.88, 0.62)
	btn.add_theme_stylebox_override("normal", _make_stardew_box(bg, dark, bevel, 4))
	btn.add_theme_stylebox_override("hover", _make_stardew_box(hover_bg, dark, bevel, 4))
	btn.add_theme_stylebox_override("pressed", _make_stardew_box(bg.darkened(0.14), dark, bevel, 4))
	btn.add_theme_stylebox_override("focus", _make_stardew_box(hover_bg, Color(0.76, 0.30, 0.12), bevel, 4))
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", font_col)
	btn.add_theme_color_override("font_pressed_color", font_col)
	btn.add_theme_color_override("font_outline_color", Color(0.20, 0.10, 0.04, 0.55))
	btn.add_theme_constant_override("outline_size", 2)


func _apply_stardew_style() -> void:
	var wood_dark := Color(0.24, 0.12, 0.05)
	var cream := Color(0.98, 0.90, 0.72)
	var honey := Color(0.92, 0.66, 0.24)
	var honey_hi := Color(0.98, 0.76, 0.32)
	var warm_wood := Color(0.78, 0.52, 0.26)
	var warm_wood_hi := Color(0.88, 0.62, 0.34)

	_style_wood_button(play_btn, honey, honey_hi, wood_dark)
	_style_wood_button(settings_btn, warm_wood, warm_wood_hi, Color(0.99, 0.94, 0.82))
	_style_wood_button(music_toggle_btn, warm_wood, warm_wood_hi, Color(0.99, 0.94, 0.82))
	_style_wood_button(sfx_toggle_btn, warm_wood, warm_wood_hi, Color(0.99, 0.94, 0.82))
	_style_wood_button(lang_tr_btn, honey, honey_hi, wood_dark)
	_style_wood_button(lang_en_btn, honey, honey_hi, wood_dark)
	_style_wood_button(close_settings_btn, Color(0.68, 0.24, 0.14), Color(0.80, 0.32, 0.18), cream)

	settings_panel.add_theme_stylebox_override("panel", _make_stardew_box(Color(0.96, 0.88, 0.70, 0.96), wood_dark, cream, 5))


func _refresh_texts() -> void:
	var is_en: bool = (AudioManager.language == "en")
	title_label.text = "DONER USTA" if is_en else "DÖNER USTA"
	subtitle_label.text = "Neighborhood Doner Shop" if is_en else "Çınaraltı Mahallesi Dönercisi"
	play_btn.text = "Start Game" if is_en else "Oyuna Başla"
	settings_btn.text = "Settings" if is_en else "Ayarlar"
	settings_title.text = "Settings" if is_en else "Ayarlar"
	var m_state: String = ("ON" if AudioManager.music_enabled else "OFF") if is_en else ("Açık" if AudioManager.music_enabled else "Kapalı")
	var s_state: String = ("ON" if AudioManager.sfx_enabled else "OFF") if is_en else ("Açık" if AudioManager.sfx_enabled else "Kapalı")
	music_toggle_btn.text = ("Music: %s" if is_en else "Arka Plan Müziği: %s") % m_state
	sfx_toggle_btn.text = ("SFX: %s" if is_en else "Ses Efektleri: %s") % s_state
	lang_label.text = "Language" if is_en else "Dil Seçeneği"
	close_settings_btn.text = "Close" if is_en else "Kapat"
	lang_tr_btn.modulate = Color.WHITE if not is_en else Color(0.75, 0.72, 0.68)
	lang_en_btn.modulate = Color.WHITE if is_en else Color(0.75, 0.72, 0.68)


func _on_play_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	get_tree().change_scene_to_file("res://scenes/gameplay/cafe_counter.tscn")


func _on_settings_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	settings_panel.visible = true


func _on_close_settings_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	settings_panel.visible = false


func _on_music_toggled() -> void:
	AudioManager.set_music_enabled(not AudioManager.music_enabled)
	AudioManager.play_sfx("ui_click")
	_refresh_texts()


func _on_sfx_toggled() -> void:
	AudioManager.set_sfx_enabled(not AudioManager.sfx_enabled)
	AudioManager.play_sfx("ui_click")
	_refresh_texts()


func _set_lang(lang_code: String) -> void:
	AudioManager.set_language(lang_code)
	AudioManager.play_sfx("ui_click")
	_refresh_texts()
