class_name MiracleIcons
## The miracle bar's icons: the art (WI-44, assets/ui/miracles/<name>.png),
## or a glyph drawn here in the miracle's colour with a dark outline, crude
## and hand-scratched like the curse marks, so each reads at a glance.

const SIZE := 96
const DIR := "res://assets/ui/miracles/"

static var _icons := {}


## The file name of [param kind]'s icon: its name in snake case.
static func file_name(kind: MiracleDefs.Kind) -> String:
	return MiracleDefs.display_name(kind).to_snake_case().replace(" ", "_") + ".png"


## The animated version of [param kind]'s icon (WI-70): a 4 × 4 flipbook
## sheet at <name>_anim.png, or null.
static func sheet(kind: MiracleDefs.Kind) -> Texture2D:
	var id := "sheet/%d" % kind
	if not _icons.has(id):
		var path := DIR + file_name(kind).get_basename() + "_anim.png"
		_icons[id] = load(path) if ResourceLoader.exists(path) else null
	return _icons[id]


static func icon(kind: MiracleDefs.Kind) -> Texture2D:
	if _icons.has(kind):
		return _icons[kind]
	var path := DIR + file_name(kind)
	var painted: Texture2D = load(path) if ResourceLoader.exists(path) else null
	var texture := painted if painted else _draw(kind)
	_icons[kind] = texture
	return texture


