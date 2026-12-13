extends TestCase
## The good god's village: ownership, awe and conversion, kidnapping,
## missionaries, healing.


## Flat ground at 5 m, 120 m across. The player's store at (-45, 0) and
## the good village's at (45, 0): each one's influence reaches the middle.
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


func test_villages_keep_to_their_own_buildings() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var shrine := rival.build_temple(Vector3(45, 5, 20))
	var field := rival.build_field(Vector3(30, 5, -20))
	var mine := _person(player, Vector3(20, 5, 0), "Mine")
	var theirs := _person(rival, Vector3(20, 5, 5), "Theirs")
	await tree.process_frame
	check(shrine.good and rival.devotion > 0.0, "the good village has a shrine and its devotion")
	check(Settlement.owner_of(field) == rival and Settlement.owner_of(player.storehouse) == player, "buildings know their village")
	check(not Jobs.can_work(field, mine), "the player's people can't farm the good village's field")
	check(Jobs.can_work(field, theirs), "but its own people can")
	check(Jobs.find_site(tree, Jobs.Job.WORSHIPPER, shrine.global_position, 30.0, mine) == null, "nor pray at its shrine")
	check(Jobs.give_order(mine, shrine, shrine.global_position) == Jobs.Job.NONE, "an order on it just walks them there")
	check(player.can_place(BuildingDefs.Kind.HOUSE, Vector3(30, 5, -20)) != "", "nobody builds on another village's field")
	check(rival.villagers.has(theirs) and not player.villagers.has(theirs), "each village has its own people")


func test_awe_converts_a_village() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var shrine := rival.build_temple(Vector3(45, 5, 20))
	var field := rival.build_field(Vector3(30, 5, -20))
	var people: Array[Villager] = []
	for k: int in 6:
		people.append(_person(rival, Vector3(40 + k, 5, 5), "Kind%d" % k))
	var worshipper := _person(rival, Vector3(45, 5, 15), "Pious", Jobs.Job.WORSHIPPER)
	worshipper.set_job(Jobs.Job.WORSHIPPER, shrine.global_position, shrine)
	rival.add_resource("food", 50)
	rival.add_belief(30.0)
	player.add_resource("food", 10)
	var their_store := rival.storehouse
	await tree.process_frame
	rival.devotion = 0.6
	rival.terrify(Vector3(42, 5, 5), Balance.FEAR_OF_MIRACLE, Balance.MIRACLE_FEAR_RADIUS)
	check(is_zero_approx(rival.awe), "beyond the player's influence, a terror is just a bad day")
	for person in people:
		person.fear = 0.0
	player.build_house(Vector3(20, 5, -30))  # The player's influence now reaches them.
	rival.terrify(Vector3(42, 5, 5), Balance.FEAR_OF_MIRACLE, Balance.MIRACLE_FEAR_RADIUS)
	check(rival.awe > 0.05, "a miracle among them awes them (%.2f)" % rival.awe)
	var once := rival.awe
	rival.simulate_life(10.0)
	check(rival.awe < once, "awe fades")
	check(not rival.is_converted, "one miracle is not enough")
	for person in people:
		person.fear = 0.95
	var before := rival.awe
	rival.terrify(Vector3(42, 5, 5), Balance.FEAR_OF_MIRACLE, Balance.MIRACLE_FEAR_RADIUS)
	check(rival.awe - before < 0.3 * (once - 0.0), "the already terrified add little awe")
	for _k: int in 12:
		for person in people:
			person.fear = 0.0  # Time passes between miracles; fear fades.
		rival.terrify(Vector3(42, 5, 5), Balance.FEAR_OF_MIRACLE, Balance.MIRACLE_FEAR_RADIUS)
	rival.simulate_life(0.1)
	check(rival.is_converted, "enough of them converts the village")
	check(rival.villagers.is_empty() and player.villagers.size() == 7, "its people are the player's now (%d)" % player.villagers.size())
	check(people[0].settlement == player and worshipper.settlement == player, "every one of them")
	check(worshipper.job == Jobs.Job.WORSHIPPER and Jobs.can_work(shrine, worshipper), "worshippers keep praying, now to you")
	check(not shrine.good and player.temple() == shrine, "the shrine is the player's temple")
	check(Settlement.owner_of(field) == player and player.buildings.has(field), "and the field the player's")
	check(player.stores.size() == 2, "both stores serve the player")
	check(player.stock.food == 60 and rival.stock.food == 0, "the goods are pooled (%d)" % player.stock.food)
	check(player.in_influence(Vector3(55, 5, 0)), "the influence reaches over the old village")
	check(player.store_for(Vector3(40, 5, 0)) == their_store, "people there use the nearer store")
	people[1].die("splat")
	check(not player.villagers.has(people[1]), "the player's village now hears of their deaths")


