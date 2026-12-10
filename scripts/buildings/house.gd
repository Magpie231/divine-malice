class_name House
extends StaticBody3D
## A family home for a few villagers. A house with a couple in it and a
## free bed produces children (the settlement runs the timing).

const COLLISION_LAYER := 8
const SIZE := Vector3(6.0, 3.0, 5.0)

var capacity := Balance.HOUSE_CAPACITY
var residents: Array[Villager] = []
## Counts down to the next birth while the house can have one.
var birth_timer := Balance.BIRTH_INTERVAL
## The couple called home to make the next child, while it is going on
## ("woman", "man", "age", "together"); the settlement runs it.
var tryst: Dictionary = {}
var _visual: Node3D
var _visual_rest := Transform3D.IDENTITY
var _rocking := false
var _creak: AudioStreamPlayer3D
var _rock_time := 0.0


func _ready() -> void:
	add_to_group("houses")
	add_to_group("flammable")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = SIZE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = SIZE.y * 0.5
	add_child(collision)
	_visual = make_visual()
	_visual_rest = _visual.transform
	add_child(_visual)
	Structure.attach(self, Balance.TOUGHNESS.house)


## The house rocks on its posts while a couple is inside making a child.
func set_rocking(on: bool) -> void:
	if on == _rocking:
		return
	_rocking = on
	if on:
		_creak = Sound.attach_loop(self, &"creak_loop")
	elif _creak and is_instance_valid(_creak):
		_creak.queue_free()
	if not on and _visual:
		_visual.transform = _visual_rest


func is_rocking() -> bool:
	return _rocking


func _process(delta: float) -> void:
	if not _rocking or _visual == null:
		return
	_rock_time += delta
	# A steady, insistent rocking on its footings, big enough to read from
	# the sky: nothing to see, everything to infer.
	var tilt := Basis.from_euler(Vector3(sin(_rock_time * 11.0 + 1.0) * 0.015, 0.0, sin(_rock_time * 17.0) * 0.03))
	var lift := Vector3(0.0, absf(sin(_rock_time * 17.0)) * 0.06, 0.0)
	_visual.transform = Transform3D(tilt, lift) * _visual_rest


func footprint_radius() -> float:
	return 3.0


func has_room() -> bool:
	prune()
	return residents.size() < capacity


func adult_count() -> int:
	prune()
	var n := 0
	for villager in residents:
		if not villager.is_child:
			n += 1
	return n


func move_in(villager: Villager) -> void:
	if villager.home and is_instance_valid(villager.home):
		villager.home.residents.erase(villager)
	villager.home = self
	if not residents.has(villager):
		residents.append(villager)


## Forgets residents who have died or gone.
func prune() -> void:
	for k: int in range(residents.size() - 1, -1, -1):
		var v := residents[k]
		if not is_instance_valid(v) or not v.is_alive() or v.home != self:
			residents.remove_at(k)


# --- Fire ---------------------------------------------------------------

func flammability() -> float:
	return 0.45


func burn_duration() -> float:
	return Balance.HOUSE_BURN_TIME


func fire_extent() -> Vector3:
	return SIZE + Vector3(0.0, 2.0, 0.0)


func on_ignite() -> void:
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)


## Burns to the ground. The family will have to find somewhere else.
func burn_out() -> void:
	Sound.play(&"collapse", global_position)
	Settlement.tell_about(self, Quips.burned_down("House"))
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)
	Effects.scorch(get_parent(), global_position, Vector2(SIZE.x + 2.0, SIZE.z + 2.0))
	for villager in residents:
		if is_instance_valid(villager) and villager.home == self:
			villager.home = null
	residents.clear()
	queue_free()


## Knocked flat (the structure has already thrown the rubble about and
## crushed anyone inside). The family will have to find somewhere else.
func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down(Settlement.building_word(self)))
	for villager in residents:
		if is_instance_valid(villager) and villager.home == self:
			villager.home = null
	residents.clear()
	queue_free()


## Just outside the front door.
func door_point() -> Vector3:
	return to_global(Vector3(0.0, 0.0, SIZE.z * 0.5 + 1.2))


## The house's look: the artist's model if there is one, otherwise a
## placeholder cottage. Construction sites use this too, for the building
## that rises as work goes on.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.HOUSE)
	if custom:
		return custom
	# Clay walls on a stone plinth under a scooped reed roof (see VillageStyle).
	var root := VillageStyle.clay_building(Vector2(SIZE.x, SIZE.z), 1.9, 1.1)
	VillageStyle.jar(root, Vector3(SIZE.x * 0.38, 0.0, SIZE.z * 0.5 + 0.2), 0.8)
	return root
