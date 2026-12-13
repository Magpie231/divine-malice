extends Node
## Registers the input bindings. Game code only ever names actions, never
## raw keys or buttons, so every control can be rebound (roadmap 68): the
## game menu's Controls screen changes them, and the changes are kept in
## user://settings.cfg (section "controls") over the defaults below.
##
## Two hands: the left mouse button is the physical hand (grab, throw, drag
## the land); the right mouse button is the commanding hand (select, order).

## Emitted when a binding changes, so the help and the labels can follow.
signal bindings_changed

const PATH := "user://settings.cfg"
const SECTION := "controls"
## Each action has at most this many bindings on the Controls screen.
const SLOTS := 2
## Actions that must always keep a binding: without them the game can't
## be played or the menu reached.
const ESSENTIAL := ["hand_primary", "hand_command", "game_menu_always"]
## Keys whose names read badly, as the player sees them.
const KEY_NAMES := {
	KEY_QUOTELEFT: "`", KEY_BRACKETLEFT: "[", KEY_BRACKETRIGHT: "]", KEY_BACKSLASH: "\\", KEY_SEMICOLON: ";",
	KEY_APOSTROPHE: "'", KEY_SLASH: "/", KEY_PERIOD: ".", KEY_COMMA: ",", KEY_EQUAL: "=", KEY_MINUS: "-",
	KEY_ESCAPE: "Esc", KEY_KP_ADD: "Num +", KEY_KP_SUBTRACT: "Num -", KEY_KP_ENTER: "Num Enter",
	KEY_PAGEUP: "Page Up", KEY_PAGEDOWN: "Page Down",
}
const MOUSE_NAMES := {
	MOUSE_BUTTON_LEFT: "Left mouse", MOUSE_BUTTON_RIGHT: "Right mouse", MOUSE_BUTTON_MIDDLE: "Middle mouse",
	MOUSE_BUTTON_WHEEL_UP: "Wheel up", MOUSE_BUTTON_WHEEL_DOWN: "Wheel down",
	MOUSE_BUTTON_XBUTTON1: "Mouse 4", MOUSE_BUTTON_XBUTTON2: "Mouse 5",
}
## What each action is called on the Controls screen. The miracles and
## buildings are named by the menu from their own lists.
const LABELS := {
	"cam_forward": "Pan forward", "cam_back": "Pan back", "cam_left": "Pan left", "cam_right": "Pan right",
	"cam_rotate_left": "Turn left", "cam_rotate_right": "Turn right", "cam_orbit": "Rotate and tilt (hold)",
	"cam_zoom_in": "Zoom in", "cam_zoom_out": "Zoom out", "cam_home": "Back home",
	"hand_primary": "The hand: grab, throw, cast", "hand_command": "The commanding hand: select, order",
	"clear_selection": "Clear, put away, stop",
	"gesture_slap": "Slap", "gesture_flick": "Flick", "gesture_point": "Point",
	"next_idle": "The next idle follower", "call_to_arms": "To arms", "unleash": "Unleash the abominations",
	"group_1": "Group 1", "group_2": "Group 2", "group_3": "Group 3", "group_4": "Group 4",
	"group_5": "Group 5", "group_6": "Group 6", "group_7": "Group 7", "group_8": "Group 8",
	"build_menu": "Build menu", "build_rotate": "Turn the building", "ceremony_menu": "Ceremonies",
	"curse_menu": "Curses", "chronicle": "The chronicle", "ledger": "The ledger", "toggle_help": "The help",
	"game_menu": "The game menu (after Esc's other uses)", "game_menu_always": "The game menu, always",
	"pause": "Pause", "speed_up": "Faster", "speed_down": "Slower", "mute_sound": "Mute",
	"quick_save": "Quick save", "quick_load": "Quick load", "restart": "A new island (after a verdict)",
}
## The Controls screen's sections, in order.
const SECTIONS := [
	["The camera", ["cam_forward", "cam_back", "cam_left", "cam_right", "cam_rotate_left", "cam_rotate_right", "cam_orbit", "cam_zoom_in", "cam_zoom_out", "cam_home"]],
	["The hands", ["hand_primary", "hand_command", "clear_selection", "gesture_slap", "gesture_flick", "gesture_point"]],
	["Followers", ["next_idle", "call_to_arms", "unleash", "group_1", "group_2", "group_3", "group_4", "group_5", "group_6", "group_7", "group_8"]],
	["Menus", ["build_menu", "build_rotate", "ceremony_menu", "curse_menu", "chronicle", "ledger", "toggle_help", "game_menu", "game_menu_always"]],
	["Miracles", "miracle_"],
	["Buildings, ceremonies and curses", "build_choice_"],
	["The game", ["pause", "speed_up", "speed_down", "mute_sound", "quick_save", "quick_load", "restart"]],
]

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
	"build_choice_25": [KEY_L],
	"build_choice_26": [KEY_U],
	"build_choice_27": [KEY_I],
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
	"miracle_18": [KEY_I],
	"miracle_19": [KEY_O],
	"miracle_20": [KEY_T],
	"miracle_21": [KEY_L],
	"miracle_22": [KEY_X],
	"miracle_23": [KEY_N],
	"miracle_24": [KEY_Y],
	"pause": [KEY_P, KEY_PAUSE],
	"speed_up": [KEY_EQUAL, KEY_KP_ADD],
	"speed_down": [KEY_MINUS, KEY_KP_SUBTRACT],
	"restart": [KEY_ENTER, KEY_KP_ENTER],
	"mute_sound": [KEY_M],
	"chronicle": [KEY_K],
	"ledger": [KEY_F11],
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
	reset_defaults(false)
	load_bindings()


