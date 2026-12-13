class_name Ledger
extends Node
## The god's ledger (roadmap 74; designed by Claude): readings of the game
## taken every LEDGER_STEP seconds for the graphs in the game menu
## (LedgerChart). Each reading has the god's followers, belief, the food in
## its store, its people's average fear and despair (percent), and each
## good village's awe of the god (percent). Past LEDGER_MAX readings it
## keeps every other one and reads half as often, so any game fits. Saved.

## The measures with one line each, in the order the charts show them.
const MEASURES := ["followers", "belief", "food", "fear", "despair"]

static var current: Ledger

## Seconds since the game began, as the chronicle counts them.
var clock := 0.0
## Seconds between readings now (doubles each time the ledger is thinned).
var step := Balance.LEDGER_STEP
## When each reading was taken.
var times: Array[float] = []
## Measure name -> Array[float], one value per reading.
var series := {}
## Good village name -> Array[float], one per reading (NAN while it wasn't
## there, or after it fell to the god).
var awe := {}
var _next := 0.0


func _init() -> void:
	for m: String in MEASURES:
		series[m] = [] as Array[float]


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _physics_process(delta: float) -> void:
	step_clock(delta)


## Moves the clock on by [param dt], reading when one is due. Public so
## tests can drive it.
func step_clock(dt: float) -> void:
	clock += dt
	if clock >= _next:
		read()
		_next = clock + step


## Takes a reading now.
func read() -> void:
	var home := Settlement.player
	if home == null or not is_instance_valid(home):
		return
	times.append(clock)
	(series.followers as Array).append(float(home.living_count()))
	(series.belief as Array).append(home.belief)
	(series.food as Array).append(float(home.stock.get("food", 0)))
	(series.fear as Array).append(home.average_fear() * 100.0)
	(series.despair as Array).append(home.average_despair() * 100.0)
	var seen := {}
	if is_inside_tree():
		for node in get_tree().get_nodes_in_group("rivals"):
			var rival := node as Settlement
			if rival == null or rival.is_converted or rival.village_name == "":
				continue
			seen[rival.village_name] = rival.awe * 100.0
	for village: String in seen:
		if not awe.has(village):
			var blank: Array[float] = []
			for _k: int in times.size() - 1:
				blank.append(NAN)
			awe[village] = blank
	for village: String in awe:
		(awe[village] as Array).append(float(seen.get(village, NAN)))
	if times.size() > Balance.LEDGER_MAX:
		_thin()


## Keeps every other reading (always the newest) and reads half as often.
func _thin() -> void:
	var keep: Array[int] = []
	var k := times.size() - 1
	while k >= 0:
		keep.push_front(k)
		k -= 2
	times = _pick(times, keep)
	for m: String in series:
		series[m] = _pick(series[m], keep)
	for village: String in awe:
		awe[village] = _pick(awe[village], keep)
	step *= 2.0


static func _pick(values: Array, keep: Array[int]) -> Array[float]:
	var out: Array[float] = []
	for k in keep:
		out.append(float(values[k]))
	return out


## The values of [param measure] ("followers", "belief", "food", "fear",
## "despair").
func values(measure: String) -> Array:
	return series.get(measure, [])


## The chronicle's heaviest moments, oldest first, as
## {"t", "when", "text"}; at most LEDGER_MARKS.
func marks(chronicle: Chronicle) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if chronicle == null:
		return out
	for e in chronicle.worst(Balance.LEDGER_MARKS):
		if float(e.get("weight", 0.0)) < Balance.LEDGER_MARK_WEIGHT:
			continue
		out.append({"t": float(e.get("t", 0.0)), "when": str(e.get("when", "")), "text": str(e.get("text", ""))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.t) < float(b.t))
	return out


func capture() -> Dictionary:
	# NAN doesn't survive JSON: absent awe is saved as -1.
	var awe_out := {}
	for village: String in awe:
		awe_out[village] = (awe[village] as Array).map(func(x: float) -> float: return -1.0 if is_nan(x) else x)
	return {"clock": clock, "step": step, "next": _next, "times": times.duplicate(), "series": series.duplicate(true), "awe": awe_out}


func restore(data: Dictionary) -> void:
	clock = float(data.get("clock", 0.0))
	step = float(data.get("step", Balance.LEDGER_STEP))
	_next = float(data.get("next", clock))
	times = _floats(data.get("times", []))
	var saved: Dictionary = data.get("series", {})
	for m: String in MEASURES:
		series[m] = _floats(saved.get(m, []))
	awe.clear()
	var saved_awe: Dictionary = data.get("awe", {})
	for village: String in saved_awe:
		var row := _floats(saved_awe[village])
		for k: int in row.size():
			if row[k] < 0.0:
				row[k] = NAN
		awe[village] = row


static func _floats(values: Array) -> Array[float]:
	var out: Array[float] = []
	for x in values:
		out.append(float(x))
	return out
