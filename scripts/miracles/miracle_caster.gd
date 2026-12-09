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
## button is held.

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
var _bar: HBoxContainer
var _bar_labels: Array[Label] = []
var _hint: Label
var _influence: InfluenceView
var _glow: OmniLight3D


func _ready() -> void:
	_rng.randomize()
	var layer := CanvasLayer.new()
	add_child(layer)
	_bar = HBoxContainer.new()
	_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bar.position += Vector2(16, -16)
	_bar.add_theme_constant_override("separation", 18)
	layer.add_child(_bar)
	for k: int in MiracleDefs.BAR.size():
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 15)
		label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
		label.add_theme_constant_override("outline_size", 4)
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
	_hint.position.y -= 24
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
	_refresh_bar()


## Takes up the miracle at [param index] in the bar, or puts it away if it
## is already in hand.
func select(index: int) -> void:
	if index == selected or index < 0 or index >= MiracleDefs.BAR.size():
		deselect()
		return
	if build_placer:
		build_placer.close_menu()
		build_placer.stop_placing()
	selected = index
	var kind: MiracleDefs.Kind = MiracleDefs.BAR[index]
	var verb := "throw it" if MiracleDefs.cast_style(kind) == MiracleDefs.Cast.THROWN else "strike (hold to keep striking)"
	_hint.text = "%s   ·   Left click: %s   ·   Right click / Esc: put it away" % [MiracleDefs.display_name(kind), verb]
	_hint.visible = true
	_influence.show_influence(true)
	_glow.light_color = MiracleDefs.color(kind)
	_glow.light_energy = 2.5
	_refresh_bar()


func deselect() -> void:
	selected = -1
	_striking = false
	_hint.visible = false
	_influence.show_influence(false)
	_glow.light_energy = 0.0
	_refresh_bar()


func selected_kind() -> int:
	return MiracleDefs.BAR[selected] if selected >= 0 else -1


## Why the selected miracle can't be cast at [param point] now, or "".
func check(point: Vector3) -> String:
	if selected < 0 or settlement == null:
		return "No miracle in hand."
	var kind: MiracleDefs.Kind = MiracleDefs.BAR[selected]
	if not settlement.in_influence(point):
		return Quips.out_of_reach()
	if settlement.belief < MiracleDefs.cost(kind):
		return Quips.no_belief(MiracleDefs.display_name(kind), roundi(MiracleDefs.cost(kind)))
	return ""


## Casts the selected miracle at [param point], paying for it. Returns the
## fireball for thrown miracles, true/false for aimed ones (whether it
## struck), or null if it couldn't be cast.
func cast(point: Vector3) -> Variant:
	var reason := check(point)
	if reason != "":
		Events.say(reason)
		return null
	var kind: MiracleDefs.Kind = MiracleDefs.BAR[selected]
	settlement.spend_belief(MiracleDefs.cost(kind))
	_refresh_bar()
	match kind:
		MiracleDefs.Kind.FIREBALL:
			var ball := Fireball.new()
			_world().add_child(ball)
			ball.global_position = god_hand.hold_point() if god_hand else point + Vector3.UP * 6.0
			if god_hand:
				god_hand.grab(ball)
			return ball
		MiracleDefs.Kind.LIGHTNING:
			MiracleEffects.lightning_strike(_world(), point, _rng)
			return true
	return null


func _world() -> Node:
	return get_parent() if get_parent() else self


func _process(delta: float) -> void:
	_refresh_bar()
	if selected < 0:
		return
	if build_placer and (build_placer.placing or build_placer.menu_open):
		deselect()
		return
	if _striking:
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
		var kind: MiracleDefs.Kind = MiracleDefs.BAR[selected]
		var point: Vector3 = god_hand.pointer if god_hand else Vector3.ZERO
		if MiracleDefs.cast_style(kind) == MiracleDefs.Cast.THROWN:
			# The hand now holds the fireball and handles the release itself.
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


func _refresh_bar() -> void:
	if _bar_labels.is_empty():
		return
	var belief := settlement.belief if settlement else 0.0
	for k: int in _bar_labels.size():
		var kind: MiracleDefs.Kind = MiracleDefs.BAR[k]
		var label := _bar_labels[k]
		var cost := MiracleDefs.cost(kind)
		var text := "%d  %s  (%d)" % [k + 1, MiracleDefs.display_name(kind), roundi(cost)]
		label.text = "[ %s ]" % text if k == selected else text
		var color := MiracleDefs.color(kind) if k == selected else TEXT_COLOR
		label.add_theme_color_override("font_color", color if belief >= cost else DIM_COLOR)
