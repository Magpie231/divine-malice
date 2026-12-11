extends TestCase
## The call to arms: recruits walk to the barracks unarmed and are handed
## their arms there; the button calls up the nearest idle grown man; the
## undead of either sex can serve.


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
			terrain.heights[j * 65 + i] = 5.0 if absf(p.x) < 60.0 and absf(p.y) < 60.0 else -10.0
	add(terrain)
	var player := Settlement.new()
	player.terrain = terrain
	player.set_physics_process(false)
	add(player)
	Settlement.player = player
	player.build_storehouse(Vector3(-45, 5, 0))
	var barracks := player.build_now(BuildingDefs.Kind.BARRACKS, Vector3(-10, 5, 20)) as Barracks
	var hand := CommandHand.new()
	hand.settlement = player
	add(hand)
	return {"terrain": terrain, "player": player, "barracks": barracks, "hand": hand}


func _person(settlement: Settlement, at: Vector3, villager_name: String, female := 0) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name, false, female)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _run(people: Array, seconds: float, step := 0.1) -> void:
	var t := 0.0
	while t < seconds:
		for v: Villager in people:
			if is_instance_valid(v) and v.is_alive():
				v.tick(step)
		t += step


func test_recruits_walk_to_the_barracks_before_they_are_armed() -> void:
	var w := _world()
	var barracks: Barracks = w.barracks
	var v := _person(w.player, Vector3(-40, 5, -20), "Kofi")
	await tree.process_frame
	Jobs.give_order(v, barracks, barracks.global_position)
	check(v.job == Jobs.Job.SOLDIER and v.recruit, "ordered to the barracks, he sets off as a recruit")
	check(not v.is_armed_soldier(), "unarmed")
	check(not v.raid(Vector3(40, 5, 0)), "a recruit can't be sent raiding")
	_run([v], 30.0)
	check(v.work_target == barracks and v.state == Villager.State.WORKING, "he reaches the barracks")
	check(not v.recruit and v.is_armed_soldier() and v.arms == Jobs.Arms.SPEAR, "and is handed a spear there")
	Jobs.give_order(v, barracks, barracks.global_position)
	check(not v.recruit, "sent back to his own barracks, he keeps his spear")


func test_the_call_to_arms_calls_up_the_nearest_idle_man() -> void:
	var w := _world()
	var hand: CommandHand = w.hand
	var barracks: Barracks = w.barracks
	var far := _person(w.player, Vector3(-50, 5, -40), "Far")
	var near := _person(w.player, Vector3(-12, 5, 10), "Near")
	var woman := _person(w.player, Vector3(-10, 5, 12), "Ama", 1)
	var child := w.player.spawn_villager(Vector3(-10, 5, 14), Jobs.Job.NONE, "Tiny", true, 0) as Villager
	child.set_physics_process(false)
	await tree.process_frame
	check(hand.recruitable().size() == 2, "two idle grown men can be called (%d)" % hand.recruitable().size())
	var called := hand.call_to_arms()
	check(called == near, "the nearer man is called")
	check(near.job == Jobs.Job.SOLDIER and near.recruit and near.work_target == barracks, "and sent to the barracks")
	check(woman.job == Jobs.Job.NONE and child.job == Jobs.Job.NONE, "never a woman or a child")
	check(hand.call_to_arms() == far, "then the next")
	check(hand.call_to_arms() == null, "then nobody")


func test_the_undead_of_either_sex_can_soldier() -> void:
	var w := _world()
	var barracks: Barracks = w.barracks
	var ama := _person(w.player, Vector3(-12, 5, 10), "Ama", 1)
	await tree.process_frame
	check(not Jobs.can_take(ama, Jobs.Job.SOLDIER), "a living woman is turned away")
	ama.die("plague")
	ama.rise()
	check(ama.undead and ama.is_alive(), "raised")
	check(Jobs.can_take(ama, Jobs.Job.SOLDIER), "the dead serve whatever they were")
	check((w.hand as CommandHand).call_to_arms() == ama, "the call to arms calls her up")
	_run([ama], 30.0)
	check(ama.is_armed_soldier() and ama.work_target == barracks, "armed at the barracks")


func test_a_no_barracks_call_does_nothing() -> void:
	var terrain := Terrain.new()
	add(terrain)
	var player := Settlement.new()
	player.terrain = terrain
	player.set_physics_process(false)
	add(player)
	var hand := CommandHand.new()
	hand.settlement = player
	add(hand)
	var v := _person(player, Vector3(0, 5, 0), "Kofi")
	await tree.process_frame
	check(hand.call_to_arms() == null and v.job == Jobs.Job.NONE, "with no barracks nobody goes")
