# Divine Malice: design

Game systems, controls and the build order. Tone, style and conventions live in the [project bible](bible.md).

## Core loop

Food and housing produce **births**, which produce **people**. People do two things:
- **Work:** they gather wood, stone and food, and build more homes.
- **Get spent:** in sacrifice, rituals and war, which produce **belief**, which powers **miracles**.

Miracles create **fear**, which increases worship and work, and they win over or destroy rival villages.

The tension: terror increases output now, but despair lowers the birth rate. Squeezing the population hard gives you power quickly and risks burning it out. Keeping the breeding stock content is slower and steadier. Both strategies must be viable, and going all-in on terror must be legitimate.

## Systems

### Belief and influence
- **Belief** is the god's mana. Worshippers praying at the temple produce most of it, and fear multiplies how much they produce (up to three times for a terrified worshipper). Every adult also mutters a little belief your way, temple or not.
- **The temple** is unique, expensive (40 wood, 60 stone) and holds up to 12 worshippers. Order followers to it, or drop them by it, to make them worshippers.
- **Influence** is the area within 45 m of any of the village's buildings, and 90 m of the temple. You can only build inside it, and miracles will only work inside it. A red ribbon on the ground shows its edge while placing buildings.

### Fear and despair
- Every villager has **fear** and **despair**, from 0 to 1.
- **Fear** comes from what villagers see: a death nearby (starvation frightens less than a splat), a neighbour picked up by the hand, being picked up themselves, or something thrown crashing down near them. Miracles will add more. Fear fades over a few minutes.
- Fear makes villagers work and walk up to 60% faster and pray up to three times as hard. Frightened villagers flinch and tremble.
- **Despair** grows while fear stays above half, and fades slowly once it drops. It drains the colour from a villager's clothes and lowers their house's birth rate (to a tenth at full despair).
- At 85% despair a villager **breaks**: they drop their work and sit staring until despair falls to 60%. Later: despairing villagers defect to the good gods or riot, and broken villagers make the most valuable sacrifices.

### Economy and city-building
- **Resources:** wood (from forests, which grow back slowly; the hand can also deliver uprooted trees), stone (quarries and outcrops; the hand can carry boulders), food (fields and fishing).
- **The storehouse** holds a settlement's resources. Goods are physically carried, so where you place buildings matters.
- **Buildings:** houses (wood and stone), storehouse, fields, woodcutter's camp, quarry, temple, altar, barracks.
- **Construction:** place a blueprint, then builders deliver materials and build it. The hand can drop materials straight onto the site.

### Population
- **Meals:** every villager eats 3 food from the store every 90 seconds, wherever they are. With the store empty they go hungry, and after three missed meals they starve.
- **Homes:** villagers move into the nearest house with a free bed (4 per house). The village starts with three houses, leaving two spare beds so that children start arriving straight away.
- **Births:** a house with at least two adults and a free bed has a child roughly every 75 seconds, as long as the store holds 12 food (a birth costs 6). Despair slows this down.
- **Children** are small, can't take jobs (orders only move them) and grow up after 4 minutes. They can still be picked up, thrown and, later, spent.

### Spending people
- **Sacrifice:** one villager on the altar gives a burst of belief.
- **Rituals:** a group of villagers is consumed to power a great miracle.
- **War:** villagers become soldiers and attack rival villages, which is conquest as an alternative to conversion.
- **Undead labour:** Raise the Dead turns corpses into workers who don't eat.

### Miracles (first set)
- **Fireball (25 belief):** appears in the hand and is thrown like anything else; a gentle release just drops it. It bursts on whatever it hits first. Villagers at the centre burn to death; those nearby are flung through the air (and may die on landing); loose rocks and logs are thrown about; everything flammable in the blast catches fire. In the sea it fizzles.
- **Lightning (12 belief a strike):** strikes where the hand points; hold the button to keep striking. Kills whoever it hits, knocks down those beside them and sets things alight.
- Casting needs the hand to be inside the god's influence, and enough belief. Every miracle frightens everyone who sees it (fear 0.3 within 50 m).
- **Pestilence:** spreads from villager to villager.
- **Raise the Dead:** corpses become undead labourers.

### Weather and the elements (draft)
Weather is a major system. It is always there, the player shapes it directly, and it combines with miracles.

- **The weather simulation:** a global wind (direction and strength), plus moving weather objects such as clouds, rain clouds and storm fronts, carried by the wind. Moisture and temperature set the general climate: wet, dry, hot, cold.
- **Direct influence:** the god can push the weather around:
  - Grab a cloud with the hand and drag it somewhere.
  - Summon wind in a chosen direction.
  - Seed rain or a storm.
  - Bring on a heatwave or a cold snap.
  Physical first: clouds are objects the hand can take hold of.
- **Combinations:** the point of the system is that elements multiply each other:
  - Wind fans fire. Flames spread downwind, faster in strong wind.
  - Drought makes everything burn and makes crops fail. Rain puts fires out and waters fields.
  - A storm cloud plus Lightning gives free, repeated strikes.
  - Wind carries Pestilence downwind, through villages.
  - A gale knocks villagers over and blows thrown objects further.
  - Fog hides your work from onlookers: less awe, but quieter cruelty.
  - Freezing turns the sea's edge to ice villagers can walk on, or fall through.
