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
