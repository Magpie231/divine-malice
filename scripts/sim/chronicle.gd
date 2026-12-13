class_name Chronicle
extends Node
## The island remembers (roadmap 65; Magpie's call, designed by Claude).
## The chronicle keeps a record of the god's worst deeds and the names
## that went with them, in the feed's dry voice: the sacrificed, the
## hanged and the walled-up by name, the plague and the falls by the
## hundred, villages taken, great miracles and the people spent on them,
## the monument finished. The game menu shows it as a scroll (K opens it
## directly), the worst of it first.
##
## Villagers who live through a great deal earn titles: the Champion, the
## Prophet, out of the pit alive, the last of their house, spared by the
## plague, thrown three times and still walking. A title shows in their
## name, gets its own line in the feed and in their thoughts, and the
## chronicle notes when they die.

static var current: Chronicle

## Titles, lowest first: a villager keeps the highest they have earned.
const TITLES := {
	"thrown": "the Thrice-Thrown",
	"plague": "the Plague-Spared",
	"last": "the Last of the House",
	"pit": "the Pit-Spared",
	"champion": "the Champion",
	"dread": "the Dread",
	"prophet": "the Prophet",
}
const TITLE_RANK: Array[String] = ["", "thrown", "plague", "last", "pit", "champion", "dread", "prophet"]

## Causes of death the chronicle names one by one, and what each weighs.
const NAMED := {"sacrificed": 3.0, "ritual": 3.0, "hanged": 3.0, "immured": 4.0, "tormented": 3.0, "arena": 2.0, "caught": 2.0}
## Every other cause is counted, and noted as its count passes these.
const TALLY_MARKS: Array[int] = [5, 10, 25, 50, 100, 250, 500, 1000]
## The most entries kept; the oldest light ones go first.
const MAX_ENTRIES := 300

## Every entry: {"when", "text", "weight", "key", "names", "village", "t"}.
var entries: Array[Dictionary] = []
## Cause -> deaths of it so far.
var tallies := {}
## Seconds the chronicle has been watching (for joining and hushing).
var clock := 0.0
var _hushed := {}
## Village -> clock times of its recent deaths (for a black hour).
var _recent := {}
var _black_hour_said := {}
var _title_said := {}
var _watch_timer := 0.0


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	watch.call_deferred()


func _physics_process(delta: float) -> void:
	clock += delta
	_watch_timer -= delta
	if _watch_timer <= 0.0:
		_watch_timer = 1.0
		watch()


## Listens to every village on the island (new ones appear as boats land).
func watch() -> void:
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		if village == null:
			continue
		if not village.villager_died.is_connected(_on_died):
			village.villager_died.connect(_on_died)
		if not village.converted.is_connected(_on_converted):
			village.converted.connect(_on_converted.bind(village))


# --- Writing it down -------------------------------------------------------

## Writes [param text] in the chronicle, weighing [param weight] (1 is a
## passing mention, 5 or more one of the worst things done). Does nothing
## when there is no chronicle (tests, tools).
static func note(text: String, weight := 1.0) -> void:
	if current:
		current.add(text, weight)


## For the next second, deaths of [param cause] are only counted: whoever
## killed them has already written them down.
static func hush(cause: String) -> void:
	if current:
		current._hushed[cause] = current.clock + 1.0


func add(text: String, weight := 1.0, key := "", names: Array = [], village := "") -> Dictionary:
	var entry := {"when": when(), "text": text, "weight": weight, "key": key, "names": names, "village": village, "t": clock}
	entries.append(entry)
	if entries.size() > MAX_ENTRIES:
		# Forget the lightest of the oldest half.
		var lightest := 0
		for k: int in entries.size() / 2:
			if float(entries[k].weight) < float(entries[lightest].weight):
				lightest = k
		entries.remove_at(lightest)
	return entry


## "Day 3, the dry, year 1": when something happened.
static func when() -> String:
	var parts: Array[String] = []
	if DayNight.current:
		parts.append("Day %d" % DayNight.current.day())
	if Seasons.current:
		parts.append(Seasons.current.describe())
	return ", ".join(parts) if not parts.is_empty() else "Before the first day"


## The [param count] heaviest entries, the newest first among equals.
func worst(count := 5) -> Array[Dictionary]:
	var order: Array[Dictionary] = entries.duplicate()
	order.reverse()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.weight) > float(b.weight))
	return order.slice(0, count)


## Every entry, the newest first.
func newest_first() -> Array[Dictionary]:
	var order: Array[Dictionary] = entries.duplicate()
	order.reverse()
	return order


# --- Deaths ----------------------------------------------------------------

func _on_died(v: Villager, cause: String) -> void:
	if v == null or not is_instance_valid(v):
		return
	var village := v.settlement.village_name if v.settlement else ""
	var who := full_name(v)
	if v.title_key != "":
		add(Quips.titled_died(who, cause, village), 3.0 + TITLE_RANK.find(v.title_key) * 0.5, "titled", [who], village)
		Settlement.tell(v.settlement, Quips.titled_died(who, cause, village))
	var hushed := clock < float(_hushed.get(cause, -1.0))
	if NAMED.has(cause) and not hushed and v.title_key == "":
		_named_death(who, cause, village)
	else:
		_count(cause)
	_last_of_house(v)
	_black_hour(v.settlement)


