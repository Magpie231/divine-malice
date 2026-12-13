class_name ThoughtBubbles
extends Control
## Cartoon thought bubbles over villagers' heads (roadmap 54; designed by
## Claude): what they mean to do or how they feel, in their own small,
## frightened voice (Quips.THOUGHTS). Now and then someone on screen has a
## thought on their own; hold the hand over someone for a moment and they
## think while it stays. Drawn over the world in screen space, from the
## artist's bubble (WI-63) or a placeholder cloud.

## A bubble on screen.
class Bubble:
	extends RefCounted
	var villager: Villager
	var key := ""
	var text := ""
	var age := 0.0
	var life := 0.0
	## Held open by the hand hovering over its villager.
	var pinned := false

const MAX_AMBIENT := 3
## Seconds between ambient thoughts (a random time in this range).
const AMBIENT_EVERY := Vector2(4.0, 8.0)
const AMBIENT_LIFE := 4.5
## Only villagers this close to the camera think out loud on their own.
const AMBIENT_REACH := 85.0
## The hand must hover this long over someone before they think.
const HOVER_DELAY := 0.5
const HOVER_LINGER := 1.2
const FADE := 0.25
const WRAP := 210.0
const FONT_SIZE := 15
## The head's height over the villager's feet (children are shorter).
const HEAD := 2.25
const PAPER := Color(0.95, 0.92, 0.85)
const INK := Color(0.16, 0.12, 0.14)

static var current: ThoughtBubbles

var bubbles: Array[Bubble] = []
## Thoughts on or off (the option).
var enabled := true

var _rng := RandomNumberGenerator.new()
var _ambient_in := 3.0
var _hovered: Villager
var _hover_for := 0.0
var _frame: Texture2D
var _tail: Texture2D


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	_rng.randomize()
	# Drawn while paused too, so the bubbles stay over their heads as the
	# view moves; they don't age or come and go meanwhile.
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	enabled = bool(Settings.get_value("thoughts"))
	_frame = Assets.texture_or_null(Assets.THOUGHT_BUBBLE)
	_tail = Assets.texture_or_null(Assets.THOUGHT_TAIL)


func _process(delta: float) -> void:
	if not get_tree().paused:
		step(delta)
	queue_redraw()


## Advances the bubbles by [param dt]: ages them, keeps the hovered one
## open and now and then has someone on screen think.
func step(dt: float) -> void:
	if not enabled:
		bubbles.clear()
		return
	_follow_hand(dt)
	for b in bubbles.duplicate():
		b.age += dt
		if not is_instance_valid(b.villager) or not b.villager.is_alive() or b.villager.indoors:
			bubbles.erase(b)
			continue
		if not b.pinned and b.age >= b.life:
			bubbles.erase(b)
			continue
		# A pinned thought changes with what they're doing.
		if b.pinned:
			var now := thought_of(b.villager, _rng)
			if now.key != b.key:
				b.key = now.key
				b.text = now.text
	_ambient_in -= dt
	if _ambient_in <= 0.0:
		_ambient_in = _rng.randf_range(AMBIENT_EVERY.x, AMBIENT_EVERY.y)
		_think_someone()


## Shows what [param v] is thinking for [param seconds] (or while pinned).
func show_thought(v: Villager, seconds := AMBIENT_LIFE, pinned := false) -> Bubble:
	var b := bubble_of(v)
	if b == null:
		b = Bubble.new()
		b.villager = v
		bubbles.append(b)
		var t := thought_of(v, _rng)
		b.key = t.key
		b.text = t.text
	b.life = maxf(b.age + seconds, b.life)
	b.pinned = pinned
	return b


## Shows [param text] over [param v] for [param seconds]: something said
## to the god (a petition), not one of their own thoughts.
func show_text(v: Villager, text: String, seconds: float) -> Bubble:
	var b := bubble_of(v)
	if b == null:
		b = Bubble.new()
		b.villager = v
		bubbles.append(b)
	b.key = "petition"
	b.text = text
	b.life = maxf(b.age + seconds, b.life)
	return b


