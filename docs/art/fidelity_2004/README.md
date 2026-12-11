# WI-56 · Village fidelity review

Magpie approved both frames on 2026-12-11. These two concept frames show the same settlement in daylight and under the god’s hand at night. They propose retaining the approved red earth, basalt, undyed fibre and amber hearth light. The cold rim of light on the night hand makes its fingers legible above the roofs. The spilled grain and the villagers’ different reactions carry the dark comedy.

![Daylight on the village steps](village_day.jpg)

![The hand reaching over the village at night](hand_night.jpg)

The frames are production references. The gameplay camera, mesh bakes, texture filtering and silhouettes still need comparison in engine. At gameplay distance, the practical test is whether the player can pick out a villager, a doorway and the pointing finger against their surroundings.


## Gameplay review

| 52 m | 84 m |
| --- | --- |
| ![Village at 52 metres](gameplay-52.jpg) | ![Village at 84 metres](gameplay-84.jpg) |

Both captures use the Compatibility renderer and the project camera at 48° pitch. At 52 m the three roofs and cleared yard read distinctly. At 84 m the villagers largely disappear against the ground. The pale roofs, cool pasture and sparse canopy fall short of the approved daylight frame. These captures precede the warmer soil and grass pass. The subsequent daylight and night captures below use the warmer soil and grass.

## Village work orders

The 24 build portraits use the production models under the same afternoon light. The pit shows a dark excavation, the arena a sand ring on stone-footed benches, and the prison a barred double hut with a gate in its stockade.

![Build-menu portraits](build-portraits.jpg)

WI-70 supplies the stills, flipbooks, portraits and frame textures at the documented UI paths. The interface work on the roadmap owns their menu placement and playback. The dry broadleaf variant for WI-74 is at `assets/models/props/tree_broadleaf_dry.glb`. Its thinner crown keeps one third of the leaf cards. The four dry-grass textures and four season glyphs are also available for integration.

## Final camera checks

| Afternoon, 48 m | Night, 48 m |
| --- | --- |
| ![Afternoon village](gameplay-day.jpg) | ![Night village](gameplay-night.jpg) |

At 18 m the broken eaves, reed courses and alternating wall bands distinguish the huts. At 48 m the yard reads as red earth and the lit doors pick out the occupied buildings at night. Individual facial expressions read chiefly at close zoom. The approved concept places the camera lower and closer to its foreground villagers.

![Village at 18 metres](gameplay-close.jpg)

The left column below shows the authored grass and the right shows the procedural mesh. The top row is 52 m, the bottom row 84 m. The replacement uses eight outward-facing strips and 32 triangles, with 45.8% of its 512² atlas above the alpha cut. At the greater distance both tufts read as ground cover rather than individual blades. These stills compare shape and coverage. The subsequent shader change updates the fade centre every frame and fades newly streamed grass in over 0.55 seconds.

![Authored and procedural grass at two distances](grass-comparison.jpg)

