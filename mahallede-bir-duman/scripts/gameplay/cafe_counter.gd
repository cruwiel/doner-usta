extends Control

const DonerSpitScript := preload("res://scripts/systems/doner_spit.gd")
const OrderManagerScript := preload("res://scripts/systems/order_manager.gd")
const PrepBoardScript := preload("res://scripts/systems/prep_board.gd")
const EsnafThemeScript := preload("res://scripts/ui/esnaf_theme.gd")
const EsnafEventsScript := preload("res://scripts/systems/esnaf_events.gd")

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
@onready var heat_off_btn: Button = %HeatOffBtn
@onready var heat_low_btn: Button = %HeatLowBtn
@onready var heat_med_btn: Button = %HeatMedBtn
@onready var heat_high_btn: Button = %HeatHighBtn
@onready var knife_btn: Button = %KnifeBtn
@onready var spit_switch_btn: Button = %SpitSwitchBtn
@onready var tray_chicken_btn: Button = %TrayChickenBtn
@onready var tray_beef_btn: Button = %TrayBeefBtn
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
@onready var clean_btn: Button = %CleanBtn

@onready var morning_panel: PanelContainer = %MorningPanel
@onready var morning_title_label: Label = %MorningTitleLabel
@onready var morning_line_label: Label = %MorningLineLabel
@onready var morning_feedback_label: Label = %MorningFeedbackLabel
@onready var buy_quality_cash_btn: Button = %BuyQualityCashBtn
@onready var buy_quality_credit_btn: Button = %BuyQualityCreditBtn
@onready var buy_cheap_cash_btn: Button = %BuyCheapCashBtn
@onready var buy_cheap_credit_btn: Button = %BuyCheapCreditBtn
@onready var pay_debt_btn: Button = %PayDebtBtn
@onready var unlock_beef_btn: Button = %UnlockBeefBtn

@onready var inspector_panel: PanelContainer = %InspectorPanel
@onready var inspector_title_label: Label = %InspectorTitleLabel
@onready var inspector_line_label: Label = %InspectorLineLabel
@onready var inspect_honest_btn: Button = %InspectHonestBtn
@onready var inspect_argue_btn: Button = %InspectArgueBtn
@onready var inspect_bribe_btn: Button = %InspectBribeBtn

@onready var feedback_modal: PanelContainer = %FeedbackModal
@onready var feedback_portrait: TextureRect = %FeedbackPortrait
@onready var feedback_title_label: Label = %FeedbackTitleLabel
@onready var feedback_verdict_label: Label = %FeedbackVerdictLabel
@onready var feedback_quote_label: Label = %FeedbackQuoteLabel
@onready var feedback_reward_label: Label = %FeedbackRewardLabel
@onready var next_customer_btn: Button = %NextCustomerBtn

var _order_queue: Array[Dictionary] = []
var _current_order_idx: int = 0
var _patience_left: float = 60.0
var _patience_max: float = 60.0
var _day_earned: int = 0
var _day_happy: int = 0
var _day_upset: int = 0
var _is_day_closed: bool = false
var _is_modal_open: bool = false
var _inspection_done_today: bool = false
var _current_bribe_amount: int = 100
var _meat_quality: String = "quality"

var _chosen_bread: String = "Lavaş"
var _active_tool: String = ""
var _chicken_tray_buffer: Array[Dictionary] = []
var _beef_tray_buffer: Array[Dictionary] = []
var _bread_buttons: Dictionary = {}
var _topping_buttons: Dictionary = {}
var _portraits: Dictionary = {}


