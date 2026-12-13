class_name Effects
## Visual effects: flames, explosions and lightning bolts. Each one checks
## its asset slot first (see AGENTS.md) and otherwise builds a placeholder
## from CPU particles and simple meshes, which work on every renderer.

const FLAME_COLOR := Color(1.0, 0.55, 0.15)
const SMOKE_COLOR := Color(0.18, 0.16, 0.18, 0.55)
const BOLT_COLOR := Color(0.75, 0.80, 1.0)
const RAIN_COLOR := Color(0.70, 0.75, 0.85, 0.45)
const SNOW_COLOR := Color(0.92, 0.94, 0.97, 0.85)
## The god's red, for sacrifices and rituals.
const SACRIFICE_COLOR := Color(0.95, 0.20, 0.30)
## Plague's sickly yellow-green, and the cold green of the risen dead.
const MIASMA_COLOR := Color(0.55, 0.60, 0.22, 0.35)
const RAISE_COLOR := Color(0.45, 0.85, 0.55)
## The good god's gold, for healing.
const BLESSING_COLOR := Color(1.0, 0.82, 0.38)
## A soul on its way to the god: pale, cold violet-white.
const SOUL_COLOR := Color(0.86, 0.80, 1.0)
## A soul nobody caught, rising away: grey.
const LOST_SOUL_COLOR := Color(0.62, 0.64, 0.68)


## Flames sized to [param extent] (metres), to add as a child of whatever
## is burning. Placed at the node's origin and rising from there.
static func flames(extent: Vector3) -> Node3D:
	var custom := Assets.instance_or_null(Assets.FX_FIRE)
	if custom:
		custom.scale = extent
		return custom
	var root := Node3D.new()
	root.name = "Flames"
	var footprint := maxf(extent.x, extent.z)
	var fire := CPUParticles3D.new()
	fire.amount = clampi(roundi(footprint * 6.0), 8, 48)
	fire.lifetime = 0.9
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fire.emission_box_extents = Vector3(extent.x * 0.4, extent.y * 0.3, extent.z * 0.4)
	fire.position.y = extent.y * 0.4
	fire.direction = Vector3.UP
	fire.spread = 15.0
	fire.gravity = Vector3(0.0, 4.0, 0.0)
	fire.initial_velocity_min = 1.0
	fire.initial_velocity_max = 2.5
	fire.scale_amount_min = 0.6
	fire.scale_amount_max = 1.4
	fire.scale_amount_curve = _shrink_curve()
	fire.color_ramp = _gradient([Color(1.0, 0.85, 0.35), FLAME_COLOR, Color(0.6, 0.1, 0.05, 0.0)])
	fire.mesh = _quad(clampf(footprint * 0.3, 0.6, 2.5), true)
	root.add_child(fire)
	var smoke := CPUParticles3D.new()
	smoke.amount = clampi(roundi(footprint * 2.0), 4, 16)
	smoke.lifetime = 3.0
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	smoke.emission_box_extents = Vector3(extent.x * 0.3, 0.2, extent.z * 0.3)
	smoke.position.y = extent.y * 0.9
	smoke.direction = Vector3.UP
	smoke.spread = 20.0
	smoke.gravity = Vector3(0.0, 1.5, 0.0)
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 2.0
	smoke.scale_amount_min = 1.0
	smoke.scale_amount_max = 2.0
	smoke.color_ramp = _gradient([SMOKE_COLOR, Color(SMOKE_COLOR, 0.0)])
	smoke.mesh = _quad(clampf(footprint * 0.5, 1.0, 4.0), false)
	root.add_child(smoke)
	return root


## Thin hearth smoke rising from a house's smoke hole at night, looping.
## Pale and unlit (it only rises after dark), so it reads as moonlit smoke
## against the dark ground.
## Starts off; the house turns it on with its lamp. Wind bends it (see
## House.drift_smoke).
static func chimney_smoke() -> Node3D:
	var smoke := CPUParticles3D.new()
	smoke.set_meta(&"fx", true)
	smoke.emitting = false
	smoke.amount = 14
	smoke.lifetime = 6.0
	smoke.local_coords = false
	smoke.direction = Vector3.UP
	smoke.spread = 12.0
	smoke.gravity = Vector3(0.0, 0.25, 0.0)
	smoke.initial_velocity_min = 0.6
	smoke.initial_velocity_max = 1.0
	smoke.damping_min = 0.1
	smoke.damping_max = 0.2
	smoke.angle_min = -180.0
	smoke.angle_max = 180.0
	smoke.scale_amount_min = 0.7
	smoke.scale_amount_max = 1.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.5))
	grow.add_point(Vector2(1.0, 2.4))
	smoke.scale_amount_curve = grow
	smoke.color_ramp = _gradient([Color(0.55, 0.38, 0.28, 0.0), Color(0.34, 0.34, 0.4, 0.45), Color(0.28, 0.29, 0.34, 0.25), Color(0.25, 0.26, 0.3, 0.0)])
	var quad := QuadMesh.new()
	quad.size = Vector2(1.2, 1.2)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = _soft_dot()
	quad.material = material
	smoke.mesh = quad
	return smoke


## A puff of steam where something hot met the sea. Frees itself.
static func steam(parent: Node, point: Vector3) -> Node3D:
	var puff := CPUParticles3D.new()
	puff.one_shot = true
	puff.explosiveness = 0.8
	puff.amount = 16
	puff.lifetime = 1.5
	puff.direction = Vector3.UP
	puff.spread = 30.0
	puff.gravity = Vector3(0.0, 2.0, 0.0)
	puff.initial_velocity_min = 2.0
	puff.initial_velocity_max = 4.0
	puff.scale_amount_min = 1.5
	puff.scale_amount_max = 3.0
	puff.color_ramp = _gradient([Color(0.9, 0.92, 0.95, 0.7), Color(0.9, 0.92, 0.95, 0.0)])
	puff.mesh = _quad(2.0, false)
	puff.emitting = true
	parent.add_child(puff)
	puff.global_position = point
	puff.get_tree().create_timer(2.0).timeout.connect(puff.queue_free)
	return puff


## Rain falling from a cloud of [param radius] metres, to add as a child of
## the cloud just below its base. Heavier from storm clouds.
static func rain(radius: float, heavy: bool) -> Node3D:
	var custom := Assets.instance_or_null(Assets.FX_RAIN)
	if custom:
		custom.scale = Vector3(radius, 1.0, radius)
		var streaks := custom.get_node_or_null("Drops") as CPUParticles3D
		if streaks:
			streaks.amount = clampi(roundi(radius * radius * (1.0 if heavy else 0.6)), 40, 320)
		return custom
	var drops := CPUParticles3D.new()
	drops.name = "Rain"
	drops.amount = clampi(roundi(radius * radius * (1.0 if heavy else 0.6)), 40, 400)
	drops.lifetime = 1.6
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	drops.emission_sphere_radius = radius * 0.8
	drops.direction = Vector3.DOWN
	drops.spread = 3.0
	drops.gravity = Vector3.ZERO
	drops.initial_velocity_min = 22.0
	drops.initial_velocity_max = 26.0
	drops.color = RAIN_COLOR
	var quad := QuadMesh.new()
	quad.size = Vector2(0.08, 1.8)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quad.material = material
	drops.mesh = quad
	drops.local_coords = false
	return drops


## Snow falling from a cloud of [param radius] metres in a cold snap, in
## place of its rain: slow, drifting flakes. Heavier from storm clouds.
## A curtain of rain (or snow) hanging under a cloud of [param radius], down
## to about the ground 36 m below (environment pass, roadmap 60), so a shower
## reads from across the island. Drawn by shaders/rain_curtain.gdshader with
## the artist's streaks (WI-71) if there are any.
static func rain_curtain(radius: float, heavy: bool, snowing: bool) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.7
	mesh.bottom_radius = radius * 0.85
	mesh.height = 36.0
	mesh.cap_top = false
	mesh.cap_bottom = false
	mesh.radial_segments = 20
	mesh.rings = 1
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/rain_curtain.gdshader")
	var tex := Assets.texture_or_null(Assets.RAIN_STREAKS_TEXTURE)
	if tex:
		material.set_shader_parameter("streaks", tex)
		material.set_shader_parameter("has_streaks", true)
	if snowing:
		material.set_shader_parameter("tint", Color(0.9, 0.92, 0.96, 0.2 if heavy else 0.14))
		material.set_shader_parameter("fall_speed", 0.35)
	else:
		material.set_shader_parameter("tint", Color(0.55, 0.6, 0.68, 0.3 if heavy else 0.2))
		material.set_shader_parameter("fall_speed", 2.2 if heavy else 1.6)
	var curtain := MeshInstance3D.new()
	curtain.name = "RainCurtain"
	curtain.mesh = mesh
	curtain.material_override = material
	curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	curtain.position.y = -18.0
	return curtain


static func snow(radius: float, heavy: bool) -> Node3D:
	var amount := clampi(roundi(radius * radius * (0.9 if heavy else 0.5)), 40, 280)
	var custom := Assets.instance_or_null(Assets.FX_SNOW)
	if custom:
		custom.scale = Vector3(radius, 1.0, radius)
		var emitter := custom.get_node_or_null("Flakes") as CPUParticles3D
		if emitter:
			emitter.amount = amount
		return custom
	var flakes := CPUParticles3D.new()
	flakes.name = "Snow"
	flakes.amount = amount
	flakes.lifetime = 9.0
	flakes.preprocess = 9.0
	flakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flakes.emission_sphere_radius = radius * 0.85
	flakes.direction = Vector3.DOWN
	flakes.spread = 25.0
	flakes.gravity = Vector3.ZERO
	flakes.initial_velocity_min = 3.4
	flakes.initial_velocity_max = 4.6
	# A slow wobble, so the flakes drift rather than fall.
	flakes.tangential_accel_min = -1.5
	flakes.tangential_accel_max = 1.5
	flakes.color = SNOW_COLOR
	var quad := QuadMesh.new()
	quad.size = Vector2(0.22, 0.22)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quad.material = material
	flakes.mesh = quad
	flakes.local_coords = false
	return flakes


## A black scorch mark on the ground where something burned down. Fades
## away over [param seconds].
static func scorch(parent: Node, point: Vector3, size: Vector2, seconds := 90.0) -> Node3D:
	var mark := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	mark.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.06, 0.05, 0.05, 0.85)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 1.0
	mark.material_override = material
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mark)
	mark.global_position = point + Vector3(0.0, 0.08, 0.0)
	var tween := mark.create_tween()
	tween.tween_interval(seconds * 0.6)
	tween.tween_property(material, "albedo_color:a", 0.0, seconds * 0.4)
	tween.tween_callback(mark.queue_free)
	return mark


