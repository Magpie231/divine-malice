class_name MiracleCaster
extends Node3D
## Casting miracles with the hand. A number key picks a miracle from the
## bar; then the left button casts it where the hand is, if the god's
## influence reaches there and there is belief to pay for it. Right click
## or Esc puts the miracle away.
##
## Thrown miracles (the fireball) appear in the hand and are thrown like
## anything else: the god hand handles the release. Aimed miracles
## (lightning) strike where the hand points, again and again while the
## button is held. Placed miracles (rain, storm, heatwave) happen once
## where the hand points. Wind is dragged across the land. Great miracles
## (hellfire) also consume the ring of celebrants kneeling at an altar.

const TEXT_COLOR := Color(0.96, 0.92, 0.86)
const DIM_COLOR := Color(0.55, 0.52, 0.50)
const BAR_FONT_SIZE := 14

@export var god_camera: GodCamera
@export var god_hand: GodHand
@export var settlement: Settlement
@export var build_placer: BuildPlacer

## -1 when no miracle is in hand.
var selected := -1

var _rng := RandomNumberGenerator.new()
var _striking := false
var _strike_timer := 0.0
var _took_primary := false
var _took_command := false
var _bar: HBoxContainer
var _bar_labels: Array[Label] = []
var _hint: Label
var _influence: InfluenceView
var _glow: OmniLight3D
var _dragging := false
var _drag_from := Vector3.ZERO
var _arrow: MeshInstance3D


func _ready() -> void:
	_rng.randomize()
	var layer := CanvasLayer.new()
	add_child(layer)
	_bar = HBoxContainer.new()
	# Bottom centre: the selection panel has the bottom left, messages the right.
	_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bar.position.y -= 16
	_bar.add_theme_constant_override("separation", 12)
	layer.add_child(_bar)
	for k: int in MiracleDefs.BAR.size():
		var label := Label.new()
		label.add_theme_font_size_override("font_size", BAR_FONT_SIZE)
		label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
		label.add_theme_constant_override("outline_size", 4)
		label.mouse_filter = Control.MOUSE_FILTER_STOP  # Click to take it up.
		label.gui_input.connect(_on_bar_input.bind(k))
		_bar.add_child(label)
		_bar_labels.append(label)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 15)
	_hint.add_theme_color_override("font_color", TEXT_COLOR)
	_hint.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	_hint.add_theme_constant_override("outline_size", 4)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.position.y -= 52  # Above the bar.
	_hint.visible = false
	layer.add_child(_hint)
	_influence = InfluenceView.new()
	_influence.settlement = settlement
	add_child(_influence)
	_glow = OmniLight3D.new()
	_glow.omni_range = 9.0
	_glow.light_energy = 0.0
	_glow.shadow_enabled = false
	if god_hand:
		god_hand.add_child(_glow)
	else:
		add_child(_glow)
	_arrow = MeshInstance3D.new()
	var arrow_mesh := BoxMesh.new()
	arrow_mesh.size = Vector3(0.8, 0.3, 1.0)
	_arrow.mesh = arrow_mesh
	var arrow_material := StandardMaterial3D.new()
	arrow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arrow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	arrow_material.albedo_color = Color(0.85, 0.9, 0.85, 0.6)
	_arrow.material_override = arrow_material
	_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arrow.top_level = true
	_arrow.visible = false
	add_child(_arrow)
	_refresh_bar()


## Takes up the miracle at [param index] in the bar, or puts it away if it
## is already in hand.
func select(index: int) -> void:
	if index == selected or index < 0 or index >= MiracleDefs.PICK.size():
		deselect()
		return
	# Whatever the old miracle was doing stops; a held button's release is
	# still swallowed (_took_primary stays set).
	_striking = false
	_dragging = false
	_arrow.visible = false
	if build_placer:
		build_placer.close_menu()
		build_placer.stop_placing()
	selected = index
	Sound.play(&"click")
	var kind: MiracleDefs.Kind = MiracleDefs.PICK[index]
	var verb := ""
	match MiracleDefs.cast_style(kind):
		MiracleDefs.Cast.THROWN:
			verb = "make one, then throw it"
		MiracleDefs.Cast.AIMED:
			verb = "strike (hold to keep striking; free under a storm cloud)"
		MiracleDefs.Cast.DRAG:
			verb = "drag across the land where it should split" if kind == MiracleDefs.Kind.EARTHQUAKE else "drag across the land the way the wind should blow"
		_:
			match kind:
				MiracleDefs.Kind.CURSE_BARREN:
					verb = "curse the houses and fields here (%d m round)" % roundi(Balance.CURSE_BARREN_RADIUS)
				MiracleDefs.Kind.CURSE_ILL_LUCK:
					verb = "curse the few people nearest the hand"
				MiracleDefs.Kind.CURSE_MADNESS:
					verb = "curse the one nearest the hand"
				MiracleDefs.Kind.AVATAR:
					verb = "rise here in your own body"
				_:
					verb = "cast it here"
	_hint.text = "%s   ·   Left click: %s   ·   Right click / Esc: put it away" % [MiracleDefs.display_name(kind), verb]
	_hint.visible = true
	_influence.show_influence(true)
	_glow.light_color = MiracleDefs.color(kind)
	_glow.light_energy = 2.5
	_refresh_bar()


