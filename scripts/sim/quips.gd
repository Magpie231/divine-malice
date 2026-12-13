class_name Quips
## The game's running commentary. Dry, short and deadpan (see the bible's
## tone section). The information always comes first.

const DEATHS := {
	"splat": [
		"%s has learned to fly. Briefly.",
		"%s landed badly. The rest look away.",
	],
	"drowned": [
		"%s has gone for a swim. Permanently.",
		"%s could not swim. Now we know.",
	],
	"lava": [
		"%s was caught by the lava. There is a %s-shaped hole in it.",
		"%s did not get out of the way of the mountain.",
		"%s has been cooked down to a smell.",
	],
	"mishap": [
		"%s tripped over nothing, very hard, and didn't get up.",
		"A pot fell on %s. It was the last thing that went wrong for them.",
		"%s had an accident. Bad luck, everyone agrees, and avoids them.",
	],
	"trampled": [
		"%s was underfoot. The god did not look down.",
		"%s has been pressed into the ground, quite flat, by a very large foot.",
		"%s met the god in person, briefly, from below.",
	],
	"bear": [
		"%s went for a walk alone in the hills. A bear went for a walk too.",
		"%s has been eaten by a bear, mostly.",
		"%s met a bear. The bear came off better.",
	],
	"fox": [
		"%s has been killed by a fox. Nobody will ever let this be forgotten.",
		"%s was bitten by a fox the god had sent, and did not get up.",
	],
	"wolves": [
		"%s was out alone after dark. The wolves were not.",
		"%s has been taken by the wolves. They left the sandals.",
		"%s heard the howling and walked towards it, for some reason.",
	],
	"mauled": [
		"%s was caught by something sewn together out of their neighbours. It was not gentle.",
		"%s has been torn apart by an Abomination, which then forgot what it was doing.",
		"%s met the morgue's work up close, and is now eligible to join it.",
	],
	"madness": [
		"%s ran out of madness, and out of everything else.",
		"%s screamed at something nobody else could see, and stopped.",
	],
	"swallowed": [
		"The ground opened under %s and closed its mouth.",
		"%s fell into the earth. The earth did not give them back.",
	],
	"crushed": [
		"%s was flattened. The others pretend not to notice.",
		"%s has been rearranged by a falling object.",
	],
	"bowled": [
		"%s was bowled over by a flying colleague.",
	],
	"burned": [
		"%s caught fire and ran about a bit. Then stopped.",
		"%s has been cremated, slightly ahead of schedule.",
	],
	"lightning": [
		"%s was struck by lightning. It was not a coincidence.",
		"%s has been smitten.",
	],
	"slain": [
		"%s has been put to the spear. It was not a fair fight. It was never meant to be.",
		"%s met one of your soldiers. Briefly.",
	],
	"saved": [
		"%s has been saved from you by the faithful of a better god. Permanently.",
		"The faithful have saved %s's soul. The rest of %s stays here.",
	],
	"old age": [
		"%s has died of old age. It is the rarest death on the island, and the least appreciated.",
		"%s has died in their sleep, of being old. The god feels cheated.",
	],
	"plague": [
		"%s has died of the plague. Nobody is volunteering to move the body.",
		"The plague has taken %s. It is not giving them back.",
	],
	"decayed": [
		"%s has fallen apart. Again, and for good this time.",
		"%s has come to pieces. Somebody will have to sweep up.",
	],
	"sacrificed": [
		"%s has been sacrificed.",
	],
	"cold": [
		"%s has died of cold. They were found sitting very still, looking surprised.",
		"%s froze to death. It was a hard frost, and a long life.",
	],
	"starved": [
		"%s has starved. The store was empty and so, now, is %s's bed.",
		"%s starved to death. Food would have helped.",
	],
}

const BIRTHS := [
	"A child is born: %s. Mostly mouth, for now.",
	"%s is born. Another pair of hands, eventually.",
	"Welcome, %s. Nobody has told them yet.",
]

const NURSERY_BIRTHS := [
	"%s is born, and is out of the nursery door before anyone can stop them.",
	"%s arrives at the nursery. The yard is louder already.",
	"A new one for the nursery: %s. The parents have gone back to work.",
]


static func death(villager_name: String, cause: String) -> String:
	var lines: Array = DEATHS.get(cause, ["%s has died."])
	var line: String = lines[randi() % lines.size()]
	# Lines may name the villager more than once.
	return line.replace("%s", villager_name)


## [param villager_name] was offered on the altar for [param belief].
## [param crude] when they merely died there; [param glutted] when the
## altar is as sated as it gets.
static func sacrificed(villager_name: String, belief: int, crude: bool, glutted: bool) -> String:
	var line: String
	if crude:
		line = ["%s died on the altar. It counts, technically. +%d belief.",
			"%s arrived at the altar by an unorthodox route. +%d belief."][randi() % 2]
	else:
		line = ["%s has been sacrificed. +%d belief.",
			"%s gave everything. Well, it was taken. +%d belief.",
			"%s is with the god now. In a manner of speaking. +%d belief."][randi() % 3]
	line = line % [villager_name, belief]
	if glutted:
		line += " The god is full. Offerings are worth little until it gets peckish."
	return line


static func undead_offering(villager_name: String) -> String:
	return "%s was offered on the altar, but was already dead. The god is not impressed." % villager_name


static func fell_sick(villager_name: String) -> String:
	return ["%s has a cough. Everyone nearby has decided they don't know them." % villager_name,
		"%s has the plague. The neighbours have started standing further apart." % villager_name,
		"%s is sick. It is probably nothing. It is the plague." % villager_name][randi() % 3]


static func raised(count: int) -> String:
	if count == 1:
		return "A body gets up again. It is ready for work, and in no hurry."
	return "%d bodies get up again. They are ready for work, and in no hurry." % count


static func graves_opened(count: int) -> String:
	if count == 1:
		return "A grave opens. Its occupant climbs out, brushes off, and reports for work."
	return "%d graves open at once. The dead climb out and report for work, some of them in pieces." % count


static func no_graves() -> String:
	return "There is nobody buried here to call up."


static func bloodlust(count: int) -> String:
	if count == 1:
		return "A soldier's eyes go red. He would like to hurt someone, quickly."
	return "%d soldiers' eyes go red. They would like to hurt someone, quickly." % count


static func no_soldiers_near() -> String:
	return "Bloodlust needs soldiers. There are none here to fill with it."


static func no_corpses() -> String:
	return "Nobody here is dead enough. Bodies that burned, came apart or have been in the ground too long won't rise."


## A ring of [param count] celebrants was consumed for [param miracle_name].
static func ritual(count: int, miracle_name: String) -> String:
	return "%d celebrants gave themselves to %s. They were not consulted." % [count, miracle_name]


static func ritual_short(miracle_name: String, need: int, have: int) -> String:
	if have == 0:
		return "%s needs %d celebrants kneeling at an altar. Order followers to one." % [miracle_name, need]
	return "%s needs %d celebrants kneeling at an altar. %d so far." % [miracle_name, need, have]


static func birth(villager_name: String) -> String:
	return BIRTHS[randi() % BIRTHS.size()] % villager_name


const TRYSTS := [
	"%s and %s have downed tools and gone home together. Their house is creaking.",
	"A house is rocking on its posts. %s and %s are inside. Nobody mentions it.",
	"%s and %s have been sent home to make you another follower. They are taking it seriously.",
]


const QUARANTINED := [
	"%s has gone to lie in the pest house. The family has aired the bed.",
	"%s has been walked to the pest house, at a safe distance.",
	"%s is in the pest house now. Visiting hours are never.",
]


static func quarantined(villager_name: String) -> String:
	return QUARANTINED[randi() % QUARANTINED.size()] % villager_name


## A couple, [param a] and [param b], called home to make a child.
static func tryst(a: String, b: String) -> String:
	return TRYSTS[randi() % TRYSTS.size()] % [a, b]


static func nursery_birth(villager_name: String) -> String:
	return NURSERY_BIRTHS[randi() % NURSERY_BIRTHS.size()] % villager_name


static func grown_up(villager_name: String) -> String:
	return "%s has grown up and is ready for work. Or whatever else you have in mind." % villager_name


static func no_belief(miracle_name: String, cost: int) -> String:
	return "Not enough belief for %s (%d). Your followers must pray harder." % [miracle_name, cost]


static func out_of_reach() -> String:
	return "Your influence does not reach that far."


static func shunned(villager_name: String) -> String:
	return "%s has remembered somewhere else to be." % villager_name


static func buried(villager_name: String, digger: String) -> String:
	return "%s has buried %s. Nobody said anything nice." % [digger, villager_name]


# --- The graveyard (roadmap 77) --------------------------------------------

## [param digger] has laid [param villager_name] in a graveyard plot.
static func buried_in_graveyard(villager_name: String, digger: String) -> String:
	return [
		"%s has laid %s in the graveyard, in a row, like a crop that won't come up." % [digger, villager_name],
		"%s has buried %s in the graveyard. The plot was dug before anyone asked." % [digger, villager_name],
		"%s is in the graveyard now, and %s is washing the earth off with no hurry at all." % [villager_name, digger],
	].pick_random()


## The graveyard was full, so [param villager_name]'s grave was dug over.
static func dug_over(villager_name: String) -> String:
	var who := villager_name if villager_name != "" else "Somebody"
	return [
		"The graveyard is full. %s's grave has been dug over and the bones carried to the ossuary, to make room." % who,
		"%s has been moved to the ossuary. There was a queue." % who,
	].pick_random()


## A mortician has taken [param villager_name] out of the graveyard.
static func grave_robbed(villager_name: String) -> String:
	return [
		"Someone has dug %s up again. The morgue needed the parts more than the graveyard did." % villager_name,
		"%s's grave stands open and empty. The morticians say nothing, which is how you know." % villager_name,
	].pick_random()


static func fire_beaten(building: String, villager_name: String) -> String:
	return "The fire at the %s is out. %s beat it to death with a sack." % [building, villager_name]


static func fireball_out() -> String:
	return "The fireball gutters out. Your influence does not reach that far."


## Someone has grown old.
static func grown_old(villager_name: String) -> String:
	return "%s has grown old. Nobody has offered them a chair." % villager_name


## A riot breaks out at one of the god's buildings.
static func riot(count: int, building_word: String) -> String:
	return "%d of your followers are rioting at the %s. They have brought sticks, and grievances." % [count, building_word]


static func riot_over() -> String:
	return "The riot is over. Everyone has gone back to work feeling slightly better, and slightly worse."


## A despairing follower walks off to a good village.
static func deserted(villager_name: String, village: String) -> String:
	return "%s has packed a small bundle and set off for %s. Nobody tried to stop them." % [villager_name, village]


## A broken follower lies down on the altar of their own accord.
static func volunteered(villager_name: String) -> String:
	return "%s has lain down on the altar of their own accord. They would like it to be over." % villager_name


## Someone takes up a dead worker's trade.
static func takes_up(heir: String, dead: String, job: Jobs.Job) -> String:
	match job:
		Jobs.Job.WOODCUTTER:
			return "%s has taken up %s's axe. It is still warm. So is %s, a little." % [heir, dead, dead]
		Jobs.Job.QUARRIER:
			return "%s has taken up %s's pick. The rocks will not notice the difference." % [heir, dead]
		Jobs.Job.FARMER:
			return "%s has taken over %s's field. Nobody else wanted it." % [heir, dead]
		Jobs.Job.FISHER:
			return "%s has taken up %s's net, and %s's place on the rocks." % [heir, dead, dead]
		Jobs.Job.BUILDER:
			return "%s has picked up %s's mallet and is pretending to know what it is for." % [heir, dead]
		Jobs.Job.WORSHIPPER:
			return "%s has taken %s's place at the temple. You barely noticed the change." % [heir, dead]
	return "%s has taken up %s's work." % [heir, dead]


## Someone kneeling by their dead.
static func mourning(mourner: String, dead: String) -> String:
	return "%s is mourning %s. It is not affecting their output yet, but it will." % [mourner, dead]


# --- Friends and feuds (roadmap 80) ----------------------------------------

static func made_friends(a: String, b: String) -> String:
	return ([
		"%s and %s have become friends. Something else to take away from them.",
		"%s and %s are friends now. They finish each other's complaints.",
		"%s and %s have decided they like each other. Note it down.",
	].pick_random() as String) % [a, b]


static func blamed_for_theft(accuser: String, accused: String) -> String:
	return ([
		"A fox took the food, but %s blames %s. They are no longer speaking.",
		"%s says %s left the store open for the fox. Words follow, then a pot.",
		"%s has decided %s is a thief. The fox is not named.",
	].pick_random() as String) % [accuser, accused]


