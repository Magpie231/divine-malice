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
