extends Node3D
## Root of a running game: places the sun, founds the player's village on
## the starting plain and a good god's village across the island,
## populates the island with trees and boulders, and points the camera at
## the player's village.

@export var tree_attempts := 2500
@export var boulder_count := 90
## Kept clear of trees and rocks for the player's first village.
@export var village_clearing_radius := 30.0
@export var hide_os_cursor := true

@onready var terrain: Terrain = $Terrain
@onready var props: Node3D = $Props
@onready var god_camera: GodCamera = $GodCamera
@onready var sun: DirectionalLight3D = $Sun
@onready var settlement: Settlement = $Settlement

## The opening workforce: two of each trade, plus a few idle hands.
const STARTING_JOBS := [
	Jobs.Job.WOODCUTTER, Jobs.Job.WOODCUTTER, Jobs.Job.QUARRIER, Jobs.Job.QUARRIER,
	Jobs.Job.FARMER, Jobs.Job.FARMER, Jobs.Job.FISHER, Jobs.Job.NONE, Jobs.Job.NONE, Jobs.Job.NONE,
]
## The good village's people: farmers, a fisher, a woodcutter, and two
## at prayer.
const RIVAL_JOBS := [
	Jobs.Job.FARMER, Jobs.Job.FARMER, Jobs.Job.FISHER, Jobs.Job.WOODCUTTER, Jobs.Job.QUARRIER,
	Jobs.Job.WORSHIPPER, Jobs.Job.WORSHIPPER, Jobs.Job.NONE, Jobs.Job.NONE,
]
const RIVAL_NAME := "Olumbeni"

## The good god's village, and the good god looking after it.
var rival: Settlement
var good_god: GoodGod
var _clearings: Array[Vector3] = []


func _ready() -> void:
	sun.rotation_degrees = Vector3(-48.0, -35.0, 0.0)
	if not SaveGame.pending.is_empty():
		var data := SaveGame.pending
		SaveGame.pending = {}
		SaveGame.restore(self, data)
		_start_systems(data.camera.home)
		SaveGame.restore_late(data)
		Events.say("The game is as you left it. So are they.")
		return
	var start := find_start_point()
	_found_village(start)
	_clearings.append(start)
	# A rival is the whole point of the game: if the island has no room far
	# enough away, settle for nearer.
	var rival_start := Vector3.INF
	for share: float in [1.0, 0.75, 0.5]:
		if rival_start == Vector3.INF:
			rival_start = find_rival_point(start, Balance.RIVAL_MIN_DISTANCE * share)
	if rival_start != Vector3.INF:
		_found_rival(rival_start)
		_clearings.append(rival_start)
	_populate()
	god_camera.snap(start, 35.0, 50.0, 75.0)
	_start_systems(start)
	(get_node("Herds") as Herds).populate(_clearings)


## The woodland, the game's rules and the menu, for a new game or a loaded one.
func _start_systems(home: Vector3) -> void:
	var woodland := Woodland.new()
	woodland.name = "Woodland"
	woodland.terrain = terrain
	woodland.props = props
	add_child(woodland)
	var herds := Herds.new()
	herds.name = "Herds"
	herds.terrain = terrain
	herds.props = props
	add_child(herds)
	var corruption := Corruption.new()
	corruption.name = "Corruption"
	corruption.terrain = terrain
	add_child(corruption)
	var mood := VillageMood.new()
	mood.name = "VillageMood"
	mood.terrain = terrain
	add_child(mood)
	var souls := Souls.new()
	souls.name = "Souls"
	add_child(souls)
	var sky := DayNight.new()
	sky.name = "DayNight"
	sky.sun = sun
	sky.world_environment = $WorldEnvironment
	add_child(sky)
	var shaper := LandShaper.new()
	shaper.name = "LandShaper"
	shaper.terrain = terrain
	add_child(shaper)
	var game := GameState.new()
	game.name = "GameState"
	game.settlement = settlement
	add_child(game)
	var director := MusicDirector.new()
	director.name = "MusicDirector"
	add_child(director)
	var menu := GameMenu.new()
	menu.name = "GameMenu"
	add_child(menu)
	var ceremonies := CeremonyMenu.new()
	ceremonies.name = "CeremonyMenu"
	ceremonies.settlement = settlement
	add_child(ceremonies)
	var curses := CurseMenu.new()
	curses.name = "CurseMenu"
	curses.settlement = settlement
	curses.caster = $MiracleCaster as MiracleCaster
	add_child(curses)
	god_camera.home_focus = home
	if hide_os_cursor and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


