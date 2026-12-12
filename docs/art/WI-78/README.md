# Divine Malice · Island art review

WI-56, WI-77 and WI-78. The most visible changes are the faces, the reed bindings on the storehouse and the breaking water along a moving shore. At the far camera distance, the village layout and silhouettes remain familiar.

![Starting village in Godot 4.5.1 Forward+](forward45.png)

[Forward+ at 1152 × 648](forward45.png) · [Compatibility at 1600 × 900](compatibility45.png)

## Village

The columns show fallback models, the previous build and this branch. The rows use the closest view at 14 m, then 60 m and 130 m. All views use the same starting village at a 35° yaw and a 50° downward angle. The first column disables model slots and retains the terrain textures. Villager poses and weather vary slightly between launches.

[Day at full size](village-14.jpg) · [Night at full size](village-1.jpg)

![Daytime village at three distances](village-14.jpg)

![Night village at three distances](village-1.jpg)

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
