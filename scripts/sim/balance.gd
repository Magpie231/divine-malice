class_name Balance
## Every tuning number in one place. Change values here, not in system code.

# Movement (metres per second)
const WALK_SPEED := 3.2
const CARRY_SPEED := 2.4
const WANDER_SPEED := 1.4
const WANDER_RADIUS := 7.0
## Making a child: when a house's birth comes due, its woman and man are
## called home from whatever they are doing (TRYST_TIMEOUT seconds to get
## there and get on with it), spend TRYST_TIME inside while the house
## rocks, and come out to a child. If they can't be spared, it waits
## TRYST_RETRY seconds and asks again.
const TRYST_TIME := 6.0
const TRYST_TIMEOUT := 60.0
const TRYST_RETRY := 10.0
## At most one remark about a rocking house this often (seconds).
const TRYST_MESSAGE_INTERVAL := 90.0
## Rain this heavy (0 to 1) sends anyone with nothing to do home to shelter
## by the door, at this share of a run.
const SHELTER_RAIN := 0.3
const SHELTER_SPEED := 2.6
## A downpour this heavy (the middle of a rain cloud, most of a storm's)
## sends workers home too: they go inside and stay until it has been dry
## for SHELTER_DRY_TIME seconds.
const SHELTER_INDOORS_RAIN := 0.6
const SHELTER_DRY_TIME := 6.0
## Walkers lean away from anyone closer than this (metres), by up to this
## share of their heading, except in the last stretch to where they are
## going.
const PERSONAL_SPACE := 1.5
const CROWD_SIDESTEP := 1.0

# Work
## Most a builder carries from the store at once.
const CARRY_CAPACITY := 20
## Seconds of work for one load, and the loads brought back. Tuned in
## step 13 so that one food worker feeds about four mouths, and the
## starting crew only just keeps up: idle hands need putting to work.
const CHOP_TIME := 7.0
const MINE_TIME := 8.0
const FARM_TIME := 7.0
const FISH_TIME := 9.0
const GATHER_LOAD := 6  # Wood or stone.
const FARM_LOAD := 4
const FISH_LOAD := 3
## How far from their work centre villagers look for something to work on.
const WORK_SEARCH_RADIUS := 80.0
const FISH_SEARCH_RADIUS := 160.0
## How long an idle worker waits before looking for work again (seconds).
const WORK_RETRY_DELAY := 3.0

# Resources held by the world
const WOOD_PER_TREE := 20.0  # multiplied by the tree's size
const STONE_PER_RADIUS_CUBED := 30.0

# Fighting fires
## Person-seconds of beating it takes to put out a house-sized fire (bigger
## fires take up to four times as long).
const FIRE_FIGHT_EFFORT := 20.0
## How many followers fight one fire, and how far they come from.
const FIREFIGHTERS_PER_FIRE := 6
const FIREFIGHT_RADIUS := 50.0
## How much less readily a firefighter catches fire than anyone else.
const FIREFIGHTER_CARE := 0.1

# Burying the dead
## How long a body lies before anyone buries it (time to raise it or use
## it), how long the digging takes, how far a gravedigger comes, and how
## long a grave shows (seconds, metres).
const BURY_DELAY := 30.0
const BURY_TIME := 8.0
const BURY_RADIUS := 60.0
const GRAVE_LIFETIME := 900.0
## Raise the Dead still reaches a grave this young (seconds). What climbs
## out has spent its time in the ground: it lasts this share of an undead
## lifetime.
const GRAVE_FRESH_TIME := 180.0
const GRAVE_RISEN_LIFETIME := 0.5

# The woodland growing back
## Seconds between seeds (one tree drops one, if the ground suits it).
const TREE_SEED_INTERVAL := 6.0
## How far from its tree a seed lands, and how close to another tree a
## sapling may come up (metres).
const TREE_SEED_MIN := 4.0
const TREE_SEED_MAX := 12.0
const TREE_SPACING := 3.5
## Saplings keep this far from anything built (metres).
const TREE_BUILDING_CLEARANCE := 8.0
## A sapling starts at this share of a tree's size and takes this long to
## grow into one worth chopping (seconds).
const SAPLING_START := 0.15
const SAPLING_GROW_TIME := 300.0
## Rain (Magpie's call): saplings under a cloud grow this many times faster
## again at full rain (so 1 + RAIN_GROWTH times as fast), and every
## RAIN_SEED_TICK seconds RAIN_SEEDS grown trees under the rain drop a seed.
## Rain lets the woods grow past the island's first count of trees, up to
## RAIN_TREE_CEILING times it. Snow grows nothing.
const RAIN_GROWTH := 14.0
const RAIN_SEED_TICK := 1.0
const RAIN_SEEDS := 3
const RAIN_TREE_CEILING := 1.3
## A burnt snag stands this long before it falls and a sapling comes up.
const SNAG_FALL_TIME := 240.0
## An uprooted sapling or burnt snag with no wood in it rots away after this
## long lying on the ground (seconds).
const DEAD_WOOD_ROT_TIME := 30.0

# How many villagers can work one site at once
const TREE_WORKERS := 1
const BOULDER_WORKERS := 2
const FIELD_WORKERS := 3

# Death and violence (metres per second)
## A thrown villager landing faster than this dies.
const LETHAL_IMPACT_SPEED := 14.0
## Thrown faster than this (m/s), a villager screams all the way down.
const FALL_SCREAM_SPEED := 15.0
## A violent death makes the nearest villager within this distance (m) shriek.
const SHRIEK_RADIUS := 18.0
## A building catching fire with a villager this close (m) sets the village screaming.
const CRY_OUT_RADIUS := 30.0
## A flying object hitting a villager faster than this kills them.
const CRUSH_SPEED := 8.0
## Villagers whose resting place is deeper than this under the sea drown.
const DROWN_DEPTH := 1.5
## Corpses are cleared away after this long (seconds).
const CORPSE_LIFETIME := 300.0

# Construction
const HOUSE_WOOD := 60
const HOUSE_STONE := 40
## Builder-seconds of work once the materials are on site.
const HOUSE_BUILD_TIME := 20.0
## Residents per house (used from step 4, population).
const HOUSE_CAPACITY := 4
## Tenements (roadmap 70): the first storey's cost and work, and its beds.
const TENEMENT_WOOD := 100
const TENEMENT_STONE := 80
const TENEMENT_BUILD_TIME := 35.0
const TENEMENT_BEDS := 6
## Storeys at most, what each one after the first costs, and the seconds of
## one follower's work that raise it.
const TENEMENT_STOREYS := 5
const TENEMENT_STOREY_WOOD := 40
const TENEMENT_STOREY_STONE := 50
const TENEMENT_STOREY_WORK := 25.0
## How readily it catches fire (a house is 0.45), and how much longer it
## burns for each storey over the first.
const TENEMENT_FLAMMABILITY := 0.6
const TENEMENT_BURN_PER_STOREY := 0.35
## A falling storey crushes whoever is outside within this many metres of
## its walls, except this share, who are flung clear.
const TENEMENT_FALL_REACH := 3.5
const TENEMENT_FALL_SPARED := 0.3
## Plague exposure, for everyone indoors, from each sick neighbour indoors
## under the same roof (one sick neighbour at arm's length is 1).
const TENEMENT_CONTAGION := 1.0
const FIELD_WOOD := 30
const FIELD_BUILD_TIME := 8.0
## How many builders can work one site at once.
const SITE_BUILDERS := 4
## Idle villagers drafted as builders when a site is placed (if there are
## fewer builders than this already).
const AUTO_BUILDERS := 2
## Largest height difference allowed across a footprint (metres).
const BUILD_MAX_RISE := 3.0
## Shortest gap between "out of materials" messages for one resource (seconds).
const SHORTAGE_MESSAGE_INTERVAL := 20.0

# Faith
const TEMPLE_WOOD := 150
const TEMPLE_STONE := 220
const TEMPLE_BUILD_TIME := 45.0
## How many villagers can worship at the temple at once.
const TEMPLE_WORSHIPPERS := 12
## Belief per second from each worshipper at the temple (before fear).
const BELIEF_PER_WORSHIPPER := 0.25
## Belief per second from every adult, temple or not: the background hum
## of people muttering prayers in your direction.
const BELIEF_PASSIVE := 0.01
## Influence reaches this far from each of the village's buildings...
const INFLUENCE_RADIUS := 45.0
## ...and this far from the temple.
const TEMPLE_INFLUENCE_RADIUS := 90.0
const STARTING_BELIEF := 50.0
## Game seconds between automatic saves.
const AUTOSAVE_INTERVAL := 300.0

# Miracles (costs in belief)
const FIREBALL_COST := 25.0
## Everything within this radius of the blast catches fire and is flung.
const FIREBALL_RADIUS := 7.0
## Villagers this close to the blast die outright.
const FIREBALL_KILL_RADIUS := 2.5
const FIREBALL_PUSH := 14.0
const LIGHTNING_COST := 12.0
## Seconds between strikes while the button is held.
const LIGHTNING_REPEAT := 0.45
const LIGHTNING_KILL_RADIUS := 2.0
const LIGHTNING_IGNITE_RADIUS := 3.0
## The ground shakes under a blast: BLAST_SHAKE per metre of the blast's
## radius (a fireball, a Hellfire stone), LIGHTNING_SHAKE for a bolt. Both
## leave a burn on the ground that fades over SCORCH_TIME seconds.
const BLAST_SHAKE := 0.045
const LIGHTNING_SHAKE := 0.22
const SCORCH_TIME := 60.0
## Fear from a miracle, for those who see it.
const FEAR_OF_MIRACLE := 0.3
const MIRACLE_FEAR_RADIUS := 50.0

# Fire
## Base chance per second that fire jumps to a flammable neighbour (before
## flammability, distance, wind and rain).
const FIRE_SPREAD_RATE := 0.35
## A burning villager dies after this long, unless they reach water.
const VILLAGER_BURN_TIME := 7.0
## How readily villagers catch fire from flames beside them.
const VILLAGER_FLAMMABILITY := 0.35
## Burning villagers run this much faster than they walk.
const PANIC_SPEED := 1.8
## Burnt fields grow back after this long.
const FIELD_REGROW_TIME := 150.0
## Share of the store's wood and food lost when the storehouse burns.
const STOREHOUSE_FIRE_LOSS := 0.4
const FEAR_OF_FIRE := 0.15

# Weather (wind in metres per second)
const WIND_MIN := 1.0
const WIND_MAX := 9.0
## Roughly how often the natural wind picks a new heading and strength.
const WIND_CHANGE_TIME := 70.0
## Above this the wind knocks people over and fire runs wild.
const GALE_STRENGTH := 18.0
## Fear a raining storm puts into everyone under it, per second (less
## towards its edge).
const STORM_DREAD := 0.012
## Chance per second, at twice gale strength, that someone outdoors is blown over.
const GALE_KNOCK_RATE := 0.08
## How strongly the wind pushes things flying through the air.
const WIND_DRAG := 0.08
const MOISTURE_BASE := 0.45
## The climate wanders between wet and dry spells: the moisture it settles
## towards moves this far either side of the base, every few minutes.
const CLIMATE_SWING := 0.3
const CLIMATE_CHANGE_TIME := 300.0
## Moisture each raining cloud adds per second. Kept small: more moisture
## brings more rain clouds, and too strong a loop soaks the island for good.
const MOISTURE_PER_RAIN := 0.00015
## Moisture drifts back to normal over roughly this many seconds.
const MOISTURE_RELAX_TIME := 300.0
const HEATWAVE_DRYING := 0.006
const HEATWAVE_TIME := 90.0
## Fog: in a wet spell (moisture at least FOG_MOISTURE) with the wind under
## FOG_MAX_WIND, every FOG_CHECK_TIME seconds there's a FOG_CHANCE of fog
## rolling in for FOG_TIME seconds. It takes FOG_ROLL_TIME to thicken or
## lift, and a wind over FOG_CLEAR_WIND or a heatwave burns natural fog off.
## In full fog a terror is only seen within FOG_SIGHT metres, and awe from
## it is cut by FOG_AWE_CUT.
const FOG_MOISTURE := 0.55
const FOG_MAX_WIND := 3.5
const FOG_CHECK_TIME := 90.0
const FOG_CHANCE := 0.3
const FOG_TIME := 150.0
const FOG_ROLL_TIME := 12.0
const FOG_CLEAR_WIND := 7.0
const FOG_SIGHT := 9.0
const FOG_AWE_CUT := 0.5
## How much thicker the air looks in full fog than on a clear day.
const FOG_DENSITY := 14.0
## Cold snaps: COLD_TIME seconds of frost, taking COLD_SET_TIME to bite
## and to thaw. While it bites (cold over COLD_BITES): rain falls as snow
## and waters nothing, fields yield COLD_FIELD_YIELD, the sea's edge
## freezes so fishers bring back nothing at full cold, fire spreads
## COLD_FIRE_CUT less readily, everyone gets hungry COLD_HUNGER times as
## fast, and the idle huddle by their doors. Elders and the homeless out
## in it die of cold with a chance of COLD_DEATH_CHANCE a second at full
## cold, unless something is burning within COLD_WARMTH_RADIUS of them.
const COLD_TIME := 120.0
const COLD_SET_TIME := 15.0
const COLD_BITES := 0.5
const COLD_FIELD_YIELD := 0.25
const COLD_FIRE_CUT := 0.6
const COLD_HUNGER := 1.5
const COLD_DEATH_CHANCE := 0.0015
const COLD_WARMTH_RADIUS := 10.0
## Below this moisture the island is in drought.
const DROUGHT_BELOW := 0.3
const CLOUDS_BASE := 3
const CLOUDS_PER_MOISTURE := 8
const CLOUD_SPAWN_INTERVAL := 20.0
const NATURAL_STORM_CHANCE := 0.12
## Seconds between lightning strikes from a storm cloud.
const STORM_STRIKE_MIN := 5.0
const STORM_STRIKE_MAX := 11.0
## Chance per second that heavy rain puts out something burning.
const RAIN_PUTS_OUT := 0.6
## Field moisture gained per second in full rain, and how fast it follows
## the climate otherwise.
const FIELD_RAIN_RATE := 0.05
const FIELD_DRYING_RATE := 0.004
## Harvest multiplier for a parched field and a well-watered one.
const FIELD_YIELD_DRY := 0.25
const FIELD_YIELD_WET := 1.25

# Weather miracles (costs in belief)
const RAIN_COST := 15.0
const STORM_COST := 40.0
const WIND_COST := 10.0
const HEATWAVE_COST := 30.0
const FOG_COST := 15.0
const COLD_SNAP_COST := 30.0
const GUST_MIN := 8.0
const GUST_MAX := 30.0
const GUST_TIME := 45.0

# Sacrifice
const ALTAR_WOOD := 40
const ALTAR_STONE := 100
const ALTAR_BUILD_TIME := 20.0
## Belief from one calm adult sacrificed on the altar, before the
## multipliers below.
const SACRIFICE_BELIEF := 40.0
## Children have less to give.
const SACRIFICE_CHILD := 0.5
## The broken are worth the most: they have stopped hoping, which helps.
const SACRIFICE_BROKEN := 2.0
## A terrified offering is worth up to this much more.
const SACRIFICE_FEAR_BONUS := 0.5
## Someone who merely died on the altar (thrown, struck, burned) counts for
## this share of a proper sacrifice.
const SACRIFICE_CRUDE := 0.5
## How long the ceremony takes once the victim is on the slab (seconds).
const SACRIFICE_TIME := 1.6
## Each offering gluts the altar by this much: offerings are worth
## (1 - glut) of their value. The glut drains away at the recovery rate.
const ALTAR_GLUT_PER_SACRIFICE := 0.2
const ALTAR_GLUT_MAX := 0.8
const ALTAR_GLUT_RECOVERY := 0.2 / 60.0
## Those who watch a sacrifice lose this much despair: relief, mostly
## that it wasn't them.
const SACRIFICE_RELIEF := 0.1
## How many celebrants can kneel in the ring around one altar.
const ALTAR_CELEBRANTS := 8
## Belief per second from each kneeling celebrant (before fear). They are
## mostly there to be spent.
const BELIEF_PER_CELEBRANT := 0.1

# Great miracles (paid for in belief and in celebrants consumed)
const RITUAL_SIZE := 6
const HELLFIRE_COST := 60.0
## Open the Graves (a great miracle): every grave within OPEN_GRAVES_RADIUS,
## however old, gives up its occupant as the god's undead.
const OPEN_GRAVES_COST := 50.0
const OPEN_GRAVES_RADIUS := 30.0
## Bloodlust (a great miracle): the god's soldiers within BLOODLUST_RADIUS
## go into a frenzy for BLOODLUST_TIME seconds: BLOODLUST_SPEED times as
## fast, BLOODLUST_KILL times as likely to kill with a blow, and the good
## god's shields can't turn their blows.
const BLOODLUST_COST := 40.0
const BLOODLUST_RADIUS := 40.0
const BLOODLUST_TIME := 90.0
const BLOODLUST_SPEED := 1.5
const BLOODLUST_KILL := 2.0
const HELLFIRE_TIME := 12.0
const HELLFIRE_STONES := 16
const HELLFIRE_RADIUS := 24.0
const HELLFIRE_BLAST_RADIUS := 4.5
const HELLFIRE_KILL_RADIUS := 1.6

