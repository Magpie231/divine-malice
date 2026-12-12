extends TestCase
## Roadmap 79, the first part: shoals of fish that fishers take from, that
## move off when fished thin and grow back; the hand scooping a shoal; the
## fishing hut's drying rack.


## Land at 5 m west of x = 0, a beach, and sea from x = 15 out (6 m deep
## to x = 60, 30 m deep beyond).
func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 80
	terrain.cell_size = 2.0
	terrain.verts_per_side = 81
	terrain.half_extent = 80.0
	terrain.heights.resize(81 * 81)
	for j: int in 81:
		for i: int in 81:
			var x := i * 2.0 - 80.0
			var h := 5.0
			if x > 0.0:
				h = maxf(5.0 - x * 11.0 / 30.0, -6.0)
			if x > 60.0:
				h = -30.0
			terrain.heights[j * 81 + i] = h
	add(terrain)
	terrain.build()
	var player := Settlement.new()
	player.terrain = terrain
	add(player)
	player.set_physics_process(false)
	Settlement.player = player
	player.build_storehouse(Vector3(-40, 5, 0))
	var wildlife := Wildlife.new()
	wildlife.terrain = terrain
	wildlife.props = add(Node3D.new())
	add(wildlife)
	wildlife.set_physics_process(false)
	return {"terrain": terrain, "player": player, "wildlife": wildlife}


func _fisher(w: Dictionary, at: Vector3) -> Villager:
	var v: Villager = (w.player as Settlement).spawn_villager(at, Jobs.Job.FISHER, "Ama")
	v.hunger = -1000.0
	v.set_physics_process(false)
	v.job = Jobs.Job.FISHER
	return v


func test_fishers_take_from_the_nearest_shoal() -> void:
	var w := _world()
	var wildlife: Wildlife = w.wildlife
	var shoal := wildlife.add_shoal(Vector3(30, 0, 0), 60)
	shoal.set_physics_process(false)
	var far := wildlife.add_shoal(Vector3(40, 0, 60), 60)
	far.set_physics_process(false)
	await tree.process_frame
	var fisher := _fisher(w, Vector3(14, 0.5, 0))
	fisher._finish_work()
	check(fisher.carry_amount == Balance.FISH_LOAD, "a full load off the beach (%d)" % fisher.carry_amount)
	check(is_equal_approx(shoal.fish, 60.0 - Balance.FISH_LOAD), "taken from the shoal off the beach (%.0f)" % shoal.fish)
	check(is_equal_approx(far.fish, 60.0), "not the one further along")


func test_a_beach_with_no_shoal_in_reach_lands_little() -> void:
	var w := _world()
	var wildlife: Wildlife = w.wildlife
	wildlife.add_shoal(Vector3(55, 0, 70), 60).set_physics_process(false)
	await tree.process_frame
	var fisher := _fisher(w, Vector3(14, 0.5, -60))
	fisher._finish_work()
	check(fisher.carry_amount == roundi(Balance.FISH_LOAD * Balance.SHORE_FISH_BARE), "a poor catch with the shoals out of reach (%d)" % fisher.carry_amount)


func test_a_fished_thin_shoal_moves_off_and_grows_back() -> void:
	var w := _world()
	var wildlife: Wildlife = w.wildlife
	var shoal := wildlife.add_shoal(Vector3(30, 0, 0), 80)
	shoal.set_physics_process(false)
	await tree.process_frame
	var start := shoal.global_position
	shoal.take(70)
	check(shoal.fullness() < Balance.SHOAL_THIN, "fished thin")
	for _k: int in 600:
		shoal.step(0.1)
	check(shoal.global_position.x > start.x + 3.0, "it moves out into deeper water (%.1f -> %.1f)" % [start.x, shoal.global_position.x])
	check(shoal.fish > 10.0 + 55.0 / Balance.SHOAL_REGROW_TIME, "and grows back (%.0f)" % shoal.fish)