static func slap_grudge(slapped: String, blamed: String) -> String:
	return ([
		"%s was slapped and %s, working right beside them, wasn't. That will not be forgotten.",
		"%s can't forgive %s for not being slapped.",
	].pick_random() as String) % [slapped, blamed]


static func called_in(caller: String) -> String:
	return ([
		"%s calls the children in. They come, eventually, by the longest way.",
		"%s is shouting the children home before the dark gets them. Or you do.",
		"Dusk. %s calls the little ones in. Somebody always pretends not to hear.",
	].pick_random() as String) % caller


static func grudge_blow(rioter: String, foe: String) -> String:
	return ([
		"In the riot, %s goes for %s first. Old business.",
		"%s settles a score with %s before getting round to the god's things.",
	].pick_random() as String) % [rioter, foe]


## A building flattened by something the god threw (or dropped, or blew up).
static func knocked_down(building_word: String) -> String:
	match building_word:
		"house":
			return "A house has been knocked flat. Its family was not consulted."
		"nursery":
			return "The nursery has come down. The children are fine. Mostly. Some of them."
		"barracks":
			return "The barracks has been knocked flat. The soldiers stood well back, bravely."
		"fishing hut":
			return "The fishing hut has been knocked flat. The fish don't mind."
		"gibbet":
			return "The gibbet has been knocked over. Its tenant came down with it, no better off."
		"watchtower":
			return "The watchtower has been knocked over. The watchman saw it coming, from closer than he liked."
		"pest house":
			return "The pest house has come down on the sick. It has saved them a lot of waiting."
		"woodcutter's camp":
			return "The woodcutter's camp has been knocked flat. The logs have gone back to the forest, roughly."
		"quarry":
			return "The quarry has been smashed. It was mostly broken rock to begin with, so it's hard to tell."
		"prison":
			return "The prison has been knocked flat. Its guests are free to go, those who still can."
		"idol":
			return "An idol of you has been knocked over. It landed face down, which is how it would have wanted it."
	return "The %s has been knocked flat." % building_word


## A building hurt by something thrown, said once in a while.
static func building_hit(building_word: String) -> String:
	return "Something has gone through the %s. The draught is new." % building_word


## The fire put out with water.
static func fire_doused(building: String, villager_name: String) -> String:
	return "The fire at the %s is out. %s threw the last bucket and is being insufferable about it." % [building, villager_name]


## A building patched up after damage.
static func mended(building: String) -> String:
	return "The %s has been patched up with sticks and mud. It looks almost as it did." % building


static func prophet_busy(prophet_name: String) -> String:
	return "%s has a calling and won't be lifting anything." % prophet_name


static func avatar_no_water() -> String:
	return "Your body won't rise out of the sea. It would only get its feet wet."


static func roof_fallen() -> String:
	return [
		"A roof has fallen in. The family can see the stars from bed now.",
		"A house has lost its roof. Its family will sleep outside until someone mends it.",
		"A roof has come down into a house. Nobody was making a child under it. Probably.",
	].pick_random()


static func zealot(villager_name: String) -> String:
	return ["%s has stopped being merely frightened of you. Their eyes have gone strange. They want to help." % villager_name,
		"%s worships you properly now: with fear, awe, and a worrying amount of initiative." % villager_name,
		"%s has become a zealot. Nobody else is quite sure where to look." % villager_name][randi() % 3]


static func zealot_cuffed(villager_name: String, child_name: String) -> String:
	return ["%s cuffed little %s round the head, for the god. %s will be very devout one day." % [villager_name, child_name, child_name],
		"%s gave %s a clip round the ear to teach them fear. It worked." % [villager_name, child_name]][randi() % 2]


static func zealot_butchered(villager_name: String) -> String:
	return ["%s killed a goat for you. You didn't ask. It was the thought that counts." % villager_name,
		"%s has slaughtered a goat in your name, and left it there." % villager_name][randi() % 2]


static func zealot_arson(villager_name: String, building_word: String, village_name: String) -> String:
	if village_name == "":
		return "%s crept off and set a %s alight, for you." % [villager_name, building_word]
	return ["%s crept into %s and set a %s alight, for you." % [villager_name, village_name, building_word],
		"Something of %s's is on fire. %s came home smelling of smoke and looking pleased." % [village_name, villager_name]][randi() % 2]


static func zealot_kidnap(villager_name: String, victim_name: String, village_name: String) -> String:
	return ["%s crept into %s and came back with %s, who is now yours and very quiet." % [villager_name, village_name, victim_name],
		"%s has dragged %s home from %s. Say hello to your newest follower." % [villager_name, victim_name, village_name]][randi() % 2]


static func boat_launched(good: bool) -> String:
	if good:
		return "The good folk have built a boat, and blessed it, and painted a little sun on it."
	return ["A boat slides down the slipway. It floats, which surprises everyone.",
		"The shipyard has built a boat. Your followers can cross the sea now, if they must."][randi() % 2]


static func cannot_cross(has_shipyard: bool) -> String:
	if has_shipyard:
		return "Your followers are waiting to cross the sea, but there are no boats yet. The shipyard needs wood."
	return "Your followers can't cross the sea. Build a shipyard on the shore and they'll have boats."


static func landing_camp(good: bool) -> String:
	if good:
		return "The good folk have landed on a far shore and made camp. They've already put up a little flag."
	return ["Your followers have landed on a far shore and made camp. Your reach goes with them.",
		"A landing camp on the far shore. Your influence wades ashore behind them."][randi() % 2]


static func boat_sunk(drowned: int) -> String:
	if drowned <= 0:
		return "A boat has gone down. Nobody was aboard, which is a waste."
	if drowned == 1:
		return "A boat has gone down. Its passenger washed up on the shore, later."
	return "A boat has gone down with %d aboard. They washed up on the shore, later." % drowned


static func burned_down(building_name: String) -> String:
	match building_name:
		"House":
			return "A house has burned down. Its family is now outdoors, and nervous."
		"Field":
			return "A field has burned. The ash will grow something, eventually."
		"Storehouse":
			return "The storehouse caught fire. Some of the stock is now smoke."
		"Nursery":
			return "The nursery has burned down. The children are now everyone's problem."
		"Woodcutter's camp":
			return "The woodcutter's camp has burned down. It was a pile of firewood with a roof, so nobody is surprised."
		"Watchtower":
			return "The watchtower has burned down. The watchman had an excellent view of it, briefly."
		"Fishing hut":
			return "The fishing hut has burned down. The fish on the racks are now smoked, all at once."
		"Gibbet":
			return "The gibbet has burned down. Its tenant has been let go, after a fashion."
		"Prison":
			return "The prison has burned down. The prisoners are free, and slightly toasted."
	return "%s has burned down." % building_name


static func blown_over(villager_name: String) -> String:
	return "%s has been blown over. The wind is not sorry." % villager_name


static func crops_failed() -> String:
	return "The crops are failing in the drought. The farmers are watering them with their tears, which is not enough."


static func quake_needs_drag() -> String:
	return "Drag across the land where it should split."


static func earthquake(swallowed: int) -> String:
	if swallowed > 0:
		return "The ground has split open, and swallowed %d. Everyone is praying very hard, mostly about the ground." % swallowed
	return "The ground has split open. Everyone is praying very hard, mostly about the ground."


static func volcano(killed: int) -> String:
	if killed > 0:
		return "The mountain has cooled. It took %d with it. The village has started leaving it offerings, from a distance." % killed
	return "The mountain has cooled. The village has started leaving it offerings, from a distance."


## Raise an Island refused at a spot: "shallow", "land" or "edge".
static func island_no_room(reason: String) -> String:
	match reason:
		"shallow":
			return "The sea is too shallow there. An island needs deep water to come up out of."
		"edge":
			return "That is the edge of the world. Nothing grows out there, not even land."
	return "Too near other land. A new island wants a sea of its own round it."


static func island_risen() -> String:
	return [
		"The sea has given up an island. It is black, it steams, and it is yours.",
		"New land stands where the sea was. It hisses quietly to itself. Nobody has gone near it yet.",
	].pick_random()


static func chronicle_island_risen() -> String:
	return "The god raised an island out of the sea. It was black and steaming, and the fish were very surprised."


## The Drowning refused: "sea", "mainland" or "temple".
static func drowning_refused(reason: String) -> String:
	match reason:
		"mainland":
			return "The sea won't swallow land that size. Only an island."
		"temple":
			return "Your own temple stands on that island. Even you have limits. Apparently."
	return "There is no island there to drown. The sea already has it."


# --- Roadmap 81's miracles ---------------------------------------------------

static func tide_needs_drag() -> String:
	return "Drag from the sea towards the shore: the wave needs somewhere to come from and somewhere to go."


static func tide_refused(reason: String) -> String:
	match reason:
		"dry":
			return "Start the drag out at sea. Waves are not raised on dry land, even by you."
		"shore":
			return "Drag towards a shore. There is nothing that way but more sea."
	return "The sea won't rise there."


static func tidal_wave(drowned: int, flattened: int) -> String:
	var after := "" if flattened <= 0 else " It flattened %d %s on the way." % [flattened, "building" if flattened == 1 else "buildings"]
	if drowned <= 0:
		return "The sea came ashore and went back again, taking nobody with it.%s" % after
	if drowned == 1:
		return "The sea came ashore and took one back with it.%s" % after
	return "The sea came ashore and took %d back with it.%s" % [drowned, after]


static func tide_catch(food: int) -> String:
	return "The sea has left %d food's worth of fish flapping on the land. Somebody should pick it up before the gulls do." % food


static func locusts_gone(eaten: int, why: String) -> String:
	var fields := "nothing" if eaten <= 0 else ("one field" if eaten == 1 else "%d fields" % eaten)
	match why:
		"rain":
			return "The rain has beaten the locusts out of the air, after %s." % fields
		"cold":
			return "The cold has killed the locusts, after %s." % fields
		"fire":
			return "The locusts flew into the smoke and died of it, after %s." % fields
	return "The locusts have gone. They ate %s, and the village will feel it until the next crop." % fields


static func rats_came() -> String:
	return ["Rats are pouring out of the ground round the store. Everyone is standing on something.",
		"The ground round the store is moving. It is rats.",
	].pick_random()


static func rats_refused(reason: String) -> String:
	if reason == "empty":
		return "There is no food in there. Even the rats can see that."
	return "Lay the rats on a store or a granary. They need something to eat."


static func rats_gone(eaten: int, plague: bool) -> String:
	var line := "The rats have gone back underground, %d food the fatter." % eaten
	if plague:
		line += " They left the plague behind them."
	return line


static func terror_refused(reason: String) -> String:
	if reason == "day":
		return "Terrors need the dark. Wait for night."
	return "Nobody is asleep there to dream it."


static func night_terrors(woken: int) -> String:
	if woken == 1:
		return "One sleeper woke screaming and will not lie down again tonight."
	return "%d sleepers woke screaming and ran out into the dark. Nobody will sleep there again tonight." % woken


static func wild_none() -> String:
	return "You howl, and nothing out there howls back. There are no wolves, bears or foxes within earshot."


static func wild_call(answered: int) -> String:
	if answered == 1:
		return "You howl. Something in the hills answers, and comes running."
	return "You howl. %d things in the hills answer, and come running." % answered


static func drowning(killed: int) -> String:
	if killed <= 0:
		return "The island has gone under. Everyone got off it. The sea is disappointed; you needn't be."
	if killed == 1:
		return "The island has gone under, and one soul with it. Yours now."
	return "The island has gone under. %d went with it, and every one of their souls is yours." % killed


static func chronicle_drowning(killed: int) -> String:
	if killed <= 0:
		return "The god drowned an island. Its people ran in time, and remember it in their dreams."
	return "The god drowned an island, and %d with it. The sea is calm there now, and very blue." % killed


static func wind_needs_drag() -> String:
	return "Drag across the land to show the wind which way to blow."


static func terrified() -> String:
	return "The village is terrified. Productivity has never been better."


static func calm() -> String:
	return "The village has calmed down. Standards are slipping."


static func despairing() -> String:
	return "Despair is setting in. Fewer children are being made."


static func broken(villager_name: String) -> String:
	return "%s has given up on life. Handy, if you need someone for the altar." % villager_name


static func hunger() -> String:
	return "The store has no food. Your followers are getting thin."


static func delivery(kind: String, amount: int) -> String:
	match kind:
		"wood":
			return "A tree arrives at the storehouse, roots and all. +%d wood." % amount
		"stone":
			return "Stone delivered from on high. +%d stone." % amount
	return "+%d %s." % [amount, kind]


