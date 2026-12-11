extends CanvasLayer
## Prototype interface: resource bar, selection panel, message feed and help.
## Placeholder look until the interface gets proper art (see AGENTS.md).

const HELP := """DIVINE MALICE (prototype)
Left mouse: grab / throw · drag the land · double-click to fly
  Set a follower down gently by a tree, rock, field or the sea to give them that job
Right mouse: select a follower · drag a box to select many (Shift adds)
  Then right-click a tree, rock, field, building site, the sea or the ground to give orders · Esc clears
  Right-click the temple for worshippers (belief), an altar for celebrants, the barracks for soldiers
  Ctrl+F1 … F8: remember the selection as a group · F1 … F8: select it again (twice: fly there)
  . or the Idle button (top left): the next follower with nothing to do · Shift: all of them
  , or the To arms button: send an idle man to the barracks, where he is handed a spear
  U, or the Abominations button: send what the morgue has sewn to the nearest good village
Z: slap whoever is under the hand (your own work harder) · F: flick them across the field
G: point (a zealot or soldiers go where you point; your own are singled out)
B: build menu (then 1, 2 … to choose, R to rotate, left click to plan it)
C: ceremonies (then 1, 2 … to hold one): the Feast of Fear, the Blood Night,
  Anoint a Prophet (your most frightened follower preaches fear at home and among rivals)
V: curses (then 1, 2, 3 to take one up, left click to lay it): Barrenness, Ill Luck, Madness
1 to 9, 0, `, [, ], \\, ;, ' and /: miracles; left click to cast (right click or Esc puts it away)
  Great miracles (Hellfire, Open the Graves, Bloodlust) also need 6 celebrants
  kneeling at an altar: right-click an altar to send them
  A full ring left chanting builds power (the sigil glows): its great miracle costs less
  Pestilence reaches anywhere: beyond your influence it costs twice as much
  Fog hides your cruelty (less fear, less awe); a Cold Snap freezes the island
  The Soul Host spends banked souls (5 a shade) on shades that fight for you
  Earthquake: drag across the land where it should split (belief and 12 souls)
  Volcano: a mountain rises where you point and blows (belief, six at the altar and 20 souls)
  Avatar: your own body climbs out of the ground and hunts the good god's people (belief, six and 40 souls)
Souls: the dead near your temple, altars and idols are yours to bank
Set a follower down on an altar to sacrifice them for belief
Grab a good villager where your influence reaches, set them down in it: they are yours
Soldiers (from the barracks): right-click inside a rival village to raid it
Grab a cloud with the left mouse to drag it somewhere else
Grab the sky (tilt the view up until you see it) and drag to move the sun or moon, and the hour (belief; terrifying)
Middle mouse: rotate and tilt · Wheel: zoom
WASD / arrows: pan · Q / E: rotate · Home: return home
P: pause · = and -: game speed · M: mute · H: hide this help
Esc or F10: menu (save, load, options) · K: the chronicle · F9: quick save · F12: quick load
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
var _resources: Label
var _selection: Label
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
	_help = _label(HELP, 14)
	_help.position = Vector2(16, 128)  # Below the buttons.
	add_child(_help)

	_resources = _label("", 22)
	_resources.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_resources.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_resources.position.y = 10
	add_child(_resources)

	_selection = _label("", 16)
	_selection.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_selection.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_selection.position += Vector2(16, -104)  # Above the miracle bar.
	add_child(_selection)

	_feed = VBoxContainer.new()
	_feed.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_feed.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_feed.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_feed.position += Vector2(-16, -132)  # Above the miracle bar and its hint.
	_feed.alignment = BoxContainer.ALIGNMENT_END
	add_child(_feed)

	_idle = _badge_button("IdleButton", Vector2(16, 12), "Followers with nothing to do (.): each press picks out the next. Shift picks them all.")
	_idle.pressed.connect(_on_idle_pressed)
	_arms = _badge_button("ArmsButton", Vector2(16, 50), "Call to arms (,): send the idle grown man nearest a barracks to it. He walks there and is handed a spear. The undead answer too.")
	_arms.pressed.connect(_on_arms_pressed)
	_abominations = _badge_button("AbominationsButton", Vector2(16, 88), "Unleash (U): every Abomination lurking by your morgues lurches off to the nearest good village to hunt its people.")
	_abominations.pressed.connect(_on_abominations_pressed)
	_abominations.visible = false

	_clock = _label("", 18)
	_clock.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_clock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock.position += Vector2(-16, 12)
	add_child(_clock)

	_verdict = ColorRect.new()
	_verdict.color = Color(0.05, 0.02, 0.03, 0.72)
	_verdict.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_verdict.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_verdict.visible = false
	_verdict_text = _label("", 22)
	_verdict_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_verdict_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_verdict_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_verdict.add_child(_verdict_text)
	add_child(_verdict)

	# The interface keeps working while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.message.connect(_on_message)
	_connect_game.call_deferred()


func _process(delta: float) -> void:
	if settlement:
		# Belief and souls are on the gauge at the left of the miracle bar.
		var text := "Wood %d     Stone %d     Food %d     Followers %d" % [
			settlement.stock.wood, settlement.stock.stone, settlement.stock.food, settlement.living_count()]
		var children := settlement.child_count()
		var undead := settlement.undead_count()
		var kinds: Array[String] = ["%d women" % settlement.women_count()]
		if children > 0:
			kinds.append("%d young" % children)
		if undead > 0:
			kinds.append("%d undead" % undead)
		var shades := settlement.shade_count()
		if shades > 0:
			kinds.append("%d shades" % shades)
		text += " (%s)" % ", ".join(kinds)
		text += "     Beds %d/%d" % [settlement.housed_count(), settlement.housing_capacity()]
		if settlement.cot_count() > 0:
			text += "     Cots %d/%d" % [settlement.cots_used(), settlement.cot_count()]
		var hungry := settlement.hungry_count()
		if hungry > 0:
			text += "     Hungry %d" % hungry
		text += "\nFear %d%%     Despair %d%%     Devotion %d%%" % [roundi(settlement.average_fear() * 100.0), roundi(settlement.average_despair() * 100.0), roundi(settlement.average_devotion() * 100.0)]
		var hope := settlement.average_hope()
		if hope >= 0.05:
			text += "     Hope %d%%" % roundi(hope * 100.0)
		var my_prophet := Prophet.of_village(settlement)
		if my_prophet:
			text += "     Prophet: %s" % my_prophet.villager.villager_name
		if settlement.blood_night:
			text += "     Blood Night"
		elif settlement.feast_time > 0.0:
			text += "     Feasted (%d min)" % ceili(settlement.feast_time / 60.0)
		var broken := settlement.broken_count()
		if broken > 0:
			text += "     Broken %d" % broken
		var sick := settlement.sick_count()
		if sick > 0:
			text += "     Sick %d" % sick
		var sky_line: Array[String] = []
		if DayNight.current:
			sky_line.append(DayNight.current.describe())
		if Seasons.current:
			sky_line.append(Seasons.current.describe())
		if Weather.current and is_instance_valid(settlement.storehouse):
			sky_line.append(Weather.current.describe(settlement.storehouse.global_position))
		if not sky_line.is_empty():
			text += "\n" + "     ".join(sky_line)
		for node in get_tree().get_nodes_in_group("rivals"):
			var rival := node as Settlement
			if not rival.is_converted:
				text += "\n%s: %d people, devotion %d%%, awe of you %d%%, hope %d%%%s" % [
					rival.village_name, rival.living_count(), roundi(rival.devotion * 100.0), roundi(rival.awe * 100.0),
					roundi(rival.average_hope() * 100.0), " (broken)" if rival.hope_broken() else ""]
				var their_prophet := Prophet.of_village(rival)
				if their_prophet:
					text += ", prophet %s" % their_prophet.villager.villager_name
				var rival_sick: int = rival.sick_count()
				if rival_sick > 0:
					text += ", %d sick" % rival_sick
		var succession := Succession.current
		if succession and succession.waiting():
			var left := ceili(succession.lull)
			text += "\nSails on the horizon: another good god lands in %d:%02d" % [left / 60, left % 60]
		_resources.text = text
		_resources.size.x = 0  # Let it re-fit, then re-centre.
		_resources.position.x = (get_viewport().get_visible_rect().size.x - _resources.size.x) * 0.5
	_selection.text = _selection_text()
	_update_idle()
	_update_arms()
	_update_abominations()
	_clock.text = _clock_text()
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
		_help.visible = not _help.visible


func _input(event: InputEvent) -> void:
	# Esc on the verdict dismisses it before anything else hears the key.
	if _verdict.visible and event.is_action_pressed("clear_selection"):
		_verdict.visible = false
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
	_help.visible = false


func _clock_text() -> String:
	var game := GameState.current
	if game == null:
		return ""
	if get_tree().paused:
		return "Paused (P)"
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
	_idle.text = "Idle: %d  (.)" % count if count > 0 else "Nobody idle"
	_idle.disabled = count == 0


## A small rounded badge button at the top left, near-black with the god's
## red edge, in the miracle bar's family.
func _badge_button(button_name: String, at: Vector2, tip: String) -> Button:
	var button := Button.new()
	button.name = button_name
	button.focus_mode = Control.FOCUS_NONE
	button.position = at
	button.tooltip_text = tip
	button.add_theme_font_size_override("font_size", 16)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.07, 0.05, 0.06, 0.82 if state != "hover" else 0.95)
		box.border_color = Color(0.95, 0.20, 0.30, 0.9 if state != "disabled" else 0.3)
		box.set_border_width_all(2)
		box.set_corner_radius_all(14)
		box.content_margin_left = 12
		box.content_margin_right = 12
		box.content_margin_top = 4
		box.content_margin_bottom = 4
		button.add_theme_stylebox_override(state, box)
	button.add_theme_color_override("font_color", TEXT_COLOR)
	button.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	button.add_theme_color_override("font_disabled_color", Color(0.6, 0.57, 0.53))
	add_child(button)
	return button


## Keeps the call-to-arms button's count of idle men up to date.
func _update_arms() -> void:
	if command_hand == null:
		_arms.visible = false
		return
	var count := command_hand.recruitable().size()
	if count == _arms_count:
		return
	_arms_count = count
	_arms.text = "To arms: %d  (,)" % count if count > 0 else "Nobody to call up"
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
		_abominations.text = "Unleash %d %s  (U)" % [lurking, "Abomination" if lurking == 1 else "Abominations"]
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
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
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
