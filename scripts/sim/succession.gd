class_name Succession
extends Node
## A longer game: the good gods come to the island one after another.
## Olumbeni is there from the start. Once every good village on the island
## is the player's, word crosses the sea, and after a lull the next good god
## lands its faithful far from anyone's influence, stronger than the last.
## When the good gods come together (roadmap 75, [method IslandRules.together]),
## word also crosses once the last landing is SUCCESSION_OVERLAP old, while
## its village still stands.
## The island is only won when the last of IslandRules.good_gods has fallen
## (see [GameState]). The village itself is laid out by [member founder].

## How many good gods have landed so far (Olumbeni counts).
var arrivals := 0
## Seconds until the next lands, or -1 while a good village still stands
## (or none is coming).
var lull := -1.0
## Failed landings in a row (no room on the island).
var tries := 0
## Seconds since the last good god landed.
var since := 0.0
## Lays out good village number k (0 is Olumbeni) and its god; returns the
## new [Settlement], or null if the island has no room for it.
var founder: Callable

static var current: Succession


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _physics_process(delta: float) -> void:
	step(delta)


## How many good gods are still to come.
func remaining() -> int:
	return maxi(IslandRules.good_gods - arrivals, 0)


## Whether the next good god is on its way.
func waiting() -> bool:
	return lull >= 0.0 and remaining() > 0


func step(dt: float) -> void:
	if remaining() <= 0:
		lull = -1.0
		return
	var game := GameState.current
	if game and game.outcome != GameState.Outcome.PLAYING:
		return
	since += dt
	if lull < 0.0:
		var standing := _standing_rival()
		if standing:
			# Together, the next comes anyway once the last has stood long enough.
			if not IslandRules.together() or since < Balance.SUCCESSION_OVERLAP - Balance.SUCCESSION_LULL:
				return
			lull = Balance.SUCCESSION_LULL
			tries = 0
			Events.say(Quips.good_god_called(standing.village_name))
			return
		lull = Balance.SUCCESSION_LULL
		tries = 0
		var fallen := _last_rival()
		Events.say(Quips.good_god_coming(fallen.village_name if fallen else ""))
		return
	lull -= dt
	if lull > 0.0:
		return
	land()


## Lands the next good god now. Returns its village, or null if there was
## no room (it tries again later, then gives up).
func land() -> Settlement:
	var village: Settlement = founder.call(arrivals) if founder.is_valid() else null
	if village == null:
		tries += 1
		if tries >= Balance.SUCCESSION_TRIES:
			arrivals = IslandRules.good_gods  # Nobody else wants this island.
			lull = -1.0
			Events.say(Quips.good_gods_gave_up())
		else:
			lull = Balance.SUCCESSION_RETRY
		return null
	arrivals += 1
	lull = -1.0
	tries = 0
	since = 0.0
	Events.say(Quips.good_god_landed(village.village_name, remaining() == 0))
	Sound.play(&"good_horn")
	return village


func capture() -> Dictionary:
	return {"arrivals": arrivals, "lull": lull, "tries": tries, "since": since}


func restore(data: Dictionary) -> void:
	arrivals = int(data.get("arrivals", arrivals))
	lull = float(data.get("lull", -1.0))
	tries = int(data.get("tries", 0))
	since = float(data.get("since", 0.0))


## The good village that has stood longest, or null if none stands.
func _standing_rival() -> Settlement:
	for node in get_tree().get_nodes_in_group("rivals"):
		var rival := node as Settlement
		if rival and not rival.is_converted and not rival.is_queued_for_deletion():
			return rival
	return null


## The good village that landed last.
func _last_rival() -> Settlement:
	var rivals := get_tree().get_nodes_in_group("rivals")
	return rivals[-1] as Settlement if not rivals.is_empty() else null
