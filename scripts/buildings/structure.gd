class_name Structure
extends Node
## How badly a building is hurt, and what that looks like.
##
## Every building has one, as a child node named "Structure". Things thrown
## at a building knock holes in it and send pieces flying; a blast does the
## same from every side; fire chars it and burns it away from the roof
## down. Integrity runs from 1 (sound) to 0, when a building that can fall
## collapses in a heap of debris (the building's knock_down() then does the
## village's side of it). Builders mend it with wood, and the holes close
## as they work.
##
## The look is a shader (shaders/building_damage.gdshader) swapped onto the
## building's meshes the first time it is hurt, copying the artist's
## materials, so a sound building costs nothing extra.

const SHADER := preload("res://shaders/building_damage.gdshader")
const MAX_HOLES := 8
const NODE_NAME := "Structure"
## Red earth, woven reed and the plinth's stone: what buildings are made of.
const WALL := Color(0.62, 0.38, 0.24)
const ROOF := Color(0.40, 0.29, 0.17)
const STONE := Color(0.42, 0.41, 0.43)
const WHITEWASH := Color(0.86, 0.82, 0.74)
const BURNT := Color(0.09, 0.07, 0.08)

## Every piece of debris in the world, oldest first, so there is a cap.
static var _debris: Array[RigidBody3D] = []
static var _debris_meshes: Array[Mesh] = []
static var _debris_materials := {}

## The building this belongs to.
var building: Node3D
## How much it takes to knock down, relative to a house.
var toughness := 1.0
## Whether it collapses at zero integrity. Stores, temples and altars don't:
## they stay standing, wrecked.
var can_fall := true
## The most fire can take of it (a storehouse's goods burn, the walls stay).
var max_burn := 1.0
## The colour of its walls, for the pieces knocked off them.
var wall_color := WALL
## 1 sound, 0 gone.
var integrity := 1.0
## How much of it fire has eaten away, 0 to 1.
var burnt := 0.0
## How blackened it is, 0 to 1.
var charred := 0.0
## How corrupted the ground under it is (0 to 1): the stain on its walls.
var corruption := 0.0
## Holes knocked in it: Vector4(local x, y, z, radius).
var holes: Array[Vector4] = []
## Whether it is burning now (the burned edges glow).
var alight := false
## Whether its roof has fallen in (only a building whose model has a
## separate roof, a node named "roof…").
var roof_fallen := false

## The box the building's walls fill, in its own space.
var _box := AABB(Vector3(-3.0, 0.0, -2.5), Vector3(6.0, 4.0, 5.0))
## The damage (1 - integrity) when the holes, burn and char were last set
## at full size; mending shrinks them in proportion.
var _peak := 0.0
var _hole_radii: Array[float] = []
var _burnt_at_peak := 0.0
var _charred_at_peak := 0.0
## MeshInstance3D -> its original materials, while the damage shader is on.
var _originals := {}
var _shader_materials: Array[ShaderMaterial] = []
var _fallen := false
## Roof node -> its transform before it fell.
var _roof_rest := {}
var _roof_tween: Tween
var _rng := RandomNumberGenerator.new()
var _last_crumble := -INF
var _battered := 0.0  # Blows since the last chip knocked out of the wall.


## Gives [param node] a structure. [param tough] scales how much it takes
## to knock down.
static func attach(node: Node3D, tough := 1.0, falls := true) -> Structure:
	var s := Structure.new()
	s.name = NODE_NAME
	s.toughness = tough
	s.can_fall = falls
	node.add_child(s)
	return s


## The structure of [param node], or null.
static func of(node: Node) -> Structure:
	if node == null or not is_instance_valid(node):
		return null
	return node.get_node_or_null(NodePath(NODE_NAME)) as Structure


func _ready() -> void:
	building = get_parent() as Node3D
	_rng.randomize()
	refit()
	# Its lower levels of detail, once its look has settled (a hut picks its
	# variant and sets out its wares on the next frame).
	_apply_lod.call_deferred()


## Gives the building its far stages (Lod), and shows the damage on them.
func _apply_lod() -> void:
	if not is_instance_valid(building) or building.is_queued_for_deletion():
		return
	Lod.apply(building, roof_parts())
	Lod.show_damage(building, charred, roof_fallen)


