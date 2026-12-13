class_name Tenement
extends House
## A block of clay storeys for a crowded village (roadmap 70, Magpie's call;
## design, "Population", Tenements). Built one storey high with six beds, it
## grows a storey at a time while it is full and the store can pay, up to
## five: ladders and galleries up the front, washing between the floors,
## lamps in every lived-in storey at night. It is a house in every other way,
## except that it holds a couple to a storey, fire climbs it, its top floors
## come down on the street when it is battered or burned, and plague spreads
## fastest inside.

## Footprint (x, z) and the height of one storey.
const FOOTPRINT := Vector2(8.0, 6.0)
const STOREY := 2.6
## The stone plinth under the ground storey.
const PLINTH := 0.5
## Under the roof's tip at five storeys, for the build menu's ghost.
const FULL_HEIGHT := PLINTH + STOREY * 5.0 + 1.6

## Storeys standing (1 to Balance.TENEMENT_STOREYS).
var storeys := 1
## Whether a storey is being raised (paid for, waiting for work), and how
## far (0 to 1).
var raising := false
var raise_progress := 0.0

var _collision: CollisionShape3D
var _fall_rng := RandomNumberGenerator.new()


func _init() -> void:
	capacity = Balance.TENEMENT_BEDS


func _ready() -> void:
	add_to_group("houses")
	add_to_group("tenements")
	add_to_group("flammable")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	_fall_rng.randomize()
	_collision = CollisionShape3D.new()
	_collision.shape = BoxShape3D.new()
	add_child(_collision)
	_visual = make_visual(1)
	_visual_rest = _visual.transform
	add_child(_visual)
	for glow in _visual.find_children("window_glow*", "MeshInstance3D", true, false):
		glow.set_meta(&"fx", true)
		_shade_unlit_glow(glow as MeshInstance3D)
	Structure.attach(self, Balance.TOUGHNESS.tenement)
	_refresh()


## Restores what a save kept.
func restore(saved_storeys: int, saved_raising: bool, saved_progress: float) -> void:
	storeys = clampi(saved_storeys, 1, Balance.TENEMENT_STOREYS)
	raising = saved_raising and storeys < Balance.TENEMENT_STOREYS
	raise_progress = clampf(saved_progress, 0.0, 1.0) if raising else 0.0
	capacity = storeys * Balance.TENEMENT_BEDS
	if is_inside_tree():
		_refresh()


func footprint_radius() -> float:
	return 4.0


## The height of its walls now, plinth included (the roof sits on top).
func wall_height() -> float:
	return PLINTH + STOREY * (storeys + (raise_progress if raising else 0.0))


# --- Growing ---------------------------------------------------------------

## Whether the village should pay for another storey now: every bed taken,
## whole, roofed and not burning, and not already raising one.
func wants_storey() -> bool:
	if raising or storeys >= Balance.TENEMENT_STOREYS or is_queued_for_deletion():
		return false
	prune()
	if residents.size() < capacity or not has_roof():
		return false
	var structure := Structure.of(self)
	if structure and structure.integrity < 0.999:
		return false
	return not (FireSystem.current and FireSystem.current.is_burning(self))


## The storey is paid for: it waits for someone to build it.
func begin_storey() -> void:
	raising = true
	raise_progress = 0.0
	_refresh()


## Whether someone can work on the new storey now.
func needs_raising() -> bool:
	if not raising or is_queued_for_deletion():
		return false
	var structure := Structure.of(self)
	if structure and structure.needs_repair():
		return false  # Mend it first; the work goes on after.
	return not (FireSystem.current and FireSystem.current.is_burning(self))


## [param seconds] of one follower's work on the new storey. Returns
## whether it is finished.
func raise_work(seconds: float) -> bool:
	if not raising:
		return false
	raise_progress = minf(raise_progress + seconds / Balance.TENEMENT_STOREY_WORK, 1.0)
	if raise_progress >= 1.0:
		raising = false
		raise_progress = 0.0
		storeys += 1
		capacity = storeys * Balance.TENEMENT_BEDS
		Sound.play(&"built", global_position)
		Settlement.tell_about(self, Quips.tenement_storey(storeys))
		_refresh()
		return true
	_place_storeys()
	return false


