class_name SfxSynth
## Placeholder sound effects, synthesised from tones, filtered noise and
## clicks so the game has sound before any recorded audio exists. Each
## sound is built once (Sound caches it) as a mono 16-bit AudioStreamWAV.
## The direction is in the bible's "Sound" section: dry, wooden and earthy
## for the mortals, low and enormous for the god. Real recordings replace
## these through the slots in AGENTS.md without code changes.

const RATE := 22050
## Every sound the game asks for. Names ending in _loop loop seamlessly.
const NAMES: Array[StringName] = [
	&"grab", &"throw", &"drop", &"thud", &"splat", &"yelp", &"cough", &"death",
	&"scream", &"fall_scream", &"shriek", &"crowd_scream", &"wail",
	&"chop", &"quarry", &"dig", &"hammer", &"beat", &"deliver",
	&"place", &"built", &"collapse", &"birth", &"crumble", &"splash",
	&"fireball", &"explosion", &"thunder", &"cast", &"no_belief",
	&"sacrifice", &"raise", &"blessing", &"miasma", &"freeze", &"soul", &"summon", &"banish", &"quake", &"fissure", &"eruption", &"bomb", &"steam", &"ritual_flare", &"blood_moon", &"hope_breaks", &"curse_barren", &"curse_ill_luck", &"curse_madness", &"anoint", &"avatar_rise", &"avatar_stomp", &"avatar_roar", &"avatar_dissolve", &"island_rise", &"island_sink",
	&"bleat", &"stampede", &"stitch", &"abomination_roar", &"gibbet_creak", &"bear_roar", &"whale_blow", &"wings", &"laugh", &"arena_cheer", &"prison_gate", &"ossuary", &"smack", &"flick", &"point", &"monument_stage", &"immure", &"spy_caught", &"poison", &"season_turn", &"scroll", &"title",
	&"wolf_howl", &"wolf_snarl", &"fox_bark", &"seal_bark", &"rabbit_squeal", &"crab_scuttle",
	&"net_cast", &"capsize", &"launch", &"spear_throw", &"call_home",
	&"tidal_wave", &"night_terror", &"god_howl",
	&"strike", &"good_horn", &"war_drum", &"slap", &"bow",
	&"click", &"message",
	&"fire_loop", &"rain_loop", &"wind_loop", &"sea_loop", &"creak_loop",
	&"paddle_loop", &"night_loop", &"sky_loop", &"hand_drum_loop", &"story_loop", &"children_loop", &"chant_loop", &"drum_loop", &"sermon_loop", &"homily_loop",
	&"locusts_loop", &"rats_loop",
]


