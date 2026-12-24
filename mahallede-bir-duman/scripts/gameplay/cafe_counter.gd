extends Control

const DonerSpitScript := preload("res://scripts/systems/doner_spit.gd")
const OrderManagerScript := preload("res://scripts/systems/order_manager.gd")
const PrepBoardScript := preload("res://scripts/systems/prep_board.gd")
const EsnafThemeScript := preload("res://scripts/ui/esnaf_theme.gd")

const BREADS: Array[String] = ["Lavaş", "Ekmek", "Tombik"]
const TOPPINGS: Array[String] = ["Patates", "Turşu", "Domates", "Soğan", "Acı Sos"]
const MAX_SLICES_PER_ORDER: int = 3

@onready var top_stats_label: Label = %TopStatsLabel
@onready var customer_portrait: TextureRect = %CustomerPortrait
@onready var portrait_fallback: Label = %PortraitFallback
@onready var customer_name_label: Label = %CustomerNameLabel
@onready var order_label: Label = %OrderLabel
@onready var patience_bar: ProgressBar = %PatienceBar
@onready var spit_status_label: Label = %SpitStatusLabel
@onready var doner_spit: DonerSpitScript = %DonerSpit
@onready var heat_low_btn: Button = %HeatLowBtn
@onready var heat_med_btn: Button = %HeatMedBtn
@onready var heat_high_btn: Button = %HeatHighBtn
@onready var bread_box: HBoxContainer = %BreadBox
@onready var prep_board: PrepBoardScript = %PrepBoard
@onready var toppings_grid: GridContainer = %ToppingsGrid
@onready var tray_label: Label = %TrayLabel
@onready var clear_tray_btn: Button = %ClearTrayBtn
@onready var serve_btn: Button = %ServeBtn
@onready var reaction_label: Label = %ReactionLabel
@onready var closing_panel: PanelContainer = %ClosingPanel
@onready var closing_summary_label: Label = %ClosingSummaryLabel
@onready var next_day_btn: Button = %NextDayBtn
@onready var save_btn: Button = %SaveBtn

var _order_queue: Array[Dictionary] = []
var _current_order_idx: int = 0
var _patience_left: float = 60.0
var _patience_max: float = 60.0
var _day_earned: int = 0
var _day_happy: int = 0
var _day_upset: int = 0
var _is_day_closed: bool = false

var _chosen_bread: String = "Lavaş"
var _active_topping: String = ""
var _sliced_tray: Array[Dictionary] = []
var _bread_buttons: Dictionary = {}
var _topping_buttons: Dictionary = {}
var _portraits: Dictionary = {}


func _ready() -> void:
	theme = EsnafThemeScript.build_theme()
	EsnafThemeScript.style_primary_action(serve_btn)
	EsnafThemeScript.style_primary_action(next_day_btn)

	_load_portraits()
	_build_bread_buttons()
	_build_topping_buttons()

	heat_low_btn.pressed.connect(func() -> void: _set_heat(DonerSpitScript.HeatLevel.LOW))
	heat_med_btn.pressed.connect(func() -> void: _set_heat(DonerSpitScript.HeatLevel.MEDIUM))
	heat_high_btn.pressed.connect(func() -> void: _set_heat(DonerSpitScript.HeatLevel.HIGH))

	doner_spit.slice_produced.connect(_on_slice_produced)
	doner_spit.spit_emptied.connect(_on_spit_emptied)
	prep_board.topping_added.connect(_on_topping_added)

	clear_tray_btn.pressed.connect(_clear_prep)
	serve_btn.pressed.connect(_on_serve_pressed)
	next_day_btn.pressed.connect(_start_next_day)
	save_btn.pressed.connect(_on_save_pressed)

	EventBus.game_saved.connect(_on_game_saved)

	_begin_service_day()


func _load_portraits() -> void:
	for cust_id in ["arda", "selma", "kemal", "turgay", "muzeyyen"]:
		var path: String = "res://assets/art/portrait_%s.jpg" % cust_id
		if ResourceLoader.exists(path):
			var tex: Resource = load(path)
			if tex is Texture2D:
				_portraits[cust_id] = tex


func _update_portrait(cust_id: String, cust_name: String) -> void:
	if _portraits.has(cust_id):
		customer_portrait.texture = _portraits[cust_id]
		customer_portrait.visible = true
		portrait_fallback.visible = false
	else:
		customer_portrait.visible = false
		portrait_fallback.text = cust_name.substr(0, 1).to_upper()
		portrait_fallback.visible = true


func _build_bread_buttons() -> void:
	for b in BREADS:
		var btn: Button = Button.new()
		btn.text = b
		btn.toggle_mode = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 40)
		btn.pressed.connect(func() -> void: _select_bread(b))
		bread_box.add_child(btn)
		_bread_buttons[b] = btn
	_select_bread("Lavaş")


