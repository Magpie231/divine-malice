# Wildlife, village details and miracles

Godot 4.5.1, 13 December 2026. The model views use fixed lighting. The miracle views use the game camera in the village.

## WI-06 · Petitions

The standing villager opens both arms and reaches for the god. The head follows the lift, then dips as the hands fall. The two-second clip uses the existing hand bones for the tremor. The rig has no separate finger joints. Godot imports the loop as `plead`, the first choice in the petition playback list.

![Pleading loop rendered in Godot](plead.gif)

## WI-81 · Wildlife

Left is the previous asset. Right is the replacement. From top to bottom, compare the grey wolf, red fox, spotted seal and rabbit. Look for the pale throat, dark stockings, irregular spots and white tail at a distance.

![Coats before and after](coats.jpg)

Each of these four species has its own 1024 × 1024 albedo, normal and packed occlusion, roughness and metalness maps. The normal and occlusion bakes use procedurally shaped high-resolution surfaces. The game meshes retain articulated parts and the original clip names. Check the shoulders and hips at full stride during close-up review. Joint boundaries can still show in a deep bend.

![Side views and action poses](motion.jpg)

The rabbit and crab now carry their game size in the asset. Keep the two script edits with the models to avoid applying the old enlargement twice.

## WI-82 and WI-83 · Blessings and hunting

The first row shows both blessed crossing boats. Toggle the blessing off to check that the red streamer disappears. The next three pictures show the same lodge with zero, three and six strips on its rack. The final picture shows the crab at its new proportions.

![Crossing boats, hunting lodge and crab](details.jpg)

Both crossing boats share a 1024² weave with a stitched border. The dye, gold thread and oxblood hem use the same baked normal and packed occlusion and roughness maps. The pole retains the wood set.

![Blessing pennant at the masthead](pennant.jpg)

## WI-84 · View from the village

Top row shows the swarm at 60 and 30 metres. The scene supplies its own Core so the fallback stays off. The three emitters use 89 clustered cards, 126 individual insects and 31 haze particles. Move the swarm with the wind to check the trail.

Bottom row shows 40 rats at 55 and 15 metres. The darker coat works with the existing 2.5× display scale. At the longer distance, look for the moving group around the store. Open the image at full size to judge individual shapes.

![Miracle views at gameplay distances](miracles.jpg)

## WI-26 · Sound check

All 32 new files decode as 48 kHz mono Vorbis. Decoded sample peaks range from −1.98 to −1.43 dBFS. The paddle cycle lasts 2.4 seconds, the locusts 3 seconds and the rats 2.5 seconds. Check them over several repeats in play. Listen for repeated crowd accents during an arena fight and check the parent’s call over the village at dusk. [Audio sources](../../../assets/audio/CREDITS.md)

## Verification

The follow-up suite checks both boats’ imported materials and the duration, motion and loop seam of the petition clip. Run the targeted suites from the repository root with Godot 4.5.1.

```sh
godot --headless --import
for suite in art_followup art_delivery new_miracles hunting shipyard_work critters sound boats petitions villagers villager_fixes
do
    TEST_ONLY="test_$suite" godot --headless -s tests/run_tests.gd || exit 1
done
```
