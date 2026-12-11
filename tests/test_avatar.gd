extends TestCase
## The Avatar great miracle: the god's own body, built of banked souls,
## rising out of the ground, hunting the good god's people and stamping
## them flat, then coming apart.


## The player's store at (-30, 0); the good village's at (30, 0).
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
	player.build_storehouse(Vector3(-30, 5, 0))
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	rival.set_physics_process(false)
	add(rival)
	rival.build_storehouse(Vector3(30, 5, 0))
	var caster := MiracleCaster.new()
	caster.settlement = player
	add(caster)
	return {"terrain": terrain, "player": player, "rival": rival, "caster": caster}


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _rise(player: Settlement, at: Vector3) -> Avatar:
	var avatar := Avatar.create(at, player, 7)
	add(avatar)
	avatar.set_physics_process(false)
	return avatar


func test_the_avatar_costs_belief_celebrants_and_souls() -> void:
	var w := _world()
	var player: Settlement = w.player
	var caster: MiracleCaster = w.caster
	await tree.process_frame
	var index := MiracleDefs.BAR.find(MiracleDefs.Kind.AVATAR)
	check(index >= 0 and MiracleCaster.key_label(index) == "/", "on the bar, on the / key")
	check(MiracleDefs.souls(MiracleDefs.Kind.AVATAR) == Balance.RITUAL_SIZE, "a ring of celebrants")
	check(MiracleDefs.harvest(MiracleDefs.Kind.AVATAR) == Balance.AVATAR_SOULS, "and banked souls")
	caster.select(index)
	player.belief = 200.0
	player.souls = Balance.AVATAR_SOULS - 1
	check(caster.check(Vector3(-20, 5, 0)).contains("soul"), "not without the souls")
	player.souls = Balance.AVATAR_SOULS
	check(caster.check(Vector3(-20, 5, 0)) != "", "nor without a ring")


func test_it_climbs_out_of_the_ground() -> void:
	var w := _world()
	var player: Settlement = w.player
	var avatar := _rise(player, Vector3(-20, 5, 0))
	await tree.process_frame
	var body := avatar.get_node("Body") as Node3D
	check(body != null, "it has a body")
	check(avatar._height > 10.0, "a giant's (%.1f m)" % avatar._height)
	check(body.position.y < -avatar._height * 0.9, "still under the ground")
	check(not avatar._materials.is_empty(), "drawn with the avatar's own shader")
	avatar.step(Balance.AVATAR_RISE_TIME * 0.5)
	check(body.position.y > -avatar._height * 0.5 and body.position.y < 0.0, "climbing out")
	avatar.step(Balance.AVATAR_RISE_TIME * 0.5 + 0.01)
	check(is_zero_approx(body.position.y) and avatar.is_walking(), "then standing, and walking")


func test_it_hunts_and_stamps_the_good_gods_people() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var avatar := _rise(player, Vector3(0, 5, 0))
	var near := _person(rival, Vector3(14, 5, 0), "Near")
	var mine := _person(player, Vector3(-6, 5, 0), "Mine")
	var watcher := _person(rival, Vector3(30, 5, 6), "Watcher")
	await tree.process_frame
	avatar.step(Balance.AVATAR_RISE_TIME + 0.01)
	check(avatar.find_quarry() == near, "it hunts the nearest of the good god's people, not yours")
	var start := avatar.global_position
	var t := 0.0
	while near.is_alive() and t < 20.0:
		avatar.step(0.1)
		t += 0.1
	check(avatar.global_position.distance_to(start) > 3.0, "it strides after them")
	check(not near.is_alive() and near.cause_of_death == "trampled", "and stamps them flat (%s)" % near.cause_of_death)
	check(avatar.killed() >= 1, "it counts them")
	check(mine.is_alive(), "its own people it leaves alone, at a distance")
	check(watcher.fear > 0.0, "everyone near is terrified")
	check(rival.awe > 0.0, "and the good god's people are awed (%.3f)" % rival.awe)


