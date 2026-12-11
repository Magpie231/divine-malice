class_name UiIcons
extends RefCounted
## The small painted glyphs of the interface (roadmap 66): the curse and
## ceremony menus' icons (WI-70), the season's mark beside the day and the
## year (WI-74), and the badge beside a titled villager's name (WI-75).
##
## Each is the artist's where the file exists, or a mark inked here in the
## scratchy family of the curse marks (white with a dark outline). Painted
## icons are in their own colours; the inked ones are white, and
## [method tint] gives the colour to draw them in.

const CURSE_DIR := "res://assets/ui/curses/"
const CEREMONY_DIR := "res://assets/ui/ceremonies/"
const SEASON_DIR := "res://assets/ui/seasons/"
const TITLE_DIR := "res://assets/ui/titles/"

const CURSE_FILES := {Curse.Kind.BARREN: "barrenness", Curse.Kind.ILL_LUCK: "ill_luck", Curse.Kind.MADNESS: "madness"}
const CEREMONY_FILES := {Ceremony.Kind.FEAST: "feast_of_fear", Ceremony.Kind.BLOOD_NIGHT: "blood_night", Ceremony.Kind.ANOINT: "anoint_a_prophet"}
const SEASON_FILES := ["rains", "harvest", "dry", "hungry"]

## The colours the inked placeholders are drawn in.
const CEREMONY_COLORS := {Ceremony.Kind.FEAST: Color(1.0, 0.55, 0.25), Ceremony.Kind.BLOOD_NIGHT: Color(0.95, 0.2, 0.3), Ceremony.Kind.ANOINT: Color(0.85, 0.3, 0.4)}
const SEASON_COLORS := [Color(0.55, 0.8, 0.95), Color(0.95, 0.8, 0.4), Color(0.95, 0.6, 0.3), Color(0.75, 0.7, 0.65)]
const TITLE_COLOR := Color(0.95, 0.82, 0.5)

static var _cache := {}


## The curse menu's icon for [param kind].
static func curse(kind: int) -> Texture2D:
	return _fetch("curse/%d" % kind, CURSE_DIR + str(CURSE_FILES[kind]) + ".png", func() -> Texture2D:
		return Effects.curse_icon(kind))


static func ceremony(kind: int) -> Texture2D:
	return _fetch("ceremony/%d" % kind, CEREMONY_DIR + str(CEREMONY_FILES[kind]) + ".png", func() -> Texture2D:
		return _inked(_ceremony_strokes(kind)))


## The season's mark (Seasons.Season).
static func season(s: int) -> Texture2D:
	return _fetch("season/%d" % s, SEASON_DIR + str(SEASON_FILES[s]) + ".png", func() -> Texture2D:
		return _inked(_season_strokes(s)))


## The badge of the title [param key] (Chronicle.TITLES), or null for none.
static func title(key: String) -> Texture2D:
	if key == "" or not Chronicle.TITLES.has(key):
		return null
	return _fetch("title/" + key, TITLE_DIR + key + ".png", func() -> Texture2D:
		return _inked(_title_strokes(key)))


## Whether the icon for [param id] (as cached: "curse/0", "title/pit"…) is
## the artist's, so it is drawn in its own colours.
static func is_painted(id: String) -> bool:
	return bool(_cache.get(id + "#painted", false))


## The colour to draw an icon in: white for the artist's, or the
## placeholder's colour.
static func tint(id: String, placeholder: Color) -> Color:
	return Color.WHITE if is_painted(id) else placeholder


static func _fetch(id: String, path: String, fallback: Callable) -> Texture2D:
	if _cache.has(id):
		return _cache[id]
	var texture: Texture2D = Assets.texture_or_null(path)
	_cache[id + "#painted"] = texture != null
	if texture == null:
		texture = fallback.call()
	_cache[id] = texture
	return texture


static func _inked(strokes: Array) -> Texture2D:
	var image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	image.fill(Color(1, 1, 1, 0))
	Effects._ink(image, strokes)
	return ImageTexture.create_from_image(image)


## A line of pen strokes from [param a] to [param b].
static func _line(strokes: Array, a: Vector2, b: Vector2, r: float) -> void:
	var steps := maxi(int(a.distance_to(b) / 2.0), 2)
	for k: int in steps + 1:
		strokes.append([a.lerp(b, float(k) / steps), r])


## An arc round [param c] from angle [param from] to [param to].
static func _arc(strokes: Array, c: Vector2, radius: Vector2, from: float, to: float, r: float) -> void:
	var steps := maxi(int(absf(to - from) * maxf(radius.x, radius.y) / 2.0), 4)
	for k: int in steps + 1:
		var t := lerpf(from, to, float(k) / steps)
		strokes.append([c + Vector2(cos(t) * radius.x, sin(t) * radius.y), r])


