class_name GlyphInk
extends RefCounted
## Draws the interface's hand-scratched placeholder glyphs: round strokes of
## ink in one colour with a dark outline, like the curse marks, so they read
## on the near-black panels and badges. Used for the miracle icons and the
## resource icons until their art arrives.

var strokes: Array = []  # [point, radius]


## A blob of ink of radius [param r] at [param p].
func pen(p: Vector2, r: float) -> void:
	strokes.append([p, r])


## A stroke from [param a] to [param b], [param r] wide, tapering to
## [param r_end] if that is given.
func line(a: Vector2, b: Vector2, r: float, r_end := -1.0) -> void:
	var steps := maxi(int(a.distance_to(b) / 1.5), 1)
	for s: int in steps + 1:
		var t := float(s) / steps
		pen(a.lerp(b, t), lerpf(r, r if r_end < 0.0 else r_end, t))


func poly(points: Array, r: float) -> void:
	for k: int in points.size() - 1:
		line(points[k], points[k + 1], r)


## An arc round [param center] from angle [param from] to [param to]
## (radians, 0 along +x, turning towards +y, which is down).
func arc(center: Vector2, radius: float, from: float, to: float, r: float) -> void:
	var pts: Array = []
	var n := maxi(int(absf(to - from) * radius / 4.0), 4)
	for k: int in n + 1:
		var a := lerpf(from, to, float(k) / n)
		pts.append(center + Vector2(cos(a), sin(a)) * radius)
	poly(pts, r)


func texture(color: Color, size: int) -> Texture2D:
	return rasterize(strokes, color, size)


## Inks [param strokes] in [param color] over a dark outline on a
## transparent square [param size] pixels across.
static func rasterize(strokes: Array, color: Color, size: int) -> Texture2D:
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for pass_k: int in 2:
		var ink := Color(0.04, 0.02, 0.05) if pass_k == 0 else color
		var grow := 3.0 if pass_k == 0 else 0.0
		for stroke: Array in strokes:
			var p: Vector2 = stroke[0]
			var r: float = stroke[1] + grow
			for y: int in range(maxi(int(p.y - r) - 1, 0), mini(int(p.y + r) + 2, size)):
				for x: int in range(maxi(int(p.x - r) - 1, 0), mini(int(p.x + r) + 2, size)):
					var a := clampf(r + 0.5 - Vector2(x, y).distance_to(p), 0.0, 1.0)
					if a <= 0.0:
						continue
					var old := image.get_pixel(x, y)
					if pass_k == 1:
						image.set_pixel(x, y, Color(old.lerp(ink, a), maxf(old.a, a)))
					elif a > old.a:
						image.set_pixel(x, y, Color(ink, a * 0.9))
	return ImageTexture.create_from_image(image)
