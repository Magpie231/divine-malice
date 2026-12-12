extends TestCase
## The woodcutter's camp and the quarry: drops nearer the work, a forest
## that keeps coming back, and stone that depends on where it is dug.


func _world(rocky := false) -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 64
	terrain.cell_size = 2.0
	terrain.verts_per_side = 65
	terrain.half_extent = 64.0
	terrain.heights.resize(65 * 65)
	terrain.heights.fill(5.0)
	if rocky:
		# A tall, steep ridge along the east side.
		for j: int in 65:
			for i: int in 65:
				var x := i * 2.0 - 64.0
				if x > 30.0:
					terrain.heights[j * 65 + i] = 5.0 + (x - 30.0) * 2.2
	add(terrain)
	terrain.build()
	var settlement := Settlement.new()
	settlement.terrain = terrain
	settlement.set_physics_process(false)
	add(settlement)
	settlement.build_storehouse(Vector3(-50, 5, 0))
	var props := Node3D.new()
	add(props)
	var woodland := Woodland.new()
	woodland.terrain = terrain
	woodland.props = props
	woodland.max_trees = 200
	woodland.set_physics_process(false)
	add(woodland)
	return {"terrain": terrain, "settlement": settlement, "props": props, "woodland": woodland}


func _worker(settlement: Settlement, at: Vector3, job := Jobs.Job.NONE) -> Villager:
	var v := settlement.spawn_villager(at, job, "Worker")
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _walk_until(v: Villager, done: Callable, seconds := 60.0) -> bool:
	var t := 0.0
	while t < seconds:
		v.tick(0.1)
		t += 0.1
		if done.call():
			return true
	return false


func test_a_woodcutter_drops_wood_at_the_nearer_camp_and_plants_a_sapling() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var camp := s.build_now(BuildingDefs.Kind.CAMP, Vector3(20, 5, 0)) as LumberCamp
	await tree.process_frame
	check(s.drop_for(Vector3(30, 5, 0), "wood") == camp, "wood goes to the camp when it is nearer")
	check(s.drop_for(Vector3(30, 5, 0), "stone") is Storehouse, "but a camp takes no stone")
	check(s.drop_for(Vector3(30, 5, 0), "") is Storehouse, "and food is only at the store")
	check(s.drop_for(Vector3(-40, 5, 0), "wood") is Storehouse, "nearer the store, the store")
	var v := _worker(s, Vector3(30, 5, 4), Jobs.Job.WOODCUTTER)
	await tree.process_frame
	v.carrying = "wood"
	v.carry_amount = 6
	v.rations = 0
	v._go_to_store()
	var trees_before := tree.get_nodes_in_group("trees").size()
	var wood_before: int = s.stock.get("wood", 0)
	check(_walk_until(v, func() -> bool: return v.carrying == ""), "the load is dropped")
	check(Vector2(v.global_position.x - 20.0, v.global_position.z).length() < 6.0, "at the camp, not the store")
	check(s.stock.get("wood", 0) == wood_before + 6, "and counts in the village's stock")
	check(tree.get_nodes_in_group("trees").size() == trees_before + 1, "a sapling is planted for it")
	check(v.rations == 0, "a camp has no food to hand out")


func test_a_camp_stops_planting_when_its_woods_are_full() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var camp := s.build_now(BuildingDefs.Kind.CAMP, Vector3(0, 5, 0)) as LumberCamp
	await tree.process_frame
	var planted := 0
	for _k: int in Balance.CAMP_TREES * 3:
		var sapling := camp.replant()
		if sapling:
			planted += 1
			var d := Vector2(sapling.global_position.x, sapling.global_position.z).length()
			check(d >= Balance.CAMP_REPLANT_MIN - 0.01 and d <= Balance.CAMP_REPLANT_RADIUS + 0.01, "planted round the camp (%.1f m)" % d)
	check(planted == Balance.CAMP_TREES, "it plants up to %d trees, then stops (%d)" % [Balance.CAMP_TREES, planted])


func test_ordering_someone_to_a_camp_makes_a_woodcutter_round_it() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var camp := s.build_now(BuildingDefs.Kind.CAMP, Vector3(20, 5, 0))
	var v := _worker(s, Vector3(0, 5, 0))
	await tree.process_frame
	check(Jobs.give_order(v, camp, camp.global_position) == Jobs.Job.WOODCUTTER, "a woodcutter")
	check(v.work_center.distance_to(camp.global_position) < 0.1, "working round the camp")
	check(Jobs.nearest_site(tree, Vector3(22, 5, 0), 3.0, s) == camp, "and the camp is something to drop people on")


