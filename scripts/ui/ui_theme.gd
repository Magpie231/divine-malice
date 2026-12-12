class_name UiTheme
extends RefCounted
## The interface's one hand-made look (roadmap 66; WI-70): every panel,
## button, tooltip and heading in the game draws from the theme built here,
## which the main scene sets on the window so every control inherits it.
##
## Each piece is the artist's where it exists (assets/ui/frame/, painted
## at twice the size it is shown and drawn at half), or a placeholder
## drawn here in the bible's palette: dark smoke-stained cloth stretched in
## a frame, bound in fibre at the corners and along the edges, with a thin
## line of the god's red inside the binding.

const DIR := "res://assets/ui/frame/"
const FONT_PATH := "res://assets/ui/fonts/display.ttf"

## The bible's interface palette (palette row "Interface").
const CLOTH := Color(0.075, 0.058, 0.066, 0.94)
const CLOTH_LIGHT := Color(0.12, 0.092, 0.098, 0.96)
const FIBRE := Color(0.42, 0.33, 0.25)
const RED := Color(0.95, 0.20, 0.30)
const TEXT := Color(0.96, 0.92, 0.86)
const DIM := Color(0.60, 0.57, 0.53)
const PAPER := Color(0.95, 0.92, 0.85)
const INK := Color(0.16, 0.12, 0.14)

## Painted pieces are drawn at this scale (they are painted at 2×).
const ART_SCALE := 0.5

static var _theme: Theme
static var _font: Font
static var _font_checked := false


## The theme every control on the window inherits.
static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font_size = 15
	# Panels.
	var panel := panel_box()
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)
	t.set_stylebox("panel", "PopupPanel", panel)
	# Buttons.
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		t.set_stylebox(state, "Button", button_box(state))
	t.set_stylebox("hover_pressed", "Button", button_box("pressed"))
	t.set_stylebox("focus", "Button", focus_box())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color(1, 1, 1))
	t.set_color("font_pressed_color", "Button", TEXT.darkened(0.1))
	t.set_color("font_hover_pressed_color", "Button", TEXT)
	t.set_color("font_focus_color", "Button", Color(1, 1, 1))
	t.set_color("font_disabled_color", "Button", DIM.darkened(0.15))
	t.set_constant("h_separation", "Button", 8)
	for type: String in ["CheckButton", "CheckBox"]:
		t.set_color("font_color", type, TEXT)
		t.set_color("font_hover_color", type, Color(1, 1, 1))
		t.set_color("font_pressed_color", type, TEXT)
		t.set_color("font_hover_pressed_color", type, Color(1, 1, 1))
	# The little round buttons at the top left (idle, to arms, unleash).
	t.set_type_variation("BadgeButton", "Button")
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		t.set_stylebox(state, "BadgeButton", badge_button_box(state))
	t.set_font_size("font_size", "BadgeButton", 16)
	# Text.
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.85))
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 1)
	t.set_color("default_color", "RichTextLabel", TEXT)
	# Headings: the display font where there is one.
	t.set_type_variation("HeadingLabel", "Label")
	t.set_font_size("font_size", "HeadingLabel", 24)
	t.set_color("font_color", "HeadingLabel", TEXT)
	t.set_color("font_outline_color", "HeadingLabel", Color(0, 0, 0, 0.9))
	t.set_constant("outline_size", "HeadingLabel", 5)
	if display_font():
		t.set_font("font", "HeadingLabel", display_font())
	# The HUD's lighter panels, and the feed's strips.
	t.set_type_variation("HudPanel", "PanelContainer")
	t.set_stylebox("panel", "HudPanel", hud_box())
	t.set_type_variation("FeedLabel", "Label")
	if display_font():
		t.set_font("font", "FeedLabel", display_font())
	t.set_stylebox("normal", "FeedLabel", feed_box())
	# Tooltips: a scrap of pale barkcloth with an ink edge.
	t.set_stylebox("panel", "TooltipPanel", tooltip_box())
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_color("font_shadow_color", "TooltipLabel", Color(0, 0, 0, 0))
	t.set_font_size("font_size", "TooltipLabel", 14)
	# Sliders and separators.
	var rule := DividerBox.new()
	t.set_stylebox("separator", "HSeparator", rule)
	t.set_constant("separation", "HSeparator", 12)
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color(0.03, 0.02, 0.03, 0.9)
	groove.border_color = FIBRE.darkened(0.3)
	groove.set_border_width_all(1)
	groove.set_corner_radius_all(3)
	groove.content_margin_top = 3
	groove.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", groove)
	var fill := groove.duplicate() as StyleBoxFlat
	fill.bg_color = RED.darkened(0.35)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	_theme = t
	return t


