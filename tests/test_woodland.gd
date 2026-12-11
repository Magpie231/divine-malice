extends TestCase
## The woodland growing back: seeds, saplings, snags.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 32
	terrain.cell_size = 2.0
	terrain.verts_per_side = 33
	terrain.half_extent = 32.0
	terrain.heights.resize(33 * 33)
	terrain.heights.fill(5.0)
	add(terrain)
	var settlement := Settlement.new()
	settlement.terrain = terrain
	settlement.set_physics_process(false)
	add(settlement)
	var props := Node3D.new()
	add(props)
	var woodland := Woodland.new()
	woodland.terrain = terrain
	woodland.props = props
	woodland.max_trees = 50
	woodland.set_physics_process(false)
	add(woodland)
	return {"terrain": terrain, "settlement": settlement, "props": props, "woodland": woodland}


func _tree(props: Node3D, at: Vector3) -> TreeProp:
	var t := TreeProp.new()
	t.position = at
	props.add_child(t)
	return t


func test_a_sapling_grows_into_a_tree() -> void:
	var w := _world()
	var woodland: Woodland = w.woodland
	var sapling := woodland.plant(Vector3(0, 5, 0), TreeProp.Kind.PINE)
	check(not sapling.is_grown() and sapling.wood == 0, "a sapling has no wood")
	check(not sapling.can_be_worked(), "and isn't worth chopping")
	woodland.step(Balance.SAPLING_GROW_TIME * 0.5)
	check(not sapling.is_grown(), "half grown is not grown")
	for _k: int in ceili(Balance.SAPLING_GROW_TIME) + 2:
		woodland.step(1.0)
	check(sapling.is_grown() and sapling.wood > 0, "in time it is a tree with wood in it (%d)" % sapling.wood)
	check(sapling.can_be_worked(), "and woodcutters can chop it")


func test_trees_seed_saplings_nearby() -> void:
	var w := _world()
	var woodland: Woodland = w.woodland
	var parent := _tree(w.props, Vector3(0, 5, 0))
	var planted := 0
	for _k: int in 40:
		var s := woodland.try_seed()
		if s:
			planted += 1
			var d := Vector2(s.global_position.x, s.global_position.z).length()
			check(d >= Balance.TREE_SEED_MIN - 0.01 and d <= Balance.TREE_SEED_MAX + 0.01, "a seed lands near its tree (%.1f m)" % d)
	check(planted > 0, "trees spread (%d saplings)" % planted)
	woodland.max_trees = tree.get_nodes_in_group("trees").size()
	check(woodland.try_seed() == null, "but not past the island's limit")
	check(parent.is_grown(), "the parent is a full tree")


func test_saplings_keep_clear_of_buildings() -> void:
	var w := _world()
	var woodland: Woodland = w.woodland
	var s: Settlement = w.settlement
	s.build_storehouse(Vector3(0, 5, 0))
	check(not woodland.can_grow_at(Vector3(5, 5, 0)), "nothing comes up beside the store")
	check(woodland.can_grow_at(Vector3(20, 5, 20)), "but out in the open it does")
	var sapling := woodland.plant(Vector3(20, 5, -20), TreeProp.Kind.BROADLEAF)
	check(s.can_place(BuildingDefs.Kind.HOUSE, Vector3(20, 5, -20)) != "Trees are in the way. Remove them first.", "a sapling doesn't stop building")
	_tree(w.props, Vector3(-20, 5, -20))
	check(s.can_place(BuildingDefs.Kind.HOUSE, Vector3(-20, 5, -20)) == "Trees are in the way. Remove them first.", "a grown tree does")
	check(is_instance_valid(sapling), "the sapling stands until something is built on it")


func test_a_snag_falls_and_a_sapling_comes_up() -> void:
	var w := _world()
	var woodland: Woodland = w.woodland
	var snag := _tree(w.props, Vector3(10, 5, 10))
	snag.burn_out()
	check(snag.charred and snag.wood > 0, "a burnt tree is a snag with a little wood")
	for _k: int in ceili(Balance.SNAG_FALL_TIME) + 2:
		woodland.step(1.0)
	await tree.process_frame
	check(not is_instance_valid(snag), "in time the snag falls")
	var found: TreeProp = null
	for node in tree.get_nodes_in_group("trees"):
		var t := node as TreeProp
		if Vector2(t.global_position.x - 10, t.global_position.z - 10).length() < 0.5:
			found = t
	check(found != null and not found.is_grown() and not found.charred, "and a sapling comes up in its place")


