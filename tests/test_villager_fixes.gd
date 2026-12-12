extends TestCase
## Regression tests for villager states that used to stick: the hand's
## wriggle after a drop into the prison or the ring, the fire bucket, shows
## that outlived a throw, people knocked while indoors, stale marches to the
## prison, the hanged raised still dangling, and a zealot's arson from afar.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 80
	terrain.cell_size = 2.0
	terrain.verts_per_side = 81
	terrain.half_extent = 80.0
	terrain.heights.resize(81 * 81)
	terrain.heights.fill(5.0)
	add(terrain)
	terrain.build()
	var player := Settlement.new()
	player.terrain = terrain
	add(player)
	player.set_physics_process(false)
	Settlement.player = player
	player.build_storehouse(Vector3(-40, 5, 0))
	var jail := player.build_now(BuildingDefs.Kind.PRISON, Vector3(-20, 5, -20)) as Prison
	jail.set_physics_process(false)
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	add(rival)
	rival.set_physics_process(false)
	rival.build_storehouse(Vector3(40, 5, 0))
	var keeper := _person(rival, Vector3(44, 5, 6), "Keeper")  # An empty village would be taken over.
	return {"terrain": terrain, "player": player, "rival": rival, "jail": jail, "keeper": keeper}


func _person(settlement: Settlement, at: Vector3, villager_name: String, female := 0) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name, false, female)
	v.hunger = -1000.0
	v.set_physics_process(false)
	v.idle_for = 5.0
	return v


func _set_down(v: Villager, point: Vector3) -> void:
	v.grab()
	Jobs.assign_from_drop(v, point)
	v.drop_at(point)
	for k: int in 20:
		v.tick(0.1)


## Sent home out of the rain and indoors.
func _shelter(v: Villager, house: House) -> void:
	house.move_in(v)
	v.downpour_frame = Engine.get_physics_frames() + 100000
	v.go_shelter()
	for k: int in 100:
		v.tick(0.1)
		if v.indoors:
			break


func test_set_down_in_the_prison_or_the_ring_they_stop_wriggling() -> void:
	var w := _world()
	var jail: Prison = w.jail
	var player: Settlement = w.player
	await tree.process_frame
	var v := _person(player, jail.global_position + Vector3(6, 0, 6), "Ama")
	_set_down(v, jail.global_position)
	check(v.state == Villager.State.IMPRISONED, "locked up")
	check(v.model().pose == VillagerModel.Pose.NORMAL, "standing in the cell, not wriggling in the hand")
	var t := 0.0
	while jail.holds(v) and t < 600.0:
		jail.step(1.0)
		t += 1.0
	v.tick(0.1)
	check(not v.confined() and v.model().pose == VillagerModel.Pose.NORMAL, "and let out on their own feet")
	var arena := player.build_now(BuildingDefs.Kind.ARENA, Vector3(0, 5, -40)) as Node3D
	arena.set_physics_process(false)
	var kofi := _person(player, Vector3(6, 5, -34), "Kofi")
	_set_down(kofi, arena.global_position)
	check(kofi.state == Villager.State.FIGHTING, "in the ring")
	check(kofi.model().pose == VillagerModel.Pose.NORMAL, "on his feet to fight")


func test_set_down_in_the_ring_their_load_is_taken_off_them() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var arena := player.build_now(BuildingDefs.Kind.ARENA, Vector3(0, 5, -40)) as Node3D
	arena.set_physics_process(false)
	var v := _person(player, Vector3(6, 5, -34), "Kofi")
	v.carrying = "wood"
	v.carry_amount = 5
	v.model().set_carry("wood")
	_set_down(v, arena.global_position)
	check(v.state == Villager.State.FIGHTING, "in the ring")
	check(v.carrying == "" and v.carry_amount == 0, "his load dropped")
	check(v.model().carry_kind() == "", "and not shown overhead")


func test_a_zealot_sneaks_all_the_way_to_set_a_fire() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var fire := FireSystem.new()
	add(fire)
	await tree.process_frame
	var house := rival.build_now(BuildingDefs.Kind.HOUSE, Vector3(45, 5, 12)) as Node3D
	var z := _person(player, Vector3(-40, 5, 12), "Kwesi")
	z.zealot = true
	var start := z.global_position
	z.begin_deed(Villager.Deed.ARSON, house)
	z.tick(0.1)
	check(not fire.is_burning(house), "no fire lit from 85 m away")
	check(z.state == Villager.State.DEED and z.model().sneaking, "they set off, sneaking")
	for k: int in 1200:
		z.tick(0.1)
		if fire.is_burning(house):
			break
	check(fire.is_burning(house), "the house is alight once they get there")
	check(z.global_position.distance_to(start) > 60.0, "after walking there")
	check(Vector2(z.global_position.x - house.global_position.x, z.global_position.z - house.global_position.z).length() < 8.0, "lit from beside the wall")


