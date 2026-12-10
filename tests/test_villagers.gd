extends TestCase
## Villagers, jobs, the storehouse and the commanding hand.


## A small square island: a 5 m plateau of radius 50 in a -10 m sea.
func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 64
	terrain.cell_size = 2.0
	terrain.verts_per_side = 65
	terrain.half_extent = 64.0
	terrain.heights.resize(65 * 65)
	for j: int in 65:
		for i: int in 65:
			var p := Vector2(i * 2.0 - 64.0, j * 2.0 - 64.0)
			terrain.heights[j * 65 + i] = 5.0 if p.length() < 50.0 else -10.0
	add(terrain)
	var settlement := Settlement.new()
	settlement.terrain = terrain
	add(settlement)
	settlement.build_storehouse(Vector3(0, 5, 0))
	return {"terrain": terrain, "settlement": settlement}


func _tree_at(p: Vector3) -> TreeProp:
	var tree_prop := TreeProp.new()
	tree_prop.position = p
	add(tree_prop)
	return tree_prop


## Runs villager logic directly, much faster than real time.
func _simulate(villagers: Array, seconds: float, step := 0.1) -> void:
	var t := 0.0
	while t < seconds:
		for v: Villager in villagers:
			if is_instance_valid(v) and v.is_alive() and not v.is_held and v.state != Villager.State.AIRBORNE:
				v.tick(step)
		t += step


func test_work_slots_respect_capacity() -> void:
	var slots := WorkSlots.new(2)
	var a := Node.new()
	var b := Node.new()
	var c := Node.new()
	check(slots.claim(a) and slots.claim(b), "two workers fit")
	check(not slots.claim(c), "a third does not")
	check(slots.is_free_for(a), "a holder can keep its slot")
	slots.release(a)
	check(slots.claim(c), "a freed slot can be taken")
	for n in [a, b, c]:
		n.free()


func test_trees_and_boulders_run_out() -> void:
	var tree_prop := _tree_at(Vector3(0, 0, 0))
	var total := tree_prop.wood
	var got := 0
	while is_instance_valid(tree_prop) and not tree_prop.is_queued_for_deletion():
		var chunk := tree_prop.take(10)
		if chunk == 0:
			break
		got += chunk
	check(got == total, "all the wood comes out of a tree (%d of %d)" % [got, total])
	check(tree_prop.is_queued_for_deletion(), "an empty tree disappears")
	var boulder := Boulder.new()
	boulder.radius = 1.5
	add(boulder)
	var r0 := boulder.current_radius()
	boulder.take(20)
	check(boulder.current_radius() < r0, "a quarried boulder shrinks")


func test_orders_map_to_jobs() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	var tree_prop := _tree_at(Vector3(10, 5, 0))
	var boulder := Boulder.new()
	add(boulder)
	check(Jobs.job_for(tree_prop, Vector3.ZERO, false, terrain) == Jobs.Job.WOODCUTTER, "tree means woodcutter")
	check(Jobs.job_for(boulder, Vector3.ZERO, false, terrain) == Jobs.Job.QUARRIER, "boulder means quarrier")
	check(Jobs.job_for(null, Vector3(0, -10, 60), true, terrain) == Jobs.Job.FISHER, "the sea means fisher")
	check(Jobs.job_for(null, Vector3(0, 5, 49), false, terrain) == Jobs.Job.FISHER, "the shore means fisher")
	check(Jobs.job_for(null, Vector3(10, 5, 10), false, terrain) == Jobs.Job.NONE, "open ground means move")


func test_woodcutter_brings_wood_home() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var tree_prop := _tree_at(Vector3(15, 5, 4))
	await tree.process_frame
	var v := settlement.spawn_villager(Vector3(4, 5, 4), Jobs.Job.WOODCUTTER, "Agnes")
	await tree.process_frame
	_simulate([v], 25.0)
	check(settlement.stock.wood >= Balance.GATHER_LOAD, "wood reached the store (%d)" % settlement.stock.wood)
	check(not is_instance_valid(tree_prop) or tree_prop.wood < tree_prop.size * Balance.WOOD_PER_TREE, "the tree lost wood")


