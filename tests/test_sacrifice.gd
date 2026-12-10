extends TestCase
## The altar, sacrifice, celebrants and the Hellfire great miracle.


## Flat ground at 5 m with beaches, a storehouse and an altar at (12, 0).
func _world(radius := 60.0, cells := 64) -> Dictionary:
	var terrain := Terrain.new()
	var verts := cells + 1
	var half := cells * 1.0
	terrain.cells = cells
	terrain.cell_size = 2.0
	terrain.verts_per_side = verts
	terrain.half_extent = half
	terrain.heights.resize(verts * verts)
	for j: int in verts:
		for i: int in verts:
			var p := Vector2(i * 2.0 - half, j * 2.0 - half)
			terrain.heights[j * verts + i] = clampf((radius - p.length()) * 0.5, -10.0, 5.0)
	add(terrain)
	var settlement := Settlement.new()
	settlement.terrain = terrain
	settlement.set_physics_process(false)
	add(settlement)
	settlement.build_storehouse(Vector3(-15, 5, 0))
	var altar := settlement.build_altar(Vector3(12, 5, 0))
	altar.set_physics_process(false)
	var fire := FireSystem.new()
	fire.set_physics_process(false)
	add(fire)
	return {"terrain": terrain, "settlement": settlement, "altar": altar, "fire": fire}


func _villager(settlement: Settlement, at: Vector3, villager_name: String, child := false) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name, child)
	v.hunger = -1000.0
	v.set_physics_process(false)  # Ticked by hand, with the altar.
	return v


## Ticks villagers and the altar together for [param seconds].
func _run(villagers: Array, altar: Altar, seconds: float, step := 0.1) -> void:
	var t := 0.0
	while t < seconds:
		for v: Villager in villagers:
			if is_instance_valid(v) and v.is_alive() and not v.is_held:
				v.tick(step)
		if is_instance_valid(altar):
			altar._physics_process(step)
		t += step


## Picks [param v] up and sets them down gently at [param point], as the
## god hand does.
func _hand_drop(v: Villager, point: Vector3) -> Jobs.Job:
	v.grab()
	v.follow(point + Vector3.UP * 8.0)
	var job := Jobs.assign_from_drop(v, point)
	v.drop_at(point)
	return job


func test_the_altar_can_be_built() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	check(BuildingDefs.MENU.has(BuildingDefs.Kind.ALTAR), "the altar is in the build menu")
	check(BuildingDefs.create(BuildingDefs.Kind.ALTAR, w.terrain) is Altar, "and builds an altar")
	check(settlement.can_place(BuildingDefs.Kind.ALTAR, Vector3(12, 5, 25)) == "", "a second altar may go elsewhere")
	check(settlement.altars().size() == 1, "the settlement knows its altar")
	check(settlement.in_influence(Vector3(12, 5, 40)), "the altar spreads the god's influence")


func test_a_villager_dropped_on_the_altar_is_sacrificed() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var altar: Altar = w.altar
	var v := _villager(settlement, Vector3(0, 5, 6), "Ama")
	await tree.process_frame
	settlement.belief = 0.0
	var job := _hand_drop(v, altar.global_position + Vector3(1.5, 0, 1.0))
	check(job == Jobs.Job.NONE, "dropped by the altar, she takes no job")
	_run([v], altar, 0.5)
	check(v.is_offered(), "she is laid on the slab")
	check(altar.has_victim(v), "and the ceremony begins")
	check(altar.is_on_slab(v.global_position), "on the slab itself")
	check(v.fear > 0.5, "terrified by the handling and the slab")
	_run([v], altar, Balance.SACRIFICE_TIME + 0.2)
	check(not v.is_alive() and v.cause_of_death == "sacrificed", "then she is sacrificed")
	check_near(settlement.belief, Balance.SACRIFICE_BELIEF, 1.0, "calm before the hand took her, she is worth the base")
	check_near(altar.glut, Balance.ALTAR_GLUT_PER_SACRIFICE, 0.01, "and the altar is a little glutted")


func test_snatched_off_the_altar_survives() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var altar: Altar = w.altar
	var v := _villager(settlement, Vector3(0, 5, 6), "Kofi")
	await tree.process_frame
	_hand_drop(v, altar.global_position)
	_run([v], altar, 0.5)
	check(v.is_offered(), "he is on the slab")
	v.grab()
	check(not altar.has_victim(v), "picking him up stops the ceremony")
	_run([v], altar, 3.0)
	check(v.is_alive(), "and he lives")
	v.drop_at(Vector3(-5, 5, 8))
	_run([v], altar, 1.0)
	check(v.is_alive() and v.is_on_foot(), "set down away from the altar, he gets up")
	check(absf(v.rotation.x) < 0.01, "standing, not lying")


