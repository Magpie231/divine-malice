class_name TreeProp
extends Grabbable
## A tree. Rooted (static) until the hand rips it out of the ground, after
## which it is an ordinary physics object. Woodcutters chop it for wood,
## standing or fallen; when the wood runs out it is gone. A sapling (see
## Woodland) grows to full size before it has any wood.

enum Kind { PINE, BROADLEAF }

@export var kind := Kind.PINE
@export var size := 1.0

var rooted := true
var wood := 0
## Burnt: a black, leafless snag with a little wood left in it.
var charred := false
## Whether corruption killed it rather than fire (purple-black, not black).
var withered := false
## How grown it is, from a sapling (small) to 1 (a full tree).
var growth := 1.0
## Seconds since it burned (snags fall in the end).
var snag_age := 0.0
var work_slots := WorkSlots.new(Balance.TREE_WORKERS)
## Wearing its dry-season crown (a broadleaf in the dry and hungry months).
var dry := false

static var _trunk_mesh: CylinderMesh
static var _pine_meshes: Array[CylinderMesh] = []
static var _broadleaf_mesh: SphereMesh
static var _trunk_material: StandardMaterial3D
static var _pine_material: StandardMaterial3D
static var _broadleaf_material: StandardMaterial3D
static var _char_material: StandardMaterial3D
static var _wither_material: StandardMaterial3D
## The artist's dry crowns (WI-74), by mesh name; looked for once.
static var _dry_crowns: Dictionary = {}
static var _dry_looked := false

var _visual: Node3D
var _collision: CollisionShape3D


func _ready() -> void:
	super()
	add_to_group("trees")
	add_to_group("flammable")
	wood = _full_wood() if growth >= 1.0 else 0
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	_ensure_placeholders()
	var slot := Assets.TREE_PINE if kind == Kind.PINE else Assets.TREE_BROADLEAF
	var visual := Assets.instance_or_null(slot)
	if visual == null:
		visual = _build_placeholder()
	_visual = visual
	add_child(visual)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.7
	capsule.height = 6.5
	_collision = CollisionShape3D.new()
	_collision.shape = capsule
	add_child(_collision)
	throw_multiplier = 0.8
	_apply_scale()
	if Seasons.bare_trees():
		set_dry(true)
	_apply_lod()


## Gives it its far stages (Lod): its crown is its "roof", so a burnt
## tree's far crown goes too.
func _apply_lod() -> void:
	var crowns: Array = []
	for node in _visual.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if String(mesh_instance.name).to_lower().begins_with("leaves") or mesh_instance.material_override in [_pine_material, _broadleaf_material]:
			crowns.append(mesh_instance)
	Lod.apply(_visual, crowns, "", Assets.TREE_BROADLEAF_DRY.get_basename() if dry else "")
	if charred:
		Lod.show_damage(_visual, 1.0, true)


## Grows (or shrinks) it to [param value] of a full tree. At full size it
## has its wood.
func set_growth(value: float) -> void:
	var was_grown := growth >= 1.0
	growth = clampf(value, 0.0, 1.0)
	if growth >= 1.0 and not was_grown and not charred:
		wood = _full_wood()
	if is_inside_tree():
		_apply_scale()


func is_grown() -> bool:
	return growth >= 1.0


func _full_wood() -> int:
	return maxi(1, roundi(Balance.WOOD_PER_TREE * size))


func _apply_scale() -> void:
	var s := size * growth
	_visual.scale = Vector3.ONE * s
	_collision.scale = Vector3.ONE * s
	_collision.position = Vector3(0.0, 3.25, 0.0) * s
	mass = 150.0 * s
	# The hand holds a tree a little above the middle of the trunk.
	hold_offset = 4.0 * s


func grab() -> void:
	rooted = false
	super()


func can_be_worked() -> bool:
	return not is_held and wood > 0 and is_grown() and (rooted or linear_velocity.length() < 0.5)


## Chops off up to [param amount] wood. The tree disappears when it runs out.
func take(amount: int) -> int:
	var got := mini(amount, wood)
	wood -= got
	if wood <= 0:
		queue_free()
	return got


## Beside the trunk, on the side the woodcutter comes from.
func work_position(from: Vector3, _rng: RandomNumberGenerator) -> Vector3:
	var flat := Vector2(from.x - global_position.x, from.z - global_position.z)
	var dir := flat.normalized() if flat.length() > 0.01 else Vector2(1.0, 0.0)
	return global_position + Vector3(dir.x, 0.0, dir.y) * 1.3 * size


