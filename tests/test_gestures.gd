extends TestCase
## Roadmap 61: the god's gestures. A slap frightens everyone who sees it and
## makes the god's own work harder; a flick sends someone tumbling, alive; a
## point sends a zealot or soldiers where the finger points.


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
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	rival.set_physics_process(false)
	add(rival)
	rival.build_storehouse(Vector3(60, 5, 0))
	_person(rival, Vector3(70, 5, 20), "Elder")
	return {"terrain": terrain, "player": player, "rival": rival, "fire": fire}


func _person(settlement: Settlement, at: Vector3, villager_name: String, job := Jobs.Job.NONE) -> Villager:
	var v := settlement.spawn_villager(at, job, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func test_a_slap_puts_an_idle_follower_to_work_and_frightens_the_rest() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var field := player.build_now(BuildingDefs.Kind.FIELD, Vector3(-60, 5, 20))
	await tree.process_frame
	var lazy := _person(player, Vector3(-60, 5, 10), "Kwame")
	var onlooker := _person(player, Vector3(-55, 5, 10), "Esi")
	var far_away := _person(player, Vector3(-60, 5, -40), "Far")
	await tree.process_frame
	check(lazy.is_idle_follower(), "standing about")
	check(Gestures.slap(lazy, Vector3.FORWARD), "the slap lands")
	check(lazy.state == Villager.State.AIRBORNE, "and knocks them off their feet")
	check(lazy.job == Jobs.Job.FARMER and field != null, "they go off to the nearest work (%s)" % Jobs.job_name(lazy.job))
	check(lazy.fear >= Balance.SLAP_FEAR - 0.001, "frightened")
	var unslapped := 1.0 + lazy.fear * Balance.FEAR_WORK_BONUS
	check(is_equal_approx(player.work_multiplier(lazy), unslapped * Balance.SLAP_WORK_BOOST), "and working harder for it")
	check(onlooker.fear > 0.0 and far_away.fear == 0.0, "the onlookers are frightened, and nobody further off")
	lazy.smarting = 0.01
	lazy._physics_process(0.1)
	check(lazy.smarting == 0.0 and is_equal_approx(player.work_multiplier(lazy), unslapped), "until the sting fades")


func test_a_slapped_stranger_loses_hope_and_works_no_harder() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	await tree.process_frame
	var theirs := _person(rival, Vector3(60, 5, 10), "Ayo")
	theirs.hope = 0.5
	Gestures.slap(theirs, Vector3.RIGHT)
	check(theirs.hope < 0.5, "a good villager slapped by the god loses hope (%.2f)" % theirs.hope)
	check(theirs.smarting == 0.0, "and their work is none of your concern")


func test_a_flick_sends_them_tumbling_and_they_land_alive() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var v := _person(player, Vector3(-60, 5, 10), "Kofi")
	check(Gestures.flick(v, Vector3(1, 0, 0)), "flicked")
	check(v.state == Villager.State.AIRBORNE, "into the air")
	check(v.linear_velocity.x > 5.0 and v.linear_velocity.y > 0.0, "away along the ground (%s)" % v.linear_velocity)
	check(Vector2(Balance.FLICK_SPEED, Balance.FLICK_LIFT).length() < Balance.LETHAL_IMPACT_SPEED, "too gentle to kill on landing")
	var reach := 2.0 * Balance.FLICK_LIFT / 9.8 * Balance.FLICK_SPEED
	check(reach > 8.0, "and far enough to cross a field (%.1f m)" % reach)
	check(v._harmless_flight, "nobody they land on is crushed")


func test_a_point_sends_a_zealot_or_soldiers() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	await tree.process_frame
	var house := rival.build_now(BuildingDefs.Kind.HOUSE, Vector3(50, 5, 12))
	await tree.process_frame
	var zealot := _person(player, Vector3(-50, 5, 0), "Kwesi")
	zealot.zealot = true
	check(Gestures.point(tree, house.global_position, player) == Gestures.POINT_DEED, "pointing at a good house sends a zealot")
	check(zealot.state == Villager.State.DEED and zealot.deed == Villager.Deed.ARSON and zealot.deed_target == house, "to burn it")
	var soldiers: Array[Villager] = []
	for k: int in 5:
		soldiers.append(_person(player, Vector3(-50 + k, 5, -10), "Soldier%d" % k, Jobs.Job.SOLDIER))
	var ground := Vector3(62, 5, -14)
	check(rival.in_influence(ground), "a spot in the good village")
	check(Gestures.point(tree, ground, player) == Gestures.POINT_RAID, "pointing at the good village's ground sends soldiers")
	var raiding := soldiers.filter(func(s: Villager) -> bool: return s.state == Villager.State.RAIDING).size()
	check(raiding == Balance.POINT_SOLDIERS, "the nearest few of them (%d)" % raiding)


func test_a_point_singles_out_one_of_your_own() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var v := _person(player, Vector3(-60, 5, 10), "Abena")
	check(Gestures.point(tree, v.global_position, player) == Gestures.POINT_SINGLED, "the finger falls on one of yours")
	check(v.fear >= Balance.POINT_FEAR - 0.001, "who is terrified (%.2f)" % v.fear)
	check(Gestures.point(tree, Vector3(-20, 5, -60), player) == Gestures.POINT_NOBODY, "pointing at empty ground sends nobody")


func test_the_hand_poses_and_waits_between_gestures() -> void:
	var model := HandModel.new()
	add(model)
	await tree.process_frame
	model.play_gesture("point", 1.0)
	var curls := model._finger_curls()
	check(curls[0] == 0.0 and curls[1] == 1.0 and curls[3] == 1.0, "pointing: the index out, the rest curled")
	model.play_gesture("flick", 0.5)
	check(model._finger_curls()[0] == 1.0, "a flick starts with the finger held back")
	model.gesture_phase = 0.6
	check(model._finger_curls()[0] < 0.0, "and lets it go")
	model._process(1.0)
	check(model.gesture == "", "a gesture ends")
	var hand := GodHand.new()
	add(hand)
	await tree.process_frame
	hand.mode = GodHand.Mode.HOLDING
	check(not hand.begin_gesture(Gestures.Kind.SLAP), "no gestures with something in the hand")
	hand.mode = GodHand.Mode.HOVER
	check(hand.begin_gesture(Gestures.Kind.POINT), "a point with the hand free")
	check(not hand.begin_gesture(Gestures.Kind.SLAP), "one at a time")
