extends TestCase
## Rituals done properly: the ring's power building at the altar, and the
## ceremonies the god orders (the Feast of Fear and the Blood Night).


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
	add(player)
	player.set_physics_process(false)
	Settlement.player = player
	player.build_storehouse(Vector3(-40, 5, -40))
	var altar := player.build_altar(Vector3(10, 5, 0))
	altar.set_physics_process(false)
	return {"terrain": terrain, "player": player, "altar": altar}


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _run(people: Array, altar: Altar, seconds: float, rite: Ceremony = null) -> void:
	var t := 0.0
	while t < seconds:
		for v in people:
			if is_instance_valid(v) and v.is_alive() and not v.is_held:
				v.tick(0.1)
		if is_instance_valid(altar):
			altar._physics_process(0.1)
		if rite and is_instance_valid(rite) and not rite.is_queued_for_deletion():
			rite.step(0.1)
		t += 0.1


func _ring(player: Settlement, altar: Altar, count: int) -> Array[Villager]:
	var ring: Array[Villager] = []
	for k: int in count:
		var v := _person(player, Vector3(0, 5, -8 + k * 2.0), "Ring %d" % k)
		ring.append(v)
		Jobs.give_order(v, altar, altar.global_position)
	_run(ring, altar, 12.0)
	return ring


func test_a_full_ring_builds_power_that_cheapens_a_great_miracle() -> void:
	var w := _world()
	var player: Settlement = w.player
	var altar: Altar = w.altar
	var caster := MiracleCaster.new()
	caster.settlement = player
	add(caster)
	await tree.process_frame
	var ring := _ring(player, altar, Balance.RITUAL_SIZE)
	check(altar.celebrants().size() == Balance.RITUAL_SIZE, "the ring is kneeling")
	check(altar.charge > 0.0 and not altar.is_charged(), "and the power is building (%.2f)" % altar.charge)
	caster.select(MiracleDefs.BAR.find(MiracleDefs.Kind.HELLFIRE))
	check_near(caster.cost_at(Vector3(-20, 5, -20)), Balance.HELLFIRE_COST, 0.01, "full price while it builds")
	_run(ring, altar, Balance.RITUAL_CHARGE_TIME)
	check(altar.is_charged(), "after a while it is at full power")
	check_near(caster.cost_at(Vector3(-20, 5, -20)), Balance.HELLFIRE_COST * (1.0 - Balance.RITUAL_CHARGED_DISCOUNT), 0.01, "and a great miracle comes cheaper")
	player.belief = 200.0
	var hellfire = caster.cast(Vector3(-20, 5, -20))
	check(hellfire is Hellfire, "cast")
	check_near(player.belief, 200.0 - Balance.HELLFIRE_COST * (1.0 - Balance.RITUAL_CHARGED_DISCOUNT), 0.01, "at the lower price")
	check(altar.charge == 0.0 and altar.flare > 0.9, "the power is spent in a flare")
	if hellfire is Hellfire:
		hellfire.queue_free()
	# A broken ring loses what it built.
	var survivor := _person(player, Vector3(0, 5, 12), "Late")
	altar.charge = 0.5
	_run([survivor], altar, Balance.RITUAL_DISCHARGE_TIME + 0.5)
	check(altar.charge == 0.0, "an incomplete ring can't hold the power")


func test_the_feast_of_fear() -> void:
	var w := _world()
	var player: Settlement = w.player
	var altar: Altar = w.altar
	await tree.process_frame
	player.belief = 100.0
	check(Ceremony.check(Ceremony.Kind.FEAST, player).contains("food"), "a feast needs food")
	player.add_resource("food", 100)
	check(Ceremony.check(Ceremony.Kind.FEAST, player) != "", "and guests")
	var guests: Array[Villager] = []
	for k: int in 6:
		var v := _person(player, Vector3(-20 + k * 3.0, 5, 20), "Guest %d" % k)
		v.despair = 0.5
		v.fear = 0.0
		guests.append(v)
	guests[3].despair = 0.75
	var rite := Ceremony.hold(Ceremony.Kind.FEAST, player)
	check(rite != null, "the feast begins")
	check_near(player.belief, 100.0 - Balance.FEAST_BELIEF, 0.01, "it costs belief")
	check(player.stock.food == 100 - Balance.FEAST_FOOD, "and food")
	check(rite.attendees.size() == 6, "everyone free comes (%d)" % rite.attendees.size())
	check(Ceremony.check(Ceremony.Kind.FEAST, player) != "", "one ceremony at a time")
	rite.set_physics_process(false)
	_run(guests, altar, Balance.CEREMONY_GATHER_TIME + 1.0, rite)
	check(rite.phase == Ceremony.Phase.PROCESSION, "they walk round the altar")
	var near := 0
	for v in guests:
		var d := Vector2(v.global_position.x - altar.global_position.x, v.global_position.z - altar.global_position.z).length()
		if d > Balance.CEREMONY_RING_MIN - 1.5 and d < Balance.CEREMONY_RING_MAX + 1.5:
			near += 1
	check(near >= 5, "round the altar (%d of 6)" % near)
	_run(guests, altar, Balance.FEAST_TIME + 1.0, rite)
	check(rite.victim == guests[3], "the god takes the most despairing")
	_run(guests, altar, 20.0, rite)
	check(not guests[3].is_alive(), "on the slab")
	check(not is_instance_valid(rite) or rite.is_queued_for_deletion(), "and the feast is over")
	check(player.feast_time > 0.0, "its afterglow lasts")
	check(guests[0].despair < 0.5 - Balance.FEAST_RELIEF + 0.05, "despair lifted (%.2f)" % guests[0].despair)
	check(guests[0].fear > 0.0, "fear sharpened")
	check(guests[0].state != Villager.State.CEREMONY, "and they go back to their lives")


func test_blood_night() -> void:
	var w := _world()
	var player: Settlement = w.player
	var altar: Altar = w.altar
	var souls := Souls.new()
	add(souls)
	souls.set_physics_process(false)
	var temple := player.build_temple(Vector3(-30, 5, 30))
	await tree.process_frame
	player.belief = 100.0
	check(Ceremony.check(Ceremony.Kind.BLOOD_NIGHT, player).contains("celebrants"), "it needs a ring")
	var ring := _ring(player, altar, Balance.RITUAL_SIZE)
	var rite := Ceremony.hold(Ceremony.Kind.BLOOD_NIGHT, player)
	check(rite != null, "the Blood Night begins")
	rite.set_physics_process(false)
	_run(ring, altar, Balance.CEREMONY_GATHER_TIME + Balance.BLOOD_RITE_TIME + Balance.BLOOD_KILL_EVERY * Balance.RITUAL_SIZE + 3.0, rite)
	var dead := 0
	for v in ring:
		if not v.is_alive() and v.cause_of_death == "ritual":
			dead += 1
	check(dead == Balance.RITUAL_SIZE, "the ring dies (%d)" % dead)
	check(player.blood_night, "the moon turns red")
	check(Ceremony.check(Ceremony.Kind.BLOOD_NIGHT, player) != "", "only one a night")
	# Every death inside the influence feeds the god; every soul comes home.
	var belief := player.belief
	var victim := _person(player, Vector3(12, 5, 6), "Kofi")
	victim.die("burned")
	check_near(player.belief, belief + Balance.BLOOD_DEATH_BELIEF, 0.01, "a death feeds the god")
	check(Souls.catcher_for(Vector3(55, 5, -55)).get("target") == temple, "and the temple reaches the whole island")
	player.blood_night = false
	check(Souls.catcher_for(Vector3(55, 5, -55)).is_empty(), "but not on an ordinary night")