func _ready() -> void:
	theme = EsnafThemeScript.build_theme()
	EsnafThemeScript.style_primary_action(serve_btn)
	EsnafThemeScript.style_primary_action(next_day_btn)
	EsnafThemeScript.style_primary_action(next_customer_btn)

	_load_portraits()
	_build_bread_buttons()
	_build_topping_buttons()

	heat_off_btn.pressed.connect(func() -> void: _set_heat(DonerSpitScript.HeatLevel.OFF))
	heat_low_btn.pressed.connect(func() -> void: _set_heat(DonerSpitScript.HeatLevel.LOW))
	heat_med_btn.pressed.connect(func() -> void: _set_heat(DonerSpitScript.HeatLevel.MEDIUM))
	heat_high_btn.pressed.connect(func() -> void: _set_heat(DonerSpitScript.HeatLevel.HIGH))

	knife_btn.pressed.connect(_on_knife_toggled)
	spit_switch_btn.pressed.connect(_on_spit_switched)
	tray_chicken_btn.pressed.connect(func() -> void: _select_tool("Tavuk"))
	tray_beef_btn.pressed.connect(func() -> void: _select_tool("Et"))

	doner_spit.slice_dropped_in_tray.connect(_on_slice_dropped_in_tray)
	doner_spit.tray_clicked.connect(_on_spit_tray_clicked)
	doner_spit.spit_emptied.connect(_on_spit_emptied)
	prep_board.topping_added.connect(_on_topping_added)
	prep_board.meat_requested_from_tray.connect(_on_meat_requested_from_tray)

	clear_tray_btn.pressed.connect(_clear_prep)
	serve_btn.pressed.connect(_on_serve_pressed)
	next_day_btn.pressed.connect(_start_next_day)
	save_btn.pressed.connect(_on_save_pressed)
	clean_btn.pressed.connect(_on_clean_pressed)

	buy_quality_cash_btn.pressed.connect(func() -> void: _handle_supplier_buy("quality", false))
	buy_quality_credit_btn.pressed.connect(func() -> void: _handle_supplier_buy("quality", true))
	buy_cheap_cash_btn.pressed.connect(func() -> void: _handle_supplier_buy("cheap", false))
	buy_cheap_credit_btn.pressed.connect(func() -> void: _handle_supplier_buy("cheap", true))
	pay_debt_btn.pressed.connect(_on_pay_debt_pressed)
	unlock_beef_btn.pressed.connect(_on_unlock_beef_pressed)

	inspect_honest_btn.pressed.connect(func() -> void: _handle_inspection_choice("honest"))
	inspect_argue_btn.pressed.connect(func() -> void: _handle_inspection_choice("argue"))
	inspect_bribe_btn.pressed.connect(func() -> void: _handle_inspection_choice("bribe"))
	next_customer_btn.pressed.connect(_on_next_customer_pressed)

	EventBus.game_saved.connect(_on_game_saved)

	_open_morning_supplier()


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
		btn.pressed.connect(func() -> void: _select_tool(t))
		toppings_grid.add_child(btn)
		_topping_buttons[t] = btn


func _open_morning_supplier() -> void:
	_is_day_closed = false
	_is_modal_open = true
	_inspection_done_today = false
	closing_panel.visible = false
	inspector_panel.visible = false
	DayCycleManager.current_phase = DayCycleManager.Phase.MORNING
	EventBus.phase_changed.emit(DayCycleManager.get_phase_name())

	var offer: Dictionary = EsnafEventsScript.get_supplier_offer(GameState.current_day)
	morning_title_label.text = str(offer["title"])
	morning_line_label.text = str(offer["line"])
	morning_feedback_label.text = "Kasa: %d TL | Borç: %d TL | Hijyen: %d" % [GameState.money, GameState.debt, GameState.hygiene]
	buy_quality_cash_btn.text = "İyi Tavuk — %d TL (Nakit)" % int(offer["quality_price"])
	buy_quality_credit_btn.text = "İyi Tavuk — %d TL (Veresiye)" % int(offer["quality_price"])
	buy_cheap_cash_btn.text = "Ucuz Tavuk — %d TL (Nakit)" % int(offer["cheap_price"])
	buy_cheap_credit_btn.text = "Ucuz Tavuk — %d TL (Veresiye)" % int(offer["cheap_price"])
	pay_debt_btn.visible = GameState.debt > 0
	unlock_beef_btn.visible = not bool(GameState.unlocked_stations.get("beef_doner", false))
	morning_panel.visible = true
	_refresh_hud()


func _on_unlock_beef_pressed() -> void:
	var cost: int = 300
	if GameState.money < cost:
		morning_feedback_label.text = "Et döner şişi için %d TL lazım." % cost
		return
	GameState.add_money(-cost)
	GameState.unlocked_stations["beef_doner"] = true
	unlock_beef_btn.visible = false
	morning_feedback_label.text = "Et Döner şişi açıldı! Artık Et ve Karışık siparişler de gelecek."
	_refresh_hud()


