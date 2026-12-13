extends TestCase
## A grown good village sends settlers out to found a daughter village
## further off, nearer the evil village (Magpie, 2026-12-13).


## Flat ground at 5 m, 400 m across: the player's store at (-150, 0) and
## the good village's at (100, 0), with a god looking after it.
func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 100
	terrain.cell_size = 4.0
	terrain.verts_per_side = 101
	terrain.half_extent = 200.0
	terrain.heights.resize(101 * 101)
	for j: int in 101:
		for i: int in 101:
			var p := Vector2(i * 4.0 - 200.0, j * 4.0 - 200.0)
			terrain.heights[j * 101 + i] = 5.0 if absf(p.x) < 190.0 and absf(p.y) < 190.0 else -10.0
	add(terrain)
	var player := Settlement.new()
	player.terrain = terrain
	player.set_physics_process(false)
	add(player)
	Settlement.player = player
	player.build_storehouse(Vector3(-150, 5, 0))
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	add(rival)
	rival.set_physics_process(false)
	rival.build_storehouse(Vector3(100, 5, 0))
	var god := GoodGod.new()
	god.settlement = rival
	add(god)
	god.set_physics_process(false)
	return {"terrain": terrain, "player": player, "rival": rival, "god": god}


func _people(rival: Settlement, count: int) -> Array[Villager]:
	var made: Array[Villager] = []
	for k: int in count:
		var v := rival.spawn_villager(Vector3(100 - 6 + k % 8 * 1.5, 5, 6 + k / 8 * 1.5), Jobs.Job.FISHER, "Person%d" % k, false, k % 2)
		v.hunger = -1000.0
		v.set_physics_process(false)
		made.append(v)
	return made


## A village ready to send settlers, with a founder that records the call.
func _ready_village(w: Dictionary, founded: Array) -> void:
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	_people(rival, Balance.GOOD_EXPAND_PEOPLE + 4)
	rival.add_resource("food", 1000)
	rival.belief = 200.0
	god.expand_cooldown = 0.0
	GoodGod.daughter_founder = func(mother: Settlement, spot: Vector3, people: Array) -> Settlement:
		founded.append([mother, spot, people.duplicate()])
		var village := Settlement.new()
		village.good = true
		village.village_name = "Ndolu"
		village.terrain = w.terrain
		add(village)
		village.set_physics_process(false)
		for v: Villager in people:
			village.adopt(v)
		return village


func cleanup() -> void:
	GoodGod.daughter_founder = Callable()
	super()


func test_a_small_village_sends_nobody() -> void:
	var w := _world()
	var founded := []
	_ready_village(w, founded)
	var god: GoodGod = w.god
	var rival: Settlement = w.rival
	for v in rival.villagers.slice(0, 10):
		v.die("test")
	await tree.process_frame
	check(not god.can_expand(), "a village under %d people stays together" % Balance.GOOD_EXPAND_PEOPLE)
	check(god.send_settlers().is_empty(), "and sends nobody")


func test_settlers_set_out_towards_the_evil_village() -> void:
	var w := _world()
	var founded := []
	_ready_village(w, founded)
	var god: GoodGod = w.god
	var rival: Settlement = w.rival
	await tree.process_frame
	check(god.can_expand(), "a big, fed, peaceful village is ready to expand")
	var food_before: int = rival.stock.food
	var party := god.send_settlers()
	check(party.size() == Balance.GOOD_SETTLERS, "it sends %d settlers (%d)" % [Balance.GOOD_SETTLERS, party.size()])
	check(party.filter(func(v: Villager) -> bool: return v.female).size() == Balance.GOOD_SETTLERS / 2, "men and women alike")
	check(party.all(func(v: Villager) -> bool: return v.settler and not v.has_home()), "who give up their homes")
	var spot := god.settler_spot
	var d := Vector2(spot.x - 100.0, spot.z).length()
	check(d >= Balance.GOOD_EXPAND_NEAR - 1.0 and d <= Balance.GOOD_EXPAND_FAR + 1.0, "to a spot a fair walk off (%.0f m)" % d)
	check(spot.x < 100.0, "on the side facing the evil village (%s)" % spot)
	check(rival.stock.food == food_before - Balance.GOOD_EXPAND_FOOD_COST, "the village pays food for it")
	check(not god.can_expand(), "one party at a time")
	god.put_idle_to_work()
	check(party.all(func(v: Villager) -> bool: return v.job == Jobs.Job.NONE), "and nobody sets them other work on the way")


