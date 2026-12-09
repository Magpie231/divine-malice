# Divine Malice: project bible

The living reference for what this game *is*: its vision, tone, look and conventions. Update it whenever a decision is made, and log each change at the bottom. Systems and the task list live in [`design.md`](design.md).

## Vision

**It's good to be bad.** You are an evil god on an island of mortals. They worship you because they're terrified of you, and that's exactly how you like it. Rule through fear, breed your followers so there are always more to spend, build the city that keeps the supply coming, and stamp out the smug good gods next door.

**Pillars**
1. **Fear is faith.** Worship comes from dread and awe. Spectacular cruelty is rewarded.
2. **People are a resource.** The city exists to make more people, and you spend them: in rituals, sacrifices, wars and labour.
3. **The good gods are the enemy.** Kind, glowing, insufferable deities run the other villages. You take those villages by terrifying them or by conquering them.
4. **Going all-in pays off.** Extreme strategies should be strong and fun, not traps.

**Not in this game:** a good path, a trainable creature, dungeon management, gesture casting.

## Tone

**Dark comedy.** Villagers live in awe and fear of the god. The humour is dry and comes from what people do under pressure. A fisher may hold up his catch like an offering while the rest of the village freezes. Their faces and bodies still show how much danger they think they are in.

- Villagers are not faceless. They grumble, gossip, panic and make excuses. Their reactions are the punchline.
- The good gods are funny because they're smug and sanctimonious, not because they're weak.
- The game never sneers at the player for being evil. It is gleefully complicit.
- No gore for its own sake. Implication, slapstick and cartoon exaggeration land better than realism.

**Writing voice:** dry, short and deadpan. Interface text can be wry ("Belief: plentiful. Morale: irrelevant."), but it must stay clear. The joke must never hide the information.

## Visual style

**Status: Agreed** (Magpie, 2026-12-09): stylised, chunky proportions and painterly textures. The [proposed style frames (WI-05)](art/README.md) turn this into pictures; once Magpie approves them, they are the reference for everything else.

- **Readable from the sky.** The camera is usually high. Silhouettes, colour and contrast matter more than fine detail. Mortals, their loads and their jobs must read at a glance from 60 m up.
- **Stylised, slightly chunky forms.** Exaggerated proportions are welcome: long-limbed villagers with expressive faces, fat-trunked trees and buildings with distinctive rooflines. Realism is not the goal; believable materials are.
- **Painterly, not photographic.** Textures are hand-painted or painted-over, with visible brushwork at close range and clean, flat colour from far away.
- **A dark pastoral world.** The coast keeps its warm earth, cool sea and olive grass under low storm light. Corruption reads locally in purple-black scorch, burnt reed and ash. Keep enough light on worker silhouettes and tools to read their reactions.
- **The hand is the main character.** It's what the player looks at most. It is gaunt and clawed, with menace and personality.
- **Weather is a character too.** Skies, clouds, rain, storms and fog are a large part of the look and change it a lot (see the weather system in `design.md`). Art for these comes later, but the palette has to work under both sun and storm.
- **Setting and villagers.** Magpie directed the style proposal toward an original fictional African-inspired island society. Keep the coastal landforms, water and vegetation and redesign the built settlement around rammed earth, sculptural woven roofs and indigo pottery. Villagers are Black, with very deep brown skin and lean, long-limbed silhouettes. Acting uses tense stances, flinches and carefully exaggerated shifts of weight. The larger gestures carry the joke while the expressions convey fear and awe. Their workwear uses predominantly undyed natural fibres, overlapping woven panels and cord belts. The proposal uses smaller job-colour accents alongside distinct loads and tools.
- **Period PC rendering.** The revised frames explore a late-1990s and early-2000s look through faceted geometry, broad hand-painted textures, simple diffuse light and restrained fog.
- **Our own look.** The fidelity target below is borrowed from a 2005-era game; the aesthetic is not. Don't reference any existing game's art directly.

## Fidelity and budgets

**Status: Agreed** (Magpie, 2026-12-09): the remaster approach.

**Target:** detail comparable to Black & White 2 (Lionhead, 2005), a high-end PC game of its year. That means 2005-level geometry and texture resolution, so models stay chunky and readable, and hundreds of villagers can share the screen.

**Where the numbers come from:** Lionhead never published Black & White 2's budgets, so the table below is estimated from typical high-end PC games of 2004 and 2005. The one community-reported figure is that the game's creatures used 512 × 512 textures and the evil hand 1024 × 1024. Black & White 2's own materials already used diffuse, normal, specular and light maps, according to community documentation of its model format, so modern PBR materials (albedo, normal, roughness) are a like-for-like update rather than a jump in fidelity.

**Approach: the remaster.** 2005 geometry and texture budgets, with modern materials and lighting: PBR, real-time shadows, ambient occlusion and fog. The game would read as a "remaster" of a 2005 game rather than a museum piece. Textures can go to twice the listed size where it visibly helps, since the target GPU has plenty of memory.

