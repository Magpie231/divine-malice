class_name MusicSynth
## Placeholder music, synthesised from the island's own invented
## instruments (tines, tuned wood, a log drum, a low drum and a rattle) so
## the game has a score before any recorded music exists. Each piece is
## built once as a mono 16-bit AudioStreamWAV. The direction is in the
## bible's "Sound" section: sparse, percussive, never borrowed from a real
## tradition's songs. Recordings replace these through the slots in
## AGENTS.md (WI-27) without code changes.

const RATE := SfxSynth.RATE
## Every piece the game asks for. Names ending in _loop loop seamlessly;
## the others play once.
const NAMES: Array[StringName] = [&"calm", &"unease_loop", &"war_loop", &"victory", &"defeat"]

## The island's scale: five steps, a little wide of anything familiar.
const SCALE: Array[float] = [1.0, 1.13, 1.27, 1.5, 1.69]
## Unease bends it: a narrow second and a tritone.
const SCALE_UNEASE: Array[float] = [1.0, 1.06, 1.27, 1.41, 1.5]
const ROOT := 196.0


## A new stream for [param piece], or null if there is no such piece.
static func make(piece: StringName) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(piece)
	match piece:
		&"calm":
			return SfxSynth._stream(_calm(rng), false)
		&"unease_loop":
			return SfxSynth._stream(_unease(rng), true)
		&"war_loop":
			return SfxSynth._stream(_war(rng), true)
		&"victory":
			return SfxSynth._stream(_victory(rng), false)
		&"defeat":
			return SfxSynth._stream(_defeat(rng), false)
	return null