func test_settlers_who_arrive_found_a_village() -> void:
	var w := _world()
	var founded := []
	_ready_village(w, founded)
	var god: GoodGod = w.god
	await tree.process_frame
	var party := god.send_settlers()
	check(not party.is_empty(), "settlers set out")
	check(god._tend_settlers(1.0) == null, "nothing is founded while they walk")
	for k: int in party.size():
		party[k].global_position = GoodGod._settler_place(god.settler_spot, k)
	var daughter := god._tend_settlers(1.0)
	check(daughter != null and founded.size() == 1, "once they arrive, the village is founded")
	check(god.daughters == 1 and god.settlers.is_empty(), "the mother counts a daughter")
	check(party.all(func(v: Villager) -> bool: return not v.settler and v.settlement == daughter), "and the settlers belong to it")
	check(god.expand_cooldown > 0.0, "and waits before sending more")


func test_too_few_settlers_give_up_and_go_home() -> void:
	var w := _world()
	var founded := []
	_ready_village(w, founded)
	var god: GoodGod = w.god
	var rival: Settlement = w.rival
	await tree.process_frame
	var party := god.send_settlers()
	for k: int in party.size() - Balance.GOOD_SETTLERS_KEEP + 1:
		party[k].die("test")
	god._tend_settlers(1.0)
	check(god.settlers.is_empty() and founded.is_empty(), "with too few left they found nothing")
	check(party.all(func(v: Villager) -> bool: return not v.settler), "and are settlers no more")
	check(party.filter(func(v: Villager) -> bool: return v.is_alive()).all(func(v: Villager) -> bool: return v.settlement == rival), "the living go home")


func test_settlers_of_a_converted_village_stop() -> void:
	var w := _world()
	var founded := []
	_ready_village(w, founded)
	var god: GoodGod = w.god
	var rival: Settlement = w.rival
	await tree.process_frame
	var party := god.send_settlers()
	rival.is_converted = true
	god.step(0.1)
	check(god.settlers.is_empty() and party.all(func(v: Villager) -> bool: return not v.settler), "a converted village calls off its settlers")


func test_the_game_founds_a_whole_daughter_village() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.set("hide_os_cursor", false)
	add(main)
	await physics_frames(5)
	main.get_node("Succession").set_physics_process(false)
	var olumbeni: Settlement = main.rival
	var god: GoodGod = main.good_god
	god.set_physics_process(false)
	var store := olumbeni.storehouse.global_position
	for k: int in Balance.GOOD_EXPAND_PEOPLE:
		var v := olumbeni.spawn_villager(store + Vector3(k % 5 - 2, 0, 5 + k / 5), Jobs.Job.FISHER, "Extra%d" % k, false, k % 2)
		v.hunger = -1000.0
	olumbeni.add_resource("food", 1000)
	olumbeni.belief = 200.0
	god.expand_cooldown = 0.0
	check(god.can_expand(), "Olumbeni, grown and fed, is ready to expand")
	var party := god.send_settlers()
	check(party.size() == Balance.GOOD_SETTLERS, "settlers set out (%d)" % party.size())
	if party.is_empty():
		return
	for k: int in party.size():
		var at := GoodGod._settler_place(god.settler_spot, k)
		at.y = main.terrain.height_at(at.x, at.z)
		party[k].global_position = at
	var daughter := god._tend_settlers(1.0)
	check(daughter != null, "and found a village")
	if daughter == null:
		return
	check(daughter.good and daughter.is_in_group("rivals"), "a good one, the player's rival")
	check(daughter.village_name != olumbeni.village_name and daughter.village_name != "", "with a name of its own (%s)" % daughter.village_name)
	check(daughter.storehouse != null and daughter.temple() != null, "a store and a shrine")
	check(daughter.houses().size() >= 1, "and a house")
	check(daughter.living_count() == party.size(), "peopled by the settlers (%d)" % daughter.living_count())
	check(party.any(func(v: Villager) -> bool: return v.job == Jobs.Job.WORSHIPPER), "one of them at prayer")
	var its_god: GoodGod = main.good_gods[-1]
	check(its_god.settlement == daughter and daughter.guardian == its_god, "watched over by a good god of its own")
	var data: Dictionary = load("res://scripts/sim/save_game.gd")._capture_good_god(god, func(_n: Node) -> int: return 0)
	check(int(data.daughters) == 1, "the mother's daughter is saved")
