extends Node
## Explicit 2D gameplay state machine for StoneShot 2D.

signal state_changed(old_state: State, new_state: State)

enum State {
	BOOT,
	MAIN_MENU,
	LEVEL_SELECT,
	READY,
	AIMING,
	STONE_MOVING,
	COMPLETE,
	FAILED,
	PAUSED,
}

const VALID_TRANSITIONS := {
	State.BOOT: [State.MAIN_MENU, State.READY],
	State.MAIN_MENU: [State.LEVEL_SELECT, State.READY],
	State.LEVEL_SELECT: [State.MAIN_MENU, State.READY],
	State.READY: [State.AIMING, State.STONE_MOVING, State.PAUSED, State.MAIN_MENU, State.LEVEL_SELECT],
	State.AIMING: [State.READY, State.STONE_MOVING, State.PAUSED],
	State.STONE_MOVING: [State.READY, State.COMPLETE, State.FAILED, State.PAUSED],
	State.COMPLETE: [State.READY, State.LEVEL_SELECT, State.MAIN_MENU],
	State.FAILED: [State.READY, State.LEVEL_SELECT, State.MAIN_MENU],
	State.PAUSED: [State.READY, State.AIMING, State.STONE_MOVING, State.LEVEL_SELECT, State.MAIN_MENU],
}

var current_state: State = State.BOOT
var _state_before_pause: State = State.READY

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func can_aim() -> bool:
	return current_state in [State.READY, State.AIMING]

func transition_to(next_state: State) -> bool:
	if current_state == next_state:
		return false
	var allowed: Array = VALID_TRANSITIONS.get(current_state, [])
	if not (next_state in allowed):
		return false
	var old_state := current_state
	if next_state == State.PAUSED:
		_state_before_pause = old_state
		get_tree().paused = true
	elif old_state == State.PAUSED:
		get_tree().paused = false
	current_state = next_state
	state_changed.emit(old_state, next_state)
	return true

func toggle_pause() -> void:
	if current_state == State.PAUSED:
		transition_to(_state_before_pause)
	elif current_state in [State.READY, State.AIMING, State.STONE_MOVING]:
		transition_to(State.PAUSED)
