extends CanvasLayer
## The HUD: the village's figures (top centre), the day, season and weather
## with the season's mark (top right), the selection with a titled
## villager's badge (bottom left), the message feed (bottom right), the
## help and the verdict. Each sits in a panel of the interface's one look
## (UiTheme, roadmap 66), laid out for 1600 × 900 and scaled to the window.

## The help, with each action's key filled in from the player's bindings
## (roadmap 68): see [method help_text].
const HELP := """DIVINE MALICE (prototype)
{hand_primary}: grab / throw · drag the land · double-click to fly
  Set a follower down gently by a tree, rock, field or the sea to give them that job
{hand_command}: select a follower · drag a box to select many (Shift adds)
  Then right-click a tree, rock, field, building site, the sea or the ground to give orders · {clear_selection} clears
  Right-click the temple for worshippers (belief), an altar for celebrants, the barracks for soldiers
  Ctrl+{group_1} … {group_8}: remember the selection as a group · {group_1} … {group_8}: select it again (twice: fly there)
  {next_idle} or the Idle button (top left): the next follower with nothing to do · Shift: all of them
  {call_to_arms} or the To arms button: send an idle man to the barracks, where he is handed a spear
  {unleash}, or the Abominations button: send what the morgue has sewn to the nearest good village
{gesture_slap}: slap whoever is under the hand (your own work harder) · {gesture_flick}: flick them across the field
{gesture_point}: point (a zealot or soldiers go where you point; your own are singled out)
{build_menu}: build menu (then {build_choice_1}, {build_choice_2} … to choose, {build_rotate} to rotate, {hand_primary} to plan it)
{ceremony_menu}: ceremonies (then {build_choice_1}, {build_choice_2} … to hold one): the Feast of Fear, the Blood Night,
  Anoint a Prophet (your most frightened follower preaches fear at home and among rivals)
{curse_menu}: curses (then {build_choice_1}, {build_choice_2}, {build_choice_3} to take one up, {hand_primary} to lay it): Barrenness, Ill Luck, Madness
{miracles}: miracles; {hand_primary} to cast ({hand_command} or {clear_selection} puts it away)
  Great miracles (Hellfire, Open the Graves, Bloodlust) also need 6 celebrants
  kneeling at an altar: right-click an altar to send them
  A full ring left chanting builds power (the sigil glows): its great miracle costs less
  Pestilence reaches anywhere: beyond your influence it costs twice as much
  Fog hides your cruelty (less fear, less awe); a Cold Snap freezes the island
  The Soul Host spends banked souls (5 a shade) on shades that fight for you
  Earthquake: drag across the land where it should split (belief and 12 souls)
  Volcano: a mountain rises where you point and blows (belief, six at the altar and 20 souls)
  Avatar: your own body climbs out of the ground and hunts the good god's people (belief, six and 40 souls)
  Raise an Island: new land heaves up out of the open sea (belief, six and 25 souls)
  The Drowning: the sea takes a whole island and every soul on it (belief, six and 40 souls)
Souls: the dead near your temple, altars and idols are yours to bank
Set a follower down on an altar to sacrifice them for belief
Grab a good villager where your influence reaches, set them down in it: they are yours
Soldiers (from the barracks): right-click inside a rival village to raid it
Grab a cloud with the left mouse to drag it somewhere else
Grab the sky (tilt the view up until you see it) and drag to move the sun or moon, and the hour (belief; terrifying)
{cam_orbit}: rotate and tilt · {cam_zoom_in} / {cam_zoom_out}: zoom
{pan}: pan · {cam_rotate_left} / {cam_rotate_right}: rotate · {cam_home}: return home
{pause}: pause · {speed_up} and {speed_down}: game speed · {mute_sound}: mute · {toggle_help}: hide this help
{game_menu} or {game_menu_always}: menu (save, load, options, controls) · {chronicle}: the chronicle · {quick_save}: quick save · {quick_load}: quick load
To win, turn every good village: frighten its people until their awe of you
  outweighs their devotion and their hope is broken, or leave nobody in it
  Hope (the good god's blessings, prayers and missionaries) holds off despair;
  terror and grief crush it"""

const MESSAGE_LIFETIME := 8.0
const MAX_MESSAGES := 6
const TEXT_COLOR := Color(0.96, 0.92, 0.86)

@export var settlement: Settlement
@export var command_hand: CommandHand

