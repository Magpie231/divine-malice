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
