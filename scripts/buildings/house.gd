class_name House
extends StaticBody3D
## A family home for a few villagers. A house with a couple in it and a
## free bed produces children (the settlement runs the timing). After dark,
## with someone asleep inside, its lamp is lit: light through its windows
## and doorway, and smoke from its smoke hole (see DayNight.light_lamps).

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
## The night lamp, 0 (out) to 1, and what shows it.
var lamp := 0.0
var _lamp_light: OmniLight3D
var _glows: Array[MeshInstance3D] = []
var _glow_materials: Array[BaseMaterial3D] = []
var _smoke: Array[Node3D] = []
var _lamp_ready := false

## Lamplight: a warm, low hearth glow. Bible: "Day and night".
const LAMP_COLOR := Color(1.0, 0.62, 0.3)
const LAMP_ENERGY := 1.6
const LAMP_RANGE := 7.5
## How brightly the windows glow at full lamp.
const WINDOW_GLOW := 1.1
## The unlit inside seen through the vents and eave gaps by day, and the doorway.
const INTERIOR_SHADE := Color(0.2, 0.13, 0.08)
const INTERIOR_DOOR := Color(0.07, 0.045, 0.03)
const UNLIT_FLOOR := "Unlit floor and hearth"
static var _floor_material: BaseMaterial3D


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
	for glow in _visual.find_children("window_glow*", "MeshInstance3D", true, false):
		glow.set_meta(&"fx", true)  # Keep the damage shader off the windows before the first night.
		_shade_unlit_glow(glow as MeshInstance3D)
	_shade_open_gables(_visual)
	(func() -> void: pick_variant(_visual, global_position)).call_deferred()
	Structure.attach(self, Balance.TOUGHNESS.house)


## By day the glow cards in the eave gaps and vents showed as flat black
## shapes (a black triangle under each gable). Lift them to the dim brown of
## a shaded interior, keeping the doorway darkest; night adds the lamp's glow.
func _shade_unlit_glow(glow: MeshInstance3D) -> void:
	var source := glow.get_active_material(0) as BaseMaterial3D
	if source == null:
		return
	var mat := source.duplicate() as BaseMaterial3D
	var floor_color := INTERIOR_DOOR if String(glow.name).contains("door") else INTERIOR_SHADE
	mat.albedo_color = Color(maxf(mat.albedo_color.r, floor_color.r), maxf(mat.albedo_color.g, floor_color.g), maxf(mat.albedo_color.b, floor_color.b))
	glow.material_override = mat


## The hut's gable ends are open above the walls, so the floor inside shows
## under the eaves. Its near-black "unlit" floor read as a black triangle by
## day; it gets the dim brown of a shaded earth floor instead (WI-33 note).
func _shade_open_gables(look: Node) -> void:
	for node in look.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or String(mi.name).begins_with("window_glow"):
			continue
		for surface: int in mi.mesh.get_surface_count():
			var material := mi.mesh.surface_get_material(surface) as BaseMaterial3D
			if material and material.resource_name == UNLIT_FLOOR:
				if _floor_material == null:
					_floor_material = material.duplicate() as BaseMaterial3D
					_floor_material.albedo_color = INTERIOR_SHADE
				mi.set_surface_override_material(surface, _floor_material)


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


## Whether there is a roof over it to sleep and make children under. A
## house whose roof has fallen in gets it back when it is mended whole.
func has_roof() -> bool:
	var structure := Structure.of(self)
	return structure == null or structure.has_roof()


## The roof caved in: a couple inside comes out (the settlement ends the
## tryst), and sleepers wake to the sky (Villager._tick_sleeping).
## [param quiet]: a roof already gone in a loaded save, nothing to tell.
func on_roof_fallen(quiet := false) -> void:
	if is_inside_tree() and not quiet:
		Settlement.tell_about(self, Quips.roof_fallen())
	for s in _smoke:
		_set_smoking(s, false)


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


# --- The night lamp --------------------------------------------------------

## Whether anyone is inside (asleep, or busy making a child).
func occupied() -> bool:
	for v in residents:
		if is_instance_valid(v) and v.indoors and v.home == self:
			return true
	return false


## Lights the lamp to [param level] (0 puts it out): light from inside,
## glowing windows and smoke from the smoke hole.
func set_lamp(level: float) -> void:
	if is_equal_approx(level, lamp):
		return
	lamp = level
	if level > 0.0 and not _lamp_ready:
		_make_lamp()
	if not _lamp_ready:
		return
	var on := level > 0.01
	_lamp_light.visible = on
	_lamp_light.light_energy = LAMP_ENERGY * level
	for m in _glow_materials:
		m.emission_energy_multiplier = WINDOW_GLOW * level
	for g in _glows:
		g.visible = on or not g.has_meta(&"placeholder")
	for s in _smoke:
		_set_smoking(s, on and has_roof())


