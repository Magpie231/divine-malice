extends TestCase
## The gibbet: a villager set down on it by the hand is hanged; while the
## body hangs the village stays afraid round it, and good villagers who see
## it within the god's influence are awed.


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
	var gibbet := player.build_now(BuildingDefs.Kind.GIBBET, Vector3(-20, 5, 0)) as Gibbet
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	add(rival)
	rival.set_physics_process(false)
	rival.build_storehouse(Vector3(40, 5, 0))
	_person(rival, Vector3(44, 5, 6), "Keeper")  # An empty village would be taken over.
	return {"terrain": terrain, "player": player, "rival": rival, "gibbet": gibbet}


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


## The hand setting [param v] down gently at [param point], and the drop
## playing out.
func _set_down(v: Villager, point: Vector3) -> void:
	Jobs.assign_from_drop(v, point)
	v.drop_at(point)
	for k: int in 20:
		v.tick(0.1)


func test_a_villager_set_down_on_the_gibbet_is_hanged() -> void:
	var w := _world()
	var gibbet: Gibbet = w.gibbet
	await tree.process_frame
	check(BuildingDefs.MENU.has(BuildingDefs.Kind.GIBBET), "the gibbet is in the build menu")
	check(BuildingDefs.MENU_KEYS[BuildingDefs.MENU.find(BuildingDefs.Kind.GIBBET)] == "G", "on the G key")
	check(InputMap.has_action("build_choice_%d" % BuildingDefs.MENU.size()), "with an action to match")
	check(Settlement.building_word(gibbet) == "gibbet" and SaveGame._type_of(gibbet) == "gibbet", "named for the feed and the save")
	var v := _person(w.player, Vector3(-25, 5, 4), "Kofi")
	_set_down(v, gibbet.global_position)
	check(not v.is_alive() and v.cause_of_death == "hanged", "hanged")
	check(gibbet.is_occupied() and gibbet.body == v, "and left hanging")
	check(v.global_position.distance_to(gibbet.feet_point()) < 0.1, "from the arm, off the ground")
	check(not v.can_be_buried() and Morgue.body_kind(v) == "", "nobody cuts him down to bury or sew")
	var next := _person(w.player, Vector3(-25, 5, 6), "Kwame")
	_set_down(next, gibbet.global_position)
	check(next.is_alive(), "one at a time: the next is set down on the ground")
	var child := w.player.spawn_villager(Vector3(-25, 5, 8), Jobs.Job.NONE, "Small", true) as Villager
	child.set_physics_process(false)
	check(Jobs.nearest_gibbet(tree, gibbet.global_position) == null, "an occupied gibbet takes nobody")


func test_the_body_keeps_the_village_afraid_and_awes_the_good() -> void:
	var w := _world()
	var gibbet: Gibbet = w.gibbet
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	await tree.process_frame
	var near := _person(player, Vector3(-20, 5, 10), "Near")
	var far := _person(player, Vector3(-20, 5, 10 + Balance.GIBBET_RADIUS + 10.0), "Far")
	var captive := _person(rival, Vector3(-18, 5, -2), "Captive")
	var onlooker := _person(rival, Vector3(-14, 5, -8), "Onlooker")
	_person(rival, Vector3(42, 5, 4), "AtHome")
	_set_down(captive, gibbet.global_position)
	check(not captive.is_alive() and gibbet.is_occupied(), "a captive from the good village can be hanged too")
	near.fear = 0.0
	far.fear = 0.0
	var awe_before := rival.awe
	gibbet._haunt(1.0)
	check(near.fear >= Balance.GIBBET_FEAR, "those near the gibbet can't calm down (%.2f)" % near.fear)
	check(far.fear < Balance.GIBBET_FEAR, "those out of sight of it can")
	check(player.in_influence(onlooker.global_position), "the onlooker stands on the god's land")
	check(rival.awe > awe_before, "and the good god's people who see it are awed")
	gibbet.body.global_position += Vector3(0, -3, 0)  # Taken down by the hand.
	check(not gibbet.is_occupied(), "taken down, the gibbet is empty again")


func test_a_gibbet_knocked_over_lets_its_body_down() -> void:
	var w := _world()
	var gibbet: Gibbet = w.gibbet
	await tree.process_frame
	var v := _person(w.player, Vector3(-25, 5, 4), "Kofi")
	_set_down(v, gibbet.global_position)
	gibbet.knock_down()
	check(not v.freeze, "the body falls")
	check(Jobs.nearest_gibbet(tree, Vector3(-20, 5, 0)) == null, "and the gibbet is gone")