func test_quarrier_farmer_and_fisher_produce() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var boulder := Boulder.new()
	boulder.radius = 1.5
	boulder.position = Vector3(-14, 6, 3)
	add(boulder)
	boulder.freeze = true  # Keep it still; the test is about the villager.
	settlement.build_field(Vector3(0, 5, 20))
	await tree.process_frame
	var quarrier := settlement.spawn_villager(Vector3(-4, 5, 0), Jobs.Job.QUARRIER, "Bram")
	var farmer := settlement.spawn_villager(Vector3(0, 5, 8), Jobs.Job.FARMER, "Hilda")
	var fisher := settlement.spawn_villager(Vector3(0, 5, -30), Jobs.Job.FISHER, "Osric")
	for v in [quarrier, farmer, fisher]:
		v.rations = Balance.RATION_MEALS  # Pockets full: every catch reaches the store.
	await tree.process_frame
	_simulate([quarrier, farmer, fisher], 60.0)
	check(settlement.stock.stone > 0, "stone reached the store")
	check(settlement.stock.food >= Balance.FARM_LOAD + Balance.FISH_LOAD, "food came from both field and sea (%d)" % settlement.stock.food)


func test_one_woodcutter_per_tree() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	_tree_at(Vector3(15, 5, 0))
	_tree_at(Vector3(15, 5, 12))
	await tree.process_frame
	var a := settlement.spawn_villager(Vector3(5, 5, 0), Jobs.Job.WOODCUTTER, "Agnes")
	var b := settlement.spawn_villager(Vector3(5, 5, 2), Jobs.Job.WOODCUTTER, "Bram")
	await tree.process_frame
	_simulate([a, b], 1.0)
	check(a.work_target != null and b.work_target != null, "both found a tree")
	check(a.work_target != b.work_target, "they picked different trees")


func test_gentle_drop_assigns_job() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var tree_prop := _tree_at(Vector3(20, 5, -10))
	await tree.process_frame
	var v := settlement.spawn_villager(Vector3(0, 5, 6), Jobs.Job.NONE, "Peg")
	await tree.process_frame
	v.grab()
	v.follow(Vector3(18, 15, -9))
	var job := Jobs.assign_from_drop(v, Vector3(18.5, 5, -9.5))
	v.drop_at(Vector3(18.5, 5, -9.5))
	check(job == Jobs.Job.WOODCUTTER, "dropped by a tree, she becomes a woodcutter")
	_simulate([v], 1.0)
	check(v.is_alive(), "a gentle drop is survivable")
	check(v.work_target == tree_prop, "she works the tree she was dropped by")


func test_drop_in_deep_sea_drowns() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var v := settlement.spawn_villager(Vector3(0, 5, 6), Jobs.Job.NONE, "Ned")
	await tree.process_frame
	v.grab()
	v.drop_at(Vector3(0, 0, 58))
	_simulate([v], 1.0)
	check(not v.is_alive() and v.cause_of_death == "drowned", "dropped in the deep sea, he drowns")
	check(settlement.living_count() == 0, "the dead are no longer counted")


func test_hard_landing_kills() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var v := settlement.spawn_villager(Vector3(0, 5, 10), Jobs.Job.NONE, "Wat")
	await tree.process_frame
	v.grab()
	v.follow(Vector3(0, 30, 10))
	await physics_frames(2)
	v.release(Vector3(0, -25, 0))
	await physics_frames(60)
	check(not v.is_alive() and v.cause_of_death == "splat", "thrown at the ground, he dies (state %d)" % v.state)


func test_soft_throw_survives() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var v := settlement.spawn_villager(Vector3(0, 5, 10), Jobs.Job.NONE, "Kit")
	await tree.process_frame
	v.grab()
	v.follow(Vector3(0, 7.5, 10))
	await physics_frames(2)
	v.release(Vector3(3, 1, 0))
	await physics_frames(240)
	check(v.is_alive(), "a short toss is survivable")
	check(v.state != Villager.State.AIRBORNE, "and she gets back up (state %d)" % v.state)


