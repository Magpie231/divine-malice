extends TestCase
## Curses: Barrenness on houses and fields, Ill Luck and Madness on people,
## laid from the curse menu like miracles.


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
	player.build_storehouse(Vector3(-20, 5, -20))
	var caster := MiracleCaster.new()
	caster.settlement = player
	add(caster)
	return {"terrain": terrain, "player": player, "caster": caster}


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _cast(caster: MiracleCaster, kind: MiracleDefs.Kind, at: Vector3) -> Variant:
	caster.take_up(kind)
	return caster.cast(at)


func test_barrenness_stops_births_and_spoils_harvests() -> void:
	var w := _world()
	var player: Settlement = w.player
	var caster: MiracleCaster = w.caster
	var house := player.build_house(Vector3(10, 5, 0))
	var field := player.build_field(Vector3(10, 5, 14))
	var far_house := player.build_house(Vector3(-20, 5, 20))
	var woman := _person(player, Vector3(10, 5, 4), "Woman")
	woman.female = true
	var man := _person(player, Vector3(10, 5, 5), "Man")
	man.female = false
	house.move_in(woman)
	house.move_in(man)
	await tree.process_frame
	check(player.birth_rate(house) > 0.0, "a house makes children")
	var yield_before := field.yield_factor()
	player.belief = 0.0
	check(_cast(caster, MiracleDefs.Kind.CURSE_BARREN, Vector3(10, 5, 6)) == null, "a curse costs belief")
	player.belief = 100.0
	check(_cast(caster, MiracleDefs.Kind.CURSE_BARREN, Vector3(40, 5, 40)) == null, "and needs something to wither")
	var cursed = _cast(caster, MiracleDefs.Kind.CURSE_BARREN, Vector3(10, 5, 6))
	check(cursed is Array and cursed.has(house) and cursed.has(field) and not cursed.has(far_house), "it lies on the houses and fields in reach")
	check_near(player.belief, 100.0 - Balance.CURSE_BARREN_COST, 0.01, "at its price")
	check(player.birth_rate(house) == 0.0, "nothing is born in a barren house")
	check(player.birth_rate(far_house) >= 0.0 and Curse.of(far_house, Curse.Kind.BARREN) == null, "one out of reach is spared")
	check_near(field.yield_factor(), yield_before * Balance.CURSE_BARREN_YIELD, 0.001, "and the field yields little")
	var curse := Curse.of(house, Curse.Kind.BARREN)
	check(curse != null and curse._icon != null and curse._icon.texture != null, "a mark floats over it")
	curse.step(Balance.CURSE_BARREN_TIME + 1.0)
	await tree.process_frame
	check(Curse.of(house, Curse.Kind.BARREN) == null and player.birth_rate(house) > 0.0, "until it wears off")


func test_ill_luck_slows_and_trips_and_sometimes_kills() -> void:
	var w := _world()
	var player: Settlement = w.player
	var caster: MiracleCaster = w.caster
	var people: Array[Villager] = []
	for k: int in 6:
		people.append(_person(player, Vector3(k * 0.8, 5, 0), "Unlucky %d" % k))
	await tree.process_frame
	player.belief = 100.0
	var cursed = _cast(caster, MiracleDefs.Kind.CURSE_ILL_LUCK, Vector3(0, 5, 0))
	check(cursed is Array and cursed.size() == Balance.CURSE_ILL_LUCK_MAX, "it falls on the four nearest")
	check(Curse.of(people[0], Curse.Kind.ILL_LUCK) != null and Curse.of(people[5], Curse.Kind.ILL_LUCK) == null, "nearest first")
	check_near(player.work_multiplier(people[0]) / player.work_multiplier(people[5]), Balance.CURSE_ILL_LUCK_WORK, 0.05, "the unlucky work slower")
	var curse := Curse.of(people[0], Curse.Kind.ILL_LUCK)
	people[1].fear = 0.0
	curse.mishap(people[0], false)
	check(people[0].is_alive() and people[0].fear >= Balance.CURSE_MISHAP_FEAR - 0.01, "a fall frightens them")
	check(people[1].fear > 0.0, "and those who see it")
	curse.mishap(people[0], true)
	check(not people[0].is_alive() and people[0].cause_of_death == "mishap", "a bad enough fall is the end of them")
	curse.step(0.1)
	await tree.process_frame
	check(not is_instance_valid(curse) or curse.is_queued_for_deletion(), "the curse dies with them")


func test_madness_raves_frightens_and_falls_on_neighbours() -> void:
	var w := _world()
	var player: Settlement = w.player
	var caster: MiracleCaster = w.caster
	var mad := _person(player, Vector3(0, 5, 0), "Mad")
	var near := _person(player, Vector3(2, 5, 0), "Near")
	var other := _person(player, Vector3(3, 5, 1), "Other")
	await tree.process_frame
	player.belief = 100.0
	var cursed = _cast(caster, MiracleDefs.Kind.CURSE_MADNESS, Vector3(0.5, 5, 0))
	check(cursed is Array and cursed.size() == 1 and cursed[0] == mad, "madness takes the one by the hand")
	var curse := Curse.of(mad, Curse.Kind.MADNESS)
	near.fear = 0.0
	curse.step(0.1)
	check(near.fear > 0.0, "their raving frightens those around")
	check(mad.fear >= 0.8 and mad.hope == 0.0, "they shake, and hope for nothing")
	var victim := curse.attack(mad, true)
	check(victim == near and not near.is_alive() and near.cause_of_death == "madness", "they fall on the nearest neighbour")
	check(other.fear > 0.2, "which frightens everyone else")
	curse._rng.seed = 1
	curse.step(Balance.CURSE_MADNESS_TIME)
	await tree.process_frame
	check(Curse.of(mad, Curse.Kind.MADNESS) == null, "the madness lifts in the end")
	check(not mad.is_alive() or mad.despair >= Balance.CURSE_MAD_AFTER - 0.01, "dead, or shaken")


func test_curses_are_in_a_menu_not_on_the_bar() -> void:
	var w := _world()
	var caster: MiracleCaster = w.caster
	await tree.process_frame
	for kind in MiracleDefs.CURSES:
		check(not MiracleDefs.BAR.has(kind) and MiracleDefs.PICK.has(kind), "%s is taken up from the curse menu" % MiracleDefs.display_name(kind))
	var menu := CurseMenu.new()
	menu.settlement = w.player
	menu.caster = caster
	add(menu)
	await tree.process_frame
	menu.open_menu()
	menu.choose(MiracleDefs.Kind.CURSE_MADNESS)
	check(not menu.menu_open and caster.selected_kind() == MiracleDefs.Kind.CURSE_MADNESS, "choosing one puts it in the hand")
	caster.deselect()
	check(caster.selected_kind() == -1, "and it can be put away")
