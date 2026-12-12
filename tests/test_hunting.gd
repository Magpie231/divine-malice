extends TestCase
## Roadmap 80, the first part: the hunting lodge and its hunters. They
## walk out, creep up, throw and carry the kill home; wolves only in
## threes; they stand against wolves, bears and raiders.


## A flat island at 5 m with the player's store in a corner and a lodge.
func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 80
	terrain.cell_size = 2.0
	terrain.verts_per_side = 81
	terrain.half_extent = 80.0
	terrain.heights.resize(81 * 81)
	terrain.heights.fill(5.0)
	add(terrain)
	terrain.build()
	var player := Settlement.new()
	player.terrain = terrain
	add(player)
	player.set_physics_process(false)
	Settlement.player = player
	player.build_storehouse(Vector3(-70, 5, -70))
	var wildlife := Wildlife.new()
	wildlife.terrain = terrain
	wildlife.props = add(Node3D.new())
	add(wildlife)
	wildlife.set_physics_process(false)
	var lodge := player.build_now(BuildingDefs.Kind.LODGE, Vector3(-40, 5, -40)) as HuntingLodge
	return {"terrain": terrain, "player": player, "wildlife": wildlife, "lodge": lodge}


func _hunter(w: Dictionary, at: Vector3, hunter_name: String) -> Villager:
	var v: Villager = (w.player as Settlement).spawn_villager(at, Jobs.Job.NONE, hunter_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	var lodge: HuntingLodge = w.lodge
	v.set_job(Jobs.Job.HUNTER, lodge.global_position, lodge)
	return v


func _home(w: Dictionary, kind: CritterHome.Kind, at: Vector3, count: int) -> CritterHome:
	var wildlife: Wildlife = w.wildlife
	var home := wildlife.add_home(kind, at)
	for _k: int in count:
		wildlife.spawn_critter(home).set_physics_process(false)
	return home


func test_the_lodge_is_built_and_makes_hunters() -> void:
	var w := _world()
	var lodge: HuntingLodge = w.lodge
	check(lodge != null and lodge.is_in_group("hunting_lodges"), "the lodge stands")
	check(Jobs.job_for(lodge, lodge.global_position, false, w.terrain) == Jobs.Job.HUNTER, "dropping someone on it makes a hunter")
	check(BuildingDefs.MENU.has(BuildingDefs.Kind.LODGE), "it is in the build menu")
	check(SaveGame._type_of(lodge) == "hunting_lodge", "and it is saved")


func test_a_hunter_brings_home_a_rabbit() -> void:
	var w := _world()
	var player: Settlement = w.player
	var lodge: HuntingLodge = w.lodge
	var warren := _home(w, CritterHome.Kind.WARREN, Vector3(-5, 5, -40), 1)
	await tree.process_frame
	var rabbit := warren.living()[0]
	var hunter := _hunter(w, lodge.deposit_point(Vector3(0, 5, -40)), "Kofi")
	var food0: int = player.stock.get("food", 0)
	var slung := false
	var crept := false
	var t := 0.0
	while t < 240.0 and player.stock.get("food", 0) == food0:
		hunter.tick(0.1)
		if is_instance_valid(rabbit) and rabbit.is_alive():
			rabbit.tick(0.1)
		slung = slung or hunter.model().carry_kind() == "carcass"
		crept = crept or hunter.is_stalking()
		t += 0.1
	check(crept, "they creep up on it")
	check(slung, "and carry the kill slung over their shoulders")
	check(player.stock.get("food", 0) == food0 + Balance.HUNT_FOOD.rabbit, "a rabbit brings in %d food (%d, after %.0f s)" % [Balance.HUNT_FOOD.rabbit, player.stock.get("food", 0) - food0, t])
	check(not is_instance_valid(rabbit) or rabbit.is_queued_for_deletion(), "the rabbit is gone from the world")
	check(lodge.hung == 1, "a strip of meat goes up on the frame")


func test_wolves_are_hunted_only_in_threes() -> void:
	var w := _world()
	var lodge: HuntingLodge = w.lodge
	var lair := _home(w, CritterHome.Kind.LAIR, Vector3(-10, 5, -10), 1)
	await tree.process_frame
	var wolf := lair.living()[0]
	var first := _hunter(w, lodge.deposit_point(Vector3(0, 5, 0)), "Ama")
	check(lodge.quarry_for(first) == null, "one hunter leaves a wolf alone")
	var second := _hunter(w, lodge.deposit_point(Vector3(0, 5, 10)), "Yaw")
	check(lodge.quarry_for(first) == null, "so do two")
	var third := _hunter(w, lodge.deposit_point(Vector3(10, 5, 0)), "Esi")
	first.quarry = lodge.quarry_for(first)
	check(first.quarry == wolf, "three go after it")
	check(lodge.quarry_for(second) == wolf and lodge.quarry_for(third) == wolf, "together")
	second.quarry = wolf
	third.quarry = wolf
	var fourth := _hunter(w, lodge.deposit_point(Vector3(0, 5, -10)), "Kojo")
	check(lodge.quarry_for(fourth) != wolf, "and a fourth needn't join them")


func test_wild_goats_are_quarry_and_penned_ones_are_not() -> void:
	var w := _world()
	var lodge: HuntingLodge = w.lodge
	var goat := Goat.new()
	goat.terrain = w.terrain
	(w.wildlife.props as Node3D).add_child(goat)
	goat.global_position = Vector3(-20, 5, -40)
	goat.set_physics_process(false)
	await tree.process_frame
	var hunter := _hunter(w, lodge.deposit_point(Vector3(0, 5, -40)), "Kwame")
	check(lodge.quarry_for(hunter) == goat, "a wild goat is quarry")
	check(HuntingLodge.food_of(goat) == Balance.HUNT_FOOD.goat, "worth %d food" % Balance.HUNT_FOOD.goat)
	goat.pen = GoatPen.new()
	check(not HuntingLodge.is_quarry(goat), "a penned one is the village's, not the hunters'")
	goat.pen.free()
	goat.pen = null


func test_a_creeping_hunter_gets_closer_to_a_fox() -> void:
	var w := _world()
	var lodge: HuntingLodge = w.lodge
	var den := _home(w, CritterHome.Kind.DEN, Vector3(0, 5, 0), 1)
	await tree.process_frame
	var fox := den.living()[0]
	var hunter := _hunter(w, fox.global_position + Vector3(10, 0, 0), "Abena")
	check(fox._person_near(Balance.FOX_SHY) == hunter, "a hunter walking up at 10 m is seen")
	hunter.state = Villager.State.WORKING
	hunter.quarry = fox
	hunter.model().sneaking = true
	check(hunter.is_stalking(), "creeping")
	check(fox._person_near(Balance.FOX_SHY) == null, "creeping, they are not")
	check(lodge != null, "")


func test_hunters_stand_and_fight() -> void:
	var w := _world()
	var lodge: HuntingLodge = w.lodge
	var hunter := _hunter(w, lodge.deposit_point(Vector3(0, 5, 0)), "Nana")
	check(hunter.stands_and_fights(), "a hunter stands against a bear or a wolf")
	var rival := Settlement.new()
	rival.terrain = w.terrain
	rival.good = true
	add(rival)
	rival.set_physics_process(false)
	var raider := rival.spawn_villager(lodge.global_position + Vector3(8, 0, 8), Jobs.Job.NONE, "Raider")
	raider.set_physics_process(false)
	raider.set_job(Jobs.Job.SOLDIER, raider.global_position)
	raider.arm_with(Jobs.Arms.SPEAR)
	var intruders: Array[Villager] = [raider]
	var sent := (w.player as Settlement).call_to_arms(intruders)
	check(sent == 1 and hunter.is_defending(), "raiders on the village's land find the hunters fighting back")
	hunter._end_raid()
	check(hunter.job == Jobs.Job.HUNTER, "and afterwards they go back to hunting")
	check(not hunter.is_raiding(), "not raiding")


func test_the_meat_frame_is_saved() -> void:
	var w := _world()
	var lodge: HuntingLodge = w.lodge
	lodge.took_kill()
	lodge.took_kill()
	var save_script: Variant = load("res://scripts/sim/save_game.gd")
	var data: Dictionary = save_script._capture_village(w.player, func(n: Node) -> int: return n.get_instance_id())
	var entry: Dictionary = {}
	for b: Dictionary in data.buildings:
		if b.type == "hunting_lodge":
			entry = b
	check(entry.get("hung", -1) == 2, "the frame is written down")
	var made: HuntingLodge = save_script._make_building(w.player, entry)
	check(made != null and made.hung == 2, "and two strips of meat still hang after a load")


func test_a_hungry_village_sends_its_idle_hunting() -> void:
	var w := _world()
	var player: Settlement = w.player
	for k: int in 6:
		var v := player.spawn_villager(Vector3(-60 + k, 5, -60), Jobs.Job.NONE, "Idle%d" % k)
		v.set_physics_process(false)
	player.stock["food"] = 0
	player.stock["wood"] = 999
	player.stock["stone"] = 999
	var want := VillageLife.pick_work(player)
	check(want.get("job", -1) == Jobs.Job.HUNTER and want.get("site") == w.lodge, "with no fields to work, the hungry go to the lodge (%s)" % [want])
