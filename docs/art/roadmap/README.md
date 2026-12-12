# Divine Malice · Art review

## Existing art

The left column shows the merged hand. On the right the knuckles and tendons lift into the light and the claws catch a narrower highlight. Both columns use the same fresh skin maps, rig and four animations. Warm light above, moonlight below.

![Dorsal hand comparison](hand.jpg)

The display face is [Alegreya SemiBold](../../../assets/ui/fonts/CREDITS.md). The 16 px feed and headings inherit it through UiTheme. Body text stays in the game’s plain font.

## Roadmap studies

These are proposals for Claude. Run the studies from the project root with Godot 4.5.1 after import. They use sample text and values and leave the game and saves alone.

    godot --resolution 1120x700 -s tools/roadmap_ui.gd

Tab cycles the screens. Left and right select a petition or measure. Up and down move between chronicle entries. Esc closes the study.

### 72 · Petitions

Use the existing paper cloud for the speaker and repeat the petition mark in the feed. The gold line indicates the selected petition even in greyscale. The five buttons are for comparing variants in the study.

![A potter asks for rain](study0.png)

### 73 · Island events

A forked trail makes the daytime comet distinct from fire. Castaways signal from broken timber. Locusts draw an uneven dark edge over millet. Keep the trader low and warm with a triangular ochre sail. Give the plague ship a high stern, a torn square sail and a cold stain at the waterline. This generated concept painting guides silhouettes and colour. The two boats are separate from the fishing and war canoes.

![Five island event concepts](island-events.png)

### 74 · The god’s ledger

Show a single measure at a time in its own units. A vertical rule, ring and dated caption connect each event to its sample. The awe example follows Olumbeni. Change the village name with the series.

![Sample food history](study1.png)

The [eleven editable SVGs](marks/) are under docs until gameplay defines the slots. The last row shows them at 24 px.

![Marks at two sizes](study2.png)

### 75 · Allied aid

    godot --resolution 1152x648 -s tools/allied_aid.gd

Two existing good hands reach in from opposite sides, 0.15 s apart. Gold rings mark the recipients. Both hands remain individually visible. This loops as a timing study. Reuse the grain sign for food and the sun for healing. Keep the defenders’ actual silhouettes visible on the approach.

![Hands over the village](aid.png)

## WI-80–84 · Integration gallery

These are renders of the supplied models and scenes in Godot 4.5.1 Compatibility. The gallery uses separate test lighting. The models still need a review in their actual gameplay situations, including night, closest zoom and comparison against the new procedural placeholders when available.

### WI-80 · The graveyard

The gate is on +Z. The [yard](../../../assets/models/buildings/graveyard.glb) and its whitewashed variant share sixteen plot anchors in four staggered rows. Row spacing is 1.8 m within the specified bounds, so alternating columns are offset to keep adjacent 2 m graves clear. The building portrait uses a sample of the existing grave model. The GLBs leave all plots empty. Keep the two import sidecars and the [marker conversion](../../../tools/graveyard_markers.gd) together. Set emitting on the grave wisps root.

![Graveyard portrait](../../../assets/ui/buildings/graveyard.png)

### WI-81 · Wildlife

Wolf, seal and fox above the rabbit, shore crab and rat. Below them are the warren, fox den and wolf lair. The animals use animated mesh parts, with 26 clips across four species sampled at 30 fps. The crab and rat are static single meshes. The crab uses a dedicated 256² shell set. Other animals use the existing shared PBR sets. The coats are a first pass with shared relief and shading. Dedicated sculpt bakes, close-up joint review and movement against the simulation remain for fidelity review.

![Wildlife models](wildlife.jpg)

### WI-82 and WI-83 · Sea and trades

The two graveyards and hunting lodge appear first. The second row shows the catch, forage basket and fishing canoe. Next come both war canoes and the slipway model. The last row shows the net and drying rack. The hull preview shows all parts together. Select one stage_0 through stage_3 on the slipway. Hide pennant until the bow is bloodied. Toggle fish_0 through fish_3 independently on the rack. The net is static in the hand.

![Shore and trade models](shore.jpg)

![Lodge portrait](../../../assets/ui/buildings/hunting_lodge.png)

The pose sheet samples each clip at 45% of its duration. The rows read left to right.

- adze, call, cast_net
- eat, forage, haul_net
- paddle, sit, sneak
- tend, throw_spear, wash

![Job poses](jobs.jpg)

These poses use the existing villager rig. The eleven new clips preserve the existing sneak cycle, which can play at two-thirds speed for a 0.8 m/s hunter. The right-hand prop is hidden by default. Claude should show it on hunters, hide it at release, and align job props and seating to gameplay. The gallery previews the body motion without job equipment. Review hand contacts, planted feet, release timing and cloth intersections once the jobs are wired.

### WI-84 · Miracles

![Tidal wave, locusts, rats, night terrors and call of the wild](miracles.jpg)

All five badges have matching 256 px stills and 4 × 4 sheets. Use 8 frames per second. The first frame matches the still byte for byte in decoded RGBA.

![Effect tests](effects.jpg)

From top left, in pairs, the renders show Call of the Wild and shoal glints, grave mist and locusts, net cast and night terrors, rat burrows and the tidal wave. The images show only the test background and effects. The wide rings intentionally extend beyond the crop.

| Scene | CPU particles | Integration |
| --- | ---: | --- |
| grave_wisps | 8 | Loop on each occupied plot during Blood Night |
| fish_shoal | 23 | Scale the root with fish remaining. Sixteen moving mesh silhouettes accompany the particles |
| net_cast | 26 | Place on water for 1.5 seconds |
| tidal_wave | 168 | Forward is −Z. Scale the 10 × 5 m wall, stop all emitters, retain the scene for two seconds |
| locusts | 230 | World-space particles. Apply the game wind to the emitters |
| rats | 36 | Remove after two seconds. The game moves individual rat models |
| night_terror | 76 | Three seconds. The game adds flicker |
| call_of_the_wild | 48 | Three expanding red rings over three seconds |

Run the import and slot checks from the repository root.

    godot --headless --import
    TEST_ONLY=test_art_delivery godot --headless -s tests/run_tests.gd

The slot tests cover the typed markers, roofs, pennants, stages, drying rack, clip names, static meshes, particle budgets and wave release. No audio assets or simulation changes are included.

