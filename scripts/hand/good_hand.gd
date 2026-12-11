class_name GoodHand
extends Node3D
## The good god's own hand: soft, pale and plump, a right hand with a gold
## ring and a pressed white cuff. It waits out of sight in the sky and
## comes down to each place where its god works a miracle (a cure, a
## blessing, a shield, rain, a new house, a prophet), spreads its fingers
## over it, then rises away. The evil hand can swat it while it's down
## ([method swat]): its god loses belief and its village flinches.
##
## The effects themselves happen when the god works them ([GoodGod]); the
## hand shows where. If an artist's model exists in the Assets.GOOD_HAND
## slot it is shown instead (AGENTS.md, WI-48).

enum State { AWAY, DESCEND, WORK, RISE }

const SKIN := Color(0.93, 0.82, 0.72)
const NAIL := Color(0.98, 0.9, 0.86)
const GOLD := Color(1.0, 0.82, 0.38)
const CUFF := Color(0.95, 0.93, 0.86)

## Where it waits, above the point it is going to, and how high over the
## point it hovers to work.
const SKY_HEIGHT := 45.0
const HOVER_HEIGHT := 5.5
const DESCEND_TIME := 0.7
const WORK_TIME := 0.8
const RISE_TIME := 0.8
## At most this many places wait their turn; older ones are dropped.
const QUEUE_MAX := 3
## How near the pointer (in metres at the hand) counts as on it, to swat.
const SWAT_RADIUS := 3.5
## The placeholder is built at the god hand's size and shown larger, so it
## reads from the god's camera.
const PLACEHOLDER_SCALE := 1.5

var god: GoodGod
var state := State.AWAY
## 0 closed and relaxed, 1 fingers spread over the work.
var spread := 0.0
var swatted := false

var _queue: Array[Vector3] = []
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _time := 0.0
var _spin := 0.0
var _custom: Node3D
var _anim: AnimationPlayer
var _fingers: Array[Node3D] = []
var _finger_yaw := PackedFloat32Array()
var _knuckles: Array[Node3D] = []


func _ready() -> void:
	add_to_group("good_hands")
	top_level = true
	_custom = Assets.instance_or_null(Assets.GOOD_HAND)
	if _custom:
		add_child(_custom)
		_anim = _custom.find_child("AnimationPlayer", true, false) as AnimationPlayer
	else:
		_build_placeholder()
		scale = Vector3.ONE * PLACEHOLDER_SCALE
	visible = false


## Sends the hand to [param point] to work there, after any it is already
## going to.
func touch(point: Vector3) -> void:
	if state == State.AWAY:
		_go_to(point)
		return
	_queue.append(point)
	while _queue.size() > QUEUE_MAX:
		_queue.pop_front()


## Whether the hand is down where the evil hand can reach it.
func is_down() -> bool:
	return state == State.DESCEND or state == State.WORK


## The evil hand slaps it away. Its god loses belief, and the good village's
## people near where it worked are startled (which builds awe of the evil
## god where its influence reaches). Returns whether it was there to swat.
func swat() -> bool:
	if not is_down():
		return false
	swatted = true
	_queue.clear()
	var at := global_position
	_start(State.RISE, at, at + Vector3(randf_range(-6.0, 6.0), SKY_HEIGHT, randf_range(-6.0, 6.0)), RISE_TIME * 0.6)
	_spin = 1.0
	Sound.play(&"slap", at)
	if god and is_instance_valid(god.settlement):
		god.settlement.spend_belief(minf(god.settlement.belief, Balance.GOOD_HAND_SWAT_BELIEF))
		Events.terrify(at - Vector3.UP * HOVER_HEIGHT, Balance.GOOD_HAND_SWAT_FEAR, Balance.GOOD_HAND_SWAT_RADIUS)
		Events.say(Quips.good_hand_swatted(god.settlement.village_name))
	return true