# Plague
const PESTILENCE_COST := 35.0
## A miracle sent beyond the god's influence (only Pestilence can be) costs
## this many times as much.
const FAR_CAST_COST := 2.0
const MIASMA_RADIUS := 8.0
const MIASMA_TIME := 45.0
## Miasma drifts at this share of the wind speed.
const MIASMA_DRIFT := 0.6
## Chance per second of catching it at the heart of the miasma.
const MIASMA_INFECT_RATE := 0.5
## Rain clears miasma this many times faster.
const MIASMA_RAIN_CLEAR := 4.0
## Seconds of carrying it unknowing, then of being sick.
const PLAGUE_INCUBATION := 20.0
const PLAGUE_SICK_TIME := 60.0
const PLAGUE_DEATH_CHANCE := 0.5
const PLAGUE_CHILD_DEATH_CHANCE := 0.8
## The hungry are likelier to die of it.
const PLAGUE_HUNGER_DEATH := 0.2
## The sick pass it to anyone this close...
const PLAGUE_SPREAD_RADIUS := 3.0
## ...this much further downwind per metre per second of wind...
const PLAGUE_WIND_REACH := 0.3
## ...at roughly this chance per second, for one sick neighbour at arm's length.
const PLAGUE_SPREAD_RATE := 0.1
## Plague corpses stay catching this long.
const PLAGUE_CORPSE_TIME := 60.0
## The sick work and walk at this share of their pace.
const PLAGUE_WORK_RATE := 0.5
## Despair per second while sick.
const PLAGUE_DESPAIR := 0.004
## Fear for those who see someone fall sick.
const FEAR_OF_PLAGUE := 0.12
## The well keep away from the visibly sick and plague corpses: anyone
## within this distance steps this far away, at most this often
## (metres, metres, seconds).
const SHUN_RADIUS := 3.0
const SHUN_STEP := 5.0
const SHUN_COOLDOWN := 15.0

# Undeath
const RAISE_DEAD_COST := 30.0
const RAISE_RADIUS := 15.0
## The undead fall apart after this long (seconds).
const UNDEAD_LIFETIME := 480.0
## The undead work and walk at this share of a living pace.
const UNDEAD_WORK_RATE := 0.7

# Fear and despair (fear and despair run from 0 to 1)
## How far away villagers notice something terrible.
const WITNESS_RADIUS := 35.0
const FEAR_OF_DEATH := 0.35
## Fear for a villager the hand picks up, and for those who see it.
const FEAR_OF_GRAB := 0.4
## Seconds after the hand lets go during which a new grab doesn't reset
## how frightened they were before the hand (for the altar's reckoning).
const HANDLING_MEMORY := 60.0
const FEAR_OF_GRAB_ONLOOKERS := 0.08
## Fear from something thrown crashing down nearby.
const FEAR_OF_IMPACT := 0.12
const IMPACT_RADIUS := 20.0
## Fear lost per second.
const FEAR_DECAY := 0.004
## Above this much fear, despair grows...
const DESPAIR_THRESHOLD := 0.5
## ...by this much per second for each unit of fear over the threshold.
const DESPAIR_RATE := 0.012
## Despair lost per second while fear is under the threshold.
const DESPAIR_RECOVERY := 0.002
## A villager breaks at this much despair and stops working, and recovers
## once despair falls back to BROKEN_RECOVERY.
const BROKEN_DESPAIR := 0.85
const BROKEN_RECOVERY := 0.6
## Extra work and walking speed per unit of fear.
const FEAR_WORK_BONUS := 0.6
## Extra belief from worship per unit of fear.
const FEAR_WORSHIP_BONUS := 2.0
## How much despair (a house's average) cuts its birth rate.
const DESPAIR_BIRTH_PENALTY := 0.9

# Awe and devotion (roadmap 56; designed by Claude). The god's own people:
# fear alone turns to despair, fear with awe to devotion.
## Awe gained for each unit of fear felt (seeing the god at work).
const AWE_FROM_FEAR := 0.6
## Awe lost per second (gone in about three minutes).
const AWE_FADE := 0.005
## Devotion gained per second for each unit of the lesser of awe and fear
## (so it takes being both awed and frightened), less what hope takes off.
const DEVOTION_RATE := 0.012
## Devotion lost per second: always a little, more for each unit of despair
## over DEVOTION_DESPAIR (despair eats faith), more for each unit of hope.
const DEVOTION_FADE := 0.0006
const DEVOTION_DESPAIR := 0.5
const DEVOTION_DESPAIR_EROSION := 0.02
const DEVOTION_HOPE_EROSION := 0.01
## At full devotion despair grows this much slower...
const DEVOTION_DESPAIR_SHIELD := 0.6
## ...prayer is worth this much more...
const DEVOTION_WORSHIP_BONUS := 1.0
## ...and hope offered to them takes this much less.
const DEVOTION_HOPE_SHIELD := 0.6
## The devout (at least this devoted) never riot or desert.
const DEVOUT := 0.5
## A follower turns zealot at ZEALOT devotion, and is one until it falls to
## ZEALOT_RECOVERY.
const ZEALOT := 0.85
const ZEALOT_RECOVERY := 0.7
## How often (seconds) the zealots are looked over for a deed, and the
## chance each one goes out to do one; then each rests ZEALOT_REST seconds.
const ZEALOT_CHECK := 3.0
const ZEALOT_DEED_CHANCE := 0.12
const ZEALOT_REST := 75.0
## How far they'll go: a child to cuff, a goat to kill, a good village to
## burn or rob (measured to its store).
const ZEALOT_CUFF_REACH := 30.0
const ZEALOT_BUTCHER_REACH := 40.0
const ZEALOT_RAID_REACH := 260.0
## Fear a cuffed child gets, and the fear of those who see it.
const ZEALOT_CUFF_FEAR := 0.35
const ZEALOT_CUFF_WITNESS := 0.06
## A zealot gives up on a deed after this long.
const ZEALOT_DEED_TIME := 150.0
## Sneaking walk speed, as a share of walking.
const ZEALOT_SNEAK := 0.85

# Population
## Seconds between meals. Each meal is eaten from the food a villager
## carries, wherever they are.
const MEAL_INTERVAL := 90.0
const FOOD_PER_MEAL := 3
## Villagers carry up to this many meals, collected at the store. With none
## left and their next meal at least FETCH_FOOD_AT due (0 just fed, 1 due),
## they go and get more; anyone passing the store tops up anyway.
const RATION_MEALS := 3
const FETCH_FOOD_AT := 0.5
## How often (seconds) a villager at work checks whether to go for food.
const FOOD_CHECK_INTERVAL := 2.0
## Missed meals before a villager starves to death.
const STARVE_AFTER_MEALS := 3.0
## Average seconds between births in a house with a couple and a free bed.
const BIRTH_INTERVAL := 75.0
## Food a birth costs, and the least the store must hold for one to happen.
const BIRTH_FOOD := 6
const BIRTH_MIN_FOOD := 12
## Seconds a child takes to grow up and become useful (or usefully spent).
const CHILD_GROWTH_TIME := 240.0
const CHILD_SCALE := 0.62
## The nursery: cots for children, how far its help reaches (houses within
## this many metres), how much faster those houses breed, and its cost.
const NURSERY_COTS := 8
const NURSERY_RADIUS := 45.0
const NURSERY_BIRTH_BOOST := 2.0
const NURSERY_WOOD := 80
const NURSERY_STONE := 60
const NURSERY_BUILD_TIME := 30.0
## The pest house: mats for this many of the visibly sick, who lie there
## instead of at home and can only give the plague to others inside its
## fence. The village sends its sick to the nearest one with a free mat.
const PEST_HOUSE_BEDS := 6
const PEST_HOUSE_WOOD := 60
const PEST_HOUSE_STONE := 30
const PEST_HOUSE_BUILD_TIME := 25.0

# Settlement
const STARTING_VILLAGERS := 10
const STARTING_WOOD := 90
const STARTING_STONE := 60
const STARTING_FOOD := 60
## A new island, your way (roadmap 71): how the village starts. A lean
## start has this share of the wood, stone, food and belief, two houses and
## two fewer idle hands; a rich one this share, four houses and
## START_RICH_FOUNDERS more people.
const START_LEAN_SHARE := 0.5
const START_RICH_SHARE := 2.0
const START_RICH_FOUNDERS := 4
## How fierce the good gods' raids are. Gentle raids come this many times
## later, a raider fewer and a soul fewer each; merciless ones sooner, with
## more raiders who each save more souls, spare women and children no
## longer, and stay out longer.
const RAIDS_GENTLE_DELAY := 1.6
const RAIDS_GENTLE_PARTY := -1
const RAIDS_GENTLE_SOULS := -1
const RAIDS_MERCILESS_DELAY := 0.6
const RAIDS_MERCILESS_PARTY := 2
const RAIDS_MERCILESS_SOULS := 1
const RAIDS_MERCILESS_MAX := 14
const RAIDS_MERCILESS_TIME := 1.5

# Rival good gods
## How far the rival village is founded from the player's, at least.
const RIVAL_MIN_DISTANCE := 150.0
const RIVAL_VILLAGERS := 9
const RIVAL_WORSHIPPERS := 2
const RIVAL_STARTING_FOOD := 60
const RIVAL_STARTING_BELIEF := 40.0
## Stone for its first buildings (Magpie, 2026-12-13: a good village that
## can't build is no rival).
const RIVAL_STARTING_STONE := 60
## A longer game: GOOD_GODS good gods come to the island one after another.
## When every good village on it is the player's, the next lands
## SUCCESSION_LULL seconds later, on the flattest low plain at least
## SUCCESSION_CLEARANCE beyond the edge of anyone's influence (less on a
## crowded island, never under a fifth of it). If there's no room at all
## it tries again SUCCESSION_RETRY later, and gives up after
## SUCCESSION_TRIES, leaving the island won.
const GOOD_GODS := 3
## The good god's hand: swatted by the evil hand while it is down working a
## miracle, its god loses GOOD_HAND_SWAT_BELIEF belief and its people within
## GOOD_HAND_SWAT_RADIUS of where it worked take GOOD_HAND_SWAT_FEAR fright.
const GOOD_HAND_SWAT_BELIEF := 20.0
const GOOD_HAND_SWAT_FEAR := 0.15
const GOOD_HAND_SWAT_RADIUS := 16.0
const SUCCESSION_LULL := 120.0
const SUCCESSION_CLEARANCE := 60.0
const SUCCESSION_RETRY := 30.0
const SUCCESSION_TRIES := 4
## When the good gods come together (roadmap 75), the next lands this many
## seconds after the last even if its village still stands (the lull included).
const SUCCESSION_OVERLAP := 1200.0
## Each later arrival (the k-th after Olumbeni) is stronger: k ×
## SUCCESSOR_PEOPLE more founders, k × SUCCESSOR_DEFENDERS of them already
## armed, k more houses, k × SUCCESSOR_BELIEF more belief, k ×
## SUCCESSOR_FOOD more food, k × SUCCESSOR_DEVOTION more devotion, and its
## first raid comes GOOD_RAID_FIRST / (1 + k) after it lands.
const SUCCESSOR_PEOPLE := 3
const SUCCESSOR_DEFENDERS := 2
const SUCCESSOR_BELIEF := 60.0
const SUCCESSOR_FOOD := 40
const SUCCESSOR_DEVOTION := 0.08
## The share of each good god's defenders that carry bows, by arrival:
## Olumbeni none, Ademora a third, Kesuwe half.
const SUCCESSOR_ARCHERS := [0.0, 0.34, 0.5]
## The most belief a good god hoards: enough for about twenty shields.
const GOOD_BELIEF_MAX := 200.0
## A good village's devotion to start with, and how much each praying
## worshipper adds per second, up to DEVOTION_MAX (kept below 1, so that
## enough awe always converts).
const DEVOTION_START := 0.6
const DEVOTION_PER_WORSHIPPER := 0.0002
const DEVOTION_MAX := 0.9
## Devotion a good village loses for each of its people who dies of the
## plague (their god didn't cure them).
const PLAGUE_DEVOTION_LOSS := 0.04
## Awe gained per unit of fear felt, averaged over the village, and how
## fast it fades (per second).
const AWE_PER_FEAR := 0.3
const AWE_DECAY := 0.0015
## The least awe that converts a village, however weak its devotion.
const AWE_TO_CONVERT := 0.4

# Hope: the good god's lever against despair (design, "Hope").
## Where a good village's hope settles when nothing happens, and how fast
## (per second) it drifts there; the player's own people drift to none.
const HOPE_GOOD_REST := 0.45
const HOPE_DRIFT := 0.003
const HOPE_FADE := 0.004
## Hope a worshipper at a good shrine gains per second, up to HOPE_PRAYER_MAX.
const HOPE_PRAYER := 0.004
const HOPE_PRAYER_MAX := 0.85
## Hope lost per unit of fear actually felt, and per death mourned.
const HOPE_FEAR_CUT := 0.8
const HOPE_MOURN_CUT := 0.15
## How much hope slows despair (at full hope, despair grows this much slower).
const HOPE_DESPAIR_SHIELD := 0.6
## How much a good village's hope blunts awe (at full hope, this much less).
const HOPE_AWE_SHIELD := 0.5
## A good village isn't converted while its hope is at least this; it is
## "broken" below it, and holds again once it climbs HOPE_RALLY above.
const HOPE_HOLDS := 0.3
const HOPE_RALLY := 0.1
## The good god's blessing: every GOOD_BLESS_INTERVAL seconds (half that
## while the village's hope is broken), for GOOD_BLESS_COST belief, it lifts
## the least hopeful adult below HOPE_BLESS_BELOW by HOPE_BLESSING (and
## calms them by HOPE_BLESS_CALM), and those within HOPE_ONLOOKER_RADIUS
## metres by HOPE_ONLOOKER. Healing and shielding bless in the same way.
const GOOD_BLESS_INTERVAL := 20.0
const GOOD_BLESS_COST := 6.0
const HOPE_BLESS_BELOW := 0.4
const HOPE_BLESSING := 0.5
const HOPE_BLESS_CALM := 0.2
const HOPE_ONLOOKER := 0.12
const HOPE_ONLOOKER_RADIUS := 14.0
## A missionary sows hope in the player's followers within MISSIONARY_RADIUS:
## this much a second. A follower with at least HOPE_DEFECT hope and
## HOPE_DEFECT_DESPAIR despair will listen even short of DEFECT_DESPAIR.
const HOPE_PREACH := 0.02
const HOPE_DEFECT := 0.6
const HOPE_DEFECT_DESPAIR := 0.25
## The player's hopeful followers pray with less conviction: at full hope,
## this much less.
const HOPE_WORSHIP_CUT := 0.5
## The colour of the land under a village: hope warms it gold, despair
## drains it grey, within MOOD_RADIUS metres of its store.
const MOOD_RADIUS := 55.0
## Fear shows on the land too: the ground within MOOD_RADIUS of a village's
## store darkens and loses its colour as its average fear climbs from
## FEAR_SHOWS_FROM to FEAR_SHOWS_FULL.
const FEAR_SHOWS_FROM := 0.15
const FEAR_SHOWS_FULL := 0.7
## Fear felt by a villager stolen from their village.
const FEAR_OF_KIDNAP := 0.6
## The good god's healing of the visibly sick (it can't see the plague while it
## incubates): seconds between rounds, belief per cure, and cures per round.
const GOOD_HEAL_INTERVAL := 4.0
const GOOD_HEAL_COST := 15.0
const GOOD_HEALS_PER_ROUND := 1
## The good god's rain on fires: seconds between checks, and its cost.
const GOOD_RAIN_INTERVAL := 15.0
const GOOD_RAIN_COST := 15.0
## Missionaries: seconds between them, their cost, how long one preaches,
## how close they must be, and who listens.
const MISSIONARY_INTERVAL := 110.0
const MISSIONARY_COST := 30.0
const MISSIONARY_PREACH_TIME := 40.0
const MISSIONARY_RADIUS := 12.0
## Despair a follower needs before they will listen to a missionary, and
## the chance per second, per unit of despair, that they defect.
const DEFECT_DESPAIR := 0.45
## Despair's consequences in the player's village.
## Desertion: a follower with despair over DESERT_DESPAIR walks off to the
## nearest good village of their own accord, with a chance per second of
## up to DESERT_CHANCE (at full despair).
const DESERT_DESPAIR := 0.7
const DESERT_CHANCE := 0.004
## Riots: when at least RIOT_MIN_CROWD followers, and RIOT_SHARE of the
## adults, have despair over RIOT_DESPAIR (the broken excepted), they riot
## at the god's temple (else an altar, else the store). Each blow
## (every RIOT_BLOW_TIME seconds) does RIOT_BLOW_DAMAGE (less to tough
## buildings, see TOUGHNESS), may set it alight
## (RIOT_TORCH_CHANCE) and eases the rioter's despair by RIOT_RELIEF. A
## rioter goes home once their despair is down to RIOT_CALM or their fear
## is up to RIOT_SCATTER_FEAR. Riots are RIOT_COOLDOWN seconds apart. Blows
## stop doing damage once the building is down to RIOT_FLOOR of its
## integrity (a torch can still burn it).
const RIOT_DESPAIR := 0.6
const RIOT_MIN_CROWD := 4
const RIOT_SHARE := 0.3
const RIOT_BLOW_TIME := 1.5
const RIOT_BLOW_DAMAGE := 0.01
const RIOT_TORCH_CHANCE := 0.0015
const RIOT_RELIEF := 0.012
const RIOT_CALM := 0.35
const RIOT_SCATTER_FEAR := 0.6
const RIOT_COOLDOWN := 120.0
const RIOT_FLOOR := 0.4
## A wall loses a chip (a small hole) for every BATTER_CHIP of battering.
const BATTER_CHIP := 0.04
## The broken offer themselves: each idle broken follower within
## VOLUNTEER_REACH metres of an altar walks to it and lies down on the slab,
## with a chance per second of VOLUNTEER_CHANCE.
const VOLUNTEER_CHANCE := 0.008
const VOLUNTEER_REACH := 120.0
const DEFECT_CHANCE := 0.15
const MISSIONARY_MAX_CONVERTS := 2
## A missionary who hasn't got there and back in this long gives up.
const MISSIONARY_TIMEOUT := 240.0

