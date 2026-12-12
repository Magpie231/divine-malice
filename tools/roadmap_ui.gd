## Interactive art study for petitions and the ledger. Runs outside the game with sample data.
extends SceneTree

const MARKS := ["shelter", "food", "rain", "vengeance", "offering", "castaways", "comet", "locusts", "trader", "plague", "aid"]
const NEEDS := ["Shelter", "Food", "Rain", "Vengeance", "Sacrifice"]
const ASK := ["Six of us share a mat.", "We ate the seed grain.", "Our roof is burning!", "They took my sister.", "The altar is hungry."]
const REQUEST := ["Give us another house.", "Fill the storehouse.", "Send us rain.", "Make them pay.", "Send an offering."]
const FEED := ["A family asks for room.", "The village asks for food.", "A potter asks for rain.", "A brother asks for vengeance.", "The faithful ask for a sacrifice."]
const STATS := ["Followers", "Belief", "Food", "Fear", "Despair", "Awe"]
const VALUES := [
	[28,31,32,34,36,40,43,39,32,34,37,40,44,47,51,52,55],
	[19,24,31,23,45,60,54,45,46,59,38,51,69,82,63,65,77],
	[44,52,39,46,84,92,71,52,20,14,33,50,45,62,71,85,66],
	[14,12,21,24,15,14,28,44,72,59,51,57,69,58,49,40,45],
	[7,6,5,9,6,5,9,24,42,48,40,31,24,20,18,14,12],
	[0,0,0,8,10,16,19,15,31,31,33,34,49,54,53,56,61]
]
const DATES := [4,8,12]
const EVENTS := ["The trader came ashore.", "Locusts took the millet.", "A second sun crossed the sky."]
const GOLD := Color("ffd161")
const PAPER := Color("f2ebd9")
const DIM := Color("c9b69d")
const INK := Color("291f24")
var canvas := Node2D.new()
var icons: Array[Texture2D] = []
var page := 0
var selected := 2
var event := 1
var display: Font
var body: Font
var bubble: Texture2D
var puff: Texture2D
var panel: StyleBox
var chosen: StyleBox
var button: StyleBox
var feed: StyleBox

func _initialize() -> void:
	_start.call_deferred()

func _start() -> void:
	root.content_scale_size = Vector2i(1120, 700)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	display = UiTheme.display_font()
	body = ThemeDB.fallback_font
	puff = load("res://assets/ui/thought_puff.png")
	panel = UiTheme.panel_box()
	chosen = UiTheme.chosen_box()
	button = UiTheme.button_box("normal")
	feed = UiTheme.feed_box()
	bubble = load("res://assets/ui/thought_bubble.png")
	for id: String in MARKS:
		var image := Image.new()
		var svg := FileAccess.get_file_as_string("res://docs/art/roadmap/marks/%s.svg" % id)
		var result := image.load_svg_from_string(svg)
		if result != OK:
			quit(1)
			return
		image.generate_mipmaps()
		icons.append(ImageTexture.create_from_image(image))
	root.add_child(canvas)
	canvas.draw.connect(_paint)
	root.window_input.connect(_input_event)
	if "--capture" in OS.get_cmdline_user_args():
		for i in 3:
			page = i
			canvas.queue_redraw()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://study%d.png" % i)
		print(OS.get_user_data_dir())
		quit()