func test_an_emptied_village_is_taken() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var last := _person(rival, Vector3(40, 5, 5), "Last")
	await tree.process_frame
	rival.simulate_life(0.1)
	check(not rival.is_converted, "a village with people stands")
	last.die("splat")
	rival.simulate_life(0.1)
	check(rival.is_converted and player.stores.size() == 2, "an empty one goes to the player")


func test_kidnapping() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var stolen := _person(rival, Vector3(40, 5, 5), "Stolen")
	var kept := _person(rival, Vector3(40, 5, 8), "Kept")
	await tree.process_frame
	Jobs.assign_from_drop(stolen, Vector3(-30, 5, 0))
	check(stolen.settlement == player and player.villagers.has(stolen), "set down in your influence, they're yours")
	check(not rival.villagers.has(stolen), "and gone from their village")
	check(stolen.fear >= Balance.FEAR_OF_KIDNAP * 0.9, "and terrified")
	Jobs.assign_from_drop(kept, Vector3(50, 5, 10))
	check(kept.settlement == rival, "set down at home, they stay theirs")


func test_a_missionary_takes_the_miserable() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	var preacher := _person(rival, Vector3(40, 5, 5), "Preacher")
	var miserable := _person(player, Vector3(-40, 5, 6), "Miserable")
	var content := _person(player, Vector3(-40, 5, 7), "Content")
	await tree.process_frame
	miserable.despair = 1.0
	rival.add_belief(Balance.MISSIONARY_COST)
	check(god.send_missionary() == preacher and preacher.missionary, "the good god sends a missionary")
	check(rival.belief < 1.0, "and pays for it")
	preacher.global_position = Vector3(-38, 5, 5)  # Walked over.
	god.step(0.5)
	check(god._arrived, "who arrives at the player's store")
	for _k: int in 80:
		god.step(0.5)
	check(miserable.settlement == rival and rival.villagers.has(miserable), "the miserable follower defects")
	check(content.settlement == player, "the content one doesn't listen")
	check(god._going_home, "then the missionary goes home")


func test_a_kidnapped_missionary_ends_the_mission() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	var preacher := _person(rival, Vector3(40, 5, 5), "Preacher")
	await tree.process_frame
	rival.add_belief(Balance.MISSIONARY_COST)
	god.send_missionary()
	Jobs.assign_from_drop(preacher, Vector3(-30, 5, 0))
	god.step(0.5)
	check(god.missionary == null and not preacher.missionary, "a stolen missionary is no longer one")


func test_the_good_god_heals() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	var patient := _person(rival, Vector3(40, 5, 5), "Patient")
	await tree.process_frame
	patient.health = Villager.Health.SICK
	check(god.heal() == 0 and patient.health == Villager.Health.SICK, "no belief, no cure")
	rival.add_belief(Balance.GOOD_HEAL_COST)
	check(god.heal() == 1 and patient.health == Villager.Health.IMMUNE, "with belief, the sick are cured for good")


func test_the_good_god_cannot_see_the_plague_until_it_shows() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	var carrier := _person(rival, Vector3(40, 5, 5), "Carrier")
	await tree.process_frame
	rival.add_belief(Balance.GOOD_BELIEF_MAX)
	carrier.health = Villager.Health.INCUBATING
	check(god.heal() == 0 and carrier.health == Villager.Health.INCUBATING, "a carrier who doesn't show it yet goes uncured")


func test_an_outbreak_drains_the_good_god() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	var sick: Array[Villager] = []
	for k: int in 6:
		sick.append(_person(rival, Vector3(36 + k * 2, 5, 5), "Sick%d" % k))
	await tree.process_frame
	rival.add_belief(Balance.GOOD_HEAL_COST * 4.0)
	for v in sick:
		v.health = Villager.Health.SICK
		v.health_time = 60.0
	sick[3].health_time = 1.0
	check(god.heal() == 1, "it tends one patient at a time")
	check(sick[3].health == Villager.Health.IMMUNE, "the nearest to death first")
	for _k: int in 5:
		god.heal()
	check(rival.belief < Balance.GOOD_HEAL_COST, "it spends all its belief on them")
	var left := 0
	for v in sick:
		if v.health == Villager.Health.SICK:
			left += 1
	check(left == 2, "and the rest are left to it (%d)" % left)