## The idle button pressed with everyone busy.
static func nobody_idle() -> String:
	return "Nobody is idle. Everyone is busy, or pretending to be."


static func group_stored(number: int, count: int) -> String:
	var who := "1 follower" if count == 1 else "%d followers" % count
	return "%s remembered as group F%d. They have been noted." % [who, number]


static func group_cleared(number: int) -> String:
	return "Group F%d forgotten." % number


static func order(count: int, job_name: String) -> String:
	var who := "1 follower" if count == 1 else "%d followers" % count
	match job_name:
		"Woodcutter":
			return "%s sent to cut wood." % who
		"Quarrier":
			return "%s sent to break rocks." % who
		"Farmer":
			return "%s sent to the fields." % who
		"Fisher":
			return "%s sent fishing." % who
		"Builder":
			return "%s sent to build." % who
		"Worshipper":
			return "%s sent to pray. Loudly." % who
		"Celebrant":
			return "%s sent to kneel at the altar. They have not asked why." % who
	return "%s on the move." % who


static func built(building_name: String) -> String:
	match building_name:
		"House":
			return "A house is finished. Somebody will have to live in it."
		"Altar":
			return "The altar is finished. It is very clean. That won't last."
		"Field":
			return "A new field is ready. The soil has no idea what's coming."
		"Nursery":
			return "The nursery is finished. The families have been told to get on with it."
		"Woodcutter's camp":
			return "The woodcutter's camp is finished. The trees nearby have noticed."
		"Goat pen":
			return "The goat pen is finished. It is empty. Goats will have to be persuaded, by hand."
		"Idol":
			return "An idol of you is finished. The likeness is unflattering, which is to say accurate. The grass around it has started to worry."
	return "%s finished." % building_name


static func field_trampled() -> String:
	return [
		"A herd of goats has gone through a field. The crops are now a sort of carpet.",
		"Stampeding goats have flattened a field. They did not stop to eat any of it, which is somehow worse.",
	].pick_random()


static func abomination_born() -> String:
	return [
		"Something has climbed off the slab at the morgue. It has two people's arms in it, and a goat's. It is looking for the door.",
		"The morticians have finished their work. It stood up on its own. Nobody has asked it to sit back down.",
		"An Abomination has been sewn together at the morgue. The stitches are holding, for now. Press %s to send it to the good god's people." % Controls.short_label("unleash"),
	].pick_random()


static func took_up_work(villager_name: String, job_name: String) -> String:
	return [
		"%s, with nothing to do, has made themselves useful as a %s. Nobody told them to. Nobody stopped them.",
		"%s got bored of standing about and has become a %s. It is a start.",
		"%s noticed the village was short of a %s and took it on. Initiative: worrying, in a follower.",
	].pick_random() % [villager_name, job_name.to_lower()]


## [param villager_name] has worked their trade long enough to be a master.
static func became_master(villager_name: String, job_name: String) -> String:
	return [
		"%s is a master %s now. They will tell you so." % [villager_name, job_name],
		"%s has been a %s long enough to be good at it. Faster, and unbearable about it." % [villager_name, job_name],
		"Master %s %s. The title went straight to their head, then to their hands." % [job_name, villager_name],
	].pick_random()


## A grown apprentice takes up the trade they learned at [param teacher]'s side.
static func learned_trade(villager_name: String, job_name: String, teacher: String) -> String:
	return [
		"%s is grown, and a %s like %s before them. The family business.",
		"%s has grown up a %s, having watched %s at it since they could walk.",
	].pick_random() % [villager_name, job_name, teacher]


static func show_started(villager_name: String, drum: bool) -> String:
	if drum:
		return "%s has found a drum, and the idle are gathering round. Something is being celebrated. It isn't you." % villager_name
	return "%s is telling a story to anyone with nothing better to do. It is about you, and it is not flattering." % villager_name


static func gone_exploring(villager_name: String) -> String:
	return [
		"%s has gone off to see what is over the hill.",
		"%s has wandered off into the countryside, alone. The bears approve.",
		"%s has gone exploring. They said they would be back. They usually say that.",
	].pick_random() % villager_name


static func explorer_found(villager_name: String) -> String:
	return "%s is back from the hills with an armful of wild figs, and a story nobody believes." % villager_name


static func bear_set_down() -> String:
	return [
		"A bear has been set down among them, wide awake and very cross about it.",
		"The god has brought a bear to visit. It is not here to be fed.",
		"A bear has arrived from the sky. It is taking it out on whoever is nearest.",
	].pick_random()


static func wolf_set_down() -> String:
	return [
		"A wolf has been set down among them, all teeth, and it is in no mood.",
		"The god has dropped a wolf into the village. It is going round biting people to see who is best.",
	].pick_random()


static func wolf_killed() -> String:
	return [
		"The soldiers have speared a wolf. They hold it up by the tail for anyone who'll look.",
		"A wolf is dead. The pack is not, and it heard.",
	].pick_random()


static func wolves_howl(blood: bool) -> String:
	if blood:
		return "The wolves are howling at the red moon, and they are coming down off the hills."
	return [
		"Wolves are howling in the hills. Nobody wants to fetch the water now.",
		"The wolves howl. Doors are barred that have never had bars.",
	].pick_random()


static func fox_in_pen() -> String:
	return [
		"The god has put a fox in with the goats. One goat fewer. The fox is long gone.",
		"A fox has been dropped into the goat pen from on high. It took the hint, and a goat.",
	].pick_random()


static func fox_took_kid() -> String:
	return [
		"A fox got into the pen in the night and took a kid. The mother will not stop shouting about it.",
		"A kid is missing from the pen. There are fox prints and nothing else.",
	].pick_random()


static func fox_took_goat() -> String:
	return "A fox has taken a goat that nobody was watching. Nobody is watching the others either."


static func fox_stole(amount: int) -> String:
	return [
		"A fox got into the store in the night and took %d food. It left the door as it found it, open." % amount,
		"Something has been at the food store: %d food gone and a smell of fox." % amount,
	].pick_random()


static func picked_clean(villager_name: String) -> String:
	return [
		"The crabs have finished with %s. There is nothing left to raise, or to bury." % villager_name,
		"%s lay too long on the beach. The crabs saw to it." % villager_name,
	].pick_random()


static func rabbits_at_harvest(share: int) -> String:
	return "Rabbits have had %d%% of the harvest. Somebody suggests a dog. Nobody knows what that is." % share


static func fish_from_the_sky(food: int) -> String:
	return [
		"A net of fish has fallen out of the sky into the village: %d food, still flapping. Nobody asks." % food,
		"The god has gone fishing for you: %d food, delivered from a great height." % food,
	].pick_random()


static func fish_wasted() -> String:
	return "A shoal of fish lies flapping on the open ground, miles from anyone with a basket."


static func fish_back_to_sea() -> String:
	return "The fish go back into the sea, somewhat confused."


static func fished_out() -> String:
	return [
		"The fishers come back with next to nothing. The shoals have gone out where the beach can't reach.",
		"Nothing is biting off the beach. The fish have moved further out.",
	].pick_random()


static func eating_dried_fish(amount: int) -> String:
	return "The store is bare, so the village takes %d dried fish down off the racks." % amount


static func canoe_capsized(aboard: int) -> String:
	if aboard <= 1:
		return "A fishing canoe has rolled over in the storm. Someone is in the water, waving."
	return "A fishing canoe has rolled over in the storm. %d of them are in the water, waving at the sky." % aboard


static func canoe_drowned(lost: int) -> String:
	if lost == 1:
		return "Nobody came for the fisher in the water. The canoe washed up without them."
	return "Nobody came for the %d fishers in the water. The canoe washed up without them." % lost


static func war_canoe_launched(good: bool, blessed: bool) -> String:
	if good:
		return "Their war canoe goes down the slipway to hymns. It has a sun on its prow and spears in it."
	if blessed:
		return "A war canoe is launched with blood on its bow. Twelve seats, a red pennant, and it pulls like it's hungry."
	return "A war canoe is launched: twelve seats, a carved eye on the prow, and nowhere it isn't allowed to go."


static func war_canoe_holed(good: bool) -> String:
	if good:
		return "Their war canoe is holed. They are bailing and praying, in that order."
	return "The war canoe is holed. Another like that and it goes down. The boatwrights can patch it at the dock."


static func blessed_boat_launched() -> String:
	return "A boat goes down the slipway with blood on its bow. It sails fast and the storms leave it alone."


static func blood_on_the_bow(victim: String) -> String:
	return "%s is laid across the new hull and opened up. The boatwrights carry on working around it." % victim


static func seals_at_catch() -> String:
	return [
		"The fishers say the seals take the best of the catch. The seals say nothing, smugly.",
		"Half the fish come up bitten. The seals are fat this year.",
	].pick_random()


static func bear_killed(by_rival: bool) -> String:
	if by_rival:
		return "They have speared a bear to death and are dancing round it. Someone will wear it by morning."
	return [
		"The soldiers have killed a bear. There will be a rug, and stories, both exaggerated.",
		"A bear has been speared to death. It took some of them with it, in spirit.",
	].pick_random()


static func abomination_hacked(village_name: String) -> String:
	return "The people of %s have hacked an Abomination to pieces, and are very pleased with themselves. They will be finding bits for weeks." % village_name


static func abomination_worn() -> String:
	return [
		"An Abomination has come apart at the seams. The goat part went last.",
		"One of the morgue's Abominations has fallen to bits where it stood. The morticians blame the thread.",
	].pick_random()


static func abominations_unleashed(count: int) -> String:
	if count == 1:
		return "An Abomination lurches off towards the good god's people, roaring."
	return "%d Abominations lurch off towards the good god's people, roaring." % count


static func no_abominations() -> String:
	return "There is nothing lurking at the morgue to send. Build a morgue and give its morticians bodies: two people and a goat make one."


static func no_good_village() -> String:
	return "There is no good village left to send them to."


static func goat_slaughtered(butcher: String, food: int) -> String:
	var lines := [
		"%s has gone into the goat pen with a knife. The goats have stopped grazing. +%d food, shortly.",
		"%s is slaughtering a goat for the pot. The others watch and learn nothing. +%d food, shortly.",
	]
	return (lines[randi() % lines.size()] as String) % [butcher, food]


static func goat_eaten(food: int) -> String:
	return "The goat pen is full, so a kid has been eaten. It was delicious, apparently. +%d food." % food


static func goat_sacrificed(belief: int) -> String:
	return [
		"A goat on the altar. You accept it, as one accepts a gift of socks. +%d belief." % belief,
		"A goat has been offered up. It is not a person, and you notice. +%d belief." % belief,
	].pick_random()


## A finished quarry, by how good the stone round it is (0.3 to 1).
static func quarry_built(richness: float) -> String:
	if richness >= 0.8:
		return "The quarry is finished, in good hard rock. The quarriers are thrilled, in their way."
	if richness >= 0.5:
		return "The quarry is finished. The stone is fair. Some of it is even stone."
	return "The quarry is finished, in soft ground. It will yield mostly dirt and complaints. Rockier ground would do better."


static func site_placed(building_name: String, builders: int) -> String:
	if builders <= 0:
		return "%s planned. Nobody is free to build it; assign some builders." % building_name
	var who := "1 idle follower is" if builders == 1 else "%d idle followers are" % builders
	return "%s planned. %s now a builder." % [building_name, who]


static func shortage(kind: String) -> String:
	return "Construction has stalled: no %s in the store." % kind


static func site_delivery(kind: String, amount: int) -> String:
	return "Building materials delivered by hand. +%d %s on site." % [amount, kind]


# --- The good god -------------------------------------------------------

static func kidnapped(villager_name: String, village: String) -> String:
	return "%s of %s has been adopted. They will come to love you." % [villager_name, village]


static func village_converted(village: String) -> String:
	return "%s has seen enough. Their god has gone quiet, and they are yours now." % village


## The evil hand has swatted the good god's hand away.
static func good_hand_swatted(village: String) -> String:
	return "You slap the good god's hand out of the sky over %s. It shakes its fingers. Its people pretend they didn't see." % village


## Every good village is the player's, but another good god has heard.
static func good_god_coming(fallen: String) -> String:
	if fallen == "":
		return "Word of you has crossed the sea. Somewhere, a kind god is packing."
	return "Word of %s's fall has crossed the sea. Somewhere, another kind god is packing." % fallen


