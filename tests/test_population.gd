extends TestCase
## Meals, homes, births and children.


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
			terrain.heights[j * 65 + i] = 5.0 if p.length() < 50.0 else -10.0
	add(terrain)
	var settlement := Settlement.new()
	settlement.terrain = terrain
	settlement.set_physics_process(false)  # Tests drive simulate_life themselves.
	add(settlement)
	settlement.build_storehouse(Vector3(0, 5, 0))
	return {"terrain": terrain, "settlement": settlement}


## Runs the village for [param seconds], walking its people too, since a
## child needs its parents to get home first.
func _live(settlement: Settlement, seconds: float, step := 0.5) -> void:
	var t := 0.0
	while t < seconds:
		settlement.simulate_life(step)
		for villager in settlement.villagers.duplicate():
			if is_instance_valid(villager) and villager.is_alive() and not villager.is_held:
				villager.tick(step)
		t += step


func test_villagers_eat_what_they_carry() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var v := settlement.spawn_villager(Vector3(5, 5, 5), Jobs.Job.NONE, "Agnes")
	await tree.process_frame
	v.hunger = 0.0
	v.rations = 2
	_live(settlement, Balance.MEAL_INTERVAL * 2.0 + 1.0)
	check(v.rations == 0, "two meals eaten from her own pocket (%d left)" % v.rations)
	check(v.hunger < 1.0 and v.is_alive(), "and she is not hungry, store or no store")


func test_the_hungry_fetch_food_from_the_store() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var v := settlement.spawn_villager(Vector3(20, 5, 20), Jobs.Job.NONE, "Agnes")
	await tree.process_frame
	v.set_physics_process(false)
	v.rations = 0
	v.hunger = Balance.FETCH_FOOD_AT - 0.1
	settlement.add_resource("food", 20)
	_live(settlement, 1.0)
	check(v.state != Villager.State.TO_STORE, "nobody goes for food before they are peckish")
	v.hunger = Balance.FETCH_FOOD_AT
	_live(settlement, Balance.FOOD_CHECK_INTERVAL + 0.5)
	check(v.state == Villager.State.TO_STORE, "out of food, she walks to the store")
	_live(settlement, 25.0)
	check(v.rations == Balance.RATION_MEALS, "and fills her pockets (%d meals)" % v.rations)
	check(settlement.stock.food == 20 - Balance.RATION_MEALS * Balance.FOOD_PER_MEAL, "from the store (%d left)" % settlement.stock.food)


func test_workers_top_up_when_they_deliver() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var v := settlement.spawn_villager(Vector3(12, 5, 12), Jobs.Job.NONE, "Kofi")
	await tree.process_frame
	v.set_physics_process(false)
	v.hunger = -1000.0
	v.rations = 1
	settlement.add_resource("food", 30)
	v.carrying = "wood"
	v.carry_amount = 5
	v._next_task()
	_live(settlement, 25.0)
	check(settlement.stock.wood == 5, "the wood is delivered")
	check(v.rations == Balance.RATION_MEALS, "and lunch picked up on the way out (%d meals)" % v.rations)


func test_starvation_kills() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var v := settlement.spawn_villager(Vector3(5, 5, 5), Jobs.Job.NONE, "Ned")
	await tree.process_frame
	v.hunger = 0.0
	v.rations = 0
	_live(settlement, Balance.MEAL_INTERVAL * (Balance.STARVE_AFTER_MEALS - 0.2))
	check(v.is_alive(), "hungry but still alive for a while")
	_live(settlement, Balance.MEAL_INTERVAL * 0.5)
	check(not v.is_alive() and v.cause_of_death == "starved", "an empty store starves him")


