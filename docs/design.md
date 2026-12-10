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
- **The temple** is unique, expensive (150 wood, 220 stone) and holds up to 12 worshippers. Order followers to it, or drop them by it, to make them worshippers.
- **Influence** is the area within 45 m of any of the village's buildings, and 90 m of the temple. You can only build inside it, miracles are only cast inside it (a fireball carried out of it goes out, though a thrown one flies on), and the hand can only grab another god's people inside it. Clouds can be dragged anywhere. A red ribbon on the ground shows its edge while placing buildings.

### Fear and despair
- Every villager has **fear** and **despair**, from 0 to 1.
- **Fear** comes from what villagers see: a death nearby (starvation frightens less than a splat), a neighbour picked up by the hand, being picked up themselves, or something thrown crashing down near them. Miracles will add more. Fear fades over a few minutes.
- Fear makes villagers work and walk up to 60% faster and pray up to three times as hard. Frightened villagers flinch and tremble.
- **Despair** grows while fear stays above half, and fades slowly once it drops. It drains the colour from a villager's clothes and lowers their house's birth rate (to a tenth at full despair).
- At 85% despair a villager **breaks**: they drop their work and sit staring until despair falls to 60%. Broken villagers already make the most valuable sacrifices (see Spending people).
- **Desertion:** above 70% despair, a villager of yours may slip away to the nearest good village that still has its god, walking out of your influence and becoming one of theirs. With no rival left there is nowhere to run.
- **Riots:** when at least four of your adults despair above 60% and they are three in ten of the village, they riot. A mob marches on the temple (or an altar, or the store if there is neither), batters it with sticks, knocking chips out of the walls (never below 40% of its strength: ten rioters get there in about a minute and a half), and now and then sets it alight. Each blow lets out a little despair; a rioter goes home when theirs falls to 35%, or when something frightens them badly enough (fear over 60%: a fireball, a grab, a death). A village won't riot again for two minutes after one ends. The broken don't riot; they can't be bothered.
- **Volunteers:** now and then one of the broken walks to the nearest altar (within 120 m) and lies down on it, waiting their turn if it is busy. The offering counts as theirs: they are still broken, so it is worth the most.
- Riots and the walk to the altar aren't saved; on loading, rioters and volunteers go back to work.

### Economy and city-building
- **Resources:** wood (from forests, which grow back slowly; the hand can also deliver uprooted trees), stone (quarries and outcrops; the hand can carry boulders), food (fields and fishing).
- **The storehouse** holds a settlement's resources. Goods are physically carried, so where you place buildings matters.
- **Buildings cost a lot:** a house is 60 wood and 40 stone, a field 30 wood, about two minutes of two gatherers' work; the village starts with 90 wood and 60 stone. Wood and stone are what hold a village back, not the space to build.
- **Buildings:** houses (wood and stone), storehouse, fields, woodcutter's camp, quarry, temple, altar, barracks, nursery, pest house, well.
- **Construction:** place a blueprint, then builders deliver materials and build it. The hand can drop materials straight onto the site.

### Population
- **Meals:** every villager eats a meal (3 food) every 90 seconds from the food they carry, wherever they are: at work, walking, praying or raiding (Magpie's call). Everyone carries up to three meals, collected at the store: anyone passing it (delivering a load, or a builder fetching materials) tops up, and anyone who runs out walks there for more once their next meal is half due, leaving their work. The sick lying at home, a missionary at work, the offered and anyone indoors go without until they can. With the store empty they go hungry, and after three missed meals they starve. A village whose stores have all gone eats straight from what it still has. Newcomers arrive with a meal or three. Selecting a villager shows "out of food" when their pockets are empty.
- **Women and men:** every villager is a woman or a man (girls and boys as children). Newcomers and newborns come as whichever the village is short of, so it stays roughly even; women wear a tall indigo head wrap, and the HUD counts them. It takes a woman and a man to make a child, which is why the evil god's soldiers go for women first and the good god's never touch them (see War).
- **Homes:** villagers move into the nearest house with a free bed (4 per house). Adults are spread out so that every house with a free bed has a couple, a woman and a man, where possible: a house that is all women (or all men, or empty) gets a partner from a lonely house, a full house, a crowded one, or a house of the same sex, without breaking up a couple, so a thinned-out village still breeds. The village starts with three houses, leaving two spare beds so that children start arriving straight away.
- **Births:** a house with a woman and a man in it and a free bed has a child roughly every 75 seconds, as long as the store holds 12 food (a birth costs 6). Despair slows this down. Children aren't free in labour either: when a house is due, its couple drop what they are doing (unless they are carrying a load, sick, held, burning or otherwise busy) and walk home together. Once both are inside they vanish from view and the hand, and the house rocks on its footings for 6 seconds; then they come out, go back to work, and the child follows. If one of them dies, is grabbed or flees on the way, or the house catches fire, it's off and the house tries again 10 seconds later; a couple who haven't managed it within a minute give up for now. The feed mentions it now and then, never more than once every 90 seconds.
- **The nursery** (80 wood, 60 stone, 7 × 5 m) holds eight cots for children. Houses within 45 m of one breed twice as fast, and their newborns take a free cot instead of a family bed, so a full house can still have children. Each newborn comes out of the nursery's front door and runs off into the fenced yard, where the nursery's children play. Grown children move out to a house. Adults never live there. It burns like a house.
- **Children** are small, can't take jobs (orders only move them) and grow up after 4 minutes. They can still be picked up, thrown and, later, spent.
- **Old age:** villagers grow old. At 45 minutes old (childhood included) a villager becomes an elder: stooped, leaning on a staff, cloth faded, working and walking at 70%, and done with having children (the matchmaker no longer counts them as partners). Between 10 and 25 minutes later they die of old age, and the feed says so. A village's founders start at ages spread from young to old, a couple of them already elders, so the generations overlap: people die, and free their beds for children, a few at a time rather than all at once. Newcomers (the good god's volunteers) arrive young.
- **Trades are inherited:** when a woodcutter, quarrier, farmer, fisher, builder or worshipper dies, an idle adult takes up their work where they did it, a housemate first ("Kofi has taken up Ama's axe. It is still warm."). If nobody is idle, the trade waits until someone is, such as a child growing up. Soldiers and celebrants are not replaced.

