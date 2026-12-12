extends Node
## Sound effects. Game code asks for a sound by name (see SfxSynth.NAMES and
## AGENTS.md); if a recording exists at the name's slot
## (assets/audio/sfx/<name>.ogg or .wav) it is used, otherwise a
## synthesised placeholder. One-shots come from a small pool of players,
## positioned in the world or not; loops are attached to whatever is making
## the noise (a fire, a rain cloud, a rocking house); the sea and the wind
## are ambient beds. M mutes everything.

const SLOT := "res://assets/audio/sfx/%s.%s"
## How world sounds fade with distance from the camera: full volume within
## UNIT_SIZE metres, silent past MAX_DISTANCE. The god listens from high up.
const UNIT_SIZE := 35.0
const MAX_DISTANCE := 320.0
const POOL_3D := 28
const POOL_2D := 8

## Per sound: volume (dB), the shortest gap between two starts (s), and how
## many may play at once. Busy villages make a lot of the same noise.
## Trims (dB) for recordings that came in louder or quieter than the
## placeholders the mix was set for: each brings the recording's loudness
## (RMS over the clip) to its placeholder's, held within -12 to +6 dB so the
## quiet loops aren't pushed into clipping. Used only when the recording plays.
## Measured 2026-12-11; a new recording in a slot needs its line rechecked.
const RECORDED_TRIM := {
	&"fire_loop": 6.0, &"sea_loop": 6.0, &"wind_loop": 6.0, &"wail": 5.0, &"thunder": 4.0, &"dig": 3.0,
	&"sky_loop": 3.0, &"fireball": -4.0, &"crumble": -4.0, &"shriek": -4.0, &"hammer": -5.0, &"place": -6.0,
	&"night_loop": -6.0, &"sacrifice": -6.0, &"drop": -6.0, &"miasma": -6.0, &"no_belief": -7.0, &"freeze": -7.0,
	&"beat": -7.0, &"blessing": -7.0, &"built": -8.0, &"birth": -8.0, &"death": -10.0, &"raise": -10.0,
	&"yelp": -10.0, &"cast": -11.0, &"cough": -12.0, &"click": -12.0, &"message": -12.0, &"good_horn": -12.0,
}

