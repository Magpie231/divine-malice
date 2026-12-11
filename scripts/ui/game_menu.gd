class_name GameMenu
extends CanvasLayer
## The pause menu: carry on, save, load, options, a new island, or quit.
## Esc opens it when nothing else wants Esc (a selection, a miracle in
## hand, a building being placed); F10 always does. F9 saves to the quick
## slot and F12 loads it. The game also saves itself every few minutes.
## Placeholder look, like the rest of the interface.

const TEXT_COLOR := Color(0.96, 0.92, 0.86)
const PANEL_COLOR := Color(0.07, 0.06, 0.08, 0.92)
const ACCENT := Color(0.95, 0.2, 0.3)

var _root: Control
var _panel: PanelContainer
var _box: VBoxContainer
var _title: Label
var _was_paused := false
var _autosave_at := Balance.AUTOSAVE_INTERVAL


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = ACCENT
	style.set_border_width_all(2)
	style.set_content_margin_all(22)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.custom_minimum_size = Vector2(420, 0)
	center.add_child(_panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	_panel.add_child(outer)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 26)
	_title.add_theme_color_override("font_color", TEXT_COLOR)
	outer.add_child(_title)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 6)
	outer.add_child(_box)
	_root.visible = false


func is_open() -> bool:
	return _root.visible


func open() -> void:
	if is_open():
		return
	_was_paused = get_tree().paused
	if GameState.current:
		GameState.current.set_paused(true)
	else:
		get_tree().paused = true
	_root.visible = true
	_show_main()


func close() -> void:
	if not is_open():
		return
	_root.visible = false
	if not _was_paused:
		if GameState.current:
			GameState.current.set_paused(false)
		else:
			get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quick_save"):
		quick_save()
	elif event.is_action_pressed("quick_load"):
		if not SaveGame.load_slot(get_tree(), SaveGame.QUICK_SLOT):
			Events.say("There is no quick save to go back to.")
	elif event.is_action_pressed("game_menu", false, true):
		if is_open():
			close()
		elif event.is_action_pressed("game_menu_always") or not _esc_wanted_elsewhere():
			open()
		else:
			return
	elif is_open() and event.is_action_pressed("clear_selection"):
		close()
	else:
		return
	get_viewport().set_input_as_handled()


## Whether Esc has something else to do first: clear a selection, put a
## miracle away, stop placing a building.
func _esc_wanted_elsewhere() -> bool:
	var main := get_parent()
	var command := main.get_node_or_null("CommandHand")
	if command and not (command.get("selection") as Array).is_empty():
		return true
	var caster := main.get_node_or_null("MiracleCaster")
	if caster and int(caster.get("selected")) >= 0:
		return true
	var placer := main.get_node_or_null("BuildPlacer")
	if placer and (placer.get("placing") or placer.get("menu_open")):
		return true
	return false


func _process(_delta: float) -> void:
	var game := GameState.current
	if game == null or get_tree().paused:
		return
	if game.elapsed >= _autosave_at:
		_autosave_at = game.elapsed + Balance.AUTOSAVE_INTERVAL
		if SaveGame.save(get_parent(), SaveGame.AUTO_SLOT) == OK:
			Events.say("Saved (automatically). The god takes notes.")


func quick_save() -> void:
	if SaveGame.save(get_parent(), SaveGame.QUICK_SLOT) == OK:
		Events.say("Saved. F12 brings it all back.")
	else:
		Events.say("The game could not be saved.")


# --- Pages --------------------------------------------------------------

func _clear() -> void:
	for child in _box.get_children():
		child.queue_free()


func _button(text: String, action: Callable, enabled := true) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(func() -> void:
		Sound.play(&"click")
		action.call())
	_box.add_child(b)
	return b


func _note(text: String, size := 14) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", TEXT_COLOR.darkened(0.2))
	_box.add_child(l)
	return l


func _show_main() -> void:
	_clear()
	_title.text = "Divine Malice"
	_button("Carry on", close).grab_focus.call_deferred()
	_button("Save the game", _show_save)
	_button("Load a game", _show_load)
	_button("Options", _show_options)
	_button("A new island", func() -> void:
		get_tree().paused = false
		Engine.time_scale = 1.0
		get_tree().reload_current_scene())
	_button("Quit", func() -> void: get_tree().quit())
	_note("F9 saves quickly, F12 loads that save. The game saves itself every %d minutes." % roundi(Balance.AUTOSAVE_INTERVAL / 60.0), 13)


func _slot_label(slot: String, title: String) -> String:
	var info := SaveGame.describe(slot)
	return "%s: %s" % [title, info if info != "" else "empty"]


func _show_save() -> void:
	_clear()
	_title.text = "Save the game"
	for k: int in SaveGame.SLOTS.size():
		var slot: String = SaveGame.SLOTS[k]
		_button(_slot_label(slot, "Slot %d" % (k + 1)), func() -> void:
			if SaveGame.save(get_parent(), slot) == OK:
				Events.say("Saved in slot %d." % (k + 1))
			else:
				Events.say("The game could not be saved.")
			_show_save())
	_button("Back", _show_main)


func _show_load() -> void:
	_clear()
	_title.text = "Load a game"
	var any := false
	var choices: Array = [[SaveGame.QUICK_SLOT, "Quick save"], [SaveGame.AUTO_SLOT, "Autosave"]]
	for k: int in SaveGame.SLOTS.size():
		choices.append([SaveGame.SLOTS[k], "Slot %d" % (k + 1)])
	for choice: Array in choices:
		var slot: String = choice[0]
		if not SaveGame.exists(slot):
			continue
		any = true
		_button(_slot_label(slot, choice[1]), func() -> void:
			if not SaveGame.load_slot(get_tree(), slot):
				Events.say("That save can't be read. It may be from an older version of the game."))
	if not any:
		_note("Nothing saved yet.")
	_button("Back", _show_main)


func _show_options() -> void:
	_clear()
	_title.text = "Options"
	_slider("Volume", "master")
	_slider("Sound effects", "sfx")
	_slider("Music", "music")
	_slider("Grass", "grass")
	var mute := CheckButton.new()
	mute.text = "Mute everything (M)"
	mute.button_pressed = bool(Settings.get_value("muted"))
	mute.toggled.connect(func(on: bool) -> void: Sound.set_muted(on))
	_box.add_child(mute)
	var full := CheckButton.new()
	full.text = "Full screen"
	full.button_pressed = bool(Settings.get_value("fullscreen"))
	full.toggled.connect(func(on: bool) -> void: Settings.set_value("fullscreen", on))
	_box.add_child(full)
	var thoughts := CheckButton.new()
	thoughts.text = "Thought bubbles"
	thoughts.button_pressed = bool(Settings.get_value("thoughts"))
	thoughts.toggled.connect(func(on: bool) -> void: Settings.set_value("thoughts", on))
	_box.add_child(thoughts)
	_note("The controls are listed in the help (H).", 13)
	_button("Back", _show_main)


func _slider(text: String, key: String) -> void:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(150, 0)
	l.add_theme_color_override("font_color", TEXT_COLOR)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = float(Settings.get_value(key))
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(func(v: float) -> void: Settings.set_value(key, v))
	row.add_child(s)
	_box.add_child(row)
