extends TestCase
## What despair drives followers to: rioting against the god's buildings,
## deserting to a good village, and the broken lying down on the altar.


func _world(with_rival := false) -> Dictionary:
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
	player.build_storehouse(Vector3(-40, 5, 0))
	var out := {"terrain": terrain, "player": player}
	if with_rival:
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
		out.rival = rival
	return out


func _person(settlement: Settlement, at: Vector3, villager_name: String, despair := 0.0) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name, false, 0)
	v.hunger = -1000.0
	v.despair = despair
	v.set_physics_process(false)
	return v


func _tick_all(settlement: Settlement, seconds: float, step := 0.25) -> void:
	var t := 0.0
	while t < seconds:
		for v in settlement.villagers.duplicate():
			if is_instance_valid(v) and v.is_alive() and not v.is_held:
				v.tick(step)
		t += step


func test_the_despairing_riot_at_the_temple() -> void:
	var w := _world()
	var s: Settlement = w.player
	var temple := s.build_temple(Vector3(0, 5, 0))
	var crowd: Array[Villager] = []
	for k: int in 5:
		crowd.append(_person(s, Vector3(-20, 5, -8 + k * 4), "Angry%d" % k, 0.7))
	_person(s, Vector3(-20, 5, 20), "Content")
	s.despair_acts(1.0)
	check(s.rioters().size() == 5, "the despairing riot (%d)" % s.rioters().size())
	for v in crowd:
		check(v.riot_target == temple, "at the god's temple")
	var structure := Structure.of(temple)
	_tick_all(s, 30.0)
	check(structure.integrity < 1.0, "they batter it (%.3f)" % structure.integrity)
	check(not structure.holes.is_empty(), "and knock chips out of it")
	check(crowd[0].despair < 0.7, "it eases their despair a little")
	_tick_all(s, 120.0)
	check(s.rioters().is_empty(), "they go home once they've let it out")
	s.despair_acts(1.0)
	check(s.rioters().is_empty() and s._riot_quiet > 0.0, "and the next riot waits a while")


func test_too_few_dont_riot() -> void:
	var w := _world()
	var s: Settlement = w.player
	s.build_temple(Vector3(0, 5, 0))
	for k: int in 3:
		_person(s, Vector3(-20, 5, k * 4), "Angry%d" % k, 0.9)
	for k: int in 10:
		_person(s, Vector3(-30, 5, k * 4), "Calm%d" % k)
	s.despair_acts(1.0)
	check(s.rioters().is_empty(), "three unhappy people are not a riot")


func test_fright_breaks_up_a_riot() -> void:
	var w := _world()
	var s: Settlement = w.player
	s.build_temple(Vector3(0, 5, 0))
	for k: int in 5:
		_person(s, Vector3(-20, 5, k * 4), "Angry%d" % k, 0.9)
	s.despair_acts(1.0)
	check(s.rioters().size() == 5, "a riot starts")
	for v in s.villagers:
		v.add_fear(0.8)
	_tick_all(s, 0.5)
	check(s.rioters().is_empty(), "a good fright sends them home")


func test_the_despairing_desert_to_a_good_village() -> void:
	var w := _world(true)
	var s: Settlement = w.player
	var rival: Settlement = w.rival
	var deserter := _person(s, Vector3(-30, 5, 0), "Leaving", 1.0)
	var content := _person(s, Vector3(-30, 5, 4), "Staying", 0.5)
	s._rng.seed = 7
	for _k: int in 3000:
		s._desertions(1.0)
		if deserter.settlement == rival:
			break
	check(deserter.settlement == rival, "a despairing follower walks off to Olumbeni")
	check(content.settlement == s, "the merely unhappy stay")


func test_no_desertion_without_a_good_village() -> void:
	var w := _world()
	var s: Settlement = w.player
	var v := _person(s, Vector3(-30, 5, 0), "Stuck", 1.0)
	for _k: int in 2000:
		s._desertions(1.0)
	check(v.settlement == s, "with nowhere to go, they stay")


func test_the_broken_lie_down_on_the_altar() -> void:
	var w := _world()
	var s: Settlement = w.player
	var altar := s.build_altar(Vector3(0, 5, 0))
	var v := _person(s, Vector3(-15, 5, 0), "Broken", 0.9)
	v.set_broken(true)
	await tree.process_frame
	v.state = Villager.State.IDLE
	v.carrying = ""
	check(v.volunteer(altar), "a broken follower walks to the altar")
	var before := s.belief
	var t := 0.0
	while t < 40.0 and v.is_alive():
		v.tick(0.25)
		t += 0.25
		await tree.physics_frame
	check(not v.is_alive(), "lies down and is sacrificed")
	check(s.belief - before >= Balance.SACRIFICE_BELIEF * Balance.SACRIFICE_BROKEN * 0.9, "a prized offering (%.0f)" % (s.belief - before))


func test_the_calm_do_not_volunteer() -> void:
	var w := _world()
	var s: Settlement = w.player
	var altar := s.build_altar(Vector3(0, 5, 0))
	var v := _person(s, Vector3(-15, 5, 0), "Calm")
	v.state = Villager.State.IDLE
	check(not v.volunteer(altar), "only the broken offer themselves")