## A new stream for [param sound], or null if there is no such sound.
static func make(sound: StringName) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(sound)
	var b: PackedFloat32Array
	match sound:
		&"grab":
			b = _buf(0.22)
			_tone(b, 0.0, 0.2, 150.0, 85.0, 0.6, 16.0)
			_noise(b, rng, 0.0, 0.15, 0.35, 25.0, 900.0, 0.0, true)
		&"throw":
			b = _buf(0.5)
			_sweep(b, rng, 0.0, 0.45, 300.0, 2600.0, 0.55)
		&"drop":
			b = _buf(0.2)
			_tone(b, 0.0, 0.18, 120.0, 75.0, 0.4, 18.0)
		&"thud":
			b = _buf(0.35)
			_tone(b, 0.0, 0.32, 75.0, 45.0, 0.85, 11.0)
			_noise(b, rng, 0.0, 0.2, 0.5, 22.0, 450.0, 0.0, true)
		&"splat":
			b = _buf(0.45)
			_tone(b, 0.0, 0.35, 170.0, 40.0, 0.7, 9.0)
			_noise(b, rng, 0.0, 0.4, 0.6, 9.0, 1600.0)
			for k: int in 5:
				_click(b, rng, rng.randf_range(0.02, 0.3), 0.3, 2500.0)
		&"yelp":
			b = _buf(0.25)
			_tone(b, 0.0, 0.22, 520.0, 900.0, 0.3, 7.0, "tri", 0.01)
			_tone(b, 0.0, 0.22, 1040.0, 1800.0, 0.08, 9.0, "sine", 0.01)
		&"cough":
			b = _buf(0.45)
			for at: float in [0.0, 0.2]:
				_band(b, rng, at, 0.14, 0.55, 22.0, 350.0, 1900.0)
				_tone(b, at, 0.12, 230.0, 180.0, 0.1, 25.0)
		&"death":
			b = _buf(0.45)
			_tone(b, 0.0, 0.4, 260.0, 105.0, 0.35, 6.0, "tri", 0.01)
			_noise(b, rng, 0.0, 0.3, 0.12, 8.0, 600.0)
		&"scream":
			# Burning: a ragged, rising, breaking "aaah".
			b = _buf(1.4)
			_voice(b, rng, 0.0, 1.35, [0.0, 560.0, 0.15, 880.0, 0.55, 940.0, 0.8, 760.0, 1.0, 520.0], AH, 0.6, 0.45)
		&"fall_scream":
			# Thrown: one long falling "aaaaa", cut off by the landing.
			b = _buf(2.8)
			_voice(b, rng, 0.0, 2.75, [0.0, 700.0, 0.1, 820.0, 1.0, 690.0], AH, 0.6, 0.15)
		&"shriek":
			# Witnessing a neighbour's end: a sharp intake and a short cry.
			b = _buf(0.6)
			_band(b, rng, 0.0, 0.12, 0.25, 4.0, 900.0, 4000.0, true)
			_voice(b, rng, 0.1, 0.48, [0.0, 820.0, 0.3, 1150.0, 1.0, 980.0], EH, 0.6, 0.3)
		&"wail":
			# Mourning: a low, falling keen, quiet and long.
			b = _buf(1.8)
			_voice(b, rng, 0.0, 1.7, [0.0, 300.0, 0.2, 340.0, 0.6, 300.0, 1.0, 220.0], AH, 0.45, 0.2)
		&"crowd_scream":
			# A village seeing its houses burn: several voices, overlapping.
			b = _buf(2.2)
			for k: int in 6:
				var f := rng.randf_range(420.0, 980.0)
				var at := rng.randf_range(0.0, 0.6)
				_voice(b, rng, at, rng.randf_range(1.0, 1.55), [0.0, f * 0.8, 0.2, f * 1.15, 1.0, f * 0.75], AH if k % 2 == 0 else EH, 0.25, 0.4)
		&"chop":
			b = _buf(0.16)
			_tone(b, 0.0, 0.14, 880.0, 820.0, 0.5, 45.0)
			_tone(b, 0.0, 0.1, 1430.0, 1400.0, 0.2, 60.0)
			_click(b, rng, 0.0, 0.4, 4000.0)
		&"quarry":
			b = _buf(0.3)
			_tone(b, 0.0, 0.28, 2300.0, 2280.0, 0.3, 28.0)
			_tone(b, 0.0, 0.25, 3170.0, 3150.0, 0.2, 34.0)
			_tone(b, 0.0, 0.2, 4410.0, 4400.0, 0.1, 40.0)
			_click(b, rng, 0.0, 0.35, 6000.0)
		&"dig":
			b = _buf(0.3)
			_band(b, rng, 0.0, 0.26, 0.45, 0.0, 300.0, 2600.0, true)
			_tone(b, 0.0, 0.15, 95.0, 70.0, 0.25, 20.0)
		&"hammer":
			b = _buf(0.18)
			_tone(b, 0.0, 0.16, 610.0, 590.0, 0.5, 48.0)
			_tone(b, 0.0, 0.12, 1260.0, 1250.0, 0.2, 70.0)
			_click(b, rng, 0.0, 0.3, 5000.0)
		&"beat":
			b = _buf(0.2)
			_noise(b, rng, 0.0, 0.16, 0.6, 30.0, 900.0)
			_tone(b, 0.0, 0.12, 85.0, 60.0, 0.3, 30.0)
		&"deliver":
			b = _buf(0.25)
			_tone(b, 0.0, 0.22, 105.0, 70.0, 0.4, 20.0)
			_noise(b, rng, 0.0, 0.15, 0.25, 30.0, 700.0, 0.0, true)
		&"place":
			b = _buf(0.22)
			_tone(b, 0.0, 0.08, 1200.0, 1180.0, 0.3, 80.0)
			_tone(b, 0.03, 0.18, 110.0, 80.0, 0.4, 20.0)
		&"built":
			# A wooden two-note "done", delivered without enthusiasm.
			b = _buf(0.9)
			_kalimba(b, 0.0, 523.25, 0.35)
			_kalimba(b, 0.16, 783.99, 0.3)
		&"collapse":
			b = _buf(1.6)
			_noise(b, rng, 0.0, 1.5, 0.7, 2.6, 700.0, 0.0, true)
			_tone(b, 0.0, 1.2, 55.0, 38.0, 0.4, 3.0)
			for k: int in 14:
				_click(b, rng, rng.randf_range(0.0, 1.1), rng.randf_range(0.1, 0.4), 3000.0)
		&"crumble":
			# Clay breaking: a dull crack and a patter of falling pieces.
			b = _buf(0.7)
			_noise(b, rng, 0.0, 0.2, 0.7, 14.0, 1800.0)
			_tone(b, 0.0, 0.18, 120.0, 70.0, 0.4, 16.0)
			for k: int in 9:
				_click(b, rng, rng.randf_range(0.08, 0.6), rng.randf_range(0.08, 0.25), 2500.0)
		&"splash":
			# A bucket thrown on a fire: a slap of water and a hiss of steam.
			b = _buf(0.8)
			_band(b, rng, 0.0, 0.25, 0.6, 9.0, 400.0, 3500.0)
			_band(b, rng, 0.05, 0.7, 0.35, 3.0, 3000.0, 9000.0, true)
		&"birth":
			b = _buf(0.6)
			_tone(b, 0.0, 0.05, 400.0, 900.0, 0.25, 30.0)
			_kalimba(b, 0.05, 1567.98, 0.22)
		&"fireball":
			b = _buf(0.7)
			_sweep(b, rng, 0.0, 0.65, 200.0, 2200.0, 0.45)
			_tone(b, 0.0, 0.6, 90.0, 120.0, 0.3, 4.0, "sine", 0.1)
		&"explosion":
			b = _buf(2.0)
			_noise(b, rng, 0.0, 0.12, 0.6, 40.0, 0.0)
			_noise(b, rng, 0.0, 1.9, 0.85, 3.2, 1200.0, 0.0, true)
			_tone(b, 0.0, 1.6, 62.0, 34.0, 0.9, 3.0)
		&"thunder":
			b = _buf(2.8)
			_noise(b, rng, 0.0, 0.12, 0.8, 55.0, 0.0)
			_rumble(b, rng, 0.05, 2.7, 0.95)
		&"cast":
			# Something vast and displeased, stirring.
			b = _buf(1.0)
			for f: float in [55.0, 58.3, 82.4]:
				_tone(b, 0.0, 0.95, f, f * 0.97, 0.25, 3.0, "tri", 0.25)
			_noise(b, rng, 0.0, 0.9, 0.15, 3.0, 400.0, 0.25, true)
		&"no_belief":
			b = _buf(0.55)
			_tone(b, 0.0, 0.18, 220.0, 200.0, 0.3, 8.0, "tri", 0.01)
			_tone(b, 0.2, 0.32, 165.0, 110.0, 0.3, 6.0, "tri", 0.01)
		&"sacrifice":
			b = _buf(1.7)
			_tone(b, 0.0, 1.6, 45.0, 40.0, 0.6, 2.2, "sine", 0.4)
			_sweep(b, rng, 0.1, 1.4, 300.0, 3200.0, 0.4)
			_tone(b, 1.0, 0.6, 880.0, 1760.0, 0.08, 5.0)
		&"raise":
			b = _buf(1.7)
			_tone(b, 0.0, 1.6, 300.0, 900.0, 0.28, 1.2, "sine", 0.2, 7.0)
			_tone(b, 0.0, 1.6, 450.0, 1350.0, 0.1, 1.5, "sine", 0.2, 7.0)
			_noise(b, rng, 0.0, 1.5, 0.1, 2.0, 500.0, 0.2)
		&"soul":
			# A soul swallowed by the temple: a breathy, whispering rush
			# that ends in a soft, hollow gulp.
			b = _buf(0.9)
			_band(b, rng, 0.0, 0.6, 0.22, 0.4, 1500.0, 5000.0)
			_tone(b, 0.0, 0.6, 600.0, 1400.0, 0.06, 1.5, "sine", 0.3, 5.0)
			_tone(b, 0.55, 0.3, 180.0, 70.0, 0.4, 9.0, "sine", 0.01)
		&"summon":
			# The soul host called up: hollow voices moaning upward out of
			# the ground, a deep thud under them, ending in a thin shriek.
			b = _buf(2.4)
			_tone(b, 0.0, 0.5, 50.0, 38.0, 0.6, 6.0, "sine", 0.01)
			for f: float in [180.0, 214.0, 271.0, 320.0]:
				_tone(b, 0.1, 2.1, f, f * 1.9, 0.09, 1.4, "tri", 0.5, 4.5)
			_band(b, rng, 0.2, 2.0, 0.18, 1.0, 600.0, 2400.0)
			_tone(b, 1.7, 0.6, 1800.0, 2600.0, 0.05, 4.0, "sine", 0.1)
		&"banish":
			# A shade coming apart: a long, cold sigh blown away.
			b = _buf(1.1)
			_band(b, rng, 0.0, 1.0, 0.3, 2.5, 900.0, 4200.0)
			_tone(b, 0.0, 0.9, 520.0, 180.0, 0.12, 2.5, "sine", 0.1, 3.0)
		&"quake":
			# The ground shaking: a long, deep, uneven rumble with stones
			# cracking and clattering in it.
			b = _buf(5.0)
			_band(b, rng, 0.0, 4.9, 0.5, 0.4, 30.0, 180.0, true)
			_tone(b, 0.0, 4.8, 34.0, 28.0, 0.4, 0.6, "tri", 0.2, 2.0)
			for k: int in 22:
				var at := rng.randf_range(0.1, 4.4)
				_click(b, rng, at, rng.randf_range(0.15, 0.45), 2500.0)
				_tone(b, at, 0.12, rng.randf_range(90.0, 220.0), 60.0, 0.2, 25.0)
		&"island_rise":
			# An island coming up out of the sea: a grinding, swelling roar of
			# rock under water, the sea boiling and pouring off it.
			b = _buf(6.0)
			_rumble(b, rng, 0.0, 5.8, 0.8)
			_tone(b, 0.0, 5.8, 30.0, 52.0, 0.5, 0.3, "tri", 2.0)
			_band(b, rng, 0.8, 5.0, 0.4, 0.4, 1800.0, 8000.0, true)
			_noise(b, rng, 1.5, 4.4, 0.3, 0.5, 700.0, 1.0, true)
			for k: int in 12:
				_click(b, rng, rng.randf_range(0.5, 5.5), rng.randf_range(0.1, 0.3), 2400.0)
		&"island_sink":
			# An island going under: a vast groan, rock splitting, and the sea
			# rushing in and closing over it.
			b = _buf(6.0)
			_tone(b, 0.0, 5.0, 60.0, 24.0, 0.7, 0.5, "tri", 0.4, 1.5)
			_rumble(b, rng, 0.0, 5.5, 0.7)
			for k: int in 10:
				var at := rng.randf_range(0.2, 3.0)
				_click(b, rng, at, rng.randf_range(0.2, 0.5), 3000.0)
			_noise(b, rng, 2.4, 3.5, 0.6, 0.8, 1400.0, 0.8, true)
			_band(b, rng, 3.0, 2.9, 0.35, 1.2, 300.0, 2500.0)
		&"fissure":
			# The ground tearing open: a long splintering crack and a groan.
			b = _buf(1.6)
			for k: int in 16:
				var at := k * 0.07 + rng.randf_range(0.0, 0.03)
				_click(b, rng, at, 0.6 * (1.0 - k / 20.0), 4000.0)
			_band(b, rng, 0.0, 1.4, 0.4, 2.0, 200.0, 1800.0)
			_tone(b, 0.2, 1.3, 70.0, 45.0, 0.4, 2.0, "tri", 0.1)
		&"eruption":
			# A volcano blowing: a huge deep blast, then a long roaring
			# rush of ash and stone, with rocks clattering down in it.
			b = _buf(5.0)
			_noise(b, rng, 0.0, 0.2, 0.9, 30.0, 0.0)
			_tone(b, 0.0, 2.0, 48.0, 26.0, 1.0, 1.8)
			_rumble(b, rng, 0.05, 4.8, 0.9)
			_band(b, rng, 0.2, 4.6, 0.35, 0.5, 300.0, 2200.0)
			for k: int in 14:
				var at := rng.randf_range(0.8, 4.5)
				_click(b, rng, at, rng.randf_range(0.1, 0.3), 2000.0)
		&"bomb":
			# A lava bomb landing: a heavy wet thump and a sizzle.
			b = _buf(0.8)
			_tone(b, 0.0, 0.3, 80.0, 40.0, 0.8, 12.0, "sine", 0.002)
			_noise(b, rng, 0.0, 0.1, 0.5, 40.0, 900.0)
			_band(b, rng, 0.05, 0.7, 0.25, 4.0, 3000.0, 8000.0)
		&"steam":
			# Lava into the sea: a violent boiling hiss.
			b = _buf(1.6)
			_band(b, rng, 0.0, 1.5, 0.5, 1.6, 2000.0, 9000.0)
			_noise(b, rng, 0.0, 1.4, 0.2, 2.0, 500.0, 0.05, true)
			for k: int in 10:
				_click(b, rng, rng.randf_range(0.0, 1.2), 0.15, 3000.0)
		&"ritual_flare":
			# A ring's power let go: a deep thump and a roaring rush upward.
			b = _buf(1.6)
			_tone(b, 0.0, 0.6, 55.0, 35.0, 0.8, 5.0)
			_sweep(b, rng, 0.0, 1.4, 200.0, 2600.0, 0.5)
			_band(b, rng, 0.0, 1.4, 0.3, 2.0, 400.0, 3000.0)
		&"blood_moon":
			# The moon turning red: a low, dissonant toll swelling and dying.
			b = _buf(3.5)
			for f: float in [65.4, 69.3, 98.0]:
				_tone(b, 0.0, 3.4, f, f, 0.3, 0.9, "tri", 0.6, 1.5)
			_bell(b, 0.0, 130.8, 0.25)
			_bell(b, 0.05, 138.6, 0.2)
		&"curse_barren":
			# Barrenness: a dry, withering hiss sinking into the ground, and a
			# hollow knock, like an empty gourd.
			b = _buf(1.8)
			_band(b, rng, 0.0, 1.5, 0.25, 1.6, 600.0, 3200.0, true)
			_tone(b, 0.0, 1.6, 320.0, 80.0, 0.22, 1.4, "tri", 0.05)
			_tone(b, 1.15, 0.35, 190.0, 170.0, 0.35, 14.0, "sine")
			_click(b, rng, 1.15, 0.4, 1800.0)
		&"curse_ill_luck":
			# Ill Luck: a cracked bell, a little out of tune with itself, and
			# something wooden tumbling over.
			b = _buf(1.6)
			_bell(b, 0.0, 660.0, 0.22)
			_bell(b, 0.0, 628.0, 0.18)
			_tone(b, 0.0, 1.2, 330.0, 300.0, 0.1, 2.0, "tri", 0.01, 0.6)
			for k: int in 6:
				var at := 0.35 + k * 0.11 + rng.randf_range(-0.02, 0.02)
				_tone(b, at, 0.07, rng.randf_range(380.0, 620.0), 300.0, 0.22 * (1.0 - k / 7.0), 40.0)
				_click(b, rng, at, 0.25 * (1.0 - k / 7.0), 3000.0)
		&"curse_madness":
			# Madness: voices wobbling up and down out of step, and a giggle.
			b = _buf(2.2)
			var f: float = 300.0
			_voice(b, rng, 0.0, 2.0, [0.0, f, 0.2, f * 1.6, 0.4, f * 0.9, 0.6, f * 1.8, 0.8, f * 0.8, 1.0, f * 1.3], EH, 0.3, 0.3)
			_voice(b, rng, 0.15, 1.9, [0.0, f * 1.5, 0.25, f, 0.5, f * 2.0, 0.75, f * 1.1, 1.0, f * 0.7], AH, 0.25, 0.4)
			for k: int in 5:
				_voice(b, rng, 1.2 + k * 0.13, 0.1, [0.0, 900.0 - k * 40.0, 1.0, 760.0 - k * 40.0], AH, 0.3, 0.2)
		&"avatar_rise":
			# The god climbing out of the ground: a grinding rumble swelling up
			# under a rising, hollow roar of many voices.
			b = _buf(5.0)
			_rumble(b, rng, 0.0, 5.0, 0.6)
			_tone(b, 0.0, 4.8, 36.0, 55.0, 0.5, 0.25, "sine", 0.6)
			for k: int in 4:
				var f: float = [73.0, 87.0, 110.0, 98.0][k]
				_voice(b, rng, 0.6 + k * 0.4, 4.0 - k * 0.4, [0.0, f * 0.8, 0.7, f * 1.2, 1.0, f], AH, 0.12, 0.5)
			_sweep(b, rng, 1.5, 3.4, 200.0, 2600.0, 0.15)
		&"avatar_stomp":
			# A foot the size of a house coming down: a vast thump and stones
			# cracking.
			b = _buf(1.6)
			_tone(b, 0.0, 1.2, 60.0, 28.0, 0.9, 3.5, "sine", 0.004)
			_noise(b, rng, 0.0, 0.5, 0.5, 6.0, 500.0)
			_rumble(b, rng, 0.05, 1.5, 0.4)
			for k: int in 5:
				_click(b, rng, 0.08 + k * 0.07 + rng.randf() * 0.05, 0.3, 2500.0)
		&"bleat":
			# A goat: a nasal, wobbling "meh-eh-eh".
			b = _buf(0.65)
			_voice(b, rng, 0.0, 0.6, [0.0, 360.0, 0.2, 420.0, 0.35, 380.0, 0.5, 430.0, 0.7, 390.0, 1.0, 330.0], EH, 0.55, 0.5)
			_tone(b, 0.0, 0.6, 360.0, 330.0, 0.08, 3.0, "tri", 0.02, 0.35)
		&"stampede":
			# Hooves: a thudding rush that swells and runs off, with a bleat in it.
			b = _buf(3.0)
			_rumble(b, rng, 0.0, 3.0, 0.35)
			for k: int in 46:
				var at := k * 0.062 + rng.randf() * 0.03
				var loud := sin(clampf(at / 2.9, 0.0, 1.0) * PI)
				_tone(b, at, 0.08, 140.0 + rng.randf() * 60.0, 70.0, 0.35 * loud, 30.0, "sine", 0.001)
				_click(b, rng, at, 0.12 * loud, 1500.0)
			_voice(b, rng, 0.6, 0.5, [0.0, 380.0, 0.5, 440.0, 1.0, 340.0], EH, 0.25, 0.5)
		&"stitch":
			# A mortician at the slab: a bone needle punched through hide and
			# the thread drawn through after it, wetly.
			b = _buf(0.5)
			_click(b, rng, 0.0, 0.35, 2600.0)
			_noise(b, rng, 0.02, 0.06, 0.25, 30.0, 1800.0)
			_sweep(b, rng, 0.1, 0.32, 1300.0, 2600.0, 0.14)
			_noise(b, rng, 0.12, 0.2, 0.1, 10.0, 600.0, 0.0, true)
		&"gibbet_creak":
			# Someone hanged: the drop, a rope snapping taut, and the slow
			# creak of the arm taking the weight.
			b = _buf(1.6)
			_noise(b, rng, 0.0, 0.18, 0.3, 14.0, 900.0, 0.01)
			_tone(b, 0.16, 0.12, 180.0, 90.0, 0.4, 30.0, "sine", 0.001)
			_click(b, rng, 0.16, 0.45, 2200.0)
			_creak(b, rng, 0.35, 0.5, 0.35)
			_creak(b, rng, 1.0, 0.45, 0.22)
		&"ossuary":
			# A grave dug over: bones tipped from a basket into the
			# ossuary, a dry clatter and a settling rattle.
			b = _buf(1.4)
			_noise(b, rng, 0.0, 0.25, 0.12, 8.0, 1200.0, 0.02)
			for k: int in 16:
				var t := 0.08 + k * 0.05 + rng.randf_range(0.0, 0.05) + (0.0 if k < 10 else (k - 10) * 0.07)
				_click(b, rng, t, rng.randf_range(0.18, 0.4), rng.randf_range(1800.0, 4200.0))
				_tone(b, t, 0.06, rng.randf_range(600.0, 1100.0), 500.0, 0.06, 40.0, "sine", 0.001)
		&"prison_gate":
			# A stockade gate: a heavy wooden creak, a slam and a bar
			# dropped across it.
			b = _buf(1.1)
			_creak(b, rng, 0.0, 0.45, 0.3)
			_tone(b, 0.45, 0.2, 110.0, 70.0, 0.5, 18.0, "sine", 0.001)
			_noise(b, rng, 0.45, 0.15, 0.35, 12.0, 1400.0, 0.01)
			_click(b, rng, 0.78, 0.4, 1800.0)
			_tone(b, 0.78, 0.25, 160.0, 120.0, 0.25, 14.0, "sine", 0.001)
		&"wolf_howl":
			# A pack howling: one long rising howl, then two or three
			# joining off pitch.
			b = _buf(4.0)
			_voice(b, rng, 0.0, 2.6, [0.0, 330.0, 0.25, 520.0, 0.7, 560.0, 1.0, 420.0], Vector3(400.0, 800.0, 2600.0), 0.35, 0.15)
			_voice(b, rng, 0.9, 2.4, [0.0, 380.0, 0.3, 610.0, 0.8, 640.0, 1.0, 470.0], Vector3(380.0, 760.0, 2500.0), 0.25, 0.15)
			_voice(b, rng, 1.5, 2.3, [0.0, 300.0, 0.35, 480.0, 1.0, 360.0], Vector3(420.0, 820.0, 2600.0), 0.2, 0.2)
		&"wolf_snarl":
			# A wolf close up: a rough snarl and a snap at the end.
			b = _buf(1.0)
			_voice(b, rng, 0.0, 0.75, [0.0, 140.0, 0.5, 180.0, 1.0, 120.0], EH, 0.4, 1.0)
			_noise(b, rng, 0.0, 0.7, 0.15, 2.0, 1500.0, 0.05)
			_click(b, rng, 0.8, 0.5, 3000.0)
			_tone(b, 0.8, 0.08, 400.0, 200.0, 0.3, 40.0, "sine", 0.001)
		&"fox_bark":
			# A fox's harsh, almost human scream-bark, twice.
			b = _buf(0.8)
			for t: float in [0.0, 0.38]:
				_voice(b, rng, t, 0.28, [0.0, 700.0, 0.3, 1000.0, 1.0, 600.0], EH, 0.45, 0.7)
		&"seal_bark":
			# Seals barking and grunting, two or three voices.
			b = _buf(1.2)
			for k: int in 4:
				var t := k * 0.26 + rng.randf_range(0.0, 0.06)
				var f := rng.randf_range(220.0, 340.0)
				_voice(b, rng, t, 0.2, [0.0, f, 0.4, f * 1.25, 1.0, f * 0.8], AH, 0.4, 0.6)
		&"rabbit_squeal":
			# A rabbit's thin squeal.
			b = _buf(0.4)
			_voice(b, rng, 0.0, 0.32, [0.0, 1600.0, 0.3, 2200.0, 1.0, 1400.0], Vector3(1200.0, 2600.0, 3600.0), 0.3, 0.3)
		&"net_cast":
			# A net flung out: a whirl of cord and a broad slap of water.
			b = _buf(1.2)
			_band(b, rng, 0.0, 0.55, 0.25, 3.0, 900.0, 3500.0)
			_noise(b, rng, 0.55, 0.6, 0.5, 6.0, 1800.0, 0.005)
			for k: int in 10:
				_click(b, rng, 0.6 + rng.randf() * 0.4, rng.randf_range(0.05, 0.15), rng.randf_range(2000.0, 5000.0))
		&"spear_throw":
			# A light spear thrown: a grunt, a whip of air and a thud.
			b = _buf(0.5)
			_voice(b, rng, 0.0, 0.12, [0.0, 180.0, 1.0, 140.0], AH, 0.25, 0.3)
			_band(b, rng, 0.08, 0.22, 0.3, 4.0, 1500.0, 4500.0)
			_tone(b, 0.34, 0.12, 140.0, 90.0, 0.35, 30.0, "sine", 0.001)
		&"call_home":
			# A parent calling the children in at dusk: two long, carrying
			# syllables, the second falling.
			b = _buf(1.4)
			_voice(b, rng, 0.0, 0.45, [0.0, 330.0, 0.5, 380.0, 1.0, 370.0], EH, 0.45, 0.15)
			_voice(b, rng, 0.5, 0.85, [0.0, 390.0, 0.3, 360.0, 1.0, 250.0], AH, 0.45, 0.15)
		&"tidal_wave":
			# A wall of water coming ashore: a rising roar, the crest
			# crashing, a long hiss of water running up the land and back.
			b = _buf(6.0)
			_band(b, rng, 0.0, 2.6, 0.5, 0.3, 120.0, 900.0, true)
			_rumble(b, rng, 0.0, 3.2, 0.6)
			_noise(b, rng, 2.4, 1.2, 0.8, 2.5, 2500.0, 0.01)
			_tone(b, 2.4, 0.8, 70.0, 40.0, 0.6, 4.0)
			_band(b, rng, 3.0, 2.9, 0.4, 0.9, 1500.0, 7000.0)
		&"night_terror":
			# A village waking screaming: a low swell, then many voices crying
			# out at once in the dark, and doors banging.
			b = _buf(3.0)
			_tone(b, 0.0, 1.2, 55.0, 75.0, 0.4, 0.6, "tri", 0.8)
			for k: int in 6:
				var at := 0.9 + rng.randf_range(0.0, 0.5)
				var f := rng.randf_range(380.0, 620.0)
				_voice(b, rng, at, rng.randf_range(0.7, 1.3), [0.0, f, 0.3, f * 1.35, 1.0, f * 0.8], AH if k % 2 else EH, 0.14, 0.5)
			for k: int in 4:
				_tone(b, rng.randf_range(1.2, 2.6), 0.15, 140.0, 90.0, 0.35, 20.0, "sine", 0.001)
		&"god_howl":
			# The god howling: vast, hoarse, not quite a wolf, answered from
			# far off.
			b = _buf(4.0)
			_voice(b, rng, 0.0, 2.4, [0.0, 110.0, 0.35, 185.0, 0.8, 170.0, 1.0, 120.0], Vector3(500.0, 900.0, 2400.0), 0.55, 0.6)
			_tone(b, 0.0, 2.4, 55.0, 85.0, 0.3, 0.8, "tri", 0.3)
			_voice(b, rng, 2.6, 1.3, [0.0, 420.0, 0.4, 560.0, 1.0, 470.0], Vector3(400.0, 800.0, 2600.0), 0.12, 0.2)
		&"launch":
			# A boat run down the slipway: logs rumbling under it, a big
			# splash and a ragged cheer.
			b = _buf(2.0)
			_rumble(b, rng, 0.0, 1.0, 0.45)
			_noise(b, rng, 0.95, 0.8, 0.6, 3.0, 1400.0, 0.01)
			for k: int in 4:
				_voice(b, rng, 1.2 + k * 0.07, 0.6, [0.0, 260.0 + k * 40.0, 0.4, 360.0 + k * 30.0, 1.0, 300.0], AH, 0.15, 0.4)
		&"capsize":
			# A canoe rolling over: a wooden knock, a heavy splash and a cry
			# cut off by the water.
			b = _buf(1.8)
			_tone(b, 0.0, 0.25, 180.0, 120.0, 0.5, 16.0, "sine", 0.001)
			_voice(b, rng, 0.15, 0.45, [0.0, 300.0, 0.5, 420.0, 1.0, 380.0], AH, 0.3, 0.5)
			_noise(b, rng, 0.5, 1.2, 0.6, 3.0, 1200.0, 0.01)
			_noise(b, rng, 0.55, 1.0, 0.35, 2.0, 300.0, 0.02, true)
		&"crab_scuttle":
			# Many small claws clicking over sand and pebbles.
			b = _buf(0.8)
			for k: int in 28:
				_click(b, rng, rng.randf_range(0.0, 0.75), rng.randf_range(0.05, 0.16), rng.randf_range(3000.0, 7000.0))
			_noise(b, rng, 0.0, 0.8, 0.03, 2.0, 3000.0, 0.05)
		&"bear_roar":
			# A bear rearing up: a deep, rough, rolling bellow with a growl
			# under it.
			b = _buf(1.8)
			_voice(b, rng, 0.0, 1.6, [0.0, 90.0, 0.15, 125.0, 0.5, 110.0, 1.0, 70.0], AH, 0.55, 1.0)
			_noise(b, rng, 0.0, 1.6, 0.22, 1.5, 700.0, 0.08)
			_tone(b, 0.0, 1.5, 48.0, 38.0, 0.3, 1.4, "sine", 0.05)
		&"whale_blow":
			# A whale breathing out at the surface: a long, wet whoosh of
			# spray and a low hollow breath under it.
			b = _buf(1.6)
			_band(b, rng, 0.0, 1.4, 0.45, 1.8, 500.0, 5000.0)
			_noise(b, rng, 0.0, 1.2, 0.25, 2.0, 300.0, 0.03, true)
			_tone(b, 0.0, 1.0, 70.0, 55.0, 0.15, 2.5, "sine", 0.06)
		&"wings":
			# A flock taking off: a burst of flapping that thins as it goes,
			# and a few harsh calls.
			b = _buf(1.5)
			for k: int in 34:
				var at := rng.randf() * 1.1 * rng.randf()
				_band(b, rng, at, 0.07, 0.22 * (1.0 - at / 1.3), 40.0, 400.0, 2600.0)
			for k: int in 3:
				var at := 0.1 + k * 0.3 + rng.randf() * 0.1
				_voice(b, rng, at, 0.18, [0.0, 820.0, 1.0, 640.0], AH, 0.12, 0.9)
		&"laugh":
			# A small crowd laughing at a story: a few voices, "ha-ha-ha", out
			# of step.
			b = _buf(1.4)
			for k: int in 4:
				var f := rng.randf_range(150.0, 320.0)
				var at := rng.randf() * 0.25
				for n: int in 4:
					_voice(b, rng, at + n * 0.17, 0.11, [0.0, f * 1.1, 1.0, f], AH, 0.14, 0.3)
			return _stream(b, false)
		&"arena_cheer":
			# A crowd round the arena roaring at a blow: a swell of many
			# voices shouting "hey!" out of step, over a rush of noise.
			b = _buf(1.8)
			_noise(b, rng, 0.0, 1.6, 0.18, 2.0, 1400.0, 0.15)
			for k: int in 7:
				var f := rng.randf_range(140.0, 330.0)
				var at := rng.randf() * 0.3
				_voice(b, rng, at, rng.randf_range(0.5, 1.0), [0.0, f, 0.3, f * 1.25, 1.0, f * 0.9], AH if k % 2 == 0 else EH, 0.16, 0.5)
			return _stream(b, false)
		&"abomination_roar":
			# An Abomination bellowing: two voices that don't agree, a man's
			# and a goat's, through a throat sewn up wrong.
			b = _buf(2.0)
			_voice(b, rng, 0.0, 1.8, [0.0, 110.0, 0.2, 150.0, 0.6, 135.0, 1.0, 80.0], AH, 0.5, 0.8)
			_voice(b, rng, 0.1, 1.6, [0.0, 330.0, 0.3, 420.0, 0.5, 370.0, 0.7, 440.0, 1.0, 300.0], EH, 0.3, 0.6)
			_noise(b, rng, 0.0, 1.8, 0.16, 1.2, 1200.0, 0.2)
			_tone(b, 0.0, 1.6, 55.0, 42.0, 0.3, 1.2, "sine", 0.1)
		&"avatar_roar":
			# The god bellowing: vast, inhuman, a little ridiculous.
			b = _buf(2.8)
			_voice(b, rng, 0.0, 2.6, [0.0, 70.0, 0.15, 95.0, 0.7, 88.0, 1.0, 55.0], AH, 0.5, 0.9)
			_voice(b, rng, 0.05, 2.5, [0.0, 104.0, 0.2, 140.0, 0.8, 120.0, 1.0, 80.0], AH, 0.25, 0.8)
			_noise(b, rng, 0.0, 2.6, 0.18, 0.8, 900.0, 0.2)
			_tone(b, 0.0, 2.6, 40.0, 32.0, 0.35, 0.8, "sine", 0.2)
		&"avatar_dissolve":
			# The body coming apart: a crumbling hiss, falling grit and a long,
			# relieved sigh of many souls.
			b = _buf(4.0)
			_band(b, rng, 0.0, 3.8, 0.25, 0.6, 700.0, 4500.0, true)
			for k: int in 14:
				_click(b, rng, rng.randf() * 3.0, 0.12, 2000.0)
			_voice(b, rng, 1.0, 2.8, [0.0, 330.0, 1.0, 180.0], AH, 0.1, 0.9)
			_voice(b, rng, 1.2, 2.6, [0.0, 392.0, 1.0, 220.0], EH, 0.08, 0.9)
		&"anoint":
			# A prophet anointed: a deep gong and a rush rising out of it.
			b = _buf(2.6)
			_tone(b, 0.0, 2.4, 82.0, 78.0, 0.45, 1.6, "sine", 0.004)
			_tone(b, 0.0, 1.8, 164.0 * 1.01, 160.0, 0.18, 2.2, "sine", 0.004)
			_tone(b, 0.0, 1.2, 246.0 * 1.02, 240.0, 0.1, 3.0, "tri", 0.004)
			_click(b, rng, 0.0, 0.4, 900.0)
			_sweep(b, rng, 0.3, 2.0, 300.0, 4200.0, 0.22)
		&"hope_breaks":
			# A village's hope giving out: the good god's bright chime, cracked,
			# sagging flat, and a dull knock as it falls silent.
			b = _buf(2.2)
			var falling := [1568.0, 1318.5, 1046.5]
			for k: int in falling.size():
				_bell(b, k * 0.12, falling[k], 0.2)
				_bell(b, k * 0.12 + 0.01, falling[k] * 0.97, 0.12)
			_click(b, rng, 0.4, 0.5, 2500.0)
			_tone(b, 0.4, 1.7, 784.0, 523.0, 0.12, 1.6, "tri", 0.01, 0.4)
			_band(b, rng, 0.4, 0.3, 0.12, 8.0, 1500.0, 5000.0)
			_tone(b, 0.45, 0.6, 110.0, 70.0, 0.2, 5.0, "sine")
		&"blessing":
			# Saccharine.
			b = _buf(1.5)
			var notes := [1046.5, 1318.5, 1568.0, 2093.0]
			for k: int in notes.size():
				_bell(b, k * 0.08, notes[k], 0.22)
		&"miasma":
			b = _buf(2.3)
			_band(b, rng, 0.0, 2.2, 0.3, 0.0, 800.0, 3000.0, true)
			_tone(b, 0.0, 2.2, 70.0, 64.0, 0.15, 1.0, "sine", 0.6, 1.3)
		&"freeze":
			# A cold snap arriving: a falling glassy whine over ice cracking outwards.
			b = _buf(1.8)
			_tone(b, 0.0, 1.7, 2600.0, 1400.0, 0.12, 1.5, "sine", 0.05, 0.6)
			_tone(b, 0.0, 1.7, 3900.0, 2100.0, 0.06, 1.8, "sine", 0.05)
			for k: int in 14:
				var at := 0.05 + k * 0.11 + rng.randf_range(-0.03, 0.03)
				_click(b, rng, at, 0.5 * (1.0 - k / 16.0), 7000.0)
				_tone(b, at, 0.08, rng.randf_range(1800.0, 3200.0), 900.0, 0.18 * (1.0 - k / 16.0), 50.0)
			_band(b, rng, 0.0, 1.6, 0.12, 1.2, 3000.0, 9000.0)
		&"strike":
			b = _buf(0.3)
			_sweep(b, rng, 0.0, 0.12, 800.0, 3200.0, 0.4)
			_tone(b, 0.08, 0.18, 180.0, 90.0, 0.5, 25.0)
		&"good_horn":
			# The good god's faithful set out: two bright, smug notes.
			b = _buf(1.0)
			_tone(b, 0.0, 0.38, 392.0, 392.0, 0.28, 3.0, "tri", 0.05, 5.0)
			_tone(b, 0.4, 0.55, 523.25, 523.25, 0.3, 2.5, "tri", 0.05, 5.0)
			_bell(b, 0.4, 2093.0, 0.08)
		&"bow":
			# A bowstring let go: a dry twang and the hiss of the arrow.
			b = _buf(0.45)
			_tone(b, 0.0, 0.25, 210.0, 190.0, 0.45, 18.0, "tri")
			_click(b, rng, 0.0, 0.5, 3000.0)
			_sweep(b, rng, 0.02, 0.3, 2400.0, 900.0, 0.18)
		&"slap":
			# The evil hand swatting the good one: a vast, fleshy smack, a
			# yelp of a chime knocked out of it.
			b = _buf(0.7)
			_noise(b, rng, 0.0, 0.08, 0.9, 40.0, 4000.0)
			_tone(b, 0.0, 0.25, 140.0, 70.0, 0.7, 14.0)
			_noise(b, rng, 0.02, 0.3, 0.25, 9.0, 900.0, 0.0, true)
			_bell(b, 0.06, 1568.0, 0.07)
			_tone(b, 0.1, 0.35, 1046.5, 700.0, 0.08, 6.0, "tri")
		&"smack":
			# The god slapping a follower: a big, flat, fleshy crack and a
			# little thud of them going over. Smaller than the swat.
			b = _buf(0.5)
			_noise(b, rng, 0.0, 0.06, 0.95, 55.0, 5000.0)
			_tone(b, 0.0, 0.18, 190.0, 95.0, 0.55, 18.0)
			_noise(b, rng, 0.18, 0.2, 0.3, 14.0, 500.0, 0.0, true)
		&"flick":
			# A vast fingernail flicked: a sharp snap and a short whoosh.
			b = _buf(0.45)
			_click(b, rng, 0.0, 0.9, 6000.0)
			_tone(b, 0.0, 0.08, 900.0, 400.0, 0.35, 40.0, "tri")
			_sweep(b, rng, 0.03, 0.35, 2600.0, 500.0, 0.3)
		&"point":
			# The god singling something out: the sky leaning in, a low
			# hum rising and a soft, ominous knock at the end.
			b = _buf(1.2)
			_tone(b, 0.0, 1.1, 55.0, 82.0, 0.45, 1.2, "sine", 0.25, 0.02)
			_tone(b, 0.0, 1.1, 110.5, 164.0, 0.18, 1.6, "tri", 0.3)
			_band(b, rng, 0.0, 1.0, 0.12, 1.5, 200.0, 1200.0, true)
			_tone(b, 0.95, 0.25, 98.0, 70.0, 0.5, 16.0, "sine", 0.001)
		&"monument_stage":
			# A stage of the monument finished: a vast block of stone
			# grinding into place, a deep thud, and a crowd's gasp.
			b = _buf(2.6)
			_rumble(b, rng, 0.0, 1.3, 0.45)
			_tone(b, 1.2, 0.9, 62.0, 40.0, 0.8, 4.0, "sine", 0.002)
			_noise(b, rng, 1.2, 0.3, 0.4, 16.0, 700.0, 0.0, true)
			_band(b, rng, 1.35, 1.1, 0.22, 2.2, 300.0, 2400.0)
		&"immure":
			# Someone walled into the monument: mortar slapped on, a stone
			# scraped into place, a muffled cry cut off by a knock.
			b = _buf(1.5)
			_noise(b, rng, 0.0, 0.12, 0.6, 28.0, 2000.0, 0.0, true)
			_sweep(b, rng, 0.2, 0.55, 900.0, 300.0, 0.3)
			_voice(b, rng, 0.45, 0.6, [0.0, 230.0, 0.5, 280.0, 1.0, 200.0], AH, 0.18, 0.6)
			_tone(b, 1.05, 0.3, 120.0, 80.0, 0.6, 18.0, "sine", 0.001)
		&"spy_caught":
			# A spy found out: a woman's sharp "there!", and a crowd's angry
			# shout rising over it.
			b = _buf(1.6)
			_voice(b, rng, 0.0, 0.3, [0.0, 420.0, 0.4, 560.0, 1.0, 380.0], EH, 0.4, 0.3)
			_noise(b, rng, 0.25, 1.3, 0.15, 1.8, 1300.0, 0.3)
			for k: int in 5:
				var f := rng.randf_range(130.0, 260.0)
				_voice(b, rng, 0.25 + rng.randf() * 0.25, rng.randf_range(0.6, 1.0), [0.0, f, 0.5, f * 1.2, 1.0, f * 0.85], AH if k % 2 == 0 else EH, 0.14, 0.6)
		&"poison":
			# Poison into a well: a slow drip, a plop deep in the shaft and
			# a faint, sickly fizz.
			b = _buf(1.4)
			for at: float in [0.0, 0.28]:
				_tone(b, at, 0.08, 1500.0, 2300.0, 0.25, 40.0, "sine", 0.001)
			_tone(b, 0.55, 0.25, 260.0, 520.0, 0.45, 14.0, "sine", 0.001)
			_band(b, rng, 0.6, 0.75, 0.1, 3.0, 2500.0, 7000.0, true)
		&"season_turn":
			# The season turning: a soft swell of wind and a slow fall of
			# tuned wood, four notes down.
			b = _buf(2.6)
			_band(b, rng, 0.0, 2.4, 0.12, 1.2, 300.0, 1400.0, true)
			for k: int in 4:
				_kalimba(b, 0.3 + k * 0.38, [523.0, 440.0, 392.0, 330.0][k], 0.3)
		&"scroll":
			# The chronicle unrolled: a dry rustle of barkcloth sliding out
			# and two soft wooden knocks of its rollers.
			b = _buf(1.1)
			_band(b, rng, 0.0, 0.8, 0.22, 2.5, 1800.0, 6500.0, true)
			_sweep(b, rng, 0.05, 0.6, 2500.0, 900.0, 0.12)
			for at: float in [0.0, 0.78]:
				_tone(b, at, 0.12, 420.0, 380.0, 0.35, 40.0)
		&"title":
			# A title earned: a quick flourish on the skin drum and one bright
			# tine left ringing.
			b = _buf(1.2)
			for k: int in 4:
				_tone(b, k * 0.07, 0.18, 210.0 - k * 12.0, 110.0, 0.45, 22.0)
				_noise(b, rng, k * 0.07, 0.06, 0.18, 40.0, 900.0, 0.0, true)
			_tone(b, 0.38, 0.35, 150.0, 70.0, 0.8, 9.0)
			_kalimba(b, 0.4, 880.0, 0.22)
		&"war_drum":
			b = _buf(0.95)
			for at: float in [0.0, 0.25, 0.5]:
				_tone(b, at, 0.3, 92.0, 55.0, 0.8, 14.0)
				_noise(b, rng, at, 0.12, 0.3, 30.0, 300.0, 0.0, true)
		&"click":
			b = _buf(0.08)
			_tone(b, 0.0, 0.06, 1800.0, 1780.0, 0.3, 120.0)
			_tone(b, 0.0, 0.05, 900.0, 890.0, 0.15, 100.0)
		&"message":
			b = _buf(0.4)
			_kalimba(b, 0.0, 1318.5, 0.12)
		&"fire_loop":
			b = _buf(2.3)
			_noise(b, rng, 0.0, 2.3, 0.35, 0.0, 600.0, 0.0, true)
			for k: int in 70:
				_click(b, rng, rng.randf_range(0.0, 2.25), rng.randf_range(0.05, 0.4), 5000.0)
			return _stream(_loopify(b, 0.3), true)
		&"rain_loop":
			b = _buf(2.3)
			_band(b, rng, 0.0, 2.3, 0.35, 0.0, 400.0, 4500.0)
			for k: int in 60:
				_click(b, rng, rng.randf_range(0.0, 2.25), rng.randf_range(0.03, 0.12), 7000.0)
			return _stream(_loopify(b, 0.3), true)
		&"locusts_loop":
			# A locust swarm: a dense, dry whirring and clicking.
			b = _buf(3.0)
			_band(b, rng, 0.0, 3.0, 0.3, 0.0, 2500.0, 7000.0)
			_modulate(b, 9.0, 0.3)
			for k: int in 140:
				_click(b, rng, rng.randf_range(0.0, 2.95), rng.randf_range(0.03, 0.12), 8000.0)
			return _stream(_loopify(b, 0.3), true)
		&"rats_loop":
			# Rats pouring over the ground: squeaks, scrabbling and gnawing.
			b = _buf(2.5)
			for k: int in 90:
				_click(b, rng, rng.randf_range(0.0, 2.45), rng.randf_range(0.03, 0.15), 4500.0)
			for k: int in 9:
				var f := rng.randf_range(2600.0, 3800.0)
				_tone(b, rng.randf_range(0.0, 2.3), 0.08, f, f * 1.2, 0.08, 25.0, "tri", 0.005)
			return _stream(_loopify(b, 0.3), true)
		&"wind_loop":
			b = _buf(4.0)
			_noise(b, rng, 0.0, 4.0, 0.5, 0.0, 450.0, 0.0, true)
			_modulate(b, 4.0, 0.45)
			return _stream(b, true)
		&"sea_loop":
			b = _buf(6.0)
			_noise(b, rng, 0.0, 6.0, 0.5, 0.0, 700.0, 0.0, true)
			_modulate(b, 3.0, 0.7)
			return _stream(b, true)
		&"paddle_loop":
			# Paddles dipping and pulling, two paddlers out of step.
			b = _buf(2.4)
			for t: float in [0.0, 1.2, 0.5, 1.7]:
				_noise(b, rng, t, 0.45, 0.25, 5.0, 900.0, 0.01)
				_band(b, rng, t + 0.05, 0.3, 0.08, 4.0, 300.0, 1200.0)
			return _stream(b, true)
		&"creak_loop":
			# A house rocking on its posts: a creak, a pause, a creak.
			b = _buf(1.48)
			_creak(b, rng, 0.02, 0.4, 0.45)
			_creak(b, rng, 0.76, 0.4, 0.4)
			return _stream(b, true)
		&"night_loop":
			# The island after dark: two insects trilling at their own pace,
			# a low frog now and then, over a hush.
			b = _buf(4.3)
			_noise(b, rng, 0.0, 4.3, 0.06, 0.0, 300.0, 0.0, true)
			var t := 0.0
			while t < 4.0:
				for k: int in 3:
					_tone(b, t + k * 0.035, 0.022, 4300.0, 4250.0, 0.09, 60.0)
				t += 0.42
			t = 0.2
			while t < 4.0:
				for k: int in 5:
					_tone(b, t + k * 0.028, 0.018, 5200.0, 5150.0, 0.05, 70.0)
				t += 0.77
			for at: float in [0.6, 2.4]:
				_tone(b, at, 0.28, 190.0, 160.0, 0.18, 8.0, "tri", 0.02, 22.0)
			return _stream(_loopify(b, 0.3), true)
		&"chant_loop":
			# A ring chanting: low voices droning on one note and its
			# neighbour, with a rasp of breath.
			b = _buf(4.2)
			for k: int in 4:
				var f: float = [98.0, 110.0, 98.0, 147.0][k]
				_voice(b, rng, k * 0.15, 4.0, [0.0, f, 0.5, f * 1.02, 1.0, f], AH if k % 2 == 0 else EH, 0.12, 0.05)
			_noise(b, rng, 0.0, 4.2, 0.04, 0.0, 1200.0, 0.3)
			_modulate(b, 4.0, 0.25)
			return _stream(_loopify(b, 0.4), true)
		&"sermon_loop":
			# The evil prophet ranting in made-up words, with a crowd murmuring
			# under it.
			b = _buf(4.0)
			var at := 0.05
			while at < 3.6:
				var span := rng.randf_range(0.18, 0.45)
				var f := rng.randf_range(140.0, 210.0)
				var up := f * rng.randf_range(1.1, 1.5)
				_voice(b, rng, at, span, [0.0, f, 0.4, up, 1.0, f * 0.85], AH if rng.randf() < 0.5 else EH, 0.28, 0.35)
				at += span + rng.randf_range(0.04, 0.22)
			for k: int in 3:
				var g: float = [110.0, 131.0, 98.0][k]
				_voice(b, rng, k * 0.3, 3.8, [0.0, g, 0.5, g * 1.05, 1.0, g], AH, 0.05, 0.4)
			_band(b, rng, 0.0, 4.0, 0.05, 0.0, 300.0, 1400.0)
			return _stream(_loopify(b, 0.4), true)
		&"homily_loop":
			# The good prophet: a sweet, sing-song voice rising and falling.
			b = _buf(4.0)
			var tune := [523.3, 587.3, 659.3, 587.3, 523.3, 659.3, 784.0, 659.3]
			for k: int in tune.size():
				var f: float = tune[k]
				_voice(b, rng, k * 0.46, 0.42, [0.0, f, 0.6, f * 1.03, 1.0, f], EH if k % 2 == 0 else AH, 0.16, 0.02)
			_bell(b, 0.0, 1046.5, 0.05)
			_bell(b, 1.84, 1318.5, 0.05)
			return _stream(_loopify(b, 0.35), true)
		&"hand_drum_loop":
			# Someone drumming for fun: a quick, bouncing hand-drum rhythm,
			# a low open note and bright slaps, with a little swing.
			b = _buf(2.4)
			var hits := [[0.0, 0], [0.3, 1], [0.45, 1], [0.6, 0], [0.9, 1], [1.2, 0], [1.35, 1], [1.5, 0], [1.8, 1], [1.95, 1], [2.1, 1]]
			for hit: Array in hits:
				var at: float = hit[0]
				if hit[1] == 0:
					_tone(b, at, 0.25, 110.0, 85.0, 0.6, 14.0, "sine", 0.002)
				else:
					_tone(b, at, 0.08, 330.0, 280.0, 0.25, 40.0, "sine", 0.001)
					_noise(b, rng, at, 0.05, 0.3, 60.0, 3500.0)
			return _stream(_loopify(b, 0.05), true)
		&"story_loop":
			# A storyteller: one voice rising and falling in made-up words,
			# slower and warmer than a sermon, with pauses.
			b = _buf(4.0)
			var at := 0.1
			while at < 3.5:
				var span := rng.randf_range(0.2, 0.55)
				var f := rng.randf_range(120.0, 175.0)
				_voice(b, rng, at, span, [0.0, f, 0.5, f * rng.randf_range(1.0, 1.3), 1.0, f * 0.9], AH if rng.randf() < 0.6 else EH, 0.22, 0.25)
				at += span + rng.randf_range(0.08, 0.4)
			_band(b, rng, 0.0, 4.0, 0.03, 0.0, 300.0, 1200.0)
			return _stream(_loopify(b, 0.15), true)
		&"children_loop":
			# Children at play: shrieks, giggles and running feet.
			b = _buf(3.0)
			for k: int in 9:
				var at := rng.randf() * 2.6
				var f := rng.randf_range(420.0, 620.0)
				_voice(b, rng, at, rng.randf_range(0.12, 0.3), [0.0, f, 0.5, f * 1.35, 1.0, f * 1.1], EH, 0.12, 0.3)
			for k: int in 24:
				_click(b, rng, rng.randf() * 3.0, 0.08, 1200.0)
			return _stream(_loopify(b, 0.1), true)
		&"drum_loop":
			# A ceremony's drums: a slow, heavy beat and a quicker answer.
			b = _buf(2.4)
			for k: int in 4:
				_tone(b, k * 0.6, 0.35, 70.0, 50.0, 0.7, 9.0, "sine", 0.002)
				_noise(b, rng, k * 0.6, 0.05, 0.25, 50.0, 600.0)
			for at: float in [0.3, 0.45, 1.5, 1.65, 1.95]:
				_tone(b, at, 0.15, 160.0, 130.0, 0.35, 18.0, "sine", 0.002)
				_click(b, rng, at, 0.15, 2500.0)
			return _stream(_loopify(b, 0.05), true)
		&"sky_loop":
			# The heavens turning under the god's hand: a vast stone grinding.
			b = _buf(3.3)
			_noise(b, rng, 0.0, 3.3, 0.55, 0.0, 110.0, 0.0, true)
			_rumble(b, rng, 0.0, 3.3, 0.4)
			for at: float in [0.3, 1.4, 2.3]:
				_tone(b, at, 0.5, 70.0, 55.0, 0.25, 3.0, "tri", 0.05)
			_modulate(b, 3.0, 0.35)
			return _stream(_loopify(b, 0.3), true)
		_:
			return null
	return _stream(b, false)


