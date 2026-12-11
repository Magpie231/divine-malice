class_name MiracleBar
extends HBoxContainer
## The miracle bar along the bottom of the screen: the god's belief and
## souls gauge, then a round badge for each miracle with its icon, its key
## and its price, in groups. A miracle
## the god can't pay for is dimmed; the one in hand is ringed in its colour
## and lifted. Hovering a badge names it and spells out its price. Click
## one to take it up (the caster does the rest).
##
## The badges are alive (roadmap 66): an affordable miracle's icon plays its
## flipbook sheet (WI-70) or, without one, pulses its glow and lets motes
## drift up through it; the one in hand runs brighter and faster; a cast
## miracle throws out a ring and a flash in its colour.

signal picked(index: int)

## A badge's size at full scale; it shrinks to fit a narrow window.
const SLOT := 52.0
const GAP := 6.0
const BOTTOM_MARGIN := 14.0
## Extra space before these bar positions, grouping the bar as it is
## ordered: everyday miracles, the first great ones, fog and cold, then
## those paid in souls.
const GROUP_BREAKS := [8, 11, 13]
const TEXT_COLOR := Color(0.96, 0.92, 0.86)
const DIM_COLOR := Color(0.55, 0.52, 0.50)
## The flipbook sheets: 4 × 4 frames at 8 a second.
const SHEET_FRAMES := 4
const SHEET_FPS := 8.0
## How long the cast flourish lasts, in seconds.
const FLOURISH_TIME := 0.7
## How much faster a miracle in hand animates.
const IN_HAND_SPEED := 1.6

var settlement: Settlement
var gauge: BeliefGauge
var slots: Array[Slot] = []
var _tip: Label
var _hovered := -1


