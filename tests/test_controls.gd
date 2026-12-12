extends TestCase
## Roadmap 68: every control can be rebound from the game menu, the change
## is kept between games, and the help, menus and bar show the player's keys.


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	return e


func _reset() -> void:
	Controls.reset_defaults()


func test_the_defaults_read_as_keys() -> void:
	_reset()
	check(Controls.short_label("gesture_slap") == "Z", "slap is on Z (%s)" % Controls.short_label("gesture_slap"))
	check(Controls.label("cam_forward") == "W / Up", "pan forward is W / Up (%s)" % Controls.label("cam_forward"))
	check(Controls.short_label("hand_primary") == "Left mouse", "the hand is on the left mouse")
	check(Controls.short_label("next_idle") == ".", "the next idle follower is on . (%s)" % Controls.short_label("next_idle"))
	check(Controls.short_label("build_choice_14") == "\\", "the brazier is on \\")
	check(Controls.rebindable().size() > 60, "every control is on the screen (%d)" % Controls.rebindable().size())
	for action: String in Controls.rebindable():
		check(InputMap.has_action(action), "%s is a real action" % action)


func test_a_key_rebound_is_used_and_kept() -> void:
	_reset()
	check(Controls.set_binding("gesture_slap", 0, _key(KEY_J)), "slap moves to J")
	check(InputMap.event_is_action(_key(KEY_J), "gesture_slap"), "J slaps now")
	check(not InputMap.event_is_action(_key(KEY_Z), "gesture_slap"), "and Z no longer does")
	var cfg := ConfigFile.new()
	cfg.load(Controls.PATH)
	check(cfg.get_value(Controls.SECTION, "gesture_slap", []) == ["key:%d" % KEY_J], "written down (%s)" % [cfg.get_value(Controls.SECTION, "gesture_slap", [])])
	check(not cfg.has_section_key(Controls.SECTION, "gesture_flick"), "only what changed")
	# The options are saved over it without losing it.
	Settings.save()
	cfg = ConfigFile.new()
	cfg.load(Controls.PATH)
	check(cfg.has_section_key(Controls.SECTION, "gesture_slap"), "saving the options keeps the controls")
	# A new game reads it back.
	Controls.reset_defaults(false)
	check(Controls.short_label("gesture_slap") == "Z", "the defaults, before reading")
	Controls.load_bindings()
	check(Controls.short_label("gesture_slap") == "J", "read back as J")
	_reset()
	cfg = ConfigFile.new()
	cfg.load(Controls.PATH)
	check(not cfg.has_section(Controls.SECTION), "putting them back leaves nothing written down")


func test_clearing_and_second_keys() -> void:
	_reset()
	check(Controls.set_binding("cam_forward", 1, null), "Up cleared from pan forward")
	check(Controls.label("cam_forward") == "W", "only W is left (%s)" % Controls.label("cam_forward"))
	check(Controls.set_binding("cam_forward", 1, _key(KEY_I)), "a second key added")
	check(Controls.label("cam_forward") == "W / I", "W / I (%s)" % Controls.label("cam_forward"))
	check(Controls.set_binding("cam_forward", 1, _key(KEY_W)), "the same key twice")
	check(Controls.label("cam_forward") == "W", "is once (%s)" % Controls.label("cam_forward"))
	check(not Controls.set_binding("hand_primary", 0, null), "the hand can't be left without a button")
	check(Controls.short_label("hand_primary") == "Left mouse", "and keeps it")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_XBUTTON1
	check(Controls.set_binding("gesture_point", 0, mouse), "a mouse button can do a gesture")
	check(Controls.short_label("gesture_point") == "Mouse 4", "Mouse 4 (%s)" % Controls.short_label("gesture_point"))
	_reset()


func test_the_player_is_told_what_else_a_key_does() -> void:
	_reset()
	var said := GameMenu.bind_key("gesture_slap", 0, _key(KEY_J))
	check(said.to_lower().contains("prison"), "J also chooses the prison (%s)" % said)
	said = GameMenu.bind_key("hand_command", 0, null)
	check(said.contains("can't be left"), "the commanding hand keeps its button (%s)" % said)
	check(GameMenu.action_name("miracle_1") == MiracleDefs.display_name(MiracleDefs.BAR[0]), "miracles are named on the screen")
	check(GameMenu.action_name("build_choice_1").contains(BuildingDefs.display_name(BuildingDefs.MENU[0])), "and buildings")
	_reset()


func test_the_help_and_menus_follow_the_keys() -> void:
	_reset()
	var hud_script: GDScript = load("res://scripts/ui/hud.gd")
	var help: PackedStringArray = hud_script.help_text()
	var all := help[0] + "\n" + help[1]
	check(all.contains("Z: slap"), "the help says Z slaps")
	check(all.contains("WASD / arrows: pan"), "and WASD pans")
	check(help[1].contains(": miracles;"), "the second column starts at the miracles")
	check(not all.contains("{"), "every key is filled in")
	Controls.set_binding("gesture_slap", 0, _key(KEY_J))
	Controls.set_binding("build_choice_1", 0, _key(KEY_KP_1))
	help = hud_script.help_text()
	check((help[0] + help[1]).contains("J: slap"), "rebound, the help says J")
	check(BuildPlacer.menu_key(0) == OS.get_keycode_string(KEY_KP_1), "the build menu shows the new key (%s)" % BuildPlacer.menu_key(0))
	_reset()


func test_the_controls_screen_takes_the_next_key() -> void:
	_reset()
	var menu := GameMenu.new()
	add(menu)
	menu.open()
	menu._show_controls()
	var rows := menu.find_children("Row_*", "HBoxContainer", true, false)
	check(rows.size() == Controls.rebindable().size(), "a row for every control (%d)" % rows.size())
	var row := menu.find_child("Row_gesture_flick", true, false)
	var slot := row.get_node("Slot0") as Button
	check(slot.text == "F", "flick shows F (%s)" % slot.text)
	menu._start_capture("gesture_flick", 0, slot)
	check(menu.capturing == ["gesture_flick", 0], "waiting for a key")
	menu._input(_key(KEY_O))
	check(menu.capturing.is_empty(), "the key is taken")
	check(Controls.short_label("gesture_flick") == "O", "flick is on O")
	menu._start_capture("gesture_flick", 0, menu.find_child("Row_gesture_flick", true, false).get_node("Slot0"))
	menu._input(_key(KEY_ESCAPE))
	check(Controls.short_label("gesture_flick") == "O", "Esc cancels")
	menu.close()
	_reset()