## The good gods come together (roadmap 75): [param village] still stands,
## and has called for help.
static func good_god_called(village: String) -> String:
	return [
		"%s has been praying about you, loudly. Sails on the horizon." % village,
		"%s's prayers about you have crossed the sea. Another kind god is coming to help." % village,
	].pick_random()


## A new good god's faithful have landed and founded [param village].
static func good_god_landed(village: String, last: bool) -> String:
	if last:
		return "The faithful of one more good god have come over the sea and founded %s. They say theirs is the last kind god left, and the strongest." % village
	return "The faithful of another good god have come over the sea and founded %s. They brought spears this time." % village


## The next good god found no room on the island and isn't coming.
static func good_gods_gave_up() -> String:
	return "The sea stays empty. There's no room left on the island for anyone else's god."


static func village_emptied(village: String) -> String:
	return "Nobody is left in %s to object. Its houses and stores are yours." % village


static func missionary_arrived(villager_name: String, village: String) -> String:
	return "%s has walked over from %s to talk to your followers about kindness." % [villager_name, village]


static func defected(villager_name: String, village: String) -> String:
	return "%s has gone to live in %s. Their new god has promised to be nice." % [villager_name, village]


static func missionary_left(villager_name: String, village: String) -> String:
	return "%s goes home to %s, pleased with the day's work." % [villager_name, village]


static func good_rain(village: String) -> String:
	return "A gentle rain falls on the fires in %s. How thoughtful." % village


static func good_healed(count: int, village: String) -> String:
	if count == 1:
		return "Someone in %s has been cured of the plague. Their god is very hands-on." % village
	return "%d people in %s have been cured of the plague. Their god is very hands-on." % [count, village]


## The good god can't pay for any more cures.
static func good_out_of_cures(village: String) -> String:
	return "%s's god has run out of cures. The coughing continues without supervision." % village


# --- War ----------------------------------------------------------------

static func raid(count: int, village: String) -> String:
	if count == 1:
		return "A soldier sets off for %s, alone and very keen." % village
	return "%d soldiers march on %s. They have been told to be thorough." % [count, village]


## [param villager_name], a woman, ordered to the barracks.
static func no_women_soldiers(villager_name: String) -> String:
	return "%s is turned away at the barracks. Women are needed elsewhere, as you know." % villager_name


## A recruit of yours handed their arms at the training ground.
static func armed(villager_name: String, arms: int) -> String:
	match arms:
		Jobs.Arms.BOW:
			return "%s has been handed a bow and shown which end the arrow goes. Roughly." % villager_name
		Jobs.Arms.TORCH:
			return "%s has been handed a torch and told not to hold it by the burning end. Again." % villager_name
	return "%s has been handed a spear and told to point it away from the god." % villager_name


## The call to arms: an idle man sent to the barracks.
static func called_up(villager_name: String) -> String:
	var lines := [
		"%s has been called to the barracks. They went quietly; the alternative was you.",
		"%s is off to the barracks. The family has been told it was their idea.",
		"%s has been called up. They didn't hear their name the first time, so you said it louder.",
	]
	return (lines[randi() % lines.size()] as String) % villager_name


static func no_barracks() -> String:
	return "There is no barracks to send anyone to. Build one first (%s)." % Controls.short_label("build_menu")


static func barracks_full() -> String:
	return "Every barracks is full. The soldiers already there have had to breathe in."


static func nobody_to_call() -> String:
	return "No idle man to call to arms. The women are needed elsewhere, as you know."


static func good_recruit(villager_name: String) -> String:
	return "%s has been given a spear and a short talk about protecting the innocent." % villager_name


static func good_call_to_arms(_village: String) -> String:
	return "The defenders are coming for your soldiers. They have prayed about it first."


static func good_settlers_out(village: String, count: int) -> String:
	return "%d of %s's faithful have packed their bundles and set off to found a new village. Nearer to you, as it happens." % [count, village]


static func good_daughter_founded(daughter: String, mother: String) -> String:
	return "Settlers from %s have founded %s. It already has a shrine. It already disapproves of you." % [mother, daughter]


static func good_settlers_gave_up(village: String) -> String:
	return "%s's settlers have given up and walked home, blaming the weather." % village


static func more_rivals(count: int, people: int) -> String:
	return "and %d more good village%s: %d people" % [count, "" if count == 1 else "s", people]


static func good_vengeance(village: String) -> String:
	return "%s has had enough of you. Its faithful are sharpening their spears and forgiving you in advance." % village


static func good_raid(count: int, village: String) -> String:
	return "%d of %s's faithful are marching on your village to save your followers from you. With spears." % [count, village]


## The good god has noticed the evil village growing (threat [param level]).
static func good_threat(level: int) -> String:
	match level:
		1:
			return "Your village has been noticed. The faithful are praying for you, and sharpening things."
		2:
			return "The good god has decided you need saving more often. Its faithful are drilling in their white wraps."
		_:
			return "Your village now frightens the good god. Its faithful will come often, in numbers, and they won't leave early."


static func good_pest_house() -> String:
	return "Someone has the plague. The faithful are building a pest house, prayerfully, a long way from their own."


static func good_pest_house_built() -> String:
	return "The pest house is finished, freshly whitewashed, with flowers on the gate. The sick will be made very comfortable, over there."


static func no_souls(miracle: String, need: int, have: int) -> String:
	return "%s needs %d souls in the bank. You have %d. Someone will have to die first." % [miracle, need, have]


## A shade of the soul host, named for whose soul it was.
static func shade_name(whose: String) -> String:
	return "Shade of %s" % whose if whose != "" else "A nameless shade"


static func soul_host(count: int) -> String:
	if count == 1:
		return "A shade climbs out of the ground, wearing a face somebody will recognise."
	return "%d shades climb out of the ground, wearing faces the village will recognise. Nobody mentions it." % count


static func shade_gone(shade: String, cause: String) -> String:
	match cause:
		"decayed":
			return "%s has worn through and blown away." % shade
		"drowned":
			return "%s went into the sea and did not come out." % shade
	return "%s has been undone. It looked relieved." % shade


static func first_soul() -> String:
	return "A soul has come home to your temple. It did not want to. They seldom do."


static func corruption_spreads() -> String:
	return "The ground around your temple has gone the colour of a bruise. Nothing grows on it, and everyone prays a little harder there."


static func corruption_reaches() -> String:
	return "The ground under their houses has gone the colour of a bruise. They are praying about it, less well than before."


static func fog_rolls_in() -> String:
	return "A fog has come in off the sea. Nobody can see what anyone is doing, which suits some of us."


static func fog_lifts() -> String:
	return "The fog has lifted. Everything is where it was left, more or less."


const NIGHTFALLS := [
	"Night falls. Your people go to bed, except the dead, who have nowhere to be.",
	"Night. The lamps are lit, and the soldiers stand watch over nothing much.",
	"It's dark. Somewhere a house has started creaking, and everyone is pretending not to hear.",
	"Night falls on the island. The good god's people say a prayer for everyone. Yours say nothing.",
]

const DAYBREAKS := [
	"Morning. They get up, as if nothing happened.",
	"The sun is up. So, reluctantly, is everyone else.",
	"Dawn. The village yawns and goes back to work for you.",
]


## Night falling, for the [param count]th time.
static func nightfall(count: int) -> String:
	if count <= 1:
		return NIGHTFALLS[0]
	return NIGHTFALLS[randi() % NIGHTFALLS.size()]


static func daybreak() -> String:
	return DAYBREAKS[randi() % DAYBREAKS.size()]


## The god dragged the sky [param hours] hours (negative: backwards).
static func sky_moved(hours: float) -> String:
	if hours < 0.0:
		return "The sun went back the way it came. Everyone is looking very hard at the ground."
	if hours >= 6.0:
		return "You dragged the day away. Your people are on their faces, and across the island the singing has stopped."
	return "The sun has lurched across the sky. Somewhere, someone is weeping and praying at the same time."


static func sky_too_heavy() -> String:
	return "The sky slips out of your grip. You haven't the belief to move it further."


static func cold_snap() -> String:
	return "A hard frost has come down on the island. The shallows are freezing, the crops are blackening and the old are feeling it."


static func thaw() -> String:
	return "The frost is lifting. Everyone who is left can feel their fingers again."


static func good_providence(village: String) -> String:
	return "Timber drops out of a clear sky onto %s's woodpile, neatly stacked. Their god is helping with the chores." % village


static func good_builds(building: String) -> String:
	return "The faithful have started a new %s. They are building it together, singing, which slows them down." % building


static func good_volunteers(count: int) -> String:
	return "A new house has appeared, freshly whitewashed. %d volunteers have moved in, eager to help." % count


## [param victim_name] is hanged on a gibbet; [param captive] if from a good village.
static func hanged(victim_name: String, captive: bool) -> String:
	if captive:
		return [
			"%s, a guest from the good village, has been hanged on the gibbet. Their neighbours can see it from the fields." % victim_name,
			"The gibbet has a new captive: %s. The good god's people are invited to have a look." % victim_name,
		].pick_random()
	return [
		"%s has been hanged on the gibbet. Nobody asks what for; that's rather the point." % victim_name,
		"%s now hangs from the gibbet. Everyone nearby has found new energy for their work." % victim_name,
		"The gibbet creaks. %s won't be needing their tools." % victim_name,
	].pick_random()


## [param victim_name] is put in the torture pit; [param captive] if from a
## good village.
static func pit_thrown(victim_name: String, captive: bool) -> String:
	if captive:
		return [
			"%s, a guest from the good village, is in the pit. Their god is welcome to come and get them." % victim_name,
			"%s from the good village has been put in the pit. The village has gathered to see how long their hope lasts." % victim_name,
		].pick_random()
	return [
		"%s has been put in the pit. Nobody asks what for; everyone comes to watch." % victim_name,
		"%s is in the pit. Work has stopped, briefly, for the screaming." % victim_name,
		"The pit has %s in it. The village is very well behaved today." % victim_name,
	].pick_random()


## The one in the pit has died of it.
static func pit_died(victim_name: String) -> String:
	return [
		"%s has stopped screaming. The crowd goes back to work, thoughtful." % victim_name,
		"%s has died in the pit. Everyone agrees it was very instructive." % victim_name,
	].pick_random()


## A captive's hope gave out in the pit: they are yours now.
static func pit_turned(victim_name: String, village_name: String) -> String:
	return [
		"%s has stopped asking for the god of %s. They have climbed out of the pit yours, and very quiet." % [victim_name, village_name],
		"%s of %s has seen the light, which is red. They will make an excellent follower." % [victim_name, village_name],
	].pick_random()


## A champion ordered to some other work.
# --- The prison (roadmap 59) -------------------------------------------

static func jailed(villager_name: String, captive: bool, village_name: String) -> String:
	if captive:
		return [
			"%s of %s is a guest of the stockade now. Their god knows where to find them." % [villager_name, village_name],
			"%s of %s has been locked up. %s will be worried sick, which is the point." % [villager_name, village_name, village_name],
		].pick_random()
	return [
		"%s has been locked up to think about what they did." % villager_name,
		"%s is in the stockade. It's for their own good, and everyone else's." % villager_name,
	].pick_random()


static func marched_in(villager_name: String, why: String) -> String:
	if why == "desert":
		return "%s tried to leave for the good village. The jailer had a word, and a rope." % villager_name
	return "%s started the riot. The jailer has finished it for them." % villager_name


static func sentence_served(villager_name: String) -> String:
	return [
		"%s has served their time. They seem quieter. They seem much quieter." % villager_name,
		"%s is out of the stockade, and very keen to get back to work." % villager_name,
	].pick_random()


static func prison_turned(villager_name: String, village_name: String) -> String:
	return [
		"%s has given up waiting for the god of %s. They walk out of the stockade yours." % [villager_name, village_name],
		"Nobody came for %s of %s. They have decided they never liked it there anyway." % [villager_name, village_name],
	].pick_random()


static func prison_rescue(count: int, village_name: String) -> String:
	if count == 1:
		return "%s's defenders have broken one of their own out of the stockade. Very brave. Very annoying." % village_name
	return "%s's defenders have broken %d of their own out of the stockade. Very brave. Very annoying." % [village_name, count]


static func prison_escape(villager_name: String) -> String:
	return [
		"%s has slipped out of the stockade. Nobody was watching the gate." % villager_name,
		"%s has escaped. A jailer might have helped there." % villager_name,
	].pick_random()


static func good_rescue(count: int, village_name: String) -> String:
	return "In %s: %d defenders march out to rescue their people from your stockade. With spears, and a hymn." % [village_name, count]


static func champion_busy(champion_name: String) -> String:
	return [
		"%s is a champion. Champions don't fetch things." % champion_name,
		"%s looks at the work, then at his spear, and stays a champion." % champion_name,
	].pick_random()


