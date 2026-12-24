extends Node
## Controls the daily state machine: MORNING -> SERVICE -> CLOSING.

enum Phase {
	MORNING,
	SERVICE,
	CLOSING,
}

var current_phase: Phase = Phase.MORNING


func get_phase_name() -> String:
	match current_phase:
		Phase.MORNING:
			return "MORNING"
		Phase.SERVICE:
			return "SERVICE"
		Phase.CLOSING:
			return "CLOSING"
	return "MORNING"


func start_day(day_number: int) -> void:
	GameState.current_day = day_number
	current_phase = Phase.MORNING
	EventBus.day_started.emit(GameState.current_day)
	EventBus.phase_changed.emit(get_phase_name())


func advance_phase() -> void:
	match current_phase:
		Phase.MORNING:
			current_phase = Phase.SERVICE
			EventBus.phase_changed.emit(get_phase_name())
		Phase.SERVICE:
			current_phase = Phase.CLOSING
			EventBus.phase_changed.emit(get_phase_name())
			EventBus.day_closed.emit(GameState.current_day, {
				"money": GameState.money,
				"debt": GameState.debt,
				"reputation": GameState.reputation,
			})
		Phase.CLOSING:
			start_day(GameState.current_day + 1)
