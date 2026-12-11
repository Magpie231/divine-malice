extends TestCase
## The watchtower: one archer posted on top shoots further than from the
## ground, sees enemy soldiers coming before they reach the village so its
## soldiers turn out, and widens the village's influence.


## Flat ground at 5 m, 160 m across. The player's store at (-60, 0) with a
## watchtower at (-30, 0) and a barracks; the good village's store at (60, 0).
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
	player.set_physics_process(false)
	add(player)
	Settlement.player = player
	player.build_storehouse(Vector3(-60, 5, 0))
	var tower := player.build_now(BuildingDefs.Kind.WATCHTOWER, Vector3(-30, 5, 0)) as Watchtower
	var barracks := player.build_now(BuildingDefs.Kind.BARRACKS, Vector3(-60, 5, 20)) as Barracks
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	rival.set_physics_process(false)
	add(rival)
	rival.build_storehouse(Vector3(60, 5, 0))
	_person(rival, Vector3(64, 5, 6), "Keeper")  # An empty village would be taken over.
	return {"terrain": terrain, "player": player, "rival": rival, "tower": tower, "barracks": barracks}


func _person(settlement: Settlement, at: Vector3, villager_name: String, female := 0) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name, false, female)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


## A trained soldier of [param settlement] standing at [param at].
func _soldier(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := _person(settlement, at, villager_name)
	v.set_job(Jobs.Job.SOLDIER, at)
	v.set_recruit(false)
	return v


func _arrows() -> Array:
	return tree.root.find_children("*", "Arrow", true, false).filter(func(a: Node) -> bool: return not a.is_queued_for_deletion())


func _post(w: Dictionary) -> Villager:
	var tower: Watchtower = w.tower
	var v := _person(w.player, Vector3(-30, 5, 8), "Kofi")
	Jobs.give_order(v, tower, tower.global_position)
	var t := 0.0
	while t < 20.0 and not v.is_on_watch():
		v.tick(0.1)
		t += 0.1
	return v


func test_a_watchman_climbs_up_with_a_bow() -> void:
	var w := _world()
	var tower: Watchtower = w.tower
	await tree.process_frame
	check(BuildingDefs.MENU.has(BuildingDefs.Kind.WATCHTOWER), "the watchtower is in the build menu")
	check(BuildingDefs.MENU_KEYS[BuildingDefs.MENU.find(BuildingDefs.Kind.WATCHTOWER)] == "/", "on the / key")
	check(InputMap.has_action("build_choice_%d" % BuildingDefs.MENU.size()), "with an action to match")
	check(Settlement.building_word(tower) == "watchtower", "it has a name for the feed")
	check(SaveGame._type_of(tower) == "watchtower", "and one for the save")
	check(tower.find_child("roof", true, false) != null, "its roof can fall in")
	check(tower.is_in_group("flammable"), "bark and reed burn")
	check(tower.watchman() == null and not tower.sees(Vector3(-30, 5, 40)), "unmanned, it sees nothing")
	var v := _post(w)
	check(v.arms == Jobs.Arms.BOW and not v.recruit, "the watchman is handed a bow")
	check(v.is_on_watch() and tower.watchman() == v, "and keeps watch")
	check(absf(v.global_position.y - tower.platform_point().y) < 0.1, "up on the platform (%.1f m)" % v.global_position.y)
	var second := _person(w.player, Vector3(-30, 5, 9), "Kwame")
	check(not Jobs.can_work(tower, second), "one watchman at a time")
	var woman := _person(w.player, Vector3(-30, 5, 10), "Ama", 1)
	check(Jobs.give_order(woman, tower, tower.global_position) == Jobs.Job.NONE, "women are turned away, as at the range")


func test_the_tower_widens_the_village() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var reach := Vector3(-30, 5, Balance.WATCHTOWER_INFLUENCE_RADIUS - 2.0)
	check(Balance.WATCHTOWER_INFLUENCE_RADIUS > Balance.INFLUENCE_RADIUS, "further than an ordinary building")
	check(player.in_influence(reach), "the village reaches out round the tower")
	check(Balance.WATCHTOWER_SIGHT > Balance.WATCHTOWER_INFLUENCE_RADIUS + 10.0, "and the watchman sees well past it")


func test_the_watchman_shoots_further_than_from_the_ground() -> void:
	var w := _world()
	var tower: Watchtower = w.tower
	await tree.process_frame
	var v := _post(w)
	var gap := (Balance.ARCHER_RANGE + Balance.WATCHTOWER_RANGE) * 0.5
	var foe := _soldier(w.rival, Vector3(-30 + gap, 5, 0), "Raider")
	var fear_before := foe.fear
	var shots := 0
	var t := 0.0
	while t < 60.0 and foe.is_alive():
		v.tick(0.1)
		var flying := _arrows()
		shots = maxi(shots, flying.size())
		for arrow: Arrow in flying:
			arrow.step(0.1)
		t += 0.1
	check(gap > Balance.ARCHER_RANGE, "beyond an archer's reach on the ground (%.0f m)" % gap)
	check(shots > 0, "the watchman shoots")
	check(not foe.is_alive() or foe.fear > fear_before, "and hits")
	check(v.is_on_watch(), "without coming down")
	var far := _soldier(w.rival, Vector3(-30 + Balance.WATCHTOWER_RANGE + 8.0, 5, 0), "Far")
	if foe.is_alive():
		foe.die("splat")
	for arrow: Arrow in _arrows():
		arrow.queue_free()
	await tree.process_frame
	var fear_far := far.fear
	for k: int in 100:
		v.tick(0.1)
	check(_arrows().is_empty() and far.fear == fear_far, "out of range, he holds his arrows")
	check(tower.watchman() == v, "still at his post")


func test_the_tower_sees_raiders_coming_and_the_soldiers_turn_out() -> void:
	var w := _world()
	var player: Settlement = w.player
	var tower: Watchtower = w.tower
	var barracks: Barracks = w.barracks
	await tree.process_frame
	var spearman := _person(player, Vector3(-58, 5, 14), "Spear")
	Jobs.give_order(spearman, barracks, barracks.global_position)
	for k: int in 200:
		spearman.tick(0.1)
	check(spearman.is_armed_soldier(), "a spearman at the barracks")
	var coming := Vector3(-30 + Balance.WATCHTOWER_SIGHT - 5.0, 5, 0)
	var raider := _soldier(w.rival, coming, "Raider")
	check(not raider.is_armed_intruder_in(player), "not yet on the village's land")
	check(player.armed_intruders().is_empty(), "with nobody up the tower, nobody sees him")
	var v := _post(w)
	check(player.armed_intruders().has(raider), "the watchman sees him coming")
	player._watch_alarm(player.armed_intruders())
	check(tower._since_alarm < 1.0, "and cries out")
	check(player.call_to_arms() >= 1 and spearman.is_defending(), "the soldiers turn out to meet him")
	check(v.is_on_watch() and not v.is_raiding(), "the watchman stays up his tower")
	spearman.global_position = coming - Vector3(10, 0, 0)  # On his way out to meet him.
	spearman._scan_timer = 0.0
	spearman.tick(0.1)
	check(spearman._foe == raider, "and the soldiers go for the one he saw")


func test_a_watchman_whose_tower_falls_comes_down() -> void:
	var w := _world()
	var tower: Watchtower = w.tower
	await tree.process_frame
	var v := _post(w)
	tower.knock_down()
	await tree.process_frame
	v.tick(0.1)
	check(not v.is_on_watch(), "no tower, no watch")
	check(absf(v.global_position.y - 5.0) < 0.2, "and he is back on the ground (%.1f m)" % v.global_position.y)