func test_knocked_out_of_a_house_they_come_out() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var house := player.build_now(BuildingDefs.Kind.HOUSE, Vector3(-30, 5, 20)) as House
	var v := _person(player, Vector3(-30, 5, 26), "Ama")
	_shelter(v, house)
	check(v.indoors and not v.visible, "sheltering indoors")
	v.knock(Vector3(2, 3, 0), true)
	check(not v.indoors and v.visible and v.collision_layer != 0, "blown out of the house, seen and grabbable")
	v._stand_up()
	v.downpour_frame = -100000
	for k: int in 50:
		v.tick(0.1)
	check(v.visible and v.collision_layer != 0, "and still out after landing")


func test_marched_from_indoors_they_walk_out_and_the_held_cannot_be() -> void:
	var w := _world()
	var jail: Prison = w.jail
	var player: Settlement = w.player
	await tree.process_frame
	var house := player.build_now(BuildingDefs.Kind.HOUSE, Vector3(-30, 5, 20)) as House
	var v := _person(player, Vector3(-30, 5, 26), "Ama")
	_shelter(v, house)
	check(v.march_to(jail), "a jailer fetches them out")
	check(not v.indoors and v.visible, "out of the house first")
	var held := _person(player, Vector3(-30, 5, 10), "Kofi")
	held.grab()
	check(not held.march_to(jail), "nobody is marched out of the god's hand")
	check(held.state == Villager.State.HELD and not held.is_marched(), "they stay in it")


func test_the_fire_bucket_is_put_down_whatever_stops_the_firefighting() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var v := _person(player, Vector3(-30, 5, 10), "Ama")
	v.model().set_carry("water")
	v.state = Villager.State.FIREFIGHTING
	v.grab()
	check(v.model().carry_kind() == "", "grabbed: the bucket is dropped")
	v.release(Vector3.ZERO)
	v._stand_up()
	var kofi := _person(player, Vector3(-30, 5, 16), "Kofi")
	kofi.model().set_carry("water")
	kofi.state = Villager.State.FIREFIGHTING
	kofi.flee_from(Vector3(-30, 5, 26))
	kofi.tick(0.1)
	check(kofi.model().carry_kind() == "", "running from a raider: the bucket is dropped")


func test_thrown_or_knocked_they_leave_the_show() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var v := _person(player, Vector3(-30, 5, 10), "Ama")
	var fan := _person(player, Vector3(-27, 5, 10), "Kofi")
	var g := VillageLife.Gathering.new()
	g.kind = VillageLife.Gathering.Kind.STORY
	g.village = player
	g.spot = Vector3(-30, 5, 10)
	g.performer = v
	g.members.append(v)
	g.members.append(fan)
	v.begin_leisure(Villager.Leisure.PERFORM, g, g.spot)
	fan.begin_leisure(Villager.Leisure.WATCH, g, g.slot(0))
	v.tick(0.1)
	v.grab()
	v.release(Vector3(10, 5, 0))
	v.global_position = Vector3(-10, 5, 10)
	v._stand_up()
	v.tick(0.1)
	check(v.leisure == Villager.Leisure.NONE and not v.is_performing(), "a thrown storyteller lands no longer telling")
	fan.knock(Vector3(3, 4, 0), true)
	check(fan.leisure == Villager.Leisure.NONE and not g.living().has(fan), "a knocked listener is out of the audience")


func test_a_stale_march_to_the_prison_locks_nobody_up() -> void:
	var w := _world()
	var jail: Prison = w.jail
	var player: Settlement = w.player
	await tree.process_frame
	var v := _person(player, Vector3(-40, 5, 20), "Ama")
	v.march_to(jail)
	v.tick(0.1)
	v.set_job(Jobs.Job.WOODCUTTER, Vector3(-40, 5, 20))
	check(not v.is_marched() and v._jail == null, "given work: the march is off")
	var kofi := _person(player, Vector3(-40, 5, 26), "Kofi")
	kofi.march_to(jail)
	kofi.tick(0.1)
	kofi.knock(Vector3(1, 2, 0), true)
	check(kofi._jail == null, "knocked flat: the march is off")
	var esi := _person(player, Vector3(-36, 5, 26), "Esi")
	esi.march_to(jail)
	esi.tick(0.1)
	esi.flee_from(jail.gate_point())  # Running the other way.
	for k: int in 200:
		esi.tick(0.1)
		if esi.state != Villager.State.MOVING:
			break
	check(esi.state != Villager.State.IMPRISONED and not jail.holds(esi), "stopping short of the gate, they aren't locked up there")


