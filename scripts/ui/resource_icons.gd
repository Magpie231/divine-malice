class_name ResourceIcons
## The top bar's icons, one for each of the village's figures: the art
## (WI-89, assets/ui/resources/<name>.png), or a glyph drawn here in the
## figure's own colour with a dark outline, in the hand-scratched family of
## the miracle icons and the curse marks.

const SIZE := 96
const DIR := "res://assets/ui/resources/"
## Every figure with an icon, in the order the bar shows them.
const NAMES: Array[StringName] = [
	&"wood", &"stone", &"food", &"herbs", &"followers", &"beds", &"cots",
	&"hungry", &"sick", &"broken",
	&"fear", &"despair", &"devotion", &"hope", &"prophet", &"blood_night", &"feast",
]
## Each figure's colour (bible, "Interface"), for the placeholder's ink and
## the art's guide.
const COLORS := {
	&"wood": Color("#b07a45"),
	&"stone": Color("#a39d94"),
	&"food": Color("#e8c46a"),
	&"herbs": Color("#7fa65a"),
	&"followers": Color("#d9a37a"),
	&"beds": Color("#c9ae78"),
	&"cots": Color("#d9c7a3"),
	&"hungry": Color("#c98a3a"),
	&"sick": Color("#a6b347"),
	&"broken": Color("#948aa8"),
	&"fear": Color("#b3a6d1"),
	&"despair": Color("#e0e0ed"),
	&"devotion": Color("#f2334d"),
	&"hope": Color("#ffd161"),
	&"prophet": Color("#c41f38"),
	&"blood_night": Color("#f2291f"),
	&"feast": Color("#ff9e4d"),
}

static var _icons := {}


static func color(name: StringName) -> Color:
	return COLORS.get(name, Color.WHITE)


static func icon(name: StringName) -> Texture2D:
	if _icons.has(name):
		return _icons[name]
	var path := DIR + String(name) + ".png"
	var painted: Texture2D = load(path) if ResourceLoader.exists(path) else null
	var texture := painted if painted else _draw(name)
	_icons[name] = texture
	return texture