# War
const BARRACKS_WOOD := 120
const BARRACKS_STONE := 90
const BARRACKS_BUILD_TIME := 30.0
## Soldiers a barracks drills at once.
const BARRACKS_SOLDIERS := 8
## Soldiers march and charge faster than even a terrified villager runs.
const SOLDIER_SPEED := 1.7
## How close a soldier must be to strike, seconds between strikes, and the
## chance each strike kills.
const STRIKE_REACH := 1.6
const STRIKE_TIME := 1.0
const STRIKE_KILL_CHANCE := 0.5
## Archers (the archery range, RANGE_ARCHERS at a time): they stop and shoot
## at anyone within ARCHER_RANGE, an arrow every ARCHER_DRAW_TIME seconds,
## flying at ARROW_SPEED and killing with ARCHER_KILL_CHANCE when it lands.
## Caught within a spear's reach they have only a knife: their blows kill
## ARCHER_MELEE as often as a spear's.
## Torchbearers (the brazier, BRAZIER_TORCHES at a time; the evil god's
## alone): on a raid they run at the rival's buildings and fields and set
## them alight, TORCH_TIME seconds each, within TORCH_REACH of their edge.
## With nothing left to burn they fight, at TORCH_MELEE of a spear's
## killing rate.
const BRAZIER_WOOD := 40
const BRAZIER_STONE := 60
const BRAZIER_BUILD_TIME := 16.0
const BRAZIER_TORCHES := 4
const TORCH_TIME := 1.5
const TORCH_REACH := 1.8
const TORCH_MELEE := 0.5
## The feed tells of a torching at most this often (seconds).
const TORCH_NEWS_GAP := 25.0
## Seconds between feed lines about recruits taking up their arms.
const ARMED_NEWS_GAP := 20.0
## The granary (Magpie's call): fields of its village within GRANARY_REACH
## metres of one yield GRANARY_YIELD times as much (several don't stack).
## The fishing hut (roadmap step 49): a drop for fishers' catch, which
## must stand within FISHING_HUT_SHORE metres of the water's edge.
const FISHING_HUT_WOOD := 40
const FISHING_HUT_STONE := 0
const FISHING_HUT_BUILD_TIME := 10.0
const FISHING_HUT_SHORE := 14.0
## The island grows with the gods (roadmap 76): the home island's radius
## is Terrain.HOME_RADIUS times 1 + ISLAND_GROWTH_PER_GOD for each good god
## after the first, and the map grows so ISLET_MAX_REACH (the widest
## channel, the largest islet and a margin) still fits beyond its coast.
const ISLAND_GROWTH_PER_GOD := 0.15
const ISLET_MAX_REACH := 105.0
## The shipyard and boats (roadmap 55). A shipyard stands within
## SHIPYARD_SHORE metres of the water and, while its village has the wood,
## builds boats with its boatwrights' work, up to SHIPYARD_BOATS. A boat
## carries BOAT_SEATS people at BOAT_SPEED m/s, waits BOAT_LOAD_WAIT seconds
## once someone is aboard for anyone else coming, and gives up on an empty
## shore after BOAT_IDLE_WAIT. People landed where their god's influence
## doesn't reach raise a landing camp, which spreads it LANDING_RADIUS.
const SHIPYARD_WOOD := 60
const SHIPYARD_STONE := 10
const SHIPYARD_BUILD_TIME := 14.0
const SHIPYARD_SHORE := 14.0
const SHIPYARD_BOATS := 2
const BOAT_WOOD := 30
const BOAT_SEATS := 8
const BOAT_SPEED := 7.0
const BOAT_LOAD_WAIT := 8.0
const BOAT_IDLE_WAIT := 30.0
## Waiting at a shore this close (metres) counts as at the boat.
const BOAT_BOARD_REACH := 5.0
const LANDING_RADIUS := 40.0
## A good god landing on an island offshore wants this much room (metres
## beyond anyone's influence).
const ISLET_CLEARANCE := 15.0
## The gibbet (roadmap step 48): a villager set down on it is hanged. While
## the body hangs (until it rots, CORPSE_LIFETIME), the village's people
## within GIBBET_RADIUS stay at least GIBBET_FEAR afraid, and good villagers
## there within the god's influence feel GIBBET_AWE of awe a second (scaled
## by how much of their village is watching). The hanging itself frightens
## like a death, GIBBET_HANG_FEAR.
const GIBBET_WOOD := 30
const GIBBET_STONE := 10
const GIBBET_BUILD_TIME := 8.0
const GIBBET_RADIUS := 25.0
const GIBBET_FEAR := 0.3
const GIBBET_HANG_FEAR := 0.4
const GIBBET_AWE := 0.004

## The torture pit (roadmap step 57, Magpie's call). Someone set down in it
## suffers there for PIT_TIME seconds and dies of it, screaming every
## PIT_SCREAM_MIN to PIT_SCREAM_MAX seconds. While they suffer, the
## village's people within PIT_RADIUS stay at least PIT_FEAR afraid, and
## those who serve the god grow PIT_AWE awe a second (the tormentors grow
## crueller); every onlooker in the crowd round it wrings PIT_BELIEF belief
## a second out of the sight; good villagers there within the god's
## influence are awed (PIT_RIVAL_AWE a second). A captive from a good
## village loses PIT_HOPE_LOSS hope a second; once it is gone and they have
## been in at least PIT_TURN_TIME seconds, they are turned: let out alive,
## yours, broken in. The crowd gathers from PIT_CROWD_REACH metres, at most
## PIT_CROWD of them.
const PIT_WOOD := 25
const PIT_STONE := 25
const PIT_BUILD_TIME := 10.0
const PIT_TIME := 150.0
const PIT_SCREAM_MIN := 3.5
const PIT_SCREAM_MAX := 7.0
const PIT_RADIUS := 30.0
const PIT_FEAR := 0.35
const PIT_AWE := 0.004
const PIT_BELIEF := 0.06
const PIT_RIVAL_AWE := 0.005
const PIT_HOPE_LOSS := 0.012
const PIT_TURN_TIME := 45.0
const PIT_CROWD_REACH := 60.0
const PIT_CROWD := 12

## The gladiators' arena (roadmap step 58, Magpie's call). Two men set down
## in the ring fight until one is dead: every ARENA_SWING_MIN to
## ARENA_SWING_MAX seconds each swings, landing with ARENA_HIT (a soldier
## ARENA_SOLDIER_HIT); ARENA_WOUNDS blows kill. The crowd (from
## ARENA_CROWD_REACH metres, at most ARENA_CROWD of them) gives ARENA_BELIEF
## belief a second each while the bout lasts, ARENA_KILL_BELIEF each at the
## kill, and grows ARENA_AWE awe a second. The one who walks out is a
## champion.
const ARENA_WOOD := 60
const ARENA_STONE := 30
const ARENA_BUILD_TIME := 16.0
const ARENA_SWING_MIN := 1.0
const ARENA_SWING_MAX := 1.8
const ARENA_HIT := 0.4
const ARENA_SOLDIER_HIT := 0.55
const ARENA_WOUNDS := 3
const ARENA_CROWD_REACH := 70.0
const ARENA_CROWD := 16
const ARENA_BELIEF := 0.08
const ARENA_KILL_BELIEF := 2.0
const ARENA_AWE := 0.005

## A champion is three times the soldier: he strikes CHAMPION_SPEED times
## as often, kills with CHAMPION_KILL a blow (a soldier STRIKE_KILL_CHANCE:
## three times the kills a second), and takes CHAMPION_TOUGHNESS killing
## blows to bring down, one healing every CHAMPION_HEAL seconds. He walks
## CHAMPION_PACE times a soldier's speed, fears nothing much
## (CHAMPION_NERVE of any fright) and does no other work.
const CHAMPION_SPEED := 2.0
const CHAMPION_KILL := 0.75
const CHAMPION_TOUGHNESS := 3
const CHAMPION_HEAL := 45.0
const CHAMPION_PACE := 1.15
const CHAMPION_NERVE := 0.3
## The watchtower (roadmap step 47): one archer posted on top shoots enemy
## soldiers and raiders within WATCHTOWER_RANGE (further than from the
## ground), sees them coming within WATCHTOWER_SIGHT so the village's
## soldiers turn out before they arrive, and cries out at most every
## WATCHTOWER_ALARM_GAP seconds. Its influence reaches
## WATCHTOWER_INFLUENCE_RADIUS.
## The prison (roadmap step 59): a stockade of PRISON_CELLS places. With a
## jailer at the gate the prisoners break stone in the yard, PRISON_LABOUR_STONE
## stone each every PRISON_LABOUR_TIME seconds; without one, each tries the
## gate with PRISON_ESCAPE_CHANCE a second. Prisoners are fed from the store
## when their hunger reaches PRISON_FEED_AT of a meal. The village's own are
## let out after PRISON_SENTENCE seconds, losing PRISON_CALM despair a second
## inside. Captives from another village lose PRISON_HOPE_LOSS hope a second
## and turn to you once it is gone and they have been held PRISON_TURN_TIME;
## while held they drain their home's hope by PRISON_HOSTAGE_HOPE a second
## each (at most PRISON_HOSTAGE_MAX of them count), and an armed defender of
## theirs within PRISON_RESCUE_REACH of the gate frees them all. A good god
## sends a rescue party at most every GOOD_RESCUE_INTERVAL seconds while any
## of its people are held. A riot loses up to PRISON_RIOT_TAKEN ringleaders
## to the jailer.
const PRISON_WOOD := 90
const PRISON_STONE := 60
const PRISON_BUILD_TIME := 18.0
const PRISON_CELLS := 8
const PRISON_LABOUR_TIME := 20.0
const PRISON_LABOUR_STONE := 1
const PRISON_ESCAPE_CHANCE := 0.004
const PRISON_FEED_AT := 0.9
const PRISON_SENTENCE := 180.0
const PRISON_CALM := 0.004
const PRISON_HOPE_LOSS := 0.002
const PRISON_TURN_TIME := 240.0
const PRISON_HOSTAGE_HOPE := 0.0006
const PRISON_HOSTAGE_MAX := 4
const PRISON_RESCUE_REACH := 6.0
const PRISON_RIOT_TAKEN := 2
const GOOD_RESCUE_INTERVAL := 150.0
const WATCHTOWER_WOOD := 70
const WATCHTOWER_STONE := 30
const WATCHTOWER_BUILD_TIME := 16.0
const WATCHTOWER_RANGE := 28.0
const WATCHTOWER_SIGHT := 75.0
const WATCHTOWER_ALARM_GAP := 40.0
const WATCHTOWER_INFLUENCE_RADIUS := 50.0
const GRANARY_WOOD := 60
const GRANARY_STONE := 40
const GRANARY_BUILD_TIME := 14.0
const GRANARY_REACH := 40.0
const GRANARY_YIELD := 1.4
## The graveyard (roadmap 77): up to GRAVEYARD_DIGGERS gravediggers fetch
## the bodies lying within GRAVEYARD_REACH metres and bury them in its
## plots. At night, one holding GRAVEYARD_FRIGHT_GRAVES graves or more
## frightens anyone outdoors within GRAVEYARD_FRIGHT_RADIUS metres of its
## wall by GRAVEYARD_FRIGHT every GRAVEYARD_FRIGHT_EVERY seconds. The
## bereaved visit a graveyard grave GRAVEYARD_VISIT_BOOST times as often
## (more at dusk, GRAVEYARD_DUSK_BOOST), and each visit there takes
## GRAVE_VISIT_RELIEF of their despair. The good gods build one at
## GOOD_GRAVEYARD_PEOPLE.
const GRAVEYARD_WOOD := 40
const GRAVEYARD_STONE := 30
const GRAVEYARD_BUILD_TIME := 14.0

## The hunting lodge (roadmap 80): HUNTING_LODGE_WOOD to build. Its
## hunters go after rabbits, foxes, seals and wild goats within HUNT_RANGE
## metres of it: they walk to within HUNT_STALK_FROM metres, creep the rest
## at HUNT_SNEAK_SPEED, and throw from HUNT_THROW_RANGE, each throw taking
## HUNT_THROW_TIME seconds and striking home HUNT_HIT of the time (a miss
## sends the quarry running). The kill is carried back to the lodge as
## HUNT_FOOD. Wolves are hunted only by HUNT_WOLF_PARTY together. A chase
## longer than HUNT_GIVE_UP seconds, or quarry that gets HUNT_LOSE_RANGE
## away, is given up.
const HUNTING_LODGE_WOOD := 40
const HUNTING_LODGE_STONE := 0
## Hunters one lodge takes.
const HUNTING_LODGE_HUNTERS := 6
const HUNTING_LODGE_BUILD_TIME := 10.0
const HUNT_RANGE := 150.0
const HUNT_STALK_FROM := 30.0
const HUNT_SNEAK_SPEED := 0.8
const HUNT_THROW_RANGE := 12.0
const HUNT_THROW_TIME := 0.9
const HUNT_HIT := 0.7
const HUNT_FOOD := {"rabbit": 4, "fox": 6, "goat": 16, "seal": 14, "wolf": 8}
const HUNT_WOLF_PARTY := 3
const HUNT_GIVE_UP := 75.0
const HUNT_LOSE_RANGE := 70.0
## A hunter at the lodge with nothing to hunt looks again this often.
const HUNT_LOOK_EVERY := 6.0
## Foragers (roadmap 80): elders, children three-quarters grown and
## anyone the village has no other work for walk the shore (crabs and
## shellfish) or the woods' edge (roots, berries) within FORAGE_RANGE of
## where they were sent, pick for FORAGE_TIME and carry home FORAGE_FOOD.
## A trip to the woods finds herbs FORAGE_HERB_CHANCE of the time.
const FORAGE_RANGE := 60.0
const FORAGE_TIME := 22.0
const FORAGE_FOOD := 2
const FORAGE_HERB_CHANCE := 0.5
## Children this far grown (a share of CHILD_GROWTH_TIME) forage.
const FORAGE_CHILD_GROWTH := 0.75
## Healers (roadmap 80): this many to a pest house. A patient tended there
## survives HEAL_BONUS more often with herbs (half that without); each
## tended recovery or death uses a herb. A healer catches the plague at
## HEALER_CATCH of the usual rate and kneels TEND_TIME by each mat.
const PEST_HOUSE_HEALERS := 2
const HEAL_BONUS := 0.4
const HEALER_CATCH := 0.25
const TEND_TIME := 6.0
## Apprentices and masters (roadmap 80). A child FORAGE_CHILD_GROWTH grown
## follows a housemate with a trade to work and helps: the teacher works
## APPRENTICE_HELP faster while the apprentice is within APPRENTICE_REACH.
## Grown up, they take that trade first.
const APPRENTICE_HELP := 0.5
const APPRENTICE_REACH := 4.0
## Seconds at one trade that make a master, who works MASTER_BONUS faster.
## Moved off it, they keep MASTER_KEEP of the time.
const MASTER_TIME := 480.0
const MASTER_BONUS := 0.25
const MASTER_KEEP := 0.5

## Friends and feuds (roadmap 80). Every FRIEND_TICK seconds, grown-ups who
## work or rest within FRIEND_NEAR metres of each other add up time in each
## other's company; after FRIEND_TIME seconds of it they become friends
## FRIEND_CHANCE of the time (otherwise the count starts again). Nobody has
## more than FRIENDS_MAX friends or ENEMIES_MAX enemies. A friend walking the
## same way (their goal within FRIEND_SAME_WAY metres of yours) and between
## FRIEND_WALK_GAP and FRIEND_WALK_REACH metres behind makes the one ahead
## slow to FRIEND_WAIT_PACE until they catch up.
const FRIEND_TICK := 5.0
const FRIEND_NEAR := 10.0
const FRIEND_TIME := 120.0
const FRIEND_CHANCE := 0.6
const FRIENDS_MAX := 3
const ENEMIES_MAX := 3
const FRIEND_SAME_WAY := 12.0
const FRIEND_WALK_GAP := 2.5
const FRIEND_WALK_REACH := 10.0
const FRIEND_WAIT_PACE := 0.7
## A fox's theft is blamed on a neighbour THEFT_BLAME_CHANCE of the time.
## Slapped at work, a follower blames whoever was working within
## SLAP_GRUDGE_REACH metres and wasn't slapped.
const THEFT_BLAME_CHANCE := 0.34
const SLAP_GRUDGE_REACH := 5.0
## When a riot breaks out, a rioter with an enemy within RIOT_GRUDGE_RANGE
## metres goes for them first: one blow, knocking them GRUDGE_KNOCK m/s off
## their feet, harmlessly, with GRUDGE_FEAR. Enemies within MUTTER_REACH
## metres of each other mutter in their thoughts.
const RIOT_GRUDGE_RANGE := 40.0
const GRUDGE_KNOCK := 3.5
const GRUDGE_FEAR := 0.1
const MUTTER_REACH := 12.0

