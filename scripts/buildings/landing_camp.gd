class_name LandingCamp
extends StaticBody3D
## A landing camp (roadmap 55; designed by Claude): where a village's boat
## first set people down on a shore beyond its influence, a few stakes, a
## lean-to of reed, a fire pit and a pennant. It isn't built from the menu:
## a landing plants it. It spreads the village's influence LANDING_RADIUS
## round it, so the god can build on the far shore.

const COLLISION_LAYER := 8
const SIZE := Vector3(4.0, 2.4, 4.0)

var _visual: Node3D


func _ready() -> void:
	add_to_group("landing_camps")
	add_to_group("flammable")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.8, 1.6, 1.4)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(-0.8, 0.8, -0.9)
	add_child(collision)
	var village := Settlement.owner_of(self)
	if village == null:
		village = get_parent() as Settlement
	_visual = make_visual(village != null and village.good)
	add_child(_visual)
	Structure.attach(self, Balance.TOUGHNESS.landing)


## Flies the colours of [param good] (its village was absorbed).
func recolour(good: bool) -> void:
	if _visual == null:
		return
	_visual.queue_free()
	_visual = make_visual(good)
	add_child(_visual)
	var structure := Structure.of(self)
	if structure:
		structure.visual_changed()


func footprint_radius() -> float:
	return 1.6


# --- Fire ---------------------------------------------------------------

func flammability() -> float:
	return 0.6


func burn_duration() -> float:
	return Balance.HOUSE_BURN_TIME * 0.35


func fire_extent() -> Vector3:
	return SIZE


func on_ignite() -> void:
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)


func burn_out() -> void:
	Settlement.tell_about(self, Quips.burned_down("Landing camp"))
	Effects.scorch(get_parent(), global_position, Vector2(SIZE.x + 1.0, SIZE.z + 1.0))
	queue_free()


func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down("landing camp"))
	queue_free()


# --- Look ---------------------------------------------------------------

## The artist's model, or a placeholder: a reed lean-to at the back, a ring
## of fire stones with charred sticks, a pennant on a pole, and stakes.
## [param good] whitens the pennant for the good villages.
static func make_visual(good := false) -> Node3D:
	# Its own copy: the shared village material is single-sided.
	var flag := VillageStyle.material(Color(1.0, 0.82, 0.38) if good else Color(0.95, 0.2, 0.3)).duplicate() as StandardMaterial3D
	flag.cull_mode = BaseMaterial3D.CULL_DISABLED
	var custom := Assets.instance_or_null(Assets.LANDING_CAMP)
	if custom:
		var pennant := custom.find_child("Pennant", true, false) as MeshInstance3D
		if pennant:
			pennant.material_override = flag
		return custom
	var root := Node3D.new()
	var bark := VillageStyle.material(Color(0.28, 0.19, 0.12))
	var reed := VillageStyle.material(Color(0.62, 0.50, 0.29))
	var stone := VillageStyle.material(Color(0.36, 0.34, 0.33))
	var char_mat := VillageStyle.material(Color(0.08, 0.06, 0.05))
	# The lean-to.
	for x: float in [-1.7, 0.1]:
		var post := CylinderMesh.new()
		post.top_radius = 0.06
		post.bottom_radius = 0.07
		post.height = 1.6
		VillageStyle._add(root, post, Vector3(x, 0.8, -0.3), bark)
	var roof := Node3D.new()
	roof.name = "roof"
	root.add_child(roof)
	var slab := BoxMesh.new()
	slab.size = Vector3(2.2, 0.1, 1.8)
	var s := VillageStyle._add(roof, slab, Vector3(-0.8, 1.05, -0.95), reed)
	s.rotation.x = 0.55
	# The fire pit.
	for k: int in 7:
		var a := k * TAU / 7.0
		var rock := SphereMesh.new()
		rock.radius = 0.14
		rock.height = 0.2
		VillageStyle._add(root, rock, Vector3(0.9 + cos(a) * 0.45, 0.08, 0.9 + sin(a) * 0.45), stone)
	for k: int in 3:
		var stick := CylinderMesh.new()
		stick.top_radius = 0.03
		stick.bottom_radius = 0.03
		stick.height = 0.7
		var st := VillageStyle._add(root, stick, Vector3(0.9, 0.08, 0.9), char_mat)
		st.rotation = Vector3(PI * 0.5, k * 1.05, 0.0)
	# The pennant.
	var pole := CylinderMesh.new()
	pole.top_radius = 0.04
	pole.bottom_radius = 0.05
	pole.height = 3.2
	VillageStyle._add(root, pole, Vector3(1.6, 1.6, -1.5), bark)
	var cloth := QuadMesh.new()
	cloth.size = Vector2(0.9, 0.5)
	var f := VillageStyle._add(root, cloth, Vector3(2.05, 2.9, -1.5), flag)
	f.name = "Pennant"
	return root
