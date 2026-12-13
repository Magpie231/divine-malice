class_name GameMenu
extends CanvasLayer
## The pause menu: carry on, save, load, options, a new island, or quit.
## Esc opens it when nothing else wants Esc (a selection, a miracle in
## hand, a building being placed); F10 always does. K opens it at the
## chronicle (roadmap 65), the scroll of the god's worst deeds. F9 saves to the quick
## slot and F12 loads it. The game also saves itself every few minutes.
## Drawn in the interface's one look (UiTheme, roadmap 66).

const TEXT_COLOR := UiTheme.TEXT
## The chronicle's barkcloth and ink (bible palette row "Chronicle").
const BARKCLOTH := Color("#D9C7A3")
const INK := Color("#291F24")

var _root: Control
var _panel: PanelContainer
var _box: VBoxContainer
var _title: Label
var _was_paused := false
var _autosave_at := Balance.AUTOSAVE_INTERVAL
var _on_chronicle := false
var _on_ledger := false
## The Controls screen's binding waiting for a key: [action, slot], or [].
var capturing: Array = []
var _capture_note: Label

## The menu in the running game, if there is one.
static var current: GameMenu


## Whether the game menu is open, so keys meant for the game (the pause,
## the speed, panning the view) leave the game alone behind it.
static func showing() -> bool:
	return current != null and is_instance_valid(current) and current.is_open()


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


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
	_panel.theme = UiTheme.theme()
	_panel.custom_minimum_size = Vector2(420, 0)
	center.add_child(_panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	_panel.add_child(outer)
	_title = UiTheme.heading("", 28)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outer.add_child(_title)
	outer.add_child(UiTheme.divider())
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 6)
	outer.add_child(_box)
	_root.visible = false


func is_open() -> bool:
	return _root != null and _root.visible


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
	elif event.is_action_pressed("chronicle"):
		if is_open() and _on_chronicle:
			close()
		else:
			open()
			_show_chronicle()
	elif event.is_action_pressed("ledger"):
		if is_open() and _on_ledger:
			close()
		else:
			open()
			_show_ledger()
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


## Counts the next autosave from now: a loaded game has its clock put
## forward to where it was saved, and shouldn't save over the autosave
## the moment it starts.
func reset_autosave() -> void:
	_autosave_at = (GameState.current.elapsed if GameState.current else 0.0) + Balance.AUTOSAVE_INTERVAL


func quick_save() -> void:
	if SaveGame.save(get_parent(), SaveGame.QUICK_SLOT) == OK:
		Events.say("Saved. F12 brings it all back.")
	else:
		Events.say("The game could not be saved.")


# --- Pages --------------------------------------------------------------

func _clear() -> void:
	for child in _box.get_children():
		child.queue_free()
	_on_chronicle = false
	_on_ledger = false
	_panel.custom_minimum_size = Vector2(420, 0)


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
	_button("The chronicle", _show_chronicle)
	_button("The ledger", _show_ledger)
	_button("A new island", _show_new_island)
	_button("Quit", func() -> void: get_tree().quit())
	_note("F9 saves quickly, F12 loads that save. The game saves itself every %d minutes." % roundi(Balance.AUTOSAVE_INTERVAL / 60.0), 13)


## The choices before a new island (roadmap 71): which island, how many
## good gods, how fierce their raids, and how the village starts. They
## start as this game's, so "Begin" with nothing changed is the same game
## on a fresh island.
func _show_new_island() -> void:
	_clear()
	_title.text = "A new island"
	_panel.custom_minimum_size = Vector2(560, 0)
	var choice := {"good_gods": IslandRules.good_gods, "raids": IslandRules.raids, "start": IslandRules.start, "arrival": IslandRules.arrival}
	var here := _current_seed()
	_note("Each island grows from a number. Leave it empty for one nobody has seen; a word works as well as a number.%s" % ("" if here < 0 else " This one is %d." % here), 13)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var seed_edit := LineEdit.new()
	seed_edit.name = "Seed"
	seed_edit.placeholder_text = "a new island"
	seed_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_edit.add_theme_font_size_override("font_size", 17)
	row.add_child(seed_edit)
	if here >= 0:
		var again := Button.new()
		again.text = "This one again"
		again.add_theme_font_size_override("font_size", 16)
		again.pressed.connect(func() -> void:
			Sound.play(&"click")
			seed_edit.text = str(here))
		row.add_child(again)
	_box.add_child(row)
	_choices("Good gods", "good_gods", choice, [[1, "One"], [2, "Two"], [3, "Three"]])
	_choices("How they come", "arrival", choice, [[IslandRules.Arrival.TOGETHER, "Together"], [IslandRules.Arrival.ONE_BY_ONE, "One by one"]])
	_choices("Their raids", "raids", choice, [[IslandRules.Raids.GENTLE, "Gentle"], [IslandRules.Raids.USUAL, "As now"], [IslandRules.Raids.MERCILESS, "Merciless"]])
	_choices("Your village", "start", choice, [[IslandRules.Start.LEAN, "Lean"], [IslandRules.Start.USUAL, "As now"], [IslandRules.Start.RICH, "Rich"]])
	_note("Together, the next good god lands twenty minutes after the last even while it stands; one by one, only once it has fallen. Gentle raids come later and smaller; merciless ones come sooner and bigger, stay longer, and spare nobody but the last few. A lean village starts with half the goods, two houses and fewer hands; a rich one with twice the goods, four houses and four more people.", 13)
	_button("Begin", func() -> void:
		begin_new_island(seed_edit.text, choice)).grab_focus.call_deferred()
	_button("Back", _show_main)