func bubble_of(v: Villager) -> Bubble:
	for b in bubbles:
		if b.villager == v:
			return b
	return null


func _follow_hand(dt: float) -> void:
	var hand := get_tree().get_first_node_in_group("god_hand")
	if hand == null:
		return  # No hand in this world (tests drive hover themselves).
	var target: Villager = null
	var hovered: Variant = hand.get("hover_target")
	if is_instance_valid(hovered) and hovered is Villager:
		target = hovered
	hover(target, dt)


## The hand is over [param v] (or nothing): after HOVER_DELAY they think,
## until the hand moves off.
func hover(v: Villager, dt: float) -> void:
	if v != _hovered:
		if _hovered and is_instance_valid(_hovered):
			var old := bubble_of(_hovered)
			if old and old.pinned:
				old.pinned = false
				old.life = old.age + HOVER_LINGER
		_hovered = v
		_hover_for = 0.0
	if v == null or not v.is_alive():
		return
	_hover_for += dt
	if _hover_for >= HOVER_DELAY:
		show_thought(v, HOVER_LINGER, true)


func _think_someone() -> void:
	var ambient := 0
	for b in bubbles:
		if not b.pinned:
			ambient += 1
	if ambient >= MAX_AMBIENT:
		return
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null:
		return
	var screen := get_viewport_rect().size
	var choices: Array[Villager] = []
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.indoors or bubble_of(v) or not v.visible:
			continue
		var head := v.global_position + Vector3.UP * HEAD
		if camera.global_position.distance_to(head) > AMBIENT_REACH or camera.is_position_behind(head):
			continue
		var at := camera.unproject_position(head)
		if at.x < 60.0 or at.y < 80.0 or at.x > screen.x - 60.0 or at.y > screen.y - 120.0:
			continue
		choices.append(v)
	if not choices.is_empty():
		show_thought(choices[_rng.randi() % choices.size()])


# --- What they think -----------------------------------------------------

## What [param v] is thinking: {key, text}. The first that fits, in order
## of how much it is on their mind.
static func thought_of(v: Villager, rng: RandomNumberGenerator = null) -> Dictionary:
	var key := _key_of(v)
	var fill := ""
	var site := site_of(v)
	if key == "building" and site:
		fill = BuildingDefs.display_name(site.kind).to_lower()
	elif key == "mourning":
		fill = v.bereaved[-1] if not v.bereaved.is_empty() else "them"
	elif key == "enemy":
		var foe := Friendship.nearest_enemy(v, Balance.MUTTER_REACH)
		fill = foe.villager_name if foe else "them"
	elif key == "friend":
		var friend := v.walking_friend()
		fill = friend.villager_name if friend else "them"
	return {"key": key, "text": Quips.thought(key, fill, rng)}


## The building site [param v] works on, or null: none, or it's gone (a
## builder carrying back to the store after their site burned).
static func site_of(v: Villager) -> ConstructionSite:
	if not is_instance_valid(v.work_target):
		return null
	return v.work_target as ConstructionSite


