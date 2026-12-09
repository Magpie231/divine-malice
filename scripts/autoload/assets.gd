extends Node
## Asset slots. Every visual in the game asks for its art through a slot
## path here. If a real asset exists at that path it is used; otherwise the
## caller builds its procedural placeholder. This lets artists drop finished
## models into assets/ without touching game code.
##
## The full list of slots and their specs lives in AGENTS.md.

const HAND := "res://assets/models/hand/god_hand.glb"
const TREE_PINE := "res://assets/models/props/tree_pine.glb"
const TREE_BROADLEAF := "res://assets/models/props/tree_broadleaf.glb"
const BOULDER := "res://assets/models/props/boulder_%d.glb"
const VILLAGER := "res://assets/models/villagers/villager.glb"
const STOREHOUSE := "res://assets/models/buildings/storehouse.glb"
const FIELD := "res://assets/models/buildings/field.glb"
const HOUSE := "res://assets/models/buildings/house.glb"
const SCAFFOLD := "res://assets/models/buildings/scaffold.glb"
const TEMPLE := "res://assets/models/buildings/temple.glb"

var _cache := {}


## Returns a new instance of the asset at [param path], or null if the slot
## is still empty and the caller should use its placeholder.
func instance_or_null(path: String) -> Node3D:
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	var scene: PackedScene = _cache[path]
	if scene == null:
		return null
	return scene.instantiate() as Node3D
