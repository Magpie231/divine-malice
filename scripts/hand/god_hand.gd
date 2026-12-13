class_name GodHand
extends Node3D
## The physical (left mouse) hand. Hovers over whatever is under the cursor,
## grabs and throws things, and drags the land to move the camera. Over the
## sky it can grab the sky itself and drag the sun or moon round, and the
## time of day with it (see DayNight).
## Double-clicking the ground flies the camera there. A villager set down
## gently takes the job of whatever they land next to.
## Gestures (roadmap 61, see Gestures): Z slaps whoever is under the hand,
## F flicks them (or a goat or a rock) across the ground, and G points.

enum Mode { HOVER, HOLDING, DRAGGING_LAND, HOLDING_SKY }

const GRAB_MASK := 2 | 4  # props and villagers
## How much hand movement history is used to work out a throw, in seconds.
const THROW_WINDOW := 0.1
## Clouds are grabbed by their middle: this share of their radius.
const CLOUD_GRAB_CORE := 0.6
## Holding the button gathers more of the same kind (Magpie's call): after
## this many seconds a reach opens round the pointer...
const GATHER_DELAY := 0.35
## ...this wide (metres)...
const GATHER_START := 1.5
## ...growing this fast (metres a second)...
const GATHER_RATE := 3.0
## ...to at most this wide...
const GATHER_MAX := 10.0
## ...and the hand holds at most this many things at once.
const GATHER_LIMIT := 12
## The reach only grows while the hand is nearly still (metres a second at
## scale 1), so a throw doesn't sweep things up on its way.
const GATHER_STILL := 2.5

@export var god_camera: GodCamera
@export var hover_height := 3.0
@export var hold_height := 7.0
@export var grab_radius := 3.0
@export var throw_scale := 1.4
@export var min_throw_speed := 4.0
@export var max_throw_speed := 70.0
## The hand's size is proportional to the zoom distance divided by this.
@export var scale_reference_distance := 38.0

var mode := Mode.HOVER
var held: Grabbable = null
## Things of the same kind as [member held] gathered up with it by holding
## the button (they hang round it in a cluster and go where it goes).
var gathered: Array[Grabbable] = []
## How far round the pointer the hand is gathering now (0 when it isn't).
var gather_radius := 0.0
var _hold_time := 0.0
var hover_target: Grabbable = null
## Point on the ground or sea under the cursor.
var pointer := Vector3.ZERO
var pointer_normal := Vector3.UP
## True when the pointer is on the sea rather than land.
var pointer_on_water := false
## True when the pointer is on the sky, with no ground under it.
var pointer_in_sky := false
var hand_scale := 1.0

var _history: Array[Vector4] = []  # xyz = hold point, w = physics time
var _physics_time := 0.0
var _model: HandModel
var _shadow: MeshInstance3D
## The sparkling mark on the ground where the hand points (Effects.hand_pointer).
var _pointer_fx: Node3D
var _pointer_active := 0.0
## A cool light behind the hand at night, lighting only the hand (its own
## render layer), so its edge stands out against dark roofs (the WI-56
## review; the approved night frame).
var _edge_light: OmniLight3D
var _edge_tagged := false
const EDGE_LAYER := 1 << 10
const EDGE_COLOR := Color(0.62, 0.74, 1.0)
const EDGE_ENERGY := 5.0
## How much the pointer's ring dims at full night, so it isn't the
## brightest thing on the island.
const POINTER_NIGHT_DIM := 0.65
## The gesture under way (or -1), how long it has run, where it is aimed,
## at whom, along which way, and whether its blow has landed yet.
var gesture := -1
var _gesture_time := 0.0
var _gesture_at := Vector3.ZERO
var _gesture_target: Grabbable = null
var _gesture_along := Vector3.FORWARD
var _gesture_struck := false
var _gesture_cooldown := 0.0

## Each gesture's length, and when in it the blow lands (seconds).
const GESTURE_TIMES := {
	Gestures.Kind.SLAP: [0.5, 0.22],
	Gestures.Kind.FLICK: [0.55, 0.3],
	Gestures.Kind.POINT: [1.0, 0.4],
}
const GESTURE_NAMES := {Gestures.Kind.SLAP: "slap", Gestures.Kind.FLICK: "flick", Gestures.Kind.POINT: "point"}


func _ready() -> void:
	add_to_group("god_hand")
	_model = HandModel.new()
	add_child(_model)
	_shadow = _make_shadow()
	add_child(_shadow)
	_pointer_fx = Effects.hand_pointer()
	_pointer_fx.top_level = true
	add_child(_pointer_fx)
	_edge_light = OmniLight3D.new()
	_edge_light.light_color = EDGE_COLOR
	_edge_light.light_cull_mask = EDGE_LAYER
	_edge_light.shadow_enabled = false
	_edge_light.top_level = true
	_edge_light.visible = false
	add_child(_edge_light)