func test_birds_wheel_over_a_shoal_and_thin_with_it() -> void:
	var w := _world()
	var wildlife: Wildlife = w.wildlife
	var shoal := wildlife.add_shoal(Vector3(30, 0, 0), 80)
	shoal.set_physics_process(false)
	await tree.process_frame
	check(shoal.birds_shown() == Balance.SHOAL_BIRDS, "a full shoal has all its birds (%d)" % shoal.birds_shown())
	var birds := shoal.get_node("Birds") as MultiMeshInstance3D
	var before := shoal.bird_at(0)
	shoal.step(1.0)
	var after := shoal.bird_at(0)
	check(before.distance_to(after) > 0.5, "they wheel round")
	check(after.y > 1.0, "over the water, not in it (%.1f)" % after.y)
	shoal.take(70)
	check(shoal.birds_shown() < Balance.SHOAL_BIRDS and shoal.birds_shown() >= 1, "fewer over a thin one (%d)" % shoal.birds_shown())
	check(birds.multimesh.visible_instance_count == shoal.birds_shown(), "and only those are drawn")
	var net := shoal.scoop()
	if net:
		net.free()
	check(shoal.birds_shown() == 0, "none over a shoal that's gone")


func test_shoals_keep_out_of_the_shallows_in_the_cold() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	var weather := Weather.new()
	add(weather)
	weather.set_physics_process(false)
	await tree.process_frame
	var shallows := Vector3(30, 0, 0)
	check(FishShoal.good_water(terrain, shallows), "6 m of water suits a shoal")
	weather.cold = 1.0
	check(not FishShoal.good_water(terrain, shallows), "but not in a cold snap")
	check(FishShoal.good_water(terrain, Vector3(65, 0, 0)), "they go out deeper")
	weather.cold = 0.0


func test_the_hand_scoops_a_shoal_into_the_village() -> void:
	var w := _world()
	var wildlife: Wildlife = w.wildlife
	var player: Settlement = w.player
	var shoal := wildlife.add_shoal(Vector3(30, 0, 0), 80)
	shoal.set_physics_process(false)
	await tree.process_frame
	check(FishShoal.at_point(tree, Vector3(32, 0, 1)) == shoal, "the hand finds the shoal under it")
	var net := shoal.scoop()
	check(net != null and not shoal.is_present(), "it comes up as a net, and the shoal is gone")
	net.grab()
	var food: int = player.stock.food
	net.drop_at(Vector3(-38, 5, 2))
	await tree.process_frame
	check(player.stock.food == food + Balance.SHOAL_SCOOP_FOOD, "set down in the village, it is %d food" % Balance.SHOAL_SCOOP_FOOD)
	shoal.step(Balance.SHOAL_SCOOP_GONE + 1.0)
	check(shoal.is_present(), "another shoal comes in after a while")
	var again := shoal.scoop()
	again.grab()
	again.drop_at(Vector3(45, -6, 0))
	await tree.process_frame
	check(player.stock.food == food + Balance.SHOAL_SCOOP_FOOD, "dropped back in the sea, the fish swim off")


func test_the_drying_rack_keeps_half_the_catch_for_the_lean_times() -> void:
	var w := _world()
	var player: Settlement = w.player
	var hut := player.build_now(BuildingDefs.Kind.FISHING_HUT, Vector3(8, 2, 0)) as FishingHut
	await tree.process_frame
	check(hut.dry(6) == 3, "half a catch goes up to dry")
	for _k: int in 100:
		hut.dry(6)
	check(hut.dried == Balance.DRYING_CAP, "up to what the rack holds (%d)" % hut.dried)
	player.stock["food"] = 50
	check(hut.eat_if_bare() == 0, "nobody touches it while there is food in the store")
	player.stock["food"] = 0
	check(hut.eat_if_bare() == Balance.DRIED_RELEASE and player.stock.food == Balance.DRIED_RELEASE, "but it comes down when the store is bare")


func test_populate_and_save_shoals() -> void:
	var w := _world()
	var wildlife: Wildlife = w.wildlife
	var made := wildlife.populate_shoals()
	check(made >= Balance.SHOALS.x - 2, "shoals in the sea (%d)" % made)
	var terrain: Terrain = w.terrain
	for shoal in wildlife.shoals:
		check(terrain.height_at(shoal.global_position.x, shoal.global_position.z) < -2.0, "each in the water")
	wildlife.shoals[0].take(20)
	var fish := wildlife.shoals[0].fish
	var data := wildlife.capture()
	wildlife.restore(data)
	await tree.process_frame
	check(wildlife.shoals.size() == made, "they come back on a load")
	check(absf(wildlife.shoals[0].fish - fish) < 0.5, "with the fish they had (%.2f vs %.2f)" % [wildlife.shoals[0].fish, fish])