## Takes the box its walls fill from the building's first box collision
## shape (again, for a building that grows, such as the monument).
func refit() -> void:
	for child in building.get_children():
		var shape := child as CollisionShape3D
		if shape and shape.shape is BoxShape3D:
			var size: Vector3 = (shape.shape as BoxShape3D).size
			_box = AABB(shape.position - size * 0.5, size)
			break


## Whether it is hurt and could be mended.
func needs_repair() -> bool:
	if _fallen or integrity >= 0.999:
		return false
	return not (FireSystem.current and FireSystem.current.is_burning(building))


## The middle of its walls, in the world.
func center() -> Vector3:
	return building.to_global(_box.get_center())


## How big it is across, for whoever stands beside it.
func reach() -> float:
	return maxf(_box.size.x, _box.size.z) * 0.5


# --- Damage --------------------------------------------------------------

## Something of [param mass] kg moving at [param velocity] hit it at
## [param point]. Returns the damage done (a share of its integrity).
func hit(point: Vector3, velocity: Vector3, mass: float) -> float:
	if _fallen:
		return 0.0
	var energy := 0.5 * mass * velocity.length_squared()
	var damage := energy / (Balance.STRUCTURE_ENERGY * toughness)
	if damage < Balance.STRUCTURE_MIN_DAMAGE:
		return 0.0
	damage = minf(damage, 1.2)
	var surface := _surface_point(point, velocity)
	var radius := clampf(0.5 + damage * 2.0, 0.55, 2.4)
	_add_hole(surface, radius)
	var away := velocity.normalized() if velocity.length() > 0.1 else Vector3.UP
	_burst(surface, away * clampf(velocity.length() * 0.35, 3.0, 12.0), clampi(roundi(4.0 + damage * 16.0), 4, 16))
	_crumble(surface)
	_hurt(damage)
	return damage


## A blow from someone standing at [param from], such as a rioter's stick:
## a little damage, and every few blows a chip knocked out of the wall.
func batter(from: Vector3, damage: float) -> float:
	if _fallen:
		return 0.0
	damage /= toughness
	_battered += damage
	if _battered >= Balance.BATTER_CHIP:
		_battered = 0.0
		var surface := _surface_point(from, center() - from)
		_add_hole(surface, 0.55)
		_burst(surface, (from - surface).normalized() * 3.0, 4)
		var now := Time.get_ticks_msec() / 1000.0
		if now - _last_crumble > 0.15:
			_last_crumble = now
			Sound.play(&"crumble", surface, -6.0)
	_hurt(damage)
	return damage


## The ground heaved unevenly under it, by [param damage]: the walls
## crack near the footings, worse the more it heaved.
func heave(damage: float) -> float:
	if _fallen:
		return 0.0
	damage /= toughness
	if damage < Balance.STRUCTURE_MIN_DAMAGE * 0.5:
		return 0.0
	var low := Vector3(_rng.randf_range(_box.position.x, _box.end.x), _box.position.y + _box.size.y * _rng.randf_range(0.05, 0.35), _rng.randf_range(_box.position.z, _box.end.z))
	var surface := _surface_point(building.to_global(low), building.to_global(low) - center())
	_add_hole(surface, clampf(0.5 + damage * 2.0, 0.5, 2.0))
	_burst(surface, Vector3.UP * 3.0, clampi(roundi(3.0 + damage * 10.0), 3, 10))
	_crumble(surface)
	_hurt(damage)
	return damage


## A blast of [param strength] (the damage at its heart) and
## [param radius] metres centred at [param point].
func blast(point: Vector3, radius: float, strength: float) -> float:
	if _fallen:
		return 0.0
	var surface := _surface_point(point, center() - point)
	var d := surface.distance_to(point)
	if d > radius:
		return 0.0
	var damage := strength * (1.0 - d / radius) / toughness
	if damage < Balance.STRUCTURE_MIN_DAMAGE:
		return 0.0
	_add_hole(surface, clampf(0.8 + damage * 2.5, 0.8, 2.6))
	var away := (surface - point).normalized() + Vector3.UP * 0.6
	_burst(surface, away * 9.0, clampi(roundi(5.0 + damage * 20.0), 5, 18))
	_crumble(surface)
	_hurt(damage)
	return damage


