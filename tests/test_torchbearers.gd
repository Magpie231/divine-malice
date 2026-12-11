extends TestCase
## Torchbearers: the brazier trains them, and on a raid they run at the
## raided village's buildings and fields and set them alight rather than
## fight, fighting poorly once nothing is left to burn. The evil god's alone.


## Flat ground at 5 m, 120 m across. The player's store at (-45, 0) with a
## brazier; the good village's store at (45, 0), with a house and a field.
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
	var fire := FireSystem.new()
	fire.set_physics_process(false)
	add(fire)
	var player := Settlement.new()
	player.terrain = terrain
	player.set_physics_process(false)
	add(player)
	Settlement.player = player
	player.build_storehouse(Vector3(-45, 5, 0))
	var brazier := player.build_now(BuildingDefs.Kind.BRAZIER, Vector3(-30, 5, -20)) as Brazier
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	rival.set_physics_process(false)
	add(rival)
	rival.build_storehouse(Vector3(45, 5, 0))
	var house := rival.build_house(Vector3(30, 5, -14))
	var field := rival.build_field(Vector3(48, 5, 22))
	return {"terrain": terrain, "fire": fire, "player": player, "rival": rival, "brazier": brazier, "house": house, "field": field}


func _person(settlement: Settlement, at: Vector3, villager_name: String, female := 0) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name, false, female)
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


func test_the_brazier_trains_torchbearers() -> void:
	var w := _world()
	var brazier: Brazier = w.brazier
	var v := _person(w.player, Vector3(-30, 5, -8), "Kofi")
	await tree.process_frame
	check(BuildingDefs.MENU.has(BuildingDefs.Kind.BRAZIER), "the brazier is in the build menu")
	check(Jobs.give_order(v, brazier, brazier.global_position) == Jobs.Job.SOLDIER, "an order on the brazier makes a soldier")
	check(v.arms == Jobs.Arms.TORCH and v.trade_name() == "Torchbearer", "a torchbearer")
	_run([v], 15.0)
	check(v.state == Villager.State.WORKING and v.work_target == brazier, "who waits round the fire")
	var woman := _person(w.player, Vector3(-30, 5, -9), "Ama", 1)
	check(Jobs.give_order(woman, brazier, brazier.global_position) == Jobs.Job.NONE, "women are turned away, as at the barracks")


func test_torchbearers_burn_the_village_they_raid() -> void:
	var w := _world()
	var fire: FireSystem = w.fire
	var rival: Settlement = w.rival
	var torcher := _person(w.player, Vector3(10, 5, 0), "Kofi")
	var bystander := _person(rival, Vector3(40, 5, 8), "Bystander")
	await tree.process_frame
	torcher.set_job(Jobs.Job.SOLDIER, (w.brazier as Node3D).global_position, w.brazier)
	torcher.set_recruit(false)  # Trained already.
	check(torcher.raid(Vector3(42, 5, 0)), "sent on a raid")
	var lit: Array = []
	var t := 0.0
	while t < 60.0 and lit.size() < 3:
		torcher.tick(0.1)
		for thing: Node3D in [w.house, w.field, rival.storehouse]:
			if not lit.has(thing) and fire.is_burning(thing):
				lit.append(thing)
		t += 0.1
	check(lit.has(w.house), "the house is set alight")
	check(lit.has(rival.storehouse), "and the storehouse")
	check(lit.has(w.field), "and the field (%d lit in %d s)" % [lit.size(), roundi(t)])
	check(lit[0] == w.house, "nearest first")
	check(bystander.is_alive(), "nobody was struck while there was something to burn")


func test_with_nothing_left_to_burn_they_fight_poorly() -> void:
	var w := _world()
	var fire: FireSystem = w.fire
	var rival: Settlement = w.rival
	for thing: Node3D in [w.house, w.field, rival.storehouse]:
		fire.ignite(thing)
	var torcher := _person(w.player, Vector3(30, 5, 0), "Kofi")
	var victim := _person(rival, Vector3(40, 5, 0), "Victim")
	await tree.process_frame
	torcher.set_job(Jobs.Job.SOLDIER, (w.brazier as Node3D).global_position, w.brazier)
	torcher.set_recruit(false)  # Trained already.
	torcher.raid(Vector3(42, 5, 0))
	var fear := victim.fear
	_run([torcher], 20.0)
	check(not victim.is_alive() or victim.fear > fear, "with everything burning they go for the people")
	check(Balance.TORCH_MELEE < 1.0, "though a torch is a poor weapon")


func test_good_gods_never_carry_torches() -> void:
	var w := _world()
	var god := GoodGod.new()
	god.settlement = w.rival
	god.archer_share = 0.5
	god.set_physics_process(false)
	add(god)
	await tree.process_frame
	for _k: int in 6:
		check(god.next_arms() != Jobs.Arms.TORCH, "the good god hands out spears and bows only")