func test_homes_are_assigned_up_to_capacity() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var house := settlement.build_house(Vector3(15, 5, 0))
	var people: Array[Villager] = []
	for k: int in 6:
		people.append(settlement.spawn_villager(Vector3(5, 5, k), Jobs.Job.NONE, "V%d" % k))
	await tree.process_frame
	settlement.assign_homes()
	check(house.residents.size() == Balance.HOUSE_CAPACITY, "the house fills up (%d)" % house.residents.size())
	check(settlement.housed_count() == Balance.HOUSE_CAPACITY, "the rest are homeless")
	people[0].die("splat")
	people[1].die("splat")
	settlement.assign_homes()
	check(settlement.housed_count() == Balance.HOUSE_CAPACITY, "the dead's beds go to the homeless")


func test_a_couple_with_food_has_children() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var house := settlement.build_house(Vector3(15, 5, 0))
	var a := settlement.spawn_villager(Vector3(5, 5, 5), Jobs.Job.NONE, "Agnes")
	var b := settlement.spawn_villager(Vector3(5, 5, 6), Jobs.Job.NONE, "Bram")
	await tree.process_frame
	settlement.add_resource("food", 200)
	_live(settlement, Balance.BIRTH_INTERVAL * 1.4)
	check(settlement.child_count() >= 1, "a child is born (%d)" % settlement.child_count())
	_live(settlement, Balance.BIRTH_INTERVAL * 3.0)
	check(house.residents.size() == Balance.HOUSE_CAPACITY, "births stop when the house is full (%d)" % house.residents.size())
	check(settlement.living_count() == Balance.HOUSE_CAPACITY, "no more than the house holds")
	check(a.is_alive() and b.is_alive(), "the parents are fed")


func test_lonely_adults_move_in_together() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var east := settlement.build_house(Vector3(20, 5, 0))
	var west := settlement.build_house(Vector3(-20, 5, 0))
	var a := settlement.spawn_villager(Vector3(18, 5, 4), Jobs.Job.NONE, "Agnes")
	var b := settlement.spawn_villager(Vector3(-18, 5, 4), Jobs.Job.NONE, "Bram")
	await tree.process_frame
	settlement.assign_homes()
	check(a.home != null and a.home == b.home, "the last two adults share a house, not one each")
	check(east.adult_count() + west.adult_count() == 2, "and both are still housed")
	settlement.add_resource("food", 200)
	_live(settlement, Balance.BIRTH_INTERVAL * 1.4)
	check(settlement.child_count() >= 1, "so the village can still grow")


func test_a_full_house_lends_an_adult_to_a_lonely_one() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var full := settlement.build_house(Vector3(20, 5, 0))
	var lonely := settlement.build_house(Vector3(-20, 5, 0))
	var parents: Array[Villager] = []
	for k: int in 2:
		parents.append(settlement.spawn_villager(Vector3(20, 5, 4 + k), Jobs.Job.NONE, "P%d" % k))
	for k: int in 2:
		full.move_in(settlement.spawn_villager(Vector3(20, 5, 6 + k), Jobs.Job.NONE, "C%d" % k, true))
	for p in parents:
		full.move_in(p)
	var alone := settlement.spawn_villager(Vector3(-20, 5, 4), Jobs.Job.NONE, "Alone")
	lonely.move_in(alone)
	await tree.process_frame
	settlement.assign_homes()
	check(lonely.adult_count() == 2, "the lonely house gets a partner from the full one (%d)" % lonely.adult_count())
	check(full.adult_count() == 1 and full.residents.size() == 3, "the full house keeps its children")
	settlement.assign_homes()
	check(lonely.adult_count() == 2 and full.adult_count() == 1, "and it settles there")