## Fire has eaten [param fraction] of it so far (0 to 1); [param burning]
## says whether it is still alight.
func set_burn(fraction: float, burning: bool) -> void:
	if _fallen:
		return
	var before := burnt
	burnt = maxf(burnt, clampf(fraction, 0.0, 1.0) * max_burn)
	charred = maxf(charred, minf(1.0, fraction * 2.5))
	alight = burning
	# Burning beams fall off as it goes.
	if floori(burnt / 0.12) > floori(before / 0.12):
		var top := building.to_global(Vector3(_rng.randf_range(_box.position.x, _box.end.x) * 0.6, _box.end.y * (1.0 - burnt * 0.6), _rng.randf_range(_box.position.z, _box.end.z) * 0.6))
		_burst(top, Vector3(_rng.randf_range(-2, 2), 1.5, _rng.randf_range(-2, 2)), 3, true)
	var limit := 1.0 - burnt
	if integrity > limit:
		integrity = limit
	# Always: a building hit before it burned has its char faded by mending
	# like anything else, not wiped at once.
	_note_peak()
	if burnt >= Balance.ROOF_FALLS_BURNT:
		drop_roof()
	_refresh()


## Stains it with the corruption of the ground it stands on (0 to 1).
## Mending doesn't wash it off; only the ground clearing does.
func set_corruption(amount: float) -> void:
	if _fallen or absf(amount - corruption) < 0.02 and not (amount == 0.0 and corruption > 0.0):
		return
	corruption = clampf(amount, 0.0, 1.0)
	_refresh()


## Mends it by [param amount] of integrity. Holes shrink and the char
## fades in proportion; fully mended, it looks new.
func repair(amount: float) -> void:
	if _fallen:
		return
	integrity = minf(1.0, integrity + amount)
	if integrity >= 0.999:
		integrity = 1.0
		holes.clear()
		_hole_radii.clear()
		burnt = 0.0
		charred = 0.0
		_peak = 0.0
		raise_roof()
		_refresh()  # Mending doesn't wash off the corruption stain.
		return
	var share := (1.0 - integrity) / maxf(_peak, 0.001)
	for k: int in holes.size():
		var h := holes[k]
		holes[k] = Vector4(h.x, h.y, h.z, _hole_radii[k] * share)
	burnt = _burnt_at_peak * share
	charred = _charred_at_peak * share
	_refresh()


func _hurt(damage: float) -> void:
	integrity -= damage
	if integrity <= 0.0:
		if can_fall:
			collapse()
			return
		integrity = Balance.STRUCTURE_FLOOR
	_note_peak()
	if integrity <= Balance.ROOF_FALLS_AT:
		drop_roof()
	_refresh()
	if building.has_method("on_damaged"):
		building.on_damaged(damage)


## Remembers the damage as it stands as the full size of the holes.
func _note_peak() -> void:
	_peak = 1.0 - integrity
	_hole_radii.clear()
	for h in holes:
		_hole_radii.append(h.w)
	_burnt_at_peak = burnt
	_charred_at_peak = charred


func _add_hole(world_point: Vector3, radius: float) -> void:
	var local := building.to_local(world_point)
	# A new hole on top of an old one makes it bigger instead.
	for k: int in holes.size():
		var h := holes[k]
		if Vector3(h.x, h.y, h.z).distance_to(local) < h.w:
			holes[k] = Vector4(h.x, h.y, h.z, minf(h.w + radius * 0.5, 3.0))
			return
	if holes.size() >= MAX_HOLES:
		holes.remove_at(0)
	holes.append(Vector4(local.x, local.y, local.z, radius))


## Where something coming from [param point] along [param direction] meets
## the walls: the nearest point of the box, nudged inside so the hole goes
## through the wall.
func _surface_point(point: Vector3, direction: Vector3) -> Vector3:
	var local := building.to_local(point)
	var inner := _box.grow(-0.05)
	var clamped := local.clamp(inner.position, inner.end)
	var dir := building.global_transform.basis.inverse() * direction
	if dir.length() > 0.01:
		clamped += dir.normalized() * 0.3
	clamped = clamped.clamp(_box.position, _box.end)
	return building.to_global(clamped)


func _crumble(point: Vector3) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_crumble > 0.15:
		_last_crumble = now
		Sound.play(&"crumble", point)
	Events.terrify(point, Balance.FEAR_OF_IMPACT, Balance.IMPACT_RADIUS)