## A death the chronicle names: several of the same kind together are one
## entry ("Ama, Kofi and four others were ...").
func _named_death(who: String, cause: String, village: String) -> void:
	var key := "death_" + cause
	for k: int in range(entries.size() - 1, maxi(entries.size() - 6, -1), -1):
		var e := entries[k]
		if e.key == key and e.village == village and clock - float(e.t) < 15.0:
			(e.names as Array).append(who)
			e.text = Quips.chronicle_deaths(cause, e.names, village)
			e.weight = minf(float(NAMED[cause]) + 0.25 * ((e.names as Array).size() - 1), 7.0)
			e.t = clock
			return
	add(Quips.chronicle_deaths(cause, [who], village), NAMED[cause], key, [who], village)


func _count(cause: String) -> void:
	var count := int(tallies.get(cause, 0)) + 1
	tallies[cause] = count
	var mark := TALLY_MARKS.find(count)
	if mark >= 0:
		add(Quips.chronicle_tally(cause, count), 1.0 + mark * 0.75, "tally_" + cause)


## The house's last living resident gets a title once it has buried two.
func _last_of_house(v: Villager) -> void:
	var house := v.home
	if house == null or not is_instance_valid(house):
		return
	var losses := int(house.get_meta("chronicle_losses", 0)) + 1
	house.set_meta("chronicle_losses", losses)
	if losses < Balance.TITLE_LAST_LOSSES:
		return
	var left: Array[Villager] = []
	for other in house.residents:
		if other != v and is_instance_valid(other) and other.is_alive():
			left.append(other)
	if left.size() == 1:
		grant(left[0], "last")


## Many deaths in one village in a short time make a black hour.
func _black_hour(village: Settlement) -> void:
	if village == null:
		return
	var times: Array = _recent.get(village, [])
	times.append(clock)
	while not times.is_empty() and clock - float(times[0]) > Balance.BLACK_HOUR_TIME:
		times.pop_front()
	_recent[village] = times
	if times.size() >= Balance.BLACK_HOUR_DEATHS and clock - float(_black_hour_said.get(village, -1e9)) > Balance.BLACK_HOUR_TIME * 2.0:
		_black_hour_said[village] = clock
		add(Quips.black_hour(village.village_name, times.size(), village == Settlement.player), 5.0, "black_hour", [], village.village_name)


func _on_converted(by: Settlement, village: Settlement) -> void:
	if village == null or not is_instance_valid(village):
		return
	var to_you := by == Settlement.player or (by and not by.good)
	var called := village.village_name if village.village_name != "" else "Your village"
	add(Quips.chronicle_converted(called, to_you), 5.0 if to_you else 4.0, "converted", [], village.village_name)


# --- Titles ----------------------------------------------------------------

## The title [param v] has earned, such as "the Champion", or "".
static func title_of(v: Villager) -> String:
	return TITLES.get(v.title_key, "") if v else ""


## "Ama the Thrice-Thrown", or just "Ama".
static func full_name(v: Villager) -> String:
	var title := title_of(v)
	return v.villager_name if title == "" else "%s %s" % [v.villager_name, title]


## Gives [param v] the title [param key] if it ranks above the one they
## have. Returns whether it did. The feed hears of it (one line every
## little while for each kind of title) and the chronicle notes it.
static func grant(v: Villager, key: String) -> bool:
	if v == null or not is_instance_valid(v) or not v.is_alive() or (v.undead and key != "dread") or not TITLES.has(key):
		return false
	if TITLE_RANK.find(key) <= TITLE_RANK.find(v.title_key):
		return false
	var before := v.villager_name
	v.title_key = key
	if current:
		current._titled(v, before, key)
	return true


func _titled(v: Villager, plain_name: String, key: String) -> void:
	var village := v.settlement.village_name if v.settlement else ""
	var full := full_name(v)
	var entry_key := "title_" + key
	# Several of the same title together (a plague's survivors) are one entry.
	for k: int in range(entries.size() - 1, maxi(entries.size() - 6, -1), -1):
		var e := entries[k]
		if e.key == entry_key and e.village == village and clock - float(e.t) < 30.0:
			(e.names as Array).append(plain_name)
			e.text = Quips.chronicle_titles(key, e.names, village)
			e.t = clock
			return
	add(Quips.chronicle_titles(key, [plain_name], village), 2.0, entry_key, [plain_name], village)
	if clock - float(_title_said.get(key, -1e9)) >= Balance.TITLE_REPORT_GAP:
		_title_said[key] = clock
		Settlement.tell(v.settlement, Quips.title_earned(key, plain_name, full))
		if v.is_inside_tree():
			Sound.play(&"title", v.global_position)


# --- Saving ----------------------------------------------------------------

func capture() -> Dictionary:
	return {"entries": entries.duplicate(true), "tallies": tallies.duplicate(), "clock": clock}


func restore(data: Dictionary) -> void:
	entries.clear()
	for e: Dictionary in data.get("entries", []):
		entries.append(e.duplicate(true))
	tallies = (data.get("tallies", {}) as Dictionary).duplicate()
	clock = float(data.get("clock", 0.0))