func test_matchmaking_does_not_shuffle_for_nothing() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var full := settlement.build_house(Vector3(20, 5, 0))
	var widowed := settlement.build_house(Vector3(-20, 5, 0))
	for k: int in 2:
		full.move_in(settlement.spawn_villager(Vector3(20, 5, 4 + k), Jobs.Job.NONE, "P%d" % k))
		full.move_in(settlement.spawn_villager(Vector3(20, 5, 6 + k), Jobs.Job.NONE, "C%d" % k, true))
		widowed.move_in(settlement.spawn_villager(Vector3(-20, 5, 6 + k), Jobs.Job.NONE, "W%d" % k, true))
	var parent := settlement.spawn_villager(Vector3(-20, 5, 4), Jobs.Job.NONE, "Widow")
	widowed.move_in(parent)
	await tree.process_frame
	settlement.assign_homes()
	check(full.adult_count() == 2 and widowed.adult_count() == 1, "a move that leaves no bed for a child isn't made")
	check(parent.home == widowed, "the widow stays put")


func test_no_children_without_food_or_home() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	settlement.spawn_villager(Vector3(5, 5, 5), Jobs.Job.NONE, "Agnes")
	settlement.spawn_villager(Vector3(5, 5, 6), Jobs.Job.NONE, "Bram")
	await tree.process_frame
	settlement.add_resource("food", 200)
	_live(settlement, Balance.BIRTH_INTERVAL * 2.0)
	check(settlement.child_count() == 0, "no births without a house")
	settlement.build_house(Vector3(15, 5, 0))
	settlement.take_resource("food", 1000)
	for v in settlement.villagers:
		v.hunger = -10.0  # Not the point of this test.
	_live(settlement, Balance.BIRTH_INTERVAL * 2.0)
	check(settlement.child_count() == 0, "no births with an empty store")


func test_children_grow_up_and_cannot_work_until_then() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var house := settlement.build_house(Vector3(15, 5, 0))
	var child := settlement.spawn_child(house)
	await tree.process_frame
	child.hunger = -100.0
	child.set_job(Jobs.Job.WOODCUTTER, Vector3.ZERO)
	check(child.job == Jobs.Job.NONE, "a child can't be a woodcutter")
	check(Jobs.give_order(child, null, Vector3(10, 5, 10)) == Jobs.Job.NONE, "orders just move them")
	_live(settlement, Balance.CHILD_GROWTH_TIME + 1.0)
	check(not child.is_child, "the child grows up")
	child.set_job(Jobs.Job.WOODCUTTER, Vector3.ZERO)
	check(child.job == Jobs.Job.WOODCUTTER, "and can work")


func test_it_takes_a_woman_and_a_man() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var east := settlement.build_house(Vector3(20, 5, 0))
	var west := settlement.build_house(Vector3(-20, 5, 0))
	var a := settlement.spawn_villager(Vector3(18, 5, 4), Jobs.Job.NONE, "Ama", false, 1)
	var b := settlement.spawn_villager(Vector3(18, 5, 5), Jobs.Job.NONE, "Abeni", false, 1)
	var c := settlement.spawn_villager(Vector3(-18, 5, 4), Jobs.Job.NONE, "Kofi", false, 0)
	var d := settlement.spawn_villager(Vector3(-18, 5, 5), Jobs.Job.NONE, "Kwesi", false, 0)
	await tree.process_frame
	for v in [a, b]:
		east.move_in(v)
	for v in [c, d]:
		west.move_in(v)
	check(not Settlement.has_parents(east) and not Settlement.has_parents(west), "two women, or two men, make no children")
	settlement.assign_homes()
	check(Settlement.has_parents(east) and Settlement.has_parents(west), "so they swap until each house has a couple")
	settlement.add_resource("food", 400)
	_live(settlement, Balance.BIRTH_INTERVAL * 1.4)
	check(settlement.child_count() >= 2, "and both have children (%d)" % settlement.child_count())


func test_the_village_keeps_its_women_and_men_even() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	for k: int in 10:
		settlement.spawn_villager(Vector3(k * 2.0 - 10.0, 5, 6), Jobs.Job.NONE, "P%d" % k)
	check(settlement.women_count() == 5, "ten people, five of them women (%d)" % settlement.women_count())


