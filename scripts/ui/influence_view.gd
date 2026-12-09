class_name InfluenceView
extends MeshInstance3D
## Draws the edge of the god's influence as a glowing ribbon on the
## ground: the outline of the union of the settlement's influence circles.
## Shown while the player is placing a building or casting a miracle.

const WIDTH := 0.7
const LIFT := 0.35
## Metres between points along each circle.
const STEP := 3.0
const COLOR := Color(0.95, 0.20, 0.30, 0.55)

var settlement: Settlement

var _dirty := true


func _ready() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = COLOR
	material_override = material
	visible = false
	if settlement:
		settlement.influence_changed.connect(_on_influence_changed)


func _on_influence_changed() -> void:
	_dirty = true
	if visible:
		rebuild()


func show_influence(on: bool) -> void:
	visible = on
	if on and _dirty:
		rebuild()


func rebuild() -> void:
	_dirty = false
	if settlement == null or settlement.terrain == null:
		return
	var terrain := settlement.terrain
	var circles := settlement.influence_circles()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for k: int in circles.size():
		var c := circles[k]
		var n := maxi(12, ceili(TAU * c.z / STEP))
		for i: int in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var p0 := Vector2(c.x + cos(a0) * c.z, c.y + sin(a0) * c.z)
			var p1 := Vector2(c.x + cos(a1) * c.z, c.y + sin(a1) * c.z)
			# Only the outer edge: skip pieces that lie inside another circle.
			if _inside_other(p0.lerp(p1, 0.5), circles, k):
				continue
			var out0 := Vector2(cos(a0), sin(a0)) * WIDTH * 0.5
			var out1 := Vector2(cos(a1), sin(a1)) * WIDTH * 0.5
			var a := _ground(terrain, p0 - out0)
			var b := _ground(terrain, p0 + out0)
			var d := _ground(terrain, p1 - out1)
			var e := _ground(terrain, p1 + out1)
			for v: Vector3 in [a, b, e, a, e, d]:
				st.add_vertex(v)
			any = true
	mesh = st.commit() if any else null


func _inside_other(p: Vector2, circles: Array[Vector3], skip: int) -> bool:
	for k: int in circles.size():
		if k == skip:
			continue
		var c := circles[k]
		if Vector2(p.x - c.x, p.y - c.y).length() < c.z - 0.01:
			return true
	return false


func _ground(terrain: Terrain, p: Vector2) -> Vector3:
	return Vector3(p.x, maxf(terrain.height_at(p.x, p.y), 0.0) + LIFT, p.y)
