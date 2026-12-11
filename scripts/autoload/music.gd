extends Node
## Music. The game asks for a mood (MusicDirector decides which: calm,
## night, rival, unease, plague, dread, war, or menu) or a sting (victory,
## defeat); each piece is the recording in its slot
## (assets/audio/music/<name>.ogg or .wav, see WI-27 in AGENTS.md) or,
## until one exists, a placeholder from MusicSynth. Moods crossfade on the
## Music bus. The quiet moods (calm, night, rival) are sparse: one phrase,
## then a long silence, then another. The rest loop for as long as they
## last.

const SLOT := "res://assets/audio/music/%s.%s"
## Which piece plays for each mood.
const MOODS := {
	&"calm": &"calm", &"night": &"night", &"rival": &"rival",
	&"unease": &"unease_loop", &"plague": &"plague_loop", &"dread": &"dread_loop", &"war": &"war_loop",
	&"menu": &"menu_loop",
}
## Moods played as a phrase now and then, with silence between.
const SPARSE: Array[StringName] = [&"calm", &"night", &"rival"]
## Per piece: volume (dB). The placeholders differ in loudness; so may the
## recordings.
const MIX := {
	&"calm": -4.0, &"night": -1.0, &"rival": -7.0, &"unease_loop": -9.0, &"plague_loop": -5.0,
	&"dread_loop": -6.0, &"war_loop": -9.0, &"menu_loop": -5.0, &"victory": -5.0, &"defeat": -6.0,
}
## Seconds a mood takes to fade in (war and dread arrive faster) and out.
const FADE_IN := 3.0
const FADE_IN_WAR := 1.2
const FADE_OUT := 3.5
## The silence between phrases of a sparse mood, in seconds.
const CALM_REST_MIN := 25.0
const CALM_REST_MAX := 55.0
## Silence before the first phrase of a sparse mood, and after a tenser
## mood gives way.
const CALM_FIRST_REST := 6.0

## The mood asked for (&"" for none).
var mood := &""
## Seconds until the next calm phrase.
var calm_wait := 0.0
var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _fades := {}  # player -> [from_db, to_db, seconds, elapsed, stop_at_end]
var _streams := {}
var _rng := RandomNumberGenerator.new()
var _make: Thread
var _make_mutex := Mutex.new()
var _made := {}
var _making := {}
var _maker_running := false
## A piece asked for before its placeholder was made: [piece, fade].
var _waiting := []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # The verdict and the menu keep their music.
	_rng.randomize()
	for k: int in 2:
		var p := AudioStreamPlayer.new()
		p.bus = &"Music"
		p.volume_db = -80.0
		add_child(p)
		_players.append(p)


func _exit_tree() -> void:
	if _make and _make.is_started():
		_make.wait_to_finish()


## Asks for [param new_mood] (one of MOODS; &"" for silence). The
## piece playing fades out and the new one fades in. Asking again for the
## same mood changes nothing.
func set_mood(new_mood: StringName) -> void:
	if new_mood == mood:
		return
	var was := mood
	mood = new_mood
	_fade_out_all()
	if new_mood in SPARSE:
		# A quiet mood comes in after a breath, not on top of the last one's tail.
		calm_wait = CALM_FIRST_REST if was == &"" else FADE_OUT + CALM_FIRST_REST
		_prepare(MOODS[new_mood])
	elif MOODS.has(new_mood):
		_start(MOODS[new_mood], FADE_IN_WAR if new_mood in [&"war", &"dread"] else FADE_IN)


## Plays [param piece] (victory or defeat) once, over silence. The mood is
## cleared; the director picks one again when it wants.
func sting(piece: StringName) -> void:
	mood = &""
	_fade_out_all(1.0)
	_start(piece, 0.05)


## The piece playing now (&"" for silence), for the tests.
func playing_piece() -> StringName:
	var p := _players[_active]
	if p.playing and not _fading_out(p):
		return p.get_meta(&"piece", &"")
	return &""