static func _buf(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seconds * RATE))
	return b


static func _range(b: PackedFloat32Array, start: float, seconds: float) -> Vector2i:
	var from := clampi(int(start * RATE), 0, b.size())
	return Vector2i(from, mini(b.size(), from + int(seconds * RATE)))


## A tone gliding from [param f0] to [param f1] Hz, decaying at [param decay]
## per second after an [param attack] (s), optionally with vibrato.
static func _tone(b: PackedFloat32Array, start: float, seconds: float, f0: float, f1: float, amp: float, decay: float, shape := "sine", attack := 0.002, vibrato := 0.0) -> void:
	var r := _range(b, start, seconds)
	var n := maxi(r.y - r.x, 1)
	var phase := 0.0
	var env_decay := exp(-decay / RATE)
	var env := 1.0
	var attack_n := maxf(attack * RATE, 1.0)
	for i: int in range(r.x, r.y):
		var k := i - r.x
		var t := float(k) / n
		var f := lerpf(f0, f1, t)
		if vibrato > 0.0:
			f *= 1.0 + 0.02 * sin(TAU * vibrato * k / RATE)
		phase = fmod(phase + f / RATE, 1.0)
		var s := 0.0
		match shape:
			"tri":
				s = 4.0 * absf(phase - 0.5) - 1.0
			_:
				s = sin(TAU * phase)
		var a := minf(k / attack_n, 1.0)
		var tail := minf((n - k) / (RATE * 0.004), 1.0)  # No click at the end.
		b[i] += s * amp * env * a * tail
		env *= env_decay