## A round, soft-edged burn on the ground where a fireball or lightning
## struck, [param size] metres across, fading away over [param seconds].
static func blast_scorch(parent: Node, point: Vector3, size: float, seconds := 60.0) -> Node3D:
	var mark := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	mark.mesh = plane
	var material := StandardMaterial3D.new()
	var painted := Assets.texture_or_null(Assets.SCORCH_TEXTURE)
	material.albedo_texture = painted if painted else _soft_dot()
	material.albedo_color = Color(1, 1, 1, 1) if painted else Color(0.05, 0.035, 0.03, 0.9)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 1.0
	mark.material_override = material
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.rotation.y = randf() * TAU
	mark.set_meta(&"fx", true)
	parent.add_child(mark)
	mark.global_position = point + Vector3(0.0, 0.12, 0.0)
	var tween := mark.create_tween()
	# Laid on the ground itself, not where the blast was (a roof, a tree, a
	# body in the air), and draped over its slopes; again once a Hellfire
	# stone's crater has sunk under it.
	var terrain: Terrain = LandShaper.current.terrain if LandShaper.current else null
	if terrain:
		mark.global_position = Vector3(point.x, terrain.height_at(point.x, point.z), point.z)
		drape(mark, terrain, 0.1, 12)
		tween.tween_interval(Balance.LAND_CRATER_TIME + 0.3)
		tween.tween_callback(func() -> void: drape(mark, terrain, 0.1, 12))
	tween.tween_interval(seconds * 0.6)
	tween.tween_property(material, "albedo_color:a", 0.0, seconds * 0.4)
	tween.tween_callback(mark.queue_free)
	return mark


## A cloud of red-earth dust where a building came down, [param size]
## metres across. Frees itself.
static func dust(parent: Node, point: Vector3, size: float) -> Node3D:
	var puff := CPUParticles3D.new()
	puff.one_shot = true
	puff.explosiveness = 0.85
	puff.amount = clampi(roundi(size * 4.0), 12, 40)
	puff.lifetime = 3.5
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	puff.emission_box_extents = Vector3(size * 0.45, 0.8, size * 0.45)
	puff.direction = Vector3.UP
	puff.spread = 70.0
	puff.gravity = Vector3(0.0, 0.4, 0.0)
	puff.damping_min = 1.5
	puff.damping_max = 3.0
	puff.initial_velocity_min = 2.0
	puff.initial_velocity_max = 5.0
	puff.scale_amount_min = 2.0
	puff.scale_amount_max = 4.0
	puff.color_ramp = _gradient([Color(0.55, 0.38, 0.26, 0.75), Color(0.50, 0.40, 0.32, 0.0)])
	puff.mesh = _quad(2.5, false)
	puff.position = point + Vector3(0.0, 1.0, 0.0)
	puff.emitting = true
	parent.add_child(puff)
	puff.get_tree().create_timer(4.0).timeout.connect(puff.queue_free)
	return puff


## A blow landing on someone at [param point]: a short spray of red-earth
## grit and dust thrown off along [param along] (the way the blow drove
## them). Dry, not gory (bible). Frees itself.
static func blow(parent: Node, point: Vector3, along: Vector3) -> Node3D:
	var grit := CPUParticles3D.new()
	grit.one_shot = true
	grit.explosiveness = 0.95
	grit.amount = 10
	grit.lifetime = 0.55
	grit.local_coords = false
	grit.direction = (along + Vector3.UP * 0.6).normalized()
	grit.spread = 35.0
	grit.gravity = Vector3(0.0, -9.0, 0.0)
	grit.initial_velocity_min = 2.0
	grit.initial_velocity_max = 4.5
	grit.scale_amount_min = 0.5
	grit.scale_amount_max = 1.2
	grit.color_ramp = _gradient([Color(0.62, 0.42, 0.28, 0.9), Color(0.55, 0.45, 0.36, 0.0)])
	grit.mesh = _quad(0.22, false)
	grit.position = point
	grit.emitting = true
	parent.add_child(grit)
	grit.get_tree().create_timer(0.9).timeout.connect(grit.queue_free)
	return grit


## A bucket of water thrown on a fire: a splash of drops and a puff of
## steam. Frees itself.
static func splash(parent: Node, point: Vector3) -> Node3D:
	var custom := Assets.instance_or_null(Assets.FX_SPLASH)
	if custom:
		parent.add_child(custom)
		custom.global_position = point
		custom.get_tree().create_timer(1.6).timeout.connect(custom.queue_free)
		return custom
	var drops := CPUParticles3D.new()
	drops.one_shot = true
	drops.explosiveness = 0.9
	drops.amount = 18
	drops.lifetime = 0.8
	drops.direction = Vector3.UP
	drops.spread = 55.0
	drops.gravity = Vector3(0.0, -14.0, 0.0)
	drops.initial_velocity_min = 3.0
	drops.initial_velocity_max = 6.0
	drops.scale_amount_min = 0.15
	drops.scale_amount_max = 0.3
	drops.color_ramp = _gradient([Color(0.75, 0.85, 0.95, 0.9), Color(0.75, 0.85, 0.95, 0.0)])
	drops.mesh = _quad(0.8, false)
	drops.emitting = true
	parent.add_child(drops)
	drops.global_position = point
	steam(parent, point + Vector3(0.0, 0.5, 0.0))
	drops.get_tree().create_timer(1.6).timeout.connect(drops.queue_free)
	return drops


## Something breaking the sea's surface (a dolphin leaping, a whale
## falling back): a ring of white drops and spray, [param size] metres
## across or so. Frees itself.
## White water heaving and steam where an island breaks the surface or the
## sea closes over one (WI-77): the artist's surge, or a big sea splash
## with a puff of steam.
static func island_surge(parent: Node, point: Vector3, steaming := true) -> Node3D:
	var custom := Assets.instance_or_null(Assets.FX_ISLAND_SURGE)
	if custom:
		parent.add_child(custom)
		custom.global_position = point
		custom.get_tree().create_timer(2.5).timeout.connect(custom.queue_free)
		return custom
	var splash := sea_splash(parent, point, 2.3)
	if steaming:
		steam(parent, point)
	return splash


static func sea_splash(parent: Node, point: Vector3, size := 1.0) -> Node3D:
	var custom := Assets.instance_or_null(Assets.FX_SEA_SPLASH)
	if custom:
		custom.scale = Vector3.ONE * size
		parent.add_child(custom)
		custom.global_position = point
		custom.get_tree().create_timer(2.0).timeout.connect(custom.queue_free)
		return custom
	var drops := CPUParticles3D.new()
	drops.one_shot = true
	drops.explosiveness = 0.85
	drops.amount = int(clampf(10.0 * size, 8.0, 40.0))
	drops.lifetime = 0.6 + 0.25 * size
	drops.direction = Vector3.UP
	drops.spread = 40.0
	drops.gravity = Vector3(0.0, -12.0, 0.0)
	drops.initial_velocity_min = 2.5 + size
	drops.initial_velocity_max = 4.5 + size * 2.0
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	drops.emission_ring_axis = Vector3.UP
	drops.emission_ring_radius = 0.4 * size
	drops.emission_ring_inner_radius = 0.1 * size
	drops.emission_ring_height = 0.0
	drops.scale_amount_min = 0.25 * size
	drops.scale_amount_max = 0.5 * size
	drops.scale_amount_curve = _shrink_curve()
	drops.color_ramp = _gradient([Color(0.95, 0.97, 1.0, 0.95), Color(0.85, 0.9, 0.95, 0.0)])
	drops.mesh = _quad(0.9, false)
	drops.emitting = true
	parent.add_child(drops)
	drops.global_position = point
	drops.get_tree().create_timer(2.0).timeout.connect(drops.queue_free)
	return drops


## A whale's breath: a tall, pale column of mist blown up from the sea,
## drifting and thinning. Frees itself.
static func whale_spout(parent: Node, point: Vector3) -> Node3D:
	var custom := Assets.instance_or_null(Assets.FX_WHALE_SPOUT)
	if custom:
		parent.add_child(custom)
		custom.global_position = point
		custom.get_tree().create_timer(3.0).timeout.connect(custom.queue_free)
		return custom
	var mist := CPUParticles3D.new()
	mist.one_shot = true
	mist.explosiveness = 0.6
	mist.amount = 22
	mist.lifetime = 1.8
	mist.direction = Vector3.UP
	mist.spread = 9.0
	mist.gravity = Vector3(0.0, -2.5, 0.0)
	mist.damping_min = 2.0
	mist.damping_max = 3.0
	mist.initial_velocity_min = 7.0
	mist.initial_velocity_max = 10.0
	mist.scale_amount_min = 0.8
	mist.scale_amount_max = 1.6
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.4))
	grow.add_point(Vector2(1.0, 1.6))
	mist.scale_amount_curve = grow
	mist.color_ramp = _gradient([Color(0.95, 0.97, 1.0, 0.75), Color(0.85, 0.9, 0.95, 0.0)])
	mist.mesh = _quad(1.4, false)
	mist.emitting = true
	parent.add_child(mist)
	mist.global_position = point
	mist.get_tree().create_timer(3.0).timeout.connect(mist.queue_free)
	return mist


## A fiery blast at [param point], added to [param parent]. Frees itself.
static func explosion(parent: Node, point: Vector3, radius: float) -> Node3D:
	Sound.play(&"explosion", point, -4.0 if radius < 5.0 else 0.0)
	var custom := Assets.instance_or_null(Assets.FX_EXPLOSION)
	# An unscaled root, so the flash isn't stretched along with the art.
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = point
	if custom:
		custom.scale = Vector3.ONE * radius
		root.add_child(custom)
	else:
		var burst := CPUParticles3D.new()
		burst.one_shot = true
		burst.explosiveness = 1.0
		burst.amount = 40
		burst.lifetime = 0.8
		burst.direction = Vector3.UP
		burst.spread = 180.0
		burst.gravity = Vector3(0.0, -4.0, 0.0)
		burst.initial_velocity_min = radius * 1.2
		burst.initial_velocity_max = radius * 2.4
		burst.scale_amount_min = 1.0
		burst.scale_amount_max = 2.0
		burst.scale_amount_curve = _shrink_curve()
		burst.color_ramp = _gradient([Color(1.0, 0.9, 0.5), FLAME_COLOR, Color(0.2, 0.1, 0.1, 0.0)])
		burst.mesh = _quad(1.2, true)
		burst.emitting = true
		root.add_child(burst)
	var light := OmniLight3D.new()
	light.light_color = FLAME_COLOR
	light.omni_range = radius * 4.0
	light.light_energy = 6.0
	light.position.y = 2.0
	root.add_child(light)
	var tween := root.create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.6)
	tween.tween_interval(1.0)
	tween.tween_callback(root.queue_free)
	return root


