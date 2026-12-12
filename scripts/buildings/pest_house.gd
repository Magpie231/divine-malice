class_name PestHouse
extends StaticBody3D
## The quarantine: a low hut at the back of a fenced yard where the
## village's visibly sick lie out the plague on mats, instead of by their
## families' doors. Inside the fence they (and their bodies) can only give it
## to others inside the fence. Anyone who walks in, a gravedigger say, takes
## their chances. It doesn't burn: nobody wants to go near it with a torch.

const COLLISION_LAYER := 8
## The whole compound (x, z): the hut at the back (-Z), the yard in front,
## the gate on the +Z side.
const SIZE := Vector2(10.0, 9.0)
const HUT := Vector3(5.0, 2.6, 3.0)
## The fence's yellow-green warning rag (the bible's sickness colour).
const RAG := Color(0.55, 0.60, 0.22)

## The sick lying here, one per mat (null for a free mat).
var patients: Array = []
## The limewashed hut and flowers used by Olumbeni.
var whitewashed := false
## Healers who tend the mats (roadmap 80).
var work_slots := WorkSlots.new(Balance.PEST_HOUSE_HEALERS)


func _init() -> void:
	patients.resize(Balance.PEST_HOUSE_BEDS)


func _ready() -> void:
	add_to_group("pest_houses")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = HUT
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, HUT.y * 0.5, -SIZE.y * 0.5 + HUT.z * 0.5 + 0.3)
	add_child(collision)
	add_child(make_visual(whitewashed))
	var structure := Structure.attach(self, Balance.TOUGHNESS.pest_house)
	if whitewashed:
		structure.wall_color = Structure.WHITEWASH


func footprint_radius() -> float:
	return 4.5


## Whether a mat is free (after letting go of the recovered and the dead).
func has_bed() -> bool:
	prune()
	return patients.has(null)


func patient_count() -> int:
	prune()
	return patients.size() - patients.count(null)


## Gives [param villager] a mat, if there is one. Returns its index, or -1.
func admit(villager: Villager) -> int:
	prune()
	var k := patients.find(villager)
	if k >= 0:
		return k
	k = patients.find(null)
	if k >= 0:
		patients[k] = villager
	return k


## Frees [param villager]'s mat.
func discharge(villager: Villager) -> void:
	var k := patients.find(villager)
	if k >= 0:
		patients[k] = null


## Lets go of anyone no longer lying sick here.
func prune() -> void:
	for k: int in patients.size():
		var v: Variant = patients[k]
		if v == null:
			continue
		if not is_instance_valid(v) or not (v as Villager).is_alive() or (v as Villager).health != Villager.Health.SICK or (v as Villager).sickbed != self:
			patients[k] = null


## Where mat [param k] lies: two rows across the yard.
func bed_point(k: int) -> Vector3:
	var row := k / 3
	var col := k % 3
	return to_global(Vector3((col - 1) * 2.8, 0.0, 0.4 + row * 2.2))


## Where a healer kneels to tend mat [param k]: at its side.
func tend_point(k: int) -> Vector3:
	return bed_point(k) + global_basis.x * 0.8


## The sick lying on mat [param k], or null.
func patient_at(k: int) -> Villager:
	if k < 0 or k >= patients.size():
		return null
	var v: Variant = patients[k]
	if v == null or not is_instance_valid(v):
		return null
	var p := v as Villager
	return p if p.is_alive() and p.health == Villager.Health.SICK and p.sickbed == self else null


## The next mat after [param k] with someone on it, round the yard, or -1.
func next_patient(k: int) -> int:
	for step: int in range(1, patients.size() + 1):
		var at := (k + step + patients.size()) % patients.size()
		if patient_at(at):
			return at
	return -1


## Healers come in through the gate and wait inside it.
func work_position(_from: Vector3, rng: RandomNumberGenerator) -> Vector3:
	return to_global(Vector3(rng.randf_range(-2.0, 2.0), 0.0, SIZE.y * 0.5 - 1.0))


## Whether a healer is at work in the yard.
func is_tended() -> bool:
	for v in work_slots.holders:
		var healer := v as Villager
		if healer and is_instance_valid(healer) and healer.is_alive() and healer.job == Jobs.Job.HEALER \
				and healer.work_target == self and healer.state == Villager.State.WORKING and contains(healer.global_position):
			return true
	return false