- **Fire** is a system of its own (step 7). Anything flammable burns for a while, then burns out; while it burns it can set its neighbours alight. The chance depends on their flammability and distance, the wind (fire reaches further downwind and hardly at all upwind), dryness (drought) and wetness (rain, which also shortens fires). What burning does:
  - **Trees** (very flammable) end as black, leafless snags with a third of their wood.
  - **Fields** burn quickly and lie fallow for a few minutes before the crops come back.
  - **Houses** burn down, leaving a scorch mark and a homeless family.
  - **Construction sites** go up with everything delivered to them.
  - **The storehouse** doesn't burn down (the village couldn't survive it) but loses 40% of its wood and food, and can't catch again for two minutes.
  - **The temple** is stone and doesn't burn.
  - **Villagers** catch from flames beside them. A burning villager drops everything and runs, for the sea if it's near enough to see, otherwise wherever panic takes them. Reaching the water puts them out; otherwise they die after about seven seconds. Everyone nearby is frightened.
- **Weather as a resource:** a good god's village in a drought is ripe for a fire. Your own fields need rain. Timing your weather is part of being a competent tyrant.
- **Open questions:** which weather is free to change and which costs belief? How fast should weather change on its own? Are there seasons?

### Rival good gods
- Their villages have **devotion** to their god.
- Your displays of power, seen by their villagers, build **awe** of you. When awe overtakes devotion, the village converts.
- The good god fights back with healing, shields and missionaries.

## Controls

**Left mouse: the physical hand**
- Hold on an object or a villager to grab it. Release to drop it, or flick the mouse to throw.
- Set a villager down gently next to a tree, boulder, field, the storehouse or the sea, and they take that job. On open ground they keep their job and look for work around the new spot.
- Drag on empty ground to drag the land. Double-click to fly the camera there.

**Right mouse: the commanding hand**
- Click a follower to select them. Drag a box to select a group. Shift adds to the selection. Esc clears it.
- With followers selected, right-click a target to give the obvious order: a tree, a boulder, a field, a building site, the temple, the sea, the storehouse, or open ground to walk there and wait.

**Building**
- B opens the build menu. Pick a building with its button or number key.
- A ghost follows the pointer: green where it can go, red with the reason where it can't. Left-click plans it, R rotates it, Shift plans several, right-click or Esc stops.
- A planned building is a construction site. Idle villagers are drafted as builders (up to two builders at a time). Builders fetch the materials from the store, carry them to the site and then build. The hand can drop uprooted trees and boulders on a site to deliver them directly. Right-click a site with followers selected to make them builders.

**Camera**
- Middle-drag rotates and tilts. The wheel zooms towards the cursor.
- WASD or arrow keys pan. Q/E rotate. Home returns home.

**Miracles**
- The miracle bar sits bottom left. 1 takes up Fireball, 2 Lightning; pressing the same key again puts it away, as do right-click and Esc. While a miracle is in hand the hand glows its colour and the influence edge is shown.
- Fireball: left-click to make one in the hand, then throw it (or let go to drop it).
- Lightning: left-click to strike under the hand; hold to keep striking.
- The build menu's number keys take priority while it is open.

**Planned**
- Ctrl+1 to 9 saves a control group (the number keys are now the miracle bar; control groups will need another binding).
- Every binding can be remapped.

## Build order

- [x] **1. Island, camera and hand.** Procedural island with water, a god camera, and a hand that grabs and throws boulders and uproots trees. Asset slots for the hand, trees and boulders.
- [x] **2. Villagers and jobs.** Woodcutters, quarriers, farmers and fishers gather into the storehouse. The hand can grab villagers, drop them onto a job or throw them: hard landings, deep water and flying boulders are fatal. The commanding hand selects and orders. Resource bar, selection panel and message feed. *Awaiting Magpie's playtest.*
- [x] **3. Construction.** Build menu and placement ghost, construction sites, builders fetching and delivering materials, houses and new fields. Grid pathfinding: villagers walk around buildings and water.
- [x] **4. Population.** Meals from the store, starvation, homes, births, children growing up, the housing limit. Three starting houses.
- [x] **5. Faith.** Temple, worshippers, belief (with a passive trickle from everyone), influence and its outline.
- [x] **6. Fear and despair.** Witnessed deaths, grabs and crashes frighten villagers; fear speeds work and worship; lasting fear becomes despair, which slows births and breaks people.
- [x] **7. First miracles and fire.** Fireball and Lightning on a miracle bar, paid for with belief and limited to the influence. Fire spreads through trees, fields, buildings and villagers, with wind, dryness and wetness hooks ready for the weather. Burning villagers run for the sea.
- [ ] **8. Weather.** Wind, clouds, rain, storms, drought. The hand can move clouds; weather combines with fire and lightning.
- [ ] **9. Sacrifice.** The altar and group rituals.
- [ ] **10. Plague and undeath.** Pestilence (carried by the wind) and Raise the Dead.
- [ ] **11. The good god.** Rival villages, awe and conversion.
- [ ] **12. War.** Barracks, soldiers, attacking villages.
- [ ] **13. First complete loop.** On-screen interface, winning and losing, a tuning pass.

**Known gaps**
- Felled trees don't grow back yet, and burnt trees stay as snags until they are chopped.
- Nobody fights fires yet. Villagers could carry water, or the god could drop rain on purpose (step 8).
- Miracle effects are particles and lights; there is no sound yet.
- Production is generous: the store fills far faster than the village can use it. Rebalance once miracles and sacrifice give belief and people a use.
- Villagers eat from the store wherever they are. Walking home or to the store to eat would be more physical, at the cost of a lot of walking.
- Paths use a 2 m grid, so walkers keep a little more clearance from walls than they need. Villagers don't avoid each other.