## The flattest low plain near the middle of the island.
func find_start_point() -> Vector3:
	var best := Vector3.ZERO
	var best_score := INF
	var step := terrain.cell_size * 4.0
	var r := terrain.half_extent * 0.6
	var x := -r
	while x <= r:
		var z := -r
		while z <= r:
			var h := terrain.height_at(x, z)
			if h > 2.5 and h < 12.0:
				var roughness := 0.0
				for o: Vector2 in [Vector2(12, 0), Vector2(-12, 0), Vector2(0, 12), Vector2(0, -12)]:
					roughness += absf(terrain.height_at(x + o.x, z + o.y) - h)
				var score := roughness + Vector2(x, z).length() * 0.02
				if score < best_score:
					best_score = score
					best = Vector3(x, h, z)
			z += step
		x += step
	return best
## The flattest low plain at least [param min_distance]

## The flattest low plain at least [constant Balance.RIVAL_MIN_DISTANCE]
## from [param start], preferring the nearer ones; INF if there is none.
func find_rival_point(start: Vector3, min_distance := Balance.RIVAL_MIN_DISTANCE) -> Vector3:
	var best := Vector3.INF
	var best_score := INF
	var step := terrain.cell_size * 4.0
	var r := terrain.half_extent * 0.75
	var x := -r
	while x <= r:
		var z := -r
		while z <= r:
			var d := Vector2(x - start.x, z - start.z).length()
			var h := terrain.height_at(x, z)
			if d >= min_distance and h > 2.5 and h < 12.0:
				var roughness := 0.0
				for o: Vector2 in [Vector2(12, 0), Vector2(-12, 0), Vector2(0, 12), Vector2(0, -12), Vector2(20, 20), Vector2(-20, -20)]:
					var oh := terrain.height_at(x + o.x, z + o.y)
					roughness += absf(oh - h) + (20.0 if oh < 1.0 else 0.0)
				var score := roughness + (d - min_distance) * 0.05
				if score < best_score:
					best_score = score
					best = Vector3(x, h, z)
			z += step
		x += step
	return best


func _found_village(start: Vector3) -> void:
	_lay_out(settlement, start, STARTING_JOBS, 3, 505)
	settlement.add_resource("wood", Balance.STARTING_WOOD)
	settlement.add_resource("stone", Balance.STARTING_STONE)
	settlement.add_resource("food", Balance.STARTING_FOOD)
	settlement.add_belief(Balance.STARTING_BELIEF)


## The good god's village: a store, a field, three houses, a shrine and
## nine devoted people in bleached cloth.
func _found_rival(start: Vector3) -> void:
	rival = Settlement.new()
	rival.name = "Rival"
	rival.good = true
	rival.village_name = RIVAL_NAME
	rival.terrain = terrain
	add_child(rival)
	_lay_out(rival, start, RIVAL_JOBS, 3, 606)
	# The shrine faces the store across a forecourt.
	for k: int in 8:
		var a := k * TAU / 8.0 + PI * 0.25
		var p := start + Vector3(cos(a), 0.0, sin(a)) * 20.0
		p.y = terrain.height_at(p.x, p.z)
		if rival.can_place(BuildingDefs.Kind.TEMPLE, p) == "":
			rival.build_temple(p)
			break
	rival.add_resource("food", Balance.RIVAL_STARTING_FOOD)
	rival.add_resource("wood", Balance.STARTING_WOOD)
	rival.add_belief(Balance.RIVAL_STARTING_BELIEF)
	# The worshippers go to the shrine now that it stands.
	var shrine := rival.temple()
	for villager in rival.villagers:
		if villager.job == Jobs.Job.WORSHIPPER and shrine:
			villager.set_job(Jobs.Job.WORSHIPPER, shrine.global_position, shrine)
	good_god = GoodGod.new()
	good_god.name = "GoodGod"
	good_god.settlement = rival
	add_child(good_god)


