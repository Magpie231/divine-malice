extends TestCase
## Roadmap 70: tenements that grow a storey at a time while they're full,
## breed a couple to a storey, drop their top floors on the street when
## battered, and pass the plague round the whole block.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 64
	terrain.cell_size = 2.0
	terrain.verts_per_side = 65
	terrain.half_extent = 64.0
	terrain.heights.resize(65 * 65)
	terrain.heights.fill(5.0)
	add(terrain)
	var settlement := Settlement.new()
	settlement.terrain = terrain
	settlement.set_physics_process(false)
	add(settlement)
	settlement.build_storehouse(Vector3(-20, 5, 0))
	settlement.add_resource("food", 500)
	return {"terrain": terrain, "settlement": settlement}


func _tenement(s: Settlement, storeys := 1) -> Tenement:
	var t := s.build_now(BuildingDefs.Kind.TENEMENT, Vector3(10, 5, 0)) as Tenement
	if storeys > 1:
		t.restore(storeys, false, 0.0)
	return t


func _person(s: Settlement, at: Vector3, villager_name: String, female := -1) -> Villager:
	var v := s.spawn_villager(at, Jobs.Job.NONE, villager_name, false, female)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


## Fills [param t] with couples, [param inside] of them indoors.
func _fill(s: Settlement, t: Tenement, inside := false) -> Array[Villager]:
	var people: Array[Villager] = []
	for k: int in t.capacity:
		var v := _person(s, t.door_point(), "Lodger%d" % k, k % 2)
		t.move_in(v)
		if inside:
			v._go_inside()
		people.append(v)
	return people


func test_it_is_built_from_the_menu_on_its_own_key() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	check(BuildingDefs.MENU.has(BuildingDefs.Kind.TENEMENT), "the tenement is in the build menu")
	var k := BuildingDefs.MENU.find(BuildingDefs.Kind.TENEMENT)
	var action := "build_choice_%d" % (k + 1)
	check(Controls.DEFAULT_KEYS.has(action) and Controls.DEFAULT_KEYS[action] == [KEY_L], "on L by default")
	check(BuildingDefs.cost(BuildingDefs.Kind.TENEMENT).wood == Balance.TENEMENT_WOOD, "it costs wood and stone")
	var t := _tenement(s)
	await tree.process_frame
	check(BuildingDefs.is_kind(t, BuildingDefs.Kind.TENEMENT) and not BuildingDefs.is_kind(t, BuildingDefs.Kind.HOUSE), "a tenement, not a house, to the build menu")
	check(s.houses().has(t), "but a home to the village")
	check(t.storeys == 1 and t.capacity == Balance.TENEMENT_BEDS, "one storey of six beds to start")
	check(Settlement.building_word(t) == "tenement" and SaveGame._type_of(t) == "tenement", "named for the feed and the save")
	check(not Quips.building_summary(BuildingDefs.Kind.TENEMENT).is_empty(), "the menu says what it is for")


func test_a_full_tenement_pays_for_a_storey_and_a_follower_builds_it() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var t := _tenement(s)
	await tree.process_frame
	s.add_resource("wood", 200)
	s.add_resource("stone", 200)
	s.grow_tenements()
	check(not t.raising, "a tenement with beds to spare doesn't grow")
	_fill(s, t)
	var wood: int = s.stock.wood
	var stone: int = s.stock.stone
	s.grow_tenements()
	check(t.raising, "a full one does")
	check(s.stock.wood == wood - Balance.TENEMENT_STOREY_WOOD and s.stock.stone == stone - Balance.TENEMENT_STOREY_STONE, "paid for from the store")
	var builder := _person(s, t.global_position + Vector3(0, 0, 9), "Builder")
	# Everyone else in the tenement is busy elsewhere.
	for v in t.residents:
		v.state = Villager.State.SLEEPING
	s.repair_buildings()
	check(builder.repair_target == t and builder.is_repairing(), "an idle follower goes to build it")
	for k: int in 200:
		builder.tick(0.25)
		if not t.raising:
			break
	check(not t.raising and t.storeys == 2, "the storey is finished")
	check(t.capacity == 2 * Balance.TENEMENT_BEDS and t.has_room(), "with six more beds")
	check(not builder.is_repairing(), "and the builder goes back to work")
	check_near(t.wall_height(), Tenement.PLINTH + 2.0 * Tenement.STOREY, 0.01, "two storeys high")


func test_it_stops_at_five_storeys_and_waits_for_the_store() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var t := _tenement(s, Balance.TENEMENT_STOREYS)
	await tree.process_frame
	s.add_resource("wood", 500)
	s.add_resource("stone", 500)
	_fill(s, t)
	s.grow_tenements()
	check(t.capacity == Balance.TENEMENT_STOREYS * Balance.TENEMENT_BEDS and not t.raising, "five storeys is the top")
	var low := _tenement(s)
	low.position.x = -40.0
	_fill(s, low)
	s.take_resource("stone", s.stock.stone)
	s.grow_tenements()
	check(not low.raising, "no stone, no storey")


