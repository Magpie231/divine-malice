extends TestCase
## Raise an Island and the Drowning (roadmap 69): the great miracles that
## move whole islands.


## A sea 320 m across: a long home shore west of x = -20 (too big to drown)
## and, for the Drowning, a round islet 25 m across at (90, 0).
func _world(islet := false) -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 160
	terrain.cell_size = 2.0
	terrain.verts_per_side = 161
	terrain.half_extent = 160.0
	terrain.heights.resize(161 * 161)
	terrain.basalt.resize(161 * 161)
	for j: int in 161:
		for i: int in 161:
			var p := Vector2(i * 2.0 - 160.0, j * 2.0 - 160.0)
			var h := 5.0 if p.x < -20.0 else -18.0
			if islet:
				var d := p.distance_to(Vector2(90, 0))
				if d < 25.0:
					h = 2.0 + 8.0 * (1.0 - d / 25.0)
			terrain.heights[j * 161 + i] = h
	add(terrain)
	var player := Settlement.new()
	player.terrain = terrain
	add(player)
	player.set_physics_process(false)
	Settlement.player = player
	player.build_storehouse(Vector3(-40, 5, 0))
	var shaper := LandShaper.new()
	shaper.terrain = terrain
	add(shaper)
	shaper.set_physics_process(false)
	var caster := MiracleCaster.new()
	caster.settlement = player
	add(caster)
	return {"terrain": terrain, "player": player, "shaper": shaper, "caster": caster}


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func test_both_are_great_miracles_on_the_bar() -> void:
	for kind: MiracleDefs.Kind in [MiracleDefs.Kind.RAISE_ISLAND, MiracleDefs.Kind.DROWNING]:
		var index := MiracleDefs.BAR.find(kind)
		check(index >= 0, "%s is on the bar" % MiracleDefs.display_name(kind))
		check(InputMap.has_action("miracle_%d" % (index + 1)), "with a key")
		check(MiracleCaster.key_label(index) != "-", "that the bar shows")
		check(MiracleDefs.souls(kind) == Balance.RITUAL_SIZE, "paid with a ring at the altar")
		check(MiracleDefs.harvest(kind) > 0, "and banked souls")
		check(MiracleDefs.beyond(kind) == Balance.ISLAND_REACH, "reaching past the god's influence")
	check(MiracleCaster.key_label(MiracleDefs.BAR.find(MiracleDefs.Kind.RAISE_ISLAND)) == "I", "I raises an island")
	check(MiracleCaster.key_label(MiracleDefs.BAR.find(MiracleDefs.Kind.DROWNING)) == "O", "O drowns one")
	check(MiracleDefs.PICK.find(MiracleDefs.Kind.CURSE_BARREN) == MiracleDefs.BAR.size(), "the curses still follow the bar")


func test_an_island_needs_open_deep_sea() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	var player: Settlement = w.player
	var caster: MiracleCaster = w.caster
	await tree.process_frame
	check(RaisedIsland.room_for(terrain, Vector3(-60, 5, 0)) == "shallow", "not on land")
	check(RaisedIsland.room_for(terrain, Vector3(10, 0, 0)) == "land", "not too near the shore")
	check(RaisedIsland.room_for(terrain, Vector3(140, 0, 0)) == "edge", "not at the edge of the world")
	check(RaisedIsland.room_for(terrain, Vector3(50, 0, 0)) == "", "but out on open sea")
	caster.select(MiracleDefs.PICK.find(MiracleDefs.Kind.RAISE_ISLAND))
	player.belief = 500.0
	player.souls = 100
	check(caster.check(Vector3(50, 0, 0)) != Quips.out_of_reach(), "open sea within reach of the influence will do")
	check(caster.check(Vector3(110, 0, 120)) == Quips.out_of_reach(), "but not far out of it")
	check(caster.check(Vector3(10, 0, 0)) == Quips.island_no_room("land"), "and the shore is too close: %s" % caster.check(Vector3(10, 0, 0)))