## Estimates velocity from timestamped samples (xyz = position, w = time).
static func estimate_velocity(samples: Array[Vector4]) -> Vector3:
	if samples.size() < 2:
		return Vector3.ZERO
	var first := samples[0]
	var last := samples[samples.size() - 1]
	var dt := last.w - first.w
	if dt <= 0.0:
		return Vector3.ZERO
	return Vector3(last.x - first.x, last.y - first.y, last.z - first.z) / dt


## Shapes a raw hand velocity into the velocity a released object gets:
## slow releases are gentle drops, fast ones are thrown with a bit of arc.
func throw_velocity(hand_velocity: Vector3) -> Vector3:
	var v := hand_velocity * throw_scale
	var speed := v.length()
	if speed < min_throw_speed:
		return Vector3.ZERO
	v.y = maxf(v.y, 0.0) + speed * 0.25
	return v.limit_length(max_throw_speed)


func hold_point() -> Vector3:
	return global_position + Vector3.DOWN * 1.2 * hand_scale


func grab(target: Grabbable) -> void:
	if held and is_instance_valid(held) and held != target:
		release()  # Never lose track of something already in the hand.
	held = target
	held.grab()
	gathered.clear()
	gather_radius = 0.0
	_hold_time = 0.0
	Sound.play(&"grab", held.global_position)
	mode = Mode.HOLDING


## While the button stays down over the land, the hand's reach grows round
## the pointer and sweeps up everything of the same kind as what it holds
## (villagers with villagers, rocks with rocks, trees with trees, goats with
## goats), up to GATHER_LIMIT things. Returns how many it picked up now.
func gather(delta: float) -> int:
	if mode != Mode.HOLDING or held == null or not is_instance_valid(held) or held is Cloud:
		return 0
	if estimate_velocity(_history).length() > GATHER_STILL * hand_scale:
		return 0  # Moving (or about to throw): the reach holds where it is.
	_hold_time += delta
	if _hold_time < GATHER_DELAY or pointer_in_sky:
		return 0
	gather_radius = minf(GATHER_START + GATHER_RATE * (_hold_time - GATHER_DELAY), GATHER_MAX)
	var kind: Script = held.get_script()
	var picked := 0
	for node in get_tree().get_nodes_in_group("grabbable"):
		if 1 + gathered.size() >= GATHER_LIMIT:
			break
		var g := node as Grabbable
		if g == null or g == held or g.get_script() != kind or gathered.has(g) or not g.can_grab():
			continue
		if Vector2(g.global_position.x - pointer.x, g.global_position.z - pointer.z).length() > gather_radius:
			continue
		g.grab()
		gathered.append(g)
		picked += 1
	if picked > 0:
		Sound.play(&"grab", pointer, -6.0)
	return picked


## Where the [param k]th gathered thing hangs, relative to the hold point:
## a loose spiral round it, a little lower the further out.
func gather_offset(k: int) -> Vector3:
	var r := 1.1 * sqrt(k + 1.0)
	var a := k * 2.39996  # The golden angle, so none overlap.
	return Vector3(cos(a) * r, -0.15 * r, sin(a) * r)


func release() -> void:
	var velocity := throw_velocity(estimate_velocity(_history))
	if held and is_instance_valid(held):
		if velocity != Vector3.ZERO:
			Sound.play(&"throw", held.global_position, linear_to_db(clampf(velocity.length() / 25.0, 0.3, 1.0)))
			held.release(velocity)
		else:
			Sound.play(&"drop", pointer)
			_set_down(held, pointer)
	# The gathered go the same way: flung in a spray, or set down round the
	# pointer in the same loose spiral they hung in.
	for k: int in gathered.size():
		var g := gathered[k]
		if not is_instance_valid(g) or not g.is_held:
			continue
		if velocity != Vector3.ZERO:
			var spread := Vector3(randf_range(-1.0, 1.0), randf_range(0.0, 0.6), randf_range(-1.0, 1.0)) * velocity.length() * 0.08
			g.release(velocity * randf_range(0.88, 1.08) + spread)
		else:
			var o := gather_offset(k)
			_set_down(g, pointer + Vector3(o.x, 0.0, o.z))
	gathered.clear()
	gather_radius = 0.0
	_hold_time = 0.0
	held = null
	mode = Mode.HOVER