## A soul torn out at [param point]: a column of red sparks rising with a
## red flash. [param size] scales it (1 for the altar). Frees itself.
static func sacrifice(parent: Node, point: Vector3, size := 1.0) -> Node3D:
	Sound.play(&"sacrifice", point, 0.0 if size >= 1.0 else -6.0)
	return _soul_burst(parent, point, size, SACRIFICE_COLOR, Assets.FX_SACRIFICE)


## Green wisps rising from a corpse as it gets up again. Frees itself.
static func raise(parent: Node, point: Vector3) -> Node3D:
	Sound.play(&"raise", point)
	return _soul_burst(parent, point, 0.8, RAISE_COLOR, Assets.FX_RAISE)


## Gold motes rising around someone the good god has healed. Frees itself.
static func blessing(parent: Node, point: Vector3) -> Node3D:
	Sound.play(&"blessing", point)
	return _soul_burst(parent, point, 0.7, BLESSING_COLOR, Assets.FX_BLESSING)


## A soul in the air, as a wisp with a trail: [param color] says whose it
## is ([const SOUL_COLOR] the god's, [const BLESSING_COLOR] saved by the
## good god, [const LOST_SOUL_COLOR] lost). Looping; the soul harvest
## (Souls) moves it and frees it.
static func soul_wisp(color: Color) -> Node3D:
	var slot := Assets.FX_SOUL
	if color == BLESSING_COLOR:
		slot = Assets.FX_SOUL_SAVED
	elif color == LOST_SOUL_COLOR:
		slot = Assets.FX_SOUL_LOST
	var custom := Assets.instance_or_null(slot)
	if custom:
		custom.set_meta(&"fx", true)
		return custom
	var root := Node3D.new()
	root.name = "Soul"
	root.set_meta(&"fx", true)
	var core := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.5
	sphere.radial_segments = 8
	sphere.rings = 4
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = color.lightened(0.4)
	glow.emission_enabled = true
	glow.emission = color
	glow.emission_energy_multiplier = 2.0
	sphere.material = glow
	core.mesh = sphere
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(core)
	var halo := CPUParticles3D.new()
	halo.amount = 6
	halo.lifetime = 0.5
	halo.local_coords = true
	halo.direction = Vector3.UP
	halo.spread = 180.0
	halo.gravity = Vector3.ZERO
	halo.initial_velocity_min = 0.0
	halo.initial_velocity_max = 0.3
	halo.color_ramp = _gradient([Color(color, 0.0), Color(color, 0.7), Color(color, 0.0)])
	halo.mesh = _quad(1.3, true)
	root.add_child(halo)
	var trail := CPUParticles3D.new()
	trail.amount = 18
	trail.lifetime = 0.9
	trail.local_coords = false
	trail.direction = Vector3.DOWN
	trail.spread = 25.0
	trail.gravity = Vector3(0.0, -0.4, 0.0)
	trail.initial_velocity_min = 0.1
	trail.initial_velocity_max = 0.5
	trail.scale_amount_min = 0.5
	trail.scale_amount_max = 1.0
	trail.scale_amount_curve = _shrink_curve()
	trail.color_ramp = _gradient([color.lightened(0.3), color, Color(color.darkened(0.5), 0.0)])
	trail.mesh = _quad(0.5, true)
	root.add_child(trail)
	return root


## A soul swallowed by the temple, an altar or an idol at [param point]:
## a small pale flash. Frees itself.
static func soul_gulp(parent: Node, point: Vector3) -> Node3D:
	return _soul_burst(parent, point, 0.35, SOUL_COLOR, Assets.FX_SOUL_GULP)


## The Soul Host called up at [param point]: a ring of pale fire on the
## ground and a column of souls pouring up out of it, with a cold flash.
## Frees itself.
static func summon(parent: Node, point: Vector3) -> Node3D:
	Sound.play(&"summon", point)
	var custom := Assets.instance_or_null(Assets.FX_SUMMON)
	var root := Node3D.new()
	root.set_meta(&"fx", true)
	parent.add_child(root)
	root.global_position = point
	if custom:
		root.add_child(custom)
	else:
		var ring := CPUParticles3D.new()
		ring.one_shot = true
		ring.explosiveness = 0.85
		ring.amount = 48
		ring.lifetime = 1.6
		ring.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		ring.emission_ring_axis = Vector3.UP
		ring.emission_ring_radius = Balance.HOST_SPREAD
		ring.emission_ring_inner_radius = Balance.HOST_SPREAD - 0.6
		ring.emission_ring_height = 0.1
		ring.direction = Vector3.UP
		ring.spread = 8.0
		ring.gravity = Vector3(0.0, 2.0, 0.0)
		ring.initial_velocity_min = 0.5
		ring.initial_velocity_max = 1.5
		ring.scale_amount_curve = _shrink_curve()
		ring.color_ramp = _gradient([SOUL_COLOR.lightened(0.4), SOUL_COLOR, Color(SACRIFICE_COLOR, 0.0)])
		ring.mesh = _quad(1.1, true)
		ring.emitting = true
		root.add_child(ring)
		var column := CPUParticles3D.new()
		column.one_shot = true
		column.explosiveness = 0.3
		column.amount = 60
		column.lifetime = 2.2
		column.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		column.emission_sphere_radius = Balance.HOST_SPREAD * 0.6
		column.direction = Vector3.UP
		column.spread = 18.0
		column.gravity = Vector3(0.0, 3.0, 0.0)
		column.initial_velocity_min = 3.0
		column.initial_velocity_max = 8.0
		column.scale_amount_curve = _shrink_curve()
		column.color_ramp = _gradient([Color(1, 1, 1, 0.9), SOUL_COLOR, Color(SOUL_COLOR.darkened(0.6), 0.0)])
		column.mesh = _quad(0.8, true)
		column.emitting = true
		root.add_child(column)
	var light := OmniLight3D.new()
	light.light_color = SOUL_COLOR
	light.omni_range = 22.0
	light.light_energy = 6.0
	light.position.y = 3.0
	root.add_child(light)
	var tween := root.create_tween()
	tween.tween_property(light, "light_energy", 0.0, 1.6)
	tween.tween_interval(0.8)
	tween.tween_callback(root.queue_free)
	return root


## A shade of the soul host coming apart at [param point]: a puff of cold
## mist blown outwards. Frees itself.
static func banish(parent: Node, point: Vector3) -> Node3D:
	Sound.play(&"banish", point)
	return _soul_burst(parent, point, 0.6, SOUL_COLOR, Assets.FX_BANISH)


## A burst of dust and grit thrown up where an earthquake tears the ground
## open at [param point]. Frees itself.
static func quake_dust(parent: Node, point: Vector3) -> Node3D:
	var root := Node3D.new()
	root.set_meta(&"fx", true)
	parent.add_child(root)
	root.global_position = point
	var custom := Assets.instance_or_null(Assets.FX_QUAKE_DUST)
	if custom:
		root.add_child(custom)
	else:
		var puff := CPUParticles3D.new()
		puff.one_shot = true
		puff.explosiveness = 0.75
		puff.amount = 24
		puff.lifetime = 3.0
		puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		puff.emission_box_extents = Vector3(2.0, 0.3, 2.0)
		puff.direction = Vector3.UP
		puff.spread = 35.0
		puff.gravity = Vector3(0.0, -1.0, 0.0)
		puff.damping_min = 1.0
		puff.damping_max = 2.5
		puff.initial_velocity_min = 3.0
		puff.initial_velocity_max = 8.0
		puff.scale_amount_min = 1.5
		puff.scale_amount_max = 3.5
		puff.color_ramp = _gradient([Color(0.50, 0.30, 0.20, 0.8), Color(0.55, 0.42, 0.33, 0.5), Color(0.55, 0.45, 0.38, 0.0)])
		puff.mesh = _quad(2.2, false)
		puff.emitting = true
		root.add_child(puff)
		var glow := CPUParticles3D.new()
		glow.one_shot = true
		glow.explosiveness = 0.9
		glow.amount = 10
		glow.lifetime = 1.0
		glow.direction = Vector3.UP
		glow.spread = 20.0
		glow.gravity = Vector3(0.0, -6.0, 0.0)
		glow.initial_velocity_min = 4.0
		glow.initial_velocity_max = 9.0
		glow.scale_amount_curve = _shrink_curve()
		glow.color_ramp = _gradient([Color(1.0, 0.6, 0.4), SACRIFICE_COLOR, Color(SACRIFICE_COLOR, 0.0)])
		glow.mesh = _quad(0.35, true)
		glow.emitting = true
		root.add_child(glow)
	var tween := root.create_tween()
	tween.tween_interval(3.2)
	tween.tween_callback(root.queue_free)
	return root


## The cold mist a shade trails behind it, looping. Its particles stay in
## the world as the shade moves.
static func spectre_mist() -> Node3D:
	var custom := Assets.instance_or_null(Assets.FX_SPECTRE_MIST)
	if custom:
		custom.set_meta(&"fx", true)
		return custom
	var mist := CPUParticles3D.new()
	mist.set_meta(&"fx", true)
	mist.amount = 10
	mist.lifetime = 1.4
	mist.local_coords = false
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	mist.emission_sphere_radius = 0.35
	mist.position.y = 0.4
	mist.direction = Vector3.DOWN
	mist.spread = 60.0
	mist.gravity = Vector3(0.0, -0.3, 0.0)
	mist.initial_velocity_min = 0.1
	mist.initial_velocity_max = 0.4
	mist.scale_amount_min = 0.8
	mist.scale_amount_max = 1.4
	mist.color_ramp = _gradient([Color(SOUL_COLOR, 0.0), Color(SOUL_COLOR, 0.14), Color(SOUL_COLOR, 0.0)])
	mist.mesh = _quad(0.7, true)
	return mist