func test_thrown_boulder_crushes_villager() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var v := settlement.spawn_villager(Vector3(10, 5, 10), Jobs.Job.NONE, "Silas")
	v.set_physics_process(false)  # Stand still for the shot.
	var boulder := Boulder.new()
	boulder.radius = 1.0
	boulder.position = Vector3(-4, 6.5, 10)
	add(boulder)
	await physics_frames(2)
	boulder.grab()
	boulder.follow(Vector3(-4, 7.5, 10))
	await physics_frames(1)
	boulder.release(Vector3(30, 3, 0))  # A little lift so it doesn't skid along the ground first.
	await physics_frames(40)
	check(not v.is_alive() and v.cause_of_death == "crushed", "the boulder flattens him")


func test_storehouse_takes_hand_deliveries() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var tree_prop := _tree_at(Vector3(20, 5, 0))
	await physics_frames(2)
	var wood := tree_prop.wood
	tree_prop.grab()
	tree_prop.follow(Vector3(0, 14, 0))
	await physics_frames(2)
	tree_prop.release(Vector3.ZERO)
	await physics_frames(90)
	check(settlement.stock.wood == wood, "the uprooted tree became wood (%d of %d)" % [settlement.stock.wood, wood])


func test_command_hand_selects_and_orders() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var rig := GodCamera.new()
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	rig.add_child(cam)
	rig.terrain = w.terrain
	add(rig)
	var hand := CommandHand.new()
	hand.god_camera = rig
	hand.settlement = settlement
	add(hand)
	for k: int in 4:
		settlement.spawn_villager(Vector3(k * 2.0, 5, 6), Jobs.Job.NONE, "V%d" % k)
	await tree.process_frame
	rig.snap(Vector3(3, 5, 6), 0.0, 60.0, 40.0)
	await tree.process_frame
	hand.select_in_rect(rig.get_viewport().get_visible_rect())
	check(hand.selection.size() == 4, "a screen-wide box selects everyone (%d)" % hand.selection.size())
	var tree_prop := _tree_at(Vector3(20, 5, 20))
	hand.give_orders(tree_prop, tree_prop.global_position)
	var woodcutters := 0
	for v in hand.selection:
		if v.job == Jobs.Job.WOODCUTTER:
			woodcutters += 1
	check(woodcutters == 4, "ordering onto a tree makes woodcutters")
	hand.give_orders(null, Vector3(-20, 5, -20))
	check(hand.selection[0].state == Villager.State.MOVING, "ordering onto the ground makes them walk")
	hand.set_selection([])
	check(hand.selection.is_empty(), "the selection can be cleared")


func test_dropped_boulder_crushes_villager_below() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var v := settlement.spawn_villager(Vector3(10, 5, 10), Jobs.Job.NONE, "Silas")
	v.set_physics_process(false)  # Stand still underneath.
	var boulder := Boulder.new()
	boulder.radius = 1.0
	boulder.position = Vector3(10, 18, 10)
	add(boulder)
	await physics_frames(2)
	boulder.grab()
	boulder.follow(Vector3(10, 18, 10))
	await physics_frames(2)
	boulder.drop_at(Vector3(10, 5, 10))
	await physics_frames(90)
	check(not v.is_alive() and v.cause_of_death == "crushed", "a rock dropped from height still crushes (state %d)" % v.state)


func test_walkers_step_around_each_other() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var a := s.spawn_villager(Vector3(-12, 5, 20), Jobs.Job.NONE, "Abeko")
	var b := s.spawn_villager(Vector3(12, 5, 20), Jobs.Job.NONE, "Ndali")
	await tree.process_frame
	for v in [a, b]:
		v.hunger = -1000.0
		v.set_physics_process(false)
	a.order_move(Vector3(12, 5, 20))
	b.order_move(Vector3(-12, 5, 20))
	var closest := INF
	var a_there := false
	var b_there := false
	for _k: int in 300:
		Crowd.forget()
		for v in [a, b]:
			v.tick(0.05)
		closest = minf(closest, a._flat(a.global_position, b.global_position))
		a_there = a_there or a._flat(a.global_position, Vector3(12, 5, 20)) < 1.0
		b_there = b_there or b._flat(b.global_position, Vector3(-12, 5, 20)) < 1.0
	check(closest > 0.6, "two people walking head-on pass each other, not through (closest %.2f m)" % closest)
	check(a_there and b_there, "and both get where they were going")