## Finds the model's lamp, window and smoke-hole markers (AGENTS.md, house
## work item) or makes placeholders where they would be.
func _make_lamp() -> void:
	_lamp_ready = true
	var box := _visual_box()
	if _visual:
		pick_variant(_visual, global_position)  # Settled before the hooks are read.
	var look := _visible_look()
	var marker := look.find_child("Lamp*", true, false) as Node3D if look else null
	_lamp_light = OmniLight3D.new()
	_lamp_light.set_meta(&"fx", true)
	_lamp_light.light_color = LAMP_COLOR
	_lamp_light.omni_range = LAMP_RANGE
	_lamp_light.omni_attenuation = 1.4
	_lamp_light.shadow_enabled = false
	if marker:
		marker.add_child(_lamp_light)
	else:
		_lamp_light.position.y = minf(1.2, box.size.y * 0.4)
		add_child(_lamp_light)
	# Windows: the model's own window_glow meshes, else a glowing doorway.
	if look:
		for node in look.find_children("window_glow*", "MeshInstance3D", true, false):
			var mi := node as MeshInstance3D
			mi.set_meta(&"fx", true)  # Damage leaves the glass alone.
			var source := mi.get_active_material(0) as BaseMaterial3D
			var mat: BaseMaterial3D = source.duplicate() if source else StandardMaterial3D.new()
			mat.emission_enabled = true
			if not source or source.emission == Color.BLACK:
				mat.emission = LAMP_COLOR
			mi.material_override = mat
			_glows.append(mi)
			_glow_materials.append(mat)
	if _glows.is_empty():
		_placeholder_glow(box)
	# Smoke: from each "Smoke" marker, else the top of the roof.
	if look:
		for vent in look.find_children("Smoke*", "Node3D", true, false):
			var smoke := _make_smoke()
			vent.add_child(smoke)
			_smoke.append(smoke)
	if _smoke.is_empty():
		var smoke := _make_smoke()
		smoke.position.y = box.end.y - 0.3
		add_child(smoke)
		_smoke.append(smoke)


func _visible_look() -> Node3D:
	if _visual:
		for variant in _visual.find_children("variant_*", "Node3D", true, false):
			if (variant as Node3D).visible:
				return variant as Node3D
	return _visual


## A warm glow in the doorway, for a model with no window_glow meshes.
func _placeholder_glow(box: AABB) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.05, 0.03, 0.02)
	mat.emission_enabled = true
	mat.emission = Color(0.95, 0.42, 0.14)  # Firelight through a doorway: deep, not white.
	var quad := QuadMesh.new()
	quad.size = Vector2(0.9, 1.5)
	var mi := MeshInstance3D.new()
	mi.name = "window_glow_door"
	mi.mesh = quad
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0.0, 0.8, minf(box.end.z, SIZE.z * 0.5) + 0.03)
	mi.set_meta(&"fx", true)
	mi.set_meta(&"placeholder", true)
	add_child(mi)
	_glows.append(mi)
	_glow_materials.append(mat)


func _make_smoke() -> Node3D:
	var custom := Assets.instance_or_null(Assets.FX_CHIMNEY_SMOKE)
	if custom:
		custom.set_meta(&"fx", true)
		return custom
	return Effects.chimney_smoke()


## Bends the smoke with [param wind] (metres a second, x and z).
func drift_smoke(wind: Vector2) -> void:
	for s in _smoke:
		for node in [s] + s.find_children("*", "", true, false):
			if node is CPUParticles3D:
				(node as CPUParticles3D).gravity = Vector3(wind.x * 0.12, 0.25, wind.y * 0.12)


static func _set_smoking(smoke: Node3D, on: bool) -> void:
	for node in [smoke] + smoke.find_children("*", "", true, false):
		if node is GPUParticles3D:
			(node as GPUParticles3D).emitting = on
		elif node is CPUParticles3D:
			(node as CPUParticles3D).emitting = on
	smoke.set_meta(&"smoking", on)


## The bounds of the house's look, in the house's own space.
func _visual_box() -> AABB:
	var box := AABB(Vector3(-SIZE.x * 0.5, 0.0, -SIZE.z * 0.5), SIZE + Vector3(0.0, 2.0, 0.0))
	if _visual == null:
		return box
	var first := true
	for node in _visual.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		var aabb: AABB = (global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		box = aabb if first else box.merge(aabb)
		first = false
	return box


## Shows one of the model's looks (children named variant_0, variant_1 …,
## AGENTS.md WI-33), chosen by where the house stands, so a building site
## and the house it becomes look the same.
static func pick_variant(visual: Node3D, at: Vector3) -> void:
	if visual == null:
		return
	var variants := visual.find_children("variant_*", "Node3D", true, false)
	if variants.size() < 2:
		return
	var pick := absi((roundi(at.x) * 73856093) ^ (roundi(at.z) * 19349663)) % variants.size()
	for k: int in variants.size():
		(variants[k] as Node3D).visible = k == pick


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