## White (or, with [param brown], deep brown) noise, low-passed at
## [param lowpass] Hz (0: none), decaying at [param decay] per second.
static func _noise(b: PackedFloat32Array, rng: RandomNumberGenerator, start: float, seconds: float, amp: float, decay: float, lowpass: float, attack := 0.0, brown := false) -> void:
	var r := _range(b, start, seconds)
	var n := maxi(r.y - r.x, 1)
	var a := 1.0 - exp(-TAU * lowpass / RATE) if lowpass > 0.0 else 1.0
	var y := 0.0
	var walk := 0.0
	var env := 1.0
	var env_decay := exp(-decay / RATE)
	var attack_n := maxf(attack * RATE, 1.0)
	for i: int in range(r.x, r.y):
		var k := i - r.x
		var x := rng.randf_range(-1.0, 1.0)
		if brown:
			walk = clampf(walk * 0.998 + x * 0.12, -1.0, 1.0)
			x = walk * 2.5
		y += a * (x - y)
		var tail := minf((n - k) / (RATE * 0.01), 1.0)
		b[i] += y * amp * env * minf(k / attack_n, 1.0) * tail
		env *= env_decay


## Band-passed noise between [param low] and [param high] Hz; with
## [param swell], rising and falling over its length instead of decaying.
static func _band(b: PackedFloat32Array, rng: RandomNumberGenerator, start: float, seconds: float, amp: float, decay: float, low: float, high: float, swell := false) -> void:
	var r := _range(b, start, seconds)
	var n := maxi(r.y - r.x, 1)
	var a_lo := 1.0 - exp(-TAU * low / RATE)
	var a_hi := 1.0 - exp(-TAU * high / RATE)
	var y_lo := 0.0
	var y_hi := 0.0
	var env := 1.0
	var env_decay := exp(-decay / RATE)
	for i: int in range(r.x, r.y):
		var k := i - r.x
		var x := rng.randf_range(-1.0, 1.0)
		y_lo += a_lo * (x - y_lo)
		y_hi += a_hi * (x - y_hi)
		var shape := sin(PI * k / n) if swell else env * minf((n - k) / (RATE * 0.01), 1.0)
		b[i] += (y_hi - y_lo) * amp * 1.6 * shape
		env *= env_decay