## The display font for headings and the feed (WI-70), or null.
static func display_font() -> Font:
	if not _font_checked:
		_font_checked = true
		if ResourceLoader.exists(FONT_PATH):
			_font = load(FONT_PATH) as Font
	return _font


## A painted piece from assets/ui/frame/, or null.
static func art(file: String) -> Texture2D:
	var path := DIR + file
	return load(path) if ResourceLoader.exists(path) else null


## The frame round every panel.
static func panel_box() -> StyleBox:
	var painted := art("panel.png")
	if painted:
		return NineBox.make(painted, 48.0, 14.0)
	var box := FrameBox.new()
	box.fill = CLOTH
	box.binding = FIBRE
	box.line = RED
	box.lash_every = 56.0
	box.set_content_margin_all(18.0)
	return box


## The HUD's panels: the same frame, lighter and closer to the text.
static func hud_box() -> StyleBox:
	var painted := art("panel.png")
	if painted:
		var nine := NineBox.make(painted, 48.0, 0.0)
		nine.set_content_margin_all(16.0)
		return nine
	var box := FrameBox.new()
	box.fill = Color(CLOTH, 0.78)
	box.binding = FIBRE.darkened(0.1)
	box.line = Color(RED, 0.8)
	box.border = 2.0
	box.lash_every = 72.0
	box.corner_lash = 5.0
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	box.content_margin_top = 8.0
	box.content_margin_bottom = 9.0
	return box


## A line of the message feed: a strip of dark cloth with a red tick.
static func feed_box() -> StyleBox:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(CLOTH, 0.62)
	box.border_color = Color(RED, 0.85)
	box.border_width_right = 3
	box.set_corner_radius_all(2)
	box.content_margin_left = 10.0
	box.content_margin_right = 10.0
	box.content_margin_top = 2.0
	box.content_margin_bottom = 3.0
	return box


## Sets the look on the whole game: merged into the default theme, so every
## control (and every tooltip, which has a window of its own) inherits it
## wherever it sits.
static func install() -> void:
	if ThemeDB.get_default_theme().has_meta("divine_malice"):
		return
	ThemeDB.get_default_theme().merge_with(theme())
	ThemeDB.get_default_theme().set_meta("divine_malice", true)


## A button in [param state] (normal, hover, pressed or disabled).
static func button_box(state: String) -> StyleBox:
	var painted := art("button.png" if state == "normal" else "button_%s.png" % state)
	if painted:
		var nine := NineBox.make(painted, 20.0, 6.0)
		nine.content_margin_left = 14.0
		nine.content_margin_right = 14.0
		if state == "pressed":
			nine.content_margin_top += 1.0
		return nine
	var box := FrameBox.new()
	box.fill = CLOTH_LIGHT
	box.binding = FIBRE
	box.line = Color(RED, 0.0)
	box.lash_every = 0.0
	box.corner_lash = 0.0
	box.border = 2.0
	match state:
		"hover":
			box.fill = CLOTH_LIGHT.lightened(0.08)
			box.binding = FIBRE.lerp(RED, 0.55)
		"pressed":
			box.fill = CLOTH.darkened(0.25)
			box.binding = RED.darkened(0.2)
		"disabled":
			box.fill = Color(CLOTH, 0.7)
			box.binding = FIBRE.darkened(0.45)
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	box.content_margin_top = 6.0 + (1.0 if state == "pressed" else 0.0)
	box.content_margin_bottom = 6.0 - (1.0 if state == "pressed" else 0.0)
	return box