const MIX := {
	&"grab": [-4.0, 0.05, 2], &"throw": [-6.0, 0.05, 2], &"drop": [-8.0, 0.05, 2],
	&"thud": [-4.0, 0.04, 4], &"splat": [-2.0, 0.04, 4], &"yelp": [-8.0, 0.08, 3],
	&"cough": [-12.0, 0.4, 2], &"death": [-8.0, 0.1, 3],
	&"chop": [-14.0, 0.08, 3], &"quarry": [-16.0, 0.08, 3], &"dig": [-14.0, 0.1, 2],
	&"hammer": [-14.0, 0.08, 3], &"beat": [-12.0, 0.08, 3], &"deliver": [-16.0, 0.15, 2],
	&"place": [-6.0, 0.05, 2], &"built": [-6.0, 0.3, 1], &"collapse": [-3.0, 0.2, 2],
	&"crumble": [-4.0, 0.1, 3], &"splash": [-10.0, 0.08, 3],
	&"birth": [-10.0, 0.3, 1], &"fireball": [-4.0, 0.1, 2], &"explosion": [0.0, 0.05, 4],
	&"thunder": [0.0, 0.2, 2], &"cast": [-4.0, 0.1, 2], &"no_belief": [-6.0, 0.3, 1],
	&"sacrifice": [-2.0, 0.1, 3], &"raise": [-4.0, 0.08, 3], &"blessing": [-8.0, 0.15, 2], &"soul": [-12.0, 0.12, 3], &"summon": [-2.0, 0.5, 1], &"banish": [-8.0, 0.15, 3], &"quake": [0.0, 1.5, 2], &"fissure": [-2.0, 0.5, 2], &"eruption": [0.0, 2.0, 1], &"bomb": [-8.0, 0.12, 4], &"steam": [-6.0, 0.6, 2], &"ritual_flare": [-2.0, 0.5, 2], &"blood_moon": [-2.0, 2.0, 1], &"hope_breaks": [-4.0, 1.0, 1], &"curse_barren": [-4.0, 0.5, 2], &"curse_ill_luck": [-4.0, 0.5, 2], &"curse_madness": [-4.0, 0.5, 2], &"anoint": [-3.0, 1.0, 1], &"avatar_rise": [0.0, 1.5, 1], &"avatar_stomp": [-1.0, 0.3, 3], &"avatar_roar": [0.0, 1.0, 1], &"avatar_dissolve": [-2.0, 1.5, 1], &"island_rise": [0.0, 2.0, 1], &"island_sink": [0.0, 2.0, 1],
	&"bleat": [-10.0, 0.4, 3], &"stampede": [-4.0, 1.5, 2], &"stitch": [-12.0, 0.2, 3], &"abomination_roar": [-2.0, 0.8, 2], &"gibbet_creak": [-6.0, 1.0, 2], &"bear_roar": [-3.0, 0.8, 2], &"whale_blow": [-10.0, 1.0, 2], &"wings": [-8.0, 1.0, 2], &"laugh": [-10.0, 3.0, 2], &"arena_cheer": [-6.0, 1.2, 2], &"prison_gate": [-6.0, 1.0, 2], &"ossuary": [-8.0, 1.0, 1], &"smack": [-4.0, 0.2, 2], &"flick": [-6.0, 0.15, 2], &"point": [-6.0, 0.8, 1], &"monument_stage": [-2.0, 2.0, 1], &"immure": [-6.0, 1.0, 2], &"spy_caught": [-4.0, 1.0, 2], &"poison": [-8.0, 0.6, 2], &"season_turn": [-10.0, 0.0, 1], &"scroll": [-10.0, 0.0, 1], &"title": [-6.0, 0.0, 1], &"wolf_howl": [-6.0, 4.0, 1], &"wolf_snarl": [-6.0, 0.6, 2], &"fox_bark": [-10.0, 0.8, 2], &"seal_bark": [-10.0, 1.0, 2], &"rabbit_squeal": [-12.0, 0.3, 2], &"crab_scuttle": [-16.0, 0.6, 2], &"net_cast": [-8.0, 0.6, 2], &"capsize": [-4.0, 1.5, 1], &"launch": [-4.0, 1.5, 1], &"spear_throw": [-8.0, 0.3, 3], &"call_home": [-8.0, 1.0, 2], &"tidal_wave": [0.0, 2.0, 1], &"night_terror": [-3.0, 1.0, 1], &"god_howl": [0.0, 2.0, 1], &"locusts_loop": [-8.0, 0.0, 2], &"rats_loop": [-10.0, 0.0, 2],
	&"scream": [-5.0, 0.12, 4], &"fall_scream": [-5.0, 0.05, 3], &"shriek": [-8.0, 0.25, 2],
	&"crowd_scream": [-4.0, 2.0, 1], &"wail": [-10.0, 1.0, 2],
	&"miasma": [-6.0, 0.3, 2], &"freeze": [-4.0, 0.5, 1], &"strike": [-10.0, 0.06, 3], &"good_horn": [-6.0, 1.0, 1],
	&"war_drum": [-4.0, 1.0, 1], &"slap": [-2.0, 0.3, 2], &"bow": [-12.0, 0.05, 4], &"click": [-14.0, 0.03, 2], &"message": [-20.0, 0.5, 1],
	&"fire_loop": [-8.0, 0.0, 10], &"rain_loop": [-6.0, 0.0, 6], &"creak_loop": [-10.0, 0.0, 4], &"paddle_loop": [-14.0, 0.0, 3], &"chant_loop": [-10.0, 0.0, 3], &"drum_loop": [-6.0, 0.0, 2], &"sermon_loop": [-8.0, 0.0, 3], &"homily_loop": [-10.0, 0.0, 3], &"hand_drum_loop": [-10.0, 0.0, 3], &"story_loop": [-12.0, 0.0, 3], &"children_loop": [-14.0, 0.0, 4],
	&"wind_loop": [-14.0, 0.0, 1], &"sea_loop": [-16.0, 0.0, 1],
	&"night_loop": [-16.0, 0.0, 1], &"sky_loop": [-6.0, 0.0, 1],
}

var muted := false
var _streams := {}
## Names whose stream is a recording from its slot, not a placeholder.
var _from_slot := {}
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _pool_2d: Array[AudioStreamPlayer] = []
var _last_start := {}
var _plays := 0
var _hushed_until := 0
var _loops := {}  # name -> Array of the loop players attached in the world
var _ambient := {}  # name -> AudioStreamPlayer
var _warm: Thread
var _warm_mutex := Mutex.new()
var _warmed := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # The menu still clicks while paused.
	Settings.load_and_apply()
	muted = bool(Settings.get_value("muted"))
	for k: int in POOL_3D:
		var p := AudioStreamPlayer3D.new()
		p.bus = &"SFX"
		p.unit_size = UNIT_SIZE
		p.max_distance = MAX_DISTANCE
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(p)
		_pool_3d.append(p)
	for k: int in POOL_2D:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_pool_2d.append(p)
	Events.message.connect(func(_text: String) -> void: play(&"message"))
	# Synthesise the placeholders in the background so the first explosion
	# doesn't stutter.
	_warm = Thread.new()
	_warm.start(_warm_up)


func _exit_tree() -> void:
	if _warm and _warm.is_started():
		_warm.wait_to_finish()


func _warm_up() -> void:
	for sound in SfxSynth.NAMES:
		if _recorded(sound) != null:
			continue
		var stream := SfxSynth.make(sound)
		_warm_mutex.lock()
		_warmed[sound] = stream
		_warm_mutex.unlock()


func _recorded(sound: StringName) -> AudioStream:
	for ext: String in ["ogg", "wav"]:
		var path := SLOT % [sound, ext]
		if ResourceLoader.exists(path):
			var recording := load(path) as AudioStream
			if recording is AudioStreamOggVorbis:
				recording.loop = String(sound).ends_with("_loop")
			return recording
	return null