func test_a_stamp_kills_throws_and_wrecks() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var avatar := _rise(player, Vector3(0, 5, 0))
	var under := _person(rival, Vector3(20, 5, 0), "Under")
	var beside := _person(rival, Vector3(25, 5, 0), "Beside")
	var house := rival.build_house(Vector3(20, 5, 4))
	await tree.process_frame
	var health_before: float = Structure.of(house).integrity if Structure.of(house) else 1.0
	check(avatar.stomp(Vector3(20, 5, 0)) == 1, "one under the foot dies")
	check(not under.is_alive(), "crushed")
	check(beside.is_alive() and beside.state == Villager.State.AIRBORNE, "the one beside is thrown down")
	if Structure.of(house):
		check(Structure.of(house).integrity < health_before, "and the house nearby cracks")


func test_it_comes_apart_when_its_time_is_up() -> void:
	var w := _world()
	var player: Settlement = w.player
	var avatar := _rise(player, Vector3(-20, 5, 0))
	await tree.process_frame
	avatar.step(Balance.AVATAR_RISE_TIME + 0.01)
	var t := 0.0
	while avatar.is_walking() and t < Balance.AVATAR_TIME + 5.0:
		avatar.step(0.5)
		t += 0.5
	check(not avatar.is_walking() and avatar.phase == Avatar.Phase.DISSOLVE, "after its time it comes apart")
	check_near(t, Balance.AVATAR_TIME, 1.0, "on time (%.1f s)" % t)
	avatar.step(Balance.AVATAR_DISSOLVE_TIME + 0.1)
	await tree.process_frame
	check(not is_instance_valid(avatar), "and is gone")


func test_it_turns_on_prey_beside_or_behind_it() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var avatar := _rise(player, Vector3(10, 5, 0))
	var behind := _person(rival, Vector3(10, 5, 2.5), "Behind")
	_person(rival, Vector3(30, 5, 6), "Watcher")  # An empty village converts at the first fright.
	await tree.process_frame
	avatar.step(Balance.AVATAR_RISE_TIME + 0.01)
	avatar.rotation.y = 0.0  # Facing -Z, away from them.
	var t := 0.0
	while behind.is_alive() and t < 10.0:
		avatar.step(0.1)
		t += 0.1
	check(not behind.is_alive(), "someone standing just behind it is turned on and stamped (%.1f s)" % t)


func test_it_neither_rises_from_nor_wades_the_sea() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var terrain: Terrain = w.terrain
	var caster: MiracleCaster = w.caster
	caster.select(MiracleDefs.BAR.find(MiracleDefs.Kind.AVATAR))
	player.belief = 500.0
	player.souls = 500
	# A pond by the store, inside the influence.
	for j: int in 65:
		for i: int in 65:
			var p := Vector2(i * 2.0 - 64.0, j * 2.0 - 64.0)
			if absf(p.x + 30.0) < 6.0 and absf(p.y - 20.0) < 6.0:
				terrain.heights[j * 65 + i] = -3.0
	check(player.in_influence(Vector3(-30, 0, 20)), "(the pond is inside the influence)")
	check(caster.check(Vector3(-30, -3, 20)) == Quips.avatar_no_water(), "it won't rise out of the water")
	# A channel between it and its prey.
	for j: int in 65:
		for i: int in 65:
			var x := i * 2.0 - 64.0
			if x > 6.0 and x < 14.0:
				terrain.heights[j * 65 + i] = -10.0
	var avatar := _rise(player, Vector3(0, 5, 0))
	var across := _person(rival, Vector3(22, 5, 0), "Across")
	await tree.process_frame
	avatar.step(Balance.AVATAR_RISE_TIME + 0.01)
	check(avatar.find_quarry() == across, "it wants the one across the water")
	for _k: int in 40:
		avatar.step(0.1)
	check(avatar.quarry != across and across in avatar._out_of_reach, "but gives them up rather than wade")
	check(across.is_alive(), "who lives")