## A whoosh: noise whose filter sweeps from [param f0] to [param f1] Hz.
static func _sweep(b: PackedFloat32Array, rng: RandomNumberGenerator, start: float, seconds: float, f0: float, f1: float, amp: float) -> void:
	var r := _range(b, start, seconds)
	var n := maxi(r.y - r.x, 1)
	var y := 0.0
	for i: int in range(r.x, r.y):
		var t := float(i - r.x) / n
		var a := 1.0 - exp(-TAU * lerpf(f0, f1, t) / RATE)
		y += a * (rng.randf_range(-1.0, 1.0) - y)
		b[i] += y * amp * 1.5 * sin(PI * t)


## A short, sharp click (a crackle, a drip, a splinter).
static func _click(b: PackedFloat32Array, rng: RandomNumberGenerator, start: float, amp: float, lowpass: float) -> void:
	_noise(b, rng, start, 0.02, amp, 250.0, lowpass)


## A tine: the fundamental and an inharmonic overtone, quickly fading.
static func _kalimba(b: PackedFloat32Array, start: float, f: float, amp: float) -> void:
	_tone(b, start, 0.7, f, f, amp, 7.0, "sine", 0.003)
	_tone(b, start, 0.25, f * 2.76, f * 2.76, amp * 0.3, 18.0, "sine", 0.002)