## A man waits alone in the arena for someone to fight.
static func arena_waiting(fighter_name: String) -> String:
	return [
		"%s stands in the arena, waiting for someone to kill. Or to be killed by; he hasn't been told which." % fighter_name,
		"%s has been put in the arena. He is looking round for the other one." % fighter_name,
	].pick_random()


## Two men set against each other in the arena.
static func arena_bout(a: String, b: String) -> String:
	return [
		"%s and %s are fighting in the arena. Only one of them is walking out; the crowd has opinions." % [a, b],
		"The arena roars: %s against %s. They were friends this morning." % [a, b],
	].pick_random()


## [param winner] killed [param loser] in the arena and is a champion now;
## [param captive] if he came from a good village.
static func champion_crowned(winner: String, loser: String, captive: bool) -> String:
	if captive:
		return "%s, taken from the good village, has killed %s in the arena. He is your champion now. His old god would not recognise him." % [winner, loser]
	return [
		"%s has killed %s in the arena and walked out a champion. He will never carry a log again." % [winner, loser],
		"%s is the village's champion, which %s would have liked to be. The crowd is hoarse." % [winner, loser],
		"%s won. %s didn't. The god is pleased, and so, mostly, is %s." % [winner, loser, winner],
	].pick_random()


## An undead soldier has won in the arena and is a dread champion now.
static func dread_crowned(winner: String, loser: String) -> String:
	return [
		"%s was dead before the bout and is still dead after it, but %s is deader. The arena has bound him: he will not rot now." % [winner, loser],
		"%s, who is already dead, has killed %s in the arena. The crowd cheered, then went quiet, then went home." % [winner, loser],
		"The arena's newest champion is %s, who has no pulse. %s had one, until just now." % [winner, loser],
	].pick_random()


## A watchman sees soldiers or raiders coming, before they arrive.
static func watch_alarm() -> String:
	return [
		"The watchman has seen something coming and is shouting about it. Probably soldiers. Possibly a goat.",
		"From the watchtower: armed visitors on the way. The soldiers are told to look busy.",
		"The watchman bangs on the rail. Company is coming, and it's carrying weapons.",
	].pick_random()


static func soldiers_rally() -> String:
	return "Your soldiers leave off drilling to deal with the visitors."


static func shielded(villager_name: String) -> String:
	return "A spear glances off %s. Their god is watching, and fussing." % villager_name


## [param torcher] has set fire to a rival's [param building_word] in
## [param village].
static func torched(torcher: String, building_word: String, village: String) -> String:
	var where := " in %s" % village if village != "" else ""
	match building_word:
		"field":
			return "%s has set a field alight%s. Someone else's harvest; your bonfire." % [torcher, where]
		"storehouse":
			return "%s has put a torch to the storehouse%s. Their winter has been cancelled." % [torcher, where]
		"house":
			return "%s has set a house alight%s. The family will be out shortly." % [torcher, where]
	return "%s has set the %s alight%s. It was asking for it." % [torcher, building_word, where]


static func raid_home(count: int) -> String:
	return "%d soldiers come home. Nobody asks how it went." % count


# --- The end ------------------------------------------------------------

static func victory(gods := 1) -> String:
	if gods > 1:
		return "THE ISLAND IS YOURS\nThe good gods have packed up and left, all %d of them. Nobody waved." % gods
	return "THE ISLAND IS YOURS\nThe good god has packed up and left. Nobody waved."


static func defeat() -> String:
	return "NOBODY IS LEFT TO WORSHIP YOU\nYou spent them all. It was fun while it lasted."


# --- Rituals and ceremonies ---

static func ring_charged() -> String:
	return "The ring has chanted itself hoarse. The air over the altar is thick with something. A great miracle drawn from it now will come cheaper."


static func no_altar_for_ceremony() -> String:
	return "A ceremony needs an altar. Build one."


static func ceremony_busy() -> String:
	return "A ceremony is already under way. One at a time; the drummers have only so many hands."


static func feast_no_food(need: int) -> String:
	return "A Feast of Fear needs %d food in the store. A feast without food is just fear." % need


static func feast_no_guests() -> String:
	return "Nobody is free to come to the feast. Everyone is busy, asleep, sick or dead."


static func blood_night_by_day() -> String:
	return "A Blood Night needs a night. Wait for one, or drag one across the sky."


static func blood_night_already() -> String:
	return "The moon is already red. It can't get any redder."


static func feast_begins(guests: int) -> String:
	return "The drums have started. %d of your people gather round the altar for the Feast of Fear, eating with one eye on the slab." % guests


static func feast_chosen(villager_name: String) -> String:
	return ["The feast has chosen %s. %s puts down their bowl and walks to the altar.",
		"%s has been picked for dessert. It isn't a good kind of dessert.",
		"Everyone stops chewing and looks at %s. %s goes quietly."].pick_random().replace("%s", villager_name)


static func feast_ends(guests: int) -> String:
	return "The Feast of Fear is over. %d full bellies and racing hearts go home. Despair will come slowly to them for a while." % guests


static func blood_night_begins() -> String:
	return "The ring rises and begins to walk. The drums have changed. Nobody in the village is sleeping now."


static func blood_night_falls() -> String:
	return "The moon has turned red. Until dawn, every death is yours, and every soul on the island comes home to the temple."


static func blood_night_ends() -> String:
	return "Dawn. The moon is only a moon again. The village counts its dead and is glad of the sun."


static func blood_night_too_late() -> String:
	return "The sun came up on the Blood Night. The ring died for a moon nobody could see. The god is fed, and not impressed."


static func ceremony_broken(ceremony_name: String) -> String:
	return "The %s has broken up before its end. The god is not fed, and remembers." % ceremony_name


# --- Hope -----------------------------------------------------------------

static func hope_spreading() -> String:
	return "Your people have started saying there might be a kinder god. They whisper it, so you can still hear."


static func hope_holds_out(village: String) -> String:
	return "%s is in awe of you, but it still hopes. Hope can be dealt with." % village


static func hope_breaks(village: String) -> String:
	return "%s has stopped expecting things to get better. Correctly." % village


static func hope_returns(village: String) -> String:
	return "%s has cheered up again. Their god has been round with platitudes." % village


static func blessed(villager_name: String, village: String) -> String:
	return "The god of %s pats %s on the head. %s feels much better about everything." % [village, villager_name, villager_name]


# --- Curses ---------------------------------------------------------------

static func cursed_barren(count: int) -> String:
	return "A dry wind goes through %d %s. Nothing will grow or be born there for a while." % [count, "place" if count == 1 else "places"]


static func cursed_ill_luck(villager_name: String, count: int) -> String:
	if count <= 1:
		return "%s is under a cloud now. A small, personal one." % villager_name
	return "%s and %d others are under a cloud now. Small, personal ones." % [villager_name, count - 1]


static func cursed_madness(villager_name: String) -> String:
	return "%s has started laughing at something. Everyone has stepped back." % villager_name


static func mishap(villager_name: String) -> String:
	return ["%s fell over again." % villager_name, "%s has dropped everything. Again." % villager_name, "%s walked into a post. The post is fine." % villager_name].pick_random()


static func mad_killing(mad_name: String, victim_name: String) -> String:
	return "%s has killed %s, laughing. Nobody laughs back." % [mad_name, victim_name]


static func mad_recovered(villager_name: String) -> String:
	return "%s has come to their senses, and wishes they hadn't." % villager_name


static func nothing_to_wither() -> String:
	return "There's nothing here to make barren: no houses, no fields."


static func no_one_to_curse() -> String:
	return "There's nobody here to curse. Point at someone."


# --- Prophets -------------------------------------------------------------

static func prophet_anointed(villager_name: String) -> String:
	return "%s has been chosen to speak for you. %s has a staff now, and opinions." % [villager_name, villager_name]


static func good_prophet_anointed(villager_name: String, village: String) -> String:
	return "The god of %s has picked %s to go about being reassuring." % [village, villager_name]


static func prophet_already(villager_name: String) -> String:
	return "%s already speaks for you. One mouth is plenty." % villager_name


static func no_prophet_candidate() -> String:
	return "Nobody here is frightened enough to preach. Yet."


static func prophet_abroad(villager_name: String, village: String, good: bool) -> String:
	if good:
		return "%s has come into your village to talk about hope. Loudly." % villager_name
	return "%s is preaching in %s. Doors are being shut." % [villager_name, village]


static func prophet_died(villager_name: String) -> String:
	return "Your prophet %s is dead. The village took it as a sign, and they're right." % villager_name


static func good_prophet_died(villager_name: String, village: String) -> String:
	return "%s, the prophet of %s, died in your lands. %s has stopped hoping quite so loudly." % [villager_name, village, village]


static func good_prophet_died_far(villager_name: String) -> String:
	return "%s, the good god's prophet, has died. Their village is calling it a martyrdom, which is annoying." % villager_name


# --- The Avatar -----------------------------------------------------------

static func avatar_rises() -> String:
	return "You have climbed out of the ground in a body of your own. Everyone can see you now. Everyone is looking."


static func avatar_gone(killed: int) -> String:
	if killed > 0:
		return "Your body comes apart and its souls go free. It trod on %d on its way. The village will speak of nothing else." % killed
	return "Your body comes apart and its souls go free. The village will speak of nothing else."


# --- Thought bubbles (roadmap 54) ---------------------------------------

