class_name Field
extends StaticBody3D
## A crop field. Farmers work it for food. The placeholder is tilled earth,
## draped over the terrain, with rows of crops. It burns readily, and lies
## fallow for a while afterwards.

const COLLISION_LAYER := 8
## Red earth, as in the style frames.
const SOIL_COLOR := Color(0.42, 0.22, 0.13)

@export var size := Vector2(14.0, 10.0)

var terrain: Terrain
var work_slots := WorkSlots.new(Balance.FIELD_WORKERS)
## Seconds until a burnt field has crops again. 0 when growing.
var fallow_time := 0.0
## How well watered the crops are, 0 (parched) to 1 (soaked).
var moisture := Balance.MOISTURE_BASE
## Whether a frost lies on it: a poor harvest until the thaw.
var frosted := false

var _crops: Node3D
## The artist's ripe and stubble crops, shown at harvest and in the hungry
## months in place of Crops, if the model has them (WI-74).
var _ripe: Node3D
var _stubble: Node3D
## The season the crops show.
var _season := -1
## The crops by season, where the model has no ripe or stubble crops of
## its own: green in the rains, gold at harvest, straw in the dry, cut to
## stubble in the hungry months (a tint over the crops' own colour, and
## their height).
const CROP_TINTS := [Color(0.94, 1.0, 0.9), Color(1.0, 1.0, 1.0), Color(1.0, 0.92, 0.75), Color(0.78, 0.7, 0.58)]
const CROP_HEIGHTS := [0.85, 1.0, 0.9, 0.3]
## The crops' own materials (made the field's own) and their colours.
var _crop_materials: Dictionary[StandardMaterial3D, Color] = {}
var _crops_scale := Vector3.ONE
var _soil_materials: Dictionary[StandardMaterial3D, Color] = {}
var _visuals: Array[Node] = []  # What _build_placeholder made, to lay again.
## The artist's meshes laid over the ground, each holding its flat surfaces
## (meta FLAT), so the land moving lays them again without loading the
## model afresh.
var _draped: Array[MeshInstance3D] = []
const FLAT := &"flat_surfaces"
## Where each crop vertex takes its ground from in the drape grid (meta).
const CELLS := &"drape_cells"
## Laid while hidden: to be laid again when it shows (meta).
const STALE := &"drape_stale"
## Crops are laid over ground samples this far apart (metres), with a
## margin of DRAPE_MARGIN round the plot: tens of thousands of stem
## vertices each read one sample rather than the ground itself.
const DRAPE_STEP := 0.25
const DRAPE_MARGIN := 1.0
var _grid := PackedFloat32Array()
var _grid_size := Vector2i.ZERO


func _ready() -> void:
	add_to_group("fields")
	add_to_group("flammable")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, 0.4, size.y)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)
	_build_placeholder.call_deferred()


func footprint_radius() -> float:
	return minf(size.x, size.y) * 0.5


func can_be_worked() -> bool:
	return fallow_time <= 0.0


