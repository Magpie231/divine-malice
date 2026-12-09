extends Node3D
## Root of a running game: places the sun, founds the player's village on
## the starting plain, populates the island with trees and boulders, and
## points the camera at it.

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


func _ready() -> void:
	sun.rotation_degrees = Vector3(-48.0, -35.0, 0.0)
	var start := find_start_point()
	_found_village(start)
	_populate(start)
	god_camera.home_focus = start
	god_camera.snap(start, 35.0, 50.0, 75.0)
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


func _found_village(start: Vector3) -> void:
	settlement.terrain = terrain
	terrain.flatten(start, 6.0, start.y)
	settlement.build_storehouse(start)
	settlement.add_resource("wood", Balance.STARTING_WOOD)
	settlement.add_resource("stone", Balance.STARTING_STONE)
	settlement.add_resource("food", Balance.STARTING_FOOD)
	settlement.add_belief(Balance.STARTING_BELIEF)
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
	settlement.build_field(best)
	# Three houses for ten people: a couple of spare beds, so the first
	# children arrive without the player having to build first.
	_build_starting_houses(start, 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = terrain.map_seed + 505
	for k: int in STARTING_JOBS.size():
		var a := k * TAU / STARTING_JOBS.size()
		var p := start + Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(6.5, 9.0)
		settlement.spawn_villager(p, STARTING_JOBS[k], Names.pick(rng))


## A couple of cottages on whichever spots near the store are free.
func _build_starting_houses(start: Vector3, count: int) -> void:
	var built := 0
	for ring: float in [13.0, 17.0, 21.0]:
		for k: int in 12:
			if built >= count:
				return
			var a := k * TAU / 12.0 + PI * 0.75
			var p := start + Vector3(cos(a), 0.0, sin(a)) * ring
			p.y = terrain.height_at(p.x, p.z)
			if settlement.can_place(BuildingDefs.Kind.HOUSE, p) == "":
				settlement.build_house(p)
				built += 1


func _populate(start: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = terrain.map_seed
	var forest := FastNoiseLite.new()
	forest.seed = terrain.map_seed + 404
	forest.frequency = 0.012
	var extent := terrain.half_extent
	for _k: int in tree_attempts:
		var p := _random_land_point(rng, extent)
		if p == Vector3.INF or _in_clearing(p, start):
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
		if p == Vector3.INF or p.y < 1.0 or _in_clearing(p, start):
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


func _in_clearing(p: Vector3, start: Vector3) -> bool:
	return Vector2(p.x - start.x, p.z - start.z).length() < village_clearing_radius