## One badge on the bar.
class Slot:
	extends Control
	var kind: MiracleDefs.Kind
	var index := 0
	var key := ""
	var price := ""
	var affordable := true
	var selected := false
	var great := false
	var hovered := false
	var unit := 1.0
	## The badge's own clock, for its animation.
	var clock := 0.0
	## Seconds left of the cast flourish.
	var flourish := 0.0
	var _icon: Texture2D
	var _sheet: Texture2D
	## The painted rim (WI-70 `badge.png`), or null to draw one.
	var _rim: Texture2D

	func _init(k: MiracleDefs.Kind, i: int) -> void:
		kind = k
		index = i
		great = MiracleDefs.souls(k) > 0
		_icon = MiracleIcons.icon(k)
		_sheet = MiracleIcons.sheet(k)
		_rim = UiTheme.art("badge.png")
		clock = i * 0.37  # So the badges don't pulse in step.
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_NONE

	## Whether the badge is moving: an affordable or held miracle, or one
	## just cast.
	func animated() -> bool:
		return affordable or selected or flourish > 0.0

	func _process(delta: float) -> void:
		if flourish > 0.0:
			flourish = maxf(flourish - delta, 0.0)
		if animated():
			clock += delta * (IN_HAND_SPEED if selected else 1.0)
			queue_redraw()

	## The flipbook frame showing now.
	func frame() -> int:
		return int(clock * SHEET_FPS) % (SHEET_FRAMES * SHEET_FRAMES)

	func _draw() -> void:
		var s := size.x
		var c := Vector2(s * 0.5, s * 0.5 - (3.0 * unit if selected else 0.0))
		var r := s * 0.5 - 2.0
		var color := MiracleDefs.color(kind)
		if selected:
			draw_circle(c, r + 3.0 * unit, Color(color, 0.35))
		var edge := color if selected else (Color(color, 0.75) if affordable else Color(0.35, 0.33, 0.33, 0.8))
		if _rim:
			# The painted rim, with the miracle's colour as a thin line inside it.
			var shade := Color.WHITE if affordable or selected else Color(0.62, 0.6, 0.6)
			draw_texture_rect(_rim, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, shade)
			draw_arc(c, r * 0.86, 0.0, TAU, 40, edge, (2.4 if selected else 1.3) * unit, true)
		else:
			draw_circle(c, r, Color(0.07, 0.05, 0.06, 0.88))
			draw_arc(c, r, 0.0, TAU, 40, edge, (3.0 if selected else 1.6) * unit, true)
		if great:
			draw_arc(c, r * 0.78 if _rim else r - 3.5 * unit, 0.0, TAU, 40, Color(Effects.SACRIFICE_COLOR, 0.55 if affordable else 0.25), 1.0 * unit, true)
		# The glow behind the icon, breathing slowly.
		if affordable or selected:
			var breath := 0.5 + 0.5 * sin(clock * TAU / 2.6)
			var glow := (0.16 + 0.12 * breath) if selected else (0.06 + 0.07 * breath)
			draw_circle(c, r * 0.78, Color(color, glow))
		var tint := Color.WHITE if affordable else Color(0.42, 0.40, 0.40, 0.85)
		if selected:
			tint = tint.lightened(0.12)
		elif hovered:
			tint = tint.lightened(0.15)
		var icon_size := r * 1.45
		var icon_rect := Rect2(c - Vector2(icon_size, icon_size) * 0.5, Vector2(icon_size, icon_size))
		if _sheet and (affordable or selected):
			var cell := _sheet.get_size() / SHEET_FRAMES
			var f := frame()
			draw_texture_rect_region(_sheet, icon_rect, Rect2(Vector2(f % SHEET_FRAMES, floori(f / float(SHEET_FRAMES))) * cell, cell), tint)
		else:
			draw_texture_rect(_icon, icon_rect, false, tint)
		# Without a sheet, motes drift up through the icon.
		if _sheet == null and (affordable or selected):
			var mote := color.lightened(0.45)
			for m: int in 3:
				var phase := fposmod(clock * 0.32 + m / 3.0, 1.0)
				var drift := sin(phase * TAU + m * 2.1) * r * 0.42
				var at := c + Vector2(drift, r * 0.55 - phase * r * 1.15)
				draw_circle(at, (1.3 + 0.5 * float(selected)) * unit, Color(mote, sin(phase * PI) * (0.75 if selected else 0.5)))
		# The cast flourish: a flash and a ring flying out.
		if flourish > 0.0:
			var k := 1.0 - flourish / FLOURISH_TIME
			draw_circle(c, r, Color(color.lightened(0.5), (1.0 - k) * (1.0 - k) * 0.55))
			draw_arc(c, r * (1.0 + 1.1 * k), 0.0, TAU, 48, Color(color, 1.0 - k), (3.5 - 2.0 * k) * unit, true)
		var font := get_theme_default_font()
		var key_size := int(12.0 * unit)
		var key_at := Vector2(s - 13.0 * unit, s - 3.0 * unit)
		draw_string_outline(font, key_at, key, HORIZONTAL_ALIGNMENT_LEFT, -1, key_size, 4, Color(0, 0, 0, 0.9))
		draw_string(font, key_at, key, HORIZONTAL_ALIGNMENT_LEFT, -1, key_size, TEXT_COLOR)
		var price_size := int(10.0 * unit)
		var width := font.get_string_size(price, HORIZONTAL_ALIGNMENT_LEFT, -1, price_size).x
		var price_at := Vector2((s - width) * 0.5, s + 11.0 * unit)
		draw_string_outline(font, price_at, price, HORIZONTAL_ALIGNMENT_LEFT, -1, price_size, 3, Color(0, 0, 0, 0.9))
		draw_string(font, price_at, price, HORIZONTAL_ALIGNMENT_LEFT, -1, price_size, TEXT_COLOR if affordable else DIM_COLOR)