func test_every_storey_breeds_a_couple() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var t := _tenement(s, 3)
	var house := s.build_house(Vector3(-40, 5, 30))
	await tree.process_frame
	for k: int in 2:
		house.move_in(_person(s, house.door_point(), "Parent%d" % k, k))
	for k: int in 6:
		t.move_in(_person(s, t.door_point(), "Tenant%d" % k, k % 2))
	check(t.couples() == 3, "three couples in three storeys")
	check_near(s.birth_rate(t), 3.0 * s.birth_rate(house), 0.001, "breeding three times as fast as a house")
	var t1 := _tenement(s)
	t1.position.x = -40.0
	for k: int in 6:
		t1.move_in(_person(s, t1.door_point(), "Single%d" % k, k % 2))
	check(t1.couples() == 1, "one storey holds one couple at it, however many could be")


func test_battered_it_drops_its_top_storey_on_the_street() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var t := _tenement(s, 3)
	await tree.process_frame
	var people := _fill(s, t, true)
	var near := _person(s, t.to_global(Vector3(0, 0, Tenement.FOOTPRINT.y * 0.5 + 1.0)), "Passerby")
	var far := _person(s, t.global_position + Vector3(30, 0, 0), "FarAway")
	t._fall_rng.seed = 3
	var structure := Structure.of(t)
	structure._hurt(0.4)  # Integrity 0.6: below two thirds, above a half.
	check(t.storeys == 2 and t.capacity == 2 * Balance.TENEMENT_BEDS, "the top storey falls")
	var dead := 0
	for v in people:
		if not v.is_alive():
			dead += 1
			check(v.home == null, "the dead lose their bed")
	check(dead == Balance.TENEMENT_BEDS, "the sleepers up there die with it")
	check(t.residents.size() == 2 * Balance.TENEMENT_BEDS, "the rest keep their beds")
	check(not near.is_alive() or near.state == Villager.State.AIRBORNE, "someone beside it is crushed or flung clear")
	check(far.is_alive() and far.state != Villager.State.AIRBORNE, "someone across the village isn't")
	structure._hurt(0.15)  # 0.45: below a half.
	check(t.storeys == 1, "battered further, the next comes down")
	check(not t.raising, "nothing rising")


func test_the_whole_block_catches_the_plague_indoors() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var t := _tenement(s, 2)
	var house := s.build_house(Vector3(-40, 5, 30))
	await tree.process_frame
	var pestilence := Pestilence.new()
	pestilence.set_physics_process(false)
	add(pestilence)
	pestilence._rng.seed = 11
	var people: Array = []
	# A sick tenant on the ground floor and a well one upstairs, both indoors
	# and (as the game keeps them) both at the door.
	var sick := _person(s, t.door_point(), "Sick")
	var well := _person(s, t.door_point(), "Well")
	for v in [sick, well]:
		t.move_in(v)
		v._go_inside()
	pestilence.infect(sick)
	sick.health = Villager.Health.SICK
	# The same in a house.
	var hsick := _person(s, house.door_point(), "HouseSick")
	var hwell := _person(s, house.door_point(), "HouseWell")
	for v in [hsick, hwell]:
		house.move_in(v)
		v._go_inside()
	pestilence.infect(hsick)
	hsick.health = Villager.Health.SICK
	people = [sick, well, hsick, hwell]
	for k: int in 120:
		pestilence._spread(people, 0.5)
	check(well.health != Villager.Health.WELL, "a tenant catches it from the block")
	check(hwell.health == Villager.Health.WELL, "a house doesn't pass it round like that")


func test_storeys_and_the_rising_one_are_saved() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var t := _tenement(s, 3)
	await tree.process_frame
	t.raising = true
	t.raise_progress = 0.4
	var id := func(node: Object) -> int: return node.get_instance_id()
	var village := SaveGame._capture_village(s, id)
	var entry: Dictionary = {}
	for b: Dictionary in village.buildings:
		if b.type == "tenement":
			entry = b
	check(not entry.is_empty() and int(entry.storeys) == 3 and entry.raising and is_equal_approx(float(entry.raise_progress), 0.4), "saved with its storeys")
	entry.at = Transform3D(Basis(), Vector3(-40, 5, 30))
	var loaded := SaveGame._make_building(s, entry) as Tenement
	check(loaded != null and loaded.storeys == 3 and loaded.capacity == 3 * Balance.TENEMENT_BEDS, "loaded as tall as it was")
	check(loaded.raising and is_equal_approx(loaded.raise_progress, 0.4), "with the fourth storey still rising")
