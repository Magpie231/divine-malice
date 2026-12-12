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
var _bar: MiracleBar
var _hint: Label
var _influence: InfluenceView
var _glow: OmniLight3D
var _dragging := false
var _drag_from := Vector3.ZERO
var _arrow: MeshInstance3D
## The miracle's reach on the ground under the hand.
var _ring: TargetRing
## Why the miracle in hand can't be cast where the hand points, if it can't.
var _why: Label
var _reason := ""
var _aim_timer := 0.0

## How often the reason under the hand is looked at again, in seconds.
const AIM_CHECK := 0.25
const WHY_COLOR := Color(1.0, 0.62, 0.55)


func _ready() -> void:
	_rng.randomize()
	var layer := CanvasLayer.new()
	add_child(layer)
	_bar = MiracleBar.new()
	_bar.settlement = settlement
	# Bottom centre (it places itself): the selection panel has the bottom
	# left, messages the right.
	_bar.picked.connect(select)
	layer.add_child(_bar)
	_hint = Label.new()
	_hint.theme_type_variation = &"FeedLabel"
	_hint.add_theme_font_size_override("font_size", 15)
	_hint.add_theme_color_override("font_color", TEXT_COLOR)
	_hint.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	_hint.add_theme_constant_override("outline_size", 4)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.position.y -= 104  # Above the bar.
	_hint.visible = false
	layer.add_child(_hint)
	_why = Label.new()
	_why.add_theme_font_size_override("font_size", 15)
	_why.add_theme_color_override("font_color", WHY_COLOR)
	_why.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	_why.add_theme_constant_override("outline_size", 4)
	_why.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_why.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_why.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_why.position.y -= 128  # Over the hint.
	_why.visible = false
	layer.add_child(_why)
	_ring = TargetRing.new()
	add_child(_ring)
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
			match kind:
				MiracleDefs.Kind.EARTHQUAKE:
					verb = "drag across the land where it should split"
				MiracleDefs.Kind.TIDAL_WAVE:
					verb = "drag from the sea towards the shore it should hit"
				_:
					verb = "drag across the land the way the wind should blow"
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
				MiracleDefs.Kind.PLAGUE_OF_RATS:
					verb = "lay them on a store or a granary"
				MiracleDefs.Kind.NIGHT_TERRORS:
					verb = "send them into a sleeping village (at night)"
				MiracleDefs.Kind.CALL_OF_THE_WILD:
					verb = "howl here: every beast in earshot comes"
				_:
					verb = "cast it here"
	_hint.text = "%s   ·   Left click: %s   ·   Right click / Esc: put it away" % [MiracleDefs.display_name(kind), verb]
	_hint.visible = true
	_aim_timer = 0.0  # Look at the hand's spot straight away.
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
	_why.visible = false
	_reason = ""
	_ring.hide_ring()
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
	if not settlement.in_influence(point) and not MiracleDefs.casts_far(kind) \
			and not settlement.near_influence(point, MiracleDefs.beyond(kind)):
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
	if kind == MiracleDefs.Kind.AVATAR and settlement.terrain and settlement.terrain.height_at(point.x, point.z) <= Avatar.DRY_GROUND:
		return Quips.avatar_no_water()
	if kind in MiracleDefs.CURSES and Curse.targets(curse_of(kind), get_tree(), point).is_empty():
		return Quips.nothing_to_wither() if kind == MiracleDefs.Kind.CURSE_BARREN else Quips.no_one_to_curse()
	if kind == MiracleDefs.Kind.RAISE_ISLAND:
		var room := RaisedIsland.room_for(settlement.terrain, point)
		if room != "":
			return Quips.island_no_room(room)
	if kind == MiracleDefs.Kind.DROWNING:
		var why := Drowning.refusal(settlement.terrain, point, settlement)
		if why != "":
			return Quips.drowning_refused(why)
	if kind == MiracleDefs.Kind.PLAGUE_OF_RATS:
		var why := RatPlague.refusal(get_tree(), point)
		if why != "":
			return Quips.rats_refused(why)
	if kind == MiracleDefs.Kind.NIGHT_TERRORS:
		var why := NightTerror.refusal(get_tree(), point)
		if why != "":
			return Quips.terror_refused(why)
	if kind == MiracleDefs.Kind.CALL_OF_THE_WILD and WildCall.listeners(get_tree(), point).is_empty():
		return Quips.wild_none()
	if kind == MiracleDefs.Kind.TIDAL_WAVE and settlement.terrain and settlement.terrain.height_at(point.x, point.z) > -Balance.TIDE_START_DEPTH:
		return Quips.tide_refused("dry")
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
	_flourish(kind)
	match kind:
		MiracleDefs.Kind.FIREBALL:
			Sound.play(&"fireball", god_hand.hold_point() if god_hand else point)
		MiracleDefs.Kind.LIGHTNING:
			pass  # The thunder says it all.
		_ when kind in MiracleDefs.CURSES or kind in [MiracleDefs.Kind.AVATAR, MiracleDefs.Kind.NIGHT_TERRORS, MiracleDefs.Kind.CALL_OF_THE_WILD]:
			pass  # Each curse, the Avatar, the terrors and the howl have their own sound.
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
			Weather.current.cold_snap(Balance.COLD_TIME, true)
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
		MiracleDefs.Kind.RAISE_ISLAND:
			var island := RaisedIsland.create(point, settlement.terrain, _rng.randi())
			_world().add_child(island)
			return island
		MiracleDefs.Kind.DROWNING:
			var drowning := Drowning.create(point, settlement.terrain, _rng.randi())
			_world().add_child(drowning)
			return drowning
		MiracleDefs.Kind.LOCUST_SWARM:
			var swarm := LocustSwarm.create(point, settlement.terrain, _rng.randi())
			_world().add_child(swarm)
			return swarm
		MiracleDefs.Kind.PLAGUE_OF_RATS:
			var rats := RatPlague.create(RatPlague.target_at(get_tree(), point), settlement.terrain, _rng.randi())
			_world().add_child(rats)
			return rats
		MiracleDefs.Kind.NIGHT_TERRORS:
			return NightTerror.cast(_world(), point)
		MiracleDefs.Kind.CALL_OF_THE_WILD:
			return WildCall.cast(_world(), point)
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
	var spent: Array = []
	for k: int in mini(need, ring.size()):
		spent.append(Chronicle.full_name(ring[k]))
	Chronicle.note(Quips.chronicle_great(MiracleDefs.display_name(kind), spent), 5.0)
	Chronicle.hush("ritual")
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
	if selected >= 0 and MiracleDefs.PICK[selected] == MiracleDefs.Kind.TIDAL_WAVE:
		return cast_tide(from, to) != null
	return cast_wind(from, to)