## Whether [param point] is on the field (in x and z).
func contains(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(local.x) <= size.x * 0.5 and absf(local.z) <= size.y * 0.5


## A stampede has gone through it: the crops are flattened and it lies
## fallow a while. Returns whether there was anything to flatten.
func trample() -> bool:
	if fallow_time > 0.0:
		return false
	return strip(Balance.FIELD_TRAMPLE_TIME)


## Eaten bare (locusts) or swamped with salt water (a tidal wave): no crops
## for at least [param seconds]. Returns whether anything was growing.
func strip(seconds: float) -> bool:
	var growing := fallow_time <= 0.0
	fallow_time = maxf(fallow_time, seconds)
	if growing:
		_show_crops()
		_tint_soil()
	return growing


## How much a harvest from this field yields, compared with normal.
func yield_factor() -> float:
	var blight := 1.0 - (Corruption.current.at(global_position) * Balance.CORRUPT_FIELD_CUT if Corruption.current else 0.0)
	var barren := Balance.CURSE_BARREN_YIELD if Curse.of(self, Curse.Kind.BARREN) else 1.0
	return _weather_yield() * blight * barren * Granary.yield_for(self) * Seasons.yield_for(self) * Wildlife.nibble_at(global_position)


## The weather's part of the harvest: frost, drought and rain.
func _weather_yield() -> float:
	if frosted:
		return Balance.COLD_FIELD_YIELD
	# Ordinary weather gives an ordinary harvest; drought cuts it, rain helps.
	var base := Balance.MOISTURE_BASE
	if moisture <= base:
		return lerpf(Balance.FIELD_YIELD_DRY, 1.0, moisture / base)
	return lerpf(1.0, Balance.FIELD_YIELD_WET, clampf((moisture - base) / (0.8 - base), 0.0, 1.0))


## Rain waters the field; otherwise it follows the island's climate, and
## dries out fast in a heatwave. Called by the weather.
func weather(rain: float, climate: float, heat: bool, dt: float, freezing := false) -> void:
	frosted = freezing
	if rain > 0.0 and not freezing:  # Snow lies on the crops and waters nothing.
		moisture += rain * Balance.FIELD_RAIN_RATE * dt
	else:
		var goal := 0.0 if heat else climate
		var rate := Balance.FIELD_DRYING_RATE * (3.0 if heat else 1.0)
		moisture = move_toward(moisture, goal, rate * dt)
	moisture = clampf(moisture, 0.0, 1.0)
	if fallow_time <= 0.0:
		_tint_soil()


func _physics_process(delta: float) -> void:
	if fallow_time <= 0.0:
		return
	fallow_time -= delta
	if fallow_time <= 0.0:
		fallow_time = 0.0
		_show_crops()
		_tint_soil()


# --- Fire ---------------------------------------------------------------

func flammability() -> float:
	return 0.0 if fallow_time > 0.0 else 0.6


func burn_duration() -> float:
	return 14.0


func fire_extent() -> Vector3:
	return Vector3(size.x * 0.8, 1.5, size.y * 0.8)


## The crops are gone; the field lies black and fallow until they regrow.
func burn_out() -> void:
	fallow_time = Balance.FIELD_REGROW_TIME
	_show_crops()  # Hides the ripe heads and the stubble as well as the crops.
	_tint_soil()
	Settlement.tell_about(self, Quips.burned_down("Field"))


func _tint_soil() -> void:
	var dry := clampf(0.5 - moisture, 0.0, 0.5) * 2.0
	var wet := clampf(moisture - 0.5, 0.0, 0.5) * 0.6
	for material: StandardMaterial3D in _soil_materials:
		var base := _soil_materials[material]
		material.albedo_color = base * Color(0.26, 0.22, 0.23) if fallow_time > 0.0 \
			else base.lerp(base.lightened(0.25), dry).darkened(wet)


## A random spot among the crops.
func work_position(_from: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var local := Vector3(rng.randf_range(-0.4, 0.4) * size.x, 0.0, rng.randf_range(-0.4, 0.4) * size.y)
	return global_transform * local


func _ground(local_x: float, local_z: float) -> float:
	if terrain == null:
		return 0.0
	var p := global_transform * Vector3(local_x, 0.0, local_z)
	return terrain.height_at(p.x, p.z) - global_position.y


## Attach before draping so the cheaper rows inherit the crop's growth and
## visibility, and share the same terrain, fire and seasonal colour updates.
func _add_far_rows(custom: Node3D) -> void:
	if not Lod.enabled:
		return
	for level in [1, 2]:
		var path := Assets.FIELD.get_basename() + "_lod%d.glb" % level
		if not ResourceLoader.exists(path):
			continue
		var model := Assets.instance_or_null(path)
		if not model:
			continue
		for label in ["Soil", "Crops", "Crops_ripe", "Crops_stubble"]:
			var source := custom.find_child(label, true, false) as MeshInstance3D
			var part := model.find_child(label, true, false) as MeshInstance3D
			if not source or not part:
				continue
			var previous := source.get_node_or_null("Lod1") as MeshInstance3D
			if not previous:
				previous = source
			part.owner = null
			part.name = "Lod%d" % level
			part.reparent(source, false)
			part.set_meta(Lod.META, true)
			part.visibility_range_begin = Balance.LOD_NEAR if level == 1 else Balance.LOD_FAR
			part.visibility_range_begin_margin = Balance.LOD_MARGIN
			previous.visibility_range_end = part.visibility_range_begin
			previous.visibility_range_end_margin = Balance.LOD_MARGIN
			if level == 2:
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.free()


func _build_placeholder() -> void:
	var custom := Assets.instance_or_null(Assets.FIELD)
	if custom:
		_grid.clear()
		custom.scale = Vector3(size.x / 14.0, 1.0, size.y / 10.0)
		add_child(custom)
		_visuals.append(custom)
		# The artist's crops are a child named "Crops" (see AGENTS.md, WI-08).
		_crops = custom.find_child("Crops", true, false) as Node3D
		_ripe = custom.find_child("Crops_ripe", true, false) as Node3D
		_stubble = custom.find_child("Crops_stubble", true, false) as Node3D
		if _crops:
			_crops_scale = _crops.scale
		_add_far_rows(custom)
		for instance: MeshInstance3D in custom.find_children("*", "MeshInstance3D", true, false):
			if terrain:
				_drape_mesh(instance)
			if _is_crop(instance):
				for surface: int in instance.get_surface_override_material_count():
					var crop := instance.mesh.surface_get_material(surface) as StandardMaterial3D
					if crop:
						var own := crop.duplicate() as StandardMaterial3D
						instance.set_surface_override_material(surface, own)
						_crop_materials[own] = own.albedo_color
				continue
			for surface: int in instance.get_surface_override_material_count():
				var material := instance.mesh.surface_get_material(surface) as StandardMaterial3D
				if material:
					var local := material.duplicate() as StandardMaterial3D
					instance.set_surface_override_material(surface, local)
					_soil_materials[local] = local.albedo_color
		_tint_soil()
		_show_crops()
		return
	# Soil: a grid that follows the ground, lifted slightly.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := ceili(size.x)
	var nz := ceili(size.y)
	for j: int in nz:
		for i: int in nx:
			var x0 := -size.x * 0.5 + size.x * i / nx
			var x1 := -size.x * 0.5 + size.x * (i + 1) / nx
			var z0 := -size.y * 0.5 + size.y * j / nz
			var z1 := -size.y * 0.5 + size.y * (j + 1) / nz
			var a := Vector3(x0, _ground(x0, z0) + 0.06, z0)
			var b := Vector3(x1, _ground(x1, z0) + 0.06, z0)
			var c := Vector3(x0, _ground(x0, z1) + 0.06, z1)
			var d := Vector3(x1, _ground(x1, z1) + 0.06, z1)
			for v: Vector3 in [a, b, c, b, d, c]:
				st.add_vertex(v)
	st.generate_normals()
	var soil := MeshInstance3D.new()
	soil.mesh = st.commit()
	var soil_material := _material(SOIL_COLOR)
	_soil_materials[soil_material] = SOIL_COLOR
	soil.material_override = soil_material
	add_child(soil)
	_visuals.append(soil)
	# Crops: rows of small tufts.
	# Millet: tall thin stalks with a heavy golden head.
	var tuft := BoxMesh.new()
	tuft.size = Vector3(0.3, 1.1, 0.3)
	var crops := MultiMesh.new()
	crops.transform_format = MultiMesh.TRANSFORM_3D
	crops.mesh = tuft
	var rows := int(size.y / 1.25)
	var per_row := int(size.x / 0.9)
	crops.instance_count = rows * per_row
	var k := 0
	for r: int in rows:
		for c: int in per_row:
			var x := -size.x * 0.5 + 0.6 + c * 0.9
			var z := -size.y * 0.5 + 0.7 + r * 1.25
			var basis := Basis(Vector3.UP, float(k) * 1.7).scaled(Vector3.ONE * (0.8 + 0.4 * fmod(k * 0.618, 1.0)))
			crops.set_instance_transform(k, Transform3D(basis, Vector3(x, _ground(x, z) + 0.5, z)))
			k += 1
	var crop_instance := MultiMeshInstance3D.new()
	crop_instance.multimesh = crops
	var crop_material := _material(Color(0.62, 0.50, 0.24))
	crop_instance.material_override = crop_material
	_crop_materials[crop_material] = crop_material.albedo_color
	add_child(crop_instance)
	_visuals.append(crop_instance)
	_crops = crop_instance
	_show_crops()


## Lays the field over the ground again, after the land under it moved.
func redrape() -> void:
	if _visuals.is_empty():
		return  # Not laid yet: it will be, over the ground as it is then.
	if not _draped.is_empty():
		_grid.clear()
		for instance in _draped:
			if is_instance_valid(instance):
				_drape_mesh(instance)
		_grid.clear()
		return
	for node in _visuals:
		if is_instance_valid(node):
			node.free()
	_visuals.clear()
	_draped.clear()
	_soil_materials.clear()
	_crop_materials.clear()
	_crops = null
	_ripe = null
	_stubble = null
	_build_placeholder()  # Shows the crops the season and any fallow call for.
	_tint_soil()


## Each plot has its own surface because the ground underneath can slope.
## The first time, the mesh's flat surfaces are kept on the instance; laying
## it again (the land moved) starts from them. Hidden crops (another
## season's) wait until they show.
func _drape_mesh(instance: MeshInstance3D) -> void:
	if not instance.has_meta(FLAT):
		var source := instance.mesh as ArrayMesh
		if source == null:
			return
		var flat := []
		for surface: int in source.get_surface_count():
			flat.append([source.surface_get_primitive_type(surface), source.surface_get_arrays(surface), source.surface_get_material(surface)])
		instance.set_meta(FLAT, flat)
		_draped.append(instance)
	elif not instance.is_visible_in_tree():
		instance.set_meta(STALE, true)
		return
	instance.remove_meta(STALE)
	var to_field := global_transform.affine_inverse() * instance.global_transform
	# Lifting a vertex by h in the field's space lifts it by up * h in its own.
	var up := to_field.affine_inverse().basis.y
	var crop := _is_crop(instance)
	var to_world := global_transform
	var base := global_position.y
	if crop and _grid.is_empty():
		_lay_grid()
	var cells: Array = instance.get_meta(CELLS, [])
	var flat: Array = instance.get_meta(FLAT)
	var draped := ArrayMesh.new()
	for s: int in flat.size():
		var entry: Array = flat[s]
		var arrays: Array = (entry[1] as Array).duplicate()
		var source: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var vertices := source.duplicate()
		if crop:
			if cells.size() <= s:
				cells.append(_grid_cells(source, to_field))
			var at: PackedInt32Array = cells[s]
			for i: int in vertices.size():
				vertices[i] += up * _grid[at[i]]
		else:
			for i: int in vertices.size():
				var local := to_field * source[i]
				var p := to_world * Vector3(local.x, 0.0, local.z)
				vertices[i] += up * ((terrain.height_at(p.x, p.z) - base) if terrain else 0.0)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		draped.add_surface_from_arrays(entry[0], arrays)
		draped.surface_set_material(draped.get_surface_count() - 1, entry[2])
	if crop:
		instance.set_meta(CELLS, cells)
	instance.mesh = draped


## Samples the ground under the plot for the crops (see DRAPE_STEP).
func _lay_grid() -> void:
	var span := size + Vector2.ONE * DRAPE_MARGIN * 2.0
	_grid_size = Vector2i(ceili(span.x / DRAPE_STEP) + 1, ceili(span.y / DRAPE_STEP) + 1)
	_grid.resize(_grid_size.x * _grid_size.y)
	var corner := -span * 0.5
	for j: int in _grid_size.y:
		for i: int in _grid_size.x:
			_grid[j * _grid_size.x + i] = _ground(corner.x + i * DRAPE_STEP, corner.y + j * DRAPE_STEP)


## The drape grid's sample nearest each of [param vertices] (the mesh's own
## space, taken into the field's by [param to_field]).
func _grid_cells(vertices: PackedVector3Array, to_field: Transform3D) -> PackedInt32Array:
	if _grid.is_empty():
		_lay_grid()
	var corner := -(size + Vector2.ONE * DRAPE_MARGIN * 2.0) * 0.5
	var out := PackedInt32Array()
	out.resize(vertices.size())
	for k: int in vertices.size():
		var local := to_field * vertices[k]
		var i := clampi(roundi((local.x - corner.x) / DRAPE_STEP), 0, _grid_size.x - 1)
		var j := clampi(roundi((local.z - corner.y) / DRAPE_STEP), 0, _grid_size.y - 1)
		out[k] = j * _grid_size.x + i
	return out


## Lays any crops that were hidden when the land last moved and show now.
func _drape_stale() -> void:
	var any := false
	for instance in _draped:
		if is_instance_valid(instance) and instance.has_meta(STALE) and instance.is_visible_in_tree():
			if not any:
				_grid.clear()
				any = true
			_drape_mesh(instance)
	if any:
		_grid.clear()


func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	return m


# --- The seasons ----------------------------------------------------------

## Shows the crops as they are in [param season] (roadmap 64).
func show_season(season: int) -> void:
	_season = season
	_show_crops()


## Which crops show: none while the field lies fallow; otherwise the
## artist's ripe or stubble crops in their season, or the placeholder's
## coloured and cut down for it.
func _show_crops() -> void:
	if _season < 0:
		_season = Seasons.current.season() if Seasons.current else 0
	var growing := fallow_time <= 0.0
	var ripe := growing and _ripe != null and _season == Seasons.Season.HARVEST
	var stubble := growing and _stubble != null and _season == Seasons.Season.HUNGRY
	if _ripe:
		_ripe.visible = ripe
	if _stubble:
		_stubble.visible = stubble
	if _crops == null:
		return
	_crops.visible = growing and not ripe and not stubble
	var tint: Color = CROP_TINTS[_season] if _ripe == null or _season != Seasons.Season.HARVEST else Color.WHITE
	for material: StandardMaterial3D in _crop_materials:
		material.albedo_color = _crop_materials[material] * tint
	var height: float = CROP_HEIGHTS[_season] if _stubble == null else 1.0
	_crops.scale = Vector3(_crops_scale.x, _crops_scale.y * height, _crops_scale.z)
	_drape_stale()


func _is_crop(node: Node) -> bool:
	for crops: Node3D in [_crops, _ripe, _stubble]:
		if crops and (node == crops or crops.is_ancestor_of(node)):
			return true
	return false


## The crops' colour now (the first of their materials), for tests.
func crop_color() -> Color:
	for material: StandardMaterial3D in _crop_materials:
		return material.albedo_color
	return Color.BLACK