func _ready() -> void:
	add_theme_constant_override("separation", int(GAP))
	alignment = BoxContainer.ALIGNMENT_CENTER
	gauge = BeliefGauge.new()
	gauge.settlement = settlement
	add_child(gauge)
	add_child(_spacer(14.0))
	for k: int in MiracleDefs.BAR.size():
		if k in GROUP_BREAKS:
			add_child(_spacer(8.0))
		var slot := Slot.new(MiracleDefs.BAR[k], k)
		slot.gui_input.connect(_on_slot_input.bind(k))
		slot.mouse_entered.connect(_hover.bind(k, true))
		slot.mouse_exited.connect(_hover.bind(k, false))
		add_child(slot)
		slots.append(slot)
	_tip = Label.new()
	_tip.add_theme_font_size_override("font_size", 14)
	_tip.add_theme_color_override("font_color", UiTheme.INK)
	_tip.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	_tip.add_theme_stylebox_override("normal", UiTheme.tooltip_box())
	_tip.top_level = true
	_tip.visible = false
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tip)
	get_viewport().size_changed.connect(fit)
	fit()


## Updates badge [param k]: its key, price text, whether it can be paid for
## and whether it is in hand.
func show_slot(k: int, key: String, price: String, affordable: bool, selected: bool) -> void:
	var slot := slots[k]
	if slot.key == key and slot.price == price and slot.affordable == affordable and slot.selected == selected:
		return
	slot.key = key
	slot.price = price
	slot.affordable = affordable
	slot.selected = selected
	slot.queue_redraw()
	if _hovered == k:
		_show_tip(k)


## Throws the cast flourish out of [param kind]'s badge, if it is on the bar.
func flourish(kind: MiracleDefs.Kind) -> void:
	var k := MiracleDefs.BAR.find(kind)
	if k >= 0:
		slots[k].flourish = FLOURISH_TIME
		slots[k].queue_redraw()


## Sizes the badges to the window: full size if they fit, smaller if not.
func fit() -> void:
	if not is_inside_tree():
		return
	var room := get_viewport().get_visible_rect().size.x - 40.0
	var fixed := BeliefGauge.WIDTH + 14.0 + 8.0 * GROUP_BREAKS.size()
	var need := slots.size() * (SLOT + GAP) + fixed
	var unit := clampf((room - fixed) / (need - fixed), 0.55, 1.0)
	for slot in slots:
		slot.unit = unit
		slot.custom_minimum_size = Vector2(SLOT * unit, SLOT * unit + 14.0 * unit)
		slot.queue_redraw()
	gauge.unit = unit
	gauge.custom_minimum_size = Vector2(BeliefGauge.WIDTH * unit, BeliefGauge.HEIGHT * unit)
	gauge.queue_redraw()
	# Bottom centre, BOTTOM_MARGIN up.
	var fits := get_combined_minimum_size()
	var view := get_viewport().get_visible_rect().size
	size = fits
	position = Vector2((view.x - fits.x) * 0.5, view.y - fits.y - BOTTOM_MARGIN)


func _on_slot_input(event: InputEvent, k: int) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		picked.emit(k)
		accept_event()


func _hover(k: int, on: bool) -> void:
	slots[k].hovered = on
	slots[k].queue_redraw()
	if on:
		_hovered = k
		_show_tip(k)
	elif _hovered == k:
		_hovered = -1
		_tip.visible = false


func _show_tip(k: int) -> void:
	var kind: MiracleDefs.Kind = MiracleDefs.BAR[k]
	var parts: Array[String] = ["%d belief" % roundi(MiracleDefs.cost(kind))]
	if MiracleDefs.souls(kind) > 0:
		parts.append("a ring of %d at an altar" % MiracleDefs.souls(kind))
	var harvest := MiracleDefs.harvest(kind)
	if harvest > 0:
		parts.append("%d souls%s" % [harvest, " for each shade" if MiracleDefs.harvest_each(kind) else ""])
	_tip.text = "%s  (%s): %s" % [MiracleDefs.display_name(kind), slots[k].key, ", ".join(parts)]
	_tip.reset_size()
	var slot := slots[k]
	var at := slot.global_position + Vector2(slot.size.x * 0.5 - _tip.size.x * 0.5, -_tip.size.y - 6.0)
	var width := get_viewport().get_visible_rect().size.x
	at.x = clampf(at.x, 8.0, width - _tip.size.x - 8.0)
	_tip.global_position = at
	_tip.visible = true


func _spacer(width: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(width, 1.0)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer
