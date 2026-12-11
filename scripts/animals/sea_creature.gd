class_name SeaCreature
extends Node3D
## A whale or a dolphin (roadmap 51): it swims the deep water round the
## island, never the shallows. Dolphins go in pods, just under the surface,
## and leap clear of it now and then; a whale surfaces for a while, blowing,
## sometimes breaches, then dives deep and is gone for half a minute. Both
## flee a storm and the god's hand, and anything frightening nearby. They
## are scenery to look at, not to grab, and aren't saved. See the design's
## "Wildlife".

enum Kind { WHALE, DOLPHIN }
enum Phase { SWIM, LEAP, SURFACE, BREACH, DIVE, DEEP }

## Bible: whale and dolphin greys.
const WHALE_SKIN := Color(0.23, 0.26, 0.32)
const DOLPHIN_SKIN := Color(0.48, 0.52, 0.59)
const BELLY := Color(0.78, 0.80, 0.82)

var kind := Kind.DOLPHIN
var terrain: Terrain
## The pod's leader, for a dolphin that follows one; it keeps
## [member pod_offset] (in the leader's frame) from it.
var leader: SeaCreature
var pod_offset := Vector3.ZERO
var phase := Phase.SWIM
## Heading (radians about Y; 0 is −Z).
var heading := 0.0
## Seconds left fleeing.
var fleeing := 0.0

var _rng := RandomNumberGenerator.new()
var _timer := 0.0
var _phase_time := 0.0
var _depth := 0.0
var _pitch := 0.0
var _roll := 0.0
var _turn := 0.0
var _visual: Node3D
var _anim: AnimationPlayer
var _tail: Node3D
var _swim_phase := 0.0


func _ready() -> void:
	add_to_group("sea_creatures")
	_rng.seed = get_instance_id()
	_build_visual()
	_depth = rest_depth()
	_timer = _rng.randf_range(2.0, 6.0) if kind == Kind.DOLPHIN else _rng.randf_range(8.0, 20.0)
	phase = Phase.SWIM if kind == Kind.DOLPHIN else Phase.SURFACE


func is_whale() -> bool:
	return kind == Kind.WHALE


## How deep the water must be for it to swim there.
func min_depth() -> float:
	return 9.0 if is_whale() else 3.0


## How deep its back rides while swimming.
func rest_depth() -> float:
	return -1.5 if is_whale() else -0.55


func speed() -> float:
	var base := 2.6 if is_whale() else 6.5
	return base * (1.8 if fleeing > 0.0 else 1.0)


## Whether it can be seen above the water: a leaping dolphin, a whale's
## back while surfaced, or a whale breaching.
func is_showing() -> bool:
	return global_position.y > -0.8


## Swims away from [param point] for a while: a dolphin leaps, a whale
## dives.
func flee_from(point: Vector3) -> void:
	var away := Vector2(global_position.x - point.x, global_position.z - point.z)
	if away.length() > 0.1:
		heading = atan2(-away.x, -away.y)
	fleeing = 8.0
	if is_whale():
		if phase == Phase.SURFACE or phase == Phase.SWIM:
			_begin(Phase.DIVE)
	elif phase == Phase.SWIM and leader == null:
		_begin(Phase.LEAP)


func _process(delta: float) -> void:
	step(delta)


