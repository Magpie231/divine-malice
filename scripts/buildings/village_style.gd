class_name VillageStyle
## Placeholder pieces in the village's look (see the approved style frames
## in docs/art): red clay walls on dark stone bases under broad scooped
## roofs of woven reed, with cobalt clay jars about the place. Shared by
## the house and storehouse placeholders until Sol/Astra's models arrive.

const CLAY := Color(0.52, 0.24, 0.15)
const STONE := Color(0.24, 0.24, 0.26)
const REED := Color(0.30, 0.19, 0.12)
const POLE := Color(0.55, 0.42, 0.22)
const COBALT := Color(0.13, 0.17, 0.52)
const DOORWAY := Color(0.07, 0.05, 0.04)

static var _materials := {}


## A clay building of [param footprint] (x, z) metres: a stone plinth, clay
## walls of [param wall_height] with rounded corners, a doorway on +Z, and
## a scooped reed roof that rises towards the front.
static func clay_building(footprint: Vector2, wall_height: float, roof_height: float) -> Node3D:
	var root := Node3D.new()
	var half := footprint * 0.5
	var plinth := 0.7
	_add(root, _oval(1.0, 1.04, plinth), Vector3(0.0, plinth * 0.5, 0.0), material(STONE), Vector3(half.x, 1.0, half.y))
	_add(root, _oval(0.92, 0.97, wall_height), Vector3(0.0, plinth + wall_height * 0.5, 0.0), material(CLAY), Vector3(half.x, 1.0, half.y))
	var door := BoxMesh.new()
	door.size = Vector3(minf(1.3, footprint.x * 0.25), minf(1.9, plinth + wall_height - 0.3), 0.3)
	_add(root, door, Vector3(0.0, door.size.y * 0.5, half.y * 0.96), material(DOORWAY))
	# The roof: a shallow reed shell overhanging the walls a little, tipped
	# up at the front like a scoop so the clay shows below it.
	var shell := SphereMesh.new()
	shell.is_hemisphere = true
	shell.radius = 1.0
	shell.height = 1.0
	shell.radial_segments = 10
	shell.rings = 4
	var top := plinth + wall_height
	var roof := _add(root, shell, Vector3(0.0, top - 0.1, -0.15), material(REED), Vector3(half.x * 1.06, roof_height, half.y * 1.06))
	roof.rotation.x = -0.22
	roof.name = "roof"  # It can fall in (Structure).
	return root


## A cobalt clay jar about [param height] tall, standing at [param at].
static func jar(parent: Node3D, at: Vector3, height := 0.9) -> void:
	var body := SphereMesh.new()
	body.radius = height * 0.38
	body.height = height
	body.radial_segments = 8
	body.rings = 4
	_add(parent, body, at + Vector3(0.0, height * 0.5, 0.0), material(COBALT))


static func material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.95
		_materials[color] = m
	return _materials[color]


static func _oval(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 10  # Chunky facets, in the period style.
	return mesh


static func _add(parent: Node3D, mesh: Mesh, at: Vector3, mat: Material, scale := Vector3.ONE) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = mat
	instance.position = at
	instance.scale = scale
	parent.add_child(instance)
	return instance
