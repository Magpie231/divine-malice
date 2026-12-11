extends TestCase
## Roadmap 56: awe and fear together grow devotion; fear alone grows
## despair. The devout pray harder and despair less; zealots go out and do
## the god's work unasked.


## Flat land at 5 m: your village round (-60, 0), Olumbeni round (60, 0).
func _world(with_rival := true) -> Dictionary:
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
	var rival: Settlement = null
	if with_rival:
		rival = Settlement.new()
		rival.good = true
		rival.village_name = "Olumbeni"
		rival.terrain = terrain
		rival.set_physics_process(false)
		add(rival)
		rival.build_storehouse(Vector3(60, 5, 0))
		_person(rival, Vector3(70, 5, 20), "Elder")  # An empty village is yours.
	var zealotry := Zealotry.new()
	zealotry.set_physics_process(false)
	add(zealotry)
	return {"terrain": terrain, "player": player, "rival": rival, "zealotry": zealotry, "fire": fire}


func _person(settlement: Settlement, at: Vector3, villager_name: String, child := false) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name, child)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func test_awe_and_fear_grow_devotion_and_fear_alone_despair() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	await tree.process_frame
	var awed := _person(player, Vector3(-60, 5, 6), "Awed")
	var afraid := _person(player, Vector3(-60, 5, 8), "Afraid")
	var theirs := _person(rival, Vector3(60, 5, 6), "Theirs")
	awed.add_fear(0.5)
	theirs.add_fear(0.5)
	check(awed.awe > 0.25, "seeing the god at work fills its own people with awe (%.2f)" % awed.awe)
	check(theirs.awe == 0.0, "but not the good god's")
	for k: int in 120:
		awed.fear = 0.7
		awed.awe = 0.8
		afraid.fear = 0.7
		afraid.awe = 0.0
		player._feel(awed, 1.0)
		player._feel(afraid, 1.0)
	check(awed.devotion > 0.4, "awe and fear together grow devotion (%.2f)" % awed.devotion)
	check(afraid.devotion < 0.05, "fear alone doesn't (%.2f)" % afraid.devotion)
	check(awed.despair < afraid.despair * 0.8, "and the devout despair less (%.2f against %.2f)" % [awed.despair, afraid.despair])
	check(player.worship_multiplier(awed) > player.worship_multiplier(afraid) * 1.3, "and pray harder")
	awed.devotion = 1.0
	awed.add_hope(0.5)
	check(awed.hope < 0.3, "the devout barely listen to talk of hope (%.2f)" % awed.hope)
	check(awed.is_devout() and not afraid.is_devout(), "devout, and not")
	# Despair eats devotion.
	awed.fear = 0.0
	awed.awe = 0.0
	awed.despair = 0.95
	for k: int in 30:
		player._feel(awed, 1.0)
	check(awed.devotion < 0.7, "despair eats faith (%.2f)" % awed.devotion)


func test_the_most_devoted_turn_zealot() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var v := _person(player, Vector3(-60, 5, 6), "Kwesi")
	v.devotion = Balance.ZEALOT + 0.02
	player._feel(v, 0.1)
	check(v.zealot, "at the top of devotion they turn zealot")
	v.tick(0.1)
	check(v._model.is_zealot_look(), "and look it: the god's red smoulders in their clothes")
	v.devotion = Balance.ZEALOT_RECOVERY - 0.01
	player._feel(v, 0.1)
	check(not v.zealot, "and come back down when it falls")
	var child := _person(player, Vector3(-60, 5, 10), "Small", true)
	child.devotion = 0.99
	player._feel(child, 0.1)
	check(not child.zealot, "children are never zealots")


