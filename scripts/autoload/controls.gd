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
	"toggle_help": [KEY_H],
	# Control groups: Ctrl and the key stores the selection, the key alone
	# recalls it, and pressing it twice flies the camera there.
	"group_1": [KEY_F1],
	"group_2": [KEY_F2],
	"group_3": [KEY_F3],
	"group_4": [KEY_F4],
	"group_5": [KEY_F5],
	"group_6": [KEY_F6],
	"group_7": [KEY_F7],
	"group_8": [KEY_F8],
	"next_idle": [KEY_PERIOD],
	"call_to_arms": [KEY_COMMA],
	"unleash": [KEY_U],
	"gesture_slap": [KEY_Z],
	"gesture_flick": [KEY_F],
	"gesture_point": [KEY_G],
	"clear_selection": [KEY_ESCAPE],
	"build_menu": [KEY_B],
	"ceremony_menu": [KEY_C],
	"curse_menu": [KEY_V],
	"build_rotate": [KEY_R],
	"build_choice_1": [KEY_1],
	"build_choice_2": [KEY_2],
	"build_choice_3": [KEY_3],
	"build_choice_4": [KEY_4],
	"build_choice_5": [KEY_5],
	"build_choice_6": [KEY_6],
	"build_choice_7": [KEY_7],
	"build_choice_8": [KEY_8],
	"build_choice_9": [KEY_9],
	"build_choice_10": [KEY_0],
	"build_choice_11": [KEY_QUOTELEFT],
	"build_choice_12": [KEY_BRACKETLEFT],
	"build_choice_13": [KEY_BRACKETRIGHT],
	"build_choice_14": [KEY_BACKSLASH],
	"build_choice_15": [KEY_SEMICOLON],
	"build_choice_16": [KEY_APOSTROPHE],
	"build_choice_17": [KEY_SLASH],
	"build_choice_18": [KEY_G],
	"build_choice_19": [KEY_F],
	"build_choice_20": [KEY_Y],
	"build_choice_21": [KEY_T],
	"build_choice_22": [KEY_X],
	"build_choice_23": [KEY_J],
	"build_choice_24": [KEY_N],
	"miracle_1": [KEY_1],
	"miracle_2": [KEY_2],
	"miracle_3": [KEY_3],
	"miracle_4": [KEY_4],
	"miracle_5": [KEY_5],
	"miracle_6": [KEY_6],
	"miracle_7": [KEY_7],
	"miracle_8": [KEY_8],
	"miracle_9": [KEY_9],
	"miracle_10": [KEY_0],
	"miracle_11": [KEY_QUOTELEFT],
	"miracle_12": [KEY_BRACKETLEFT],
	"miracle_13": [KEY_BRACKETRIGHT],
	"miracle_14": [KEY_BACKSLASH],
	"miracle_15": [KEY_SEMICOLON],
	"miracle_16": [KEY_APOSTROPHE],
	"miracle_17": [KEY_SLASH],
	"pause": [KEY_P, KEY_PAUSE],
	"speed_up": [KEY_EQUAL, KEY_KP_ADD],
	"speed_down": [KEY_MINUS, KEY_KP_SUBTRACT],
	"restart": [KEY_ENTER, KEY_KP_ENTER],
	"mute_sound": [KEY_M],
	"chronicle": [KEY_K],
	# Esc opens the menu when nothing else needs it; F10 always does.
	"game_menu": [KEY_ESCAPE, KEY_F10],
	"game_menu_always": [KEY_F10],
	"quick_save": [KEY_F9],
	"quick_load": [KEY_F12],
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
