extends TestCase
## The good god's army: defenders trained from the village's adults, who
## stand guard and fight off armed intruders.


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
	# Processing comes back on when a node is ready; these tests step by hand.
	for node: Node in [player, rival, god]:
		node.set_physics_process(false)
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


func _armed(w: Dictionary, count: int) -> Array[Villager]:
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	god.set_physics_process(false)
	rival.add_resource("food", 200)
	rival.belief = 200.0
	for k: int in count + 3:
		_person(rival, Vector3(45 + k * 2, 5, 6), "Good%d" % k)
	var trained: Array[Villager] = []
	for _k: int in count:
		var d := god.train_defender()
		if d:
			trained.append(d)
	return trained


func test_the_good_god_trains_an_army() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	await tree.process_frame
	god.set_physics_process(false)
	for k: int in 8:
		_person(rival, Vector3(45 + k * 2, 5, 6), "Good%d" % k)
	var praying := _person(rival, Vector3(40, 5, 8), "Pious")
	praying.set_job(Jobs.Job.WORSHIPPER, Vector3(40, 5, 8))
	rival.belief = 0.0
	rival.add_resource("food", 200)
	check(god.train_defender() == null, "no belief, no army")
	rival.belief = 200.0
	var target := god.army_target()
	check(target >= 3, "a village of nine wants a few defenders (%d)" % target)
	for _k: int in 20:
		god.train_defender()
	check(god.defenders().size() == target, "it trains up to its target and stops (%d)" % god.defenders().size())
	check(praying.job == Jobs.Job.WORSHIPPER, "worshippers keep praying")
	check(rival.belief < 200.0, "and the army costs belief")


func test_no_army_while_food_runs_short() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	await tree.process_frame
	god.set_physics_process(false)
	for k: int in 6:
		_person(rival, Vector3(45 + k * 2, 5, 6), "Good%d" % k)
	rival.belief = 200.0
	check(god.train_defender() == null, "nobody is taken off the fields while the store is bare")


func test_defenders_go_for_soldiers_on_their_land_and_stand_their_ground() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	await tree.process_frame
	var guards := _armed(w, 3)
	check(guards.size() == 3, "three defenders (%d)" % guards.size())
	var visitor := _person(player, Vector3(40, 5, -6), "Visitor")
	check(god.call_to_arms() == 0, "an unarmed visitor raises no alarm")
	var raider := _person(player, Vector3(-30, 5, -20), "Spear")
	raider.set_job(Jobs.Job.SOLDIER, raider.global_position, w.barracks)
	check(god.call_to_arms() == 0, "soldiers at home are no business of theirs")
	raider.global_position = Vector3(36, 5, -4)
	var called := god.call_to_arms()
	check(called == 3, "a soldier on their land calls out every defender (%d; intruder %s; states %s)" % [called, raider.is_armed_intruder_in(rival), guards.map(func(g: Villager) -> String: return Villager.State.keys()[g.state])])
	for g in guards:
		check(g.is_defending(), "%s goes to fight" % g.villager_name)
	raider.raid(Vector3(45, 5, 0))
	god.scatter_from_raiders()
	for g in guards:
		check(g.is_defending(), "%s doesn't run" % g.villager_name)
	_run(guards, 0.5)
	for g in guards:
		check(g._foe == raider, "%s goes for the soldier, not the visitor" % g.villager_name)
	check(is_instance_valid(visitor) and visitor.is_alive(), "who is left alone")


func test_defenders_win_a_fair_fight_with_their_god_behind_them() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var guards := _armed(w, 3)
	var raiders: Array[Villager] = []
	for k: int in 3:
		var r := _person(player, Vector3(30, 5, -4 + k * 3), "Raider%d" % k)
		r.set_job(Jobs.Job.SOLDIER, r.global_position, w.barracks)
		r.raid(Vector3(45, 5, 0))
		raiders.append(r)
	var god: GoodGod = w.god
	god.call_to_arms()
	var everyone: Array = []
	everyone.append_array(guards)
	everyone.append_array(raiders)
	_run(everyone, 40.0)
	var raiders_left := raiders.filter(func(v: Villager) -> bool: return v.is_alive()).size()
	var guards_left := guards.filter(func(v: Villager) -> bool: return v.is_alive()).size()
	check(raiders_left == 0, "the raiders are beaten (%d left)" % raiders_left)
	check(guards_left >= 2, "the shields keep most defenders alive (%d left)" % guards_left)
