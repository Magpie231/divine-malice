extends TestCase
## The morgue: morticians fetch the dead and sew Abominations, which the god
## sends to hunt the good god's people.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 96
	terrain.cell_size = 2.0
	terrain.verts_per_side = 97
	terrain.half_extent = 96.0
	terrain.heights.resize(97 * 97)
	terrain.heights.fill(5.0)
	add(terrain)
	terrain.build()
	var player := Settlement.new()
	player.terrain = terrain
	player.set_physics_process(false)
	add(player)
	player.build_storehouse(Vector3(-60, 5, 0))
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	rival.set_physics_process(false)
	add(rival)
	rival.build_storehouse(Vector3(60, 5, 0))
	return {"terrain": terrain, "player": player, "rival": rival}


func _corpse(s: Settlement, at: Vector3, cause := "starved") -> Villager:
	var v := s.spawn_villager(at, Jobs.Job.NONE, "Corpse")
	v.set_physics_process(false)
	v.die(cause)
	v.freeze = true  # Lie still where they fell.
	v.linear_velocity = Vector3.ZERO
	v.dead_for = Balance.BURY_DELAY + 1.0
	return v


func _dead_goat(terrain: Terrain, at: Vector3) -> Goat:
	var goat := Goat.new()
	goat.terrain = terrain
	add(goat)
	goat.global_position = at
	goat.set_physics_process(false)
	goat.die("splat")
	return goat


func _abomination(owner: Settlement, terrain: Terrain, at: Vector3) -> Abomination:
	var a := Abomination.new()
	a.owner_village = owner
	a.terrain = terrain
	add(a)
	a.global_position = at
	a.home = at
	a.set_physics_process(false)
	return a


func test_morticians_fetch_the_dead_and_sew_an_abomination() -> void:
	var w := _world()
	var s: Settlement = w.player
	check(BuildingDefs.MENU.has(BuildingDefs.Kind.MORGUE), "the morgue is in the build menu")
	var morgue := s.build_now(BuildingDefs.Kind.MORGUE, Vector3(-40, 5, -20)) as Morgue
	await tree.process_frame
	check(Settlement.building_word(morgue) == "morgue", "it has a name for the feed")
	check(Jobs.job_for(morgue, morgue.global_position, false, w.terrain) == Jobs.Job.MORTICIAN, "dropped on it, a follower becomes a mortician")
	var a := _corpse(s, Vector3(-30, 5, -10))
	var b := _corpse(s, Vector3(-45, 5, -5))
	var burned := _corpse(s, Vector3(-35, 5, -12), "burned")
	_dead_goat(w.terrain, Vector3(-28, 5, -24))
	var far := _corpse(s, Vector3(-40 + Balance.MORGUE_REACH + 20.0, 5, -20))
	check(Morgue.body_kind(a) == "human" and Morgue.body_kind(burned) == "", "the burned are no use; the rest are")
	var mortician := s.spawn_villager(Vector3(-38, 5, -14), Jobs.Job.NONE, "Mortician")
	mortician.hunger = -1000.0
	mortician.set_physics_process(false)
	mortician.set_job(Jobs.Job.MORTICIAN, morgue.global_position, morgue)
	await tree.process_frame
	var hauled_a_body := false
	var t := 0.0
	while t < 200.0 and Abomination.count_of(tree, s) == 0:
		mortician.tick(0.1)
		if mortician.carrying == "body":
			hauled_a_body = true
		t += 0.1
	await tree.process_frame
	check(hauled_a_body, "the mortician carried the dead in")
	check(not is_instance_valid(a) and not is_instance_valid(b), "both bodies are gone from where they lay")
	check(is_instance_valid(burned) and is_instance_valid(far), "the burned and the far are left")
	check(Abomination.count_of(tree, s) == 1, "two people and a goat make an Abomination (after %.0f s)" % t)
	check(morgue.humans == 0 and morgue.beasts == 0 and morgue.progress == 0.0, "the parts are used up")
	for node in tree.get_nodes_in_group("abominations"):
		var abomination := node as Abomination
		check(abomination.owner_village == s and abomination.state == Abomination.State.LURK, "it lurks by the morgue, the god's")


