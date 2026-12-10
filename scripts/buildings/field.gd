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

var _crops: Node3D
var _soil_material: StandardMaterial3D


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


## How much a harvest from this field yields, compared with normal.
func yield_factor() -> float:
	# Ordinary weather gives an ordinary harvest; drought cuts it, rain helps.
	var base := Balance.MOISTURE_BASE
	if moisture <= base:
		return lerpf(Balance.FIELD_YIELD_DRY, 1.0, moisture / base)
	return lerpf(1.0, Balance.FIELD_YIELD_WET, clampf((moisture - base) / (0.8 - base), 0.0, 1.0))


## Rain waters the field; otherwise it follows the island's climate, and
## dries out fast in a heatwave. Called by the weather.
func weather(rain: float, climate: float, heat: bool, dt: float) -> void:
	if rain > 0.0:
		moisture += rain * Balance.FIELD_RAIN_RATE * dt
	else:
		var goal := 0.0 if heat else climate
		var rate := Balance.FIELD_DRYING_RATE * (3.0 if heat else 1.0)
		moisture = move_toward(moisture, goal, rate * dt)
	moisture = clampf(moisture, 0.0, 1.0)
	if _soil_material and fallow_time <= 0.0:
		# Wet soil is darker; parched soil pales.
		_soil_material.albedo_color = SOIL_COLOR.lerp(Color(0.60, 0.45, 0.32), clampf(0.5 - moisture, 0.0, 0.5) * 2.0).darkened(clampf(moisture - 0.5, 0.0, 0.5) * 0.6)


func _physics_process(delta: float) -> void:
	if fallow_time <= 0.0:
		return
	fallow_time -= delta
	if fallow_time <= 0.0:
		fallow_time = 0.0
		if _crops:
			_crops.visible = true
		if _soil_material:
			_soil_material.albedo_color = SOIL_COLOR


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
	if _crops:
		_crops.visible = false
	if _soil_material:
		_soil_material.albedo_color = Color(0.10, 0.08, 0.07)
	Settlement.tell_about(self, Quips.burned_down("Field"))


## A random spot among the crops.
func work_position(_from: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var local := Vector3(rng.randf_range(-0.4, 0.4) * size.x, 0.0, rng.randf_range(-0.4, 0.4) * size.y)
	return global_transform * local


func _ground(local_x: float, local_z: float) -> float:
	if terrain == null:
		return 0.0
	var p := global_transform * Vector3(local_x, 0.0, local_z)
	return terrain.height_at(p.x, p.z) - global_position.y


func _build_placeholder() -> void:
	var custom := Assets.instance_or_null(Assets.FIELD)
	if custom:
		add_child(custom)
		# The artist's crops are a child named "Crops" (see AGENTS.md, WI-08).
		_crops = custom.find_child("Crops", true, false) as Node3D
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
	_soil_material = _material(SOIL_COLOR)
	soil.material_override = _soil_material
	add_child(soil)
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
	crop_instance.material_override = _material(Color(0.62, 0.50, 0.24))
	add_child(crop_instance)
	_crops = crop_instance


func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	return m