## Puts every binding back as the game ships it. With [param keep] it is
## remembered (the Controls screen's reset); otherwise only applied.
func reset_defaults(keep := true) -> void:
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
	if keep:
		save_bindings()
		bindings_changed.emit()


## The actions in [param section] (an entry of SECTIONS).
static func section_actions(section: Array) -> Array[String]:
	var out: Array[String] = []
	if section[1] is String:
		var k := 1
		while InputMap.has_action("%s%d" % [section[1], k]) or DEFAULT_KEYS.has("%s%d" % [section[1], k]):
			out.append("%s%d" % [section[1], k])
			k += 1
	else:
		for action: String in section[1]:
			out.append(action)
	return out


## Every action on the Controls screen.
static func rebindable() -> Array[String]:
	var out: Array[String] = []
	for section: Array in SECTIONS:
		out.append_array(section_actions(section))
	return out


## [param event] as the player reads it: "W", "Left mouse", "Esc".
static func event_label(event: InputEvent) -> String:
	var key := event as InputEventKey
	if key:
		var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		if KEY_NAMES.has(code):
			return KEY_NAMES[code]
		return OS.get_keycode_string(code)
	var mouse := event as InputEventMouseButton
	if mouse:
		return MOUSE_NAMES.get(mouse.button_index, "Mouse %d" % mouse.button_index)
	return "?"


## The first binding of [param action] as the player reads it, or "-".
static func short_label(action: String) -> String:
	var events := bindings(action)
	return event_label(events[0]) if not events.is_empty() else "-"


## Every binding of [param action], "W / Up".
static func label(action: String, separator := " / ") -> String:
	var parts: Array[String] = []
	for event: InputEvent in bindings(action):
		parts.append(event_label(event))
	return separator.join(parts) if not parts.is_empty() else "-"


## The keys and buttons bound to [param action].
static func bindings(action: String) -> Array[InputEvent]:
	var out: Array[InputEvent] = []
	if InputMap.has_action(action):
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey or event is InputEventMouseButton:
				out.append(event)
	return out


## Binds [param event] to [param action] in place of its binding number
## [param slot] (0 or 1), or clears that binding if [param event] is null.
## Returns false if that would leave an essential action unbound.
func set_binding(action: String, slot: int, event: InputEvent) -> bool:
	if not InputMap.has_action(action):
		return false
	var events := bindings(action)
	if event == null:
		if slot >= events.size():
			return true
		if events.size() == 1 and action in ESSENTIAL:
			return false
		events.remove_at(slot)
	else:
		var copy := _plain(event)
		if slot < events.size():
			events[slot] = copy
		else:
			events.append(copy)
		# The same key twice on one action is once.
		var seen := {}
		var unique: Array[InputEvent] = []
		for e: InputEvent in events:
			var code := encode(e)
			if not seen.has(code):
				seen[code] = true
				unique.append(e)
		events = unique
	InputMap.action_erase_events(action)
	for e: InputEvent in events:
		InputMap.action_add_event(action, e)
	save_bindings()
	bindings_changed.emit()
	return true


## The other actions on the Controls screen bound to [param event].
static func users_of(event: InputEvent, except := "") -> Array[String]:
	var out: Array[String] = []
	var code := encode(event)
	for action: String in rebindable():
		if action == except:
			continue
		for e: InputEvent in bindings(action):
			if encode(e) == code:
				out.append(action)
				break
	return out


## A binding as it is written down: "key:87", "mouse:1".
static func encode(event: InputEvent) -> String:
	var key := event as InputEventKey
	if key:
		return "key:%d" % (key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode)
	var mouse := event as InputEventMouseButton
	if mouse:
		return "mouse:%d" % mouse.button_index
	return ""


## A binding read back, or null.
static func decode(text: String) -> InputEvent:
	var parts := text.split(":")
	if parts.size() != 2 or not parts[1].is_valid_int():
		return null
	if parts[0] == "key":
		var key := InputEventKey.new()
		key.physical_keycode = int(parts[1]) as Key
		return key
	if parts[0] == "mouse":
		var mouse := InputEventMouseButton.new()
		mouse.button_index = int(parts[1]) as MouseButton
		return mouse
	return null


## A clean copy of a pressed key or button, without its modifiers or state.
static func _plain(event: InputEvent) -> InputEvent:
	return decode(encode(event))


## Writes down every binding that differs from the defaults.
func save_bindings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	if cfg.has_section(SECTION):
		cfg.erase_section(SECTION)
	for action: String in rebindable():
		var now: Array[String] = []
		for e: InputEvent in bindings(action):
			now.append(encode(e))
		if now != _default_codes(action):
			cfg.set_value(SECTION, action, now)
	cfg.save(PATH)


## Reads the player's bindings over the defaults.
func load_bindings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK or not cfg.has_section(SECTION):
		return
	for action: String in cfg.get_section_keys(SECTION):
		if not InputMap.has_action(action):
			continue
		var codes: Variant = cfg.get_value(SECTION, action, [])
		if not codes is Array:
			continue
		var events: Array[InputEvent] = []
		for code: Variant in codes:
			var e := decode(str(code))
			if e:
				events.append(e)
		if events.is_empty() and action in ESSENTIAL:
			continue
		InputMap.action_erase_events(action)
		for e: InputEvent in events:
			InputMap.action_add_event(action, e)


static func _default_codes(action: String) -> Array[String]:
	var out: Array[String] = []
	for key: int in DEFAULT_KEYS.get(action, []):
		out.append("key:%d" % key)
	for button: int in DEFAULT_MOUSE.get(action, []):
		out.append("mouse:%d" % button)
	return out


func _ensure_action(action: String) -> void:
	if InputMap.has_action(action):
		InputMap.action_erase_events(action)
	else:
		InputMap.add_action(action)