var _help: Label
var _help_more: Label
var _help_hint_label: Label
var _help_panel: PanelContainer
## The small note standing in for the help while it is hidden.
var _help_hint: PanelContainer
## At most this many rival villages get a line of their own.
const RIVAL_LINES := 4
## The rivals and the next landing, in small type under the figures.
var _resources: Label
var _resources_panel: PanelContainer
## The top bar's figures: name -> {box, label, value}, each an icon
## (ResourceIcons) and its number, the stocks in one row and the mood in
## the other.
var _chips := {}
## The figures in the mood row; the rest are the stocks.
const MOOD_CHIPS: Array[StringName] = [&"fear", &"despair", &"devotion", &"hope", &"prophet", &"blood_night", &"feast"]
## Figures whose number flashes as it changes (warm up, cold down).
const FLASH_CHIPS: Array[StringName] = [&"wood", &"stone", &"food", &"herbs", &"followers"]
## Figures that are a warning: their number is in the figure's colour.
const WARNING_CHIPS: Array[StringName] = [&"hungry", &"sick", &"broken", &"blood_night"]
const CHIP_ICON := 28.0
var _sky: Label
var _sky_panel: PanelContainer
var _season_mark: TextureRect
var _selection: Label
var _selection_panel: PanelContainer
var _title_badge: TextureRect
var _feed: VBoxContainer
var _messages: Array[Dictionary] = []  # {label, age}
var _clock: Label
var _verdict: ColorRect
var _verdict_text: Label
var _idle: Button
var _idle_count := -1
## The call to arms: sends an idle grown man to the barracks.
var _arms: Button
var _arms_count := -1
## Unleashing: sends the morgue's lurking Abominations off.
var _abominations: Button
var _abomination_key := ""


func _ready() -> void:
	_help_panel = _panel("HelpPanel")
	_help_panel.position = Vector2(12, 128)  # Below the buttons.
	# In two columns, split where the miracles begin, so it stays clear of
	# the bar.
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 22)
	_help_panel.add_child(columns)
	_help = _label("", 13)
	_help.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	columns.add_child(_help)
	_help_more = _label("", 13)
	_help_more.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	columns.add_child(_help_more)

	_resources_panel = _panel("ResourcesPanel")
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_resources_panel.add_child(rows)
	var stock_row := _chip_row(rows)
	var mood_row := _chip_row(rows)
	for chip_name: StringName in ResourceIcons.NAMES:
		_add_chip(chip_name, mood_row if chip_name in MOOD_CHIPS else stock_row)
	_resources = _label("", 14)
	_resources.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_resources)

	_sky_panel = _panel("SkyPanel")
	var sky_row := HBoxContainer.new()
	sky_row.add_theme_constant_override("separation", 10)
	_sky_panel.add_child(sky_row)
	_season_mark = _icon_rect(Vector2(34, 34))
	sky_row.add_child(_season_mark)
	var sky_words := VBoxContainer.new()
	sky_words.add_theme_constant_override("separation", 0)
	sky_words.alignment = BoxContainer.ALIGNMENT_CENTER
	sky_row.add_child(sky_words)
	_sky = _label("", 16)
	_sky.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sky_words.add_child(_sky)

	_selection_panel = _panel("SelectionPanel")
	var selection_row := HBoxContainer.new()
	selection_row.add_theme_constant_override("separation", 10)
	_selection_panel.add_child(selection_row)
	_title_badge = _icon_rect(Vector2(40, 40))
	selection_row.add_child(_title_badge)
	_selection = _label("", 16)
	selection_row.add_child(_selection)

	_feed = VBoxContainer.new()
	_feed.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_feed.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_feed.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_feed.add_theme_constant_override("separation", 4)
	_feed.position += Vector2(-16, -132)  # Above the miracle bar and its hint.
	_feed.alignment = BoxContainer.ALIGNMENT_END
	add_child(_feed)

	_idle = _badge_button("IdleButton", Vector2(16, 12), "")
	_idle.pressed.connect(_on_idle_pressed)
	_arms = _badge_button("ArmsButton", Vector2(16, 50), "")
	_arms.pressed.connect(_on_arms_pressed)
	_abominations = _badge_button("AbominationsButton", Vector2(16, 88), "")
	_abominations.pressed.connect(_on_abominations_pressed)
	_abominations.visible = false

	_clock = _label("", 16)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock.add_theme_color_override("font_color", UiTheme.RED.lightened(0.3))
	sky_words.add_child(_clock)

	_verdict = ColorRect.new()
	_verdict.color = Color(0.05, 0.02, 0.03, 0.72)
	_verdict.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_verdict.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_verdict.visible = false
	var verdict_center := CenterContainer.new()
	verdict_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	verdict_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_verdict.add_child(verdict_center)
	var verdict_panel := PanelContainer.new()
	verdict_panel.name = "VerdictPanel"
	verdict_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	verdict_center.add_child(verdict_panel)
	_verdict_text = _label("", 22)
	_verdict_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_verdict_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_verdict_text.custom_minimum_size = Vector2(640, 0)
	_verdict_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	verdict_panel.add_child(_verdict_text)
	add_child(_verdict)

	# The help starts folded away behind a small note, so the island shows;
	# when it is open it sits over the feed.
	_help_hint = _panel("HelpHint")
	_help_hint.position = _help_panel.position
	_help_hint_label = _label("", 13)
	_help_hint.add_child(_help_hint_label)
	_fill_help()
	Controls.bindings_changed.connect(_fill_help)
	_help_panel.move_to_front()
	_verdict.move_to_front()
	show_help(false)

	# The interface keeps working while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.message.connect(_on_message)
	_connect_game.call_deferred()