func _handle_supplier_buy(quality: String, on_credit: bool) -> void:
	var res: Dictionary = EsnafEventsScript.buy_chicken(quality, on_credit)
	if not bool(res["ok"]):
		morning_feedback_label.text = str(res["message"])
		return
	_meat_quality = quality
	morning_panel.visible = false
	_is_modal_open = false
	_begin_service_day()
	reaction_label.text = str(res["message"])


func _on_pay_debt_pressed() -> void:
	var res: Dictionary = EsnafEventsScript.pay_debt_chunk()
	morning_feedback_label.text = str(res["message"])
	pay_debt_btn.visible = GameState.debt > 0
	_refresh_hud()


func _on_clean_pressed() -> void:
	GameState.hygiene = mini(100, GameState.hygiene + 18)
	reaction_label.text = "Tezgâh silindi! Hijyen: %d/100" % GameState.hygiene
	_refresh_hud()


func _maybe_trigger_inspection() -> bool:
	if _inspection_done_today or not EsnafEventsScript.should_trigger_inspection(GameState.current_day):
		return false
	if _current_order_idx != 2:
		return false
	_inspection_done_today = true
	_is_modal_open = true
	var info: Dictionary = EsnafEventsScript.create_inspection(GameState.current_day)
	_current_bribe_amount = int(info["bribe_amount"])
	inspector_title_label.text = str(info["inspector"])
	inspector_line_label.text = str(info["line"])
	inspect_bribe_btn.text = "Rüşvet Teklif Et (%d TL)" % _current_bribe_amount
	inspector_panel.visible = true
	return true


func _handle_inspection_choice(choice: String) -> void:
	var res: Dictionary = EsnafEventsScript.resolve_inspection(choice, _current_bribe_amount)
	inspector_panel.visible = false
	_is_modal_open = false
	reaction_label.text = str(res["message"])
	_refresh_hud()


func _begin_service_day() -> void:
	_is_day_closed = false
	closing_panel.visible = false
	_day_earned = 0
	_day_happy = 0
	_day_upset = 0
	_current_order_idx = 0
	_order_queue = OrderManagerScript.create_day_queue(5)
	var beef_on: bool = bool(GameState.unlocked_stations.get("beef_doner", false))
	spit_switch_btn.visible = beef_on
	tray_beef_btn.visible = beef_on
	doner_spit.set_meat_type("chicken")
	spit_switch_btn.text = "Şiş: Tavuk"
	doner_spit.reset_spit()
	_chicken_tray_buffer.clear()
	_beef_tray_buffer.clear()
	_update_tray_buttons()
	_set_heat(DonerSpitScript.HeatLevel.MEDIUM)
	doner_spit.set_knife_equipped(true)
	knife_btn.button_pressed = true
	DayCycleManager.current_phase = DayCycleManager.Phase.SERVICE
	EventBus.phase_changed.emit(DayCycleManager.get_phase_name())
	_clear_prep()
	_load_current_customer()
	_refresh_hud()


func _process(delta: float) -> void:
	if _is_day_closed or _is_modal_open:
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
	heat_off_btn.button_pressed = (level == DonerSpitScript.HeatLevel.OFF)
	heat_low_btn.button_pressed = (level == DonerSpitScript.HeatLevel.LOW)
	heat_med_btn.button_pressed = (level == DonerSpitScript.HeatLevel.MEDIUM)
	heat_high_btn.button_pressed = (level == DonerSpitScript.HeatLevel.HIGH)


func _on_knife_toggled() -> void:
	var eq: bool = knife_btn.button_pressed
	doner_spit.set_knife_equipped(eq)
	if eq:
		_active_tool = ""
		_update_tool_buttons()
		prep_board.set_active_tool("")
		reaction_label.text = "Elinde: Döner Bıçağı — Şişin üstünde aşağı kaydırarak tepsiye kes!"
	else:
		reaction_label.text = "Bıçak bırakıldı."


func _select_bread(bread: String) -> void:
	_chosen_bread = bread
	for k in _bread_buttons.keys():
		(_bread_buttons[k] as Button).button_pressed = (k == bread)
	if prep_board != null:
		prep_board.set_bread(_chosen_bread)