## The god's banked souls, circling over the temple. The soul harvest
## places, spins and scales it, and with the placeholder shows one mote a
## soul (up to 24).
static func soul_hoard() -> Node3D:
	var custom := Assets.instance_or_null(Assets.FX_SOUL_HOARD)
	if custom:
		custom.set_meta(&"fx", true)
		return custom
	var root := Node3D.new()
	root.name = "SoulHoard"
	root.set_meta(&"fx", true)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = SOUL_COLOR.lightened(0.3)
	glow.emission_enabled = true
	glow.emission = SOUL_COLOR
	glow.emission_energy_multiplier = 1.6
	var sphere := SphereMesh.new()
	sphere.radius = 0.16
	sphere.height = 0.36
	sphere.radial_segments = 6
	sphere.rings = 3
	sphere.material = glow
	var motes: Array = []
	for k in 24:
		var mote := MeshInstance3D.new()
		mote.mesh = sphere
		mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Two loose rings, one tilted, so the souls seem to wheel round.
		var angle := TAU * k / 12.0 + (0.26 if k >= 12 else 0.0)
		var radius := 3.2 if k < 12 else 2.3
		mote.position = Vector3(cos(angle) * radius, sin(angle * 3.0) * 0.5 + (0.0 if k < 12 else 1.1), sin(angle) * radius)
		root.add_child(mote)
		motes.append(mote)
	root.set_meta(&"motes", motes)
	var mist := CPUParticles3D.new()
	mist.amount = 20
	mist.lifetime = 3.0
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	mist.emission_ring_axis = Vector3.UP
	mist.emission_ring_radius = 3.0
	mist.emission_ring_inner_radius = 2.0
	mist.emission_ring_height = 0.6
	mist.direction = Vector3.UP
	mist.spread = 30.0
	mist.gravity = Vector3(0.0, 0.3, 0.0)
	mist.initial_velocity_min = 0.1
	mist.initial_velocity_max = 0.4
	mist.color_ramp = _gradient([Color(SOUL_COLOR, 0.0), Color(SOUL_COLOR, 0.35), Color(SOUL_COLOR, 0.0)])
	mist.mesh = _quad(1.4, true)
	root.add_child(mist)
	return root


## A low, slow, sickly haze of [param radius] metres, for the plague's
## miasma. Looping; the pestilence moves it and frees it.
static func miasma(radius: float) -> Node3D:
	var custom := Assets.instance_or_null(Assets.FX_MIASMA)
	if custom:
		custom.scale = Vector3(radius, 1.0, radius)
		return custom
	var root := Node3D.new()
	root.name = "Miasma"
	var haze := CPUParticles3D.new()
	haze.amount = clampi(roundi(radius * 4.0), 12, 48)
	haze.lifetime = 4.0
	haze.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	haze.emission_box_extents = Vector3(radius * 0.8, 0.6, radius * 0.8)
	haze.position.y = 1.2
	haze.direction = Vector3.UP
	haze.spread = 60.0
	haze.gravity = Vector3(0.0, 0.15, 0.0)
	haze.initial_velocity_min = 0.1
	haze.initial_velocity_max = 0.5
	haze.scale_amount_min = 1.5
	haze.scale_amount_max = 3.0
	haze.color_ramp = _gradient([Color(MIASMA_COLOR, 0.0), MIASMA_COLOR, Color(0.25, 0.30, 0.10, 0.0)])
	haze.mesh = _quad(radius * 0.45, false)
	root.add_child(haze)
	return root


## A column of sparks in [param color] rising from [param point], with a
## flash. The shared look of sacrifice and raising. Frees itself.
static func _soul_burst(parent: Node, point: Vector3, size: float, color: Color, slot: String) -> Node3D:
	var custom := Assets.instance_or_null(slot)
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = point
	if custom:
		custom.scale = Vector3.ONE * size
		root.add_child(custom)
	else:
		var column := CPUParticles3D.new()
		column.one_shot = true
		column.explosiveness = 0.7
		column.amount = roundi(30 * size)
		column.lifetime = 1.3
		column.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		column.emission_sphere_radius = 0.6 * size
		column.direction = Vector3.UP
		column.spread = 12.0
		column.gravity = Vector3(0.0, 6.0, 0.0)
		column.initial_velocity_min = 4.0 * size
		column.initial_velocity_max = 9.0 * size
		column.scale_amount_min = 0.6
		column.scale_amount_max = 1.3
		column.scale_amount_curve = _shrink_curve()
		column.color_ramp = _gradient([color.lightened(0.5), color, Color(color.darkened(0.7), 0.0)])
		column.mesh = _quad(0.9 * size, true)
		column.emitting = true
		root.add_child(column)
	var light := OmniLight3D.new()
	light.light_color = color
	light.omni_range = 14.0 * size
	light.light_energy = 5.0
	light.position.y = 2.0
	root.add_child(light)
	var tween := root.create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.9)
	tween.tween_interval(0.8)
	tween.tween_callback(root.queue_free)
	return root


## A lightning bolt from [param from] down to [param to], with a flash.
## Frees itself after a moment.
static func bolt(parent: Node, from: Vector3, to: Vector3, seed_value: int) -> Node3D:
	Sound.play(&"thunder", to)
	var custom := Assets.instance_or_null(Assets.FX_LIGHTNING)
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = to
	if custom:
		var span := from - to
		custom.scale = Vector3(1.0, span.length(), 1.0)
		if not span.is_zero_approx():
			custom.quaternion = Quaternion(Vector3.UP, span.normalized())
		root.add_child(custom)
	else:
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.mesh = _bolt_mesh(from - to, seed_value)
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = BOLT_COLOR
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh_instance.material_override = material
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mesh_instance)
	var light := OmniLight3D.new()
	light.light_color = BOLT_COLOR
	light.omni_range = 40.0
	light.light_energy = 8.0
	light.position.y = 6.0
	root.add_child(light)
	var tween := root.create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.25)
	tween.tween_callback(root.queue_free)
	return root


## A jagged ribbon from the origin up to [param top], facing the camera
## well enough from above.
static func _bolt_mesh(top: Vector3, seed_value: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var segments := 14
	var points: Array[Vector3] = []
	for k: int in segments + 1:
		var t := float(k) / segments
		var p := top * t
		if k > 0 and k < segments:
			p += Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)) * 2.0 * sin(t * PI)
		points.append(p)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in segments:
		var a := points[k]
		var b := points[k + 1]
		var width := lerpf(0.35, 0.8, float(k) / segments)
		for side: Vector3 in [Vector3(width, 0, 0), Vector3(0, 0, width)]:
			for v: Vector3 in [a - side, a + side, b + side, a - side, b + side, b - side]:
				st.add_vertex(v)
	return st.commit()


## The sigil a ring of celebrants burns into the ground, [param radius]
## metres out, drawn by the sigil shader. Set its "charge" and "flare"
## shader parameters to make it glow.
static func ritual_sigil(radius: float) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(radius * 2.0, radius * 2.0)
	mesh.mesh = plane
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/sigil.gdshader")
	material.set_shader_parameter("spokes", float(Balance.ALTAR_CELEBRANTS))
	var painted := Assets.texture_or_null(Assets.SIGIL_TEXTURE)
	if painted:
		material.set_shader_parameter("has_texture", true)
		material.set_shader_parameter("sigil_texture", painted)
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.set_meta(&"fx", true)
	return mesh


## Lays a flat square [param mesh] over the ground under it, [param lift]
## metres up, so a mark drawn on it follows the slope instead of sinking
## into it: a grid of points, each set on [param terrain].
static func drape(mesh: MeshInstance3D, terrain: Terrain, lift: float, cells := 24) -> void:
	var size := Vector2(2.0, 2.0)
	if mesh.mesh is PlaneMesh:
		size = (mesh.mesh as PlaneMesh).size
	elif mesh.has_meta(&"drape_size"):
		size = mesh.get_meta(&"drape_size")
	mesh.set_meta(&"drape_size", size)
	var material := mesh.mesh.surface_get_material(0) if mesh.mesh.get_surface_count() > 0 else null
	var to_local := mesh.global_transform.affine_inverse()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j: int in cells + 1:
		for i: int in cells + 1:
			var u := float(i) / cells
			var v := float(j) / cells
			var local := Vector3((u - 0.5) * size.x, 0.0, (v - 0.5) * size.y)
			var world := mesh.global_transform * local
			world.y = terrain.height_at(world.x, world.z) + lift
			st.set_uv(Vector2(u, v))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(local.x, (to_local * world).y, local.z))
	for j: int in cells:
		for i: int in cells:
			var k := j * (cells + 1) + i
			st.add_index(k)
			st.add_index(k + 1)
			st.add_index(k + cells + 1)
			st.add_index(k + 1)
			st.add_index(k + cells + 2)
			st.add_index(k + cells + 1)
	if material:
		st.set_material(material)
	mesh.mesh = st.commit()


## Embers and sparks of the god's red climbing from an altar while a ring
## chants, looping. Toggle "emitting" on its particles to start and stop it.
static func ritual_embers() -> Node3D:
	var custom := Assets.instance_or_null(Assets.FX_RITUAL_EMBERS)
	if custom:
		custom.set_meta(&"fx", true)
		return custom
	var embers := CPUParticles3D.new()
	embers.set_meta(&"fx", true)
	embers.local_coords = false
	embers.amount = 40
	embers.lifetime = 3.0
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = 1.0
	embers.direction = Vector3.UP
	embers.spread = 8.0
	embers.gravity = Vector3(0.0, 1.5, 0.0)
	embers.initial_velocity_min = 2.0
	embers.initial_velocity_max = 4.0
	embers.tangential_accel_min = 1.0
	embers.tangential_accel_max = 2.5
	embers.scale_amount_curve = _shrink_curve()
	embers.color_ramp = _gradient([Color(1.0, 0.6, 0.45), SACRIFICE_COLOR, Color(SACRIFICE_COLOR, 0.0)])
	embers.mesh = _quad(0.35, true)
	embers.emitting = false
	return embers


## A ring's power spent at once: a column of red fire bursting up from the
## altar at [param point] and a ring of it racing out. Frees itself.
static func ritual_flare(parent: Node, point: Vector3) -> Node3D:
	Sound.play(&"ritual_flare", point)
	var root := Node3D.new()
	root.set_meta(&"fx", true)
	parent.add_child(root)
	root.global_position = point
	var custom := Assets.instance_or_null(Assets.FX_RITUAL_FLARE)
	if custom:
		root.add_child(custom)
	else:
		var column := CPUParticles3D.new()
		column.one_shot = true
		column.explosiveness = 0.85
		column.amount = 60
		column.lifetime = 1.6
		column.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		column.emission_sphere_radius = 0.8
		column.direction = Vector3.UP
		column.spread = 6.0
		column.gravity = Vector3.ZERO
		column.initial_velocity_min = 14.0
		column.initial_velocity_max = 26.0
		column.damping_min = 4.0
		column.damping_max = 8.0
		column.scale_amount_curve = _shrink_curve()
		column.color_ramp = _gradient([Color(1.0, 0.75, 0.6), SACRIFICE_COLOR, Color(SACRIFICE_COLOR, 0.0)])
		column.mesh = _quad(1.0, true)
		column.emitting = true
		root.add_child(column)
		var ring := CPUParticles3D.new()
		ring.one_shot = true
		ring.explosiveness = 1.0
		ring.amount = 48
		ring.lifetime = 1.0
		ring.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		ring.emission_ring_axis = Vector3.UP
		ring.emission_ring_radius = 1.0
		ring.emission_ring_inner_radius = 0.9
		ring.emission_ring_height = 0.1
		ring.direction = Vector3(1, 0, 0)
		ring.spread = 180.0
		ring.flatness = 1.0
		ring.gravity = Vector3.ZERO
		ring.initial_velocity_min = 9.0
		ring.initial_velocity_max = 11.0
		ring.scale_amount_curve = _shrink_curve()
		ring.color_ramp = _gradient([SACRIFICE_COLOR, Color(SACRIFICE_COLOR, 0.0)])
		ring.mesh = _quad(0.8, true)
		ring.emitting = true
		root.add_child(ring)
	var light := OmniLight3D.new()
	light.light_color = SACRIFICE_COLOR
	light.omni_range = 18.0
	light.light_energy = 5.0
	root.add_child(light)
	light.position.y = 2.0
	var tween := root.create_tween()
	tween.tween_property(light, "light_energy", 0.0, 1.2)
	tween.tween_interval(0.8)
	tween.tween_callback(root.queue_free)
	return root