func test_the_altar_gone_the_victim_climbs_down() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var altar: Altar = w.altar
	var v := _villager(settlement, Vector3(0, 5, 6), "Esi")
	await tree.process_frame
	_hand_drop(v, altar.global_position)
	_run([v], altar, 0.5)
	altar.queue_free()
	await tree.process_frame
	_run([v], null, 2.0)
	check(v.is_alive() and v.is_on_foot(), "with no altar, she gets up and walks off")


func test_offerings_are_worth_more_or_less() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var altar: Altar = w.altar
	var adult := _villager(settlement, Vector3(0, 5, 6), "Yaw")
	var child := _villager(settlement, Vector3(0, 5, 8), "Abla", true)
	await tree.process_frame
	adult.fear = 0.0
	child.fear = 0.0
	var base := altar.offering_value(adult)
	check_near(base, Balance.SACRIFICE_BELIEF, 0.01, "a calm adult is worth the base")
	check_near(altar.offering_value(child), base * Balance.SACRIFICE_CHILD, 0.01, "a child less")
	check_near(altar.offering_value(adult, true), base * Balance.SACRIFICE_CRUDE, 0.01, "a crude death less again")
	adult.broken = true
	check_near(altar.offering_value(adult), base * Balance.SACRIFICE_BROKEN, 0.01, "the broken are worth the most")
	adult.broken = false
	adult.fear_before_hand = 1.0
	check_near(altar.offering_value(adult), base * (1.0 + Balance.SACRIFICE_FEAR_BONUS), 0.01, "terror brought to the altar adds value")
	adult.fear = 1.0
	adult.fear_before_hand = 0.0
	check_near(altar.offering_value(adult), base, 0.01, "terror from the handling doesn't")
	check_near(altar.offering_value(adult, true), base * (1.0 + Balance.SACRIFICE_FEAR_BONUS) * Balance.SACRIFICE_CRUDE, 0.01, "a crude death counts whatever terror they died in")
	adult.fear = 0.0
	altar.glut = 0.5
	check_near(altar.offering_value(adult), base * 0.5, 0.01, "a glutted altar pays less")
	altar._physics_process(60.0)
	check_near(altar.glut, 0.5 - Balance.ALTAR_GLUT_RECOVERY * 60.0, 0.001, "and the glut drains away")


func test_dying_on_the_altar_counts_crudely() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var altar: Altar = w.altar
	var v := _villager(settlement, Vector3(0, 5, 6), "Kwame")
	var watcher := _villager(settlement, Vector3(5, 5, 6), "Adjoa")
	await tree.process_frame
	watcher.despair = 0.5
	settlement.belief = 0.0
	v.fear = 0.0
	v.global_position = altar.slab_point()
	v.die("splat")
	check_near(settlement.belief, Balance.SACRIFICE_BELIEF * Balance.SACRIFICE_CRUDE, 0.5, "thrown onto the altar, it still counts, for less")
	check(watcher.despair < 0.5, "and onlookers feel some relief (despair %.2f)" % watcher.despair)
	var far := _villager(settlement, Vector3(-30, 5, 0), "Kojo")
	await tree.process_frame
	var before := settlement.belief
	far.die("splat")
	check_near(settlement.belief, before, 0.01, "dying elsewhere gives nothing")


func test_celebrants_kneel_in_a_ring() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var altar: Altar = w.altar
	var ring: Array[Villager] = []
	for k: int in 6:
		ring.append(_villager(settlement, Vector3(0, 5, -6 + k * 2.0), "Celebrant %d" % k))
	await tree.process_frame
	for v in ring:
		check(Jobs.give_order(v, altar, altar.global_position) == Jobs.Job.CELEBRANT, "ordered to the altar, %s becomes a celebrant" % v.villager_name)
	_run(ring, altar, 12.0)
	check(altar.celebrants().size() == 6, "all six kneel (%d)" % altar.celebrants().size())
	for a: int in ring.size():
		var d := Vector2(ring[a].global_position.x - altar.global_position.x, ring[a].global_position.z - altar.global_position.z).length()
		check(absf(d - Altar.RING_RADIUS) < 1.0, "in a ring around the altar (%.1f m)" % d)
		for b: int in range(a + 1, ring.size()):
			check(ring[a].global_position.distance_to(ring[b].global_position) > 1.0, "each in a spot of their own")
	check(settlement.ritual_altar() == altar, "the altar is ready for a ritual")
	var child := _villager(settlement, Vector3(0, 5, 10), "Small", true)
	await tree.process_frame
	check(Jobs.give_order(child, altar, altar.global_position) == Jobs.Job.NONE, "children can't be celebrants")