func test_a_zealot_cuffs_a_child() -> void:
	var w := _world(false)
	var player: Settlement = w.player
	var zealotry: Zealotry = w.zealotry
	await tree.process_frame
	var v := _person(player, Vector3(-60, 5, 6), "Kwesi")
	var child := _person(player, Vector3(-52, 5, 6), "Small", true)
	v.devotion = 0.95
	v.zealot = true
	check(zealotry.ready_for_deed(v), "an idle zealot is free to go out")
	check(zealotry.send(v) and v.state == Villager.State.DEED and v.deed == Villager.Deed.CUFF, "with only a child about, they go for the child")
	var t := 0.0
	while t < 30.0 and v.state == Villager.State.DEED:
		v.tick(0.1)
		t += 0.1
	check(child.fear >= Balance.ZEALOT_CUFF_FEAR - 0.01, "the child is cuffed and frightened (%.2f)" % child.fear)
	check(v.state != Villager.State.DEED, "and the zealot goes back to their day")
	check(not zealotry.ready_for_deed(v), "and rests before the next")


func test_a_zealot_kills_a_goat() -> void:
	var w := _world(false)
	var player: Settlement = w.player
	var zealotry: Zealotry = w.zealotry
	await tree.process_frame
	var goat := Goat.new()
	goat.terrain = w.terrain
	add(goat)
	goat.global_position = Vector3(-45, 5, 6)
	goat.set_physics_process(false)
	var v := _person(player, Vector3(-60, 5, 6), "Kwesi")
	v.zealot = true
	v.devotion = 0.95
	check(zealotry.send(v) and v.deed == Villager.Deed.BUTCHER, "a goat nearby is fair game")
	var t := 0.0
	while t < 30.0 and v.state == Villager.State.DEED:
		v.tick(0.1)
		t += 0.1
	check(not goat.is_alive() and goat.cause == "butchered", "and it is killed")


func test_zealots_sneak_to_the_good_village() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var fire: FireSystem = w.fire
	await tree.process_frame
	var house := rival.build_now(BuildingDefs.Kind.HOUSE, Vector3(45, 5, 12))
	await tree.process_frame
	var arsonist := _person(player, Vector3(-20, 5, 12), "Kwesi")
	arsonist.zealot = true
	arsonist.begin_deed(Villager.Deed.ARSON, house)
	var t := 0.0
	while t < 60.0 and arsonist.state == Villager.State.DEED:
		arsonist.tick(0.1)
		t += 0.1
	check(fire.is_burning(house), "a zealot creeps over and sets a good house alight (%.0f s)" % t)
	var victim := _person(rival, Vector3(50, 5, -10), "Ayo")
	var thief := _person(player, Vector3(-20, 5, -10), "Dede")
	thief.zealot = true
	thief.begin_deed(Villager.Deed.KIDNAP, victim)
	t = 0.0
	while t < 60.0 and thief.state == Villager.State.DEED:
		thief.tick(0.1)
		t += 0.1
	check(victim.settlement == player, "another drags one of the good god's people home: now yours")
	check(victim.fear > 0.4, "and terrified")


func test_zealots_leave_captives_and_converted_villages_alone() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var zealotry: Zealotry = w.zealotry
	await tree.process_frame
	var pit := player.build_now(BuildingDefs.Kind.PIT, Vector3(-40, 5, 20)) as TorturePit
	pit.set_physics_process(false)
	var zealot := _person(player, Vector3(-42, 5, 24), "Kwesi")
	zealot.zealot = true
	var captive := _person(rival, Vector3(-38, 5, 24), "Captive")
	check(pit.accept(captive), "a captive is thrown in the pit")
	check(zealotry._target_person(zealot, rival) != captive, "nobody goes to kidnap one who's already in the pit")
	var house := rival.build_now(BuildingDefs.Kind.HOUSE, Vector3(45, 5, 12))
	zealot.begin_deed(Villager.Deed.ARSON, house)
	check(zealot.state == Villager.State.DEED, "a zealot sets off to burn a good house")
	rival.is_converted = true
	zealot.tick(0.1)
	check(zealot.state != Villager.State.DEED, "but the village came over to the god: he turns back")