func test_the_morgue_keeps_only_so_many_and_the_undead_are_no_use() -> void:
	var w := _world()
	var s: Settlement = w.player
	var morgue := s.build_now(BuildingDefs.Kind.MORGUE, Vector3(-40, 5, -20)) as Morgue
	await tree.process_frame
	var risen := _corpse(s, Vector3(-30, 5, -10))
	risen.undead = true
	check(Morgue.body_kind(risen) == "", "a fallen zombie is no use")
	morgue.humans = Balance.MORGUE_HUMANS_KEPT
	check(not morgue.wants("human") and morgue.wants("beast"), "a full slab wants no more people")
	morgue.beasts = Balance.ABOM_BEASTS
	morgue.humans = Balance.ABOM_HUMANS
	for k: int in Balance.ABOM_MAX:
		_abomination(s, w.terrain, Vector3(-30 - k * 3.0, 5, 10))
	check(not morgue.can_stitch(), "no more than %d of them at once" % Balance.ABOM_MAX)


func test_an_abomination_hunts_the_good_gods_people() -> void:
	var w := _world()
	var s: Settlement = w.player
	var rival: Settlement = w.rival
	var people: Array[Villager] = []
	for k: int in 6:
		var v := rival.spawn_villager(Vector3(55 + k * 1.5, 5, 6), Jobs.Job.NONE, "Good%d" % k)
		v.set_physics_process(false)
		people.append(v)
	var a := _abomination(s, w.terrain, Vector3(-50, 5, 0))
	await tree.process_frame
	a.grab()
	a.drop_at(Vector3(52, 5, 4))
	for k: int in 10:
		a.tick(0.1)
	check(a.is_hunting(), "set down in a good village, it hunts")
	var fear_before := 0.0
	var t := 0.0
	while t < 60.0 and a.kills == 0:
		a.tick(0.1)
		t += 0.1
	var dead := 0
	for v in people:
		if not v.is_alive():
			dead += 1
	check(a.kills > 0 and dead > 0, "it has killed (%d dead in %.0f s)" % [dead, t])
	var frightened := false
	for v in people:
		if v.is_alive() and v.fear > fear_before:
			frightened = true
	check(frightened, "and terrified the rest")


func test_soldiers_hack_an_abomination_apart() -> void:
	var w := _world()
	var s: Settlement = w.player
	var rival: Settlement = w.rival
	var soldier := rival.spawn_villager(Vector3(58, 5, 4), Jobs.Job.SOLDIER, "Guard")
	soldier.set_physics_process(false)
	soldier.freeze = true
	var a := _abomination(s, w.terrain, Vector3(59, 5, 4))
	a.state = Abomination.State.HUNT
	await tree.process_frame
	check(soldier.is_armed_soldier(), "a good soldier stands guard")
	var t := 0.0
	while t < 120.0 and a.is_alive():
		a._soldiers_strike(0.1)
		t += 0.1
	check(not a.is_alive(), "blow by blow, it comes apart (%.0f s)" % t)


func test_unleashed_abominations_march_on_the_good_village() -> void:
	var w := _world()
	var s: Settlement = w.player
	var a := _abomination(s, w.terrain, Vector3(-40, 5, 10))
	var b := _abomination(s, w.terrain, Vector3(-42, 5, 12))
	(w.rival as Settlement).spawn_villager(Vector3(62, 5, 6), Jobs.Job.NONE, "Good").set_physics_process(false)
	await tree.process_frame
	check(Abomination.idle_of(tree, s).size() == 2, "two lurk")
	check(Abomination.unleash(tree, s) == 2, "both are sent")
	check(a.state == Abomination.State.MARCH and a.target == w.rival, "off to the good village")
	var t := 0.0
	while t < 90.0 and not a.is_hunting():
		a.tick(0.1)
		b.tick(0.1)
		t += 0.1
	check(a.is_hunting(), "it arrives and starts hunting (%.0f s)" % t)


func test_abominations_fall_apart_and_are_saved() -> void:
	var w := _world()
	var s: Settlement = w.player
	var a := _abomination(s, w.terrain, Vector3(-40, 5, 10))
	a.hits = 3
	a.kills = 2
	await tree.process_frame
	var villages: Array = [s, w.rival]
	var entry := a.capture(villages)
	var copy := Abomination.restore(entry, villages, w.player.get_parent(), w.terrain)
	copy.set_physics_process(false)
	check(copy.owner_village == s and copy.hits == 3 and copy.kills == 2, "a saved one comes back as it was")
	copy.queue_free()
	a.life = 0.5
	a.tick(1.0)
	check(not a.is_alive(), "its time up, it falls apart")