## The help as the player's keys make it: two columns, split where the
## miracles begin.
static func help_text() -> PackedStringArray:
	var keys := {}
	for action: String in Controls.rebindable():
		keys[action] = Controls.short_label(action)
	var miracles: Array[String] = []
	for k: int in MiracleDefs.BAR.size():
		miracles.append(Controls.short_label("miracle_%d" % (k + 1)))
	keys["miracles"] = ", ".join(miracles)
	var first := ""
	var second: Array[String] = []
	for action: String in ["cam_forward", "cam_left", "cam_back", "cam_right"]:
		var bound := Controls.bindings(action)
		first += Controls.event_label(bound[0]) if not bound.is_empty() else "-"
		if bound.size() > 1:
			second.append(Controls.event_label(bound[1]))
	var pan := first
	if second == ["Up", "Left", "Down", "Right"]:
		pan += " / arrows"
	elif second.size() == 4:
		pan += " / " + " ".join(second)
	keys["pan"] = pan
	var lines := HELP.format(keys).split("\n")
	var split := floori(lines.size() * 0.5)
	for k: int in lines.size():
		if lines[k].ends_with("puts it away)") and lines[k].contains(": miracles;"):
			split = k
	return PackedStringArray(["\n".join(lines.slice(0, split)), "\n".join(lines.slice(split))])


func _fill_help() -> void:
	var text := help_text()
	_help.text = text[0]
	_help_more.text = text[1]
	_help_hint_label.text = "%s: the controls" % Controls.short_label("toggle_help")
	_idle.tooltip_text = "Followers with nothing to do (%s): each press picks out the next. Shift picks them all." % Controls.short_label("next_idle")
	_arms.tooltip_text = "Call to arms (%s): send the idle grown man nearest a barracks to it. He walks there and is handed a spear. The undead answer too." % Controls.short_label("call_to_arms")
	_abominations.tooltip_text = "Unleash (%s): every Abomination lurking by your morgues lurches off to the nearest good village to hunt its people." % Controls.short_label("unleash")


