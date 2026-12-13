extends Node
## Asset slots. Every visual in the game asks for its art through a slot
## path here. If a real asset exists at that path it is used; otherwise the
## caller builds its procedural placeholder. This lets artists drop finished
## models into assets/ without touching game code.
##
## The full list of slots and their specs lives in AGENTS.md.

const HAND := "res://assets/models/hand/god_hand.glb"
const GOOD_HAND := "res://assets/models/hand/good_hand.glb"
## Grass (WI-51): one tuft, drawn thousands of times; and optionally a
## blade texture whose alpha cuts the blades.
const GRASS_TUFT := "res://assets/models/props/grass_tuft.glb"
const GRASS_BLADES := "res://assets/textures/terrain/grass_blades.png"
## Ground clutter (WI-62): wildflowers in the lush grass and pebbles on
## stony ground, scattered with the grass.
const FLOWER_TUFT := "res://assets/models/props/flower_tuft.glb"
const PEBBLES := "res://assets/models/props/pebbles.glb"
## The sea (WI-62): a tiling normal map of small ripples and a greyscale
## foam pattern.
const WATER_RIPPLES := "res://assets/textures/water/water_normal.png"
const WATER_FOAM := "res://assets/textures/water/foam.png"
## Thought bubbles (WI-63): the bubble, stretched round the words, and one
## puff of its trail.
const THOUGHT_BUBBLE := "res://assets/ui/thought_bubble.png"
const THOUGHT_TAIL := "res://assets/ui/thought_puff.png"
const TREE_PINE := "res://assets/models/props/tree_pine.glb"
const TREE_BROADLEAF := "res://assets/models/props/tree_broadleaf.glb"
## The broadleaf in the dry and hungry months (WI-74): its `leaves…` crowns
## stand in for the green ones.
const TREE_BROADLEAF_DRY := "res://assets/models/props/tree_broadleaf_dry.glb"
const BOULDER := "res://assets/models/props/boulder_%d.glb"
const VILLAGER := "res://assets/models/villagers/villager.glb"
const STOREHOUSE := "res://assets/models/buildings/storehouse.glb"
const FIELD := "res://assets/models/buildings/field.glb"
const HOUSE := "res://assets/models/buildings/house.glb"
const SCAFFOLD := "res://assets/models/buildings/scaffold.glb"
const TEMPLE := "res://assets/models/buildings/temple.glb"
const ALTAR := "res://assets/models/buildings/altar.glb"
const SHRINE := "res://assets/models/buildings/shrine.glb"
const BARRACKS := "res://assets/models/buildings/barracks.glb"
const NURSERY := "res://assets/models/buildings/nursery.glb"
## Storeys storey_0 to storey_4 and a roof the game lifts (WI-79).
const TENEMENT := "res://assets/models/buildings/tenement.glb"
const GRAVEYARD := "res://assets/models/buildings/graveyard.glb"
const GRAVEYARD_GOOD := "res://assets/models/buildings/graveyard_good.glb"
const PEST_HOUSE := "res://assets/models/buildings/pest_house.glb"
const FIREBALL := "res://assets/models/miracles/fireball.glb"
const GRAVE := "res://assets/models/props/grave.glb"
const WELL := "res://assets/models/buildings/well.glb"
const IDOL := "res://assets/models/buildings/idol.glb"
const LUMBER_CAMP := "res://assets/models/buildings/lumber_camp.glb"
const QUARRY := "res://assets/models/buildings/quarry.glb"
const GOAT_PEN := "res://assets/models/buildings/goat_pen.glb"
const GOAT := "res://assets/models/animals/goat.glb"
const BEAR := "res://assets/models/animals/bear.glb"
const BEAR_CAVE := "res://assets/models/props/bear_cave.glb"
const RABBIT := "res://assets/models/animals/rabbit.glb"
const FOX := "res://assets/models/animals/fox.glb"
const WOLF := "res://assets/models/animals/wolf.glb"
const SEAL := "res://assets/models/animals/seal.glb"
const CRAB := "res://assets/models/animals/crab.glb"
const WARREN := "res://assets/models/props/warren.glb"
const FOX_DEN := "res://assets/models/props/fox_den.glb"
const WOLF_LAIR := "res://assets/models/props/wolf_lair.glb"
const WHALE := "res://assets/models/animals/whale.glb"
const DOLPHIN := "res://assets/models/animals/dolphin.glb"
const BIRD := "res://assets/models/animals/bird.glb"
const HAND_DRUM := "res://assets/models/props/hand_drum.glb"
const ARCHERY_RANGE := "res://assets/models/buildings/archery_range.glb"
const BRAZIER := "res://assets/models/buildings/brazier.glb"
const GRANARY := "res://assets/models/buildings/granary.glb"
const MORGUE := "res://assets/models/buildings/morgue.glb"
const WATCHTOWER := "res://assets/models/buildings/watchtower.glb"
const GIBBET := "res://assets/models/buildings/gibbet.glb"
const FISHING_HUT := "res://assets/models/buildings/fishing_hut.glb"
const SHIPYARD := "res://assets/models/buildings/shipyard.glb"
const TORTURE_PIT := "res://assets/models/buildings/torture_pit.glb"
const ARENA := "res://assets/models/buildings/arena.glb"
const PRISON := "res://assets/models/buildings/prison.glb"
const MONUMENT := "res://assets/models/buildings/monument.glb"
## The champion: his own model, with the villager's rig and clips (WI-68).
const CHAMPION := "res://assets/models/villagers/champion.glb"
## A dread champion's own look (WI-87); without it, the champion tinted.
const CHAMPION_DREAD := "res://assets/models/villagers/champion_dread.glb"
const LANDING_CAMP := "res://assets/models/buildings/landing_camp.glb"
const BOAT := "res://assets/models/boats/boat.glb"
const BOAT_GOOD := "res://assets/models/boats/boat_good.glb"
const FISHING_CANOE := "res://assets/models/boats/fishing_canoe.glb"
const WAR_CANOE := "res://assets/models/boats/war_canoe.glb"
const WAR_CANOE_GOOD := "res://assets/models/boats/war_canoe_good.glb"
## Island events (roadmap 73): the trader's canoe, the plague ship, the
## castaways' wreck and the comet.
const TRADER_CANOE := "res://assets/models/boats/trader_canoe.glb"
const PLAGUE_SHIP := "res://assets/models/boats/plague_ship.glb"
const WRECK := "res://assets/models/props/wreck.glb"
const HULL_STAGES := "res://assets/models/boats/hull_stages.glb"
const DRYING_RACK := "res://assets/models/props/drying_rack.glb"
const FISH_NET := "res://assets/models/props/fish_net.glb"
const ABOMINATION := "res://assets/models/monsters/abomination.glb"
const BUCKET := "res://assets/models/props/bucket.glb"
## Roadmap 80 (WI-83): the hunting lodge, a kill slung over a hunter's
## shoulders and a forager's basket.
const HUNTING_LODGE := "res://assets/models/buildings/hunting_lodge.glb"
const CARCASS := "res://assets/models/props/carcass.glb"
const FORAGE_BASKET := "res://assets/models/props/forage_basket.glb"
## WI-91: the loads carried overhead to the store and to building sites.
const CARRY_WOOD := "res://assets/models/props/carry_wood.glb"
const CARRY_STONE := "res://assets/models/props/carry_stone.glb"
const CARRY_FOOD := "res://assets/models/props/carry_food.glb"
## WI-92: the wood and stone stacked beside a building site.
const PATH_EDGE := "res://assets/models/props/path_edge.glb"
const YARD_CLUMP := "res://assets/models/props/yard_clump.glb"
const PILE_WOOD := "res://assets/models/props/site_pile_wood.glb"
const PILE_STONE := "res://assets/models/props/site_pile_stone.glb"
## Effect scenes (.tscn): see AGENTS.md for how each is scaled.
const FX_FIRE := "res://assets/effects/fire.tscn"
const FX_EXPLOSION := "res://assets/effects/explosion.tscn"
## The fireball's trail of combustion, left behind in the world as it flies.
const FX_FIREBALL_WAKE := "res://assets/effects/fireball_wake.tscn"
const FX_LIGHTNING := "res://assets/effects/lightning.tscn"
const FX_RAIN := "res://assets/effects/rain.tscn"
const FX_SACRIFICE := "res://assets/effects/sacrifice.tscn"
const FX_MIASMA := "res://assets/effects/miasma.tscn"
const FX_RAISE := "res://assets/effects/raise.tscn"
const FX_BLESSING := "res://assets/effects/blessing.tscn"
const FX_SPLASH := "res://assets/effects/splash.tscn"
const FX_SEA_SPLASH := "res://assets/effects/sea_splash.tscn"
## White water and steam where an island breaks the surface or goes under (WI-77).
const FX_ISLAND_SURGE := "res://assets/effects/island_surge.tscn"
const FX_WHALE_SPOUT := "res://assets/effects/whale_spout.tscn"
const FX_SNOW := "res://assets/effects/snow.tscn"
const FX_CHIMNEY_SMOKE := "res://assets/effects/chimney_smoke.tscn"
const FX_SOUL := "res://assets/effects/soul.tscn"
const FX_SOUL_LOST := "res://assets/effects/soul_lost.tscn"
const FX_SOUL_SAVED := "res://assets/effects/soul_saved.tscn"
const FX_SOUL_GULP := "res://assets/effects/soul_gulp.tscn"
const FX_SOUL_HOARD := "res://assets/effects/soul_hoard.tscn"
const FX_SUMMON := "res://assets/effects/summon.tscn"
const FX_BANISH := "res://assets/effects/banish.tscn"
const FX_SPECTRE_MIST := "res://assets/effects/spectre_mist.tscn"
const SPECTRE_NOISE := "res://assets/textures/fx/spectre_noise.png"
const FX_QUAKE_DUST := "res://assets/effects/quake_dust.tscn"
const FISSURE_TEXTURE := "res://assets/textures/fx/fissure_earth.png"
const FX_ASH_PLUME := "res://assets/effects/ash_plume.tscn"
const FX_LAVA_SPLASH := "res://assets/effects/lava_splash.tscn"
const FX_STEAM := "res://assets/effects/steam.tscn"
const LAVA_BOMB := "res://assets/effects/lava_bomb.tscn"
const LAVA_TEXTURE := "res://assets/textures/fx/lava_crust.png"
const SIGIL_TEXTURE := "res://assets/textures/fx/sigil.png"
## The targeting ring's band and the burn left by fireballs and lightning
## (WI-66).
const TARGET_RING_TEXTURE := "res://assets/textures/fx/target_ring.png"
const SCORCH_TEXTURE := "res://assets/textures/fx/scorch.png"
const FX_RITUAL_EMBERS := "res://assets/effects/ritual_embers.tscn"
const FX_RITUAL_FLARE := "res://assets/effects/ritual_flare.tscn"
const FX_HOPE_GLOW := "res://assets/effects/hope_glow.tscn"
## The cold wisps about a dread champion (WI-87).
const FX_DREAD_AURA := "res://assets/effects/dread_aura.tscn"
const FX_GRAVE_WISPS := "res://assets/effects/grave_wisps.tscn"
const FX_FISH_SHOAL := "res://assets/effects/fish_shoal.tscn"
const FX_NET_CAST := "res://assets/effects/net_cast.tscn"
const FX_HAND_POINTER := "res://assets/effects/hand_pointer.tscn"
const FX_CURSE_MARK := "res://assets/effects/curse_mark.tscn"
## A spy poisoning a well (roadmap 63, WI-73).
const FX_POISON_WELL := "res://assets/effects/poison_well.tscn"
const PROPHET_REGALIA := "res://assets/models/villagers/prophet_regalia.glb"
const PROPHET_REGALIA_GOOD := "res://assets/models/villagers/prophet_regalia_good.glb"
const FX_PREACH_AURA := "res://assets/effects/preach_aura.tscn"
const FX_PREACH_AURA_GOOD := "res://assets/effects/preach_aura_good.tscn"
const FX_ANOINT := "res://assets/effects/anoint.tscn"
const AVATAR := "res://assets/models/miracles/avatar.glb"
const AVATAR_VEINS := "res://assets/models/miracles/avatar_veins.png"
const FX_AVATAR_RISE := "res://assets/effects/avatar_rise.tscn"
const FX_AVATAR_STOMP := "res://assets/effects/avatar_stomp.tscn"
const FX_AVATAR_DISSOLVE := "res://assets/effects/avatar_dissolve.tscn"
## Roadmap 81's miracles (WI-84): the wave, the swarm, the rats coming up,
## the terrors over the roofs and the Call's rings; and one rat.
const FX_TIDAL_WAVE := "res://assets/effects/tidal_wave.tscn"
const FX_LOCUSTS := "res://assets/effects/locusts.tscn"
const FX_RATS := "res://assets/effects/rats.tscn"
const FX_NIGHT_TERROR := "res://assets/effects/night_terror.tscn"
const FX_CALL_OF_THE_WILD := "res://assets/effects/call_of_the_wild.tscn"
const RAT := "res://assets/models/miracles/rat.glb"
## Curse marks over the cursed: curse_barren.png, curse_ill_luck.png,
## curse_madness.png (Curse.NAMES).
const CURSE_ICON_DIR := "res://assets/textures/fx/curse_"
## The eye over the god's spies (roadmap 63, WI-73).
const UI_SPY_MARK := "res://assets/ui/spy_mark.png"
## The chronicle's barkcloth scroll (roadmap 65, WI-75), a nine-slice
## panel behind its text.
const UI_CHRONICLE_SCROLL := "res://assets/ui/chronicle_scroll.png"
const CLOUD := "res://assets/models/weather/cloud.glb"
## Ground texture sets (WI-04): "%s_%s.png" % [layer, map], where map is
## albedo, normal or roughness. Used together, or not at all.
const TERRAIN_TEXTURE := "res://assets/textures/terrain/%s_%s.png"
const TERRAIN_LAYERS: Array[String] = ["sea_bed", "sand", "soil", "grass", "lush_grass", "rock"]
## The dry season's grass (WI-74), an optional seventh layer the seasons
## blend over the grass.
const TERRAIN_DRY := "dry_grass"
const TERRAIN_MAPS: Array[String] = ["albedo", "normal", "roughness", "ao"]
## The moon's face (WI-34), drawn by the sky shader.
const MOON_TEXTURE := "res://assets/textures/sky/moon.png"
## The environment pass (roadmap 60, WI-71).
const COMET_TEXTURE := "res://assets/textures/sky/comet.png"
const SKY_CLOUDS_TEXTURE := "res://assets/textures/sky/high_clouds.png"
const RAIN_STREAKS_TEXTURE := "res://assets/textures/fx/rain_streaks.png"
const HEAT_HAZE_TEXTURE := "res://assets/textures/fx/heat_haze.png"
const FX_GALE := "res://assets/effects/gale_debris.tscn"
const BUSH := "res://assets/models/props/bush.glb"

var _cache := {}
var _sharpened := {}


## Returns a new instance of the asset at [param path], or null if the slot
## is still empty and the caller should use its placeholder.
func instance_or_null(path: String) -> Node3D:
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	var scene: PackedScene = _cache[path]
	if scene == null:
		return null
	var node := scene.instantiate() as Node3D
	if node != null and not _sharpened.has(path):
		_sharpened[path] = true
		sharpen(node)
	return node


## Switches the imported materials under [param root] to anisotropic
## filtering, so painted detail holds at the god's oblique camera instead of
## blurring into the mipmaps. The materials are shared by every instance, so
## this only needs doing once per scene.
static func sharpen(root: Node) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			_sharpen_material(m.mesh.surface_get_material(i))
			_sharpen_material(m.get_surface_override_material(i))
		_sharpen_material(m.material_override)


static func _sharpen_material(material: Material) -> void:
	var b := material as BaseMaterial3D
	if b != null and b.texture_filter == BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS:
		b.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


## The texture at [param path], or null if the slot is still empty.
func texture_or_null(path: String) -> Texture2D:
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path] as Texture2D
