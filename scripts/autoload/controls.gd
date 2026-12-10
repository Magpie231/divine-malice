extends Node
## Registers the default input bindings. Game code only ever names actions,
## never raw keys or buttons, so every control can be rebound later.
##
## Two hands: the left mouse button is the physical hand (grab, throw, drag
## the land); the right mouse button is the commanding hand (select, order).

const DEFAULT_KEYS := {
	"cam_forward": [KEY_W, KEY_UP],
	"cam_back": [KEY_S, KEY_DOWN],
	"cam_left": [KEY_A, KEY_LEFT],
	"cam_right": [KEY_D, KEY_RIGHT],
	"cam_rotate_left": [KEY_Q],
	"cam_rotate_right": [KEY_E],
	"cam_home": [KEY_HOME],
	"toggle_help": [KEY_F1],
	"clear_selection": [KEY_ESCAPE],
	"build_menu": [KEY_B],
	"build_rotate": [KEY_R],
	"build_choice_1": [KEY_1],
	"build_choice_2": [KEY_2],
	"build_choice_3": [KEY_3],
	"build_choice_4": [KEY_4],
	"build_choice_5": [KEY_5],
	"miracle_1": [KEY_1],
	"miracle_2": [KEY_2],
	"miracle_3": [KEY_3],
	"miracle_4": [KEY_4],
	"miracle_5": [KEY_5],
	"miracle_6": [KEY_6],
	"miracle_7": [KEY_7],
	"miracle_8": [KEY_8],
	"miracle_9": [KEY_9],
	"pause": [KEY_P, KEY_PAUSE],
	"speed_up": [KEY_EQUAL, KEY_KP_ADD],
	"speed_down": [KEY_MINUS, KEY_KP_SUBTRACT],
	"restart": [KEY_ENTER, KEY_KP_ENTER],
}

const DEFAULT_MOUSE := {
	"hand_primary": [MOUSE_BUTTON_LEFT],
	"hand_command": [MOUSE_BUTTON_RIGHT],
	"cam_orbit": [MOUSE_BUTTON_MIDDLE],
	"cam_zoom_in": [MOUSE_BUTTON_WHEEL_UP],
	"cam_zoom_out": [MOUSE_BUTTON_WHEEL_DOWN],
}


func _enter_tree() -> void:
	for action: String in DEFAULT_KEYS:
		_ensure_action(action)
		for key: Key in DEFAULT_KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
	for action: String in DEFAULT_MOUSE:
		_ensure_action(action)
		for button: MouseButton in DEFAULT_MOUSE[action]:
			var event := InputEventMouseButton.new()
			event.button_index = button
			InputMap.action_add_event(action, event)


func _ensure_action(action: String) -> void:
	if InputMap.has_action(action):
		InputMap.action_erase_events(action)
	else:
		InputMap.add_action(action)