func _on_spit_switched() -> void:
	var next_type: String = "beef" if doner_spit.meat_type == "chicken" else "chicken"
	doner_spit.set_meat_type(next_type)
	spit_switch_btn.text = "Şiş: Et" if next_type == "beef" else "Şiş: Tavuk"
	_update_tray_buttons()


func _select_tool(tool_name: String) -> void:
	if _active_tool == tool_name:
		_active_tool = ""
	else:
		_active_tool = tool_name
		# Put down knife when grabbing ingredients or tray meat
		doner_spit.set_knife_equipped(false)
		knife_btn.button_pressed = false
	_update_tool_buttons()
	if prep_board != null:
		prep_board.set_active_tool(_active_tool)
	if _active_tool != "":
		reaction_label.text = "Elinde: %s — Lavaşın/ekmeğin üstünde sürükleyerek ekle!" % _active_tool
	else:
		reaction_label.text = "Malzeme bırakıldı."


func _update_tool_buttons() -> void:
	for k in _topping_buttons.keys():
		(_topping_buttons[k] as Button).button_pressed = (k == _active_tool)
	tray_chicken_btn.button_pressed = (_active_tool == "Tavuk")
	tray_beef_btn.button_pressed = (_active_tool == "Et")


func _update_tray_buttons() -> void:
	tray_chicken_btn.text = "Tavuk Tepsi: %d" % _chicken_tray_buffer.size()
	tray_beef_btn.text = "Et Tepsi: %d" % _beef_tray_buffer.size()
	if doner_spit.meat_type == "beef":
		doner_spit.set_tray_count_preview(_beef_tray_buffer.size())
	else:
		doner_spit.set_tray_count_preview(_chicken_tray_buffer.size())


func _on_slice_dropped_in_tray(meat_type: String, cook_state: String, thickness: String) -> void:
	if _is_day_closed:
		return
	var piece := {"meat_type": meat_type, "cook": cook_state, "thickness": thickness}
	if meat_type == "beef":
		_beef_tray_buffer.append(piece)
	else:
		_chicken_tray_buffer.append(piece)
	_update_tray_buttons()
	var cook_tr: String = doner_spit.get_cook_label_tr(cook_state)
	var thick_tr: String = "İnce" if thickness == "thin" else "Kalın"
	var name_tr: String = "Et" if meat_type == "beef" else "Tavuk"
	reaction_label.text = "Tepsiye düştü: %s • %s • %s" % [name_tr, cook_tr, thick_tr]


func _on_spit_tray_clicked(meat_type: String) -> void:
	_select_tool("Et" if meat_type == "beef" else "Tavuk")


func _on_meat_requested_from_tray(meat_type: String, norm_pos: Vector2) -> void:
	var buf: Array[Dictionary] = _beef_tray_buffer if meat_type == "beef" else _chicken_tray_buffer
	if buf.is_empty():
		reaction_label.text = "Tepside %s kalmadı! Bıçağı alıp dönerden kes." % ("et" if meat_type == "beef" else "tavuk")
		return
	if prep_board.get_meat_slices().size() >= 6:
		reaction_label.text = "Ekmek etle doldu!"
		return
	var piece: Dictionary = buf.pop_front()
	prep_board.add_meat_piece(piece, norm_pos)
	_update_tray_buttons()
	_refresh_tray()


func _on_topping_added(_topping_name: String, _total_count: int) -> void:
	_refresh_tray()


func _on_spit_emptied() -> void:
	reaction_label.text = "Şiş bitti! Gün kapatılıyor."
	_close_day()


func _refresh_tray() -> void:
	var placed_meat: Array[Dictionary] = prep_board.get_meat_slices() if prep_board != null else []
	var meat_text: String = "Et yok"
	if not placed_meat.is_empty():
		var parts: PackedStringArray = PackedStringArray()
		for s in placed_meat:
			var m_tr: String = "Et" if str(s.get("meat_type", "chicken")) == "beef" else "Tavuk"
			var c_tr: String = doner_spit.get_cook_label_tr(str(s["cook"]))
			parts.append("%s/%s" % [m_tr, c_tr])
		meat_text = "Lavaşta (%d): %s" % [placed_meat.size(), " • ".join(parts)]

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
	_active_tool = ""
	_update_tool_buttons()
	if prep_board != null:
		prep_board.clear_all()
		prep_board.set_active_tool("")
	_select_bread("Lavaş")
	_refresh_tray()


