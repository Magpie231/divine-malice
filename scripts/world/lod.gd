class_name Lod
extends RefCounted
## Levels of detail (the LOD pass, Magpie's call, 2026-12-13): big
## settlements were getting slow, so every building and tree swaps to
## simpler versions of itself as the camera pulls away.
##
## Each model gets two lower stages, shown by distance from the camera
## (Godot's visibility ranges, with a margin either side so nothing flickers
## at the boundary):
## - full detail out to LOD_NEAR metres;
## - LOD1 out to LOD_FAR: the model's own shape, all its parts merged into
##   one mesh in their materials' colours and simplified (its corners
##   snapped to a LOD1_CELL grid), so it costs one or two draws instead of a
##   dozen or more;
## - LOD2 beyond that: the same on a coarser grid (LOD2_CELL), a few dozen
##   triangles, casting no shadow.
## An artist's stage replaces the generated one: `<model>_lod1.glb` and
## `<model>_lod2.glb` beside the model's own `.glb` (WI-88). Generated stages
## are made once per model and shared by every copy of it.
##
## Each stage is two meshes, its walls and its roof (a building's roof parts,
## or a tree's leaves), so a fallen roof or a burnt crown goes from the far
## stages too, and fire chars them along with the model.

const META := &"lod"
const STAGE1 := "Lod1"
const STAGE2 := "Lod2"

## Off, every model shows in full at every distance (the bench compares).
static var enabled := true
## Model key -> {"lod1": [walls, roof], "lod2": [walls, roof]} (meshes, or
## null where a part is empty).
static var _cache := {}
## Texture -> its average colour.
static var _texture_colors := {}
static var _material: StandardMaterial3D


## Gives [param target] its two lower stages, built from the meshes under
## it, and hides its full detail beyond LOD_NEAR. [param roofs] are the
## nodes whose meshes make the roof (or a tree's crown). [param key] names
## the model for sharing (empty: worked out from the model's file and the
## parts showing). Calling it again rebuilds the stages (a new look).
static func apply(target: Node3D, roofs: Array = [], key := "", art_override := "") -> void:
	if target == null or not is_instance_valid(target) or not enabled:
		return
	clear(target)
	var meshes := full_meshes(target)
	if meshes.is_empty():
		return
	var roof_meshes := {}
	for roof in roofs:
		if roof is Node and is_instance_valid(roof):
			if roof is MeshInstance3D:
				roof_meshes[roof] = true
			for child in (roof as Node).find_children("*", "MeshInstance3D", true, false):
				roof_meshes[child] = true
	if key == "":
		key = _key_for(target, meshes)
	var art := art_override if art_override != "" else _art_base(target)
	var authored := art != "" and ResourceLoader.exists(art + "_lod1.glb") and ResourceLoader.exists(art + "_lod2.glb")
	var stages: Dictionary = _cache.get(key, {})
	if authored:
		stages = {"lod1": [null, null], "lod2": [null, null]}
	elif stages.is_empty():
		stages = _make_stages(target, meshes, roof_meshes)
		_cache[key] = stages
	# Hidden storeys can rise without rebuilding the stages.
	if target is Tenement:
		for storey in target.find_children("storey_*", "Node3D", true, false):
			if storey is MeshInstance3D and not meshes.has(storey):
				meshes.append(storey)
			for piece in storey.find_children("*", "MeshInstance3D", true, false):
				if not meshes.has(piece):
					meshes.append(piece)
	for mi in meshes:
		mi.visibility_range_end = Balance.LOD_NEAR
		mi.visibility_range_end_margin = Balance.LOD_MARGIN
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	for glow in target.find_children("window_glow*", "MeshInstance3D", true, false):
		if not _in_stage(glow):
			# Lamplight shows through LOD1's simplified walls too, but the far
			# block covers it.
			(glow as MeshInstance3D).visibility_range_end = Balance.LOD_FAR
			(glow as MeshInstance3D).visibility_range_end_margin = Balance.LOD_MARGIN
	for mi in small_meshes(target):
		mi.visibility_range_end = Balance.LOD_SMALL
		mi.visibility_range_end_margin = Balance.LOD_MARGIN
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_add_stage(target, STAGE1, stages.lod1, art + "_lod1.glb" if art != "" else "", Balance.LOD_NEAR, Balance.LOD_FAR, true)
	_add_stage(target, STAGE2, stages.lod2, art + "_lod2.glb" if art != "" else "", Balance.LOD_FAR, 0.0, false)