func test_an_island_rises_black_and_greens() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	await tree.process_frame
	check(terrain.landmass_count() == 1, "one piece of land to start with")
	var island := RaisedIsland.create(Vector3(50, 0, 0), terrain, 7)
	add(island)
	island.set_physics_process(false)
	await tree.process_frame
	check(terrain.height_at(50, 0) < 0.0, "it starts under the sea")
	island.step(Balance.ISLAND_RISE_TIME * 0.4)
	island.step(0.01)
	var middle := terrain.height_at(50, 0)
	var shore := terrain.height_at(50 + Balance.ISLAND_RADIUS * 0.8, 0)
	check(middle > shore, "the middle comes up before the shore (%.1f, %.1f)" % [middle, shore])
	var t := 0.0
	while island.is_rising():
		island.step(0.25)
		t += 0.25
	var top := 0.0
	for x: int in range(30, 72, 2):
		for z: int in range(-20, 22, 2):
			top = maxf(top, terrain.height_at(x, z))
	check(top > 10.0, "a hill stands on it (%.1f m)" % top)
	check(terrain.height_at(50 + Balance.ISLAND_RADIUS * 0.4, 0) > 0.5, "with land round it")
	check(terrain.height_at(50 + Balance.ISLAND_RADIUS * 1.5, 0) < 0.0, "and sea beyond it")
	check(terrain.landmass_count() == 2, "a new piece of land (%d)" % terrain.landmass_count())
	check(terrain.basalt_at(50 + Balance.ISLAND_RADIUS * 0.4, 0) > 0.9, "raw black rock at first")
	var low := Vector3(50 + Balance.ISLAND_RADIUS * 0.45, 0, 0)
	var steps := 0
	while is_instance_valid(island) and not island.is_queued_for_deletion() and steps < 2000:
		island.step(Balance.ISLAND_GREEN_TIME / 400.0)
		steps += 1
	check(terrain.basalt_at(low.x, low.z) < 0.05, "its low ground greens (%.2f)" % terrain.basalt_at(low.x, low.z))
	var crown := 0.0
	for x: int in range(30, 72, 2):
		for z: int in range(-20, 22, 2):
			crown = maxf(crown, terrain.basalt_at(x, z))
	check(crown > 0.3, "the hill keeps a dark crown (%.2f)" % crown)
	check(island.planted == 2, "saplings took root twice")


func test_an_island_rising_is_saved() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	await tree.process_frame
	var island := RaisedIsland.create(Vector3(50, 0, 0), terrain, 3)
	add(island)
	island.set_physics_process(false)
	await tree.process_frame
	island.step(Balance.ISLAND_RISE_TIME * 0.5)
	var data := island.capture()
	island.queue_free()
	var again := RaisedIsland.restore(data, terrain)
	add(again)
	again.set_physics_process(false)
	await tree.process_frame
	check(again.is_rising(), "a rising island loads still rising")
	while again.is_rising():
		again.step(0.5)
	check(terrain.height_at(50, 0) > 2.0, "and finishes coming up (%.1f m)" % terrain.height_at(50, 0))


func test_the_drowning_takes_only_islands() -> void:
	var w := _world(true)
	var terrain: Terrain = w.terrain
	var player: Settlement = w.player
	var caster: MiracleCaster = w.caster
	await tree.process_frame
	check(Drowning.refusal(terrain, Vector3(30, 0, 0), player) == "sea", "not the open sea")
	check(Drowning.refusal(terrain, Vector3(-60, 5, 0), player) == "mainland", "not the mainland")
	check(Drowning.refusal(terrain, Vector3(90, 5, 0), player) == "", "but an island")
	var temple := player.build_temple(Vector3(90, 6, 0))
	check(Drowning.refusal(terrain, Vector3(90, 5, 0), player) == "temple", "not one the god's own temple stands on")
	temple.queue_free()
	await tree.process_frame
	caster.select(MiracleDefs.PICK.find(MiracleDefs.Kind.DROWNING))
	player.belief = 500.0
	player.souls = 100
	check(caster.check(Vector3(30, 0, 0)) == Quips.drowning_refused("sea"), "the caster says why")


