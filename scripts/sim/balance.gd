class_name Balance
## Every tuning number in one place. Change values here, not in system code.

# Movement (metres per second)
const WALK_SPEED := 3.2
const CARRY_SPEED := 2.4
const WANDER_SPEED := 1.4
const WANDER_RADIUS := 7.0

# Work
const CARRY_CAPACITY := 10
const CHOP_TIME := 5.0
const MINE_TIME := 6.0
const FARM_TIME := 6.0
const FISH_TIME := 9.0
const FARM_LOAD := 8
const FISH_LOAD := 6
## How far from their work centre villagers look for something to work on.
const WORK_SEARCH_RADIUS := 80.0
const FISH_SEARCH_RADIUS := 160.0
## How long an idle worker waits before looking for work again (seconds).
const WORK_RETRY_DELAY := 3.0

# Resources held by the world
const WOOD_PER_TREE := 20.0  # multiplied by the tree's size
const STONE_PER_RADIUS_CUBED := 30.0

# How many villagers can work one site at once
const TREE_WORKERS := 1
const BOULDER_WORKERS := 2
const FIELD_WORKERS := 3

# Death and violence (metres per second)
## A thrown villager landing faster than this dies.
const LETHAL_IMPACT_SPEED := 14.0
## A flying object hitting a villager faster than this kills them.
const CRUSH_SPEED := 8.0
## Villagers whose resting place is deeper than this under the sea drown.
const DROWN_DEPTH := 1.5
## Corpses are cleared away after this long (seconds).
const CORPSE_LIFETIME := 300.0

# Settlement
const STARTING_VILLAGERS := 10