func _build_placeholder() -> Node3D:
	var root := Node3D.new()
	var trunk := MeshInstance3D.new()
	trunk.mesh = _trunk_mesh
	trunk.material_override = _trunk_material
	trunk.position.y = 2.0
	if kind == Kind.BROADLEAF:
		trunk.scale.y = 1.15  # Up into the flat crown.
		trunk.position.y = 2.3
	root.add_child(trunk)
	if kind == Kind.PINE:
		var heights := [3.4, 4.9, 6.2]
		for k: int in _pine_meshes.size():
			var cone := MeshInstance3D.new()
			cone.mesh = _pine_meshes[k]
			cone.material_override = _pine_material
			cone.position.y = heights[k]
			root.add_child(cone)
	else:
		# Acacia-like: a broad, flat crown on a tall trunk.
		var crown := MeshInstance3D.new()
		crown.mesh = _broadleaf_mesh
		crown.material_override = _broadleaf_material
		crown.position.y = 5.3
		root.add_child(crown)
	return root


# --- Fire ---------------------------------------------------------------

func flammability() -> float:
	if charred or is_held or global_position.y < Terrain.SEA_LEVEL:
		return 0.0
	return 0.8 * maxf(growth, 0.3)  # Green saplings catch less readily.


func burn_duration() -> float:
	return 16.0 * size * maxf(growth, 0.3)


func fire_extent() -> Vector3:
	return Vector3(4.2, 7.0, 4.2) * size * maxf(growth, 0.3)


## Puts on (or takes off) the broadleaf's thinner, browner dry-season
## crown, if the artist made one; a burnt tree has no crown to change.
func set_dry(on: bool) -> void:
	if kind != Kind.BROADLEAF or charred or on == dry or _visual == null:
		return
	var crowns := _dry_crown_meshes()
	if crowns.is_empty():
		return
	dry = on
	for node in _visual.find_children("*", "MeshInstance3D", true, false):
		var leaves := node as MeshInstance3D
		if on and crowns.has(leaves.name):
			leaves.set_meta("green", leaves.mesh)
			leaves.mesh = crowns[leaves.name]
		elif not on and leaves.has_meta("green"):
			leaves.mesh = leaves.get_meta("green")
	if is_node_ready():
		_apply_lod()  # The far crowns turn with the season too.


static func _dry_crown_meshes() -> Dictionary:
	if not _dry_looked:
		_dry_looked = true
		var model := Assets.instance_or_null(Assets.TREE_BROADLEAF_DRY)
		if model:
			for node in model.find_children("*", "MeshInstance3D", true, false):
				if String(node.name).to_lower().begins_with("leaves"):
					_dry_crowns[node.name] = (node as MeshInstance3D).mesh
			model.free()
	return _dry_crowns


## Withered by corruption: its leaves drop and it stands dead,
## purple-black, like a burnt snag (it falls in time, and keeps a third of
## its wood).
func wither() -> void:
	if charred:
		return
	withered = true
	burn_out()
	for node in find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.material_override == _char_material:
			mesh_instance.material_override = _wither_material


## Burnt out: charred black, most of its wood gone.
func burn_out() -> void:
	charred = true
	snag_age = 0.0
	remove_from_group("flammable")
	wood = maxi(1, wood / 3) if is_grown() else 0
	# The far stages lose their crown first; the trunks are charred with the rest.
	if _visual:
		Lod.show_damage(_visual, 1.0, true)
	for node in find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		# Leaves burn away; the trunk is left black. In artists' models the
		# leaves are the meshes named "leaves..." (see AGENTS.md, WI-02).
		var leafy := mesh_instance.material_override in [_pine_material, _broadleaf_material] \
			or String(mesh_instance.name).to_lower().begins_with("leaves")
		if leafy:
			mesh_instance.visible = false
		else:
			mesh_instance.material_override = _char_material


static func _ensure_placeholders() -> void:
	if _trunk_mesh:
		return
	_trunk_mesh = CylinderMesh.new()
	_trunk_mesh.top_radius = 0.18
	_trunk_mesh.bottom_radius = 0.32
	_trunk_mesh.height = 4.0
	_trunk_mesh.radial_segments = 7
	for spec: Array in [[1.7, 3.0], [1.3, 2.5], [0.85, 2.1]]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = spec[0]
		cone.height = spec[1]
		cone.radial_segments = 8
		_pine_meshes.append(cone)
	_broadleaf_mesh = SphereMesh.new()
	_broadleaf_mesh.radius = 2.6
	_broadleaf_mesh.height = 1.9
	_broadleaf_mesh.radial_segments = 10
	_broadleaf_mesh.rings = 6
	_trunk_material = _flat(Color(0.33, 0.22, 0.15))
	_pine_material = _flat(Color(0.15, 0.23, 0.14))
	_broadleaf_material = _flat(Color(0.33, 0.36, 0.15))
	_char_material = _flat(Color(0.09, 0.07, 0.08))
	_wither_material = _flat(Color(0.17, 0.10, 0.18))  # Bible: corruption's purple-black.


static func _flat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m