## One unhurried phrase, about half a minute: tines picking out a few notes
## at a time over tuned wood, a soft log drum now and then, and space.
static func _calm(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var beat := 60.0 / 66.0
	var bars := 8
	var b := SfxSynth._buf(bars * 4 * beat + 3.0)
	for bar: int in bars:
		var t0 := bar * 4 * beat
		if bar % 2 == 0:
			_log_drum(b, rng, t0, 0.35)
		_wood(b, rng, t0 + 2.0 * beat, _note(SCALE, rng.randi_range(0, 2), -1), 0.22)
		if bar % 4 == 3:
			continue  # A bar of rest every four.
		var start := rng.randi_range(0, 4)
		var steps := rng.randi_range(2, 4)
		var at := t0 + beat * (0.5 if rng.randf() < 0.5 else 1.0)
		for k: int in steps:
			start = clampi(start + rng.randi_range(-2, 2), 0, 6)
			_tine(b, at, _note(SCALE, start % 5, start / 5), 0.32)
			at += beat * (0.5 if rng.randf() < 0.6 else 1.0)
	# The last note rings on.
	_tine(b, bars * 4 * beat, _note(SCALE, 0, 0), 0.3)
	return b


## Something is wrong: a slow heartbeat on the low drum, a rattle that
## shivers, and tines that rub against each other. 24 s, looping.
static func _unease(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var beat := 60.0 / 80.0
	var bars := 8
	var length := bars * 4 * beat
	var b := SfxSynth._buf(length + 2.5)
	for bar: int in bars:
		var t0 := bar * 4 * beat
		_low_drum(b, rng, t0, 0.55)
		_low_drum(b, rng, t0 + 0.4 * beat, 0.35)
		_low_drum(b, rng, t0 + 2.0 * beat, 0.45)
		_low_drum(b, rng, t0 + 2.4 * beat, 0.3)
		_wood(b, rng, t0 + 3.0 * beat, _note(SCALE_UNEASE, bar % 2, -1), 0.18)
		if bar % 2 == 1:
			_rattle(b, rng, t0 + 1.0 * beat, 1.2, 0.18)
		if bar % 2 == 0:
			var n := rng.randi_range(0, 3)
			var at := t0 + beat * (1.0 + rng.randi_range(0, 2) * 0.5)
			_tine(b, at, _note(SCALE_UNEASE, n, 0), 0.22)
			_tine(b, at + 0.04, _note(SCALE_UNEASE, n + 1, 0), 0.18)
	return _wrap(b, length)


## Fighting: driving drums, a four-note riff on the wood and a rattle on
## every half beat. 12 s, looping.
static func _war(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var beat := 60.0 / 120.0
	var bars := 6
	var length := bars * 4 * beat
	var b := SfxSynth._buf(length + 2.0)
	var riff: Array[int] = [0, 0, 3, 1]
	for bar: int in bars:
		var t0 := bar * 4 * beat
		for hit: float in [0.0, 1.5, 2.0, 3.0]:
			_low_drum(b, rng, t0 + hit * beat, 0.65 if hit == 0.0 else 0.45)
		for hit: float in [0.75, 2.5, 3.5]:
			_log_drum(b, rng, t0 + hit * beat, 0.35)
		for k: int in 8:
			_rattle(b, rng, t0 + k * 0.5 * beat, 0.12, 0.12 if k % 2 == 0 else 0.07)
		var shift := 1 if bar % 3 == 2 else 0
		for k: int in 4:
			_wood(b, rng, t0 + k * beat + 0.25 * beat, _note(SCALE, riff[k] + shift, -1), 0.28)
		if bar % 2 == 1:
			_tine(b, t0 + 3.0 * beat, _note(SCALE, 3 + rng.randi_range(0, 1), 0), 0.22)
	return _wrap(b, length)


## The island is yours: a climbing run on the tines and one fat drum. It
## should sound pleased with itself, not noble.
static func _victory(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := SfxSynth._buf(5.0)
	var at := 0.0
	for k: int in 7:
		_tine(b, at, _note(SCALE, k % 5, k / 5), 0.34)
		_wood(b, rng, at, _note(SCALE, k % 5, k / 5 - 1), 0.16)
		at += 0.16
	_low_drum(b, rng, at + 0.1, 0.8)
	_log_drum(b, rng, at + 0.1, 0.4)
	_tine(b, at + 0.1, _note(SCALE, 0, 1), 0.36)
	_tine(b, at + 0.1, _note(SCALE, 3, 0), 0.26)
	return b


## Nobody left: the wood stumbles down the scale and a slack drum ends it.
static func _defeat(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := SfxSynth._buf(5.0)
	var at := 0.0
	for k: int in 5:
		_wood(b, rng, at, _note(SCALE_UNEASE, 4 - k, -1), 0.3)
		at += 0.32 + k * 0.08
	SfxSynth._tone(b, at, 2.0, 70.0, 38.0, 0.6, 2.5)
	_tine(b, at + 0.4, _note(SCALE_UNEASE, 1, -1), 0.18)
	return b


# --- The instruments ----------------------------------------------------

static func _note(scale: Array[float], step: int, octave: int) -> float:
	var o := octave + floori(step / 5.0)
	return ROOT * scale[posmod(step, 5)] * pow(2.0, o)


static func _tine(b: PackedFloat32Array, start: float, f: float, amp: float) -> void:
	SfxSynth._kalimba(b, start, f, amp)


## Tuned wood, like a struck bar over a gourd: a short, hollow note.
static func _wood(b: PackedFloat32Array, rng: RandomNumberGenerator, start: float, f: float, amp: float) -> void:
	SfxSynth._tone(b, start, 0.35, f, f, amp, 13.0, "tri", 0.002)
	SfxSynth._tone(b, start, 0.12, f * 3.9, f * 3.9, amp * 0.25, 40.0, "sine", 0.001)
	SfxSynth._click(b, rng, start, amp * 0.25, 2500.0)


## A slit log: a knock with a falling pitch.
static func _log_drum(b: PackedFloat32Array, rng: RandomNumberGenerator, start: float, amp: float) -> void:
	SfxSynth._tone(b, start, 0.3, 230.0, 160.0, amp, 14.0, "sine", 0.001)
	SfxSynth._click(b, rng, start, amp * 0.3, 1800.0)


## A big skin drum, felt more than heard.
static func _low_drum(b: PackedFloat32Array, rng: RandomNumberGenerator, start: float, amp: float) -> void:
	SfxSynth._tone(b, start, 0.6, 95.0, 52.0, amp, 6.5, "sine", 0.002)
	SfxSynth._noise(b, rng, start, 0.08, amp * 0.35, 45.0, 600.0, 0.0, true)


## Seeds in a gourd: a dry hiss, shaken.
static func _rattle(b: PackedFloat32Array, rng: RandomNumberGenerator, start: float, seconds: float, amp: float) -> void:
	SfxSynth._band(b, rng, start, seconds, amp, 3.0 / maxf(seconds, 0.05), 3000.0, 7000.0, seconds > 0.5)


## Folds what rings past [param length] back onto the start, so the piece
## loops without a seam and notes still ring over the loop point.
static func _wrap(b: PackedFloat32Array, length: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	for k: int in range(n, b.size()):
		b[k - n] += b[k]
	b.resize(n)
	return b