## A row of buttons for one choice, [param options] being [value, label]
## pairs; the pressed one is [param key]'s value in [param choice].
func _choices(text: String, key: String, choice: Dictionary, options: Array) -> void:
	var row := HBoxContainer.new()
	row.name = "Choice_" + key
	row.add_theme_constant_override("separation", 6)
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(140, 0)
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", TEXT_COLOR)
	row.add_child(label)
	var group := ButtonGroup.new()
	for option: Array in options:
		var b := Button.new()
		b.name = str(option[0])
		b.text = option[1]
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = int(choice[key]) == int(option[0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_stylebox_override("pressed", UiTheme.chosen_box())
		b.add_theme_stylebox_override("hover_pressed", UiTheme.chosen_box())
		b.add_theme_color_override("font_color", UiTheme.DIM)
		b.add_theme_color_override("font_pressed_color", UiTheme.TEXT)
		b.add_theme_color_override("font_hover_pressed_color", UiTheme.TEXT)
		b.pressed.connect(func() -> void:
			Sound.play(&"click")
			choice[key] = option[0])
		row.add_child(b)
	_box.add_child(row)


## The island's seed for what was typed: a number as it is, a word made
## into one, or -1 for nothing typed (a new island nobody has seen).
static func seed_from(text: String) -> int:
	var typed := text.strip_edges()
	if typed == "":
		return -1
	if typed.is_valid_int():
		return clampi(typed.to_int(), 0, 0x7FFFFFFF)
	return typed.hash() & 0x7FFFFFFF


## The seed of the island being played, or -1.
func _current_seed() -> int:
	var main := get_parent()
	if main and "terrain" in main and main.terrain:
		return int(main.terrain.map_seed)
	return -1


## Starts a new island from [param seed_text] (empty: a random one) with
## the choices in [param choice].
func begin_new_island(seed_text: String, choice: Dictionary) -> void:
	IslandRules.good_gods = clampi(int(choice.good_gods), 1, Balance.GOOD_GODS)
	IslandRules.raids = int(choice.raids) as IslandRules.Raids
	IslandRules.start = int(choice.start) as IslandRules.Start
	IslandRules.arrival = int(choice.arrival) as IslandRules.Arrival
	Terrain.new_island()
	var chosen := seed_from(seed_text)
	if chosen >= 0:
		Terrain.next_seed = chosen
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()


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
	_slider("Interface size", "ui_scale", Settings.UI_SCALE_MIN, Settings.UI_SCALE_MAX, true)
	var mute := CheckButton.new()
	mute.text = "Mute everything (%s)" % Controls.short_label("mute_sound")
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
	_button("Controls", _show_controls)
	_note("The controls are listed in the help (%s)." % Controls.short_label("toggle_help"), 13)
	_button("Back", _show_main)


## Every control, with its keys: click one and press the key or button
## that should do it (roadmap 68).
func _show_controls() -> void:
	_clear()
	capturing = []
	_title.text = "Controls"
	_panel.custom_minimum_size = Vector2(760, 0)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(740, 540)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 3)
	scroll.add_child(rows)
	for section: Array in Controls.SECTIONS:
		var heading := UiTheme.heading(section[0], 18)
		rows.add_child(heading)
		for action: String in Controls.section_actions(section):
			var row := HBoxContainer.new()
			row.name = "Row_" + action
			row.add_theme_constant_override("separation", 8)
			var name_label := Label.new()
			name_label.text = action_name(action)
			name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name_label.clip_text = true
			name_label.add_theme_font_size_override("font_size", 15)
			name_label.add_theme_color_override("font_color", TEXT_COLOR)
			row.add_child(name_label)
			var bound := Controls.bindings(action)
			for slot: int in Controls.SLOTS:
				var b := Button.new()
				b.name = "Slot%d" % slot
				b.custom_minimum_size = Vector2(170, 0)
				b.focus_mode = Control.FOCUS_NONE
				b.add_theme_font_size_override("font_size", 15)
				b.text = Controls.event_label(bound[slot]) if slot < bound.size() else "-"
				b.pressed.connect(_start_capture.bind(action, slot, b))
				row.add_child(b)
			rows.add_child(row)
	_capture_note = _note("Click a key to change it, then press the new key or mouse button. Esc cancels; Backspace clears it.", 13)
	_button("Put them all back as they were", func() -> void:
		Controls.reset_defaults()
		_show_controls())
	_button("Back", _show_options)


## What [param action] is called on the Controls screen.
static func action_name(action: String) -> String:
	if action.begins_with("miracle_"):
		var k := int(action.trim_prefix("miracle_")) - 1
		if k >= 0 and k < MiracleDefs.BAR.size():
			return MiracleDefs.display_name(MiracleDefs.BAR[k])
	if action.begins_with("build_choice_"):
		var k := int(action.trim_prefix("build_choice_")) - 1
		if k >= 0 and k < BuildingDefs.MENU.size():
			var line := BuildingDefs.display_name(BuildingDefs.MENU[k])
			if k < Ceremony.MENU.size():
				line += " · " + Ceremony.display_name(Ceremony.MENU[k])
			if k < MiracleDefs.CURSES.size():
				line += " · " + MiracleDefs.display_name(MiracleDefs.CURSES[k])
			return line
	return Controls.LABELS.get(action, action)


func _start_capture(action: String, slot: int, button: Button) -> void:
	capturing = [action, slot]
	button.text = "press a key…"
	_capture_note.text = "Press the key or mouse button for %s. Esc cancels; Backspace clears it." % action_name(action).to_lower()


## While the Controls screen waits for a key, the next key or button is
## the new binding (or Esc to cancel, Backspace to clear).
func _input(event: InputEvent) -> void:
	if capturing.is_empty() or not is_open():
		return
	var key := event as InputEventKey
	var mouse := event as InputEventMouseButton
	if key and key.pressed and not key.echo:
		if key.physical_keycode == KEY_ESCAPE or key.keycode == KEY_ESCAPE:
			_end_capture("")
		elif key.physical_keycode == KEY_BACKSPACE or key.physical_keycode == KEY_DELETE:
			_end_capture(bind_key(capturing[0], capturing[1], null))
		elif not key.physical_keycode in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]:
			_end_capture(bind_key(capturing[0], capturing[1], key))
	elif mouse and mouse.pressed:
		_end_capture(bind_key(capturing[0], capturing[1], mouse))
	else:
		return
	get_viewport().set_input_as_handled()


