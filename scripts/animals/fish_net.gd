class_name FishNet
extends Grabbable
## A shoal scooped out of the sea by the hand (roadmap 79): a sagging net
## bulging with fish. Set down or thrown, it lands as food: in a village's
## reach it goes into that village's store; out in the wilds the fish flop
## about and are wasted; back in the sea they swim off. See the design,
## roadmap 79.

## Bible: net cord and silver fish.
const CORD := Color(0.62, 0.52, 0.36)
const SILVER := Color(0.72, 0.78, 0.82)

var food := 30
var _landed_for := 0.0
var _visual: Node3D


func _ready() -> void:
	super()
	add_to_group("fish_nets")
	mass = 60.0
	hold_offset = 0.2
	var shape := SphereShape3D.new()
	shape.radius = 0.7
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = -0.7
	add_child(collision)
	_visual = make_visual()
	add_child(_visual)


## Set down gently: it lands where it is.
func drop_at(point: Vector3) -> void:
	is_held = false
	global_position = point + Vector3.UP * 0.8
	land(point)


func _physics_process(delta: float) -> void:
	super(delta)
	if is_held or is_queued_for_deletion():
		return
	# Thrown: it lands once it comes to rest, or hits the water.
	if global_position.y < Terrain.SEA_LEVEL or (linear_velocity.length() < 0.6 and _since_release > 0.4):
		_landed_for += delta
		if _landed_for > 0.2 or global_position.y < Terrain.SEA_LEVEL:
			land(global_position)


## The catch lands at [param point]: into a village's store, back into the
## sea, or wasted on the ground.
func land(point: Vector3) -> void:
	if is_queued_for_deletion():
		return
	var village := _village_at(point)
	if point.y < Terrain.SEA_LEVEL - 0.2:
		Sound.play(&"splash", point)
		Events.say(Quips.fish_back_to_sea())
	elif village:
		village.add_resource("food", food)
		Sound.play(&"deliver", point)
		Settlement.tell(village, Quips.fish_from_the_sky(food))
		Events.terrify(point, 0.05, 14.0)
	else:
		Sound.play(&"drop", point)
		Events.say(Quips.fish_wasted())
	queue_free()


func _village_at(point: Vector3) -> Settlement:
	var rival := Settlement.hostile_at(get_tree(), point)
	if rival:
		return rival
	if Settlement.player and is_instance_valid(Settlement.player) and Settlement.player.in_influence(point):
		return Settlement.player
	return null


## The artist's net (origin at the top, where the fist grips it), or a
## placeholder: a bulging sack of cord with fish tails sticking out.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.FISH_NET)
	if custom:
		var anim := custom.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if anim and anim.has_animation(&"writhe"):
			anim.get_animation(&"writhe").loop_mode = Animation.LOOP_LINEAR
			anim.play(&"writhe")
		return custom
	var root := Node3D.new()
	var sack := SphereMesh.new()
	sack.radius = 0.75
	sack.height = 1.3
	VillageStyle._add(root, sack, Vector3(0.0, -0.8, 0.0), VillageStyle.material(CORD))
	var tail := BoxMesh.new()
	tail.size = Vector3(0.06, 0.28, 0.16)
	var silver := VillageStyle.material(SILVER)
	for k: int in 9:
		var a := k * TAU / 9.0
		var piece := VillageStyle._add(root, tail, Vector3(cos(a) * 0.68, -0.8 + sin(k * 1.7) * 0.4, sin(a) * 0.68), silver)
		piece.rotation = Vector3(0.4 * sin(k), -a, 0.5)
	var knot := CylinderMesh.new()
	knot.top_radius = 0.05
	knot.bottom_radius = 0.12
	knot.height = 0.3
	VillageStyle._add(root, knot, Vector3(0.0, -0.1, 0.0), VillageStyle.material(CORD))
	return root
