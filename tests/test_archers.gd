extends TestCase
## Archers: the archery range trains them, they shoot from a distance with
## arrows that take time to land, are weak up close, drill at the butts, and
## later good gods field them too.


## Flat ground at 5 m, 120 m across. The player's store at (-45, 0) with an
## archery range and a barracks; the good village's store at (45, 0).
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
	var range_site := player.build_now(BuildingDefs.Kind.RANGE, Vector3(-30, 5, -20)) as ArcheryRange
	var barracks := player.build_now(BuildingDefs.Kind.BARRACKS, Vector3(-30, 5, 20)) as Barracks
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	rival.set_physics_process(false)
	add(rival)
	rival.build_storehouse(Vector3(45, 5, 0))
	var god := GoodGod.new()
	god.settlement = rival
	god.set_physics_process(false)
	add(god)
	return {"terrain": terrain, "player": player, "rival": rival, "god": god, "range": range_site, "barracks": barracks}


func _person(settlement: Settlement, at: Vector3, villager_name: String, female := 0) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name, false, female)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _arrows() -> Array:
	return tree.root.find_children("*", "Arrow", true, false).filter(func(a: Node) -> bool: return not a.is_queued_for_deletion())


## Ticks [param people] and every arrow in flight for [param seconds].
func _run(people: Array, seconds: float, step := 0.1) -> void:
	var t := 0.0
	while t < seconds:
		for v: Villager in people:
			if is_instance_valid(v) and v.is_alive() and not v.is_held:
				v.tick(step)
		for arrow: Arrow in _arrows():
			arrow.step(step)
		t += step


func test_the_range_trains_archers_and_the_barracks_spearmen() -> void:
	var w := _world()
	var range_site: ArcheryRange = w.range
	var barracks: Barracks = w.barracks
	var v := _person(w.player, Vector3(-30, 5, -5), "Kofi")
	await tree.process_frame
	check(BuildingDefs.MENU.has(BuildingDefs.Kind.RANGE), "the archery range is in the build menu")
	check(Jobs.give_order(v, range_site, range_site.global_position) == Jobs.Job.SOLDIER, "an order on the range makes a soldier")
	check(v.arms == Jobs.Arms.BOW and v.trade_name() == "Archer", "an archer")
	_run([v], 15.0)
	check(v.state == Villager.State.WORKING and v.work_target == range_site, "who drills at the range")
	Jobs.give_order(v, barracks, barracks.global_position)
	check(v.arms == Jobs.Arms.SPEAR and v.trade_name() == "Soldier", "sent to the barracks, he takes up a spear")
	_run([v], 15.0)
	check(v.work_target == barracks, "and drills there")
	var woman := _person(w.player, Vector3(-30, 5, -4), "Ama", 1)
	check(Jobs.give_order(woman, range_site, range_site.global_position) == Jobs.Job.NONE, "women are turned away, as at the barracks")


func test_archers_practise_at_the_butts() -> void:
	var w := _world()
	var range_site: ArcheryRange = w.range
	var v := _person(w.player, Vector3(-30, 5, -12), "Kofi")
	await tree.process_frame
	Jobs.give_order(v, range_site, range_site.global_position)
	var loosed := 0
	var t := 0.0
	while t < 40.0:
		v.tick(0.1)
		var now := _arrows().size()
		loosed = maxi(loosed, now)
		for arrow: Arrow in _arrows():
			arrow.step(0.1)
		t += 0.1
	check(loosed > 0, "an archer at the range looses at the butts")


func test_archers_shoot_from_a_distance_and_the_arrows_take_time() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var archer := _person(player, Vector3(20, 5, 0), "Kofi")
	var victim := _person(rival, Vector3(40, 5, 0), "Victim")
	player.build_house(Vector3(20, 5, -30))
	await tree.process_frame
	archer.set_job(Jobs.Job.SOLDIER, (w.range as Node3D).global_position, w.range)
	archer.set_recruit(false)  # Trained already.
	check(archer.arms == Jobs.Arms.BOW, "an archer")
	check(archer.raid(Vector3(42, 5, 0)), "sent on a raid")
	var closest := INF
	var shots := 0
	var t := 0.0
	var fear_before := victim.fear
	while t < 90.0 and victim.is_alive():
		archer.tick(0.1)
		var flying := _arrows()
		shots = maxi(shots, flying.size())
		for arrow: Arrow in flying:
			arrow.step(0.1)
		closest = minf(closest, Vector2(archer.global_position.x - victim.global_position.x, archer.global_position.z - victim.global_position.z).length())
		t += 0.1
	check(shots > 0, "the archer looses arrows")
	check(closest > Balance.STRIKE_REACH * 2.0, "from a distance (closest %.1f m)" % closest)
	check(closest <= Balance.ARCHER_RANGE + 0.5, "within bowshot")
	check(not victim.is_alive() or victim.fear > fear_before, "the arrows land: a fright, or worse")
	check(not victim.is_alive(), "and in time they kill (%d s)" % roundi(t))


func test_an_arrow_falls_in_the_dirt_if_its_mark_is_gone() -> void:
	var w := _world()
	var archer := _person(w.player, Vector3(20, 5, 0), "Kofi")
	var foe := _person(w.rival, Vector3(32, 5, 0), "Victim")
	await tree.process_frame
	archer.set_job(Jobs.Job.SOLDIER, (w.range as Node3D).global_position, w.range)
	archer.set_recruit(false)  # Trained already.
	var arrow := Arrow.loose(archer.get_parent(), archer, archer.global_position + Vector3.UP * 1.5, foe)
	foe.indoors = true
	var fear_before := foe.fear
	for _k: int in 20:
		if is_instance_valid(arrow) and not arrow.is_queued_for_deletion():
			arrow.step(0.1)
	check(foe.is_alive() and foe.fear == fear_before, "an arrow at someone indoors does nothing")
	check(arrow.is_queued_for_deletion(), "and is gone")


func test_later_good_gods_hand_out_bows() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	rival.add_resource("food", 200)
	rival.add_belief(200.0)
	for k: int in 6:
		_person(rival, Vector3(45 + k, 5, 8), "Man%d" % k)
	check(god.train_defender() != null and god.defenders()[0].arms == Jobs.Arms.SPEAR, "Olumbeni hands out spears")
	god.archer_share = 0.5
	for _k: int in 3:
		god.train_defender()
	var bows := 0
	for v in god.defenders():
		if v.arms == Jobs.Arms.BOW:
			bows += 1
	var total := god.defenders().size()
	check(total >= 3 and bows >= 1 and bows <= roundi(total * 0.5) and bows < total, "a god that fields archers arms about half its men with bows (%d of %d)" % [bows, total])