## Takes up [param kind] (a curse from the curse menu, or anything on the bar).
func take_up(kind: MiracleDefs.Kind) -> void:
	var index := MiracleDefs.PICK.find(kind)
	if index != selected:
		select(index)


func deselect() -> void:
	selected = -1
	_striking = false
	_dragging = false
	_arrow.visible = false
	_hint.visible = false
	_influence.show_influence(false)
	_glow.light_energy = 0.0
	_refresh_bar()


func selected_kind() -> int:
	return MiracleDefs.PICK[selected] if selected >= 0 else -1


## What the selected miracle costs at [param point]. Lightning is free
## under a storm cloud: the storm is doing the work. A miracle that can be
## sent beyond the god's influence costs more out there.
func cost_at(point: Vector3) -> float:
	if selected < 0:
		return 0.0
	var kind: MiracleDefs.Kind = MiracleDefs.PICK[selected]
	if kind == MiracleDefs.Kind.LIGHTNING and Weather.current and Weather.current.storm_at(point):
		return 0.0
	if MiracleDefs.casts_far(kind) and settlement and not settlement.in_influence(point):
		return MiracleDefs.cost(kind) * Balance.FAR_CAST_COST
	return MiracleDefs.cost(kind) * ring_discount(kind)


## What share of its belief a great miracle [param kind] costs now: less
## when the ring it would draw on has chanted itself to full power.
func ring_discount(kind: MiracleDefs.Kind) -> float:
	if MiracleDefs.souls(kind) <= 0 or settlement == null:
		return 1.0
	var altar := settlement.ritual_altar()
	if altar and altar.is_charged() and altar.celebrants().size() >= MiracleDefs.souls(kind):
		return 1.0 - Balance.RITUAL_CHARGED_DISCOUNT
	return 1.0


## Why the selected miracle can't be cast at [param point] now, or "".
func check(point: Vector3) -> String:
	if selected < 0 or settlement == null:
		return "No miracle in hand."
	var kind: MiracleDefs.Kind = MiracleDefs.PICK[selected]
	if not settlement.in_influence(point) and not MiracleDefs.casts_far(kind):
		return Quips.out_of_reach()
	if settlement.belief < cost_at(point):
		return Quips.no_belief(MiracleDefs.display_name(kind), roundi(cost_at(point)))
	if kind in [MiracleDefs.Kind.RAIN, MiracleDefs.Kind.STORM, MiracleDefs.Kind.WIND, MiracleDefs.Kind.HEATWAVE, MiracleDefs.Kind.FOG, MiracleDefs.Kind.COLD_SNAP] and Weather.current == null:
		return "The sky is not listening."
	if kind == MiracleDefs.Kind.PESTILENCE and Pestilence.current == null:
		return "Nothing here will catch."
	if kind == MiracleDefs.Kind.RAISE_DEAD and not MiracleEffects.anyone_to_raise(get_tree(), point):
		return Quips.no_corpses()
	if kind == MiracleDefs.Kind.OPEN_GRAVES and MiracleEffects.openable_graves(get_tree(), point).is_empty() \
			and MiracleEffects.raisable_corpses(get_tree(), point, Balance.OPEN_GRAVES_RADIUS).is_empty():
		return Quips.no_graves()
	if kind == MiracleDefs.Kind.BLOODLUST and MiracleEffects.bloodlust_soldiers(settlement, point).is_empty():
		return Quips.no_soldiers_near()
	if kind in MiracleDefs.CURSES and Curse.targets(curse_of(kind), get_tree(), point).is_empty():
		return Quips.nothing_to_wither() if kind == MiracleDefs.Kind.CURSE_BARREN else Quips.no_one_to_curse()
	var harvest := MiracleDefs.harvest(kind)
	if harvest > settlement.souls:
		return Quips.no_souls(MiracleDefs.display_name(kind), harvest, settlement.souls)
	var souls := MiracleDefs.souls(kind)
	if souls > 0:
		var altar := settlement.ritual_altar()
		var have := altar.celebrants().size() if altar else 0
		if have < souls:
			return Quips.ritual_short(MiracleDefs.display_name(kind), souls, have)
	return ""


