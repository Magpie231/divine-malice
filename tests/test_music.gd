extends TestCase
## Music: the placeholder pieces, the director's choice of mood, and the
## Music autoload crossfading between them.


func _music() -> Node:
	return tree.root.get_node("Music")


func _village() -> Settlement:
	var terrain := Terrain.new()
	terrain.cells = 32
	terrain.cell_size = 2.0
	terrain.verts_per_side = 33
	terrain.half_extent = 32.0
	terrain.heights.resize(33 * 33)
	terrain.heights.fill(5.0)
	add(terrain)
	var player := Settlement.new()
	player.terrain = terrain
	add(player)
	player.set_physics_process(false)
	Settlement.player = player
	player.build_storehouse(Vector3(0, 5, 0))
	return player


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _director() -> MusicDirector:
	var director := MusicDirector.new()
	add(director)
	director.set_process(false)
	return director


func test_every_piece_has_a_placeholder() -> void:
	for piece: StringName in MusicSynth.NAMES:
		var s := MusicSynth.make(piece)
		check(s != null, "%s has a placeholder" % piece)
		if s == null:
			continue
		var looping := s.loop_mode != AudioStreamWAV.LOOP_DISABLED
		check(looping == String(piece).ends_with("_loop"), "%s loops only if its name says so" % piece)
		check(s.get_length() >= 4.0 and s.get_length() <= 40.0, "%s is a sensible length (%.1f s)" % [piece, s.get_length()])
	check(MusicSynth.make(&"no_such_piece") == null, "an unknown piece has none")


func test_the_music_has_a_bus_and_a_mood_for_each_piece() -> void:
	check(AudioServer.get_bus_index(&"Music") >= 0, "there is a music bus")
	for piece: StringName in _music().MOODS.values():
		check(piece in MusicSynth.NAMES, "the %s piece exists" % piece)


func test_the_director_hears_calm_unease_and_war() -> void:
	var player := _village()
	var director := _director()
	var a := _person(player, Vector3(3, 5, 3), "Ama")
	var b := _person(player, Vector3(-3, 5, 3), "Bisi")
	await tree.process_frame
	check(director.wanted_mood() == &"calm", "a quiet village is calm")
	a.fear = 0.9
	b.fear = 0.9
	check(director.wanted_mood() == &"unease", "a frightened one is uneasy")
	a.fear = 0.0
	b.fear = 0.0
	a.health = Villager.Health.SICK
	check(director.wanted_mood() == &"plague", "half the village sick is plague")
	var crowd: Array[Villager] = []
	for k: int in 8:
		crowd.append(_person(player, Vector3(k - 4, 5, -3), "Extra %d" % k))
	check(director.wanted_mood() == &"unease", "one sick in ten is unease")
	for v in crowd:
		v.free()
	a.health = Villager.Health.WELL
	b.state = Villager.State.RAIDING
	check(director.wanted_mood() == &"war", "anyone raiding means war")
	b.state = Villager.State.IDLE
	check(director.wanted_mood() == &"calm", "and calm again after")
	_music().set_mood(&"")


func test_tension_arrives_at_once_but_calm_takes_a_while() -> void:
	var player := _village()
	var director := _director()
	var a := _person(player, Vector3(3, 5, 3), "Ama")
	await tree.process_frame
	director.step(1.0)
	check(director.mood() == &"calm", "it starts calm")
	a.state = Villager.State.RAIDING
	director.step(1.0)
	check(director.mood() == &"war", "war starts on the next look")
	check(_music().mood == &"war", "and the music is told")
	a.state = Villager.State.IDLE
	director.step(Balance.MUSIC_HOLD * 0.5)
	check(director.mood() == &"war", "it doesn't relax straight away")
	director.step(Balance.MUSIC_HOLD * 0.6)
	check(director.mood() == &"calm", "but does once it has stayed quiet")
	_music().set_mood(&"")


func test_the_music_crossfades_and_calm_is_sparse() -> void:
	var music := _music()
	music.set_mood(&"war")
	for _k in 600:
		await tree.process_frame
		if music.playing_piece() == &"war_loop":
			break
	check(music.playing_piece() == &"war_loop", "the war piece plays once it is ready")
	music.set_mood(&"calm")
	check(music.playing_piece() == &"", "calm doesn't start on top of war's tail")
	check(music.calm_wait > 0.0, "it waits a breath first (%.1f s)" % music.calm_wait)
	music.calm_wait = 0.0
	for _k in 600:
		await tree.process_frame
		if music.playing_piece() == &"calm":
			break
	check(music.playing_piece() == &"calm", "then a calm phrase plays")
	check(music.calm_wait >= music.CALM_REST_MIN, "followed by a long silence (%.0f s)" % music.calm_wait)
	music.set_mood(&"")
	check(music.playing_piece() == &"", "silence when asked")


func test_the_verdict_plays_a_sting() -> void:
	var player := _village()
	var game := GameState.new()
	game.settlement = player
	add(game)
	var director := _director()
	director.step(1.0)
	game.ended.emit(true)
	check(_music().mood == &"", "the mood stops for the verdict")
	check(director.mood() == &"", "and the director rests")
	_music().set_mood(&"")


func test_night_dread_and_the_menu_have_their_own_music() -> void:
	var player := _village()
	var director := _director()
	_person(player, Vector3(3, 5, 3), "Ama")
	await tree.process_frame
	var sky := DayNight.new()
	sky.clock = 12.0 / 24.0
	add(sky)
	sky.set_process(false)
	check(director.wanted_mood() == &"calm", "calm by day")
	sky.clock = 0.0
	check(director.wanted_mood() == &"night", "night after dark")
	director.step(1.0)
	check(director.mood() == &"night", "night plays")
	Events.feel_dread(10.0)
	check(director.wanted_mood() == &"dread", "a great miracle brings dread")
	director.step(1.0)
	check(director.mood() == &"dread", "at once")
	# The menu takes over while it is open, whatever the island is doing.
	var menu_script := GDScript.new()
	menu_script.source_code = "extends Node\nvar open := true\nfunc is_open() -> bool:\n\treturn open\n"
	menu_script.reload()
	var menu := Node.new()
	menu.set_script(menu_script)
	menu.name = "GameMenu"
	director.get_parent().add_child(menu)
	director._process(0.1)
	check(director.mood() == &"menu", "the menu has its own music")
	menu.set("open", false)
	director._dread = 0.0
	director._check = 0.0
	director._process(0.1)
	check(director.mood() == &"night", "closing the menu goes straight back")
	menu.queue_free()
	sky.clock = 0.5
	director.step(1.0)
	check(director.mood() == &"night", "quiet moods don't flicker")
	director.step(Balance.MUSIC_SWAP)
	check(director.mood() == &"calm", "but give way after a moment")
	_music().set_mood(&"")


func test_every_mood_has_a_piece_and_a_level() -> void:
	var music := _music()
	for m: StringName in music.MOODS:
		var piece: StringName = music.MOODS[m]
		check(piece in MusicSynth.NAMES, "%s has a piece" % m)
		check(music.MIX.has(piece), "%s has a level" % piece)
		check((m in music.SPARSE) != String(piece).ends_with("_loop"), "%s is sparse or loops, not both" % m)