## A store at [param start], a field beside it, [param house_count]
## houses and a villager for each of [param jobs].
func _lay_out(village: Settlement, start: Vector3, jobs: Array, house_count: int, seed_offset: int) -> void:
	village.terrain = terrain
	terrain.flatten(start, 6.0, start.y)
	village.build_storehouse(start)
	# The field goes on whichever nearby side of the storehouse is flattest.
	var best := start + Vector3(18.0, 0.0, 0.0)
	var best_rough := INF
	for k: int in 8:
		var a := k * TAU / 8.0
		var p := start + Vector3(cos(a), 0.0, sin(a)) * 18.0
		var h := terrain.height_at(p.x, p.z)
		var rough := absf(h - start.y)
		for o: Vector2 in [Vector2(7, 5), Vector2(-7, 5), Vector2(7, -5), Vector2(-7, -5)]:
			rough += absf(terrain.height_at(p.x + o.x, p.z + o.y) - h)
		if h > 1.0 and rough < best_rough:
			best_rough = rough
			best = Vector3(p.x, h, p.z)
	terrain.flatten(best, 7.0, best.y)
	village.build_field(best)
	# Three houses for ten people: a couple of spare beds, so the first
	# children arrive without the player having to build first.
	_build_starting_houses(village, start, house_count)
	_build_starting_well(village, start)
	var rng := RandomNumberGenerator.new()
	rng.seed = terrain.map_seed + seed_offset
	var founders: Array[Villager] = []
	for k: int in jobs.size():
		var a := k * TAU / jobs.size()
		var p := start + Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(6.5, 9.0)
		founders.append(village.spawn_villager(p, jobs[k], Names.pick(rng)))
	Settlement.mix_generations(founders, rng)


## A well near the store, so the village can fight its first fires.
func _build_starting_well(village: Settlement, start: Vector3) -> void:
	for ring: float in [9.0, 11.0, 14.0]:
		for k: int in 8:
			var a := k * TAU / 8.0 + PI * 0.4
			var p := start + Vector3(cos(a), 0.0, sin(a)) * ring
			p.y = terrain.height_at(p.x, p.z)
			if village.can_place(BuildingDefs.Kind.WELL, p) == "":
				village.build_well(p)
				return


## A couple of cottages on whichever spots near the store are free.
func _build_starting_houses(village: Settlement, start: Vector3, count: int) -> void:
	var built := 0
	for ring: float in [13.0, 17.0, 21.0]:
		for k: int in 12:
			if built >= count:
				return
			var a := k * TAU / 12.0 + PI * 0.75
			var p := start + Vector3(cos(a), 0.0, sin(a)) * ring
			p.y = terrain.height_at(p.x, p.z)
			if village.can_place(BuildingDefs.Kind.HOUSE, p) == "":
				village.build_house(p)
				built += 1


func _populate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = terrain.map_seed
	var forest := FastNoiseLite.new()
	forest.seed = terrain.map_seed + 404
	forest.frequency = 0.012
	var extent := terrain.half_extent
	for _k: int in tree_attempts:
		var p := _random_land_point(rng, extent)
		if p == Vector3.INF or _in_clearing(p):
			continue
		var dense := forest.get_noise_2d(p.x, p.z) > 0.1
		if not dense and rng.randf() > 0.06:
			continue
		if p.y < 1.8 or p.y > 38.0 or terrain.normal_at(p.x, p.z).y < 0.86:
			continue
		var tree := TreeProp.new()
		tree.kind = TreeProp.Kind.PINE if p.y > 14.0 or rng.randf() < 0.35 else TreeProp.Kind.BROADLEAF
		tree.size = rng.randf_range(0.8, 1.25)
		tree.position = p + Vector3.DOWN * 0.2
		tree.rotation.y = rng.randf() * TAU
		props.add_child(tree)
	var placed := 0
	var guard := 0
	while placed < boulder_count and guard < boulder_count * 20:
		guard += 1
		var p := _random_land_point(rng, extent)
		if p == Vector3.INF or p.y < 1.0 or _in_clearing(p):
			continue
		var boulder := Boulder.new()
		boulder.radius = rng.randf_range(0.6, 2.0)
		boulder.variant = rng.randi_range(0, Boulder.VARIANTS - 1)
		boulder.position = p + Vector3.UP * boulder.radius * 0.4
		boulder.rotation.y = rng.randf() * TAU
		props.add_child(boulder)
		boulder.sleeping = true
		placed += 1


func _random_land_point(rng: RandomNumberGenerator, extent: float) -> Vector3:
	var x := rng.randf_range(-extent, extent)
	var z := rng.randf_range(-extent, extent)
	var h := terrain.height_at(x, z)
	if h <= Terrain.SEA_LEVEL:
		return Vector3.INF
	return Vector3(x, h, z)


func _in_clearing(p: Vector3) -> bool:
	for start in _clearings:
		if Vector2(p.x - start.x, p.z - start.z).length() < village_clearing_radius:
			return true
	return false