## Knocked flat: it comes down in a heap and everyone inside dies.
func collapse() -> void:
	if _fallen:
		return
	_fallen = true
	integrity = 0.0
	var top := building.to_global(Vector3(0.0, _box.end.y * 0.6, 0.0))
	for k: int in 3:
		var at := top + Vector3(_rng.randf_range(-1, 1) * _box.size.x * 0.3, 0.0, _rng.randf_range(-1, 1) * _box.size.z * 0.3)
		_burst(at, Vector3(0.0, 2.0, 0.0), 8, burnt > 0.3)
	Effects.dust(building.get_parent(), building.global_position, maxf(_box.size.x, _box.size.z))
	Sound.play(&"collapse", building.global_position)
	Events.terrify(building.global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)
	if building is House:
		for v: Villager in (building as House).residents.duplicate():
			if is_instance_valid(v) and v.indoors and v.home == building:
				v.leave_house()
				v.die("crushed")
	if building.has_method("knock_down"):
		building.knock_down()
	else:
		building.queue_free()


# --- The roof ------------------------------------------------------------

## The building's roof parts: nodes named "roof…" in its model.
func roof_parts() -> Array[Node3D]:
	var out: Array[Node3D] = []
	var stack: Array[Node] = [building]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node != building and (node.has_meta(&"fx") or node is Structure or node is RigidBody3D):
			continue
		if node != building and node is Node3D and String(node.name).to_lower().begins_with("roof"):
			out.append(node)
			continue
		stack.append_array(node.get_children())
	return out


## Whether it has a roof over it now: a building with no separate roof
## always does (until it falls down).
func has_roof() -> bool:
	return not roof_fallen and not _fallen


## The roof caves in: it sags, drops into the walls and is gone, in a burst
## of reed and dust (burning, if the building is). [param animate] false
## takes it away at once; [param quiet] says nothing about it (loading a
## save).
func drop_roof(animate := true, quiet := false) -> void:
	if roof_fallen or _fallen:
		return
	var parts := roof_parts()
	if parts.is_empty():
		return
	roof_fallen = true
	_roof_rest.clear()
	for part in parts:
		_roof_rest[part] = part.transform
	if _roof_tween:
		_roof_tween.kill()
	Lod.show_damage(building, charred, true)
	if not animate or not building.is_inside_tree():
		for part in parts:
			part.visible = false
		_roof_gone(quiet)
		return
	var drop := _box.size.y * 0.8
	_roof_tween = create_tween().set_parallel(true)
	for part in parts:
		var tilt := Vector3(_rng.randf_range(-0.25, 0.25), 0.0, _rng.randf_range(-0.25, 0.25))
		_roof_tween.tween_property(part, "position:y", part.position.y - drop, Balance.ROOF_FALL_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_roof_tween.tween_property(part, "rotation", part.rotation + tilt, Balance.ROOF_FALL_TIME)
	_roof_tween.chain().tween_callback(func() -> void:
		for part in parts:
			if is_instance_valid(part):
				part.visible = false
				part.transform = _roof_rest.get(part, part.transform)
		_roof_landed())
	Sound.play(&"crumble", building.to_global(Vector3(0.0, _box.end.y, 0.0)))
	_roof_gone(quiet)


## The roof hits the floor inside the walls.
func _roof_landed() -> void:
	if _fallen or not building.is_inside_tree():
		return
	var top := building.to_global(Vector3(0.0, _box.end.y * 0.7, 0.0))
	_burst(top, Vector3(0.0, 2.5, 0.0), 10, alight or charred > 0.5)
	Effects.dust(building.get_parent(), building.global_position, maxf(_box.size.x, _box.size.z) * 0.8)
	Sound.play(&"collapse", building.global_position, -6.0)
	Events.terrify(building.global_position, Balance.FEAR_OF_IMPACT, Balance.IMPACT_RADIUS)


## What losing the roof means to whoever uses the building.
func _roof_gone(quiet := false) -> void:
	if building.has_method("on_roof_fallen"):
		building.on_roof_fallen(quiet)


## The roof is back (the building has been mended whole).
func raise_roof() -> void:
	if not roof_fallen:
		return
	roof_fallen = false
	if _roof_tween:
		_roof_tween.kill()
	for part in roof_parts():
		part.transform = _roof_rest.get(part, part.transform)
		part.visible = true
	_roof_rest.clear()
	Lod.show_damage(building, charred, false)


# --- Debris --------------------------------------------------------------

## [param count] pieces of the building flying off from [param point] with
## [param velocity] (plus some scatter).
## Throws [param count] pieces of the walls out from [param point] (a
## tenement's falling storey, say).
func throw_rubble(point: Vector3, velocity: Vector3, count: int, burning := false) -> void:
	_burst(point, velocity, count, burning)


func _burst(point: Vector3, velocity: Vector3, count: int, burning := false) -> void:
	var parent := building.get_parent()
	if parent == null:
		return
	var local_y := building.to_local(point).y
	var roof := local_y > _box.position.y + _box.size.y * 0.62
	for _k: int in count:
		var color := ROOF if roof else (STONE if local_y < 0.6 and _rng.randf() < 0.5 else wall_color)
		if burning or charred > 0.5 and _rng.randf() < charred:
			color = BURNT
		var v := velocity + Vector3(_rng.randf_range(-3, 3), _rng.randf_range(0.5, 4.0), _rng.randf_range(-3, 3))
		spawn_debris(parent, point + Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.4, 0.4)), v, color, roof, _rng)