### Village life
Things the player can see the village doing without being told.
- **Paths:** every footstep treads the ground a little. Routes people use a lot wear into bare red-earth paths, between the store and the fields, the woods, the quarries and the shore. Walking a worn path is up to 20% quicker. Grass grows back over paths nobody uses (each 64 m square of the island recovers about 6% every minute or so), so the paths follow the village's habits. Paths are saved.
- **Mourning:** when someone dies (not on the altar, in a ritual or as one of the undead), their housemates within 80 m stop what they are doing, walk to the body and kneel by it for 15 seconds, wailing now and then. Each mourner sinks a little further into despair (+0.08). Mourners remember up to three of the people they have lost; now and then an idle mourner walks to that person's grave and kneels there for a while, until the grave sinks away and the grief with it.

### Spending people
- **The altar** (40 wood, 100 stone, 5 × 5 m) can be built more than once. Like any building it spreads the god's influence.
- **Sacrifice:** set a villager down by an altar with the hand and they are laid on the slab. After a short ceremony (1.6 seconds) they die and the god gets a burst of belief: 40 for a calm adult, half that for a child, double for a broken villager, and up to half as much again for one who was terrified before the hand picked them up (the handling and the slab frighten everyone, so they don't count). Snatch them back off the slab before it's over and they live, and go back to their old job.
  - Anyone who dies on the slab some other way (thrown onto it, struck by lightning, burned) counts as a crude offering, for half.
  - Each offering gluts the altar: offerings are worth less (down to a fifth) until the god gets peckish again, about a minute per offering. A steady trickle of victims pays better than a queue.
  - Onlookers within 35 m lose a little despair: relief, mostly that it wasn't them. Sacrifice is how a squeezed village lets off steam, and the broken are both the best offerings and the ones the village can spare.
- **Rituals:** right-click an altar with followers selected and they become **celebrants**, kneeling in a ring of up to eight around it. They mutter a little belief while they wait. A **great miracle** consumes a ring of them at once (six, from whichever altar has the most), on top of its belief cost. Children can't be celebrants.
- **War:** conquest, the alternative to conversion.
  - **The barracks** (120 wood, 90 stone, 8 × 6 m) drills up to eight **soldiers** in its yard. Order followers to it, or drop them by it. Armies are men only, on both sides (Magpie's call): women ordered or dropped there are turned away ("Women are needed elsewhere, as you know."), and children can't be soldiers; the undead men can.
  - **Raids:** right-click inside a rival village's influence with soldiers selected (or set a soldier down there with the hand) and they march on it, faster than anyone can run. Each picks one of the rival's people within 35 m of where they were sent and chases them (up to 45 m): women and children first, since a village can't replace them (one counts as 20 m nearer than a man). Each blow frightens, and half of them kill. Soldiers don't burn buildings: arson is the god's job.
  - **Defence:** the good god turns aside killing blows for 10 belief each, while its belief lasts, and its people run from any raider within 14 m, then go back to work. Your own soldiers at home (drilling, not out raiding) leave off to fight any other village's soldier on your land, and your people run from raiders too. Nobody shields yours.
  - With nobody left to attack for 12 seconds, soldiers go home to their barracks. Killing builds awe in the onlookers as any death does, and a village with nobody left in it is yours, buildings and all.
- **Undead labour:** Raise the Dead turns corpses into workers who don't eat (see Plague and undeath).

### Miracles (first set)
- **Fireball (25 belief):** appears in the hand and is thrown like anything else; a gentle release just drops it. It bursts on whatever it hits first. Villagers at the centre burn to death; those nearby are flung through the air (and may die on landing); loose rocks and logs are thrown about; everything flammable in the blast catches fire. In the sea it fizzles.
- **Lightning (12 belief a strike):** strikes where the hand points; hold the button to keep striking. Kills whoever it hits, knocks down those beside them and sets things alight.
- Casting needs the hand to be inside the god's influence, and enough belief. Every destructive miracle frightens everyone who sees it (fear up to 0.3, less towards the edge of 50 m); Rain, Wind and Heatwave frighten nobody.
- **Rain (15):** a rain cloud appears over the hand.
- **Storm (40):** a storm cloud appears over the hand. It rains hard and throws down lightning of its own every five to eleven seconds, wherever it drifts.
- **Wind (10):** drag across the land the way the wind should blow. The longer the drag, the stronger the wind (8 to 30 m/s, gale force from 18). It blows for 45 seconds on top of the natural wind, then dies away.
- **Heatwave (30):** 90 seconds of heat over the whole island. Clouds burn off, fields and the climate dry out, and everything burns more easily.
- **Open the Graves (great miracle: 50 belief and 6 celebrants):** every grave within 30 m of the hand gives up its occupant as your undead, however old the grave (Raise the Dead reaches only fresh ones), and every body lying there gets up too. The graves break open in a puff of earth. Burned bodies stay down, and so do the celebrants a great miracle used up: their souls are gone. Graves of either village answer.
- **Bloodlust (great miracle: 40 belief and 6 celebrants):** for 90 seconds, your soldiers within 40 m of the hand go into a frenzy. They glow the god's red, fear nothing, move half again as fast, and every blow is twice as likely to kill (so nearly always), and the good god's shields can't turn their blows. It is the war miracle: soldiers alone lose against Olumbeni's guard, and with Bloodlust a handful win. Six souls for it is a steep price, more than the soldiers.
- **Hellfire (great miracle: 60 belief and 6 celebrants):** for twelve seconds, sixteen burning stones rain down over 24 m around the hand, each bursting like a small fireball (4.5 m) and setting everything around it alight. The wind leans the fall. Stones that land in the sea fizzle.
- *Later great miracles:* one for each step that adds a system (a plague, a rising of the dead, a war).
- **Pestilence (35):** releases a miasma over the hand (see Plague and undeath). The only miracle that reaches beyond your influence, for 70 out there.
- **Raise the Dead (30):** every body within 15 m of the hand gets up again as an undead labourer. Burned bodies, children and the already-decayed stay down. Graves less than three minutes old break open too: their occupants climb out undead, but with half the usual time before they fall apart, so a body is worth more raised before the diggers reach it. With no bodies or fresh graves in reach it can't be cast.

### Weather and the elements
Weather is a major system. It is always there, the player shapes it directly, and it combines with miracles. Step 8 built the first version; the items marked *later* are still to come.

- **The weather simulation:**
  - **Wind:** one wind over the whole island, wandering in direction and strength (1 to 9 m/s) every minute or so. The interface shows it ("Wind 6 m/s from the west").
  - **Clouds** drift on the wind, coming in from upwind and blowing off the far side of the island. Plain clouds thin away after a few minutes. Rain clouds rain until they run dry (about a minute and a half) and become plain clouds. Storm clouds rain harder and throw down lightning. A raining storm also frightens everyone under it, a little every second (about 0.7 fear in a minute at its centre, less towards the edge). Parked over a rival village inside your influence, it builds awe.
  - **Moisture** (0 to 1) is the climate. It wanders between wet and dry spells every few minutes. Rain nudges it up and heat dries it out. Wetter weather brings more clouds and more rain clouds, and storms come only in a wet spell. Below 0.3 the island is in **drought**.
  - **The light** follows the sky: the more cloud, the dimmer the sun and the thicker the haze. A heatwave brightens it. Each cloud lays a soft shadow on the ground, cast along the sun; the darker the cloud, the darker the shadow.
  - *Later:* temperature, cold snaps, fog, seasons.
- **Direct influence:** the god can push the weather around:
  - Grab a cloud by its thick middle and drag it somewhere; flick it and it sails off before the wind takes it back. This is free. Anything grabbable on the ground under or near the pointer comes first, and the cloud's thin edges let the land be dragged beneath it.
  - Summon wind in a chosen direction (Wind miracle).
  - Seed rain or a storm (Rain and Storm miracles).
  - Bring on a heatwave (Heatwave miracle). *Later:* a cold snap.
  Physical first: clouds are objects the hand can take hold of.
- **Combinations:** the point of the system is that elements multiply each other:
  - Wind fans fire. Flames reach further downwind and hardly at all upwind.
  - Drought and heatwaves make everything burn more easily, and fields dry out: a parched field yields a quarter of a normal harvest, a field in ordinary weather a normal one, and a well-watered one a quarter more. Rain puts fires out, stops them spreading and waters the fields under it.
  - A storm cloud throws down lightning on its own, and the god's own Lightning is free under one.
  - A gale (18 m/s and up) knocks villagers off their feet (they tumble, but don't bowl anyone else over) and carries thrown things further downwind. Everything flying through the air drifts with the wind; things lying on the ground stay put.
  - Wind carries Pestilence: the miasma drifts with it, and the sick infect further downwind.
  - *Later:* fog hides your work from onlookers: less awe, but quieter cruelty.
  - *Later:* freezing turns the sea's edge to ice villagers can walk on, or fall through.
- **Fire** is a system of its own (step 7). Anything flammable burns for a while, then burns out; while it burns it can set its neighbours alight. The chance depends on their flammability and distance, the wind (fire reaches further downwind and hardly at all upwind), dryness (drought) and wetness (rain, which also shortens fires). What burning does:
  - **Trees** (very flammable) end as black, leafless snags with a third of their wood. A snag stands for four minutes, then falls and a sapling comes up where it stood.
  - **Fields** burn quickly and lie fallow for a few minutes before the crops come back.
  - **Houses** (and nurseries) burn slowly, from the roof down: a house left alone burns away to nothing in a minute and a half, leaving a scorch mark and a homeless family. A fire put out partway leaves it charred, holed and weaker, and it picks up where it left off if it catches again (see Buildings that break).
  - **Construction sites** go up with everything delivered to them.
  - **The storehouse** doesn't burn down (the village couldn't survive it) but loses 40% of its share of the village's wood and food (the goods are pooled across its stores), and can't catch again for two minutes.
  - **The temple** is stone and doesn't burn.
  - **Villagers** catch from flames beside them. A burning villager drops everything and runs, for the sea if it's near enough to see, otherwise wherever panic takes them. Reaching the water puts them out; otherwise they die after about seven seconds. Everyone nearby is frightened.
- **Fighting fires** (Magpie's call: water puts out buildings): when one of a village's buildings (a house, field, store or building site) catches, up to six of its followers within 50 m, the nearest first, run to fight it. Worshippers and celebrants keep praying, and anyone the god has sent somewhere keeps going. If the village has a well, or the shore is within 70 m of the fire, they run a bucket chain: each runs to the water (the nearest well, or the nearest dry spot at the water's edge), fills a bucket (1.2 s), runs back with it held over their head, and throws it on the flames with a splash and a hiss of steam. About six buckets, thrown faster than the fire dries them off (it dries one every eight seconds or so), put out a house; bigger buildings take more, a field up to four times as many. Without water in reach they beat at the flames with sacks: beating puts out a field or a building site, but a building's walls and roof only burn at half speed while beaten, so a house with no water near burns down in the end. Either way a fire being fought burns at half speed. A well 20 m from a house gets it out in about twenty seconds with a little of the roof gone; the sea at 60 m takes about a minute, and the house comes out badly burned. Firefighters catch fire a tenth as readily as anyone else, but they do catch, and a burning firefighter runs off and spreads it. Nobody fights tree fires.
- **Weather as a resource:** a good god's village in a drought is ripe for a fire. Your own fields need rain. Timing your weather is part of being a competent tyrant.
- **Open questions for Magpie:** the first version makes moving clouds by hand free and charges belief for summoning weather. Is that the right split? How fast should weather change on its own (now: wind every minute or so, wet and dry spells every few minutes)? Are there seasons?

### Buildings that break
- **Every building has a structure** (`Structure`): integrity from 1 (sound) down to 0, the holes knocked in it, how much of it fire has eaten and how charred it is.
- **Thrown things break buildings.** Anything thrown that hits a building faster than 8 m/s does damage by its energy (half its mass times its speed squared). A 250 kg boulder thrown hard (25 m/s) takes about a third of a house; three of them, or one big boulder, knock it flat. A thrown villager or tree does less. Each hit knocks a ragged hole through the wall where it struck (bigger for harder hits) and throws pieces of clay, reed and stone out of the far side. The rubble tumbles, lies on the ground for half a minute and sinks away (at most 220 pieces at once). Onlookers are frightened by the crash.
- **Blasts** (the fireball, Hellfire's stones, lightning) batter every building in reach, on the side facing the blast: a fireball a few metres from a house takes most of it.
- **Knocked flat:** at zero integrity a house, nursery, barracks, pest house or well comes down in a burst of rubble and a cloud of red dust; anyone inside (a couple making a child) is crushed, and the family is homeless. The storehouse, temple and altar never fall: they stop at 15%, wrecked, still working. Toughness relative to a house: nursery 1.1, pest house 0.8, barracks 1.6, well 1.5, storehouse 2, altar 3, temple 4.
- **Fire eats buildings** from the roof down in ragged patches, the walls blackening ahead of it and the burned edges glowing while it is alight; burning beams drop off as it goes. Integrity follows: a house half burned is half as strong, and a thrown rock finishes it more easily.
- **Mending:** each second, a village sends one idle follower within 60 m to each damaged building nobody is mending (and not burning), as long as the store has wood. They hammer at it, restoring a twenty-fifth of it a second; every tenth of a building costs 4 wood from the store. The holes close and the char fades as they work, and when it is whole it looks new.
- **Wells** (20 wood, 30 stone, 3 × 3 m) are where firefighters fill buckets. Each village starts with one near its store. A well can be knocked in.
- **Saved:** a save keeps every building's damage.

### Sound
- Villagers speak through `Villager.say`, which pitches the voice by sex and age (women ×1.3, children ×1.55, each person ±6%). They scream on catching fire and every 1.6 to 2.8 s while burning, and once more if it kills them. Thrown faster than `FALL_SCREAM_SPEED` they scream until they land (`Sound.start` and `Sound.stop`). A splat, bowling, crushing, lightning or burning death makes the nearest living villager within `SHRIEK_RADIUS` shriek. A building catching fire with a villager within `CRY_OUT_RADIUS` plays a crowd scream. The undead are silent.
- Every sound is asked for by name through the `Sound` autoload, which plays a recording from its slot (`assets/audio/sfx/<name>.ogg` or `.wav`, see WI-26 in AGENTS.md) or, until one exists, a placeholder synthesised in code (`SfxSynth`) from tones, filtered noise and clicks. The direction is in the bible's "Sound" section.
- **World sounds** are positional: heard from the camera, full within 35 m and fading out by 320 m, so zooming in brings the village up. Each sound has a volume, a shortest gap between starts and a limit on how many play at once, so a busy village makes a texture rather than a wall of noise.
- **What makes a noise:** the hand grabbing, throwing and setting down; villagers yelping when grabbed, thudding when they land, splatting, dying ("oof") and coughing while sick; woodcutters chopping, quarriers chipping, farmers and gravediggers digging, builders hammering, firefighters beating, loads dropped at the store; buildings planned, finished and burning down; births; every miracle (fireball, explosion, thunder, a low swell for the rest, a deflating note when you can't pay); sacrifice, raising, the good god's blessing chime and its raiders' smug call, your soldiers' war drum; a plague haze hissing; interface clicks and a quiet tine for each message.
- **Loops** follow what makes them: fires crackle (at most ten at once), rain falls under rain clouds, and a rocking house creaks. The sea is always there and the wind rises with its speed.
- M mutes everything.

### Plague and undeath
- **Miasma:** the Pestilence miracle releases a low, sickly haze 16 m across (8 m radius). It drifts at a little over half the wind's speed for 45 seconds, and anyone it rolls over may catch the plague. Rain washes it away several times faster.
- **The plague:** the infected carry it unknowing for about 20 seconds, then fall visibly sick (a sallow cast and a cough) for about a minute. The sick walk at half pace and slide into despair. Anyone visibly sick who has a home drops their work (after delivering what they carry) and lies by their door until it passes one way or the other, then goes back to their job. Children play near the door they were born at, so a sick parent at home is a danger to them. The good god's missionary keeps going. Then they die (half of adults, more of the hungry, most children) or recover for good. Onlookers are frightened when someone falls sick.
- **Spread:** the sick pass it to anyone within 3 m (at about 0.1 a second), and further downwind (the wind carries it about 0.3 m further per m/s). Those still incubating pass it on at a third of the rate, so it is in a village before anyone knows. Anyone who dies while sick (except by fire) leaves a body that stays catching for a minute.
- **Shunning:** the well step 5 m away from anyone visibly sick, or a plague corpse, who comes within 3 m (at most every 15 seconds each). Carriers who don't show it yet aren't shunned, and the immune and undead don't bother. Nobody steps aside while walking somewhere on orders, carrying goods home or running from fire. It costs a little work and slows the spread at work sites, so the plague spreads a little more readily to make up for it (0.1 a second at arm's length).
- **Quarantine** (Magpie's call): the **pest house** (60 wood, 30 stone, 10 × 9 m) is a small clay hut at the back of a fenced yard with six mats. Anyone of the village who falls visibly sick walks to the nearest pest house with a free mat instead of home, and lies there until it passes; with every mat taken, the rest go home as before. Inside the fence, the sick and the plague dead only give it to others inside the same fence, so a family is safe even leaning on it; anyone who walks in (a gravedigger fetching a body, say) takes their chances. Recovering or dying frees the mat. It doesn't burn. The feed mentions an admission at most every 30 seconds ("Visiting hours are never."). It is the evil god's tool for keeping the breeding stock alive through its own plagues. The good village builds one too (Magpie's call): the first time one of its people is visibly sick, it lays out a pest house site 26 m or more from its store and its builders put it up from its own wood and stone like any building (an idle villager is drafted, or else a worshipper). Its god's healing still comes first, but it can't keep up with a real outbreak (see Plague as a weapon), so the pest house fills. The sick are never drafted as builders, in either village.
- **The undead** don't eat, sleep in houses, breed, pray, fear or despair, and can't catch the plague. They take any job except worship and the ritual ring, at seven tenths of a living pace, and fall apart after eight minutes ("decayed"). However an undead falls, the body crumbles away soon after and can't be raised again. Sacrificing one gives nothing. They burn like anyone else.
- **Plague as a weapon:** Pestilence is the one miracle that goes beyond your influence: cast it anywhere on the island, at twice the price (70 belief) outside your influence. The good god only sees suffering, so carriers who don't show it yet go uncured and spread it at home and on the shrine forecourt. It cures the visibly sick one at a time (one every 4 seconds), the nearest to death first, for 15 belief each, with a gold shimmer; when it can't pay, it says so ("The coughing continues without supervision.") and the plague runs its course. Every case and every plague death in a good village is known for your work wherever it happens, so it builds awe even out of your reach, and each of its people who dies of it costs the village 4% devotion (their god let it happen). The rival's line on the HUD counts its sick. Other ways in: a plague corpse thrown into a good village is buried by its people, who catch it; their missionaries and raiders can carry it home from yours. In a test, three miasmas over Olumbeni's forecourt early on (210 belief) kept its god's belief near zero for over two minutes, so it had nothing for shields, raids or missionaries, and killed one; one miasma against a full 200 belief only costs it about 30.

### The woodland and the dead
- **Trees grow back:** every six seconds one grown, living tree drops a seed 4 to 12 m away. A sapling comes up if the ground is dry, not too high or steep, at least 3.5 m from other trees, clear of rocks and at least 8 m from anything built. Saplings take five minutes to grow into a tree worth chopping, and the island never holds more trees than it started with. Saplings don't stop building: a building site tramples them. They aren't work sites either, so setting a follower down by one doesn't make them a woodcutter. A sapling pulled up by the hand, or a burnt stick with no wood left, rots away after 30 seconds on the ground.
- **Burials:** a body that has lain still for 30 seconds inside a village's influence is buried by its nearest idle follower within 60 m (one digger a body; workers keep working). The digging takes eight seconds and leaves a grave mound that sinks away after fifteen minutes. A buried body is mostly gone: a plague corpse stops spreading, and only Raise the Dead within three minutes can bring it back, at half its worth. The 30 seconds are the god's chance to raise or use it whole first, and they start again whenever the hand picks the body up. A body left on an altar or a roof stays there; the diggers don't climb. The burial is news only when the god's own people do it. Diggers can catch the plague from the body they are burying.

### Rival good gods
- **Olumbeni** is founded at the start, at least 150 m from your village on the flattest open plain: a store, a field, three houses, a shrine, and nine people in bleached cloth, two of them at prayer. It lives by the same rules as your village (work, meals, births, fear) but its news only reaches you marked with its name, and only when it's yours to care about.
- **Ownership:** each village works only its own buildings, plus whatever belongs to nobody (trees, rocks, the sea). An order on another village's building just walks your people there. Nobody can build on another village's footprint, but you may build as close to theirs as to your own (the usual 1.5 m gap).
- **Devotion** (60% at the start) grows while their worshippers pray, to at most 90%.
- **Awe:** fear felt by their people builds awe of you, but only for terrors inside your influence: out beyond it, a storm or a death is just a bad day. A miracle that frightens the whole village adds about a tenth. Deaths, crashes, fires, plague and grabs all count, as anywhere. Only the fear actually added counts, so the already terrified add little. Awe fades by about 9% a minute. In practice your influence has to reach their village (a house or temple built towards it) before awe can win it.
- **Conversion:** when awe overtakes devotion (and is at least 40%), the village goes over to you whole: its people keep their jobs, its worshippers pray to you, the shrine becomes your temple, its store becomes one of yours (people use the nearest store, and the goods are pooled), and its influence is added to yours. A village with nobody left in it is simply yours.
- **Kidnapping:** grab one of their people where your influence reaches, carry them into your influence (outside their own) and set them down, and they are yours, and terrified.
- **The good god** spends its village's belief (it hoards at most 200) to look after it:
  - **Healing:** every 4 seconds it cures one of its visibly sick, for 15 belief, with a gold shimmer (see Plague as a weapon).
  - **Rain:** every 15 seconds it sends a rain cloud, upwind of any fire in its village that isn't already rained on, for 15.
  - **Missionaries:** every two and a half minutes, for 30, it sends a calm adult (not praying, not a defender) to stand by your store for 40 seconds, then home to their old job. Your followers within 12 m whose despair is at least 45% may defect (more likely the more they despair; at most two per visit) and walk off to Olumbeni to take up their trade there (farming, if their trade was yours: worship, soldiering, building). Kill, sacrifice, kidnap or re-employ the missionary and the visit is over; a missionary who hasn't got there and back in four minutes gives up.
  - **An army of defenders:** every 20 seconds, for 10, it puts a spear in the hands of a calm man (the idle first, then woodcutters, quarriers and builders, and those who bring in food last, whose trade then passes to a woman who isn't gathering food or praying; never a woman, never a worshipper, the missionary, the sick at home, or anyone fighting a fire or digging a grave), until about 45% of its adults stand guard (at most eight). It doesn't train anyone while its store holds less than 20 food. Defenders stand guard on a ring 14 m around its store. When anyone else's soldier (or raider) is on the village's land, every defender goes for the nearest one and keeps fighting until none is left within reach. Defenders strike like your soldiers, and their god turns aside the blows aimed at them as it does for everyone. They don't run, and they never leave their own land.
  - **Raiding parties:** ten minutes in, then every five, it sends defenders to raid your village, for 20 belief, announced as they set out ("…marching on your village to save your followers from you. With spears."). They march about 30 seconds from Olumbeni at soldier's pace. The first party is two strong and each later one brings one more, up to ten, but it only ever sends half the defenders at home (more as you grow, below) and needs at least four of them, a fed village, and no intruders on its own land. They kill like your soldiers, but each goes home after saving two souls or two minutes away. They never strike a woman or a child, armed or not, and never anyone in a village down to its last three people, so a raid never finishes you off. Mercy is their undoing: the women and children they leave grow and breed the village back. Their god shields them as at home, so soldiers alone lose to them; the hand and the miracles don't. Raiders you grab and set down on your land are yours, like any kidnapped villager. Back home, they walk to their posts. In a hands-off test each raid cost a twelve-person village four men (later only one), and it bred back within a few minutes; three soldiers who rallied against the first raid were shielded against and killed.
  - **The threat you pose:** the good god sizes up your village: each adult counts one, each soldier two (Magpie's call: raids get worse as you grow). Past 12, every 10 more is a threat level, up to three, and it says so when you cross one ("Your village has been noticed. The faithful are praying for you, and sharpening things."). Each level, it raises a new whitewashed house in its village and two volunteer men move in; it arms men half again as fast, keeps two more defenders (and a larger share of its adults is armed anyway as it grows); raids come sooner (five minutes at level 0, about two and a half at level 3), each party is two raiders bigger and takes 15% more of the guard at home (up to 95%), and each raider stays to save one more soul and 30 seconds longer. A village of a dozen is no threat; a busy town with a barracks is.
  - **What that means for war:** soldiers alone lose. In a test, five and then eight soldiers sent into Olumbeni five minutes in, against four defenders and 145 belief, all died without a kill. Bleed the god first, and the same five soldiers win, losing two: a plague or a fire drains its belief through healing and rain, and a fireball or lightning thins the guard. If the village converts, its defenders become your soldiers.
- Raise the Dead on their corpses and the undead serve you. Their people dying on your altar feed you.
- *Later:* more than one rival, and rivals that build and grow.

### Winning and losing
- **Win** by turning every good village: by awe, by emptying it, or both. With no rival on the island there is nothing to win, and the game simply goes on.
- **Lose** when your village has nobody left in it, living or undead.
- Either way a verdict and a short tally (minutes played, followers sacrificed, others lost, enemies speared) cover the screen. Enter starts a new island; Esc dismisses it and the game carries on.

### Saving and options
- **Saving:** the game menu (Esc, or F10 if Esc is busy putting something away) saves into one of five slots; F9 saves to a quick slot and F12 loads it. The game saves itself every five minutes of play into an autosave slot ("Saved (automatically). The god takes notes."). Each slot shows when it was saved, how long the game had run and how many followers there were.
- **What a save holds:** the whole island and everything on it: the land's heights and wear, every tree, sapling and boulder, both villages (stock, belief, devotion and awe, every building and building site with its state, graves), every person alive or dead (job, home, hunger, fear, despair, sickness, undeath, what they carry, raids in progress), fires, plague hazes and catching corpses, the weather and its clouds, the good god's plans, the clock and tally, and the camera. A save is a compressed file in the user's data folder (`user://saves/*.dmsave`), written to a temporary file first so a crash can't leave half a save. A save from another version of the save format is refused rather than half-loaded.
- **Loading** rebuilds the scene from the save, so nothing of the old game lingers. For a moment after a load the world's sounds are held back, so the rebuilt fires and screams don't all start at once.
- **Options:** volume of everything, of the sound effects and of the music (each on its own bus), mute, and full screen. They are kept between games in `user://settings.cfg`.

## Controls

**Left mouse: the physical hand**
- Hold on an object or a villager to grab it. Release to drop it, or flick the mouse to throw.
- Set a villager down gently next to a tree, boulder, field, the storehouse or the sea, and they take that job. On open ground they keep their job and look for work around the new spot.
- Drag on empty ground to drag the land. Double-click to fly the camera there.
- Set a villager down by an altar to sacrifice them.
- Grab one of the good village's people where your influence reaches (the hand can't touch them elsewhere) and set them down in your influence to make them yours.
- Set a soldier down inside a rival village to start a raid there.

**Right mouse: the commanding hand**
- Click a follower to select them. Drag a box to select a group. Shift adds to the selection. Esc clears it.
- With followers selected, right-click a target to give the obvious order: a tree, a boulder, a field, a building site, the temple, an altar (to kneel there as celebrants), the barracks (to become soldiers), the sea, the storehouse, or open ground to walk there and wait.
- With soldiers selected, right-click inside a rival village to raid it (anyone else selected just walks there).

**Building**
- B opens the build menu. Pick a building with its button or number key.
- A ghost follows the pointer: green where it can go, red with the reason where it can't. Left-click plans it, R rotates it, Shift plans several, right-click or Esc stops.
- A planned building is a construction site. Idle villagers are drafted as builders (up to two builders at a time). Builders fetch the materials from the store, carry them to the site and then build. The hand can drop uprooted trees and boulders on a site to deliver them directly. Right-click a site with followers selected to make them builders.

**Camera**
- Middle-drag rotates and tilts. The wheel zooms towards the cursor.
- WASD or arrow keys pan. Q/E rotate. Home returns home.

**Miracles**
- The miracle bar sits at the bottom centre. 1 to 9, 0 and ` (the key left of 1) take up Fireball, Lightning, Rain, Storm, Wind, Heatwave, Pestilence, Raise the Dead, Hellfire, Open the Graves and Bloodlust; the bar shows each key, and shrinks its text to fit a narrow window; pressing the same key again puts it away, as do right-click and Esc. While a miracle is in hand the hand glows its colour and the influence edge is shown.
- Fireball: left-click to make one in the hand, then throw it (or let go to drop it).
- Lightning: left-click to strike under the hand; hold to keep striking.
- Rain, Storm, Heatwave, Pestilence, Raise the Dead and the great miracles: left-click to cast where the hand is (Pestilence anywhere on the island). A great miracle's bar entry is dimmed until a ring of six celebrants kneels at an altar.
- Wind: hold the left button and drag across the land the way the wind should blow; an arrow shows it.
- The build menu's number keys take priority while it is open.

**Game**
- P pauses (the camera still moves). = and - change the game speed: normal, double, triple. M mutes the sound.
- The miracle bar's entries can also be clicked.
- F1 to F8 are control groups: Ctrl and the key stores the selection, the key alone selects that group again, and pressing it twice flies the camera to them.
- H hides the help.
- Esc opens the game menu when nothing is selected, in hand or being placed; F10 always opens it. F9 saves quickly, F12 loads the quick save.

**Weather**
- Grab a cloud by its middle with the left mouse to drag it; let go with a flick to send it sailing.

**Planned**
- Low-resolution land deformation (Magpie's call): raising and lowering the ground in real time, for extreme miracles such as a volcano. Everything standing on the land follows it.
- Control groups (the number keys are now the miracle bar, so these will need another binding).
- Every binding can be remapped.
- *Proposed, awaiting Magpie:* day and night. A short night (about a quarter of a 12-minute day) when villagers go home to sleep: lit doorways, the homeless curled up by the store, nobody hungry while asleep, and a darker, moonlit island. It would cost a quarter of the village's labour and change the look of the whole game, so it waits for a decision.

## Build order

- [x] **1. Island, camera and hand.** Procedural island with water, a god camera, and a hand that grabs and throws boulders and uproots trees. Asset slots for the hand, trees and boulders.
- [x] **2. Villagers and jobs.** Woodcutters, quarriers, farmers and fishers gather into the storehouse. The hand can grab villagers, drop them onto a job or throw them: hard landings, deep water and flying boulders are fatal. The commanding hand selects and orders. Resource bar, selection panel and message feed. *Awaiting Magpie's playtest.*
- [x] **3. Construction.** Build menu and placement ghost, construction sites, builders fetching and delivering materials, houses and new fields. Grid pathfinding: villagers walk around buildings and water.
- [x] **4. Population.** Meals from the store, starvation, homes, births, children growing up, the housing limit. Three starting houses.
- [x] **5. Faith.** Temple, worshippers, belief (with a passive trickle from everyone), influence and its outline.
- [x] **6. Fear and despair.** Witnessed deaths, grabs and crashes frighten villagers; fear speeds work and worship; lasting fear becomes despair, which slows births and breaks people.
- [x] **7. First miracles and fire.** Fireball and Lightning on a miracle bar, paid for with belief and limited to the influence. Fire spreads through trees, fields, buildings and villagers, with wind, dryness and wetness hooks ready for the weather. Burning villagers run for the sea.
- [x] **8. Weather.** A wandering wind, drifting clouds, rain, storms with their own lightning, wet and dry spells, drought and heatwaves. The hand drags clouds; Rain, Storm, Wind and Heatwave miracles. Weather drives the fire, waters or parches the fields, knocks people over in a gale and dims the light.
- [x] **9. Sacrifice.** The altar: sacrifice by hand for belief (worth more from the broken and the terrified, less when the altar is glutted), crude offerings, relief for onlookers. Celebrants kneel in a ring; the Hellfire great miracle consumes six of them.
- [x] **10. Plague and undeath.** Pestilence: a drifting miasma, incubation, sickness, death or immunity, spread from person to person further downwind, catching corpses, rain clearing it. Raise the Dead: undead labourers who don't eat, feel or pray, and fall apart after eight minutes.
- [x] **11. The good god.** A rival village with devotion, awe and conversion; ownership of buildings, several stores, kidnapping; the good god heals, rains on fires and sends missionaries who lure away the despairing.
- [x] **12. War.** Barracks and soldiers; raids on rival villages with chasing, killing blows and fleeing villagers; the good god's shields.
- [x] **13. First complete loop.** Winning and losing with an end screen and a restart, pause and game speed, a clickable miracle bar, the goal in the help, and a tuning pass: gatherers bring back less (one food worker feeds about four), and awe builds slower and fades faster.
- [x] **14. Saving and options.** Save slots, quick save and load, autosave, an options menu with volumes, mute and full screen.
- [x] **15. Buildings that break.** Thrown things and blasts knock holes in buildings and knock them flat with physical rubble; fire eats buildings away from the roof down; bucket chains from wells and the shore; mending with wood.
- [x] **16. Village life.** Paths worn by feet, old age and elders, mourning and grave visits, trades passed on at death; overlapping generations so villages renew themselves; the good god puts its idle hands to work.
- [x] **17. Plague as a weapon.** Pestilence reaches anywhere at a price; the good god cures only the visibly sick, one at a time; plague builds awe anywhere and shakes a good village's devotion.
- [x] **18. More great miracles.** Open the Graves raises a whole graveyard; Bloodlust sends soldiers into a frenzy past the good god's shields. The miracle bar grows to eleven.
- [x] **19. Despair has consequences.** The despairing desert to the good god, riot against the temple, and the broken lie down on the altar of their own accord.

**Known gaps**
- Buildings break and burn away as a whole: there are no separate walls and roofs to fall in, and nothing inside a house to see through a hole but darkness.
- Heavy rain sends only the idle home (children included; never soldiers or a missionary) to huddle by the door until it passes; workers keep working, so Rain never costs the player labour. Nobody goes inside, since buildings have no interiors.
- Every sound slot has a recording (WI-26); the synthesised placeholders remain as a fallback. Levels in the mix (`Sound.MIX`) were set for the placeholders and haven't been checked by ear against the recordings.
- Buildings now cost about three times as much (Magpie's call), so wood and stone are spent as fast as two gatherers each bring them in. Builders carry 20 at a time so the hauling doesn't take longer than the building.
- Bodies outside every village's influence lie where they fall for five minutes. Raise the Dead reaches only fresh graves; a great miracle that empties a whole graveyard is still to come.
- **The first loop** (step 13 playthroughs; partly tuned since):
  - War was the quick win. Now the good god keeps an army of defenders (Magpie's call), so soldiers alone lose, and war needs miracles to soften the village first.
  - Awe is the slow win: your influence has to reach Olumbeni first (it starts at least 150 m away).
  - The game was hard to lose. Now (Magpie's call) the good god sends raiding parties from minute ten, each bigger than the last, and bigger, more frequent and more thorough as your village grows and arms (see The threat you pose). Ignored, a raid costs about a third of a small village; answered with the hand or a miracle, very little. Missionaries take at most two of the despairing every two and a half minutes, and spending or starving your own people still loses too (eight soldiers out of eleven starved a village in seven minutes).
- **Generations** (step 16 soak tests, 90 game minutes, no player input): both villages now renew themselves as their founders die of old age. Before trades were inherited and the good god put idle hands to work, old age starved Olumbeni within an hour: its god had armed its farmers, and grown children stood idle. Trades waiting for an heir are not saved.
- Wood no longer runs out: trees grow back, and in a 25-minute test the forest held at its starting size while two woodcutters worked.
- Paths use a 2 m grid, so walkers keep a little more clearance from walls than they need. Walkers lean away from anyone within 1.5 m and keep to the right when they meet someone head-on, except in the last 2 m to where they are going, so crowds still bunch at a store door. People standing still don't make way.