func _build_topping_buttons() -> void:
	for t in TOPPINGS:
		var btn: Button = Button.new()
		btn.text = t
		btn.toggle_mode = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 38)
		btn.pressed.connect(func() -> void: _select_topping_tool(t))
		toppings_grid.add_child(btn)
		_topping_buttons[t] = btn


func _begin_service_day() -> void:
	_is_day_closed = false
	closing_panel.visible = false
	_day_earned = 0
	_day_happy = 0
	_day_upset = 0
	_current_order_idx = 0
	_order_queue = OrderManagerScript.create_day_queue(5)
	doner_spit.reset_spit()
	_set_heat(DonerSpitScript.HeatLevel.MEDIUM)
	DayCycleManager.current_phase = DayCycleManager.Phase.SERVICE
	EventBus.phase_changed.emit(DayCycleManager.get_phase_name())
	_clear_prep()
	_load_current_customer()
	reaction_label.text = "Döneri yukarıdan aşağı kaydırarak kes. Çiğ kesme!"
	_refresh_hud()


func _process(delta: float) -> void:
	if _is_day_closed:
		return

	var front_state: String = doner_spit.get_front_cook_state()
	spit_status_label.text = "Ön Yüz: %s  |  Kalan Et: %%%d" % [
		doner_spit.get_cook_label_tr(front_state),
		int(round(doner_spit.meat_remaining)),
	]

	if _current_order_idx < _order_queue.size():
		_patience_left = maxf(0.0, _patience_left - delta)
		patience_bar.value = _patience_left
		if _patience_left <= 0.0:
			_handle_patience_expired()


func _load_current_customer() -> void:
	if _current_order_idx >= _order_queue.size():
		_close_day()
		return
	var order: Dictionary = _order_queue[_current_order_idx]
	_update_portrait(str(order["customer_id"]), str(order["customer_name"]))
	customer_name_label.text = "%s (%s)  •  %d/%d" % [
		str(order["customer_name"]),
		str(order["customer_role"]),
		_current_order_idx + 1,
		_order_queue.size(),
	]
	order_label.text = "\"%s\"" % str(order["prompt"])
	_patience_max = float(order["patience"])
	_patience_left = _patience_max
	patience_bar.max_value = _patience_max
	patience_bar.value = _patience_left
	_refresh_hud()


func _set_heat(level: int) -> void:
	doner_spit.set_heat_level(level)
	heat_low_btn.button_pressed = (level == DonerSpitScript.HeatLevel.LOW)
	heat_med_btn.button_pressed = (level == DonerSpitScript.HeatLevel.MEDIUM)
	heat_high_btn.button_pressed = (level == DonerSpitScript.HeatLevel.HIGH)


func _select_bread(bread: String) -> void:
	_chosen_bread = bread
	for k in _bread_buttons.keys():
		(_bread_buttons[k] as Button).button_pressed = (k == bread)
	if prep_board != null:
		prep_board.set_bread(_chosen_bread)


func _select_topping_tool(topping: String) -> void:
	if _active_topping == topping:
		_active_topping = ""
	else:
		_active_topping = topping
	for k in _topping_buttons.keys():
		(_topping_buttons[k] as Button).button_pressed = (k == _active_topping)
	if prep_board != null:
		prep_board.set_active_topping(_active_topping)
	if _active_topping != "":
		reaction_label.text = "Elinde: %s — Lavaşın/ekmeğin üstünde sürükleyerek ekle!" % _active_topping
	else:
		reaction_label.text = "Malzeme bırakıldı."


func _on_topping_added(_topping_name: String, _total_count: int) -> void:
	_refresh_tray()


func _sync_board() -> void:
	if prep_board != null:
		prep_board.set_bread(_chosen_bread)
		prep_board.set_meat_slices(_sliced_tray)


func _on_slice_produced(cook_state: String, thickness: String, _amount: int) -> void:
	if _is_day_closed:
		return
	if _sliced_tray.size() >= MAX_SLICES_PER_ORDER:
		reaction_label.text = "Ekmek doldu (%d dilim). Artık servis et veya temizle." % MAX_SLICES_PER_ORDER
		return
	_sliced_tray.append({
		"cook": cook_state,
		"thickness": thickness,
	})
	_refresh_tray()
	_sync_board()
	var cook_tr: String = doner_spit.get_cook_label_tr(cook_state)
	var thick_tr: String = "İnce" if thickness == "thin" else "Kalın"
	reaction_label.text = "Kesildi: %s • %s" % [cook_tr, thick_tr]
	_refresh_hud()


func _on_spit_emptied() -> void:
	reaction_label.text = "Şiş bitti! Gün kapatılıyor."
	_close_day()