static func _draw(name: StringName) -> Texture2D:
	var g := GlyphInk.new()
	match name:
		&"wood":
			# Three logs stacked, their cut ends to the front.
			g.line(Vector2(16, 66), Vector2(50, 66), 11.0)
			g.line(Vector2(46, 66), Vector2(80, 66), 11.0)
			g.line(Vector2(30, 42), Vector2(66, 42), 11.0)
			for end: Vector2 in [Vector2(80, 66), Vector2(66, 42)]:
				g.pen(end, 12.0)
		&"stone":
			# A cut block with a rough stone leaning on it.
			g.poly([Vector2(18, 78), Vector2(18, 50), Vector2(58, 50), Vector2(58, 78), Vector2(18, 78)], 6.0)
			g.line(Vector2(24, 64), Vector2(52, 64), 7.0)
			g.pen(Vector2(70, 62), 14.0)
			g.pen(Vector2(66, 48), 9.0)
		&"food":
			# A bowl heaped with millet.
			g.arc(Vector2(48, 50), 30.0, 0.15, PI - 0.15, 6.0)
			g.line(Vector2(22, 56), Vector2(74, 56), 6.0)
			for k: int in 5:
				g.pen(Vector2(30 + k * 9.0, 38 + absf(k - 2.0) * 4.0), 8.0)
			g.line(Vector2(42, 84), Vector2(54, 84), 5.0)
		&"herbs":
			# A sprig: a stem and paired leaves.
			g.line(Vector2(48, 88), Vector2(50, 14), 3.5)
			for k: int in 3:
				var y := 70.0 - k * 20.0
				var reach := 22.0 - k * 4.0
				g.line(Vector2(49, y), Vector2(49 - reach, y - 10), 6.0, 2.0)
				g.line(Vector2(49, y - 6), Vector2(49 + reach, y - 16), 6.0, 2.0)
		&"followers":
			# Three heads and shoulders, the middle one taller.
			for f: Vector3 in [Vector3(24, 46, 0.8), Vector3(72, 46, 0.8), Vector3(48, 36, 1.0)]:
				var c := Vector2(f.x, f.y)
				g.pen(c, 9.0 * f.z)
				g.arc(c + Vector2(0, 30 * f.z), 16.0 * f.z, PI + 0.3, TAU - 0.3, 6.0 * f.z)
		&"beds":
			# A hut's roof and its door.
			g.poly([Vector2(12, 52), Vector2(48, 18), Vector2(84, 52)], 6.0)
			g.poly([Vector2(22, 52), Vector2(22, 82), Vector2(74, 82), Vector2(74, 52)], 5.0)
			g.poly([Vector2(40, 82), Vector2(40, 62), Vector2(56, 62), Vector2(56, 82)], 4.0)
		&"cots":
			# A sling cradle between two posts.
			g.line(Vector2(16, 26), Vector2(16, 84), 5.0)
			g.line(Vector2(80, 26), Vector2(80, 84), 5.0)
			g.arc(Vector2(48, 30), 32.0, 0.25, PI - 0.25, 5.0)
			g.pen(Vector2(48, 54), 8.0)
		&"hungry":
			# An empty bowl, cracked.
			g.arc(Vector2(48, 40), 32.0, 0.2, PI - 0.2, 6.0)
			g.line(Vector2(18, 46), Vector2(78, 46), 5.0)
			g.poly([Vector2(52, 46), Vector2(46, 58), Vector2(54, 64), Vector2(48, 72)], 3.0)
		&"sick":
			# Blobs of miasma, and one cough.
			for spot: Vector3 in [Vector3(36, 56, 13), Vector3(60, 48, 10), Vector3(56, 70, 9), Vector3(26, 34, 6), Vector3(72, 28, 5)]:
				g.pen(Vector2(spot.x, spot.y), spot.z)
		&"broken":
			# A figure bowed over, head hung.
			g.pen(Vector2(62, 40), 9.0)
			g.poly([Vector2(54, 48), Vector2(38, 52), Vector2(30, 66), Vector2(30, 86)], 7.0)
			g.line(Vector2(40, 54), Vector2(50, 70), 4.5)
		&"fear":
			# An eye wide open.
			g.arc(Vector2(48, 62), 34.0, PI + 0.55, TAU - 0.55, 5.0)
			g.arc(Vector2(48, 34), 34.0, 0.55, PI - 0.55, 5.0)
			g.pen(Vector2(48, 48), 10.0)
		&"despair":
			# A falling tear.
			g.pen(Vector2(48, 62), 17.0)
			g.line(Vector2(48, 50), Vector2(48, 14), 13.0, 2.0)
		&"devotion":
			# Arms raised to the god.
			g.pen(Vector2(48, 52), 9.0)
			g.poly([Vector2(20, 14), Vector2(30, 46), Vector2(48, 66), Vector2(66, 46), Vector2(76, 14)], 6.0)
			g.line(Vector2(48, 66), Vector2(48, 88), 7.0)
		&"hope":
			# The good god's sun on the horizon.
			g.arc(Vector2(48, 66), 22.0, PI, TAU, 6.0)
			g.line(Vector2(12, 70), Vector2(84, 70), 5.0)
			for k: int in 5:
				var a := PI + PI * (k + 0.5) / 5.0
				var dir := Vector2(cos(a), sin(a))
				g.line(Vector2(48, 66) + dir * 30.0, Vector2(48, 66) + dir * 40.0, 3.5, 2.0)
		&"prophet":
			# A thorned staff with the god's eye.
			g.line(Vector2(48, 90), Vector2(48, 34), 5.0)
			g.arc(Vector2(48, 24), 14.0, 0.0, TAU, 4.0)
			g.pen(Vector2(48, 24), 5.0)
			for k: int in 4:
				var a := -PI * 0.5 + (k - 1.5) * 0.6
				g.line(Vector2(48, 24) + Vector2(cos(a), sin(a)) * 16.0, Vector2(48, 24) + Vector2(cos(a), sin(a)) * 26.0, 3.0, 1.0)
		&"blood_night":
			# A full moon dripping.
			g.pen(Vector2(48, 40), 24.0)
			g.line(Vector2(40, 62), Vector2(40, 80), 4.0, 2.0)
			g.line(Vector2(56, 60), Vector2(56, 72), 4.0, 2.0)
		&"feast":
			# A bonfire: three flames on crossed logs.
			g.line(Vector2(20, 84), Vector2(76, 70), 6.0)
			g.line(Vector2(20, 70), Vector2(76, 84), 6.0)
			g.line(Vector2(34, 64), Vector2(28, 30), 8.0, 2.0)
			g.line(Vector2(48, 62), Vector2(50, 12), 10.0, 2.0)
			g.line(Vector2(62, 64), Vector2(70, 34), 8.0, 2.0)
		_:
			g.pen(Vector2(48, 48), 18.0)
	return g.texture(color(name).lightened(0.15), SIZE)