func test_quarries_are_richer_in_rock() -> void:
	var w := _world(true)
	var terrain: Terrain = w.terrain
	var soft := Quarry.richness_at(tree, terrain, Vector3(-20, 5, 0))
	var hard := Quarry.richness_at(tree, terrain, Vector3(28, 5, 0))
	check(is_equal_approx(soft, Balance.QUARRY_POOR), "on open grass the stone is poor (%.2f)" % soft)
	check(hard > soft + 0.2, "at the foot of a cliff it is better (%.2f)" % hard)
	var b := Boulder.new()
	b.position = Vector3(-16, 6, 0)
	add(b)
	b.freeze = true
	check(Quarry.richness_at(tree, terrain, Vector3(-20, 5, 0)) > soft, "boulders lying about help")


func test_a_quarry_never_runs_out_and_takes_stone() -> void:
	var w := _world(true)
	var s: Settlement = w.settlement
	var quarry := s.build_now(BuildingDefs.Kind.QUARRY, Vector3(-20, 5, 20)) as Quarry
	await tree.process_frame
	var load := quarry.take(Balance.GATHER_LOAD)
	check(load == maxi(1, roundi(Balance.GATHER_LOAD * quarry.richness())), "a load is the richness's share (%d)" % load)
	for _k: int in 50:
		quarry.take(Balance.GATHER_LOAD)
	check(is_instance_valid(quarry) and quarry.can_be_worked(), "and the face never runs out")
	check(s.drop_for(Vector3(-20, 5, 30), "stone") == quarry, "stone is dropped at a nearer quarry")
	check(s.drop_for(Vector3(-20, 5, 30), "wood") is Storehouse, "wood is not")
	var v := _worker(s, Vector3(-20, 5, 32))
	await tree.process_frame
	check(Jobs.give_order(v, quarry, quarry.global_position) == Jobs.Job.QUARRIER, "ordered to a quarry, a quarrier")
	check(v.work_target == quarry, "working the quarry itself")
	var stone_before: int = s.stock.get("stone", 0)
	check(_walk_until(v, func() -> bool: return s.stock.get("stone", 0) > stone_before, 90.0), "they cut stone and drop it")
	check(Vector2(v.global_position.x + 20.0, v.global_position.z - 20.0).length() < 8.0, "without walking to the store")


func test_builders_fetch_wood_from_a_nearer_camp() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	s.stock["wood"] = 200
	s.stock["stone"] = 200
	var camp := s.build_now(BuildingDefs.Kind.CAMP, Vector3(25, 5, -20))
	await tree.process_frame
	var site := s.place_site(BuildingDefs.Kind.FIELD, Vector3(25, 5, 10))
	check(site != null, "a field is planned")
	var builder: Villager = null
	for v in s.villagers:
		if v.job == Jobs.Job.BUILDER:
			builder = v
	if builder == null:
		builder = _worker(s, Vector3(25, 5, 0))
		builder.set_job(Jobs.Job.BUILDER, site.global_position, site)
	builder.global_position = Vector3(25, 5, 0)
	builder.set_physics_process(false)
	builder._plan_building()
	check(builder.state == Villager.State.FETCHING, "the builder goes for wood")
	check(builder._drop_at == camp, "to the camp, which is nearer than the store")


func test_camp_and_quarry_are_in_the_build_menu_and_save() -> void:
	check(BuildingDefs.MENU.has(BuildingDefs.Kind.CAMP) and BuildingDefs.MENU.has(BuildingDefs.Kind.QUARRY), "both can be built")
	check(range(BuildingDefs.MENU.size()).all(func(k: int) -> bool: return BuildPlacer.menu_key(k) != "-"), "every entry has a key")
	for k: int in BuildingDefs.MENU.size():
		check(InputMap.has_action("build_choice_%d" % (k + 1)), "build_choice_%d is bound" % (k + 1))
	var w := _world()
	var s: Settlement = w.settlement
	var camp := s.build_now(BuildingDefs.Kind.CAMP, Vector3(20, 5, 0))
	var quarry := s.build_now(BuildingDefs.Kind.QUARRY, Vector3(-10, 5, 30))
	check(BuildingDefs.is_kind(camp, BuildingDefs.Kind.CAMP) and BuildingDefs.is_kind(quarry, BuildingDefs.Kind.QUARRY), "they know what they are")
	var save_script: GDScript = load("res://scripts/sim/save_game.gd")
	check(save_script._type_of(camp) == "camp" and save_script._type_of(quarry) == "quarry", "and are saved by type")
	var made: Node3D = save_script._make_building(s, {"type": "quarry", "at": Transform3D(Basis(), Vector3(30, 5, 30)), "rect": Rect2(26, 26, 8, 8)})
	check(made is Quarry, "and loaded again")
