class_name Woodland
extends Node
## The island's trees growing back. Every few seconds a grown, living tree
## drops a seed a few metres away, and a sapling comes up there if the
## ground suits it; saplings take some minutes to grow into a tree worth
## chopping. Burnt snags stand for a while, then fall and leave a sapling.
## The forest never grows past the number of trees the island started with,
## except in the rain: under a raining cloud saplings shoot up and the trees
## seed thickly round themselves (Balance.RAIN_GROWTH), up to a little past it.

## Saplings grow, and snags age, in steps this long (seconds).
const GROW_TICK := 1.0

static var current: Woodland

@export var terrain: Terrain
## Where new trees go (the props node).
@export var props: Node3D

## The most trees the island holds; set from the trees there at the start.
var max_trees := 0

var _seed_timer := 0.0
var _grow_timer := 0.0
var _rain_seed_timer := Balance.RAIN_SEED_TICK
var _rng := RandomNumberGenerator.new()


## How thickly wooded the island is at ([param x], [param z]) for a map of
## [param map_seed], 0 (open ground) to 1 (the heart of a wood). The trees
## are scattered by it, and the undergrowth grows in it (environment pass,
## roadmap 60).
static func forest_at(map_seed: int, x: float, z: float) -> float:
	if _forest == null or _forest_seed != map_seed:
		_forest = FastNoiseLite.new()
		_forest.seed = map_seed + 404
		_forest.frequency = 0.012
		_forest_seed = map_seed
	return smoothstep(-0.05, 0.3, _forest.get_noise_2d(x, z))


static var _forest: FastNoiseLite
static var _forest_seed := -1


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	_rng.seed = (terrain.map_seed if terrain else 0) + 909
	if max_trees <= 0:
		max_trees = get_tree().get_nodes_in_group("trees").size()


func _physics_process(delta: float) -> void:
	step(delta)


## Advances the woodland by [param dt] seconds.
func step(dt: float) -> void:
	_seed_timer -= dt
	if _seed_timer <= 0.0:
		_seed_timer = Balance.TREE_SEED_INTERVAL
		try_seed()
	_rain_seed_timer -= dt
	if _rain_seed_timer <= 0.0:
		_rain_seed_timer = Balance.RAIN_SEED_TICK
		if _raining():
			rain_seed(Balance.RAIN_SEEDS)
	_grow_timer += dt
	if _grow_timer >= GROW_TICK:
		_grow(_grow_timer)
		_grow_timer = 0.0


## Grows every sapling (faster in the rain), fells snags whose time has
## come, and lets uprooted saplings and snags with no wood in them rot away.
func _grow(dt: float) -> void:
	var raining := _raining()
	for node in get_tree().get_nodes_in_group("trees"):
		var tree_prop := node as TreeProp
		if tree_prop == null or tree_prop.is_queued_for_deletion():
			continue
		if not tree_prop.rooted:
			if tree_prop.wood <= 0 and not tree_prop.is_held:
				tree_prop.snag_age += dt
				if tree_prop.snag_age >= Balance.DEAD_WOOD_ROT_TIME:
					tree_prop.queue_free()
			continue
		if tree_prop.growth < 1.0 and not tree_prop.charred:
			var rate := 1.0 + Balance.RAIN_GROWTH * rain_at(tree_prop.global_position) if raining else 1.0
			tree_prop.set_growth(minf(tree_prop.growth + dt * rate / Balance.SAPLING_GROW_TIME, 1.0))
		elif tree_prop.charred:
			tree_prop.snag_age += dt
			if tree_prop.snag_age >= Balance.SNAG_FALL_TIME:
				var at := tree_prop.global_position
				var kind := tree_prop.kind
				tree_prop.remove_from_group("trees")  # Out of its own sapling's way.
				tree_prop.queue_free()
				# The ash is good for it, if the ground will take a sapling
				# (not rotten with corruption) and the woods have room.
				if get_tree().get_nodes_in_group("trees").size() < max_trees and can_grow_at(at):
					plant(at + Vector3.UP * 0.2, kind)