## The day's shape (roadmap 80). In the DAWN_HOURS after sunrise everyone
## on the way to work, or standing about, within WELL_REACH metres of one
## of their village's wells stops there to drink and wash for WELL_TIME
## seconds, WELL_RING metres beyond its edge, WELL_CROWD at a time. Between MEAL_START
## and MEAL_END o'clock the workers within MEAL_REACH metres of the store
## sit in its shade, MEAL_RING metres out, for MEAL_TIME seconds and eat
## (a portion of food each, if there is any). In the DUSK_HOURS before
## nightfall anyone at leisure sits by their own door, DOOR_SPREAD metres
## either side of it, with a fire there in the hungry season; a grown-up
## calls the household's children in from within CALL_REACH metres.
const DAWN_HOURS := 1.5
const WELL_REACH := 60.0
const WELL_TIME := 6.0
const WELL_RING := 0.6
const WELL_CROWD := 6
const MEAL_START := 12.0
const MEAL_END := 13.0
const MEAL_REACH := 30.0
const MEAL_RING := 2.5
const MEAL_TIME := 12.0
const DUSK_HOURS := 1.5
const DOOR_SPREAD := 1.6
const CALL_REACH := 60.0
const GRAVEYARD_DIGGERS := 2
const GRAVEYARD_REACH := 90.0
const GRAVEYARD_FRIGHT_GRAVES := 8
const GRAVEYARD_FRIGHT_RADIUS := 12.0
const GRAVEYARD_FRIGHT := 0.01
const GRAVEYARD_FRIGHT_EVERY := 2.0
const GRAVEYARD_VISIT_BOOST := 2.0
const GRAVEYARD_DUSK_BOOST := 4.0
const GRAVE_VISIT_RELIEF := 0.06
const GOOD_GRAVEYARD_PEOPLE := 20
## The morgue (Magpie's call): morticians fetch the dead lying within
## MORGUE_REACH metres and sew Abominations out of them at the slab.
const MORGUE_WOOD := 80
const MORGUE_STONE := 60
const MORGUE_BUILD_TIME := 18.0
const MORGUE_MORTICIANS := 2
const MORGUE_REACH := 60.0
## Bodies kept waiting at most, of people and of beasts.
const MORGUE_HUMANS_KEPT := 6
const MORGUE_BEASTS_KEPT := 4
## Seconds to wrap and lift a body before carrying it in.
const MORGUE_LIFT_TIME := 2.0
## An Abomination: two people and a goat, sewn together over
## ABOM_STITCH_WORK mortician-seconds; a village keeps at most ABOM_MAX.
const ABOM_HUMANS := 2
const ABOM_BEASTS := 1
const ABOM_STITCH_WORK := 45.0
const ABOM_MAX := 3
## It falls apart after ABOM_LIFETIME seconds, or after ABOM_HITS blows.
const ABOM_LIFETIME := 300.0
const ABOM_HITS := 8
const ABOM_SPEED := 3.2
const ABOM_MARCH_SPEED := 2.4
## It strikes the nearest of the good god's people every ABOM_STRIKE_TIME
## seconds within ABOM_REACH metres: ABOM_KILL_CHANCE kills, else a knock.
const ABOM_STRIKE_TIME := 2.0
const ABOM_REACH := 1.9
const ABOM_KILL_CHANCE := 0.35
const ABOM_KNOCK := 7.0
## It roars every ABOM_ROAR_TIME seconds in a good village, awing it.
const ABOM_ROAR_TIME := 7.0
const ABOM_ROAR_FEAR := 0.3
const ABOM_ROAR_RADIUS := 22.0
## How far it looks for prey, and the chance a second that an armed enemy
## soldier within ABOM_REACH lands a blow on it.
const ABOM_HUNT_RADIUS := 30.0
const ABOM_SOLDIER_HIT := 0.25
const RANGE_WOOD := 90
const RANGE_STONE := 30
const RANGE_BUILD_TIME := 24.0
const RANGE_ARCHERS := 6
const ARCHER_RANGE := 16.0
const ARCHER_DRAW_TIME := 2.2
const ARROW_SPEED := 24.0
const ARCHER_KILL_CHANCE := 0.3
const ARCHER_MELEE := 0.3
## How far from the point they were sent to raiders look for victims,
## and how far they will chase from where they stand.
const RAID_RADIUS := 35.0
const RAID_CHASE := 45.0
## Seconds with nothing left to attack before raiders go home.
const RAID_GIVE_UP := 12.0
## Good villagers run from raiders this close, this far.
const FLEE_RADIUS := 14.0
const FLEE_DISTANCE := 12.0
## Belief the good god spends to turn aside one blow.
const SHIELD_COST := 10.0
## The good god's army: it trains one defender every so often (seconds),
## for this much belief, until this share of the village's adults (at
## most GOOD_ARMY_MAX) stand guard, but never while food runs short.
const GOOD_TRAIN_INTERVAL := 20.0
const GOOD_TRAIN_COST := 10.0
const GOOD_ARMY_SHARE := 0.45
const GOOD_ARMY_MAX := 8
const GOOD_TRAIN_MIN_FOOD := 20
## How often the good god sends its village's idle adults to work.
const GOOD_IDLE_INTERVAL := 15.0
## The good village plans its own growth every GOOD_PLAN_INTERVAL seconds
## (Magpie, 2026-12-13: the good gods must build and spread far more
## aggressively): a field when its fields are fully worked and the store
## holds less than GOOD_FOOD_PER_HEAD food a person, a house when fewer than
## GOOD_SPARE_BEDS beds are free, a well if it has none, and a nursery once
## GOOD_NURSERY_CHILDREN children are about. It may have GOOD_MAX_FIELDS
## fields and one more for every GOOD_PEOPLE_PER_FIELD people (at most
## GOOD_FIELD_CAP), and GOOD_MAX_HOUSES houses and one more for every
## GOOD_PEOPLE_PER_HOUSE (at most GOOD_HOUSE_CAP). It raises one building
## at a time and another for every GOOD_PEOPLE_PER_SITE people, up to
## GOOD_MAX_SITES, never two of a kind, each with its own builder. While a
## building waits for wood or stone, the idle cut or quarry it,
## GOOD_GATHERERS of each at most. A woodcutter or quarrier whose store
## already holds GOOD_STOCK_ENOUGH puts down their tools to be sent
## elsewhere. With GOOD_FOOD_PER_HEAD food a person in store, spare hands
## go to pray rather than fish, up to GOOD_WORSHIPPERS at the shrine (more
## in a bigger village, below).
## A good village has no more children than it has beds and cots for.
const GOOD_PLAN_INTERVAL := 8.0
const GOOD_FOOD_PER_HEAD := 4
const GOOD_MAX_FIELDS := 4
const GOOD_PEOPLE_PER_FIELD := 8
const GOOD_FIELD_CAP := 8
const GOOD_SPARE_BEDS := 4
const GOOD_MAX_HOUSES := 6
const GOOD_PEOPLE_PER_HOUSE := 4
const GOOD_HOUSE_CAP := 16
const GOOD_PEOPLE_PER_SITE := 10
const GOOD_MAX_SITES := 3
const GOOD_NURSERY_CHILDREN := 4
## Good gods build like you (roadmap step 50): a woodcutter's camp once the
## village has GOOD_CAMP_PEOPLE (where GOOD_CAMP_MIN_TREES or more trees
## stand within GOOD_CAMP_WOODS_REACH), a fishing hut at
## GOOD_FISHING_PEOPLE, a quarry at GOOD_QUARRY_PEOPLE, a granary at
## GOOD_GRANARY_PEOPLE; an archery range (if it fields archers) from
## threat level GOOD_RANGE_THREAT, and a watchtower for every
## GOOD_TOWER_THREAT levels, GOOD_MAX_TOWERS at most.
const GOOD_CAMP_PEOPLE := 6
const GOOD_CAMP_MIN_TREES := 5
const GOOD_CAMP_WOODS_REACH := 26.0
const GOOD_FISHING_PEOPLE := 8
const GOOD_QUARRY_PEOPLE := 10
const GOOD_GRANARY_PEOPLE := 16
const GOOD_RANGE_THREAT := 1.0
const GOOD_TOWER_THREAT := 1.5
const GOOD_MAX_TOWERS := 2
const GOOD_GATHERERS := 4
const GOOD_STOCK_ENOUGH := 150
## Providence (Magpie, 2026-12-13): while its building sites want more wood
## than its store holds, every GOOD_PROVIDENCE_INTERVAL seconds the good god
## pays GOOD_PROVIDENCE_COST belief for GOOD_PROVIDENCE_WOOD wood at its
## store (the good villages stand on open plains, short of trees). The feed
## says so at most every GOOD_PROVIDENCE_QUIET seconds.
const GOOD_PROVIDENCE_INTERVAL := 20.0
const GOOD_PROVIDENCE_COST := 8.0
const GOOD_PROVIDENCE_WOOD := 20
const GOOD_PROVIDENCE_QUIET := 120.0
const GOOD_WORSHIPPERS := 3
## A bigger village keeps one more at prayer for every
## GOOD_PEOPLE_PER_WORSHIPPER people (Magpie, 2026-12-13: busier rivals).
const GOOD_PEOPLE_PER_WORSHIPPER := 8
## Defenders stand guard on a ring this far from the village's store.
const GOOD_GUARD_RADIUS := 14.0
## Every five defenders more stand on a ring this much further out, between
## the posts of the ring inside.
const GOOD_GUARD_RING_STEP := 3.0
## The good god's raiding parties: the first sets out this long into the
## game (seconds), then one every GOOD_RAID_INTERVAL. Each costs belief and
## needs a fed village with at least GOOD_RAID_MIN_ARMY defenders at home.
## The first party is GOOD_RAID_FIRST_PARTY strong and each later one
## brings one more, up to GOOD_RAID_MAX, never more than half the guard.
## (Magpie, 2026-12-13: the rivals were far too easy; was 600 and 300.)
const GOOD_RAID_FIRST := 420.0
const GOOD_RAID_INTERVAL := 240.0
const GOOD_RAID_COST := 20.0
const GOOD_RAID_MIN_ARMY := 4
const GOOD_RAID_FIRST_PARTY := 2
const GOOD_RAID_MAX := 10
## A good raider goes home after saving this many souls, or after this long
## (seconds) away, whichever comes first.
const GOOD_RAID_KILLS := 2
## Vengeance (Magpie, 2026-12-13): awe the evil god strikes into a good
## village, and every building of theirs it wrecks (GOOD_GRIEVANCE_PER_BUILDING
## each), adds to the village's grievance, which fades by GOOD_GRIEVANCE_FADE
## a second. At GOOD_GRIEVANCE_RAID the next raid sets out within
## GOOD_VENGEANCE_DELAY seconds.
const GOOD_GRIEVANCE_PER_BUILDING := 0.08
## Daughter villages (Magpie, 2026-12-13: the rivals should expand). Every
## GOOD_EXPAND_CHECK seconds a good village of GOOD_EXPAND_PEOPLE or more,
## fed, at peace for a minute and with belief to spare, sends GOOD_SETTLERS
## of its people (at least GOOD_SETTLERS_MIN, men and women alike) to found
## a daughter village GOOD_EXPAND_NEAR to GOOD_EXPAND_FAR metres off, on
## the same land and GOOD_EXPAND_CLEARANCE clear of everyone's influence,
## leaning towards the evil village (GOOD_EXPAND_LEAN per metre). It pays
## GOOD_EXPAND_BELIEF_COST belief (keeping GOOD_EXPAND_BELIEF) and
## GOOD_EXPAND_FOOD_COST food. Each village founds GOOD_MAX_DAUGHTERS at
## most, one per GOOD_EXPAND_COOLDOWN seconds (the first wait counts from
## the start), and none while GOOD_MAX_VILLAGES good villages stand.
const GOOD_EXPAND_CHECK := 20.0
const GOOD_EXPAND_COOLDOWN := 360.0
const GOOD_EXPAND_PEOPLE := 20
const GOOD_EXPAND_BELIEF := 20.0
const GOOD_EXPAND_BELIEF_COST := 30.0
const GOOD_EXPAND_FOOD_COST := 40
const GOOD_MAX_DAUGHTERS := 2
const GOOD_MAX_VILLAGES := 8
const GOOD_EXPAND_NEAR := 80.0
const GOOD_EXPAND_FAR := 160.0
const GOOD_EXPAND_CLEARANCE := 25.0
const GOOD_EXPAND_LEAN := 0.05
const GOOD_SETTLERS := 6
const GOOD_SETTLERS_MIN := 4
## On the road: settlers within GOOD_SETTLE_RADIUS of the spot have
## arrived; the village is founded when all have, or after GOOD_SETTLE_WAIT
## seconds with GOOD_SETTLERS_KEEP there. Fewer than that left, or
## GOOD_SETTLE_GIVE_UP seconds gone, and they go home.
const GOOD_SETTLE_RADIUS := 10.0
const GOOD_SETTLE_WAIT := 90.0
const GOOD_SETTLE_GIVE_UP := 240.0
const GOOD_SETTLERS_KEEP := 3
## A daughter village starts with a store, a field, two houses, a well and a
## shrine, these goods and this much belief, and sends its first raid
## GOOD_DAUGHTER_FIRST_RAID seconds after it is founded.
const GOOD_DAUGHTER_FOOD := 80
const GOOD_DAUGHTER_WOOD := 60
const GOOD_DAUGHTER_STONE := 40
const GOOD_DAUGHTER_BELIEF := 30.0
const GOOD_DAUGHTER_FIRST_RAID := 300.0
const GOOD_GRIEVANCE_FADE := 0.0005
const GOOD_GRIEVANCE_RAID := 0.15
const GOOD_VENGEANCE_DELAY := 45.0
const GOOD_RAID_TIME := 120.0
## The good god sizes up the evil village: its adults count one each and
## its soldiers THREAT_PER_SOLDIER. Past THREAT_BASE, every THREAT_STEP more
## is a threat level (at most THREAT_MAX_LEVEL). Each level makes the good
## god arm its men faster and keep more of them (GOOD_ARMY_MAX grows by
## THREAT_ARMY each), send raids sooner (the interval divided by 1 +
## THREAT_HASTE per level), with THREAT_PARTY more raiders and a larger
## share of the guard (THREAT_SHARE more of those at home), each staying
## to save one more soul and THREAT_RAID_TIME seconds longer.
const THREAT_PER_SOLDIER := 2.0
const THREAT_BASE := 12.0
const THREAT_STEP := 10.0
const THREAT_MAX_LEVEL := 3.0
const THREAT_ARMY := 2
const THREAT_HASTE := 0.35
const THREAT_PARTY := 2.0
const THREAT_SHARE := 0.15
const THREAT_RAID_TIME := 30.0
## At each new threat level the good god raises a house in its village and
## this many men come to live in it.
const THREAT_VOLUNTEERS := 2
## The good god's raiders never strike a woman or a child, and never leave
## a village with fewer than this many people.
const GOOD_MERCY_FLOOR := 3
## The evil god's soldiers go for women and children first: one counts as
## this many metres nearer than a man when they choose whom to chase.
const PREY_PREFERENCE := 20.0

## --- Buildings that break and burn away ---
## Impact energy (joules: half mass times speed squared) that knocks down a
## house. A middling boulder thrown hard does about a third of that; a big
## one flattens it. Other buildings scale it by their toughness.
const STRUCTURE_ENERGY := 200000.0
## Hits weaker than this share of a building's integrity leave no mark.
const STRUCTURE_MIN_DAMAGE := 0.03
## Buildings that can't fall (stores, temples, altars) stop at this.
const STRUCTURE_FLOOR := 0.15
## A building with a separate roof (a mesh named "roof") loses it when fire
## has eaten this much of it...
const ROOF_FALLS_BURNT := 0.35
## ...or when blows have left it this sound. It comes back when it is fully
## mended. A house without a roof can't be slept in or bred in.
const ROOF_FALLS_AT := 0.3
## How long the roof takes to cave in (seconds).
const ROOF_FALL_TIME := 1.1
## Damage a blast does to a building at its heart (fireball, hellfire), and
## a lightning bolt's.
const FIREBALL_STRUCTURE_DAMAGE := 0.7
const LIGHTNING_STRUCTURE_DAMAGE := 0.15
## Pieces of rubble in the world at once, and how long each lies there.
const MAX_DEBRIS := 220
const DEBRIS_LIFETIME := 30.0
## Toughness of each building, relative to a house.
const TOUGHNESS := {"house": 1.0, "nursery": 1.1, "pest_house": 0.8, "barracks": 1.6, "storehouse": 2.0, "altar": 3.0, "temple": 4.0, "well": 1.5, "idol": 2.0, "camp": 0.9, "quarry": 3.0, "range": 1.0, "brazier": 2.0, "granary": 1.2, "morgue": 1.4, "watchtower": 0.9, "gibbet": 1.0, "fishing_hut": 0.8, "shipyard": 1.0, "landing": 0.6, "pit": 2.5, "arena": 1.4, "prison": 1.6, "monument": 6.0, "tenement": 1.8, "graveyard": 3.0, "hunting_lodge": 0.9}
## Mending: integrity restored per second of a builder's work, and the wood
## each tenth of a building's integrity costs.
const REPAIR_RATE := 0.04
const REPAIR_WOOD := 4
const REPAIR_STEP := 0.1
## How far a mender comes from.
const REPAIR_RADIUS := 60.0
## Seconds a house takes to burn away with nobody fighting it; the others
## scale by size.
const HOUSE_BURN_TIME := 90.0
## Firefighting with water: buckets that put out a house-sized fire (more
## for bigger ones) if they come faster than the flames dry them off
## (buckets a second), how far from a fire a village looks for water, and
## how long filling and throwing a bucket take.
const BUCKETS_TO_PUT_OUT := 6.0
const WATER_EVAPORATION := 0.12
const WATER_REACH := 70.0
const BUCKET_FILL_TIME := 1.2
const BUCKET_THROW_TIME := 0.6
## The well: cost and building time.
const WELL_WOOD := 20
const WELL_STONE := 30
const WELL_BUILD_TIME := 15.0
## An idol: cheap in wood, heavy in stone, quick to raise.
const IDOL_WOOD := 10
const IDOL_STONE := 30
const IDOL_BUILD_TIME := 12.0