func test_an_uprooted_sapling_rots_away() -> void:
	var w := _world()
	var woodland: Woodland = w.woodland
	var sapling := woodland.plant(Vector3(0, 5, 0), TreeProp.Kind.PINE)
	var grown := _tree(w.props, Vector3(10, 5, 0))
	await tree.process_frame
	sapling.rooted = false
	grown.rooted = false
	for _k: int in ceili(Balance.DEAD_WOOD_ROT_TIME) + 2:
		woodland.step(1.0)
	check(sapling.is_queued_for_deletion(), "a pulled-up sapling is no use to anyone and rots")
	check(not grown.is_queued_for_deletion(), "a felled tree with wood in it waits for a woodcutter")


func test_saplings_are_not_work_sites() -> void:
	var w := _world()
	var woodland: Woodland = w.woodland
	woodland.plant(Vector3(0, 5, 0), TreeProp.Kind.PINE)
	await tree.process_frame
	check(Jobs.nearest_site(tree, Vector3(1, 5, 0), 5.0) == null, "setting a follower down by a sapling doesn't make them a woodcutter")


func _weather() -> Weather:
	var weather := Weather.new()
	weather.natural = false
	weather.set_physics_process(false)
	add(weather)
	weather._base_wind = Vector2.ZERO
	weather._wind_target = Vector2.ZERO
	weather._wind_timer = 1.0e9
	weather.wind = Vector2.ZERO
	return weather


func test_saplings_shoot_up_in_the_rain() -> void:
	var w := _world()
	var woodland: Woodland = w.woodland
	var weather := _weather()
	var wet := woodland.plant(Vector3(0, 5, 0), TreeProp.Kind.PINE)
	var dry := woodland.plant(Vector3(25, 5, 25), TreeProp.Kind.PINE)
	weather.spawn_cloud(Cloud.Kind.RAIN, Vector3(0, 0, 0), 12.0)
	check(woodland.rain_at(wet.global_position) > 0.5 and woodland.rain_at(dry.global_position) == 0.0, "one sapling is in the rain, one is dry")
	for _k: int in 40:
		woodland.step(1.0)
	check(wet.is_grown(), "in the rain a sapling is a tree within the minute (%.2f)" % wet.growth)
	check(dry.growth < 0.4, "out of it, it has barely grown (%.2f)" % dry.growth)


func test_rain_sprouts_saplings_round_the_trees_it_falls_on() -> void:
	var w := _world()
	var woodland: Woodland = w.woodland
	var weather := _weather()
	_tree(w.props, Vector3(-20, 5, -20))
	await tree.process_frame
	check(woodland.rain_seed() == null, "no rain, no rain seeds")
	_tree(w.props, Vector3(10, 5, 10))
	weather.spawn_cloud(Cloud.Kind.RAIN, Vector3(10, 0, 10), 8.0)
	var planted := 0
	for _k: int in 30:
		var s := woodland.rain_seed()
		if s:
			planted += 1
			var d := Vector2(s.global_position.x - 10, s.global_position.z - 10).length()
			check(d <= Balance.TREE_SEED_MAX + 0.01, "it sprouts round the tree in the rain (%.1f m)" % d)
	check(planted >= 5, "rain sprouts plenty of saplings (%d)" % planted)


func test_rain_grows_the_woods_a_little_past_their_first_size() -> void:
	var w := _world()
	var woodland: Woodland = w.woodland
	var weather := _weather()
	woodland.max_trees = 4
	for at: Vector3 in [Vector3(0, 5, 0), Vector3(6, 5, 0), Vector3(0, 5, 6), Vector3(6, 5, 6)]:
		_tree(w.props, at)
	await tree.process_frame
	check(woodland.try_seed() == null, "a full island drops no ordinary seeds")
	weather.spawn_cloud(Cloud.Kind.RAIN, Vector3(3, 0, 3), 15.0)
	for _k: int in 80:
		woodland.rain_seed()
	var count := tree.get_nodes_in_group("trees").size()
	check(count == ceili(4 * Balance.RAIN_TREE_CEILING), "rain takes it past, but only so far (%d trees)" % count)


func test_snow_grows_nothing() -> void:
	var w := _world()
	var woodland: Woodland = w.woodland
	var weather := _weather()
	_tree(w.props, Vector3(0, 5, 0))
	var sapling := woodland.plant(Vector3(-8, 5, -8), TreeProp.Kind.PINE)
	weather.spawn_cloud(Cloud.Kind.RAIN, Vector3(0, 0, 0), 15.0)
	weather.cold = Balance.COLD_BITES + 0.1
	await tree.process_frame
	check(woodland.rain_seed() == null, "a snowing cloud sprouts nothing")
	for _k: int in 40:
		woodland.step(1.0)
	check(sapling.growth < 0.4, "and saplings under snow grow at their own pace (%.2f)" % sapling.growth)