## Takes the stages off [param target] and shows its full detail at every
## distance again.
static func clear(target: Node3D) -> void:
	for child in target.get_children():
		if child.has_meta(META):
			target.remove_child(child)
			child.queue_free()
	for mi in full_meshes(target):
		mi.visibility_range_end = 0.0
		mi.visibility_range_end_margin = 0.0


## Whether [param target] has its stages.
static func has_stages(target: Node3D) -> bool:
	return target.get_node_or_null(STAGE1) != null and target.get_node_or_null(STAGE2) != null


## The stage node [param name] (STAGE1 or STAGE2) of [param target], or null.
static func stage(target: Node3D, name: String) -> Node3D:
	return target.get_node_or_null(name) as Node3D


## Shows the damage on the far stages: blackened by [param charred] (0 to
## 1), and the roof (or crown) gone when [param roofless].
static func show_damage(target: Node3D, charred: float, roofless: bool) -> void:
	for name: String in [STAGE1, STAGE2]:
		var root := target.get_node_or_null(name)
		if root == null:
			continue
		for node in root.find_children("*", "GeometryInstance3D", true, false):
			var mi := node as GeometryInstance3D
			if mi.name.begins_with("roof"):
				mi.visible = not roofless
			if mi is MeshInstance3D:
				if charred <= 0.01:
					mi.material_override = null
				else:
					var burnt := StandardMaterial3D.new()
					burnt.vertex_color_use_as_albedo = true
					burnt.vertex_color_is_srgb = true
					burnt.albedo_color = Color.WHITE.lerp(Color(0.12, 0.1, 0.1), clampf(charred, 0.0, 1.0))
					burnt.roughness = 0.95
					mi.material_override = burnt