| Asset | Triangles | Textures (per set) |
|---|---|---|
| God hand | 4,000 to 8,000 | 1024² |
| Villager | 600 to 1,500 | 512² shared atlas, tintable tunic |
| Animal | 800 to 2,000 | 512² |
| Tree | 800 to 2,500, leaf cards included | 512² bark, 512² leaf atlas |
| Boulder | 150 to 600 | 512² shared rock set |
| Small building (house, store) | 1,000 to 3,000 | 512², plus shared trim sheets |
| Large building (temple, wonder) | 4,000 to 12,000 | 1024² |
| Field | 200 to 800 | 512² |
| Terrain | n/a | 512² to 1024² tiling sets, blended by splat map |
| Effects (fire, rain, miracles) | n/a | 256² to 512² sprite sheets |

Budgets are targets, not hard limits. Go over them when it visibly improves something the player looks at a lot, such as the hand.

### Palette (current placeholders)

| Element | Colour | Notes |
|---|---|---|
| Grass | `#54802B` to `#6B8F33` | Warm and slightly yellow |
| Sand | `#D4BF87` | |
| Rock | `#736B63` to `#8C857A` | Steep slopes and peaks |
| Shallow sea | `#389E9E` | Turquoise over sand |
| Deep sea | `#0A2B52` | |
| Hand skin | `#765F80` | Grey-violet |
| Claws | `#380A12` | Dried-blood dark |
| Selection ring | `#F2334D` | The god's red |

**Job colours** (villager tunics, readable from the sky):

| Job | Colour |
|---|---|
| Idle | `#CCB88F` undyed linen |
| Woodcutter | `#94572B` brown |
| Quarrier | `#808594` slate grey |
| Farmer | `#DBB338` wheat yellow |
| Fisher | `#3D75B8` sea blue |

The palette for the god's corruption is still to be defined.

## Scale and units

- 1 unit = 1 metre. Y is up and sea level is y = 0.
- The island is currently 512 m × 512 m.
- Villagers: about 1.8 m. Trees: 7 to 8 m. Boulders: radius 0.6 to 2 m.
- The hand is about 4.5 m long at base scale, and grows with zoom so it stays readable on screen.

## Design conventions

- **Balance is not equality.** There should be a best strategy and a worst one. Strong lines that players discover are welcome because they reward experimenting and replaying. Tune away what feels bad or broken (bugs, choices that backfire, dead options, punishing commitment), not what is merely strongest.
- **Physical first.** If the hand can plausibly do something directly (carry, drop, throw, squash), let it. Menus are for scale, not for basics.
- **Two hands.** The left mouse button is the physical hand: grab, throw, drag the land. The right mouse button is the commanding hand: select and give orders. Both routes reach the same results; the commanding hand scales up for crowds.
- **Every cruelty has feedback.** An action that frightens people needs a visible, audible reaction, both from the victims and from the onlookers.
- **Original only.** Genre mechanics are fine. Specific names, characters, art and looks from existing games are not.

## Naming

- Game title: **Divine Malice** (working title).
- Code: `PascalCase` class names, `snake_case` files and functions. Asset files are `snake_case` with numbered variants (`boulder_3.glb`).

## Open questions

- What does the player's god look like beyond the hand? Is it ever seen?
- What does corruption look like on terrain, buildings and villagers?
- Villagers are hard to see from the default camera height. Fix this through art (bigger heads, brighter tunics, outlines) or through gameplay (zoom, highlights)?
- Do the good gods have a visible avatar, or only their followers and glowing works?
- Music and sound direction.

## Change log

- **2026-12-09:** Bible created. Hook, pillars, tone (dark comedy), evil-only, no creature or gestures, and the two-hand controls set by Magpie. Placeholder palette and scale written down. Visual style drafted, pending style frames.
- **2026-12-09:** Fidelity target set by Magpie: detail comparable to Black & White 2 (2005). Draft budgets estimated from that era and a draft visual style written, both pending approval. Visual work items put on hold until the style is agreed. Job colours added. Weather named as a major part of the look.
- **2026-12-09:** Magpie approved the visual style and fidelity: the remaster approach (2005 budgets with modern PBR materials and lighting), stylised chunky proportions, and painterly textures. Both sections are now marked Agreed. Visual work items are open, starting with the style frames.
- **2026-12-10:** Added the first four WI-05 concept frames for Magpie’s review. The village pair proposed a localized purple-black scorch with mauve ash and intact job colours.
- **2026-12-10:** Magpie asked to retain the landscape and redesign the settlement as a fictional African-inspired culture with Black villagers. Revised all four frames around a red-earth coastal village with woven roofs, lankier proportions and mostly undyed fibre clothing. The revised frames and corruption palette await approval.
- **2026-12-10:** Refined WI-05 after Magpie’s review. The villagers have much deeper brown skin and show awe and fear through expressive poses. The revised frames propose a darker, visibly faceted late-1990s and early-2000s PC aesthetic with dry humour in the villagers’ behaviour.
