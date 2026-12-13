class_name LedgerChart
extends Control
## The god's ledger drawn (roadmap 74): six small charts in a grid, one per
## measure on its own scale (never two scales on one chart), in the
## chronicle's ink on its barkcloth. The good villages' awe has a line for
## each village, named at its end and in a key. The chronicle's heaviest
## moments are numbered marks down every chart. Hovering shows a hairline
## through all six and the values at that moment, or what a mark was.

const INK := Color("#291F24")
const GRID := Color(0.16, 0.12, 0.14, 0.13)
const MUTED := Color("#6E5C4C")
const MARK := Color(0.77, 0.12, 0.22, 0.55)
## Awe lines, one per good village, in this order and never cycled (at most
## three good gods). Checked for colour-blind separation on the barkcloth
## (CVD ΔE 10.3, normal-vision 16.9); below 3:1 contrast, so each line is
## also named at its end.
const AWE_COLOURS := [Color("#1D5FB0"), Color("#C2501A"), Color("#00806A")]

const PANELS := [
	{"key": "followers", "title": "Followers", "unit": ""},
	{"key": "belief", "title": "Belief", "unit": ""},
	{"key": "food", "title": "Food in store", "unit": ""},
	{"key": "fear", "title": "Fear", "unit": "%"},
	{"key": "despair", "title": "Despair", "unit": "%"},
	{"key": "awe", "title": "Awe of you, in the good villages", "unit": "%"},
]
const COLUMNS := 3
const GAP := Vector2(18, 16)
const PAD_TOP := 34.0
const PAD_BOTTOM := 18.0
const PAD_LEFT := 30.0
const PAD_RIGHT := 8.0

var ledger: Ledger
var marks: Array[Dictionary] = []
var _hover := Vector2(-1, -1)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(780, 400)


func setup(the_ledger: Ledger, chronicle: Chronicle) -> void:
	ledger = the_ledger
	marks = the_ledger.marks(chronicle) if the_ledger else ([] as Array[Dictionary])
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover = (event as InputEventMouseMotion).position
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover = Vector2(-1, -1)
		queue_redraw()


## The rectangle of panel [param k], and of its plot inside it.
func panel_rect(k: int) -> Rect2:
	var rows := ceili(float(PANELS.size()) / COLUMNS)
	var w := (size.x - GAP.x * (COLUMNS - 1)) / COLUMNS
	var h := (size.y - GAP.y * (rows - 1)) / rows
	return Rect2(Vector2((k % COLUMNS) * (w + GAP.x), (k / COLUMNS) * (h + GAP.y)), Vector2(w, h))


func plot_rect(k: int) -> Rect2:
	var r := panel_rect(k)
	return Rect2(r.position + Vector2(PAD_LEFT, PAD_TOP), r.size - Vector2(PAD_LEFT + PAD_RIGHT, PAD_TOP + PAD_BOTTOM))


## The time the ledger covers: [start, end] seconds.
func span() -> Vector2:
	if ledger == null or ledger.times.is_empty():
		return Vector2(0.0, 1.0)
	return Vector2(0.0, maxf(ledger.times[-1], 1.0))


## The top of a chart's scale: 100 for a percentage, else a round number
## just above the highest value.
static func nice_max(values: Array, percent: bool) -> float:
	if percent:
		return 100.0
	var top := 0.0
	for x in values:
		if not is_nan(float(x)):
			top = maxf(top, float(x))
	if top <= 0.0:
		return 10.0
	var magnitude := pow(10.0, floorf(log(top) / log(10.0)))
	for f: float in [1.0, 2.0, 2.5, 5.0, 10.0]:
		if top <= f * magnitude:
			return f * magnitude
	return 10.0 * magnitude


