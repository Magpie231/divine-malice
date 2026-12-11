class_name Seasons
extends Node
## The year (roadmap 64; Magpie's call, designed by Claude). Four seasons,
## each SEASON_LENGTH seconds of play (a day, as the sun goes): the rains,
## when the fields grow; the harvest, when they bear heavily; the dry, when
## they wilt; and the hungry months, when they give next to nothing and the
## cold comes in. At each turn of the season rats and damp take a share of
## every store's food beyond what its village's granaries keep. In the lean
## seasons the hungry despair; at harvest the good villages give thanks,
## loudly, for crops their god has blessed. The weather leans wetter or
## drier with the season and the land's green follows it.
##
## The clock runs with play, not with the sun: dragging the sky round
## doesn't bring the harvest any sooner.

enum Season { RAINS, HARVEST, DRY, HUNGRY }
const NAMES := ["the rains", "the harvest", "the dry", "the hungry months"]
## How much a field bears in each season, compared with normal.
const YIELD := [1.0, 1.5, 0.7, 0.35]
## How far the island's climate leans wetter (+) or drier (-).
const CLIMATE := [0.15, 0.0, -0.18, -0.05]
## How much a hungry belly feeds despair (0 in the good seasons).
const FAMINE := [0.0, 0.0, 0.5, 1.0]
## The land's green in each season: a tint (rgb) and how much of it (a),
## mixed over the grey of the grass.
const TINTS := [
	Vector4(1.0, 1.0, 1.0, 0.0),
	Vector4(1.45, 1.22, 0.55, 0.3),
	Vector4(1.4, 1.12, 0.66, 0.55),
	Vector4(0.98, 0.88, 0.76, 0.55),
]

static var current: Seasons

## Seconds of play since the year began.
var time := 0.0
var terrain: Terrain
var _season := -1
var _famine_said := -1
var _check := 0.0
var _rng := RandomNumberGenerator.new()


func _enter_tree() -> void:
	current = self
	_rng.randomize()


func _exit_tree() -> void:
	if current == self:
		current = null


func _physics_process(delta: float) -> void:
	step(delta)


func step(dt: float) -> void:
	time += dt
	var now := season()
	if _season < 0:
		_season = now  # The game starts in a season: no turn to announce.
	elif now != _season:
		_season = now
		turn(now)
	_check -= dt
	if _check <= 0.0:
		_check = 1.0
		_paint()
		_watch_for_famine()


## The season now.
func season() -> Season:
	return int(fposmod(time, Balance.SEASON_LENGTH * 4.0) / Balance.SEASON_LENGTH) as Season


## How far through the season it is, 0 to 1.
func progress() -> float:
	return fposmod(time, Balance.SEASON_LENGTH) / Balance.SEASON_LENGTH


## Which year this is, counting from 1.
func year() -> int:
	return floori(time / (Balance.SEASON_LENGTH * 4.0)) + 1


## "the dry, year 2", for the HUD.
func describe() -> String:
	return "%s, year %d" % [NAMES[season()], year()]


## Sets the clock to the start of [param s] (in this year).
func set_season(s: Season) -> void:
	time = (year() - 1) * Balance.SEASON_LENGTH * 4.0 + int(s) * Balance.SEASON_LENGTH
	_season = s
	_dress_trees()


# --- What the season does ------------------------------------------------

## How much [param field] bears now, compared with normal: the season, and
## the good god's blessing on its own people's fields at harvest.
static func yield_for(field: Node) -> float:
	if current == null:
		return 1.0
	var s := current.season()
	var factor: float = YIELD[s]
	if s == Season.HARVEST:
		var village := Settlement.owner_of(field)
		if village and village.good and not village.is_converted:
			factor *= Balance.GOOD_HARVEST_BLESSING
	return factor


## How far the climate leans wetter or drier now.
static func climate_shift() -> float:
	return float(CLIMATE[current.season()]) if current else 0.0


## How much a hungry belly feeds despair now (0 in the good seasons).
static func famine() -> float:
	return float(FAMINE[current.season()]) if current else 0.0


## The land's tint now: the season's, eased in from the last one's over
## the first part of the season. The game's first season has no last one:
## a new island starts green, not in the hungry months' straw.
func tint() -> Vector4:
	var s := season()
	if time < Balance.SEASON_LENGTH:
		return TINTS[s]
	var before: Vector4 = TINTS[(int(s) + 3) % 4]
	var t := smoothstep(0.0, Balance.SEASON_BLEND, progress())
	return before.lerp(TINTS[s], t)


func _paint() -> void:
	if terrain and is_instance_valid(terrain):
		terrain.set_season(tint())


## The season turns to [param s]: food spoils, the good give thanks for the
## harvest, the cold comes in with the hungry months, and the weather turns.
func turn(s: Season) -> void:
	_famine_said = -1
	Events.say(Quips.season_turns(s))
	Sound.play(&"season_turn")
	for node in get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		if village == null or village.is_converted:
			continue
		if s != Season.HARVEST:
			var lost := spoil(village)
			if lost > 0 and not village.good:
				village.say(Quips.food_spoiled(lost, village.granaries().size()))
		if s == Season.HARVEST and village.good:
			for v in village.villagers:
				v.add_hope(Balance.GOOD_HARVEST_HOPE)
			Settlement.tell(village, Quips.good_harvest(village.village_name))
		for field in village.buildings:
			if field is Field and is_instance_valid(field):
				(field as Field).show_season(s)
	var weather := Weather.current
	if weather and weather.natural:
		weather.new_spell()
		if s == Season.HUNGRY and _rng.randf() < Balance.HUNGRY_COLD_CHANCE:
			weather.cold_snap(Balance.COLD_TIME * Balance.HUNGRY_COLD_SHARE)
	_dress_trees()
	_paint()


## Whether the broadleaves stand thin and brown (the dry and hungry months).
static func bare_trees() -> bool:
	return current != null and current.season() in [Season.DRY, Season.HUNGRY]


## Puts every tree in its crown for the season.
func _dress_trees() -> void:
	if not is_inside_tree():
		return
	var bare := bare_trees()
	for node in get_tree().get_nodes_in_group("trees"):
		if node is TreeProp:
			(node as TreeProp).set_dry(bare)


## Rats and damp take a share of [param village]'s food beyond what its
## granaries keep. Returns how much was lost.
static func spoil(village: Settlement) -> int:
	var food := int(village.stock.get("food", 0))
	var kept := village.granaries().size() * Balance.GRANARY_KEEPS
	var lost := floori(maxi(food - kept, 0) * Balance.SPOIL_SHARE)
	if lost > 0:
		village.stock["food"] = food - lost
	return lost


## In a lean season, once a season: tells the god when its village goes
## hungry with an empty store.
func _watch_for_famine() -> void:
	var player := Settlement.player
	if player == null or not is_instance_valid(player) or famine() <= 0.0 or _famine_said == int(season()):
		return
	var adults := 0
	var hungry := 0
	for v in player.villagers:
		if v.is_alive() and not v.undead and not v.is_child:
			adults += 1
			if v.hunger >= 1.0:
				hungry += 1
	if adults >= 3 and hungry * 3 >= adults and int(player.stock.get("food", 0)) < adults * Balance.FOOD_PER_MEAL:
		_famine_said = int(season())
		player.say(Quips.famine(NAMES[season()]))
		Chronicle.note(Quips.chronicle_famine(NAMES[season()], player.village_name), 3.0)


func capture() -> Dictionary:
	return {"time": time}


func restore(data: Dictionary) -> void:
	time = float(data.get("time", 0.0))
	_season = season()
	_dress_trees()
	_paint()
