class_name VillageWares
## The village's wares set out by doorways: millet baskets, indigo water
## jars, winnowing trays and grain mortars (Sol/Astra's settlement pass,
## WI-56). Each building gets its own few, chosen by where it stands, so a
## hut keeps the same pots every time it is loaded. Purely for the look:
## they have no collision and nobody uses them. Without the art, nothing.

const MODELS: Array[String] = [
	"res://assets/models/props/millet_basket.glb",
	"res://assets/models/props/indigo_water_jar.glb",
	"res://assets/models/props/winnowing_tray.glb",
	"res://assets/models/props/grain_mortar.glb",
]


## Sets out between [param least] and [param most] wares on [param spots]
## (local to [param parent], on the ground), picked by [param where].
static func set_out(parent: Node3D, where: Vector3, spots: Array[Vector3], least: int, most: int) -> void:
	if not is_instance_valid(parent) or parent.is_queued_for_deletion():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(roundi(where.x * 3.0), roundi(where.z * 3.0)))
	var free := spots.duplicate()
	var count := mini(rng.randi_range(least, most), free.size())
	for k: int in count:
		var ware := Assets.instance_or_null(MODELS[rng.randi() % MODELS.size()])
		if ware == null:
			continue
		var at: Vector3 = free.pop_at(rng.randi() % free.size())
		ware.name = "Ware%d" % k
		ware.position = at
		ware.rotation.y = rng.randf() * TAU
		parent.add_child(ware)