## Casts the selected miracle at [param point], paying for it. Returns the
## fireball for thrown miracles, true/false for aimed ones (whether it
## struck), or null if it couldn't be cast.
func cast(point: Vector3) -> Variant:
	var reason := check(point)
	if reason != "":
		Events.say(reason)
		Sound.play(&"no_belief")
		return null
	var kind: MiracleDefs.Kind = MiracleDefs.PICK[selected]
	if MiracleDefs.cast_style(kind) == MiracleDefs.Cast.DRAG:
		return null  # Wind and earthquakes need a direction: see cast_drag.
	settlement.spend_belief(cost_at(point))
	match kind:
		MiracleDefs.Kind.FIREBALL:
			Sound.play(&"fireball", god_hand.hold_point() if god_hand else point)
		MiracleDefs.Kind.LIGHTNING:
			pass  # The thunder says it all.
		_ when kind in MiracleDefs.CURSES or kind == MiracleDefs.Kind.AVATAR:
			pass  # Each curse, and the Avatar, has its own sound.
		_:
			Sound.play(&"cast", point)
	if MiracleDefs.souls(kind) > 0:
		_consume_ring(kind)
	if MiracleDefs.harvest(kind) > 0 and not MiracleDefs.harvest_each(kind):
		settlement.spend_souls(MiracleDefs.harvest(kind))
	_refresh_bar()
	match kind:
		MiracleDefs.Kind.FIREBALL:
			var ball := Fireball.new()
			# Placed before it enters the tree (the world root sits at the origin).
			ball.position = god_hand.hold_point() if god_hand else point + Vector3.UP * 6.0
			_world().add_child(ball)
			if god_hand:
				god_hand.grab(ball)
			return ball
		MiracleDefs.Kind.LIGHTNING:
			MiracleEffects.lightning_strike(_world(), point, _rng)
			return true
		MiracleDefs.Kind.RAIN:
			return Weather.current.spawn_cloud(Cloud.Kind.RAIN, point)
		MiracleDefs.Kind.STORM:
			Events.terrify(point, Balance.FEAR_OF_MIRACLE * 0.5, Balance.MIRACLE_FEAR_RADIUS)
			return Weather.current.spawn_cloud(Cloud.Kind.STORM, point)
		MiracleDefs.Kind.HEATWAVE:
			Weather.current.heatwave()
			return true
		MiracleDefs.Kind.FOG:
			Weather.current.fog_bank()
			return true
		MiracleDefs.Kind.COLD_SNAP:
			Weather.current.cold_snap()
			Sound.play(&"freeze", point)
			return true
		MiracleDefs.Kind.PESTILENCE:
			return Pestilence.current.release_miasma(point)
		MiracleDefs.Kind.RAISE_DEAD:
			return MiracleEffects.raise_dead(_world(), point)
		MiracleDefs.Kind.HELLFIRE:
			var hellfire := Hellfire.create(point, settlement.terrain, _rng.randi())
			_world().add_child(hellfire)
			return hellfire
		MiracleDefs.Kind.OPEN_GRAVES:
			return MiracleEffects.open_graves(_world(), point)
		MiracleDefs.Kind.BLOODLUST:
			return MiracleEffects.bloodlust(_world(), settlement, point)
		MiracleDefs.Kind.SOUL_HOST:
			return MiracleEffects.soul_host(_world(), settlement, point)
		MiracleDefs.Kind.CURSE_BARREN, MiracleDefs.Kind.CURSE_ILL_LUCK, MiracleDefs.Kind.CURSE_MADNESS:
			return Curse.cast(curse_of(kind), get_tree(), point)
		MiracleDefs.Kind.VOLCANO:
			var volcano := Volcano.create(point, settlement.terrain, _rng.randi())
			_world().add_child(volcano)
			volcano.tree_exiting.connect(func() -> void: Events.say(Quips.volcano(volcano.killed())))
			return volcano
		MiracleDefs.Kind.AVATAR:
			var avatar := Avatar.create(point, settlement, _rng.randi())
			_world().add_child(avatar)
			return avatar
	return null


