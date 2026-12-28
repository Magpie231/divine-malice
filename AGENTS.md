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

To build a Linux release (an AppImage in `build/`), install Godot's export templates once, then run the build script. It needs `mksquashfs` (the `squashfs-tools` package) and fetches the AppImage runtime from AppImage's type2-runtime releases:

```bash
curl -sSL -o templates.tpz https://github.com/godotengine/godot/releases/download/4.5.1-stable/Godot_v4.5.1-stable_export_templates.tpz
mkdir -p ~/.local/share/godot/export_templates/4.5.1.stable && unzip -j templates.tpz 'templates/linux_*x86_64' 'templates/version.txt' -d ~/.local/share/godot/export_templates/4.5.1.stable
tools/build_appimage.sh
```

To build a Windows release (a zip in `build/`, holding the `.exe` and its `.pck`), use the same machine: Godot exports for Windows from Linux. It needs `zip` and the Windows export templates from the same archive:

```bash
unzip -j templates.tpz 'templates/windows_*_x86_64.exe' -d ~/.local/share/godot/export_templates/4.5.1.stable
tools/build_windows.sh
```

The version comes from `config/version` in `project.godot`. To publish a release on GitHub, run the "Release build" workflow from the Actions tab with a tag such as `v0.1.0`, or push that tag: it runs the tests, builds the AppImage and the Windows zip and attaches both to a new prerelease. If the tag already exists, a run from the Actions tab builds that tagged commit, and if the release was already made by hand on GitHub, the files are attached to it. Tags up to `v0.9.0` have no Windows build script, so a rebuild of those makes only the AppImage. The export preset (`export_presets.cfg`) leaves out `tests/`, `tools/`, `docs/` and `screenshots/`.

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
- **Music goes through slots as well:** `assets/audio/music/<name>.ogg` replaces the placeholder in `scripts/audio/music_synth.gd` (WI-27). New pieces get a name in `MusicSynth.NAMES`, a placeholder, a level in `Music.MIX` and a row in WI-27.
- **Sound goes through slots too.** Game code plays sounds by name through the `Sound` autoload (`scripts/autoload/sound.gd`). A recording at `assets/audio/sfx/<name>.ogg` (or `.wav`) replaces the synthesised placeholder in `scripts/audio/sfx_synth.gd` without code changes. New sounds get a name in `SfxSynth.NAMES`, a placeholder recipe, a mix line in `Sound.MIX` and a row in WI-26.
- **Art goes through asset slots.** Visuals are requested from `scripts/autoload/assets.gd`. If a file exists at a slot's path it is used; otherwise the code builds a procedural placeholder. Adding art never requires a code change, as long as it follows the slot's spec below.
- Tests live in `tests/test_*.gd`, extend `TestCase`, and use methods named `test_*`.
- Tuning numbers live in `scripts/sim/balance.gd`. Player-facing text, which must follow the bible's tone, lives in `scripts/sim/quips.gd` and `scripts/sim/names.gd`.
- Scripts run with `-s` (the test runner, tools) are compiled before autoloads exist. Don't give them static types from game classes that use autoloads: load such scripts at runtime and use untyped variables.

## Work items for Sol/Astra

Sol/Astra owns the visual assets. Follow the [approved style frames (WI-05)](docs/art/README.md) and the bible’s visual style and fidelity sections for every art item. Magpie approved the frames as the visual style and tone reference on 2026-12-10.

Each item below has a slot path: when the file appears at that path, the game uses it automatically. Change an item's **Status** when you start it (`in progress`) and when you finish it (`done`, with a one-line note). If a spec doesn't work for the art, propose a change in the item's notes rather than ignoring it.