func test_the_plague_awes_a_rival_wherever_it_strikes() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	for k: int in 4:
		_person(rival, Vector3(40 + k * 2, 5, 5), "Villager%d" % k)
	await tree.process_frame
	check(not player.in_influence(Vector3(42, 5, 5)), "the rival is out of the player's reach")
	Events.terrify(Vector3(42, 5, 5), 0.5, 10.0)
	check(rival.awe == 0.0, "an ordinary fright out there is just a bad day")
	Events.terrify(Vector3(42, 5, 5), 0.5, 10.0, true)
	check(rival.awe > 0.0, "the plague is known for the evil god's work, anywhere")


func test_the_dead_of_a_good_village_rise_for_you() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var body := _person(rival, Vector3(40, 5, 5), "Body")
	await tree.process_frame
	body.die("plague")
	body.freeze = true
	body.global_position = Vector3(40, 5, 5)
	body.rise()
	check(body.settlement == player and player.villagers.has(body), "raised, they serve the evil god")
	check(not rival.villagers.has(body), "not their old one")


func test_a_rival_dying_on_your_altar_feeds_you() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var altar := player.build_altar(Vector3(-20, 5, 0))
	altar.set_physics_process(false)
	var victim := _person(rival, Vector3(40, 5, 5), "Victim")
	await tree.process_frame
	player.belief = 0.0
	rival.belief = 0.0
	victim.global_position = altar.slab_point()
	victim.die("splat")
	check(player.belief > 0.0 and rival.belief == 0.0, "the altar's god takes the offering (%.1f)" % player.belief)


func test_rival_news_is_marked() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var heard: Array[String] = []
	var listen := func(text: String) -> void: heard.append(text)
	Events.message.connect(listen)
	rival.say("Grumble.")
	Settlement.tell(rival, "A thing happened.")
	Events.message.disconnect(listen)
	check(heard.size() == 1 and heard[0].begins_with("In Olumbeni"), "a rival's grumbles stay home, its news is marked (%s)" % [heard])


func test_a_missionary_goes_back_to_work_and_defectors_find_work() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	rival.build_field(Vector3(40, 5, 25))
	var preacher := _person(rival, Vector3(40, 5, 5), "Preacher", Jobs.Job.FISHER)
	var miserable := _person(player, Vector3(-40, 5, 6), "Miserable", Jobs.Job.WORSHIPPER)
	await tree.process_frame
	miserable.despair = 1.0
	rival.add_belief(Balance.MISSIONARY_COST)
	god.send_missionary()
	check(preacher.job == Jobs.Job.NONE, "a missionary drops their trade")
	preacher.global_position = Vector3(-38, 5, 5)
	for _k: int in 90:
		god.step(0.5)
	check(miserable.settlement == rival and miserable.job == Jobs.Job.FARMER, "a worshipper who defects becomes a farmer there")
	preacher.global_position = Vector3(44, 5, 8)  # Walked home.
	god.step(0.5)
	check(god.missionary == null and preacher.job == Jobs.Job.FISHER, "home again, the missionary goes back to fishing")


func test_a_lost_missionary_gives_up() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	var preacher := _person(rival, Vector3(40, 5, 5), "Lost")
	await tree.process_frame
	rival.add_belief(Balance.MISSIONARY_COST * 4.0)  # Its god spends on other things meanwhile.
	god.send_missionary()
	preacher.global_position = Vector3(0, 5, 50)  # Set down somewhere odd.
	preacher.state = Villager.State.IDLE
	for _k: int in int(Balance.MISSIONARY_TIMEOUT / 0.5) + 2:
		god.step(0.5)
	check(god.missionary == null, "after a while the mission is over")
	god._mission_timer = 0.0
	god.step(0.5)
	check(god.missionary != null, "and another can be sent")


func test_conversion_keeps_homes() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var house := rival.build_house(Vector3(40, 5, 20))
	var a := _person(rival, Vector3(40, 5, 15), "A")
	var b := _person(rival, Vector3(41, 5, 15), "B")
	await tree.process_frame
	rival.assign_homes()
	check(a.home == house and b.home == house, "they live together")
	player.absorb(rival)
	check(a.home == house and b.home == house and house.residents.size() == 2, "and still do after conversion")


func test_an_uncured_plague_death_shakes_devotion() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var victim := _person(rival, Vector3(40, 5, 5), "Victim")
	var other := _person(rival, Vector3(44, 5, 5), "Other")
	await tree.process_frame
	var before := rival.devotion
	other.die("splat")
	check_near(rival.devotion, before, 0.0001, "an ordinary death leaves faith alone")
	victim.die("plague")
	check_near(rival.devotion, before - Balance.PLAGUE_DEVOTION_LOSS, 0.0001, "a plague death their god let happen shakes it")