## Advances it by [param dt] seconds.
func step(dt: float) -> void:
	fleeing = maxf(fleeing - dt, 0.0)
	_swim_phase += dt * (3.0 if is_whale() else 9.0) * (1.5 if fleeing > 0.0 else 1.0)
	_steer(dt)
	var dir := Vector3(-sin(heading), 0.0, -cos(heading))
	var at := global_position + dir * speed() * dt
	_phase_time += dt
	_timer -= dt
	match phase:
		Phase.SWIM:
			_depth = lerpf(_depth, rest_depth(), 1.0 - exp(-2.0 * dt))
			_pitch = lerpf(_pitch, 0.0, 1.0 - exp(-3.0 * dt))
			if _timer <= 0.0:
				_begin(Phase.LEAP if not is_whale() else Phase.SURFACE)
		Phase.LEAP:
			# A dolphin's arc: 1.1 s, 1.6 m clear of the water.
			var k := _phase_time / 1.1
			_depth = rest_depth() + sin(clampf(k, 0.0, 1.0) * PI) * 2.3
			_pitch = lerpf(0.7, -0.8, clampf(k, 0.0, 1.0))
			if k >= 1.0:
				_splash(0.5)
				_begin(Phase.SWIM)
		Phase.SURFACE:
			_depth = lerpf(_depth, rest_depth(), 1.0 - exp(-1.5 * dt))
			_pitch = lerpf(_pitch, sin(_swim_phase * 0.3) * 0.04, 1.0 - exp(-2.0 * dt))
			if fmod(_phase_time, 6.0) < dt and _phase_time > 1.0:
				blow()
			if _timer <= 0.0:
				_begin(Phase.BREACH if _rng.randf() < 0.25 and fleeing <= 0.0 else Phase.DIVE)
		Phase.BREACH:
			# A whale throws itself half out of the sea and falls back on
			# its side: 3.2 s.
			var k := _phase_time / 3.2
			_depth = rest_depth() + sin(clampf(k, 0.0, 1.0) * PI) * 7.0
			_pitch = lerpf(1.1, -0.3, clampf(k, 0.0, 1.0))
			_roll = sin(clampf(k, 0.0, 1.0) * PI) * 1.2
			at = global_position + dir * speed() * 0.3 * dt
			if k >= 1.0:
				_roll = 0.0
				_splash(2.8)
				_begin(Phase.SURFACE)
				_timer = _rng.randf_range(4.0, 8.0)
		Phase.DIVE:
			# Down, flukes last: 4 s.
			var k := _phase_time / 4.0
			_pitch = lerpf(_pitch, -0.7, 1.0 - exp(-2.0 * dt))
			_depth = lerpf(rest_depth(), -11.0, clampf(k, 0.0, 1.0))
			if k >= 1.0:
				_begin(Phase.DEEP)
		Phase.DEEP:
			_pitch = lerpf(_pitch, 0.0, 1.0 - exp(-1.0 * dt))
			_depth = -11.0
			if _timer <= 0.0 and fleeing <= 0.0:
				_begin(Phase.SURFACE)
				_depth = -6.0
	if leader and is_instance_valid(leader):
		at = _follow(dt)
	global_position = Vector3(at.x, _depth, at.z)
	_turn = lerpf(_turn, 0.0, 1.0 - exp(-4.0 * dt))
	rotation = Vector3(_pitch, heading, _roll + _turn * 0.4)
	_animate()


func _begin(next: Phase) -> void:
	phase = next
	_phase_time = 0.0
	match next:
		Phase.SWIM:
			_timer = _rng.randf_range(3.0, 7.0)
		Phase.LEAP:
			_splash(0.4)
		Phase.SURFACE:
			_timer = _rng.randf_range(14.0, 22.0)
		Phase.DEEP:
			_timer = _rng.randf_range(25.0, 40.0)


## A follower keeps its place in the pod, leaping when its leader does
## (a beat later).
func _follow(dt: float) -> Vector3:
	var basis := Basis(Vector3.UP, leader.heading)
	var want := leader.global_position + basis * pod_offset
	var to := Vector3(want.x - global_position.x, 0.0, want.z - global_position.z)
	if to.length() > 0.2:
		var goal_heading := atan2(-to.x, -to.z)
		heading = lerp_angle(heading, goal_heading, 1.0 - exp(-3.0 * dt))
	# Faster the further behind, so the pod stays a pod.
	var pace := clampf(to.length() / 1.5, 0.4, 2.4)
	if leader.phase == Phase.LEAP and phase == Phase.SWIM and leader._phase_time > 0.15 * (1.0 + pod_offset.length() * 0.1):
		_begin(Phase.LEAP)
	if leader.fleeing > fleeing:
		fleeing = leader.fleeing
	var at := global_position + Vector3(-sin(heading), 0.0, -cos(heading)) * speed() * pace * dt
	if not _deep_enough(at, 0.6) or to.length() > 10.0:
		at = global_position.lerp(Vector3(want.x, global_position.y, want.z), 1.0 - exp(-1.5 * dt))
	return at


## Wanders, turning away from the shallows, the edge of the world, the hand
## and storms.
func _steer(dt: float) -> void:
	if leader and is_instance_valid(leader):
		return
	var turn := _rng.randf_range(-0.25, 0.25) * dt
	var dir := Vector3(-sin(heading), 0.0, -cos(heading))
	var look := global_position + dir * (22.0 if is_whale() else 14.0)
	if not _deep_enough(look, 1.0):
		# Try turning either way for deeper water ahead.
		for t: float in [0.5, -0.5, 1.0, -1.0, 1.6, -1.6, PI]:
			var h := heading + t
			var p := global_position + Vector3(-sin(h), 0.0, -cos(h)) * (22.0 if is_whale() else 14.0)
			if _deep_enough(p, 1.0):
				turn = signf(t) * minf(absf(t), 1.4 * dt)
				break
	heading = wrapf(heading + turn, -PI, PI)
	_turn = turn / maxf(dt, 0.001)
	if fleeing > 0.0:
		return
	var hand: GodHand = get_tree().get_first_node_in_group("god_hand") as GodHand
	if hand and hand.pointer_on_water and _flat(hand.pointer, global_position) < Balance.SEA_SHY_RADIUS:
		flee_from(hand.pointer)
		return
	for node in get_tree().get_nodes_in_group("clouds"):
		var cloud := node as Cloud
		if cloud and cloud.kind == Cloud.Kind.STORM and _flat(cloud.global_position, global_position) < cloud.radius + Balance.SEA_STORM_MARGIN:
			flee_from(cloud.global_position)
			return