## Sets [param thing] down gently at [param point]; a villager takes the
## job of whatever they land by.
func _set_down(thing: Grabbable, point: Vector3) -> void:
	var villager := thing as Villager
	if villager and villager.is_alive():
		Jobs.assign_from_drop(villager, point, pointer_on_water)
	thing.drop_at(point)


func _process(delta: float) -> void:
	_gesture_cooldown = maxf(_gesture_cooldown - delta, 0.0)
	if god_camera == null:
		return
	var mouse := get_viewport().get_mouse_position()
	var hit := god_camera.pick_ground(mouse)
	pointer_in_sky = hit.is_empty()
	if not hit.is_empty():
		pointer = hit.position
		pointer_normal = hit.normal
		pointer_on_water = hit.water
	if mode != Mode.HOVER and not Input.is_action_pressed("hand_primary"):
		# The button came up where the hand never heard it (while paused, in
		# a menu, or with the window out of focus): let go, gently.
		_history.clear()
		let_go()
	hand_scale = clampf(god_camera.distance / scale_reference_distance, 0.4, 12.0)
	hover_target = _find_grabbable(mouse) if mode == Mode.HOVER else null
	var ray := god_camera.camera.project_ray_normal(mouse)
	if mode == Mode.HOLDING_SKY and DayNight.current:
		DayNight.current.drag_to(ray, delta)

	var lift := hover_height
	var curl := 0.35 if hover_target else 0.12
	match mode:
		Mode.HOLDING:
			lift = hold_height
			curl = 0.85
		Mode.DRAGGING_LAND:
			lift = 0.7
			curl = 0.55
		Mode.HOLDING_SKY:
			curl = 0.9
	var goal := pointer + Vector3.UP * lift * hand_scale
	if gesture >= 0:
		goal = _gesture_goal(delta)
	if pointer_in_sky or mode == Mode.HOLDING_SKY:
		# Reaching up into the sky: out along the view, beyond the land.
		var cam := god_camera.camera
		goal = cam.global_position + ray * god_camera.distance * 1.6
	global_position = global_position.lerp(goal, 1.0 - exp(-30.0 * delta))
	rotation = Vector3(0.0, deg_to_rad(god_camera.yaw), 0.0)
	scale = Vector3.ONE * hand_scale
	_model.set_curl(curl)
	if mode == Mode.HOLDING:
		gather(delta)
	_shadow.visible = not (pointer_in_sky or mode == Mode.HOLDING_SKY)
	_update_shadow()
	_update_pointer(delta)


func _physics_process(delta: float) -> void:
	_physics_time += delta
	var hp := hold_point()
	_history.append(Vector4(hp.x, hp.y, hp.z, _physics_time))
	while _history.size() > 2 and _physics_time - _history[0].w > THROW_WINDOW:
		_history.pop_front()
	if is_instance_valid(held):
		held.follow(hp)
	elif mode == Mode.HOLDING:
		# What the hand held is gone (burnt, eaten, exploded): a freed
		# object reads as null, so look at validity, not truth. Anything
		# gathered with it is set down.
		_history.clear()
		release()
	for k: int in range(gathered.size() - 1, -1, -1):
		var g := gathered[k]
		if not is_instance_valid(g) or g.is_queued_for_deletion() or not g.is_held:
			gathered.remove_at(k)
	for k: int in gathered.size():
		gathered[k].follow(hp + gather_offset(k) * clampf(hand_scale, 0.6, 2.5))


## Starts gesture [param kind] at the pointer, if the hand is free and
## rested. Returns whether it began.
func begin_gesture(kind: int) -> bool:
	if mode != Mode.HOVER or gesture >= 0 or _gesture_cooldown > 0.0 or pointer_in_sky:
		return false
	gesture = kind
	_gesture_time = 0.0
	_gesture_struck = false
	_gesture_at = pointer
	_gesture_target = null
	var reach := Balance.GESTURE_REACH * hand_scale
	match kind:
		Gestures.Kind.SLAP:
			_gesture_target = hover_target as Villager
			if _gesture_target == null:
				_gesture_target = Gestures.villager_near(get_tree(), pointer, reach)
		Gestures.Kind.FLICK:
			_gesture_target = hover_target if hover_target and not (hover_target is Cloud) else Gestures.villager_near(get_tree(), pointer, reach)
	if _gesture_target:
		_gesture_at = _gesture_target.global_position
	# The blow goes the way the hand is moving, or else away from the camera.
	var moving := estimate_velocity(_history)
	moving.y = 0.0
	if moving.length() > 3.0 * hand_scale:
		_gesture_along = moving.normalized()
	elif god_camera and god_camera.camera:
		_gesture_along = -god_camera.camera.global_basis.z
	_model.play_gesture(GESTURE_NAMES[kind], GESTURE_TIMES[kind][0])
	return true


