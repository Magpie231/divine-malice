extends TestCase
## The great miracles that need a ritual ring: Open the Graves and Bloodlust.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 64
	terrain.cell_size = 2.0
	terrain.verts_per_side = 65
	terrain.half_extent = 64.0
	terrain.heights.resize(65 * 65)
	terrain.heights.fill(5.0)
	add(terrain)
	var player := Settlement.new()
	player.terrain = terrain
	player.set_physics_process(false)
	add(player)
	Settlement.player = player
	player.build_storehouse(Vector3(-30, 5, 0))
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	rival.set_physics_process(false)
	add(rival)
	rival.build_storehouse(Vector3(40, 5, 0))
	var god := GoodGod.new()
	god.settlement = rival
	god.set_physics_process(false)
	add(god)
	return {"terrain": terrain, "player": player, "rival": rival, "god": god}


func _person(settlement: Settlement, at: Vector3, villager_name: String, female := 0) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name, false, female)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _grave(at: Vector3, buried: String, age: float, risable := true) -> Grave:
	var g := Grave.new()
	g.buried_name = buried
	g.risable = risable
	g.position = at
	add(g)
	g._age = age
	return g


func test_open_the_graves_empties_old_graves_too() -> void:
	var w := _world()
	var player: Settlement = w.player
	var fresh := _grave(Vector3(0, 5, 0), "Fresh", 10.0)
	var old := _grave(Vector3(6, 5, 0), "Old", Balance.GRAVE_FRESH_TIME + 200.0)
	var burnt := _grave(Vector3(0, 5, 6), "Ash", 10.0, false)
	var far := _grave(Vector3(0, 5, Balance.OPEN_GRAVES_RADIUS + 10.0), "Far", 10.0)
	await tree.process_frame
	check(not old.can_rise(), "Raise the Dead can't reach an old grave")
	var before := player.undead_count()
	check(MiracleEffects.open_graves(tree.root, Vector3.ZERO) == 2, "Open the Graves opens the fresh and the old")
	check(player.undead_count() == before + 2, "their dead work for the god")
	check(fresh.is_queued_for_deletion() and old.is_queued_for_deletion(), "the graves are empty")
	check(not burnt.is_queued_for_deletion(), "ashes stay in the ground")
	check(not far.is_queued_for_deletion(), "a grave beyond its reach stays shut")


func test_ritual_bodies_do_not_rise() -> void:
	var w := _world()
	var player: Settlement = w.player
	var v := _person(player, Vector3(0, 5, 0), "Given")
	await tree.process_frame
	v.die("ritual")
	check(not v.can_rise(), "a soul taken by a great miracle doesn't come back")


func test_bloodlust_frenzies_nearby_soldiers() -> void:
	var w := _world()
	var player: Settlement = w.player
	var near := _person(player, Vector3(0, 5, 0), "Near")
	near.set_job(Jobs.Job.SOLDIER, Vector3(0, 5, 0))
	var far := _person(player, Vector3(0, 5, Balance.BLOODLUST_RADIUS + 10.0), "Far")
	far.set_job(Jobs.Job.SOLDIER, Vector3(0, 5, 0))
	var farmer := _person(player, Vector3(2, 5, 0), "Farmer")
	await tree.process_frame
	check(MiracleEffects.bloodlust(tree.root, player, Vector3.ZERO) == 1, "one soldier in reach")
	check(near.is_frenzied() and not far.is_frenzied() and not farmer.is_frenzied(), "only soldiers in reach go red")
	near.fear = 0.8
	near.tick(1.0)
	check(near.fear == 0.0, "nothing frightens them")
	near.tick(Balance.BLOODLUST_TIME)
	check(not near.is_frenzied(), "it wears off")


func test_bloodlust_blows_go_past_the_good_gods_shield() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	rival.add_belief(Balance.GOOD_BELIEF_MAX)
	var shielded := 0
	var killed := 0
	for k: int in 40:
		var soldier := _person(player, Vector3(30, 5, k), "Soldier%d" % k)
		soldier.set_job(Jobs.Job.SOLDIER, Vector3(30, 5, 0))
		soldier.frenzy(Balance.BLOODLUST_TIME)
		var foe := _person(rival, Vector3(31, 5, k), "Foe%d" % k)
		await tree.process_frame
		var belief := rival.belief
		soldier._strike(foe)
		if not foe.is_alive():
			killed += 1
		if rival.belief < belief:
			shielded += 1
	check(shielded == 0, "the good god never gets to shield against them")
	check(killed >= 34, "and with twice the chance, nearly every blow kills (%d of 40)" % killed)
