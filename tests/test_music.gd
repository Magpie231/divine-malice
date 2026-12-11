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
	check(director.wanted_mood() == &"unease", "so is a sick one")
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
