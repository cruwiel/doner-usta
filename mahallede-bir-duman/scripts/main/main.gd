extends Control

@onready var status_label: Label = %StatusLabel
@onready var feedback_label: Label = %FeedbackLabel
@onready var next_phase_button: Button = %NextPhaseButton
@onready var save_button: Button = %SaveButton
@onready var load_button: Button = %LoadButton


func _ready() -> void:
	next_phase_button.pressed.connect(_on_next_phase_pressed)
	save_button.pressed.connect(_on_save_pressed)
	load_button.pressed.connect(_on_load_pressed)

	EventBus.phase_changed.connect(_on_state_updated)
	EventBus.money_changed.connect(_on_value_updated)
	EventBus.debt_changed.connect(_on_value_updated)
	EventBus.reputation_changed.connect(_on_value_updated)
	EventBus.game_saved.connect(_on_game_saved)
	EventBus.game_loaded.connect(_on_game_loaded)

	_refresh_status()


func _refresh_status() -> void:
	var stations: PackedStringArray = PackedStringArray()
	if GameState.unlocked_stations.get("chicken_doner", false):
		stations.append("Tavuk Döner")
	if GameState.unlocked_stations.get("beef_doner", false):
		stations.append("Et Döner")
	if GameState.unlocked_stations.get("ocakbasi", false):
		stations.append("Ocakbaşı")

	status_label.text = (
		"Gün: %d   |   Aşama: %s\n" % [GameState.current_day, DayCycleManager.get_phase_name()] +
		"Para: %d TL   |   Borç: %d TL (Vade: Gün %d)\n" % [GameState.money, GameState.debt, GameState.debt_due_day] +
		"İtibar: %d/100   |   Hijyen: %d/100   |   Bıçak: %d/100\n" % [GameState.reputation, GameState.hygiene, GameState.knife_sharpness] +
		"Açık Tezgâh: %s" % ", ".join(stations)
	)


func _on_state_updated(_phase: String) -> void:
	_refresh_status()


func _on_value_updated(_new_value: int, _delta: int) -> void:
	_refresh_status()


func _on_next_phase_pressed() -> void:
	DayCycleManager.advance_phase()
	feedback_label.text = "Aşama değişti: %s" % DayCycleManager.get_phase_name()


func _on_save_pressed() -> void:
	SaveManager.save_game(0)


func _on_load_pressed() -> void:
	SaveManager.load_game(0)


func _on_game_saved(_slot: int, success: bool) -> void:
	feedback_label.text = "Kayıt başarılı (slot 0)." if success else "Kayıt başarısız."


func _on_game_loaded(_slot: int, success: bool) -> void:
	feedback_label.text = "Kayıt yüklendi (slot 0)." if success else "Kayıt bulunamadı veya bozuk."