## The good hand under [param screen_pos] as seen by [param camera], if one
## is down there to be swatted.
static func under_pointer(tree: SceneTree, camera: Camera3D, screen_pos: Vector2) -> GoodHand:
	if camera == null:
		return null
	var best: GoodHand = null
	var best_d := INF
	for node in tree.get_nodes_in_group("good_hands"):
		var hand := node as GoodHand
		if hand == null or not hand.is_down() or camera.is_position_behind(hand.global_position):
			continue
		var centre := camera.unproject_position(hand.global_position)
		var edge := camera.unproject_position(hand.global_position + camera.global_transform.basis.x * SWAT_RADIUS)
		var d := centre.distance_to(screen_pos)
		if d <= centre.distance_to(edge) and d < best_d:
			best = hand
			best_d = d
	return best


func _go_to(point: Vector3) -> void:
	swatted = false
	var above := point + Vector3.UP * HOVER_HEIGHT
	_start(State.DESCEND, above + Vector3(0.0, SKY_HEIGHT, 0.0), above, DESCEND_TIME)
	# Fingers towards the work, from the far side, as if reaching in.
	var away := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
	rotation = Vector3(0.0, atan2(away.x, away.z), 0.0)


func _start(next: State, from: Vector3, to: Vector3, _duration: float) -> void:
	state = next
	_from = from
	_to = to
	_time = 0.0
	global_position = from
	visible = true


func _process(delta: float) -> void:
	step(delta)


func step(dt: float) -> void:
	if state == State.AWAY:
		return
	_time += dt
	match state:
		State.DESCEND:
			var t := clampf(_time / DESCEND_TIME, 0.0, 1.0)
			global_position = _from.lerp(_to, 1.0 - pow(1.0 - t, 3.0))
			spread = t * 0.4
			if t >= 1.0:
				_start(State.WORK, _to, _to, WORK_TIME)
		State.WORK:
			var t := clampf(_time / WORK_TIME, 0.0, 1.0)
			global_position = _to + Vector3.UP * sin(t * PI) * -0.6
			spread = 0.4 + sin(t * PI) * 0.6
			if t >= 1.0:
				_start(State.RISE, _to, _to + Vector3.UP * SKY_HEIGHT, RISE_TIME)
		State.RISE:
			var length := RISE_TIME * (0.6 if swatted else 1.0)
			var t := clampf(_time / length, 0.0, 1.0)
			global_position = _from.lerp(_to, t * t)
			spread = maxf(spread - dt * 2.0, 0.0)
			if _spin > 0.0:
				rotation.z += dt * 9.0
				_spin -= dt
			if t >= 1.0:
				_spin = 0.0
				rotation.z = 0.0
				if _queue.is_empty():
					state = State.AWAY
					visible = false
				else:
					_go_to(_queue.pop_front())
	_pose()


func _pose() -> void:
	if _anim:
		# The artist's hand: "spread" scrubbed from relaxed (0 s) to spread
		# (1 s), like the god hand's "curl".
		if _anim.has_animation("spread"):
			if _anim.current_animation != "spread":
				_anim.play("spread")
				_anim.pause()
			_anim.seek(spread, true)
		return
	for k: int in _fingers.size():
		_fingers[k].rotation.y = _finger_yaw[k] * spread
	for knuckle in _knuckles:
		knuckle.rotation.x = deg_to_rad(-35.0) * (1.0 - spread)


# --- The placeholder ----------------------------------------------------