## Whether the sea at [param p] is deep enough to swim, by
## [param margin] times its usual need.
func _deep_enough(p: Vector3, margin: float) -> bool:
	if terrain == null:
		return true
	if not terrain.is_inside(p.x, p.z):
		return false
	var edge := terrain.half_extent - 8.0
	if absf(p.x) > edge or absf(p.z) > edge:
		return false
	return terrain.height_at(p.x, p.z) < -min_depth() * margin


## A whale's spout: a column of mist from its blowhole and a blowing hiss.
func blow() -> void:
	var hole := global_position + global_transform.basis * Vector3(0.0, 1.4, -3.5)
	hole.y = maxf(hole.y, 0.3)
	Effects.whale_spout(get_parent(), hole)
	Sound.play(&"whale_blow", hole)


func _splash(size: float) -> void:
	var at := Vector3(global_position.x, 0.05, global_position.z)
	Effects.sea_splash(get_parent(), at, size)
	if size > 1.0:
		Sound.play(&"splash", at, 2.0, 0.08, 0.55)
	else:
		Sound.play(&"splash", at, -10.0, 0.15, 1.3)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- Look ---------------------------------------------------------------

## The artist's model (one clip, `swim`, looping), or a placeholder: a
## long rounded body with a pale belly, a fin on the back and flukes.
func _build_visual() -> void:
	var custom := Assets.instance_or_null(Assets.WHALE if is_whale() else Assets.DOLPHIN)
	if custom:
		_visual = custom
		add_child(custom)
		_anim = custom.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if _anim and _anim.has_animation(&"swim"):
			_anim.play(&"swim")
		return
	_visual = Node3D.new()
	add_child(_visual)
	var size := 13.0 if is_whale() else 2.2
	var girth := size * (0.13 if is_whale() else 0.12)
	var skin := VillageStyle.material(WHALE_SKIN if is_whale() else DOLPHIN_SKIN)
	var belly := VillageStyle.material(BELLY)
	var body := CapsuleMesh.new()
	body.radius = girth
	body.height = size
	body.radial_segments = 12
	var b := VillageStyle._add(_visual, body, Vector3.ZERO, skin)
	b.rotation.x = PI * 0.5
	var under := CapsuleMesh.new()
	under.radius = girth * 0.85
	under.height = size * 0.8
	under.radial_segments = 10
	var u := VillageStyle._add(_visual, under, Vector3(0.0, -girth * 0.25, -size * 0.05), belly)
	u.rotation.x = PI * 0.5
	if not is_whale():
		var beak := CapsuleMesh.new()
		beak.radius = girth * 0.35
		beak.height = size * 0.25
		var k := VillageStyle._add(_visual, beak, Vector3(0.0, -girth * 0.2, -size * 0.52), skin)
		k.rotation.x = PI * 0.5
	var fin := PrismMesh.new()
	fin.size = Vector3(size * 0.12, size * (0.05 if is_whale() else 0.16), size * 0.02)
	var f := VillageStyle._add(_visual, fin, Vector3(0.0, girth + fin.size.y * 0.4, size * (0.12 if is_whale() else 0.02)), skin)
	f.rotation.y = PI * 0.5
	for x: float in [-1.0, 1.0]:
		var flipper := BoxMesh.new()
		flipper.size = Vector3(size * (0.22 if is_whale() else 0.14), girth * 0.12, size * 0.06)
		var p := VillageStyle._add(_visual, flipper, Vector3(x * girth * 1.2, -girth * 0.4, -size * 0.18), skin)
		p.rotation.z = x * 0.4
	_tail = Node3D.new()
	_tail.position = Vector3(0.0, 0.0, size * 0.48)
	_visual.add_child(_tail)
	var fluke := PrismMesh.new()
	fluke.size = Vector3(size * (0.34 if is_whale() else 0.3), size * 0.12, girth * 0.2)
	var t := VillageStyle._add(_tail, fluke, Vector3(0.0, 0.0, size * 0.05), skin)
	t.rotation.x = -PI * 0.5


func _animate() -> void:
	if _tail:
		_tail.rotation.x = sin(_swim_phase) * 0.35
