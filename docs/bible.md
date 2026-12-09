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

**Dark comedy.** The horror is real but played for laughs, in the style of a cheerful village fete held in the shadow of a volcano. The comedy comes from the contrast between a bright, wholesome world and the awful things you do to it, and from mortals reacting to it in ordinary, petty, very human ways.

- Villagers are not faceless. They grumble, gossip, panic and make excuses. Their reactions are the punchline.
- The good gods are funny because they're smug and sanctimonious, not because they're weak.
- The game never sneers at the player for being evil. It is gleefully complicit.
- No gore for its own sake. Implication, slapstick and cartoon exaggeration land better than realism.

**Writing voice:** dry, short and deadpan. Interface text can be wry ("Belief: plentiful. Morale: irrelevant."), but it must stay clear. The joke must never hide the information.

## Visual style

*Being drafted. Sol/Astra is to propose style frames (AGENTS.md, WI-05). Agree changes with Magpie.*

- **Readable from the sky.** The camera is usually high. Silhouettes, colour and contrast matter more than fine detail.
- **Stylised, slightly chunky forms.** Exaggerated proportions are welcome. Realism is not the goal.
- **Bright world, dark god.** The untouched island is warm, saturated and pastoral. The god's influence visibly corrupts it: desaturated, purple-black, scorched. The contrast between the two is both the joke and the feedback.
- **The hand is the main character.** It's what the player looks at most. It is gaunt and clawed, with menace and personality.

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
- Do the good gods have a visible avatar, or only their followers and glowing works?
- Music and sound direction.

## Change log

- **2026-12-09:** Bible created. Hook, pillars, tone (dark comedy), evil-only, no creature or gestures, and the two-hand controls set by Magpie. Placeholder palette and scale written down. Visual style drafted, pending style frames.