static func _key_of(v: Villager) -> String:
	var good := v.settlement != null and v.settlement.good
	if v.is_held:
		return "held"
	if v.burning:
		return "burning"
	if v.state == Villager.State.ROUTINE and v.routine == Villager.Routine.PETITION:
		return "petition"
	if v.state == Villager.State.TORMENTED:
		return "tormented"
	if v.state == Villager.State.IMPRISONED:
		if v.labouring:
			return "labour"
		var jail: Prison = v.pen as Prison if is_instance_valid(v.pen) else null
		return "prisoner_own" if jail and jail.is_own(v) else "prisoner"
	if v.state == Villager.State.FIGHTING:
		return "fighting" if v.in_bout else "waiting_ring"
	if v.undead:
		return "undead"
	if v.health == Villager.Health.SICK:
		return "sick"
	if v.broken:
		return "broken"
	if v.state == Villager.State.RIOTING:
		return "rioting"
	if v.state == Villager.State.MOURNING:
		return "mourning"
	if v.prophet:
		return "prophet"
	if v.missionary:
		return "missionary"
	if v.settler:
		return "settler"
	if v.spy_for:
		return "spy_nervous" if v.suspicion > 0.6 else "spy"
	if v.state == Villager.State.DEED:
		match v.deed:
			Villager.Deed.CUFF:
				return "deed_cuff"
			Villager.Deed.BUTCHER:
				return "deed_butcher"
			Villager.Deed.ARSON:
				return "deed_arson"
			Villager.Deed.KIDNAP:
				return "deed_kidnap"
	if v.champion:
		return "dread" if v.is_dread() else "champion"
	# The titled think about it now and then (a third of the time).
	if v.title_key in ["thrown", "plague", "last", "pit"] and (v.get_instance_id() / 7 + Time.get_ticks_msec() / 9000) % 3 == 0:
		return "title_" + v.title_key
	if v.zealot:
		return "zealot"
	if v.is_devout() and not good and v.fear > 0.3:
		return "devout"
	if v.fear > 0.6 and not good:
		return "terrified"
	if v.smarting > 0.0 and not good:
		return "smarting"
	if v.state == Villager.State.FIREFIGHTING:
		return "firefighting"
	if v.aboard:
		return "aboard"
	if v.waiting_for_boat():
		return "boat_wait"
	match v.leisure:
		Villager.Leisure.PERFORM:
			return "perform"
		Villager.Leisure.WATCH:
			if v.gathering and v.gathering.kind == VillageLife.Gathering.Kind.SPECTACLE:
				return "watch_bout" if is_instance_valid(v.gathering.source) and v.gathering.source is Arena else "watch_pit"
			return "watch"
		Villager.Leisure.PLAY:
			return "play"
		Villager.Leisure.EXPLORE:
			return "explore"
		Villager.Leisure.SIT:
			return "doorstep"
	if v.state == Villager.State.ROUTINE:
		match v.routine:
			Villager.Routine.WELL:
				return "well"
			Villager.Routine.DAZED:
				return "dazed"
			Villager.Routine.ARRIVE:
				return "arrive"
		return "meal"
	if v.hunger >= 1.0:
		return "hungry"
	if v.despair > 0.6:
		return "despair"
	# Feuds and friendships (roadmap 80), some of the time.
	var turn := (v.get_instance_id() / 5 + Time.get_ticks_msec() / 7000) % 2 == 0
	if turn and not v.enemies.is_empty() and Friendship.nearest_enemy(v, Balance.MUTTER_REACH):
		return "enemy"
	if turn and v.walking_friend():
		return "friend"
	if v.carrying != "" and v.job != Jobs.Job.BUILDER:
		return "carrying"
	if v.is_child and v.apprentice_to:
		return "apprentice"
	# A master can't help thinking about it, some of the time.
	if v.is_master() and int(float(v.trade_time.get(v.job, 0.0)) / 20.0) % 3 == 0:
		return "master"
	match v.job:
		Jobs.Job.BUILDER:
			return "building" if site_of(v) else "carrying"
		Jobs.Job.WOODCUTTER:
			return "woodcutter"
		Jobs.Job.QUARRIER:
			return "quarrier"
		Jobs.Job.FARMER:
			return "farmer"
		Jobs.Job.FISHER:
			return "fisher"
		Jobs.Job.SOLDIER:
			return "soldier"
		Jobs.Job.WORSHIPPER:
			return "worshipper"
		Jobs.Job.CELEBRANT:
			return "celebrant"
		Jobs.Job.MORTICIAN:
			return "mortician"
		Jobs.Job.JAILER:
			return "jailer"
		Jobs.Job.MASON:
			return "mason"
		Jobs.Job.GRAVEDIGGER:
			return "gravedigger"
		Jobs.Job.BOATWRIGHT:
			return "boatwright"
		Jobs.Job.HUNTER:
			return "hunter"
		Jobs.Job.FORAGER:
			return "forager"
		Jobs.Job.HEALER:
			return "healer"
	if good:
		return "hopeful" if v.hope > 0.65 else "good"
	if v.is_child:
		return "child"
	if v.is_elder():
		return "elder"
	return "idle"