## Whether [param point] is inside the fence.
func contains(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(local.x) <= SIZE.x * 0.5 + 0.3 and absf(local.z) <= SIZE.y * 0.5 + 0.3


## The pest house whose fence [param point] is inside, or null.
static func containing(scene_tree: SceneTree, point: Vector3) -> PestHouse:
	for node in scene_tree.get_nodes_in_group("pest_houses"):
		var house := node as PestHouse
		if house and not house.is_queued_for_deletion() and house.contains(point):
			return house
	return null


## The artist's model, or a placeholder: a small clay hut with a reed roof
## at the back of a yard ringed by a post fence, open at the gate, with
## reed mats in the yard and a yellow-green rag on a tall pole by the gate.
static func make_visual(use_whitewash := false) -> Node3D:
	var custom := Assets.instance_or_null(Assets.PEST_HOUSE)
	if custom:
		for part_name: String in ["ClayWalls", "WhitewashedWalls", "GateFlowers"]:
			var part := custom.find_child(part_name, true, false) as Node3D
			if part:
				part.visible = use_whitewash != (part_name == "ClayWalls")
		return custom
	var root := Node3D.new()
	var hut := VillageStyle.clay_building(Vector2(HUT.x, HUT.z), 1.6, 0.8)
	hut.position.z = -SIZE.y * 0.5 + HUT.z * 0.5 + 0.3
	root.add_child(hut)
	var post_mat := VillageStyle.material(VillageStyle.POLE)
	var post_mesh := CylinderMesh.new()
	post_mesh.top_radius = 0.06
	post_mesh.bottom_radius = 0.08
	post_mesh.height = 1.1
	post_mesh.radial_segments = 5
	var hx := SIZE.x * 0.5
	var hz := SIZE.y * 0.5
	var points: Array[Vector3] = []
	for k: int in 9:
		var t := float(k) / 8.0
		points.append(Vector3(-hx, 0.0, lerpf(-hz, hz, t)))
		points.append(Vector3(hx, 0.0, lerpf(-hz, hz, t)))
	for k: int in range(1, 8):
		var x := lerpf(-hx, hx, float(k) / 8.0)
		points.append(Vector3(x, 0.0, -hz))
		if absf(x) > 1.6:
			points.append(Vector3(x, 0.0, hz))  # The gate stays open.
	for p in points:
		var post := MeshInstance3D.new()
		post.mesh = post_mesh
		post.material_override = post_mat
		post.position = p + Vector3(0.0, 0.55, 0.0)
		root.add_child(post)
	# Mats for the sick.
	var mat_mesh := BoxMesh.new()
	mat_mesh.size = Vector3(0.9, 0.04, 2.0)
	var mat_material := VillageStyle.material(VillageStyle.REED.lightened(0.25))
	for k: int in Balance.PEST_HOUSE_BEDS:
		var row := k / 3
		var col := k % 3
		var mat := MeshInstance3D.new()
		mat.mesh = mat_mesh
		mat.material_override = mat_material
		mat.position = Vector3((col - 1) * 2.8, 0.03, 0.4 + row * 2.2)
		root.add_child(mat)
	# A tall pole by the gate, flying a sickly rag: keep away.
	var pole := MeshInstance3D.new()
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.05
	pole_mesh.bottom_radius = 0.07
	pole_mesh.height = 3.6
	pole_mesh.radial_segments = 5
	pole.mesh = pole_mesh
	pole.material_override = post_mat
	pole.position = Vector3(2.0, 1.8, hz)
	root.add_child(pole)
	var rag := MeshInstance3D.new()
	var rag_mesh := BoxMesh.new()
	rag_mesh.size = Vector3(0.9, 0.6, 0.03)
	rag.mesh = rag_mesh
	rag.material_override = VillageStyle.material(RAG)
	rag.position = Vector3(2.5, 3.2, hz)
	rag.rotation.z = -0.15
	root.add_child(rag)
	VillageStyle.jar(root, Vector3(-hx + 0.8, 0.0, -hz + HUT.z + 0.9), 0.6)
	return root


## Knocked flat: the structure has thrown the rubble about.
func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down(Settlement.building_word(self)))
	queue_free()