## A volcano's column of ash and embers over [param point] (the vent),
## looping until [method stop_looping]. It leans with the wind.
static func ash_plume(parent: Node, point: Vector3) -> Node3D:
	var root := Node3D.new()
	root.set_meta(&"fx", true)
	parent.add_child(root)
	root.global_position = point
	var wind := Weather.current.wind if Weather.current else Vector2.ZERO
	# The wind at the vent carries the eruption column downwind.
	var drift := Vector3(wind.x, 0.0, wind.y) * 0.08
	var custom := Assets.instance_or_null(Assets.FX_ASH_PLUME)
	if custom:
		for emitter in custom.find_children("*", "CPUParticles3D", true, false):
			var particles := emitter as CPUParticles3D
			particles.gravity += drift
		root.add_child(custom)
		return root
	var ash := CPUParticles3D.new()
	ash.local_coords = false
	ash.amount = 90
	ash.lifetime = 9.0
	ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	ash.emission_sphere_radius = 2.5
	ash.direction = Vector3.UP
	ash.spread = 12.0
	ash.gravity = drift
	ash.initial_velocity_min = 9.0
	ash.initial_velocity_max = 12.0
	ash.damping_min = 0.6
	ash.damping_max = 1.0
	ash.scale_amount_min = 0.8
	ash.scale_amount_max = 1.2
	var grow := Curve.new()
	grow.max_value = 4.0
	grow.add_point(Vector2(0.0, 1.0))
	grow.add_point(Vector2(1.0, 4.0))
	ash.scale_amount_curve = grow
	# Lit orange from below near the vent, then the dirty grey of ash.
	ash.color_ramp = _gradient([Color(0.9, 0.42, 0.16, 0.95), Color(0.17, 0.13, 0.12, 0.95), Color(0.13, 0.11, 0.11, 0.9), Color(0.18, 0.16, 0.16, 0.0)])
	ash.mesh = _quad(5.0, false)
	ash.emitting = true
	root.add_child(ash)
	var embers := CPUParticles3D.new()
	embers.local_coords = false
	embers.amount = 40
	embers.lifetime = 2.6
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = 1.5
	embers.direction = Vector3.UP
	embers.spread = 28.0
	embers.gravity = Vector3(0.0, -9.0, 0.0) + drift
	embers.initial_velocity_min = 12.0
	embers.initial_velocity_max = 22.0
	embers.scale_amount_curve = _shrink_curve()
	embers.color_ramp = _gradient([Color(1.0, 0.85, 0.45), FLAME_COLOR, Color(SACRIFICE_COLOR, 0.0)])
	embers.mesh = _quad(0.7, true)
	embers.emitting = true
	root.add_child(embers)
	return root


## Stops every particle emitter under [param root] and frees it
## [param after] seconds later, once the last particles have gone.
static func stop_looping(root: Node, after: float) -> void:
	for node: Node in [root] + root.find_children("*", "", true, false):
		if node is CPUParticles3D or node is GPUParticles3D:
			node.set("emitting", false)
	var tween := root.create_tween()
	tween.tween_interval(after)
	tween.tween_callback(root.queue_free)


## A lava bomb bursting where it lands: gobs of melt and a puff of smoke.
static func lava_splash(parent: Node, point: Vector3) -> Node3D:
	var root := Node3D.new()
	root.set_meta(&"fx", true)
	parent.add_child(root)
	root.global_position = point
	var custom := Assets.instance_or_null(Assets.FX_LAVA_SPLASH)
	if custom:
		root.add_child(custom)
	else:
		var gobs := CPUParticles3D.new()
		gobs.one_shot = true
		gobs.explosiveness = 0.95
		gobs.amount = 14
		gobs.lifetime = 1.1
		gobs.direction = Vector3.UP
		gobs.spread = 60.0
		gobs.gravity = Vector3(0.0, -14.0, 0.0)
		gobs.initial_velocity_min = 4.0
		gobs.initial_velocity_max = 8.0
		gobs.scale_amount_curve = _shrink_curve()
		gobs.color_ramp = _gradient([Color(1.0, 0.8, 0.4), Color(1.0, 0.4, 0.1), Color(0.5, 0.1, 0.05, 0.0)])
		gobs.mesh = _quad(0.5, true)
		gobs.emitting = true
		root.add_child(gobs)
		var smoke := CPUParticles3D.new()
		smoke.one_shot = true
		smoke.explosiveness = 0.8
		smoke.amount = 8
		smoke.lifetime = 2.2
		smoke.direction = Vector3.UP
		smoke.spread = 30.0
		smoke.gravity = Vector3(0.0, 0.8, 0.0)
		smoke.initial_velocity_min = 1.0
		smoke.initial_velocity_max = 3.0
		smoke.scale_amount_min = 1.2
		smoke.scale_amount_max = 2.2
		smoke.color_ramp = _gradient([Color(0.25, 0.2, 0.2, 0.7), Color(0.3, 0.28, 0.28, 0.0)])
		smoke.mesh = _quad(1.6, false)
		smoke.emitting = true
		root.add_child(smoke)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.45, 0.15)
	light.omni_range = 7.0
	light.light_energy = 3.0
	root.add_child(light)
	light.position.y = 1.0
	var tween := root.create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.8)
	tween.tween_interval(1.6)
	tween.tween_callback(root.queue_free)
	return root


## Lava meeting the sea: a thick white boil of steam, rising. [param size]
## scales the placeholder (1 for a flow's front, less for a bomb).
static func lava_steam(parent: Node, point: Vector3, size := 1.0) -> Node3D:
	var root := Node3D.new()
	root.set_meta(&"fx", true)
	parent.add_child(root)
	root.global_position = point
	var custom := Assets.instance_or_null(Assets.FX_STEAM)
	if custom:
		custom.scale = Vector3.ONE * size
		root.add_child(custom)
	else:
		var puff := CPUParticles3D.new()
		puff.one_shot = true
		puff.explosiveness = 0.5
		puff.amount = 20
		puff.lifetime = 3.5
		puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		puff.emission_sphere_radius = 1.5 * size
		puff.direction = Vector3.UP
		puff.spread = 20.0
		puff.gravity = Vector3(0.0, 1.5, 0.0)
		puff.initial_velocity_min = 2.0 * size
		puff.initial_velocity_max = 5.0 * size
		puff.scale_amount_min = 1.5 * size
		puff.scale_amount_max = 3.0 * size
		puff.color_ramp = _gradient([Color(0.95, 0.95, 0.95, 0.8), Color(0.9, 0.9, 0.92, 0.45), Color(0.9, 0.9, 0.92, 0.0)])
		puff.mesh = _quad(2.4, false)
		puff.emitting = true
		root.add_child(puff)
	var tween := root.create_tween()
	tween.tween_interval(3.8)
	tween.tween_callback(root.queue_free)
	return root


## The smoke a lava bomb trails through the air (placeholder only: art for
## the bomb brings its own).
static func bomb_trail() -> Node3D:
	var trail := CPUParticles3D.new()
	trail.local_coords = false
	trail.amount = 16
	trail.lifetime = 1.2
	trail.direction = Vector3.UP
	trail.spread = 180.0
	trail.gravity = Vector3(0.0, 0.5, 0.0)
	trail.initial_velocity_min = 0.2
	trail.initial_velocity_max = 0.6
	trail.scale_amount_min = 0.8
	trail.scale_amount_max = 1.4
	trail.color_ramp = _gradient([Color(1.0, 0.5, 0.15, 0.8), Color(0.25, 0.2, 0.2, 0.6), Color(0.3, 0.28, 0.28, 0.0)])
	trail.mesh = _quad(1.1, false)
	trail.emitting = true
	return trail


static func _quad(size: float, additive: bool) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = _soft_dot()
	if additive:
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	quad.material = material
	return quad


static var _dot: GradientTexture2D


## A round, soft-edged blob, so particles aren't hard squares.
static func _soft_dot() -> GradientTexture2D:
	if _dot:
		return _dot
	_dot = GradientTexture2D.new()
	_dot.width = 64
	_dot.height = 64
	_dot.fill = GradientTexture2D.FILL_RADIAL
	_dot.fill_from = Vector2(0.5, 0.5)
	_dot.fill_to = Vector2(0.5, 0.0)
	_dot.gradient = _gradient([Color(1, 1, 1, 1), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
	return _dot


static func _gradient(colors: Array) -> Gradient:
	var g := Gradient.new()
	var offsets := PackedFloat32Array()
	var packed := PackedColorArray()
	for k: int in colors.size():
		offsets.append(float(k) / (colors.size() - 1))
		packed.append(colors[k])
	g.offsets = offsets
	g.colors = packed
	return g


static func _shrink_curve() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0.0, 1.0))
	c.add_point(Vector2(1.0, 0.2))
	return c


