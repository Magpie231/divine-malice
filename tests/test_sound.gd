extends TestCase
## The sound slots and the synthesised placeholders.


func test_every_placeholder_is_a_real_sound() -> void:
	for sound in SfxSynth.NAMES:
		var s := SfxSynth.make(sound)
		check(s != null and s.data.size() > 400, "%s is synthesised" % sound)
		if s == null:
			continue
		var peak := 0
		for i: int in range(0, s.data.size(), 2):
			peak = maxi(peak, absi(s.data.decode_s16(i)))
		check(peak > 3000 and peak <= 32767, "%s is audible and doesn't clip (peak %d)" % [sound, peak])
		var loops := String(sound).ends_with("_loop")
		check((s.loop_mode == AudioStreamWAV.LOOP_FORWARD) == loops, "%s loops only if it is a loop" % sound)
	check(SfxSynth.make(&"no_such_sound") == null, "an unknown name makes nothing")


func test_playing_sounds() -> void:
	var sound: Node = tree.root.get_node("Sound")
	check(sound.stream(&"chop") != null, "a stream for every name")
	check(sound.play(&"explosion", Vector3(0, 5, 0)), "a sound plays in the world")
	check(not sound.play(&"explosion", Vector3(0, 5, 0)), "but not twice in the same instant")
	check(not sound.play(&"no_such_sound"), "an unknown sound is skipped quietly")
	var fires: Array = []
	for k: int in 14:
		var owner := Node3D.new()
		add(owner)
		fires.append(sound.attach_loop(owner, &"fire_loop"))
	var playing := fires.filter(func(p: Variant) -> bool: return p != null).size()
	check(playing == int(sound.MIX[&"fire_loop"][2]), "a forest fire is a crowd of crackles, not a wall of them (%d)" % playing)
	sound.set_ambient(&"wind_loop", 0.5)
	check(sound._ambient.has(&"wind_loop"), "the wind is a bed under everything")
	sound.set_muted(true)
	check(AudioServer.is_bus_mute(0), "M mutes")
	sound.set_muted(false)
	check(not AudioServer.is_bus_mute(0), "and unmutes")


func _playing(sound: Node, name: StringName) -> Array:
	return sound._pool_3d.filter(func(p: Variant) -> bool: return p.playing and p.get_meta(&"sound", &"") == name)


func test_villagers_scream_when_it_is_earned() -> void:
	var sound: Node = tree.root.get_node("Sound")
	var terrain := Terrain.new()
	terrain.cells = 48
	terrain.cell_size = 2.0
	terrain.verts_per_side = 49
	terrain.half_extent = 48.0
	terrain.heights.resize(49 * 49)
	terrain.heights.fill(5.0)
	add(terrain)
	var settlement := Settlement.new()
	settlement.terrain = terrain
	settlement.set_physics_process(false)
	add(settlement)
	var fire := FireSystem.new()
	fire.set_physics_process(false)
	add(fire)
	var man := settlement.spawn_villager(Vector3(0, 5, 0), Jobs.Job.NONE, "Kwame", false, 0)
	man.set_physics_process(false)
	var woman := settlement.spawn_villager(Vector3(8, 5, 0), Jobs.Job.NONE, "Ama")
	woman.female = true
	woman.set_physics_process(false)
	var child := settlement.spawn_villager(Vector3(-8, 5, 0), Jobs.Job.NONE, "Kofi", true)
	child.is_child = true
	child.age = 0.0
	child.set_physics_process(false)
	await tree.process_frame
	check(woman.voice_pitch() > man.voice_pitch() * 1.15 and child.voice_pitch() > woman.voice_pitch(), "women's voices are higher than men's, and children's higher still")

	sound._last_start.clear()
	check(fire.ignite(man), "he catches fire")
	check(_playing(sound, &"scream").size() == 1, "and screams")

	sound._last_start.clear()
	woman.grab()
	woman.release(Vector3(0, 10, 20))
	var falling := _playing(sound, &"fall_scream")
	check(falling.size() == 1, "thrown hard, she screams all the way")
	woman._on_body_entered(terrain)
	check(not falling[0].playing if falling.size() > 0 else false, "until she lands")

	sound._last_start.clear()
	var house := settlement.build_house(Vector3(20, 5, 10))
	await tree.process_frame
	check(fire.ignite(house), "a house catches")
	check(_playing(sound, &"crowd_scream").size() == 1, "and the village screams")


func test_recordings_are_trimmed_to_the_mix() -> void:
	var sound: Node = tree.root.get_node("Sound")
	for name: StringName in sound.RECORDED_TRIM:
		check(sound.MIX.has(name), "%s's trim has a mix line to trim" % name)
		var trim: float = sound.RECORDED_TRIM[name]
		check(trim >= -12.0 and trim <= 6.0, "%s's trim stays within -12 to +6 dB" % name)
	sound.stream(&"click")
	var expected: float = float(sound.MIX[&"click"][0])
	if sound._from_slot.has(&"click"):
		expected += float(sound.RECORDED_TRIM[&"click"])
	check_near(float(sound._mix(&"click")[0]), expected, 0.001, "the click plays at its trimmed level")
	check_near(float(sound._mix(&"click")[0]), expected, 0.001, "and the trim isn't added twice")
