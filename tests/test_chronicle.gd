extends TestCase
## Roadmap 65: the island remembers. The chronicle writes down the god's
## worst deeds and the names that went with them; villagers who live
## through a great deal earn titles.


## Flat land at 5 m: your village round (-60, 0), Olumbeni round (60, 0).
func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 100
	terrain.cell_size = 2.0
	terrain.verts_per_side = 101
	terrain.half_extent = 100.0
	terrain.heights.resize(101 * 101)
	terrain.heights.fill(5.0)
	add(terrain)
	terrain.build()
	var player := Settlement.new()
	player.terrain = terrain
	player.set_physics_process(false)
	add(player)
	Settlement.player = player
	player.build_storehouse(Vector3(-60, 5, 0))
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	rival.set_physics_process(false)
	add(rival)
	rival.build_storehouse(Vector3(60, 5, 0))
	rival.spawn_villager(Vector3(60, 5, -30), Jobs.Job.NONE, "Elder").set_physics_process(false)
	var chronicle := Chronicle.new()
	chronicle.set_physics_process(false)
	add(chronicle)
	chronicle.watch()
	return {"terrain": terrain, "player": player, "rival": rival, "chronicle": chronicle}


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name, false, 0)
	v.set_physics_process(false)
	return v


func _keys(chronicle: Chronicle) -> Array:
	return chronicle.entries.map(func(e: Dictionary) -> String: return e.key)


func test_the_sacrificed_are_named_together_and_the_rest_are_counted() -> void:
	var w := _world()
	var player: Settlement = w.player
	var chronicle: Chronicle = w.chronicle
	await tree.process_frame
	for who: String in ["Ama", "Kofi", "Esi"]:
		_person(player, Vector3(-50, 5, 10), who).die("sacrificed")
	var named := chronicle.entries.filter(func(e: Dictionary) -> bool: return e.key == "death_sacrificed")
	check(named.size() == 1, "three on the altar together are one entry (%d)" % named.size())
	if named.size() == 1:
		var text: String = named[0].text
		check(text.contains("Ama") and text.contains("Kofi") and text.contains("Esi"), "with every name in it (%s)" % text)
		check(float(named[0].weight) > Chronicle.NAMED["sacrificed"], "weighing more than one would")
	for k: int in 4:
		_person(player, Vector3(-50, 5, -10), "Sick%d" % k).die("plague")
	check(not _keys(chronicle).has("tally_plague"), "four plague deaths are only counted")
	_person(player, Vector3(-50, 5, -10), "Sick4").die("plague")
	check(_keys(chronicle).has("tally_plague"), "the fifth is written down")
	check(int(chronicle.tallies.get("plague", 0)) == 5, "and the count kept")


func test_a_black_hour_and_a_hushed_great_miracle() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var chronicle: Chronicle = w.chronicle
	await tree.process_frame
	for k: int in Balance.BLACK_HOUR_DEATHS:
		_person(rival, Vector3(55, 5, 10 + k), "Burned%d" % k).die("burned")
	var hours := chronicle.entries.filter(func(e: Dictionary) -> bool: return e.key == "black_hour")
	check(hours.size() == 1, "ten dead in a minute in Olumbeni are a black hour")
	if hours.size() == 1:
		check(str(hours[0].text).contains("Olumbeni"), "named for the village")
	Chronicle.note(Quips.chronicle_great("Earthquake", ["Abena", "Yaw"]), 5.0)
	Chronicle.hush("ritual")
	_person(w.player, Vector3(-50, 5, 0), "Abena").die("ritual")
	check(not _keys(chronicle).has("death_ritual"), "the celebrants a great miracle spends are written down once, by the miracle")
	check(chronicle.worst(1)[0].weight >= 5.0, "the worst of it comes first")


func test_titles_rank_show_in_names_and_reach_the_feed() -> void:
	var w := _world()
	var player: Settlement = w.player
	var chronicle: Chronicle = w.chronicle
	await tree.process_frame
	var said: Array[String] = []
	var listen := func(text: String) -> void: said.append(text)
	Events.message.connect(listen)
	var kwame := _person(player, Vector3(-50, 5, 0), "Kwame")
	check(Chronicle.grant(kwame, "thrown"), "thrown three times: a title")
	check(Chronicle.full_name(kwame) == "Kwame the Thrice-Thrown", "it goes with the name (%s)" % Chronicle.full_name(kwame))
	check(kwame.describe().begins_with("Kwame the Thrice-Thrown"), "and in the description")
	check(said.any(func(t: String) -> bool: return t.contains("Thrice-Thrown")), "the feed hears of it")
	kwame.make_champion()
	check(kwame.title_key == "champion", "the arena's title ranks above it")
	check(not Chronicle.grant(kwame, "plague"), "and a lesser one doesn't replace it")
	var thought := ThoughtBubbles.thought_of(kwame)
	check(thought.key == "champion", "a champion still thinks like one")
	Events.message.disconnect(listen)
	kwame.die("arena")
	check(_keys(chronicle).has("titled"), "the chronicle notes a titled death")
	check(not _keys(chronicle).has("death_arena"), "once")


func test_the_last_of_the_house_and_the_pit_spared() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var house := player.build_now(BuildingDefs.Kind.HOUSE, Vector3(-40, 5, 20)) as House
	var family: Array[Villager] = []
	for who: String in ["Akua", "Kojo", "Adjoa"]:
		var v := _person(player, Vector3(-40, 5, 26), who)
		house.move_in(v)
		family.append(v)
	family[0].die("plague")
	check(family[2].title_key == "", "one loss isn't enough")
	family[1].die("splat")
	check(family[2].title_key == "last", "the last one left is the Last of the House")
	var pit := player.build_now(BuildingDefs.Kind.PIT, Vector3(-20, 5, -20)) as TorturePit
	pit.set_physics_process(false)
	var yaw := _person(player, Vector3(-20, 5, -14), "Yaw")
	check(pit.accept(yaw), "Yaw goes into the pit")
	for k: int in int(Balance.TITLE_PIT_TIME) + 2:
		pit.step(1.0)
	pit.let_out()
	check(yaw.is_alive() and yaw.title_key == "pit", "let out alive after all that, he is the Pit-Spared")


func test_the_scroll_and_saving() -> void:
	var w := _world()
	var player: Settlement = w.player
	var chronicle: Chronicle = w.chronicle
	await tree.process_frame
	check(GameMenu.chronicle_text(chronicle).contains(Quips.chronicle_empty()), "an empty chronicle says so")
	_person(player, Vector3(-50, 5, 0), "Efua").die("hanged")
	Chronicle.note("The god did something [unspeakable].", 6.0)
	var text := GameMenu.chronicle_text(chronicle)
	check(text.contains("The worst of it") and text.contains("Efua"), "the scroll has the worst of it and the names")
	check(text.contains("[lb]unspeakable]"), "brackets in the text don't break the scroll")
	var data := chronicle.capture()
	var copy := Chronicle.new()
	copy.restore(JSON.parse_string(JSON.stringify(data)))
	check(copy.entries.size() == chronicle.entries.size(), "the chronicle is saved and loaded")
	check(copy.worst(1)[0].text == "The god did something [unspeakable].", "worst first after loading too")
	copy.free()