func _refresh_tray() -> void:
	var meat_text: String = "Et yok"
	if not _sliced_tray.is_empty():
		var parts: PackedStringArray = PackedStringArray()
		for s in _sliced_tray:
			var c_tr: String = doner_spit.get_cook_label_tr(str(s["cook"]))
			var t_tr: String = "ince" if str(s["thickness"]) == "thin" else "kalın"
			parts.append("%s (%s)" % [c_tr, t_tr])
		meat_text = "Et (%d/%d): %s" % [_sliced_tray.size(), MAX_SLICES_PER_ORDER, " • ".join(parts)]

	var top_parts: PackedStringArray = PackedStringArray()
	if prep_board != null:
		var counts: Dictionary = prep_board.get_topping_counts()
		for k in counts.keys():
			top_parts.append("%s: %d" % [str(k), int(counts[k])])

	if top_parts.is_empty():
		tray_label.text = meat_text
	else:
		tray_label.text = "%s  |  %s" % [meat_text, ", ".join(top_parts)]


func _clear_prep() -> void:
	_sliced_tray.clear()
	_active_topping = ""
	for k in _topping_buttons.keys():
		(_topping_buttons[k] as Button).button_pressed = false
	if prep_board != null:
		prep_board.clear_all()
		prep_board.set_active_topping("")
	_select_bread("Lavaş")
	_refresh_tray()
	_sync_board()


func _on_serve_pressed() -> void:
	if _is_day_closed or _current_order_idx >= _order_queue.size():
		return
	var order: Dictionary = _order_queue[_current_order_idx]
	var counts: Dictionary = prep_board.get_topping_counts()
	var result: Dictionary = OrderManagerScript.evaluate_order(order, _chosen_bread, counts, _sliced_tray)
	if str(result.get("tag", "")) == "no_meat":
		reaction_label.text = str(result["reaction"])
		return

	prep_board.trigger_wrap_flash()
	var payment: int = int(result["payment"])
	var rep_delta: int = int(result["reputation_delta"])
	GameState.add_money(payment)
	GameState.add_reputation(rep_delta)
	_day_earned += payment

	var cust_id: String = str(order["customer_id"])
	if bool(result["ok"]):
		_day_happy += 1
		EventBus.order_completed.emit(order, int(result.get("score", 80)), payment)
	else:
		_day_upset += 1
		var tag: String = str(result.get("tag", ""))
		if tag == "raw":
			var prev: int = int(GameState.get_relationship_flag(cust_id, "served_raw_count", 0))
			GameState.set_relationship_flag(cust_id, "served_raw_count", prev + 1)
		elif tag == "burned":
			var prev_b: int = int(GameState.get_relationship_flag(cust_id, "served_burned_count", 0))
			GameState.set_relationship_flag(cust_id, "served_burned_count", prev_b + 1)
		EventBus.order_failed.emit(order, tag)

	reaction_label.text = "%s: \"%s\"  (+%d TL | İtibar %+d)" % [
		str(order["customer_name"]),
		str(result["reaction"]),
		payment,
		rep_delta,
	]

	_current_order_idx += 1
	_clear_prep()
	_load_current_customer()


func _handle_patience_expired() -> void:
	var order: Dictionary = _order_queue[_current_order_idx]
	_day_upset += 1
	GameState.add_reputation(-6)
	EventBus.order_failed.emit(order, "timeout")
	reaction_label.text = "%s: \"Çok bekledim usta, karşıya gidiyorum!\"  (İtibar -6)" % str(order["customer_name"])
	_current_order_idx += 1
	_clear_prep()
	_load_current_customer()


func _close_day() -> void:
	_is_day_closed = true
	DayCycleManager.current_phase = DayCycleManager.Phase.CLOSING
	EventBus.phase_changed.emit(DayCycleManager.get_phase_name())
	EventBus.day_closed.emit(GameState.current_day, {
		"earned": _day_earned,
		"happy": _day_happy,
		"upset": _day_upset,
	})
	closing_summary_label.text = (
		"Gün %d Tamamlandı\n\n" % GameState.current_day +
		"Kazanç: %d TL\n" % _day_earned +
		"Memnun Müşteri: %d   |   Şikâyet: %d\n" % [_day_happy, _day_upset] +
		"Toplam Para: %d TL   |   Borç: %d TL\n" % [GameState.money, GameState.debt] +
		"İtibar: %d/100" % GameState.reputation
	)
	closing_panel.visible = true
	_refresh_hud()


func _start_next_day() -> void:
	DayCycleManager.start_day(GameState.current_day + 1)
	SaveManager.save_game(0)
	_begin_service_day()


func _on_save_pressed() -> void:
	SaveManager.save_game(0)


func _on_game_saved(_slot: int, success: bool) -> void:
	if not _is_day_closed:
		reaction_label.text = "Kaydedildi." if success else "Kayıt başarısız."


func _refresh_hud() -> void:
	top_stats_label.text = "Gün %d  |  %d TL  |  Borç: %d TL  |  İtibar: %d" % [
		GameState.current_day,
		GameState.money,
		GameState.debt,
		GameState.reputation,
	]