func _draw() -> void:
	var font := get_theme_default_font()
	if ledger == null or ledger.times.size() < 2:
		draw_string(font, Vector2(0, 40), Quips.ledger_empty(), HORIZONTAL_ALIGNMENT_LEFT, size.x, 16, INK)
		return
	var hover_t := _hover_time()
	var tip := -1
	for k: int in PANELS.size():
		_draw_panel(k, font, hover_t)
		if hover_t >= 0.0 and panel_rect(k).has_point(_hover):
			tip = k
	if tip >= 0:
		_draw_tooltip(tip, _lines(tip), font, hover_t)  # Over everything.


func _draw_panel(k: int, font: Font, hover_t: float) -> void:
	var p: Dictionary = PANELS[k]
	var plot := plot_rect(k)
	var panel := panel_rect(k)
	var percent: bool = p.unit == "%"
	var lines := _lines(k)
	var all: Array = []
	for line in lines:
		all.append_array(line[0])
	var top := nice_max(all, percent)
	# Title and the latest reading.
	var title: String = p.title
	if p.key != "awe" and not (lines[0][0] as Array).is_empty():
		title += "   %s%s" % [_fmt((lines[0][0] as Array)[-1]), p.unit]
	draw_string(font, panel.position + Vector2(0, 14), title, HORIZONTAL_ALIGNMENT_LEFT, panel.size.x, 14, INK)
	if p.key == "awe" and lines.size() >= 2:
		var x := panel.position.x
		for line in lines:
			draw_rect(Rect2(x, panel.position.y + 21, 10, 3), line[1])
			draw_string(font, Vector2(x + 13, panel.position.y + 27), str(line[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
			x += 22 + font.get_string_size(str(line[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	elif p.key == "awe" and lines.is_empty():
		draw_string(font, plot.position + Vector2(4, plot.size.y * 0.5), "No good village left to be awed.", HORIZONTAL_ALIGNMENT_LEFT, plot.size.x, 12, MUTED)
	# Recessive grid and the scale.
	for g: int in 3:
		var y := plot.position.y + plot.size.y * (1.0 - g / 2.0)
		draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), GRID, 1.0)
		var label := _fmt(top * g / 2.0)
		draw_string(font, Vector2(panel.position.x, y + 4), label, HORIZONTAL_ALIGNMENT_RIGHT, PAD_LEFT - 4, 10, MUTED)
	_draw_days(plot, font)
	# The chronicle's marks.
	for m: int in marks.size():
		var x := _x(plot, float(marks[m].t))
		draw_line(Vector2(x, plot.position.y), Vector2(x, plot.end.y), MARK, 1.0)
		draw_string(font, Vector2(x + 2, plot.position.y + 9), str(m + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, MARK.darkened(0.3))
	# The lines, broken where a village wasn't there.
	for line in lines:
		var run := PackedVector2Array()
		var values: Array = line[0]
		for i: int in mini(values.size(), ledger.times.size()):
			var v := float(values[i])
			if is_nan(v):
				if run.size() >= 2:
					draw_polyline(run, line[1], 2.0, true)
				run.clear()
				continue
			run.append(Vector2(_x(plot, ledger.times[i]), plot.end.y - plot.size.y * clampf(v / top, 0.0, 1.0)))
		if run.size() >= 2:
			draw_polyline(run, line[1], 2.0, true)
		elif run.size() == 1:
			draw_circle(run[0], 2.0, line[1])
		if p.key == "awe" and run.size() >= 1:
			# Named at its end (the colours alone are too faint on barkcloth).
			var end := run[-1]
			draw_string(font, end + Vector2(-60, -5), str(line[2]), HORIZONTAL_ALIGNMENT_RIGHT, 56, 10, INK)
	# The hairline and what it reads.
	if hover_t >= 0.0:
		var x := _x(plot, hover_t)
		draw_line(Vector2(x, plot.position.y), Vector2(x, plot.end.y), Color(INK, 0.45), 1.0)


## Panel [param k]'s lines: [values, colour, name] each.
func _lines(k: int) -> Array:
	var p: Dictionary = PANELS[k]
	var lines: Array = []
	if p.key == "awe":
		var n := 0
		for village: String in ledger.awe:
			lines.append([ledger.awe[village], AWE_COLOURS[mini(n, AWE_COLOURS.size() - 1)], village])
			n += 1
	else:
		lines.append([ledger.values(p.key), INK, ""])
	return lines


func _draw_days(plot: Rect2, font: Font) -> void:
	var s := span()
	var start := Balance.DAY_START_HOUR / 24.0
	var days := int(ceilf(s.y / Balance.DAY_LENGTH + start))
	var every := maxi(1, ceili(days / 6.0))
	for d: int in range(1, days + 1):
		var t := (d - start) * Balance.DAY_LENGTH
		if t <= s.x or t > s.y:
			continue
		var x := _x(plot, t)
		draw_line(Vector2(x, plot.end.y), Vector2(x, plot.end.y + 3), MUTED, 1.0)
		if d % every == 0:
			draw_string(font, Vector2(x - 20, plot.end.y + 14), "day %d" % (d + 1), HORIZONTAL_ALIGNMENT_CENTER, 40, 9, MUTED)


func _draw_tooltip(k: int, lines: Array, font: Font, t: float) -> void:
	var p: Dictionary = PANELS[k]
	var i := _index_at(t)
	var rows: Array[String] = [_when(ledger.times[i])]
	for line in lines:
		var v := float((line[0] as Array)[i]) if i < (line[0] as Array).size() else NAN
		var name: String = line[2] if line[2] != "" else p.title
		rows.append("%s: %s" % [name, "—" if is_nan(v) else _fmt(v) + p.unit])
	var near := _mark_near(plot_rect(k), _hover.x)
	if near >= 0:
		rows.append("%d. %s" % [near + 1, marks[near].text])
	var width := 0.0
	for r in rows:
		width = maxf(width, font.get_string_size(r, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x)
	width = minf(width, 320.0)
	var box := Rect2(_hover + Vector2(12, 12), Vector2(width + 14, rows.size() * 16 + 8))
	if box.end.x > size.x:
		box.position.x = _hover.x - box.size.x - 12
	if box.end.y > size.y:
		box.position.y = _hover.y - box.size.y - 12
	draw_rect(box, Color("#F2E8D2"))
	draw_rect(box, Color(INK, 0.6), false, 1.0)
	for r: int in rows.size():
		draw_string(font, box.position + Vector2(7, 16 + r * 16), rows[r], HORIZONTAL_ALIGNMENT_LEFT, width, 12, INK)


func _hover_time() -> float:
	if _hover.x < 0.0:
		return -1.0
	for k: int in PANELS.size():
		var plot := plot_rect(k)
		if panel_rect(k).has_point(_hover) and _hover.x >= plot.position.x and _hover.x <= plot.end.x:
			var s := span()
			var t := s.x + (_hover.x - plot.position.x) / plot.size.x * (s.y - s.x)
			return ledger.times[_index_at(t)]
	return -1.0


## The reading nearest [param t].
func _index_at(t: float) -> int:
	var best := 0
	for i: int in ledger.times.size():
		if absf(ledger.times[i] - t) < absf(ledger.times[best] - t):
			best = i
	return best


func _mark_near(plot: Rect2, x: float) -> int:
	for m: int in marks.size():
		if absf(_x(plot, float(marks[m].t)) - x) <= 5.0:
			return m
	return -1


func _x(plot: Rect2, t: float) -> float:
	var s := span()
	return plot.position.x + plot.size.x * clampf((t - s.x) / maxf(s.y - s.x, 1.0), 0.0, 1.0)


static func _fmt(v: float) -> String:
	if absf(v) >= 1000.0:
		return "%.1fk" % (v / 1000.0)
	return str(roundi(v))


## "Day 3, 14:00" for a reading [param t] seconds into the game.
static func _when(t: float) -> String:
	var hours := Balance.DAY_START_HOUR + t / Balance.DAY_LENGTH * 24.0
	return "Day %d, %02d:00" % [int(hours / 24.0) + 1, int(fmod(hours, 24.0))]