## Binds [param event] to [param action] (null clears it). Returns what
## the player should be told: who else uses that key, or why it can't.
static func bind_key(action: String, slot: int, event: InputEvent) -> String:
	if not Controls.set_binding(action, slot, event):
		return "%s needs a key of its own: it can't be left without one." % action_name(action)
	if event == null:
		return "%s: cleared." % action_name(action)
	var others := Controls.users_of(event, action)
	if others.is_empty():
		return "%s is now on %s." % [action_name(action), Controls.event_label(event)]
	var names: Array[String] = []
	for other: String in others:
		names.append(action_name(other).to_lower())
	return "%s is now on %s, which also does: %s." % [action_name(action), Controls.event_label(event), ", ".join(names)]


func _end_capture(message: String) -> void:
	capturing = []
	_show_controls()
	if message != "":
		_capture_note.text = message


## A slider for the option [param key]. With [param on_release] the
## option is applied only when the drag ends (the interface size, which
## would otherwise resize the menu under the mouse).
func _slider(text: String, key: String, low := 0.0, high := 1.0, on_release := false) -> void:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(150, 0)
	l.add_theme_color_override("font_color", TEXT_COLOR)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = low
	s.max_value = high
	s.step = 0.05
	s.value = float(Settings.get_value(key))
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if on_release:
		var dragging := [false]
		s.drag_started.connect(func() -> void: dragging[0] = true)
		s.drag_ended.connect(func(_changed: bool) -> void:
			dragging[0] = false
			Settings.set_value(key, s.value))
		s.value_changed.connect(func(v: float) -> void:
			if not dragging[0]:
				Settings.set_value(key, v))
	else:
		s.value_changed.connect(func(v: float) -> void: Settings.set_value(key, v))
	row.add_child(s)
	_box.add_child(row)


## The chronicle as a scroll: the worst of it, then everything, the
## newest first.
func _show_chronicle() -> void:
	_clear()
	_on_chronicle = true
	_panel.custom_minimum_size = Vector2(660, 0)
	_title.text = "The chronicle"
	Sound.play(&"scroll")
	var scroll := RichTextLabel.new()
	scroll.name = "Scroll"
	scroll.bbcode_enabled = true
	scroll.scroll_active = true
	scroll.custom_minimum_size = Vector2(620, 430)
	scroll.add_theme_font_size_override("normal_font_size", 15)
	scroll.add_theme_font_size_override("bold_font_size", 17)
	scroll.add_theme_color_override("default_color", INK)
	scroll.add_theme_stylebox_override("normal", scroll_style())
	fill_chronicle(scroll, Chronicle.current)
	_box.add_child(scroll)
	_button("The ledger", _show_ledger)
	_button("Back", _show_main).grab_focus.call_deferred()
	_note("K opens the chronicle at any time.", 13)