func test_a_mortician_whose_morgue_is_gone_drops_the_body() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var morgue := player.build_now(BuildingDefs.Kind.MORGUE, Vector3(-10, 5, 30)) as Morgue
	var v := _person(player, Vector3(-12, 5, 24), "Ama")
	v.set_job(Jobs.Job.MORTICIAN, morgue.global_position, morgue)
	v.carrying = "body"
	v.haul_kind = "human"
	v.state = Villager.State.HAULING
	morgue.free()
	for k: int in 5:
		v.tick(0.1)
	check(v.state != Villager.State.HAULING, "no longer hauling to nowhere")
	check(v.carrying == "" and v.model().carry_kind() == "", "the body is dropped")


func test_the_hanged_raised_get_down_and_move() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var gibbet := player.build_now(BuildingDefs.Kind.GIBBET, Vector3(-30, 5, 20)) as Gibbet
	var v := _person(player, Vector3(-30, 5, 24), "Ama")
	check(gibbet.hang(v), "hanged")
	var m := v.model()
	v.rise()
	check(v.is_alive() and v.undead, "raised")
	check(not m._hanging, "no longer held still in the dangle")
	if m._anim:
		check(m._anim.speed_scale > 0.0, "the clips play again")
		m._process(0.1)
		check(m._anim.is_playing() and m._anim.current_animation == "idle", "standing, idle")
		m.walking = true
		m._process(0.1)
		check(m._anim.current_animation == "shamble", "and shambling when they walk")


func test_the_raised_leave_their_pastime_and_their_age_behind() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var v := _person(player, Vector3(-30, 5, 10), "Ama")
	v.age = Balance.ELDER_AGE + 1.0
	v.refresh_look()
	check(v.model()._elder, "old, with a staff")
	v.begin_leisure(Villager.Leisure.WATCH, null, Vector3(-28, 5, 10))
	v.die("plague")
	v.rise()
	check(v.leisure == Villager.Leisure.NONE, "risen, not still watching a show")
	check(not v.model()._elder, "no elder's stoop or staff on the dead")
	if v.model()._anim:
		check_near(v.model()._anim.speed_scale, 1.0, 0.001, "at the dead's own pace")


func test_a_champion_walks_where_he_is_sent() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var champ := _person(player, Vector3(-30, 5, 0), "Champ")
	champ.make_champion()
	var to := Vector3(-25, 5, 10)
	Jobs.give_order(champ, null, to)
	check(champ.job == Jobs.Job.SOLDIER and champ.champion, "still a soldier")
	check(champ.state == Villager.State.MOVING and champ.destination().distance_to(to) < 0.1, "walking there")
	var field := player.build_now(BuildingDefs.Kind.FIELD, Vector3(-20, 5, 30)) as Node3D
	Jobs.give_order(champ, field, field.global_position)
	check(champ.job == Jobs.Job.SOLDIER, "but he won't farm")


func test_zealots_leave_the_gods_spies_alone() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var keeper: Villager = w.keeper
	var zealotry := Zealotry.new()
	add(zealotry)
	await tree.process_frame
	var z := _person(player, Vector3(20, 5, 0), "Kwesi")
	z.zealot = true
	var spy := _person(rival, Vector3(22, 5, 0), "Esi")
	spy.spy_for = player
	check(zealotry._target_person(z, rival) == keeper, "the nearest of theirs who isn't the god's spy")
	z.begin_deed(Villager.Deed.KIDNAP, spy)
	check(not z._deed_valid(), "and a spy isn't dragged home")


func test_the_artists_irons_stay_hidden_until_someone_is_chained() -> void:
	var model := VillagerModel.new()
	add(model)
	var irons := model.find_child("shackles", true, false) as Node3D
	if irons == null:
		check(true, "no authored irons in this model")
		return
	check(not irons.visible, "a free villager wears no chains")
	model.set_shackled(true)
	check(irons.visible, "the prisoner does")
	model.set_shackled(false)
	check(not irons.visible, "and is free of them again")