## The stream for [param sound]: the recording in its slot, or the
## placeholder. Null for an unknown name.
func stream(sound: StringName) -> AudioStream:
	if _streams.has(sound):
		return _streams[sound]
	var s: AudioStream = _recorded(sound)
	if s != null:
		_from_slot[sound] = true
	if s == null:
		_warm_mutex.lock()
		s = _warmed.get(sound)
		_warm_mutex.unlock()
	if s == null:
		s = SfxSynth.make(sound)
	_streams[sound] = s
	return s


func _mix(sound: StringName) -> Array:
	var mix: Array = MIX.get(sound, [-6.0, 0.05, 3])
	if RECORDED_TRIM.has(sound) and stream(sound) != null and _from_slot.has(sound):
		mix = mix.duplicate()
		mix[0] = float(mix[0]) + float(RECORDED_TRIM[sound])
	return mix


## Plays [param sound] once, at [param at] in the world (or, by default, as
## part of the interface), at [param pitch] times its own pitch (a woman's
## or a child's voice) give or take [param pitch_jitter]. Returns false if
## it was skipped: too soon after the last, too many already playing, or no
## sound by that name.
func play(sound: StringName, at := Vector3.INF, volume_db := 0.0, pitch_jitter := 0.08, pitch := 1.0) -> bool:
	return not start(sound, at, volume_db, pitch_jitter, pitch).is_empty()


## As [method play], but returns a handle for [method stop] (empty if the
## sound was skipped): a scream can be cut short when the screamer lands.
func start(sound: StringName, at := Vector3.INF, volume_db := 0.0, pitch_jitter := 0.08, pitch := 1.0) -> Array:
	if Time.get_ticks_msec() < _hushed_until:
		return []
	var mix := _mix(sound)
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last_start.get(sound, -INF)) < float(mix[1]):
		return []
	var s := stream(sound)
	if s == null:
		return []
	var voices := 0
	var free: Node = null
	var pool: Array = _pool_2d if at == Vector3.INF else _pool_3d
	for p in pool:
		if p.playing:
			if p.get_meta(&"sound", &"") == sound:
				voices += 1
		elif free == null:
			free = p
	if voices >= int(mix[2]) or free == null:
		return []
	_last_start[sound] = now
	_plays += 1
	free.set_meta(&"sound", sound)
	free.set_meta(&"play", _plays)
	free.stream = s
	free.volume_db = float(mix[0]) + volume_db
	free.pitch_scale = pitch * (1.0 + randf_range(-pitch_jitter, pitch_jitter))
	if free is AudioStreamPlayer3D:
		(free as AudioStreamPlayer3D).global_position = at
	free.play()
	return [free, _plays]


## Plays no one-shots for [param seconds] (real time): a loaded game
## doesn't scream about fires that were already burning.
func hush(seconds: float) -> void:
	_hushed_until = Time.get_ticks_msec() + int(seconds * 1000.0)


## Cuts short a sound [method start] began, if it is still the one playing.
func stop(handle: Array) -> void:
	if handle.size() != 2 or not is_instance_valid(handle[0]):
		return
	var p: Node = handle[0]
	if p.get_meta(&"play", -1) == handle[1] and p.playing:
		p.stop()


## Starts the loop [param sound] on [param owner], following it about and
## stopping when it goes. Returns the player (free it to stop the sound),
## or null if enough of that sound is already looping.
func attach_loop(owner: Node3D, sound: StringName, volume_db := 0.0) -> AudioStreamPlayer3D:
	var mix := _mix(sound)
	var live: Array = _loops.get(sound, [])
	live = live.filter(func(p: Variant) -> bool: return is_instance_valid(p) and not (p as Node).is_queued_for_deletion())
	_loops[sound] = live
	if live.size() >= int(mix[2]) or owner == null or not owner.is_inside_tree():
		return null
	var s := stream(sound)
	if s == null:
		return null
	var p := AudioStreamPlayer3D.new()
	p.bus = &"SFX"
	p.stream = s
	p.unit_size = UNIT_SIZE
	p.max_distance = MAX_DISTANCE
	p.volume_db = float(mix[0]) + volume_db
	p.pitch_scale = 1.0 + randf_range(-0.05, 0.05)
	p.autoplay = true
	owner.add_child(p)
	live.append(p)
	return p


## Sets an ambient bed (the sea, the wind) to [param level] (0 silent, 1 full).
func set_ambient(sound: StringName, level: float) -> void:
	var p: AudioStreamPlayer = _ambient.get(sound)
	if p == null:
		var s := stream(sound)
		if s == null:
			return
		p = AudioStreamPlayer.new()
		p.bus = &"SFX"
		p.stream = s
		add_child(p)
		_ambient[sound] = p
	level = clampf(level, 0.0, 1.0)
	p.volume_db = float(_mix(sound)[0]) + linear_to_db(maxf(level, 0.001))
	if level <= 0.001:
		p.stop()
	elif not p.playing:
		p.play()


func set_muted(on: bool) -> void:
	muted = on
	Settings.set_value("muted", on)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mute_sound"):
		set_muted(not muted)
		Events.say("Sound off. They carry on regardless." if muted else "Sound on.")
		get_viewport().set_input_as_handled()