static func _draw(kind: MiracleDefs.Kind) -> Texture2D:
	var strokes: Array = []  # [point, radius]
	var pen := func(p: Vector2, r: float) -> void:
		strokes.append([p, r])
	var line := func(a: Vector2, b: Vector2, r: float, r_end := -1.0) -> void:
		var steps := maxi(int(a.distance_to(b) / 1.5), 1)
		for s: int in steps + 1:
			var t := float(s) / steps
			pen.call(a.lerp(b, t), lerpf(r, r if r_end < 0.0 else r_end, t))
	var poly := func(points: Array, r: float) -> void:
		for k: int in points.size() - 1:
			line.call(points[k], points[k + 1], r)
	var wave := func(y: float, x0: float, x1: float, amp: float, r: float) -> void:
		var pts: Array = []
		for k: int in 25:
			var x := lerpf(x0, x1, k / 24.0)
			pts.append(Vector2(x, y + sin(k / 24.0 * TAU * 1.5) * amp))
		poly.call(pts, r)
	var cloud := func(dy: float) -> void:
		pen.call(Vector2(34, 36 + dy), 13.0)
		pen.call(Vector2(52, 30 + dy), 16.0)
		pen.call(Vector2(67, 38 + dy), 11.0)
		line.call(Vector2(26, 44 + dy), Vector2(72, 44 + dy), 8.0)
	match kind:
		MiracleDefs.Kind.FIREBALL:
			pen.call(Vector2(48, 58), 19.0)
			line.call(Vector2(34, 50), Vector2(28, 20), 7.0, 2.0)
			line.call(Vector2(48, 44), Vector2(50, 8), 8.0, 2.0)
			line.call(Vector2(62, 50), Vector2(70, 22), 7.0, 2.0)
		MiracleDefs.Kind.LIGHTNING:
			poly.call([Vector2(60, 8), Vector2(36, 46), Vector2(56, 46), Vector2(32, 88)], 5.5)
		MiracleDefs.Kind.RAIN:
			cloud.call(0.0)
			for x: float in [32.0, 50.0, 68.0]:
				line.call(Vector2(x, 60), Vector2(x - 5.0, 80), 4.0, 2.5)
		MiracleDefs.Kind.STORM:
			cloud.call(0.0)
			poly.call([Vector2(54, 50), Vector2(40, 68), Vector2(56, 68), Vector2(42, 90)], 4.5)
		MiracleDefs.Kind.WIND:
			wave.call(30.0, 12.0, 70.0, 4.0, 4.0)
			wave.call(50.0, 22.0, 84.0, 4.0, 4.0)
			wave.call(70.0, 12.0, 64.0, 4.0, 4.0)
		MiracleDefs.Kind.HEATWAVE:
			pen.call(Vector2(48, 48), 15.0)
			for k: int in 8:
				var a := TAU * k / 8.0
				var dir := Vector2(cos(a), sin(a))
				var side := Vector2(-dir.y, dir.x)
				poly.call([Vector2(48, 48) + dir * 24.0, Vector2(48, 48) + dir * 31.0 + side * 3.0, Vector2(48, 48) + dir * 40.0 - side * 2.0], 3.2)
		MiracleDefs.Kind.PESTILENCE:
			for spot: Vector3 in [Vector3(40, 42, 10), Vector3(60, 36, 8), Vector3(54, 58, 11), Vector3(32, 62, 7), Vector3(70, 60, 6), Vector3(46, 78, 5), Vector3(24, 44, 4)]:
				pen.call(Vector2(spot.x, spot.y), spot.z)
		MiracleDefs.Kind.RAISE_DEAD:
			line.call(Vector2(12, 78), Vector2(84, 78), 4.0)
			line.call(Vector2(48, 78), Vector2(48, 48), 7.0, 6.0)
			for tip: Vector2 in [Vector2(34, 24), Vector2(43, 18), Vector2(53, 18), Vector2(62, 26)]:
				line.call(Vector2(48, 46), tip, 4.0, 2.5)
			line.call(Vector2(44, 56), Vector2(30, 46), 3.5, 2.5)
		MiracleDefs.Kind.HELLFIRE:
			for ball: Vector3 in [Vector3(28, 34, 8), Vector3(58, 46, 10), Vector3(38, 74, 8)]:
				line.call(Vector2(ball.x, ball.y), Vector2(ball.x + 16.0, ball.y - 22.0), 5.0, 1.5)
				pen.call(Vector2(ball.x, ball.y), ball.z)
		MiracleDefs.Kind.OPEN_GRAVES:
			var mound: Array = []
			for k: int in 21:
				var a := PI + PI * k / 20.0
				mound.append(Vector2(48, 82) + Vector2(cos(a) * 34.0, sin(a) * 22.0))
			poly.call(mound, 4.5)
			poly.call([Vector2(50, 60), Vector2(44, 68), Vector2(52, 74), Vector2(46, 82)], 3.5)
			line.call(Vector2(68, 64), Vector2(74, 24), 3.5)
		MiracleDefs.Kind.BLOODLUST:
			line.call(Vector2(18, 84), Vector2(74, 22), 3.5)
			poly.call([Vector2(62, 26), Vector2(80, 14), Vector2(72, 34)], 4.0)
			pen.call(Vector2(34, 46), 8.0)
			line.call(Vector2(34, 46), Vector2(34, 28), 5.0, 1.5)
		MiracleDefs.Kind.FOG:
			wave.call(30.0, 16.0, 80.0, 3.0, 5.0)
			wave.call(46.0, 8.0, 70.0, 3.0, 5.0)
			wave.call(62.0, 22.0, 88.0, 3.0, 5.0)
			wave.call(78.0, 12.0, 74.0, 3.0, 5.0)
		MiracleDefs.Kind.COLD_SNAP:
			for k: int in 6:
				var a := TAU * k / 6.0 + PI / 6.0
				var dir := Vector2(cos(a), sin(a))
				line.call(Vector2(48, 48), Vector2(48, 48) + dir * 38.0, 4.0, 3.0)
				var at := Vector2(48, 48) + dir * 24.0
				line.call(at, at + dir.rotated(0.8) * 11.0, 3.0)
				line.call(at, at + dir.rotated(-0.8) * 11.0, 3.0)
		MiracleDefs.Kind.SOUL_HOST:
			for x: float in [26.0, 48.0, 70.0]:
				var top := 30.0 if x == 48.0 else 40.0
				pen.call(Vector2(x, top), 9.0)
				line.call(Vector2(x, top), Vector2(x, top + 34.0), 9.0, 6.0)
				pen.call(Vector2(x - 6.0, top + 40.0), 3.5)
				pen.call(Vector2(x + 5.0, top + 42.0), 3.0)
		MiracleDefs.Kind.EARTHQUAKE:
			poly.call([Vector2(8, 52), Vector2(28, 46), Vector2(38, 60), Vector2(52, 38), Vector2(62, 56), Vector2(88, 46)], 5.0)
			pen.call(Vector2(26, 72), 5.0)
			pen.call(Vector2(66, 74), 4.0)
			pen.call(Vector2(46, 80), 3.0)
		MiracleDefs.Kind.VOLCANO:
			poly.call([Vector2(12, 84), Vector2(38, 44), Vector2(58, 44), Vector2(84, 84), Vector2(12, 84)], 4.5)
			pen.call(Vector2(46, 30), 8.0)
			pen.call(Vector2(56, 18), 10.0)
			pen.call(Vector2(40, 12), 6.0)
		MiracleDefs.Kind.AVATAR:
			pen.call(Vector2(48, 16), 7.0)
			line.call(Vector2(48, 24), Vector2(48, 56), 7.0, 6.0)
			line.call(Vector2(48, 56), Vector2(36, 88), 5.0, 4.0)
			line.call(Vector2(48, 56), Vector2(60, 88), 5.0, 4.0)
			line.call(Vector2(48, 30), Vector2(22, 70), 4.0, 3.0)
			line.call(Vector2(48, 30), Vector2(74, 70), 4.0, 3.0)
			for side: float in [-1.0, 1.0]:
				var hand := Vector2(48 + side * 26.0, 70)
				for k: int in 3:
					line.call(hand, hand + Vector2(side * (k - 1) * 4.0, 9.0), 2.0, 1.0)
		MiracleDefs.Kind.RAISE_ISLAND:
			# A black cone coming up out of the waves, steam over it.
			poly.call([Vector2(18, 70), Vector2(40, 38), Vector2(56, 38), Vector2(78, 70)], 5.0)
			for k: int in 3:
				var y := 70.0 + k * 9.0
				poly.call([Vector2(8, y), Vector2(22, y - 5), Vector2(36, y), Vector2(50, y - 5), Vector2(64, y), Vector2(78, y - 5), Vector2(90, y)], 3.5)
			pen.call(Vector2(44, 24), 6.0)
			pen.call(Vector2(54, 14), 5.0)
		MiracleDefs.Kind.DROWNING:
			# An island's last peak going under, the sea closing over it.
			poly.call([Vector2(32, 58), Vector2(46, 34), Vector2(60, 58)], 5.0)
			for k: int in 3:
				var y := 58.0 + k * 10.0
				poly.call([Vector2(8, y), Vector2(22, y - 6), Vector2(36, y), Vector2(50, y - 6), Vector2(64, y), Vector2(78, y - 6), Vector2(90, y)], 4.0)
			line.call(Vector2(46, 14), Vector2(46, 26), 4.0, 2.0)
			line.call(Vector2(40, 20), Vector2(46, 28), 3.0, 2.0)
			line.call(Vector2(52, 20), Vector2(46, 28), 3.0, 2.0)
		MiracleDefs.Kind.TIDAL_WAVE:
			# A curling wall of water breaking over a hut.
			poly.call([Vector2(12, 84), Vector2(22, 50), Vector2(40, 24), Vector2(62, 16), Vector2(78, 24), Vector2(80, 38), Vector2(68, 40), Vector2(62, 32)], 6.0)
			poly.call([Vector2(56, 84), Vector2(56, 68), Vector2(66, 60), Vector2(76, 68), Vector2(76, 84)], 3.5)
			wave.call(86.0, 8.0, 88.0, 3.0, 3.5)
		MiracleDefs.Kind.LOCUST_SWARM:
			# A fat locust over a scatter of the swarm.
			line.call(Vector2(28, 52), Vector2(66, 40), 7.0, 5.0)
			pen.call(Vector2(70, 38), 7.0)
			line.call(Vector2(40, 48), Vector2(30, 26), 3.0, 2.0)
			line.call(Vector2(46, 46), Vector2(58, 24), 3.0, 2.0)
			line.call(Vector2(36, 54), Vector2(26, 70), 2.5, 1.5)
			line.call(Vector2(52, 50), Vector2(58, 70), 2.5, 1.5)
			for p: Vector2 in [Vector2(16, 20), Vector2(80, 66), Vector2(20, 82), Vector2(84, 20), Vector2(46, 82), Vector2(70, 84)]:
				pen.call(p, 3.0)
		MiracleDefs.Kind.PLAGUE_OF_RATS:
			# A rat, nose down, its long tail looping.
			pen.call(Vector2(46, 56), 16.0)
			pen.call(Vector2(28, 62), 9.0)
			pen.call(Vector2(20, 66), 4.0)
			pen.call(Vector2(36, 42), 6.0)
			poly.call([Vector2(60, 64), Vector2(76, 72), Vector2(84, 60), Vector2(76, 46), Vector2(66, 50)], 2.5)
			line.call(Vector2(40, 70), Vector2(38, 80), 3.0)
			line.call(Vector2(54, 70), Vector2(56, 80), 3.0)
		MiracleDefs.Kind.NIGHT_TERRORS:
			# A crescent moon and a screaming face.
			poly.call([Vector2(66, 10), Vector2(78, 18), Vector2(82, 32), Vector2(74, 42), Vector2(64, 44)], 4.0)
			pen.call(Vector2(40, 58), 20.0)
			poly.call([Vector2(28, 46), Vector2(34, 50)], 2.5)
			poly.call([Vector2(52, 46), Vector2(46, 50)], 2.5)
		MiracleDefs.Kind.CALL_OF_THE_WILD:
			# A howling muzzle raised to rings of sound.
			poly.call([Vector2(26, 86), Vector2(34, 54), Vector2(50, 34), Vector2(62, 20), Vector2(56, 40), Vector2(48, 58), Vector2(46, 86)], 6.0)
			line.call(Vector2(40, 46), Vector2(44, 30), 3.0, 1.5)
			for k: int in 3:
				var r := 14.0 + k * 10.0
				poly.call([Vector2(68 + r * 0.2, 30 - r * 0.6), Vector2(68 + r * 0.6, 30 - r * 0.2), Vector2(68 + r * 0.6, 30 + r * 0.2)], 2.5)
		_:
			pen.call(Vector2(48, 48), 18.0)
	var ink_color := MiracleDefs.color(kind).lightened(0.25)
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for pass_k: int in 2:
		var ink := Color(0.04, 0.02, 0.05) if pass_k == 0 else ink_color
		var grow := 3.0 if pass_k == 0 else 0.0
		for stroke: Array in strokes:
			var p: Vector2 = stroke[0]
			var r: float = stroke[1] + grow
			for y: int in range(maxi(int(p.y - r) - 1, 0), mini(int(p.y + r) + 2, SIZE)):
				for x: int in range(maxi(int(p.x - r) - 1, 0), mini(int(p.x + r) + 2, SIZE)):
					var a := clampf(r + 0.5 - Vector2(x, y).distance_to(p), 0.0, 1.0)
					if a <= 0.0:
						continue
					var old := image.get_pixel(x, y)
					if pass_k == 1:
						image.set_pixel(x, y, Color(old.lerp(ink, a), maxf(old.a, a)))
					elif a > old.a:
						image.set_pixel(x, y, Color(ink, a * 0.9))
	return ImageTexture.create_from_image(image)