## A glimmer of the good god's gold about the hopeful: a few soft motes
## drifting up round them. Looping; the villager's model starts and stops it.
## The mark on the ground under the evil hand (WI-52): a turning, glinting
## ring of the god's red drawn by [code]shaders/hand_pointer.gdshader[/code]
## over the grass, and sparks rising off it that trail as the hand moves.
## Built for 1 m scale (the ring is about 2 m across); the hand scales it with
## the zoom and sets the ring's [code]active[/code] parameter. A custom scene
## at the slot replaces the whole of it.
static func hand_pointer() -> Node3D:
	var custom := Assets.instance_or_null(Assets.FX_HAND_POINTER)
	if custom:
		custom.set_meta(&"fx", true)
		return custom
	var root := Node3D.new()
	root.set_meta(&"fx", true)
	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	var quad := QuadMesh.new()
	quad.size = Vector2(3.0, 3.0)
	quad.orientation = PlaneMesh.FACE_Y
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/hand_pointer.gdshader")
	material.render_priority = 2
	ring.mesh = quad
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	var sparks := CPUParticles3D.new()
	sparks.name = "Sparks"
	sparks.local_coords = false
	sparks.amount = 24
	sparks.lifetime = 0.9
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	sparks.emission_ring_axis = Vector3.UP
	sparks.emission_ring_radius = 1.05
	sparks.emission_ring_inner_radius = 0.5
	sparks.emission_ring_height = 0.0
	sparks.direction = Vector3.UP
	sparks.spread = 18.0
	sparks.gravity = Vector3(0.0, -0.6, 0.0)
	sparks.initial_velocity_min = 0.8
	sparks.initial_velocity_max = 1.8
	sparks.scale_amount_curve = _shrink_curve()
	sparks.color_ramp = _gradient([Color(1.0, 0.85, 0.6, 1.0), Color(0.95, 0.2, 0.3, 0.9), Color(0.95, 0.2, 0.3, 0.0)])
	var spark_quad := _quad(0.2, true)
	(spark_quad.material as StandardMaterial3D).no_depth_test = true
	(spark_quad.material as StandardMaterial3D).render_priority = 2
	(spark_quad.material as StandardMaterial3D).disable_fog = true
	sparks.mesh = spark_quad
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sparks)
	return root


## Pale motes and a thin mist rising off a grave on a Blood Night
## (roadmap 77), looping; stopped with [method stop_looping].
static func grave_wisps() -> Node3D:
	var custom := Assets.instance_or_null(Assets.FX_GRAVE_WISPS)
	if custom:
		custom.set_meta(&"fx", true)
		for node: Node in [custom as Node] + custom.find_children("*", "", true, false):
			if node is CPUParticles3D or node is GPUParticles3D:
				node.set("emitting", true)
		return custom
	var motes := CPUParticles3D.new()
	motes.set_meta(&"fx", true)
	motes.local_coords = false
	motes.amount = 10
	motes.lifetime = 3.2
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(0.4, 0.1, 0.9)
	motes.direction = Vector3.UP
	motes.spread = 25.0
	motes.gravity = Vector3(0.0, 0.15, 0.0)
	motes.initial_velocity_min = 0.2
	motes.initial_velocity_max = 0.5
	motes.scale_amount_min = 0.6
	motes.scale_amount_max = 1.4
	motes.scale_amount_curve = _shrink_curve()
	motes.color_ramp = _gradient([Color(SOUL_COLOR, 0.0), Color(SOUL_COLOR, 0.55), Color(SOUL_COLOR, 0.0)])
	motes.mesh = _quad(0.35, true)
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return motes


## The cold green wisps that cling to a dread champion (an undead soldier
## bound by the arena), looping: they rise off it and trail behind as it
## walks. The art at the slot (WI-87) or a placeholder.
static func dread_aura() -> Node3D:
	var custom := Assets.instance_or_null(Assets.FX_DREAD_AURA)
	if custom:
		custom.set_meta(&"fx", true)
		return custom
	var wisps := CPUParticles3D.new()
	wisps.set_meta(&"fx", true)
	wisps.local_coords = false
	wisps.amount = 14
	wisps.lifetime = 1.6
	wisps.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	wisps.emission_sphere_radius = 0.55
	wisps.direction = Vector3.UP
	wisps.spread = 25.0
	wisps.gravity = Vector3(0.0, 0.6, 0.0)
	wisps.initial_velocity_min = 0.2
	wisps.initial_velocity_max = 0.6
	wisps.scale_amount_min = 0.7
	wisps.scale_amount_max = 1.3
	wisps.scale_amount_curve = _shrink_curve()
	wisps.color_ramp = _gradient([Color(RAISE_COLOR, 0.0), Color(RAISE_COLOR.lightened(0.2), 0.75), Color(RAISE_COLOR.darkened(0.3), 0.0)])
	wisps.mesh = _quad(0.3, true)
	wisps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return wisps


static func hope_glow() -> Node3D:
	var custom := Assets.instance_or_null(Assets.FX_HOPE_GLOW)
	if custom:
		custom.set_meta(&"fx", true)
		return custom
	var motes := CPUParticles3D.new()
	motes.set_meta(&"fx", true)
	motes.local_coords = false
	motes.amount = 8
	motes.lifetime = 1.8
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 0.6
	motes.direction = Vector3.UP
	motes.spread = 20.0
	motes.gravity = Vector3(0.0, 0.4, 0.0)
	motes.initial_velocity_min = 0.3
	motes.initial_velocity_max = 0.7
	motes.scale_amount_curve = _shrink_curve()
	motes.color_ramp = _gradient([Color(BLESSING_COLOR, 0.0), BLESSING_COLOR.lightened(0.3), Color(BLESSING_COLOR, 0.0)])
	motes.mesh = _quad(0.22, true)
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return motes


## A curse laid at [param point]: dark motes of the curse's colour drawn in
## across [param radius] metres and sinking into the ground, and the
## curse's own sound. Frees itself.
static func curse_mark(parent: Node, point: Vector3, kind: int, radius: float) -> Node3D:
	Sound.play(StringName("curse_" + Curse.NAMES[kind]), point)
	var root := Node3D.new()
	root.set_meta(&"fx", true)
	parent.add_child(root)
	root.global_position = point
	var custom := Assets.instance_or_null(Assets.FX_CURSE_MARK)
	if custom:
		root.add_child(custom)
		custom.scale = Vector3.ONE * radius / 6.0
	else:
		var color: Color = Curse.COLORS[kind]
		var motes := CPUParticles3D.new()
		motes.one_shot = true
		motes.explosiveness = 0.6
		motes.amount = 60
		motes.lifetime = 1.6
		motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		motes.emission_ring_axis = Vector3.UP
		motes.emission_ring_radius = radius
		motes.emission_ring_inner_radius = radius * 0.7
		motes.emission_ring_height = 0.5
		motes.position.y = 0.6
		motes.direction = Vector3.DOWN
		motes.spread = 10.0
		motes.gravity = Vector3.ZERO
		motes.initial_velocity_min = 0.2
		motes.initial_velocity_max = 0.6
		motes.radial_accel_min = -radius * 1.6
		motes.radial_accel_max = -radius * 1.2
		motes.tangential_accel_min = 2.0
		motes.tangential_accel_max = 4.0
		motes.scale_amount_curve = _shrink_curve()
		motes.color_ramp = _gradient([Color(0.05, 0.03, 0.06, 0.0), color.darkened(0.3), Color(color.darkened(0.6), 0.0)])
		motes.mesh = _quad(0.5, false)
		motes.emitting = true
		root.add_child(motes)
		var light := OmniLight3D.new()
		light.light_color = color
		light.light_energy = 1.5
		light.omni_range = radius * 1.4
		light.position.y = 1.5
		root.add_child(light)
		var tween := root.create_tween()
		tween.tween_property(light, "light_energy", 0.0, 1.6)
	var timer := root.create_tween()
	timer.tween_interval(2.2)
	timer.tween_callback(root.queue_free)
	return root


static var _curse_icons := {}


## The mark floating over the cursed: the artist's (white on clear, tinted
## by the game) or one drawn here. Barrenness, a husk split in two; Ill
## Luck, a cracked ring; Madness, a spiral.
static func curse_icon(kind: int) -> Texture2D:
	if _curse_icons.has(kind):
		return _curse_icons[kind]
	var painted := Assets.texture_or_null(Assets.CURSE_ICON_DIR + str(Curse.NAMES[kind]) + ".png")
	if painted:
		_curse_icons[kind] = painted
		return painted
	var size := 128
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(1, 1, 1, 0))
	var c := Vector2(64, 64)
	# Drawn twice: a dark outline (so the mark reads on any ground), then the
	# white stroke the game tints.
	var strokes: Array = []  # [point, radius]
	var pen := func(p: Vector2, r: float) -> void:
		strokes.append([p, r])
	match kind:
		Curse.Kind.BARREN:
			# A seed husk, split and empty.
			for k: int in 120:
				var t := TAU * k / 120.0
				var p := c + Vector2(cos(t) * 26.0, sin(t) * 44.0)
				if absf(p.x - c.x) > 3.0 or absf(p.y - c.y) > 30.0:
					pen.call(p + Vector2(signf(p.x - c.x) * 5.0, 0.0), 4.5)
			for k: int in 30:
				pen.call(c + Vector2(-30.0 + k * 2.0, 30.0 - k * 2.0), 3.5)
		Curse.Kind.ILL_LUCK:
			# A ring with a crack through it.
			for k: int in 140:
				var t := TAU * k / 140.0
				if absf(wrapf(t - 1.0, -PI, PI)) > 0.25:
					pen.call(c + Vector2(cos(t), sin(t)) * 42.0, 5.0)
			var crack := [Vector2(78, 40), Vector2(68, 56), Vector2(80, 66), Vector2(62, 84), Vector2(70, 96)]
			for k: int in crack.size() - 1:
				for s: int in 12:
					pen.call((crack[k] as Vector2).lerp(crack[k + 1], s / 12.0), 3.0)
		_:
			# A spiral, winding in.
			for k: int in 260:
				var t := k / 260.0
				var angle := t * TAU * 3.2
				pen.call(c + Vector2(cos(angle), sin(angle)) * (44.0 * (1.0 - t) + 3.0), 4.5 - t * 1.5)
	_ink(image, strokes)
	var texture := ImageTexture.create_from_image(image)
	_curse_icons[kind] = texture
	return texture


## Inks [param strokes] ([point, radius] pairs) onto [param image] twice:
## a dark outline, so the mark reads on any ground, then the white stroke
## the game tints.
static func _ink(image: Image, strokes: Array) -> void:
	var size := image.get_width()
	for pass_k: int in 2:
		var ink := Color(0.04, 0.02, 0.05) if pass_k == 0 else Color(1, 1, 1)
		var grow := 3.5 if pass_k == 0 else 0.0
		for stroke: Array in strokes:
			var p: Vector2 = stroke[0]
			var r: float = stroke[1] + grow
			for y: int in range(int(p.y - r) - 1, int(p.y + r) + 2):
				for x: int in range(int(p.x - r) - 1, int(p.x + r) + 2):
					if x < 0 or y < 0 or x >= size or y >= image.get_height():
						continue
					var a := clampf(r + 0.5 - Vector2(x, y).distance_to(p), 0.0, 1.0)
					var old := image.get_pixel(x, y)
					if pass_k == 1:
						if a > 0.0:
							image.set_pixel(x, y, Color(old.lerp(ink, a), maxf(old.a, a)))
					elif a > old.a:
						image.set_pixel(x, y, Color(ink, a * 0.85))


static var _spy_mark: Texture2D