static func _ceremony_strokes(kind: int) -> Array:
	var s: Array = []
	match kind:
		Ceremony.Kind.FEAST:
			# A bowl with flames licking up out of it.
			_arc(s, Vector2(64, 74), Vector2(38, 26), 0.0, PI, 5.0)
			_line(s, Vector2(26, 74), Vector2(102, 74), 4.5)
			for x: float in [48.0, 64.0, 80.0]:
				var h := 34.0 if x == 64.0 else 24.0
				_line(s, Vector2(x, 70), Vector2(x - 6, 70 - h * 0.5), 4.0)
				_line(s, Vector2(x - 6, 70 - h * 0.5), Vector2(x + 2, 70 - h), 3.5)
		Ceremony.Kind.BLOOD_NIGHT:
			# A crescent moon dripping.
			_arc(s, Vector2(60, 56), Vector2(36, 36), PI * 0.35, PI * 1.65, 5.0)
			_arc(s, Vector2(76, 52), Vector2(26, 28), PI * 0.6, PI * 1.45, 4.0)
			for d: Vector2 in [Vector2(50, 100), Vector2(66, 108), Vector2(38, 92)]:
				_line(s, d - Vector2(0, 10), d, 3.5)
				s.append([d + Vector2(0, 3), 5.0])
		_:
			# A staff crowned with an eye.
			_line(s, Vector2(64, 120), Vector2(64, 46), 4.5)
			_arc(s, Vector2(64, 30), Vector2(24, 12), 0.0, TAU, 4.0)
			s.append([Vector2(64, 30), 7.0])
			for a: float in [-2.4, -1.57, -0.74]:
				_line(s, Vector2(64, 30) + Vector2(cos(a), sin(a)) * 18.0, Vector2(64, 30) + Vector2(cos(a), sin(a)) * 28.0, 3.0)
	return s


static func _season_strokes(season_index: int) -> Array:
	var s: Array = []
	match season_index:
		0:
			# Rain falling on a sprout.
			for x: float in [36.0, 58.0, 80.0, 98.0]:
				_line(s, Vector2(x + 6, 14 + fmod(x, 20.0)), Vector2(x, 38 + fmod(x, 20.0)), 3.5)
			_line(s, Vector2(64, 116), Vector2(64, 74), 4.5)
			_arc(s, Vector2(50, 78), Vector2(14, 8), -0.4, PI * 0.9, 4.0)
			_arc(s, Vector2(78, 82), Vector2(14, 8), PI * 0.1, PI * 1.4, 4.0)
		1:
			# A bowed head of millet.
			_arc(s, Vector2(40, 120), Vector2(44, 90), -PI * 0.5, 0.0, 4.5)
			for k: int in 7:
				var p := Vector2(84 - k * 3.0, 34 + k * 8.0)
				s.append([p, 7.0 - k * 0.4])
			_line(s, Vector2(58, 92), Vector2(34, 80), 3.5)
		2:
			# A cracked sun.
			_arc(s, Vector2(64, 64), Vector2(26, 26), 0.0, TAU, 5.0)
			for k: int in 8:
				var a := TAU * k / 8.0
				_line(s, Vector2(64, 64) + Vector2(cos(a), sin(a)) * 36.0, Vector2(64, 64) + Vector2(cos(a), sin(a)) * 52.0, 4.0)
			_line(s, Vector2(58, 40), Vector2(68, 58), 3.0)
			_line(s, Vector2(68, 58), Vector2(60, 72), 3.0)
			_line(s, Vector2(60, 72), Vector2(70, 88), 3.0)
		_:
			# An empty bowl.
			_arc(s, Vector2(64, 60), Vector2(46, 40), 0.0, PI, 5.5)
			_line(s, Vector2(18, 60), Vector2(110, 60), 5.0)
			_line(s, Vector2(52, 100), Vector2(76, 100), 5.0)
	return s


static func _title_strokes(key: String) -> Array:
	var s: Array = []
	match key:
		"thrown":
			# A figure tumbling through three arcs.
			for k: int in 3:
				_arc(s, Vector2(30 + k * 26, 84), Vector2(14, 22 - k * 4), PI, TAU, 3.5)
			s.append([Vector2(102, 46), 9.0])
			_line(s, Vector2(102, 56), Vector2(96, 78), 4.0)
		"plague":
			# A cracked bowl with a sprout through it.
			_arc(s, Vector2(64, 74), Vector2(42, 34), 0.0, PI, 5.0)
			_line(s, Vector2(22, 74), Vector2(106, 74), 4.5)
			_line(s, Vector2(64, 74), Vector2(64, 30), 4.0)
			_arc(s, Vector2(52, 36), Vector2(12, 7), -0.4, PI * 0.9, 3.5)
			_line(s, Vector2(86, 80), Vector2(78, 96), 3.0)
		"last":
			# A house with one lit doorway.
			_line(s, Vector2(24, 64), Vector2(64, 24), 5.0)
			_line(s, Vector2(64, 24), Vector2(104, 64), 5.0)
			_line(s, Vector2(32, 64), Vector2(32, 108), 4.5)
			_line(s, Vector2(96, 64), Vector2(96, 108), 4.5)
			_line(s, Vector2(28, 108), Vector2(100, 108), 4.5)
			for y: int in range(82, 104, 4):
				_line(s, Vector2(58, y), Vector2(70, y), 3.0)
		"pit":
			# A hand reaching out of a black hole.
			_arc(s, Vector2(64, 96), Vector2(44, 14), 0.0, TAU, 4.5)
			_line(s, Vector2(64, 96), Vector2(64, 50), 5.0)
			for k: int in 4:
				var x := 52.0 + k * 8.0
				_line(s, Vector2(x, 52), Vector2(x - 2 + k, 26 + absf(k - 1.5) * 6.0), 3.5)
		"champion":
			# A spear crossed over a ring.
			_arc(s, Vector2(64, 66), Vector2(34, 34), 0.0, TAU, 5.0)
			_line(s, Vector2(22, 112), Vector2(104, 22), 4.0)
			_line(s, Vector2(104, 22), Vector2(88, 26), 4.0)
			_line(s, Vector2(104, 22), Vector2(100, 38), 4.0)
		_:
			# A staff with an eye.
			_line(s, Vector2(64, 120), Vector2(64, 50), 4.5)
			_arc(s, Vector2(64, 32), Vector2(26, 14), 0.0, TAU, 4.0)
			s.append([Vector2(64, 32), 7.0])
	return s
