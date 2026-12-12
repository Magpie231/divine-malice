## Keep the glTF plot empties as typed Marker3D anchors after Godot import.
@tool
extends EditorScenePostImport


func _post_import(scene: Node) -> Object:
	for child: Node in scene.find_children("plot_*", "Node3D", true, false):
		if child is Marker3D or not child.name.trim_prefix("plot_").is_valid_int():
			continue
		var anchor := Marker3D.new()
		anchor.name = child.name
		anchor.transform = (child as Node3D).transform
		child.replace_by(anchor)
		anchor.owner = scene
		child.free()
	return scene