func test_the_drowning_sinks_an_island_and_its_people_run() -> void:
	var w := _world(true)
	var terrain: Terrain = w.terrain
	var player: Settlement = w.player
	await tree.process_frame
	var mass := terrain.landmass_at(90, 0)
	check(mass > 0, "the islet is land of its own")
	var islanders := Settlement.new()
	islanders.terrain = terrain
	add(islanders)
	islanders.set_physics_process(false)
	var their_store := islanders.build_storehouse(Vector3(84, 6, 0))
	var visitor := _person(player, Vector3(96, 6, 4), "Kojo")
	var local := _person(islanders, Vector3(82, 5, -6), "Ama")
	var grave := Node3D.new()
	grave.add_to_group("graves")
	add(grave)
	grave.global_position = Vector3(100, 3, 0)
	var drowning := Drowning.create(Vector3(90, 5, 0), terrain, 11)
	add(drowning)
	drowning.set_physics_process(false)
	await tree.process_frame
	check(drowning.is_on_it(Vector3(90, 0, 0)) and not drowning.is_on_it(Vector3(-60, 0, 0)), "it knows the island's ground")
	check(not Souls.catcher_for(Vector3(95, 0, 0)).is_empty(), "every soul on it is the god's, far from any temple")
	drowning.step(0.01)
	drowning._run()
	check(visitor.state == Villager.State.MOVING and visitor._dest.x < 0.0, "a visitor runs for home over the sea")
	check(local.state == Villager.State.MOVING and Vector2(local._dest.x - 90.0, local._dest.z).length() < 6.0, "an islander runs for the high ground")
	var peak_then := terrain.height_at(90, 0)
	drowning.step(Balance.DROWN_TIME * 0.3)
	drowning.step(0.25)
	var coast := terrain.height_at(90 + 22.0, 0)
	check(terrain.height_at(90, 0) > coast + 2.0, "the coast goes before the peak")
	check(terrain.height_at(90, 0) <= peak_then, "and it all comes down")
	var t := 0.0
	while is_instance_valid(drowning) and not drowning.is_queued_for_deletion() and t < Balance.DROWN_TIME + 5.0:
		drowning.step(0.25)
		t += 0.25
	check(terrain.height_at(90, 0) <= Balance.DROWN_FLOOR + 0.01, "the peak lies under the sea (%.1f m)" % terrain.height_at(90, 0))
	check(terrain.landmass_at(90, 0) == -1, "the island is gone")
	check(not visitor.is_alive() and not local.is_alive(), "those left on it drowned")
	check(Structure.of(their_store)._fallen, "its buildings went under")
	check(not is_instance_valid(grave) or grave.is_queued_for_deletion(), "and its graves with it")
	check(terrain.height_at(-60, 0) == 5.0, "the mainland is untouched")
	check(Souls.seized.is_empty(), "when it ends the sea gives the souls back to the usual rules")


func test_a_drowning_is_saved() -> void:
	var w := _world(true)
	var terrain: Terrain = w.terrain
	await tree.process_frame
	var drowning := Drowning.create(Vector3(90, 5, 0), terrain, 5)
	add(drowning)
	drowning.set_physics_process(false)
	await tree.process_frame
	drowning.step(Balance.DROWN_TIME * 0.5)
	var data := drowning.capture()
	drowning.queue_free()
	await tree.process_frame
	var again := Drowning.restore(data, terrain)
	add(again)
	again.set_physics_process(false)
	await tree.process_frame
	check(again.is_on_it(Vector3(90, 0, 0)), "a drowning loads knowing its island")
	var t := 0.0
	while is_instance_valid(again) and not again.is_queued_for_deletion() and t < Balance.DROWN_TIME:
		again.step(0.5)
		t += 0.5
	check(terrain.height_at(90, 0) <= Balance.DROWN_FLOOR + 0.01, "and finishes the job")
