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

Each group reads left to right as full model, game-generated stage and proposed stage. Day is above night. The four groups in each row follow this order.

| First | Second | Third | Fourth |
|---|---|---|---|
| Altar | Archery range | Fishing hut | Gibbet |
| Granary | House 0 | House 1 | House 2 |
| Hunting lodge | Idol | Quarry | Shipyard |
| Shrine | Storehouse | Temple | Watchtower |
| Well | Broadleaf | Pine | |

Both stages are supplied for the three hut looks, well, granary, storehouse, broadleaf and pine. The other eleven assets have a first stage only and repeat the generated view in the last column at 260 and 400 m. Each custom stage shares one material between its fixed and removable parts. Hut variants are reduced to the selected pair of meshes on instantiation. Fire hides the roof or crown and chars the remaining surfaces.

The remaining models still use the game's own behaviour. Keep growing tenements and monuments tied to their current storey or building stage. For fields, retain the soil and thin the active crop to alternating rows beyond 110 m, then use a single patch matching the active ripeness beyond 240 m. The dry-season crown swap and lamp visibility still need a settlement check. These sheets show isolated models with fixed lighting and do not measure frame rate.

## WI-89 · Resource icons

[1600 × 900](WI-89/bar1600.jpg) · [1280 × 720](WI-89/bar1280.jpg)

The four strips show procedural and painted icons by day, then the same pairing at night. All chips are forced visible for comparison, including states that normally exclude each other. Stock changes use the HUD's own number flashes.

## Rechecking

Import the project first. Run the targeted suites from the project root with Godot 4.5.1.

```sh
godot --headless --import
for suite in island_art island_events avatar pit_arena lod art_delivery ui
do
    TEST_ONLY="test_$suite" godot --headless -s tests/run_tests.gd || exit 1
done
```