func test_hellfire_consumes_the_ring() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var altar: Altar = w.altar
	var fire: FireSystem = w.fire
	var caster := MiracleCaster.new()
	caster.settlement = settlement
	add(caster)
	var ring: Array[Villager] = []
	for k: int in Balance.RITUAL_SIZE + 1:
		ring.append(_villager(settlement, Vector3(0, 5, -6 + k * 2.0), "Soul %d" % k))
	var trees: Array[TreeProp] = []
	for k: int in 12:
		var t := TreeProp.new()
		t.position = Vector3(-30 + (k % 4) * 8.0, 5, -35 + (k / 4) * 8.0)
		add(t)
		trees.append(t)
	await tree.process_frame
	settlement.belief = 200.0
	caster.select(MiracleDefs.BAR.find(MiracleDefs.Kind.HELLFIRE))
	var target := Vector3(-18, 5, -27)
	check(caster.cast(target) == null, "with no celebrants, hellfire can't be cast")
	check_near(settlement.belief, 200.0, 0.01, "and costs nothing")
	for v in ring:
		Jobs.give_order(v, altar, altar.global_position)
	_run(ring, altar, 12.0)
	check(altar.celebrants().size() == Balance.RITUAL_SIZE + 1, "the ring is kneeling")
	settlement.belief = 200.0  # They prayed a little while they knelt.
	var hellfire = caster.cast(target)
	check(hellfire is Hellfire, "with a full ring, hellfire falls")
	check_near(settlement.belief, 200.0 - Balance.HELLFIRE_COST, 0.01, "it costs belief")
	var dead := 0
	for v in ring:
		if not v.is_alive() and v.cause_of_death == "ritual":
			dead += 1
	check(dead == Balance.RITUAL_SIZE, "and consumes exactly one ring (%d)" % dead)
	check(altar.celebrants().size() == 1, "the spare celebrant is left kneeling")
	if hellfire is Hellfire:
		hellfire.set_physics_process(false)
		for _k: int in 200:
			if not is_instance_valid(hellfire) or hellfire.is_queued_for_deletion():
				break
			hellfire._physics_process(0.1)
		check(hellfire.is_queued_for_deletion(), "the rain of fire ends by itself")
		var burning := 0
		for t in trees:
			if fire.is_burning(t):
				burning += 1
		check(burning >= 2, "and sets the land below alight (%d trees)" % burning)


func test_a_freed_victim_is_forgotten() -> void:
	var w := _world()
	var altar: Altar = w.altar
	var victim := _villager(w.settlement, Vector3(0, 5, 6), "Vanished")
	await tree.process_frame
	_hand_drop(victim, altar.global_position)
	_run([victim], altar, 0.5)
	check(altar.has_victim(victim), "the victim is on the altar")
	victim.free()  # Gone mid-ceremony.
	altar._physics_process(0.1)
	check(altar._victims.is_empty(), "and forgotten once freed, without errors")


func test_a_reprieved_victim_goes_back_to_work() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var altar: Altar = w.altar
	var v := _villager(settlement, Vector3(0, 5, 6), "Esi")
	await tree.process_frame
	v.set_job(Jobs.Job.WOODCUTTER, Vector3(-30, 5, 20))
	_hand_drop(v, altar.global_position)
	_run([v], altar, 0.5)
	check(v.is_offered() and v.job == Jobs.Job.NONE, "on the slab she has no job")
	v.grab()
	check(v.job == Jobs.Job.WOODCUTTER and v.work_center.distance_to(Vector3(-30, 5, 20)) < 0.1, "snatched back, she is a woodcutter again")


func test_a_victim_whose_altar_vanishes_goes_back_to_work() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var altar: Altar = w.altar
	var v := _villager(settlement, Vector3(0, 5, 6), "Kwame")
	await tree.process_frame
	v.set_job(Jobs.Job.QUARRIER, Vector3(-30, 5, 20))
	_hand_drop(v, altar.global_position)
	_run([v], altar, 0.5)
	check(v.is_offered(), "on the slab")
	altar.free()
	_run([v], null, 0.2)
	check(v.is_alive() and v.job == Jobs.Job.QUARRIER, "the altar gone, he climbs down and goes back to quarrying")


func test_handling_twice_does_not_sweeten_the_offering() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var v := _villager(s, Vector3(0, 5, 4), "Twice")
	v.fear = 0.1
	v.grab()
	v.drop_at(Vector3(0, 5, 4))
	check_near(v.fear_before_hand, 0.1, 0.001, "the first grab notes how frightened they were")
	v.grab()
	check_near(v.fear_before_hand, 0.1, 0.001, "a second grab soon after doesn't count the first one's fright")
	v.drop_at(Vector3(0, 5, 4))
	v._since_handled = Balance.HANDLING_MEMORY
	v.fear = 0.5
	v.grab()
	check_near(v.fear_before_hand, 0.5, 0.001, "long after, it's their own fear again")
