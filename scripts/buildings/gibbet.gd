class_name Gibbet
extends StaticBody3D
## The gibbet (roadmap step 48): a tall post with an arm, a rope and a
## crude cage. Set a villager down on it with the hand (one of yours, or a
## captive from a good village) and they are hanged there. While the body
## hangs, the village's people within GIBBET_RADIUS never calm down below
## GIBBET_FEAR, so they work and pray harder (design, "Spending people",
## The gibbet); good villagers who see it within the god's influence are
## awed. The body hangs until it rots away (CORPSE_LIFETIME), or until the
## hand takes it down. The post is wood: it burns.

const COLLISION_LAYER := 8
const SIZE := Vector3(3.0, 4.4, 3.0)
## Where the rope meets the arm, and where the hanged one's feet dangle.
const HOOK := Vector3(1.25, 4.0, 0.0)
const FEET := Vector3(1.25, 1.35, 0.0)

## Who hangs here now, if anyone.
var body: Villager
var _sway := 0.0
var _tick := 0.0
## A body put back up by a loaded game, strung up again in the first
## physics step: a body made and moved in the same frame, outside a
## physics step, is put back where the physics server first saw it (on
## the ground beneath).
var _rehang: Villager


func _ready() -> void:
	add_to_group("gibbets")
	add_to_group("flammable")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.6, SIZE.y, 0.6)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(-0.3, SIZE.y * 0.5, 0.0)
	add_child(collision)
	add_child(make_visual())
	Structure.attach(self, Balance.TOUGHNESS.gibbet)


func footprint_radius() -> float:
	return 1.6


## Whether someone hangs here.
func is_occupied() -> bool:
	if body == null or not is_instance_valid(body) or body.is_queued_for_deletion():
		body = null
		return false
	if _rehang == body and not body.is_held:
		return true  # Not back up yet: see _rehang.
	if body.is_held or body.is_alive() or body.global_position.distance_to(feet_point()) > 1.0:
		body = null  # Taken down by the hand, or got up again.
		return false
	return true


func feet_point() -> Vector3:
	return to_global(FEET)


## Hangs [param victim] here: a death, a crowd's gasp, and the body left
## dangling. Returns whether it was done.
func hang(victim: Villager) -> bool:
	if is_occupied() or victim == null or not victim.is_alive() or victim.is_child or victim.spectral or victim.undead:
		return false
	var village := Settlement.owner_of(self)
	var captive := victim.settlement != village
	victim.die("hanged")
	_string_up(victim)
	Sound.play(&"gibbet_creak", global_position)
	Events.terrify(global_position, Balance.GIBBET_HANG_FEAR, Balance.GIBBET_RADIUS)
	if village:
		Settlement.tell(village, Quips.hanged(victim.villager_name, captive))
	return true


## Hangs [param corpse] back up here without the fuss of dying again: a
## loaded game putting the hanged where they were. Returns whether it was
## done.
func rehang(corpse: Villager) -> bool:
	if is_occupied() or corpse == null or not is_instance_valid(corpse) or corpse.is_alive():
		return false
	_string_up(corpse)
	_rehang = corpse
	return true


## Leaves the dead [param victim] dangling at the end of the rope.
func _string_up(victim: Villager) -> void:
	body = victim
	victim.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	victim.freeze = true
	victim.linear_velocity = Vector3.ZERO
	victim.angular_velocity = Vector3.ZERO
	victim.collision_mask = 0
	victim.global_position = feet_point()
	victim.rotation = Vector3(0.0, global_rotation.y + PI * 0.5, 0.0)
	victim.hang()


func _physics_process(delta: float) -> void:
	if _rehang != null:
		var corpse := _rehang
		_rehang = null
		if is_instance_valid(corpse) and corpse == body and not corpse.is_held and not corpse.is_alive():
			_string_up(corpse)
	if not is_occupied():
		return
	# A slow swing on the rope.
	_sway += delta
	body.rotation.z = sin(_sway * 0.9) * 0.05
	body.rotation.x = sin(_sway * 0.6 + 1.0) * 0.035
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 1.0
	_haunt(1.0)


