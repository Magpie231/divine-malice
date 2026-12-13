extends TestCase
## Roadmap 72: the village petitions its god. Granted in time it grows
## devoted; ignored it despairs; punish the one who asked and the rest work
## harder in fear.


## Flat land at 5 m: your village round (-60, 0), Olumbeni round (60, 0).
func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 100
	terrain.cell_size = 2.0
	terrain.verts_per_side = 101
	terrain.half_extent = 100.0
	terrain.heights.resize(101 * 101)
	terrain.heights.fill(5.0)
	add(terrain)
	terrain.build()
	var fire := FireSystem.new()
	fire.set_physics_process(false)
	add(fire)
	var player := Settlement.new()
	player.terrain = terrain
	player.set_physics_process(false)
	add(player)
	Settlement.player = player
	player.build_storehouse(Vector3(-60, 5, 0))
	player.stock = {"wood": 100, "stone": 100, "food": 100}
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	rival.set_physics_process(false)
	add(rival)
	rival.build_storehouse(Vector3(60, 5, 0))
	_person(rival, Vector3(70, 5, 20), "Elder")  # An empty village is yours.
	var petitions := Petitions.new()
	petitions.set_physics_process(false)
	add(petitions)
	return {"terrain": terrain, "player": player, "rival": rival, "petitions": petitions, "fire": fire}


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


