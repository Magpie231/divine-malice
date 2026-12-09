# AGENTS.md

Instructions for every AI agent working in this repository (Claude, Sol/Astra and any others). Read this file, then [`docs/bible.md`](docs/bible.md) before you change anything.

## The project

**Divine Malice** is an original god game made in Godot 4.5 (GDScript). You are an evil god. Your followers worship you out of fear, breed so you have people to spend, and build the city that keeps them alive. Your rivals are the good gods.

| Document | What it holds | Who updates it |
|---|---|---|
| [`docs/bible.md`](docs/bible.md) | Project bible: vision, tone, visual style, palette, scale, design conventions | Everyone, as decisions are made. Log every change at the bottom. |
| [`docs/design.md`](docs/design.md) | Game systems, controls, and the ordered task list | Whoever builds or changes a system |
| This file | How to work in the repository, plus the work items for Sol/Astra | Everyone |

Magpie, the project owner, makes the decisions. If an instruction here conflicts with what Magpie has asked for, Magpie wins. Record that decision in the bible.

## Rules for everyone

- **Stay original.** Use the genre's mechanics freely (a god hand, miracles, worship, territory). Never use names, characters, story, art, music or a recognisable look from existing games such as Black & White, Dungeon Keeper or Populous.
- **Keep commits small** and describe what changed. Pull before you start work. Never rewrite history on `main`.
- **Don't break the tests.** If you can run Godot, run them before pushing (see below).
- **Update the docs together with the work.** A new decision goes in the bible. A finished work item gets its status changed here.

## Running the project

Open the folder in Godot 4.5 or later and press Play. Main scene: `scenes/main.tscn`.

On a machine with no Godot installed (such as a cloud agent sandbox):

```bash
curl -sSL -o godot.zip https://github.com/godotengine/godot/releases/download/4.5.1-stable/Godot_v4.5.1-stable_linux.x86_64.zip
unzip godot.zip && ln -sf "$PWD/Godot_v4.5.1-stable_linux.x86_64" /usr/local/bin/godot
```

Then, from the repository root:

```bash
godot --headless --path . --import
godot --headless --path . -s tests/run_tests.gd
```

Screenshots need a display. Run them under a virtual X server with the Compatibility renderer:

```bash
xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-method gl_compatibility --rendering-driver opengl3 -s tools/screenshot.gd -- screenshots/shot.png 35 48 120
```

The arguments after `--` are: output file, then optionally yaw, pitch, distance, focus x, focus z. The `screenshots/` folder is ignored by git.

The game targets the Forward+ renderer. Shaders must still compile on Compatibility so that headless screenshots keep working.

## Code conventions

- Statically typed GDScript, with tabs for indentation. Give reusable scripts a `class_name`. Every script starts with a `##` doc comment saying what it is for.
- Units are metres. Y is up and sea level is y = 0. The island is centred on the origin.
- Physics layers: 1 terrain, 2 props, 3 villagers, 4 buildings.
- Input: game code only refers to action names. Default bindings live in `scripts/autoload/controls.gd`.
- **Art goes through asset slots.** Visuals are requested from `scripts/autoload/assets.gd`. If a file exists at a slot's path it is used; otherwise the code builds a procedural placeholder. Adding art never requires a code change, as long as it follows the slot's spec below.
- Tests live in `tests/test_*.gd`, extend `TestCase`, and use methods named `test_*`.

## Work items for Sol/Astra

Sol/Astra owns the visual assets. Each item below has a slot path: when the file appears at that path, the game uses it automatically. Change an item's **Status** when you start it (`in progress`) and when you finish it (`done`, with a one-line note). If a spec doesn't work for the art, propose a change in the item's notes rather than ignoring it.

**General asset specs**
- Format: glTF binary (`.glb`) for models; PNG for textures. Use 1 Godot unit = 1 metre, Y up, and models facing −Z.
- Style: see the visual style section of the bible. Models must read clearly from a high god's-eye camera.
- Commit the source `.glb` and textures. If you can't run Godot, don't worry about `.import` files; they are generated the next time the project is opened.
- Budgets are guides, not hard limits. Magpie's target machine has a 20 GB GPU, so choose quality over small memory savings, within reason.

### WI-01 · The god hand
- **Status:** open
- **Slot:** `assets/models/hand/god_hand.glb`
- **What:** the player's left hand, the game's cursor and main character. Gaunt and clawed, with menace and some comedy. A grey-violet placeholder is in the game now; the look is open for proposals that fit the bible.
- **Orientation:** a left hand, palm down, fingers pointing along −Z, thumb on +X, forearm rising back and up towards +Z. Origin at the centre of the palm.
- **Size:** palm about 1.7 m wide. The whole hand is about 4.5 m from wrist to fingertip. The game scales it with zoom.
- **Rig and animation:** include an `AnimationPlayer` with an animation named `curl`. At 0 s the hand is flat and relaxed; at 1 s it is a closed grabbing fist. The game scrubs through it rather than playing it. Later animations can be added (pinch, point, slap); note them here.
- **Budget:** 10 to 20 k triangles. PBR textures up to 4K.

### WI-02 · Trees
- **Status:** open
- **Slots:** `assets/models/props/tree_pine.glb`, `assets/models/props/tree_broadleaf.glb`
- **What:** the island's two tree types, which the hand can rip out and throw. Later they are the source of wood.
- **Spec:** origin at the base of the trunk. About 7 to 8 m tall. Keep the trunk and crown within a capsule of radius 0.7 m and height 6.5 m, which is the collision shape the code uses. The game varies scale by ±25%.
- **Budget:** 1.5 to 4 k triangles each. Hundreds are on screen at once.

### WI-03 · Boulders
- **Status:** open
- **Slots:** `assets/models/props/boulder_0.glb` to `boulder_5.glb` (six variants)
- **What:** rocks the hand can pick up and throw. Later they are a source of stone.
- **Spec:** fits inside a sphere of radius 1 m, with the origin at the centre. The game scales boulders from 0.6 to 2.0. Collision currently uses the placeholder's shape, so keep the silhouette roughly round to slightly flattened.
- **Budget:** 300 to 1,000 triangles each.

### WI-04 · Ground textures
- **Status:** open
- **Path:** `assets/textures/terrain/` (sand, grass, lush grass, rock, sea bed; add dirt if useful)
- **What:** tiling PBR sets (albedo, normal, roughness) at 2K. The terrain currently uses flat vertex colours. A splat-blending shader is a code task that will use these once they exist.

### WI-05 · Style frames
- **Status:** open
- **Path:** `docs/art/`
- **What:** a few concept images that pin down the look: the island in daylight, a corrupted village, the hand holding a villager. Agree the visual style section of the bible with Magpie before or alongside these.

### Coming later (not ready yet)
Villagers (and their animation set), houses, the storehouse, the temple, the altar, fields, a quarry, the woodcutter's camp, miracle effects (fireball, lightning, pestilence, raising the dead), and interface art. Each gets a work item with a slot and specs once its system exists in code.