## A second of the body hanging: its village stays afraid round it, and
## the good god's people who see it within the god's influence are awed.
func _haunt(seconds: float) -> void:
	var village := Settlement.owner_of(self)
	if village == null:
		return
	var awed := {}
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.undead or v.indoors:
			continue
		if Vector2(v.global_position.x - global_position.x, v.global_position.z - global_position.z).length() > Balance.GIBBET_RADIUS:
			continue
		if v.settlement == village:
			v.fear = maxf(v.fear, Balance.GIBBET_FEAR)
		elif v.settlement and v.settlement.good and not v.settlement.is_converted and not village.good and village.in_influence(v.global_position):
			awed[v.settlement] = int(awed.get(v.settlement, 0)) + 1
	for rival: Settlement in awed:
		rival.awe_from_sight(Balance.GIBBET_AWE * seconds, awed[rival])


# --- Fire ---------------------------------------------------------------

func flammability() -> float:
	return 0.3


func burn_duration() -> float:
	return Balance.HOUSE_BURN_TIME * 0.35


func fire_extent() -> Vector3:
	return SIZE


func on_ignite() -> void:
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)


func burn_out() -> void:
	Sound.play(&"collapse", global_position)
	Settlement.tell_about(self, Quips.burned_down("Gibbet"))
	Effects.scorch(get_parent(), global_position, Vector2(SIZE.x + 1.0, SIZE.z + 1.0))
	_let_down()
	queue_free()


func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down("gibbet"))
	_let_down()
	queue_free()


## The post is gone: whoever hung on it drops to the ground.
func _let_down() -> void:
	if not is_occupied():
		return
	var b := body
	body = null
	b.freeze = false
	b.collision_mask = Grabbable.RESTING_MASK
	b.rotation.x = PI * 0.5


# --- Look ---------------------------------------------------------------

## The artist's model, or a placeholder: a blackened post on a stone
## footing, an arm braced out along +X, a rope and an open iron-banded cage
## at its end (under `cage`), and a scrap of the god's red tied to the post.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.GIBBET)
	if custom:
		return custom
	var root := Node3D.new()
	var wood := _material(Color(0.20, 0.14, 0.10))
	var rope := _material(Color(0.55, 0.46, 0.32))
	var stone := _material(Color(0.22, 0.21, 0.22))
	var iron := _material(Color(0.12, 0.11, 0.11))
	iron.metallic = 0.6
	iron.roughness = 0.5
	var red := _material(Color(0.95, 0.20, 0.30))
	_box(root, Vector3(1.4, 0.35, 1.4), Vector3(-0.3, 0.17, 0.0), stone)
	_box(root, Vector3(0.28, 4.4, 0.28), Vector3(-0.3, 2.2, 0.0), wood)
	_box(root, Vector3(1.9, 0.2, 0.22), Vector3(0.55, 4.1, 0.0), wood)
	var brace := _box(root, Vector3(1.1, 0.12, 0.12), Vector3(0.1, 3.55, 0.0), wood)
	brace.rotation.z = 0.75
	_box(root, Vector3(0.04, 0.75, 0.04), Vector3(HOOK.x, 3.62, 0.0), rope)
	var cage := Node3D.new()
	cage.name = "cage"
	root.add_child(cage)
	for k: int in 6:
		var a := TAU * k / 6.0
		_box(cage, Vector3(0.04, 2.0, 0.04), Vector3(HOOK.x + cos(a) * 0.42, 2.25, sin(a) * 0.42), iron)
	for y: float in [1.25, 2.3, 3.25]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.4
		torus.outer_radius = 0.45
		ring.mesh = torus
		ring.material_override = iron
		ring.position = Vector3(HOOK.x, y, 0.0)
		cage.add_child(ring)
	_box(root, Vector3(0.05, 0.5, 0.3), Vector3(-0.14, 2.8, 0.0), red)
	return root


static func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = at
	mesh.material_override = material
	parent.add_child(mesh)
	return mesh


static func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m