## What villagers think, by what they are doing or feeling (see
## ThoughtBubbles.thought_of). Their own voice: small, busy, frightened,
## sometimes smug; the joke is in the gap between them and the god. A %s
## is a building's name, or for "mourning" the one they lost.
const THOUGHTS := {
	"prisoner": ["Someone will come. Someone will come.", "I could dig out. With what?", "Three walls and a gate. I've counted.", "What did I do? Honestly."],
	"prisoner_own": ["I'll be good. I'll be so good.", "I only said what everyone thinks.", "Let me out and I'll work twice as hard."],
	"labour": ["Break the stone. Break the next stone.", "My hands. My poor hands.", "Is this for a wall? Is it for my wall?"],
	"jailer": ["Nobody in, nobody out.", "Keys. Gate. Keys.", "I'm not cruel. I just like a quiet yard."],
	"mason": ["Don't look down.", "Higher. Always higher.", "It has more fingers than I'd like.", "My grandchildren will finish it. Or be in it.", "It's watching the village. Good."],
	"spy": ["Smile. Nod. Remember everything.", "Their bread is very good. Irrelevant.", "Bless you too. Ha.", "Their well is right there. Just there.", "Nobody here has ever been slapped. Strange people."],
	"spy_nervous": ["Why is everyone looking at me?", "I was always from here. Always.", "Act natural. What's natural?", "They've started counting the buckets."],
	"smarting": ["Working. Working very hard.", "That stung.", "I wasn't resting. I was thinking.", "Nobody saw that. Everybody saw that."],
	"tormented": ["Please.", "I'll do anything.", "Why me? Why me?", "Make it stop.", "I'm sorry. For whatever it was."],
	"watch_pit": ["Better them than me.", "I can't look. I'm looking.", "That's what happens.", "I'll work harder. I will."],
	"fighting": ["Him or me.", "Don't fall. Don't fall.", "I'm sorry, brother.", "It's watching. It's watching me."],
	"waiting_ring": ["Who's it going to be?", "I didn't volunteer.", "I'm not afraid. I'm not afraid."],
	"watch_bout": ["Hit him!", "My money's on the big one.", "Get up! Get up!", "Ooh."],
	"title_thrown": ["Three times through the air. Three times I got up. Don't make it four.", "I know which way to land now. Knees first.", "They call me Thrice-Thrown. I'd rather they didn't."],
	"title_plague": ["It took everyone round me. It didn't want me.", "I coughed for a week and lived. Nobody will sit near me still.", "Spared. For what, I wonder."],
	"title_last": ["Three mats in the house. Only one slept in.", "I cook for one now. It's quicker.", "Everyone I lived with is under the ground. I keep the door swept."],
	"title_pit": ["I came out of the pit. Part of me is still in it.", "I don't go near holes now.", "They cheered while I screamed. I remember every face."],
	"champion": ["I am the god's own spear.", "Who's next?", "I don't carry wood any more.", "They step aside for me now."],
	"dread": ["Not dead enough to stop.", "I won. I think I won.", "The sand remembers me.", "Who's next? Anyone?"],
	"zealot": ["It sees everything. Good.", "The others don't pray hard enough.", "I would do anything for it. Anything.", "Someone should be punished. Who's nearest?"],
	"devout": ["It is terrible. It is wonderful.", "I saw what it did. I'll pray harder.", "Fear is a kind of love, isn't it?"],
	"deed_cuff": ["That child needs fear in it.", "Spare the hand, spoil the child."],
	"deed_butcher": ["The god likes blood. Here's some.", "Sorry, goat. Not sorry."],
	"deed_arson": ["Their little sun won't save them.", "Quietly now. Quietly.", "Whitewash burns, I bet."],
	"deed_kidnap": ["One of theirs. For it.", "Quietly now. Quietly.", "They won't miss one."],
	"aboard": ["The sea is very large.", "Don't look down.", "Is it meant to leak?", "Land. Any land."],
	"boat_wait": ["Where's that boat?", "Waiting for the boat.", "I'll swim. No I won't."],
	"held": ["Put me down. Please put me down.", "I can see my house from here.", "Don't drop me. Don't drop me.", "This is it. This is how it ends."],
	"burning": ["HOT. HOT. HOT.", "Water! Anyone! Water!", "I'm on fire, aren't I."],
	"sick": ["I don't feel well.", "Is it hot, or is it me?", "Nobody come near me. Or do. I'm lonely."],
	"undead": ["Hnnngh.", "...dig...", "Was I... someone?"],
	"broken": ["What's the point.", "...", "I used to like things."],
	"rioting": ["Enough is enough!", "Burn it all down!", "Someone has to pay. Someone small."],
	"mourning": ["I miss %s.", "%s still owed me a goat.", "Why %s? Why not someone worse?"],
	"terrified": ["I hope it doesn't see me.", "Don't look up. Don't look up.", "Please, not today.", "Is that the hand? That's the hand."],
	"firefighting": ["Water, water, water.", "Why is it always a house?", "Somebody else's turn next time."],
	"building": ["I'm going to build that %s.", "One %s, coming up. Slowly.", "Mud, sticks, more mud. A %s."],
	"woodcutter": ["Wood. More wood. Always wood.", "Sorry, tree.", "This one looks heavy."],
	"quarrier": ["Rocks. Rocks are good.", "Hit the rock. Hit it again.", "My back."],
	"farmer": ["Grow, you lazy millet.", "Pull the weeds. Leave the millet. Pull the weeds.", "Rain would be nice. Not too much."],
	"fisher": ["Fish today. Surely.", "Here, fishy fishy.", "Nothing. Again."],
	"soldier": ["I'd like to stab something.", "Sharp end at them. Got it.", "Left, right. Stab. Left, right."],
	"worshipper": ["Please be pleased. Please be pleased.", "I'm praying. Look, I'm praying.", "Not me. Anyone but me."],
	"celebrant": ["I hope it's not my turn on the slab.", "Chant louder. It likes it loud.", "Hmmmmmm. Hmmmmm."],
	"gravedigger": ["Sixteen plots. Sixteen. Count them.", "Deeper. They always want to come back up.", "Somebody's aunt. Somebody's nobody.", "The bones go in the hut. The hut is getting full."],
	"hunter": ["Downwind. Always downwind.", "Quiet feet, quiet feet.", "That rabbit knows.", "Three of us for a wolf. Two of us come back, usually."],
	"forager": ["Crab. Crab. Not a crab.", "My back was younger once.", "Berries for them, the sour ones for me.", "This one looks like a cure. Or a death. One of those."],
	"healer": ["Drink this. No, all of it.", "Don't breathe on me.", "Cool cloth, cool cloth.", "Three on the mats today. Two by morning, maybe."],
	"boatwright": ["Hollow it out. Then hollow it out more.", "If it floats, it's a boat.", "Mind the adze. Mind your toes.", "Twelve seats. Who's counting the coming back?"],
	"mortician": ["Left leg. Goat leg. Close enough.", "Hold still. You're dead, hold still.", "Needle, thread, neighbour."],
	"carrying": ["Nearly there. Nearly there.", "Heavy. So heavy.", "Who put this much in one load?"],
	"hungry": ["I could eat a goat. Raw.", "Is it supper yet?", "My stomach is talking to me."],
	"despair": ["Why do we even bother?", "Tomorrow will be worse.", "Everything is mud."],
	"perform": ["Wait till they hear this one.", "And the goat said...", "Bang the drum. Bang it."],
	"watch": ["And then what happened?", "I've heard this one. Still good.", "Ha! The goat!"],
	"play": ["Can't catch me!", "You're it!", "Again! Again!"],
	"explore": ["What's over that hill?", "Nobody's been here. Except bears.", "I'll just go a bit further."],
	"prophet": ["Repent! Or don't. It's coming either way.", "It speaks through me. Loudly.", "Fear it. I do."],
	"missionary": ["Have you heard the good news?", "Our god loves you. Probably.", "Smile. It helps."],
	"settler": ["A new village! Nearer the wicked. On purpose.", "My feet hurt. It's for a good cause.", "We'll build a shrine first. Then a roof."],
	"hopeful": ["What a lovely, lovely day.", "Our god will keep us safe.", "Everything is going to be fine."],
	"good": ["Our god is kind. Mostly.", "Someone should sweep that.", "Did you hear about the other village? Dreadful."],
	"master": ["Watch. Learn. Don't touch.", "Nobody does it like me. Nobody.", "Thirty years at this. Feels like eight minutes.", "The young ones do it wrong."],
	"apprentice": ["Like this? Like this?", "When do I get my own?", "I'm helping!", "Why do we do it this way?"],
	"well": ["Cold water. Cold, cold water.", "Is it me, or does the well taste of something?", "First the well, then the work. Then the well."],
	"meal": ["Millet again. Lovely.", "Ten breaths of rest. Nine.", "Pass the salt. There's no salt? Pass the millet."],
	"dazed": ["Where's the boat? Where's the rest of the boat?", "Sand. Sand everywhere. In everything.", "Is this the island they warned us about?"],
	"arrive": ["Someone here must have a spare mat.", "Smile. Look useful. Don't look at the altar.", "They say the god here is... particular."],
	"doorstep": ["Another day. Still here.", "Look at the sky. Don't look at the sky.", "Quiet tonight. Too quiet.", "My feet. My poor feet."],
	"enemy": ["There's %s. Look at them. Just look.", "%s knows what they did.", "I'll not forget, %s.", "Smiling, %s? Keep smiling."],
	"friend": ["Me and %s, same as ever.", "%s says the god is in a mood today.", "Wait for me, %s.", "Don't tell %s I said this, but..."],
	"child": ["I'm bored.", "Why is the sky that colour?", "When I'm big I'll be a soldier."],
	"elder": ["In my day the god was worse. Much worse.", "My knees know a storm's coming.", "I've outlived three huts."],
	"petition": ["I asked. It heard. It must have heard.", "Please. Please. Please.", "Why did they send me?"],
	"idle": ["Nothing to do. Nice.", "Should I be doing something?", "If I stand still nobody will notice."],
}


## A line for [param key], with [param fill] put in where the line asks
## for it.
static func thought(key: String, fill := "", rng: RandomNumberGenerator = null) -> String:
	var lines: Array = THOUGHTS.get(key, THOUGHTS.idle)
	var line: String = lines[rng.randi() % lines.size()] if rng else lines.pick_random()
	return line % fill if line.contains("%s") else line


# --- The god's gestures (roadmap 61) ---------------------------------------

## [param villager_name] slapped by the hand; [param put_to_work] if they
## were idle and went off to a job.
static func slapped(villager_name: String, put_to_work: bool) -> String:
	if put_to_work:
		return [
			"%s was standing about. %s has found something to do." % [villager_name, villager_name],
			"%s has been slapped back to work. Everyone else is suddenly very busy too." % villager_name,
		].pick_random()
	return [
		"You slap %s. %s works harder. Nobody asks why." % [villager_name, villager_name],
		"%s gets a slap from the sky, and the rest of the village gets the message." % villager_name,
		"%s has been encouraged." % villager_name,
	].pick_random()


## One of a good village's people slapped by the hand.
static func slapped_rival(villager_name: String, village_name: String) -> String:
	return [
		"You slap %s of %s. Their god did nothing. Do write and tell them." % [villager_name, village_name],
		"%s of %s has been slapped by a god, just not theirs." % [villager_name, village_name],
	].pick_random()


## [param who] flicked across the ground by the hand.
static func flicked(who: String) -> String:
	return [
		"You flick %s across the field. They land, eventually." % who,
		"%s has been flicked. It is less dignified than being thrown and nearly as quick." % who,
		"%s goes tumbling. You didn't even need the whole hand." % who,
	].pick_random()


## The god pointed at a good village; [param count] soldiers set off.
static func pointed_raid(count: int, village_name: String) -> String:
	if count == 1:
		return "You point at %s. A soldier follows your finger, and so will they." % village_name
	return "You point at %s. %d soldiers follow your finger there." % [village_name, count]


## The god pointed at a good village's building or person, and a zealot
## went to see to it.
static func pointed_deed(villager_name: String, what: String) -> String:
	return [
		"You point at a %s. %s understands exactly what you mean." % [what, villager_name],
		"%s sees where you're pointing and goes off quietly to deal with the %s." % [villager_name, what],
	].pick_random()


## The god pointed at one of its own: [param villager_name] is terrified.
static func pointed_at(villager_name: String) -> String:
	return [
		"You point at %s. %s would like to know what they did." % [villager_name, villager_name],
		"The sky points at %s. Their neighbours step away from them." % villager_name,
	].pick_random()


## The god pointed somewhere and there was nobody to send.
static func pointed_nobody() -> String:
	return [
		"You point. Nobody comes. Zealots and soldiers have places to be, apparently.",
		"Your finger hangs over the island. There is nobody to send there.",
	].pick_random()


# --- A new island, your way (roadmap 71) ------------------------------------

## The first line of a new island played with other than the usual choices.
static func island_rules(good_gods: int, raids: int, start: int, arrival := IslandRules.Arrival.TOGETHER) -> String:
	var parts: Array[String] = []
	if good_gods == 1:
		parts.append("Only one good god has heard of this island")
	elif good_gods == 2:
		parts.append("Only two good gods have their eye on this island")
	var faithful: String = ["its faithful", "their faithful", "the good gods' faithful"][clampi(good_gods, 1, 3) - 1]
	if raids == IslandRules.Raids.GENTLE:
		parts.append("%s raid like people who'd rather not" % faithful)
	elif raids == IslandRules.Raids.MERCILESS:
		parts.append("%s have stopped sparing anyone, women and children included" % faithful)
	if arrival == IslandRules.Arrival.ONE_BY_ONE and good_gods > 1:
		parts.append("the kind gods have agreed to come one at a time, and to wait their turn politely")
	if start == IslandRules.Start.LEAN:
		parts.append("your village starts with very little, which is more than it deserves")
	elif start == IslandRules.Start.RICH:
		parts.append("your village starts rich, and will learn to regret it")
	if parts.is_empty():
		return ""
	var line := "; ".join(parts) + "."
	return line[0].to_upper() + line.substr(1)


# --- The good gods stand together (roadmap 75) -------------------------------

## [param from] sends [param n] defenders to help its sister [param to].
static func ally_relief(n: int, from: String, to: String) -> String:
	return [
		"%s sends %s to help %s. Nothing brings the kind together like you." % [from, _spears(n), to],
		"%s's horn answers %s's: %s on the march. The kind gods have been talking." % [from, to, _spears(n)],
		"%s marches %s to %s's aid, singing something improving." % [from, _spears(n), to],
	].pick_random()


static func _spears(n: int) -> String:
	return "one spear" if n == 1 else "%s spears" % _number(n)


static func _number(n: int) -> String:
	var words := ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]
	return words[n] if n >= 0 and n < words.size() else str(n)


## [param porter] of [param from] sets off with food for hungry [param to].
static func ally_food_sent(porter: String, from: String, to: String) -> String:
	return [
		"%s sets off from %s with a basket of food for %s. On foot. Across open ground." % [porter, from, to],
		"%s is sending %s's food to %s. %s carries it, and hums." % [from, from, to, porter],
	].pick_random()


## The porter got there.
static func ally_food_arrived(porter: String, from: String, to: String, amount: int) -> String:
	return "%s of %s puts %d food into %s's store and is thanked at length." % [porter, from, amount, to]


## [param from]'s god cured one of its sister [param to]'s sick.
static func ally_healed(from: String, to: String) -> String:
	return [
		"%s's god reaches over and cures one of %s's sick. Two hands, one village." % [from, to],
		"With nothing to cure at home, %s's god cures someone in %s instead. They are both very pleased with themselves." % [from, to],
	].pick_random()