func _build_placeholder() -> void:
	var skin := _material(SKIN, 0.6)
	var nail := _material(NAIL, 0.3)
	var gold := _material(GOLD, 0.25, 0.7)
	gold.emission_enabled = true
	gold.emission = GOLD
	gold.emission_energy_multiplier = 0.4
	var cuff := _material(CUFF, 0.8)
	# A plump palm, palm down, fingers along -Z, thumb on -X (a right hand).
	var palm := MeshInstance3D.new()
	var palm_mesh := SphereMesh.new()
	palm_mesh.radius = 1.0
	palm_mesh.height = 2.0
	palm.mesh = palm_mesh
	palm.scale = Vector3(0.95, 0.32, 1.0)
	palm.material_override = skin
	add_child(palm)
	# The wrist, and a long, pressed white sleeve rising steeply back up
	# into the sky it came from.
	var up := Vector3(0.0, cos(deg_to_rad(28.0)), sin(deg_to_rad(28.0)))
	var wrist := MeshInstance3D.new()
	var wrist_mesh := CylinderMesh.new()
	wrist_mesh.top_radius = 0.5
	wrist_mesh.bottom_radius = 0.55
	wrist_mesh.height = 1.4
	wrist.mesh = wrist_mesh
	wrist.material_override = skin
	wrist.rotation_degrees.x = 28.0
	wrist.position = Vector3(0.0, 0.1, 0.85) + up * 0.6
	add_child(wrist)
	var sleeve := MeshInstance3D.new()
	var sleeve_mesh := CylinderMesh.new()
	sleeve_mesh.top_radius = 1.05
	sleeve_mesh.bottom_radius = 0.68
	sleeve_mesh.height = 7.0
	sleeve.mesh = sleeve_mesh
	sleeve.material_override = cuff
	sleeve.rotation_degrees.x = 28.0
	sleeve.position = Vector3(0.0, 0.1, 0.85) + up * 4.6
	add_child(sleeve)
	var hem := MeshInstance3D.new()
	var hem_mesh := TorusMesh.new()
	hem_mesh.inner_radius = 0.62
	hem_mesh.outer_radius = 0.8
	hem.mesh = hem_mesh
	hem.material_override = gold
	hem.rotation_degrees.x = 28.0
	hem.position = Vector3(0.0, 0.1, 0.85) + up * 1.15
	add_child(hem)
	# Index, middle, ring and little fingers, from the thumb side (-X).
	var fingers := [[-0.55, 1.05, 0.2, -14.0], [-0.18, 1.15, 0.21, -4.0], [0.2, 1.08, 0.2, 6.0], [0.55, 0.85, 0.18, 16.0]]
	for k: int in fingers.size():
		var f: Array = fingers[k]
		var root := Node3D.new()
		root.position = Vector3(f[0], 0.0, -0.8)
		add_child(root)
		_fingers.append(root)
		_finger_yaw.append(deg_to_rad(f[3]))
		var knuckle := _segment(root, f[1], f[2], skin, nail)
		_knuckles.append(knuckle)
		if k == 2:
			# The ring.
			var ring := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = f[2] * 0.95
			torus.outer_radius = f[2] * 1.35
			ring.mesh = torus
			ring.material_override = gold
			ring.rotation_degrees.x = 90.0
			ring.position = Vector3(0.0, 0.0, -0.3)
			knuckle.add_child(ring)
	var thumb := Node3D.new()
	thumb.position = Vector3(-0.85, -0.05, -0.1)
	thumb.rotation_degrees.y = 45.0
	add_child(thumb)
	_fingers.append(thumb)
	_finger_yaw.append(deg_to_rad(25.0))
	_knuckles.append(_segment(thumb, 0.8, 0.22, skin, nail))


## A plump finger along -Z from its pivot, with a pale nail at the tip.
## Returns the pivot.
func _segment(parent: Node3D, length: float, radius: float, skin: Material, nail: Material) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = length + radius * 2.0
	var mesh := MeshInstance3D.new()
	mesh.mesh = capsule
	mesh.material_override = skin
	mesh.rotation_degrees.x = -90.0
	mesh.position = Vector3(0.0, 0.0, -length * 0.5)
	pivot.add_child(mesh)
	var tip := MeshInstance3D.new()
	var tip_mesh := SphereMesh.new()
	tip_mesh.radius = radius * 0.7
	tip_mesh.height = radius * 0.5
	tip.mesh = tip_mesh
	tip.material_override = nail
	tip.position = Vector3(0.0, radius * 0.55, -length - radius * 0.3)
	pivot.add_child(tip)
	return pivot


func _material(color: Color, roughness: float, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m