func _process(delta: float) -> void:
	if settlement:
		# Belief and souls are on the gauge at the left of the miracle bar.
		_update_chips()
		var text := ""
		_update_sky()
		var shown := 0
		var more := 0
		var more_people := 0
		for node in get_tree().get_nodes_in_group("rivals"):
			var rival := node as Settlement
			if not rival.is_converted and shown >= RIVAL_LINES:
				# Daughter villages can make many: the rest in one line.
				more += 1
				more_people += rival.living_count()
			elif not rival.is_converted:
				shown += 1
				text += "\n" if text != "" else ""
				text += "%s: %d people, devotion %d%%, awe of you %d%%, hope %d%%%s" % [
					rival.village_name, rival.living_count(), roundi(rival.devotion * 100.0), roundi(rival.awe * 100.0),
					roundi(rival.average_hope() * 100.0), " (broken)" if rival.hope_broken() else ""]
				var their_prophet := Prophet.of_village(rival)
				if their_prophet:
					text += ", prophet %s" % their_prophet.villager.villager_name
				var rival_sick: int = rival.sick_count()
				if rival_sick > 0:
					text += ", %d sick" % rival_sick
		if more > 0:
			text += "\n" + Quips.more_rivals(more, more_people)
		var succession := Succession.current
		if succession and succession.waiting():
			var left := ceili(succession.lull)
			text += "\n" if text != "" else ""
			text += "Sails on the horizon: another good god lands in %d:%02d" % [left / 60, left % 60]
		_resources.text = text
		_resources.visible = text != ""
	_resources_panel.visible = settlement != null
	_selection.text = _selection_text()
	_update_title_badge()
	_selection_panel.visible = _selection.text != ""
	_update_idle()
	_update_arms()
	_update_abominations()
	_clock.text = _clock_text()
	_clock.visible = _clock.text != ""
	_sky_panel.visible = _sky.text != "" or _clock.visible
	_layout()
	for k: int in range(_messages.size() - 1, -1, -1):
		var m := _messages[k]
		m.age += delta
		var label: Label = m.label
		label.modulate.a = clampf((MESSAGE_LIFETIME - m.age) / 1.5, 0.0, 1.0)
		if m.age > MESSAGE_LIFETIME:
			label.queue_free()
			_messages.remove_at(k)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_help"):
		show_help(not _help_panel.visible)


## Whether the verdict is on screen (the game is over and it hasn't been put
## away with Esc).
func verdict_showing() -> bool:
	return _verdict != null and _verdict.visible


## Opens or folds away the help.
func show_help(open: bool) -> void:
	_help_panel.visible = open
	_help_hint.visible = not open and not _verdict.visible


func _input(event: InputEvent) -> void:
	# Esc on the verdict dismisses it before anything else hears the key.
	if _verdict.visible and event.is_action_pressed("clear_selection"):
		_verdict.visible = false
		show_help(false)
		get_viewport().set_input_as_handled()


func _connect_game() -> void:
	if GameState.current:
		GameState.current.ended.connect(_on_game_ended)


func _on_game_ended(won: bool) -> void:
	var game := GameState.current
	var title := Quips.victory(get_tree().get_nodes_in_group("rivals").size()) if won else Quips.defeat()
	if won and game.won_by == "monument":
		title = Quips.monument_victory()
	_verdict_text.text = "%s\n\n%s\n\nEnter: start again     Esc: keep playing" % [
		title, game.summary()]
	_verdict.visible = true
	show_help(false)


func _clock_text() -> String:
	var game := GameState.current
	if game == null:
		return ""
	if get_tree().paused:
		return "Paused (%s)" % Controls.short_label("pause")
	if game.speed() > 1.0:
		return "Speed ×%d" % roundi(game.speed())
	return ""


## Keeps the idle button's count up to date.
func _update_idle() -> void:
	if command_hand == null:
		_idle.visible = false
		return
	var count := command_hand.idle_followers().size()
	if count == _idle_count:
		return
	_idle_count = count
	_idle.text = "Idle: %d  (%s)" % [count, Controls.short_label("next_idle")] if count > 0 else "Nobody idle"
	_idle.disabled = count == 0


