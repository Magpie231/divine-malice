class_name Cloud
extends Grabbable
## A cloud drifting over the island on the wind. The hand can take hold of
## one and drag it somewhere else; let go with a flick and it sails off
## before the wind takes it again. Rain clouds rain until they run dry,
## then turn into plain clouds. Storm clouds rain harder and throw down
## lightning of their own. The weather moves clouds (see Weather.step).

enum Kind { PLAIN, RAIN, STORM }

## Clouds have their own physics layer so thrown boulders pass through them.
const CLOUD_LAYER := 16
const ALTITUDE := 38.0
## A plain cloud lasts this long before it thins away (seconds).
const PLAIN_LIFETIME := 240.0
const FADE_TIME := 8.0
const CLOUD_SHADER := preload("res://shaders/cloud.gdshader")
## How much each kind darkens the ground under it (the terrain draws the
## shadow; see Terrain.set_cloud_shadows).
const SHADOW_DARKNESS := [0.3, 0.42, 0.58]

@export var kind := Kind.PLAIN
@export var radius := 14.0

## How much rain is left in it, 0 to 1.
var water := 0.0
## Its own drift on top of the wind, from being thrown. Decays.
var drift := Vector2.ZERO
var age := 0.0
## Counts down to the next lightning strike (storms only).
var strike_timer := 0.0

var _visual: Node3D
var _rain: Node3D
var _snowing := false
var _material: ShaderMaterial
var _tint := Color.WHITE
static var _soft_meshes := {}  # Mesh -> its softened copy
var _fading := false
## How dark the cloud's shadow on the ground is, 0 to 1 (fades with it).
var shadow_strength := 0.0
## Thins the cloud when the camera is close above it, so it doesn't hide
## the ground the player is looking at. Set by the weather.
var view_alpha := 1.0
## The curtain of rain hanging under it while it rains.
var _curtain: MeshInstance3D


func _ready() -> void:
	super()
	idle_when_still = false
	remove_from_group("grabbable")  # Found by the hand's own cloud check.
	add_to_group("clouds")
	collision_layer = CLOUD_LAYER
	collision_mask = 0
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	gravity_scale = 0.0
	contact_monitor = false
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 8.0
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)
	_material = ShaderMaterial.new()
	_material.shader = CLOUD_SHADER
	_build_visual()
	set_kind(kind)


## Turns the cloud into [param new_kind], refilling it with rain if it rains.
func set_kind(new_kind: Kind) -> void:
	kind = new_kind
	if kind != Kind.PLAIN:
		water = 1.0
	if _material:
		_set_tint(color_of(kind))
	_update_rain()


func is_raining() -> bool:
	return kind != Kind.PLAIN and water > 0.0 and not _fading


## How hard it is raining at [param point] under this cloud, 0 to 1.
func rain_at(point: Vector3) -> float:
	if not is_raining():
		return 0.0
	var d := Vector2(point.x - global_position.x, point.z - global_position.z).length()
	if d > radius:
		return 0.0
	var strength := 1.0 if kind == Kind.STORM else 0.8
	return strength * clampf(1.6 - d / radius * 1.2, 0.0, 1.0)


## A random point on the ground under the cloud, for lightning.
func random_point_below(rng: RandomNumberGenerator) -> Vector2:
	var a := rng.randf() * TAU
	var r := sqrt(rng.randf()) * radius * 0.8
	return Vector2(global_position.x + cos(a) * r, global_position.z + sin(a) * r)


static func color_of(cloud_kind: Kind) -> Color:
	match cloud_kind:
		Kind.RAIN:
			return Color(0.45, 0.46, 0.50, 0.8)
		Kind.STORM:
			return Color(0.19, 0.19, 0.24, 0.88)
	return Color(0.70, 0.70, 0.70, 0.7)


## Advances the cloud by [param dt] on [param wind]. Returns false when it
## has thinned away and should be removed. Called by the weather.
func advance(dt: float, wind: Vector2, evaporation: float) -> bool:
	age += dt
	if not is_held:
		var v := wind + drift
		global_position += Vector3(v.x, 0.0, v.y) * dt
		drift = drift.lerp(Vector2.ZERO, 1.0 - exp(-dt / 6.0))
	if kind != Kind.PLAIN:
		var drain := (1.0 / 60.0 if kind == Kind.STORM else 1.0 / 90.0) * evaporation
		water = maxf(0.0, water - drain * dt)
		if water <= 0.0:
			set_kind(Kind.PLAIN)
			age = PLAIN_LIFETIME * 0.5  # A spent cloud doesn't linger long.
		elif _rain and _snowing != (Weather.current != null and Weather.current.is_freezing()):
			_update_rain()  # Rain turns to snow as the frost bites, and back at the thaw.
	elif age * evaporation > PLAIN_LIFETIME and not _fading and not is_held:
		_fading = true
		age = 0.0
	var fade := maxf(0.0, 1.0 - age / FADE_TIME) if _fading else 1.0
	var tint := color_of(kind)
	tint.a *= view_alpha * fade
	_set_tint(tint)
	if _curtain and is_instance_valid(_curtain):
		(_curtain.material_override as ShaderMaterial).set_shader_parameter("fade", view_alpha * fade * clampf(water * 3.0, 0.0, 1.0))
	shadow_strength = SHADOW_DARKNESS[kind] * fade
	return not _fading or age < FADE_TIME


func _set_tint(tint: Color) -> void:
	if tint != _tint:
		_tint = tint
		_material.set_shader_parameter("tint", tint)


## The cloud's current colour and opacity.
func tint() -> Color:
	return _tint


# --- The hand -----------------------------------------------------------