## --- Village life ---
## Paths: each footstep (one every PATH_STRIDE metres walked) treads the
## ground under it this much (1 is a bare path); every PATH_REGROW_INTERVAL
## seconds one 64 m square of the island grows back by PATH_REGROW (so a
## path nobody uses fades in ten minutes or so). Walkers on a bare path go
## PATH_SPEED_BONUS faster.
const PATH_STRIDE := 1.5
const PATH_TREAD := 0.04
const PATH_REGROW := 0.94
const PATH_REGROW_INTERVAL := 1.0
const PATH_SPEED_BONUS := 0.2
## Old age: a villager is an elder from ELDER_AGE seconds old (childhood
## included) and dies of old age between OLD_AGE_MIN and OLD_AGE_MAX
## seconds after that. Elders work and walk at ELDER_WORK_RATE and have no
## more children. A village's founders are aged from childhood's end to
## STARTING_AGE_MAX (a few of them already old), so the generations overlap:
## people die, and free beds for children, at different times. Grown
## newcomers (volunteers) are young, up to YOUNG_ADULT_AGE_MAX.
const ELDER_AGE := 2700.0
const OLD_AGE_MIN := 600.0
const OLD_AGE_MAX := 1500.0
const ELDER_WORK_RATE := 0.7
const STARTING_AGE_MAX := 3000.0
const YOUNG_ADULT_AGE_MAX := 900.0
## Mourning: housemates within MOURN_RADIUS of a death go and kneel by the
## body for MOURN_TIME seconds, sinking MOURN_DESPAIR further into despair.
## Afterwards, each second an idle mourner may visit the grave
## (GRAVE_VISIT_CHANCE) and kneel there for GRAVE_VISIT_TIME.
const MOURN_RADIUS := 80.0
const MOURN_TIME := 15.0
const MOURN_DESPAIR := 0.08
const GRAVE_VISIT_CHANCE := 0.004
const GRAVE_VISIT_TIME := 10.0


# Corruption (provisional; see Corruption)
## Corruption is worked out every CORRUPT_TICK seconds. Each sacrifice
## blots CORRUPT_PER_SACRIFICE within CORRUPT_ALTAR_RADIUS of its altar.
## The temple seeps CORRUPT_SEEP a second into a cone CORRUPT_TEMPLE_RADIUS
## wide, CORRUPT_RADIUS_PER_SOUL wider for every soul sacrificed, up to
## CORRUPT_TEMPLE_MAX. Ground at least CORRUPT_SPREAD_MIN corrupted creeps
## into its neighbours (CORRUPT_FALLOFF less each, CORRUPT_SPREAD_RATE of
## the way a second), inside the god's influence only; outside it fades by
## CORRUPT_FADE a second. Hellfire's craters and opened graves blot too.
const CORRUPT_TICK := 2.0
const CORRUPT_PER_SACRIFICE := 0.3
const CORRUPT_ALTAR_RADIUS := 8.0
const CORRUPT_SEEP := 0.01
const CORRUPT_TEMPLE_RADIUS := 10.0
const CORRUPT_RADIUS_PER_SOUL := 0.75
const CORRUPT_TEMPLE_MAX := 40.0
const CORRUPT_SPREAD_MIN := 0.5
const CORRUPT_FALLOFF := 0.1
const CORRUPT_SPREAD_RATE := 0.02
const CORRUPT_FADE := 0.002
const CORRUPT_HELLFIRE := 0.6
const CORRUPT_HELLFIRE_RADIUS := 6.0
const CORRUPT_GRAVE := 0.4
const CORRUPT_GRAVE_RADIUS := 3.5
## What it does: trees wither on ground at least CORRUPT_WITHER corrupted;
## a field yields CORRUPT_FIELD_CUT less at full corruption; everyone on it
## keeps fear of at least CORRUPT_UNEASE times the corruption and despairs
## by CORRUPT_DESPAIR a second at full; the god's worshippers pray
## CORRUPT_WORSHIP more (a good god's that much less); the undead fall
## apart CORRUPT_UNDEAD_SLOWER slower; and a good village loses
## CORRUPT_DEVOTION_DRAIN devotion a second times the corruption under its
## buildings.
const CORRUPT_WITHER := 0.6
## No sapling comes up on ground at least this corrupted.
const CORRUPT_SAPLING := 0.3
## The feed remarks on it once this many patches of ground are corrupted.
const CORRUPT_NOTICED := 40
const CORRUPT_FIELD_CUT := 0.6
const CORRUPT_UNEASE := 0.3
const CORRUPT_DESPAIR := 0.0015
const CORRUPT_WORSHIP := 0.5
const CORRUPT_UNDEAD_SLOWER := 0.5
const CORRUPT_DEVOTION_DRAIN := 0.002

# --- Music ---------------------------------------------------------------
## The music director looks at the island every MUSIC_CHECK seconds. War
## or unease starts at once; the music only calms down once things have
## stayed calmer for MUSIC_HOLD seconds. The village is uneasy when its
## average fear or despair reaches MUSIC_FEAR or MUSIC_DESPAIR (or it
## burns, sickens or riots). After the verdict's sting, MUSIC_STING_REST
## seconds of silence.
const MUSIC_CHECK := 1.0
const MUSIC_HOLD := 20.0
const MUSIC_FEAR := 0.35
const MUSIC_DESPAIR := 0.35
const MUSIC_STING_REST := 20.0
## Dread plays for at least MUSIC_DREAD_GREAT seconds after a great
## miracle, and MUSIC_DREAD_SKY after the sky last moved. The village's
## unease turns to plague once MUSIC_PLAGUE_SHARE of its people are sick.
## Moods of equal weight (calm, night, the rival's village) give way to each
## other after MUSIC_SWAP seconds, so panning along a border doesn't flicker.
const MUSIC_DREAD_GREAT := 40.0
const MUSIC_DREAD_SKY := 12.0
const MUSIC_PLAGUE_SHARE := 0.15
const MUSIC_SWAP := 6.0

# --- The land moving ----------------------------------------------------
## A shaping of the land moves it every LAND_STEP seconds. Each time the
## ground has twisted a building's footings by LAND_HEAVE_CHIP metres (the
## difference between its corners' rise), its walls crack for
## LAND_SHEAR_DAMAGE of its integrity per metre. A building whose ground
## sinks LAND_DROWN_DEPTH below the sea goes under. Fields are laid over
## moving ground every LAND_FIELD_RELAY seconds.
const LAND_STEP := 0.1
const LAND_HEAVE_CHIP := 0.15
const LAND_SHEAR_DAMAGE := 0.8
const LAND_DROWN_DEPTH := 0.5
const LAND_FIELD_RELAY := 0.5
## Hellfire's stones dent a crater LAND_CRATER_DEPTH deep and
## LAND_CRATER_RADIUS across where they land, in LAND_CRATER_TIME seconds.
const LAND_CRATER_DEPTH := 0.9
const LAND_CRATER_RADIUS := 4.5
const LAND_CRATER_TIME := 0.3

# --- Idols ----------------------------------------------------------------
## Each idol seeps IDOL_SEEP corruption a second into a cone IDOL_RADIUS
## wide around it. Within IDOL_REACH of it, corruption creeps even outside
## the god's influence, starts creeping from IDOL_SPREAD_MIN, loses only
## IDOL_FALLOFF a step (so its halo runs further) and creeps
## IDOL_SPREAD_RATE of the way a second (faster).
const IDOL_SEEP := 0.015
const IDOL_RADIUS := 9.0
const IDOL_REACH := 30.0
const IDOL_SPREAD_MIN := 0.35
const IDOL_FALLOFF := 0.05
const IDOL_SPREAD_RATE := 0.1


# --- Day and night ----------------------------------------------------------
## A whole day lasts DAY_LENGTH seconds; the sun is down for NIGHT_SHARE of
## it. A new game starts at DAY_START_HOUR. Villagers go to bed (and get up)
## up to SLEEP_STAGGER hours either side of nightfall (and daybreak). A
## couple asleep at home make children NIGHT_BIRTHS times as often.
const DAY_LENGTH := 720.0
const NIGHT_SHARE := 0.25
const DAY_START_HOUR := 8.0
const SLEEP_STAGGER := 0.6
const NIGHT_BIRTHS := 2.0
## Dragging the sky costs SKY_BELIEF_PER_HOUR belief for each hour it is
## moved, and gives everyone awake SKY_FEAR_PER_HOUR fear per hour (handed
## out in lumps of SKY_FEAR_LUMP, so they flinch). The island gets used to
## it: every SKY_JADED_HOURS hours moved lately divide the fright further,
## and that wears off at SKY_JADED_FADE hours a second.
const SKY_BELIEF_PER_HOUR := 2.0
const SKY_FEAR_PER_HOUR := 0.05
const SKY_FEAR_LUMP := 0.06
const SKY_JADED_HOURS := 6.0
const SKY_JADED_FADE := 0.05


# --- Souls ------------------------------------------------------------------
## A soul is caught if the body lies within SOUL_REACH_TEMPLE metres of the
## temple (it goes there first), else within SOUL_REACH_ALTAR of an altar
## or SOUL_REACH_IDOL of an idol (the nearest).
const SOUL_REACH_TEMPLE := 70.0
const SOUL_REACH_ALTAR := 45.0
const SOUL_REACH_IDOL := 35.0
## A caught soul flies at SOUL_SPEED m/s (taking SOUL_MIN_FLIGHT to
## SOUL_MAX_FLIGHT seconds), arcing up SOUL_ARC of the distance, and goes
## into the temple SOUL_TEMPLE_HEIGHT metres up (its eye).
const SOUL_SPEED := 12.0
const SOUL_MIN_FLIGHT := 1.5
const SOUL_MAX_FLIGHT := 7.0
const SOUL_ARC := 0.3
const SOUL_TEMPLE_HEIGHT := 9.0
## A soul nobody catches rises SOUL_STRAY_RISE metres and fades in
## SOUL_STRAY_TIME seconds.
const SOUL_STRAY_RISE := 14.0
const SOUL_STRAY_TIME := 3.5
## The hoard over the temple is at its largest at SOUL_HOARD_FULL souls,
## and turns at SOUL_HOARD_SPIN radians a second.
const SOUL_HOARD_FULL := 60.0
const SOUL_HOARD_SPIN := 0.35
## A soul flight remembers whose soul it was; the village keeps the last
## SOUL_NAMES_KEPT names, for the shades of the soul host.
const SOUL_NAMES_KEPT := 60


# --- The soul host ----------------------------------------------------------
## The Soul Host costs HOST_COST belief and HOST_SOULS banked souls for each
## shade, as many as the bank pays for up to HOST_MAX, standing within
## HOST_SPREAD metres of where it is cast.
const HOST_COST := 30.0
const HOST_SOULS := 5
const HOST_MAX := 8
const HOST_SPREAD := 4.0
## A shade lasts SPECTRE_LIFETIME seconds (longer on rotten ground, like the
## undead), fading out over its last SPECTRE_FADE_TIME. It takes
## SPECTRE_HITS killing blows to undo; fire, falls, plague, cold and hunger
## don't touch it, the sea does. Every SPECTRE_DREAD_EVERY seconds it
## frightens everyone within SPECTRE_DREAD_RADIUS by SPECTRE_DREAD. It floats
## SPECTRE_HOVER metres off the ground.
const SPECTRE_LIFETIME := 240.0
const SPECTRE_FADE_TIME := 15.0
const SPECTRE_HITS := 2
const SPECTRE_DREAD := 0.04
const SPECTRE_DREAD_EVERY := 2.5
const SPECTRE_DREAD_RADIUS := 9.0
const SPECTRE_HOVER := 0.3


# --- The earthquake ---------------------------------------------------------
## The Earthquake costs QUAKE_COST belief and QUAKE_SOULS banked souls. The
## god drags the fault: QUAKE_MIN_LENGTH to QUAKE_MAX_LENGTH metres.
const QUAKE_COST := 45.0
const QUAKE_SOULS := 12
const QUAKE_MIN_LENGTH := 14.0
const QUAKE_MAX_LENGTH := 60.0
## The main shock lasts QUAKE_TIME seconds; QUAKE_AFTERSHOCKS follow at
## QUAKE_AFTERSHOCK of its strength. Every QUAKE_JOLT_EVERY seconds of
## shaking, everything within QUAKE_REACH metres of the fault is jolted,
## harder the nearer it is: people take QUAKE_FEAR fear and may be thrown
## off their feet (QUAKE_TOPPLE_PEOPLE), buildings crack for up to
## QUAKE_JOLT_DAMAGE, and trees may topple (QUAKE_TOPPLE_TREES).
const QUAKE_TIME := 9.0
const QUAKE_AFTERSHOCKS := 2
const QUAKE_AFTERSHOCK := 0.4
const QUAKE_JOLT_EVERY := 0.75
const QUAKE_REACH := 30.0
const QUAKE_FEAR := 0.06
const QUAKE_TOPPLE_PEOPLE := 0.18
const QUAKE_JOLT_DAMAGE := 0.09
const QUAKE_TOPPLE_TREES := 0.08
## The tear runs along the fault at QUAKE_TEAR_SPEED m/s. Every
## QUAKE_SHAPE_STEP metres the land sinks QUAKE_TRENCH_DEPTH into a trench
## QUAKE_TRENCH_RADIUS wide and heaves up QUAKE_UPLIFT, QUAKE_UPLIFT_OFFSET
## to one side (QUAKE_UPLIFT_RADIUS wide), over QUAKE_LAND_TIME seconds,
## and rots (QUAKE_ROT within QUAKE_ROT_RADIUS). Dust bursts every
## QUAKE_DUST_STEP metres. A building within QUAKE_SPLIT_WIDTH of the line
## (plus half its size) comes down; anyone within QUAKE_SWALLOW_WIDTH falls in.
const QUAKE_TEAR_SPEED := 9.0
const QUAKE_SHAPE_STEP := 4.0
const QUAKE_TRENCH_RADIUS := 4.0
const QUAKE_TRENCH_DEPTH := 1.6
const QUAKE_UPLIFT_OFFSET := 6.0
const QUAKE_UPLIFT_RADIUS := 6.0
const QUAKE_UPLIFT := 0.9
const QUAKE_LAND_TIME := 2.5
const QUAKE_ROT := 0.5
const QUAKE_ROT_RADIUS := 4.0
const QUAKE_DUST_STEP := 5.0
const QUAKE_SPLIT_WIDTH := 1.5
const QUAKE_SWALLOW_WIDTH := 1.1
## The fissure is QUAKE_FISSURE_WIDTH metres across at its widest, stays
## open QUAKE_FISSURE_LIFETIME seconds and closes over the last
## QUAKE_FISSURE_CLOSE.
const QUAKE_FISSURE_WIDTH := 2.6
const QUAKE_FISSURE_LIFETIME := 600.0
const QUAKE_FISSURE_CLOSE := 30.0
## The view shakes by up to SHAKE_METRES, less the further the camera looks
## from the quake (nothing beyond SHAKE_REACH).
const SHAKE_METRES := 0.9
const SHAKE_REACH := 220.0

# --- The Volcano (great miracle) ---
## The Volcano costs VOLCANO_COST belief, RITUAL_SIZE celebrants and
## VOLCANO_SOULS banked souls.
const VOLCANO_COST := 70.0
const VOLCANO_SOULS := 20
## The land rises into a cone VOLCANO_RADIUS wide and VOLCANO_HEIGHT high
## over VOLCANO_RISE_TIME seconds, with a crater VOLCANO_CRATER_RADIUS wide
## and VOLCANO_CRATER_DEPTH deep in its top. Then it erupts for
## VOLCANO_ERUPT_TIME seconds, and its crater cools over VOLCANO_COOL_TIME.
const VOLCANO_RADIUS := 28.0
const VOLCANO_HEIGHT := 18.0
const VOLCANO_CRATER_RADIUS := 8.0
const VOLCANO_CRATER_DEPTH := 6.0
const VOLCANO_RISE_TIME := 8.0
const VOLCANO_ERUPT_TIME := 35.0
const VOLCANO_COOL_TIME := 60.0
## Everyone who sees it takes fear as from a great miracle (twice as far),
## and more every VOLCANO_FEAR_EVERY seconds while it erupts.
const VOLCANO_FEAR_EVERY := 2.0
const VOLCANO_FEAR := 0.08
## Lava bombs fly every VOLCANO_BOMB_EVERY seconds, landing VOLCANO_BOMB_MIN
## to VOLCANO_BOMB_MAX metres out: anyone within VOLCANO_BOMB_KILL of where
## one lands dies, anyone within VOLCANO_BOMB_RADIUS is knocked down, and
## what's there burns and cracks (VOLCANO_BOMB_DAMAGE).
const VOLCANO_BOMB_EVERY := 0.7
const VOLCANO_BOMB_MIN := 10.0
const VOLCANO_BOMB_MAX := 48.0
const VOLCANO_BOMB_KILL := 1.3
const VOLCANO_BOMB_RADIUS := 3.5
const VOLCANO_BOMB_DAMAGE := 0.25
## LAVA_FLOWS flows pour over the rim, at these seconds into the eruption.
## Each runs downhill at LAVA_SPEED m/s, LAVA_WIDTH wide, for up to
## LAVA_LENGTH metres, a point every LAVA_STEP. It kills anyone within its
## width for LAVA_DEADLY seconds after it is laid, sets light to what it
## touches and wrecks buildings (LAVA_DAMAGE a step). It cools over
## LAVA_COOL_TIME and the glow goes over LAVA_FADE, leaving basalt. Where it
## reaches the sea it boils and builds new land, LAVA_SEA_LAND times.
const LAVA_FLOWS := [1.0, 8.0, 16.0]
const LAVA_SPEED := 1.6
const LAVA_WIDTH := 3.6
const LAVA_LENGTH := 70.0
const LAVA_STEP := 1.5
const LAVA_DEADLY := 30.0
const LAVA_DAMAGE := 0.35
const LAVA_COOL_TIME := 75.0
const LAVA_FADE := 20.0
const LAVA_SEA_LAND := 3