**General asset specs**
- Format: glTF binary (`.glb`) for models; PNG for textures. Use 1 Godot unit = 1 metre, Y up, and models facing −Z.
- **Architecture:** Fit roof panels to common ridges and valleys. Give eaves a finished thickness and seat supports beneath them. Cut openings for vents and ornaments. Exposed intersecting sheets, projecting ribs and doorway blockers fail art review.
- Style and budgets: follow the bible's "Visual style" and "Fidelity and budgets" sections. Every model must read clearly from a high god's-eye camera.
- **The fidelity bar (Magpie, 2026-12-11, restated 2026-12-12): the game must look like a *good*, polished, high-end PC game of 2003–2004.** Not an average one, not a budget one, not an indie or mobile game, and not a modern low-poly or "stylised minimal" look. Picture the best-looking big releases of those two years, seen at their highest settings: that is the floor for every asset, not the ceiling. This applies to every open and future item, whatever an older item's notes say; finished art is rebuilt to it under WI-56.
  - **Where we are (Magpie, 2026-12-12):** the delivered art falls well short of this, and in Magpie's words the game currently looks worse than it did with the procedural placeholders. Sol/Astra is reworking the assets; Claude merges and wires in each batch as it lands. Every reworked asset must be **plainly, visibly better** than both the version it replaces and the procedural placeholder, from the game's camera and at the closest zoom. If it isn't, it isn't done.
  - Painterly and readable stays (the approved frames' palette and chunky forms), but painterly means *richly hand-painted at high resolution*, not flat, blurry, blotchy or sparse.
  In practice:
  - Sculpt each model in high detail and bake it to the game model: a normal map and an ambient-occlusion map on everything, not only the hand.
  - Smooth silhouettes: enough geometry that curves read as curves at the closest zoom, hard edges bevelled. Facets only where the material is faceted (cut stone, basalt).
  - Hand-painted albedo with the light kept out of it, a roughness map that separates wet, dry, worn and new, and painted wear (dust at wall feet, soot over doors, smoothed handles).
  - Texture sets of 1024² for villagers, animals and small buildings, 2048² for the hand and large buildings (the bible's table). In a `.glb`, put the ambient-occlusion map in the material's occlusion slot (glTF packs it in the red channel); the game keeps it on damaged buildings too. Loose texture sets add an `_ao` map beside `_albedo`, `_normal` and `_roughness`.
  - Commit textures at full quality: RGB or RGBA PNG, never palette or quantised, and no JPG for normal, roughness, ORM or AO maps (WI-78). Godot imports them lossless, so whatever is lost before the commit is lost in the game.
  - Clips at 30 fps with anticipation and follow-through, and secondary motion where cheap (wraps, cloth, fringes, tassels).
  - Effects from painted flipbook sprite sheets (4 × 4 or 8 × 8 frames, 512² to 1024²), soft where they meet the ground. Each item's particle limits still hold.
  - Author the full-detail mesh; Godot thins its triangles on import, and the game makes two far stages of every building and tree itself (WI-88). Hand-made far stages are welcome on the big, common models (WI-88 says which and how).
  - Where an item's own triangle or texture budget is lower than the bible's table, the table wins.
- **What fails the bar** (each of these has shipped and had to be pulled or patched; see the bible, "Fidelity and budgets"):
  - Meshes exported in loose, shrunken or separated plates, holes, flipped normals or open seams (WI-76). Every character and prop mesh must be one welded, closed surface where it should be.
  - Texture atlases with gaps, dots or black between islands, so faces sample black (WI-76). Pad every UV island (at least 8 px at 1024²) and fill the empty atlas space with the neighbouring colour.
  - Visible facets on things that are round: heads, limbs, pots, round walls, trunks.
  - Flat, featureless surfaces that read as black or white slabs (the storehouse door, WI-07), and dark holes you can see straight into (the huts' open gables, WI-33). Close every opening the camera can look through, or furnish what's behind it.
  - Flat cards that read as cards at the closest zoom, or a repeating texture that reads as a checker (the crops, WI-08).
  - Ground cover that reads as sparse speckle from the game's camera (the grass, WI-51).
  - Textures with lighting or shadow painted in, muddy values, or detail too small to read from 20 m.
- **The check before delivering** (attach the renders to the item, under `docs/art/<item>/`, and note them in its status):
  1. Load the asset in Godot (`godot --path .`, or `tools/screenshot.gd`, "Running the project"), not only in the modelling tool.
  2. Render it at the **closest zoom** (the camera at about 14 m) and from the **game's usual camera** (about 50° down, 60 m and 130 m away), **by day and by night**.
  3. Put each render beside the same view of the version it replaces and of the procedural placeholder (move the file out of its slot to see the placeholder). The new one must be clearly better in every view.
  4. For animated models, check every clip at the closest zoom: no stretching, popping, or parts leaving the body.
  5. For models: one welded surface where it should be one, no holes, padded UVs, normal and AO maps present (WI-76 shows how it went wrong).
- Materials: PBR (albedo, normal, roughness and, where needed, metallic and emission), unless the bible says otherwise.
- Commit the source `.glb` and textures. If you can't run Godot, don't worry about `.import` files; they are generated the next time the project is opened.

### WI-01 · The god hand
- **Status:** done (rigged left hand with a one-second curl clip); gesture clips done (`slap`, `flick`, `point`, roadmap 61; merged 2026-12-12, and the game plays them in place of the coded poses)
- **Slot:** `assets/models/hand/god_hand.glb`
- **What:** the player's left hand, the game's cursor and main character. Gaunt and clawed, with menace and some comedy.
- **Orientation:** a left hand, palm down, fingers pointing along −Z, thumb on +X, forearm rising back and up towards +Z. Origin at the centre of the palm.
- **Size:** palm about 1.7 m wide. The whole hand is about 4.5 m from wrist to fingertip. The game scales it with zoom.
- **Rig and animation:** include an `AnimationPlayer` with an animation named `curl`. At 0 s the hand is flat and relaxed; at 1 s it is a closed grabbing fist. The game scrubs through it rather than playing it.
- **Gesture clips (roadmap 61, submitted for playback review):** three more clips in the same `AnimationPlayer`, played once (the game stretches each to its own length and moves the whole hand itself: up, down to the target and back), each starting and ending on the relaxed `curl` 0 s pose so it blends back:
  - `slap` (0.5 s in the game): the hand cocked back at the wrist, fingers up, then brought down flat and hard, the palm landing at about 0.22 s with a little follow-through and the fingers splaying on impact, then relaxing.
  - `flick` (0.55 s): the index finger hooked behind the thumb, the tension held, then snapped out straight at about 0.3 s, the other fingers loosely curled.
  - `point` (1 s): the index finger extended and the others and the thumb curled in, the wrist tipping the fingertip down towards the ground at about 0.4 s, held, then easing back. Accusing and a little theatrical.
  - Fidelity: the 2003–2004 target; anticipation and follow-through, the knuckles and tendons moving. Without them the game poses the placeholder's fingers in code and scrubs `curl` on the artist's model.
- **Budget:** see the bible (god hand row).

### WI-02 · Trees
- **Status:** done (pine and umbrella broadleaf with separately named, burnable foliage)
- **Slots:** `assets/models/props/tree_pine.glb`, `assets/models/props/tree_broadleaf.glb`
- **What:** the island's two tree types. The hand can rip them out and throw them, and woodcutters chop them for wood.
- **Spec:** origin at the base of the trunk. About 7 to 8 m tall. Keep the trunk and crown within a capsule of radius 0.7 m and height 6.5 m, which is the collision shape the code uses. The game varies scale by ±25%. When a tree burns, meshes whose names start with `leaves` are hidden and the rest turns black, so keep foliage in separate meshes named `leaves…`.
- **Budget:** see the bible (tree row). Hundreds are on screen at once.
- **Collision note:** the canopy reaches beyond the 6.5 m trunk capsule to preserve the approved silhouette.

### WI-03 · Boulders
- **Status:** done (six faceted boulder models)
- **Slots:** `assets/models/props/boulder_0.glb` to `boulder_5.glb` (six variants)
- **What:** rocks the hand can throw and quarriers break up for stone. They shrink as they are quarried, so they must still look right scaled down to 35%.
- **Spec:** fits inside a sphere of radius 1 m, with the origin at the centre. The game scales boulders from 0.6 to 2.0. Keep the silhouette roughly round to slightly flattened.
- **Budget:** see the bible (boulder row).

### WI-04 · Ground textures
- **Status:** done (six tiling albedo, normal and roughness sets)
- **Path:** `assets/textures/terrain/` (sand, grass, lush grass, rock, sea bed; add dirt if useful)
- **What:** tiling PBR sets for the terrain. `shaders/terrain.gdshader` blends them by height, slope and a large-scale variation pattern. The soil layer also shows as worn red earth around buildings. Without the files, the ground falls back to flat vertex colours.
- **Budget:** see the bible (terrain row).

### WI-05 · Style frames
- **Status:** done ([four approved frames](docs/art/README.md) set the visual reference)
- **Path:** `docs/art/`
- **What:** four concept images establish the look of the storm-lit island, the working village, the god hand and the village aftermath.

### WI-06 · Villager
- **Status:** done (15 clips, tintable skin and cloth, a soldier spear and a rigged head wrap); body replaced by the welded production body with a fitted head wrap (2026-12-12, WI-76)
- **Slot:** `assets/models/villagers/villager.glb`
- **What:** one rigged mortal, used for every follower. Use the bible’s job colours for tintable cloth accents. A separate material or a mask keeps the woven workwear’s main colours consistent.
- **Spec:** about 1.8 m tall, origin at the feet, facing −Z. Whatever they carry is held above the head, at about 1.95 m.
- **Animations** in an `AnimationPlayer`: `idle`, `walk`, `carry` (walking with a load overhead), `work` (a generic chop/dig/haul loop), `held` (dangling and wriggling in the hand), `flail` (thrown through the air), `dead` (lying still). The rig also includes `pray`, `cower`, `mope`, `cough`, `shamble`, `strike`, `beat`, and `dig`.
- **Children** use the same model scaled to 62%. If that looks wrong, a separate `villager_child.glb` slot can be added.
- **Budget:** see the bible (villager row). Hundreds can be on screen.

### WI-07 · Storehouse
- **Status:** done (red-earth granary with three curved reed roofs); door reworked in the 2026-12-12 batch (open entrance), and the game no longer repaints it. Wares from the batch (baskets, jars, trays, mortars) are set out by its door and by each hut's (`VillageWares`).
- **Close-up review (2026-12-12, Claude; Magpie spotted it; resolved by the rework):** the door is one flat, featureless leaf of near-black oiled palm filling the doorway, so it reads as a black rectangle, at night most of all. The game now draws that material as weathered palm. Asked for: a planked door with battens, a pull and a gap of shadow round it, set back in a frame, or an open doorway with a hanging reed mat and sacks visible inside.
- **Slot:** `assets/models/buildings/storehouse.glb`
- **What:** the village store, where goods are delivered. Footprint 7 × 6 m, about 5.5 m to the ridge, with the door on the +Z side. Origin at ground level in the centre.
- **Budget:** see the bible (small building row).

### WI-08 · Field
- **Status:** done (terrain-conforming millet and soil with a separate Crops node); crops rebuilt in the 2026-12-12 batch as millet stems and leaf blades with green, ripe (`Crops_ripe`) and stubble (`Crops_stubble`) stages, which the game shows by season. Their textures are used again.
- **Close-up review (2026-12-12, Claude; resolved by the rework):** at the closest zoom the growing `Crops` are flat arrow-shaped cards textured with the weave sheet, which read as a checker. The game now drops the weave textures on the crop materials and mutes the rains' green tint. Asked for: rebuild `Crops` as bunched millet stems and leaf blades (crossed alpha-cut cards on a painted leaf atlas, like the grass tuft of WI-51), mid-green-gold so the season tints still work, under the field's budget.
- **Slot:** `assets/models/buildings/field.glb`
- **What:** a crop plot of 14 × 10 m, origin at the centre. Ground-hugging: the code drapes the placeholder over uneven terrain, so keep the art low and let the soil be a texture. Put the crops in a child node named `Crops`: the game hides it while a burnt field lies fallow.
- **Budget:** see the bible (field row).

### WI-09 · House
- **Status:** done (original red-earth family home, superseded by the approved WI-33 redesign)
- **Slot:** `assets/models/buildings/house.glb`
- **What:** a family cottage for up to four villagers. Footprint 6 × 5 m (long side along X), about 5 m to the ridge, door on the +Z side. Origin at ground level in the centre. Hundreds may exist, so it should be cheap, and a couple of material or roof variations would help later.
- **Construction:** while a house is being built, the game shows this same model squashed vertically from 0 to full height. If that looks bad with the real model, say so; a separate build-stage model or a `build` animation (0 s bare foundation to 1 s finished) can be added.
- **Rocking:** while a couple is inside making a child, the game rocks the whole model on its footings (a tilt of about 2° and a lift of a few centimetres, from the origin). Keep the house one rigid piece about its origin so it rocks as a whole; no extra art is needed.
- **Budget:** see the bible (small building row).

### WI-10 · Construction site
- **Status:** done (scaled site markings with stakes, fibre line and cleared soil)
- **Slot:** `assets/models/buildings/scaffold.glb`
- **What:** marker stakes, string and bare earth for a planned building. Modelled for a **1 × 1 m** footprint with the origin at ground level in the centre: the game stretches it on X and Z to fit each building. Keep the corner stakes thin so stretching doesn't distort them badly. The material piles (logs and stones) beside a site are WI-92.
- **Budget:** under 1,500 triangles.

### WI-11 · Temple
- **Status:** done (basalt spires, a red emissive eye and an open forecourt)
- **Slot:** `assets/models/buildings/temple.glb`
- **What:** the god's house, and the most important building in the village. Footprint 10 × 8 m (long side along X), up to about 14 m with its spire, door on the +Z side, origin at ground level in the centre. Worshippers kneel in rows on the forecourt in front of the door, so leave that side open. It should look like it belongs to something malevolent, with a glowing element in the god's red (`#F2334D`, emissive).
- **Construction:** like the house, it is shown squashed from 0 to full height while being built.
- **Budget:** see the bible (large building row).

### WI-12 · Fire, explosion and lightning effects
- **Status:** done (layered fire, cinder burst and forked lightning scenes); combustion flipbooks reworked in the 2026-12-12 batch, with a `fireball_wake.tscn` the fireball now trails
- **Slots:** `assets/effects/fire.tscn`, `assets/effects/explosion.tscn`, `assets/effects/lightning.tscn`
- **What:** the first miracle effects. These are Godot scenes (particles, meshes, lights), not models. Colours are in the bible (fire, lightning, burnt).
- **fire.tscn:** flames and smoke for anything burning, looping. The game scales it to the burning thing's size: build it for a **1 × 1 × 1 m** box with the origin at the base, flames rising to about 1 m. It is scaled from a villager (0.8 × 1.9 × 0.8 m) up to a field (11 × 1.5 × 8 m), so it must still read when stretched flat. The game frees it when the fire goes out.
- **explosion.tscn:** the fireball's burst. Built for a **1 m** radius; the game scales it uniformly to the blast radius (7 m). Particles must start on their own (one-shot, emitting). The game removes the scene after about 1.6 seconds and adds its own flash of light.
- **lightning.tscn:** one bolt. The origin is where it strikes; the bolt runs straight up the +Y axis for **1 m**, and the game stretches it on Y to reach the sky (about 90 m), so keep the jaggedness in X and Z. The game removes it after a quarter of a second and adds its own flash.
- **Budget:** particles must stay cheap: dozens of fires can burn at once in a forest. CPU or GPU particles are both fine, but the effects must also work on the Compatibility renderer.

### WI-13 · Fireball
- **Status:** done (faceted emissive fireball with a repeating roll)
- **Slot:** `assets/models/miracles/fireball.glb`
- **What:** the ball of fire that appears in the god's hand. About 1.4 m across, origin at the centre. Emissive and roiling: an `AnimationPlayer` animation named `loop` is welcome, and the game plays it on repeat. The game adds its own light.
- **Budget:** under 2,500 triangles.

### WI-14 · Cloud
- **Status:** done (single closed cloud shell)
- **Slot:** `assets/models/weather/cloud.glb`
- **What:** one cloud, used for plain, rain and storm clouds. Model it for a **1 m** radius (about 2 m across, 1 m tall), origin at the centre: the game scales it to each cloud's radius (11 to 17 m) and floats it 38 m up.
- **Material:** the game replaces the material on every mesh with its own see-through one, to tint the cloud by kind (bible colours) and fade it near the camera. So the shape carries the look: a lumpy, painterly silhouette that reads from above. Prefer a single closed mesh, because overlapping parts show seams when see-through.
- **Budget:** under 4,000 triangles. A dozen may be in the sky at once.
- **How the game uses it:** the game averages the normals so the faceted shell shades as soft vapour. It draws the cloud with `shaders/cloud.gdshader`, which thins to nothing at the silhouette. The terrain paints a soft graded shadow under each cloud. The solid shadow-casting twin was dropped because it made hard black pits on the ground.

### WI-15 · Rain
- **Status:** done (cold, scaled rain streaks for rain and storm clouds)
- **Slot:** `assets/effects/rain.tscn`
- **What:** rain falling from under a cloud, looping. Build it for a **1 m** radius: the game scales it on X and Z to the cloud's radius, and adds it 2 m below the cloud's centre. The drops must reach the ground about 36 m below (the scene isn't scaled on Y). Storm clouds use the same scene. It must work on the Compatibility renderer.
- **Budget:** a few hundred particles per cloud at most.

### WI-16 · Altar
- **Status:** done (stepped clay and basalt altar with red ember bowls)
- **Slot:** `assets/models/buildings/altar.glb`
- **What:** the sacrificial altar. Footprint 5 × 5 m, origin at ground level in the centre. A low stepped plinth in the village's clay and stone with a dark basalt slab on top, its long side along Z, about 1.4 × 2.6 m, its top at **1.25 m** (victims are laid on it at that height, feet towards −Z). A stain or channel down the slab, and something that glows in the god's red (`#F2334D`, emissive), such as ember bowls. Keep the ground within 6 m of the centre clear: celebrants kneel in a ring there. It should look well used, and cheerfully so.
- **Construction:** shown squashed from 0 to full height while being built, like the house.
- **Budget:** see the bible (small building row).

### WI-17 · Sacrifice effect
- **Status:** done (rising red motes and a fading wake)
- **Slot:** `assets/effects/sacrifice.tscn`
- **What:** a soul torn out: a burst of the god's red rising from a body, about 1.5 seconds. Built for a **1 m** scale with the origin at the body; the game scales it uniformly (1 on the altar, 0.6 for each celebrant a ritual consumes, six at once). Particles must start on their own (one-shot, emitting). The game removes the scene after about 1.7 seconds and adds its own red flash. Keep it uncanny rather than gory.
- **Budget:** cheap, like WI-12. It must work on the Compatibility renderer.

### WI-18 · Miasma
- **Status:** done (low yellow-green drifting haze)
- **Slot:** `assets/effects/miasma.tscn`
- **What:** the plague's haze: low, slow, sickly yellow-green (bible colours), clinging to the ground about 0.5 to 3 m up. Looping. Built for a **1 m** radius: the game scales it on X and Z to the miasma's radius (8 m) and moves it with the wind, so keep particles in local coordinates. The game frees it after about 45 seconds; a fade at the start is welcome.
- **Budget:** a few dozen soft particles. It must work on the Compatibility renderer.

### WI-19 · Raising effect
- **Status:** done (rising cold-green wisps)
- **Slot:** `assets/effects/raise.tscn`
- **What:** a body getting up again: cold green sparks or wisps rising from it (bible "Raising" colour), about 1.5 seconds. Same rules as WI-17 (one-shot, emitting, origin at the body, built for 1 m; the game scales it by 0.8 and adds a green flash).
- **Budget:** cheap, like WI-12.

### WI-20 · Shrine
- **Status:** done (whitewashed shrine, gold sun and open forecourt)
- **Slot:** `assets/models/buildings/shrine.glb`
- **What:** the good god's temple in a rival village. Same footprint and rules as the temple (WI-11): 10 × 8 m, door on +Z, origin at ground level in the centre, worshippers kneel on the forecourt in front of the door. The same village culture as the player's, but whitewashed and well kept, smug rather than grand: a gold dome or finial and a gold sun disc (`#FFD161`, emissive) over the door. When the village converts the game swaps it for the evil temple (WI-11), so the two should read as the same building type, one cared for, one corrupted.
- **Budget:** see the bible (large building row).

### WI-21 · Blessing effect
- **Status:** done (gentle gold motes)
- **Slot:** `assets/effects/blessing.tscn`
- **What:** the good god healing someone: gold motes rising gently around a body, about 1.5 seconds. Same rules as WI-17 (one-shot, emitting, origin at the body, built for 1 m; the game scales it by 0.7 and adds a gold flash). Saccharine, not majestic.
- **Budget:** cheap, like WI-12.

### WI-22 · Barracks
- **Status:** done (clay drill hall with stakes, spear rack and red pennants)
- **Slot:** `assets/models/buildings/barracks.glb`
- **What:** where soldiers drill. Footprint 8 × 6 m (long side along X), about 4.5 m to the ridge, door on the +Z side, origin at ground level in the centre. Soldiers drill in two ranks in the yard in front of the door, so keep that side open. The village's clay and stone, made martial and a little ridiculous: sharpened stakes, a weapon rack, and a banner in the god's red (`#F2334D`, emissive or bright). It doesn't burn.
- **Construction:** shown squashed from 0 to full height while being built, like the house.
- **Budget:** see the bible (small building row).

### WI-23 · Grave
- **Status:** done (turned-earth mound and crooked stake that sink at expiry)
- **Slot:** `assets/models/props/grave.glb`
- **What:** where a follower was buried by their neighbours: a low mound of turned earth about 0.9 × 2 m and 0.35 m high, its long side along Z, with a rough wooden stake at the −Z end. Origin at ground level in the centre. Dug in a hurry, with no love: a crooked stake, maybe a dropped spade. Dozens may exist, and they sink away after fifteen minutes (the game removes them).
- **Budget:** under 800 triangles.

### WI-24 · Nursery
- **Status:** done (low reed and clay nursery with a fenced play yard)
- **Slot:** `assets/models/buildings/nursery.glb`
- **What:** where the village keeps its children so their parents can get on with making more. Footprint 7 × 5 m (long side along X), about 4 m to the ridge, door on the +Z side, origin at ground level in the centre. The village's clay and reed, long and low, with small high windows and a wide doorway. Newborns burst out of the door and run into a yard that reaches about 9 m in front, so keep that side open. A low fence of posts around the yard is welcome in the model; the placeholder draws one about 9 × 8.5 m. Worn toys, a drying line of tiny wraps, scuffed earth. Cheerful neglect, not menace.
- **Construction:** shown squashed from 0 to full height while being built, like the house.
- **Budget:** see the bible (small building row).

### WI-25 · Pest house
- **Status:** done (six reed mats and a sickness pennant, with Olumbeni’s limewash and gate flowers)
- **Slot:** `assets/models/buildings/pest_house.glb`
- **What:** the quarantine, where the village's plague-sick lie out the illness away from their families. The whole compound is 10 × 9 m (X × Z), origin at ground level in the centre, gate on the +Z side. A small clay hut about 5 × 3 m and 2.6 m to the ridge sits at the back (−Z edge), with a low post fence (about 1.1 m) all round the yard and an open gate about 3 m wide in the middle of the +Z side. Six reed mats lie in the yard in two rows of three: mat *k* is centred at x = (k mod 3 − 1) × 2.8 m, z = 0.4 + (k div 3) × 2.2 m, each about 0.9 × 2 m along Z; the sick stand or lie on them, so keep them clear. A tall pole by the gate flying a yellow-green rag (bible sickness colour, `#8C9938`) says keep away. Shabby, hastily built, avoided: a jar of something, a heap of old wraps, no flowers. The game treats everything inside the fence as quarantined, so keep the fence on the 10 × 9 m line.
- **Construction:** shown squashed from 0 to full height while being built, like the house. Walkers pass through the yard; only the hut is solid.
- **Olumbeni:** shares the footprint and bed positions. Its version uses limewashed walls and flowers tied to the gate, visible as the hut rises and when it is finished.
- **Budget:** see the bible (small building row).

### WI-26 · Sound effects
- **Status:** delivered (116 mono cues at 48 kHz including [32 additions](docs/art/followup/README.md) on 2026-12-13). Check the final mix in play.
- **Slots:** `assets/audio/sfx/<name>.ogg` (or `.wav`), one file per name below. Every slot already has a synthesised placeholder, so they can be replaced one at a time, in any order.
- **Direction:** follow the bible's "Sound" section: small, dry, handmade sounds for the mortals; enormous and slightly ridiculous for the god; real screams when villagers burn or fall; saccharine for the good god; wooden tines for the interface.
- **Format:** Ogg Vorbis (quality 5 or better) or 16-bit WAV, mono, 44.1 or 48 kHz. Peaks at −1 dBFS at most. Trim silence at the start so sounds land on cue. Loops (`_loop`) must loop seamlessly with no click at the seam. One-shots don't loop.
- **Levels:** make every one-shot about equally loud at its peak; the game mixes them (`Sound.MIX`). Played in the world they fade with distance from the camera, so keep low end in the big sounds (explosion, thunder, collapse) to carry.
- **Licences:** original work, or CC0 or another licence that allows a commercial game; list sources and licences in `assets/audio/CREDITS.md`. Nothing recognisable from another game.
- **Variations** (optional): the game varies pitch slightly on every play. If you want real variants, name them `<name>_2`, `<name>_3` and say so here; that needs a small code change.

| Slot name | Length | What it is |
|---|---|---|
| `grab` | 0.2 s | A big hand closing on something: a soft, heavy whump. |
| `throw` | 0.5 s | A whoosh as the hand flings something. Played louder for harder throws. |
| `drop` | 0.2 s | Something set down gently. |
| `thud` | 0.35 s | A villager landing hard but alive: a dull body thump on earth. |
| `splat` | 0.45 s | A villager landing fatally. Wet, cartoonish, brief. Not gory. |
| `yelp` | 0.25 s | A villager's startled "hup!" when grabbed. Short, comic, no words. |
| `cough` | 0.45 s | A dry plague cough, two hacks. |
| `scream` | about 1.4 s | A villager on fire: a ragged, desperate scream. Repeats while they burn. Record an adult man's voice; the game raises the pitch for women and children. |
| `fall_scream` | about 2.8 s | A villager thrown through the air: one long "aaaaa", steady enough to be cut off anywhere by the landing. Same voice and pitch rule as `scream`. |
| `shriek` | about 0.6 s | A villager seeing a neighbour die horribly: a sharp gasp and a short cry. |
| `crowd_scream` | about 2.2 s | A village seeing a building catch fire: several voices, men and women, screaming over one another. |
| `death` | 0.45 s | A villager dying of anything quiet: a deflating "oof". |
| `chop` | 0.15 s | An axe biting wood. |
| `quarry` | 0.3 s | A stone tool chipping rock: a ringing clink. |
| `dig` | 0.3 s | A spade or hoe in red earth: a scrape and a soft thud. |
| `hammer` | 0.2 s | A mallet on a wooden post. |
| `beat` | 0.2 s | A sack beating out flames: a muffled flap. |
| `deliver` | 0.25 s | A load of goods dropped at the store. |
| `place` | 0.2 s | A building planned: a wooden tick and a stake knocked in. |
| `built` | 0.9 s | A building finished: two wooden tine notes, delivered without enthusiasm. |
| `collapse` | 1.6 s | A clay building burning down and falling in. Also plays when one is knocked flat. |
| `crumble` | about 0.7 s | Something thrown smashing through a clay wall: a dull crack and a patter of falling pieces. |
| `splash` | about 0.8 s | A bucket of water thrown on a fire: a slap of water and a hiss of steam. |
| `wail` | about 1.5 s | A villager mourning a dead housemate: a low, keening cry that rises and falls. Sad rather than comic; the joke is elsewhere. Same voice and pitch rule as `scream`. |
| `freeze` | about 1.8 s | A cold snap arriving: a glassy, falling whine over ice cracking outwards across water. Cold and still rather than violent. |
| `soul` | about 0.9 s | A harvested soul swallowed by the temple, an altar or an idol: a breathy, whispering rush that ends in a soft, hollow gulp. Uncanny and a little greedy. Played every time a soul arrives, so it must not tire. |
| `summon` | about 2.4 s | The Soul Host called up: a deep thud, then hollow voices moaning upward out of the ground, swelling and ending in a thin shriek. The village's dead, back and unhappy about it. |
| `banish` | about 1.1 s | A shade coming apart: a long, cold sigh blown away into nothing. |
| `quake` | about 5 s | An earthquake: a long, deep, uneven rumble with the land groaning and stones cracking and clattering in it, heard over the whole island (also played quieter for each aftershock). Keep the low end: it should be felt as much as heard. |
| `fissure` | about 1.6 s | The ground tearing open along the fault: a long splintering crack running away from the listener, and a deep groan. |
| `eruption` | about 5 s | A volcano blowing: one enormous, deep blast, then a long roar of ash and stone rushing upward, with rocks clattering down in it. The biggest sound in the game; heard over the whole island. |
| `bomb` | about 0.8 s | A lava bomb landing: a heavy, wet thump and a sizzle. Dozens play during an eruption, so keep it short and let it vary. |
| `steam` | about 1.6 s | Lava running into the sea: a violent boiling hiss with spitting and popping. |
| `ritual_flare` | about 1.5 s | A ring's power let go: a deep thump and a roaring rush of fire upward. |
| `blood_moon` | about 3.5 s | The moon turning red on a Blood Night: a low, dissonant toll swelling and dying away, heard over the whole island. |
| `hope_breaks` | about 2 s | A good village's hope giving out: the good god's bright chime (`blessing`) struck once more, cracked and sagging flat, and a dull knock as it goes silent. Heard over the whole island. Sad for them, quietly funny for you. |
| `curse_barren` | about 1.8 s | Barrenness laid: a dry, withering hiss sinking into the ground, and a hollow knock like an empty gourd. |
| `curse_ill_luck` | about 1.6 s | Ill Luck laid: a cracked bell slightly out of tune with itself, and something wooden tumbling over. Petty rather than grand. |
| `curse_madness` | about 2.2 s | Madness laid: two or three voices wobbling up and down out of step with each other, and a short giggle that shouldn't be there. Unsettling, not comic. Same voice rule as `scream`. |
| `anoint` | about 2.5 s | A prophet anointed: a deep, slightly out-of-tune gong and a rush rising out of it. Heard over the village. |
| `avatar_rise` | about 5 s | The Avatar climbing out of the ground: a grinding, swelling rumble and a hollow roar of many voices rising out of it. Heard over the whole island. |
| `avatar_stomp` | about 1.5 s | The Avatar's foot coming down: a vast, deep thump, stones cracking and a short rumble. Played every couple of seconds while it hunts, so it must not tire; keep the low end. |
| `avatar_roar` | about 2.5 s | The Avatar bellowing: vast, inhuman, a little ridiculous (the bible's god). Heard over the whole island. |
| `avatar_dissolve` | about 4 s | The Avatar coming apart: a crumbling hiss, grit falling, and a long, relieved sigh of many souls let go. |
| `bleat` | about 0.6 s | A goat: a nasal, wobbling "meh-eh-eh". Played when one is grabbed, killed or sick, so it must not tire; the game varies its pitch. |
| `stampede` | about 3 s | A herd of goats stampeding: a thudding rush of hooves that swells and runs off, with a panicked bleat or two in it. |
| `slap` | about 0.7 s | The evil hand slapping the good god's hand out of the sky: a vast, fleshy smack, and a bright chime knocked out of it. Comic, a little petty. Heard where it happens. |
| `bow` | about 0.4 s | An arrow loosed: the twang of a bowstring and a short hiss of the shaft. Played for every arrow, practice included, so it must not tire; quiet. |
| `stitch` | about 0.5 s | A mortician at the morgue's slab: a bone needle punched through hide and the thread drawn wetly after it. Played over and over while they sew, so it must not tire; quiet, a little queasy, never gory. |
| `abomination_roar` | about 2 s | An Abomination bellowing: two voices that don't agree (a man's and a goat's) forced through one throat sewn up wrong. Grim and a little pathetic rather than monstrous. Same voice rule as `scream`. |
| `gibbet_creak` | about 1.6 s | Someone hanged on the gibbet: a short drop, a rope snapping taut, and the arm creaking slowly under the weight. Grim and quiet, never gory; no voice. |
| `bear_roar` | about 1.8 s | A bear rearing up and bellowing: deep, rough and rolling, with a growl under it. Played when it is grabbed, roused and every few seconds in a rage, so it must not tire. Frightening, not comic. |
| `whale_blow` | about 1.6 s | A whale breathing out at the surface: a long, wet whoosh of spray with a low, hollow breath under it. Heard from far off, quietly. |
| `wings` | about 1.5 s | A flock of birds taking off in fright: a burst of many wings flapping that thins as they rise, with two or three harsh calls. |
| `laugh` | about 1.2 s | A small crowd laughing at a story: three or four voices, men and women, "ha-ha-ha" out of step with each other. Warm, a little silly, quiet; it plays at a show every ten seconds or so, so it must not tire. |
| `arena_cheer` | about 1.8 s | The crowd round the arena roaring at a blow landed: a dozen voices, men and women, a ragged "hey!" or "ha!" out of step over a rush of shouting, swelling and falling away. Played at every hit and louder at the kill, so it must not tire; bloodthirsty fairground, not a stadium. **Delivered.** |
| `smack` | about 0.5 s | The god slapping a follower: a big, flat, fleshy crack and a small thud of them going over. Smaller and drier than `slap` (the swat of the good hand); comic, never painful-sounding. Played often, so it must not tire. **Delivered.** |
| `flick` | about 0.45 s | A vast fingernail flicked: a sharp snap and a short whoosh as someone goes tumbling. Quick and contemptuous. **Delivered.** |
| `point` | about 1.2 s | The god singling something out: the sky leaning in, a low hum rising, and a soft, ominous knock at the end. Heard where it points; quiet, unsettling. **Delivered.** |
| `monument_stage` | about 3 s | A stage of the monument finished: great blocks grinding into place, a deep stony boom, and a crowd's ragged cheer that dies uneasily as they look up at it. Heard over the village. **Delivered.** |
| `immure` | about 1.8 s | A follower walled into the monument: a stone block scraped into place and set with a dull thud, a muffled cry cut off behind it, a trickle of grit. Grim and quiet, never gory. **Delivered.** |
| `spy_caught` | about 1.6 s | A spy found out: one sharp voice crying "there!" (a woman's, an invented word) and an angry crowd's shout rising over it. Played once, where it happens; not a scream. **Delivered.** |
| `poison` | about 1.4 s | Poison into a well: a slow drip or two, a hollow plop deep in a stone shaft, and a faint, sickly fizz. Quiet and furtive. **Delivered.** |
| `season_turn` | about 2.6 s | The season turning: a soft swell of wind through dry grass and a slow fall of four tuned-wood notes. Gentle and a little ominous; played once at each turn, heard everywhere, under the feed's own tine. **Delivered.** |
| `scroll` | about 1.1 s | The chronicle unrolled: a dry rustle of barkcloth sliding off its roller and two soft wooden knocks. Interface, so quiet and wooden like `click`; played each time the chronicle opens. **Delivered.** |
| `title` | about 1.2 s | A villager earning a title: a quick flourish on a skin drum (four light strokes and a deep one) and one bright tine left ringing. Island drums (bible, "Sound"); proud and a little mocking. Played where they stand. **Delivered.** |
| `prison_gate` | about 1.1 s | The prison's stockade gate: a heavy wooden creak as it swings, a slam, and a bar dropped across it. Played as someone is locked up, let out or broken out; quiet, grim and a little final. **Delivered.** |
| `island_rise` | about 6 s | An island coming up out of the sea (Raise an Island): a grinding, swelling roar of rock under water, the sea boiling and pouring off new stone, a hiss of steam. Heard over the whole island. **Delivered.** |
| `island_sink` | about 6 s | An island going under (the Drowning): a vast, slow groan of rock, splitting cracks, then the sea rushing in and closing over it with a long roar. The biggest sad sound in the game; heard over the whole island. **Delivered.** |
| `ossuary` | about 1.4 s | A grave dug over: bones tipped from a basket into the ossuary, a dry clatter and a settling rattle. Quiet and matter-of-fact. **Delivered.** |
| `wolf_howl` | about 4 s | A wolf pack howling: one long rising howl, then two or three more joining off pitch. Heard far off at dusk and midnight; it frightens the village. **Delivered.** |
| `wolf_snarl` | about 1 s | A wolf snarling and snapping close up: lips back, a bark-snap at the end. Played when it is held or lunges. **Delivered.** |
| `fox_bark` | about 0.8 s | A fox's harsh, almost human scream-bark, once or twice. At night, near villages. **Delivered.** |
| `seal_bark` | about 1.2 s | A seal colony barking and grunting, two or three voices. Played now and then at a colony, and as they flop into the sea. **Delivered.** |
| `rabbit_squeal` | about 0.4 s | A rabbit's thin squeal when grabbed or caught. Short. **Delivered.** |
| `crab_scuttle` | about 0.8 s | Many small claws clicking over sand and pebbles. Quiet; played where crabs run. **Delivered.** |
| `net_cast` | about 1.2 s | A net flung out: a whirl of cord and a broad slap of water. **Delivered.** |
| `capsize` | about 1.8 s | A canoe rolling over: a wooden knock, a heavy splash and voices cut off by the water. **Delivered.** |
| `launch` | about 2 s | A boat run down the slipway: logs rumbling under it, a big splash, and a ragged cheer. **Delivered.** |
| `paddle_loop` | about 2.4 s, seamless loop | Paddles dipping and pulling, two paddlers out of step. **Delivered.** |
| `spear_throw` | about 0.5 s | A light spear thrown: a grunt, a whip of air, a thud. **Delivered.** |
| `call_home` | about 1.4 s | A parent calling children in at dusk: one voice, two invented syllables, long and carrying. Same voice and pitch rule as `scream` (women's voices most often). **Delivered.** |
| `tidal_wave` | about 6 s | A wall of water coming ashore: a rising roar, the crash of the crest, a long rushing hiss of water running up over the land and dragging back. Heard over the whole island. **Delivered.** |
| `locusts_loop` | about 3 s, seamless loop | A locust swarm: a dense, dry whirring and clicking that swells and thins. **Delivered.** |
| `rats_loop` | about 2.5 s, seamless loop | Rats pouring over the ground: squeaking, scrabbling claws, gnawing. **Delivered.** |
| `night_terror` | about 3 s | A village waking screaming: a low swell, then many voices crying out at once in the dark, and doors banging. **Delivered.** |
| `god_howl` | about 4 s | The god howling (Call of the Wild): vast, hoarse, not quite a wolf, rolling over the island, answered by a far-off howl or two. **Delivered.** |
| `birth` | 0.6 s | A child arriving: a small pop and a bright tine. |
| `fireball` | 0.7 s | A fireball igniting in the hand: a rising, roaring whoosh. |
| `explosion` | 2.0 s | A fireball bursting: a heavy boom with a long tail. |
| `thunder` | 2.8 s | A lightning strike: a sharp crack and a rolling rumble. |
| `cast` | 1.0 s | Any other miracle cast: something vast and displeased stirring, a low dissonant swell. |
| `no_belief` | 0.55 s | A miracle refused (no belief, out of reach): a flat, deflating two-note bwomp. |
| `sacrifice` | 1.7 s | A soul torn out on the altar: a deep swell and an upward rush. Uncanny, not gory. |
| `raise` | 1.7 s | A body getting up again: an eerie rising whistle, wavering. |
| `blessing` | 1.5 s | The good god healing or shielding: saccharine rising bell chimes. |
| `miasma` | 2.3 s | A plague haze released: a low, sickly hiss that swells and fades. |
| `strike` | 0.3 s | A spear thrust: a quick swish and a thunk. |
| `good_horn` | 1.0 s | The good god's faithful marching out: a bright, smug two-note call. Heard over the whole map. |
| `war_drum` | 0.95 s | Your soldiers rallying: three low drum hits. Heard over the whole map. |
| `click` | 0.08 s | Interface click: a dry wooden tick. |
| `message` | 0.4 s | A new line in the message feed: a very quiet tine. |
| `fire_loop` | about 2 s, seamless loop | Anything burning: crackle and low roar. |
| `rain_loop` | about 2 s, seamless loop | Rain falling from a cloud, heard from above. |
| `wind_loop` | 4 s, seamless loop | The island's wind bed: low, breathy; the game raises its volume with wind speed. |
| `sea_loop` | 6 s, seamless loop | Surf on the island's shores, slow swells. |
| `creak_loop` | about 1.5 s, seamless loop | A house rocking on its posts: a wooden creak, a pause, a creak. Two creaks per loop. |
| `night_loop` | about 4 s, seamless loop | The island after dark: insects trilling (two or three kinds, at their own rates), a low frog now and then, over a soft hush. Warm and a little eerie; the game fades it in as night falls. |
| `chant_loop` | about 4 s, seamless loop | A ring of celebrants chanting round an altar: low voices droning on a note and its neighbour, no words (or invented ones), with breath in it. The game raises its volume as the ring's power builds. |
| `drum_loop` | about 2.4 s, seamless loop | A ceremony's drums: a slow, heavy beat and a quicker answer, for the procession round the altar. Island drums (bible, "Sound"). |
| `sermon_loop` | about 4 s, seamless loop | The evil prophet preaching: one voice ranting in invented words (rising, jabbing phrases, no real language), over a low murmur of a frightened crowd. Played at the prophet while they preach. Same voice rule as `scream`. |
| `homily_loop` | about 4 s, seamless loop | The good god's prophet preaching: a sweet, sing-song voice on a little rising and falling tune, invented words, a faint bell now and then. Saccharine; a little irritating. |
| `hand_drum_loop` | about 2.4 s, seamless loop | Someone drumming for fun in the village: a small hand drum, a low open note and bright slaps, quick and bouncing with a little swing. Island drums (bible, "Sound"), lighter and happier than the ceremony's `drum_loop`. |
| `story_loop` | about 4 s, seamless loop | A storyteller to a ring of listeners: one warm voice in invented words (no real language), rising and falling, slower than a sermon, with pauses for effect and a faint murmur round it. Same voice rule as `scream`. |
| `children_loop` | about 3 s, seamless loop | Children playing chase: giggles and shrieks, two or three voices, running feet on dry earth. Distant and small. |
| `sky_loop` | about 3 s, seamless loop | The god dragging the sky round: the heavens grinding like a millstone the size of the world, a deep stony rumble with slow groans. Enormous and slightly ridiculous. The game raises its volume with how fast the sky is turned. |

**WI-06 work tools:** the `beat` loop equips a sack and the `dig` loop equips a spade. The tools are visible only during their matching clip. Saplings (WI-02) use the same trees scaled down to 15% before growing to full size.

**WI-06 women:** every villager is a woman or a man, and the game tells them apart from above by a tall indigo head wrap on women. The model includes the woven `head_wrap` mesh rigged to `Head`. The game hides it by default and shows it on women, with the bible colour, a bleached tint for the rival and a darkened tint for the undead. If the mesh is missing, the game builds a placeholder and attaches it to the same bone. Other differences (a wrap skirt, a slighter build) are welcome if they share the rig and clips.

**WI-06 petitions (roadmap 72, delivered 2026-12-13)** — `villager.glb` includes the standing two-second `plead` loop. The existing petition state selects it ahead of `pray`. [Godot preview](docs/art/followup/plead.gif).

**WI-06 elders:** villagers grow old. The game shows an elder by stooping the model forward (about 11°), slowing its clips to 75%, fading the cloth towards grey and carrying a 1.6 m forked palm staff. The `staff` mesh is rigged to the right hand and hidden until the villager grows old. Mourners kneel by the dead using the `mope` clip.

**WI-06 variants:** the `spear` mesh appears on soldiers, including the good god's defenders in bleached cloth, and animates with the `strike` clip. The `cloth` material takes the rival’s bleached colour and returns to barkcloth on conversion. The `skin` and `cloth` materials carry the sickness, undead and charred tints.

**Note on Open the Graves and Bloodlust (great miracles):** Open the Graves reuses the raising effect (WI-19) and the procedural dust at each grave; Bloodlust reuses the sacrifice effect (WI-17) at half scale on each soldier and makes the villager's `cloth` material glow the god's red (emission) for its 90 seconds, so keep `cloth` a standard material. Neither needs new art unless the reuse looks wrong.

**Note on the Hellfire great miracle:** its burning stones reuse the fireball model (WI-13) at 0.8 scale, with the fire effect (WI-12) trailing behind them, and each stone bursts with the explosion effect at 4.5 m. No separate asset is needed unless the reuse looks wrong.

### WI-27 · Music
- **Status:** done (ten original pieces, with five seamless loops)
- **Slots:** `assets/audio/music/<name>.ogg` (or `.wav`), one file per name below. Every slot already has a synthesised placeholder (`scripts/audio/music_synth.gd`), so they can be replaced one at a time, in any order.
- **Direction:** follow the bible's "Sound" section on music: sparse and percussive, built on the island's own invented instruments (tuned wood, log and skin drums, tines, rattles), African-inspired but never borrowed from a real tradition's songs, and never a recognisable theme from another game. The god is malevolent and a little ridiculous; the music can smirk, but it should never sound heroic.
- **How the game uses it:**
  - The music follows the mood of the island (design, "Sound").
  - The quiet moods (**calm**, **night** and **rival**) are played sparsely: one phrase, then 25 to 55 seconds of silence, then another phrase.
  - **Unease**, **plague**, **dread**, **war** and the **menu** loop for as long as they last.
  - The game crossfades between moods over about three seconds; war and dread arrive in about one.
  - The stings play once over silence when the game is won or lost.
  - Everything plays on the Music bus, whose volume is in the options.
- **Direction approved on 2026-12-11:** the island's people are both in awe of their god and terrified of it.
- **Format:** Ogg Vorbis (quality 5 or better) or 16-bit WAV, stereo welcome, 44.1 or 48 kHz. Peaks at −1 dBFS at most. Trim silence at the start. Loops (`_loop`) must loop seamlessly, including anything still ringing across the seam. Pieces that aren't loops may end on a ringing note but should fade out completely.
- **Levels:** make pieces roughly equally loud; the game mixes them (`Music.MIX`). The calm phrase sits under the sound effects, so keep it gentle.
- **Licences:** original work, or CC0 or another licence that allows a commercial game; list sources and licences in `assets/audio/CREDITS.md`.

| Slot name | Length | What it is |
|---|---|---|
| `calm` | 25 to 45 s, one-shot | Everyday life in the god's village: a few tine or wood phrases over a soft drum, with space in it. Unhurried, faintly ominous, never sweet. Heard many times, so nothing that wears thin. |
| `unease_loop` | 20 to 40 s, seamless loop | Something is wrong: fire, plague, a riot, a frightened village. A slow low-drum heartbeat, a shivering rattle, tines that rub against each other. |
| `night` | 20 to 35 s, one-shot | After dark: very few low tines over a hush (rattles like insects), a drum so far off it might be a heartbeat, one wrong note. Hushed, with something watching. |
| `rival` | 15 to 25 s, one-shot | Heard while the camera looks over the good god's village: bright little bells in a sweeter scale, a call and its answer, a tidy drum. Smug and saccharine (the bible's good god), pleased with itself. Make it a little irritating. |
| `plague_loop` | 20 to 30 s, seamless loop | The village is sick: a limping drum (three, then two), tines wobbling out of tune with each other, dry rattles like coughs, wood falling down the scale. Queasy rather than sad. |
| `dread_loop` | 15 to 30 s, seamless loop | The god at its most terrible: a great miracle, the sky dragged round. A deep spinning drone like a bullroarer, huge slow drums, rattles that swell like a crowd's indrawn breath, high tines clustered too close. Worship and terror at once: vast and awful, never heroic. |
| `war_loop` | 10 to 30 s, seamless loop | Fighting: raiders, your soldiers on a raid, a Bloodlust frenzy. Driving drums, a short riff on tuned wood, rattles. Urgent rather than epic. |
| `menu_loop` | 15 to 30 s, seamless loop | The game menu (save, load, options): the island at rest while the god thinks. A slow log-drum pulse and a short figure on the tines, quiet enough to read over. |
| `victory` | 3 to 6 s, one-shot | The island is yours: a climbing run and one fat drum hit. Pleased with itself, not noble. |
| `defeat` | 3 to 6 s, one-shot | Your village has nobody left: wood stumbling down the scale and a slack drum. Deflated, a little comic. |

### WI-28 · Well
- **Status:** done (fitted basalt, a reed canopy and a suspended draw bucket)
- **Slot:** `assets/models/buildings/well.glb`
- **What:** the village well, where firefighters fill their buckets. Footprint 3 × 3 m, origin at ground level in the centre. A ring of fitted stone about 2 m across and 0.9 m high with dark water inside, two posts and a crossbar with a rope and a bucket, and a scrap of reed roof, about 2.6 m to the top. Firefighters stand on any side to draw water, so keep the ring clear all round. The village's stone and reed; worn, much used.
- **Damage:** buildings now break (see the design's "Buildings that break"): the game swaps a damaged building's materials for its own damage shader, copying the albedo, normal and roughness textures, roughness, metallic and emission. Keep to standard PBR materials (no custom shaders) so the damage shows.
- **Budget:** under 4,000 triangles.

### WI-29 · Bucket
- **Status:** done (banded palm staves, a rope handle and visible water)
- **Slot:** `assets/models/props/bucket.glb`
- **What:** the wooden bucket a firefighter carries over their head, full of water. About 0.45 m across and 0.4 m tall, origin at the centre of its base; the game holds it at the villager's carry point (1.95 m, like the other loads in WI-06). Water at the brim. A rope handle is welcome.
- **Budget:** under 800 triangles. Dozens may be carried at once.

### WI-30 · Splash effect
- **Status:** done (one-shot water arcs, fine spray and a pale steam puff)
- **Slot:** `assets/effects/splash.tscn`
- **What:** a bucket of water thrown on a fire: a burst of drops arcing out and a puff of white steam, about 1.5 seconds. Built for a **1 m** scale with the origin where the water lands, about 1.6 m up the burning wall; the game doesn't scale it. One-shot and emitting on its own; the game removes it after 1.6 seconds. Cold, pale water colours against the fire's orange.
- **Budget:** cheap, like WI-12. It must work on the Compatibility renderer.

### WI-31 · Snow
- **Status:** done (flurries drift just over eight seconds, with denser storm snowfall)
- **Slot:** `assets/effects/snow.tscn`
- **What:** snow falling from under a cloud in a cold snap, in place of the rain (WI-15), looping. Slow, drifting, slightly tumbling flakes in the bible's ice and snow colour, falling about 36 m to the ground in seven to nine seconds. Same rules as WI-15: built for a **1 m** radius and scaled on X and Z to the cloud's radius (11 to 17 m), added 2 m below the cloud's centre, not scaled on Y. It must work on the Compatibility renderer.
- **Budget:** a few hundred particles per cloud at most.

**Note on fog and frost:** fog is the environment's own depth fog, thickened and tinted by the weather; frost is drawn by the terrain shader (`frost`) and the frozen shallows by the water shader (`ice`), so neither needs art. If the terrain textures (WI-04) gain a frost or snow layer, say so here and it can replace the tint.

**Note on corruption (provisional):** rotten ground is drawn by the terrain shader (`corrupt_ash`, `corrupt_scorch`, from the terrain's UV.x), the stain on walls by the building damage shader (`corruption`), and withered trees by swapping a burnt tree's bark for a flat purple-black material (bible colours), so none of it needs art. If the terrain textures (WI-04) gain an ash or blight layer, or the trees a withered variant, say so here and it can replace the tint.

**Note on the land moving:** the ground's shape can now change during play (design, "The land moving"). The terrain shader already blends rock onto steep slopes and the chunks are redrawn as the land moves, so new hills and craters need no art. If terrain textures (WI-04) gain a scorched or freshly turned layer for craters, propose it here.

**Building damage art notes:** rubble (the pieces knocked off buildings) and the dust of a collapse are procedural, coloured from the bible's clay, reed, stone and burnt colours. If the art wants real rubble pieces, propose a slot here.

### WI-32 · Idol
- **Status:** done (leaning basalt figure, one emissive eye and seven crooked stakes)
- **Slot:** `assets/models/buildings/idol.glb`
- **What:** a small idol of the evil god that spreads corruption (design, "Corruption"). Footprint 3 × 3 m, origin at ground level in the centre, facing −Z, about 2.6 m tall. A squat, leaning basalt figure on a low stone plinth, roughly hewn, with a crude carved face (the followers have only ever seen the god's hand, so the likeness is a guess) and one eye glowing in the god's red (`#F2334D`, emissive). A ring of six or seven crooked wooden stakes around the plinth, some with scraps of cloth. It stands on rotting ground, so dark basalt and weathered wood rather than anything bright. Sinister and a little silly, like something carved by a committee of the frightened.
- **Construction:** shown squashed from 0 to full height while being built, like the house.
- **Damage:** keep to standard PBR materials (no custom shaders) so the damage and corruption stain show (see WI-28).
- **Budget:** under 4,000 triangles. A player may build a dozen.

### WI-33 · Hut redesign
- **Status:** done (three approved roof variants, lamplight and wind-driven hearth smoke); gables closed in the 2026-12-12 batch, and the game no longer shades them
- **Close-up review (2026-12-12, Claude; resolved by the rework):** the curved roof leaves each gable end open above the side wall, so you look straight down onto the dark interior floor, and by day it showed as a black triangle under the eaves. The game now draws the "Unlit floor and hearth" material and the glow cards in a dim shaded brown by day. Asked for: close each gable with a clay or woven-reed infill up to the roof's underside, with a small smoke vent if wanted (glow card behind it), so the gap reads as wall rather than a hole.
- **Approved concepts:** Magpie approved A, B and C on 2026-12-11. [Day, night and reference views](docs/art/house_v2/README.md).
- **Asked for by Magpie (2026-12-11):** the huts need a full redesign: new design, model, textures, shaders and effects. At night they must show life inside, with lamplight visible through windows and holes and smoke rising from chimneys (here, smoke holes or chimneys in the village's style). This replaces the WI-09 house.
- **Slots:**
  - Model: `assets/models/buildings/house.glb`, replacing the current one. Its textures sit beside it, named `house_<material>_<map>.png` (map: `albedo`, `normal`, `roughness`, plus `emission` where useful).
  - Smoke effect: `assets/effects/chimney_smoke.tscn` (below).
  - Concept frames for Magpie's approval: `docs/art/house_v2/`.
- **Order of work:**
  1. Concept frames in `docs/art/house_v2/`: the hut by day and by night, from the game's high three-quarter camera (about 50° down, 40 to 80 m away), plus a front, side and top view. Show a cluster of four or five huts at night with lamps lit and smoke rising, and two or three look variants side by side. Wait for Magpie's approval before modelling.
  2. The model, with its variants and night hooks (below).
  3. The smoke effect.
  4. Check it in the game, by day and by night (the time can be dragged with the hand: tilt the view up and grab the sky), and update this item's status.
- **Design brief:**
  - A family hut of the island's invented, African-inspired culture (bible, "Visual style"; style frames WI-05). Keep the materials: red earth and clay walls on a dark basalt plinth, a woven reed or grass roof, cobalt jars, undyed fibre, bark posts.
  - New is the life in it. There should be openings the light can get out of: small windows or vents high in the walls, the doorway, and gaps under the eaves where the roof meets the wall. There should also be a smoke hole or a short clay chimney at or near the roof's crown.
  - The roof is what the player mostly sees from above, so it carries the hut's identity and silhouette. It should read clearly as a home (not a store, nursery or temple) from 60 m up. The smoke hole must be visible from above.
  - The tone is lived-in and a little shabby: patched thatch, a tidemark of red dust, a pot by the door. Never quaint. It belongs to the god's frightened but busy people.
- **Fixed by the game (don't change these):**
  - Footprint 6 × 5 m (long side along X), with the door on the +Z side, centred.
  - Origin at ground level in the centre, facing −Z. About 5 m to the top of the roof.
  - The collision is a 6 × 3 × 5 m box, so keep the walls within the footprint; eaves may overhang by up to 0.6 m.
  - The door's outside point is 1.2 m in front of the +Z wall: villagers stand there to go in and out, so keep it clear.
  - The whole model must rock as one rigid piece about its origin (a couple making a child; WI-09).
  - Construction shows the model squashed vertically from 0 to full height. Optionally propose a `build` animation (0 s bare plinth to 1 s finished) here, and it will be wired in.
- **Night hooks** (the game looks these up by node name; use them exactly):
  - **`window_glow…` meshes:** one or more `MeshInstance3D`s whose names start with `window_glow` (for example `window_glow_front`, `window_glow_door`, `window_glow_eaves`).
    - What they are: flat cards set 3 to 5 cm inside each opening, facing out, covering the window, doorway and eave-gap openings.
    - Material: a standard material with a dark albedo (the unlit interior seen by day) and emission enabled. Use a warm emission colour such as the bible's lamplight `#FF9E4D`; if the emission is left black, the game uses lamplight.
    - What the game does: by day it sets their emission to 0; at night, when someone is asleep inside, it raises it to about 1.1. It also keeps these meshes out of the damage shader.
    - Placement: put openings on at least two sides, so a lit hut reads from any camera angle, not only from the front.
  - **`Lamp`:** an empty node (or `Marker3D`) at the hearth inside the hut, about 1 m up. The game puts a warm point light there (range 7.5 m, no shadows) that spills out onto the ground around the hut.
  - **`Smoke`:** one empty node at the mouth of each smoke hole or chimney, pointing up. With several, name them `Smoke`, `Smoke2`, and so on. The game attaches the smoke effect to each.
- **Variants:** two or three looks in the one `.glb`, as sibling nodes named `variant_0`, `variant_1`, `variant_2` under the root, each a complete hut. Vary the roof shape or patching, the wall paint (bands, handprints or patterns in ochre and white clay) and the props by the door. The game shows one per house, chosen by where it stands. Put the night hooks inside each variant, or once at the root if they suit all of them.
- **Materials and shaders:**
  - Use standard PBR materials only (albedo, normal, roughness, and emission for the glow cards); no custom shaders.
  - The game swaps a damaged hut's materials for its own damage shader, which cracks, chars and burns it from the roof down and stains it with corruption from the footings up. It copies the albedo, normal and roughness textures, roughness, metallic and emission, so anything else is lost.
  - Keep the roof a separate mesh named `roof`, so later work can let roofs fall in.
- **Textures:** 512² to 1024² per material, painterly and faceted to match the approved frames. Shared trim sheets are welcome.
- **Smoke effect (`chimney_smoke.tscn`):**
  - What: thin hearth smoke rising from a smoke hole, looping. Built at 1 m scale with the origin at the mouth of the hole. It rises 6 to 8 m, widening and thinning as it goes, slow and lazy.
  - When: it only runs at night. The game turns it on and off by setting `emitting` on every `CPUParticles3D` or `GPUParticles3D` in the scene, so build it to start in either state.
  - Wind: use `CPUParticles3D` with `local_coords` off. The game bends the smoke downwind by setting the particles' `gravity` from the wind; GPU particles won't bend.
  - Look: it has to read at night against dark ground and a dark sky, so make it pale and lit as if by moonlight (unshaded, or with a faint emission), warmer and a little brighter just above the hole.
  - Budget: no more than about 20 particles, since every occupied hut smokes at once, which can be a hundred or more. It must work on the Compatibility renderer.
  - Without the file, the game uses a placeholder (`Effects.chimney_smoke`).
- **Rival village (proposal):** Olumbeni uses the same hut today. If you want a whitewashed, tidier variant for the good village (as the pest house has), add a `house_good.glb` with the same hooks, say so here, and it will be wired in.
- **Budget:** the small-building row of the bible's budgets (3,000 to 8,000 triangles per variant), since hundreds of huts can stand at once. The glow cards and markers cost next to nothing.
- **Done when:**
  - The concept frames are approved.
  - The model loads at the slot and rocks, rises, breaks, burns and stains as before.
  - At night a hut with sleepers glows through at least two sides and smokes from its smoke hole, and an empty hut stays dark.
  - The smoke bends with the wind.

### WI-34 · The moon
- **Status:** done (pocked lunar disc with a transparent edge)
- **Slot:** `assets/textures/sky/moon.png`
- **What:** the face of the moon, which the sky shader (`shaders/sky.gdshader`) draws as a disc about 5° across on the night sky. The god can grab the sky and drag the moon round, so it will be looked at.
- **Spec:**
  - 512 × 512 RGBA, the disc filling the square, transparent outside it.
  - Pale and cold (bible: moon `#D9E0FF`), pocked and scarred.
  - A hint of something like a face, half-seen, is welcome if it stays subtle and unsettling.
  - The shader tints and brightens it, so paint it at mid values.
- **Without it:** the shader draws a procedural pocked disc.

**Note on day and night:** the sky (its gradient, sun, moon and stars) is drawn by `shaders/sky.gdshader`, and the lighting by the game, so neither needs art beyond WI-34. The houses' lamps, glowing windows and smoke are WI-33. If other buildings (the nursery, the storehouse, the pest house) should light up at night too, propose it here; the same hooks can be added to them.

### WI-35 · Souls
- **Status:** done (five soul scenes with painted faces, a world-space trail, inward gulp and circling hoard)
- **Asked for by Magpie (2026-12-11):** harvesting souls. Every death gives up a soul; the god's temple, altars and idols drag in the ones they reach (design, "Spending people", Souls). Bible colours: souls `#DBCCFF`, lost souls `#9EA3AD`, saved souls the good god's gold `#FFD161`.
- **Slots** (all Godot scenes, all optional: each has a placeholder in `Effects`):
  - `assets/effects/soul.tscn`: a harvested soul in flight. The most important of the five.
  - `assets/effects/soul_lost.tscn`: a soul nobody caught, rising away grey.
  - `assets/effects/soul_saved.tscn`: a soul the good god keeps, rising away gold.
  - `assets/effects/soul_gulp.tscn`: the soul going in.
  - `assets/effects/soul_hoard.tscn`: the banked souls over the temple.
- **The soul in flight (`soul.tscn`):**
  - Looping, built at 1 m scale, the origin at the soul's centre. The game moves the node along an arc from the body to the temple's eye (9 m up) over 1.5 to 7 seconds, at 12 m/s, and frees it on arrival. It doesn't rotate it, so nothing should depend on facing.
  - Look: a small, pale wisp, about 0.5 m across at its core. Cold violet-white, not red: the red belongs to the god. It should look dragged, not flying: a smear of a face or a reaching hand, half-seen, trailing back, is welcome if it stays faint. A trail of fading motes behind it, so the arc reads from the high camera. Use `CPUParticles3D` with `local_coords` off for the trail, so it stays behind as the node moves.
  - Several can be in the air at once (a plague, a Hellfire): keep it under about 30 particles and add no lights.
- **The lost and the saved (`soul_lost.tscn`, `soul_saved.tscn`):** the same rules, but the game lifts them straight up 14 m over 3.5 seconds, shrinking them to nothing as they go. Lost: grey and fraying. Saved: the good god's gold, serene and smug, like the blessing (WI-21).
- **The gulp (`soul_gulp.tscn`):** a one-shot burst at the point where the soul goes in, about 0.6 s, like the sacrifice effect (WI-17) but small and pale: a puff of pale motes sucked inwards rather than blown out. Origin at that point; the game scales it to 0.35 and adds its own small flash.
- **The hoard (`soul_hoard.tscn`):** the souls the god has banked, circling over the temple, looping. The origin is the centre of the ring, which the game places 9 m above the temple's origin (at its eye: if the temple's eye is at another height, say so and the number will change). The game turns the whole node slowly round Y and scales it from 0.6 (a few souls) to 1.4 (60 or more), so build it for a ring about 6 m across at scale 1. Souls should seem to wheel round the spire, some pressed against an invisible wall, a few trying to get out. Under about 60 particles.
- **Everything must work on the Compatibility renderer.**

### WI-36 · The Soul Host
- **Status:** done (summoning ring, banishment, trailing mist and seamless spectre noise)
- **Asked for by Magpie (2026-12-11):** a soul army. The Soul Host spends banked souls (WI-35) on shades: dead villagers given a body again for four minutes to fight for the god (design, "Miracles", Soul Host; bible log). Bible colours: souls `#DBCCFF`, with the god's red `#F2334D` at the core.
- **What the game already does:** a shade uses the villager model (WI-06) with the soldier's spear, drawn by `shaders/spectre.gdshader`: see-through and additive, brightest at its silhouette, with bands of light climbing through it and a flicker; pale violet-white with red at the core. The game floats it 0.3 m off the ground and fades it out over its last 15 seconds. No model is needed.
- **Slots** (all optional; each has a placeholder):
  - `assets/effects/summon.tscn`: the host called up.
  - `assets/effects/banish.tscn`: a shade undone.
  - `assets/effects/spectre_mist.tscn`: the mist a shade trails.
  - `assets/textures/fx/spectre_noise.png`: a texture for the shader.
- **The summoning (`summon.tscn`):** a one-shot, about 2.5 seconds, origin on the ground where the god cast it. The shades stand on a ring 1.5 to 4 m round it. A ring of pale fire opening on the ground, the earth splitting along it, and a column of souls pouring up out of it with a few reaching hands. Built at 1:1 (the game doesn't scale it); it is freed after about 2.5 seconds, and the game adds its own flash. Under about 150 particles.
- **The banishing (`banish.tscn`):** a one-shot, about 1.5 seconds, origin at the shade's middle (1 m up): the shade blown apart into cold mist and a few motes, outwards and up. Same rules as the sacrifice effect (WI-17); the game scales it to 0.6.
- **The mist (`spectre_mist.tscn`):** looping, a thin cold mist trailing from a shade's lower body as it floats. `CPUParticles3D` with `local_coords` off, so it trails behind; the origin is at the shade's feet. Eight shades at once, so under about 12 particles each.
- **The noise (`spectre_noise.png`):** optional, 256 × 256 greyscale, tiling, soft wisps and streaks. The shader scrolls it up through the body to break up the glow (`has_noise`). Mid-grey on average.
- **Proposals welcome:** if a shade should look more unlike a living villager (torn edges, a hollow face, no feet), propose a `spectre` clip or mesh for the villager model here, or a separate `assets/models/villagers/shade.glb` with the same rig and clips.
- **Everything must work on the Compatibility renderer.**

### WI-37 · Earthquake
- **Status:** done (fault-line dust, hot grit and a U-tiling torn-earth texture)
- **Asked for by Magpie (2026-12-11):** an earthquake great miracle with bespoke animation, effects and shaders, the design left to Claude (design, "Miracles", Earthquake; bible log). The god drags across the land; the ground shakes, tears open in a glowing fissure along the drag, sinks along it and heaves up beside it.
- **What the game already does** (no art needed for these): the camera shake, the land sinking and heaving (the terrain), the crack itself (`shaders/fissure.gdshader` on a ragged strip the game lays over the ground, torn red earth at its lips, black below, the god's red breathing far down), toppling trees, cracked and fallen buildings (the building damage shader and rubble), the rot along the fault (the terrain's corruption).
- **Slots** (both optional; each has a placeholder):
  - `assets/effects/quake_dust.tscn`: the burst where the ground tears.
  - `assets/textures/fx/fissure_earth.png`: the crack's lips.
- **The tear's burst (`quake_dust.tscn`):** a one-shot, about 3 seconds, origin on the ground on the fault line; the game places one every 5 m as the tear runs past (so up to a dozen at once) and doesn't scale it. A thick, low burst of red-brown dust and grit thrown up and out of a crack about 4 m long, settling slowly, with a few sparks of the god's red (`#F2334D`) spat up from far below. The game throws its own clods of earth (rubble). Under about 40 particles. It must work on the Compatibility renderer.
- **The crack's lips (`fissure_earth.png`):** optional, 512 × 256, tiling along U (the crack's length, about 2 m a tile), V across the crack from one lip to the other. Torn red earth and broken rock, painterly like the terrain textures (WI-04). Only the outer part shows; the shader darkens the middle to black and adds the glow. Bible colour: fissure `#66301C`.
- **Proposals welcome:** rocks or slabs tipped up along the lips (a mesh the game can scatter along the fault), a ground-crack decal for the lesser cracks spreading from it, or anything that makes the tear itself read better as it runs. Say so here, with a slot, and it will be wired in.

### WI-38 · Volcano
- **Status:** done (wind-bent ash column, emissive basalt bomb with a world-space smoke trail, impact spray, steam and tiling basalt crust)
- **Asked for by Magpie (2026-12-11):** a volcano great miracle with bespoke animation, effects and shaders, the design left to Claude (design, "Miracles", Volcano; bible log). A mountain rises where the god points, blows, throws burning bombs, and pours lava that runs downhill, burns what it reaches and cools to black basalt that stays. Bible colours: lava `#FF5C12` (white-hot `#FFDB6B`), basalt `#1C1A1C`.
- **What the game already does** (no art needed for these):
  - the mountain itself (the terrain rises; its slopes take the terrain's rock layer), the shaking and the rumble;
  - the lava, in the crater and in the flows (`shaders/lava.gdshader` on a disc in the crater and on strips the game lays down the slopes: black crust plates drifting on orange and yellow melt, closing and darkening as it cools);
  - the basalt left behind (the terrain shader's `basalt_color`, from the terrain's UV.y);
  - the light from the crater and from each bomb, fires, rubble and wrecked buildings.
- **Slots** (all optional; each has a placeholder):
  - `assets/effects/ash_plume.tscn`: the eruption column.
  - `assets/models/miracles/lava_bomb.glb`: a bomb in flight, instanced by the smoke-trailing scene at `assets/effects/lava_bomb.tscn`.
  - `assets/effects/lava_splash.tscn`: a bomb landing.
  - `assets/effects/steam.tscn`: lava meeting the sea.
  - `assets/textures/fx/lava_crust.png`: the crust for the lava shader.
- **The plume (`ash_plume.tscn`):** looping for the 35 seconds of the eruption, origin at the crater floor. A thick column of dark ash climbing 50 to 70 m and billowing out as it goes, lit orange from below near the vent, with embers and sparks thrown high and falling back. It must lean with the wind: use `CPUParticles3D` with `local_coords` off. The game stops it by setting `emitting` off on every particle node in it, then frees it ten seconds later, so the column should drift away rather than vanish. One at a time, so up to about 150 particles. The game adds its own flickering orange light.
- **The bomb (`lava_bomb.glb`, or a `.tscn` if it needs particles):** a lump of lava about 1.2 m across, origin at its centre: black crust cracked over glowing melt (emissive), trailing smoke. The game flies it on an arc for two or three seconds and spins it, and frees it on landing. Up to five in the air at once. The placeholder is a glowing sphere with a smoke trail; if the bomb is a `.glb`, add the trail as a `CPUParticles3D` with `local_coords` off in a `.tscn` instead, and say so here so the slot changes.
- **The splash (`lava_splash.tscn`):** a one-shot, about 1.5 seconds, origin on the ground where the bomb lands: gobs of melt thrown out and falling back, a puff of dark smoke, a few sparks. The game adds a short orange flash and blackens the ground. Dozens over an eruption, so under about 30 particles. The game frees it after 2.4 seconds.
- **The steam (`steam.tscn`):** a one-shot, about 3.5 seconds, origin at sea level where a lava flow reaches the water: a thick boil of white steam rising and spreading, hissing up from the surface. The game frees it after 3.8 seconds and may scale it.
- **The crust (`lava_crust.png`):** optional, 512 × 512, tiling, greyscale or colour: broken plates of cooled black-red crust with ropy wrinkles, painterly like the terrain textures (WI-04). The shader cuts the glowing cracks between plates itself and samples this for the plates' colour.
- **Proposals welcome:** a basalt layer for the terrain textures (WI-04) to replace the tint the shader draws; a mesh of spatter cones or a lava levee the game could scatter along a flow; a crater rim of jagged rock to set on the cone's top. Say so here, with a slot, and it will be wired in.
- **Everything must work on the Compatibility renderer.**

### WI-39 · Rituals and ceremonies
- **Status:** done (seven-pointed sigil, eight kneeling marks, rising embers and a ground flare)
- **Asked for by Magpie (2026-12-11):** rituals and ceremonies made visible, the design left to Claude (design, "Spending people", Rituals and Ceremonies; bible log). A full ring of celebrants chanting at an altar builds power, shown by a sigil burning into the ground, embers and a chant. The god can order ceremonies: a Feast of Fear (the village walks round the altar with a bonfire, and one of them climbs onto the slab) and a Blood Night (the ring walks, then dies, and the moon turns red until dawn).
- **What the game already does** (no art needed for these): the sigil (`shaders/sigil.gdshader`, drawn on a flat square round the altar), the red moon and its light (the sky shader and the lighting), the bonfire (the fire effect, WI-12), the procession (villagers walking round the altar, kneeling at the end).
- **Slots** (all optional; each has a placeholder):
  - `assets/textures/fx/sigil.png`: the ring's sigil.
  - `assets/effects/ritual_embers.tscn`: embers climbing from the slab.
  - `assets/effects/ritual_flare.tscn`: the power let go.
- **The sigil (`sigil.png`):** 1024 × 1024, white (or greyscale) marks on black, the sigil filling the square edge to edge, centred. The shader tints it the god's red, brightens it with the ring's power and turns it slowly, so paint it flat. The game draws it 15 m across round the altar, so the celebrants kneel at about 0.8 of its radius: eight kneeling places. The god's own mark: crooked, hand-scratched, a seven-pointed star at the heart, a band of invented glyphs; nothing borrowed from a real occult or religious tradition (bible).
- **The embers (`ritual_embers.tscn`):** looping, origin just above the slab (1.55 m up). Sparks and embers of the god's red rising slowly in a loose spiral, 6 to 10 m. The game starts and stops it by setting `emitting` on every particle node in it, so build it to start either way. `CPUParticles3D` with `local_coords` off. Under about 50 particles; a few altars can chant at once.
- **The flare (`ritual_flare.tscn`):** a one-shot, about 2 seconds, origin on the slab: a column of red fire shooting up out of the altar and a ring of it racing outward along the ground to the edge of the sigil. The game adds its own flash of light and frees it after 2 seconds. Under about 120 particles.
- **Villager clips (proposal, WI-06):** the procession uses `walk`, waiting uses `beat` and the end uses `pray`. A `dance` clip (a stamping, swaying procession step, about 1 s, looping) and a `feast` clip (eating from a bowl, looping) would replace them; say so here if you add them to `villager.glb` and they will be wired in.
- **Everything must work on the Compatibility renderer.**

### WI-40 · Hope and despair
- **Status:** done (six world-space gold motes per hopeful villager)
- **Asked for by Magpie (2026-12-11):** hope against despair, the design left to Claude (design, "Hope"; bible log). Hope is the good god's lever: blessings, prayer and missionaries raise it, terror and grief crush it, and a good village can't be converted until its hope is broken. Bible colours: hope `#FFD161` (the good god's gold), despair `#E0E0ED`.
- **What the game already does** (no art needed for these): the land's mood (the terrain shader warms the ground within 55 m of a village's store towards gold with hope and drains it grey with despair, `moods` in `shaders/terrain.gdshader`), the shrine's glow (a gold light the game sets over the shrine's door, as bright as the village's hope), the blessing itself (the blessing effect, WI-21), the despairing's bowed heads (the game tips the model forward, up to about 14°, when despair is above half and they aren't working).
- **Slot** (optional; it has a placeholder):
  - `assets/effects/hope_glow.tscn`: the glimmer about the hopeful.
- **The glimmer (`hope_glow.tscn`):** looping, origin at a villager's middle (1.1 m up); the game parents it to the villager's model while their hope is above 65% (and always on a missionary), and stops it by setting `emitting` off on every particle node, freeing it a second later. A few soft motes of the good god's gold drifting up round them, faint and serene, a little smug: it should read from the high camera on a walking villager without looking like a miracle. `CPUParticles3D` with `local_coords` off, so it trails as they walk. A whole good village can glow at once (thirty or more), so under about 10 particles and no lights.
- **Villager clips (proposal, WI-06):** a `hopeful` idle (standing straighter, face up, hands open a little) and a `despair` walk and idle (shoulders down, head hung, a shuffle) would replace the game's tilting; say so here if you add them to `villager.glb` and they will be wired in, with the hopeful idle used above 65% hope and the despairing clips above 60% despair.
- **Shrine (proposal, WI-20):** a mesh in `shrine.glb` named `sun_glow` (the gold sun disc, or a lamp in the doorway), with an emissive material, would let the game brighten and dim the shrine itself with hope instead of only lighting it from outside; say so here if you add it.
- **Proposals welcome:** anything that makes a hopeful village look smugly well kept and a despairing one let go (washing lines, flowers at doors, swept paths against litter and broken pots) could be scattered by the game round houses by mood; propose a slot here.
- **Everything must work on the Compatibility renderer.**

### WI-41 · Curses
- **Status:** done (three outlined curse glyphs and an inward-falling cast ring)
- **Asked for by Magpie (2026-12-11):** curses (Barrenness, Ill Luck, Madness), the design left to Claude (design, "Curses"; bible log). Each needs a mark over the cursed, a cast effect and a sound (WI-26 rows `curse_barren`, `curse_ill_luck`, `curse_madness`). Bible colours: Barrenness `#9E8C66`, Ill Luck `#8CB359`, Madness `#B859FF`.
- **What the game already does** (no art needed for these): the mad running about and trembling, the falls (a puff of dust), the light of the cast, the curse menu.
- **Slots** (all optional; each has a placeholder):
  - `assets/textures/fx/curse_barren.png`, `curse_ill_luck.png`, `curse_madness.png`: the marks.
  - `assets/effects/curse_mark.tscn`: a curse being laid.
- **The marks (`curse_<name>.png`):** 128 × 128, white (or greyscale) on transparent, the glyph filling about three quarters of the square. The game tints each with its bible colour, pulses it and floats it as a billboard: about 1.3 m across, 2.7 m up over a villager, and 4 m across, 7 m up over a house or field. So paint flat and bold, readable small: thick strokes, no fine detail, with a dark outline round the white (the tint multiplies, so dark stays dark) so it reads on grass, earth and roofs alike. Crude and hand-scratched, like the sigil (WI-39). Barrenness: a seed husk split open and empty; Ill Luck: a ring with a crack through it; Madness: a spiral winding in. Don't use real-world symbols of bad luck or the occult (bible).
- **The laying (`curse_mark.tscn`):** a one-shot, about 2 seconds, origin on the ground at the hand. Dark motes drawn in from a ring and sinking into the ground, with a faint glow of the curse's colour. One scene serves all three: the game scales it by the curse's reach divided by 6 (Barrenness reaches 18 m, so 3×; the others 6 m, so 1×) and adds its own coloured light, so build it in a neutral dark colour, or say here if each curse should have its own scene (`curse_mark_barren.tscn` and so on). Under about 80 particles. The game frees it after 2.2 seconds.
- **Proposals welcome:** a withered look for a barren field's crops (a `Crops_withered` child in `field.glb` the game can swap in), a madness clip for the villager (WI-06: arms flailing, head jerking, a loping run) to replace the borrowed running, and a stumble clip for Ill Luck's falls. Say so here and they will be wired in.
- **Everything must work on the Compatibility renderer.**

### WI-42 · Prophets
- **Status:** done (two mantles and staves, 14 m sermon rings and anointing light)
- **Asked for by Magpie (2026-12-11):** prophets, the design left to Claude (design, "Prophets"; bible log and palette). The player anoints a follower (ceremony menu) who walks between pulpits preaching fear; the good god answers with a prophet of hope. Each needs regalia, a preaching aura and an anointing effect, plus sounds (WI-26 rows `anoint`, `sermon_loop`, `homily_loop`). Bible colours: the god's red `#F2334D`, the prophet's mantle `#5C0F17`; the good god's gold `#FFD161`, the good prophet's mantle `#F2EDDB`.
- **What the game already does** (no art needed for these): the walking between pulpits, the preaching (the effects on fear, hope and prayer), the anointing's light, the HUD and feed lines.
- **Slots** (all optional; each has a placeholder in `Effects`):
  - `assets/models/villagers/prophet_regalia.glb`: the evil prophet's staff and mantle.
  - `assets/models/villagers/prophet_regalia_good.glb`: the good prophet's.
  - `assets/effects/preach_aura.tscn` and `assets/effects/preach_aura_good.tscn`: the sermon made visible.
  - `assets/effects/anoint.tscn`: a prophet anointed.
- **The regalia (`prophet_regalia.glb`, `prophet_regalia_good.glb`):** a staff and a mantle in one scene, parented to the villager's model (WI-06), origin at the villager's feet, facing −Z, so a model 1.8 m tall wears it. The staff stands in the right hand (about x = +0.42 m, z = −0.1 m), about 2.4 m tall, so it rises well over the head: the staff's head is what the player sees from above. Evil: crooked near-black wood, a crown of thorns round an eye glowing in the god's red (emissive), the mantle a dried-blood red, ragged at the hem, perhaps a string of teeth or small bones. Good: pale, smooth wood topped with a gold sun disc (emissive) like the shrine's (WI-20), the mantle bleached white and pressed, neat to the point of smugness. If the staff should be rigged to the hand bone rather than placed, say so here and add a `staff` bone attachment; the game currently places it and does not animate it. Under about 1,500 triangles each.
- **The aura (`preach_aura.tscn`, `preach_aura_good.tscn`):** looping while the prophet preaches, origin at the prophet's feet (the game lifts it 0.15 m). The game starts and stops it by setting `emitting` on every particle node in it, so build it to start either way. It should show the reach of the sermon: rings rippling out along the ground to the edge of earshot (14 m radius) every couple of seconds and fading as they go, and motes rising about the preacher. Evil: the god's red, ragged, a little like smoke; good: soft gold, tidy, concentric. `CPUParticles3D` with `local_coords` off, so the rings stay where they were spoken as the prophet walks. Under about 150 particles; there are at most two at once. No lights.
- **The anointing (`anoint.tscn`):** a one-shot, about 2 seconds, origin on the ground at the villager's feet: a column of light (the god's red, or gold for the good god, chosen by the game's own light; build the scene in a neutral warm white or make two scenes and say so) pouring down on them and motes rising round them. The game adds its own light and frees it after 2.5 seconds. Under about 100 particles.
- **Villager clip (proposal, WI-06):** a `preach` clip (arms raised, the free hand jabbing at the crowd, the head turning; about 2 s, looping) would replace the idle the prophet uses at the pulpit; say so here if you add it to `villager.glb` and it will be wired in.
- **Everything must work on the Compatibility renderer.**

### WI-43 · The Avatar
- **Status:** done (rigged basalt Avatar with six clips and three flipbook effects); replaced by the WI-86 rebuild for review
- **Asked for by Magpie (2026-12-11):** an Avatar great miracle, the design left to Claude (design, "Miracles", Avatar; bible log and palette). The god's own body, built of banked souls, climbs out of the ground, hunts the good god's people for 70 seconds, stamping them flat, then burns away from the head down. Needs a full model and rig, rise, stamp and dissolve effects, and four sounds (WI-26 rows `avatar_rise`, `avatar_stomp`, `avatar_roar`, `avatar_dissolve`). Bible colours: the Avatar row (black stone `#121012`, veins of the god's red `#F2334D`, a rim of souls `#DBCCFF`).
- **What the game already does** (no art needed for these): the body's look (`shaders/avatar.gdshader`: veins, rim and the ragged burning edge of the dissolve, all drawn over the model), climbing out (the game raises the whole body out of the ground over five seconds), the walking and hunting, the camera shake, the dust where each foot falls, the rot on the ground, the wrecked buildings and thrown villagers. Without the model the game uses the villager (WI-06) eight times its size.
- **Slots** (all optional; each has a placeholder):
  - `assets/models/miracles/avatar.glb`: the body, rigged and animated. The most important of the four.
  - `assets/effects/avatar_rise.tscn`: the ground opening and souls pouring in.
  - `assets/effects/avatar_stomp.tscn`: a foot coming down.
  - `assets/effects/avatar_dissolve.tscn`: the body coming apart.
- **The body (`avatar.glb`):**
  - **Shape:** the god's idea of a mortal, wrong: one of the island's people grown to about **14 m**, gaunt and stooped, arms too long (the hands nearly reach the knees and look like the god hand, WI-01: clawed, with the same menace and comedy), a head that is mostly a dark hollow with two points of red. Made of plates of black basalt with deep cracks between them where the glow shows. No clothes, no recognisable face, nothing borrowed from a real deity or another game's titan. It must read from the high camera as a walking giant, not a statue.
  - **Spec:** origin at the feet, facing −Z, Y up, 1 unit = 1 m, about 14 m tall (the game reads its height from the model). Collision isn't needed.
  - **Materials:** the game draws every surface with its own avatar shader, keeping only the albedo texture (it adds the veins, the rim and the dissolve itself). So model the plates and cracks in the shape, paint the albedo dark and flat (basalt, mid-dark values), and don't rely on normal, roughness or emission maps. If the veins should follow the model's own cracks instead of the shader's pattern, add a greyscale `avatar_veins.png` (white in the cracks) and say so here, and it will be wired in.
  - **Animations** in an `AnimationPlayer` (the game plays them by these names): `rise` (clawing up out of the ground, about 5 s; the game lifts the body as it plays), `idle` (looming, breathing slowly; looping), `walk` (a heavy, lurching stride; looping, made for **3.2 m/s**, about one step every 1.1 s), `stomp` (a stamp with the right foot coming down 0.6 s in, about 1.3 s; the game kills at the foot 3 m in front of the origin), `roar` (head thrown back, arms out, about 2.5 s). A `dissolve` clip (sagging, falling to its knees as it burns away, about 4 s) is welcome; the game will play it if it is there.
  - **Budget:** one at a time: up to about 40,000 triangles and a 4096² albedo.
- **The rising (`avatar_rise.tscn`):** a one-shot, about 5 seconds, origin on the ground where the god cast it. The ground splitting in a ring about 5 m round with the god's red showing through, rocks and dust thrown up, and souls (pale violet-white, WI-35) dragged in from all round (20 m out) into the hole. The game adds its own red light and frees it after about 8 seconds. Under about 200 particles.
- **The stamp (`avatar_stomp.tscn`):** a one-shot, about 1.5 seconds, origin on the ground where the foot came down. A ring of dust and grit blown out along the ground to about 7 m, clods thrown up, a faint red flash of the veins. Every couple of seconds while it hunts, so under about 60 particles. The game also plays the earthquake's dust (WI-37) there and frees it after 2 seconds.
- **The coming apart (`avatar_dissolve.tscn`):** one-shot, about 4 seconds, origin at the Avatar's feet; it is 14 m tall. Ash and embers falling off it from the head down as the shader burns it away, and its souls rising off it and away, freed (pale violet-white, a little relieved). The game stops it by setting `emitting` off on every particle node, and frees it 3.5 seconds after that. Under about 200 particles.
- **Everything must work on the Compatibility renderer.**

### WI-44 · Miracle icons and the belief gauge
- **Status:** done (17 coloured miracle glyphs at the runtime paths)
- **Asked for by Magpie (2026-12-11):** a gauge for belief and souls, icons for the miracles and an overhaul of the long miracle bar (design, "Controls"; bible log). The bar is now a row of round badges, each holding an icon, its key and its price, led by a red vessel of belief and an orb of banked souls. Every icon has a procedural placeholder (`scripts/ui/miracle_icons.gd`); the gauge is drawn in code (`scripts/ui/belief_gauge.gd`).
- **Slots:** `assets/ui/miracles/<name>.png`, one per miracle: `fireball.png`, `lightning.png`, `rain.png`, `storm.png`, `wind.png`, `heatwave.png`, `pestilence.png`, `raise_the_dead.png`, `hellfire.png`, `open_the_graves.png`, `bloodlust.png`, `fog.png`, `cold_snap.png`, `soul_host.png`, `earthquake.png`, `volcano.png`, `avatar.png`, `raise_an_island.png`, `the_drowning.png`. Each replaces its placeholder on its own, so they can arrive one at a time.
- **Spec:**
  - 128 × 128 PNG, transparent background, the glyph filling about 80% of the square, centred.
  - Drawn **in full colour**, in the miracle's own colour (the placeholders show it: the bar's badge edge is the same colour), with a dark outline so it reads on the badge. The game doesn't tint it; it dims it when the miracle can't be paid for.
  - The game draws it about **38 px** across (down to about 21 px in a narrow window) on a near-black round badge, with the key in the bottom-right corner, so keep it flat and bold: thick shapes, two or three values, no fine detail, nothing important in the bottom-right corner.
  - Crude and hand-scratched, like the sigil (WI-39) and the curse marks (WI-41): one family with them. No real-world religious or occult symbols, and nothing that looks like another game's spell icons.
- **What each one shows** (the placeholder's idea; better ideas welcome):
  - Fireball: a ball of flame.
  - Lightning: a jagged bolt.
  - Rain: a cloud and falling drops.
  - Storm: a dark cloud with a bolt.
  - Wind: streaming lines.
  - Heatwave: a sun with wavering rays.
  - Pestilence: blobs of miasma.
  - Raise the Dead: a hand clawing out of the ground.
  - Hellfire: burning stones falling.
  - Open the Graves: a grave mound split open, with its stake.
  - Bloodlust: a spear dripping red.
  - Fog: low bands of mist.
  - Cold Snap: a snowflake or ice crystal of the island's own shape.
  - Soul Host: three shades.
  - Earthquake: the ground cracked open.
  - Volcano: a cone with a plume.
  - Avatar: the long-armed giant, black and red.
- **The gauge (proposal, optional):** the vessel is a round red flask that fills with a wavering level, and the souls are a dark orb ringed with pale motes. If you want to paint them, propose slots here (for example `assets/ui/belief_vessel.png` and `assets/ui/soul_orb.png`, each a frame drawn over the code's fill), and they will be wired in. Bible colours: the god's red `#F2334D`, souls `#DBCCFF`.
- **Curse and ceremony menus (proposal):** the curse menu (V) and the ceremony menu (C) are still text. If icons there would help, propose `assets/ui/curses/<name>.png` and `assets/ui/ceremonies/<name>.png` on the same spec, and they will be wired in.

### WI-45 · Roofs that fall in
- **Status:** done (six detachable roofs, closed wall ledges and furnished interiors)
- **Asked for by Magpie (2026-12-11):** roofs that burn and fall in (design, "Buildings that break"). A building whose model has a separate roof loses it when fire or blows have taken enough of it: the game sinks the roof into the walls, hides it and throws out reed debris and dust; the walls stay standing, open to the sky, until the building is mended whole. The hut (WI-33) already works this way.
- **What's needed** (each optional; without it the building just can't lose its roof):
  - **Separate roofs on the other buildings:** a mesh (or a node holding the roof's meshes) named `roof` in `nursery.glb`, `barracks.glb`, `pest_house.glb`, `storehouse.glb`, `temple.glb` and `shrine.glb`, like the hut's. Everything that belongs to the roof (thatch, ribs, a smoke hole, the temple's spires if they would fall with it) goes under it; what is left must read as roofless walls from above, so close the tops of the walls (a ledge of clay or stone) rather than leaving them paper-thin.
  - **The inside:** with the roof gone the player looks straight down into the building. A floor with a few things on it (a hearth, sleeping mats, a pot, the storehouse's sacks) would read far better than the dark box seen today. Put them in the model under a node named `interior`; the game leaves it alone.
  - **Fallen-roof debris (proposal):** a model of the roof's wreckage, charred reed and broken ribs in a heap about the building's size, at `assets/models/props/roof_wreck.glb` (origin on the floor in the centre, built for the hut's 6 × 5 m; the game would scale it to other footprints). The game would leave it inside the walls until the building is mended. Say so here and it will be wired in; until then the game throws out procedural reed pieces.
- **Keep to standard PBR materials** so the damage shader works on the walls.

### WI-46 · Woodcutter's camp and quarry
- **Status:** done (log yard with a removable shed roof and a stepped quarry with a sledge)
- **Asked for by Magpie (2026-12-11):** work buildings that make gathering a choice about where to build (design, "Economy and city-building", Work buildings; bible log). Both have procedural placeholders in code (`LumberCamp.make_visual`, `Quarry.make_visual`).
- **Slots:** `assets/models/buildings/lumber_camp.glb`, `assets/models/buildings/quarry.glb`.
- **Woodcutter's camp (`lumber_camp.glb`):**
  - What: an open lean-to of bark posts under a sloping reed roof, a long pile of logs with cut ends showing, a chopping block with an axe in it, a heap of chips and bark, maybe a sawhorse or a drying rack of poles. Busy, rough and practical, by the forest. The village's materials: bark posts, undyed fibre lashings, reed, a cobalt water jar.
  - Footprint 6 × 5 m (long side along X), about 3 m tall, open side (the front) on +Z, origin at ground level in the centre, facing −Z.
  - The collision is a 6 × 3 × 5 m box. Woodcutters drop their loads on whichever side they come from, about 0.8 m outside the footprint, so keep the edges clear of anything that should not be stood in.
  - Keep the lean-to's roof a separate mesh or node named `roof` (like the hut, WI-33): it can fall in (WI-45).
  - It burns and breaks like the hut: standard PBR materials only.
  - From the high camera it must read as a woodcutter's place, not a home or a store: the log pile is what should show.
- **Quarry (`quarry.glb`):**
  - What: a rock face cut back into the ground in rough steps and ledges along the back (−Z), with loose spoil at its foot, stacked cut blocks at the front, a wooden sledge for dragging them and a three-legged pole hoist with a rope. Grey island rock, scarred with tool marks, red earth trodden round it.
  - Footprint 8 × 8 m, origin at ground level in the centre, facing −Z, the face up to about 3.2 m tall.
  - The face's solid part is a 7.2 × 3.2 × 2 m box along the back edge (centre 3 m behind the origin). The rest of the yard is walked through. Quarriers stand about 0.8 m in front of the face, spread across its width, and drop their stone by the blocks at the front (+Z edge), so keep both clear.
  - It doesn't burn but can be smashed: standard PBR materials only.
  - **Proposal welcome:** the game could show the quarry getting deeper as it is worked. If you model it in stages (`stage_0`, `stage_1`, `stage_2` sibling nodes, shallow to deep), say so here and the game will swap them as stone is taken.
- **Budget:** see the bible (small building row).

### WI-47 · Goats and the goat pen
- **Status:** done (2,354-triangle tintable island goat with six clips and a bark-rail pen)
- **Asked for by Magpie (2026-12-11):** animals to eat, frighten, sacrifice, stampede and spread plague through, the design left to Claude (design, "Animals"; bible log). Goats run wild in herds and live in the village's pens. Both have procedural placeholders in code (`Goat._build_visual`, `GoatPen.make_visual`). Sounds are WI-26 rows `bleat` and `stampede`.
- **Slots:** `assets/models/animals/goat.glb`, `assets/models/buildings/goat_pen.glb`.
- **The goat (`goat.glb`):**
  - What: a lean, rangy island goat, more wild than farmyard: a long face, a beard, swept-back horns, a short upturned tail, a rough coat. It must read as a goat from the high camera at 40 to 60 m, where it is a few pixels long, so the silhouette (horns, beard, tail up) matters more than detail.
  - Size: about 0.8 m to the top of the back, 1.1 m nose to tail, origin at the feet, facing −Z. The collision is a 0.45 × 0.8 × 1.1 m box. Kids use the same model scaled to 60%.
  - Coats: the game picks one of four per goat (bible: dark brown, grey, black and cream). Either paint the albedo near white and keep the coat a separate material named `coat` the game can tint, or say here which coats the model carries and they will be used as variants (`variant_0` to `variant_3` sibling nodes). A sick goat is tinted towards the sickness colour, so keep `coat` a standard material.
  - **Animations** in an `AnimationPlayer`, played by these names: `idle` (standing, looking about; looping), `graze` (head down, tearing at the grass; looping), `walk` (made for about 1.1 m/s; looping), `run` (a bounding gallop for 5 to 7.5 m/s; looping), `held` (kicking and wriggling in the god's hand; looping), `dead` (lying on its side; may end on a held pose).
  - **Budget:** under about 2,500 triangles. Dozens can be on screen.
- **The pen (`goat_pen.glb`):**
  - What: a fenced yard of bark posts and rails, a gate gap on the +Z side, a hollowed-log trough and a heap of cut fodder, maybe a scrap of reed shade in one corner. Trodden red earth inside. Rough and practical.
  - Footprint 10 × 8 m (long side along X), origin at ground level in the centre, facing −Z. The fence stands on the footprint's edge; goats wander up to 1 m inside it, so keep the yard clear. Nobody needs to walk through the gate; it's for the look.
  - It doesn't burn and isn't damaged yet; standard PBR materials anyway.
  - Budget: see the bible (small building row).
- **Proposal welcome:** another beast or two on the same rules (a bush pig in the woods, a flightless bird on the shore) would only need a model like the goat's and a line in the design. Say so here.

### WI-48 · The good god's hand
- **Status:** done (right hand with a 2048² sculpt bake and a one-second spread verified in Godot)
- **Asked for by Magpie (2026-12-11):** a visible enemy god hand when the good god performs miracles (design, "Rival good gods", The good god's hand; bible log and palette row "Good hand"). The game has a procedural placeholder (`GoodHand._build_placeholder`): a plump pale hand, a gold ring and a white sleeve rising into the sky.
- **Slot:** `assets/models/hand/good_hand.glb`
- **What:** the good god's own hand, the evil hand's opposite. A **right** hand: soft, pale, plump and manicured (short rounded nails, no claws), a gold ring on the ring finger, and a pressed white sleeve with a gold hem at the wrist that rises back up and out of frame (it should look like it comes from somewhere above the sky, so let the sleeve run long, 5 m or more, and widen). Smug, saccharine, fussy; never menacing, never majestic. Bible colours: the "Good hand" row (skin `#EDD1B8`, sleeve `#F2EDDB`, gold `#FFD161`).
- **Orientation:** palm down, fingers pointing along −Z, thumb on **−X**, sleeve rising back and up towards +Z (steeply: about 60° above the horizontal). Origin at the centre of the palm.
- **Size:** about the god hand's size (WI-01): palm about 1.7 m wide, about 4.5 m from wrist to fingertip, plus the sleeve. The game shows the artist's model at scale 1 (the placeholder is shown 1.5× larger to read from the camera; if the model needs that too, say so here).
- **Rig and animation:** an `AnimationPlayer` with an animation named `spread`: at 0 s the hand is relaxed and loosely closed, at 1 s the fingers are spread wide in a benediction over whatever is below. The game scrubs it (like WI-01's `curl`) as the hand comes down, works and rises. A `recoil` clip (shaking the fingers after being slapped, about 0.5 s) is welcome; say so here and it will be wired in.
- **How the game uses it:** it hovers about 5.5 m over the place where its god works a miracle, comes down from 45 m in 0.7 s and rises back in 0.8 s, and is hidden the rest of the time. When the player slaps it, the game spins it as it flies up. Up to three good gods' hands can be in the sky (one per good village).
- **Materials:** standard PBR; a faint emission on the gold is welcome.
- **Budget:** see the bible (god hand row).

### WI-49 · Archers and the archery range
- **Status:** done (three archery butts, a removable shade roof, and rigged bow and torch)
- **Asked for by Magpie (2026-12-11):** more soldier types and more buildings (design, "Spending people", Archers; bible log). Archers train at an archery range, practise on its butts and shoot arrows at raiders and rivals. Everything has a procedural placeholder (`ArcheryRange.make_visual`, `VillagerModel._make_bow`, `Arrow._make_visual`). The sound is the WI-26 row `bow`.
- **Slot:** `assets/models/buildings/archery_range.glb`
- **The range (`archery_range.glb`):**
  - What: a strip of trodden red earth with three straw butts along the back (−Z), each a fat drum of bound straw with painted rings (ochre and the god's red), a white clay shooting line along the front (+Z), and a small reed shade on bark posts at one end (+X) with a rack of bows and a jar of arrows. Martial and a little ridiculous, like the barracks (WI-22).
  - Footprint 10 × 7 m (long side along X), origin at ground level in the centre, facing −Z. The butts stand at x = −2.8, 0, +2.8 m, z = −2.7 m, their centres 1.1 m up. Archers stand in a row 1.6 m in front of the +Z edge, so keep that clear.
  - The collision is the footprint, 2.6 m tall. Keep the shade's roof a separate mesh or node named `roof` (it can fall in, WI-45). It burns and breaks: standard PBR materials only.
  - Budget: see the bible (small building row).
- **Villager (WI-06), two new meshes:** a `bow` mesh rigged to the left hand (a plain self bow about 1.3 m long, dark wood with a fibre string) shown on archers, and a `torch` mesh rigged to the right hand (a bound reed torch about 0.8 m long, its head blackened) for the coming torchbearers (design step 46). The game hides both by default and shows one in place of the spear. A `shoot` clip (drawing over about 2 s and loosing at the end, looping) is welcome; say so here and it will replace `strike` for archers.
- **The arrow (proposal):** the placeholder is a dark shaft with a pale flight, drawn about 1.3 m long so it reads from the high camera. If you want to model it, propose `assets/models/villagers/arrow.glb` here (origin at its middle, pointing along −Z) and it will be wired in.

### WI-50 · The brazier
- **Status:** done (clay coal bowl on a basalt plinth and six practice stakes)
- **Asked for by Magpie (2026-12-11):** more soldier types and more buildings (design, "Spending people", Torchbearers; bible log). The brazier trains torchbearers, the evil god's own arsonists. It has a procedural placeholder (`Brazier.make_visual`). The torch the torchbearers carry is the `torch` mesh in WI-49.
- **Slot:** `assets/models/buildings/brazier.glb`
- **What:** a great fat clay bowl on a squat basalt plinth, blackened at the lip, full of glowing coals, about 2.2 m across and 1.5 m up to the rim, on a disc of scorched earth 5 m across. Round it a ring of six crooked, charred practice stakes about 2.2 m from the centre, some with scraps of burnt cloth. The god's red (`#F2334D`) somewhere, perhaps handprints on the bowl. Menacing and a little festive, like a party nobody was invited to.
- **Spec:** footprint 5 × 5 m, origin at ground level in the centre, facing −Z. The solid part is a 2.4 × 2.2 × 2.4 m box in the middle. Torchbearers stand in a ring 2.6 m from the centre, so keep that ring clear. The game adds its own flames (the fire effect, WI-12) 1.55 m up over the bowl, about 1.2 m across, and a fire loop. Paint the coals emissive. It doesn't burn but can be knocked flat: standard PBR materials only.
- **Budget:** see the bible (small building row).

### WI-51 · Grass
- **Status:** done (32-triangle outward fan, 45.8% blade coverage, compared against the procedural tuft at 52 and 84 m. Coverage fades continuously with distance and new patches fade in over 0.55 s; Claude kept the game's per-tuft thinning and fade from the eye, and grows new patches in over 0.55 s from the patch's build time in the tuft's `INSTANCE_CUSTOM.a`)
- **Review from the gameplay camera (2026-12-11):** from the usual camera (about 50° down, 50 to 85 m away) the new tuft reads as sparse dark speckle on the grass rather than the dense carpet the placeholder fan gave. The atlas covers only about a fifth of its area, and the five upright cards are seen nearly edge-on from above, so most of each tuft vanishes past the alpha cut at a distance. The shader now keeps alpha up in the lower mip levels, which helps a little. Asked for: more blade coverage seen **from above**. Fan the cards outward (blades bent out at 30° to 60° from vertical rather than standing up), widen the clump to 0.6 to 0.7 m, fill the atlas to 40% to 50% alpha coverage with thicker blades near the base, and keep mid-grey values (the game multiplies by the terrain's grass colour). Check it in a screenshot at 52 m and 84 m (`tools/screenshot.gd`, "Running the project") against the procedural tuft (move `grass_tuft.glb` aside to see it).
- **Asked for by Magpie (2026-12-11):** grass to raise the graphics towards the best PC games of 2000 to 2005 (design, "The island's look"; bible, "Fidelity and budgets"). The game draws tens of thousands of tufts over the green ground with its own shader (`shaders/grass.gdshader`), placing, tinting, swaying and fading them itself. The placeholder is a fan of seven flat, bent blades (`Grass.tuft_mesh`).
- **Slots** (both optional):
  - `assets/models/props/grass_tuft.glb`: one tuft. The game takes the first mesh in it.
  - `assets/textures/terrain/grass_blades.png`: a blade texture for the tuft, RGBA. Alpha below half cuts the blade away (alpha scissor), so the tuft can be a few crossed cards with painted blades rather than modelled ones.
- **The tuft:** a clump of island grass about 0.5 m tall and 0.5 m across, origin at the base in the centre, Y up. Coarse, wiry savanna grass rather than lawn: a few longer seed stalks are welcome. It must stay short enough that a villager's legs show above it. The game scales it from about 0.6 to 1.5 and turns it at random.
  - **UVs:** V runs from **1 at the base to 0 at the tips** (the shader sways the tuft by how far up a vertex is, and shades the base darker), U across each blade or card.
  - **Colour:** paint the texture (if any) in mid greys with a little variation; the game multiplies it by the ground's own grass colour, varied per tuft, so it matches the terrain textures (WI-04) wherever it stands. Without a texture the game colours it from the base and tip colours alone.
  - **Normals:** the game lights every tuft as if it faced straight up (like the ground beneath), so normals don't matter.
- **Budget:** under about 64 triangles per tuft (tens of thousands are drawn at once); the texture 512² to 1024².
- **Proposals welcome:** flowering tufts, reeds for the shore or a dry yellow grass for the high tops would only need a second tuft slot and a line in the design. Say so here.

### WI-52 · The hand's pointer
- **Status:** done (ground ring with active shader hook and world-space animated sparks)
- **Asked for by Magpie (2026-12-11):** make it more obvious where the evil hand is pointing, with a sparkling mark on the ground beneath it (design, "Controls"; bible log). The game has a procedural placeholder (`Effects.hand_pointer`): a crooked, turning ring of the god's red drawn by `shaders/hand_pointer.gdshader`, glints chasing round it, an ember at its heart, and sparks rising off it.
- **Slot:** `assets/effects/hand_pointer.tscn` (optional; it replaces the whole placeholder).
- **What:** looping, built at 1 m scale with the origin on the ground at the pointer, Y up along the ground's normal (the game lays it flat on slopes). The ring should be about 2 m across at scale 1; the game scales it with the zoom (about 0.35 to 10). It must read on grass, red earth, sand, rock and the sea, by day and night, without hiding what it points at: keep the middle mostly clear. The god's red (`#F2334D`) with warm, hot glints. Draw it over everything (no depth test, as the placeholder's shader does) and turn fog off on it, or grass hides it and fog greys it.
- **Hooks:** if the scene holds a `MeshInstance3D` named `Ring` with a `ShaderMaterial` that has an `active` parameter (0 to 1), the game sets it: 1 over something the hand can grab and while it holds something. If it holds a `CPUParticles3D` named `Sparks`, the game doubles its `speed_scale` at full `active`. Use `local_coords` off, so sparks trail as the hand moves.
- **Budget:** one at a time, under about 40 particles, no lights. It must work on the Compatibility renderer.

### WI-53 · Granary
- **Status:** done (two raised bins, ladders, hatch shutters, grain and detachable roofs)
- **Asked for by Magpie (2026-12-11):** a granary to increase crop yields (design, "Economy and city-building", The granary; bible log). Fields of the village within 40 m of one yield 1.4 times as much. It has a procedural placeholder (`Granary.make_visual`).
- **Slot:** `assets/models/buildings/granary.glb`
- **What:** two (or three) round clay grain bins raised about 0.8 m off the ground on squat stone legs or a basalt platform, out of reach of rats and damp, each under a pointed reed roof, with a small hatch high on the bin and a notched-log ladder up to it, and a little spilled grain and a basket at the foot. The village's red clay with whitewashed bands or handprints, reed, bark posts. From the high camera it must read as a granary, not a house: the round bins and pointed roofs carry it.
- **Spec:** footprint 6 × 6 m, origin at ground level in the centre, facing −Z, about 5.2 m to the top of the tallest roof. The collision is a 5.4 × 5.2 × 5.4 m box. Keep the roofs under a node named `roof` (they can fall in, WI-45). It burns and breaks: standard PBR materials only.
- **Budget:** see the bible (small building row).

### WI-54 · Morgue
- **Status:** done (windowless clay room, shaded work slab and wrapped figure)
- **Asked for by Magpie (2026-12-11):** a morgue where morticians sew Abominations together out of human and animal parts (design, "Spending people", The morgue; bible log and palette). It has a procedural placeholder (`Morgue.make_visual`). The sound at the slab is the WI-26 row `stitch`.
- **Slot:** `assets/models/buildings/morgue.glb`
- **What:** a low, windowless clay house with a dark, steep reed roof and a narrow dark doorway, and in front of it an awning of reed on four bark posts over a waist-high stone slab, stained, with a body wrapped in a mat on it. Goat skulls on the awning's posts; a rack of hooks, bone needles and coils of fibre thread against the wall; a basket of something better not looked into. The village's red clay, dark stone and reed, kept shabby and quiet: a place people walk round. From the high camera it must read as something other than a house: the awning, the slab and the pale skulls carry it.
- **Spec:** footprint 8 × 6 m (long side along X), origin at ground level in the centre, facing −Z, about 4.2 m to the ridge. The house's solid part is an 8 × 4 × 4.4 m box at the back (centre 0.8 m behind the origin); the awning's yard in front (+Z, from 1.4 to 3 m) is open. The slab's centre is 3.6 m in front of the origin; morticians stand 1.3 m either side of it and carry bodies to its front end, so keep those clear. Keep the roof (and the awning, if it should fall with it) under a node named `roof` (WI-45). It burns and breaks: standard PBR materials only.
- **Mortician (WI-06):** the villager's job colour (bible: mortician) and the carried body (a wrapped bundle about 1.7 m long held overhead like a log) are placeholders in code. A modelled wrapped body at `assets/models/props/body_bundle.glb` (origin at its middle, lying along X) would replace the bundle; say so here and it will be wired in.
- **Budget:** see the bible (small building row).

### WI-55 · Abomination
- **Status:** done (rigged two-bodied Abomination with six clips)
- **Asked for by Magpie (2026-12-11):** abominations sewn together out of animal and human parts, sent to terrorise the good villagers (design, "Spending people", The morgue; bible log and palette row "Abomination"). The game has a procedural placeholder (`Abomination._build_visual`): a hunched, lopsided block figure with a goat's skull. Its roar is the WI-26 row `abomination_roar`.
- **Slot:** `assets/models/monsters/abomination.glb`
- **What:** two dead people and a goat sewn into one thing that walks. About 2.4 m tall, hunched and lopsided: a broad torso of patched grey-violet flesh with a second back humped on one shoulder, crossed with black stitching; a bleached goat's skull for a head, set crooked on a man's neck; one human arm too long (its hand nearly reaches the knee) and a goat's foreleg for the other, hoof and all; one man's leg and one goat's hind leg, bent backwards, so it limps. A rag of barkcloth round the middle. It should read from the high camera as a figure that is plainly wrong, a little taller than a villager, without gore: no exposed organs, no blood beyond dark stains at the seams. Grim and a little pathetic, not heroic; nothing borrowed from a famous patchwork monster.
- **Spec:** origin at the feet, facing −Z, Y up, 1 unit = 1 m. The collision is a capsule 0.55 m in radius and 2.4 m tall; the hand holds it 2 m above its origin.
- **Animations** in an `AnimationPlayer`, played by these names: `idle` (swaying, the skull twitching; looping), `walk` (a lurching limp made for about 3.2 m/s, the goat leg taking a short quick step; looping), `strike` (a swing of the long arm, landing 0.3 s in, about 0.8 s), `roar` (skull thrown back, arms out, about 1.5 s), `held` (flailing in the god's hand; looping), `collapse` (coming apart at the seams into a heap, about 1.5 s, ending on the heap).
- **Materials:** standard PBR; the stitching can be in the albedo or modelled.
- **Budget:** under about 6,000 triangles; at most three per village are on screen.
- **Proposals welcome:** a `heap` model it leaves behind, or a one-shot effect for it falling apart (`assets/effects/abomination_collapse.tscn`), or a few variants (different parts sewn on) as `variant_0`… sibling nodes. Say so here and they will be wired in.

### WI-56 · Fidelity upgrade of the finished art
- **Status:** art pass delivered for visual review. [Village comparisons, roofs and material sheets](docs/art/WI-78/README.md). The existing gameplay slots, clips and roof hooks are retained. Magpie has final visual sign-off.
- **Gameplay review actions (2026-12-13, Claude):** the game now does the parts of the [WI-56 gameplay review](docs/art/WI-78/README.md#wi-56-gameplay-review-and-handoff) that are code: a new village starts with paler, ragged-edged paths worn from the store to every door, the well and the field; an occupied hut's lamp throws a wider, brighter pool (range 9 m) over its door and the people by it; a cool rim light from behind and above picks out the hand at night, touching nothing else; the pointer ring dims by up to two thirds after dark; and painted cloth is no longer multiplied down by the bible's cloth colour, so villagers read pale against red earth. Delivered for review by Sol/Astra in the [village and motion pass](docs/art/WI-90/README.md). Path edges and clumps are wired into the starting village, and the three character rigs play startled on fright. The original requests follow.
  1. Low basalt edging and grouped vegetation (a clump of shrubs and tall grass, a few flat stones) to define the yard without blocking routes. Propose slots `assets/models/props/path_edge.glb` (a run of low stones about 2 m long, origin at its middle, along X) and `assets/models/props/yard_clump.glb` (about 1.5 m across, origin at the base): the game will scatter them along the edges of worn paths and between buildings.
  2. A `startled` clip in `villager.glb` and `champion.glb` (WI-06): a jump back, arms up, about 0.8 s, played when something lands or burns near them. Working clips that differ by job from above (hoe swung high, a load carried two-handed) would help more than face detail.
  3. A matched day and night capture pair at 60 m of the starting village, as the review's first check asks, once the items above land.
- **Production rebuild:** the [asset plates and playable camera captures](docs/art/fidelity_2004/README.md#island-production-rebuild) cover the new architecture, terrain, vegetation, maritime art and WI-76 bodies. The latest visual review is linked above.
- **Rework batch (Sol/Astra, merged 2026-12-12):** worn thatch, earthen walls, fitted civic roofs, open entrances, seasonal millet, tree boughs, soil, combustion flipbooks, village wares and a rigged courtyard resident. Character and hand fidelity remain open (WI-76). [Gameplay captures](docs/art/fidelity_2004/README.md).
- **Close-up review (2026-12-12, Claude):** the hand, villager and champion rebuilds were exported broken (WI-76) and are back on stand-ins. Every other WI-56 model was checked from two sides at close range and renders whole.
- **Gameplay camera review (2026-12-11, Claude):** merged into `main` and checked from the game's camera at 18, 52 and 84 m. Huts, temple, buildings, trees, terrain (with its AO maps), villagers and the hand read well and hold the approved frames' palette. One regression: the grass (WI-51, reopened above). The camera-review CI workflow on `art/wi56-camera-review` was not merged; screenshots are taken locally with `tools/screenshot.gd`.
- **Asked for by Magpie (2026-12-11):** aim the art at the best PC games of 2003 and 2004, "so much improved over what we have right now" (bible, "Fidelity and budgets"; the general specs above). The finished items were made for the earlier, faceted target, so each is rebuilt to the new one at its existing slot. Slots, origins, sizes, node names, hooks and clip names stay exactly as their items specify, so the game picks up each replacement with no code change.
- **Order of work** (concept frames first, then what the player looks at most; replace each file when it is ready, and note it here):
  1. Concept frames (WI-05): two new frames at the new fidelity in `docs/art/fidelity_2004/`: the village by day from the game's camera, and the hand over it by night. Wait for Magpie's approval before step 3 goes far. If the approved palette or tone should shift with the new detail, say so there.
  2. The god hand (WI-01): 10,000 to 20,000 triangles, a 2048² sculpt-baked set; knuckle wrinkles, tendons, cracked nails, veins. Keep the `curl` clip.
  3. The villager (WI-06): 1,500 to 3,000 triangles, a 1024² sculpt-baked atlas, faces that read fear and awe at the closest zoom, woven cloth with real folds, every existing clip redone at 30 fps with weight and secondary motion on wraps and cloth. Keep every mesh name (`head_wrap`, `staff`, `spear`, the tools) and material name (`skin`, `cloth`).
  4. The hut (WI-33), all three variants, with its night hooks, and the hearth smoke as a flipbook.
  5. Trees (WI-02): fuller crowns of leaf cards on a 1024² atlas, sculpted bark, saplings that still read at 15%.
  6. Terrain (WI-04): 1024² to 2048² sets, each with a new `<layer>_ao.png` beside its albedo, normal and roughness (the game uses the ambient-occlusion maps once every layer has one). Paint the detail so it holds up at the closest zoom and doesn't tile visibly from 60 m.
  7. The temple (WI-11) and shrine (WI-20), at the large-building budget.
  8. The rest of the buildings: storehouse, field, scaffold, altar, barracks, nursery, pest house, well, idol (WI-07, 08, 10, 16, 22, 24, 25, 28, 32).
  9. Props: boulders, grave, bucket (WI-03, 23, 29).
  10. Effects as flipbook sprite sheets: fire, explosion, lightning, rain, snow, splash, sacrifice, miasma, raising, blessing (WI-12, 15, 17 to 19, 21, 30, 31), and the fireball and cloud (WI-13, 14).
- **Done when:** each item above loads at its slot and behaves as before (rocks, burns, breaks, tints, animates), and a screenshot of the village from the game's usual camera ("Running the project") reads as 2003–2004 PC art beside the approved frames.

### WI-57 · Watchtower
- **Status:** done (6 m lookout deck, ladder, detachable roof and pennant)
- **Asked for by Magpie (2026-12-11):** a watchtower an archer is posted on (design, "War", Watchtowers; roadmap step 47; bible log). It has a procedural placeholder (`Watchtower.make_visual`). Its alarm uses the existing `war_drum` sound.
- **Slot:** `assets/models/buildings/watchtower.glb`
- **What:** a tall lookout of four leaning bark posts lashed with fibre and braced with crossed poles, a plank platform with a waist-high rail about 6 m up, a pointed reed roof over it, a ladder up the front, and a pennant in the god's red (`#F2334D`) on a pole above the roof. A stone footing round the post feet; perhaps a drum or a horn hanging from the rail, a water jar on the platform. The village's bark, fibre and reed, a little rickety and patched, the tallest thing in a young village. From the high camera it must read as a lookout, not a house or a granary: the height, the open platform and the pennant carry it.
- **Spec:** footprint 4 × 4 m, origin at ground level in the centre, facing −Z, about 9 m to the top of the roof. The collision is a 2.6 × 9 × 2.6 m box in the middle. The watchman stands on the platform at **(0, 6, 0)** from the origin, so keep the platform's floor at 6 m and its middle clear, with the rail low enough (about 1 m) that a villager standing there shows from above and from the side. The foot of the ladder is at (0, 0, 2.2), where he arrives. Keep the roof (and the pennant pole, if it should fall with it) under a node named `roof` (WI-45). It burns, breaks and can be knocked over: standard PBR materials only.
- **Good villages (proposal):** the good gods build watchtowers too (roadmap 50) and use this model. A `watchtower_good.glb` with the same hooks, whitewashed and with a gold (`#FFD161`) pennant, would be wired in; say so here.
- **Fidelity:** the 2003–2004 target in the general specs: sculpted bark and lashings baked to normal and AO maps, round posts that read as round, frayed reed at the eaves.
- **Budget:** see the bible (small building row).

### WI-58 · Gibbet
- **Status:** done (braced gallows post and open hanging cage)
- **Asked for by Magpie (2026-12-11):** a gibbet to hang followers or captives from (design, "Spending people", The gibbet; roadmap step 48; bible log). It has a procedural placeholder (`Gibbet.make_visual`). The sound is the WI-26 row `gibbet_creak`.
- **Slot:** `assets/models/buildings/gibbet.glb`
- **What:** a tall, blackened post of bark wood on a footing of rough stones, an arm braced out from its top along +X, a fibre rope from the arm's end, and an open cage of iron bands and wooden slats hanging from it, big enough for a standing villager. A scrap of the god's red (`#F2334D`) tied round the post; perhaps crows' droppings on the arm, a worn patch of earth beneath. Grim and simple; it should read from the high camera as a gallows-tree, not a well or a lamp post, by the arm and the cage.
- **Spec:** footprint 3 × 3 m, origin at ground level in the centre, facing −Z, about 4.4 m to the top of the post. The post stands at (−0.3, 0, 0); the arm reaches out to x = 1.4 m. The rope meets the arm at **(1.25, 4.0, 0)**, and the hanged villager's feet are at **(1.25, 1.35, 0)**, so the cage must hold a 1.8 m villager standing there (inside about 0.85 m across, from about 1.2 to 3.4 m up). The collision is a 0.6 × 4.4 × 0.6 m box round the post. Keep the cage under a node named `cage`. A villager model hangs inside it, so leave the cage open enough to see them from above. It burns and can be knocked over: standard PBR materials only.
- **Villager (proposal, WI-06):** a `hanged` clip for `villager.glb` (limp, head dropped forward, arms loose, feet a little apart, one pose held; about 1 s) would replace the frozen `held` frame the game uses now; say so here if you add it.
- **Fidelity:** the 2003–2004 target in the general specs.
- **Budget:** see the bible (small building row).

### WI-59 · Fishing hut
- **Status:** done (stilt hut, silver fish rack, drying net, dugout and water jar)
- **Asked for by Magpie (2026-12-11):** a fishing hut where fishers drop their catch (design, "Economy and city-building", Work buildings; roadmap step 49; bible log). It has a procedural placeholder (`FishingHut.make_visual`).
- **Slot:** `assets/models/buildings/fishing_hut.glb`
- **What:** a small clay-and-reed hut raised on short bark stilts above the sand, a pointed reed roof, a plank platform round the door; at one end a drying rack hung with rows of silver fish; behind, a net hung out between two poles; in front, a dugout canoe drawn up with a paddle in it, a basket of the day's catch, a cobalt water jar. Practical and weathered by salt. From the high camera it must read as a fisher's place by the shore: the canoe, the racks and the net carry it.
- **Spec:** footprint 5 × 4 m (long side along X), origin at ground level in the centre, facing −Z, about 3.6 m to the roof's tip. The solid part (the hut on its stilts) is a 3.6 × 3.6 × 3 m box centred 0.5 m towards −X and 0.3 m towards −Z; the rack (+X end) and the canoe (+Z side) are walked past. Fishers drop their catch about 0.8 m outside the footprint on whichever side they come from, so keep the edges clear. Keep the roof under a node named `roof` (WI-45). It stands on sand by the sea, so the stilts should look right on uneven ground. It burns and breaks: standard PBR materials only.
- **Fidelity:** the 2003–2004 target in the general specs.
- **Budget:** see the bible (small building row).

### WI-60 · Wildlife: bears, caves, whales, dolphins, birds
- **Status:** done (animated bear, whale and dolphin, cave, flock mesh, spout and splash)
- **Asked for by Magpie (2026-12-11):** more of the island alive: bears living in caves in the hills that hunt goats and the unwary and can be grabbed, thrown or set down in a village; whales and dolphins in the sea; flocks of birds wheeling over the land (design, "Wildlife"; roadmap step 51; bible palette rows "Bear", "Sea life" and "Birds"). Everything has a procedural placeholder in code. Sounds are the WI-26 rows `bear_roar`, `whale_blow` and `wings`.
- **Slots:** `assets/models/animals/bear.glb`, `assets/models/props/bear_cave.glb`, `assets/models/animals/whale.glb`, `assets/models/animals/dolphin.glb`, `assets/models/animals/bird.glb`, `assets/effects/whale_spout.tscn`, `assets/effects/sea_splash.tscn`. Each replaces its placeholder on its own.
- **Order of work:** the bear and its cave first (they are the ones the player handles), then the whale, the dolphin, the bird and the two effects.
- **The bear (`bear.glb`):**
  - What: a big, heavy island bear on all fours, about 1.2 m to the hump and 2.2 m long: a deep chest and a shoulder hump, a broad head with small round ears and a paler muzzle, thick forelegs with pale claws, shaggy dark-brown fur. Dangerous and solid, with a little of the god's comedy when it is held kicking in the air. Nothing borrowed from a famous cartoon bear.
  - Spec: origin at the feet, facing −Z, Y up. The collision is a 0.9 × 1.1 × 2 m box. The hand holds it 1.1 m above its origin.
  - **Animations** in an `AnimationPlayer`, played by these names: `idle` (standing, swinging its head; looping), `sleep` (lying curled at the cave's mouth, breathing; looping), `walk` (a heavy amble made for 1.6 m/s; looping), `run` (a bounding charge made for 4.6 to 5 m/s; looping), `strike` (rearing and swiping with a forepaw, landing 0.3 s in, about 0.8 s), `roar` (rearing up on its hind legs, head thrown back, about 1.5 s), `held` (kicking and swiping in the god's hand; looping), `dead` (lying on its side; may end on a held pose).
  - Fidelity: the 2003–2004 target in the general specs, fur painted and sculpted in clumps, with a normal and AO bake.
  - Budget: under about 5,000 triangles, a 1024² set. Three on the island at once.
- **The cave (`bear_cave.glb`):** a heap of grey hill rock, about 7 m wide, 5 m deep and 4 m tall, with a low black mouth about 2.5 m wide on its **+Z** side (it faces +Z, unlike the buildings: the game turns it so the mouth faces downhill). A floor of trodden dark earth in front, old bones and a skull or two, claw marks on the rock by the mouth, perhaps a tuft of fur on a snag. The bear lies 2.6 m in front of the origin, so keep that spot clear. The collision is a 6 × 3.6 × 4 m box centred 1 m behind the origin. Origin at ground level in the centre. It stands on slopes, so let the rock run a little below ground at the back. Standard PBR materials; a small-building budget.
- **The whale (`whale.glb`):** a slate-grey whale about 13 m long, pale below, with a blowhole near the front of the back, long pectoral fins and broad flukes; the game moves and tilts the whole model (swimming, diving, breaching). Origin at the middle of the body, facing −Z. One clip, `swim` (a slow up-and-down beat of the flukes; looping). Mostly its back shows above the water, so the back's texture matters most: scars, barnacles, a sheen when wet. Under about 6,000 triangles, a 2048² set.
- **The dolphin (`dolphin.glb`):** a grey dolphin about 2.2 m long, pale belly, a curved dorsal fin, a short beak; origin at its middle, facing −Z. One clip, `swim` (a quick fluke beat; looping). Pods of four to six leap together, so the silhouette in the air matters. Under about 2,000 triangles.
- **The bird (`bird.glb`):** one bird, a dark island crow or kite, about 1.3 m across the wings (oversized so it reads from the god's height), wings spread flat along **X**, facing −Z, origin at the middle of the body. The game takes the first mesh in the scene and draws dozens with its own shader, which beats the wings by bending the mesh up and down with distance from the body along X and folds them in on the ground; so model the wings flat and spread, keep enough vertices along the span (four or more edge loops) for the bend to look like a wing beat, and don't add a rig or clips. The game colours it from the bible's birds row and ignores the model's materials. Under about 150 triangles.
- **The spout (`whale_spout.tscn`):** a one-shot, about 2 seconds, origin at the blowhole on the surface: a tall, pale column of mist about 6 m high, spreading and drifting as it falls. The game frees it after 3 seconds. Under about 40 particles.
- **The splash (`sea_splash.tscn`):** a one-shot, about 1.5 seconds, origin on the water's surface: a ring of white drops and spray thrown up and falling back. Built for a dolphin's leap at scale 1 (about 1 m across); the game scales it up to about 3 for a whale falling back, and frees it after 2 seconds. Under about 40 particles.
- **Everything must work on the Compatibility renderer.**

### WI-61 · Village life: shows, games and explorers
- **Status:** done (goblet drum and five 30 fps performance and play clips)
- **Asked for by Magpie (2026-12-11):** livelier villagers who decide for themselves, wander off to explore, and gather round someone entertaining the rest (a drummer, a storyteller, children playing), with new animations, behaviours and sounds (design, "Village life"; roadmap step 52; bible log). The game already does the behaviour; the placeholders pose the villager's arms in code and build a little drum. The sounds are the WI-26 rows `laugh`, `hand_drum_loop`, `story_loop` and `children_loop`.
- **Slot:** `assets/models/props/hand_drum.glb`, plus five new clips in `villager.glb` (WI-06).
- **Villager clips (WI-06)** in the `AnimationPlayer`, played by these names; until each exists the game falls back to an older clip:
  - `drum`: sitting or squatting with a drum between the knees, both hands beating it, the head nodding; about 1 s, looping, at about 150 beats a minute. Fallback `beat`.
  - `tell`: standing, telling a story with big gestures: arms out wide, a hand to the chest, pointing off at something, leaning in to the listeners; about 4 s, looping. Fallback `preach` (WI-42 proposal), then `idle`.
  - `listen`: sitting cross-legged on the ground (or squatting), chin on a hand, rocking a little; about 3 s, looping. Fallback `idle`.
  - `cheer`: the listener laughing or cheering: a quick clap, head thrown back, shoulders shaking; about 1.3 s. Fallback `idle`.
  - `play`: a child running and dodging in chase, arms out, a skip and a quick turn; made for about 2.6 m/s, looping. Fallback `walk`.
  - Fidelity: the 2003–2004 target in the general specs: anticipation and follow-through, the wrap and cloth moving.
- **The drum (`hand_drum.glb`):** a small goblet hand drum about 0.6 m tall, a carved wooden body stained dark, a pale hide head laced down with fibre cords, maybe a strip of the god's red or a few cowrie-like shells tied on. Origin at the centre of its base, upright along Y. The game parents it to the drummer about 0.35 m in front of their feet and shows it only while they drum. Under about 800 triangles, a 512² set. Standard PBR materials.
- **Proposals welcome:** a storyteller's prop (a fly-whisk or a carved stick), a mat or a log for the audience to sit on, or toys for the children (a hoop, a rag ball), each with a slot. Say so here and they will be wired in.

### WI-62 · The sea and the ground's clutter
- **Status:** done (two seamless 1024² sea textures, a three-stalk wildflower and four tintable pebbles)
- **Asked for by Magpie (2026-12-11):** the graphics pass towards the best PC games of 2003 and 2004 (roadmap step 53; design, "The island's look"; bible log and palette rows "Mid sea", "Surf and whitecaps", "Wildflowers", "Pebbles"). The sea, the wet sand, the caustics and the dusk light are drawn by the game's shaders; the textures and two small models below replace procedural placeholders, each on its own.
- **Slots:** `assets/textures/water/water_normal.png`, `assets/textures/water/foam.png`, `assets/models/props/flower_tuft.glb`, `assets/models/props/pebbles.glb`.
- **Ripples (`water_normal.png`):** a tiling normal map (OpenGL convention, Y up) of small wind ripples and wavelets, 1024², seamless on both axes. The shader scrolls two copies of it across each other with the wind, one at about 11 m a tile and one turned and at about 21 m, so paint detail that reads at both: no single obvious wave, no directional streaks that show the tiling. Keep it gentle: the swell is drawn by the shader.
- **Foam (`foam.png`):** a tiling greyscale pattern, 1024², seamless, white where foam is thickest: lacy, broken surf foam with holes and trailing threads, like the froth left by a breaking wave. The shader uses it (at about 7 m and 16 m a tile) to break up the surf bands at the shore and the whitecaps, cutting it at different levels, so give it a full range of greys rather than hard black and white.
- **Wildflowers (`flower_tuft.glb`):** a small clump of island wildflowers, about 0.4 m tall: two to four thin stalks with a leaf or two, each topped with a small flower head about 0.12 m across, read from above. Origin at the base in the centre, Y up. Drawn thousands of times with the grass shader (WI-51), which sways it and colours it: **UV.y runs from 1 at the base to 0 at the tips, and everything with UV.y below 0.05 (the flower heads) takes the flower's colour** (the bible's four, chosen by the game); the stalks take the grass colours. So keep the heads at UV.y 0 and paint nothing that depends on a texture. Under about 80 triangles.
- **Pebbles (`pebbles.glb`):** a little cluster of three to five rounded, flattened grey stones about 0.4 m across, origin at the ground in the centre. The game tints each cluster a grey from the bible's pebbles row (vertex colour as albedo), varies its size from 0.6 to 1.6 and turns it, so model the shape and leave the material plain. Under about 120 triangles. Thousands are drawn.
- **Proposals welcome:** shells and driftwood for the beaches, fallen leaves under the trees, or a third clutter kind (mushrooms in the woods, bones round bear caves) would each need only a slot and a line in the design. Say so here.
- **Everything must work on the Compatibility renderer.**

### WI-63 · Thought bubbles
- **Status:** done (ink-rimmed 512 × 256 thought cloud and matching 64 × 64 puff)
- **Asked for by Magpie (2026-12-11):** cartoon thought bubbles over villagers' heads saying what they mean to do or how they feel, drawn in the bible's style (design, "Village life", Thought bubbles; roadmap step 54; bible log and palette row "Thought bubbles"). The game draws a placeholder cloud in code (`ThoughtBubbles._draw_cloud`) and writes the words over it.
- **Slots:** `assets/ui/thought_bubble.png`, `assets/ui/thought_puff.png`.
- **The bubble (`thought_bubble.png`):** a lumpy, hand-drawn thought cloud of warm paper (`#F2EBD9`) with a scratchy dark ink rim (`#291F24`), on a transparent background, 512 × 256. The game stretches it round the words (from about 90 × 50 px to 250 × 110 px on screen, plus 10 px all round), so keep the lumps small and even round the edge and the middle plain paper, with the rim about 6 px wide at full size: it must still look hand-drawn when squashed or stretched. A faint paper grain is welcome; no text, no tail. Same scratchy family as the sigil (WI-39) and the curse marks (WI-41); nothing from a comic's or another game's speech bubbles.
- **The puff (`thought_puff.png`):** one small round puff of the same paper and rim, 64 × 64, transparent outside it. The game draws three of them, smallest at the head (about 6 px across) growing to about 18 px, trailing up to the bubble.
- **Proposal (optional):** if the bubble should use a hand-lettered font, propose `assets/ui/fonts/thought.ttf` (an open-licence font, listed in a credits file) here and it will be wired in; it must read at 15 px.
- **Everything must work on the Compatibility renderer.**

### WI-64 · Shipyard, boats and landing camps
- **Status:** done (two outrigger boats, a boatwright yard with detachable roof and a landing camp with a tintable pennant)
- **Asked for by Magpie (2026-12-11):** a shipyard that builds boats to carry villagers over the sea to other islands (design, "Islands and boats"; roadmap step 55; bible log and palette row "Boats and shipyard"). Everything has a procedural placeholder in code (`Shipyard.make_visual`, `Boat.make_visual`, `LandingCamp.make_visual`). Launching a boat and a boat sinking use the existing `splash` sound.
- **Slots:** `assets/models/buildings/shipyard.glb`, `assets/models/boats/boat.glb`, `assets/models/boats/boat_good.glb` (optional), `assets/models/buildings/landing_camp.glb`. Each replaces its placeholder on its own.
- **Order of work:** the boat first (it is seen moving across open water at every zoom), then the shipyard, then the landing camp.
- **The boat (`boat.glb`):**
  - What: a long dugout canoe hollowed from one dark trunk, about 7 m long and 1.1 m across, with an outrigger float on two lashed poles to its **+X** side (about 2.1 m out), a short mast near the bow and a square sail of woven reed matting on a yard, patched and stained. Paddles laid along the hull, a water jar, a coil of fibre rope. The village's dark wood, undyed fibre and reed; a smear of the god's red (`#F2334D`) at the bow is welcome. Nothing borrowed from a real culture's named boat design beyond the general outrigger form.
  - Spec: origin at the waterline in the middle of the hull, bow towards **−Z**, Y up. The game sets it on the sea at y = 0, bobs and rolls it a little, turns it to its heading and sinks it (sliding down and heeling over) when it is hit. Passengers sit in single file down the middle of the hull, from z = −2.5 to +2.5 m, 0.2 m above the origin, so keep that line clear and the hull's inside floor near that height.
  - Optional clip in an `AnimationPlayer`: `sail` (the sail and yard swaying, the matting rippling; looping). The game will play it if it is there.
  - **The good gods' boat (`boat_good.glb`, optional):** the same boat with a bleached, neatly mended sail (`#E6DBBD`), the hull scrubbed paler and a small gold sun (`#FFD161`) painted on the bow. Without it, the good gods use `boat.glb`.
  - Budget: under about 3,000 triangles and a 1024² set. A dozen may be afloat at once.
- **The shipyard (`shipyard.glb`):**
  - What: a working boatyard on the beach. An open shed of bark posts under a sloping reed roof at the back (−X, −Z corner), with stacked timber and adzes under it; a slipway of two log rails running out along **+Z** down to the water, with a dugout half hollowed on it (the trunk with its inside rough-cut, a few chips round it), and a trestle for shaping planks. Fresh-cut timber (`#A88052`), dark bark, reed, red earth trodden to mud by the rails.
  - Spec: footprint 8 × 6 m (8 along X), origin at ground level in the centre, facing −Z, about 3.4 m to the shed's ridge. The game turns it so the slipway (+Z) faces the water. The solid part is the shed, a 3.6 × 3.4 × 3 m box centred at (−2, 0, −1.2); the slipway and its hull are walked past. Keep the shed's roof under a node named `roof` (WI-45). It burns and breaks: standard PBR materials only.
  - Budget: see the bible (small building row).
- **The landing camp (`landing_camp.glb`):**
  - What: a claim staked on a beach by people who've just come ashore. A small lean-to of reed matting on two bark posts, a ring of fire stones with charred sticks, a bundle or two dragged up from the boat, a few marker stakes, and a pennant on a 3 m pole. The pennant's cloth is a separate mesh named `Pennant` with its own material: the game tints it the god's red for you and gold (`#FFD161`) for the good gods, so paint it near white.
  - Spec: footprint 4 × 4 m, origin at ground level in the centre, facing −Z. The solid part is the lean-to, a 1.8 × 1.6 × 1.4 m box centred at (−0.8, 0, −0.9). It stands on sand by the sea, so keep the base shallow and let it sit on uneven ground. Keep the lean-to's matting under a node named `roof` (WI-45). It burns: standard PBR materials only.
  - Budget: under about 2,500 triangles.
- **Fidelity:** the 2003–2004 target in the general specs: sculpted wood grain and adze marks baked to normal and AO maps, woven matting that reads as woven, wet darkening on the hull below the waterline.
- **Proposals welcome:** a wake effect behind a sailing boat (`assets/effects/boat_wake.tscn`, looping, `CPUParticles3D` with `local_coords` off), a bigger war canoe for raids, or driftwood and wreckage left where a boat sank. Say so here, with a slot, and they will be wired in.
- **Everything must work on the Compatibility renderer.**

### WI-65 · Zealots
- **Status:** done (rigged zealot_paint, cuff, sneak and zealot_idle in villager.glb; all four wired in: `cuff` for cuffing a child, `sneak` at 1.6× pace while a zealot sets out to burn or kidnap, `zealot_idle` for an idle zealot)
- **Asked for by Magpie (2026-12-11):** the most devoted followers turn malevolent in look and deed: they hit children, kill animals and sneak to the good villages to start fires or kidnap (design, "Awe and devotion"; roadmap step 56; bible log and palette row "Zealots"). The game already darkens a zealot's tunic towards dried blood (`#4D0F14`) and makes it smoulder faintly with the god's red (`#F2334D`); the deeds reuse the `strike` clip and existing sounds. Everything below is optional, in `villager.glb` (WI-06).
- **Body paint (`zealot_paint`):** a mesh named `zealot_paint`, rigged to the villager's skeleton like the head wrap, holding the zealot's marks: smeared handprints and stripes of red-black clay on the face, chest and forearms, a strip of red cloth tied round the brow or upper arm, maybe a necklace of goat teeth. The game hides it and shows it only on zealots. Paint, not scars: crude, done by their own hands for the god, in the same scratchy family as the sigil (WI-39). Standard PBR material, a faint emission on the red welcome. It must read from the high camera on a walking villager, so put the boldest marks on the shoulders and the top of the head.
- **Clips** (proposals; say so here when added and they will be wired in): `cuff` (a quick backhand swing at child height, about 0.6 s), `sneak` (a crouched, quick, looking-about walk, made for about 1.2 m/s, looping), `zealot_idle` (standing too still, staring, a twitch of the head now and then; looping).
- **Fidelity:** the 2003–2004 target in the general specs.
- **Everything must work on the Compatibility renderer.**

### WI-66 · Targeting ring and blast scorch
- **Status:** done (256 × 64 repeating hand-drawn band and 512 × 512 soot impact)
- **Asked for by Magpie (2026-12-11):** a quality pass on the miracles (design, "Controls", the targeting ring; design, "Miracles (first set)", Fireball; bible log). While a miracle is in hand, a ring on the ground under the hand shows its reach; fireballs and lightning leave a round burn. Both are drawn in code (`TargetRing`, `Effects.blast_scorch`) and work without art; the textures below make them hand-made.
- **Slots** (both optional; each replaces its placeholder on its own):
  - `assets/textures/fx/target_ring.png`: the ring's band.
  - `assets/textures/fx/scorch.png`: the burn mark.
- **The band (`target_ring.png`):** 256 × 64, RGBA, white (or greyscale) marks on transparent, tiling along U. The game wraps it round the ring with U running round (one tile about every 6 m, so 4 tiles round a lightning strike and about 40 round Bloodlust's 40 m) and V across the band from its **outer edge (V = 0) to its inner edge (V = 1)**. It tints it with the miracle's own colour (or ash-dark where it can't be cast) and fades the inner edge, so paint flat and bold: a scratchy, hand-drawn line along the outer edge with crooked ticks or glyph fragments hanging inward, in the same family as the sigil (WI-39) and the curse marks (WI-41). It is drawn over everything and must read on grass, red earth, sand and the sea from 40 to 120 m up; the band is 0.35 to 1.4 m wide on the ground. Nothing that reads as a modern UI reticle or another game's spell circle.
- **The burn (`scorch.png`):** 512 × 512, RGBA, a round scorch mark seen from above: black and soot-brown at the heart, ragged and blotched towards the edge, with streaks thrown outward and fully transparent past them. The game lays it flat on the ground at a random turn, 9 m across for a fireball, about 6 m for a Hellfire stone and 4 m for lightning, and fades it out over a minute. Paint it in its own colours: the game draws it as it is.
- **Everything must work on the Compatibility renderer.**

### WI-67 · Torture pit
- **Status:** done (stake-lined earth pit and lashed tripod)
- **Asked for by Magpie (2026-12-11):** a torture pit (roadmap step 57; design, "Spending people", The torture pit; bible log and palette row "Torture pit"). It has a procedural placeholder (`TorturePit.make_visual`). The screams use the existing `scream` sound and the crowd's cheering is the villagers' own `cheer` pose.
- **Slot:** `assets/models/buildings/torture_pit.glb`
- **What:** a round hole about 3 m across dug into red earth, its sides shored with stakes and black inside, ringed by sharpened stakes leaning inward, with a frame of three lashed poles over it (a tripod or an A-frame with a rope hanging into the hole), a scrap of the god's red (`#F2334D`) tied to the top. Round the rim: trodden earth stained dark, a rough stone or two to sit on, a discarded wrap. Grim and plain, never gory: no blood pools, no instruments of torture on show. From the high camera it must read as a pit (a black hole in a ring of stakes), not a well or a fire pit.
- **Spec:** footprint 6 × 6 m, origin at ground level in the centre of the hole, facing −Z. The one in the pit stands with their feet **1.1 m below** the origin, in the middle, so the hole must be at least 1.2 m deep and about 1.4 m wide at the bottom, and open enough from above that their head and shoulders show. The collision is a 5 × 1.6 × 5 m box; the crowd stands in rings from 4.6 m out, so keep the ground outside 3.5 m clear of anything tall. It doesn't burn; it can be knocked flat. Standard PBR materials.
- **Villager (proposal, WI-06):** a `tormented` clip for `villager.glb` (writhing, clutching at the pit's sides, head thrown back on each scream; about 3 s, looping) would replace the cowering idle the game uses now; say so here if you add it.
- **Fidelity:** the 2003–2004 target in the general specs.
- **Budget:** see the bible (small building row).

### WI-68 · Arena and champion
- **Status:** done (duelling ring, open gate and horn-crowned champion)
- **Asked for by Magpie (2026-12-11):** a gladiators' arena where one of two contestants walks out a champion, "a x3 capable warrior with his own model" (roadmap step 58; design, "Spending people", The arena; bible log and palette rows "Arena" and "Champion"). Both have procedural placeholders (`Arena.make_visual`, `VillagerModel._dress_champion`). The crowd's roar is the WI-26 row `arena_cheer`; the fight starts with the existing `war_drum`.
- **Slots:** `assets/models/buildings/arena.glb`, `assets/models/villagers/champion.glb`.
- **Order of work:** the champion first (the player looks at him every raid), then the arena.
- **The champion (`champion.glb`):**
  - What: the villager who won, changed by it. One of the island's men, a head taller and heavier in the shoulders than the rest, in the darkest cloth in the village (`#1F0D0D`, smouldering faintly with the god's red), a crown of goat horns with red quills (`#F2334D`) standing up out of it, a dark pelt (`#3D291A`) over the shoulders, scars and red clay handprints on his arms, a heavier spear with a red binding. Proud and a little absurd, like the god's other favourites; not a noble hero and nothing borrowed from a famous gladiator. From the high camera he must stand out from a crowd of soldiers at once: the crown and the pelt carry it.
  - **Rig:** the same skeleton, bone names and clips as `villager.glb` (WI-06), since the game drives him exactly like a villager: `idle`, `walk`, `carry`, `work`, `held`, `flail`, `dead`, `pray`, `cower`, `mope`, `cough`, `shamble`, `strike`, `beat`, `dig` and the leisure clips. Keep the `spear` mesh (shown always) and the `skin` and `cloth` materials (the game tints them for sickness and death); he needs no `head_wrap` or `staff`.
  - **Size:** about 2.1 m tall (the villager × 1.18), origin at the feet, facing −Z. The game doesn't scale the artist's model, so build him at his full height.
  - **Clips (proposal):** a `fight` clip (a crouched, circling guard with feints, about 1.5 s, looping) for the arena and a `boast` idle (spear raised, chest out; about 3 s, looping) would replace the walk and idle he borrows; say so here if you add them, to this model and to `villager.glb`, and they will be wired in.
  - **Budget:** the villager row of the bible, with a 1024² set of his own. Only a few exist at once.
- **The arena (`arena.glb`):**
  - What: a round fighting ring of pale sand (`#B89466`) about 8.4 m across, stained dark in the middle, fenced with sharpened stakes lashed together at about waist height, a gap on the +X side with goat skulls (`#DBD1B3`) on the gate posts, and two long rough benches of split logs on stone feet along the −Z and +Z edges. A scrap of the god's red on a pole over the gate. A village fair with a death at it: trampled, busy, a little festive; no blood beyond the stain.
  - **Spec:** footprint 14 × 12 m (long side along X), origin at ground level in the centre of the ring, facing −Z. The two fighters circle within 1.5 m of the centre; the first waits at (−2.2, 0, 0) and the second at (+2.2, 0, 0); the winner walks out at (+8, 0, 0), so keep the gate on the +X side. Only the benches are solid (two 14 × 0.8 × 0.9 m boxes along z = ±5.55 m); the ring and the gate are walked through. The crowd stands in rings from 7.6 m out round the centre. The benches burn: standard PBR materials only.
  - **Budget:** see the bible (small building row).
- **Fidelity:** the 2003–2004 target in the general specs: sculpted horn, fur in clumps and scarred skin on the champion; split logs, lashings and trampled sand baked to normal and AO maps on the arena.
- **Everything must work on the Compatibility renderer.**

### WI-69 · Prison
- **Status:** done (yard, removable hut roofs, shackles and labour clip)
- **Asked for by Magpie (2026-12-11):** a prison where captives are held as hostages and the village's own serve sentences, kept by a jailer (roadmap step 59; design, "Spending people", The prison; bible log and palette rows "Prison" and "Jailer"). It has procedural placeholders (`Prison.make_visual`, `VillagerModel._make_shackles`). The gate's sound is the WI-26 row `prison_gate`; the stone-breaking reuses `quarry`.
- **Slots:** `assets/models/buildings/prison.glb`, plus a mesh and a clip in `villager.glb` (WI-06).
- **The prison (`prison.glb`):**
  - What: a stockade of sharpened bark stakes lashed together, about 2.2 m tall, round a yard of trodden red earth, with a gate of lashed poles in the middle of the **+Z** side hung with a scrap of the god's red (`#F2334D`). Along the back (−Z) two low clay huts with barred openings (stout poles lashed across the doorways and windows) under reed roofs. In the yard a heap of broken stone, a few hammer-stones and a basket. Perhaps a water jar by the gate and a stake with a coil of fibre rope. Grim, practical, a little shabby; a stockade and not a dungeon or a castle. From the high camera it must read as a pen for people: the ring of stakes, the barred huts and the gate carry it.
  - Spec: footprint 10 × 8 m (long side along X), origin at ground level in the centre, facing −Z, about 2.6 m to the huts' ridges. Only the huts are solid: a 9 × 2.6 × 2.6 m box centred 2.4 m behind the origin. Prisoners stand in two rows of four in the yard, at x = −3, −1, +1, +3 m and z = −0.4 and +1.6 m, so keep those clear. The jailer stands just outside the gate at (1.4, 0, 4.9) and people pass in and out at (0, 0, 4.9), so keep the gate open enough to walk through. Keep the huts' roofs under a node named `roof` (WI-45). It burns and breaks: standard PBR materials only.
  - Budget: see the bible (small building row).
- **Villager (WI-06):**
  - **`shackles`:** a mesh named `shackles` rigged to the villager's skeleton (like the head wrap): a dark iron bar across the back of the shoulders with the wrists chained to it, or wrist irons on a short chain, in the bible's bars colour (`#0D0A0A`, a little worn to grey at the edges). The game hides it and shows it on prisoners. It must read from the high camera: the bar across the shoulders is what shows.
  - **`labour` clip:** a prisoner breaking stone: kneeling or squatting over a rock, both hands bringing a hammer-stone down, about 1.2 s, looping. Fallback `dig`, then `work`. Shackled prisoners who are not labouring use `mope`.
  - **Proposal welcome:** a `shackled` walk (shuffling, arms held in) for the marched-in, in place of `walk`; say so here if you add it.
- **Fidelity:** the 2003–2004 target in the general specs: lashed stakes with frayed fibre and split bark baked to normal and AO maps, trodden earth that reads as trodden.
- **Everything must work on the Compatibility renderer.**

### WI-70 · Interface: portraits, animated icons and a hand-made frame
- **Status:** done (22 miracle flipbooks, 27 model portraits, eight frame textures and curse and ceremony icons; wired in by roadmap 66. Alegreya SemiBold added for headings and feed)
- **Asked for by Magpie (2026-12-11):** a major UI pass: an interface that scales with the resolution, portraits of the structures in the build menu, and cooler miracle icons with subtle animations (roadmap step 66; design, "Controls"; bible log). Each slot below has a placeholder in code, so the art can arrive a piece at a time, in any order.
- **Order of work:** the miracle icons first (the player looks at the bar all game), then the build portraits, then the interface frame, then the curse and ceremony icons.
- **Resolution:** the interface is laid out for **1600 × 900** and scaled to the window, from 1280 × 720 up to 3840 × 2160, with a UI scale option of 75% to 150% on top. So paint everything at **2×** the size it is shown at 1600 × 900 (the sizes below are already 2×), and keep strokes and outlines thick enough to survive being shown at half that.
- **Miracle icons, animated (`assets/ui/miracles/<name>.png` and `<name>_anim.png`):**
  - The still icons stay at WI-44's slots and names (one per miracle, now 256 × 256, the glyph filling about 80% of the square), redrawn to be bolder and richer: painted rather than flat, with a little depth (a lit edge, a shadowed underside), still in each miracle's own colour, still in the scratchy family of the sigil (WI-39) and the curse marks (WI-41), and still with a dark outline so they read on the near-black badge at about 38 px.
  - Each may also have an animated version: `<name>_anim.png`, a flipbook sheet of **4 × 4 frames** of 256 × 256 (1024 × 1024 in all), played left to right, top to bottom, looping seamlessly at **8 frames a second** (two seconds a loop). The motion must be **subtle**: the fireball's flames licking, the bolt flickering, the rain falling a step, the miasma drifting, the hand twitching out of the grave, the souls circling, the Avatar's eyes glowing up and down. Nothing that moves the glyph's outline far, flashes or draws the eye from the island: it should read as alive, not busy. Frame 1 must match the still icon.
  - What the game does: it plays the sheet while the miracle can be paid for, holds the still icon (dimmed) when it can't, brightens and plays it a little faster while the miracle is in hand, and adds its own short flourish (a ring and a flash in the miracle's colour) when it is cast. Without a sheet it animates the still icon in code (a slow pulse of its glow and a drift of motes).
- **Build portraits (`assets/ui/buildings/<name>.png`):**
  - One per building in the build menu: `house`, `field`, `temple`, `altar`, `barracks`, `nursery`, `pest_house`, `well`, `idol`, `woodcutters_camp`, `quarry`, `goat_pen`, `archery_range`, `brazier`, `granary`, `morgue`, `watchtower`, `gibbet`, `fishing_hut`, `shipyard`, `torture_pit`, `arena`, `prison`, `monument` and `tenement`.
  - 512 × 384 PNG, opaque: a painted picture of the finished building from the game's own three-quarter camera (about 50° down, from the front-left), lit by a warm afternoon sun, on a patch of its own ground (red earth, grass, sand by the sea for the fishing hut and shipyard) that fades to the panel's dark at the edges, with one or two villagers at work for scale where it helps. It must match the building's model (WI-07 onwards), so paint it from the model.
  - The game shows it about 128 × 96 px at 1600 × 900 beside the building's name, cost and a line on what it does, and as a small thumbnail (64 × 48 px) on the menu's buttons, so the building must fill most of the frame and read at the small size.
  - Until a portrait exists the game renders one from the building's model in the same view.
- **The interface frame (`assets/ui/frame/`):** a painted set for every panel and button, in one family:
  - `panel.png` (256 × 256, nine-sliced with 48 px borders): dark, smoke-stained wood or barkcloth stretched on a frame, the edge bound in fibre with a thin line of the god's red (`#F2334D`) inside it; the middle plain and dark enough for pale text.
  - `button.png`, `button_hover.png`, `button_pressed.png`, `button_disabled.png` (128 × 64, nine-sliced with 20 px borders): a slab of dark wood or bone with a lashed edge; hover warms the edge towards the red, pressed sinks it, disabled greys it.
  - `badge.png` (128 × 128): the round rim the miracle and curse icons sit in, a ring of dark stone or bone with crooked notches; the game tints its inner glow with each miracle's colour.
  - `tooltip.png` (128 × 64, nine-sliced with 16 px borders): a scrap of pale barkcloth (`#F2EBD9`, the thought bubble's paper) with a scratchy ink edge.
  - `divider.png` (512 × 16): a crooked painted rule for between sections.
  - Keep them flat-lit (the game adds no lighting), with the light kept out of the painting, and nothing glossy, chrome or sci-fi.
- **Font (proposal):** a display font for headings and the feed (`assets/ui/fonts/display.ttf`), an open-licence font with a hand-cut, slightly crooked look that reads at 16 px, listed in a credits file. [Alegreya SemiBold](assets/ui/fonts/CREDITS.md) is installed for headings and feed lines. Plain body text is unchanged.
- **Curse and ceremony icons (`assets/ui/curses/<name>.png`, `assets/ui/ceremonies/<name>.png`):** the proposal under WI-44, now wanted. Curses: `barrenness`, `ill_luck`, `madness` (one family with their marks, WI-41). Ceremonies: one per entry in the ceremony menu (Feast of Fear, Blood Night, Anoint a Prophet; named in snake case). Same spec as the miracle icons, sheets optional.
- **How the game uses them (roadmap 66):**
  - The frame: `panel.png` and the button states are drawn as nine-slices at **half** their painted size (`UiTheme.NineBox`), so a 48 px painted border shows as 24 px. `tooltip.png` and `divider.png` likewise. `badge.png` is the miracle bar's rim (wired in by the QA pass): the game draws it under each icon, dimmed when the miracle can't be paid for, with a thin line of the miracle's colour inside the rim.
  - Portraits: shown at 128 × 96 in the build menu's detail pane and 64 × 48 on each button. The placeholder renders lack the island's sky and grass, so a painted portrait will look richer than its neighbours until all have arrived.
  - Season marks (WI-74) and title badges (WI-75) are white glyphs the game tints (the seasons in their own colours, the titles in a pale gold, or dried red on the chronicle's barkcloth); full-colour art is drawn untinted. The same holds for the curse and ceremony icons.
- **Everything must work on the Compatibility renderer.**

### WI-71 · The island's look: bushes, high cloud, rain, wind and heat
- **Status:** done (scrub, seamless high cloud, rain streaks, gale debris and heat noise)
- **Asked for by Magpie (2026-12-11):** an environment pass bringing what the game draws itself up to the 2003–2004 art (roadmap step 60; design, "The island's look"; bible log). Everything below has a procedural placeholder in code and replaces it on its own, in any order. The rest of the pass (the fill light, the sky's haze and glare, the cloud lighting, the woods, the lean, the screes) is code and needs no art.
- **Order of work:** the bush first (hundreds are on screen in every wood), then the rain streaks, the high cloud, the gale debris and the heat-haze noise.
- **Slots:** `assets/models/props/bush.glb`, `assets/textures/sky/high_clouds.png`, `assets/textures/fx/rain_streaks.png`, `assets/effects/gale_debris.tscn`, `assets/textures/fx/heat_haze.png`.
- **The bush (`bush.glb`):**
  - What: a rounded clump of island scrub about 1 m tall and 1.2 m across: a few woody stems and a crown of small, tough leaves, a little ragged, darker at the heart. It grows thick under the trees (WI-02) and alone in the open, so it must sit well beside the broadleaf's crown and the grass (WI-51).
  - Spec: origin at the base in the centre, Y up. The game takes the first mesh in the scene and draws thousands with the grass shader (`shaders/grass.gdshader`), which sways it a little and colours it: **UV.y runs from 1 at the base to 0 at the top**, and the colour comes from the ground's grass colours, varied per bush, darkened at the base. So model the shape (leaf cards or a modelled crown), keep its normals (the game lights it by them), and paint any texture in mid greys; the material is replaced. If it needs its own leaf texture, add `assets/textures/terrain/bush_leaves.png` (RGBA, alpha below half cut away) and say so here, and it will be wired in.
  - Budget: under about 300 triangles. Thousands are drawn.
- **The high cloud (`high_clouds.png`):** 1024 × 1024, greyscale, seamless on both axes: thin, streaky high cloud (wisps, mares' tails, a mackerel patch) on black. The sky shader (`shaders/sky.gdshader`) projects it on the dome overhead, drifts it with the wind, cuts it by how overcast the weather is (darker greys vanish first) and lights it (warm at dawn and dusk, grey under a storm). Give it a full range of greys and no hard edges; nothing that tiles visibly across the sky.
- **The rain streaks (`rain_streaks.png`):** 256 × 512, greyscale, seamless on both axes: thin vertical streaks of falling rain of varied length and brightness on black, a few blurred, as seen from a distance. The game wraps it round an open cylinder from each raining cloud to the ground (about 36 m tall, the cloud's radius round) four times and scrolls it down, fading it at the top, the bottom and the edges, and tints it (grey-blue for rain, white for snow), so paint it flat.
- **The gale debris (`gale_debris.tscn`):** looping, origin on the ground at the camera's focus; the game moves it with the camera and sets the particles' direction and gravity from the wind, and their `amount` (in quarters) from the wind's strength. Leaves (the woods' green and the dry grass's yellow) tumbling and dust streaking low across the ground over about 60 m round the origin. `CPUParticles3D` with `local_coords` off, so the debris streams past rather than travelling with the camera; the game looks for the particle nodes by type, so name them as you like. Under about 250 particles in all; no lights.
- **The heat-haze noise (`heat_haze.png`):** 256 × 256, seamless, a soft noise in the red and green channels (mid-grey on average) that the heat-shimmer shader scrolls to bend the view in a heatwave. Smooth and blobby rather than sharp.
- **Proposals welcome:** a fern or a dead-tree variant for the undergrowth, a few rock-scree models (a heap of small rocks, `assets/models/props/scree.glb`, origin at its middle on the ground, about 4 m across) to replace the game's heaps of little boulders, or fallen logs in the woods. Say so here, with a slot, and they will be wired in.
- **Everything must work on the Compatibility renderer.**

### WI-72 · The monument
- **Status:** done (six independent construction stages through the 26 m finished hand)
- **Asked for by Magpie (2026-12-11):** a monument to the god, built in stages over a long time from stone, wood and lives (roadmap step 62; design, "Spending people", The monument; bible log and palette rows "Monument" and "Mason"). The followers have only ever seen the god's hand, so the likeness they build is a hand. It has a procedural placeholder (`Monument.make_visual`). The sounds are the WI-26 rows `monument_stage` and `immure`; masons work to the existing `quarry` sound.
- **Slot:** `assets/models/buildings/monument.glb`
- **What:** a colossal left hand of grey stone (`#5C5452`) rising out of a stepped basalt plinth (`#211F21`), the forearm standing straight up and the palm turned out towards the village (**+Z**), the fingers a little spread and the black-red claws (`#38121F`) curled over at the top. A handprint in the god's red (`#F2334D`, emissive) daubed across the palm, and smaller red handprints on the plinth where the masons left theirs. Crude in the cutting, huge in scale: chisel marks, blocks that don't quite meet, a stone or two patched in a different grey, offerings and a few wrapped bundles heaped at the plinth's foot. It is the followers' best guess at their god, so it should look like the god hand (WI-01) as remembered by frightened people: right in its menace, slightly wrong in its proportions. From the high camera it must read at once as a hand, and as the tallest thing in the village.
- **Spec:** footprint 12 × 12 m, origin at ground level in the centre, about **26 m** to the claw tips, facing −Z with the palm on the +Z side. The collision is the game's own (a box that grows with the stages). Masons stand in a ring about 7.2 m from the centre, so keep the ground from 6 to 8 m out clear of anything tall.
- **Stages:** the game shows one stage at a time, by node name. Put six sibling nodes under the root:
  - `stage_0`: the footings: the plinth laid, about 1.4 m tall, blocks stacked ready.
  - `stage_1` to `stage_4`: the hand risen to about 6, 11, 16.5 and 21.5 m (plinth and forearm; the wrist; the palm with its handprint; the fingers), each complete up to its height, with the top roughly cut and a **scaffold** of lashed bark poles (`#4D331F`), ramps and ladders round it.
  - `stage_5`: the finished monument, 26 m, no scaffold.
  - Each stage is a whole model, not an addition to the last, so the game can show it on its own. Shared meshes are fine.
  - Optional: a top-level `scaffold` node the game hides once it is finished, if one scaffold serves every stage.
- **Construction:** before stage 0 it is a construction site like any building, shown squashed from 0 to full height of `stage_0`.
- **Damage:** it can be knocked about (it is the toughest building) but doesn't burn: standard PBR materials only (the damage shader copies them).
- **Mason (proposal, WI-06):** masons use the `work` clip. A `chisel` clip (kneeling or standing at a block, a mallet driving a chisel, about 1 s, looping) would replace it; say so here if you add it to `villager.glb`.
- **Proposals welcome:** a one-shot effect for a stage finished (`assets/effects/monument_stage.tscn`: dust pouring off the new stone and red sparks from the handprint) or for someone walled in (`assets/effects/immure.tscn`). Say so here, with a slot, and they will be wired in.
- **Fidelity:** the 2003–2004 target in the general specs: sculpted chisel marks and block seams baked to normal and AO maps, curves that read as curves at the closest zoom, dust gathered in the creases.
- **Budget:** the large-building row of the bible's budgets per stage; one to a village, so up to about 25,000 triangles for the finished stage and a 2048² set.

### WI-73 · Spies: the mark, the poisoned well and a spy's clips
- **Status:** done (spy eye, poisoned-well effect and whisper and pour clips)
- **Asked for by Magpie (2026-12-11):** spies and saboteurs (roadmap step 63; design, "Spending people", Spies; bible log and palette rows "Spy's mark" and "Poisoned well"). A devoted follower lives among a good village in its bleached cloth (the villager model's existing rival tint, WI-06), whispering, poisoning its well and starting fires until they are found out. Everything below has a procedural placeholder (`Effects.spy_mark`, `Effects.poison_well`). The sounds are the WI-26 rows `spy_caught` and `poison`; fires use the existing fire effect, and a hanged spy the existing gibbet (WI-58), which a good village now builds for the occasion.
- **Slots** (each optional; each replaces its placeholder on its own): `assets/ui/spy_mark.png`, `assets/effects/poison_well.tscn`.
- **The mark (`spy_mark.png`):** 128 × 128, white (or greyscale) on transparent, with a dark outline round the white, the glyph filling about three quarters of the square. The game tints it the god's red (`#F2334D`), pulses it slowly and floats it as a billboard about 1 m across, 2.6 m up over a spy's head, for the player alone. A crooked, half-shut eye looking sidelong under a heavy lid: sly rather than sinister, readable at 20 px. Same scratchy, hand-drawn family as the curse marks (WI-41); no real-world symbol (no all-seeing eye in a triangle) and nothing from another game's stealth icons.
- **The poisoned well (`poison_well.tscn`):** a one-shot, about 2.5 seconds, origin at the well's water (0.9 m up in the shaft). A sickly yellow-green vapour (`#596B24`) curling up out of the well and thinning to black, a few bubbles breaking on the water, perhaps a dark drip from above. The game frees it after 2.6 seconds and doesn't scale it. Under about 40 particles. It must work on the Compatibility renderer.
- **Villager clips (proposals, WI-06):** a `whisper` clip (leaning in close to someone, a hand cupped by the mouth, a glance over the shoulder; about 2 s, looping) for a spy among the good, and a `pour` clip (tipping a small gourd into something at waist height, looking round; about 1.2 s) for the poisoning. Say so here if you add them to `villager.glb` and they will be wired in; until then a spy works and idles like anyone in the village.
- **Proposal welcome:** a small gourd of poison (`assets/models/props/poison_gourd.glb`, about 0.25 m, origin at its base) shown in a spy's hand while they poison the well. Say so here and it will be wired in.
- **Fidelity:** the 2003–2004 target in the general specs.

### WI-74 · The year: seasonal crops, ground and trees
- **Status:** done (ripe and cut millet, dry grass set and four season glyphs)
- **Asked for by Magpie (2026-12-11):** seasons and famine (roadmap step 64; design, "The year"; bible log and palette row "Seasons"). The year turns through the rains, the harvest, the dry and the hungry months. The game tints the terrain's grass layers and the grass tufts by the season itself (`season` in `shaders/terrain.gdshader` and `shaders/grass.gdshader`) and tints and cuts down the crops in code, so nothing here is required; each item makes a season read better. The turn of a season plays the WI-26 row `season_turn`.
- **Order of work:** the field's crops first (fields are what the seasons are about), then the terrain's dry grass layer, then the trees.
- **Seasonal crops (in `field.glb`, WI-08):** two optional siblings of `Crops`, laid out the same way (draped low, the soil a texture):
  - `Crops_ripe`: the harvest: millet heavy and gold, heads bowed, a few stalks flattened, perhaps a basket or a sheaf at the edge. Shown at harvest in place of `Crops`.
  - `Crops_stubble`: the hungry months: cut stubble in rows, dry and pale, a scatter of chaff and a few gleaned heads, the soil showing through. Shown in the hungry months in place of `Crops`.
  - With either present the game shows it as it is (no tint) in its season; without them it tints `Crops` (green in the rains, gold at harvest, straw in the dry, grey-brown in the hungry months) and squashes it to 30% for stubble. So paint `Crops` itself as young, green-gold millet that reads well tinted either way, and keep it a standard material.
  - Hidden while the field lies burnt and fallow, like `Crops`.
- **Dry grass layer (proposal, WI-04):** a seventh terrain set, `assets/textures/terrain/dry_grass_albedo.png` with its `_normal`, `_roughness` and `_ao` maps (same size and painting as the grass set): sun-bleached savanna grass, straw and dust, bare patches. In and wired in (QA pass): the game blends it over the grass layers by the season (a little at harvest, mostly in the dry and hungry months) as a seventh layer of the terrain's arrays, and tints only lightly over it.
- **Trees through the year (proposal, WI-02):** the broadleaf could drop some leaves in the dry and the hungry months. A `leaves_dry…` set of meshes in `tree_broadleaf.glb` (thinner, browner crowns, named like the `leaves…` meshes so fire still finds them) would be shown in those seasons in place of the green crown; or a `tree_broadleaf_dry.glb`. The pines stay as they are. In and wired in (QA pass): `tree_broadleaf_dry.glb`'s `leaves…` meshes stand in for the green ones by name in the dry and hungry months.
- **Season marks (proposal, WI-70):** four small glyphs for the HUD's season, `assets/ui/seasons/rains.png`, `harvest.png`, `dry.png`, `hungry.png`, 64 × 64 white on transparent with a dark outline, in the scratchy family of the curse marks (WI-41): rain falling on a sprout; a bowed head of millet; a cracked sun; an empty bowl. The interface pass (roadmap 66) will set them beside the day and the year.
- **Fidelity:** the 2003–2004 target in the general specs.

### WI-75 · The chronicle's scroll and title badges
- **Status:** done (nine-slice barkcloth chronicle and six title glyphs)
- **Asked for by Magpie (2026-12-11):** the island remembers (roadmap step 65; design, "Village life", The chronicle and Titles; bible log and palette row "Chronicle"). The game menu shows the chronicle as a scroll of the god's worst deeds (K opens it), and villagers earn six titles. The game draws a flat barkcloth panel in code (`GameMenu.scroll_style`), so nothing here is required. The sounds are the WI-26 rows `scroll` and `title`.
- **Order of work:** the scroll first (the player reads it), then the title badges.
- **The scroll (`assets/ui/chronicle_scroll.png`):**
  - A length of beaten barkcloth seen flat from above, used as a **nine-slice** panel: the game keeps 48 px at each edge as they are and stretches the middle to fit the text (about 620 × 430 px at 1600 × 900, larger with the window), so paint it at **1024 × 768** with the edges carrying all the character: dark wooden rollers along the top and bottom (carved ends a little proud of the cloth), ragged, slightly curling side edges, and a plain, even middle of pale barkcloth (`#D9C7A3`) with a faint beaten grain and a few old stains that won't fight the text. Keep the middle 40 px inside the edges free of strong marks: the text sits there in dark ink (`#291F24`).
  - Bible "Visual style" and the scratchy family of the sigil (WI-39) and the thought bubble (WI-63): hand-made, a little worn, nothing that reads as parchment from a European manuscript or a fantasy map.
  - RGBA, transparent outside the cloth and rollers.
- **Title badges (proposal, for WI-70):** six small glyphs for the titles, `assets/ui/titles/<key>.png` with keys `thrown`, `plague`, `last`, `pit`, `champion`, `prophet`, 64 × 64 white on transparent with a dark outline, in the curse marks' family (WI-41): a figure tumbling through three arcs; a cracked bowl with a sprout through it; a house with one lit doorway; a hand reaching out of a black hole; a spear crossed over a ring; a staff with an eye. The interface pass (roadmap 66) will show them beside a titled villager's name in the inspector and in the chronicle.
- **Fidelity:** the 2003–2004 target in the general specs.

### WI-76 · Rebuild the hand, villager and champion meshes (broken export)
- **Status:** done (merged 2026-12-12, Claude: the hand, villager and champion bodies are closed, 0.7% to 3.4% open edges where the broken export had about half, with every clip, tool and mesh kept; the hand's gesture clips play in the game). See the [Godot poses](docs/art/fidelity_2004/production-poses.jpg) and the [art handoff](docs/art/fidelity_2004/README.md#island-production-rebuild).
- **Still asked for (2026-12-12, Claude, from the close-up check):**
  - **The champion** now shares the villager's body and pale undyed wrap, with a horn crown, and reads as a villager in horns. The earlier champion read at a glance as the arena's killer: darker skin paint, a blood-black kilt, a shoulder pelt and red quills. Give him back a look of his own on the shared body: the hide mantle dark and heavy, the cloth blood-black (bible), the red quills in the crown. The game uses `champion.glb` as it is and doesn't darken it.
  - **Budget:** the shared body is 5,466 triangles, against 1,500 to 3,000 in the bible's villager row, and hundreds of villagers are on screen. Godot builds the lower-detail versions, so it can stay for now; say here if the detail needs it, or bring it under 3,000.
- **Villager head wrap (2026-12-12, Claude; resolved by the production rebuild, which fits a new wrap to the head):** the `head_wrap` mesh was the older wrap, made for the earlier head. On the resident it is a tall, faceted, flat-shaded block of bright blue sitting on the crown. Rebuild it for the resident's head: smooth, with woven folds and an overlapping tail, an indigo cloth texture with its normal and AO maps, rigged to `Head` (with `WrapTail`). The resident paints its skin tone in the texture; the game now tints it relative to that, and tints the face material ("Raised brow and cheek pigment") with it, so keep both names.
- **Found in the QA pass (2026-12-12, Claude; Magpie saw it first at the closest zoom):** the WI-56 rebuilds of `god_hand.glb`, `villager.glb` and `champion.glb` were exported broken. Their skin meshes are not closed surfaces: each triangle, or small group of triangles, is a separate, shrunken plate with gaps between them (about half of all edges are open, where the older models have under 5%). The baked atlases (`god_hand_albedo.jpg`, `villager_villager_pigment.png`, `champion_villager_pigment.png` and their relief, roughness and occlusion maps) hold one small oval per plate on black, so a third of every triangle samples the black. In the game the hand looks like purple scales with grass showing through, and the villagers look black with orange or green blotches.
- **What the game uses until this is done:**
  - `god_hand.glb`: the earlier hand (commit 3d9ee3f), with its `curl` clip and `god_hand_hand_*` / `god_hand_claw_*` textures.
  - `villager.glb` and `champion.glb`: the current files, with every clip, rig, tool and mesh kept, but the `Island villager` body swapped for the earlier closed body (commit 73e22a5) and its `skin` and `cloth` materials. Its rig and bind pose are identical.
- **What's asked:** re-export the three bodies as closed, welded meshes (no split or shrunken faces), with a properly unwrapped 1024² (2048² for the hand) atlas whose islands fill their triangles, baked again. Keep every node, material, bone and clip name. Check each export before committing: render it close at the nearest zoom (`tools/screenshot.gd`, or open the `.glb` in Godot or Blender with backface culling on). No background should show through, and no black should show in the albedo between islands.

### WI-77 · Islands raised and drowned
- **Status:** done (merged 2026-12-12). [Coast and timing captures](docs/art/WI-78/README.md#island-surge). The slotted scene has a breaking sheet, foam, spray and steam. Verified 37 one-shot particles, an independent 2 s animation, and fade before the existing 2.5 s cleanup on Compatibility.
- **Asked for by Magpie (2026-12-12):** miracles to raise new islands and to sink whole islands into the sea in a great calamity (design, "Miracles", Raise an Island and The Drowning; roadmap 69; bible log). The land itself needs no art: the terrain rises and sinks, its basalt layer (WI-38's colour) shows the raw new rock and weathers back, and the terrain textures (WI-04) do the rest. Sounds are the WI-26 rows `island_rise` and `island_sink`; icons the WI-44 slots `raise_an_island.png` and `the_drowning.png`.
- **Slot:** `assets/effects/island_surge.tscn` (optional). Until it exists, the game plays the sea splash (WI-60, scaled 2 to 2.5) and the steam (WI-38) along the coast that is breaking or closing.
- **The surge (`island_surge.tscn`):** a one-shot, about 2 seconds, origin on the sea's surface at a point of the coast as land breaks through it or goes under: white water heaving up and pouring off in sheets (or rushing in over it), a low wall of spray about 4 m across, and a puff of steam (the new rock is hot). Two or three play a second along the coast for half a minute, so under about 40 particles. The game frees it after 2.5 seconds. Cold sea colours (bible, sea and surf rows), steam white. It must work on the Compatibility renderer.
- **Proposals welcome:** a raw basalt texture layer for the terrain (WI-04) for new land, if the tint the shader draws doesn't read as freshly cooled rock at the closest zoom; a floating-debris effect (planks, thatch, a drifting basket) for a drowned village. Say so here, with a slot.

### WI-78 · Deliver textures at full quality, and rebake the hand
- **Status:** texture migration done (merged 2026-12-12; Claude checked the village close up and from the game's camera, with no missing or black maps). [Review and source notes](docs/art/WI-78/README.md). No palette PNGs or JPEGs remain under `assets/`. All external model maps are 1024² or 2048² RGB or RGBA. Reconstructed surface detail uses available art. Original source fidelity cannot be verified without the discarded masters. The merged hand now has a [knuckle and tendon refinement](docs/art/roadmap/README.md) on the same rig.
- **Note on the hand (Claude, 2026-12-12):** the new surface was built fresh, not from the painted sculpt Magpie saw, so its fine wrinkles are fainter than the source painting's. If that painting (or its sculpt) still exists, baking it onto this unwrap would bring its detail into the game; say so here.
- **Asked for by Magpie (2026-12-12):** the detailed texture work Sol/Astra paints (Magpie has seen the sources: wrinkled, veined violet skin; dark fur streaked with red) doesn't show in the game. Claude checked what reaches the repository:
  - **Godot compresses nothing.** Every texture imports lossless (`compress/mode=0`, no VRAM compression), so the game draws exactly the pixels committed. The game now samples with 16× anisotropic filtering, so detail also holds on surfaces seen at the god's slant.
  - **The committed files are reduced before they arrive.** 181 PNGs are 8-bit palette images (192 to 256 colours, as from a quantiser such as pngquant), normal and roughness maps included. Most carry far fewer colours than that: the hand's `god_hand_hand_albedo.png` has 42, the villager's `skin_normal` 46, `villager_skin_tones_normal.jpg` 10 (it is a flat 1 KB file). The shared `island_clay`, `island_rock`, `island_weave` and `island_wood` sets, which nearly every building, animal and prop uses, are 512² palette PNGs (the earlier versions were 1024²). Many JPGs are saved at about quality 80, normal maps among them, and at odd small sizes (484², 592², 604², 256²).
  - **The hand's bake smears the painting.** `deity_hand_albedo.jpg` (what `god_hand.glb` uses) holds the wrinkled skin, but it was projected onto the mesh with long streaks and flat-shaded patches, so in the game the wrinkles run in stripes down the fingers and the skin reads pale lavender.
- **What's asked:**
  1. **Commit textures as they were painted.** PNG in RGB or RGBA (8 bits a channel, or 16 for normal maps), never palette or quantised. No JPG for normal, roughness, ORM or AO maps; JPG only for an albedo, at quality 95 or more. If a file is too big for the repository, say so here, and Claude will set up Git LFS or a texture compression step that keeps the detail (the game can import to BPTC/S3TC with high quality); don't shrink or quantise it to fit.
  2. **Sizes from the bible's table:** 1024² for villagers, animals and small buildings; 2048² for the hand, the Avatar and large buildings; terrain sets 1024² to 2048². Powers of two only.
  3. **Rebake the hand** (`god_hand.glb`, and the textures it uses) from the sculpt with a cage or ray distance that fits, onto a clean unwrap with no stretched islands, so the wrinkles and veins land where they were painted. Keep the skin's own depth of colour; the light comes from the game.
  4. **Re-export the shared `island_*` sets, the villager and resident sets, `pelt_*`, `beast_hide_*` and every quantised set** under rule 1, starting with what the camera sees most: the hand, the villager, the huts, the shared sets.
  5. **Check before delivering:** render each asset at the closest zoom in Godot beside the painted source, as in the check in the general specs. The detail in the source must be visible in the game.
- **Done when:** no committed texture is a palette image or a JPG normal map, sizes meet the table, and the hand shows its wrinkles and veins in the game as painted.

### WI-79 · Tenement
- **Status:** done. Five independent storeys, movable roof, 40 lamp cards, chimney marker and build portrait. [Godot renders and comparison](docs/art/WI-79/README.md). Merged 2026-12-12 (Claude): checked in the game at one to five storeys, while a storey rises, and from the back, close up and from the game's camera. The script finds every storey, the roof and the lamp cards, and the block reads as many homes from above.
- **Asked for by Magpie (2026-12-12):** larger houses that grow tall to hold more people (design, "Population", Tenements; roadmap 70; bible log). The game has a procedural placeholder (`Tenement._placeholder`) built from the hut's own clay, rock, bark and reed sets (WI-33). The build portrait is `assets/ui/buildings/tenement.png` (WI-70).
- **Slot:** `assets/models/buildings/tenement.glb`
- **What:** a crowded family block of the island's culture: stacked storeys of red clay packed round bark frames, each a hand's breadth narrower than the one below, on a basalt plinth. Small windows on every side; a plank gallery with a rail along the front of each upper storey, notched-log ladders zigzagging between them, washing lines strung under the galleries (barkcloth wraps in indigo, ochre, undyed and red), pots and a sleeping mat on a gallery or two. A thatched reed hip roof with a clay chimney. Lived-in, patched and overfull rather than grand: the island's poor stacked up. From the high camera it must read as many homes on one patch, not a temple or a tower.
- **Spec:**
  - Footprint 8 × 6 m (long side along X), door on the **+Z** side, centred, origin at ground level in the centre, facing −Z.
  - A **0.5 m plinth**, then five storeys of exactly **2.6 m** each, as sibling nodes named `storey_0` (the ground storey, with the street door) to `storey_4`, each with its origin at its own floor (storey *k* at y = 0.5 + 2.6 *k*). The game shows only the storeys standing and scales the one being built on Y from 0 to 1 (scaffolding inside it is welcome), so keep each storey's parts inside its own node, and let galleries and ladders hang from the storey they serve.
  - **`roof`:** the roof, chimney and anything that crowns the block, modelled sitting on **`storey_0`** (its underside at y = 3.1). The game lifts it by 2.6 m a storey to the top one, and sinks it when the roof falls in (WI-45). Keep the walls under it closed at the top.
  - **Night hooks** (WI-33): `window_glow…` cards inside the windows of every storey, with the storey's number in the name (`window_glow_2_front` and so on), and a `Smoke` marker at the chimney's mouth in `roof`. The game puts the lamp light in itself.
  - The collision is a 7.6 × (0.5 + 2.6 × storeys) × 5.6 m box, so keep walls inside the footprint; galleries and eaves may overhang the front by up to 1 m. The street door's outside point is 1.4 m in front of the +Z wall.
  - Rocking (a couple at it, WI-09) moves the whole model as one piece about its origin.
- **Damage:** the top storey falls into the street when the block is battered or burned (the game hides it and throws rubble). Standard PBR materials only, so the damage shader cracks, chars and stains it.
- **Fidelity:** the 2003–2004 bar in the general specs: sculpted clay with cracks and handprints, bark with lashings, frayed thatch at the eaves, baked normal and AO maps. 2048² for the set (a large building).
- **Budget:** the large-building row of the bible's table for all five storeys together.

### WI-80 · Graveyard
- **Status:** done, merged and checked in the game (2026-12-12, Claude): close up and from the game's camera, both graveyards built and levelled by the game, graves dug on the staggered `plot_k` anchors, the Blood Night wisps over every grave. Delivered: both graveyards, typed plots, wisps and build portrait. [Renders and checks](docs/art/roadmap/README.md). Audio tracked separately in WI-26.
- **Asked for by Magpie (2026-12-12):** a graveyard (design, roadmap 77; bible log). The game will have a procedural placeholder (`Graveyard.make_visual`). The graves inside it are the existing grave model (WI-23), placed by the game on the plots. Gravediggers use the villager's `dig` clip and spade (WI-06).
- **Slots:** `assets/models/buildings/graveyard.glb`, `assets/models/buildings/graveyard_good.glb` (optional), `assets/effects/grave_wisps.tscn`, `assets/ui/buildings/graveyard.png` (WI-70 portrait spec).
- **The graveyard (`graveyard.glb`):**
  - **What:** a walled plot of the island's dead:
    - A knee-high wall of dry-laid red and grey stones, with a gap for a gate in the middle of the +Z side and two leaning posts on either side of it, hung with a string of small bones and shells.
    - Inside, trodden red earth with patches of coarse grass.
    - At the back (−Z), a small round ossuary hut of clay and stacked bones with a low dark doorway and a reed cap. Bones must read as bones from above: pale long bones in courses, a few skulls set into the clay.
    - In one corner, a twisted dead tree, black and bare.
    - The tone is grim, tended in a hurry, a little proud of itself. The good gods' version (`graveyard_good.glb`) is whitewashed, with flowers on the wall and a gold sun disc over the ossuary's door.
  - **Spec:** footprint 12 × 10 m (long side along X), origin at ground level in the centre, facing −Z.
    - 16 empty **`plot_0` to `plot_15`** `Marker3D`s in four rows of four, each the centre of a 0.9 × 2 m grave lying along Z, between x = −4.2 and +4.2 and z = −2.0 and +3.4. Plot 0 is front left. The game puts a grave mound (WI-23) on each plot in use, so leave the plots clear and flat.
    - An **`ossuary`** node holding the hut. The ossuary's collision is a 3 × 2.6 × 2.4 m box centred at (0, 0, −3.6). The rest of the yard is walked through.
    - The gate's outside point is (0, 0, 5.8).
    - Keep the ossuary's cap under a node named `roof` (WI-45). It doesn't burn; it can be smashed: standard PBR materials only.
  - **Budget:** the small-building row.
- **The wisps (`grave_wisps.tscn`):** looping, origin at the centre of a plot on the ground. A few pale motes and a thin mist rising off a grave and drifting a metre or two before fading, the souls' colour (`#DBCCFF`), faint. The game starts it on every plot on a Blood Night and stops it at dawn by setting `emitting`. Under 12 particles each, no lights. `CPUParticles3D`.
- **Sound:** WI-26 row `ossuary` (bones tipped into the ossuary when a grave is dug over).
- **Fidelity:** the 2003–2004 bar in the general specs.

### WI-81 · Rabbits, foxes, wolves, seals and crabs
- **Status:** merged 2026-12-12 and wired in with roadmap 78 (checked in the game at 9 to 12 m by day and at dusk). Delivered: five animals, 26 animated clips and three homes. [Renders and checks](docs/art/roadmap/README.md). Audio tracked separately in WI-26.
- **Camera follow-up (2026-12-13):** delivered for close-up review. The wolf, fox, seal and rabbit now have smoother shapes and separate baked coats. The rabbit is authored at 0.7 m and the crab at 0.4 m across. Both display multipliers have come out. [Compare the models and moving poses](docs/art/followup/README.md).
- **Asked for by Magpie (2026-12-12):** more wildlife with its own behaviour and places (design, roadmap 78; bible palette rows to come with the art). Each animal has a procedural placeholder in code. They follow the goat's and bear's conventions (WI-47, WI-60): origin at the feet, facing −Z, Y up, 1 unit = 1 m, standard PBR materials, clips in an `AnimationPlayer` played by the names below (clips not listed fall back to `idle`).
- **Slots:** `assets/models/animals/rabbit.glb`, `fox.glb`, `wolf.glb`, `seal.glb`, `crab.glb`; `assets/models/props/warren.glb`, `fox_den.glb`, `wolf_lair.glb`.
- **Order of work:** the wolf (it is seen most and is the scariest), then the seal, fox, rabbit and crab, then the three homes.
- **The wolf (`wolf.glb`):** a lean, rangy island wolf, about 0.8 m at the shoulder and 1.5 m nose to tail. Grizzled grey-brown with a dark saddle, a pale muzzle and belly, long legs and a bushy, low-carried tail. Hungry rather than noble; nothing from a famous wolf. The collision is a 0.5 × 0.8 × 1.4 m box; the hand holds it 0.8 m up. **Clips:** `idle`, `walk` (1.4 m/s), `run` (a loping gallop for 6 m/s), `strike` (a lunge and bite, landing 0.25 s in, about 0.6 s), `howl` (sitting, head thrown back, about 3 s), `held` (snapping and twisting, looping), `dead`. Under 3,000 triangles, a 1024² set.
- **The seal (`seal.glb`):** a grey, spotted island seal about 1.7 m long, plump, with front flippers and a pale belly. **Clips:** `bask` (lying on its side, a flipper lifting now and then; looping), `flop` (humping along the sand at 1 m/s; looping), `swim` (a sinuous body beat; looping; the game moves it in the water), `bark` (head up, barking, about 1 s), `held` (wriggling; looping), `dead`. The collision is a 0.5 × 0.5 × 1.6 m box. Under 2,500 triangles.
- **The fox (`fox.glb`):** a small, sharp island fox about 0.4 m at the shoulder and 0.9 m long with its tail. Sandy red with black ear-backs and a white tail tip, big ears. **Clips:** `idle`, `walk` (1.2 m/s), `run` (6.5 m/s), `pounce` (a high arcing leap onto prey, about 0.8 s), `sleep` (curled, tail over the nose; looping), `held` (looping), `dead`. Under 2,000 triangles.
- **The rabbit (`rabbit.glb`):** a brown-grey hare-like rabbit about 0.45 m long, long ears and a white scut that flashes when it runs. **Clips:** `idle` (sitting up, ears turning), `graze`, `hop` (1.5 m/s), `run` (a zigzag bolt for 8 m/s), `held` (kicking), `dead`. Under 800 triangles (up to 70 at once).
- **The crab (`crab.glb`):** a sand-coloured shore crab about 0.25 m across, one claw bigger than the other, eyes on stalks. Dozens are drawn at once, so the game draws it with one static mesh per crab and scuttles it in code. **Model one mesh, no rig, no clips.** Keep the legs splayed flat so a small side-to-side wobble reads as scuttling. Under 300 triangles, a 256² set.
- **The homes:**
  - `warren.glb`: a low grassy mound about 3 m across with three or four dark burrow mouths and scattered droppings and scratched earth. Origin at the centre on the ground. The game puts burrow mouths at the mound's edge, so model them there. Under 1,500 triangles.
  - `fox_den.glb`: a burrow under the roots of a fallen tree trunk, about 3 × 2 m, with a tumble of bones and feathers at the mouth. The mouth faces +Z. Under 2,000 triangles.
  - `wolf_lair.glb`: a hollow under an overhang of dark rock about 6 × 4 m and 2.5 m tall, its mouth on +Z, with gnawed bones and a scatter of fur. The game turns it to face downhill, like the bear cave (WI-60). The collision is a 5 × 2.5 × 3 m box centred 0.8 m behind the origin. A small-building budget.
- **Sounds:** WI-26 rows `wolf_howl`, `wolf_snarl`, `fox_bark`, `seal_bark`, `rabbit_squeal`, `crab_scuttle`.
- **Fidelity:** the 2003–2004 bar: fur and hide sculpted and baked to normal and AO maps, and clips at 30 fps with anticipation and follow-through.

### WI-82 · The sea and the shore: shoals, canoes, war canoes and drying racks
- **Status:** merged 2026-12-12. Wired in: the shoal, the fish net (with `writhe`), the drying rack, the fishing canoe, the net cast and the `paddle`, `cast_net` and `haul_net` clips (checked in the game close up and from the game's camera). The war canoes (theirs and the bleached one), the hull stages and `adze` are wired in too (roadmap 79, checked close up). Both crossing boats now carry the blessed `pennant` mesh with baked weave normals, occlusion and roughness on the dye, stitching and seam (2026-12-13). Delivered: both war canoes, fishing canoe, slipway, rack, net, effects and four clips. [Renders and checks](docs/art/roadmap/README.md). Audio tracked separately in WI-26.
- **Asked for by Magpie (2026-12-12):** fishing and boats fleshed out (design, roadmap 79). Everything has a procedural placeholder in code. The existing boat (WI-64) stays the crossing boat.
- **Slots:** `assets/models/boats/fishing_canoe.glb`, `assets/models/boats/war_canoe.glb`, `assets/models/boats/war_canoe_good.glb` (optional), `assets/models/boats/hull_stages.glb`, `assets/models/props/drying_rack.glb`, `assets/models/props/fish_net.glb`, `assets/effects/fish_shoal.tscn`, `assets/effects/net_cast.tscn`; villager clips `paddle`, `cast_net`, `haul_net` and `adze` in `villager.glb` (WI-06).
- **Fishing canoe (`fishing_canoe.glb`):** a small dugout about 4.5 m long and 0.7 m across, no sail, two paddles, a coiled net and a basket of fish in the bottom. It follows the boat's conventions (WI-64): origin at the waterline in the middle of the hull, bow towards −Z. Two seats at z = −0.9 and +0.9 m, 0.15 m up. Under 1,500 triangles.
- **War canoe (`war_canoe.glb`):** a long dugout about 12 m, outriggers on both sides, a tall carved prow (the god's eye in red, `#F2334D`, a fringe of fibre and teeth), shields lashed along the gunwales, and a red pennant on a short mast. It seats twelve in single file from z = −4.5 to +4.5 m, 0.2 m up. Menacing and a little proud of itself. The good gods' version is bleached, with a gold sun on the prow. Under 5,000 triangles, a 2048² set.
  - **`pennant` node (both boats):** a mesh the game shows only on a boat with blood on its bow (roadmap 79). Keep it a separate mesh in the god's red.
- **Hull stages (`hull_stages.glb`):** four sibling nodes `stage_0` to `stage_3`, all with the boat's origin and orientation, for the hull growing on the shipyard's slipway:
  - `stage_0`: a felled log with its bark half stripped.
  - `stage_1`: hollowed, rough adze marks and chips.
  - `stage_2`: shaped, with the outrigger poles lashed on.
  - `stage_3`: rigged, the mast stepped and the sail furled.
  - The game sets the one in progress at the slipway's head and scales it to the boat being built. Under 3,000 triangles each.
- **Drying rack (`drying_rack.glb`):** a frame of bark poles about 3 m long and 1.8 m high, hung with split silver fish. Four sibling nodes `fish_0` to `fish_3` each hold a quarter of the fish, and the game shows as many as the rack is full. Origin at ground level in the centre. The game sets one beside each fishing hut, at its +X end. Under 2,000 triangles.
- **Fish net (`fish_net.glb`):** a sagging net bulging with writhing fish, about 1.5 m across. The god's hand holds it when it scoops a shoal. Origin at the top, where the fist grips it. Optional clip `writhe` (looping). Under 2,000 triangles.
- **Shoal (`fish_shoal.tscn`):** looping, origin at the water's surface at the shoal's centre, built for a shoal 10 m across. The game scales it (0.6 to 1.4) by how many fish are left. Show dark darting shapes just under the surface, glints and flicks breaking it, and a few flecks of foam. The game also sends a few birds over it. Under 40 particles. It must work on the Compatibility renderer.
- **Net cast (`net_cast.tscn`):** a one-shot, about 1.5 s, origin on the water beside a canoe: a net flung out, spreading in a circle about 3 m across and slapping down with a ring of spray. Under 30 particles.
- **Villager clips (WI-06):**
  - `paddle`: sitting, a paddle stroke on alternating sides, about 1.2 s, looping.
  - `cast_net`: standing in a canoe, a twisting throw, about 1.6 s.
  - `haul_net`: hand over hand, leaning back, about 2 s, looping.
  - `adze`: kneeling at a log, an adze chopping in, about 0.9 s, looping, for boatwrights.
  - The game uses `work` until these exist.
- **Sounds:** WI-26 rows `net_cast`, `capsize`, `launch`, `paddle_loop`.

### WI-83 · Trades: the hunting lodge and the new jobs' clips
- **Status:** merged 2026-12-12. Wired in so far (roadmap 80, first part): the hunting lodge and its portrait, the carcass (scaled 0.5 to 1.2 by quarry), the `throwing_spear` on hunters, `sneak` while stalking and `throw_spear` for the throw. The lodge now has separate `meat_0` through `meat_5` meshes on its own rack (2026-12-13). Second part: the forage basket on foragers, `forage` while they pick and `tend` for healers at the pest house's mats. Last part: `wash` at the well at dawn, `eat` at the midday meal, `sit` on the doorstep at dusk and `call` for the parent calling the children in. All of WI-83 is now wired in. Delivered: lodge, portrait, props and seven new clips. Reuse sneak at two-thirds speed. [Renders and checks](docs/art/roadmap/README.md). Audio tracked separately in WI-26.
- **Asked for by Magpie (2026-12-12):** more villager roles and more of their day (design, roadmap 80). The game has procedural placeholders and falls back to older clips.
- **Slots:** `assets/models/buildings/hunting_lodge.glb`, `assets/ui/buildings/hunting_lodge.png`, `assets/models/props/carcass.glb`, `assets/models/props/forage_basket.glb`; villager clips in `villager.glb`; a `throwing_spear` mesh rigged to the right hand.
- **Hunting lodge (`hunting_lodge.glb`):** a low bark shelter with a steep reed roof open on the +Z side. Hides are stretched on frames beside it, a rack of spears and throwing sticks stands by the entrance, and a drying frame of meat strips and a goat skull sit on a post. Footprint 6 × 5 m (long side along X), origin at ground level in the centre, facing −Z, about 3.4 m tall. The collision is a 6 × 3 × 4 m box at the back; hunters drop their kill 0.8 m in front of the +Z edge. Keep the roof under `roof` (WI-45). It burns: standard PBR materials. A small-building budget.
- **Carcass (`carcass.glb`):** a dead animal slung over a hunter's shoulders: a limp rabbit, fox or seal shape, about 1 m long, simple. The game scales it per kind (0.5 for a rabbit, 1 for a seal) and holds it at the villager's carry point. Origin at its middle. Under 800 triangles.
- **Forage basket (`forage_basket.glb`):** a woven basket of crabs, shellfish, roots and berries, carried on the head. About 0.5 m across, origin at its base. Under 600 triangles.
- **Throwing spear:** a light spear about 1.6 m long, rigged to the right hand in `villager.glb` and named `throwing_spear`. The game shows it on hunters.
- **Villager clips (WI-06),** each with the fallback the game uses until it exists:
  - `sneak`: a crouched, stalking walk for 0.8 m/s, looping. Fallback `walk`, slowed.
  - `throw_spear`: a run-up step and an overarm throw, the spear leaving at 0.45 s, about 0.9 s. Fallback `strike`.
  - `forage`: stooping, picking at the ground and dropping into the basket, about 2 s, looping. Fallback `dig`.
  - `tend`: kneeling beside someone lying down and wiping their brow, about 3 s, looping. Fallback `pray`.
  - `sit`: sitting on the ground by a door, knees up, arms resting on them, an occasional stretch, about 4 s, looping. Fallback `listen` (WI-61).
  - `wash`: cupping water from a bucket to the face and shaking the hands, about 2.5 s. Fallback `idle`.
  - `eat`: sitting and eating from a bowl in the lap, about 3 s, looping. Fallback `listen`.
  - `call`: cupped hands to the mouth, calling across the village, about 1.5 s. Fallback `idle`.
- **Sounds:** WI-26 rows `spear_throw`, `call_home`.
- **Fidelity:** the 2003–2004 bar: clips at 30 fps with weight, anticipation and follow-through, and the wraps moving.

### WI-84 · Five new miracles
- **Status:** done, and wired in with roadmap 81 (2026-12-12): the icons are on the bar, the wave is scaled to the drag and moved up the shore, the swarm drifts with the wind, the rats scuttle round the store in code, and the terrors and the Call play where cast. Delivered: five icon pairs, five effects and the rat. [Renders and checks](docs/art/roadmap/README.md). Audio tracked separately in WI-26.
- **Earlier gameplay camera review (2026-12-12, Claude):** the wave, the terrors and the Call read well. Two don't read from the game's camera:
  - **Locusts:** at 60 m the swarm vanishes. The cards are too fine and the haze too faint against the grass, and even at 30 m it reads as a few scattered insects rather than a cloud. The game now lays a dense core of dark specks (`MiracleEffects.locust_core`) under the artist's swarm and darkens the ground beneath it. Asked for: a thick, dark-brown core that reads as one churning mass from 60 m, with the readable individuals kept round its edge. If the scene has its own particle node named `Core`, the game leaves it alone.
  - **Rats:** a 0.35 m grey rat is about five pixels at the closest zoom and lost against red earth from 55 m. The game now draws `rat.glb` at 2.5 times its size, 40 at once, packed close round the store. A darker, warmer coat would stand out better on the soil.
- **Camera follow-up (2026-12-13):** delivered the dark drifting `Core` and warmer near-black rats. Kept the game's rat size and count. [Camera captures](docs/art/followup/README.md).
- **Asked for by Magpie (2026-12-12):** more miracles (design, roadmap 81). Each has a procedural placeholder in code (`MiracleEffects` and `MiracleIcons`).
- **Slots:**
  - Icons: `assets/ui/miracles/tidal_wave.png`, `locust_swarm.png`, `plague_of_rats.png`, `night_terrors.png`, `call_of_the_wild.png`, each with an optional `<name>_anim.png` flipbook (the WI-70 spec).
  - Effects: `assets/effects/tidal_wave.tscn`, `locusts.tscn`, `rats.tscn`, `night_terror.tscn`, `call_of_the_wild.tscn`.
  - Model: `assets/models/miracles/rat.glb`.
- **Tidal Wave (`tidal_wave.tscn`):** looping while the wave runs. Origin at the middle of the wave's foot, facing the way it runs (−Z), built for a wave **10 m wide and 5 m high**. The game scales it on X to the drag's length (up to 60 m) and on Y to its height (4 to 7 m), and moves it up the shore itself.
  - Show a curling green-grey wall of water with a white crest breaking along its top, spray blown back off it, and foam and churning debris at its foot.
  - A mesh with an animated or scrolling material is welcome for the wall. Keep its material standard or a shader that compiles on Compatibility.
  - When the game stops it (`emitting` off on every particle node), it should collapse into foam and spray over about 2 s. Under 200 particles.
  - Colours: the bible's sea and surf rows.
- **Locusts (`locusts.tscn`):** looping, origin on the ground at the swarm's centre, built for a swarm **20 m across** and 2 to 8 m high. A churning brown-gold cloud of insects, thick at the core and ragged at the edges, with individuals readable at the closest zoom (a flipbook of wing-blurred locusts on cards). It must lean with the wind: `CPUParticles3D` with `local_coords` off. Stopped by `emitting`. Under 250 particles. Bible colour to add: locusts `#A68A40`.
- **Rats (`rats.tscn` and `rat.glb`):**
  - `rat.glb` is one rat about 0.3 m long with a naked tail. The game draws dozens of them pouring over the ground and scuttles them in code, so model **one static mesh, no rig**. Under 200 triangles.
  - `rats.tscn` is a one-shot, about 2 s, origin on the ground: the earth breaking open in a few places with a spray of dirt as the rats come up. Under 40 particles.
- **Night Terrors (`night_terror.tscn`):** a one-shot, about 3 s, origin on the ground at the village. A dark violet ripple runs out over the roofs to 30 m, with shadowy hands and faces rising off the huts and dissolving. Unsettling, not gory. The game adds its own flicker of light. Under 120 particles.
- **Call of the Wild (`call_of_the_wild.tscn`):** a one-shot, about 3 s, origin on the ground where it is cast. A ring of the god's red pulsing out along the ground in three rings to 200 m, with a column of torn mist rising and the shape of a howling muzzle half seen in it. Under 120 particles.
- **Sounds:** WI-26 rows `tidal_wave`, `locusts_loop`, `rats_loop`, `night_terror`, `god_howl`.
- **Everything must work on the Compatibility renderer.**

### WI-85 · Island events: the wreck, the trader's canoe, the plague ship and the comet
- **Status:** delivered for gameplay review. Both boats, the wreck and the [comet](assets/textures/sky/comet.png) are in their slots. [Island event views](docs/art/WI-85/events.jpg).
- **Asked for by Magpie (2026-12-13):** island events, things that happen to the island unbidden (design, "Island events"; roadmap 73; bible log and palette row "Comet"). Each has a procedural placeholder in code (`IslandEvents.make_wreck_visual`, `EventBoat.make_visual`, the comet in `shaders/sky.gdshader`). The sounds reuse `capsize` and `blood_moon` (WI-26).
- **Slots:**
  - `assets/models/props/wreck.glb`: the castaways' wreck.
  - `assets/models/boats/trader_canoe.glb`: the trader's canoe.
  - `assets/models/boats/plague_ship.glb`: the plague ship.
  - `assets/textures/sky/comet.png`: the comet.
- **The wreck (`wreck.glb`):** a dugout canoe smashed on the beach. The hull is broken in two and half buried in the sand, with a snapped mast and a torn reed sail trailing. Planks, a paddle and a split water jar are strewn round it, with tangled rope and a little seaweed. Origin on the sand in the centre, about 7 × 5 m, facing −Z (the sea side). The castaways sit dazed round it for 25 seconds, so keep a ring about 3 m out clear. It lies on the beach for five minutes, at any slope. Standard PBR materials; small-building budget.
- **The trader's canoe (`trader_canoe.glb`):** a long outrigger canoe from somewhere else, plainly not the island's: a carved, painted prow, a striped sail in ochre and red, and a deck stacked with bundles, baskets, jars and a rolled mat. Two traders at the paddles, painted on or modelled as simple seated figures. About 7 m long along Z, origin at the waterline in the middle, facing −Z (the way it paddles). The game bobs, turns and moves it, tips it over and sinks it when struck, so one rigid piece is fine. Standard PBR materials. Under about 5,000 triangles, a 1024² set.
- **The plague ship (`plague_ship.glb`):** the same size and rules as the trader's canoe, but wrong. A dark, waterlogged hull and a rag of sickness yellow (`#8C9938`) on the mast. Nobody paddles. Two or three figures are slumped in the bottom under wraps, and something hangs over the side. It must read from the god's camera as a boat to be afraid of: the yellow rag is the tell. Never gory.
- **The comet (`comet.png`):** 1024 × 256 RGBA, the head at the left edge (about 5% in, centred), and the tail streaming right to the far edge. The head is a hot, pale point, and the tail pale blue-white (bible: comet `#CCE6FF`), split into two or three thin streamers that fade to nothing. Transparent elsewhere. The sky shader lays it along the tail's direction, about 22° long and 9° across, and brightens it at night, so paint it at mid to high values with no sky in it.
- **Everything must work on the Compatibility renderer.**

### WI-86 · The Avatar, rebuilt to the bar: model, rig, clips and effects
- **Status:** rebuild delivered for visual review. Seven clips including `grab`, a 33,372-triangle articulated body, a 4096² map set and three effects. [Camera comparisons and limitations](docs/art/island-review.md).
- **Asked for by Magpie (2026-12-13):** the Avatar needs a high-quality art, model and VFX pass. It is the biggest thing the player ever makes, and it has to look it. This replaces WI-43's delivery at the same slots; everything in WI-43 (shape, scale, clips, timings, origins) still holds unless this item says otherwise. Bible: the Avatar row of the palette and the 2026-12-11 log line; the fidelity bar and "What fails the bar" in the general specs above.
- **Where it stands:** [close-ups of the current model in Godot](docs/art/WI-86/README.md). It is about 29,000 triangles of smooth, near-spherical blobs: a ball for a head, a ball for a chest, round fists and round feet. Its proportions are a heavy, upright mannequin, not the gaunt, stooped, long-armed giant WI-43 asks for. Because the albedo is plain, the game's procedural veins are what you see, and they stretch into broad pink smears at the closest zoom. Nothing about it says basalt, souls or the god's hand. It also falls short of the 2003–2004 bar: no sculpted plates, no normal or AO bake, and no anticipation in the clips.
- **Slots** (the same as WI-43, plus three new texture slots the game now reads):
  - `assets/models/miracles/avatar.glb`: the body, rigged and animated, with its full texture set in the `.glb` materials (albedo, normal, roughness, and AO in the occlusion slot). The game now keeps the normal, roughness and AO maps under its avatar shader (it used to keep only the albedo).
  - `assets/models/miracles/avatar_veins.png` (new): a vein mask in the body's UVs, white in the cracks and black on the plates, 4096² (2048² at the least), greyscale. When it is there, the glowing veins follow the sculpt's own cracks, pulsing and flaring with each stamp, instead of the shader's generic pattern. Paint it from the sculpt's crack cavities so the glow sits deep in the cracks, not on the plates.
  - `assets/effects/avatar_rise.tscn`, `assets/effects/avatar_stomp.tscn`, `assets/effects/avatar_dissolve.tscn`: the three effects, rebuilt as painted flipbooks (below).
- **The body:**
  - **Shape:** follow WI-43 and the bible exactly: one of the island's people grown to about **14 m**, gaunt and stooped, ribs and spine showing through the stone, arms too long (the hands nearly reach the knees), and hands that echo the god hand (WI-01): long, knuckled, clawed fingers, with the same menace and comedy. The head is mostly a dark hollow with two points of red deep in it, and the neck juts forward. Feet are broad and splayed, with long toes that grip. Make it plainly a wrong mortal, not a golem, a robot or a muscle-man. The silhouette must read from the high camera at 130 m as a hunched, long-armed walker.
  - **Material:** black basalt in plates. Sculpt the plates with real thickness, chipped edges, cooled-lava ropes and pitting, and cut deep cracks between them where the veins glow. The plates should follow the anatomy (ribs, shoulder blades, kneecaps, finger joints), so the body reads as a body made of stone. Add a few lighter, glassy obsidian faces that catch the light, and ash settled in the hollows. Keep the albedo dark but not flat black: mid-dark greys with a little cold violet in the hollows (the souls showing through) and warmer, scorched browns near the cracks. Keep lighting out of the albedo.
  - **Sculpt and bake:** a high-detail sculpt baked to the game mesh: normal, AO and roughness maps (rough on the plates, glassy on the obsidian faces, rougher still on the ash). Curves must read as curves at the closest zoom (14 m from its chest), and edges must be bevelled. One welded, closed mesh where it should be one (WI-76), with padded UVs and no black atlas gaps.
  - **Budget:** 30,000 to 40,000 triangles and a 4096² set (the bible's giant row). Only one is ever on screen.
  - **Spec (unchanged):** origin at the feet, facing −Z, Y up, 1 unit = 1 m, about 14 m tall (the game reads its height from the meshes' bounds, so no stray geometry above the head). Collision isn't needed. The game draws every surface with its own shader (veins, a violet rim of souls at the silhouette, and the burning edge of the dissolve from the head down), so don't rely on emission in the materials.
- **Rig and clips** (30 fps, in one `AnimationPlayer`, by these names). Give every clip anticipation, follow-through and weight: this thing weighs as much as a hill.
  - `rise` (about 5 s): clawing up out of the ground. Hands first, gripping the earth, then the head and shoulders hauled up, a knee, and the last heave to standing. The game lifts the body as it plays.
  - `idle` (looping): looming and breathing slowly, the head turning to scan, fingers flexing, a small sway.
  - `walk` (looping, made for **3.2 m/s**, about one step every 1.1 s): a heavy, lurching, stooped stride, knuckles swinging low. Plant each foot hard with a little settle.
  - `stomp` (about 1.3 s): the right foot raised high, held for a beat, and slammed down **0.6 s** in, about 3 m in front of the origin, where the game kills. Show the impact through the whole body.
  - `roar` (about 2.5 s): the head thrown back, the jaw hollow gaping, the arms flung out and the fingers spread, the chest heaving.
  - `dissolve` (about 4 s): sagging, dropping to its knees and slumping forward as the shader burns it away from the head down.
  - **Optional:** `grab` (about 1.5 s): reaching down, closing a hand on something, and lifting it to the hollow face. Say so here if you add it and the game will use it for some kills.
  - Check every clip at the closest zoom: no stretching, popping or plates sliding apart.
- **The effects** (painted flipbook sprite sheets, 4 × 4 or 8 × 8 frames at 512² to 1024², soft where they meet the ground). Keep WI-43's origins, timings, particle limits and the game's free times.
  - **Rising:** the ground splitting open in a ring about 5 m across, chunks of earth heaved up and sliding into the hole, the god's red (`#F2334D`) glowing up through the cracks, a ground-hugging wave of dust rolling out, and pale souls (`#DBCCFF`) streaming in from 20 m out, faces and hands half-seen.
  - **The stamp:** a ring of dust and grit thrown out along the ground to about 7 m, a few clods, a flash of red in the cracked ground under the foot, and a shock ring that reads from the high camera. It plays every couple of seconds while the Avatar hunts, so it must not tire: two or three variants chosen at random are welcome (`avatar_stomp_2.tscn`, …; say so here).
  - **Coming apart:** a ragged band of white-gold fire (bible: "burning white-gold where it comes apart") travelling down the body, ash and glowing flakes peeling off and falling, and the freed souls rising away, slow and relieved. The origin is at its feet, and it spans the full 14 m height.
  - Everything must work on the Compatibility renderer.
- **Sounds** are WI-26's `avatar_rise`, `avatar_stomp`, `avatar_roar` and `avatar_dissolve` rows, unchanged.
- **The check before delivering** (the general specs' five steps, with these renders under `docs/art/WI-86/`): the closest zoom (about 14 m, at the chest and at the hands), the game's camera at 60 m and 130 m, by day and by night, each clip mid-motion, and each effect at its peak. Put each beside the matching "before" render in `docs/art/WI-86/`. The new one must be plainly better in every view.

### WI-87 · The dread champion: its wisps, and its own look
- **Status:** delivered. `champion_dread.glb` and `dread_aura.tscn` are in the slots the game reads. [Day and night views](docs/art/WI-87/champion.jpg).
- **Asked for by Magpie (2026-12-13):** undead soldiers fight in the arena, and an undead winner becomes a "super undead soldier", the **dread champion** (design, "Spending people", The arena; bible log). The game shows it as the champion's model (the `champion.glb` slot) tinted with the undead's grey-green, with a placeholder of cold green wisps rising off it (`Effects.dread_aura`). Bible colour: raising `#73D98C`.
- **Slots:**
  - `assets/effects/dread_aura.tscn`: the wisps.
  - `assets/models/villagers/champion_dread.glb` (proposal, below).
- **The wisps (`dread_aura.tscn`):** looping, built at 1 m scale with the origin at the champion's middle (the game parents it 1 m up on the model). It's a cold, sickly green haze clinging to the body: thin wisps curling up off the shoulders and the crown and trailing from the spear arm, with a faint mist round the feet, and here and there a pale face or a reaching hand. It should read from the god's camera at 60 m as "that one is wrong" without looking like a miracle. Use `CPUParticles3D` with `local_coords` off, so it trails as the champion walks; the game stops it by setting `emitting` off on every particle node and frees it a second later. Paint the flipbook (4 × 4 frames, 512²) soft and translucent, and add no lights. There are at most a handful on the island, so keep it under 40 particles. It must work on the Compatibility renderer.
- **Its own look (proposal):** a `champion_dread.glb`, the champion (the `champion.glb` rig and every clip, the same names and bones) as something dead that won anyway. Grey-green skin drawn tight, the horned crown cracked and one horn snapped, the pelt rotten and hanging in strips, the ribs showing, stitches or binding cord where the arena's blows were taken, and the spear's head blackened. The eyes are two points of the raising green. The game would use it for dread champions in place of the tinted champion. Say so here when it's in the slot and it will be wired in.
- **Fidelity:** the 2003–2004 bar in the general specs, at the closest zoom and from the game's camera, by day and by night.

### WI-88 · Far stages (levels of detail) for buildings and trees
- **Status:** delivered for review. [All 70 distance stages and comparisons](docs/art/island-review.md#wi-88--distance-stages) cover 32 buildings and three trees. Field rows follow the crop and terrain. Dry crowns, rising storeys and monument stages follow their full models. Hut windows use the original glow cards through LOD1.
- **Asked for by Magpie (2026-12-13):** big settlements were getting slow, so every building and tree now swaps to simpler versions of itself as the camera pulls away (design, "Levels of detail"; bible log). The game shows the full model out to **110 m** from the camera, **LOD1** from there to **240 m**, and **LOD2** beyond (Balance `LOD_NEAR`, `LOD_FAR`). It builds both stages itself from the full model: every part merged into one mesh in its materials' colours and snapped to a 0.3 m (LOD1) or 0.6 m (LOD2) grid, shaded flat, with no textures, and LOD2 casts no shadow. That works, but an artist does it better, above all on the models that stand by the hundred.
- **Slots:** beside each model's own file, the same name with `_lod1` and `_lod2`: `assets/models/buildings/house_lod1.glb` and `house_lod2.glb`, `well_lod1.glb`, `props/tree_pine_lod1.glb`, and so on. Each file replaces the game's own stage for that model, and either may come without the other.
- **Order of work** (most common first): the hut (`house`), the two trees, the field (`field`, which has no stages yet: say how its crops should thin from afar), the well, the granary, the storehouse, the tenement, then the rest.
- **Spec:**
  - The same origin, facing and scale as the full model, and the same footprint and height: the game swaps one for the other in place, so nothing may move or jump at the boundary.
  - **LOD1** (seen from 110 to 240 m, where a hut is 15 to 35 pixels across): about a quarter of the full model's triangles, at most **2,000** for a hut and **1,000** for a tree. One material on a small atlas (256² to 512², albedo only, the light kept out of it, darker in the creases as the full model's AO makes it), so the whole stage is one draw. Keep the silhouette: the roof's shape and overhang, the smoke hole, the chimney, the canopy's outline. Drop what can't be seen: cords, pots, door frames, the inside.
  - **LOD2** (240 m and beyond, a few pixels to a dozen across): **50 to 200** triangles, one material, vertex colours or a 64² to 128² swatch. A massing model: the walls as a block, the roof as its one or two big planes, a tree as a trunk and one closed crown. It casts no shadow.
  - **Roofs:** keep each stage's roof (a tree's crown) as a separate mesh, or a node holding the roof's meshes, named `roof` (a tree's may be named `leaves…`): the game hides it when the full model's roof falls in or the tree burns, and blackens the rest when it burns.
  - **Variants:** if the full model has look variants (`variant_0`, `variant_1`…, as the hut does), give each stage the same variants under the same names; the game shows the one the full model shows.
  - **Night:** the huts' `window_glow…` cards show through LOD1 too (out to 240 m), so leave the openings where the full model has them, or put matching `window_glow…` cards in LOD1 and say so here.
  - **Trees:** leaf cards may stay alpha-cut in LOD1 (a handful of big cards on the atlas); in LOD2 the crown should be one closed, opaque shape.
- **Fidelity:** a stage must not look worse than the game's own from its distances. Check each from the game's camera (about 50° down) at 120, 180, 260 and 400 m, by day and by night, beside the full model and the game's stage (`tools/bench_settlement.gd` builds a big village for this; move the file aside to see the game's stage), and attach the renders under `docs/art/WI-88/`.

### WI-89 · Resource icons for the top bar
- **Status:** delivered for review. All 17 resource PNGs are in place. [Top bar comparisons](docs/art/island-review.md).
- **Asked for by Magpie (2026-12-13):** a UI polish pass replacing the top bar's line of text with one bespoke icon per resource (design, "The interface"; bible log and palette, "Interface"). The bar is now two centred rows of chips, each an icon and its number: the village's stock above (wood, stone, food, herbs, followers, beds and the troubles when there are any), its mood below (fear, despair, devotion, hope, the prophet, a Blood Night, a feast). Hovering a chip shows what it means. The stock chips flash gold when the number rises and red when it falls.
- **Slots:** `assets/ui/resources/<name>.png`, one per name below. Each replaces its placeholder on its own, in any order.
- **Spec:**
  - **256 × 256** PNG, transparent background, the figure filling about 80% of the square, centred (the WI-70 rule: painted at twice what a 1600 × 900 screen needs, so the outline survives being shown at half).
  - The game draws them about **28 px** across on the dark panel (WI-70 `panel.png`), at the left of a pale 18 px number. So keep them flat and bold: one figure, two or three values, thick shapes, nothing finer than about a twelfth of the square.
  - **In full colour, in each one's own colour** (the table: the placeholders use the same), lit from the top left with a little depth (a lit edge, a shadowed underside) like the WI-70 miracle icons, and a **dark outline** (`#1A1214` or near it, about 8 px at 256²) so it reads on the dark panel and through the gold or red flash the game gives a changing stock. The game doesn't tint them.
  - The scratchy, hand-made family of the miracle icons (WI-44, WI-70), the curse marks (WI-41) and the sigil (WI-39). No real-world currency, religious or occult symbols, and nothing that looks like another game's resource icons.
  - The order of work: the stock five first (the player reads them all game), then the mood four, then the rest.

| Name | Colour | What it shows (the placeholder's idea; better ideas welcome) |
|---|---|---|
| `wood` | `#B07A45` | Two or three cut logs stacked, the ends showing rings. |
| `stone` | `#A39D94` | A squared block of island rock with a loose stone beside it, tool marks on the face. |
| `food` | `#E8C46A` | A clay bowl heaped with millet (or a bowed head of millet over it). |
| `herbs` | `#7FA65A` | A sprig of bitter leaves tied at the stem with fibre. |
| `followers` | `#D9A37A` | Three heads and shoulders in a huddle, the middle one taller. |
| `beds` | `#C9AE78` | The hut's front: a curved reed roof over a dark doorway (WI-33's silhouette). |
| `cots` | `#D9C7A3` | A sling cradle of barkcloth hung from a crossed pole. |
| `hungry` | `#C98A3A` | An empty bowl with a crack down it. |
| `sick` | `#A6B347` | Blobs of miasma rising (the pestilence icon's haze, smaller and sicker). |
| `broken` | `#948AA8` | A figure sitting hunched, head in hands. |
| `fear` | `#B3A6D1` | One wide, staring eye. |
| `despair` | `#E0E0ED` | A single falling tear, pale and heavy. |
| `devotion` | `#F2334D` | Two raised arms reaching up, open-handed (the god's red). |
| `hope` | `#FFD161` | The good god's sun on the horizon, a few short rays (the shrine's disc, WI-20). |
| `prophet` | `#C41F38` | The prophet's staff: a crooked stave crowned with thorns round an eye (WI-42). |
| `blood_night` | `#F2291F` | A red moon with drops running off its lower edge. |
| `feast` | `#FF9E4D` | A bonfire with a bowl or a bone beside it (the Feast of Fear, WI-39). |

- **Fidelity:** check them in the game at 1600 × 900 and at 1280 × 720 (the screenshot tool, "Running the project"), on the panel by day and by night and mid-flash, beside the placeholders (move the file out of its slot). Each must be plainly better than its placeholder and read as what it is at 28 px without its tooltip.

### WI-90 · Combat clips: guard, a second blow, a hit and a dodge
- **Status:** delivered for review. The three character rigs now have guard, strike_2, hit and dodge. [Godot comparisons](docs/art/WI-90/README.md).
- **Asked for by Magpie (2026-12-13):** better combat animations (design, "War", How a fight looks; bible log). Fighters now hold a guard between blows, every blow winds up and lunges, a blow that doesn't kill is dodged or knocks the one struck back with a spray of grit, and the slain topple over away from the blow. The game makes each of these by moving and turning the whole model over whatever clip plays, which reads from the high camera but can't bend a knee or swing an arm. Real clips are what lift it to the bar.
- **Slots:** four new clips in the `AnimationPlayer` of `assets/models/villagers/villager.glb` (WI-06), and the same four in `champion.glb` (the champion's own model). Each is used as soon as it is there, by these names:
  - **`guard`** (about 2 s, looping): on the balls of the feet, knees bent, weight shifting from foot to foot, the spear held level in both hands at the foe (the bow or torch held ready where those show), the head steady and the eyes on the foe while the body sways. Played between blows while standing; the game still weaves the body a little side to side, so keep it in place. Fallback: `idle`.
  - **`strike_2`** (about 0.6 s, like `strike`): a second blow from the other side, a backhand slash or a downward stab, so that blows alternate. The game plays `strike` and `strike_2` by turns, and still adds its own wind-up turn and lunge (about 0.4 m forward at 0.28 s), so keep the feet planted and the blow landing at about 0.25 s. Fallback: `strike` every time.
  - **`hit`** (about 0.45 s): struck in the chest from in front: the head snapping back, the shoulders thrown back, one arm flung out, a stagger of half a step and back to guard. Keep it in place: the game pushes the whole body 0.3 m away from the blow and turns it to face the blow first, so a blow from any side reads; with the clip there it no longer rocks the body itself. Fallback: the game's rock and shudder.
  - **`dodge`** (about 0.42 s): ducking and leaning away to the left under a blow, the head down, the arms in, then up again. Keep it in place: the game slides the body sideways 0.5 m (to either side, mirroring isn't needed) and back. Fallback: the game's duck and lean.
- **Fidelity:** the 2003–2004 bar in the general specs: anticipation and follow-through, the wrap, cloth and pelt moving with the hits. Check each clip at the closest zoom and from the game's camera at 60 m in a raid and in the arena (`tests/test_combat_anim.gd` sets up a bout), beside the game's own moves (take the clip out to see them).
- **Proposals welcome:** a `stagger` for a champion taking a wound (heavier and slower than `hit`), a `fall` the game could play as the body topples (it tips the whole model backwards over half a second from upright to lying, so the clip would need to end on `dead`'s pose), or a `taunt` for the arena between blows. Say so here and they will be wired in.

### WI-91 · Carried loads: wood, stone and food
- **Status:** delivered for review. All three overhead loads use the shared yard atlas. [Godot comparisons](docs/art/WI-90/README.md).
- **Asked for by Magpie (2026-12-13):** the food, wood and stone villagers carry need a full graphics pass: new models, materials and UV maps. Carrying is the commonest sight in the village: every woodcutter, quarrier, farmer, fisher and builder walks back and forth with a load held overhead, dozens at once, so these three are seen more than most buildings.
- **Slots:**
  - `assets/models/props/carry_wood.glb`: a woodcutter's or builder's load of wood.
  - `assets/models/props/carry_stone.glb`: a quarrier's or builder's load of stone.
  - `assets/models/props/carry_food.glb`: a farmer's, fisher's or porter's load of food (the good villages' porters carry it too).
- **How the game uses them:** the model is parented to the villager and placed **1.95 m above their feet**, on the raised hands over the head (WI-06's `carry` clip, which holds the arms up). It isn't scaled, turned or tinted, and shows only while that load is carried. Each load is 20 units of the resource. The same loads are carried by the good gods' people (in bleached cloth), the undead (arms out in front) and the god's own followers, so nothing on them should belong to one side.
- **Spec (all three):** origin at the **centre of the load's underside**, where it rests on the hands; Y up; the long side along **X** (across the shoulders), facing −Z like the villager. Keep each within about 1.4 m along X, 0.6 m along Z and 0.6 m tall, so it sits over the head without hiding the villager from above. Each must read **at 60 m from the game's camera** by silhouette and value against red earth and grass: what is carried should be obvious at a glance.
  - **Wood:** a bundle of four to six split logs and branches, lashed with fibre in two places, about 1.3 m long and 0.4 m across. Pale cut ends with rings, dark bark with lichen and peeling strips, a twig or two sticking out.
  - **Stone:** three or four rough-cut blocks of the island's grey stone (one of dark basalt) in a woven fibre sling or on a coiled head pad, about 0.55 × 0.45 × 0.5 m. Tool marks and chipped edges, pale dust in the cracks.
  - **Food:** a broad woven basket (the forage basket's family, WI-83) heaped with millet heads, yams and a gourd, or with silver fish when the game asks for it (propose a `carry_fish.glb` here if you want the catch to look different and it will be wired in). About 0.6 m across and 0.4 m tall.
- **Materials, shaders and UVs:** standard PBR materials (albedo, normal, roughness, AO; no custom shaders, so they light and fog like everything else). Proper UV maps: no stretched or smeared texels on the cut ends and lashings, islands padded (WI-76), texel density matching the villager's at the closest zoom. A texture set of 512² each, or one shared 1024² atlas for all three (preferred: one material, fewer draws). If a load should sway, settle or vary (a log or two shifting, the basket's contents different from load to load), propose a clip or `variant_0`… sibling nodes here and the game will pick one per carrier.
- **Budget:** under about 600 triangles each; dozens are carried at once. The far stages are the game's own (WI-88), so no hand-made LODs are needed.
- **Fidelity:** the 2003–2004 bar in the general specs; check each at the closest zoom on a walking villager and from the game's camera at 60 m, beside the placeholder (move the file out of its slot to see it), by day and by night.

### WI-92 · Building materials stacked at sites
- **Status:** delivered for review. Both site piles have four cumulative layers. [Godot comparisons](docs/art/WI-90/README.md).
- **Asked for by Magpie (2026-12-13):** the piles of wood and stone that sit by a building waiting to be built need to be textured properly and look good. Every site the player or a good god starts has them, so a growing village always shows a few.
- **Slots:** `assets/models/props/site_pile_wood.glb` and `assets/models/props/site_pile_stone.glb`.
- **How the game uses them:** a site that needs wood or stone puts a pile of each beside its **−X side**, 1 m outside the footprint, the piles 1.6 m apart along Z (WI-10's scaffold marks the footprint). A pile grows as carriers bring the material and shrinks as the builders use it up, empty at the start and gone when the building is done. The game shows that through **stages**: child nodes named `stage_1`, `stage_2`, … (four or five recommended), shown one after another, each kept once shown, so `stage_1` alone is the first load dropped and all of them is the full pile. Model each stage as the layer it adds (the next course of logs, more blocks on the heap), not as a whole pile. Without stages the game scales the whole model from 40% to 100%, which squashes the texture, so please use them.
- **Spec (both):** origin at ground level in the centre of the pile, Y up, its long side along Z; about **1.4 × 1.0 m** and up to about **1 m tall** when full, sitting on uneven ground (let the bottom run a few centimetres below the origin). Standard PBR materials only. It sits beside the scaffold and the rising building (which the game draws squashed from 0 to full height), so it should belong with them: the island's bark, fibre and stone (WI-04 and WI-46 materials, and the shared materials in `assets/models/materials/`, may be reused).
  - **Wood:** squared timbers and logs stacked crosswise in courses on two bearers, cut ends showing pale rings, bark on the round ones, a lashing or a wedge holding the stack, chips and bark curls at its foot.
  - **Stone:** dressed blocks stacked in a rough cube with rubble and smaller stones heaped against it, a slab or two of dark basalt, chips and grey dust on the earth round it.
- **Texturing:** UVs laid out properly for each piece, with no stretching on the cut ends and block faces, islands padded (WI-76) and texel density matching the buildings beside them; baked normal and AO maps; a roughness map that tells fresh cuts and dust from weathered bark and stone. One 1024² set shared by both piles, or 512² each.
- **Budget:** under about 1,500 triangles per pile with all its stages shown. Several sites can be open at once, more now that the good gods build several buildings at a time.
- **Fidelity:** the 2003–2004 bar in the general specs; check both at the closest zoom beside a site and from the game's camera at 60 m, at a third, two thirds and full, beside the placeholder blocks (move the file out of its slot to see them).
- **Proposals welcome:** a pile for the other things a site might wait for later (reed bundles for roofs, clay in baskets), or a carrier's dropped load lying where it fell; say so here with a slot.

### Coming later (not ready yet)
Further miracle effects. Each gets a work item with a slot and specs once its system exists in code.