# --- Families --------------------------------------------------------------

## How many couples could be making children here: a woman and a man each,
## at most one to a storey.
func couples() -> int:
	var women := 0
	var men := 0
	for v in residents:
		if not is_instance_valid(v) or v.is_child or v.undead or not v.is_alive() or v.is_elder():
			continue
		if v.female:
			women += 1
		else:
			men += 1
	return mini(mini(women, men), storeys)


## Just outside the front door.
func door_point() -> Vector3:
	return to_global(Vector3(0.0, 0.0, FOOTPRINT.y * 0.5 + 1.4))


# --- Fire and falling ------------------------------------------------------

func flammability() -> float:
	return Balance.TENEMENT_FLAMMABILITY


func burn_duration() -> float:
	return Balance.HOUSE_BURN_TIME * (1.0 + Balance.TENEMENT_BURN_PER_STOREY * (storeys - 1))


func fire_extent() -> Vector3:
	return Vector3(FOOTPRINT.x, wall_height() + 1.6, FOOTPRINT.y)


func _process(delta: float) -> void:
	super(delta)
	_check_storeys()


## Brings down the top storeys its strength can no longer hold up: below
## (storeys - 1) / storeys, the top one falls.
func _check_storeys() -> void:
	var structure := Structure.of(self)
	if structure == null or storeys <= 1:
		return
	if structure.integrity >= float(storeys - 1) / float(storeys):
		return
	while storeys > 1 and structure.integrity < float(storeys - 1) / float(storeys):
		_fall_storey(structure)
	_refresh()


func on_damaged(_damage: float) -> void:
	_check_storeys()


## The top storey comes down on the street round it.
func _fall_storey(structure: Structure) -> void:
	var top := global_position + Vector3.UP * (PLINTH + STOREY * (storeys - 0.5))
	if raising:
		raising = false  # The work on the next one goes down with it.
		raise_progress = 0.0
	storeys -= 1
	capacity = storeys * Balance.TENEMENT_BEDS
	var burning := FireSystem.current != null and FireSystem.current.is_burning(self)
	for k: int in 4:
		var a := TAU * k / 4.0 + _fall_rng.randf_range(-0.4, 0.4)
		var out := Vector3(cos(a), 0.0, sin(a))
		structure.throw_rubble(top + out * 2.0, out * 4.0 + Vector3.UP * 1.5, 6, burning)
	Effects.dust(get_parent(), global_position, maxf(FOOTPRINT.x, FOOTPRINT.y) + 2.0)
	Sound.play(&"collapse", global_position)
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)
	# Whoever had a bed up there is homeless, and dies with it if in it.
	var crushed := 0
	prune()
	while residents.size() > capacity:
		var v: Villager = residents.pop_back()
		if not is_instance_valid(v):
			continue
		v.home = null
		if v.indoors:
			v.leave_house()
			v.die("crushed")
			crushed += 1
	# The street round it.
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.indoors or v.is_held:
			continue
		var local := to_local(v.global_position)
		if absf(local.x) > FOOTPRINT.x * 0.5 + Balance.TENEMENT_FALL_REACH or absf(local.z) > FOOTPRINT.y * 0.5 + Balance.TENEMENT_FALL_REACH:
			continue
		var away := Vector3(local.x, 0.0, local.z)
		away = global_transform.basis * (away.normalized() if away.length() > 0.1 else Vector3.BACK)
		if _fall_rng.randf() < Balance.TENEMENT_FALL_SPARED:
			v.knock(away * 5.0 + Vector3.UP * 2.5)
		else:
			v.die("crushed")
			crushed += 1
	Settlement.tell_about(self, Quips.tenement_storey_fell(storeys + 1, crushed))