# --- The Avatar -----------------------------------------------------------

## The Avatar costs AVATAR_COST belief, RITUAL_SIZE celebrants and
## AVATAR_SOULS banked souls: the god's own body, built of the souls it
## has hoarded, AVATAR_SCALE times a mortal's size.
const AVATAR_COST := 90.0
const AVATAR_SOULS := 40
const AVATAR_SCALE := 8.0
## It climbs out of the ground over AVATAR_RISE_TIME seconds, walks the
## land for AVATAR_TIME and comes apart over AVATAR_DISSOLVE_TIME.
const AVATAR_RISE_TIME := 5.0
const AVATAR_TIME := 70.0
const AVATAR_DISSOLVE_TIME := 4.0
## It strides at AVATAR_SPEED m/s after the nearest of the good god's people
## within AVATAR_HUNT metres of it (a foot coming down every
## AVATAR_STEP_EVERY seconds, rotting the ground it treads on), and with
## nobody to hunt goes back to where it rose and roars every
## AVATAR_ROAR_EVERY seconds (AVATAR_ROAR_FEAR within AVATAR_ROAR_RADIUS).
const AVATAR_SPEED := 3.2
const AVATAR_HUNT := 70.0
const AVATAR_STEP_EVERY := 1.1
const AVATAR_ROAR_EVERY := 8.0
const AVATAR_ROAR_FEAR := 0.15
const AVATAR_ROAR_RADIUS := 60.0
## With its quarry within AVATAR_STOMP_REACH of the stomp point
## (AVATAR_STOMP_AHEAD metres in front), it stamps, at most every
## AVATAR_STOMP_EVERY seconds: anyone within AVATAR_STOMP_KILL dies, anyone
## within AVATAR_STOMP_RADIUS is thrown down, and buildings within it crack
## (AVATAR_STOMP_DAMAGE).
const AVATAR_STOMP_EVERY := 2.4
const AVATAR_STOMP_AHEAD := 3.0
const AVATAR_STOMP_REACH := 5.0
const AVATAR_STOMP_KILL := 2.6
const AVATAR_STOMP_RADIUS := 7.0
const AVATAR_STOMP_DAMAGE := 0.5
## Its presence: AVATAR_FEAR a second to everyone within AVATAR_FEAR_RADIUS
## (signed: the good god's people know whose it is, and are awed).
const AVATAR_FEAR := 0.04
const AVATAR_FEAR_RADIUS := 45.0
const LAVA_SEA_RISE := 1.6

# --- Raising and drowning islands (roadmap 69) ---------------------------------
## Raise an Island costs ISLAND_COST belief, RITUAL_SIZE celebrants and
## ISLAND_SOULS banked souls.
const ISLAND_COST := 90.0
const ISLAND_SOULS := 25
## Both island miracles reach this far (m) past the god's influence.
const ISLAND_REACH := 90.0
## The new island is about ISLAND_RADIUS round, its hill ISLAND_PEAK high
## at most; it comes up over ISLAND_RISE_TIME seconds. It must be cast on
## water at least ISLAND_MIN_DEPTH deep with no land within
## ISLAND_CLEARANCE of the point.
const ISLAND_RADIUS := 34.0
const ISLAND_PEAK := 18.0
const ISLAND_RISE_TIME := 30.0
const ISLAND_MIN_DEPTH := 8.0
const ISLAND_CLEARANCE := 57.0
## Over ISLAND_GREEN_TIME seconds (two seasons) its black rock weathers to
## sand and green; ISLAND_SAPLINGS saplings take root at half green and
## again near the end.
const ISLAND_GREEN_TIME := 1440.0
const ISLAND_SAPLINGS := 10
## The island miracles move the land every ISLAND_STEP seconds.
const ISLAND_STEP := 0.2
## The Drowning costs DROWN_COST belief, RITUAL_SIZE celebrants and
## DROWN_SOULS banked souls. It takes an island no bigger than DROWN_MAX_AREA
## (m²) down to DROWN_FLOOR under the sea over DROWN_TIME seconds, and
## frightens everyone within DROWN_FEAR_REACH of it by DROWN_FEAR every
## DROWN_FEAR_EVERY seconds.
const DROWN_COST := 150.0
const DROWN_SOULS := 40
const DROWN_MAX_AREA := 30000.0
const DROWN_FLOOR := -5.0
const DROWN_TIME := 45.0
const DROWN_FEAR_REACH := 60.0
const DROWN_FEAR := 0.06
const DROWN_FEAR_EVERY := 2.0
## Those on a drowning island are told to run every DROWN_RUN_EVERY seconds.
const DROWN_RUN_EVERY := 2.0


# --- Rituals and ceremonies ---
## A full ring (RITUAL_SIZE or more) kneeling at an altar builds up power
## over RITUAL_CHARGE_TIME seconds, and loses it over RITUAL_DISCHARGE_TIME
## once the ring is broken. A great miracle drawn from a fully charged ring
## costs RITUAL_CHARGED_DISCOUNT less belief.
const RITUAL_CHARGE_TIME := 30.0
const RITUAL_DISCHARGE_TIME := 8.0
const RITUAL_CHARGED_DISCOUNT := 0.3
## Followers within CEREMONY_REACH metres of the altar answer a ceremony's
## call; they have CEREMONY_GATHER_TIME seconds to arrive. They walk round
## it CEREMONY_RING_MIN to CEREMONY_RING_MAX metres out, a step of
## CEREMONY_STEP_DEGREES at a time.
const CEREMONY_REACH := 90.0
const CEREMONY_GATHER_TIME := 25.0
const CEREMONY_RING_MIN := 8.5
const CEREMONY_RING_MAX := 12.0
const CEREMONY_STEP_DEGREES := 24.0
## The Feast of Fear: FEAST_BELIEF belief and FEAST_FOOD food, at least
## FEAST_MIN at the feast. They walk round the altar for FEAST_TIME seconds,
## then the god takes one of them on the slab. Everyone who was there loses
## FEAST_RELIEF despair and takes FEAST_FEAR fear, and for FEAST_AFTER
## seconds the village's fear turns to despair at FEAST_DESPAIR the rate.
const FEAST_BELIEF := 20.0
const FEAST_FOOD := 40
const FEAST_MIN := 4
const FEAST_TIME := 25.0
const FEAST_RELIEF := 0.35
const FEAST_FEAR := 0.15
const FEAST_AFTER := 480.0
const FEAST_DESPAIR := 0.4
## Blood Night: BLOOD_NIGHT_BELIEF belief and a ring of RITUAL_SIZE, only at
## night. The ring walks round the altar for BLOOD_RITE_TIME seconds, then
## dies, one every BLOOD_KILL_EVERY seconds. Until dawn the moon is red,
## every death inside the god's influence gives BLOOD_DEATH_BELIEF belief,
## and every soul on the island is dragged to the temple.
const BLOOD_NIGHT_BELIEF := 30.0
const BLOOD_RITE_TIME := 20.0
const BLOOD_KILL_EVERY := 0.8
const BLOOD_DEATH_BELIEF := 6.0

# Curses (design, "Curses"): cast from the curse menu (V) like miracles,
# inside the god's influence, and laid on the people and buildings there.
## Barrenness: every house and field within CURSE_BARREN_RADIUS metres, for
## CURSE_BARREN_TIME seconds: no children are made in the houses, and the
## fields yield CURSE_BARREN_YIELD of a harvest.
const CURSE_BARREN_COST := 30.0
const CURSE_BARREN_RADIUS := 18.0
const CURSE_BARREN_TIME := 360.0
const CURSE_BARREN_YIELD := 0.25
## Ill Luck: up to CURSE_ILL_LUCK_MAX people within CURSE_REACH metres, for
## CURSE_ILL_LUCK_TIME seconds. They work at CURSE_ILL_LUCK_WORK of their pace
## and have a mishap every CURSE_MISHAP_MIN to CURSE_MISHAP_MAX seconds: a
## fall (CURSE_MISHAP_FEAR fear, and a fright to those around), or with a
## chance of CURSE_MISHAP_DEATH a fatal one.
const CURSE_ILL_LUCK_COST := 20.0
const CURSE_REACH := 6.0
const CURSE_ILL_LUCK_MAX := 4
const CURSE_ILL_LUCK_TIME := 240.0
const CURSE_ILL_LUCK_WORK := 0.7
const CURSE_MISHAP_MIN := 10.0
const CURSE_MISHAP_MAX := 22.0
const CURSE_MISHAP_FEAR := 0.15
const CURSE_MISHAP_DEATH := 0.12
const CURSE_MISHAP_ONLOOKERS := 0.08
## Madness: the one nearest the point, within CURSE_REACH, for
## CURSE_MADNESS_TIME seconds. They run about raving, frightening everyone
## within CURSE_MAD_RADIUS (CURSE_MAD_FEAR every CURSE_MAD_RAVE seconds), and
## every CURSE_MAD_ATTACK_EVERY seconds may (CURSE_MAD_ATTACK_CHANCE) fall on
## the nearest neighbour within CURSE_MAD_ATTACK_REACH, who dies with a
## chance of CURSE_MAD_KILL. At the end they collapse dead with a chance of
## CURSE_MAD_DIE, or come to themselves, shaken (CURSE_MAD_AFTER despair).
const CURSE_MADNESS_COST := 35.0
const CURSE_MADNESS_TIME := 75.0
const CURSE_MAD_RAVE := 2.5
const CURSE_MAD_RADIUS := 9.0
const CURSE_MAD_FEAR := 0.07
const CURSE_MAD_ATTACK_EVERY := 8.0
const CURSE_MAD_ATTACK_CHANCE := 0.4
const CURSE_MAD_ATTACK_REACH := 5.0
const CURSE_MAD_KILL := 0.5
const CURSE_MAD_DIE := 0.5
const CURSE_MAD_AFTER := 0.3

# Prophets (design, "Prophets").
## The player anoints one (from the ceremony menu) for PROPHET_COST belief.
## A prophet walks between pulpits and preaches at each for
## PROPHET_PREACH_TIME seconds, to everyone within PROPHET_RADIUS metres.
const PROPHET_COST := 40.0
const PROPHET_PREACH_TIME := 25.0
const PROPHET_RADIUS := 14.0
## The god's prophet, at home: the god's people fear a little more
## (PROPHET_FEAR a second, up to PROPHET_FEAR_CAP: they work and pray
## harder) and hope less (PROPHET_HOPE_DRAIN a second); every
## PROPHET_RECRUIT_EVERY seconds an idle adult in earshot is sent to pray.
const PROPHET_FEAR := 0.012
const PROPHET_FEAR_CAP := 0.6
const PROPHET_HOPE_DRAIN := 0.02
const PROPHET_RECRUIT_EVERY := 8.0
## Among a good village inside the god's influence: every
## PROPHET_DREAD_EVERY seconds, PROPHET_DREAD fear to those in earshot
## (known for the god's work, so it builds awe), and their hope drains.
const PROPHET_DREAD_EVERY := 2.0
const PROPHET_DREAD := 0.03
## The good god's prophet: raised when the player has one (and the good
## god can pay GOOD_PROPHET_COST; it looks every GOOD_PROPHET_CHECK
## seconds, and not again for GOOD_PROPHET_COOLDOWN after losing one). It
## preaches hope (GOOD_PROPHET_HOPE a second) and calm (GOOD_PROPHET_CALM)
## at home and by the player's store.
const GOOD_PROPHET_COST := 40.0
const GOOD_PROPHET_CHECK := 30.0
const GOOD_PROPHET_COOLDOWN := 180.0
const GOOD_PROPHET_HOPE := 0.02
const GOOD_PROPHET_CALM := 0.01
## A prophet's death: the god's frightens its people (PROPHET_LOSS_FEAR to
## all in earshot of the body); the good god's, killed where the player's
## influence reaches, crushes its village's hope (PROPHET_MARTYR_HOPE each).
const PROPHET_LOSS_FEAR := 0.2
const PROPHET_MARTYR_HOPE := 0.25

## --- Work buildings ---
## The woodcutter's camp: a drop for wood by the forest. Each load
## delivered there has the woodcutters push a sapling into the ground
## between CAMP_REPLANT_MIN and CAMP_REPLANT_RADIUS metres away, until
## CAMP_TREES trees (saplings too) stand within that radius.
const CAMP_WOOD := 30
const CAMP_STONE := 10
const CAMP_BUILD_TIME := 12.0
const CAMP_REPLANT_MIN := 7.0
const CAMP_REPLANT_RADIUS := 26.0
const CAMP_TREES := 22
const CAMP_REPLANT_TRIES := 8
## The quarry: a stone face quarriers can work for ever (up to
## QUARRY_WORKERS at once) and a drop for stone. Each load is
## GATHER_LOAD times the ground's richness: QUARRY_POOR on soft grass,
## rising to 1 with the share of rock (cliffs, high ground, old lava)
## within QUARRY_REACH metres, plus QUARRY_BOULDER_BONUS for each
## boulder lying in that reach.
const QUARRY_WOOD := 50
const QUARRY_STONE := 0
const QUARRY_BUILD_TIME := 20.0
const QUARRY_WORKERS := 4
const QUARRY_REACH := 18.0
const QUARRY_POOR := 0.3
const QUARRY_BOULDER_BONUS := 0.08

## --- Animals ---
## Wild goats: GOAT_HERDS herds of GOAT_HERD_MIN to GOAT_HERD_MAX at the
## start. Every GOAT_BIRTH_INTERVAL seconds one herd of two or more,
## smaller than HERD_LIMIT, has a kid, while the island holds fewer than
## WILD_GOAT_MAX wild goats. Kids are GOAT_KID_SCALE the size and grow up
## in GOAT_GROW_TIME.
const GOAT_HERDS := 5
const GOAT_HERD_MIN := 4
const GOAT_HERD_MAX := 6
const HERD_LIMIT := 8
const WILD_GOAT_MAX := 40
const GOAT_BIRTH_INTERVAL := 150.0
const GOAT_GROW_TIME := 180.0
const GOAT_KID_SCALE := 0.6
## A herd's goats graze within HERD_SPREAD of its grazing ground, which
## wanders HERD_DRIFT metres a second, keeping HERD_KEEP_AWAY beyond every
## village's influence.
const HERD_SPREAD := 7.0
const HERD_DRIFT := 0.25
const HERD_KEEP_AWAY := 20.0
const GOAT_WALK_SPEED := 1.1
const GOAT_RUN_SPEED := 5.0
## Frights reach goats GOAT_FRIGHT_REACH times as far as people. They run
## for GOAT_FLEE_TIME; a fright of GOAT_STAMPEDE_FEAR or more sends a wild
## herd stampeding at GOAT_STAMPEDE_SPEED for GOAT_STAMPEDE_TIME. A
## stampede knocks anyone in its way flying at GOAT_TRAMPLE_KNOCK m/s
## (adding GOAT_TRAMPLE_FEAR) and leaves a field fallow for
## FIELD_TRAMPLE_TIME.
const GOAT_FRIGHT_REACH := 1.5
const GOAT_FLEE_TIME := 4.0
const GOAT_STAMPEDE_FEAR := 0.25
const GOAT_STAMPEDE_SPEED := 7.5
const GOAT_STAMPEDE_TIME := 9.0
const GOAT_TRAMPLE_REACH := 1.1
const GOAT_TRAMPLE_KNOCK := 6.0
const GOAT_TRAMPLE_FEAR := 0.15
const FIELD_TRAMPLE_TIME := 40.0
## On the altar: GOAT_BELIEF belief, glutting it half as much as a person.
const GOAT_BELIEF := 6.0
## The plague kills this share of the goats that fall sick.
const GOAT_PLAGUE_DEATH := 0.7
## A dead goat lies this long before it is gone.
const GOAT_DEAD_TIME := 60.0
## The goat pen: cost, room, and a kid every PEN_BREED_TIME with two or
## more goats in it; a full pen's kid is eaten for GOAT_FOOD food.
const PEN_WOOD := 40
const PEN_BUILD_TIME := 12.0
const PEN_CAPACITY := 8
const PEN_BREED_TIME := 100.0
const GOAT_FOOD := 12
## Slaughter (Magpie's call): every PEN_SLAUGHTER_TIME seconds a pen with
## more than PEN_KEEP goats sends the nearest idle grown follower within
## PEN_BUTCHER_REACH metres to kill one (adults before kids), which takes
## SLAUGHTER_TIME seconds of work; they carry GOAT_MEAT food to the store.
## If nobody is free, the pen asks again every PEN_SLAUGHTER_RETRY seconds.
const PEN_SLAUGHTER_TIME := 75.0
const PEN_SLAUGHTER_RETRY := 6.0
const PEN_KEEP := 3
const PEN_BUTCHER_REACH := 70.0
const SLAUGHTER_TIME := 4.0
const GOAT_MEAT := 16

# --- Wildlife (roadmap 51) ---------------------------------------------------