## Runs the petitions on for [param seconds].
func _run(p: Petitions, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		p.step(0.5)
		t += 0.5


func test_the_homeless_ask_for_room_and_a_house_grants_it() -> void:
	var w := _world()
	var player: Settlement = w.player
	var petitions: Petitions = w.petitions
	await tree.process_frame
	var people: Array[Villager] = []
	for k: int in 3:
		people.append(_person(player, Vector3(-60 + k, 5, 8), "P%d" % k))
	check(Petitions.homeless(player) == 3, "three with no home (%d)" % Petitions.homeless(player))
	check(petitions.need_of(player).get("kind", -1) == Petitions.Kind.ROOM, "the village needs room")
	_run(petitions, Balance.PETITION_FIRST + Balance.PETITION_CHECK + 1.0)
	var p := petitions.petition_of(player)
	check(p != null and p.kind == Petitions.Kind.ROOM, "and asks for it")
	if p == null:
		return
	check(p.asker.state == Villager.State.ROUTINE and p.asker.routine == Villager.Routine.PETITION, "the asker goes to the door to plead")
	var belief := player.belief
	player.build_house(Vector3(-50, 5, 20))
	player.assign_homes()
	petitions.step(0.5)
	check(petitions.petition_of(player) == null, "a roof for everyone answers it")
	check(player.belief >= belief + Balance.PETITION_BELIEF - 0.01, "the god gains belief (%.1f)" % (player.belief - belief))
	check(people[0].devotion >= Balance.PETITION_DEVOTION - 0.001, "and the village devotion (%.2f)" % people[0].devotion)
	check(people[0].state != Villager.State.ROUTINE, "the asker goes back to work")
	_run(petitions, Balance.PETITION_CHECK * 2.0)
	check(petitions.petition_of(player) == null, "nobody asks again straight away")


func test_ignored_they_despair() -> void:
	var w := _world()
	var player: Settlement = w.player
	var petitions: Petitions = w.petitions
	await tree.process_frame
	var a := _person(player, Vector3(-60, 5, 8), "Ama")
	var b := _person(player, Vector3(-58, 5, 8), "Kofi")
	player.stock["food"] = 0
	var p := petitions.ask(player, Petitions.Kind.FOOD)
	check(p != null, "they ask for food")
	_run(petitions, Balance.PETITION_TIME + 1.0)
	check(petitions.petition_of(player) == null, "two minutes later it is over")
	check(a.despair >= Balance.PETITION_DESPAIR - 0.001 and b.despair >= Balance.PETITION_DESPAIR - 0.001,
		"and the village has sunk into despair (%.2f, %.2f)" % [a.despair, b.despair])


func test_punish_the_asker_and_the_rest_work_harder_in_fear() -> void:
	var w := _world()
	var player: Settlement = w.player
	var petitions: Petitions = w.petitions
	await tree.process_frame
	var a := _person(player, Vector3(-60, 5, 8), "Ama")
	var b := _person(player, Vector3(-58, 5, 8), "Kofi")
	var p := petitions.ask(player, Petitions.Kind.ROOM)
	var asker := p.asker
	var other := b if asker == a else a
	var calm := player.work_multiplier(other)
	Gestures.slap(asker, Vector3.FORWARD)
	petitions.step(0.5)
	check(petitions.petition_of(player) == null, "slapping the asker ends the petition")
	check(other.fear >= Balance.PETITION_PUNISH_FEAR - 0.001, "everyone else is frightened (%.2f)" % other.fear)
	check(player.cowed_time > 0.0, "the village is cowed")
	check(player.work_multiplier(other) > calm * 1.15, "and works harder (%.2f against %.2f)" % [player.work_multiplier(other), calm])
	check(asker.despair < 0.01 and other.despair < 0.01, "nobody despairs of it")
	_run(petitions, Balance.PETITION_GAP + Balance.PETITION_CHECK)
	check(petitions.petition_of(player) == null, "nobody dares ask for a while")


func test_a_sacrifice_answers_the_zealots() -> void:
	var w := _world()
	var player: Settlement = w.player
	var petitions: Petitions = w.petitions
	await tree.process_frame
	var zealots: Array[Villager] = []
	for k: int in Balance.PETITION_ZEALOTS:
		var z := _person(player, Vector3(-60 + k, 5, 8), "Z%d" % k)
		z.devotion = 0.9
		z.zealot = true
		zealots.append(z)
	player.build_house(Vector3(-50, 5, 20))
	player.assign_homes()
	check(petitions.need_of(player).is_empty(), "with no altar there is nothing to ask for")
	player.build_altar(Vector3(-40, 5, 0))
	petitions._clock = Balance.PETITION_SACRIFICE_GAP + 1.0
	check(petitions.need_of(player).get("kind", -1) == Petitions.Kind.SACRIFICE, "with one, the zealots want blood")
	var p := petitions.ask(player, Petitions.Kind.SACRIFICE)
	check(p.asker.zealot, "a zealot goes to ask")
	Petitions.note_sacrifice(player)
	check(petitions.petition_of(player) == null, "somebody on the slab answers it")
	check(petitions.need_of(player).is_empty(), "and quiets them")


func test_vengeance_after_a_raid_is_paid_in_their_dead() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var petitions: Petitions = w.petitions
	await tree.process_frame
	_person(player, Vector3(-60, 5, 8), "Ama")
	var theirs: Array[Villager] = []
	for k: int in 4:
		theirs.append(_person(rival, Vector3(60 + k, 5, 8), "G%d" % k))
	Petitions.note_raid_death(player)
	check(petitions.need_of(player).get("kind", -1) == Petitions.Kind.VENGEANCE, "a raid leaves them wanting vengeance")
	var p := petitions.ask(player, Petitions.Kind.VENGEANCE)
	theirs[0].die("burned")
	theirs[1].die("splat")
	petitions.step(0.5)
	check(petitions.petition_of(player) == p, "two of theirs isn't enough")
	theirs[2].die("crushed")
	petitions.step(0.5)
	check(petitions.petition_of(player) == null, "three is (%d)" % p.slain)
	check(not rival.villager_died.is_connected(p.on_death), "and it stops counting")


func test_rain_on_the_fire() -> void:
	var w := _world()
	var player: Settlement = w.player
	var petitions: Petitions = w.petitions
	var fire: FireSystem = w.fire
	await tree.process_frame
	_person(player, Vector3(-60, 5, 8), "Ama")
	var house := player.build_house(Vector3(-50, 5, 20))
	fire.ignite(house)
	var need := petitions.need_of(player)
	check(need.get("kind", -1) == Petitions.Kind.RAIN, "a burning hut wants rain")
	petitions.ask(player, Petitions.Kind.RAIN, need.get("point", Vector3.ZERO))
	var weather := Weather.new()
	weather.natural = false
	add(weather)
	weather.set_physics_process(false)
	weather.spawn_cloud(Cloud.Kind.RAIN, house.global_position)
	var belief := player.belief
	petitions.step(0.5)
	check(petitions.petition_of(player) == null and player.belief > belief, "a rain cloud over it answers the prayer")
	# Another fire that burns out on its own: the petition lapses, unthanked.
	weather.queue_free()
	await tree.process_frame
	var hut := player.build_house(Vector3(-40, 5, -20))
	fire.ignite(hut)
	var p := petitions.ask(player, Petitions.Kind.RAIN, hut.global_position)
	fire.extinguish(hut)
	petitions.step(0.5)
	check(petitions.petition_of(player) == null, "a fire that goes out by itself ends it")
	check(p.asker.despair < 0.01, "with no despair")


func test_good_villages_never_petition() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var petitions: Petitions = w.petitions
	await tree.process_frame
	for k: int in 3:
		_person(rival, Vector3(60 + k, 5, 8), "G%d" % k)
	_run(petitions, Balance.PETITION_FIRST + Balance.PETITION_CHECK * 2.0)
	check(petitions.petition_of(rival) == null, "the good god's people don't ask you for anything")
