extends TestCase
## The well keeping away from the visibly sick.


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
	settlement.build_storehouse(Vector3(-20, 5, 0))
	var pestilence := Pestilence.new()
	pestilence.set_physics_process(false)
	add(pestilence)
	return {"terrain": terrain, "settlement": settlement, "pestilence": pestilence}


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _sicken(v: Villager) -> void:
	v.health = Villager.Health.SICK
	v.health_time = 1000.0
	v.on_sicken()


func test_the_well_step_away_from_the_sick() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var pestilence: Pestilence = w.pestilence
	var sick := _person(s, Vector3(0, 5, 0), "Coughing")
	var near := _person(s, Vector3(2, 5, 0), "Near")
	var far := _person(s, Vector3(10, 5, 0), "Far")
	_sicken(sick)
	await tree.process_frame
	pestilence._spread(tree.get_nodes_in_group("villagers"), 0.0)
	check(near.state == Villager.State.MOVING and near._dest.x > near.global_position.x, "someone close by moves away from them")
	check(far.state == Villager.State.IDLE, "further off, nobody bothers")
	var before := near._dest
	pestilence._spread(tree.get_nodes_in_group("villagers"), 0.0)
	check(near._dest == before, "and they don't keep fretting about it")


func test_only_the_visibly_sick_are_shunned() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var pestilence: Pestilence = w.pestilence
	var carrier := _person(s, Vector3(0, 5, 0), "Carrier")
	carrier.health = Villager.Health.INCUBATING
	carrier.health_time = 1000.0
	var near := _person(s, Vector3(2, 5, 0), "Near")
	await tree.process_frame
	pestilence._spread(tree.get_nodes_in_group("villagers"), 0.0)
	check(near.state == Villager.State.IDLE, "nobody can tell they're carrying it")


func test_the_immune_and_the_undead_don_t_care() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var sick := _person(s, Vector3(0, 5, 0), "Coughing")
	var immune := _person(s, Vector3(2, 5, 0), "Immune")
	immune.health = Villager.Health.IMMUNE
	var dead_one := _person(s, Vector3(0, 5, 2), "Undead")
	dead_one.undead = true
	_sicken(sick)
	await tree.process_frame
	check(not immune.shun(sick.global_position), "the immune have had it already")
	check(not dead_one.shun(sick.global_position), "the undead have bigger problems")


func test_orders_and_errands_come_before_squeamishness() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var pestilence: Pestilence = w.pestilence
	var sick := _person(s, Vector3(0, 5, 0), "Coughing")
	var sent := _person(s, Vector3(2, 5, 0), "Sent")
	var carrier := _person(s, Vector3(0, 5, 2), "Carrier")
	await tree.process_frame
	pestilence.set_physics_process(false)  # Spread by hand below.
	_sicken(sick)
	sent.order_move(Vector3(25, 5, 0))
	var ordered := sent._dest
	carrier.carrying = "wood"
	pestilence._spread(tree.get_nodes_in_group("villagers"), 0.0)
	check(sent._dest == ordered, "someone sent somewhere keeps going there")
	check(carrier.state == Villager.State.IDLE, "and nobody drops off a delivery to step aside")