## One piece of rubble: a small tumbling block that settles, lies there a
## while and then sinks away. Only the ground stops it.
static func spawn_debris(parent: Node, at: Vector3, velocity: Vector3, color: Color, flat: bool, rng: RandomNumberGenerator) -> RigidBody3D:
	if _debris_meshes.is_empty():
		for size: Vector3 in [Vector3(0.45, 0.3, 0.35), Vector3(0.3, 0.25, 0.3), Vector3(0.6, 0.35, 0.4), Vector3(0.6, 0.07, 0.35), Vector3(0.8, 0.09, 0.18)]:
			var box := BoxMesh.new()
			box.size = size
			_debris_meshes.append(box)
	while _debris.size() >= Balance.MAX_DEBRIS:
		var old: RigidBody3D = _debris.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var mesh: BoxMesh = _debris_meshes[rng.randi_range(3, 4) if flat else rng.randi_range(0, 2)]
	var scale := rng.randf_range(0.6, 1.25)
	# A little variety in the colour, so a heap reads as rubble.
	color = color.darkened(rng.randi_range(0, 3) * 0.07) if color != BURNT else color
	var body := RigidBody3D.new()
	body.name = "Debris"
	body.add_to_group("debris")
	body.collision_layer = 0
	body.collision_mask = 1
	body.mass = 20.0 * scale
	var shape := BoxShape3D.new()
	shape.size = mesh.size * scale
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	var look := MeshInstance3D.new()
	look.mesh = mesh
	look.scale = Vector3.ONE * scale
	if not _debris_materials.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 1.0
		_debris_materials[color] = m
	look.material_override = _debris_materials[color]
	body.add_child(look)
	parent.add_child(body)
	body.global_position = at
	body.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
	body.linear_velocity = velocity
	body.angular_velocity = Vector3(rng.randf_range(-6, 6), rng.randf_range(-6, 6), rng.randf_range(-6, 6))
	_debris.append(body)
	var tween := body.create_tween()
	tween.tween_interval(rng.randf_range(Balance.DEBRIS_LIFETIME * 0.8, Balance.DEBRIS_LIFETIME * 1.2))
	tween.tween_callback(func() -> void: body.freeze = true)
	tween.tween_property(look, "position:y", -0.6, 3.0)
	tween.tween_callback(body.queue_free)
	body.tree_exiting.connect(_forget_debris.bind(body))
	return body


static func _forget_debris(body: RigidBody3D) -> void:
	_debris.erase(body)


static func debris_count() -> int:
	return _debris.size()


# --- Look ----------------------------------------------------------------

func _refresh() -> void:
	Lod.show_damage(building, charred, roof_fallen)
	var damaged := not holes.is_empty() or burnt > 0.0 or charred > 0.0 or corruption > 0.02
	if not damaged:
		_restore_materials()
		return
	if _originals.is_empty():
		_swap_materials()
	var world_holes: Array[Vector4] = []
	for h in holes:
		var p := building.to_global(Vector3(h.x, h.y, h.z))
		world_holes.append(Vector4(p.x, p.y, p.z, h.w))
	while world_holes.size() < MAX_HOLES:
		world_holes.append(Vector4.ZERO)
	var base := building.global_position.y + _box.position.y
	for m in _shader_materials:
		m.set_shader_parameter("holes", world_holes)
		m.set_shader_parameter("hole_count", holes.size())
		m.set_shader_parameter("char_amount", charred)
		m.set_shader_parameter("burn", burnt)
		m.set_shader_parameter("span", Vector2(base, _box.size.y + 1.5))
		m.set_shader_parameter("embers", 1.0 if alight else 0.0)
		m.set_shader_parameter("corruption", corruption)