The [Compatibility render check](https://github.com/Magpie231/divine-malice/actions/runs/48845063931) measured 900, 549, 177 and zero covered pixels as a fixed test patch crossed the distance band. Returning through the same positions gave 177, 549 and 900 pixels. On arrival a new patch covered zero pixels initially, 450 halfway through its fade and 900 at 0.55 seconds.


## Settlement art revision · 12 December 2026

Magpie rejected the previous playable village at close range. The approved day and night frames above remain the visual target. WI-56 is open.

The three family huts use layered grass thatch, worn plaster, a bound reed blind, and furnished rooms. The firelight socket now illuminates a hearth inside the house. Entrance blocker meshes were removed from the shrine, temple, storehouse, nursery, barracks and pest house. The field has green millet, grain-heavy ripe plants, and cut stubble on irregular furrows. The worn-soil terrain layer and pebbles share the field’s earthen palette. The broadleaf and pine crowns now consist of cutout branch clusters with open space between their limbs.

| Family hut | Harvest millet |
| --- | --- |
| ![Family hut at close range](close-houses.jpg) | ![Ripe millet in a furrow](close-fields.jpg) |

| Hut after roof loss | Shrine after roof loss |
| --- | --- |
| ![Hut interior and tied blind](close-house-room.jpg) | ![Open entrance to the furnished shrine](close-shrine-room.jpg) |

These four images are Godot Compatibility captures from the settlement pass. They precede the subsequent woodland, public roof material and fire revisions.

### Village wares

![Model render of the grain basket, indigo jar, winnowing tray and carved mortar](village-wares.jpg)

The individually placeable models are `assets/models/props/millet_basket.glb`, `indigo_water_jar.glb`, `winnowing_tray.glb` and `grain_mortar.glb`. Each origin sits at its base, with dimensions in metres. The basket handles and vessel openings are modelled. Placement is available to the integration pass.

### Fire effects

`assets/effects/fire.tscn` is a looping burn scaled to its host, with animated flame fronts, rising cinders and drifting soot. `assets/effects/explosion.tscn` contains the impact flash, expanding combustion and billowing smoke. The separate `assets/effects/fireball_wake.tscn` follows a moving projectile and leaves its particles behind in world space. Attach one wake to the fireball visual at its origin during integration. It does not require changes to miracle targeting, damage or ignition.

### Woodland and fire in game

![Broadleaf crown in the playable village](woodland-boughs.jpg)

![Burning house followed by the combustion burst at game scale](settlement-fire.webp)

The woodland still and fire sequence were captured in the main Godot scene. The fire sequence shows a house ignited through the fire system, followed by the impact effect. The projectile wake is supplied separately for integration.

### Courtyard resident

![Close-up and full figure rendered from the resident model](courtyard-resident.jpg)

`assets/models/villagers/courtyard_resident.glb` is a separate rigged character art variant. It has an individually textured face, an undyed one-shoulder mantle, seed beads and a leather-edged wrap. Skin, cloth and face maps are embedded. The asset includes fifteen movement and reaction clips. Its body can be bound to the production rig for the full job, age, champion and equipment behaviours. The existing live villager slot remains available for the concurrent character repair.

### Fitted roof geometry

![Model views of the storehouse, barracks, nursery and shrine roofs](fitted-roofs.jpg)

The storehouse, barracks and nursery use continuous roof surfaces from crown to eave. The temple and shrine use fitted canopy sections around the central structures, with an open front bay for the entrance ornaments. Eaves have thickness and enclosed returns to the wall. The architectural joint standard is recorded in the [visual bible](../../bible.md#fidelity-and-budgets).

## Island production rebuild

![The same settlement in Godot, seen at three distances in daylight and darkness](gameplay-distances.jpg)

The columns show the same house at 14, 60 and 130 metres. The top row uses daylight and the bottom row uses night lighting. These are Godot Compatibility captures of the art checkout. The model sheets below use neutral studio lighting to show the surfaces and joints more clearly.

| Asset family | Changes for integration |
| --- | --- |
| Residents and god hand (WI-76) | The villager and champion share a new closed body with a one-shoulder mantle, a full undyed wrap, beads and a textured face. The champion wears a fitted hide mantle and a paired horn crown. The fitted indigo head wrap has woven folds and an overlapping tail weighted to WrapTail. Both use the current production skeleton and all 26 clips. The god hand has a continuous palm and fingers, dark claws, the existing rig and the curl clip. The new slap, flick and point clips start and finish in the relaxed pose. Character atlases are 1024 square and the hand atlas is 2048 square. The three body meshes have zero open edges when welded by position. |
| Village architecture | All three hut variants have fitted roof bindings, quieter straw and a decorated clay wall band. The watchtower, granary, fishing hut, archery shelter, lumber shelter and morgue have new roof meshes. The well has a hollow shaft, a winding drum, rope and a suspended bucket. The altar has an incised offering slab. The brazier has fired decoration and a textured emissive coal bed at the flame socket. |
| Coast and wildlife | Both outriggers have different sewn sails, rigging and slatted work platforms. The kite has a hooked bill and separate flight-feather silhouettes. Bear and goat coats, cetacean skin and the abomination's hide have new material sets. The quadruped and cetacean bodies retain their earlier geometry. |
| Ground and vegetation | Six new terrain layer sets, six individually shaped boulders, a pebble cluster, a dry branching tree, a thorn shrub, seed grass and starflowers. The grass mesh uses 32 triangles, the flowers 75 and the pebble cluster 110. The grass stays on the game's distance-fade material. |
| Water and particles | New shoreline foam and ripple normals. Dust and ash have separate expanding 16-frame flipbooks in the existing particle slots. |
| Village objects | A stave bucket with water at its brim, a laced hide drum and a freshly disturbed grave mound. Timber, plant fibre, basalt and clay have new shared albedo, normal and packed occlusion/roughness maps. |

![Production villager, champion and god hand at close range](production-characters.jpg)

![Villager and champion poses, followed by curl, slap, flick and point in Godot](production-poses.jpg)

The pose check sampled all 26 production clips on both characters and all four hand clips in Godot.

![Well, altar and brazier](votive-models.jpg)

![Granary, drying landing and lookout](workplaces-models.jpg)

![Fishing and sun-marked outriggers](shore-models.jpg)

![Dry woodland, ground plants and boulders](woodland-models.jpg)

WI-56 remains open. The reference frames still show a denser settlement, more distinct paths between houses and stronger silhouettes against storm light. Scene dressing, lighting and integration can be judged from the playable village after the merge. Other buildings using the new shared textures still need individual silhouette review. WI-76 is submitted for integration and the close-zoom animation review. The mesh checks cover topology, weights and preservation of the animation data. Full visual comparison of each clip and each asset with its previous and placeholder versions remains outstanding.