## Caves in the hills, one bear to each, at least BEAR_CAVE_CLEAR metres
## from a village's start and BEAR_CAVE_SPACING from each other.
const BEAR_CAVES := 3
const BEAR_CAVE_CLEAR := 90.0
const BEAR_CAVE_SPACING := 70.0
## An empty cave takes in a new bear after this many seconds.
const BEAR_RETURN_TIME := 300.0
## A bear sleeps off its last meal for BEAR_HUNT_INTERVAL seconds, then
## hunts within BEAR_HUNT_RANGE of its cave: goats, or anyone with nobody
## else within BEAR_ALONE_RADIUS (the unwary). It gives up on prey that runs
## BEAR_GIVE_UP from its cave.
const BEAR_HUNT_INTERVAL := 150.0
const BEAR_HUNT_RANGE := 70.0
const BEAR_ALONE_RADIUS := 8.0
const BEAR_GIVE_UP := 100.0
const BEAR_WALK_SPEED := 1.6
const BEAR_SPEED := 4.6
## It strikes every BEAR_STRIKE_TIME seconds within BEAR_REACH metres: a
## goat dies; a person dies BEAR_KILL_CHANCE of the time, or is knocked
## flying.
const BEAR_STRIKE_TIME := 1.3
const BEAR_REACH := 1.8
const BEAR_KILL_CHANCE := 0.55
const BEAR_KNOCK := 8.0
## It eats its kill for BEAR_FEED_TIME seconds before going home.
const BEAR_FEED_TIME := 20.0
## Blows it can take (from soldiers, each with BEAR_SOLDIER_HIT a second
## within reach, or a hard landing, which counts BEAR_LANDING_HITS).
const BEAR_HITS := 6
const BEAR_SOLDIER_HIT := 0.8
const BEAR_LANDING_HITS := 2
## People within BEAR_SCARE_RADIUS of a hunting bear run from it.
const BEAR_SCARE_RADIUS := 14.0
## Roused (set down by the god, flung by a miracle, or caught in a fright
## of at least BEAR_ROUSE_FEAR): it hunts anyone within BEAR_RAGE_RANGE,
## wary or not, for BEAR_RAGE_TIME seconds, roaring every BEAR_ROAR_TIME
## (a fright of BEAR_ROAR_FEAR over BEAR_ROAR_RADIUS).
const BEAR_ROUSE_FEAR := 0.25
const BEAR_RAGE_TIME := 45.0
const BEAR_RAGE_RANGE := 30.0
const BEAR_ROAR_TIME := 6.0
const BEAR_ROAR_FEAR := 0.3
const BEAR_ROAR_RADIUS := 22.0
const BEAR_DEAD_TIME := 120.0
## Whales and dolphin pods in the sea, flocks of birds over the land.
const WHALES := 2
const DOLPHIN_PODS := 3
const BIRD_FLOCKS := 4
## Sea creatures flee from the hand within SEA_SHY_RADIUS of the pointer,
## and from a storm cloud within SEA_STORM_MARGIN of its edge.
const SEA_SHY_RADIUS := 14.0
const SEA_STORM_MARGIN := 25.0
## Birds on the ground take off when the hand comes within BIRD_SHY_RADIUS.
const BIRD_SHY_RADIUS := 9.0

# --- Wildlife: rabbits, foxes, wolves, seals, crabs (roadmap 78) -------------
## Counts are for the one-god island; Wildlife scales them with the land.
const WARRENS := 8
const WARREN_START := Vector2i(3, 8)
const FOX_DENS := 6
const WOLF_PACKS := 2
const WOLF_PACK_SIZE := Vector2i(3, 5)
const SEAL_COLONIES := 2
const SEAL_COLONY_SIZE := Vector2i(5, 9)
const CRAB_BEACHES := 6
const CRABS_PER_BEACH := Vector2i(10, 18)
## Homes keep this far from any village's store (metres).
const WARREN_CLEAR := 45.0
const DEN_CLEAR := 40.0
const LAIR_CLEAR := 70.0
const HOME_SPACING := 30.0
## Rabbits graze within RABBIT_RANGE of their warren and bolt underground
## when anyone comes within RABBIT_SHY or anything frightens them, coming
## out RABBIT_HIDE_TIME seconds after it is quiet again.
const RABBIT_RANGE := 15.0
const RABBIT_SHY := 10.0
const RABBIT_HIDE_TIME := 5.0
const RABBIT_HOP_SPEED := 1.5
const RABBIT_RUN_SPEED := 8.0
## A warren breeds a kit every RABBIT_BREED_TIME seconds while the island
## holds fewer than RABBIT_CAP rabbits (scaled with the land), up to
## RABBIT_WARREN_MAX in one warren. An empty warren fills in after
## WARREN_FILL_TIME.
const RABBIT_BREED_TIME := 60.0
const RABBIT_CAP := 70
const RABBIT_WARREN_MAX := 12
const WARREN_FILL_TIME := 60.0
## Each rabbit within RABBIT_NIBBLE_RANGE of a field takes RABBIT_NIBBLE of
## its harvest, up to RABBIT_NIBBLE_MAX.
const RABBIT_NIBBLE_RANGE := 20.0
const RABBIT_NIBBLE := 0.01
const RABBIT_NIBBLE_MAX := 0.3
## Foxes: wary of anyone within FOX_SHY; they hunt rabbits within
## FOX_HUNT_RANGE of the den by day, every FOX_HUNT_INTERVAL seconds, and
## raid a village within FOX_RAID_RANGE once a night, taking a penned kid,
## an unwatched goat, or FOX_STEAL food from a store with nobody within
## FOX_UNWATCHED.
const FOX_SHY := 14.0
const FOX_HUNT_RANGE := 45.0
const FOX_HUNT_INTERVAL := 90.0
const FOX_RAID_RANGE := 140.0
const FOX_STEAL := 4
const FOX_UNWATCHED := 12.0
const FOX_WALK_SPEED := 1.2
const FOX_RUN_SPEED := 6.5
const FOX_REACH := 1.6
const FOX_RETURN_TIME := 240.0
## Wolves: packs hunt every WOLF_HUNT_INTERVAL seconds within
## WOLF_HUNT_RANGE of the lair: goats, rabbits, foxes, and at night anyone
## outside every village's influence with at most WOLF_DARE others within
## WOLF_COMPANY metres. A blow kills a person with WOLF_KILL_CHANCE.
const WOLF_HUNT_INTERVAL := 150.0
const WOLF_HUNT_RANGE := 90.0
const WOLF_GIVE_UP := 130.0
const WOLF_DARE := 1
const WOLF_COMPANY := 8.0
const WOLF_WALK_SPEED := 1.4
const WOLF_RUN_SPEED := 6.0
const WOLF_REACH := 1.5
const WOLF_STRIKE_TIME := 1.1
const WOLF_KILL_CHANCE := 0.3
const WOLF_KNOCK := 5.0
## Soldiers kill a wolf in WOLF_HITS blows.
const WOLF_HITS := 2
const WOLF_SOLDIER_HIT := 1.2
const WOLF_SCARE_RADIUS := 10.0
## Set down by the hand, a wolf is enraged for WOLF_RAGE_TIME seconds and
## goes for anyone within WOLF_RAGE_RANGE.
const WOLF_RAGE_TIME := 30.0
const WOLF_RAGE_RANGE := 25.0
## Howls at dusk and midnight frighten the villagers within WOLF_HOWL_RANGE.
const WOLF_HOWL_RANGE := 90.0
const WOLF_HOWL_FEAR := 0.03
const WOLF_HOWL_FEAR_BLOOD := 0.06
## A lost pack comes back from the island's edge after this many seconds.
const WOLF_RETURN_TIME := 180.0
const WOLF_FEED_TIME := 25.0
## Seals: they flop into the sea when anyone comes within SEAL_SHY, and
## haul out SEAL_QUIET_TIME seconds after it is quiet. A colony within
## SEAL_THIEF_RANGE of a fisher's patch takes SEAL_THIEF_SHARE of the catch.
## Set down more than SEAL_INLAND from the sea, a seal can't get back and
## dies after SEAL_STRANDED_TIME.
const SEAL_SHY := 18.0
const SEAL_QUIET_TIME := 15.0
const SEAL_FLOP_SPEED := 1.0
const SEAL_SWIM_SPEED := 3.0
const SEAL_THIEF_RANGE := 60.0
const SEAL_THIEF_SHARE := 0.2
const SEAL_INLAND := 25.0
const SEAL_STRANDED_TIME := 60.0
const SEAL_FOOD := 14
const SEAL_RETURN_TIME := 300.0
## Crabs dig in when anyone comes within CRAB_SHY, and pick a body lying
## on their beach clean in CRAB_PICK_TIME seconds.
const CRAB_SHY := 5.0
const CRAB_BEACH_RADIUS := 10.0
const CRAB_PICK_TIME := 90.0
## How long a dead wild animal lies before it is gone (seconds).
const CRITTER_DEAD_TIME := 90.0

# --- Village life (roadmap 52) -------------------------------------------------

## How often the village looks over its idle (seconds).
const LIFE_TICK := 2.0
## Your jobless take up work themselves after standing idle this long, if
## the village is short of something: a builder for a site nobody builds,
## wood or stone a site is waiting for, food under SELF_FOOD_PER_HEAD a
## head, or wood and stone under SELF_WOOD_LOW and SELF_STONE_LOW.
const SELF_WORK_DELAY := 40.0
const SELF_FOOD_PER_HEAD := 6
const SELF_WOOD_LOW := 40
const SELF_STONE_LOW := 20
## A show (a drummer or a storyteller) starts when SHOW_MIN_PEOPLE are idle
## with nothing to do, at most every SHOW_COOLDOWN seconds in a village, and
## lasts SHOW_TIME. Up to SHOW_AUDIENCE gather round from SHOW_REACH metres.
const SHOW_MIN_PEOPLE := 3
const SHOW_COOLDOWN := 90.0
const SHOW_TIME := 75.0
const SHOW_AUDIENCE := 10
const SHOW_REACH := 45.0
## Watching eases fear and despair, a little a second.
const SHOW_FEAR_RELIEF := 0.004
const SHOW_DESPAIR_RELIEF := 0.006
## A fright of at least SHOW_BREAK_FEAR near a show breaks it up.
const SHOW_BREAK_FEAR := 0.1
## Children within PLAY_REACH of each other play together for PLAY_TIME
## seconds, then rest at least PLAY_REST.
const PLAY_REACH := 20.0
const PLAY_TIME := 55.0
const PLAY_REST := 40.0
const PLAY_SPEED := 2.6
## An idle adult with nothing to do goes off exploring with EXPLORE_CHANCE
## each look, EXPLORE_MIN to EXPLORE_MAX metres past the edge of the
## village's influence; EXPLORE_FIND of them come back with EXPLORE_FOOD.
const EXPLORE_CHANCE := 0.06
const EXPLORE_MIN := 20.0
const EXPLORE_MAX := 60.0
const EXPLORE_FIND := 0.25
const EXPLORE_FOOD := 3


# --- The god's gestures (roadmap 61) --------------------------------------

## The shortest gap between two gestures of the hand (seconds).
const GESTURE_COOLDOWN := 0.6
## A slap: how far the hand reaches round the pointer for someone to hit (m).
const GESTURE_REACH := 3.0
## The slapped work this much faster...
const SLAP_WORK_BOOST := 1.5
## ...for this long (seconds).
const SLAP_SMART_TIME := 45.0
## Fear the slap puts in the slapped, and in everyone who sees it...
const SLAP_FEAR := 0.12
const SLAP_WITNESS_FEAR := 0.05
## ...within this far (m).
const SLAP_WITNESS_RADIUS := 14.0
## Hope a good villager loses to a slap.
const SLAP_HOPE := 0.06
## How hard a slap knocks them over (m/s along the ground, and up).
const SLAP_KNOCK := 2.5
const SLAP_KNOCK_LIFT := 2.0
## An idle follower slapped looks for work this far round them (m).
const SLAP_WORK_SEARCH := 40.0
## A flick: speed along the ground and up (m/s). Gentle enough to land
## alive (under LETHAL_IMPACT_SPEED), about 11 m away.
const FLICK_SPEED := 10.0
const FLICK_LIFT := 5.5
## Fear a flick puts in the flicked, and in the onlookers.
const FLICK_FEAR := 0.08
const FLICK_WITNESS_FEAR := 0.02
## A point: soldiers sent to raid where it points (the nearest of them)...
const POINT_SOLDIERS := 3
## ...and how far round the point it looks for something to point at (m).
const POINT_REACH := 5.0
## Fear of being singled out by the god's finger, and of seeing it.
const POINT_FEAR := 0.2
const POINT_WITNESS_FEAR := 0.03
const POINT_WITNESS_RADIUS := 10.0


# --- The monument (roadmap 62) ---------------------------------------------

## The footings: what the builders need to lay the plinth, and how long.
const MONUMENT_WOOD := 80
const MONUMENT_STONE := 120
const MONUMENT_BUILD_TIME := 60.0
## How many masons can work on it at once.
const MONUMENT_MASONS := 8
## Each of its five stages takes this many seconds of a mason's work (four
## masons: two minutes a stage), and this much stone and wood from the
## store, drawn as the work goes.
const MONUMENT_STAGE_WORK := 480.0
const MONUMENT_STAGE_STONE := 60
const MONUMENT_STAGE_WOOD := 30
## The chance a second that a mason falls, times the stage it has reached:
## about one fall a stage with four masons near the top. Below about 9 m
## they land alive.
const MONUMENT_FALL_CHANCE := 0.0006
## A follower walled into it is worth this many seconds of work (a quarter
## of a stage), and this much belief; those who see it are frightened.
const MONUMENT_IMMURE_WORK := 120.0
const MONUMENT_IMMURE_BELIEF := 10.0
const MONUMENT_IMMURE_FEAR := 0.15
## Each stage finished: the influence round it (metres, at the footings and
## added a stage), the fear in the god's own round it, and the awe of you in
## every good village.
const MONUMENT_INFLUENCE := 26.0
const MONUMENT_INFLUENCE_STAGE := 8.0
const MONUMENT_STAGE_FEAR := 0.06
const MONUMENT_STAGE_RADIUS := 60.0
const MONUMENT_STAGE_AWE := 0.06

# --- Spies (roadmap 63) ---------------------------------------------------
## How devoted a follower must be to live among the good as a spy.
const SPY_DEVOTION := 0.5
## How often the spies are looked over (seconds).
const SPY_CHECK := 5.0
## Whispering: the hope a good villager within this many metres of a spy
## loses each second.
const SPY_WHISPER_RADIUS := 12.0
const SPY_WHISPER_HOPE := 0.0025
## A deed: tried with this chance at each check once the spy has rested
## this long since the last; done within this many metres of them.
const SPY_REST := 75.0
const SPY_DEED_CHANCE := 0.12
const SPY_DEED_REACH := 40.0
## A poisoned well gives the plague to this many of the people nearest it.
const SPY_POISON_VICTIMS := 3
## Suspicion: it creeps up each second they live there, jumps with each
## deed and each witness to it (up to a few), and more for an open gate.
## At 1 they are found out.
const SPY_SUSPICION_RATE := 0.0006
const SPY_DEED_SUSPICION := 0.15
const SPY_WITNESS_SUSPICION := 0.08
const SPY_WITNESS_RADIUS := 10.0
const SPY_WITNESSES_MAX := 4
const SPY_GATE_SUSPICION := 0.3
## The open gate: the defenders stay home this many seconds into a raid;
## a raid is over once no soldier has been seen for this many.
const SPY_GATE_TIME := 25.0
const SPY_GATE_RESET := 60.0
## Found out: a village at least this hopeful sends the spy home with
## this much hope; one less hopeful hangs them.
const SPY_MERCY_HOPE := 0.5
const SPY_CHANGED_HOPE := 0.9
## A spy whose own hope climbs this high stops reporting.
const SPY_TURN_HOPE := 0.85

# --- The seasons (roadmap 64) ---------------------------------------------
## Each season lasts this many seconds of play (a day, as the sun goes), so
## a year is four days. The land's colour eases from one season's into the
## next over this share of the season.
const SEASON_LENGTH := 720.0
const SEASON_BLEND := 0.3
## At harvest the good god blesses its own people's fields (this many times
## more) and they give thanks (this much hope each).
const GOOD_HARVEST_BLESSING := 1.25
const GOOD_HARVEST_HOPE := 0.1
## The hungry months bring a cold snap with this chance, this share of an
## ordinary one's length.
const HUNGRY_COLD_CHANCE := 0.5
const HUNGRY_COLD_SHARE := 0.6
## At every turn of the season but the harvest, rats and damp take this
## share of a village's food beyond what its granaries keep (this much
## each).
const SPOIL_SHARE := 0.2
const GRANARY_KEEPS := 150
## In a lean season a hungry villager (a meal overdue) gains this much
## despair a second for each meal missed (up to three), times the season's
## famine (half in the dry, all of it in the hungry months).
const FAMINE_DESPAIR := 0.003


# --- The chronicle and titles (roadmap 65) ---------------------------------
## Hard landings (from a throw or a high drop) a villager walks away from
## before they are the Thrice-Thrown, and the speed that counts as hard.
const TITLE_THROWS := 3
const TITLE_THROW_SPEED := 8.0
## Seconds in the torture pit that make a captive let out alive the
## Pit-Spared.
const TITLE_PIT_TIME := 30.0
## Survivors of the plague are the Plague-Spared once it has killed this
## many on the island.
const TITLE_PLAGUE_DEATHS := 5
## A house that has buried this many makes its last living resident the
## Last of the House.
const TITLE_LAST_LOSSES := 2
## The feed hears of one new title of each kind every this many seconds;
## the chronicle notes them all.
const TITLE_REPORT_GAP := 45.0
## This many deaths in one village within this many seconds are a black
## hour in the chronicle.
const BLACK_HOUR_DEATHS := 10
const BLACK_HOUR_TIME := 60.0


