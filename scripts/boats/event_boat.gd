class_name EventBoat
extends Node3D
## A boat that comes to the island unbidden (roadmap 73, island events): a
## trader's canoe that puts in and waits, or a plague ship drifting ashore.
## It paddles (or drifts) from [member from] to [member to] over
## [member travel] seconds, then lies there. Lightning, a fireball,
## Hellfire or the Tidal Wave sinks it ([method strike]); IslandEvents
## decides what that means. Not a Boat: nobody boards it, the Fleet doesn't
## know it, and it isn't saved.

signal sunk

enum Kind { TRADER, PLAGUE }

## How long it takes to settle under the water once struck.
const SINK_TIME := 3.0
## Roughly how long it is, for blasts.
const LENGTH := 6.0

var kind := Kind.TRADER
var from := Vector3.ZERO
var to := Vector3.ZERO
var travel := 20.0
var time := 0.0
var is_sunk := false
## Sailing off again; it frees itself once it is out to sea.
var leaving := false
var _sink_time := 0.0
var _model: Node3D
var _bob := 0.0


static func create(boat_kind: Kind, start: Vector3, end: Vector3, seconds: float) -> EventBoat:
	var boat := EventBoat.new()
	boat.kind = boat_kind
	boat.from = Vector3(start.x, 0.0, start.z)
	boat.to = Vector3(end.x, 0.0, end.z)
	boat.travel = maxf(seconds, 0.1)
	boat.position = boat.from
	return boat


func _ready() -> void:
	add_to_group("event_boats")
	_model = make_visual(kind)
	add_child(_model)
	_bob = randf() * TAU
	_face()


func _physics_process(delta: float) -> void:
	step(delta)


## Moves it on by [param dt] seconds. Public so tests can drive it.
func step(dt: float) -> void:
	if is_sunk:
		_sink_time += dt
		var k := clampf(_sink_time / SINK_TIME, 0.0, 1.0)
		position.y = -2.2 * k
		rotation.z = 0.9 * k
		if _sink_time >= SINK_TIME:
			queue_free()
		return
	time += dt
	var k := clampf(time / travel, 0.0, 1.0)
	var p := from.lerp(to, k)
	_bob += dt * 1.7
	p.y = sin(_bob) * 0.12
	position = p
	rotation.z = sin(_bob * 0.8) * 0.04
	if leaving and k >= 1.0:
		queue_free()


## Whether it has come in to where it was going.
func arrived() -> bool:
	return time >= travel


## Puts out to sea again, to [param out_to], over [param seconds].
func sail_away(out_to: Vector3, seconds: float) -> void:
	from = Vector3(position.x, 0.0, position.z)
	to = Vector3(out_to.x, 0.0, out_to.z)
	travel = maxf(seconds, 0.1)
	time = 0.0
	leaving = true
	_face()


## A fireball, a bolt, Hellfire or the sea: down it goes.
func strike() -> void:
	if is_sunk:
		return
	is_sunk = true
	Sound.play(&"capsize", global_position)
	if get_parent():
		Effects.sea_splash(get_parent(), Vector3(global_position.x, 0.0, global_position.z), 2.0)
	sunk.emit()


## The Tidal Wave rolls it over.
func capsize() -> void:
	strike()


## Strikes every event boat within [param radius] of [param point].
static func blast(scene_tree: SceneTree, point: Vector3, radius: float) -> void:
	for node in scene_tree.get_nodes_in_group("event_boats"):
		var boat := node as EventBoat
		if boat == null or boat.is_sunk:
			continue
		var d := Vector2(boat.global_position.x - point.x, boat.global_position.z - point.z).length()
		if d <= radius + LENGTH * 0.4:
			boat.strike()


func _face() -> void:
	var dir := Vector3(to.x - from.x, 0.0, to.z - from.z)
	if dir.length() > 0.01:
		rotation.y = atan2(-dir.x, -dir.z)


# --- Look ---------------------------------------------------------------