## The eye over the god's spies (roadmap 63): the artist's (white on
## clear, tinted the god's red by the game) or one drawn here, a crooked
## half-shut eye.
static func spy_mark() -> Texture2D:
	if _spy_mark:
		return _spy_mark
	var painted := Assets.texture_or_null(Assets.UI_SPY_MARK)
	if painted:
		_spy_mark = painted
		return painted
	var image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	image.fill(Color(1, 1, 1, 0))
	var c := Vector2(64, 66)
	var strokes: Array = []
	for k: int in 90:
		var t := k / 89.0
		var x := lerpf(-46.0, 46.0, t)
		var lid := 26.0 * (1.0 - pow(absf(x) / 46.0, 2.0))
		strokes.append([c + Vector2(x, -lid * 0.55 + 3.0), 5.0])  # The lid, heavy and low.
		strokes.append([c + Vector2(x, lid * 0.8), 4.0])  # The lower lid.
	for k: int in 40:
		var t := TAU * k / 40.0
		strokes.append([c + Vector2(cos(t), sin(t)) * 9.0 + Vector2(14.0, 5.0), 4.0])  # The pupil, looking sidelong.
	strokes.append([c + Vector2(14.0, 5.0), 6.0])
	_ink(image, strokes)
	_spy_mark = ImageTexture.create_from_image(image)
	return _spy_mark


## A spy's poison going into a well at [param point] (the water's
## surface): a sickly bubbling and a curl of green-black vapour, with its
## sound. Frees itself.
static func poison_well(parent: Node, point: Vector3) -> Node3D:
	Sound.play(&"poison", point)
	var root := Node3D.new()
	root.set_meta(&"fx", true)
	parent.add_child(root)
	root.global_position = point
	var custom := Assets.instance_or_null(Assets.FX_POISON_WELL)
	if custom:
		root.add_child(custom)
	else:
		var vapour := CPUParticles3D.new()
		vapour.one_shot = true
		vapour.explosiveness = 0.3
		vapour.amount = 24
		vapour.lifetime = 2.2
		vapour.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		vapour.emission_sphere_radius = 0.6
		vapour.direction = Vector3.UP
		vapour.spread = 25.0
		vapour.gravity = Vector3(0.0, 0.3, 0.0)
		vapour.initial_velocity_min = 0.3
		vapour.initial_velocity_max = 0.9
		vapour.scale_amount_curve = _shrink_curve()
		vapour.color_ramp = _gradient([Color(0.35, 0.45, 0.15, 0.0), Color(0.35, 0.42, 0.14, 0.7), Color(0.08, 0.1, 0.05, 0.0)])
		vapour.mesh = _quad(0.7, false)
		vapour.emitting = true
		root.add_child(vapour)
	var timer := root.create_tween()
	timer.tween_interval(2.6)
	timer.tween_callback(root.queue_free)
	return root


## A prophet raised up at [param point]: a pillar of the god's colour (red,
## or gold for the good god with [param is_good]) and a rush of motes,
## with the anointing's sound. Frees itself.
static func anoint(parent: Node, point: Vector3, is_good: bool) -> Node3D:
	Sound.play(&"anoint", point)
	var color := BLESSING_COLOR if is_good else SACRIFICE_COLOR
	var root := Node3D.new()
	root.set_meta(&"fx", true)
	parent.add_child(root)
	root.global_position = point
	var custom := Assets.instance_or_null(Assets.FX_ANOINT)
	if custom:
		root.add_child(custom)
	else:
		var motes := CPUParticles3D.new()
		motes.one_shot = true
		motes.explosiveness = 0.5
		motes.amount = 50
		motes.lifetime = 1.6
		motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		motes.emission_sphere_radius = 0.7
		motes.position.y = 0.5
		motes.direction = Vector3.UP
		motes.spread = 6.0
		motes.gravity = Vector3.ZERO
		motes.initial_velocity_min = 4.0
		motes.initial_velocity_max = 8.0
		motes.scale_amount_curve = _shrink_curve()
		motes.color_ramp = _gradient([color.lightened(0.5), color, Color(color, 0.0)])
		motes.mesh = _quad(0.5, true)
		motes.emitting = true
		root.add_child(motes)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 4.0
	light.omni_range = 12.0
	light.position.y = 3.0
	root.add_child(light)
	var tween := root.create_tween()
	tween.tween_property(light, "light_energy", 0.0, 1.8)
	tween.tween_callback(root.queue_free)
	return root


## What a prophet carries and wears: the artist's regalia, or a tall staff
## topped with the god's mark (a red eye, or the good god's gold sun) and a
## mantle over the shoulders. Origin at the villager's feet, facing -Z.
static func prophet_regalia(is_good: bool) -> Node3D:
	var custom := Assets.instance_or_null(Assets.PROPHET_REGALIA_GOOD if is_good else Assets.PROPHET_REGALIA)
	if custom:
		custom.name = "Regalia"
		return custom
	var root := Node3D.new()
	root.name = "Regalia"
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.85, 0.80, 0.70) if is_good else Color(0.16, 0.10, 0.08)
	wood.roughness = 0.8
	var staff := MeshInstance3D.new()
	var pole := CylinderMesh.new()
	pole.top_radius = 0.03
	pole.bottom_radius = 0.04
	pole.height = 2.4
	pole.radial_segments = 6
	pole.material = wood
	staff.mesh = pole
	staff.position = Vector3(0.42, 1.2, -0.1)
	root.add_child(staff)
	var glow := StandardMaterial3D.new()
	var color := BLESSING_COLOR if is_good else SACRIFICE_COLOR
	glow.albedo_color = color
	glow.emission_enabled = true
	glow.emission = color
	glow.emission_energy_multiplier = 2.5
	var mark := MeshInstance3D.new()
	if is_good:
		var sun := CylinderMesh.new()
		sun.top_radius = 0.24
		sun.bottom_radius = 0.24
		sun.height = 0.04
		sun.radial_segments = 16
		sun.material = glow
		mark.mesh = sun
		mark.rotation.x = PI * 0.5  # Faces forward, like the shrine's sun.
	else:
		var eye := SphereMesh.new()
		eye.radius = 0.13
		eye.height = 0.26
		eye.radial_segments = 8
		eye.rings = 4
		eye.material = glow
		mark.mesh = eye
		# A crooked crown of thorns round it.
		for k: int in 5:
			var thorn := MeshInstance3D.new()
			var spike := CylinderMesh.new()
			spike.top_radius = 0.0
			spike.bottom_radius = 0.025
			spike.height = 0.3
			spike.radial_segments = 4
			spike.material = wood
			thorn.mesh = spike
			var a := TAU * k / 5.0
			thorn.position = Vector3(cos(a) * 0.12, 0.12, sin(a) * 0.12)
			thorn.rotation = Vector3(sin(a) * 0.6, 0.0, -cos(a) * 0.6)
			mark.add_child(thorn)
	mark.position = Vector3(0.42, 2.48, -0.1)
	root.add_child(mark)
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.95, 0.93, 0.86) if is_good else Color(0.36, 0.06, 0.09)
	cloth.roughness = 0.9
	var mantle := MeshInstance3D.new()
	var cape := CylinderMesh.new()
	cape.top_radius = 0.2
	cape.bottom_radius = 0.42
	cape.height = 0.75
	cape.radial_segments = 10
	cape.material = cloth
	mantle.mesh = cape
	mantle.position = Vector3(0.0, 1.15, 0.03)
	root.add_child(mantle)
	for mesh in root.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


## A prophet's preaching made visible: rings of the god's colour rippling
## out along the ground to the edge of earshot (PROPHET_RADIUS), and motes
## rising about the preacher. Looping; toggle "emitting" to start and stop.
static func preach_aura(is_good: bool) -> Node3D:
	var custom := Assets.instance_or_null(Assets.FX_PREACH_AURA_GOOD if is_good else Assets.FX_PREACH_AURA)
	if custom:
		custom.set_meta(&"fx", true)
		return custom
	var color := BLESSING_COLOR if is_good else SACRIFICE_COLOR
	var root := Node3D.new()
	root.set_meta(&"fx", true)
	# Each particle is one flat ring lying on the ground, growing from 1 m
	# to the edge of earshot as it fades: a new one every 1.2 seconds.
	var ripple := CPUParticles3D.new()
	ripple.local_coords = false
	ripple.amount = 2
	ripple.lifetime = 2.4
	ripple.direction = Vector3.UP
	ripple.spread = 0.0
	ripple.gravity = Vector3.ZERO
	ripple.initial_velocity_min = 0.0
	ripple.initial_velocity_max = 0.0
	var reach := Balance.PROPHET_RADIUS
	ripple.scale_amount_min = reach
	ripple.scale_amount_max = reach
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 1.0 / reach), 0.0, 1.2)
	grow.add_point(Vector2(1.0, 1.0), 0.4, 0.0)
	ripple.scale_amount_curve = grow
	ripple.color_ramp = _gradient([Color(color, 0.0), Color(color, 0.65), Color(color, 0.35), Color(color, 0.0)])
	ripple.position.y = 0.3
	var ring := TorusMesh.new()
	ring.inner_radius = 0.9
	ring.outer_radius = 1.0
	ring.rings = 48
	ring.ring_segments = 4
	var ring_material := StandardMaterial3D.new()
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_material.vertex_color_use_as_albedo = true
	ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ring_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.material = ring_material
	ripple.mesh = ring
	root.add_child(ripple)
	var motes := CPUParticles3D.new()
	motes.local_coords = false
	motes.amount = 16
	motes.lifetime = 2.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 0.9
	motes.position.y = 1.0
	motes.direction = Vector3.UP
	motes.spread = 15.0
	motes.gravity = Vector3(0.0, 0.8, 0.0)
	motes.initial_velocity_min = 0.5
	motes.initial_velocity_max = 1.2
	motes.scale_amount_curve = _shrink_curve()
	motes.color_ramp = _gradient([Color(color, 0.0), color.lightened(0.3), Color(color, 0.0)])
	motes.mesh = _quad(0.3, true)
	root.add_child(motes)
	return root


# --- The Avatar -------------------------------------------------------------

static var _avatar_shader: Shader