## A choice that is chosen (one of a row, such as the new island's): the
## pressed button warmed through with the god's red so it reads at a glance.
static func chosen_box() -> StyleBox:
	var box := button_box("pressed")
	if box is FrameBox:
		(box as FrameBox).fill = CLOTH_LIGHT.lerp(RED, 0.3)
		(box as FrameBox).binding = RED
	return box


static func focus_box() -> StyleBox:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = Color(RED, 0.6)
	box.set_border_width_all(1)
	box.set_corner_radius_all(2)
	box.set_expand_margin_all(2.0)
	return box


## The pill-shaped buttons at the top left, in the miracle bar's family.
static func badge_button_box(state: String) -> StyleBox:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.05, 0.06, 0.95 if state == "hover" else 0.85)
	box.border_color = Color(RED, 0.3) if state == "disabled" else (RED if state == "hover" else Color(RED, 0.85))
	box.set_border_width_all(2)
	box.set_corner_radius_all(14)
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = 4
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 4
	box.content_margin_bottom = 4
	return box


static func tooltip_box() -> StyleBox:
	var painted := art("tooltip.png")
	if painted:
		return NineBox.make(painted, 16.0, 8.0)
	var box := StyleBoxFlat.new()
	box.bg_color = PAPER
	box.border_color = INK
	box.set_border_width_all(2)
	box.set_corner_radius_all(3)
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = 3
	box.set_content_margin_all(8.0)
	return box


## A label in the heading style.
static func heading(text: String, size := 24) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"HeadingLabel"
	label.add_theme_font_size_override("font_size", size)
	return label


## A crooked rule between sections.
static func divider() -> HSeparator:
	return HSeparator.new()


## A placeholder frame: cloth, an outer binding, a thin line of the god's
## red inside it, and fibre lashings at the corners and along the edges.
class FrameBox:
	extends StyleBox
	var fill := CLOTH
	var binding := FIBRE
	var line := RED
	var border := 3.0
	## Distance between lashings along the edges; 0 for none.
	var lash_every := 56.0
	## Size of the crossed lashings at the corners; 0 for none.
	var corner_lash := 7.0

	func _draw(to_canvas_item: RID, rect: Rect2) -> void:
		var rs := RenderingServer
		rs.canvas_item_add_rect(to_canvas_item, Rect2(rect.position + Vector2(3, 4), rect.size), Color(0, 0, 0, 0.28))
		rs.canvas_item_add_rect(to_canvas_item, rect, fill)
		# The binding: four strips.
		var b := border
		var w := rect.size.x
		var h := rect.size.y
		var p := rect.position
		rs.canvas_item_add_rect(to_canvas_item, Rect2(p, Vector2(w, b)), binding)
		rs.canvas_item_add_rect(to_canvas_item, Rect2(p + Vector2(0, h - b), Vector2(w, b)), binding)
		rs.canvas_item_add_rect(to_canvas_item, Rect2(p, Vector2(b, h)), binding)
		rs.canvas_item_add_rect(to_canvas_item, Rect2(p + Vector2(w - b, 0), Vector2(b, h)), binding)
		# The red line inside it.
		if line.a > 0.0:
			var inset := b + 3.0
			var inner := Rect2(p + Vector2(inset, inset), rect.size - Vector2(inset, inset) * 2.0)
			var points := PackedVector2Array([inner.position, Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y), inner.position])
			rs.canvas_item_add_polyline(to_canvas_item, points, PackedColorArray([Color(line, 0.75)]), 1.0, true)
		var lash := binding.lightened(0.18)
		# Lashings across the binding along each edge, a little crooked.
		if lash_every > 0.0:
			var seed := 0
			for edge: int in 4:
				var length := w if edge < 2 else h
				var count := int(length / lash_every)
				for k: int in range(1, count):
					seed += 1
					var t := k * length / count
					var jitter := (float((seed * 37) % 7) - 3.0) * 0.6
					var a: Vector2
					var c: Vector2
					match edge:
						0:
							a = p + Vector2(t - 2.0 + jitter, -1.5)
							c = p + Vector2(t + 2.0 + jitter, b + 1.5)
						1:
							a = p + Vector2(t - 2.0 + jitter, h - b - 1.5)
							c = p + Vector2(t + 2.0 + jitter, h + 1.5)
						2:
							a = p + Vector2(-1.5, t - 2.0 + jitter)
							c = p + Vector2(b + 1.5, t + 2.0 + jitter)
						_:
							a = p + Vector2(w - b - 1.5, t - 2.0 + jitter)
							c = p + Vector2(w + 1.5, t + 2.0 + jitter)
					rs.canvas_item_add_line(to_canvas_item, a, c, lash, 1.5, true)
					rs.canvas_item_add_line(to_canvas_item, a + Vector2(2, 0) if edge >= 2 else a + Vector2(0, 2), c + Vector2(2, 0) if edge >= 2 else c + Vector2(0, 2), lash.darkened(0.3), 1.0, true)
		# Crossed lashings at the corners.
		if corner_lash > 0.0:
			var s := corner_lash
			for corner: Vector2 in [p, p + Vector2(w, 0), p + Vector2(0, h), p + rect.size]:
				rs.canvas_item_add_line(to_canvas_item, corner + Vector2(-s, -s), corner + Vector2(s, s), lash, 2.0, true)
				rs.canvas_item_add_line(to_canvas_item, corner + Vector2(-s, s), corner + Vector2(s, -s), lash, 2.0, true)


