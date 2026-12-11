extends TestCase
## Grass: tufts grow on the green ground and nowhere else, keep clear of
## anything built, and grow again when the ground changes.


## 128 m across: sea for x < -20, a beach, then grass at 5 m.
func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 64
	terrain.cell_size = 2.0
	terrain.verts_per_side = 65
	terrain.half_extent = 64.0
	terrain.heights.resize(65 * 65)
	for j: int in 65:
		for i: int in 65:
			var x := i * 2.0 - 64.0
			terrain.heights[j * 65 + i] = -5.0 if x < -20.0 else (0.5 if x < -10.0 else 5.0)
	add(terrain)
	var settlement := Settlement.new()
	settlement.terrain = terrain
	settlement.set_physics_process(false)
	add(settlement)
	var grass := Grass.new()
	grass.terrain = terrain
	add(grass)
	grass.set_process(false)
	return {"terrain": terrain, "settlement": settlement, "grass": grass}


func _tufts_in(grass: Grass, rect: Rect2) -> int:
	return grass.tufts_in(rect)


func test_grass_grows_on_the_green_ground_only() -> void:
	var w := _world()
	var grass: Grass = w.grass
	await tree.process_frame
	grass.build_all()
	check(grass.tuft_count() > 3000, "a meadow of tufts (%d)" % grass.tuft_count())
	check(_tufts_in(grass, Rect2(-64, -64, 44, 128)) == 0, "none in the sea or on the beach")
	check(_tufts_in(grass, Rect2(0, -20, 20, 20)) > 300, "plenty on the grass")
	check(grass.weight_at(10, 10) > 0.0 and grass.weight_at(-40, 0) == 0.0, "the weight follows the ground")


func test_grass_keeps_clear_of_buildings_and_grows_back_round_them() -> void:
	var w := _world()
	var grass: Grass = w.grass
	var settlement: Settlement = w.settlement
	await tree.process_frame
	grass.build_all()
	var spot := Rect2(17, 17, 6, 5)
	check(_tufts_in(grass, spot) > 20, "grass where the house will go")
	settlement.build_house(Vector3(20, 5, 20))
	await tree.process_frame
	grass.build_all()
	check(_tufts_in(grass, spot) == 0, "none under the house once it stands")
	check(grass.weight_at(20, 20) == 0.0, "nor will any grow there")


func test_thinner_grass_for_slow_machines() -> void:
	var w := _world()
	var grass: Grass = w.grass
	await tree.process_frame
	grass.build_all()
	var full := grass.tuft_count()
	grass.density = 0.0
	grass.regrow(Rect2(-64, -64, 128, 128))
	grass.build_all()
	check(grass.tuft_count() == 0 and full > 0, "with the grass turned off, none is drawn")


func test_wildflowers_and_pebbles_dot_the_ground() -> void:
	var w := _world()
	var grass: Grass = w.grass
	var settlement: Settlement = w.settlement
	await tree.process_frame
	grass.build_all()
	var land := grass.clutter_in(Rect2(-10, -64, 74, 128))
	check(land.flowers > 20, "wildflowers in the grass (%d)" % land.flowers)
	check(land.pebbles > 20, "pebbles about (%d)" % land.pebbles)
	var sea := grass.clutter_in(Rect2(-64, -64, 44, 128))
	check(sea.flowers == 0 and sea.pebbles == 0, "none in the sea (%d flowers, %d pebbles)" % [sea.flowers, sea.pebbles])
	check(grass.clutter_in(Rect2(-20, -64, 10, 128)).flowers == 0, "and no flowers on the beach")
	settlement.build_house(Vector3(20, 5, 20))
	await tree.process_frame
	grass.build_all()
	var under := grass.clutter_in(Rect2(17.5, 17.5, 5, 4))
	check(under.flowers == 0 and under.pebbles == 0, "nothing under a house")
	grass.set_density(0.0)
	grass.build_all()
	var none := grass.clutter_in(Rect2(-64, -64, 128, 128))
	check(none.flowers == 0 and none.pebbles == 0, "and none at all with the grass turned off")
