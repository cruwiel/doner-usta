extends Node
## Central signal bus to keep gameplay, economy, and narrative decoupled.

signal day_started(day_number: int)
signal phase_changed(new_phase: String)
signal day_closed(day_number: int, summary: Dictionary)

signal money_changed(new_amount: int, delta: int)
signal debt_changed(new_amount: int, delta: int)
signal reputation_changed(new_value: int, delta: int)

signal heat_level_changed(station_id: String, heat_level: int)
signal meat_sliced(station_id: String, quality: String, amount: int)
signal meat_burned(station_id: String)

signal order_completed(order_data: Dictionary, satisfaction: int, payment: int)
signal order_failed(order_data: Dictionary, reason: String)

signal inspection_triggered(inspector_id: String, reason: String)
signal bribe_attempted(target_id: String, amount: int, accepted: bool)
signal dialogue_requested(dialogue_id: String)

signal game_saved(slot: int, success: bool)
signal game_loaded(slot: int, success: bool)