## The curse a curse miracle lays.
static func curse_of(kind: MiracleDefs.Kind) -> Curse.Kind:
	match kind:
		MiracleDefs.Kind.CURSE_ILL_LUCK:
			return Curse.Kind.ILL_LUCK
		MiracleDefs.Kind.CURSE_MADNESS:
			return Curse.Kind.MADNESS
	return Curse.Kind.BARREN


## Kills the celebrants a great miracle needs, from the fullest altar.
## check() has already made sure there are enough.
func _consume_ring(kind: MiracleDefs.Kind) -> void:
	var need := MiracleDefs.souls(kind)
	var altar := settlement.ritual_altar()
	var ring := altar.celebrants()
	for k: int in mini(need, ring.size()):
		var v := ring[k]
		Effects.sacrifice(_world(), v.global_position + Vector3.UP, 0.6)
		v.die("ritual")
	altar.discharge()
	Events.say(Quips.ritual(need, MiracleDefs.display_name(kind)))
	Events.feel_dread(Balance.MUSIC_DREAD_GREAT)


## Casts the selected drag miracle from [param from] to [param to]: a
## wind, or an earthquake's fault. Returns whether it worked.
func cast_drag(from: Vector3, to: Vector3) -> bool:
	if selected >= 0 and MiracleDefs.PICK[selected] == MiracleDefs.Kind.EARTHQUAKE:
		return cast_quake(from, to) != null
	return cast_wind(from, to)


## Splits the land along the drag from [param from] to [param to]. Returns
## the earthquake, or null if it couldn't be cast.
func cast_quake(from: Vector3, to: Vector3) -> Earthquake:
	var reason := check(from)
	if reason != "":
		Events.say(reason)
		Sound.play(&"no_belief")
		return null
	if Vector2(to.x - from.x, to.z - from.z).length() < 3.0:
		Events.say(Quips.quake_needs_drag())
		return null
	settlement.spend_belief(cost_at(from))
	settlement.spend_souls(MiracleDefs.harvest(MiracleDefs.Kind.EARTHQUAKE))
	_refresh_bar()
	var quake := Earthquake.create(from, to, settlement.terrain, _rng.randi())
	_world().add_child(quake)
	quake.tree_exiting.connect(func() -> void: Events.say(Quips.earthquake(quake._swallowed.size())))
	return quake


## Summons a wind blowing from [param from] towards [param to]: the longer
## the drag, the stronger the wind. Returns whether it worked.
func cast_wind(from: Vector3, to: Vector3) -> bool:
	var reason := check(from)
	if reason != "":
		Events.say(reason)
		return false
	var drag := Vector2(to.x - from.x, to.z - from.z)
	if drag.length() < 3.0:
		Events.say(Quips.wind_needs_drag())
		return false
	settlement.spend_belief(cost_at(from))
	_refresh_bar()
	var strength := clampf(drag.length() * 0.4, Balance.GUST_MIN, Balance.GUST_MAX)
	Weather.current.gust(drag, strength)
	return true


func _world() -> Node:
	return get_parent() if get_parent() else self


func _process(delta: float) -> void:
	_refresh_bar()
	if selected < 0:
		return
	if build_placer and (build_placer.placing or build_placer.menu_open):
		deselect()
		return
	if _dragging and god_hand:
		var to := god_hand.pointer
		var span := Vector3(to.x - _drag_from.x, 0.0, to.z - _drag_from.z)
		_arrow.visible = span.length() > 1.0
		if _arrow.visible:
			var forward := span.normalized()
			var side := Vector3.UP.cross(forward).normalized()
			_arrow.global_transform = Transform3D(Basis(side, Vector3.UP, forward).scaled_local(Vector3(1.0, 1.0, span.length())), _drag_from.lerp(to, 0.5) + Vector3.UP * 1.0)
	if _striking and MiracleDefs.cast_style(MiracleDefs.PICK[selected]) == MiracleDefs.Cast.AIMED:
		_strike_timer -= delta
		if _strike_timer <= 0.0:
			_strike_timer = Balance.LIGHTNING_REPEAT
			if cast(god_hand.pointer if god_hand else Vector3.ZERO) == null:
				_striking = false