# --- Shoals, drying racks, canoes and boatwrights (roadmap 79) ----------

## Shoals of fish in the sea round the island (scaled to it), each holding
## this many fish.
const SHOALS := Vector2i(6, 10)
const SHOAL_FISH := Vector2i(60, 120)
## How deep the water a shoal keeps to, and how deep at least in the cold
## (a cold snap or the hungry months), when they go out deeper.
const SHOAL_DEPTH := Vector2(3.0, 15.0)
const SHOAL_COLD_DEPTH := 12.0
## How far from the land a shoal may be (and a canoe will paddle).
const SHOAL_REACH := 120.0
## How far out a fisher on the beach can fish a shoal.
const SHOAL_SHORE_REACH := 45.0
## What a beach fisher lands with no shoal in reach, as a share of a load.
const SHORE_FISH_BARE := 0.34
## Seconds for a shoal to grow back one fish.
const SHOAL_REGROW_TIME := 6.0
## How fast a shoal drifts (m/s), and below what share of its fish it
## thins and moves away from the shore.
const SHOAL_DRIFT_SPEED := 0.35
const SHOAL_THIN := 0.25
## A shoal scooped up by the hand: the food it lands as, and how long
## before another comes in its place.
const SHOAL_SCOOP_FOOD := 30
const SHOAL_SCOOP_GONE := 180.0
## Birds wheeling low over a full shoal (fewer as it is fished thin), so
## the player can spot the fish from the god's height.
const SHOAL_BIRDS := 6
## Half of every catch brought to a fishing hut is dried on its rack, up to
## DRYING_CAP fish. The village eats it when its store has less than
## DRIED_EAT_BELOW food, DRIED_RELEASE at a time.
const DRYING_SHARE := 0.5
const DRYING_CAP := 120
const DRIED_EAT_BELOW := 6
const DRIED_RELEASE := 10

## A fishing hut's canoe (roadmap 79): two fishers paddle it out at
## CANOE_SPEED m/s to the nearest shoal within SHOAL_REACH, cast a net
## for CANOE_CAST_TIME seconds and each bring home CANOE_CATCH times a
## shore fisher's load. One fisher waits up to CANOE_CREW_WAIT seconds for
## the other before going back to the beach.
const CANOE_SEATS := 2
const CANOE_SPEED := 4.5
const CANOE_CAST_TIME := 20.0
const CANOE_CATCH := 3
const CANOE_CREW_WAIT := 30.0
## How far from its hut a fisher will walk to crew the canoe.
const CANOE_CREW_REACH := 60.0
## The chance a canoe out in a storm capsizes, once a storm. Its crew are
## in the water for CANOE_SWIM_TIME seconds, then drown unless plucked out.
const CANOE_CAPSIZE := 0.2
const CANOE_SWIM_TIME := 10.0
## Seconds before a fishing hut has a new canoe after its last one sank.
const CANOE_REBUILD := 120.0
## Boatwrights (roadmap 79): up to SHIPYARD_WRIGHTS work a shipyard. A
## crossing boat takes BOAT_WORK seconds of their work and BOAT_WOOD wood,
## paid as it goes; once the yard has SHIPYARD_BOATS boats it builds a war
## canoe (WAR_CANOE_WORK seconds, WAR_CANOE_WOOD wood and WAR_CANOE_STONE
## stone), up to SHIPYARD_WAR_CANOES. Mending a holed war canoe at the
## dock takes MEND_WORK seconds and MEND_WOOD wood.
const SHIPYARD_WRIGHTS := 2
const BOAT_WORK := 60.0
const WAR_CANOE_WORK := 90.0
const WAR_CANOE_WOOD := 60
const WAR_CANOE_STONE := 20
const SHIPYARD_WAR_CANOES := 1
const MEND_WORK := 12.0
const MEND_WOOD := 5
## A war canoe: twelve seats; two holes sink it, one slows it; archers
## aboard shoot at enemies within WAR_CANOE_SHOOT_RANGE of it.
const WAR_CANOE_SEATS := 12
const WAR_CANOE_HOLES := 2
const WAR_CANOE_HOLED_SPEED := 0.6
const WAR_CANOE_SHOOT_RANGE := 26.0
## Blood on the bow: a follower dropped on a hull in its last stage blesses
## the boat it becomes, which sails this much faster and never capsizes.
const BLOOD_BOW_SPEED := 1.3
const BLOOD_BOW_BELIEF := 4.0
## A boat with people aboard out in a storm capsizes this often (once a
## storm); a fishing canoe uses CANOE_CAPSIZE.
const BOAT_CAPSIZE := 0.2
## Boats run up onto the beach to set people down, at this speed (m/s),
## until the water under them is this shallow.
const BOAT_RUN_UP_SPEED := 2.5
const BOAT_RUN_UP_DEPTH := -0.4

## Roadmap 81: five new miracles (design, "Miracles").
## The Tidal Wave is dragged from the sea towards a coast: it costs
## TIDE_COST belief and may start up to TIDE_BEYOND metres past the god's
## influence. The drag must start in water at least TIDE_START_DEPTH deep.
## The wave is as wide as the drag (TIDE_WIDTH_MIN to TIDE_WIDTH_MAX m) and
## TIDE_HEIGHT_MIN to TIDE_HEIGHT_MAX m high, and runs TIDE_RUN_MIN to
## TIDE_RUN_MAX m up the shore by the drag's length (the most at
## TIDE_DRAG_FULL m), at TIDE_SPEED m/s, losing its height as it runs. It
## carries off anyone in it (TIDE_DROWN_CHANCE of them drown), swamps fields
## (fallow for SEASON_LENGTH), knocks flat any building no tougher than
## TIDE_FLATTENS and batters the rest by TIDE_BATTER, capsizes boats and puts
## out fires. Where it ends it strands TIDE_CATCH food for the nearest
## village's store and TIDE_DEBRIS pieces of wreckage.
const TIDE_COST := 120.0
const TIDE_BEYOND := 80.0
const TIDE_START_DEPTH := 0.5
const TIDE_WIDTH_MIN := 12.0
const TIDE_WIDTH_MAX := 60.0
const TIDE_HEIGHT_MIN := 4.0
const TIDE_HEIGHT_MAX := 7.0
const TIDE_RUN_MIN := 30.0
const TIDE_RUN_MAX := 60.0
const TIDE_DRAG_FULL := 60.0
const TIDE_SPEED := 9.0
const TIDE_DROWN_CHANCE := 0.25
const TIDE_FLATTENS := 1.0
const TIDE_BATTER := 0.6
const TIDE_FEAR := 0.35
const TIDE_CATCH := 20
const TIDE_DEBRIS := 14
## The Locust Swarm (LOCUST_COST belief) eats every field within
## LOCUST_RADIUS of it bare in LOCUST_EAT_TIME seconds, then drifts downwind
## for LOCUST_DRIFT_TIME seconds at LOCUST_DRIFT_MIN to LOCUST_DRIFT_MAX m/s
## (by the wind), eating whatever fields it passes over. An eaten field lies
## fallow for LOCUST_FALLOW seconds. People under it gain LOCUST_FEAR fear a
## second and now and then run from it; nobody is hurt. Rain, a cold snap
## or a fire within its reach kills it.
const LOCUST_COST := 60.0
const LOCUST_RADIUS := 20.0
const LOCUST_EAT_TIME := 20.0
const LOCUST_DRIFT_TIME := 60.0
const LOCUST_DRIFT_MIN := 0.8
const LOCUST_DRIFT_MAX := 3.0
const LOCUST_FALLOW := 300.0
const LOCUST_FEAR := 0.03
const LOCUST_FLEE := 0.25
## The Plague of Rats (RATS_COST belief) is laid on a store or a granary
## (within RATS_REACH of the hand). RATS_COUNT rats eat RATS_SHARE of that
## village's food over RATS_TIME seconds, and one time in
## 1 / RATS_PLAGUE_CHANCE carry the plague to RATS_PLAGUE_PEOPLE of the
## people nearest. Everyone within RATS_SCARE runs from them.
const RATS_COST := 70.0
const RATS_REACH := 12.0
const RATS_COUNT := 40
const RATS_TIME := 30.0
const RATS_SHARE := 0.4
const RATS_PLAGUE_CHANCE := 0.34
const RATS_PLAGUE_PEOPLE := 2
const RATS_SCARE := 9.0
## Night Terrors (TERROR_COST belief, cast at night only) wake everyone
## asleep within TERROR_RADIUS screaming: fear + TERROR_FEAR, out of doors,
## no sleep or children for the rest of the night. A good village's people
## lose TERROR_HOPE hope.
const TERROR_COST := 50.0
const TERROR_RADIUS := 30.0
const TERROR_FEAR := 0.25
const TERROR_HOPE := 0.2
## The Call of the Wild (WILD_COST belief): for WILD_TIME seconds every
## wolf, bear and fox within WILD_REACH comes running to where it was cast,
## enraged, and attacks whoever is within WILD_FIGHT of that spot. A fox's
## bite kills one time in 1 / WILD_FOX_KILL.
const WILD_COST := 90.0
const WILD_TIME := 60.0
const WILD_REACH := 200.0
const WILD_FIGHT := 25.0
const WILD_FOX_KILL := 0.1


# --- Petitions (roadmap 72) -------------------------------------------------
## Each of the god's villages looks for a need every PETITION_CHECK seconds,
## not before PETITION_FIRST seconds into the game, and asks again at most
## PETITION_GAP seconds after its last petition closed (PETITION_PUNISH_GAP
## after the asker was punished). A petition is open for PETITION_TIME; the
## asker stands PETITION_ASK_TIME at the temple's door, PETITION_DOOR m out.
const PETITION_CHECK := 5.0
const PETITION_FIRST := 120.0
const PETITION_GAP := 150.0
const PETITION_PUNISH_GAP := 240.0
const PETITION_TIME := 120.0
const PETITION_ASK_TIME := 20.0
const PETITION_DOOR := 6.0
## Vengeance: asked within this many seconds of a raider killing one of
## theirs; granted when this many of the good villages' people have died.
const PETITION_VENGEANCE_WINDOW := 90.0
const PETITION_VENGEANCE_KILLS := 3
## Food: asked in a famine or when this share are hungry; granted when the
## store holds this much a head.
const PETITION_HUNGRY_SHARE := 0.25
const PETITION_FOOD_PER_HEAD := 3
## Room: asked when this many grown-ups have no home.
const PETITION_HOMELESS := 2
## A sacrifice: asked by this many zealots, this long after the last one.
const PETITION_ZEALOTS := 3
const PETITION_SACRIFICE_GAP := 300.0
## Granted: devotion to each, belief to the god. Ignored: despair to each.
const PETITION_DEVOTION := 0.1
const PETITION_BELIEF := 15.0
const PETITION_DESPAIR := 0.06
## The asker punished: fear to everyone else, and the village works
## PETITION_COWED_WORK times as hard for PETITION_COWED_TIME seconds.
const PETITION_PUNISH_FEAR := 0.12
const PETITION_COWED_TIME := 90.0
const PETITION_COWED_WORK := 1.2

# --- Island events (roadmap 73) -------------------------------------------
## The first comes EVENT_FIRST seconds in, then one every EVENT_GAP_MIN to
## EVENT_GAP_MAX seconds after the last has ended.
const EVENT_FIRST := 360.0
const EVENT_GAP_MIN := 300.0
const EVENT_GAP_MAX := 540.0
## How far from a village its beach may be, for a wreck or a boat.
const EVENT_SHORE_REACH := 200.0
## Castaways: how many, how long they sit dazed, how frightened they are
## when they reach their village, how long the wreck lies there, how much
## more a stranger is worth on the altar, and how much more often they wash
## up by the god's villages than by any other.
const EVENT_CASTAWAYS_MIN := 2
const EVENT_CASTAWAYS_MAX := 4
const EVENT_DAZED_TIME := 25.0
const EVENT_CASTAWAY_FEAR := 0.3
const EVENT_WRECK_TIME := 300.0
const EVENT_STRANGER_OFFERING := 1.5
const EVENT_OWN_WEIGHT := 2.0
## A castaway who hasn't joined by then joins wherever they are.
const EVENT_ARRIVE_TIME := 150.0
## The comet: up for one day; fear per second among the god's people, awe
## per second among the good.
const EVENT_COMET_FEAR := 0.001
const EVENT_COMET_AWE := 0.0004
## The trader: waits two minutes, takes EVENT_TRADE_TAKE of the most
## plentiful good and gives EVENT_TRADE_GIVE of the scarcest; sunk, it
## washes EVENT_TRADE_WRECK of each ashore.
const EVENT_TRADER_WAIT := 120.0
const EVENT_TRADER_SAIL := 20.0
const EVENT_TRADE_TAKE := 30
const EVENT_TRADE_GIVE := 25
const EVENT_TRADE_WRECK := 50
## The plague ship drifts in over EVENT_PLAGUE_DRIFT seconds and puts
## EVENT_PLAGUE_SICK sick strangers ashore.
const EVENT_PLAGUE_DRIFT := 60.0
const EVENT_PLAGUE_SICK := 2
## How far out the boats start.
const EVENT_OFFSHORE := 70.0

# --- The god's ledger (roadmap 74) -----------------------------------------
## A reading every LEDGER_STEP seconds; past LEDGER_MAX readings every other
## one is dropped and the step doubles. The chronicle's LEDGER_MARKS
## heaviest entries (of at least LEDGER_MARK_WEIGHT) are marked on it.
const LEDGER_STEP := 30.0
const LEDGER_MAX := 240
const LEDGER_MARKS := 8
const LEDGER_MARK_WEIGHT := 2.0

## The good gods stand together (roadmap 75; design, "Rival good gods"). Every
## ALLY_CHECK seconds each good village helps one sister in trouble:
## a relief party (half its defenders at home, ALLY_RELIEF_MIN to
## ALLY_RELIEF_MAX, from a village with ALLY_RELIEF_HOME at home, for
## ALLY_RELIEF_COST belief) to a sister with armed intruders on its land, or
## a porter with ALLY_FOOD food to one with less than ALLY_HUNGRY_MEALS meals
## a head, from a village left with ALLY_SPARE_MEALS. A god with nobody sick
## heals a sister's sick at ALLY_HEAL_SHARE of the price, and pays for a
## sister's shields it can't. A sister lost costs the rest ALLY_LOSS_HOPE
## hope and ALLY_LOSS_FEAR fear each. Lines about it at most every
## ALLY_NEWS_GAP seconds per god.
const ALLY_CHECK := 15.0
const ALLY_RELIEF_COST := 15.0
const ALLY_RELIEF_HOME := 3
const ALLY_RELIEF_MIN := 2
const ALLY_RELIEF_MAX := 6
const ALLY_FOOD := 30
const ALLY_HUNGRY_MEALS := 2.0
const ALLY_SPARE_MEALS := 6.0
const ALLY_HEAL_SHARE := 1.5
const ALLY_LOSS_HOPE := 0.1
const ALLY_LOSS_FEAR := 0.1
const ALLY_NEWS_GAP := 30.0

## Walking (behaviour pass): a walker who hasn't come WALK_PROGRESS metres
## closer to where they are going in WALK_NO_PROGRESS seconds stops there,
## as if arrived. A routine (the well, the meal) not done within its time
## and ROUTINE_GRACE seconds more is given up.
const WALK_PROGRESS := 0.5
const WALK_NO_PROGRESS := 6.0
const ROUTINE_GRACE := 40.0
## A worker who finds nothing to do at their trade this many times in a row
## (one look every WORK_RETRY_DELAY seconds) lays it down (behaviour pass).
const WORK_GIVE_UP_TRIES := 20
## A dread champion (an undead soldier who won in the arena) takes
## DREAD_TOUGHNESS killing blows to bring down (a champion
## CHAMPION_TOUGHNESS), and every blow it swings frightens everyone within
## DREAD_FEAR_RADIUS metres by DREAD_FEAR. It doesn't rot.
const DREAD_TOUGHNESS := 5
const DREAD_FEAR := 0.12
const DREAD_FEAR_RADIUS := 12.0

## Levels of detail (Lod, the LOD pass): a building or tree shows its full
## model out to LOD_NEAR metres from the camera, its simplified LOD1 out to
## LOD_FAR, and its far LOD2 beyond. LOD_MARGIN is the overlap either side
## of each boundary that stops a model flickering between two stages. The
## wares by a door are hidden from LOD_SMALL out.
const LOD_NEAR := 110.0
const LOD_FAR := 240.0
const LOD_MARGIN := 6.0
const LOD_SMALL := 70.0
## The grid (metres) each stage snaps a model's corners to (Lod's vertex
## clustering): pieces closer than this fuse, smaller ones drop out.
const LOD1_CELL := 0.3
const LOD2_CELL := 0.6
## Villagers beyond LOD_NEAR step their clips every VILLAGER_ANIM_STRIDE
## frames (twice that beyond LOD_FAR) and cast no shadow; each looks at the
## camera every VILLAGER_LOD_CHECK seconds or so.
const VILLAGER_ANIM_STRIDE := 2
const VILLAGER_LOD_CHECK := 0.5
## The far stages' colours are taken from the model's materials and shaded
## by this to match the full model's creases and occlusion.
const LOD_SHADE := 0.85
