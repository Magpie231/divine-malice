extends TestCase
## Barracks, soldiers, raids, shields and fleeing.


## Flat ground at 5 m, 120 m across. The player's store at (-45, 0) and
## the good village's at (45, 0), with a barracks for the player.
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
	var site := player.place_site(BuildingDefs.Kind.BARRACKS, Vector3(-30, 5, -20))
	var barracks := BuildingDefs.create(BuildingDefs.Kind.BARRACKS, terrain) as Barracks
	site.completed.emit(site, barracks)
	site.queue_free()
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Mercy Point"
	rival.terrain = terrain
	rival.set_physics_process(false)
	add(rival)
	rival.build_storehouse(Vector3(45, 5, 0))
	var god := GoodGod.new()
	god.settlement = rival
	god.set_physics_process(false)
	add(god)
	return {"terrain": terrain, "player": player, "rival": rival, "god": god, "barracks": barracks}


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _run(people: Array, seconds: float, step := 0.1) -> void:
	var t := 0.0
	while t < seconds:
		for v: Villager in people:
			if is_instance_valid(v) and v.is_alive() and not v.is_held:
				v.tick(step)
		t += step


func test_the_barracks_trains_soldiers() -> void:
	var w := _world()
	var player: Settlement = w.player
	var barracks: Barracks = w.barracks
	var v := _person(player, Vector3(-30, 5, -5), "Recruit")
	await tree.process_frame
	check(BuildingDefs.MENU.has(BuildingDefs.Kind.BARRACKS), "the barracks is in the build menu")
	check(player.buildings.has(barracks) and Settlement.owner_of(barracks) == player, "the player has a barracks")
	check(Jobs.give_order(v, barracks, barracks.global_position) == Jobs.Job.SOLDIER, "an order on it makes a soldier")
	_run([v], 15.0)
	check(v.state == Villager.State.WORKING and v.work_target == barracks, "who drills in the yard")
	var child := player.spawn_villager(Vector3(-30, 5, -4), Jobs.Job.NONE, "Tot", true)
	check(Jobs.give_order(child, barracks, barracks.global_position) == Jobs.Job.NONE, "children can't be soldiers")


func test_soldiers_raid_a_village() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var soldier := _person(player, Vector3(20, 5, 0), "Brute")
	var victim := _person(rival, Vector3(40, 5, 3), "Victim")
	var home := _person(player, Vector3(38, 5, 3), "Bystander")
	var onlooker := _person(rival, Vector3(40, 5, 36), "Onlooker")  # Just outside the raid.
	player.build_house(Vector3(20, 5, -30))  # The player's influence reaches the raid.
	await tree.process_frame
	soldier.set_job(Jobs.Job.SOLDIER, Vector3(-30, 5, -20))
	check(Settlement.hostile_at(tree, Vector3(40, 5, 0)) == rival, "the good village's ground is hostile")
	check(Settlement.hostile_at(tree, Vector3(-40, 5, 0)) == null, "the player's is not")
	check(soldier.raid(Vector3(42, 5, 0)) and soldier.is_raiding(), "a soldier can be sent on a raid")
	check(not home.raid(Vector3(42, 5, 0)), "but not an ordinary follower")
	_run([soldier], 30.0)
	check(not victim.is_alive() and victim.cause_of_death == "slain", "the soldier kills the good villager")
	check(home.is_alive(), "and leaves the player's own people alone")
	check(rival.awe > 0.0 and onlooker.fear > 0.0, "the killing awes the village")
	_run([soldier], Balance.RAID_GIVE_UP + 30.0)
	check(not soldier.is_raiding() and soldier.job == Jobs.Job.SOLDIER, "with nobody left, the soldier goes home")


func test_the_good_god_shields_its_people() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var soldier := _person(player, Vector3(38, 5, 0), "Brute")
	var victim := _person(rival, Vector3(40, 5, 0), "Lucky")
	await tree.process_frame
	soldier.set_job(Jobs.Job.SOLDIER, Vector3(-30, 5, -20))
	rival.belief = Balance.SHIELD_COST * 3.0
	soldier.raid(Vector3(40, 5, 0))
	var blocked := 0
	for _k: int in 60:
		_run([soldier], 1.0)
		if not victim.is_alive():
			break
	check(rival.belief < Balance.SHIELD_COST, "the good god spends its belief turning blows aside (%.0f left)" % rival.belief)
	check(not victim.is_alive(), "until it can't")


func test_good_villagers_run_from_raiders() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	var soldier := _person(player, Vector3(30, 5, 0), "Brute")
	var farmer := _person(rival, Vector3(36, 5, 0), "Runner")
	var far := _person(rival, Vector3(50, 5, 30), "Far")
	await tree.process_frame
	farmer.set_job(Jobs.Job.FARMER, Vector3(40, 5, 0))
	soldier.set_job(Jobs.Job.SOLDIER, Vector3(-30, 5, -20))
	soldier.raid(Vector3(40, 5, 0))
	check(god.scatter_from_raiders() == 1, "the one near the raider runs")
	check(farmer.state == Villager.State.MOVING and farmer.job == Jobs.Job.FARMER, "keeping their job")
	check(Vector2(farmer.destination().x - 30.0, farmer.destination().z).length() > 14.0, "away from the soldier")
	check(far.state != Villager.State.MOVING or far.job == Jobs.Job.NONE, "the far one doesn't")


func test_a_soldier_set_down_among_the_enemy_raids() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var soldier := _person(player, Vector3(-30, 5, 0), "Dropped")
	var victim := _person(rival, Vector3(44, 5, 6), "Victim")
	await tree.process_frame
	soldier.set_job(Jobs.Job.SOLDIER, Vector3(-30, 5, -20))
	soldier.grab()
	soldier.follow(Vector3(40, 13, 0))
	check(Jobs.assign_from_drop(soldier, Vector3(40, 5, 0)) == Jobs.Job.SOLDIER, "dropped in the good village, still a soldier")
	soldier.drop_at(Vector3(40, 5, 0))
	_run([soldier], 1.0)
	check(soldier.is_raiding(), "and raiding as soon as they land")
	_run([soldier], 30.0)
	check(not victim.is_alive(), "with the usual result")


func test_a_raid_can_empty_a_village() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var soldiers: Array = []
	for k: int in 3:
		var s := _person(player, Vector3(30, 5, k * 2.0), "Soldier%d" % k)
		soldiers.append(s)
	var people: Array = []
	for k: int in 4:
		people.append(_person(rival, Vector3(42 + k, 5, 4), "Kind%d" % k))
	await tree.process_frame
	for s: Villager in soldiers:
		s.set_job(Jobs.Job.SOLDIER, Vector3(-30, 5, -20))
		s.raid(Vector3(44, 5, 2))
	_run(soldiers, 60.0)
	check(rival.villagers.is_empty(), "the soldiers kill everyone (%d left)" % rival.villagers.size())
	rival.simulate_life(0.1)
	check(rival.is_converted and player.stores.size() == 2, "and the empty village is the player's")


func test_nobody_hides_at_the_edge_of_their_village() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var soldier := _person(player, Vector3(30, 5, 0), "Thorough")
	var hider := _person(rival, Vector3(45, 5, 40), "Hider")  # 40 m from the raid point.
	await tree.process_frame
	soldier.set_job(Jobs.Job.SOLDIER, Vector3(-30, 5, -20))
	check(rival.in_influence(hider.global_position), "the hider is still on their village's land")
	soldier.raid(Vector3(42, 5, 0))
	_run([soldier, hider], 60.0)
	check(not hider.is_alive(), "the raiders find them anyway")