## [param from]'s god turned aside a blow its sister's god couldn't pay for.
static func ally_shielded(from: String, villager: String) -> String:
	return "%s's own god is out of belief, so %s's god turns the blow aside instead. They share everything." % [villager, from]


## [param fallen] has gone over (or is empty), and [param village] heard.
static func ally_lost(fallen: String, village: String) -> String:
	return [
		"%s has fallen. In %s they pray louder and sleep worse." % [fallen, village],
		"Word of %s reaches %s. They hold a vigil, and keep looking over their shoulders." % [fallen, village],
	].pick_random()


# --- Tenements (roadmap 70) ------------------------------------------------

## A tenement has grown to [param storeys] storeys.
static func tenement_storey(storeys: int) -> String:
	match storeys:
		2:
			return [
				"The tenement has a second storey. The family on the ground floor can hear every step.",
				"Someone has built a floor on top of the tenement and moved six people onto it. Nobody asked the ground floor.",
			].pick_random()
		3:
			return [
				"The tenement is three storeys high now, and the washing hangs between them like flags.",
				"A third storey on the tenement. The ladder has become a matter of life and death.",
			].pick_random()
		4:
			return [
				"Four storeys of tenement. From the top you can see the temple, and the temple can see you.",
				"The tenement has a fourth storey. The walls at the bottom have started to complain.",
			].pick_random()
	return [
		"The tenement is five storeys high: the tallest home on the island, and the most crowded. Your people stack well.",
		"Five storeys. The tenement can't go any higher, and nobody on the top floor has been down in days.",
	].pick_random()


## The top storey of a [param storeys_before]-storey tenement fell, killing
## [param crushed].
static func tenement_storey_fell(storeys_before: int, crushed: int) -> String:
	var floor_name := "top storey" if storeys_before > 2 else "upper storey"
	if crushed <= 0:
		return [
			"The tenement's %s came down into the street. By some miracle (not yours) nobody was under it." % floor_name,
			"The tenement's %s has fallen in. Its families are homeless, and furious about it." % floor_name,
		].pick_random()
	if crushed == 1:
		return [
			"The tenement's %s came down and took someone with it." % floor_name,
			"The tenement's %s fell into the street. One of your people was underneath." % floor_name,
		].pick_random()
	return [
		"The tenement's %s came down on the street: %d dead under the rubble." % [floor_name, crushed],
		"%d of your people died when the tenement's %s fell. Stacking them was cheaper; this is the other side of it." % [crushed, floor_name],
	].pick_random()


# --- The monument (roadmap 62) ---------------------------------------------

## The monument has risen to [param stage] of [param stages].
static func monument_stage(stage: int, stages: int) -> String:
	if stage >= stages:
		return "The monument is finished: your hand, in stone, reaching out over the island. Everyone can see it. That was the idea."
	match stage:
		1:
			return "The monument's arm rises out of its plinth. The masons say it's an arm. It's an arm."
		2:
			return "The monument's arm is taller than anything else in the village. Several people have stopped looking at it."
		3:
			return "The monument has a palm now, with your handprint on it in red. The good villages have noticed."
		_:
			return "The monument's fingers reach for the sky. One more stage. The masons have started drawing straws for the top."


## A mason fell from the monument.
static func monument_fall(villager_name: String) -> String:
	return [
		"%s fell from the monument. The others carried on; the stone won't lift itself." % villager_name,
		"%s has come down from the monument the quick way." % villager_name,
		"The monument has taken %s. It's that kind of monument." % villager_name,
	].pick_random()


## [param villager_name] walled into the monument.
static func immured(villager_name: String) -> String:
	return [
		"%s has been walled into the monument. They're part of something bigger now." % villager_name,
		"%s is in the monument. The masons say it's going much faster." % villager_name,
		"You set %s down on the monument, and the masons understood. It's a very solid monument." % villager_name,
	].pick_random()


## The island won by finishing the monument.
static func monument_victory() -> String:
	return "THE ISLAND IS YOURS\nYour monument stands over all of it, and nobody can look anywhere else. The good gods have taken the hint."


# --- Spies (roadmap 63) -----------------------------------------------------

static func spy_planted(villager_name: String, village_name: String) -> String:
	return [
		"%s has moved to %s. They've bleached their wrap and practised smiling." % [villager_name, village_name],
		"%s is living in %s now, as one of them. They say hello to everyone. It's horrible." % [villager_name, village_name],
		"%s has gone to %s to love their neighbours, in a manner of speaking." % [villager_name, village_name],
	].pick_random()


static func spy_refused(villager_name: String, village_name: String) -> String:
	return "%s won't stay in %s. Not devoted enough to live among the good, and they know it." % [villager_name, village_name]


static func spy_recalled(villager_name: String, village_name: String) -> String:
	if village_name == "":
		return "%s is home, and has stopped smiling." % villager_name
	return "%s is home from %s, and has stopped smiling at last." % [villager_name, village_name]


static func spy_turned(villager_name: String, village_name: String) -> String:
	return [
		"%s has stopped reporting from %s. The bread was too good." % [villager_name, village_name],
		"%s has gone native in %s. They pray there now, and mean it. Disgusting." % [villager_name, village_name],
	].pick_random()


static func spy_poisoned(villager_name: String, village_name: String, sick: int) -> String:
	if sick <= 0:
		return "%s poisoned the well in %s. Nobody has drunk from it yet." % [villager_name, village_name]
	return [
		"%s has been at the well in %s. %d of them are coughing already." % [villager_name, village_name, sick],
		"%s poisoned %s's well and drew the first bucket for them, smiling." % [villager_name, village_name],
	].pick_random()


static func spy_fire(villager_name: String, village_name: String, building_word: String) -> String:
	return [
		"A %s in %s has caught fire. %s was the first to cry out, and very convincingly." % [building_word, village_name, villager_name],
		"%s left a lamp in the wrong place in %s. A %s is burning." % [villager_name, village_name, building_word],
	].pick_random()


static func spy_gate(villager_name: String, village_name: String) -> String:
	return "%s left %s's gate open and told the watch it was nothing. Your soldiers are in." % [villager_name, village_name]


static func spy_sent_home(villager_name: String, village_name: String) -> String:
	return [
		"%s was found out in %s. They forgave them and sent them home. They've come back changed: they keep hugging people." % [villager_name, village_name],
		"%s caught %s at it, and forgave them. Worse, they explained why. %s is home, and hopeful." % [village_name, villager_name, villager_name],
	].pick_random()


static func spy_hanged(villager_name: String, village_name: String, new_gibbet: bool) -> String:
	if new_gibbet:
		return "%s found %s out and put up a gibbet for the occasion. They hanged %s, and felt terrible about it, and did it anyway." % [village_name, villager_name, villager_name]
	return "%s found %s out and hanged them. The good god's mercy has limits after all." % [village_name, villager_name]


## How sure a spy's village is getting, in words.
static func suspicion_word(suspicion: float) -> String:
	if suspicion < 0.3:
		return "trusted"
	if suspicion < 0.6:
		return "talked about"
	if suspicion < 0.85:
		return "watched"
	return "nearly found out"


# --- The seasons (roadmap 64) -----------------------------------------------

static func season_turns(season: int) -> String:
	match season:
		Seasons.Season.RAINS:
			return ["The rains have come. The fields drink, the roofs leak, and everyone is briefly hopeful.",
				"The rains are here. Plant, and pray to the right god."].pick_random()
		Seasons.Season.HARVEST:
			return ["Harvest. The fields are heavy. Your people are almost cheerful. Do something about that.",
				"It's harvest. Gather it in before something happens to it."].pick_random()
		Seasons.Season.DRY:
			return ["The dry season. The fields wilt, the wells drop, and tempers shorten.",
				"The rains have gone. The land goes brown and so do the crops."].pick_random()
	return ["The hungry months. Nothing grows. Whatever's in the store is all there is.",
		"The hungry months have come. Count the food, then count the mouths."].pick_random()


static func food_spoiled(lost: int, granaries: int) -> String:
	if granaries == 0:
		return "Rats got into the store with the turn of the season: %d food spoiled. A granary would have kept it." % lost
	return "Rats and damp took %d food from the store. The granaries kept what they could." % lost


static func good_harvest(village_name: String) -> String:
	return ["%s is giving thanks for its harvest, loudly, where everyone can hear." % village_name,
		"%s's god has blessed their harvest. They've made a song about it. It's catchy." % village_name,
		"The fields of %s are bursting. Their god must be very pleased with them. Smug, even." % village_name].pick_random()


static func famine(season_name: String) -> String:
	return "Famine. The store is empty in %s, and your people are going hungry. Hunger breeds despair." % season_name



# --- Petitions (roadmap 72) ------------------------------------------------

const PETITION_ASKS := {
	"rain": ["Rain, great one! On the fire! Any time now!", "Water! From the sky! You do the sky!", "It's burning. You could, perhaps, rain?"],
	"vengeance": ["They came in the night and killed ours. Kill theirs?", "Make them sorry. Very, very sorry.", "Three of theirs for one of ours. Fair?"],
	"food": ["We're hungry, great one. Hungrier than usual.", "Food. Any food. We're not fussy.", "The store's empty. Just mentioning it."],
	"room": ["Room, great one. Anywhere. A ditch.", "We sleep in the rain. Could we not?", "More huts? Small ones? Please?"],
	"sacrifice": ["The altar's dry, great one. People talk.", "Someone on the slab. Anyone. Not me.", "It's been too long. Shall we pick?"],
}
const PETITION_WANTS := {
	"rain": "rain on the fire", "vengeance": "vengeance on the good villages", "food": "food",
	"room": "room for the homeless", "sacrifice": "a sacrifice",
}


## What a petitioner says to the god for [param key].
static func petition_thought(key: String, rng: RandomNumberGenerator = null) -> String:
	var lines: Array = PETITION_ASKS.get(key, ["Great one?"])
	return lines[rng.randi() % lines.size()] if rng else lines.pick_random()


static func petition_asked(asker: String, key: String) -> String:
	return "%s stands at the temple and begs you for %s. The village will wait two minutes. It has nothing better to do." % [asker, PETITION_WANTS.get(key, "something")]


static func petition_granted(asker: String, key: String) -> String:
	var lines := {
		"rain": "The rain came, as %s asked. The village is grateful, and a little frightened that it worked.",
		"vengeance": "Vengeance, as %s asked. The village sleeps soundly, which says something about the village.",
		"food": "There is food, as %s asked. They give thanks between mouthfuls.",
		"room": "Everyone has a roof, as %s asked. They are touched. They are also packed in like fish.",
		"sacrifice": "The altar is wet again, as %s asked. The zealots are calm. Everyone else is quieter than usual.",
	}
	return lines.get(key, "You gave %s what they asked for. Don't make a habit of it.") % asker


static func petition_ignored(asker: String, key: String) -> String:
	return "%s asked you for %s and you did nothing. The village had hoped for more, which was its mistake." % [asker, PETITION_WANTS.get(key, "something")]


static func petition_punished(asker: String, _key: String) -> String:
	return [
		"%s asked you for something. You answered. Nobody else has any questions, and they are all working very hard." % asker,
		"That will teach %s to ask. It has taught everyone else too: they've gone back to work at a run." % asker,
	].pick_random()


# --- Island events (roadmap 73) --------------------------------------------

static func castaways_ashore(count: int, village: String) -> String:
	return "A canoe has been smashed on the rocks below %s. %d strangers crawl out of it, which is %d more than the sea wanted." % [village, count, count]


static func castaways_joined(names: Array, village: String) -> String:
	return "%s %s found their way up to %s and %s staying. They have seen what lives here. They are staying anyway." % [list_names(names), "has" if names.size() == 1 else "have", village, "is" if names.size() == 1 else "are"]


static func castaway_spent(who: String) -> String:
	return "%s survived the sea for this. Nobody here knew them, so nobody minds." % who


static func comet_rises() -> String:
	return "A star with a tail hangs over the island. Your people think you are angry. You let them."


static func comet_sets() -> String:
	return "The comet has gone. Your people breathe out. The good villages keep looking up, just in case."


static func comet_chronicle() -> String:
	return "A comet hung over the island for a day, and everyone knew whose it was."


static func locusts_unbidden(village: String) -> String:
	return "Locusts have come down on the fields of %s. You didn't send them. Nobody believes that." % village


static func trader_arrives(take: int, take_kind: String, give: int, give_kind: String) -> String:
	return "A trader's canoe has put in below the store. They'll take %d %s for %d %s, and they're in no hurry. Two minutes, in fact." % [take, take_kind, give, give_kind]


