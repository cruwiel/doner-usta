extends Control

const DonerSpitScript := preload("res://scripts/systems/doner_spit.gd")
const OrderManagerScript := preload("res://scripts/systems/order_manager.gd")
const PrepBoardScript := preload("res://scripts/systems/prep_board.gd")
const EsnafThemeScript := preload("res://scripts/ui/esnaf_theme.gd")
const EsnafEventsScript := preload("res://scripts/systems/esnaf_events.gd")
const IngredientBinScript := preload("res://scripts/systems/ingredient_bin.gd")
const DrinkFridgeScript := preload("res://scripts/systems/drink_fridge.gd")
const BreadTrayScript := preload("res://scripts/systems/bread_tray.gd")
const ShopCatalogScript := preload("res://scripts/systems/shop_catalog.gd")

const TOPPINGS: Array[String] = ["Patates", "Turşu", "Domates", "Soğan", "Ketçap", "Mayonez", "Acı Sos"]
const HEAT_NAMES: Array[String] = ["Kapalı", "Kısık", "Orta", "Yüksek"]
const TRAY_COOL_SECONDS: float = 24.0

@onready var root_margin: MarginContainer = $RootMargin
@onready var top_stats_label: Label = %TopStatsLabel
@onready var customer_portrait: TextureRect = %CustomerPortrait
@onready var portrait_fallback: Label = %PortraitFallback
@onready var customer_name_label: Label = %CustomerNameLabel
@onready var order_label: Label = %OrderLabel
@onready var patience_bar: ProgressBar = %PatienceBar
@onready var spit_status_label: Label = %SpitStatusLabel
@onready var chicken_spit: DonerSpitScript = %DonerSpit
@onready var beef_spit: DonerSpitScript = %BeefSpit
@onready var heat_label: Label = %HeatLabel
@onready var heat_slider: HSlider = %HeatSlider
@onready var knife_btn: Button = %KnifeBtn
@onready var spit_switch_btn: Button = %SpitSwitchBtn
@onready var tray_chicken_btn: Button = %TrayChickenBtn
@onready var tray_beef_btn: Button = %TrayBeefBtn
@onready var sort_tray_btn: Button = %SortTrayBtn
@onready var bread_tray: BreadTrayScript = %BreadTray
@onready var prep_board: PrepBoardScript = %PrepBoard
@onready var drink_fridge: DrinkFridgeScript = %DrinkFridge
@onready var bins_row: HBoxContainer = %BinsRow
@onready var tray_label: Label = %TrayLabel
@onready var clear_tray_btn: Button = %ClearTrayBtn
@onready var double_lavas_btn: Button = %DoubleLavasBtn
@onready var serve_btn: Button = %ServeBtn
@onready var reaction_label: Label = %ReactionLabel
@onready var closing_panel: PanelContainer = %ClosingPanel
@onready var closing_summary_label: Label = %ClosingSummaryLabel
@onready var next_day_btn: Button = %NextDayBtn
@onready var save_btn: Button = %SaveBtn
@onready var clean_btn: Button = %CleanBtn
@onready var supplier_btn: Button = %SupplierBtn
@onready var market_btn: Button = %MarketBtn
@onready var tea_btn: Button = %TeaBtn

@onready var morning_panel: PanelContainer = %MorningPanel
@onready var morning_title_label: Label = %MorningTitleLabel
@onready var morning_line_label: Label = %MorningLineLabel
@onready var morning_feedback_label: Label = %MorningFeedbackLabel
@onready var buy_quality_cash_btn: Button = %BuyQualityCashBtn
@onready var buy_quality_credit_btn: Button = %BuyQualityCreditBtn
@onready var buy_cheap_cash_btn: Button = %BuyCheapCashBtn
@onready var buy_cheap_credit_btn: Button = %BuyCheapCreditBtn
@onready var beef_buy_row: HBoxContainer = %BeefBuyRow
@onready var buy_beef_cash_btn: Button = %BuyBeefCashBtn
@onready var buy_beef_credit_btn: Button = %BuyBeefCreditBtn
@onready var pay_debt_btn: Button = %PayDebtBtn
@onready var unlock_beef_btn: Button = %UnlockBeefBtn
@onready var size_small_btn: Button = %SizeSmallBtn
@onready var size_med_btn: Button = %SizeMedBtn
@onready var size_large_btn: Button = %SizeLargeBtn
@onready var close_supplier_btn: Button = %CloseSupplierBtn

@onready var market_panel: PanelContainer = %MarketPanel
@onready var market_list: VBoxContainer = %MarketList
@onready var market_feedback: Label = %MarketFeedback
@onready var close_market_btn: Button = %CloseMarketBtn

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
var _day_ingredient_cost: int = 0
var _day_happy: int = 0
var _day_upset: int = 0
var _clock_minutes: float = 540.0 # 09:00 start of day (in minutes)
var _clock_hud_accum: float = 0.0
var _hygiene_float: float = 85.0
var _is_day_closed: bool = false
var _is_modal_open: bool = false
var _inspection_done_today: bool = false
var _current_bribe_amount: int = 100
var _meat_quality: String = "quality"