## Every mesh of the building, but not the flames or anything else that
## has been stuck on it.
func _meshes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var stack: Array[Node] = [building]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node != building and (node.is_queued_for_deletion() or node.has_meta(&"fx") or node is Structure or node is RigidBody3D or node is CPUParticles3D or node is GPUParticles3D):
			continue
		if node is MeshInstance3D:
			out.append(node)
		stack.append_array(node.get_children())
	return out


func _swap_materials() -> void:
	_shader_materials.clear()
	var made := {}  # source material -> ShaderMaterial for this building
	for mi in _meshes():
		if mi.mesh == null:
			continue
		var count := mi.mesh.get_surface_count()
		var saved := []
		for s: int in count:
			saved.append(mi.get_surface_override_material(s))
		_originals[mi] = {"override": mi.material_override, "surfaces": saved}
		if mi.material_override:
			mi.material_override = _converted(mi.material_override, made)
			continue
		for s: int in count:
			mi.set_surface_override_material(s, _converted(mi.get_active_material(s), made))


func _converted(source: Material, made: Dictionary) -> Material:
	if not source is BaseMaterial3D:
		return source  # A custom shader: left alone.
	if made.has(source):
		return made[source]
	var b := source as BaseMaterial3D
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("albedo", b.albedo_color)
	if b.albedo_texture:
		m.set_shader_parameter("albedo_tex", b.albedo_texture)
		m.set_shader_parameter("use_albedo_tex", true)
	if b.normal_enabled and b.normal_texture:
		m.set_shader_parameter("normal_tex", b.normal_texture)
		m.set_shader_parameter("use_normal_tex", true)
		m.set_shader_parameter("normal_scale", b.normal_scale)
	m.set_shader_parameter("roughness", b.roughness)
	if b.roughness_texture:
		m.set_shader_parameter("roughness_tex", b.roughness_texture)
		m.set_shader_parameter("use_roughness_tex", true)
		m.set_shader_parameter("roughness_channel", int(b.roughness_texture_channel))
	m.set_shader_parameter("metallic", b.metallic)
	if b.ao_enabled and b.ao_texture:
		m.set_shader_parameter("ao_tex", b.ao_texture)
		m.set_shader_parameter("use_ao_tex", true)
		m.set_shader_parameter("ao_channel", int(b.ao_texture_channel))
		m.set_shader_parameter("ao_light_affect", b.ao_light_affect)
	if b.emission_enabled:
		m.set_shader_parameter("emission", b.emission)
		m.set_shader_parameter("emission_energy", b.emission_energy_multiplier)
	m.set_shader_parameter("uv_scale", b.uv1_scale)
	m.set_shader_parameter("uv_offset", b.uv1_offset)
	made[source] = m
	_shader_materials.append(m)
	return m


func _restore_materials() -> void:
	for mi in _originals:
		if not is_instance_valid(mi):
			continue
		var saved: Dictionary = _originals[mi]
		mi.material_override = saved.override
		for s: int in saved.surfaces.size():
			mi.set_surface_override_material(s, saved.surfaces[s])
	_originals.clear()
	_shader_materials.clear()


## The building's look was replaced (a converted temple): start again. A
## roof that had fallen in stays fallen on the new look.
func visual_changed() -> void:
	_restore_materials()
	if roof_fallen:
		if _roof_tween:
			_roof_tween.kill()
		for part in _roof_rest.keys():
			if not is_instance_valid(part):
				_roof_rest.erase(part)
		for part in roof_parts():
			if part.is_queued_for_deletion():
				continue
			if not _roof_rest.has(part):
				_roof_rest[part] = part.transform
			part.visible = false
	_apply_lod.call_deferred()
	_refresh()


# --- Saving --------------------------------------------------------------

func capture() -> Dictionary:
	return {"integrity": integrity, "burnt": burnt, "charred": charred, "holes": holes.duplicate(),
		"peak": _peak, "radii": _hole_radii.duplicate(), "burnt_peak": _burnt_at_peak, "charred_peak": _charred_at_peak, "roof_fallen": roof_fallen}


func restore(data: Dictionary) -> void:
	integrity = data.integrity
	burnt = data.burnt
	charred = data.charred
	holes.assign(data.holes)
	_peak = data.peak
	_hole_radii.assign(data.radii)
	_burnt_at_peak = data.burnt_peak
	_charred_at_peak = data.charred_peak
	if data.get("roof_fallen", false):
		drop_roof.call_deferred(false, true)
	_refresh.call_deferred()