static func trader_traded(take: int, take_kind: String, give: int, give_kind: String) -> String:
	return "The trader took %d %s and left %d %s. Everyone was very polite. Nobody was eaten." % [take, take_kind, give, give_kind]


static func trader_short(take_kind: String) -> String:
	return "The trader wanted %s and the store hadn't got it. They paddled off, shaking their heads." % take_kind


static func trader_sunk(amount: int) -> String:
	return "The trader's canoe has gone down with all hands. Its cargo washes up: %d of everything, and no bill. Word will get round. No trader will come again." % amount


static func plague_ship_sighted(village: String) -> String:
	return "A canoe with a yellow rag at the masthead is drifting in towards %s. Nobody is paddling it. Nobody is waving." % village


static func plague_ship_sunk() -> String:
	return "The plague ship is at the bottom of the sea, where it can't cough on anyone."


static func plague_ship_landed(village: String) -> String:
	return "The plague ship has come ashore below %s. Two of the people in it can still walk, and they are walking towards the village." % village


# --- The god's ledger (roadmap 74) ------------------------------------------

static func ledger_empty() -> String:
	return "Nothing to count yet. Give it a minute; give them a reason."


# --- The chronicle and titles (roadmap 65) ---------------------------------

## "Ama", "Ama and Kofi", "Ama, Kofi and Esi", "Ama, Kofi and 4 others".
static func list_names(names: Array) -> String:
	if names.is_empty():
		return "someone"
	if names.size() == 1:
		return str(names[0])
	if names.size() <= 3:
		return "%s and %s" % [", ".join(PackedStringArray(names.slice(0, names.size() - 1))), names[-1]]
	return "%s, %s and %d others" % [names[0], names[1], names.size() - 2]


## A chronicle entry for named deaths of one kind together.
static func chronicle_deaths(cause: String, names: Array, village: String) -> String:
	var who := list_names(names)
	var many := names.size() > 1
	var place := " of %s" % village if village != "" else ""
	match cause:
		"sacrificed":
			return "%s%s %s laid on the altar and given to the god." % [who, place, "were" if many else "was"]
		"ritual":
			return "%s%s knelt in the ring at the altar and did not get up." % [who, place]
		"hanged":
			return "%s%s %s hanged from the gibbet. The crows were grateful." % [who, place, "were" if many else "was"]
		"immured":
			return "%s%s %s walled into the god's monument, alive, for luck." % [who, place, "were" if many else "was"]
		"tormented":
			return "%s%s died in the torture pit. The crowd stayed to the end." % [who, place]
		"arena":
			return "%s%s fell in the arena. Somebody won a bet." % [who, place]
		"caught":
			return "%s%s %s caught spying and killed on the spot." % [who, place, "were" if many else "was"]
	return "%s%s died." % [who, place]


## What each cause of death is called when the chronicle counts it.
const TALLY_WORDS := {
	"plague": "The plague has taken %d.",
	"starved": "%d have starved to death.",
	"splat": "%d have been thrown, or dropped, to their deaths.",
	"bowled": "%d have been knocked flat by other people flying past.",
	"crushed": "%d have been crushed.",
	"burned": "%d have burned to death.",
	"drowned": "%d have drowned.",
	"lightning": "Lightning has struck down %d.",
	"lava": "The lava has taken %d.",
	"swallowed": "The ground has swallowed %d.",
	"trampled": "%d have been trampled.",
	"mauled": "%d have been mauled to death.",
	"bear": "Bears have eaten %d.",
	"wolves": "The wolves have taken %d.",
	"fox": "Foxes have killed %d, which is embarrassing for everyone.",
	"madness": "Madness has killed %d.",
	"cold": "%d have frozen to death.",
	"slain": "%d have been killed in fighting.",
	"slaughtered": "%d have been slaughtered.",
	"butchered": "%d have been butchered.",
	"old age": "%d have died of old age, against all expectations.",
	"ritual": "%d have been spent in the ring at the altar.",
	"sacrificed": "%d have died on the altar.",
}


## A chronicle entry as a cause of death passes [param count].
static func chronicle_tally(cause: String, count: int) -> String:
	return (TALLY_WORDS.get(cause, "%d have died of " + cause + ".") as String) % count


## A titled villager has died.
static func titled_died(full_name: String, cause: String, village: String) -> String:
	var how: String = {
		"sacrificed": "on the altar", "ritual": "in the ring at the altar", "hanged": "on the gibbet", "immured": "inside the monument",
		"tormented": "in the torture pit", "arena": "in the arena", "plague": "of the plague, after all", "starved": "of hunger",
		"splat": "from a fall, finally", "burned": "in a fire", "drowned": "in the sea", "old age": "of old age, somehow",
		"slain": "in a fight", "lightning": "under the lightning", "cold": "of the cold",
	}.get(cause, "")
	var place := " of %s" % village if village != "" else ""
	return "%s%s is dead%s. The island will remember for about a week." % [full_name, place, (" " + how) if how != "" else ""]


## The feed hears that someone has earned a title.
static func title_earned(key: String, plain_name: String, full_name: String) -> String:
	match key:
		"thrown":
			return "%s has been thrown three times and keeps getting up. They're calling them %s." % [plain_name, full_name]
		"plague":
			return "The plague went through and left %s standing. %s, they say, and stand well back." % [plain_name, full_name]
		"last":
			return "%s has buried their whole house. %s eats alone now." % [plain_name, full_name]
		"pit":
			return "%s came out of the torture pit alive. %s doesn't talk about it. Everyone else does." % [plain_name, full_name]
		"champion":
			return "%s is %s now. People get out of the way." % [plain_name, full_name]
		"dread":
			return "%s died once and won anyway. %s doesn't rot now, and the children have stopped going near the arena." % [plain_name, full_name]
		"prophet":
			return "%s will be remembered as %s, whatever happens." % [plain_name, full_name]
	return "%s is %s now." % [plain_name, full_name]


## A chronicle entry for titles earned (several of a kind together).
static func chronicle_titles(key: String, names: Array, village: String) -> String:
	var who := list_names(names)
	var place := " of %s" % village if village != "" else ""
	var title: String = Chronicle.TITLES.get(key, "")
	match key:
		"thrown":
			return "%s%s, thrown three times and still walking: %s." % [who, place, title]
		"plague":
			return "%s%s lived through the plague: %s." % [who, place, title]
		"last":
			return "%s%s buried the rest of the house: %s." % [who, place, title]
		"pit":
			return "%s%s came out of the torture pit alive: %s." % [who, place, title]
		"champion":
			return "%s%s walked out of the arena %s." % [who, place, title]
		"dread":
			return "%s%s, already dead, walked out of the arena anyway: %s." % [who, place, title]
		"prophet":
			return "%s%s was raised up as %s." % [who, place, title]
	return "%s%s: %s." % [who, place, title]


## Many dead in one village in a short time.
static func black_hour(village: String, dead: int, yours: bool) -> String:
	if yours:
		return "A black hour at home: %d of your own people dead in a minute. Nobody has said whose fault it was." % dead
	return "A black hour in %s: %d of them dead in a minute. Their god did not come." % [village, dead]


static func chronicle_converted(village: String, to_you: bool) -> String:
	if to_you:
		return "%s gave up its god and knelt to you. They took down the sun over the shrine and found it was only painted wood." % village
	return "%s was lost to the good gods." % village


static func chronicle_great(miracle: String, names: Array) -> String:
	return "The god worked %s. It cost %s, spent in the ring at the altar." % [miracle, list_names(names)]


static func chronicle_monument() -> String:
	return "The god's monument was finished: a stone hand raised over the island. Nobody could look at anything else."


static func chronicle_famine(season_name: String, village: String) -> String:
	return "Famine in %s in %s. The store stood empty." % [village, season_name]


static func chronicle_spy_home(villager_name: String, village: String) -> String:
	return "%s was found out spying in %s and sent home forgiven, which was worse." % [villager_name, village]


static func chronicle_empty() -> String:
	return "Nothing worth writing down has happened yet. Give it time."


## One line on what a building does, for the build menu (roadmap 66).
static func building_summary(kind: int) -> String:
	match kind:
		BuildingDefs.Kind.HOUSE:
			return "Beds for four. Couples make more of your people in it, noisily."
		BuildingDefs.Kind.FIELD:
			return "Grows food, if someone tends it and nobody burns it."
		BuildingDefs.Kind.TEMPLE:
			return "Your house. Worshippers kneel before it and make belief."
		BuildingDefs.Kind.ALTAR:
			return "Lay a follower on it for belief. Celebrants ring it for the great miracles."
		BuildingDefs.Kind.BARRACKS:
			return "Grown men go in idle and come out holding spears."
		BuildingDefs.Kind.NURSERY:
			return "Keeps the children out of the way, so their parents can make more."
		BuildingDefs.Kind.PEST_HOUSE:
			return "Shuts the plague-sick away until they get better or don't. Healers tend the mats there, and herbs help."
		BuildingDefs.Kind.WELL:
			return "Water for the firefighters' buckets."
		BuildingDefs.Kind.IDOL:
			return "Your likeness, roughly. The land round it rots in your name."
		BuildingDefs.Kind.CAMP:
			return "Woodcutters drop their logs here rather than walk them home."
		BuildingDefs.Kind.QUARRY:
			return "Stone out of the ground; richer on rocky hills."
		BuildingDefs.Kind.PEN:
			return "Goats to breed, eat, sacrifice and throw."
		BuildingDefs.Kind.RANGE:
			return "Trains archers, who kill from further away."
		BuildingDefs.Kind.BRAZIER:
			return "Trains torchbearers: arsonists, in your service."
		BuildingDefs.Kind.GRANARY:
			return "Fields near it yield more."
		BuildingDefs.Kind.MORGUE:
			return "Morticians sew the dead (and a goat) into Abominations."
		BuildingDefs.Kind.WATCHTOWER:
			return "An archer watches from it and beats the drum when raiders come."
		BuildingDefs.Kind.GIBBET:
			return "Hang someone from it. The village will remember."
		BuildingDefs.Kind.FISHING_HUT:
			return "Fishers bring the sea's food in here."
		BuildingDefs.Kind.SHIPYARD:
			return "Builds boats to carry your people to other islands."
		BuildingDefs.Kind.PIT:
			return "Somebody suffers in it, loudly. The village watches and works harder."
		BuildingDefs.Kind.ARENA:
			return "Two men go in. One walks out a champion."
		BuildingDefs.Kind.PRISON:
			return "Holds captives as hostages, and your own as a warning."
		BuildingDefs.Kind.MONUMENT:
			return "Your likeness in stone, raised stage by stage and paid for in lives."
		BuildingDefs.Kind.TENEMENT:
			return "Six beds a storey, stacked as high as the village will pay for. It grows while it's full."
		BuildingDefs.Kind.GRAVEYARD:
			return "Sixteen plots in rows. Gravediggers fetch the dead, and the graves keep for Open the Graves."
		BuildingDefs.Kind.LODGE:
			return "Hunters bring in rabbits, foxes, seals and wild goats. Wolves they take on three at a time."
	return ""


## The top bar's figures (ResourceIcons), a line each on hover.
const RESOURCE_TIPS := {
	&"wood": "Wood in the store. Woodcutters bring it; every building eats it.",
	&"stone": "Stone in the store. Quarriers break it off boulders and the quarry face.",
	&"food": "Food in the store. Fields, fishers, hunters and goats fill it; everyone empties it.",
	&"herbs": "Herbs the foragers have gathered. Healers spend them on the sick.",
	&"followers": "Your followers, the living ones. The undead and the shades are counted beside them.",
	&"beds": "Followers with a bed, out of the beds there are. The homeless curl up on the ground by the store.",
	&"cots": "Children in the nursery's cots, out of the cots there are.",
	&"hungry": "Followers with nothing left to eat. Three missed meals and they starve.",
	&"sick": "Followers carrying the plague. Keep them apart, or don't.",
	&"broken": "Followers whose despair has hollowed them out. They work like ghosts and burn beautifully on the altar.",
	&"fear": "How afraid of you the village is, on average. Fear makes them work faster and pray harder.",
	&"despair": "How far the village has given up, on average. A little is useful. A lot riots.",
	&"devotion": "How much the village loves you for it, on average. The devout pray harder and never riot.",
	&"hope": "Hope, the good god's gift. It softens fear. Crush it.",
	&"prophet": "Your prophet, preaching fear from pulpit to pulpit.",
	&"blood_night": "A Blood Night: the moon is red until dawn.",
	&"feast": "The village has feasted in your name. For a while its fear turns to despair only slowly.",
}