var _chosen_bread: String = ""
var _chosen_drink: String = ""
var _double_lavas: bool = false
var _active_tool: String = ""
var _tea_given_this_customer: bool = false
var _spit_size_mult: float = 1.0
var _active_spit_type: String = "chicken"
var _is_switching_station: bool = false
var _warn_pulse_time: float = 0.0
var _chicken_tray_buffer: Array[Dictionary] = []
var _beef_tray_buffer: Array[Dictionary] = []
var _bin_nodes: Dictionary = {}
var _portraits: Dictionary = {}
var _current_order_cost: int = 0


func _ready() -> void:
	theme = EsnafThemeScript.build_theme()
	EsnafThemeScript.style_primary_action(serve_btn)
	EsnafThemeScript.style_primary_action(next_day_btn)
	EsnafThemeScript.style_primary_action(next_customer_btn)

	_load_portraits()
	_build_ingredient_bins()

	heat_slider.value_changed.connect(_on_heat_slider_changed)
	bread_tray.bread_selected.connect(_select_bread)
	drink_fridge.drink_selected.connect(_on_drink_selected)

	knife_btn.pressed.connect(_on_knife_toggled)
	spit_switch_btn.pressed.connect(_on_spit_switched)
	tray_chicken_btn.pressed.connect(func() -> void: _select_tool("Tavuk"))
	tray_beef_btn.pressed.connect(func() -> void: _select_tool("Et"))
	sort_tray_btn.pressed.connect(_on_sort_tray_pressed)

	chicken_spit.set_meat_type("chicken")
	beef_spit.set_meat_type("beef")
	chicken_spit.slice_dropped_in_tray.connect(_on_slice_dropped_in_tray)
	chicken_spit.tray_clicked.connect(_on_spit_tray_clicked)
	chicken_spit.spit_emptied.connect(func() -> void: _on_spit_emptied("chicken"))
	beef_spit.slice_dropped_in_tray.connect(_on_slice_dropped_in_tray)
	beef_spit.tray_clicked.connect(_on_spit_tray_clicked)
	beef_spit.spit_emptied.connect(func() -> void: _on_spit_emptied("beef"))

	prep_board.topping_added.connect(_on_topping_added)
	prep_board.meat_requested_from_tray.connect(_on_meat_requested_from_tray)

	clear_tray_btn.pressed.connect(_clear_prep)
	double_lavas_btn.toggled.connect(_on_double_lavas_toggled)
	serve_btn.pressed.connect(_on_serve_pressed)
	next_day_btn.pressed.connect(_start_next_day)
	save_btn.pressed.connect(_on_save_pressed)
	clean_btn.pressed.connect(_on_clean_pressed)
	supplier_btn.pressed.connect(_open_morning_supplier)
	close_supplier_btn.pressed.connect(_close_morning_supplier)
	market_btn.pressed.connect(_open_market)
	close_market_btn.pressed.connect(_close_market)
	tea_btn.pressed.connect(_on_tea_pressed)

	buy_quality_cash_btn.pressed.connect(func() -> void: _handle_supplier_buy("quality", false))
	buy_quality_credit_btn.pressed.connect(func() -> void: _handle_supplier_buy("quality", true))
	buy_cheap_cash_btn.pressed.connect(func() -> void: _handle_supplier_buy("cheap", false))
	buy_cheap_credit_btn.pressed.connect(func() -> void: _handle_supplier_buy("cheap", true))
	buy_beef_cash_btn.pressed.connect(func() -> void: _handle_beef_buy(false))
	buy_beef_credit_btn.pressed.connect(func() -> void: _handle_beef_buy(true))
	pay_debt_btn.pressed.connect(_on_pay_debt_pressed)
	unlock_beef_btn.pressed.connect(_on_unlock_beef_pressed)
	size_small_btn.pressed.connect(func() -> void: _select_spit_size(0.60))
	size_med_btn.pressed.connect(func() -> void: _select_spit_size(1.00))
	size_large_btn.pressed.connect(func() -> void: _select_spit_size(1.40))

	inspect_honest_btn.pressed.connect(func() -> void: _handle_inspection_choice("honest"))
	inspect_argue_btn.pressed.connect(func() -> void: _handle_inspection_choice("argue"))
	inspect_bribe_btn.pressed.connect(func() -> void: _handle_inspection_choice("bribe"))
	next_customer_btn.pressed.connect(_on_next_customer_pressed)

	EventBus.game_saved.connect(_on_game_saved)

	if SaveManager.has_save(0):
		SaveManager.load_game(0)

	_apply_safe_area_margins()
	get_viewport().size_changed.connect(_apply_safe_area_margins)

	_enter_morning_idle()