## The artist's model, or a placeholder: a long dugout along Z with a
## mast; the trader's under a striped ochre sail and loaded with bundles
## and jars, the plague ship's dark, empty and flying a sickness-yellow rag.
static func make_visual(boat_kind: Kind) -> Node3D:
	var custom := Assets.instance_or_null(Assets.TRADER_CANOE if boat_kind == Kind.TRADER else Assets.PLAGUE_SHIP)
	if custom:
		return custom
	var plague := boat_kind == Kind.PLAGUE
	var root := Node3D.new()
	var hull := VillageStyle.material(Color(0.16, 0.13, 0.11) if plague else Color(0.34, 0.22, 0.13))
	var inside := VillageStyle.material(Color(0.10, 0.08, 0.07) if plague else Color(0.22, 0.14, 0.09))
	var pole := VillageStyle.material(Color(0.28, 0.24, 0.20) if plague else Color(0.45, 0.32, 0.19))
	var cloth := VillageStyle.material(Color(0.55, 0.60, 0.22) if plague else Color(0.78, 0.52, 0.22)).duplicate() as StandardMaterial3D
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var body := CapsuleMesh.new()
	body.radius = 0.7
	body.height = LENGTH
	var h := VillageStyle._add(root, body, Vector3(0.0, 0.05, 0.0), hull, Vector3(1.0, 0.55, 1.0))
	h.rotation.x = PI * 0.5
	h.name = "Hull"
	var hollow := BoxMesh.new()
	hollow.size = Vector3(0.9, 0.06, LENGTH * 0.78)
	VillageStyle._add(root, hollow, Vector3(0.0, 0.38, 0.0), inside)
	var mast := CylinderMesh.new()
	mast.top_radius = 0.06
	mast.bottom_radius = 0.08
	mast.height = 4.2
	VillageStyle._add(root, mast, Vector3(0.0, 2.3, -0.4), pole)
	if plague:
		# A torn rag hung from the masthead, and nobody at the paddles.
		var rag := QuadMesh.new()
		rag.size = Vector2(1.0, 1.4)
		var r := VillageStyle._add(root, rag, Vector3(0.5, 3.6, -0.4), cloth)
		r.rotation.y = PI * 0.5
		r.rotation.z = 0.25
		r.name = "Rag"
		var slump := BoxMesh.new()
		slump.size = Vector3(0.6, 0.35, 1.5)
		VillageStyle._add(root, slump, Vector3(0.1, 0.55, 1.4), VillageStyle.material(Color(0.42, 0.36, 0.30)))
	else:
		var sail := QuadMesh.new()
		sail.size = Vector2(2.6, 2.4)
		var s := VillageStyle._add(root, sail, Vector3(0.0, 2.7, -0.3), cloth)
		s.name = "Sail"
		var stripe := VillageStyle.material(Color(0.62, 0.16, 0.14)).duplicate() as StandardMaterial3D
		stripe.cull_mode = BaseMaterial3D.CULL_DISABLED
		for y: float in [2.1, 3.3]:
			var band := QuadMesh.new()
			band.size = Vector2(2.62, 0.3)
			VillageStyle._add(root, band, Vector3(0.0, y, -0.29), stripe)
		# The cargo: bundles, a jar or two.
		var bundle := VillageStyle.material(Color(0.70, 0.60, 0.42))
		var jar := VillageStyle.material(Color(0.16, 0.26, 0.56))
		for k: int in 4:
			var b := BoxMesh.new()
			b.size = Vector3(0.6, 0.45, 0.6)
			VillageStyle._add(root, b, Vector3(-0.1 + 0.1 * (k % 2), 0.6, 0.6 + k * 0.6), bundle)
		for z: float in [-1.6, 2.9]:
			var j := SphereMesh.new()
			j.radius = 0.28
			j.height = 0.6
			VillageStyle._add(root, j, Vector3(0.15, 0.65, z), jar)
	return root