## Burns to the ground. Everyone who lived there will have to find
## somewhere else.
func burn_out() -> void:
	Sound.play(&"collapse", global_position)
	Settlement.tell_about(self, Quips.burned_down("Tenement"))
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)
	Effects.scorch(get_parent(), global_position, FOOTPRINT + Vector2(2.0, 2.0))
	for villager in residents:
		if is_instance_valid(villager) and villager.home == self:
			villager.home = null
	residents.clear()
	queue_free()


# --- The look --------------------------------------------------------------

func _make_lamp() -> void:
	super()
	_fit_lamp()


## The lamp hangs halfway up, and reaches the whole block.
func _fit_lamp() -> void:
	if _lamp_light and _lamp_light.get_parent() == self:
		_lamp_light.position.y = wall_height() * 0.5
		_lamp_light.omni_range = LAMP_RANGE + wall_height() * 0.5


## Shows the storeys standing (and the one rising), lifts the roof onto the
## top, and fits the walls the hand and the damage see.
func _refresh() -> void:
	_place_storeys()
	var h := wall_height()
	(_collision.shape as BoxShape3D).size = Vector3(FOOTPRINT.x - 0.4, h, FOOTPRINT.y - 0.4)
	_collision.position = Vector3(0.0, h * 0.5, 0.0)
	var structure := Structure.of(self)
	if structure and structure.building:
		structure.refit()
		structure.visual_changed()
	_fit_lamp()


func _place_storeys() -> void:
	if _visual == null:
		return
	var rising := raise_progress if raising else 0.0
	place_storeys(_visual, storeys, rising)
	for level in [Lod.STAGE1, Lod.STAGE2]:
		var far := Lod.stage(self, level)
		if far:
			place_storeys(far, storeys, rising)


## Shows [param standing] storeys of [param visual] and [param rising] of the
## next, and sets the roof on top.
static func place_storeys(visual: Node3D, standing: int, rising: float) -> void:
	for k: int in Balance.TENEMENT_STOREYS:
		var storey := visual.find_child("storey_%d" % k, true, false) as Node3D
		if storey == null:
			continue
		storey.visible = k < standing or (k == standing and rising > 0.0)
		storey.scale.y = maxf(rising, 0.01) if k == standing else 1.0
	var roof := visual.find_child("roof", true, false) as Node3D
	if roof:
		if not roof.has_meta(&"base_y"):
			roof.set_meta(&"base_y", roof.position.y)
		roof.position.y = float(roof.get_meta(&"base_y")) + STOREY * (standing - 1 + rising)


## The tenement's look, [param standing] storeys high: the artist's model if
## there is one (AGENTS.md, WI-79), otherwise a placeholder block. All five
## storeys are built and the ones not standing hidden, so the block can grow
## without being rebuilt.
static func make_visual(standing := 1) -> Node3D:
	var root := Assets.instance_or_null(Assets.TENEMENT)
	if root == null:
		root = _placeholder()
	place_storeys(root, standing, 0.0)
	return root