## A painted nine-slice drawn at ART_SCALE: [param margin] painted pixels
## at each edge are kept, the middle stretched.
class NineBox:
	extends StyleBox
	var texture: Texture2D
	var margin := 48.0

	static func make(painted: Texture2D, painted_margin: float, padding: float) -> NineBox:
		var box := NineBox.new()
		box.texture = painted
		box.margin = painted_margin
		box.set_content_margin_all(painted_margin * ART_SCALE + padding)
		return box

	func _draw(to_canvas_item: RID, rect: Rect2) -> void:
		var size := texture.get_size()
		var m := margin
		var d := margin * ART_SCALE
		var xs := [0.0, m, size.x - m, size.x]
		var ys := [0.0, m, size.y - m, size.y]
		var dx := [rect.position.x, rect.position.x + d, rect.end.x - d, rect.end.x]
		var dy := [rect.position.y, rect.position.y + d, rect.end.y - d, rect.end.y]
		for j: int in 3:
			for i: int in 3:
				var src := Rect2(xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j])
				var dst := Rect2(dx[i], dy[j], dx[i + 1] - dx[i], dy[j + 1] - dy[j])
				if dst.size.x > 0.0 and dst.size.y > 0.0:
					RenderingServer.canvas_item_add_texture_rect_region(to_canvas_item, dst, texture.get_rid(), src)


## The crooked rule between sections: the painted divider, or a drawn one.
class DividerBox:
	extends StyleBox
	var _painted: Texture2D = UiTheme.art("divider.png")

	func _get_minimum_size() -> Vector2:
		return Vector2(0, 8)

	func _draw(to_canvas_item: RID, rect: Rect2) -> void:
		var y := rect.position.y + rect.size.y * 0.5
		if _painted:
			var h := _painted.get_size().y * ART_SCALE
			RenderingServer.canvas_item_add_texture_rect(to_canvas_item, Rect2(rect.position.x, y - h * 0.5, rect.size.x, h), _painted.get_rid())
			return
		var points := PackedVector2Array()
		var steps := maxi(int(rect.size.x / 24.0), 2)
		for k: int in steps + 1:
			var x := rect.position.x + rect.size.x * k / steps
			points.append(Vector2(x, y + (1.2 if k % 2 == 0 else -1.0) * (0.5 + float((k * 13) % 5) * 0.25)))
		RenderingServer.canvas_item_add_polyline(to_canvas_item, points, PackedColorArray([FIBRE]), 1.5, true)
		RenderingServer.canvas_item_add_circle(to_canvas_item, Vector2(rect.position.x + rect.size.x * 0.5, y), 2.5, RED)