## A small rounded badge button at the top left, near-black with the god's
## red edge, in the miracle bar's family (the theme's BadgeButton).
## The top bar's figures, from the village as it is now.
func _update_chips() -> void:
	var stock: Dictionary = settlement.stock
	_set_chip(&"wood", stock.wood)
	_set_chip(&"stone", stock.stone)
	_set_chip(&"food", stock.food)
	_set_chip(&"herbs", stock.get("herbs", 0), stock.get("herbs", 0) > 0)
	var kinds: Array[String] = ["%d women" % settlement.women_count()]
	var children := settlement.child_count()
	if children > 0:
		kinds.append("%d young" % children)
	var undead := settlement.undead_count()
	if undead > 0:
		kinds.append("%d undead" % undead)
	var shades := settlement.shade_count()
	if shades > 0:
		kinds.append("%d shades" % shades)
	_set_chip(&"followers", settlement.living_count(), true, "%d (%s)" % [settlement.living_count(), ", ".join(kinds)])
	_set_chip(&"beds", settlement.housed_count(), true, "%d/%d" % [settlement.housed_count(), settlement.housing_capacity()])
	_set_chip(&"cots", settlement.cots_used(), settlement.cot_count() > 0, "%d/%d" % [settlement.cots_used(), settlement.cot_count()])
	var hungry := settlement.hungry_count()
	_set_chip(&"hungry", hungry, hungry > 0)
	var sick := settlement.sick_count()
	_set_chip(&"sick", sick, sick > 0)
	var broken := settlement.broken_count()
	_set_chip(&"broken", broken, broken > 0)
	_set_chip(&"fear", roundi(settlement.average_fear() * 100.0), true, "%d%%" % roundi(settlement.average_fear() * 100.0))
	_set_chip(&"despair", roundi(settlement.average_despair() * 100.0), true, "%d%%" % roundi(settlement.average_despair() * 100.0))
	_set_chip(&"devotion", roundi(settlement.average_devotion() * 100.0), true, "%d%%" % roundi(settlement.average_devotion() * 100.0))
	var hope := settlement.average_hope()
	_set_chip(&"hope", roundi(hope * 100.0), hope >= 0.05, "%d%%" % roundi(hope * 100.0))
	var prophet := Prophet.of_village(settlement)
	_set_chip(&"prophet", 0, prophet != null, prophet.villager.villager_name if prophet else "")
	_set_chip(&"blood_night", 0, settlement.blood_night, "Blood Night")
	_set_chip(&"feast", 0, not settlement.blood_night and settlement.feast_time > 0.0, "Feasted (%d min)" % ceili(settlement.feast_time / 60.0))


## Shows figure [param chip_name] as [param text] (or [param value]) if
## [param shown]. A stock's number flashes as it changes.
func _set_chip(chip_name: StringName, value: int, shown := true, text := "") -> void:
	var chip: Dictionary = _chips[chip_name]
	var box: Control = chip.box
	box.visible = shown
	if not shown:
		chip.value = null
		return
	var label: Label = chip.label
	label.text = text if text != "" else str(value)
	var was: Variant = chip.value
	chip.value = value
	if was == null or was == value or chip_name not in FLASH_CHIPS:
		return
	if chip.has("tween") and (chip.tween as Tween).is_valid():
		(chip.tween as Tween).kill()
	label.modulate = Color(1.0, 0.82, 0.42) if value > was else Color(1.0, 0.5, 0.45)
	var tween := label.create_tween()
	tween.tween_property(label, "modulate", Color.WHITE, 0.9).set_ease(Tween.EASE_OUT)
	chip.tween = tween


func _chip_row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	return row


## One figure: its icon and its number, with a line on what it is on hover.
func _add_chip(chip_name: StringName, row: HBoxContainer) -> void:
	var box := HBoxContainer.new()
	box.name = "Chip_" + String(chip_name)
	box.add_theme_constant_override("separation", 5)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.tooltip_text = Quips.RESOURCE_TIPS.get(chip_name, "")
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(CHIP_ICON, CHIP_ICON)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = ResourceIcons.icon(chip_name)
	box.add_child(icon)
	var label := _label("", 18)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if chip_name in WARNING_CHIPS:
		label.add_theme_color_override("font_color", ResourceIcons.color(chip_name).lerp(TEXT_COLOR, 0.25))
	box.add_child(label)
	row.add_child(box)
	_chips[chip_name] = {"box": box, "label": label, "value": null}


func _badge_button(button_name: String, at: Vector2, tip: String) -> Button:
	var button := Button.new()
	button.name = button_name
	button.focus_mode = Control.FOCUS_NONE
	button.position = at
	button.tooltip_text = tip
	button.theme_type_variation = &"BadgeButton"
	add_child(button)
	return button