## Raises a wave out at sea at [param from] and sends it towards
## [param to], onto whatever shore lies that way. Returns the wave, or null
## if it couldn't be cast.
func cast_tide(from: Vector3, to: Vector3) -> TidalWave:
	var reason := check(from)
	if reason == "" and Vector2(to.x - from.x, to.z - from.z).length() < 3.0:
		reason = Quips.tide_needs_drag()
	if reason == "":
		var why := TidalWave.refusal(settlement.terrain, from, to)
		if why != "":
			reason = Quips.tide_refused(why)
	if reason != "":
		Events.say(reason)
		Sound.play(&"no_belief")
		return null
	settlement.spend_belief(cost_at(from))
	_flourish(MiracleDefs.Kind.TIDAL_WAVE)
	Sound.play(&"cast", from)
	_refresh_bar()
	var wave := TidalWave.create(from, to, settlement.terrain, _rng.randi())
	_world().add_child(wave)
	return wave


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
	_flourish(MiracleDefs.Kind.EARTHQUAKE)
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
	_flourish(MiracleDefs.Kind.WIND)
	_refresh_bar()
	var strength := clampf(drag.length() * 0.4, Balance.GUST_MIN, Balance.GUST_MAX)
	Weather.current.gust(drag, strength)
	return true


func _world() -> Node:
	return get_parent() if get_parent() else self


