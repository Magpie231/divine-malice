extends TestCase
## Idle followers burying the dead.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 48
	terrain.cell_size = 2.0
	terrain.verts_per_side = 49
	terrain.half_extent = 48.0
	terrain.heights.resize(49 * 49)
	terrain.heights.fill(5.0)
	add(terrain)
	var settlement := Settlement.new()
	settlement.terrain = terrain
	settlement.set_physics_process(false)
	add(settlement)
	settlement.build_storehouse(Vector3(-20, 5, 0))
	return {"terrain": terrain, "settlement": settlement}


func _person(settlement: Settlement, at: Vector3, villager_name: String, job := Jobs.Job.NONE) -> Villager:
	var v := settlement.spawn_villager(at, job, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _body(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := _person(settlement, at, villager_name)
	v.die("splat")
	v.freeze = true  # Lying still.
	v.linear_velocity = Vector3.ZERO
	return v


func _run(people: Array, seconds: float, step := 0.1) -> void:
	var t := 0.0
	while t < seconds:
		for v: Villager in people:
			if is_instance_valid(v) and v.is_alive() and not v.is_held:
				v.tick(step)
		t += step


func test_an_idle_follower_buries_the_dead() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var digger := _person(s, Vector3(-10, 5, 0), "Digger")
	var body := _body(s, Vector3(0, 5, 0), "Late")
	await tree.process_frame
	s.bury_the_dead()
	check(not digger.is_burying(), "nobody buries a body still warm")
	body.dead_for = Balance.BURY_DELAY
	# A frozen body set down outside a physics step can report the jump as
	# speed for a frame; it is lying still.
	body.linear_velocity = Vector3.ZERO
	s.bury_the_dead()
	check(digger.is_burying() and digger.grave_target == body, "after a while an idle follower comes to bury it")
	_run([digger], Balance.BURY_TIME + 12.0)
	await tree.process_frame
	check(not is_instance_valid(body), "the body is buried")
	check(tree.get_nodes_in_group("graves").size() == 1, "and a grave marks the spot")
	check(not digger.is_burying(), "the digger goes back to idling")


func test_workers_keep_working_and_one_digger_is_enough() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var field := s.build_field(Vector3(10, 5, 10))
	var farmer := _person(s, Vector3(10, 5, 4), "Busy", Jobs.Job.FARMER)
	farmer.set_job(Jobs.Job.FARMER, field.global_position, field)
	var first := _person(s, Vector3(-5, 5, 0), "First")
	var second := _person(s, Vector3(-8, 5, 0), "Second")
	var body := _body(s, Vector3(0, 5, 0), "Late")
	body.dead_for = Balance.BURY_DELAY
	await tree.process_frame
	s.bury_the_dead()
	s.bury_the_dead()
	check(first.is_burying() and not second.is_burying(), "the nearest idle follower digs, alone")
	check(not farmer.is_burying(), "workers keep working")


func test_bodies_beyond_the_influence_or_in_hand_lie_where_they_are() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var digger := _person(s, Vector3(-10, 5, 0), "Digger")
	var far := _body(s, Vector3(40, 5, 40), "Far")
	far.dead_for = Balance.BURY_DELAY
	var held := _body(s, Vector3(0, 5, 5), "Held")
	held.dead_for = Balance.BURY_DELAY
	held.grab()
	await tree.process_frame
	check(not s.in_influence(far.global_position), "the far body is out of the village's reach")
	s.bury_the_dead()
	check(not digger.is_burying(), "nobody fetches bodies from beyond the influence, or from the god's hand")


func test_a_body_raised_or_snatched_ends_the_burial() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var digger := _person(s, Vector3(-3, 5, 0), "Digger")
	var body := _body(s, Vector3(0, 5, 0), "Late")
	body.dead_for = Balance.BURY_DELAY
	await tree.process_frame
	s.bury_the_dead()
	check(digger.is_burying(), "the digger sets to it")
	body.grab()
	_run([digger], 1.0)
	check(not digger.is_burying() and is_instance_valid(body), "the god takes the body; the digger gives up")


func test_the_grace_counts_only_while_the_body_lies_still() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var body := _body(s, Vector3(0, 5, 0), "Carried")
	await tree.process_frame
	body.dead_for = Balance.BURY_DELAY + 5.0
	body.is_held = true
	body._physics_process(0.1)
	check(body.dead_for == 0.0, "carrying a body around starts the god's thirty seconds again")
	body.is_held = false
	body._physics_process(0.5)
	check(is_equal_approx(body.dead_for, 0.5), "and they count again once it is set down")
	check(not body.can_be_buried(), "so nobody rushes to bury it")


func test_bodies_on_an_altar_or_a_roof_are_left_up_there() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var up_high := _body(s, Vector3(0, 5, 0), "Offered")
	await tree.process_frame
	up_high.global_position.y = 6.3  # Lying on the slab.
	up_high.dead_for = Balance.BURY_DELAY
	check(not up_high.can_be_buried(), "nobody digs a grave in an altar")


func test_the_undead_leave_the_dead_where_they_lie() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var zombie := _person(s, Vector3(-4, 5, 0), "Risen")
	zombie.die("plague")
	zombie.rise()
	var living := _person(s, Vector3(-30, 5, 0), "Digger")
	var body := _body(s, Vector3(0, 5, 0), "Late")
	await tree.process_frame
	body.dead_for = Balance.BURY_DELAY
	body.linear_velocity = Vector3.ZERO
	check(not zombie.bury(body), "the undead won't dig")
	s.bury_the_dead()
	check(not zombie.is_burying(), "the nearer undead is passed over")
	check(living.is_burying() and living.grave_target == body, "a living follower comes instead")