## Where the hand goes during a gesture: up to wind up, down to strike.
func _gesture_goal(delta: float) -> Vector3:
	_gesture_time += delta
	var times: Array = GESTURE_TIMES[gesture]
	var t := _gesture_time / float(times[0])
	if _gesture_target and is_instance_valid(_gesture_target) and not _gesture_struck:
		_gesture_at = _gesture_target.global_position
	var lift := hover_height
	match gesture:
		Gestures.Kind.SLAP:
			# Raised, then brought down flat on them, then back.
			lift = lerpf(hover_height * 1.6, 0.5, smoothstep(0.25, 0.44, t)) if t < 0.5 else lerpf(0.5, hover_height, smoothstep(0.5, 1.0, t))
		Gestures.Kind.FLICK:
			lift = lerpf(hover_height, 0.7, smoothstep(0.0, 0.4, t)) if t < 0.6 else lerpf(0.7, hover_height, smoothstep(0.6, 1.0, t))
		Gestures.Kind.POINT:
			lift = hover_height * lerpf(1.0, 1.5, sin(clampf(t, 0.0, 1.0) * PI))
	if not _gesture_struck and _gesture_time >= float(times[1]):
		_gesture_struck = true
		_strike_gesture()
	if _gesture_time >= float(times[0]):
		gesture = -1
		_gesture_cooldown = Balance.GESTURE_COOLDOWN
	# The flat of the hand lands a little behind its fingertips' line.
	return _gesture_at - _gesture_along * 0.6 * hand_scale + Vector3.UP * lift * hand_scale


func _strike_gesture() -> void:
	var target := _gesture_target if is_instance_valid(_gesture_target) else null
	match gesture:
		Gestures.Kind.SLAP:
			if target is Villager:
				Gestures.slap(target, _gesture_along)
			else:
				Sound.play(&"smack", _gesture_at, -8.0)  # Slapping the dirt.
		Gestures.Kind.FLICK:
			if target:
				Gestures.flick(target, _gesture_along)
			else:
				Sound.play(&"flick", _gesture_at, -8.0)
		Gestures.Kind.POINT:
			Gestures.point(get_tree(), _gesture_at, Settlement.player)


func _unhandled_input(event: InputEvent) -> void:
	for action: String in ["gesture_slap", "gesture_flick", "gesture_point"]:
		if event.is_action_pressed(action):
			var kind: int = {"gesture_slap": Gestures.Kind.SLAP, "gesture_flick": Gestures.Kind.FLICK, "gesture_point": Gestures.Kind.POINT}[action]
			if begin_gesture(kind):
				get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("hand_primary") and gesture < 0:
		var button := event as InputEventMouseButton
		if button and button.double_click and mode == Mode.HOVER:
			god_camera.fly_to(pointer)
			return
		var mouse := get_viewport().get_mouse_position()
		# A good god's hand down working a miracle can be slapped away.
		var meddler := GoodHand.under_pointer(get_tree(), god_camera.camera, mouse)
		if meddler and meddler.swat():
			return
		var target := _find_grabbable(mouse)
		if target == null and pointer_on_water:
			# A shoal under the pointer comes up as a net of fish (roadmap 79).
			var shoal := FishShoal.at_point(get_tree(), pointer)
			if shoal:
				target = shoal.scoop()
		if target:
			grab(target)
		elif not god_camera.pick_ground(mouse).is_empty():
			god_camera.begin_land_drag(pointer)
			mode = Mode.DRAGGING_LAND
		elif DayNight.current:
			DayNight.current.begin_drag(god_camera.camera.project_ray_normal(mouse))
			mode = Mode.HOLDING_SKY
	elif event.is_action_released("hand_primary"):
		let_go()


## The button is up: throw or set down what the hand holds, or stop
## dragging the land or the sky.
func let_go() -> void:
	match mode:
		Mode.HOLDING:
			release()
		Mode.DRAGGING_LAND:
			if god_camera:
				god_camera.end_land_drag()
			mode = Mode.HOVER
		Mode.HOLDING_SKY:
			if DayNight.current:
				DayNight.current.end_drag()
			mode = Mode.HOVER


