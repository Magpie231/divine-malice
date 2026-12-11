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

## Sound

**Status: approved** (Claude's proposal, with screams added and the rest approved by Magpie, 2026-12-10). WI-26 fills all 47 sound slots with original sound design and credited CC0 recordings. The game falls back to the synthesised cues if a slot file is missing.

- **The mortals sound small, dry and handmade.** Wood knocks, clay thuds, reed rustles, a spade in red earth. Their tools are close and percussive, never orchestral.
- **The god sounds enormous and a little ridiculous.** Miracles are low, slow and heavy: a rumble that takes its time, a boom with a long tail. Thunder rolls. A miracle you can't afford gets a flat, deflating "bwomp".
- **Villagers scream when it's earned** (Magpie, 2026-12-10). On fire, they scream until it's out or they are. Thrown hard, they scream all the way down, and the landing cuts it off. Someone nearby shrieks when a neighbour is splatted, crushed, struck by lightning or burned to death. A building catching fire sets the village screaming. Day to day they stay small: a yelp when grabbed, an "oof" for a quiet death, a cough when sick. The comedy is still in the timing.
- **Voices fit the speaker.** Women's voices are higher than men's and children's higher still, and no two villagers sound quite alike.
- **The good god is saccharine.** Bright little bell chimes for its blessings and a smug two-note call when its faithful set out. Nothing majestic.
- **Interface sounds are wooden tines** (a kalimba-like plink), quiet and short.
- **Ambience:** the sea, always; the wind as hard as it blows; rain under rain clouds; crackling fires. A rocking house creaks. After dark, insects trill and a frog grumbles. When the god drags the sky, the heavens grind like a millstone the size of the world.
- **Music** (WI-27) follows the island's mood: calm, night, the good village's own tune, unease, plague, dread and war, with a menu loop and a short sting for winning and losing. Under all of it, the island's people are both in awe of their god and terrified of it: dread is worship and terror at once, never heroic. It should be sparse and percussive, built on the island's own instruments (invented, African-inspired: tuned wood, drums, tines, rattles), never borrowed from a real tradition's songs, and never a recognisable theme from another game.
- **Originality:** recordings must be original or carry a licence that allows use in a commercial game (CC0 preferred); list the source and licence of anything not made for the game in `assets/audio/CREDITS.md`.

## Visual style

**Status: Approved** (Magpie, 2026-12-10). The [four WI-05 style frames](art/README.md) establish the visual style and tone for future art.

- **Readable from the sky.** The camera is usually high. Silhouettes, colour and contrast matter more than fine detail. Mortals, their loads and their jobs must read at a glance from 60 m up.
- **Stylised, slightly chunky forms.** Exaggerated proportions are welcome: long-limbed villagers with expressive faces, fat-trunked trees and buildings with distinctive rooflines. Realism is not the goal; believable materials are.
- **Painterly, not photographic.** Textures are hand-painted or painted-over, with visible brushwork at close range and clean, flat colour from far away.
- **A dark pastoral world.** The coast keeps its warm earth, cool sea and olive grass under low storm light. Corruption reads locally in purple-black scorch, burnt reed and ash. Keep enough light on worker silhouettes and tools to read their reactions.
- **The hand is the main character.** It's what the player looks at most. It is gaunt and clawed, with menace and personality.
- **Weather is a character too.** Skies, clouds, rain, storms and fog are a large part of the look and change it a lot (see the weather system in `design.md`). Art for these comes later, but the palette has to work under both sun and storm.
- **Setting and villagers.** The setting is an original fictional African-inspired island society. Preserve the coastal landforms, water and vegetation. Build the settlement around rammed earth, sculptural woven roofs and indigo pottery. Villagers are Black, with very deep brown skin and lean, long-limbed silhouettes. Acting uses tense stances, flinches and carefully exaggerated shifts of weight. The larger gestures carry the joke while the expressions convey fear and awe. Their workwear uses predominantly undyed natural fibres, overlapping woven panels and cord belts. Identify jobs through small cloth accents and distinctive tools and loads.
- **Period PC rendering.** Aim for the best PC games of 2003 and 2004 (raised from the late 1990s, then from 2000 to 2005, on 2026-12-11): rounded, well-built geometry whose silhouettes don't show their polygons, normal maps baked from detailed sculpts on everything, rich hand-painted textures with baked ambient occlusion, dense ground cover, soft shadows, restrained fog, a little bloom and shining water. Facets stay only where a material is faceted (cut stone, basalt).
- **Our own look.** Use the approved frames as the visual reference. The budget estimates below come from period hardware and games.

## Fidelity and budgets

**Status: Agreed** (Magpie, 2026-12-09): the remaster approach.

**Target (raised again 2026-12-11, Magpie's call):** the best PC games of **2003 and 2004**, "so much improved over what we have right now". Keep the approved frames' palette, painterly textures and chunky, readable forms, but build and render them at that era's high end: detailed models with smooth silhouettes, normal maps baked from high-poly sculpts, baked ambient occlusion, rich ground cover, soft shadows, a little bloom on fire and miracles, wind in the vegetation and water that shines. The budgets below are from 2003 and 2004 and replace the earlier 2004–2005 estimates, which were set for faceted, remastered-1990s art.

**What that era looks like, for the art:** the high-end PC games of 2003 and 2004 (for example Far Cry, Half-Life 2, Doom 3, Rome: Total War and The Sims 2) are the reference for technique, never for look: nothing of theirs is copied. Their marks are:
- **Sculpted detail baked down.** Each model is sculpted in high detail (folds in cloth, cracks in clay, knots in bark, veins in the hand) and that detail is baked into a normal map on a lighter game model. This is the single biggest step up from what we have.
- **Silhouettes that don't show their polygons.** Enough geometry that curves (heads, limbs, pots, round huts, tree trunks) read as curves at the game's closest zoom. Bevel hard edges so they catch light.
- **Textures with depth.** Hand-painted albedo with the light kept out of it, a baked ambient-occlusion map, a roughness map that tells wet from dry and worn from new, and small painted wear (dust at the foot of walls, soot over doors, smoothed handles).
- **Animation with weight.** Clips at 30 frames per second with anticipation and follow-through, and secondary motion where it's cheap: wraps, loincloths, staff tassels, reed fringes.
- **Effects from animated sprite sheets.** Fire, smoke, dust, sparks and souls drawn from painted flipbook sheets (4 × 4 or 8 × 8 frames) rather than flat dots, soft where they meet the ground.
- **Level of detail.** Godot builds lower-detail versions of every imported mesh itself, so author only the full model; keep its silhouette clean so the automatic reductions hold up from 60 m.

**Where the numbers come from:** estimated from typical high-end PC games of 2003 and 2004, whose characters ran to about 2,000 to 5,000 triangles with 1024² or 2048² texture sets and normal maps, and whose crowds and buildings were lighter. Black & White 2 (2005) is the floor rather than the target: community documentation reports 512² textures on its creatures and 1024² on its hand. Modern PBR materials (albedo, normal, roughness, ambient occlusion) are the like-for-like update of that era's diffuse, normal, specular and light maps.

**Approach: the remaster, raised.** Model and paint at the 2003–2004 high end, then light it with today's tools: PBR materials, real-time shadows, screen-space ambient occlusion, fog and bloom. Textures can go to twice the listed size where it visibly helps.

| Asset | Triangles | Textures (per set) |
|---|---|---|
| God hand | 10,000 to 20,000 | 2048², sculpt-baked normal and AO |
| Villager | 1,500 to 3,000 | 1024² shared atlas, sculpt-baked normal, tintable cloth accents |
| Animal | 1,500 to 3,000 | 1024² |
| Monster (Abomination, shade) | 3,000 to 6,000 | 1024² to 2048² |
| Tree | 2,500 to 6,000, leaf cards included | 1024² bark, 1024² leaf atlas with alpha |
| Boulder | 600 to 1,500 | 1024² shared rock set |
| Prop (bucket, grave, regalia) | 300 to 1,500 | share a 1024² props atlas |
| Small building (house, store, work building) | 3,000 to 8,000 | 1024², plus shared trim sheets |
| Large building (temple, shrine, wonder) | 8,000 to 25,000 | 2048² |
| Giant (the Avatar) | 25,000 to 40,000 | 4096² albedo |
| Field | 800 to 2,000 | 1024² |
| Terrain | n/a | 1024² to 2048² tiling sets, with a close-up detail normal |
| Effects (fire, rain, miracles) | n/a | 512² to 1024² animated sprite sheets |

Budgets are targets, not hard limits. Go over them when it visibly improves something the player looks at a lot, such as the hand.

### Palette (current placeholders)

| Element | Colour | Notes |
|---|---|---|
| Grass | `#4D5229` to `#666130` | Olive, dulled to match the storm-lit style frames |
| Sand | `#B8A680` | |
| Rock | `#666166` to `#807A7A` | Steep slopes and peaks |
| Shallow sea | `#2E7A80` | Dark teal; clear turquoise `#298080` over the sand |
| Mid sea | `#124557` | Sea-green between the shallows and the deep |
| Deep sea | `#0D2138` | |
| Surf and whitecaps | `#EDF5F2` | Foam lapping at the shore in bands, and on the crests in a wind |
| Wet sand | the sand at 60% | Darker and glossy where the surf runs up |
| Hand skin | `#765F80` | Grey-violet |
| Claws | `#380A12` | Dried-blood dark |
| Selection ring | `#F2334D` | The god's red |
| Temple glow, influence edge | `#F2334D` | The god's red again: anything that belongs to the god glows this colour |
| Altar embers, sacrifice | `#F2334D` | The god's red: the altar's ember bowls, and the column of red sparks when someone is offered or a ritual ring is consumed |
| Miasma, sickness | `#8C9938` | A sickly yellow-green haze, low to the ground. The sick take a sallow cast (`#6B662E`) and cough |
| Undead | `#45523D` | Grey-green skin, mouldering cloth, the job colour darkened. Arms out in front, a stiff lurch |
| Raising | `#73D98C` | Cold green sparks rising from the body as it gets up |
| Sigil | `#F2334D` | The ring's sigil, the god's red, burning hotter (`#FF9E6B`) as the power builds |
| Blood moon | `#F2291F` | The moon on a Blood Night, and a red cast to its light and the night |
| Hope | `#FFD161` | The good god's gold: the glimmer about the hopeful, the shrine's glow, and a warm cast (about ×1.22, 1.06, 0.72) over a hopeful village's land |
| Despair | `#E0E0ED` | A despairing village's land drained towards grey, faintly cold |
| Fear | `#948AA8` | A terrified village's land: shadow pooled in the hollows and the grass drained to a cold grey-violet |
| Good hand | `#EDD1B8`, `#F2EDDB`, `#FFD161` | The good god's hand: pale, soft skin; a pressed white sleeve; a gold ring and hem |
| Goat coats | `#4D3624`, `#757069`, `#1F1C1C`, `#BDB091` | Dark brown, grey, black and cream: the island's goats, one coat each |
| Barrenness | `#9E8C66` | The mark of Barrenness: dry husk, dust |
| Ill Luck | `#8CB359` | The mark of Ill Luck: a sour, bilious green |
| Madness | `#B859FF` | The mark of Madness: a feverish violet |
| Prophet's mantle | `#5C0F17` | The evil prophet's mantle: dried-blood red, under a near-black thorned staff topped with the god's red eye |
| Avatar | `#121012` with veins of `#F2334D` | The god's body: black stone split into plates by glowing cracks of the god's red, a cold rim of souls (`#DBCCFF`) at its edges, burning white-gold where it comes apart |
| Bear | fur `#3B291C`, muzzle `#6B5238`, claws `#D9CCB3` | A heavy, dark-brown bear with a paler muzzle and pale claws; its cave is grey rock `#5C544F` round a black mouth `#080608`, old bones in front |
| Sea life | whale `#3B4252`, dolphin `#7A8596`, bellies `#C7CCD1` | Slate whales and grey dolphins with pale bellies; the spout and splashes are white sea spray |
| Wildflowers | ochre `#D9A633`, chalk `#E8E3D1`, indigo `#6B5BA6`, coral `#D9594C` | Small heads on thin stalks, in drifts of one colour through the lush grass; never a carpet |
| Pebbles | `#5C5A55` to `#857F78` | Grey island stone, scattered on stony ground, paths and bare earth |
| Birds | `#1F1A1F` | Dark birds, nearly black, with greyer wing tips: specks wheeling over the island from the god's height |
| Abomination | `#8A7A78`, patches `#61545C`, stitching `#290F12` | Sewn-together dead flesh: a bloodless grey-violet, darker patches where the parts don't match, black thread; a bleached goat skull (`#DBD1B3`) for a head and a black goat's coat on the borrowed limbs |
| Mortician | `#5C6654` | The mortician's wrap: a stained, bloodless grey-green |
| Good prophet's mantle | `#F2EDDB` | The good god's prophet: a bleached, pressed white, with a pale staff and a gold sun disc |
| Lava | `#FF5C12` | Molten lava in the cracks between black crust plates, white-hot `#FFDB6B` where it is freshest; it cools to a dull red seam, then nothing |
| Basalt | `#1C1A1C` | Cooled lava on the land: black, ropy, a little glassy. It stays for good |
| Fissure | `#66301C` | Torn red earth at an earthquake's lips, black (`#080406`) below, with the god's red breathing far down in it |
| Souls | `#DBCCFF` | Pale violet-white wisps dragged through the air to the temple, and the hoard wheeling over it. A lost soul rises grey (`#9EA3AD`); a soul the good god keeps rises gold, as everything of the good god's does |
| The good god | `#FFD161` | Gold: the shrine's dome and sun disc, and the shimmer when it heals. Anything that belongs to a good god glows gold, as the evil god's things glow red |
| Good villagers | `#E6DEC7` | Bleached cloth, almost white, with the job colour washed out. They lose it the moment they become yours |
| Moonlight | `#9EB8FF` | Cold blue light at night, with a blue-indigo ambient (`#3D4775`) so the island stays readable |
| Lamplight | `#FF9E4D` | Warm hearth light from inside a hut at night; a doorway glows deeper (`#F26B24`), never white |
| Night sky | `#04050E` to `#121424` | Deep indigo, top to horizon, with pale stars and a pocked moon (`#D9E0FF`) |
| Dusk | `#C76638` | The horizon at sunrise and sunset, under a bruised violet top (`#291F36`) |
| Altar slab | `#211F21` | Dark basalt, with a dried-blood stain (`#660A0F`) down its middle channel |
| Fire | `#FF8C26` | Flames and the fireball. Hot and yellow at the base, red at the tips, with dark smoke |
| Lightning | `#BFCCFF` | Cold blue-white. Miracles of the sky are cold, miracles of fire are warm |
| Burnt | `#171214` | Charred trees and corpses, scorched ground. Close to black, a touch warm |
| Cloud | `#B3B3B3` | Plain clouds are a dull grey, never white: this is a storm-lit island |
| Rain cloud | `#73757F` | |
| Storm cloud | `#30303D` | Nearly black, with a cold violet cast |
| Rain | `#B3BFD9` | Thin, cold streaks |
| Fog | `#BDC2C2` | Pale, damp grey; thick enough to lose a village in |
| Frost | `#DCE3EB` | Patchy rime on open ground, never a full blanket |
| Ice and snow | `#C9DCE6` | Frozen shallows creeping out from the shore; slow white flakes |
| Cold light | `#C7DBFF` | The sun thinned to blue in a cold snap |

**Job colours** (cloth accents; on the placeholder villager, the wrap and headband):

| Job | Colour |
|---|---|
| Idle | `#CCB88F` undyed linen |
| Woodcutter | `#94572B` brown |
| Quarrier | `#808594` slate grey |
| Farmer | `#DBB338` wheat yellow |
| Fisher | `#3D75B8` sea blue |
| Builder | `#C7662E` rust orange |
| Worshipper | `#5E2B73` deep violet |
| Celebrant | `#9E141F` blood red (kneels in the altar's ring, waiting to be spent) |
| Soldier | `#241F21` black iron, with a tall spear |

Corruption uses purple-black scorch and mauve ash. Provisional values (2026-12-10, awaiting Magpie's approval):

| Use | Colour |
|---|---|
| Corruption ash (thinly rotten ground, the edge of a building's stain) | `#8C7087` mauve ash, shaded by the ground beneath |
| Corruption scorch (rotten ground, the stain on walls) | `#291A2E` purple-black |
| Withered tree | `#2B1A2E` purple-black bark, no leaves |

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
- How should corruption spread through terrain and buildings, and how should it affect villagers? A provisional version is in the game (design, "Corruption (provisional)"): the temple and sacrifices rot the ground, it creeps only through the god's influence, and it unsettles people while strengthening the god's prayers. Magpie to confirm or redirect.
- Villagers are hard to see from the default camera height. Check whether silhouettes, cloth accents and loads are clear in the approved style. Use the results to tune contrast or camera zoom.
- Do the good gods have a visible avatar, or only their followers and glowing works?
- Music: should the quiet moods (calm, night, the rival's tune) stay as sparse as they are (a phrase, then up to a minute of silence)? Magpie to decide.

## Change log

- **2026-12-09:** Bible created. Hook, pillars, tone (dark comedy), evil-only, no creature or gestures, and the two-hand controls set by Magpie. Placeholder palette and scale written down. Visual style drafted, pending style frames.
- **2026-12-09:** Fidelity target set by Magpie: detail comparable to Black & White 2 (2005). Draft budgets estimated from that era and a draft visual style written, both pending approval. Visual work items put on hold until the style is agreed. Job colours added. Weather named as a major part of the look.
- **2026-12-09:** Magpie approved the visual style and fidelity: the remaster approach (2005 budgets with modern PBR materials and lighting), stylised chunky proportions, and painterly textures. Both sections are now marked Agreed. Visual work items are open, starting with the style frames.
- **2026-12-09:** Step 3 (construction). Builder job colour added. Building placement shows a green or red ghost with a plain-language reason. New quips for finished buildings and stalled sites follow the usual deadpan.
- **2026-12-10:** Added the first four WI-05 concept frames for Magpie’s review. The village pair proposed a localized purple-black scorch with mauve ash and intact job colours.
- **2026-12-10:** Magpie asked to retain the landscape and redesign the settlement as a fictional African-inspired culture with Black villagers. Revised all four frames around a red-earth coastal village with woven roofs, lankier proportions and mostly undyed fibre clothing. The revised frames and corruption palette await approval.
- **2026-12-10:** Refined WI-05 after Magpie’s review. The villagers have much deeper brown skin and show awe and fear through expressive poses. The revised frames propose a darker, visibly faceted late-1990s and early-2000s PC aesthetic with dry humour in the villagers’ behaviour.
- **2026-12-10:** Magpie approved the four WI-05 frames as the visual style and tone reference. The approval opens the remaining art work items.
- **2026-12-10:** Placeholder art moved towards the approved frames: villagers have deep brown skin, lean long-limbed bodies and an undyed fibre skirt, with the job colour on a wrap and headband. Houses and the granary are red clay on dark stone plinths under scooped reed roofs, with cobalt jars; fields are millet on red earth; broadleaf trees have flat, acacia-like crowns. Raised the villager names as an open question.
- **2026-12-10:** Step 8 (weather). Cloud, rain-cloud, storm-cloud and rain colours. Clouds are see-through and thin out when the camera comes close, so weather never hides the village for long. Deadpan for the weather: people blown over by a gale ("The wind is not sorry.") and crops failing in drought.
- **2026-12-10:** Palette table updated to the darker, olive land and dark teal sea used since the style frames were approved.
- **2026-12-10:** Step 7 (miracles and fire). Fire, lightning and burnt colours added. Fire's comedy is in the villagers: a burning villager drops what they're carrying and runs for the sea, and the deadpan reports what was lost ("A house has burned down. Its family is now outdoors, and nervous.").
- **2026-12-10:** Steps 4 to 6 (population, faith, fear). Worshipper colour and the rule that the god's red marks everything that belongs to the god (temple eye, influence edge). Mood is shown on the villagers themselves: fear makes them flinch and tremble, despair drains the colour from their clothes, and broken villagers hang their heads. New deadpan lines for births, growing up, starvation, a terrified village and broken villagers.
- **2026-12-10:** Step 9 (sacrifice). Altar colours and the celebrant's blood red. Sacrifice stays off-screen in the gory sense: the victim wriggles on the slab, a column of red sparks rises, and the deadpan does the rest ("Ama gave everything. Well, it was taken."). The god gets "full" after several offerings in a row. Onlookers are relieved it wasn't them, which is the joke and the mechanic: a sacrifice eases the despair of those who watch.
- **2026-12-10:** Step 10 (plague and undeath). Miasma, sickness, undead and raising colours. Plague comedy is social: the neighbours stand further apart ("Everyone nearby has decided they don't know them."). The undead are dry workplace comedy, never horror: "A body gets up again. It is ready for work, and in no hurry."
- **2026-12-10:** Step 11 (the good god). The rival village is Mercy Point: whitewash, gold and bleached cloth against the evil god's red and dark stone. The good god is never shown, only its interference, and the comedy is its relentless niceness, reported deadpan ("A gentle rain falls on the fires in Mercy Point. How thoughtful."). Defections are the evil god's failure ("Their new god has promised to be nice."); conversion is the village giving up ("Their god has gone quiet, and they are yours now."). A rival's news is prefixed with its name.
- **2026-12-10:** Step 12 (war). Soldiers wear black iron and carry a tall spear; the barracks is a clay hall ringed with stakes, flying the god's red. War is a massacre played as a workplace report, never a battle: the good villagers run, their god fusses ("A spear glances off Tiwa. Their god is watching, and fussing."), and the deadpan is in the soldiers' enthusiasm ("They have been told to be thorough."). Soldiers kill; they don't burn. The god does the burning.
- **2026-12-10:** Step 13 (first complete loop). The end screen keeps the deadpan: winning is the good god leaving quietly ("Nobody waved."), losing is the god's own fault ("You spent them all. It was fun while it lasted."). The tally counts the people spent, not the god's achievements. Placeholder look: a dark wash over the island with centred text, until interface art exists.
- **2026-12-10:** Built the production art for WI-01 to WI-22. The buildings share red earth and woven roofs. The rival shrine uses whitewash and a gold sun, the altar uses basalt and red embers, and the barracks uses dark stakes and red pennants. The miracle effects use layered flame, smoke and coloured motes. Villagers use tintable fibre and skin materials and rigged reactions to sickness, undeath and combat. Trees lose their foliage when burnt, and crops disappear until the soil recovers.
- **2026-12-10:** The known gaps (firefighting, burials, shunning the sick, the woodland growing back). The comedy stays in the deadpan and in the followers' small selfishness: firefighters "beat it to death with a sack", the dead are buried with no ceremony ("Nobody said anything nice."), and the well avoid the sick by suddenly "remembering somewhere else to be". Graves are turned earth and a crooked stake, dug without love. Worshippers keep praying while the village burns.
- **2026-12-10:** Wired in the production ground and clouds. The ground blends the six texture sets under a slight storm-lit grade, and the earth around buildings is worn bare and red. Clouds are soft vapour that thins at the edges, and their shadows are soft and graded (as in the frames), never hard black.
- **2026-12-10:** Magpie's tuning calls. Buildings cost a lot of wood and stone, so growth is earned. Firefighters are a little slower. Gravediggers can catch the plague from the body they bury, and that stays: it is the right kind of joke.
- **2026-12-10:** Villager names fit the setting (Magpie's call): African-inspired and invented for the island, not lifted wholesale from one real language. Two or three open syllables, soft consonants and nasal clusters (Abeko, Ndali, Tiwa, Kibwe), and never the names of gods, heroes or famous people.
- **2026-12-10:** The nursery (Magpie's request). The joke is in the efficiency: the families are told to get on with it, and the children come out of the door at a run ("%s is born, and is out of the nursery door before anyone can stop them."). Cheerful neglect rather than menace: a fenced yard, worn toys, tiny wraps on a line. When it burns, the children are "now everyone's problem".
- **2026-12-10:** The good god's army (Magpie's call: war alone shouldn't win). Defenders are ordinary villagers in bleached cloth, handed a spear and "a short talk about protecting the innocent". They pray before they fight ("They have prayed about it first."). They never attack, only defend, so the good god stays smug rather than menacing. Winning means softening the village with miracles first.
- **2026-12-10:** WI-23 adds a low, faceted mound of turned earth and a crooked palm stake. The grave sinks over the last four seconds of its fifteen-minute lifetime. Firefighters and gravediggers now have distinct sack-beating and spade-digging loops.
- **2026-12-10:** The good god's raiding parties (Magpie's call). The good god is still smug, not cruel: its faithful march out "to save your followers from you. With spears.", each stops after saving two souls, and they never strike children ("They are not monsters."). The dead are "saved from you by the faithful of a better god. Permanently." Your soldiers answer with less ceremony ("Your soldiers leave off drilling to deal with the visitors.").
- **2026-12-10:** Women and men (Magpie's call: "you're an evil god"). Every villager is one or the other, and it takes one of each to make a child. The evil god's soldiers go for women and children first, because a village can't replace them; the good god's raiders never touch women or children and never finish a village off. "Mercy will be their undoing." Keep it deadpan and unshown: no lines that relish the killing of women or children, just the soldiers' cold arithmetic and the good side's smug restraint. Women wear a tall indigo head wrap (`#333B80`), which reads from the god's height.
- **2026-12-10:** Villagers have sex to make children (Magpie's call: "they ought to be having sex"). It is never shown: the couple walk home mid-shift, disappear inside, and the house rocks on its footings until a child appears. The joke is the house, the timing and the village's polite silence ("A house is rocking on its posts. Ama and Kofi are inside. Nobody mentions it."), never anything explicit. The deadpan treats it as one more job done for the god.
- **2026-12-10:** Armies are men only (Magpie's call). On both sides, a spear is a man's job; women sent to the barracks are turned away with the evil god's priorities made plain ("Women are needed elsewhere, as you know."). The good god's raiders still spare women and children, so mercy stays their undoing.
- **2026-12-10:** Raids grow with the threat you pose (Magpie's call). The good god notices a growing, armed village and says so politely, raises whitewashed houses overnight for eager volunteers, and sends its faithful more often and in greater numbers. Still smug, never cruel: it is only ever saving your followers from you.
- **2026-12-10:** The good village is renamed Olumbeni (Magpie's call: "Mercy Point" was an English name in an African-inspired world). It follows the villager-name rules: invented, soft and open-voweled, pleasant to say, and as smug as a place name can be. Earlier entries here still call it Mercy Point.
- **2026-12-10:** Food is carried (Magpie's call). Villagers collect a few meals at the store and eat them wherever they are, so hunger shows up as people trudging to the store, and an empty store as a queue with nothing at the end of it.
- **2026-12-10:** Quarantine (Magpie's call). The pest house is a shabby clay hut in a fenced yard of reed mats, with a yellow-green rag on a pole by the gate. The comedy is the family's relief, not the patient's suffering ("The family has aired the bed.", "Visiting hours are never."). Asked for art as WI-25.
- **2026-12-10:** Sound (Magpie asked for placeholder SFX). Added a provisional "Sound" section: small, dry, handmade sounds for the mortals; enormous, slightly ridiculous ones for the god; no screams; saccharine chimes for the good god; wooden tines for the interface. Every sound is a synthesised placeholder until recordings arrive through the audio slots (WI-26).
- **2026-12-10:** Screams (Magpie: "There should be screams of course, when villagers are set on fire or the village is burning"). Replaced "Villagers don't scream" in the Sound section: villagers scream while burning, when thrown hard (cut off by the landing), and when a building catches fire; a witness shrieks at a violent death. Voices are pitched by sex and age.
- **2026-12-10:** Magpie approved the Sound section ("All of that sounds good"). Olumbeni builds its own pest house when the plague first shows itself there (Magpie's call); finished, it is "freshly whitewashed, with flowers on the gate".
- **2026-12-10:** WI-24 and WI-25 use the village's rammed earth and woven reed. The nursery opens onto a scuffed yard with toy blocks and a line of small wraps. The pest house keeps six reed mats clear behind the sickness pennant. Olumbeni's builders put up limewashed walls and tie flowers to the gate. The villager model has a fitted indigo wrap rigged to the head, with woven texture preserved through rival and undead tints.
- **2026-12-10:** WI-26 supplies 41 production cues, including recorded screams, dry tool impacts, low miracle tails, wooden interface tines and five seamless ambience loops. The [audio credits](../assets/audio/CREDITS.md) record the sources and licences.
- **2026-12-10:** Saving and options (Magpie asked for save and load). The game menu speaks plainly ("Carry on", "A new island") with the bible's dry asides kept to the messages: an autosave reports "Saved (automatically). The god takes notes." and a load "The game is as you left it. So are they."
- **2026-12-10:** Magpie asked for low-resolution land deformation (raising and lowering the ground) as groundwork for extreme miracles such as a volcano, and for a physics pass: thrown rocks break houses apart, fires burn buildings away unless villagers douse them with water from a nearby source, and village life is simulated in more visible ways.
- **2026-12-10:** Buildings that break (Magpie: thrown rocks break houses dynamically, and fire burns them away unless villagers douse it with water). Hits knock ragged holes through the walls, with the dark inside showing and clay, reed and stone rubble flying out; collapses end in a cloud of red-earth dust. Fire eats buildings from the roof down, blackening the walls ahead of it, with a thin ember line at the burned edge (kept narrow: wide glowing bands read as spots, not fire). Beating with sacks can only hold a building fire back; water puts it out. Firefighters carry buckets over their heads like any other load. Wells join the village's buildings in its stone and reed.
- **2026-12-10:** Village life (Magpie: "the simulation aspects of village dynamics must be expanded upon in several meaningful and visually evident ways"). Feet wear red-earth paths that grass reclaims. Villagers grow old: elders stoop over a staff in faded cloth, and the feed is as unsentimental about it as about everything else ("Nobody has offered them a chair."). Housemates kneel and wail by their dead, and visit graves; grief is the one thing the game plays straight in sound (the `wail` cue), while the feed keeps its eye on productivity ("It is not affecting their output yet, but it will."). Heirs take up the dead's tools ("It is still warm.").
- **2026-12-10:** Plague as a weapon (Magpie's list). Pestilence alone can be sent beyond your influence, at twice the price. Olumbeni's god only sees suffering, not infection, and cures one patient at a time with a gold shimmer, very hands-on; when the belief runs out it gives up with good manners ("The coughing continues without supervision."). Everyone on the island knows whose plague it is, and a good village's faith wavers when its god lets someone die of it.
- **2026-12-10:** Two more great miracles (Magpie's list: "raise a graveyard, and one for war"). **Open the Graves** empties every grave in reach, however old; the dead "climb out and report for work, some of them in pieces". **Bloodlust** turns the god's soldiers' cloth a glowing red and their eyes redder ("They would like to hurt someone, quickly."). Souls a great miracle uses up are gone for good: their bodies can't be raised.
- **2026-12-10:** Despair has consequences (Magpie's list). The feed treats a riot as a petty civic matter ("They have brought sticks, and grievances.") and desertion as poor manners; a broken villager who lies down on the altar unasked is presented as initiative. Riots are the one place where your own people hurt your buildings, so their damage is chips and the odd torch, not a demolition.
- **2026-12-10:** A rival that grows (Magpie's list). Olumbeni plans its own fields, houses, a well and a nursery; the feed reports it with mild exasperation ("They are building it together, singing, which slows them down."). The good plan their families, and pray when their bellies are full.
- **2026-12-10:** Fog and cold snaps (Magpie's list). Fog is pale, damp grey (`#BDC2C2`) and swallows everything beyond a stone's throw; it hides the god's cruelty from onlookers, which "suits some of us". A cold snap thins the light to blue (`#C7DBFF`), lays patchy rime (`#DCE3EB`) on open ground rather than a blanket of snow, and freezes the shallows (`#C9DCE6`); rain falls as slow snow. Deaths from cold are deadpan ("They were found sitting very still, looking surprised."), and the cold takes the old and the homeless, never children.
- **2026-12-10:** Corruption, provisional (Magpie's list, ahead of an answer to the open question). Grass greys to mauve ash (`#8C7087`) and chars to purple-black scorch (`#291A2E`), with the ground's texture showing through; walls take a streaked stain from the footings up; trees wither to bare purple-black trunks. The feed treats it as an estate agent would ("The ground around your temple has gone the colour of a bruise. Nothing grows on it, and everyone prays a little harder there.").
- **2026-12-10:** Music (Magpie's list). The score follows the island's mood: a sparse calm (a phrase on tines and tuned wood, then silence), an uneasy heartbeat on the low drum when the village burns, sickens, riots or lives in fear, and driving drums for war. Winning gets a climbing run that is "pleased with itself, not noble"; losing, wood stumbling down the scale. All of it on invented instruments in an invented five-step scale, so nothing is borrowed. Placeholders are synthesised until Sol/Astra records WI-27.
- **2026-12-10:** The land moving (Magpie's call). The ground can now rise and sink in real time, smoothly and coarsely (one height every two metres), and everything on it follows: houses ride an even swell unharmed but crack where the ground twists under them, and the sea takes what sinks into it. Hellfire's stones dent shallow craters. The look comes from the existing ground textures: new slopes turn to rock where they are steep, so it needs no art of its own.
- **2026-12-11:** Idols (Magpie's call: "a small shrine that helps spread it faster and further"). Named *idol*, not shrine, because the shrine is the good god's temple (WI-20), and the two must never be confused. An idol is a squat, leaning basalt figure on a plinth with a crude carved face and one red eye (`#F2334D`), ringed by crooked stakes: made by followers who have only ever seen their god's hand, so the likeness is a guess and an unflattering one. The feed treats it as public art ("The likeness is unflattering, which is to say accurate. The grass around it has started to worry."). Rot now spreads in ragged blots rather than squares.
- **2026-12-11:** Day and night (Magpie's call). Nights are short (a quarter of the day) and moonlit, never pitch black: a cold blue moonlight (`#9EB8FF`) and a blue-indigo ambient keep the island playable, under an indigo sky with pale stars and a pocked moon. Sunrise and sunset run warm (`#C76638`). Huts with sleepers in them glow from inside with warm lamplight (`#FF9E4D`) and send up thin, pale hearth smoke; doorways glow a deep orange, never white. The god can grab the sky and drag the sun or moon round with the hand; the feed is unimpressed ("The sun went back the way it came. Nobody is mentioning it."). The undead don't sleep. Magpie also asked for a full redesign of the huts with windows and smoke holes (WI-33), so that night shows a village alive inside.
- **2026-12-11:** Moving the sky (Magpie's call). It costs a little belief and terrifies everyone who sees the sun lurch, in keeping with a people who are both in awe of their god and terrified of it. A good village is awed. People get used to it if the god keeps doing it.
- **2026-12-11:** More music moods (Magpie's list). Night is hushed, with something watching. The good village gets its own smug little bell tune whenever the god looks at it. Plague limps and wobbles out of tune. Dread, for great miracles and the turning sky, is a bullroarer drone under huge slow drums: the god at its most terrible, adored and feared at once. The menu has a quiet loop. Placeholders until Sol/Astra records them (WI-27).
- **2026-12-11:** Souls (Magpie's list: harvest souls, raise a soul army). Every death gives up a soul, and the god harvests the ones its temple, altars and idols can reach: a second currency apart from belief, for the miracles paid in souls. A soul is pale violet-white (`#DBCCFF`), cold rather than red: the red is the god's, the soul is only what it takes. It is dragged, not drawn: it should look as if it would rather not go. Lost souls rise grey, saved ones gold. The hoard over the temple is the god's trophy shelf, and should look it.
- **2026-12-11:** The Soul Host (Magpie's list: raise a soul army). The god's army of the dead is made of souls, not bodies: shades, each wearing the face of someone the village knew and named for them ("Shade of Kofi"). They glow pale violet-white with the god's red showing through at the core, see-through and flickering, floating just off the ground, and the living are frightened of them, their own families included. They are neither men nor women, so Magpie's rule that armies are men only (a rule about the living) still stands. The feed is matter-of-fact about it ("Nobody mentions it.").
- **2026-12-11:** The Earthquake (Magpie left the design to Claude). The god tears the land along a line it drags, as a person tears cloth, and the crack glows the god's red far down, as if the island had the god inside it. It is a builder's disaster rather than a massacre: it breaks houses and fells forests, and kills only the unlucky who stood on the line. The camera shakes, a little and only while the ground does; never enough to make anyone sick.
- **2026-12-11:** The Volcano (Magpie left the design to Claude). The costliest miracle, paid in belief, a ring of celebrants and souls together, and the only one that leaves the island permanently changed: a new mountain, and black basalt where its lava ran, which never goes. Lava is drawn as plates of black crust drifting on orange melt, not as a glowing sheet, so it reads as heavy and slow, and the god's red is kept for the god: lava is the colour of fire.
- **2026-12-11:** Rituals and ceremonies (Magpie's list; designed by Claude). Ritual is shown, not just counted: a ring of chanting celebrants burns a sigil into the ground and the power visibly gathers. Ceremonies are things the god orders its people to do, with a procession, drums and an ending everyone sees coming. The tone: a feast where everyone eats with one eye on the slab; a Blood Night that nobody sleeps through. The sigil is the god's own mark (crooked, a seven-pointed star) and must not borrow real occult or religious symbols.
- **2026-12-11:** Hope (Magpie's list: hope, despair; designed by Claude). Hope belongs to the good god: it is what its blessings, prayers and missionaries hand out, and the evil god doesn't want it and can't use it. The player's answer to hope is terror and grief, never kindness. A good village can only be taken once its hope is broken, so the last act of a conversion is always a cruel one. Hope is shown as warmth (the good god's gold on the land, on the shrine, about the hopeful), despair as colour draining away; the despairing hang their heads. The feed is dry about it ("…has stopped expecting things to get better. Correctly.").
- **2026-12-11:** Curses (Magpie's list; designed by Claude). Curses are the god being petty: slow, small and personal where miracles are loud. Each curse has a mark floating over its victim in its own colour, drawn as a crude hand-scratched glyph (a split husk, a cracked ring, a spiral), never a real-world occult or superstitious symbol. Madness is played for dread rather than laughs in what it does, and for dry understatement in the feed ("Everyone has stepped back.").
- **2026-12-11:** Prophets (Magpie's list; designed by Claude). A prophet is an ordinary villager in borrowed authority: a staff taller than they are, a mantle and a light on top, so they read from the god's camera as the one person in the crowd who is talking. The evil prophet is the most frightened follower, preaching fear because they believe every word; the good god's is the most hopeful, preaching hope because nobody has told them otherwise. Their sermons are invented words, never a real language or liturgy, and the feed treats both with the same dry understatement ("Uche has a staff now, and opinions.").
- **2026-12-11:** The Avatar (Magpie's list: avatars; designed by Claude). The god's body is built of the souls it hoarded, so it looks like the temple and the volcano had a child: black basalt plates split by the god's red, not flesh. It is shaped like one of its own people grown huge, gaunt and long-armed, because the followers have only ever seen its hand and the art should leave room for that: a stretched, wrong mortal rather than a monster. It never wears a face clearly. It is enormous and a little ridiculous, like the hand: it roars at nothing, and doesn't look where it puts its feet.
- **2026-12-11:** Fear on the land and the miracle bar (Magpie's list: fear, mana, faith; designed by Claude). Fear is shown as shadow: a terrified village's land darkens in its hollows and drains to a cold grey-violet (`#948AA8`), distinct from despair's flat grey and hope's gold. Belief is the god's mana and gets a body: a red vessel at the head of the miracle bar that fills and overflows, beside an orb of banked souls. Miracle icons are flat, bold glyphs in each miracle's colour on a dark round badge, readable at about 38 px, crude and hand-scratched like the sigil and the curse marks; great miracles carry a red inner ring.
- **2026-12-10:** WI-28 through WI-30 add a fitted basalt well with a woven reed canopy, a full palm-stave bucket carried overhead, and cold water arcs followed by a pale steam puff. Elders carry a forked palm staff weighted to the right hand.
- **2026-12-11:** WI-31 adds drifting, moon-pale snow that falls about 36 m in just over eight seconds. WI-32 gives the leaning basalt idol a red eye, a cleft face and seven weathered stakes. WI-34 adds a pocked, cold midtone lunar face to the sky.
- **2026-12-11:** WI-26 adds clay impacts, firefighting, wordless mourning, ice cracking, night insects and frogs, and the grinding sky. The ten WI-27 pieces use tuned wood, tines, bells, drums and rattles. Plague limps in three then two. Dread sets the drums under a circling low drone and close, dissonant tines. Olumbeni gets its own self-satisfied bell phrase.
- **2026-12-11:** Magpie approved [all three family hut variants](art/house_v2/README.md). Their basalt footings and centred door share the same plan. The reed roofs vary between a crescent, a higher shoulder and a rounded twin-vent cap. Occupied huts show deep-orange doorways and amber vents, with smoke rising from the selected roof and drifting with the wind.
- **2026-12-11:** Roofs that fall in (Magpie's roadmap; designed by Claude). A roof is the part of a home that fails first and most visibly: it sags, drops into the walls and leaves them standing open to the sky, so a battered village reads as a ring of roofless shells rather than heaps. Nobody sleeps or makes children under the open sky; the feed is dry about it ("The family can see the stars from bed now.").
- **2026-12-11:** Shelter (Magpie's roadmap; designed by Claude). A downpour sends anyone out working home and indoors until it has been dry for a few seconds. The rain is the god's to give, so sending it is a way to stop a village's work, and a heavy enough storm empties the fields. The villager panel says "in out of the rain"; the feed stays quiet, since one storm would fill it.
- **2026-12-11:** Work buildings (Magpie's roadmap; designed by Claude). The woodcutter's camp and the quarry make gathering a choice about *where*. A camp is a drop for wood at the forest's edge whose woodcutters replant as they go, so a cared-for wood keeps coming back. A quarry never runs out, but its stone is only as good as the ground round it, so it belongs under a cliff, on the high tops or in old lava, not in a meadow. The feed is plain about a poorly placed quarry ("mostly dirt and complaints"). Both are made of the village's own materials: bark posts and reed for the camp, grey island rock and palm-pole hoists for the quarry.
- **2026-12-11:** Animals (Magpie's roadmap; designed by Claude). Goats first: lean, rangy and half wild, in four plain coats (palette). They are for the god's amusement as much as the village's use: something to grab, throw, pen, eat, lay on the altar or frighten into a stampede through someone else's fields. The god thinks little of a goat on the altar, and the feed says so ("as one accepts a gift of socks"). A pen is food nobody works for, but the god has to do the catching.
- **2026-12-11:** A longer game (Magpie's roadmap; designed by Claude). The good gods come one after another, three in all: Olumbeni, then Ademora, then Kesuwe. The new names follow the village-name rules (invented, soft and open-voweled, smug). Each arrives stronger and less patient than the last, and the feed treats them as a nuisance that keeps happening ("Somewhere, another kind god is packing."; "They brought spears this time."). The island is won only when the last has fallen, and the verdict counts them ("The good gods have packed up and left, all 3 of them. Nobody waved.").
- **2026-12-11:** The good god's hand (Magpie's list; designed by Claude). The good god meddles in person: a soft, pale, plump right hand with a gold ring and a pressed white sleeve, manicured and smug, comes down out of the sky to work each of its miracles. It is the evil hand's opposite in every way (gaunt, clawed and grey-violet against plump, soft and pale), and the evil hand can slap it away. Slapping it is cheap fun for the player and expensive for the good god; the feed treats it as a small domestic incident ("It shakes its fingers. Its people pretend they didn't see.").
- **2026-12-11:** Archers (roadmap step 45; designed by Claude). A second soldier type: men with bows, trained at an archery range of earth butts and a reed shade. They kill from a distance but slowly, and are poor up close, so a mixed army beats either kind alone. The arrows are drawn large enough to read from the god's camera: a dark shaft with a pale flight. The later good gods bring archers of their own.
- **2026-12-11:** Rain grows the woods (Magpie's call; tuned by Claude). Rain is the god's gift to the forest: under a raining cloud saplings shoot up within the minute and new ones sprout round the trees it falls on, so the woods can grow a little past their first size. Snow grows nothing. The feed stays quiet about it; the player sees the trees.
- **2026-12-11:** Torchbearers (roadmap step 46; designed by Claude). The evil god's own soldier, which no good god will field: men with reed torches, trained round a great clay bowl of fire. They do the god's arson for it and are pleased about it, and the feed is cheerfully matter-of-fact about the results ("Their winter has been cancelled."). The brazier is the village's clay and basalt with charred stakes; the torches' flames are drawn large so they read from the god's camera.
- **2026-12-11:** The idle button (Magpie's call). A small rounded badge at the top left, near-black with the god's red edge, in the miracle bar's family. It counts the followers doing nothing and picks them out one at a time.
- **2026-12-11:** Graphics target raised (Magpie's call): the best PC games of 2000 to 2005 rather than the late 1990s, a good deal richer than the prototype, keeping the approved frames' palette and painterly, chunky style. First: grass over the green ground (short, olive tufts taking their colour from the grass texture, drier and yellower where thin, swaying with the wind, parting under the hand, rimed in frost).
- **2026-12-11:** The hand's pointer (Magpie's call). A crooked ring of the god's red, turning, with glints chasing round it, an ember at the heart and sparks rising off it, under the hand on the ground. It is drawn over everything so grass can't hide it, and burns brighter when the hand can grab what it is over.
- **2026-12-11:** Recruits and the call to arms (Magpie's call). Soldiers are made at the barracks, not where they stand: a recruit walks there unarmed and in their old colours and is handed their arms on arrival, with a dry line in the feed. A "To arms" badge under the idle button calls up the idle grown man nearest a barracks. The undead serve whatever they were in life, women included: the living armies stay men only.
- **2026-12-11:** Gathering and the dead (Magpie's calls). Holding the hand still gathers up more of the same kind in a widening reach, shown by the pointer's ring opening out. The undead don't bury the dead: they walk past bodies, which suits them.
- **2026-12-11:** Penned goats are slaughtered for the pot (Magpie's call): someone idle goes into the yard with a knife and comes out carrying food. Shown plainly and briefly (a bleat, a working clip, the carcass gone); the feed is matter-of-fact about it, never gory.
- **2026-12-11:** The granary (Magpie's call). Two fat clay bins on stubby stone legs, whitewashed bands, pointed reed roofs and a ladder to the hatch: the village's clay and reed, practical, a little proud of itself. It raises the harvest of the fields round it.
- **2026-12-11:** The morgue and its Abominations (Magpie's call). A low, windowless clay house under a dark reed roof, a stained slab under an awning, goat skulls on the posts: the village's materials, kept shabby and quiet. Morticians wear a stained grey-green and carry the dead in overhead, wrapped. An Abomination is grim and a little pathetic: lopsided, patched and stitched, a goat's skull for a head, limbs that don't match, lurching. Shown plainly from the high camera, never gory: wrapped bodies, stitches, a heap of parts. The feed treats it with the same dry matter-of-factness as everything else.
- **2026-12-11:** Graphics target raised again (Magpie's call): the best PC games of 2003 and 2004, much improved over the current art. New budgets (roughly double the triangles and texture sizes), sculpt-baked normal and ambient-occlusion maps on everything, smooth silhouettes with facets only where the material is faceted, 30 fps clips with secondary motion, and flipbook sprite-sheet effects. Every open and future Sol/Astra work item follows it, and finished art is to be rebuilt to it (AGENTS.md, WI-56).
- **2026-12-11:** The watchtower (roadmap step 47). Four leaning bark posts with cross-braces, a platform and rail 6 m up, a pointed reed roof, a ladder up the front and a pennant in the god's red: the village's materials, a little rickety, tall enough to pick out from the high camera. The watchman's alarm line is matter-of-fact and dry, like the rest of the feed.
- **2026-12-11:** The gibbet (roadmap step 48). A blackened post, an arm and an open iron cage with the hanged one inside, upright and still, turning a little on the rope; a scrap of the god's red tied to the post. Shown plainly from the high camera and never lingered on: no faces, no gore. The feed's line is dry and short, and the village's own death line is left out so the hanging is told once.
- **2026-12-11:** The fishing hut (roadmap step 49). A small clay-and-reed hut up on short bark stilts above the beach, under a pointed reed roof, with fish drying silver on a rack, a net hung between poles and a dugout canoe drawn up in front: the village's materials, practical and a little smelly.
- **2026-12-11:** Good gods build like you (roadmap step 50). Their camps, fishing huts, quarries, ranges and watchtowers use the same models as yours for now, so no new art is needed. A whitewashed set for the good village, with gold in place of the god's red on the watchtower's pennant, is a proposal for Sol/Astra (WI-57).
- **2026-12-11:** Wildlife (roadmap step 51; designed by Claude). Bears are heavy and dark, with pale muzzles and claws, living in grey rock caves with old bones at the mouth: dangerous, and funny when the god sets one down where it isn't wanted. The feed is dry about it. Whales and dolphins are slate and grey with pale bellies, shown from the god's height by their backs, their leaps, their spouts and their splashes. Birds are dark specks that wheel, settle and scatter. None of it is cute and none of it is gory: a bear's kill is a death in the feed, not a scene.
- **2026-12-11:** Livelier villagers (roadmap step 52; designed by Claude). The idle drum on hand drums and tell stories to a ring of listeners, children play chase, and now and then someone walks off to look at the view. It is the one warm thing about the village, and it should look it: shabby, cheerful, unimpressive, the people making their own small fun under the god's eye. Their sounds are dry and small (a hand drum, an invented-language story, giggles, a few laughs). The feed reports it flatly: the god doesn't care, and the jokes are on the people, never cruel to them.
- **2026-12-11:** The graphics pass, continued (roadmap step 53; designed by Claude). The sea is now clear turquoise over the sand, sea-green, then slate in the deep, with a swell that runs with the wind, ripples scrolling over it, surf lapping at the shore in moving bands of foam, whitecaps in a wind, and a darker, rougher sea under storm clouds; the sand is dark and glossy where the surf reaches, and the sun's light ripples over the sea bed in the shallows. The ground gets clutter: wildflowers in drifts of one colour through the lush grass, pebbles on stony ground and paths. Dawn and dusk are warmer: softer, longer shadows, a warm ambient, and a haze that glows towards a low sun. Everything keeps the approved frames' palette and storm-lit grade.