static func _bell(b: PackedFloat32Array, start: float, f: float, amp: float) -> void:
	_tone(b, start, 1.2, f, f, amp, 4.0, "sine", 0.002)
	_tone(b, start, 0.8, f * 2.0, f * 2.0, amp * 0.3, 6.0, "sine", 0.002)
	_tone(b, start, 0.5, f * 3.01, f * 3.01, amp * 0.12, 9.0, "sine", 0.002)


## Thunder's roll: deep noise that swells, wobbles and dies away.
static func _rumble(b: PackedFloat32Array, rng: RandomNumberGenerator, start: float, seconds: float, amp: float) -> void:
	var r := _range(b, start, seconds)
	var n := maxi(r.y - r.x, 1)
	var a := 1.0 - exp(-TAU * 280.0 / RATE)
	var y := 0.0
	var walk := 0.0
	var wobble := rng.randf() * TAU
	for i: int in range(r.x, r.y):
		var t := float(i - r.x) / RATE
		walk = clampf(walk * 0.998 + rng.randf_range(-1.0, 1.0) * 0.12, -1.0, 1.0)
		y += a * (walk * 2.5 - y)
		var env := minf(t / 0.15, 1.0) * exp(-t * 1.5) * (1.0 + 0.5 * sin(TAU * 2.7 * t + wobble))
		b[i] += y * amp * env * minf(float(n - (i - r.x)) / (RATE * 0.05), 1.0)


