class_name GodHand
extends Node3D
## The physical (left mouse) hand. Hovers over whatever is under the cursor,
## grabs and throws things, and drags the land to move the camera. Over the
## sky it can grab the sky itself and drag the sun or moon round, and the
## time of day with it (see DayNight).
## Double-clicking the ground flies the camera there. A villager set down
## gently takes the job of whatever they land next to.

enum Mode { HOVER, HOLDING, DRAGGING_LAND, HOLDING_SKY }

const GRAB_MASK := 2 | 4  # props and villagers
## How much hand movement history is used to work out a throw, in seconds.
const THROW_WINDOW := 0.1
## Clouds are grabbed by their middle: this share of their radius.
const CLOUD_GRAB_CORE := 0.6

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


func _ready() -> void:
	add_to_group("god_hand")
	_model = HandModel.new()
	add_child(_model)
	_shadow = _make_shadow()
	add_child(_shadow)
	_pointer_fx = Effects.hand_pointer()
	_pointer_fx.top_level = true
	add_child(_pointer_fx)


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
	Sound.play(&"grab", held.global_position)
	mode = Mode.HOLDING


func release() -> void:
	if held and is_instance_valid(held):
		var velocity := throw_velocity(estimate_velocity(_history))
		if velocity != Vector3.ZERO:
			Sound.play(&"throw", held.global_position, linear_to_db(clampf(velocity.length() / 25.0, 0.3, 1.0)))
			held.release(velocity)
		else:
			Sound.play(&"drop", pointer)
			var villager := held as Villager
			if villager and villager.is_alive():
				Jobs.assign_from_drop(villager, pointer, pointer_on_water)
			held.drop_at(pointer)
	held = null
	mode = Mode.HOVER


func _process(delta: float) -> void:
	if god_camera == null:
		return
	var mouse := get_viewport().get_mouse_position()
	var hit := god_camera.pick_ground(mouse)
	pointer_in_sky = hit.is_empty()
	if not hit.is_empty():
		pointer = hit.position
		pointer_normal = hit.normal
		pointer_on_water = hit.water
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
	if pointer_in_sky or mode == Mode.HOLDING_SKY:
		# Reaching up into the sky: out along the view, beyond the land.
		var cam := god_camera.camera
		goal = cam.global_position + ray * god_camera.distance * 1.6
	global_position = global_position.lerp(goal, 1.0 - exp(-30.0 * delta))
	rotation = Vector3(0.0, deg_to_rad(god_camera.yaw), 0.0)
	scale = Vector3.ONE * hand_scale
	_model.set_curl(curl)
	_shadow.visible = not (pointer_in_sky or mode == Mode.HOLDING_SKY)
	_update_shadow()
	_update_pointer(delta)


func _physics_process(delta: float) -> void:
	_physics_time += delta
	var hp := hold_point()
	_history.append(Vector4(hp.x, hp.y, hp.z, _physics_time))
	while _history.size() > 2 and _physics_time - _history[0].w > THROW_WINDOW:
		_history.pop_front()
	if held:
		if is_instance_valid(held):
			held.follow(hp)
		else:
			held = null
			mode = Mode.HOVER


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("hand_primary"):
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
		if target:
			grab(target)
		elif not god_camera.pick_ground(mouse).is_empty():
			god_camera.begin_land_drag(pointer)
			mode = Mode.DRAGGING_LAND
		elif DayNight.current:
			DayNight.current.begin_drag(god_camera.camera.project_ray_normal(mouse))
			mode = Mode.HOLDING_SKY
	elif event.is_action_released("hand_primary"):
		match mode:
			Mode.HOLDING:
				release()
			Mode.DRAGGING_LAND:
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
	_pointer_fx.global_transform = Transform3D(_shadow.global_transform.basis.orthonormalized().scaled(Vector3.ONE * hand_scale * 0.85), pointer + pointer_normal * 0.12)
	var ring := _pointer_fx.get_node_or_null("Ring") as MeshInstance3D
	if ring and ring.material_override is ShaderMaterial:
		(ring.material_override as ShaderMaterial).set_shader_parameter(&"active", _pointer_active)
	var sparks := _pointer_fx.get_node_or_null("Sparks") as CPUParticles3D
	if sparks:
		sparks.speed_scale = 1.0 + _pointer_active
