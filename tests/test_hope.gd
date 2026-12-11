extends TestCase
## Hope against despair: the good god's lever. Blessings, prayer and
## missionaries raise it; it holds off despair and a good village's
## conversion; terror and grief crush it.


## The same layout as test_rival: the player's store at (-45, 0), the good
## village's at (45, 0).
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
	return {"terrain": terrain, "player": player, "rival": rival, "god": god}


func _person(settlement: Settlement, at: Vector3, villager_name: String, job := Jobs.Job.NONE) -> Villager:
	var v := settlement.spawn_villager(at, job, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func test_hope_holds_off_despair_and_terror_crushes_it() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var theirs := _person(rival, Vector3(45, 5, 8), "Theirs")
	var hopeful := _person(player, Vector3(-45, 5, 8), "Hopeful")
	var hopeless := _person(player, Vector3(-45, 5, 10), "Hopeless")
	await tree.process_frame
	check_near(theirs.hope, Balance.HOPE_GOOD_REST, 0.001, "a good god's people are born hoping")
	check(hopeless.hope == 0.0, "the evil god's are not")
	hopeful.hope = 1.0
	for v in [hopeful, hopeless]:
		v.fear = 1.0
	player._feel(hopeful, 10.0)
	player._feel(hopeless, 10.0)
	check(hopeful.despair < hopeless.despair * 0.6, "hope holds off despair (%.3f against %.3f)" % [hopeful.despair, hopeless.despair])
	check(hopeful.hope < 1.0, "but the evil god's people lose what hope they're given")
	var before := theirs.hope
	theirs.add_fear(0.3)
	check_near(theirs.hope, before - 0.3 * Balance.HOPE_FEAR_CUT, 0.001, "terror crushes hope")
	theirs.fear = 1.0
	theirs.add_fear(0.5)
	check_near(theirs.hope, before - 0.3 * Balance.HOPE_FEAR_CUT, 0.001, "only fear actually felt counts")
	theirs.hope = 0.1
	theirs.fear = 0.0
	rival._feel(theirs, 20.0)
	check_near(theirs.hope, 0.1 + Balance.HOPE_DRIFT * 20.0, 0.001, "a good village's hope creeps back")
	player.worship_multiplier(hopeful)
	hopeful.fear = 0.0
	hopeless.fear = 0.0
	hopeful.hope = 1.0
	check(player.worship_multiplier(hopeful) < player.worship_multiplier(hopeless), "the evil god's hopeful pray with half a heart")


func test_hope_stands_between_awe_and_conversion() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var people: Array[Villager] = []
	for k: int in 4:
		people.append(_person(rival, Vector3(45, 5, 8 + k), "Good %d" % k))
	await tree.process_frame
	rival.devotion = 0.5
	rival.awe = 0.8
	rival._keep_faith(0.1)
	check(not rival.is_converted, "awe alone isn't enough while they still hope (%.2f)" % rival.average_hope())
	for v in people:
		v.hope = 0.1
	rival._keep_faith(0.1)
	check(rival.is_converted and player.stores.size() == 2, "with their hope broken, awe takes them")


func test_hope_blunts_awe() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var a := _person(rival, Vector3(45, 5, 8), "A")
	await tree.process_frame
	a.hope = 0.0
	rival.terrify(a.global_position, 0.5, 5.0, true)
	var hopeless := rival.awe
	a.fear = 0.0
	a.hope = 1.0
	rival.awe = 0.0
	rival.terrify(a.global_position, 0.5, 5.0, true)
	check(rival.awe < hopeless, "the same terror awes a hopeful village less (%.3f against %.3f)" % [rival.awe, hopeless])
	check(player != null, "")


func test_the_good_god_blesses_the_least_hopeful() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	var low := _person(rival, Vector3(45, 5, 8), "Low")
	var lower := _person(rival, Vector3(45, 5, 10), "Lower")
	var far := _person(rival, Vector3(45, 5, -30), "Far")
	await tree.process_frame
	low.hope = 0.2
	lower.hope = 0.1
	far.hope = 0.2
	lower.fear = 0.6
	rival.belief = 0.0
	check(god.bless() == null, "a blessing needs belief")
	rival.belief = 50.0
	check(god.bless() == lower, "the least hopeful is blessed")
	check_near(lower.hope, 0.1 + Balance.HOPE_BLESSING, 0.001, "their hope lifts")
	check(lower.fear < 0.6, "and their fear eases")
	check_near(low.hope, 0.2 + Balance.HOPE_ONLOOKER, 0.001, "those who saw it take heart")
	check_near(far.hope, 0.2, 0.001, "those who didn't, don't")
	check_near(rival.belief, 50.0 - Balance.GOOD_BLESS_COST, 0.001, "it costs the good god")
	for v in [low, lower, far]:
		v.hope = 0.5
	check(god.bless() == null, "nobody is blessed who still hopes")


func test_a_missionary_sows_hope_and_the_hopeful_listen() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	var preacher := _person(rival, Vector3(40, 5, 5), "Preacher")
	var unhappy := _person(player, Vector3(-40, 5, 6), "Unhappy")
	var content := _person(player, Vector3(-40, 5, 7), "Content")
	await tree.process_frame
	unhappy.despair = 0.3  # Short of DEFECT_DESPAIR: despair alone wouldn't do it.
	rival.add_belief(Balance.MISSIONARY_COST)
	god.send_missionary()
	preacher.global_position = Vector3(-38, 5, 5)
	god.step(0.5)
	check(god._arrived, "the missionary arrives")
	for _k: int in 80:
		god.step(0.5)
	check(content.hope > 0.3, "talk of a kinder god gets about (%.2f)" % content.hope)
	check(content.settlement == player, "the content stay, hopeful or not")
	check(unhappy.settlement == rival, "the unhappy and hopeful go")


func test_the_land_shows_a_village_mood() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var mine := _person(player, Vector3(-45, 5, 8), "Mine")
	var theirs := _person(rival, Vector3(45, 5, 8), "Theirs")
	await tree.process_frame
	mine.despair = 0.6
	check(VillageMood.mood_of(rival) > 0.3, "a hopeful village warms gold")
	check(VillageMood.mood_of(player) < -0.5, "a despairing one goes grey")
	theirs.hope = 0.0
	check(is_zero_approx(VillageMood.mood_of(rival)), "with neither, the land is itself")
	var mood := VillageMood.new()
	mood.terrain = w.terrain
	add(mood)
	mood._process(1.0)
	check(mood._shown.size() == 2, "every village's mood is drawn")
	var shrine := rival.build_temple(Vector3(45, 5, 20))
	theirs.hope = 0.8
	for _k: int in 12:
		mood._process(0.25)
	var light := shrine.get_node_or_null("HopeLight") as OmniLight3D
	check(light != null and light.light_energy > 0.5, "and the shrine glows with its people's hope")