# --- Drawing -------------------------------------------------------------

func _draw() -> void:
	if bubbles.is_empty():
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var font := get_theme_default_font()
	for b in bubbles:
		if not is_instance_valid(b.villager):
			continue
		var head := b.villager.global_position + Vector3.UP * (HEAD * (0.65 if b.villager.is_child else 1.0))
		if camera.is_position_behind(head):
			continue
		var at := camera.unproject_position(head)
		var alpha := clampf(b.age / FADE, 0.0, 1.0)
		if not b.pinned:
			alpha = minf(alpha, clampf((b.life - b.age) / FADE, 0.0, 1.0))
		if alpha <= 0.0:
			continue
		var pop := 0.85 + 0.15 * clampf(b.age / FADE, 0.0, 1.0)
		_draw_bubble(font, b.text, at, alpha, pop)


func _draw_bubble(font: Font, text: String, head: Vector2, alpha: float, pop: float) -> void:
	var size := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, WRAP, FONT_SIZE)
	var pad := Vector2(16.0, 11.0)
	var box := Vector2(maxf(size.x, 40.0), size.y) + pad * 2.0
	box *= pop
	# The bubble sits up and to the right of the head, trailing down to it.
	var centre := head + Vector2(box.x * 0.3, -box.y * 0.5 - 34.0)
	var rect := Rect2(centre - box * 0.5, box)
	var paper := Color(PAPER, alpha * 0.96)
	var ink := Color(INK, alpha)
	# The trail of little thought-puffs, smallest at the head.
	for k: int in 3:
		var t := (k + 1) / 4.0
		var p := head.lerp(Vector2(centre.x - box.x * 0.18, rect.end.y), t) + Vector2(0.0, -4.0)
		var r := (3.2 + 2.8 * k) * pop
		if _tail:
			draw_texture_rect(_tail, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, alpha))
		else:
			draw_circle(p, r + 1.6, ink)
			draw_circle(p, r, paper)
	if _frame:
		draw_texture_rect(_frame, rect.grow(10.0), false, Color(1, 1, 1, alpha))
	else:
		_draw_cloud(rect, paper, ink)
	draw_multiline_string(font, rect.position + Vector2(pad.x * pop, pad.y * pop + font.get_ascent(FONT_SIZE)), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - pad.x * 2.0 * pop, FONT_SIZE, -1, ink)


## A lumpy cloud round [param rect]: puffs along its edge, an ink rim and
## the paper inside.
func _draw_cloud(rect: Rect2, paper: Color, ink: Color) -> void:
	var puffs: Array[Vector3] = []  # x, y, radius
	var r := minf(rect.size.y * 0.42, 18.0)
	var across := maxi(2, ceili(rect.size.x / (r * 1.35)))
	for k: int in across + 1:
		var x := rect.position.x + rect.size.x * k / float(across)
		var wobble := 1.0 + 0.12 * sin(k * 2.7 + rect.position.x * 0.01)
		puffs.append(Vector3(x, rect.position.y + r * 0.25, r * wobble))
		puffs.append(Vector3(x, rect.end.y - r * 0.25, r * (2.0 - wobble)))
	puffs.append(Vector3(rect.position.x - r * 0.2, rect.get_center().y, r))
	puffs.append(Vector3(rect.end.x + r * 0.2, rect.get_center().y, r))
	for p in puffs:
		draw_circle(Vector2(p.x, p.y), p.z + 2.0, ink)
	draw_rect(rect.grow(-1.0), ink)
	for p in puffs:
		draw_circle(Vector2(p.x, p.y), p.z, paper)
	draw_rect(rect.grow(-3.0), paper)