func _unhandled_input(event: InputEvent) -> void:
	for k: int in MiracleDefs.BAR.size():
		if event.is_action_pressed("miracle_%d" % (k + 1)):
			select(k)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_released("hand_primary") and _took_primary:
		_took_primary = false
		_striking = false
		if _dragging:
			_dragging = false
			_arrow.visible = false
			cast_drag(_drag_from, god_hand.pointer if god_hand else _drag_from)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_released("hand_command") and _took_command:
		_took_command = false
		get_viewport().set_input_as_handled()
		return
	if selected < 0:
		return
	if event.is_action_pressed("hand_primary"):
		if god_hand and god_hand.held:
			return  # Already holding something: let the hand deal with it.
		var kind: MiracleDefs.Kind = MiracleDefs.PICK[selected]
		var point: Vector3 = god_hand.pointer if god_hand else Vector3.ZERO
		var style := MiracleDefs.cast_style(kind)
		if style == MiracleDefs.Cast.THROWN:
			# The hand now holds the fireball and handles the release itself.
			cast(point)
		elif style == MiracleDefs.Cast.DRAG:
			_took_primary = true
			var reason := check(point)
			if reason != "":
				Events.say(reason)
			else:
				_dragging = true
				_drag_from = point
		elif style == MiracleDefs.Cast.PLACED:
			_took_primary = true
			cast(point)
		else:
			_took_primary = true
			if cast(point) != null:
				_striking = true
				_strike_timer = Balance.LIGHTNING_REPEAT
	elif event.is_action_pressed("hand_command"):
		_took_command = true
		deselect()
	elif event.is_action_pressed("clear_selection"):
		deselect()
	else:
		return
	get_viewport().set_input_as_handled()


func _on_bar_input(event: InputEvent, k: int) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		select(k)
		get_viewport().set_input_as_handled()


## Keys whose names read badly on the bar, as the player sees them.
const KEY_NAMES := {KEY_QUOTELEFT: "`", KEY_BRACKETLEFT: "[", KEY_BRACKETRIGHT: "]", KEY_BACKSLASH: "\\", KEY_SEMICOLON: ";", KEY_APOSTROPHE: "'", KEY_SLASH: "/"}


## The key that takes up miracle [param k] on the bar, as the player sees it.
static func key_label(k: int) -> String:
	var action := "miracle_%d" % (k + 1)
	if InputMap.has_action(action):
		for event in InputMap.action_get_events(action):
			var key := event as InputEventKey
			if key:
				var code := key.keycode if key.keycode != KEY_NONE else key.physical_keycode
				return KEY_NAMES.get(code, OS.get_keycode_string(code))
	return str(k + 1)


func _refresh_bar() -> void:
	if _bar_labels.is_empty():
		return
	var belief := settlement.belief if settlement else 0.0
	var ring := 0
	if settlement:
		var altar := settlement.ritual_altar()
		ring = altar.celebrants().size() if altar else 0
	for k: int in _bar_labels.size():
		var kind: MiracleDefs.Kind = MiracleDefs.BAR[k]
		var label := _bar_labels[k]
		var cost := MiracleDefs.cost(kind) * ring_discount(kind)
		if k == selected and god_hand:
			cost = cost_at(god_hand.pointer)
		var key := key_label(k)
		var text := "%s  %s  (%d)" % [key, MiracleDefs.display_name(kind), roundi(cost)]
		var souls := MiracleDefs.souls(kind)
		var harvest := MiracleDefs.harvest(kind)
		if souls > 0 and harvest > 0:
			text = "%s  %s  (%d + %d + %d souls)" % [key, MiracleDefs.display_name(kind), roundi(cost), souls, harvest]
		elif souls > 0:
			text = "%s  %s  (%d + %d)" % [key, MiracleDefs.display_name(kind), roundi(cost), souls]
		elif harvest > 0 and MiracleDefs.harvest_each(kind):
			text = "%s  %s  (%d, %d souls each)" % [key, MiracleDefs.display_name(kind), roundi(cost), harvest]
		elif harvest > 0:
			text = "%s  %s  (%d + %d souls)" % [key, MiracleDefs.display_name(kind), roundi(cost), harvest]
		label.text = "[ %s ]" % text if k == selected else text
		var color := MiracleDefs.color(kind) if k == selected else TEXT_COLOR
		var banked := settlement.souls if settlement else 0
		var ready := belief >= cost and ring >= MiracleDefs.souls(kind) and banked >= MiracleDefs.harvest(kind)
		label.add_theme_color_override("font_color", color if ready else DIM_COLOR)
	_fit_bar()


## Shrinks the bar's text until it fits across a narrow window.
func _fit_bar() -> void:
	var room := get_viewport().get_visible_rect().size.x - 40.0
	for font_size: int in range(BAR_FONT_SIZE, 8, -1):
		var width := float(_bar.get_theme_constant("separation")) * (_bar_labels.size() - 1)
		for label in _bar_labels:
			label.add_theme_font_size_override("font_size", font_size)
			width += label.get_minimum_size().x
		if width <= room:
			return
