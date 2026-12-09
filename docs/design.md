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
- **Belief** is the god's mana. Worshippers praying at the temple produce it, and fear multiplies how much they produce.
- **Influence** is the area around your worshippers' settlements. Miracles can only be cast inside it.

### Fear and despair
- Every villager has **fear** and **despair**.
- Fear raises worship and work output.
- Despair builds up under sustained terror. Despairing villagers have fewer children, defect to the good gods, or riot.
- Broken villagers make the most valuable sacrifices.

### Economy and city-building
- **Resources:** wood (from forests, which grow back slowly; the hand can also deliver uprooted trees), stone (quarries and outcrops; the hand can carry boulders), food (fields and fishing).
- **The storehouse** holds a settlement's resources. Goods are physically carried, so where you place buildings matters.
- **Buildings:** houses (wood and stone), storehouse, fields, woodcutter's camp, quarry, temple, altar, barracks.
- **Construction:** place a blueprint, then builders deliver materials and build it. The hand can drop materials straight onto the site.

### Population
- Couples living in houses have children while there is spare housing and food.
- Children grow up over a few minutes before they can work or be spent.

### Spending people
- **Sacrifice:** one villager on the altar gives a burst of belief.
- **Rituals:** a group of villagers is consumed to power a great miracle.
- **War:** villagers become soldiers and attack rival villages, which is conquest as an alternative to conversion.
- **Undead labour:** Raise the Dead turns corpses into workers who don't eat.

### Miracles (first set)
- **Fireball:** held in the hand and thrown.
- **Lightning:** aimed; click and hold to keep striking.
- **Pestilence:** spreads from villager to villager.
- **Raise the Dead:** corpses become undead labourers.

### Rival good gods
- Their villages have **devotion** to their god.
- Your displays of power, seen by their villagers, build **awe** of you. When awe overtakes devotion, the village converts.
- The good god fights back with healing, shields and missionaries.

## Controls

**Left mouse: the physical hand**
- Hold on an object to grab it. Release to drop it, or flick the mouse to throw.
- Drag on empty ground to drag the land.
- Double-click to fly the camera there.

**Right mouse: the commanding hand** (planned)
- Click to select. Drag a box to select a group.
- Right-click a target to give the obvious order.

**Camera**
- Middle-drag rotates and tilts. The wheel zooms towards the cursor.
- WASD or arrow keys pan. Q/E rotate. Home returns home.

**Planned**
- Ctrl+1 to 9 saves a control group; 1 to 9 recalls it.
- B opens the build menu: R rotates a blueprint, Shift places several.
- Miracle hotbar on the number keys.
- Every binding can be remapped.

## Build order

- [x] **1. Island, camera and hand.** Procedural island with water, a god camera, and a hand that grabs and throws boulders and uproots trees. Asset slots for the hand, trees and boulders. *Awaiting Magpie's playtest.*
- [ ] **2. Villagers and jobs.** Gathering wood, stone and food into the storehouse. The commanding hand: selecting and ordering.
- [ ] **3. Construction.** Placing blueprints, builders delivering materials, houses.
- [ ] **4. Population.** Eating, births, children growing up, the housing limit.
- [ ] **5. Faith.** Temple, worship, belief, influence.
- [ ] **6. Fear and despair.**
- [ ] **7. First miracles.** Fireball and Lightning.
- [ ] **8. Sacrifice.** The altar and group rituals.
- [ ] **9. Plague and undeath.** Pestilence and Raise the Dead.
- [ ] **10. The good god.** Rival villages, awe and conversion.
- [ ] **11. War.** Barracks, soldiers, attacking villages.
- [ ] **12. First complete loop.** On-screen interface, winning and losing, a tuning pass.
