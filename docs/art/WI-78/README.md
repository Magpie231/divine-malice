# Divine Malice · Island art review

WI-56, WI-77 and WI-78. The most visible changes are the faces, the reed bindings on the storehouse and the breaking water along a moving shore. At the far camera distance, the village layout and silhouettes remain familiar.

![Starting village in Godot 4.5.1 Forward+](forward45.png)

[Forward+ at 1152 × 648](forward45.png) · [Compatibility at 1600 × 900](compatibility45.png)

## Village

The columns show fallback models, the previous build and this branch. The rows use the closest view at 14 m, then 60 m and 130 m. All views use the same starting village at a 35° yaw and a 50° downward angle. The first column disables model slots and retains the terrain textures. Villager poses and weather vary slightly between launches.

[Day at full size](village-14.jpg) · [Night at full size](village-1.jpg)

![Daytime village at three distances](village-14.jpg)

![Night village at three distances](village-1.jpg)

### WI-56 gameplay review and handoff

**For Claude and Astra, 2026-12-12:** Keep the merged assets; final visual sign-off stays with Magpie. This review compares the published Godot captures against the [approved day and night frames](../fidelity_2004/README.md#wi-56--village-fidelity-review). It is not a fresh playthrough. At 14 m the thatch, storehouse reed bindings and open entrances are a clear step up from the placeholders. At 60 m and 130 m the new pass changes little from the previous build: the starting village still reads as four buildings on a patch of dirt rather than an inhabited settlement.

1. **Night lighting and readability.** In the [latest night sheet](village-1.jpg), entrances and villagers largely disappear and the red cursor ring is brighter than the things it points to. The approved night frame uses amber hearth light to mark occupied doors and pick out nearby people, and a cool edge light to separate the god hand from the roofs. An [earlier 48 m capture](../fidelity_2004/gameplay-night.jpg) shows lit doors. Check lamp timing and the capture state before assuming the lights broke or rebuilding assets. Keep the surrounding night dark; restore local contrast at occupied doors, nearby villagers and the hand.
2. **A village layout that reads from above.** At 60 m the yard has no clear route between its buildings. The approved frame uses a continuous route from the courtyard up the stone steps, with walls and crops defining its edges. Start with one visible path linking the homes, well and field. Use low basalt edges and grouped vegetation to define the yard without obstructing routes. This will matter more at gameplay distance than another roof texture pass.
3. **Villager silhouettes and poses.** The repainted faces help close up but are not visible at the usual camera distance. Use distinct working and startled poses and restrained light cloth accents where needed so villagers read against red earth. Prioritize that over more face texture detail.

**Done in the game (2026-12-13, Claude):** starting paths from the store to every door, the well and the field, drawn paler and dustier than the yard; brighter, wider lamplight at occupied doors; a cool rim light on the hand at night and a dimmer pointer ring after dark; paler painted cloth on villagers. The basalt edging, grouped vegetation and startled poses are with Sol/Astra under WI-56 in AGENTS.md.

**First review check:** Capture a matched day/night pair at 60 m from the same camera and starting village. Can you pick out the path, an occupied doorway, a villager and the hand at a glance? Record the lighting state for each capture. This is a focused first check, not a replacement for the existing WI-56 acceptance checks.

## Residents

The first row shows the previous villager, champion and courtyard resident. The second shows their new faces and the third shows their full bodies. The villager and champion now use the dedicated face set instead of a small patch of the clothing atlas. Their original skin weights, facial geometry and gesture clips are preserved.

![Resident comparisons](residents.jpg)

## Buildings and materials

The three house variants retain separate roofs, smoke markers and lamp markers. The lower row shows each house with its roof hidden. At the storehouse, the raised palm bands belong to the detachable roof. A planar floor mapping removes the streak across the doorway.

![Three houses with and without their roofs](huts.jpg)

For each light, the previous models are above the replacements. These individual inspections use test lights.

![House, granary, temple, broadleaf and bear comparisons](details.jpg)

The first row below shows clay, rock, wood and weave. The second shows thatch, stone, plaster and the resident atlas. The last shows facial colour, fur, hide and bound thatch. The hand review follows below.

![Surface samples](materials.jpg)

The original high-resolution paintings were unavailable. These replacements retain the available colour and surface information and add material-specific grain, weave, striations and relief. They cannot recover every brushstroke from a discarded source. For comparison, inspect the [full-size colour and normal maps](../../../assets/models/materials/).

## Island surge

The moving coast creates one-shot instances with 14 foam particles, 18 droplets and five steam particles. A separate animated surface rises and folds away. Each instance has its own material and finishes before the existing 2.5-second cleanup. Both miracle paths use the same slot. The coast capture shows three instances triggered through the game's effect function on a beach.

![Overlapping breakers on a game shoreline](coast.png)

![Four stages of a single surge](surge.jpg)

## Model checks

[Day inspection](models-sun.jpg) · [Night inspection](models-moon.jpg)

The sheets cover all 68 model files with neutral backgrounds. Multi-part models can show mutually exclusive pieces together. Use the village views for gameplay appearance. The rig checks sampled 101 clips at 31 points each and checked bone transforms for finite values. This catches invalid transforms but cannot rate the acting.

## Integration

- Source assets contain 267 PNGs and no indexed PNGs or JPEGs. All 122 external model textures use RGB or RGBA at 1024² or 2048². The net increase under `assets/` is about 140 MB. The 39 updated models and the texture removals belong in the same merge.
- Use the existing asset slots. A clean import picks up the new paths and lossless texture settings. No gameplay scripts changed.
- The two renderer captures above use Godot 4.5.1. The grids and model inspections use Godot 4.7.2 Compatibility. Both renderers ran in software, so these checks do not measure performance on a player's GPU.
- The island test logs a null material message when the village sinks. It also occurs on the base revision with the original fallback water effects. The source-image and independent surge regression tests are in `tests/test_art_delivery.gd`.

## Earlier god hand review

The new hand uses the existing mesh and all four clips. The old projection stretched a single wrinkle across several fingers. The replacement uses object-space skin detail on a new padded unwrap, with raised branching veins, folds centred at the joints and glossier oxblood claws. Occlusion was traced against the game mesh. This is a fresh surface built without the original sculpt.

### Detail

The previous hand is on the left and the new surface on the right. Both use the same lighting and camera for each pose.

![Relaxed and gripping comparisons](hand.jpg)

### Cursor size

Each group shows the procedural placeholder, previous hand and new hand from left to right. Crops use a 55° vertical field of view, 50° downward angle, 3-unit hover height and the game's distance-based scale. The cursor stays roughly the same size at all three distances.

![Three distances under warm and cool lights](distance.png)

### Gesture samples

![Curl, flick, point and slap](gestures.jpg)

Rendered separately in Godot 4.7.2 Compatibility with test lights. The rig, joint weights, triangle positions, vertex normals and animation samples match the previous file. The new maps import losslessly with mipmaps enabled. Inspect [colour](../../../assets/models/materials/deity_hand_albedo.png), [normal](../../../assets/models/materials/deity_hand_normal.png) and [ORM](../../../assets/models/materials/deity_hand_orm.png) at 2048².