## A house with a woman and a man in it, both out at work in the yard.
func _home_couple(settlement: Settlement) -> Dictionary:
	var house := settlement.build_house(Vector3(15, 5, 0))
	var woman := settlement.spawn_villager(Vector3(5, 5, 8), Jobs.Job.NONE, "Ama", false, 1)
	var man := settlement.spawn_villager(Vector3(4, 5, 8), Jobs.Job.NONE, "Kofi", false, 0)
	for v in [woman, man]:
		v.set_physics_process(false)  # The test walks them.
		v.hunger = -1000.0
		house.move_in(v)
	settlement.add_resource("food", 200)
	return {"house": house, "woman": woman, "man": man}


func _walk(people: Array, seconds: float, step := 0.1) -> void:
	var t := 0.0
	while t < seconds:
		for v: Villager in people:
			v.tick(step)
		t += step


func test_a_child_takes_a_couple_going_home_together() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var c := _home_couple(settlement)
	var house: House = c.house
	var woman: Villager = c.woman
	var man: Villager = c.man
	await tree.process_frame
	house.birth_timer = 0.0
	settlement._breed(house, 0.1)
	check(woman.state == Villager.State.TRYST and man.state == Villager.State.TRYST, "the birth timer calls the couple home")
	check(settlement.child_count() == 0, "no child before they get there")
	settlement._breed(house, Balance.TRYST_TIME + 1.0)
	check(not house.is_rocking() and settlement.child_count() == 0, "nothing happens while they are still walking")
	_walk([woman, man], 12.0)
	check(woman.indoors and man.indoors, "both go inside")
	check(not woman.visible and not man.visible and woman.collision_layer == 0, "out of sight and out of the hand's reach")
	settlement._breed(house, 0.5)
	check(house.is_rocking(), "the house rocks")
	settlement._breed(house, Balance.TRYST_TIME)
	check(settlement.child_count() == 1, "and then there is a child")
	check(not house.is_rocking() and house.tryst.is_empty(), "the house is still again")
	check(woman.visible and man.visible and not woman.indoors and woman.collision_layer != 0, "the parents come out")
	check(woman.state != Villager.State.TRYST and man.tryst_house == null, "and go back to what they were doing")


func test_a_tryst_is_off_if_one_of_them_dies() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var c := _home_couple(settlement)
	var house: House = c.house
	var woman: Villager = c.woman
	var man: Villager = c.man
	await tree.process_frame
	settlement.start_tryst(house)
	_walk([woman, man], 12.0)
	settlement._breed(house, 0.5)
	check(house.is_rocking(), "under way")
	man.die("test")
	check(man.visible, "nobody dies unseen")
	settlement._breed(house, 0.1)
	check(house.tryst.is_empty() and not house.is_rocking(), "the house stops rocking")
	check(not woman.indoors and woman.state != Villager.State.TRYST, "and she comes out")
	check(settlement.child_count() == 0, "with no child")
	check(house.birth_timer > 0.0, "and the house tries again later")


func test_a_tryst_is_off_if_one_of_them_is_grabbed_on_the_way() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var c := _home_couple(settlement)
	var house: House = c.house
	var woman: Villager = c.woman
	var man: Villager = c.man
	await tree.process_frame
	settlement.start_tryst(house)
	woman.grab()
	woman.release(Vector3.ZERO)
	_walk([man], 12.0)
	settlement._breed(house, Balance.TRYST_TIME + 1.0)
	check(house.tryst.is_empty() and not man.indoors, "he doesn't wait in there alone")
	check(settlement.child_count() == 0, "and there is no child")


func test_busy_people_are_not_called_home() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var c := _home_couple(settlement)
	var house: House = c.house
	var man: Villager = c.man
	await tree.process_frame
	man.carrying = "wood"
	check(not settlement.start_tryst(house), "a man with a load finishes the job first")
	check(house.tryst.is_empty() and man.state != Villager.State.TRYST, "and nobody goes home yet")
	man.carrying = ""
	check(settlement.start_tryst(house), "once his hands are free, they go")