## One seed from a random grown, living tree. Returns the sapling, or null
## if the seed fell somewhere unsuitable (or the island is full).
func try_seed() -> TreeProp:
	var trees := get_tree().get_nodes_in_group("trees")
	if trees.size() >= max_trees:
		return null
	var parents: Array[TreeProp] = []
	for node in trees:
		var tree_prop := node as TreeProp
		if tree_prop and tree_prop.rooted and not tree_prop.charred and tree_prop.is_grown() and not tree_prop.is_queued_for_deletion():
			parents.append(tree_prop)
	if parents.is_empty():
		return null
	return _seed_from(parents[_rng.randi() % parents.size()])


## [param seeds] seeds, each from a random grown tree standing in the rain,
## which may take the woods past their first count (up to
## Balance.RAIN_TREE_CEILING). Returns the last sapling planted, or null.
func rain_seed(seeds := 1) -> TreeProp:
	var trees := get_tree().get_nodes_in_group("trees")
	var room := ceili(max_trees * Balance.RAIN_TREE_CEILING) - trees.size()
	if room <= 0:
		return null
	var parents: Array[TreeProp] = []
	for node in trees:
		var tree_prop := node as TreeProp
		if tree_prop and tree_prop.rooted and not tree_prop.charred and tree_prop.is_grown() and not tree_prop.is_queued_for_deletion() and rain_at(tree_prop.global_position) > 0.0:
			parents.append(tree_prop)
	if parents.is_empty():
		return null
	var last: TreeProp = null
	for _k: int in mini(seeds, room):
		var sapling := _seed_from(parents[_rng.randi() % parents.size()])
		if sapling:
			last = sapling
	return last


func _seed_from(parent: TreeProp) -> TreeProp:
	var a := _rng.randf() * TAU
	var d := _rng.randf_range(Balance.TREE_SEED_MIN, Balance.TREE_SEED_MAX)
	var at := parent.global_position + Vector3(cos(a), 0.0, sin(a)) * d
	if not can_grow_at(at):
		return null
	return plant(at, parent.kind)


## How hard it is raining at [param point] for the trees, 0 to 1: snow
## grows nothing.
func rain_at(point: Vector3) -> float:
	var weather := Weather.current
	if weather == null or weather.is_freezing():
		return 0.0
	return weather.rain_at(point)


func _raining() -> bool:
	var weather := Weather.current
	if weather == null or weather.is_freezing():
		return false
	for cloud in weather.clouds:
		if is_instance_valid(cloud) and cloud.is_raining():
			return true
	return false


## Whether a sapling can come up at [param at]: dry, not too high or steep,
## not corrupted, clear of other trees, rocks and anything built.
func can_grow_at(at: Vector3) -> bool:
	if terrain == null:
		return false
	var h := terrain.height_at(at.x, at.z)
	if h < 1.8 or h > 38.0 or terrain.normal_at(at.x, at.z).y < 0.86:
		return false
	if terrain.corruption_at(at.x, at.z) >= Balance.CORRUPT_SAPLING:
		return false  # Nothing green takes on corrupted ground.
	var here := Vector2(at.x, at.z)
	for node in get_tree().get_nodes_in_group("trees"):
		var p := (node as Node3D).global_position
		if here.distance_to(Vector2(p.x, p.z)) < Balance.TREE_SPACING:
			return false
	for node in get_tree().get_nodes_in_group("boulders"):
		var p := (node as Node3D).global_position
		if here.distance_to(Vector2(p.x, p.z)) < 2.5:
			return false
	for node in get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		for rect: Rect2 in village.all_footprints():
			if rect.grow(Balance.TREE_BUILDING_CLEARANCE).has_point(here):
				return false
		break  # all_footprints covers every village.
	return true


## Plants a sapling of [param kind] at [param at] (its height is taken from
## the ground).
func plant(at: Vector3, kind: TreeProp.Kind) -> TreeProp:
	var sapling := TreeProp.new()
	sapling.kind = kind
	sapling.size = _rng.randf_range(0.8, 1.25)
	sapling.growth = Balance.SAPLING_START
	var ground := terrain.height_at(at.x, at.z) if terrain else at.y
	sapling.position = Vector3(at.x, ground - 0.2, at.z)
	sapling.rotation.y = _rng.randf() * TAU
	(props if props else get_parent()).add_child(sapling)
	return sapling