func _on_serve_pressed() -> void:
	if _is_day_closed or _current_order_idx >= _order_queue.size():
		return
	var order: Dictionary = _order_queue[_current_order_idx]
	var counts: Dictionary = prep_board.get_topping_counts()
	var meat_slices: Array[Dictionary] = prep_board.get_meat_slices()
	var result: Dictionary = OrderManagerScript.evaluate_order(order, _chosen_bread, counts, meat_slices)
	if str(result.get("tag", "")) == "no_meat":
		reaction_label.text = str(result["reaction"])
		return

	prep_board.trigger_wrap_flash()
	var payment: int = int(result["payment"])
	var rep_delta: int = int(result["reputation_delta"])
	if _meat_quality == "quality" and bool(result["ok"]):
		payment += 12
	elif _meat_quality == "cheap":
		GameState.hygiene = maxi(0, GameState.hygiene - 4)
	GameState.hygiene = maxi(0, GameState.hygiene - 6)
	GameState.add_money(payment)
	GameState.add_reputation(rep_delta)
	_day_earned += payment

	var cust_id: String = str(order["customer_id"])
	var cust_name: String = str(order["customer_name"])
	var verdict_text: String
	if bool(result["ok"]):
		_day_happy += 1
		verdict_text = "Beğendi!" if int(result.get("score", 80)) >= 90 else "İdare Eder"
		EventBus.order_completed.emit(order, int(result.get("score", 80)), payment)
	else:
		_day_upset += 1
		verdict_text = "Beğenmedi!"
		var tag: String = str(result.get("tag", ""))
		if tag == "raw":
			var prev: int = int(GameState.get_relationship_flag(cust_id, "served_raw_count", 0))
			GameState.set_relationship_flag(cust_id, "served_raw_count", prev + 1)
		elif tag == "burned":
			var prev_b: int = int(GameState.get_relationship_flag(cust_id, "served_burned_count", 0))
			GameState.set_relationship_flag(cust_id, "served_burned_count", prev_b + 1)
		EventBus.order_failed.emit(order, tag)

	# Pause patience & show customer's reaction clearly!
	_is_modal_open = true
	if _portraits.has(cust_id):
		feedback_portrait.texture = _portraits[cust_id]
		feedback_portrait.visible = true
	else:
		feedback_portrait.visible = false
	feedback_title_label.text = cust_name
	feedback_verdict_label.text = verdict_text
	feedback_quote_label.text = "\"%s\"" % str(result["reaction"])
	feedback_reward_label.text = "+%d TL   |   İtibar %+d" % [payment, rep_delta]
	feedback_modal.visible = true
	_refresh_hud()


func _on_next_customer_pressed() -> void:
	feedback_modal.visible = false
	_is_modal_open = false
	_current_order_idx += 1
	_clear_prep()
	_load_current_customer()
	_maybe_trigger_inspection()


func _handle_patience_expired() -> void:
	var order: Dictionary = _order_queue[_current_order_idx]
	_day_upset += 1
	GameState.add_reputation(-6)
	EventBus.order_failed.emit(order, "timeout")
	reaction_label.text = "%s: \"Çok bekledim usta, karşıya gidiyorum!\"  (İtibar -6)" % str(order["customer_name"])
	_current_order_idx += 1
	_clear_prep()
	_load_current_customer()
	_maybe_trigger_inspection()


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
	_open_morning_supplier()


func _on_save_pressed() -> void:
	SaveManager.save_game(0)


func _on_game_saved(_slot: int, success: bool) -> void:
	if not _is_day_closed:
		reaction_label.text = "Kaydedildi." if success else "Kayıt başarısız."


func _refresh_hud() -> void:
	top_stats_label.text = "Gün %d  |  %d TL  |  Borç: %d TL  |  İtibar: %d  |  Hijyen: %d" % [
		GameState.current_day,
		GameState.money,
		GameState.debt,
		GameState.reputation,
		GameState.hygiene,
	]