func _process(delta: float) -> void:
	if not _waiting.is_empty() and _ready_to_play(_waiting[0]):
		var w := _waiting
		_waiting = []
		_start(w[0], w[1])
	for p: AudioStreamPlayer in _fades.keys():
		var f: Array = _fades[p]
		f[3] += delta
		var t := clampf(f[3] / maxf(f[2], 0.01), 0.0, 1.0)
		p.volume_db = linear_to_db(lerpf(db_to_linear(f[0]), db_to_linear(f[1]), t))
		if t >= 1.0:
			_fades.erase(p)
			if f[4]:
				p.stop()
	if mood in SPARSE:
		var p := _players[_active]
		var piece: StringName = MOODS[mood]
		if not p.playing or _fading_out(p):
			calm_wait -= delta
			if calm_wait <= 0.0 and _ready_to_play(piece):
				_start(piece, 0.5)
				calm_wait = _rng.randf_range(CALM_REST_MIN, CALM_REST_MAX)


## The recording in [param piece]'s slot, or null.
func _recorded(piece: StringName) -> AudioStream:
	for ext: String in ["ogg", "wav"]:
		var path := SLOT % [piece, ext]
		if ResourceLoader.exists(path):
			var recording := load(path) as AudioStream
			if recording is AudioStreamOggVorbis:
				recording.loop = String(piece).ends_with("_loop")
			elif recording is AudioStreamWAV and String(piece).ends_with("_loop"):
				recording.loop_mode = AudioStreamWAV.LOOP_FORWARD
				recording.loop_end = int(recording.get_length() * recording.mix_rate)
			return recording
	return null


## The stream for [param piece] if it is ready: its recording, or a
## placeholder already made. Otherwise starts making the placeholder in the
## background and returns null.
func stream(piece: StringName) -> AudioStream:
	if _streams.has(piece):
		return _streams[piece]
	var s: AudioStream = _recorded(piece)
	if s == null:
		_make_mutex.lock()
		s = _made.get(piece)
		_make_mutex.unlock()
	if s != null:
		_streams[piece] = s
		return s
	_prepare(piece)
	return null


## Starts making [param piece]'s placeholder in the background, unless it
## has a recording or is already made or being made.
func _prepare(piece: StringName) -> void:
	if _streams.has(piece) or _making.has(piece) or _recorded(piece) != null:
		return
	_make_mutex.lock()
	_making[piece] = true
	var running := _maker_running
	_maker_running = true
	_make_mutex.unlock()
	if running:
		return  # The running thread picks it up from _making.
	if _make and _make.is_started():
		_make.wait_to_finish()
	_make = Thread.new()
	_make.start(_make_all)


func _make_all() -> void:
	while true:
		var next := &""
		_make_mutex.lock()
		for piece: StringName in _making.keys():
			if not _made.has(piece):
				next = piece
				break
		_make_mutex.unlock()
		if next == &"":
			_make_mutex.lock()
			var more := _making.keys().any(func(piece: StringName) -> bool: return not _made.has(piece))
			if not more:
				_maker_running = false
			_make_mutex.unlock()
			if not more:
				return
			continue
		var made := MusicSynth.make(next)
		_make_mutex.lock()
		_made[next] = made
		_make_mutex.unlock()


func _ready_to_play(piece: StringName) -> bool:
	return stream(piece) != null


## Fades [param piece] in on the quiet player over [param fade] seconds. A
## piece whose placeholder isn't ready yet starts as soon as it is.
func _start(piece: StringName, fade: float) -> void:
	var s := stream(piece)
	if s == null:
		_waiting = [piece, fade]
		return
	_waiting = []
	_active = 1 - _active
	var p := _players[_active]
	p.stream = s
	p.set_meta(&"piece", piece)
	p.volume_db = -60.0
	p.play()
	_fades[p] = [-60.0, MIX.get(piece, -6.0), fade, 0.0, false]



func _fade_out_all(seconds := FADE_OUT) -> void:
	_waiting = []
	for p in _players:
		if p.playing:
			_fades[p] = [p.volume_db, -60.0, seconds, 0.0, true]


func _fading_out(p: AudioStreamPlayer) -> bool:
	return _fades.has(p) and _fades[p][4]