## Friction: a quick, uneven run of clicks, louder in the middle.
## Vowel formants (Hz) for [method _voice].
const AH := Vector3(850.0, 1250.0, 2800.0)
const EH := Vector3(620.0, 1900.0, 2700.0)


## A voice: a buzzing glottal source following the pitch contour
## [param contour] (pairs of time fraction and Hz), shaped by three vowel
## [param formants] and roughened by [param rough] (0 to 1) as a scream
## breaks. Fades in quickly and out over the last fifth.
static func _voice(b: PackedFloat32Array, rng: RandomNumberGenerator, start: float, seconds: float, contour: Array, formants: Vector3, amp: float, rough: float) -> void:
	var r := _range(b, start, seconds)
	var n := maxi(r.y - r.x, 1)
	# Three resonators, one per formant.
	var b1 := PackedFloat32Array([0.0, 0.0, 0.0])
	var b2 := PackedFloat32Array([0.0, 0.0, 0.0])
	var gain := PackedFloat32Array([0.0, 0.0, 0.0])
	var y1 := PackedFloat32Array([0.0, 0.0, 0.0])
	var y2 := PackedFloat32Array([0.0, 0.0, 0.0])
	for j: int in 3:
		var f: float = formants[j]
		var rr := exp(-PI * (90.0 + f * 0.08) / RATE)
		b1[j] = 2.0 * rr * cos(TAU * f / RATE)
		b2[j] = -rr * rr
		gain[j] = (1.0 - rr) * [1.0, 0.7, 0.35][j]
	var phase := 0.0
	var jitter := 1.0
	var grit := 1.0
	for i: int in range(r.x, r.y):
		var k := i - r.x
		var t := float(k) / n
		var f0 := _contour(contour, t) * jitter * (1.0 + 0.03 * sin(TAU * 5.5 * k / RATE))
		var last := phase
		phase = fmod(phase + f0 / RATE, 1.0)
		if phase < last:  # A new glottal pulse: the voice wavers and rasps.
			jitter = 1.0 + rng.randf_range(-0.02, 0.02) * (1.0 + rough * 2.0)
			grit = 1.0 - rough * rng.randf() * 0.7
		var src := (1.0 - 2.0 * phase) * grit + rng.randf_range(-1.0, 1.0) * (0.15 + rough * 0.25)
		var out := 0.0
		for j: int in 3:
			var y := gain[j] * src + b1[j] * y1[j] + b2[j] * y2[j]
			y2[j] = y1[j]
			y1[j] = y
			out += y
		var env := minf(t / 0.03, 1.0) * minf((1.0 - t) / 0.2, 1.0)
		b[i] += out * amp * 6.0 * env


