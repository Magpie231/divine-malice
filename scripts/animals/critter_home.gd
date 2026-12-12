class_name CritterHome
extends Node3D
## Where a family of wild things lives (roadmap 78): a rabbits' warren on
## the open grass, a fox's den at the edge of a wood, a wolf pack's lair in
## the hills or a seal colony's stretch of beach. It keeps the list of its
## animals; Wildlife breeds rabbits in warrens and sends new foxes, wolves
## and seals to homes that have stood empty long enough. Saved with how
## many live there; the animals are put back fresh. See the design,
## roadmap 78.

enum Kind { WARREN, DEN, LAIR, COLONY }

## Bible: grass on the mound, burrow dark, old bones, lair rock.
const MOUND := Color(0.40, 0.42, 0.22)
const EARTH := Color(0.36, 0.24, 0.16)
const DARK := Color(0.03, 0.025, 0.03)
const BONE := Color(0.82, 0.78, 0.68)
const ROCK := Color(0.30, 0.28, 0.27)
const BARK := Color(0.24, 0.18, 0.13)

var kind := Kind.WARREN
## Its living animals.
var members: Array[Critter] = []
## Seconds it has stood empty (or, for a warren, since its last kit).
var vacant_for := 0.0
var breed_timer := 0.0


func _ready() -> void:
	add_to_group("critter_homes")
	var visual := make_visual(kind)
	if visual:
		add_child(visual)
	if kind == Kind.LAIR:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := BoxShape3D.new()
		shape.size = Vector3(5.0, 2.5, 3.0)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = Vector3(0.0, 1.25, -0.8)
		body.add_child(collision)
		add_child(body)


func living() -> Array[Critter]:
	var out: Array[Critter] = []
	for c in members:
		if is_instance_valid(c) and c.is_alive() and not c.is_queued_for_deletion():
			out.append(c)
	members = out
	return out


func count() -> int:
	return living().size()


## Which animal lives here.
func animal() -> Critter.Kind:
	match kind:
		Kind.DEN:
			return Critter.Kind.FOX
		Kind.LAIR:
			return Critter.Kind.WOLF
		Kind.COLONY:
			return Critter.Kind.SEAL
	return Critter.Kind.RABBIT


## Where its animals rest: a burrow mouth, the den or lair's mouth (on its
## +Z side), or a spot on the colony's beach.
func rest_point(rng: RandomNumberGenerator = null) -> Vector3:
	var r := rng.randf() if rng else 0.5
	var q := rng.randf() if rng else 0.5
	match kind:
		Kind.WARREN:
			var a := r * TAU
			return global_position + Vector3(cos(a), 0.0, sin(a)) * 1.5
		Kind.DEN:
			return global_position + global_basis.z.normalized() * 1.4
		Kind.LAIR:
			return global_position + global_basis.z.normalized() * (2.4 + r * 2.5) + global_basis.x.normalized() * (q - 0.5) * 6.0
		Kind.COLONY:
			# Along the beach and up from the water (the colony faces the sea).
			return global_position - global_basis.z.normalized() * q * 3.0 + global_basis.x.normalized() * (r - 0.5) * 9.0
	return global_position


func describe() -> String:
	var n := count()
	match kind:
		Kind.WARREN:
			return "A rabbit warren (%d)" % n if n > 0 else "An empty warren"
		Kind.DEN:
			return "A fox's den" if n > 0 else "An empty den"
		Kind.LAIR:
			return "A wolves' lair (%d)" % n if n > 0 else "An empty lair. They'll be back."
	return "A seal colony (%d)" % n if n > 0 else "A beach that smells of seal"


## The artist's model, or a placeholder. A colony has none: the seals are
## the colony.
static func make_visual(which: Kind) -> Node3D:
	var slot := ""
	match which:
		Kind.WARREN:
			slot = Assets.WARREN
		Kind.DEN:
			slot = Assets.FOX_DEN
		Kind.LAIR:
			slot = Assets.WOLF_LAIR
		Kind.COLONY:
			return null
	var custom := Assets.instance_or_null(slot)
	if custom:
		return custom
	var root := Node3D.new()
	var dark := VillageStyle.material(DARK)
	var bone := VillageStyle.material(BONE)
	match which:
		Kind.WARREN:
			var mound := SphereMesh.new()
			mound.radius = 1.6
			mound.height = 1.1
			VillageStyle._add(root, mound, Vector3(0, -0.15, 0), VillageStyle.material(MOUND), Vector3(1.0, 0.6, 1.0))
			var hole := CylinderMesh.new()
			hole.top_radius = 0.16
			hole.bottom_radius = 0.16
			hole.height = 0.04
			for k: int in 4:
				var a := k * TAU / 4.0 + 0.4
				var mouth := VillageStyle._add(root, hole, Vector3(cos(a) * 1.25, 0.12, sin(a) * 1.25), dark)
				mouth.rotation = Vector3(0.0, -a, 0.6)
				var spoil := SphereMesh.new()
				spoil.radius = 0.25
				spoil.height = 0.18
				VillageStyle._add(root, spoil, Vector3(cos(a) * 1.65, 0.02, sin(a) * 1.65), VillageStyle.material(EARTH))
		Kind.DEN:
			var trunk := CylinderMesh.new()
			trunk.top_radius = 0.32
			trunk.bottom_radius = 0.4
			trunk.height = 3.2
			trunk.radial_segments = 10
			var log := VillageStyle._add(root, trunk, Vector3(0.2, 0.35, -0.3), VillageStyle.material(BARK))
			log.rotation.z = PI * 0.5
			var roots := SphereMesh.new()
			roots.radius = 0.75
			roots.height = 1.2
			VillageStyle._add(root, roots, Vector3(-1.3, 0.45, -0.3), VillageStyle.material(EARTH))
			var mouth := SphereMesh.new()
			mouth.radius = 0.32
			mouth.height = 0.4
			VillageStyle._add(root, mouth, Vector3(0.1, 0.08, 0.15), dark, Vector3(1.2, 0.8, 0.5))
			for k: int in 3:
				var b := BoxMesh.new()
				b.size = Vector3(0.05, 0.05, 0.3)
				var piece := VillageStyle._add(root, b, Vector3(-0.3 + k * 0.35, 0.03, 0.8 + k * 0.1), bone)
				piece.rotation.y = k * 1.1
		Kind.LAIR:
			var rock := VillageStyle.material(ROCK)
			for lump: Array in [[Vector3(0, 1.0, -1.0), Vector3(3.2, 1.4, 1.8)], [Vector3(-1.9, 0.7, -0.4), Vector3(1.3, 1.0, 1.3)], [Vector3(1.9, 0.6, -0.3), Vector3(1.2, 0.9, 1.2)], [Vector3(0.2, 2.0, -0.4), Vector3(2.6, 0.5, 1.6)]]:
				var s := SphereMesh.new()
				s.radius = 1.0
				s.height = 2.0
				s.radial_segments = 8
				s.rings = 5
				VillageStyle._add(root, s, lump[0], rock, lump[1])
			var mouth := SphereMesh.new()
			mouth.radius = 1.0
			mouth.height = 1.4
			VillageStyle._add(root, mouth, Vector3(0, 0.5, 0.35), dark, Vector3(1.4, 0.9, 0.6))
			for k: int in 5:
				var b := BoxMesh.new()
				b.size = Vector3(0.07, 0.07, 0.45)
				var piece := VillageStyle._add(root, b, Vector3(-1.2 + k * 0.6, 0.04, 1.6 + (k % 2) * 0.5), bone)
				piece.rotation.y = k * 0.9
	return root