## A HUD panel (the theme's HudPanel) that sizes itself to what it holds.
func _panel(panel_name: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = panel_name
	panel.theme_type_variation = &"HudPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	return panel


func _icon_rect(at_size: Vector2) -> TextureRect:
	var rect := TextureRect.new()
	rect.custom_minimum_size = at_size
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.visible = false
	return rect


## The day, the season (with its mark) and the weather at home.
func _update_sky() -> void:
	var sky_line: Array[String] = []
	if DayNight.current:
		sky_line.append(DayNight.current.describe())
	if Seasons.current:
		sky_line.append(Seasons.current.describe())
		var season := int(Seasons.current.season())
		_season_mark.texture = UiIcons.season(season)
		_season_mark.modulate = UiIcons.tint("season/%d" % season, UiIcons.SEASON_COLORS[season])
		_season_mark.tooltip_text = Seasons.NAMES[season]
	_season_mark.visible = Seasons.current != null
	if Weather.current and settlement and is_instance_valid(settlement.storehouse):
		sky_line.append(Weather.current.describe(settlement.storehouse.global_position))
	_sky.text = "\n".join(sky_line)


## The badge of the one selected villager's title, if they have one.
func _update_title_badge() -> void:
	var key := ""
	if command_hand and command_hand.selection.size() == 1 and is_instance_valid(command_hand.selection[0]):
		key = str(command_hand.selection[0].get("title_key"))
	var badge := UiIcons.title(key) if key != "" and key != "<null>" else null
	_title_badge.texture = badge
	_title_badge.visible = badge != null
	if badge:
		_title_badge.modulate = UiIcons.tint("title/" + key, UiIcons.TITLE_COLOR)
		_title_badge.tooltip_text = str(Chronicle.TITLES.get(key, ""))


## Places the panels on the visible rect (which grows past 1600 × 900 on a
## wider window, or with a smaller interface size).
func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	for panel: PanelContainer in [_resources_panel, _sky_panel, _selection_panel, _help_panel]:
		panel.reset_size()
	_resources_panel.position = Vector2(roundf((view.x - _resources_panel.size.x) * 0.5), 8.0)
	_sky_panel.position = Vector2(view.x - _sky_panel.size.x - 12.0, 10.0)
	_selection_panel.position = Vector2(12.0, view.y - 104.0 - _selection_panel.size.y)


## Keeps the call-to-arms button's count of idle men up to date.
func _update_arms() -> void:
	if command_hand == null:
		_arms.visible = false
		return
	var count := command_hand.recruitable().size()
	if count == _arms_count:
		return
	_arms_count = count
	_arms.text = "To arms: %d  (%s)" % [count, Controls.short_label("call_to_arms")] if count > 0 else "Nobody to call up"
	_arms.disabled = count == 0


## Shows the Abominations button once the village has a morgue or an
## Abomination, with a count of those lurking and those loose.
func _update_abominations() -> void:
	if command_hand == null or settlement == null:
		_abominations.visible = false
		return
	var lurking := Abomination.idle_of(get_tree(), settlement).size()
	var all := Abomination.count_of(get_tree(), settlement)
	var has_morgue := false
	for node in get_tree().get_nodes_in_group("morgues"):
		if Settlement.owner_of(node) == settlement:
			has_morgue = true
			break
	var key := "%d/%d/%s" % [lurking, all, has_morgue]
	if key == _abomination_key:
		return
	_abomination_key = key
	_abominations.visible = has_morgue or all > 0
	if lurking > 0:
		_abominations.text = "Unleash %d %s  (%s)" % [lurking, "Abomination" if lurking == 1 else "Abominations", Controls.short_label("unleash")]
	elif all > 0:
		_abominations.text = "Abominations loose: %d" % all
	else:
		_abominations.text = "No Abominations yet"
	_abominations.disabled = lurking == 0


func _on_abominations_pressed() -> void:
	if command_hand:
		Sound.play(&"click")
		command_hand.unleash()


func _on_arms_pressed() -> void:
	if command_hand:
		Sound.play(&"click")
		command_hand.call_to_arms()


func _on_idle_pressed() -> void:
	if command_hand:
		Sound.play(&"click")
		command_hand.select_idle(Input.is_key_pressed(KEY_SHIFT))


func _selection_text() -> String:
	if command_hand == null or command_hand.selection.is_empty():
		return ""
	var selection := command_hand.selection
	if selection.size() == 1:
		return selection[0].describe()
	var counts := {}
	for villager in selection:
		var job_name: String = villager.trade_name()
		counts[job_name] = counts.get(job_name, 0) + 1
	var parts: Array[String] = []
	for job_name: String in counts:
		parts.append("%d %s" % [counts[job_name], job_name.to_lower()])
	return "%d followers selected: %s" % [selection.size(), ", ".join(parts)]


func _on_message(text: String) -> void:
	var label := _label(text, 16)
	label.theme_type_variation = &"FeedLabel"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.size_flags_horizontal = Control.SIZE_SHRINK_END
	_feed.add_child(label)
	_messages.append({"label": label, "age": 0.0})
	while _messages.size() > MAX_MESSAGES:
		(_messages[0].label as Label).queue_free()
		_messages.remove_at(0)


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", TEXT_COLOR)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
