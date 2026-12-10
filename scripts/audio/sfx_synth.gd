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
	&"chop", &"quarry", &"dig", &"hammer", &"beat", &"deliver",
	&"place", &"built", &"collapse", &"birth",
	&"fireball", &"explosion", &"thunder", &"cast", &"no_belief",
	&"sacrifice", &"raise", &"blessing", &"miasma",
	&"strike", &"good_horn", &"war_drum",
	&"click", &"message",
	&"fire_loop", &"rain_loop", &"wind_loop", &"sea_loop", &"creak_loop",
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
		&"creak_loop":
			# A house rocking on its posts: a creak, a pause, a creak.
			b = _buf(1.48)
			_creak(b, rng, 0.02, 0.4, 0.45)
			_creak(b, rng, 0.76, 0.4, 0.4)
			return _stream(b, true)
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