## The Avatar's body: the art (WI-43), or a mortal's body grown to
## AVATAR_SCALE times their size. Either way every surface is drawn with
## the avatar shader (veins, a rim of souls, the burning edge), keeping the
## art's albedo texture. Origin at its feet, facing -Z. Returns the body
## and the materials, so the avatar can drive heat and the dissolve.
static func avatar_body() -> Dictionary:
	var materials: Array[ShaderMaterial] = []
	var body := Assets.instance_or_null(Assets.AVATAR)
	var own_skin := body != null  # A mortal's barkcloth isn't the god's skin.
	if body == null:
		body = Assets.instance_or_null(Assets.VILLAGER)
		if body:
			body.scale = Vector3.ONE * Balance.AVATAR_SCALE
			# A mortal's tools and wrap don't belong on a god.
			for hide in ["spear", "head_wrap", "staff", "FireSack", "GraveSpade"]:
				var part := body.find_child(hide, true, false) as Node3D
				if part:
					part.visible = false
		else:
			body = _avatar_placeholder()
	body.name = "Body"
	if _avatar_shader == null:
		_avatar_shader = load("res://shaders/avatar.gdshader")
	var plain: ShaderMaterial = null
	var veins: Texture2D = Assets.texture_or_null(Assets.AVATAR_VEINS) if own_skin else null
	for node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if not mesh.visible or mesh.mesh == null:
			continue
		for k: int in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(k) as BaseMaterial3D
			var texture: Texture2D = source.albedo_texture if source and own_skin else null
			var material: ShaderMaterial
			if texture == null:
				if plain == null:
					plain = ShaderMaterial.new()
					plain.shader = _avatar_shader
					materials.append(plain)
				material = plain
			else:
				material = ShaderMaterial.new()
				material.shader = _avatar_shader
				material.set_shader_parameter("has_skin", true)
				material.set_shader_parameter("skin_tex", texture)
				# The rest of the art's set (WI-86): normal, roughness,
				# occlusion and the painted veins.
				if source.normal_enabled and source.normal_texture:
					material.set_shader_parameter("has_normal", true)
					material.set_shader_parameter("normal_tex", source.normal_texture)
				if source.roughness_texture:
					material.set_shader_parameter("has_roughness", true)
					material.set_shader_parameter("roughness_tex", source.roughness_texture)
				if source.ao_enabled and source.ao_texture:
					material.set_shader_parameter("has_ao", true)
					material.set_shader_parameter("ao_tex", source.ao_texture)
				if veins:
					material.set_shader_parameter("has_veins", true)
					material.set_shader_parameter("veins_tex", veins)
				materials.append(material)
			mesh.set_surface_override_material(k, material)
	return {"body": body, "materials": materials}


## A giant of rough parts, if even the villager model is missing.
static func _avatar_placeholder() -> Node3D:
	var root := Node3D.new()
	var h := 1.8 * Balance.AVATAR_SCALE
	var parts := [
		[Vector3(0.0, h * 0.62, 0.0), Vector3(h * 0.12, h * 0.32, h * 0.12)],  # Body
		[Vector3(0.0, h * 0.9, 0.0), Vector3(h * 0.07, h * 0.07, h * 0.07)],  # Head
		[Vector3(-h * 0.07, h * 0.24, 0.0), Vector3(h * 0.05, h * 0.24, h * 0.05)],  # Legs
		[Vector3(h * 0.07, h * 0.24, 0.0), Vector3(h * 0.05, h * 0.24, h * 0.05)],
		[Vector3(-h * 0.17, h * 0.55, 0.0), Vector3(h * 0.035, h * 0.3, h * 0.035)],  # Long arms
		[Vector3(h * 0.17, h * 0.55, 0.0), Vector3(h * 0.035, h * 0.3, h * 0.035)],
	]
	for part: Array in parts:
		var mesh := MeshInstance3D.new()
		var capsule := CapsuleMesh.new()
		var size: Vector3 = part[1]
		capsule.radius = size.x
		capsule.height = size.y * 2.0
		mesh.mesh = capsule
		mesh.position = part[0]
		root.add_child(mesh)
	return root


## The Avatar climbing out of the ground at [param point]: the earth
## cracking open in a ring of the god's red, dust thrown up, and souls
## pouring in from all round. About five seconds; frees itself.
static func avatar_rise(parent: Node, point: Vector3) -> Node3D:
	Sound.play(&"avatar_rise", point)
	var root := Node3D.new()
	root.set_meta(&"fx", true)
	parent.add_child(root)
	root.global_position = point
	var custom := Assets.instance_or_null(Assets.FX_AVATAR_RISE)
	if custom:
		root.add_child(custom)
	else:
		var ring := CPUParticles3D.new()
		ring.amount = 90
		ring.lifetime = 1.4
		ring.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		ring.emission_ring_axis = Vector3.UP
		ring.emission_ring_radius = 5.0
		ring.emission_ring_inner_radius = 3.5
		ring.emission_ring_height = 0.2
		ring.direction = Vector3.UP
		ring.spread = 12.0
		ring.gravity = Vector3(0.0, 1.5, 0.0)
		ring.initial_velocity_min = 1.0
		ring.initial_velocity_max = 4.0
		ring.scale_amount_curve = _shrink_curve()
		ring.color_ramp = _gradient([Color(1.0, 0.85, 0.6), SACRIFICE_COLOR, Color(SACRIFICE_COLOR.darkened(0.5), 0.0)])
		ring.mesh = _quad(1.2, true)
		root.add_child(ring)
		var dust := CPUParticles3D.new()
		dust.amount = 40
		dust.lifetime = 3.0
		dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		dust.emission_sphere_radius = 4.5
		dust.direction = Vector3.UP
		dust.spread = 40.0
		dust.gravity = Vector3(0.0, -0.6, 0.0)
		dust.initial_velocity_min = 2.0
		dust.initial_velocity_max = 6.0
		dust.scale_amount_min = 1.5
		dust.scale_amount_max = 3.0
		dust.color_ramp = _gradient([Color(0.42, 0.26, 0.18, 0.7), Color(0.3, 0.22, 0.18, 0.0)])
		dust.mesh = _quad(2.2, false)
		root.add_child(dust)
		# Souls dragged in from all round, to make the body.
		var souls := CPUParticles3D.new()
		souls.amount = 70
		souls.lifetime = 1.8
		souls.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		souls.emission_sphere_radius = 22.0
		souls.position.y = 8.0
		souls.direction = Vector3.UP
		souls.spread = 180.0
		souls.gravity = Vector3.ZERO
		souls.initial_velocity_min = 0.0
		souls.initial_velocity_max = 0.0
		souls.radial_accel_min = -14.0
		souls.radial_accel_max = -10.0
		souls.scale_amount_curve = _shrink_curve()
		souls.color_ramp = _gradient([Color(SOUL_COLOR, 0.0), SOUL_COLOR.lightened(0.3), Color(SOUL_COLOR, 0.0)])
		souls.mesh = _quad(0.9, true)
		root.add_child(souls)
	var light := OmniLight3D.new()
	light.light_color = SACRIFICE_COLOR
	light.omni_range = 30.0
	light.light_energy = 0.0
	light.position.y = 2.0
	root.add_child(light)
	var tween := root.create_tween()
	tween.tween_property(light, "light_energy", 7.0, 1.0)
	tween.tween_interval(Balance.AVATAR_RISE_TIME - 2.0)
	tween.tween_callback(func() -> void: stop_looping(root, 3.0))
	tween.tween_property(light, "light_energy", 0.0, 1.0)
	return root


## The Avatar's foot coming down at [param point]: a ring of dust thrown
## out along the ground, clods, and a thud. Frees itself.
static func avatar_stomp(parent: Node, point: Vector3) -> Node3D:
	Sound.play(&"avatar_stomp", point)
	var root := Node3D.new()
	root.set_meta(&"fx", true)
	parent.add_child(root)
	root.global_position = point
	var custom := Assets.instance_or_null(Assets.FX_AVATAR_STOMP)
	if custom:
		root.add_child(custom)
	else:
		var wave := CPUParticles3D.new()
		wave.one_shot = true
		wave.explosiveness = 0.95
		wave.amount = 36
		wave.lifetime = 1.4
		wave.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		wave.emission_ring_axis = Vector3.UP
		wave.emission_ring_radius = 1.5
		wave.emission_ring_inner_radius = 1.0
		wave.emission_ring_height = 0.1
		wave.direction = Vector3.UP
		wave.spread = 0.0
		wave.gravity = Vector3(0.0, -1.0, 0.0)
		wave.initial_velocity_min = 1.0
		wave.initial_velocity_max = 2.0
		wave.radial_accel_min = 8.0
		wave.radial_accel_max = 10.0
		wave.damping_min = 4.0
		wave.damping_max = 6.0
		wave.scale_amount_min = 1.2
		wave.scale_amount_max = 2.2
		wave.color_ramp = _gradient([Color(0.45, 0.30, 0.20, 0.8), Color(0.35, 0.26, 0.2, 0.0)])
		wave.mesh = _quad(2.0, false)
		wave.emitting = true
		root.add_child(wave)
	var tween := root.create_tween()
	tween.tween_interval(2.0)
	tween.tween_callback(root.queue_free)
	return root


## The Avatar coming apart, [param height] tall, standing at [param point]:
## ash falling from it and its souls let go, rising away. About five
## seconds; frees itself.
static func avatar_dissolve(parent: Node, point: Vector3, height: float) -> Node3D:
	Sound.play(&"avatar_dissolve", point)
	var root := Node3D.new()
	root.set_meta(&"fx", true)
	parent.add_child(root)
	root.global_position = point
	var custom := Assets.instance_or_null(Assets.FX_AVATAR_DISSOLVE)
	if custom:
		root.add_child(custom)
	else:
		var ash := CPUParticles3D.new()
		ash.amount = 80
		ash.lifetime = 3.0
		ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		ash.emission_box_extents = Vector3(2.0, height * 0.5, 2.0)
		ash.position.y = height * 0.5
		ash.direction = Vector3.DOWN
		ash.spread = 30.0
		ash.gravity = Vector3(0.0, -3.0, 0.0)
		ash.initial_velocity_min = 0.0
		ash.initial_velocity_max = 1.0
		ash.color_ramp = _gradient([Color(1.0, 0.5, 0.3), Color(0.15, 0.13, 0.14, 0.8), Color(0.15, 0.13, 0.14, 0.0)])
		ash.mesh = _quad(0.5, false)
		root.add_child(ash)
		var souls := CPUParticles3D.new()
		souls.amount = 60
		souls.lifetime = 3.5
		souls.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		souls.emission_box_extents = Vector3(2.5, height * 0.5, 2.5)
		souls.position.y = height * 0.5
		souls.direction = Vector3.UP
		souls.spread = 25.0
		souls.gravity = Vector3(0.0, 2.0, 0.0)
		souls.initial_velocity_min = 2.0
		souls.initial_velocity_max = 5.0
		souls.scale_amount_curve = _shrink_curve()
		souls.color_ramp = _gradient([Color(SOUL_COLOR, 0.0), SOUL_COLOR.lightened(0.3), Color(SOUL_COLOR, 0.0)])
		souls.mesh = _quad(0.9, true)
		root.add_child(souls)
	var tween := root.create_tween()
	tween.tween_interval(Balance.AVATAR_DISSOLVE_TIME)
	tween.tween_callback(func() -> void: stop_looping(root, 3.5))
	return root