func can_grab() -> bool:
	return not is_held and not _fading


func grab() -> void:
	is_held = true
	grabbed.emit()


## Keeps the cloud at its height, under the cursor rather than under the
## hand (which hovers near the ground).
func follow(point: Vector3) -> void:
	var target := Vector3(point.x, ALTITUDE, point.z)
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera:
		var mouse := get_viewport().get_mouse_position()
		var from := camera.project_ray_origin(mouse)
		var dir := camera.project_ray_normal(mouse)
		if absf(dir.y) > 0.01:
			var t := (ALTITUDE - from.y) / dir.y
			if t > 0.0:
				target = from + dir * t
	global_position = target


func release(velocity: Vector3) -> void:
	is_held = false
	released_by_hand = true
	drift = Vector2(velocity.x, velocity.z) * 0.5
	released.emit(velocity)


func drop_at(_point: Vector3) -> void:
	release(Vector3.ZERO)


func _physics_process(_delta: float) -> void:
	pass  # The weather moves clouds; no falling, no crushing.


func _update_processing() -> void:
	pass


func _build_visual() -> void:
	var custom := Assets.instance_or_null(Assets.CLOUD)
	if custom:
		custom.scale = Vector3.ONE * radius
		_visual = custom
		add_child(custom)
		var shells := custom.find_children("*", "MeshInstance3D", true, false)
		if custom is MeshInstance3D:
			shells.append(custom)
		for shell: MeshInstance3D in shells:
			shell.mesh = _softened(shell.mesh)
			_apply_shell(shell)
		return
	_visual = Node3D.new()
	add_child(_visual)
	var rng := RandomNumberGenerator.new()
	rng.seed = get_instance_id()
	# Puffs are squashed spheres (x, y, z radii). They are merged into one
	# outer shell: triangles hidden inside another puff are left out, so the
	# see-through cloud shows no seams where puffs overlap.
	var puffs_at: Array[Vector3] = []
	var puffs_r: Array[float] = []
	for k: int in 7:
		var a := k * TAU / 7.0 + rng.randf_range(-0.3, 0.3)
		var d := 0.0 if k == 0 else radius * rng.randf_range(0.35, 0.6)
		puffs_at.append(Vector3(cos(a) * d, rng.randf_range(-1.0, 2.5), sin(a) * d))
		puffs_r.append(radius * rng.randf_range(0.35, 0.55))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in puffs_at.size():
		var sphere := SphereMesh.new()
		sphere.radius = puffs_r[k]
		sphere.height = puffs_r[k] * 1.1
		sphere.radial_segments = 14
		sphere.rings = 7
		var arrays := sphere.get_mesh_arrays()
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for t: int in range(0, indices.size(), 3):
			var tri := [verts[indices[t]] + puffs_at[k], verts[indices[t + 1]] + puffs_at[k], verts[indices[t + 2]] + puffs_at[k]]
			var centre: Vector3 = (tri[0] + tri[1] + tri[2]) / 3.0
			var hidden := false
			for j: int in puffs_at.size():
				if j != k and _inside_puff(centre, puffs_at[j], puffs_r[j]):
					hidden = true
					break
			if not hidden:
				for v: Vector3 in tri:
					st.add_vertex(v)
	st.generate_normals()
	var mesh := st.commit()
	var puffs := MeshInstance3D.new()
	puffs.mesh = mesh
	_visual.add_child(puffs)
	_apply_shell(puffs)


## The cloud model with its faces' normals averaged, so that it shades as
## soft vapour rather than cut stone. Made once per mesh.
static func _softened(source: Mesh) -> Mesh:
	if source == null:
		return source
	if _soft_meshes.has(source):
		return _soft_meshes[source]
	var soft := ArrayMesh.new()
	for surface: int in source.get_surface_count():
		# Keep only the positions (the material is replaced anyway), so that
		# corners shared by several faces can be merged...
		var arrays := source.surface_get_arrays(surface)
		var bare := []
		bare.resize(Mesh.ARRAY_MAX)
		bare[Mesh.ARRAY_VERTEX] = arrays[Mesh.ARRAY_VERTEX]
		bare[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
		var st := SurfaceTool.new()
		st.create_from_arrays(bare)
		st.index()
		st.generate_normals()  # ...and share one normal.
		soft = st.commit(soft)
	_soft_meshes[source] = soft
	return soft


func _apply_shell(shell: MeshInstance3D) -> void:
	shell.material_override = _material
	# No hard shadow-map shadow: the terrain paints a soft graded one.
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _inside_puff(p: Vector3, centre: Vector3, r: float) -> bool:
	var q := p - centre
	return Vector3(q.x / r, q.y / (r * 0.55), q.z / r).length() < 0.98


func _update_rain() -> void:
	var raining := kind != Kind.PLAIN and water > 0.0
	var freezing := Weather.current != null and Weather.current.is_freezing()
	if _rain and (not raining or _snowing != freezing):
		_rain.queue_free()
		_rain = null
		if is_instance_valid(_curtain):
			_curtain.queue_free()
		_curtain = null
	if raining and _rain == null and is_inside_tree():
		# In a cold snap it falls as snow, silently.
		_snowing = freezing
		_rain = Effects.snow(radius, kind == Kind.STORM) if freezing else Effects.rain(radius, kind == Kind.STORM)
		_rain.position.y = -2.0
		add_child(_rain)
		_curtain = Effects.rain_curtain(radius, kind == Kind.STORM, freezing)
		add_child(_curtain)
		if not freezing:
			Sound.attach_loop(_rain, &"rain_loop", 3.0 if kind == Kind.STORM else 0.0)