## The god's ledger (roadmap 74): the game so far as six charts, with the
## chronicle's heaviest moments marked on them and listed beneath.
func _show_ledger() -> void:
	_clear()
	_on_ledger = true
	_panel.custom_minimum_size = Vector2(880, 0)
	_title.text = "The ledger"
	Sound.play(&"scroll")
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", scroll_style())
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 10)
	sheet.add_child(inner)
	var chart := LedgerChart.new()
	chart.name = "Chart"
	chart.setup(Ledger.current, Chronicle.current)
	inner.add_child(chart)
	if not chart.marks.is_empty():
		var key := RichTextLabel.new()
		key.bbcode_enabled = true
		key.fit_content = true
		key.scroll_active = false
		key.custom_minimum_size = Vector2(780, 0)
		key.add_theme_font_size_override("normal_font_size", 13)
		key.add_theme_color_override("default_color", INK)
		var text := ""
		for m: int in chart.marks.size():
			text += "[color=#a01b30]%d.[/color] [color=#7d6b57]%s.[/color] %s\n" % [m + 1, str(chart.marks[m].when).replace("[", "[lb]"), str(chart.marks[m].text).replace("[", "[lb]")]
		key.text = text.strip_edges()
		inner.add_child(key)
	_box.add_child(sheet)
	_button("The chronicle", _show_chronicle)
	_button("Back", _show_main).grab_focus.call_deferred()
	_note("%s opens the ledger at any time. Hover over a chart to read it." % Controls.short_label("ledger"), 13)


## The chronicle written out for the scroll (BBCode).
static func chronicle_text(chronicle: Chronicle) -> String:
	if chronicle == null or chronicle.entries.is_empty():
		return "[i]%s[/i]" % Quips.chronicle_empty()
	var out := "[b]The worst of it[/b]\n"
	for e in chronicle.worst(5):
		out += _entry_line(e)
	out += "\n[b]Everything, the latest first[/b]\n"
	for e in chronicle.newest_first():
		out += _entry_line(e)
	return out


## Writes the chronicle into [param scroll] as [method chronicle_text]
## does, with each title's badge (UiIcons, WI-75) before the lines that
## tell of one.
static func fill_chronicle(scroll: RichTextLabel, chronicle: Chronicle) -> void:
	scroll.clear()
	if chronicle == null or chronicle.entries.is_empty():
		scroll.append_text(chronicle_text(chronicle))
		return
	scroll.append_text("[b]The worst of it[/b]\n")
	for e in chronicle.worst(5):
		_append_entry(scroll, e)
	scroll.append_text("\n[b]Everything, the latest first[/b]\n")
	for e in chronicle.newest_first():
		_append_entry(scroll, e)


static func _append_entry(scroll: RichTextLabel, e: Dictionary) -> void:
	var key := str(e.get("key", ""))
	var badge: Texture2D = UiIcons.title(key.trim_prefix("title_")) if key.begins_with("title_") else null
	if badge:
		scroll.add_image(badge, 18, 18, UiIcons.tint("title/" + key.trim_prefix("title_"), Color(0.55, 0.12, 0.18)))
		scroll.add_text(" ")
	scroll.append_text(_entry_line(e))


static func _entry_line(e: Dictionary) -> String:
	var when := str(e.get("when", "")).replace("[", "[lb]")
	var text := str(e.get("text", "")).replace("[", "[lb]")
	var mark := "[color=#c41f38]•[/color] " if float(e.get("weight", 0.0)) >= 5.0 else "• "
	return "%s[color=#7d6b57]%s.[/color] %s\n" % [mark, when, text]


## The barkcloth behind the chronicle: the artist's nine-slice panel
## (WI-75), or a flat placeholder of the same colours.
static func scroll_style() -> StyleBox:
	var painted := Assets.texture_or_null(Assets.UI_CHRONICLE_SCROLL)
	if painted:
		var box := StyleBoxTexture.new()
		box.texture = painted
		box.set_texture_margin_all(48.0)
		box.set_content_margin_all(40.0)
		return box
	var flat := StyleBoxFlat.new()
	flat.bg_color = BARKCLOTH
	flat.border_color = INK.lightened(0.2)
	flat.set_border_width_all(3)
	flat.border_width_top = 10
	flat.border_width_bottom = 10
	flat.set_corner_radius_all(3)
	flat.set_content_margin_all(22.0)
	return flat
