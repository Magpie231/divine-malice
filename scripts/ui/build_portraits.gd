class_name BuildPortraits
extends Node
## The build menu's portraits (roadmap 66; WI-70): a picture of each
## finished building from the game's own three-quarter camera, shown beside
## its name, cost and what it does, and as the thumbnail on its button.
##
## The artist's portrait is used where it exists (assets/ui/buildings/);
## otherwise one is rendered here, once, from the building's own model in a
## small world of its own: a warm afternoon sun from the front-left, a patch
## of its ground fading to the panel's dark.

const DIR := "res://assets/ui/buildings/"
## Rendered at twice the size the detail pane shows it (128 × 96).
const RENDER_SIZE := Vector2i(256, 192)
const FILES := {
	BuildingDefs.Kind.HOUSE: "house", BuildingDefs.Kind.FIELD: "field", BuildingDefs.Kind.TEMPLE: "temple",
	BuildingDefs.Kind.ALTAR: "altar", BuildingDefs.Kind.BARRACKS: "barracks", BuildingDefs.Kind.NURSERY: "nursery",
	BuildingDefs.Kind.PEST_HOUSE: "pest_house", BuildingDefs.Kind.WELL: "well", BuildingDefs.Kind.IDOL: "idol",
	BuildingDefs.Kind.CAMP: "woodcutters_camp", BuildingDefs.Kind.QUARRY: "quarry", BuildingDefs.Kind.PEN: "goat_pen",
	BuildingDefs.Kind.RANGE: "archery_range", BuildingDefs.Kind.BRAZIER: "brazier", BuildingDefs.Kind.GRANARY: "granary",
	BuildingDefs.Kind.MORGUE: "morgue", BuildingDefs.Kind.WATCHTOWER: "watchtower", BuildingDefs.Kind.GIBBET: "gibbet",
	BuildingDefs.Kind.FISHING_HUT: "fishing_hut", BuildingDefs.Kind.SHIPYARD: "shipyard", BuildingDefs.Kind.PIT: "torture_pit",
	BuildingDefs.Kind.ARENA: "arena", BuildingDefs.Kind.PRISON: "prison", BuildingDefs.Kind.MONUMENT: "monument",
	BuildingDefs.Kind.TENEMENT: "tenement", BuildingDefs.Kind.GRAVEYARD: "graveyard", BuildingDefs.Kind.LODGE: "hunting_lodge",
}
const SANDY := [BuildingDefs.Kind.FISHING_HUT, BuildingDefs.Kind.SHIPYARD]
const EARTH := Color(0.47, 0.25, 0.16)
const SAND := Color(0.74, 0.64, 0.46)
const BACKDROP := Color(0.075, 0.058, 0.066)

var _portraits := {}


## The portrait file name for [param kind] (without the folder).
static func file_name(kind: int) -> String:
	return str(FILES.get(kind, "")) + ".png"


## The artist's portrait of [param kind], or null.
static func painted(kind: int) -> Texture2D:
	return Assets.texture_or_null(DIR + file_name(kind))


## The portrait of [param kind]: the artist's, or one rendered here.
func portrait(kind: int) -> Texture2D:
	if _portraits.has(kind):
		return _portraits[kind]
	var texture := painted(kind)
	if texture == null:
		texture = _render(kind)
	_portraits[kind] = texture
	return texture


func _render(kind: int) -> Texture2D:
	var viewport := SubViewport.new()
	viewport.name = "Portrait_%s" % FILES.get(kind, kind)
	viewport.size = RENDER_SIZE
	viewport.own_world_3d = true
	viewport.transparent_bg = false
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)
	var footprint := BuildingDefs.size(kind)
	var tall := maxf(BuildingDefs.height(kind), 1.0)
	var reach := 0.5 * Vector3(footprint.x, tall, footprint.y).length()
	# The world: a backdrop the colour of the panel, a little sky light.
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = BACKDROP
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.62, 0.72)
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	viewport.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.88, 0.7)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-42.0, -55.0, 0.0)
	viewport.add_child(sun)
	# Its ground, fading to the backdrop at the edge.
	var ground := MeshInstance3D.new()
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * reach * 3.2
	ground.mesh = disc
	var gradient := Gradient.new()
	var soil: Color = SAND if kind in SANDY else EARTH
	gradient.set_color(0, soil)
	gradient.set_color(1, BACKDROP)
	gradient.add_point(0.55, soil.lerp(BACKDROP, 0.35))
	var fade := GradientTexture2D.new()
	fade.gradient = gradient
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(1.0, 0.5)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_texture = fade
	ground_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ground.material_override = ground_material
	viewport.add_child(ground)
	# The building.
	var model := model_for(kind, footprint)
	if model:
		viewport.add_child(model)
	# The game's camera: about 50° down, from the front-left.
	var camera := Camera3D.new()
	camera.fov = 30.0
	var aim := Vector3(0.0, tall * 0.32, 0.0)
	var down := deg_to_rad(50.0)
	var turn := deg_to_rad(-35.0)
	var away := Vector3(sin(turn) * cos(down), sin(down), cos(turn) * cos(down))
	var distance := reach / sin(deg_to_rad(camera.fov * 0.5)) * 0.95
	camera.position = aim + away * distance
	viewport.add_child(camera)
	camera.look_at(aim, Vector3.UP)
	camera.current = true
	return viewport.get_texture()


## The finished building of [param kind] as a model of its own: one look
## of the hut, the field in leaf. The placement ghost uses it too.
static func model_for(kind: int, footprint: Vector2) -> Node3D:
	var model := BuildingDefs.make_visual(kind)
	if model:
		House.pick_variant(model, Vector3.ZERO)
		return model
	if kind == BuildingDefs.Kind.FIELD:
		var art := Assets.instance_or_null(Assets.FIELD)
		if art:
			art.scale = Vector3(footprint.x / 14.0, 1.0, footprint.y / 10.0)
			# Growing, not ripe or cut (WI-08).
			for stage: String in ["Crops_ripe", "Crops_stubble"]:
				var hidden := art.find_child(stage, true, false) as Node3D
				if hidden:
					hidden.visible = false
			return art
		# Soil and rows of millet.
		var field := Node3D.new()
		var soil := MeshInstance3D.new()
		var slab := BoxMesh.new()
		slab.size = Vector3(footprint.x, 0.12, footprint.y)
		soil.mesh = slab
		var dirt := StandardMaterial3D.new()
		dirt.albedo_color = Color(0.36, 0.2, 0.12)
		soil.material_override = dirt
		field.add_child(soil)
		var green := StandardMaterial3D.new()
		green.albedo_color = Color(0.42, 0.52, 0.2)
		for row: int in 7:
			var crop := MeshInstance3D.new()
			var strip := BoxMesh.new()
			strip.size = Vector3(footprint.x - 1.0, 0.7, 0.5)
			crop.mesh = strip
			crop.material_override = green
			crop.position = Vector3(0.0, 0.4, -footprint.y * 0.5 + 1.0 + row * (footprint.y - 2.0) / 6.0)
			field.add_child(crop)
		return field
	return null