static func _placeholder() -> Node3D:
	var root := Node3D.new()
	# The hut's own painted sets (WI-33), mapped onto the boxes from all
	# sides, so the block is built of the same clay, rock, bark and reed.
	var clay := _textured("clay", Color(1.0, 1.0, 1.0), VillageStyle.CLAY)
	var pale := _textured("clay", Color(1.18, 1.08, 0.98), Color(0.62, 0.34, 0.22))
	var stone := _textured("rock", Color(0.9, 0.9, 0.9), VillageStyle.STONE)
	var pole := _textured("bark", Color(1.0, 1.0, 1.0), VillageStyle.POLE, 1.2)
	var dark := VillageStyle.material(VillageStyle.DOORWAY)
	var cloths: Array[StandardMaterial3D] = [VillageStyle.material(Color(0.2, 0.22, 0.5)), VillageStyle.material(Color(0.72, 0.52, 0.22)), VillageStyle.material(Color(0.78, 0.72, 0.6)), VillageStyle.material(Color(0.55, 0.16, 0.14))]
	var w := FOOTPRINT.x - 0.6
	var d := FOOTPRINT.y - 0.8
	_box(root, Vector3(FOOTPRINT.x, PLINTH, FOOTPRINT.y - 0.2), Vector3(0.0, PLINTH * 0.5, 0.0), stone)
	for k: int in Balance.TENEMENT_STOREYS:
		var storey := Node3D.new()
		storey.name = "storey_%d" % k
		storey.position.y = PLINTH + STOREY * k
		root.add_child(storey)
		# Each storey set back a hand's breadth from the one below.
		var inset := 0.12 * k
		_box(storey, Vector3(w - inset, STOREY - 0.18, d - inset), Vector3(0.0, (STOREY - 0.18) * 0.5, 0.0), clay if k % 2 == 0 else pale)
		_box(storey, Vector3(w - inset + 0.2, 0.18, d - inset + 0.2), Vector3(0.0, STOREY - 0.09, 0.0), pole)  # The floor beams.
		var front := (d - inset) * 0.5
		var back := -front
		var side := (w - inset) * 0.5
		# Windows: two at the front and back, one at each end, with a glow
		# card behind each for the night.
		for x: float in [-1.9, 1.9]:
			_window(storey, Vector3(x, 1.3, front + 0.02), 0.0, "window_glow_%d_front_%d" % [k, int(x > 0)])
			_window(storey, Vector3(x, 1.3, back - 0.02), PI, "window_glow_%d_back_%d" % [k, int(x > 0)])
			# A bark lintel over each, and a sill.
			for z: float in [front + 0.06, back - 0.06]:
				_box(storey, Vector3(0.85, 0.12, 0.14), Vector3(x, 1.72, z), pole)
				_box(storey, Vector3(0.75, 0.07, 0.16), Vector3(x, 0.93, z), stone)
		_window(storey, Vector3(side + 0.02, 1.3, 0.0), PI * 0.5, "window_glow_%d_east" % k)
		_window(storey, Vector3(-side - 0.02, 1.3, 0.0), -PI * 0.5, "window_glow_%d_west" % k)
		for x: float in [side + 0.06, -side - 0.06]:
			_box(storey, Vector3(0.14, 0.12, 0.85), Vector3(x, 1.72, 0.0), pole)
		# Bark corner posts, the frame the clay is packed round.
		for cx: float in [-side, side]:
			for cz: float in [-front, front]:
				_box(storey, Vector3(0.22, STOREY, 0.22), Vector3(cx, STOREY * 0.5 - 0.09, cz), pole)
		if k == 0:
			# The street door: planks in a bark frame, stood a little open on
			# the dark inside.
			_box(storey, Vector3(1.3, 2.0, 0.3), Vector3(0.0, 1.0, front - 0.05), dark)
			_box(storey, Vector3(1.6, 0.18, 0.22), Vector3(0.0, 2.08, front + 0.06), pole)
			for x: float in [-0.72, 0.72]:
				_box(storey, Vector3(0.16, 2.0, 0.22), Vector3(x, 1.0, front + 0.06), pole)
			var leaf := _box(storey, Vector3(0.95, 1.85, 0.08), Vector3(0.0, 0.95, 0.0), pole)
			leaf.position = Vector3(-0.62 + 0.47 * cos(0.5), 0.95, front + 0.1 + 0.47 * sin(0.5))
			leaf.rotation.y = -0.5
			for y: float in [0.45, 1.45]:
				_box(leaf, Vector3(0.9, 0.1, 0.06), Vector3(0.0, y - 0.95, 0.06), stone)
			continue
		# A gallery along the front, a rail, and a ladder up to it.
		_box(storey, Vector3(w - inset, 0.12, 0.9), Vector3(0.0, 0.0, front + 0.45), pole)
		_box(storey, Vector3(w - inset, 0.08, 0.08), Vector3(0.0, 0.9, front + 0.86), pole)
		for x: float in [-(w - inset) * 0.5 + 0.1, 0.0, (w - inset) * 0.5 - 0.1]:
			_box(storey, Vector3(0.1, 0.95, 0.1), Vector3(x, 0.47, front + 0.86), pole)
		var lx := (2.6 if k % 2 == 1 else -2.6)
		_box(storey, Vector3(0.08, STOREY + 0.4, 0.08), Vector3(lx - 0.25, -STOREY * 0.5 + 0.1, front + 0.65), pole)
		_box(storey, Vector3(0.08, STOREY + 0.4, 0.08), Vector3(lx + 0.25, -STOREY * 0.5 + 0.1, front + 0.65), pole)
		for r: int in 6:
			_box(storey, Vector3(0.5, 0.05, 0.05), Vector3(lx, -STOREY + 0.35 + r * 0.42, front + 0.65), pole)
		# Washing on a line under the gallery above's beams.
		_box(storey, Vector3(w - inset - 1.0, 0.02, 0.02), Vector3(0.0, STOREY - 0.35, front + 0.8), pole)
		for c: int in 4:
			var cx := -2.4 + c * 1.5 + (0.3 if k % 2 == 0 else 0.0)
			_box(storey, Vector3(0.55, 0.6, 0.03), Vector3(cx, STOREY - 0.68, front + 0.8), cloths[(c + k) % cloths.size()])
	# The roof: a low reed hip with a smoke hole, sitting on the ground
	# storey (the game lifts it onto the top one).
	var roof := Node3D.new()
	roof.name = "roof"
	roof.position.y = PLINTH + STOREY
	root.add_child(roof)
	var reed := _textured("reed", Color(0.72, 0.62, 0.52), VillageStyle.REED, 0.8)
	# A thatched hip: a four-sided cone turned square to the walls and
	# stretched over the footprint, with a thick eave.
	var hip := CylinderMesh.new()
	hip.top_radius = 0.0
	hip.bottom_radius = 1.0
	hip.height = 1.0
	hip.radial_segments = 4
	hip.rings = 1
	var thatch := MeshInstance3D.new()
	thatch.mesh = hip
	thatch.material_override = reed
	thatch.rotation.y = PI * 0.25
	thatch.scale = Vector3((w * 0.5 + 0.7) * 1.4142, 2.4, (d * 0.5 + 0.7) * 1.4142)
	thatch.position.y = 1.05
	roof.add_child(thatch)
	_box(roof, Vector3(w + 1.2, 0.2, d + 1.2), Vector3(0.0, -0.05, 0.0), reed)  # The eave's edge.
	_box(roof, Vector3(0.7, 0.9, 0.7), Vector3(1.1, 1.75, -0.6), clay)  # The chimney.
	_box(roof, Vector3(0.85, 0.12, 0.85), Vector3(1.1, 2.24, -0.6), stone)
	var smoke := Marker3D.new()
	smoke.name = "Smoke"
	smoke.position = Vector3(1.1, 2.35, -0.6)
	roof.add_child(smoke)
	return root