func _find_grabbable(screen_pos: Vector2) -> Grabbable:
	var cam := god_camera.camera
	var from := cam.project_ray_origin(screen_pos)
	var to := from + cam.project_ray_normal(screen_pos) * 5000.0
	var query := PhysicsRayQueryParameters3D.create(from, to, GRAB_MASK)
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if not result.is_empty() and result.collider is Grabbable and result.collider.can_grab():
		return result.collider
	# Forgiving fallback: the nearest grabbable close to the pointer.
	var best: Grabbable = null
	var best_d := grab_radius * hand_scale
	for node in get_tree().get_nodes_in_group("grabbable"):
		var g := node as Grabbable
		if g == null or not g.can_grab():
			continue
		var d := Vector2(g.global_position.x - pointer.x, g.global_position.z - pointer.z).length()
		if d < best_d:
			best = g
			best_d = d
	if best:
		return best
	# Nothing to grab on the ground: a cloud, if the pointer is over its
	# thick middle. Its thin edges let the land be dragged beneath it.
	var sky := PhysicsRayQueryParameters3D.create(from, to, Cloud.CLOUD_LAYER)
	var cloud_hit := get_world_3d().direct_space_state.intersect_ray(sky)
	if not cloud_hit.is_empty() and cloud_hit.collider is Cloud and cloud_hit.collider.can_grab():
		var cloud := cloud_hit.collider as Cloud
		var p: Vector3 = cloud_hit.position
		if Vector2(p.x - cloud.global_position.x, p.z - cloud.global_position.z).length() <= cloud.radius * CLOUD_GRAB_CORE:
			return cloud
	return null


func _make_shadow() -> MeshInstance3D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.05, 0.0, 0.05, 0.55))
	gradient.set_color(1, Color(0.05, 0.0, 0.05, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = texture
	var quad := QuadMesh.new()
	quad.size = Vector2(4.0, 4.0)
	quad.orientation = PlaneMesh.FACE_Y
	var shadow := MeshInstance3D.new()
	shadow.mesh = quad
	shadow.material_override = material
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.top_level = true
	return shadow


func _update_shadow() -> void:
	var n := pointer_normal
	var basis_x := n.cross(Vector3.FORWARD).normalized()
	if basis_x.length_squared() < 0.01:
		basis_x = Vector3.RIGHT
	var basis_z := basis_x.cross(n).normalized()
	var s := hand_scale * (1.3 if mode == Mode.HOLDING else 1.0)
	_shadow.global_transform = Transform3D(Basis(basis_x * s, n * s, basis_z * s), pointer + n * 0.25)


## The hand's cool edge at night: a light behind it as the camera sees it,
## and a little above, that touches nothing but the hand.
func _update_edge_light(dark: float) -> void:
	if _edge_light == null or _model == null:
		return
	_edge_light.visible = dark > 0.05 and _model.visible
	if not _edge_light.visible:
		return
	if not _edge_tagged:
		# The hand's own meshes, once: not whatever it later holds.
		for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
			mesh.layers |= EDGE_LAYER
			_edge_tagged = true
	var camera := get_viewport().get_camera_3d()
	var at := _model.global_position
	var away := (at - camera.global_position).normalized() if camera else Vector3.FORWARD
	_edge_light.global_position = at + (away * 3.0 + Vector3.UP * 1.5) * hand_scale
	_edge_light.omni_range = 9.0 * hand_scale
	_edge_light.light_energy = EDGE_ENERGY * dark


## Keeps the sparkling mark on the ground under the cursor, flat on the
## slope, sized with the zoom, and bright when the hand is over something it
## can grab or is holding something (it shows where that would land).
func _update_pointer(delta: float) -> void:
	if _pointer_fx == null:
		return
	_pointer_fx.visible = _shadow.visible
	if not _pointer_fx.visible:
		return
	var goal := 1.0 if hover_target != null or mode == Mode.HOLDING else 0.0
	_pointer_active = move_toward(_pointer_active, goal, delta * 5.0)
	# The ring (about 1.1 m across at scale 1) opens out to show the reach
	# while the hand gathers.
	var ring_scale := maxf(hand_scale * 0.85, gather_radius / 1.1)
	_pointer_fx.global_transform = Transform3D(_shadow.global_transform.basis.orthonormalized().scaled(Vector3.ONE * ring_scale), pointer + pointer_normal * 0.12)
	var ring := _pointer_fx.get_node_or_null("Ring") as MeshInstance3D
	var dark := DayNight.current.darkness() if DayNight.current else 0.0
	if ring and ring.material_override is ShaderMaterial:
		(ring.material_override as ShaderMaterial).set_shader_parameter(&"active", _pointer_active)
		(ring.material_override as ShaderMaterial).set_shader_parameter(&"strength", 1.8 * (1.0 - POINTER_NIGHT_DIM * dark))
	_update_edge_light(dark)
	var sparks := _pointer_fx.get_node_or_null("Sparks") as CPUParticles3D
	if sparks:
		sparks.speed_scale = 1.0 + _pointer_active