static func _contour(points: Array, t: float) -> float:
	var k := 0
	while k + 3 < points.size() and float(points[k + 2]) < t:
		k += 2
	if k + 3 >= points.size():
		return float(points[k + 1])
	var t0 := float(points[k])
	var t1 := float(points[k + 2])
	return lerpf(float(points[k + 1]), float(points[k + 3]), clampf((t - t0) / maxf(t1 - t0, 0.0001), 0.0, 1.0))


static func _creak(b: PackedFloat32Array, rng: RandomNumberGenerator, start: float, seconds: float, amp: float) -> void:
	var t := 0.0
	while t < seconds:
		var shape := sin(PI * t / seconds)
		_tone(b, start + t, 0.012, 700.0, 500.0, amp * shape, 200.0, "tri")
		t += rng.randf_range(0.006, 0.012) * (1.6 - shape)


## Slow swells, [param cycles] of them over the buffer, so a loop stays
## seamless: [param depth] 0 leaves it flat, 1 swells up from silence.
static func _modulate(b: PackedFloat32Array, cycles: float, depth: float) -> void:
	var n := b.size()
	for i: int in n:
		b[i] *= 1.0 - depth * 0.5 * (1.0 + cos(TAU * cycles * i / n))


## Fades the last [param seconds] into the start, then cuts them off, so
## the buffer loops without a seam.
static func _loopify(b: PackedFloat32Array, seconds: float) -> PackedFloat32Array:
	var m := int(seconds * RATE)
	var n := b.size() - m
	for k: int in m:
		var w := float(k) / m
		b[k] = b[k] * w + b[n + k] * (1.0 - w)
	b.resize(n)
	return b


static func _stream(b: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var peak := 0.0
	for v in b:
		peak = maxf(peak, absf(v))
	var gain := 0.9 / peak if peak > 0.9 else 1.0
	var data := PackedByteArray()
	data.resize(b.size() * 2)
	for i: int in b.size():
		data.encode_s16(i * 2, int(clampf(b[i] * gain, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = b.size()
	return stream