## A material from the hut's [param set] textures (WI-33), tinted by
## [param tint] and mapped from all sides at [param scale] tiles a metre;
## the flat [param fallback] colour without them.
static func _textured(set_name: String, tint: Color, fallback: Color, scale := 0.45) -> StandardMaterial3D:
	var albedo := Assets.texture_or_null("res://assets/models/buildings/house_%s_albedo.png" % set_name)
	if albedo == null:
		return VillageStyle.material(fallback)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = albedo
	mat.albedo_color = tint
	var normal := Assets.texture_or_null("res://assets/models/buildings/house_%s_normal.png" % set_name)
	if normal:
		mat.normal_enabled = true
		mat.normal_texture = normal
	var rough := Assets.texture_or_null("res://assets/models/buildings/house_%s_roughness.png" % set_name)
	if rough:
		mat.roughness_texture = rough
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * scale
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat


static func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = box
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)
	return mi


static func _window(parent: Node3D, at: Vector3, turn: float, glow_name: String) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.55, 0.7)
	var mi := MeshInstance3D.new()
	mi.name = glow_name
	mi.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.08, 0.05, 0.035)
	mat.emission_enabled = true
	mat.emission = LAMP_COLOR
	mat.emission_energy_multiplier = 0.0
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	mi.rotation.y = turn
	parent.add_child(mi)
