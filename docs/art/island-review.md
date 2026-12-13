# Island art review · 13 December 2026

Captured with Godot 4.5.1 on the Compatibility renderer. The models and particle comparisons use a review camera. The top bar uses the main game scene with example chip values.

## WI-85 · Island events

[Trading canoe, plague ship and wreck](WI-85/events.jpg) · [Comet on transparency](../../assets/textures/sky/comet.png)

The outrigger carries two paddlers and a striped sail. The plague boat has a torn yellow-green rag and three wrapped figures. The trader has 2,782 triangles, the plague boat 1,736 and the wreck 1,664. The comet head is near the left edge with three fading blue-white trails. Check the sail colours against the sea and the wreck on a sloped beach in play.

## WI-86 · Avatar

The left column shows the previous art and the right column shows the rebuild.

- [Chest and hand at 14 m, day and night](WI-86/zoom.jpg)
- [60 and 130 m, day and night](WI-86/distance.jpg)
- [Idle, rise, walk, stamp, roar and dissolve](WI-86/motion.jpg)
- [New grab pose](WI-86/grab.png)
- [Rising, stamping and dissolving](WI-86/effects.jpg)

The 33,372-triangle model uses overlapping closed plates on articulated nodes. Inspect the elbows, wrists and knees through the step and slump. The plates move as rigid parts, so joints can show at extreme bends. The fracture relief and the vein mask come from the same procedural height field. The four maps ship at 4096². The normal field was sampled at 2048² before export. This pass does not include a hand-sculpted source mesh. The 30 fps walk has a 2.2-second cycle and the right foot strikes at 0.6 seconds in the stamp. Grab is available for gameplay integration.

The rise, stamp and dissolve use 185, 58 and 194 particles. The original effects barely registered on this renderer in the isolated captures. Compare the new effects in the live scene with the game's own lights, ground dust and camera motion before sign-off.

## WI-87 · Dread champion

[Close and 60 m views by day and night](WI-87/champion.jpg)

The variant keeps the champion rig and animation list. A short horn, green eyes, binding cords and a ragged shoulder covering distinguish it. The aura trails in world space and uses 36 particles. The game already selects both custom slots.

## WI-88 · Distance stages

[120 m](WI-88/120.jpg) · [180 m](WI-88/180.jpg) · [260 m](WI-88/260.jpg) · [400 m](WI-88/400.jpg)

Read each group from left to right as the full model, Godot's generated stage and the artist stage. The day sequence repeats below at night. Each plate uses a fixed 50° downward view, with orthographic framing scaled to distance to keep the three silhouettes comparable. The sheets isolate the models from the terrain and use the hut's glow cards through LOD1. They don't measure the frame rate or reproduce the village's dynamic lighting.

| Left group | Middle group | Right group |
|---|---|---|
| Altar | Archery range | Arena |
| Barracks | Brazier | Ripe field |
| Fishing hut | Gibbet | Goat pen |
| Granary | Good graveyard | Graveyard |
| Hut 0 | Hut 1 | Hut 2 |
| Hunting lodge | Idol | Landing camp |
| Lumber camp | Monument stage 4 | Morgue |
| Nursery | Pest house | Prison |
| Quarry | Scaffold | Shipyard |
| Shrine | Storehouse | Temple |
| Three-storey tenement | Torture pit | Watchtower |
| Well | Dry broadleaf | Broadleaf |
| Pine | | |

All 32 building models and three tree models have both stages. At 110 m the field thins to seven rows of crossed tufts. At 240 m it keeps seven broken strips, with 126 triangles including soil while a crop is visible. The rows inherit visibility from the active crop and are draped alongside the full field. Fire leaves the ground bare. The dry broadleaf keeps its trunk while changing the far crown.

The tenement roof follows the rising storey. Only the current monument stage shows. Moving, removable and seasonal parts share a material within each file but can take separate draws. The game keeps its generated fallback for ordinary buildings and trees. A missing field stage extends the preceding range.

For integration, pan across both thresholds in a populated village. Check the contrast of the ripe rows, hut windows at dusk and the dry canopy against the terrain. Compare frame times on the target renderer before drawing performance conclusions.

## WI-89 · Resource icons

[1600 × 900](WI-89/bar1600.jpg) · [1280 × 720](WI-89/bar1280.jpg)

The four strips show procedural and painted icons by day, then the same pairing at night. All chips are forced visible for comparison, including states that normally exclude each other. Stock changes use the HUD's own number flashes.

## Rechecking

Import the project first. Run the targeted suites from the project root with Godot 4.5.1.

```sh
godot --headless --import
for suite in island_art island_events avatar pit_arena lod far_art tenement monument seasons land_shaper construction art_delivery ui
do
    TEST_ONLY="test_$suite" godot --headless -s tests/run_tests.gd || exit 1
done
```