func _process(delta: float) -> void:
	_refresh_bar()
	if (_took_primary or _striking or _dragging) and not Input.is_action_pressed("hand_primary"):
		_lost_release()
	if selected < 0:
		return
	if build_placer and (build_placer.placing or build_placer.menu_open):
		deselect()
		return
	if god_hand and not god_hand.pointer_in_sky:
		update_aim(god_hand.pointer, delta)
	elif god_hand:
		_ring.hide_ring()  # Pointing at the sky: nowhere to cast.
		_why.visible = false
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


## The button came up where the caster never heard it (released while the
## game was paused or a menu was open, or the window lost focus): stop
## striking, and drop a drag uncast rather than cast it somewhere unseen.
func _lost_release() -> void:
	_took_primary = false
	_striking = false
	if _dragging:
		_dragging = false
		_arrow.visible = false


## Shows the miracle in hand aimed at [param point]: its reach as a ring
## on the ground, in its colour or grey where it can't be cast, and over
## the hint, why not. The reason is looked at again every AIM_CHECK
## seconds, not every frame.
func update_aim(point: Vector3, delta: float) -> void:
	if selected < 0:
		return
	var kind: MiracleDefs.Kind = MiracleDefs.PICK[selected]
	_aim_timer -= delta
	if _aim_timer <= 0.0:
		_aim_timer = AIM_CHECK
		# A fireball already in the hand has been paid for: nothing to refuse.
		_reason = "" if god_hand and god_hand.held else check(point)
		_why.text = _reason
		_why.visible = _reason != ""
	var reach := 0.0 if _dragging else MiracleDefs.reach(kind)
	_ring.show_at(point, reach, MiracleDefs.color(kind), _reason == "", settlement.terrain if settlement else null, delta)


## Why the miracle in hand can't be cast where the hand last pointed, or "".
func aim_reason() -> String:
	return _reason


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
		if god_hand and god_hand.pointer_in_sky:
			return  # Nowhere to cast: let the hand grab the sky instead.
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


## The key that takes up miracle [param k] on the bar, as the player sees
## it (their own binding, roadmap 68).
static func key_label(k: int) -> String:
	return Controls.short_label("miracle_%d" % (k + 1))


## The bar's flourish on the badge of a miracle just cast.
func _flourish(kind: MiracleDefs.Kind) -> void:
	if _bar:
		_bar.flourish(kind)


func _refresh_bar() -> void:
	if _bar == null or _bar.slots.is_empty():
		return
	var belief := settlement.belief if settlement else 0.0
	var ring := 0
	if settlement:
		var altar := settlement.ritual_altar()
		ring = altar.celebrants().size() if altar else 0
	var banked := settlement.souls if settlement else 0
	for k: int in MiracleDefs.BAR.size():
		var kind: MiracleDefs.Kind = MiracleDefs.BAR[k]
		var cost := MiracleDefs.cost(kind) * ring_discount(kind)
		if k == selected and god_hand:
			cost = cost_at(god_hand.pointer)
		_bar.show_slot(k, key_label(k), price_text(kind, cost), belief >= cost and ring >= MiracleDefs.souls(kind) and banked >= MiracleDefs.harvest(kind), k == selected)


## A miracle's price, short enough to sit under its badge: belief, then
## celebrants, then souls ("90+6+40s"; "30, 5s each" for the Soul Host).
static func price_text(kind: MiracleDefs.Kind, cost: float) -> String:
	var text := str(roundi(cost))
	if MiracleDefs.souls(kind) > 0:
		text += "+%d" % MiracleDefs.souls(kind)
	var harvest := MiracleDefs.harvest(kind)
	if harvest > 0:
		text += (", %ds each" if MiracleDefs.harvest_each(kind) else "+%ds") % harvest
	return text