## The meshes that make up [param target]'s look at full detail: visible,
## not effects, not a stage, not the inside of a building.
static func full_meshes(target: Node3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var stack: Array[Node] = [target]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node != target:
			if node.has_meta(META) or node.has_meta(&"fx") or node.is_queued_for_deletion():
				continue
			if node is CPUParticles3D or node is GPUParticles3D or node is RigidBody3D or node is Structure:
				continue
			var lower := String(node.name).to_lower()
			# A fallen roof is hidden, but the stages keep it (show_damage
			# hides theirs).
			if node is Node3D and not (node as Node3D).visible and not lower.begins_with("roof"):
				continue
			if lower.begins_with("interior"):
				continue  # Under the roof: nobody sees it from afar.
			if lower.begins_with("ware"):
				continue  # The pots by the door: hidden from afar (small_meshes).
		if node is MeshInstance3D and (node as MeshInstance3D).mesh != null and not String(node.name).begins_with("window_glow"):
			out.append(node)
		stack.append_array(node.get_children())
	return out


static func _in_stage(node: Node) -> bool:
	while node != null:
		if node.has_meta(META):
			return true
		node = node.get_parent()
	return false


## The little things set about [param target] (the wares by its door):
## not merged into the stages, only hidden from LOD_SMALL out.
static func small_meshes(target: Node3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node in target.find_children("Ware*", "Node3D", true, false):
		if node.has_meta(META):
			continue
		if node is MeshInstance3D:
			out.append(node)
		for mi in node.find_children("*", "MeshInstance3D", true, false):
			out.append(mi)
	return out


# --- Building the stages ----------------------------------------------------

static func _add_stage(target: Node3D, name: String, parts: Array, art_path: String, begin: float, end: float, shadows: bool) -> void:
	var root: Node3D = null
	if art_path != "" and ResourceLoader.exists(art_path):
		root = Assets.instance_or_null(art_path)
		_match_variant(target, root)
		if root and target is Tenement:
			Tenement.place_storeys(root, target.storeys, target.raise_progress if target.raising else 0.0)
		if root and target is Monument:
			for part in root.find_children("stage_*", "Node3D", true, false):
				part.visible = part.name == "stage_%d" % target.stage
	if root == null:
		root = Node3D.new()
		for k: int in 2:
			var mesh: Mesh = parts[k]
			if mesh == null:
				continue
			var mi := MeshInstance3D.new()
			mi.name = "roof" if k == 1 else "walls"
			mi.mesh = mesh
			mi.material_override = null
			mi.set_meta(&"lod_generated", true)
			root.add_child(mi)
	root.name = name
	root.set_meta(META, true)
	root.set_meta(&"fx", true)  # Kept out of the damage shader and the like.
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		var g := node as GeometryInstance3D
		g.visibility_range_begin = begin
		g.visibility_range_begin_margin = Balance.LOD_MARGIN
		g.visibility_range_end = end
		g.visibility_range_end_margin = Balance.LOD_MARGIN if end > 0.0 else 0.0
		g.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		if not shadows:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	target.add_child(root)


## An artist's stage with the model's look variants (variant_0…) shows the
## same one the model does.
static func _match_variant(target: Node3D, stage_root: Node3D) -> void:
	if stage_root == null:
		return
	var showing := {}
	for node in target.find_children("variant_*", "Node3D", true, false):
		if not node.has_meta(META):
			showing[String(node.name)] = (node as Node3D).visible
	if showing.is_empty():
		return
	for node in stage_root.find_children("variant_*", "Node3D", true, false):
		# Each stage instance belongs to one selected look. Discard the other
		# branches before they enter the tree, keeping the shared mesh resources.
		if not showing.get(String(node.name), false):
			node.free()
			continue
		(node as Node3D).visible = true
		# Godot suffixes repeated mesh names across variants. Restore the
		# same two direct paths used by generated stages and damage handling.
		for part in node.get_children():
			if part is MeshInstance3D and (part.name.begins_with("roof") or part.name.begins_with("walls")):
				var pose := _relative(stage_root, part)
				part.owner = null
				part.reparent(stage_root, false)
				part.transform = pose
				part.name = "roof" if part.name.begins_with("roof") else "walls"


## The path of [param target]'s model file without its extension ("" for a
## placeholder built in code).
static func _art_base(target: Node3D) -> String:
	var stack: Array[Node] = [target]
	while not stack.is_empty():
		var node: Node = stack.pop_front()
		if node.has_meta(META):
			continue
		if node.scene_file_path.ends_with(".glb"):
			return node.scene_file_path.get_basename()
		stack.append_array(node.get_children())
	return ""


static func _key_for(target: Node3D, meshes: Array[MeshInstance3D]) -> String:
	var parts := PackedStringArray()
	var art := _art_base(target)
	parts.append(art if art != "" else String(target.get_script().resource_path if target.get_script() else target.get_class()))
	for mi in meshes:
		var size := mi.mesh.get_aabb().size
		var mesh_id := mi.mesh.resource_path if mi.mesh.resource_path != "" else "%s:%d:%.2f,%.2f,%.2f" % [mi.mesh.get_class(), mi.mesh.get_surface_count(), size.x, size.y, size.z]
		var t := _relative(target, mi).origin
		parts.append("%s@%.1f,%.1f,%.1f" % [mesh_id, t.x, t.y, t.z])
	return "|".join(parts)


static func _make_stages(target: Node3D, meshes: Array[MeshInstance3D], roof_meshes: Dictionary) -> Dictionary:
	var walls := _Merge.new()
	var roof := _Merge.new()
	for mi in meshes:
		(roof if roof_meshes.has(mi) else walls).add(mi, _relative(target, mi))
	var lod1: Array = [walls.simplified(Balance.LOD1_CELL), roof.simplified(Balance.LOD1_CELL)]
	var lod2: Array = [walls.simplified(Balance.LOD2_CELL), roof.simplified(Balance.LOD2_CELL)]
	return {"lod1": lod1, "lod2": lod2}


## [param mi]'s transform relative to [param target], walking up the tree
## (so it works before either is in the scene).
static func _relative(target: Node3D, mi: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var node: Node = mi
	while node != null and node != target:
		if node is Node3D:
			t = (node as Node3D).transform * t
		node = node.get_parent()
	return t


## One material for every generated stage: the colour is in the vertices.
static func _shared_material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true  # Taken from albedo colours and textures.
		_material.roughness = 0.92
		_material.metallic_specular = 0.3
	return _material


## The colour a material shows from afar: its albedo colour times its
## texture's average.
static func material_color(material: Material) -> Color:
	var base := material as BaseMaterial3D
	if base == null:
		var shader := material as ShaderMaterial
		if shader:
			var albedo = shader.get_shader_parameter("albedo")
			if albedo is Color:
				return albedo
		return Structure.WALL
	var color := base.albedo_color
	if base.albedo_texture:
		color *= texture_color(base.albedo_texture)
	# The full model is darkened in its creases (ambient occlusion, normal
	# maps) where the stages are flat-coloured: shade them to match.
	color = color.darkened(1.0 - Balance.LOD_SHADE)
	return Color(color.r, color.g, color.b, 1.0)


static func texture_color(texture: Texture2D) -> Color:
	if _texture_colors.has(texture):
		return _texture_colors[texture]
	var color := Color(0.6, 0.6, 0.6)
	var image := texture.get_image() if texture else null
	if image != null and not image.is_empty():
		image = image.duplicate() as Image
		if image.is_compressed():
			image.decompress()
		if not image.is_compressed() and not image.is_empty():
			image.convert(Image.FORMAT_RGBA8)
			# Halve it down (an even box filter), then average what is left,
			# counting each texel by how opaque it is: a leaf card's empty
			# corners don't make the leaves paler.
			while image.get_width() > 32 or image.get_height() > 32:
				image.resize(maxi(image.get_width() / 2, 1), maxi(image.get_height() / 2, 1), Image.INTERPOLATE_BILINEAR)
			var sum := Vector3.ZERO
			var weight := 0.0
			for y: int in image.get_height():
				for x: int in image.get_width():
					var c := image.get_pixel(x, y)
					sum += Vector3(c.r, c.g, c.b) * c.a
					weight += c.a
			if weight > 0.001:
				sum /= weight
				color = Color(sum.x, sum.y, sum.z)
	_texture_colors[texture] = color
	return color


## Forgets the stages made so far (new art loaded, or a test).
static func reset() -> void:
	_cache.clear()
	_texture_colors.clear()


## Meshes merged into one, each vertex in its material's colour.
class _Merge:
	## Faces meeting at a sharper angle than this (degrees) keep a hard edge.
	const SMOOTH_ANGLE := 50.0
	## How tall a cell of the clustering grid is, as a share of its width.
	const FLAT_CELL := 0.4

	var positions := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	func empty() -> bool:
		return indices.is_empty()

	func add(mi: MeshInstance3D, xf: Transform3D) -> void:
		var mesh := mi.mesh
		var basis := xf.basis.inverse().transposed()
		for s: int in mesh.get_surface_count():
			if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var arrays := mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if verts.is_empty():
				continue
			var norms := PackedVector3Array()
			if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array:
				norms = arrays[Mesh.ARRAY_NORMAL]
			var idx := PackedInt32Array()
			if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
				idx = arrays[Mesh.ARRAY_INDEX]
			if idx.is_empty():
				idx.resize(verts.size())
				for i: int in verts.size():
					idx[i] = i
			var material := mi.get_active_material(s)
			var color := Lod.material_color(material) if material else Structure.WALL
			var start := positions.size()
			for k: int in verts.size():
				positions.append(xf * verts[k])
				var n := norms[k] if k < norms.size() else Vector3.UP
				normals.append((basis * n).normalized())
				colors.append(color)
			# A mirrored part (negative scale) is wound the other way.
			var flip := xf.basis.determinant() < 0.0
			for i: int in range(0, idx.size() - 2, 3):
				indices.append(start + idx[i])
				indices.append(start + (idx[i + 2] if flip else idx[i + 1]))
				indices.append(start + (idx[i + 1] if flip else idx[i + 2]))

	## The merged mesh, simplified for a far view by vertex clustering: its
	## corners are snapped together on a grid of [param cell] metres, so
	## pieces close together fuse (the stones of a well's ring become a ring),
	## anything smaller than a cell drops out and a wall thinner than one
	## becomes a sheet. (Clustering keeps the silhouette where an edge-collapse
	## simplifier tore open floors and pulled them up into tents.)
	func simplified(cell: float) -> ArrayMesh:
		if empty():
			return null
		var clustered := _clustered(cell)
		var tris: PackedInt32Array = clustered[2]
		if tris.is_empty():
			return null
		return _shaded(clustered[0], clustered[1], tris)

	## The triangles as a mesh, smooth across gentle bends (a domed roof, a
	## sand floor) and hard at corners sharper than SMOOTH_ANGLE.
	static func _shaded(verts: PackedVector3Array, cols: PackedColorArray, tris: PackedInt32Array) -> ArrayMesh:
		var faces := PackedVector3Array()
		var around := {}  # vertex -> faces using it
		for t: int in range(0, tris.size() - 2, 3):
			var a := verts[tris[t]]
			var b := verts[tris[t + 1]]
			var c := verts[tris[t + 2]]
			# Godot's front faces are clockwise, so the outward normal is
			# (c - a) x (b - a).
			var n := (c - a).cross(b - a)
			var f := faces.size()
			faces.append(n.normalized() if n.length_squared() > 1e-12 else Vector3.UP)
			for k: int in 3:
				var v := tris[t + k]
				if around.has(v):
					(around[v] as PackedInt32Array).append(f)
				else:
					around[v] = PackedInt32Array([f])
		var bend := cos(deg_to_rad(SMOOTH_ANGLE))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t: int in range(0, tris.size() - 2, 3):
			var own := faces[t / 3]
			for k: int in 3:
				var v := tris[t + k]
				var n := Vector3.ZERO
				for f in (around[v] as PackedInt32Array):
					if faces[f].dot(own) >= bend:
						n += faces[f]
				st.set_normal(n.normalized() if n.length_squared() > 1e-12 else own)
				st.set_color(cols[v])
				st.add_vertex(verts[v])
		var mesh := st.commit()
		mesh.surface_set_material(0, Lod._shared_material())
		return mesh

	## [positions, colours, triangles] with every corner moved to the middle
	## of the corners sharing its cell of the grid, and the triangles that
	## collapsed (or repeat another) taken out.
	func _clustered(cell: float) -> Array:
		var slot := {}  # Vector4i (cell, colour) -> new index
		var sums := PackedVector3Array()
		var csums: Array[Vector4] = []
		var counts := PackedInt32Array()
		var remap := PackedInt32Array()
		remap.resize(positions.size())
		for i: int in positions.size():
			var p := positions[i]
			# Flatter cells upright, so ground plates and floors keep their
			# height rather than rising to meet what stands on them.
			# Each material apart: two layers lying close (sand on a clay
			# floor) keep their own heights instead of fighting over one.
			var key := Vector4i(floori(p.x / cell), floori(p.y / (cell * FLAT_CELL)), floori(p.z / cell), colors[i].to_rgba32())
			var n: int = slot.get(key, -1)
			if n < 0:
				n = sums.size()
				slot[key] = n
				sums.append(Vector3.ZERO)
				csums.append(Vector4.ZERO)
				counts.append(0)
			sums[n] += p
			var c := colors[i]
			csums[n] += Vector4(c.r, c.g, c.b, 1.0)
			counts[n] += 1
			remap[i] = n
		var verts := PackedVector3Array()
		var cols := PackedColorArray()
		verts.resize(sums.size())
		cols.resize(sums.size())
		for n: int in sums.size():
			verts[n] = sums[n] / float(counts[n])
			var c: Vector4 = csums[n] / float(counts[n])
			cols[n] = Color(c.x, c.y, c.z)
		var seen := {}
		var tris := PackedInt32Array()
		for t: int in range(0, indices.size() - 2, 3):
			var a := remap[indices[t]]
			var b := remap[indices[t + 1]]
			var c := remap[indices[t + 2]]
			if a == b or b == c or a == c:
				continue
			# The same triangle the same way round, whichever corner it starts at.
			var first := mini(a, mini(b, c))
			var key := Vector3i(a, b, c) if first == a else (Vector3i(b, c, a) if first == b else Vector3i(c, a, b))
			if seen.has(key):
				continue
			seen[key] = true
			tris.append(a)
			tris.append(b)
			tris.append(c)
		return [verts, cols, tris]
