class_name BeliefGauge
extends Control
## The god's purse, at the left of the miracle bar: a vessel of the god's
## red that fills with belief (full at FULL, brimming and glowing past it),
## its belief written on it and what it has gained in the last minute
## beneath; and beside it a smaller orb of souls, with the banked souls
## wheeling round it as motes (one for each, up to MOTES).

const WIDTH := 128.0
const HEIGHT := 66.0
## Belief at which the vessel is full: about the price of the dearest
## miracle.
const FULL := 100.0
const MOTES := 24
const TEXT_COLOR := Color(0.96, 0.92, 0.86)
const SOUL_COLOR := Color(0.86, 0.80, 1.0)
## Seconds of history kept for the rate shown under the vessel.
const WINDOW := 60

var settlement: Settlement
var unit := 1.0
## Belief gained over the last WINDOW seconds.
var rate := 0.0

var _shown := 0.0
var _history: Array[float] = []  # Belief earned so far, one sample a second
var _sample_timer := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDTH, HEIGHT)


func _process(delta: float) -> void:
	if settlement == null or not is_instance_valid(settlement):
		return
	_shown = lerpf(_shown, settlement.belief, minf(delta * 6.0, 1.0))
	_sample_timer -= delta
	if _sample_timer <= 0.0:
		_sample_timer = 1.0
		_history.append(settlement.belief_earned)
		if _history.size() > WINDOW + 1:
			_history.pop_front()
		# What came in over the last minute (or since the gauge started, if
		# that is less): never a few seconds stretched out to a minute.
		rate = _history[-1] - _history[0]
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var belief := settlement.belief if settlement and is_instance_valid(settlement) else 0.0
	var souls := settlement.souls if settlement and is_instance_valid(settlement) else 0
	var now := Time.get_ticks_msec() / 1000.0
	# The vessel of belief.
	var r := 27.0 * unit
	var c := Vector2(r + 3.0 * unit, r + 3.0 * unit)
	var red := Effects.SACRIFICE_COLOR
	draw_circle(c, r, Color(0.07, 0.05, 0.06, 0.9))
	var fill := clampf(_shown / FULL, 0.0, 1.0)
	if fill > 0.0:
		# The liquid: the disc below a gently wavering surface, a line at a time.
		var inner := r - 2.0 * unit
		var level := c.y + inner - fill * 2.0 * inner + sin(now * 2.4) * 1.2 * unit
		var y := maxf(level, c.y - inner)
		while y < c.y + inner:
			var half := sqrt(maxf(inner * inner - (y - c.y) * (y - c.y), 0.0))
			var shade := 1.0 - clampf((y - level) / (2.0 * inner), 0.0, 1.0) * 0.35
			draw_line(Vector2(c.x - half, y), Vector2(c.x + half, y), Color(red.darkened(0.2) * shade, 0.92), 1.0)
			y += 1.0
	var brim := clampf((_shown - FULL) / FULL, 0.0, 1.0)
	var glow := 0.6 + 0.4 * brim * (0.5 + 0.5 * sin(now * 3.0))
	draw_arc(c, r, 0.0, TAU, 48, Color(red, glow), 2.0 * unit, true)
	_text(font, c + Vector2(0, 5.0 * unit), str(floori(belief)), int(17.0 * unit), TEXT_COLOR)
	var gained := "+%d a min" % roundi(rate) if rate >= 0.5 else "belief"
	_text(font, c + Vector2(0, r + 12.0 * unit), gained, int(10.0 * unit), Color(TEXT_COLOR, 0.8))
	# The orb of souls, with the banked souls wheeling round it.
	var sr := 17.0 * unit
	var sc := Vector2(c.x + r + sr + 18.0 * unit, c.y + 4.0 * unit)
	draw_circle(sc, sr, Color(0.06, 0.05, 0.09, 0.9))
	draw_circle(sc, sr * (0.35 + 0.15 * sin(now * 1.7)), Color(SOUL_COLOR, 0.12 + minf(souls / 60.0, 1.0) * 0.25))
	draw_arc(sc, sr, 0.0, TAU, 40, Color(SOUL_COLOR, 0.7), 1.6 * unit, true)
	var motes := mini(souls, MOTES)
	for k: int in motes:
		var a := now * (0.6 + 0.15 * (k % 3)) + TAU * k / maxf(motes, 1.0)
		var wobble := sin(now * 2.0 + k) * 2.0 * unit
		var p := sc + Vector2(cos(a), sin(a) * 0.8) * (sr + 5.0 * unit + wobble)
		draw_circle(p, 1.8 * unit, Color(SOUL_COLOR, 0.85))
	_text(font, sc + Vector2(0, 5.0 * unit), str(souls), int(14.0 * unit), TEXT_COLOR)
	_text(font, sc + Vector2(0, sr + 19.0 * unit), "souls", int(10.0 * unit), Color(TEXT_COLOR, 0.8))


func _text(font: Font, centre: Vector2, text: String, font_size: int, color: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at := Vector2(centre.x - width * 0.5, centre.y)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(0, 0, 0, 0.9))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