func _apply_safe_area_margins() -> void:
	# Keep background full-bleed (no black bars!) and push only UI inside Dynamic Island / home indicator safe zone.
	var win_size := Vector2i(DisplayServer.window_get_size())
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	if win_size.x <= 0 or win_size.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return
	var vp_size: Vector2 = get_viewport_rect().size
	var scale_x: float = vp_size.x / float(win_size.x)
	var scale_y: float = vp_size.y / float(win_size.y)
	var inset_l: int = maxi(12, int(ceil(float(safe.position.x) * scale_x)))
	var inset_t: int = maxi(8, int(ceil(float(safe.position.y) * scale_y)))
	var inset_r: int = maxi(12, int(ceil(float(maxi(0, win_size.x - safe.end.x)) * scale_x)))
	var inset_b: int = maxi(8, int(ceil(float(maxi(0, win_size.y - safe.end.y)) * scale_y)))
	root_margin.add_theme_constant_override("margin_left", inset_l)
	root_margin.add_theme_constant_override("margin_top", inset_t)
	root_margin.add_theme_constant_override("margin_right", inset_r)
	root_margin.add_theme_constant_override("margin_bottom", inset_b)


func _exit_tree() -> void:
	if EventBus.game_saved.is_connected(_on_game_saved):
		EventBus.game_saved.disconnect(_on_game_saved)
	if get_viewport() != null and get_viewport().size_changed.is_connected(_apply_safe_area_margins):
		get_viewport().size_changed.disconnect(_apply_safe_area_margins)


func _active_spit() -> DonerSpitScript:
	return beef_spit if _active_spit_type == "beef" else chicken_spit


func _fade_swap(from_node: Control, to_node: Control, on_mid: Callable = Callable()) -> void:
	if _is_switching_station or from_node == to_node:
		return
	_is_switching_station = true
	var tw_out: Tween = create_tween()
	tw_out.tween_property(from_node, "modulate:a", 0.0, 0.14)
	tw_out.tween_callback(func() -> void:
		from_node.visible = false
		from_node.modulate.a = 1.0
		if on_mid.is_valid():
			on_mid.call()
		to_node.modulate.a = 0.0
		to_node.visible = true
		var tw_in: Tween = create_tween()
		tw_in.tween_property(to_node, "modulate:a", 1.0, 0.18)
		tw_in.tween_callback(func() -> void: _is_switching_station = false)
	)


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


func _build_ingredient_bins() -> void:
	for t in TOPPINGS:
		var bin: IngredientBinScript = IngredientBinScript.new()
		bin.ingredient_name = t
		bin.unit_cost = int(ShopCatalogScript.INGREDIENT_COSTS.get(t, 2))
		bin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bin.bin_selected.connect(func(ing_name: String) -> void: _select_tool(ing_name))
		bins_row.add_child(bin)
		_bin_nodes[t] = bin


func _on_drink_selected(drink_name: String) -> void:
	_chosen_drink = drink_name
	if _chosen_drink != "":
		var cost: int = int(ShopCatalogScript.DRINK_COSTS.get(_chosen_drink, 8))
		reaction_label.text = "İçecek seçildi: %s (Maliyet: %d TL)" % [_chosen_drink, cost]
	else:
		reaction_label.text = "İçecek bırakıldı."
	_refresh_tray()


func _open_market() -> void:
	_is_modal_open = true
	market_feedback.text = "Kasa: %d TL" % GameState.money
	for child in market_list.get_children():
		child.queue_free()

	for up in ShopCatalogScript.UPGRADES:
		var up_id: String = str(up["id"])
		var owned: bool = bool(GameState.upgrades.get(up_id, false))
		var cost: int = int(up["cost"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s — %s" % [str(up["name"]), str(up["desc"])]
		lbl.add_theme_font_size_override("font_size", 13)
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(118, 34)
		if owned:
			btn.text = "Alındı"
			btn.disabled = true
		else:
			btn.text = "%d TL Al" % cost
			btn.pressed.connect(func() -> void: _buy_upgrade(up_id, str(up["name"]), cost))
		row.add_child(btn)
		market_list.add_child(row)

	market_panel.visible = true


func _buy_upgrade(up_id: String, up_name: String, cost: int) -> void:
	if GameState.money < cost:
		market_feedback.text = "%s için %d TL lazım!" % [up_name, cost]
		return
	GameState.add_money(-cost)
	GameState.upgrades[up_id] = true
	SaveManager.save_game(0)
	market_feedback.text = "%s satın alındı! Hayırlı olsun usta." % up_name
	_refresh_hud()
	_open_market()


func _close_market() -> void:
	market_panel.visible = false
	_is_modal_open = false


func _enter_morning_idle() -> void:
	_is_day_closed = false
	_is_modal_open = false
	_inspection_done_today = false
	closing_panel.visible = false
	inspector_panel.visible = false
	morning_panel.visible = false
	market_panel.visible = false
	DayCycleManager.current_phase = DayCycleManager.Phase.MORNING
	EventBus.phase_changed.emit(DayCycleManager.get_phase_name())
	chicken_spit.reset_spit()
	chicken_spit.meat_remaining = 0.0
	beef_spit.reset_spit()
	beef_spit.meat_remaining = 0.0
	_active_spit_type = "chicken"
	chicken_spit.visible = true
	beef_spit.visible = false
	chicken_spit.set_heat_level(DonerSpitScript.HeatLevel.OFF)
	beef_spit.set_heat_level(DonerSpitScript.HeatLevel.OFF)
	_sync_heat_ui()
	prep_board.set_hygiene_level(GameState.hygiene)
	_chicken_tray_buffer.clear()
	_beef_tray_buffer.clear()
	_order_queue.clear()
	_current_order_idx = 0
	_clock_minutes = 540.0
	_update_tray_buttons()
	customer_name_label.text = "Dükkân Hazır — Şiş Boş"
	order_label.text = "Yukarıdaki 'Toptancı' butonuna basıp Rıza Usta'yı çağır."
	tea_btn.disabled = true
	patience_bar.value = 0.0
	reaction_label.text = "Şiş boş! Rıza Usta'dan tavuk alıp dükkânı açabilirsin."
	_refresh_hud()


func _close_morning_supplier() -> void:
	morning_panel.visible = false
	_is_modal_open = false


func _open_morning_supplier() -> void:
	_is_day_closed = false
	_is_modal_open = true
	closing_panel.visible = false
	inspector_panel.visible = false
	market_panel.visible = false
	# Keep SERVICE phase if the shop is already open so mid-day restocks never reset the day!
	if _order_queue.is_empty():
		_inspection_done_today = false
		DayCycleManager.current_phase = DayCycleManager.Phase.MORNING
		EventBus.phase_changed.emit(DayCycleManager.get_phase_name())

	var offer: Dictionary = EsnafEventsScript.get_supplier_offer(GameState.current_day, _spit_size_mult)
	morning_title_label.text = str(offer["title"])
	morning_line_label.text = str(offer["line"])
	morning_feedback_label.text = "Kasa: %d TL | Borç: %d TL | Hijyen: %d" % [GameState.money, GameState.debt, GameState.hygiene]
	_refresh_supplier_prices()
	beef_buy_row.visible = bool(GameState.unlocked_stations.get("beef_doner", false))
	pay_debt_btn.visible = GameState.debt > 0
	unlock_beef_btn.visible = not bool(GameState.unlocked_stations.get("beef_doner", false))
	_select_spit_size(_spit_size_mult)
	morning_panel.visible = true
	_refresh_hud()


func _refresh_supplier_prices() -> void:
	var offer: Dictionary = EsnafEventsScript.get_supplier_offer(GameState.current_day, _spit_size_mult)
	buy_quality_cash_btn.text = "İyi Tavuk — %d TL (Nakit)" % int(offer["quality_price"])
	buy_quality_credit_btn.text = "İyi Tavuk — %d TL (Veresiye)" % int(offer["quality_price"])
	buy_cheap_cash_btn.text = "Ucuz Tavuk — %d TL (Nakit)" % int(offer["cheap_price"])
	buy_cheap_credit_btn.text = "Ucuz Tavuk — %d TL (Veresiye)" % int(offer["cheap_price"])
	buy_beef_cash_btn.text = "Et Döner — %d TL (Nakit)" % int(offer["beef_price"])
	buy_beef_credit_btn.text = "Et Döner — %d TL (Veresiye)" % int(offer["beef_price"])


func _select_spit_size(mult: float) -> void:
	_spit_size_mult = mult
	size_small_btn.button_pressed = is_equal_approx(mult, 0.60)
	size_med_btn.button_pressed = is_equal_approx(mult, 1.00)
	size_large_btn.button_pressed = is_equal_approx(mult, 1.40)
	_refresh_supplier_prices()


func _on_unlock_beef_pressed() -> void:
	var cost: int = 300
	if GameState.money < cost:
		morning_feedback_label.text = "Et döner şişi için %d TL lazım." % cost
		return
	GameState.add_money(-cost)
	GameState.unlocked_stations["beef_doner"] = true
	unlock_beef_btn.visible = false
	SaveManager.save_game(0)
	morning_feedback_label.text = "Et Döner şişi açıldı! Artık Et ve Karışık siparişler de gelecek."
	_refresh_hud()


func _handle_supplier_buy(quality: String, on_credit: bool) -> void:
	var res: Dictionary = EsnafEventsScript.buy_chicken(quality, on_credit, _spit_size_mult)
	if not bool(res["ok"]):
		morning_feedback_label.text = str(res["message"])
		return
	_meat_quality = quality
	SaveManager.save_game(0)
	morning_panel.visible = false
	_is_modal_open = false
	chicken_spit.reset_spit()
	chicken_spit.meat_remaining = 100.0 * _spit_size_mult
	chicken_spit.set_heat_level(DonerSpitScript.HeatLevel.MEDIUM)
	if _order_queue.is_empty():
		_begin_service_day()
	else:
		_sync_heat_ui()
		_refresh_hud()
	reaction_label.text = str(res["message"])


func _handle_beef_buy(on_credit: bool) -> void:
	var res: Dictionary = EsnafEventsScript.buy_beef(on_credit, _spit_size_mult)
	if not bool(res["ok"]):
		morning_feedback_label.text = str(res["message"])
		return
	SaveManager.save_game(0)
	morning_panel.visible = false
	_is_modal_open = false
	beef_spit.reset_spit()
	beef_spit.meat_remaining = 100.0 * _spit_size_mult
	beef_spit.set_heat_level(DonerSpitScript.HeatLevel.OFF)
	if _order_queue.is_empty():
		_begin_service_day()
	else:
		spit_switch_btn.visible = true
		tray_beef_btn.visible = true
		_sync_heat_ui()
		_refresh_hud()
	reaction_label.text = str(res["message"])


func _on_pay_debt_pressed() -> void:
	var res: Dictionary = EsnafEventsScript.pay_debt_chunk()
	if bool(res["ok"]):
		SaveManager.save_game(0)
	morning_feedback_label.text = str(res["message"])
	pay_debt_btn.visible = GameState.debt > 0
	_refresh_hud()


func _on_clean_pressed() -> void:
	_hygiene_float = minf(100.0, _hygiene_float + 28.0)
	GameState.hygiene = int(round(_hygiene_float))
	if prep_board != null:
		prep_board.set_hygiene_level(GameState.hygiene)
	reaction_label.text = "Tezgâh silindi! Hijyen: %d/100" % GameState.hygiene
	_refresh_hud()


func _on_tea_pressed() -> void:
	if _tea_given_this_customer or _current_order_idx >= _order_queue.size():
		return
	_tea_given_this_customer = true
	tea_btn.disabled = true
	var has_kettle: bool = bool(GameState.upgrades.get("big_kettle", false))
	var bonus_sec: float = 28.0 if has_kettle else 18.0
	var bonus_rep: int = 2 if has_kettle else 1
	_patience_left = minf(_patience_max, _patience_left + bonus_sec)
	patience_bar.value = _patience_left
	GameState.add_reputation(bonus_rep)
	reaction_label.text = "Çay ikram edildi! Sabır +%d sn (İtibar +%d)." % [int(bonus_sec), bonus_rep]
	_refresh_hud()


func _get_double_lavas_cost() -> int:
	return 4 if bool(GameState.upgrades.get("lavas_deal", false)) else int(ShopCatalogScript.DOUBLE_LAVAS_COST)


func _on_double_lavas_toggled(pressed: bool) -> void:
	if _chosen_bread != "Lavaş":
		_double_lavas = false
		double_lavas_btn.set_pressed_no_signal(false)
		return
	_double_lavas = pressed
	if prep_board != null:
		prep_board.set_double_lavas(_double_lavas)
	_refresh_tray()
	reaction_label.text = ("Çift lavaş eklendi (+%d₺ maliyet)." % _get_double_lavas_cost()) if _double_lavas else "Tek lavaşa dönüldü."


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
	SaveManager.save_game(0)
	_refresh_hud()


func _begin_service_day() -> void:
	_is_day_closed = false
	closing_panel.visible = false
	_day_earned = 0
	_day_ingredient_cost = 0
	_day_happy = 0
	_day_upset = 0
	_current_order_idx = 0
	var has_chicken: bool = chicken_spit.meat_remaining > 0.0
	var has_beef: bool = beef_spit.meat_remaining > 0.0
	_order_queue = OrderManagerScript.create_day_queue(5, has_chicken, has_beef)
	var beef_on: bool = bool(GameState.unlocked_stations.get("beef_doner", false))
	spit_switch_btn.visible = beef_on
	tray_beef_btn.visible = beef_on
	_active_spit_type = "chicken"
	chicken_spit.visible = true
	beef_spit.visible = false
	spit_switch_btn.text = "Şiş: Tavuk"
	spit_switch_btn.modulate = Color.WHITE
	prep_board.set_hygiene_level(GameState.hygiene)
	_chicken_tray_buffer.clear()
	_beef_tray_buffer.clear()
	_order_queue.clear()
	_current_order_idx = 0
	_clock_minutes = 540.0
	_update_tray_buttons()
	_sync_heat_ui()
	chicken_spit.set_knife_equipped(true)
	beef_spit.set_knife_equipped(true)
	knife_btn.button_pressed = true
	DayCycleManager.current_phase = DayCycleManager.Phase.SERVICE
	EventBus.phase_changed.emit(DayCycleManager.get_phase_name())
	_clear_prep()
	_load_current_customer()
	_refresh_hud()


func _process(delta: float) -> void:
	if _is_day_closed or _is_modal_open:
		return

	# Advance shop clock smoothly during active service (09:00 -> 22:00)
	if DayCycleManager.current_phase == DayCycleManager.Phase.SERVICE:
		_clock_minutes = minf(1320.0, _clock_minutes + delta * 2.5)
		# Counter genuinely gets dirty over time during service!
		var dirt_rate: float = 0.45 if bool(GameState.upgrades.get("vent_hood", false)) else 0.95
		_hygiene_float = maxf(0.0, _hygiene_float - dirt_rate * delta)
		var new_h: int = int(round(_hygiene_float))
		if new_h != GameState.hygiene:
			GameState.hygiene = new_h
			prep_board.set_hygiene_level(GameState.hygiene)
		_clock_hud_accum += delta
		if _clock_hud_accum >= 0.4:
			_clock_hud_accum = 0.0
			_refresh_hud()

	var has_warmer: bool = bool(GameState.upgrades.get("tray_warmer", false))
	if not has_warmer:
		var any_cooled: bool = false
		for b in [_chicken_tray_buffer, _beef_tray_buffer]:
			for item in b:
				item["age"] = float(item.get("age", 0.0)) + delta
				if float(item["age"]) >= TRAY_COOL_SECONDS and not bool(item.get("cold", false)):
					item["cold"] = true
					any_cooled = true
		if any_cooled:
			_update_tray_buttons()

	var active: DonerSpitScript = _active_spit()
	var front_state: String = active.get_front_cook_state()
	var active_label: String = "Et" if _active_spit_type == "beef" else "Tavuk"
	spit_status_label.text = "%s — Ön Yüz: %s  |  Kalan: %%%d" % [
		active_label,
		active.get_cook_label_tr(front_state),
		int(round(active.meat_remaining)),
	]

	_update_other_spit_warning(delta)

	if _current_order_idx < _order_queue.size():
		_patience_left = maxf(0.0, _patience_left - delta)
		patience_bar.value = _patience_left
		if _patience_left <= 0.0:
			_handle_patience_expired()


func _update_other_spit_warning(delta: float) -> void:
	if not spit_switch_btn.visible:
		return
	var other_spit: DonerSpitScript = chicken_spit if _active_spit_type == "beef" else beef_spit
	var other_name: String = "TAVUK" if _active_spit_type == "beef" else "ET"
	var base_label: String = "Şiş: Et" if _active_spit_type == "beef" else "Şiş: Tavuk"

	if other_spit.is_heat_on() and other_spit.get_max_cook_level() >= 0.72:
		_warn_pulse_time += delta * 7.5
		var pulse: float = 0.5 + 0.5 * sin(_warn_pulse_time)
		var is_burning: bool = other_spit.get_max_cook_level() >= 1.02
		var hot_col: Color = Color(1.0, 0.25, 0.14) if is_burning else Color(1.0, 0.58, 0.18)
		spit_switch_btn.modulate = Color.WHITE.lerp(hot_col, 0.35 + 0.65 * pulse)
		spit_switch_btn.text = ("🔥 %s YANIYOR!" % other_name) if is_burning else ("⚠ %s Kızardı" % other_name)
	else:
		spit_switch_btn.modulate = Color.WHITE
		spit_switch_btn.text = base_label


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
	_tea_given_this_customer = false
	tea_btn.disabled = false
	reaction_label.text = "Yeni müşteri geldi!"
	_refresh_hud()


func _on_heat_slider_changed(val: float) -> void:
	var level: int = clampi(int(round(val)), 0, 3)
	_active_spit().set_heat_level(level)
	heat_label.text = "Ateş: %s" % HEAT_NAMES[level]


func _sync_heat_ui() -> void:
	var level: int = int(_active_spit().heat_level)
	heat_slider.set_value_no_signal(float(level))
	heat_label.text = "Ateş: %s" % HEAT_NAMES[level]


func _on_knife_toggled() -> void:
	var eq: bool = knife_btn.button_pressed
	chicken_spit.set_knife_equipped(eq)
	beef_spit.set_knife_equipped(eq)
	if eq:
		_active_tool = ""
		_update_tool_visuals()
		prep_board.set_active_tool("")
		reaction_label.text = "Elinde: Döner Bıçağı — Şişin üstünde aşağı kaydırarak tepsiye kes!"
	else:
		reaction_label.text = "Bıçak bırakıldı."


func _select_bread(bread: String) -> void:
	var changed_bread: bool = (_chosen_bread != "" and bread != _chosen_bread)
	_chosen_bread = bread
	if bread_tray != null:
		bread_tray.set_selected_bread(bread)
	if prep_board != null:
		if changed_bread:
			prep_board.clear_all()
		prep_board.set_bread(_chosen_bread)
	var is_lavas: bool = (bread == "Lavaş")
	double_lavas_btn.disabled = not is_lavas
	double_lavas_btn.text = "Çift Lavaş (+%d₺)" % _get_double_lavas_cost()
	if not is_lavas or changed_bread:
		_double_lavas = false
		double_lavas_btn.set_pressed_no_signal(false)
		if prep_board != null:
			prep_board.set_double_lavas(false)
	if changed_bread:
		_refresh_tray()
		reaction_label.text = "Ekmek değiştirildi (%s) — önceki malzemeler temizlendi." % bread
	elif bread != "":
		reaction_label.text = "Tezgâha kondu: %s" % bread


func _on_spit_switched() -> void:
	if _is_switching_station:
		return
	var from_spit: DonerSpitScript = _active_spit()
	var next_type: String = "beef" if _active_spit_type == "chicken" else "chicken"
	var to_spit: DonerSpitScript = beef_spit if next_type == "beef" else chicken_spit
	_fade_swap(from_spit, to_spit, func() -> void:
		_active_spit_type = next_type
		spit_switch_btn.modulate = Color.WHITE
		spit_switch_btn.text = "Şiş: Et" if next_type == "beef" else "Şiş: Tavuk"
		_sync_heat_ui()
		_update_tray_buttons()
	)


func _select_tool(tool_name: String) -> void:
	if _active_tool == tool_name:
		_active_tool = ""
	else:
		_active_tool = tool_name
		chicken_spit.set_knife_equipped(false)
		beef_spit.set_knife_equipped(false)
		knife_btn.button_pressed = false
	_update_tool_visuals()
	if prep_board != null:
		prep_board.set_active_tool(_active_tool)
	if _active_tool != "":
		reaction_label.text = "Elinde: %s — Lavaşın/ekmeğin üstünde sürükleyerek ekle!" % _active_tool
	else:
		reaction_label.text = "Malzeme bırakıldı."


func _update_tool_visuals() -> void:
	for k in _bin_nodes.keys():
		(_bin_nodes[k] as IngredientBinScript).set_selected(k == _active_tool)
	tray_chicken_btn.button_pressed = (_active_tool == "Tavuk")
	tray_beef_btn.button_pressed = (_active_tool == "Et")


func _update_tray_buttons() -> void:
	tray_chicken_btn.text = "Tavuk Tepsi: %d" % _chicken_tray_buffer.size()
	tray_beef_btn.text = "Et Tepsi: %d" % _beef_tray_buffer.size()
	chicken_spit.set_tray_items(_chicken_tray_buffer)
	beef_spit.set_tray_items(_beef_tray_buffer)


func _on_sort_tray_pressed() -> void:
	var removed: int = 0
	for i in range(_chicken_tray_buffer.size() - 1, -1, -1):
		var c: String = str(_chicken_tray_buffer[i].get("cook", "juicy"))
		if c == "raw" or c == "burned":
			_chicken_tray_buffer.remove_at(i)
			removed += 1
	for i in range(_beef_tray_buffer.size() - 1, -1, -1):
		var c_b: String = str(_beef_tray_buffer[i].get("cook", "juicy"))
		if c_b == "raw" or c_b == "burned":
			_beef_tray_buffer.remove_at(i)
			removed += 1
	_update_tray_buttons()
	if removed > 0:
		reaction_label.text = "Ayıklandı: %d çiğ/yanık parça çöpe atıldı!" % removed
	else:
		reaction_label.text = "Tepside çiğ veya yanık et yok, tertemiz!"


func _on_slice_dropped_in_tray(meat_type: String, cook_state: String, thickness: String) -> void:
	if _is_day_closed:
		return
	var piece := {"meat_type": meat_type, "cook": cook_state, "thickness": thickness, "age": 0.0, "cold": false}
	_hygiene_float = maxf(0.0, _hygiene_float - (1.0 if bool(GameState.upgrades.get("vent_hood", false)) else 2.0))
	GameState.hygiene = int(round(_hygiene_float))
	prep_board.set_hygiene_level(GameState.hygiene)
	if meat_type == "beef":
		_beef_tray_buffer.append(piece)
	else:
		_chicken_tray_buffer.append(piece)
	_update_tray_buttons()
	var cook_tr: String = _active_spit().get_cook_label_tr(cook_state)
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
	_hygiene_float = maxf(0.0, _hygiene_float - 0.8)
	GameState.hygiene = int(round(_hygiene_float))
	prep_board.set_hygiene_level(GameState.hygiene)
	_refresh_tray()


func _on_spit_emptied(meat_type: String) -> void:
	var label_tr: String = "Et" if meat_type == "beef" else "Tavuk"
	reaction_label.text = "%s şişi bitti! Tepsideki etle devam edebilir veya Toptancı'dan yeni şiş alabilirsin." % label_tr


func _calculate_current_cost() -> int:
	var cost: int = 0
	if prep_board != null:
		var counts: Dictionary = prep_board.get_topping_counts()
		for k in counts.keys():
			cost += int(counts[k]) * int(ShopCatalogScript.INGREDIENT_COSTS.get(str(k), 2))
	if _chosen_drink != "":
		cost += int(ShopCatalogScript.DRINK_COSTS.get(_chosen_drink, 8))
	if _double_lavas and _chosen_bread == "Lavaş":
		cost += _get_double_lavas_cost()
	return cost


func _refresh_tray() -> void:
	var placed_meat: Array[Dictionary] = prep_board.get_meat_slices() if prep_board != null else []
	var meat_text: String = "Et yok"
	if not placed_meat.is_empty():
		var parts: PackedStringArray = PackedStringArray()
		for s in placed_meat:
			var m_tr: String = "Et" if str(s.get("meat_type", "chicken")) == "beef" else "Tavuk"
			var c_tr: String = _active_spit().get_cook_label_tr(str(s["cook"]))
			parts.append("%s/%s" % [m_tr, c_tr])
		meat_text = "Lavaşta (%d): %s" % [placed_meat.size(), " • ".join(parts)]

	var top_parts: PackedStringArray = PackedStringArray()
	if prep_board != null:
		var counts: Dictionary = prep_board.get_topping_counts()
		for k in counts.keys():
			top_parts.append("%s: %d" % [str(k), int(counts[k])])

	_current_order_cost = _calculate_current_cost()
	var cost_text: String = "Maliyet: -%d₺" % _current_order_cost if _current_order_cost > 0 else "Maliyet: 0₺"
	if top_parts.is_empty():
		tray_label.text = "%s  |  %s" % [meat_text, cost_text]
	else:
		tray_label.text = "%s  |  %s  |  %s" % [meat_text, ", ".join(top_parts), cost_text]


func _clear_prep() -> void:
	_active_tool = ""
	_chosen_bread = ""
	_chosen_drink = ""
	_double_lavas = false
	double_lavas_btn.disabled = true
	double_lavas_btn.set_pressed_no_signal(false)
	drink_fridge.set_selected_drink("")
	bread_tray.set_selected_bread("")
	_update_tool_visuals()
	if prep_board != null:
		prep_board.clear_all()
		prep_board.set_bread("")
		prep_board.set_active_tool("")
	_refresh_tray()


func _on_serve_pressed() -> void:
	if _is_day_closed or _current_order_idx >= _order_queue.size():
		return
	if _chosen_bread == "":
		reaction_label.text = "Önce soldaki sepetten bir ekmek seç!"
		return
	var order: Dictionary = _order_queue[_current_order_idx]
	var counts: Dictionary = prep_board.get_topping_counts()
	var meat_slices: Array[Dictionary] = prep_board.get_meat_slices()
	var result: Dictionary = OrderManagerScript.evaluate_order(order, _chosen_bread, counts, meat_slices, _chosen_drink, _double_lavas)
	if str(result.get("tag", "")) == "no_meat":
		reaction_label.text = str(result["reaction"])
		return

	prep_board.trigger_wrap_flash()
	var ing_cost: int = _calculate_current_cost()
	var payment: int = int(result["payment"])
	var rep_delta: int = int(result["reputation_delta"])
	if _meat_quality == "quality" and bool(result["ok"]):
		payment += 12
	elif _meat_quality == "cheap":
		GameState.hygiene = maxi(0, GameState.hygiene - 4)
	if bool(GameState.upgrades.get("fancy_sign", false)) and bool(result["ok"]):
		payment += 10

	var dirty_step: float = 4.0 if bool(GameState.upgrades.get("vent_hood", false)) else 8.0
	_hygiene_float = maxf(0.0, _hygiene_float - dirty_step)
	GameState.hygiene = int(round(_hygiene_float))
	prep_board.set_hygiene_level(GameState.hygiene)

	var net_delta: int = payment - ing_cost
	GameState.add_money(net_delta)
	GameState.add_reputation(rep_delta)
	_day_earned += payment
	_day_ingredient_cost += ing_cost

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

	_is_modal_open = true
	if _portraits.has(cust_id):
		feedback_portrait.texture = _portraits[cust_id]
		feedback_portrait.visible = true
	else:
		feedback_portrait.visible = false
	feedback_title_label.text = cust_name
	feedback_verdict_label.text = verdict_text
	feedback_quote_label.text = "\"%s\"" % str(result["reaction"])
	feedback_reward_label.text = "Satış: +%d TL  |  Malzeme: -%d TL  |  Net: %+d TL  |  İtibar %+d" % [payment, ing_cost, net_delta, rep_delta]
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
	var net_profit: int = _day_earned - _day_ingredient_cost
	var wasted_chicken: int = int(round(chicken_spit.meat_remaining))
	var wasted_beef: int = int(round(beef_spit.meat_remaining))
	chicken_spit.meat_remaining = 0.0
	beef_spit.meat_remaining = 0.0
	EventBus.day_closed.emit(GameState.current_day, {
		"earned": _day_earned,
		"ingredient_cost": _day_ingredient_cost,
		"net": net_profit,
		"wasted_chicken": wasted_chicken,
		"wasted_beef": wasted_beef,
		"happy": _day_happy,
		"upset": _day_upset,
	})
	closing_summary_label.text = (
		"Gün %d Tamamlandı\n\n" % GameState.current_day +
		"Satış: %d TL  |  Malzeme Gideri: -%d TL\n" % [_day_earned, _day_ingredient_cost] +
		"Net Kâr: %d TL\n" % net_profit +
		"Çöpe Giden Et: Tavuk %%%d | Et %%%d (ekstra ceza yok)\n" % [wasted_chicken, wasted_beef] +
		"Memnun: %d  |  Şikâyet: %d\n" % [_day_happy, _day_upset] +
		"Kasa: %d TL  |  Borç: %d TL  |  İtibar: %d/100" % [GameState.money, GameState.debt, GameState.reputation]
	)
	closing_panel.visible = true
	SaveManager.save_game(0)
	_refresh_hud()


func _start_next_day() -> void:
	DayCycleManager.start_day(GameState.current_day + 1)
	SaveManager.save_game(0)
	_enter_morning_idle()


func _on_save_pressed() -> void:
	SaveManager.save_game(0)


func _on_game_saved(_slot: int, success: bool) -> void:
	if not _is_day_closed:
		reaction_label.text = "Kaydedildi." if success else "Kayıt başarısız."


func _get_clock_text() -> String:
	var total_m: int = int(floor(_clock_minutes))
	var hh: int = (total_m / 60) % 24
	var mm: int = total_m % 60
	return "%02d:%02d" % [hh, mm]


func _refresh_hud() -> void:
	top_stats_label.text = "Gün %d  |  %s  |  %d TL  |  Borç: %d TL  |  İtibar: %d  |  Hijyen: %d" % [
		GameState.current_day,
		_get_clock_text(),
		GameState.money,
		GameState.debt,
		GameState.reputation,
		GameState.hygiene,
	]