func _input_event(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed:
		match e.keycode:
			KEY_ESCAPE: quit()
			KEY_TAB: page = (page + 1) % 3
			KEY_LEFT: selected = posmod(selected - 1, 6 if page == 1 else 5)
			KEY_RIGHT: selected = (selected + 1) % (6 if page == 1 else 5)
			KEY_UP: event = posmod(event - 1, 3)
			KEY_DOWN: event = (event + 1) % 3
		canvas.queue_redraw()

func _text(x: float, y: float, s: String, size: int, colour := PAPER, title := false, width := 0) -> void:
	canvas.draw_string(display if title else body, Vector2(x,y), s, HORIZONTAL_ALIGNMENT_CENTER if width else HORIZONTAL_ALIGNMENT_LEFT, width if width else -1, size, colour)

func _icon(i: int, x: float, y: float, size: float) -> void:
	canvas.draw_texture_rect(icons[i], Rect2(x-size/2,y-size/2,size,size), false)

func _line(x: float, y: float, end: float, bottom: float, colour := Color("715246"), weight := 1.0) -> void:
	canvas.draw_line(Vector2(x,y),Vector2(end,bottom),colour,weight,true)

func _paint() -> void:
	canvas.draw_rect(Rect2(0,0,1120,700),Color("1c171e"))
	canvas.draw_style_box(panel,Rect2(18,18,1084,664))
	_text(74,84,["At the temple", "The god’s ledger", "Signs and omens"][page],36,PAPER,true)
	_text(820,78,["PETITIONS", "SAMPLE HISTORY", "INTERFACE STUDY"][page],15,GOLD,false,225)
	_line(76,106,1044,106)
	match page:
		0: _petitions()
		1: _ledger()
		2: _marks()
	_line(76,586,1044,586)
	_text(78,630,"Tab   Change page",16,DIM)
	_text(350,630,["←  →   Choose a petition","←  →   Choose a measure             ↑  ↓   Read the chronicle","Esc   Close"][page],16,DIM)

func _petitions() -> void:
	var k := selected % 5
	for i in 5:
		var x := 80 + 194*i
		canvas.draw_style_box(chosen if i == k else button,Rect2(x,138,182,100))
		_icon(i,x+91,176,54)
		if i == k: _line(x+39,232,x+143,232,GOLD,3)
		_text(x,222,NEEDS[i],19,PAPER,true,182)
	canvas.draw_texture_rect(bubble,Rect2(90,290,366,172),false)
	_text(90,370,ASK[k],19,INK,false,366)
	_text(90,397,REQUEST[k],19,INK,false,366)
	canvas.draw_texture_rect(puff,Rect2(192,445,38,38),false)
	canvas.draw_texture_rect(puff,Rect2(174,481,21,21),false)
	_line(510,290,510,510)
	_text(566,333,"A voice at the temple",29,GOLD,true)
	_text(566,379,REQUEST[k],23,PAPER,true)
	canvas.draw_style_box(feed,Rect2(565,419,420,42))
	_icon(k,590,440,27)
	_text(614,446,FEED[k],16,PAPER,true)

func _ledger() -> void:
	var k := selected
	for i in 6:
		var x := 77 + 162*i
		canvas.draw_style_box(chosen if i == k else button,Rect2(x,134,154,51))
		if i == k: _line(x+30,179,x+124,179,GOLD,3)
		_text(x,166,STATS[i],19,PAPER,true,154)
	var data: Array = VALUES[k]
	var top := 60 if k == 0 else 100
	_text(110,235,"Olumbeni’s awe" if k == 5 else STATS[k],23,PAPER,true)
	_text(826,235,"Day 17     %s" % data.back(),22,GOLD,true,218)
	for i in 5:
		_line(130,263+51*i,1010,263+51*i,Color("503e39"))
		_text(79,268+51*i,str(top-i*top/4),14,DIM)
	for i in range(0,17,4):
		_text(109+55*i,494,str(i+1),14,DIM,false,42)
	var points := PackedVector2Array()
	for i in data.size():
		points.append(Vector2(130+55*i,467-204.0*data[i]/top))
	for i in 3:
		var p := points[DATES[i]]
		_line(p.x,263,p.x,467,PAPER if i==event else Color("806044"))
		_icon([8,7,6][i],p.x,maxf(223.0,p.y-34),46 if i==event else 32)
	canvas.draw_polyline(points,GOLD,3.0,true)
	for p in points:
		canvas.draw_circle(p,4.0,GOLD,true,-1,true)
	canvas.draw_circle(points[DATES[event]],8.0,PAPER,false,2.0,true)
	_icon([8,7,6][event],116,543,40)
	_text(154,550,"Day %d     %s" % [DATES[event]+1,EVENTS[event]],21,PAPER,true)

func _marks() -> void:
	for i in 11:
		var x := 154 + 161*(i%6)
		var y := 205 + 181*(i/6)
		_icon(i,x,y,92)
		_text(x-75,y+71,MARKS[i].capitalize(),18,PAPER,true,150)
		_icon(i,110+i*90,530,24)
