class_name Villager
extends Grabbable
## A mortal follower. Walks the island doing their job and carries goods to
## the storehouse. The hand can pick them up, drop them onto a new job, or
## throw them; a hard landing, a deep sea or a flying boulder kills them.
##
## Walking villagers are frozen kinematic bodies moved along the terrain by
## tick(), following paths from the terrain's NavGrid. Only a thrown
## villager is handed to the physics engine.
##
## Builders fetch materials from the store (FETCHING), carry them to their
## construction site (DELIVERING), and work there once everything is in.

signal died(villager: Villager, cause: String)
## A corpse got up again (Raise the Dead).
signal risen(villager: Villager)

enum State { IDLE, TO_WORK, WORKING, TO_STORE, MOVING, FETCHING, DELIVERING, PLACING, HELD, AIRBORNE, OFFERED, RAIDING, FIREFIGHTING, BURYING, TRYST, DEAD, REPAIRING, MOURNING, RIOTING, VOLUNTEERING, SLEEPING, CEREMONY, SHELTERING, SLAUGHTERING, HAULING, DEED, TORMENTED, FIGHTING, IMPRISONED, ROUTINE }

## What an idle villager is doing for themselves (VillageLife): nothing,
## off exploring, performing a show, watching one, (children) playing, or
## sitting by their door at dusk (roadmap 80).
enum Leisure { NONE, EXPLORE, PERFORM, WATCH, PLAY, SIT }

## A moment in the day's shape (roadmap 80): a wash at the well at dawn, a
## meal by the store at midday.
## (Roadmap 72) Standing at the temple's door asking the god for something.
## (Roadmap 73) A castaway sitting dazed by their wreck, then walking up to
## the village they will join.
enum Routine { NONE, WELL, MEAL, PETITION, DAZED, ARRIVE }

## Plague: well, carrying it unknowing, sick, or recovered for good.
enum Health { WELL, INCUBATING, SICK, IMMUNE }

const ARRIVE_DISTANCE := 0.6
## How close a walker gets to a path corner before heading for the next.
const WAYPOINT_DISTANCE := 0.9
const PLACE_TIME := 0.35
## Probe directions (degrees) tried when the way ahead is water.
const STEER_ANGLES := [0.0, 35.0, -35.0, 70.0, -70.0, 105.0, -105.0]

@export var villager_name := "Nobody"

var settlement: Settlement
## Sent by a good god to talk the evil god's people round.
var missionary := false
## On the way to found a new good village (a good god's settlers): nobody
## puts them to other work until they get there or give up.
var settler := false
## Raised up as a prophet (see Prophet): they preach instead of working.
var prophet := false
var terrain: Terrain
var job := Jobs.Job.NONE
## A soldier's arms (Jobs.Arms): a spear, a bow or a torch.
var arms := Jobs.Arms.SPEAR
## A soldier still on the way to be trained (Magpie's call): they walk to
## the barracks, range or brazier unarmed and take up its arms on arrival.
var recruit := false
var state := State.IDLE
## Where this villager was told to work; they look for work around it.
var work_center := Vector3.ZERO
var work_target: Node3D = null
var carrying := ""
## Meals carried for the road, eaten wherever they are (see Settlement._feed).
var rations := 0
## The pest house where they have a mat while visibly sick, if any.
var sickbed: PestHouse
var _food_check := 0.0
var carry_amount := 0
var selected := false
var cause_of_death := ""
## Picked clean by the crabs on a beach (roadmap 78): nothing left to raise.
var picked_clean := false
## 0 just fed, 1 due a meal; starving past Balance.STARVE_AFTER_MEALS.
var hunger := 0.0
var is_child := false
## A woman, or a girl who will be one. It takes a woman and a man to make a
## child; the evil god's soldiers go for women first, and the good god's
## raiders never touch them.
var female := false
## The house they have been called home to, to make a child, and whether
## they are inside it yet (hidden, out of the hand's reach).
var tryst_house: House
var indoors := false
## Woken by Night Terrors: no sleep (and no children) until the night is over.
var sleepless := false
var _outdoor_layer := 0
## 0 calm to 1 terrified. Makes them work and pray harder.
var fear := 0.0
## 0 to 1. Builds up under lasting terror; fewer children, and at the top
## they break.
var despair := 0.0
## 0 to 1. What the good god sows: blessings, prayer at a shrine and its
## missionaries' talk. It slows despair; terror crushes it (design, "Hope").
var hope := 0.0
## Broken villagers have given up: they don't work until despair eases.
var broken := false
## On fire, and running about. The fire system decides when it ends.
var burning := false
## Seconds lived as a child.
var age := 0.0
## How old they will be when they die of old age (seconds, like age).
var lifespan := Balance.ELDER_AGE + Balance.OLD_AGE_MAX
## The names of housemates they have lost, whose graves they visit.
var bereaved: Array[String] = []
## The god's building a rioter is beating, where they stand to do it, and
## the time to their next blow.
var riot_target: Node3D = null
var _riot_spot := Vector3.INF
var _riot_blow := 0.0
## The altar a broken villager is walking to, to lie down on of their own accord.
var _volunteer_altar: Altar = null
## Chosen by the god at a feast: they climb onto the altar whether broken
## or not.
var _chosen := false
## The ceremony they are taking part in.
var _rite: Ceremony = null
## Where they kneel while mourning, and what they kneel facing.
var _mourn_at := Vector3.INF
var _mourn_focus := Vector3.ZERO
var home: House
var health := Health.WELL
## Seconds left in the current stage of an illness.
var health_time := 0.0
## Raised from the dead: works without eating, feels nothing, falls apart
## in the end.
var undead := false
## Seconds until an undead villager falls apart.
var undead_time := 0.0
## A shade of the soul host (see become_spectre): undead too, but made of
## a harvested soul, not a body. It takes [member spectre_hits] killing
## blows to undo, and nothing else harms it.
var spectral := false
var spectre_hits := 0
var _haunt := 0.0

var _dest := Vector3.ZERO
var _path := PackedVector3Array()
var _path_index := 0
var _path_dest := Vector3.INF
## The god's own people (roadmap 56): awe of what they've seen it do, and
## the devotion that awe and fear together grow. Zealots go out and do
## its kind of work unasked (Zealotry).
var awe := 0.0
var devotion := 0.0
var zealot := false
## A castaway (roadmap 73) who hasn't reached their new village yet:
## nobody mourns them, and on the altar they are worth half as much again.
var stranger := false
## Seconds left of the sting of the god's slap (roadmap 61): they work
## harder until it fades.
var smarting := 0.0
## The village they spy for, while they live among a good village in its
## cloth (roadmap 63, Spies), and how sure that village is getting (0 to 1).
var spy_for: Settlement
var suspicion := 0.0
enum Deed { NONE, CUFF, BUTCHER, ARSON, KIDNAP }
var deed := Deed.NONE
var deed_target: Node3D
var _deed_time := 0.0
## The torture pit or the arena holding them (TORMENTED, FIGHTING), if any.
var pen: Node3D
## A champion of the arena (roadmap 58): three times a soldier, and nothing
## else ever again. Blows he has shrugged off, not yet healed.
var champion := false
## A title the island gave them for what they lived through, as a key of
## Chronicle.TITLES ("" for none): see Chronicle.grant.
var title_key := ""
## Hard landings they have walked away from (three make a title).
var throws_survived := 0
var champion_wounds := 0
## Where the blow that kills them comes from, if one does: they topple
## away from it. Set just before the blow; not saved.
var struck_down_from := Vector3.INF
var _champion_heal := 0.0
## Blows taken in the arena's current bout, and whether it is running.
var bout_wounds := 0
var in_bout := false
## The pit or arena the next gentle drop puts them in.
var _send_to: Node3D
## The prison they are being marched to, if any.
var _jail: Prison
## Breaking stones in the prison yard (the prison sets it).
var labouring := false
## The boat carrying them over the sea, if any (Fleet).
var aboard: Boat
## The fishing canoe they've signed on to crew (roadmap 79), or null.
var canoe: FishingCanoe
## Roadmap 80: what a hunter is after (a rabbit, fox, seal, wolf or wild
## goat), how long they've been after it, and the throw in hand.
var quarry: Node3D
var _hunt_for := 0.0
var _throw_left := 0.0
var _thrown := false
## A forager's trip (roadmap 80): to the woods' edge (herbs) or the shore.
var _forage_woods := false
## Herbs found on the way, handed in with the basket.
var _herbs := 0
## Seconds this person has worked at each trade (roadmap 80).
var trade_time := {}
## The housemate a child is learning a trade from, and the child a
## teacher has at their side.
var apprentice_to: Villager
var pupil: Villager
## Friends and enemies (roadmap 80, Friendship), and seconds spent near
## each grown-up who isn't one yet (kept on one of each pair).
var friends: Array[Villager] = []
var enemies: Array[Villager] = []
var company := {}
## The enemy a rioter goes for before the god's building, or null.
var _grudge: Villager
## The day's shape (roadmap 80): what they've stopped for, where, beside
## what, for how much longer, and the day each was last done.
var routine := Routine.NONE
var routine_at: Node3D
var _routine_spot := Vector3.INF
var _routine_left := 0.0
var _routine_days := {}
## The mat a healer is tending, and how long is left there.
var _tend_k := -1
var _tend_left := 0.0
## Where they're waiting on the shore for a boat, or INF.
var _pickup := Vector3.INF
var _path_version := -1
var _fetch_kind := ""
## Where they are taking a load, or fetching materials from: a store, a
## woodcutter's camp or a quarry.
var _drop_at: Node3D
var _fetch_amount := 0
var _timer := 0.0
var _search_cooldown := 0.0
## What they are doing with their idleness (see VillageLife).
var leisure := Leisure.NONE
## The show or game they are in, if any.
var gathering: VillageLife.Gathering
## Seconds standing idle with no job.
var idle_for := 0.0
## Seconds before a child will play again.
var play_rest := 0.0
var _leisure_spot := Vector3.ZERO
var _leisure_phase := 0
var _leisure_timer := 0.0
var _cheer := 0.0
var _shun_cooldown := 0.0
var _wandering := false
## Hurrying home out of the rain (a kind of wandering).
var _sheltering := false
## The physics frame on which the weather last found this villager under
## heavy rain.
var rained_on_frame := -1000
## The physics frame on which the weather last found them under a downpour
## (rain at least SHELTER_INDOORS_RAIN): bad enough to stop work and go in.
var downpour_frame := -1000
var _shelter_check := 0.0
## Seconds the downpour has been over while they shelter.
var _dry_for := 0.0
var _stuck_time := 0.0
## Walking that goes nowhere (steering round a wall, jostled in a crowd):
## the closest they have come to where they are going, and for how long
## they haven't come closer.
var _progress_best := INF
var _progress_time := 0.0
var _progress_index := -1
## A routine that can't be reached or finished is given up after this long.
var _routine_deadline := 0.0
## The closest they've come to the routine's spot lately, and for how long
## they've come no closer: a path that stalls short of a well's rim (round
## its far side, or blocked) gives way to the last steps straight in.
var _routine_best := INF
var _routine_stall := 0.0
## Times in a row they looked for their work and found none.
var _work_misses := 0
## Asleep outside (no home to go to): curled up by the store.
var _sleeping_rough := false
## Hours before or after nightfall (and daybreak) they go to bed (and get
## up), so the village doesn't move as one.
var _sleep_offset := 0.0
var _rest_time := 0.0
var _landed := false
var _place_from := Vector3.ZERO
var _place_to := Vector3.ZERO
var _model: VillagerModel
var _shape_node: CollisionShape3D
var _rng := RandomNumberGenerator.new()
## The altar this villager is being laid on, or lies on.
var _altar: Altar = null
## Blown over by the wind: tumbling, but not a danger to others.
var _harmless_flight := false
## Which death this body belongs to, so an old corpse timer can't clear a
## body that has since risen.
var _corpse_id := 0
## Walled into the monument: dead, out of sight and out of reach.
var entombed := false
## Their fear just before the hand last picked them up: a sacrifice is
## judged by the terror they brought with them, not the handling.
var fear_before_hand := 0.0
var _job_before_offering := Jobs.Job.NONE
## A soldier's raid: where they were sent, who they are after, and how
## long there has been nobody left to attack.
var _raid_point := Vector3.ZERO
var _pending_raid := Vector3.INF
var _foe: Villager
## Fighting off raiders on their own village's land, rather than raiding.
var _defending := false
var _scan_timer := 0.0
var _strike_timer := 0.0
## A torchbearer's building to burn on a raid, and how long the torch has
## been held to it.
var _torch_target: Node3D
var _torch_timer := 0.0
## When the feed last told of a torching (msec), so a raid isn't a flood.
static var _torch_news_at := -1000000
static var _armed_news_at := -1000000
## Seconds of Bloodlust left: faster, deadlier, and past the good god's shields.
var frenzy_time := 0.0
var _raid_quiet := 0.0
## How long this raid has lasted, and how many it has killed.
var _raid_age := 0.0
var _raid_kills := 0
## A good raider goes home after saving this many souls or this many
## seconds away; the good god sets them when it sends a party.
var raid_quota := Balance.GOOD_RAID_KILLS
var raid_time_limit := Balance.GOOD_RAID_TIME
## The burning building they are beating at.
var fire_target: Node3D
## The body they are burying (gravediggers), or who is burying this body.
var grave_target: Villager
## The penned goat they have been sent to slaughter for the pot.
var slaughter_target: Goat
## The damaged building they are mending.
var repair_target: Node3D
## A mortician's body to fetch (a dead villager or goat), and what kind
## ("human" or "beast") it is, or is being carried in.
var haul_target: Node3D
var haul_kind := ""
## A gravedigger's body in their arms: its name, sex and whether it could
## rise, for the grave it goes in (roadmap 77).
var _haul_record := {}
## The grave a gravedigger is digging, and how long they have left at it.
var _dig_at := Vector3.ZERO
var _dig_left := 0.0
## Integrity mended since they last paid wood for it.
var _mended := 0.0
var burier: Villager
## Seconds since they died.
var dead_for := 0.0
var _at_fire := false
## Metres walked since their last footstep wore the ground.
var _stride := 0.0
## Firefighting: off for water, filling the bucket, running back with it,
## throwing it, or (with no water in reach) beating at the flames.
enum FirePhase { TO_WATER, FILLING, TO_FIRE, THROWING, BEATING }
var _fire_phase := FirePhase.BEATING
## Where they draw water for the fire they are fighting.
var _water_at := Vector3.INF
## The village a raid was sent against, if the raid point was in one.
var _raid_target: Settlement
## A sister village they march to defend (roadmap 75), or null.
var relieving: Settlement
## A sister village's store they are carrying their load to (a porter,
## roadmap 75), or null.
var deliver_to: Node3D
## Seconds since the hand last let go of them.
var _since_handled := INF
var _work_noise := 0.0
var _scream_in := 0.0
## The scream of a long fall, cut off by the landing.
var _fall_voice: Array = []
var _replan_wait := -1.0
var _center_before_offering := Vector3.ZERO


func _ready() -> void:
	idle_when_still = false  # Villagers walk by script, frozen or not.
	super()
	add_to_group("villagers")
	add_to_group("flammable")
	collision_layer = VILLAGER_LAYER
	collision_mask = 0  # Walking villagers don't push anything around.
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	mass = 70.0
	hold_offset = 1.7
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	_shape_node = CollisionShape3D.new()
	_shape_node.shape = capsule
	_shape_node.position.y = 0.9
	add_child(_shape_node)
	_model = VillagerModel.new()
	add_child(_model)
	_show_job()
	refresh_look()
	_rng.seed = hash(villager_name) ^ get_instance_id()
	_timer = _rng.randf_range(0.0, 2.0)
	hunger = _rng.randf_range(0.0, 0.5)
	if not undead:
		rations = _rng.randi_range(1, Balance.RATION_MEALS)  # Nobody arrives empty-handed.
	_food_check = _rng.randf() * Balance.FOOD_CHECK_INTERVAL
	_sleep_offset = _rng.randf_range(-Balance.SLEEP_STAGGER, Balance.SLEEP_STAGGER)
	if is_child:
		_apply_size()


func is_alive() -> bool:
	return state != State.DEAD


## Whether they are at their job's site, working (or praying) now.
func is_working() -> bool:
	return state == State.WORKING


## Dresses them for their village: a good god's people wear bleached cloth.
func refresh_look() -> void:
	if _model:
		_model.set_bleached(settlement != null and settlement.good and not undead)
		_model.set_woman(is_woman())
		_model.set_elder(is_elder() and not undead)


## Old: slower, stooped, past having children.
func is_elder() -> bool:
	return not is_child and age >= Balance.ELDER_AGE


## A grown woman.
func is_woman() -> bool:
	return female and not is_child


# --- Sleep --------------------------------------------------------------------

## Whether it's their bedtime: night has fallen (give or take their own
## habits) and nothing keeps them up. The undead and soldiers on watch
## don't sleep, nor do missionaries, the burning, the bedridden sick, the
## frenzied or anyone in the god's hand.
func wants_sleep() -> bool:
	var sky := DayNight.current
	if sky == null or not sky.is_night(_sleep_offset):
		sleepless = false  # The night that frightened them is over.
		return false
	if sleepless:
		return false
	if not is_alive() or undead or is_preacher() or burning or is_held or _bedridden() or is_frenzied():
		return false
	return job != Jobs.Job.SOLDIER


## Woken screaming by Night Terrors cast at [param point]: out of bed and
## out of doors, more afraid, and no sleep or children for the rest of the
## night. The good god's people lose hope too.
func terrorise(point: Vector3) -> void:
	if not is_alive():
		return
	sleepless = true
	wake()
	add_fear(Balance.TERROR_FEAR)
	if settlement and settlement.good:
		add_hope(-Balance.TERROR_HOPE)
	flee_from(point)


func is_asleep() -> bool:
	return state == State.SLEEPING and is_alive() and (indoors or _sleeping_rough)


## Off to bed: home, or, with no home (or a burning one), to curl up by
## the store.
func _go_to_bed() -> void:
	_end_routine()
	_release_site()
	_wandering = false
	if _sleeping_rough:
		_rouse()
	state = State.SLEEPING
	_dest = _bed_spot()


func _home_to_sleep_in() -> bool:
	return has_home() and home.has_roof() and not (FireSystem.current != null and FireSystem.current.is_burning(home))


func _bed_spot() -> Vector3:
	if _home_to_sleep_in():
		return home.door_point()
	var store: Node3D = settlement.store_for(global_position) if settlement else null
	if store and store.has_method("deposit_point"):
		var p: Vector3 = store.deposit_point(global_position)
		return p + Vector3(_rng.randf_range(-2.5, 2.5), 0.0, _rng.randf_range(-2.5, 2.5))
	return global_position


func _tick_sleeping(delta: float) -> void:
	if not wants_sleep() or (indoors and not _home_to_sleep_in()):
		wake()
		return
	if indoors or _sleeping_rough:
		return
	if _flat(global_position, _dest) < 1.0 or _walk(delta, Balance.WALK_SPEED):
		if _home_to_sleep_in() and _flat(global_position, home.door_point()) < 2.5:
			_go_inside()
		else:
			_sleeping_rough = true
			_model.set_sleeping(true)


## Up and about again (morning, a burning home, or a fire to fight).
func wake() -> void:
	_rouse()
	if state == State.SLEEPING and is_alive():
		state = State.IDLE
		_timer = _rng.randf_range(0.5, 3.0)
		_next_task()


func _rouse() -> void:
	_come_out()
	if _sleeping_rough:
		_sleeping_rough = false
		_model.set_sleeping(false)


# --- Making children -------------------------------------------------------

## Whether they can be called home to make a child: a healthy, living adult
## at home or at work, not busy with anything that can't wait.
func can_tryst() -> bool:
	if not is_alive() or is_child or undead or is_held or is_preacher() or broken or is_elder():
		return false
	if health == Health.SICK or burning or carrying != "" or sleepless:
		return false
	if indoors:
		return state in [State.SLEEPING, State.SHELTERING]  # At home already: no walk needed.
	return state in [State.IDLE, State.TO_WORK, State.WORKING]


## Drops what they are doing and heads home to [param house].
func go_tryst(house: House) -> void:
	if _sleeping_rough:
		_rouse()
	_release_site()
	_wandering = false
	tryst_house = house
	_dest = house.door_point()
	state = State.TRYST


func _tick_tryst(delta: float) -> void:
	if tryst_house == null or not is_instance_valid(tryst_house) or tryst_house.is_queued_for_deletion():
		leave_house()  # The house is gone, whether or not they were in it.
		return
	if indoors:
		return
	_dest = tryst_house.door_point()
	if _flat(global_position, _dest) < 1.0 or _walk(delta, Balance.WALK_SPEED):
		_go_inside()


func _go_inside() -> void:
	indoors = true
	visible = false
	_outdoor_layer = collision_layer
	collision_layer = 0
	remove_from_group("flammable")
	if selected:
		set_selected(false)


## Out of the house again (or off the way there), back to what they were
## doing.
func leave_house() -> void:
	_come_out()
	tryst_house = null
	if state == State.TRYST and is_alive():
		state = State.IDLE
		_next_task()


func _come_out() -> void:
	if not indoors:
		return
	indoors = false
	visible = true
	collision_layer = _outdoor_layer
	if is_alive():
		add_to_group("flammable")


func can_grab() -> bool:
	if is_held or state == State.PLACING:
		return false
	# Another god's people are out of the hand's reach beyond your influence.
	var player := Settlement.player
	if settlement and player and settlement != player and is_instance_valid(player):
		return player.in_influence(global_position)
	return true


func has_home() -> bool:
	return home != null and is_instance_valid(home) and not home.is_queued_for_deletion()


## Look for work now rather than after the usual pause (new work appeared).
func poke() -> void:
	if state == State.IDLE and job != Jobs.Job.NONE:
		_search_cooldown = 0.0


func add_fear(amount: float) -> void:
	if not is_alive() or undead:
		return
	if champion and amount > 0.0:
		amount *= Balance.CHAMPION_NERVE  # It takes a lot to frighten him now.
	var before := fear
	fear = clampf(fear + amount, 0.0, 1.0)
	if fear > before:
		hope = maxf(hope - (fear - before) * Balance.HOPE_FEAR_CUT, 0.0)
		if serves_the_god():
			awe = minf(awe + (fear - before) * Balance.AWE_FROM_FEAR, 1.0)
	if amount >= 0.05:
		_model.flinch()


## Lifts (or with a negative [param amount], crushes) their hope.
func add_hope(amount: float) -> void:
	if not is_alive() or undead:
		return
	if amount > 0.0 and (serves_the_god() or spy_for != null):
		amount *= 1.0 - devotion * Balance.DEVOTION_HOPE_SHIELD  # The devout don't listen.
	hope = clampf(hope + amount, 0.0, 1.0)


## Whether they belong to the evil god (a village of yours, or one won over).
func serves_the_god() -> bool:
	return settlement != null and (not settlement.good or settlement.is_converted)


## Devout enough never to riot or run.
func is_devout() -> bool:
	return devotion >= Balance.DEVOUT


func set_broken(on: bool) -> void:
	broken = on
	if on and is_alive() and _is_on_foot():
		# Down tools; whatever they carry goes back to the store first.
		_release_site()
		_next_task()


## Becomes an adult: full size, and able to take a job.
func grow_up() -> void:
	if not is_child:
		return
	is_child = false
	_apply_size()
	refresh_look()
	# Grown at a parent's side: they take up the trade they learned.
	var teacher := apprentice_to
	end_apprenticeship()
	if _can_teach(teacher):
		set_job(teacher.job, teacher.work_center, teacher.work_target)
		if settlement:
			settlement.say(Quips.learned_trade(villager_name, Jobs.job_name(job).to_lower(), teacher.villager_name))


## Children are smaller. Physics bodies can't be scaled, so the model and
## the collision shape are scaled instead.
func _apply_size() -> void:
	var s := Balance.CHILD_SCALE if is_child else 1.0
	_model.scale = Vector3.ONE * s
	_shape_node.scale = Vector3.ONE * s
	_shape_node.position.y = 0.9 * s
	hold_offset = 1.7 * s


## Gives this villager a job to do around [param center], optionally at a
## particular [param site].
func set_job(new_job: Jobs.Job, center: Vector3, site: Node3D = null) -> void:
	if not is_alive():
		return
	if is_child and new_job != Jobs.Job.NONE and not (new_job == Jobs.Job.FORAGER and old_enough_to_forage()):
		return  # Too small to work. They can still be told where to go.
	if undead and new_job in [Jobs.Job.WORSHIPPER, Jobs.Job.CELEBRANT]:
		return  # Nothing left in them to pray with.
	if _model and _model.work_animation in [&"adze", &"forage", &"tend", &"dig", &"pray"]:
		_model.work_animation = &"work"  # Each of these trades sets its own clip again.
	if not Jobs.can_take(self, new_job):
		return  # No woman carries a spear, on either side.
	_release_site()
	_jail = null  # Given other work: the march to the prison is off.
	if new_job != Jobs.Job.HUNTER:
		quarry = null
	var was_armed := job == Jobs.Job.SOLDIER and not recruit
	var old_arms := arms
	if new_job != job and trade_time.has(job):
		trade_time[job] = float(trade_time[job]) * Balance.MASTER_KEEP  # Out of practice.
	job = new_job
	work_center = center
	_work_misses = 0
	if new_job != Jobs.Job.SOLDIER or champion:
		arms = Jobs.Arms.SPEAR  # A champion fights with what he won with.
		recruit = false
	elif site and Jobs.arms_at(site) >= 0:
		arms = Jobs.arms_at(site) as Jobs.Arms
		# New to these arms: they walk there and are handed them on arrival.
		recruit = not (was_armed and old_arms == arms)
	_show_job()
	if site and Jobs.can_work(site, self):
		_claim(site)
	_search_cooldown = 0.0
	if _is_on_foot():
		_next_task()


## Walk to [param point] and wait there.
func order_move(point: Vector3) -> void:
	if not is_alive():
		return
	_jail = null
	_release_site()
	if not champion:  # A champion goes where he's sent, and stays a soldier.
		job = Jobs.Job.NONE
		recruit = false
	work_center = point
	if _model:
		_model.set_job(job)
	if _is_on_foot() and carrying == "":
		_dest = point
		state = State.MOVING


## Their look (for things worn over it, like a prophet's regalia).
func model() -> VillagerModel:
	return _model


## Out preaching for a god (a missionary or a prophet): they keep going
## through the night, the rain and other people's troubles.
func is_preacher() -> bool:
	return missionary or prophet


## Whether they are doing nothing the god could use: a grown, living,
## jobless follower on their feet and out of doors (the idle button).
func is_idle_follower() -> bool:
	if not is_alive() or is_child or is_held or indoors or prophet or job != Jobs.Job.NONE:
		return false
	return state == State.IDLE or state == State.MOVING


func set_selected(on: bool) -> void:
	selected = on and is_alive()
	if _model:
		_model.set_selected(selected)


## What they do, by name: their job, or for a soldier what they fight
## with ("Archer").
func trade_name() -> String:
	if champion:
		return "Dread champion" if is_dread() else "Champion"
	var trade: String = Jobs.ARMS_NAMES[arms] if job == Jobs.Job.SOLDIER else Jobs.job_name(job)
	return "Master " + trade.to_lower() if is_master() else trade


## Worked their trade long enough to be a master of it (roadmap 80).
func is_master() -> bool:
	return job != Jobs.Job.NONE and not is_child and float(trade_time.get(job, 0.0)) >= Balance.MASTER_TIME


## A child goes to work beside [param teacher] to learn their trade.
func apprentice_with(teacher: Villager) -> void:
	if teacher == null or not is_child:
		return
	end_apprenticeship()
	apprentice_to = teacher
	teacher.pupil = self
	end_leisure()
	set_job(Jobs.Job.NONE, teacher.global_position)


func end_apprenticeship() -> void:
	if apprentice_to and is_instance_valid(apprentice_to) and apprentice_to.pupil == self:
		apprentice_to.pupil = null
	apprentice_to = null
	if _model:
		_model.working = false


## Whether [param teacher] still has a trade to teach and is about it.
func _can_teach(teacher: Villager) -> bool:
	return teacher != null and is_instance_valid(teacher) and teacher.is_alive() and not teacher.is_child \
		and teacher.job in Jobs.TAUGHT and teacher.settlement == settlement and not teacher.undead


## Learning at a teacher's side: keeps close while they walk, and works
## beside them while they work. Lapses when they have no trade to teach.
func _tick_apprentice(delta: float) -> void:
	if not _can_teach(apprentice_to):
		end_apprenticeship()
		return
	var teacher := apprentice_to
	var gap := _flat(global_position, teacher.global_position)
	if teacher.indoors or teacher.state == State.SLEEPING:
		_model.working = false
		return  # Waits about until they come out.
	if gap > 2.2:
		_model.working = false
		var behind := teacher.global_position + (global_position - teacher.global_position).normalized() * 0.9
		_dest = behind
		_walk(delta, Balance.WALK_SPEED * 1.1)
		return
	_face(teacher.global_position)
	var busy := teacher.state == State.WORKING
	if busy:
		_model.work_animation = teacher.model().work_animation
	_model.working = busy


## Takes up [param new_arms] as a soldier where they stand (the good god
## handing out bows).
func arm_with(new_arms: Jobs.Arms) -> void:
	arms = new_arms
	recruit = false
	_show_job()


## Whether they are a soldier with arms in hand (not a recruit on the way).
func is_armed_soldier() -> bool:
	return job == Jobs.Job.SOLDIER and not recruit


## Whether they stand against a bear or a wolf and spear it rather than
## run: an armed soldier, or a hunter (roadmap 80).
func stands_and_fights() -> bool:
	return is_armed_soldier() or (job == Jobs.Job.HUNTER and not is_child and carrying == "")


# --- Hunting (roadmap 80) -------------------------------------------------

## Whether they are a hunter creeping up on something, or throwing at it:
## the wild notice them only at half the distance.
func is_stalking() -> bool:
	return job == Jobs.Job.HUNTER and state == State.WORKING and quarry != null and (_throw_left > 0.0 or (_model != null and _model.sneaking))


## What the load over their head looks like: a hunter's food is a kill
## slung across the shoulders.
func _carry_look() -> String:
	if carrying == "food" and job == Jobs.Job.HUNTER:
		return "carcass"
	if carrying == "food" and job == Jobs.Job.FORAGER:
		return "basket"
	return carrying


## Whether this trade works open ground rather than a building: the shore,
## the woods' edge.
func _works_open_ground() -> bool:
	return job == Jobs.Job.FISHER or job == Jobs.Job.FORAGER


## A child three-quarters grown may forage (roadmap 80).
func old_enough_to_forage() -> bool:
	return not is_child or age >= Balance.CHILD_GROWTH_TIME * Balance.FORAGE_CHILD_GROWTH


## Somewhere to forage near the work centre: a crab beach or the shore
## (crabs and shellfish), or the edge of the trees (roots, berries and
## herbs), each about half the time. INF if there is nowhere.
func _forage_spot() -> Vector3:
	var around := work_center + Vector3(_rng.randf_range(-15, 15), 0.0, _rng.randf_range(-15, 15))
	var shore := Vector3.INF
	var beach: Node3D = null
	for node in get_tree().get_nodes_in_group("crab_beaches"):
		var b := node as Node3D
		if b and _flat(b.global_position, work_center) <= Balance.FORAGE_RANGE and (beach == null or _flat(b.global_position, work_center) < _flat(beach.global_position, work_center)):
			beach = b
	if beach:
		var a := _rng.randf() * TAU
		shore = beach.global_position + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(0.0, Balance.CRAB_BEACH_RADIUS * 0.6)
		if terrain and terrain.height_at(shore.x, shore.z) <= 0.1:
			shore = terrain.nearest_shore(shore, Balance.CRAB_BEACH_RADIUS)
	elif terrain:
		shore = terrain.nearest_shore(around, Balance.FORAGE_RANGE)
		if shore != Vector3.INF and _flat(shore, work_center) > Balance.FORAGE_RANGE:
			shore = Vector3.INF
	var edge := Vector3.INF
	var best := Balance.FORAGE_RANGE
	for node in get_tree().get_nodes_in_group("trees"):
		var tree_node := node as Node3D
		if tree_node == null or (tree_node.has_method("is_grown") and not tree_node.call("is_grown")):
			continue
		var d := _flat(tree_node.global_position, around)
		if d < best:
			best = d
			var out := Vector2(work_center.x - tree_node.global_position.x, work_center.z - tree_node.global_position.z)
			out = out.normalized() * 2.5 if out.length() > 0.01 else Vector2(2.5, 0.0)
			edge = tree_node.global_position + Vector3(out.x, 0.0, out.y)
	if shore == Vector3.INF and edge == Vector3.INF:
		return Vector3.INF
	_forage_woods = shore == Vector3.INF or (edge != Vector3.INF and _rng.randf() < 0.5)
	var spot := edge if _forage_woods else shore
	if terrain:
		spot.y = terrain.height_at(spot.x, spot.z)
	return spot


## A healer at the pest house: kneels by each mat in turn and tends whoever
## lies there; with nobody sick, waits by the gate.
func _tick_healer(delta: float) -> void:
	var house := work_target as PestHouse
	if house == null:
		return
	if house.patient_at(_tend_k) == null:
		_tend_k = house.next_patient(_tend_k)
		_tend_left = Balance.TEND_TIME
	if _tend_k < 0:
		_model.working = false
		_face(house.global_position)
		return
	var spot := house.tend_point(_tend_k)
	if _flat(global_position, spot) > 0.6:
		_model.working = false
		_dest = spot
		_walk(delta, Balance.WALK_SPEED)
		return
	_face(house.bed_point(_tend_k))
	_model.work_animation = _model.clip_or(&"tend", &"pray")  # WI-83.
	_model.working = true
	_tend_left -= delta * _work_rate()
	if _tend_left <= 0.0:
		_tend_k = house.next_patient(_tend_k)
		_tend_left = Balance.TEND_TIME


## A hunter out from the lodge: finds something to hunt, walks out to it,
## creeps the last stretch, throws, and carries the kill back.
func _tick_hunter(delta: float) -> void:
	var lodge := work_target as HuntingLodge
	if lodge == null:
		return
	_model.working = false
	if quarry != null and not is_instance_valid(quarry):
		quarry = null
	if quarry and HuntingLodge.is_kill(quarry):
		if _flat(global_position, quarry.global_position) > 1.6:
			_dest = quarry.global_position
			_walk(delta, Balance.WALK_SPEED)
			return
		_take_kill(lodge)
		return
	if quarry != null and (not HuntingLodge.is_quarry(quarry) or _hunt_for > Balance.HUNT_GIVE_UP or _flat(global_position, quarry.global_position) > Balance.HUNT_LOSE_RANGE):
		quarry = null  # Lost it: back to the lodge, and look again.
		_search_cooldown = Balance.HUNT_LOOK_EVERY
	if quarry == null:
		_throw_left = 0.0
		_search_cooldown -= delta
		if _search_cooldown <= 0.0:
			_search_cooldown = Balance.HUNT_LOOK_EVERY
			quarry = lodge.quarry_for(self)
			_hunt_for = 0.0
		if quarry == null:
			if _flat(global_position, lodge.global_position) > lodge.footprint_radius() + 3.0:
				_dest = lodge.deposit_point(global_position)
				_walk(delta, Balance.WALK_SPEED)
			else:
				_face(lodge.global_position)
			return
	_hunt_for += delta
	if _throw_left > 0.0:
		_face(quarry.global_position)
		_throw_left -= delta
		if not _thrown and _throw_left <= Balance.HUNT_THROW_TIME * 0.5:
			_thrown = true
			_loose_spear()
		return
	var gap := _flat(global_position, quarry.global_position)
	if gap <= Balance.HUNT_THROW_RANGE:
		_face(quarry.global_position)
		_throw_left = Balance.HUNT_THROW_TIME
		_thrown = false
		_model.strike(&"throw_spear")
		Sound.play(&"spear_throw", global_position, -4.0)
		return
	var speed := Balance.WALK_SPEED
	if gap < Balance.HUNT_STALK_FROM:
		speed = Balance.HUNT_SNEAK_SPEED
		_model.sneaking = true
		_model.sneak_pace = VillagerModel.SNEAK_PACE * Balance.HUNT_SNEAK_SPEED / 1.2
	if _flat(_dest, quarry.global_position) > 2.0:
		_dest = quarry.global_position
	_walk(delta, speed)


## The spear leaves the hand: it strikes home, or the quarry bolts.
func _loose_spear() -> void:
	if not HuntingLodge.is_quarry(quarry):
		return
	if _rng.randf() < Balance.HUNT_HIT:
		if quarry is Critter:
			(quarry as Critter).take_hit("speared", self)
		elif quarry is Goat:
			(quarry as Goat).die("speared")
	elif quarry is Critter:
		var c := quarry as Critter
		if c.kind == Critter.Kind.WOLF:
			c.prey = self  # A wolf that has been missed comes for the thrower.
			c.state = Critter.State.HUNT
		else:
			c.bolt(global_position)
	elif quarry is Goat:
		(quarry as Goat).flee_from(global_position)


## Picks up [param quarry], dead, and carries it home to [param lodge].
func _take_kill(lodge: HuntingLodge) -> void:
	var food := HuntingLodge.food_of(quarry)
	var size := HuntingLodge.carcass_size(quarry)
	quarry.queue_free()  # Slung over the shoulders; nothing is left lying.
	quarry = null
	_throw_left = 0.0
	carrying = "food"
	carry_amount = food
	_model.set_carry(_carry_look())
	_model.set_carcass_size(size)
	_drop_at = lodge
	_dest = lodge.deposit_point(global_position)
	state = State.TO_STORE


## Makes them a recruit still on the way (or, with false, armed).
func set_recruit(on: bool) -> void:
	recruit = on and job == Jobs.Job.SOLDIER
	_show_job()


## A recruit reaching the training ground is handed its arms.
func _take_up_arms() -> void:
	recruit = false
	_show_job()
	Sound.play(&"place", global_position)
	var now := Time.get_ticks_msec()
	if settlement == Settlement.player and now - _armed_news_at > Balance.ARMED_NEWS_GAP * 1000.0:
		_armed_news_at = now
		Events.say(Quips.armed(villager_name, arms))


## Their look follows their trade; a recruit doesn't carry arms yet and still
## wears the old colours.
func _show_job() -> void:
	if _model == null:
		return
	_model.set_arms(arms)
	_model.set_job(Jobs.Job.NONE if recruit else job)


## How fast to walk to or from work, as a share of the usual: slower when
## a friend is walking the same way a little behind (roadmap 80).
func _pace() -> float:
	for f in friends:
		if not is_instance_valid(f) or not f.is_alive() or f.state not in [State.TO_WORK, State.TO_STORE]:
			continue
		if _flat(f._dest, _dest) > Balance.FRIEND_SAME_WAY:
			continue
		var gap := _flat(f.global_position, global_position)
		if gap < Balance.FRIEND_WALK_GAP or gap > Balance.FRIEND_WALK_REACH:
			continue
		if _flat(global_position, _dest) < _flat(f.global_position, f._dest):
			return Balance.FRIEND_WAIT_PACE  # Ahead: wait for them.
	return 1.0


## A friend walking beside [param v] on the way to or from work, or null.
func walking_friend() -> Villager:
	if state not in [State.TO_WORK, State.TO_STORE]:
		return null
	for f in friends:
		if is_instance_valid(f) and f.is_alive() and f.state in [State.TO_WORK, State.TO_STORE] \
				and _flat(f.global_position, global_position) <= Balance.FRIEND_WALK_REACH:
			return f
	return null


func describe() -> String:
	if not is_alive():
		return "%s (dead)" % Chronicle.full_name(self)
	var role := "child" if is_child else trade_name().to_lower()
	if is_child and apprentice_to and is_instance_valid(apprentice_to):
		role = "child, learning to be a %s from %s" % [Jobs.job_name(apprentice_to.job).to_lower(), apprentice_to.villager_name]
	var text := "%s, %s" % [Chronicle.full_name(self), role]
	if spectral:
		text = "%s (a shade, %d min left), %s" % [villager_name, ceili(undead_time / 60.0), role]
	elif is_dread():
		text = "%s (undead, bound by the arena), %s" % [Chronicle.full_name(self), role]
	elif undead:
		text = "%s (undead, %d min left), %s" % [villager_name, ceili(undead_time / 60.0), role]
	if health == Health.SICK:
		text += ", sick"
	if state == State.OFFERED:
		text += ", on the altar"
	elif state == State.TORMENTED:
		text += ", in the pit"
	elif state == State.FIGHTING:
		text += ", fighting in the arena" if in_bout else ", waiting in the arena"
	elif state == State.IMPRISONED:
		text += ", in prison"
	elif champion and champion_wounds > 0:
		text += ", wounded"
	elif state == State.SLEEPING:
		text += ", asleep" if indoors or _sleeping_rough else ", off to bed"
	elif state == State.SHELTERING:
		text += ", in out of the rain" if indoors else ", running in out of the rain"
	elif state == State.ROUTINE:
		text += {Routine.WELL: ", at the well", Routine.MEAL: ", at the midday meal", Routine.PETITION: ", asking the god for something", Routine.DAZED: ", washed up and dazed", Routine.ARRIVE: ", a stranger looking for somewhere to live"}.get(routine, "")
	elif leisure == Leisure.SIT:
		text += ", sitting by the door"
	if missionary:
		text += ", a missionary"
	if spy_for:
		text += ", your spy (%s)" % Quips.suspicion_word(suspicion)
	if prophet:
		text += ", a prophet"
	if settlement and settlement.good:
		text += ", of %s" % settlement.village_name
	if carrying != "":
		text += ", carrying %d %s" % [carry_amount, carrying]
	if broken:
		text += ", broken"
	elif fear >= 0.6:
		text += ", terrified"
	elif fear >= 0.3:
		text += ", nervous"
	if hunger >= 1.0:
		text += ", starving" if hunger >= Balance.STARVE_AFTER_MEALS - 1.0 else ", hungry"
	elif not undead and rations == 0:
		text += ", out of food"
	if not has_home():
		text += ", homeless"
	var friend := _first_living(friends)
	if friend:
		text += ", friends with %s" % friend.villager_name
	var enemy := _first_living(enemies)
	if enemy:
		text += ", at odds with %s" % enemy.villager_name
	return text


static func _first_living(people: Array[Villager]) -> Villager:
	for v in people:
		if is_instance_valid(v) and v.is_alive():
			return v
	return null


## How a shade can be undone: blows, coming apart, the sea.
const SPECTRE_ENDS: Array[String] = ["slain", "saved", "decayed", "drowned"]


func die(cause: String) -> void:
	if not is_alive():
		return
	if spectral:
		if cause in SPECTRE_ENDS:
			_dissolve(cause)
		return  # Fire, falls, plague and hunger pass through a shade.
	_death_noise(cause)
	_come_out()  # Nobody dies unseen.
	tryst_house = null
	_leave_sickbed()
	_release_site()
	# Dead in the pit: the body is dragged out onto the rim, or it would lie
	# under the ground there and fall through the world.
	var in_pit := state == State.TORMENTED and pen != null and is_instance_valid(pen) and not is_held
	if in_pit:
		global_position = pen.call("release_point", self)
	pen = null
	in_bout = false
	state = State.DEAD
	cause_of_death = cause
	_altar = null
	if burning and FireSystem.current:
		FireSystem.current.extinguish(self)
	burning = false
	remove_from_group("flammable")
	# A quiet death frightens less; a plague death is known for the god's work.
	Events.terrify(global_position, Balance.FEAR_OF_DEATH * (0.4 if cause in ["starved", "old age", "cold"] else 1.0), Balance.WITNESS_RADIUS, cause in ["plague", "cold"])
	carrying = ""
	carry_amount = 0
	remove_from_group("villagers")
	add_to_group("corpses")
	set_selected(false)
	_model.set_dead()
	if cause in ["burned", "lightning"]:
		_model.set_charred()
	if not is_held:
		# Topple over and let physics settle the body.
		if freeze:
			if struck_down_from != Vector3.INF:
				_face(struck_down_from)  # So they go over backwards, away from it.
			rotation.x = PI * 0.5
			global_position += Vector3.UP * 0.4
			_model.fall()
		freeze = false
		sleeping = false
		collision_mask = RESTING_MASK
	struck_down_from = Vector3.INF
	if health == Health.SICK and not cause in ["burned", "lightning"] and Pestilence.current:
		Pestilence.current.add_corpse(self)  # However they died, the plague is in them.
	_corpse_id += 1
	dead_for = 0.0
	burier = null
	# The risen dead crumble soon after they fall, however they fall.
	var lifetime := 8.0 if cause == "decayed" or undead else Balance.CORPSE_LIFETIME
	get_tree().create_timer(lifetime, false).timeout.connect(_on_corpse_expired.bind(_corpse_id))
	if Souls.current:
		Souls.current.release(self, cause)
	died.emit(self, cause)


## A shade of the soul host. A soul the god banked, given back a body for
## [param lifetime] seconds as a soldier: undead (no food, sleep, fear or
## prayer), sexless, floating, frightening, and hard to kill.
func become_spectre(lifetime: float) -> void:
	if not is_alive():
		return
	_become_undead(lifetime)
	spectral = true
	spectre_hits = Balance.SPECTRE_HITS
	female = false
	_haunt = _rng.randf_range(0.0, Balance.SPECTRE_DREAD_EVERY)
	remove_from_group("flammable")
	set_job(Jobs.Job.SOLDIER, global_position)
	_model.set_woman(false)
	_model.set_spectral()


## A shade's dread: everyone near it is frightened, now and then. Called
## by the village every tick.
func haunt(delta: float) -> void:
	if not spectral or is_held or not is_alive():
		return
	_model.set_fade(undead_time / Balance.SPECTRE_FADE_TIME)
	_haunt -= delta
	if _haunt > 0.0:
		return
	_haunt += Balance.SPECTRE_DREAD_EVERY
	Events.terrify(global_position, Balance.SPECTRE_DREAD, Balance.SPECTRE_DREAD_RADIUS)


## A blow at a shade: it holds together for its first few. Returns true if
## the blow is spent on it.
func shrug_off_blow(from := Vector3.INF) -> bool:
	if champion and champion_wounds < (Balance.DREAD_TOUGHNESS if is_dread() else Balance.CHAMPION_TOUGHNESS) - 1:
		champion_wounds += 1
		_champion_heal = Balance.CHAMPION_HEAL
		if from == Vector3.INF:
			_model.flinch()
		else:
			_model.hit(from, 1.3)  # Rocked by it, and still standing.
		return true  # It takes more than one to bring a champion down.
	if not spectral or spectre_hits <= 1:
		return false
	spectre_hits -= 1
	_model.flare()
	return true


## A shade comes apart: a puff of cold mist, and nothing left to bury.
func _dissolve(cause: String) -> void:
	var at := global_position + Vector3.UP * 1.0
	_release_site()
	state = State.DEAD
	cause_of_death = cause
	carrying = ""
	set_selected(false)
	remove_from_group("villagers")
	if is_inside_tree():
		Effects.banish(get_parent(), at)
	died.emit(self, cause)
	queue_free()


# --- Fire and force -----------------------------------------------------

## Flung by a blast: off their feet and into the air, like a throw.
## A [param harmless] knock (a gust of wind) doesn't bowl over anyone they
## tumble into.
func knock(velocity: Vector3, harmless := false) -> void:
	if not is_alive() or is_held:
		return
	_release_site()
	_wandering = false
	_jail = null
	# Blown out of the house (or out of bed), and out of any show or game.
	_rouse()
	tryst_house = null
	end_leisure()
	pen = null  # Blown out of the pit or the ring.
	in_bout = false
	release(velocity)
	_harmless_flight = harmless


func flammability() -> float:
	if not is_alive() or is_held or terrain == null or spectral:
		return 0.0
	var p := global_position
	if terrain.height_at(p.x, p.z) < 0.2 or terrain.is_near_water(p.x, p.z, 4.0):
		return 0.0  # In the sea or close enough to jump in: the same test that puts them out.
	if is_fighting_fire():
		return Balance.VILLAGER_FLAMMABILITY * Balance.FIREFIGHTER_CARE  # Wary, and wet.
	return Balance.VILLAGER_FLAMMABILITY


func burn_duration() -> float:
	return Balance.VILLAGER_BURN_TIME


func fire_extent() -> Vector3:
	return Vector3(0.8, 1.9, 0.8) * (Balance.CHILD_SCALE if is_child else 1.0)


func on_ignite() -> void:
	burning = true
	_jail = null  # Nobody marches a burning man to prison.
	_release_site()
	carrying = ""  # Whatever they had, they drop.
	carry_amount = 0
	_model.set_carry("")
	if _is_on_foot():
		state = State.MOVING
	add_fear(0.6)
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS * 0.6)
	if is_alive():
		say(&"scream", 2.0)
		_scream_in = _rng.randf_range(1.6, 2.8)
	_panic_target()


func on_extinguish() -> void:
	burning = false
	if is_alive() and _is_on_foot():
		_next_task()


func burn_out() -> void:
	burning = false
	die("burned")


## Burning: run, towards the sea if it's close enough to matter.
func _tick_burning(delta: float) -> void:
	var p := global_position
	if terrain.height_at(p.x, p.z) < 0.2 or terrain.is_near_water(p.x, p.z, 4.0):
		# Made it to the water's edge and threw themselves in.
		if FireSystem.current:
			FireSystem.current.extinguish(self)
		burning = false
		return
	if _walk(delta, Balance.WALK_SPEED * Balance.PANIC_SPEED):
		_panic_target()


func _panic_target() -> void:
	var shore := terrain.nearest_shore(global_position, 40.0) if terrain else Vector3.INF
	# Water close by is obvious; further off, panic often wins.
	var close := shore != Vector3.INF and global_position.distance_to(shore) < 15.0
	if close or (shore != Vector3.INF and _rng.randf() < 0.7):
		_dest = shore
	else:
		var a := _rng.randf() * TAU
		_dest = global_position + Vector3(cos(a), 0.0, sin(a)) * 10.0


# --- Plague and undeath -------------------------------------------------

## A death's sound, by how it happened. Some deaths bring their own (the
## altar, the miracles); some are quiet.
func _death_noise(cause: String) -> void:
	Sound.stop(_fall_voice)
	match cause:
		"splat", "bowled", "crushed":
			Sound.play(&"splat", global_position)
		"burned":
			say(&"scream", 3.0)
		"sacrificed", "ritual", "decayed", "drowned", "lightning":
			pass
		_:
			say(&"death")
	if cause in ["splat", "bowled", "crushed", "burned", "lightning"]:
		_shriek_witness()


## Somebody nearby saw that, and says so.
func _shriek_witness() -> void:
	var best: Villager = null
	var best_d := Balance.SHRIEK_RADIUS
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == self or not v.is_alive() or v.undead or v.indoors or v.is_held:
			continue
		var d := v.global_position.distance_to(global_position)
		if d < best_d:
			best = v
			best_d = d
	if best:
		# Bound to the witness, so the call is dropped if they are freed first.
		get_tree().create_timer(_rng.randf_range(0.15, 0.4), false).timeout.connect(best._shriek)


func _shriek() -> void:
	if is_alive():
		say(&"shriek")


## How high this villager's voice is: women's higher than men's, children's
## higher still, and everyone a little different.
func voice_pitch() -> float:
	var p := 1.55 if is_child else (1.3 if female else 1.0)
	return p * (1.0 + 0.06 * sin(float(get_instance_id() % 997)))


## Says [param sound] (a yelp, a scream) in this villager's own voice.
## Returns a handle for Sound.stop.
func say(sound: StringName, volume_db := 0.0) -> Array:
	if undead:
		return []  # The risen have nothing left to say.
	return Sound.start(sound, global_position, volume_db, 0.05, voice_pitch())


## The plague's incubation is over: now they're visibly sick.
func on_sicken() -> void:
	say(&"cough")
	_model.set_sick(true)
	_model.flinch()
	# Off home to be ill, once any load is delivered.
	if _bedridden() and _is_on_foot() and state in [State.IDLE, State.TO_WORK, State.WORKING]:
		_next_task()


func on_recover() -> void:
	_leave_sickbed()
	_model.set_sick(false)
	if is_alive() and state == State.IDLE:
		_next_task()  # Back to work.


## Whether they are lying sick at home (and so not to be sent anywhere).
func is_bedridden() -> bool:
	return _bedridden()


## Visibly sick, with a pest house mat or a home to be sick in (the good
## god's missionary keeps going).
func _bedridden() -> bool:
	if health != Health.SICK or not is_alive() or undead or is_preacher():
		return false
	return has_home() or _sickbed_valid() or (settlement != null and settlement.pest_house_with_bed(global_position) != null)


func _sickbed_valid() -> bool:
	return sickbed != null and is_instance_valid(sickbed) and not sickbed.is_queued_for_deletion() and sickbed.patients.has(self)


## Where they lie while sick: their pest house mat, or by their door.
func _sick_spot() -> Vector3:
	if _sickbed_valid():
		return sickbed.bed_point(sickbed.patients.find(self))
	return home.door_point() if has_home() else global_position


func _leave_sickbed() -> void:
	if sickbed and is_instance_valid(sickbed):
		sickbed.discharge(self)
	sickbed = null


## Whether they are lying inside a pest house's fence.
func is_quarantined() -> bool:
	return _sickbed_valid() and sickbed.contains(global_position)


## Whether rain is falling here hard enough, or the cold bites hard
## enough, to send someone idle home.
func _caught_in_rain() -> bool:
	# The good god's missionary and anyone's soldiers stay at their posts.
	if undead or is_preacher() or job == Jobs.Job.SOLDIER or not has_home():
		return false
	if Weather.current and Weather.current.is_freezing():
		return true  # Too cold to stand about: home, to huddle by the door.
	return Engine.get_physics_frames() - rained_on_frame <= Weather.RAIN_MEMORY_FRAMES


# --- Sheltering from a downpour ----------------------------------------------

## Whether a downpour is falling on them now.
func in_downpour() -> bool:
	return Engine.get_physics_frames() - downpour_frame <= Weather.RAIN_MEMORY_FRAMES


## Whether they would down tools and go in out of a downpour: anyone idle,
## on their way to work or working, with a roofed home that isn't burning.
## Soldiers, preachers, worshippers and celebrants stay where they are (the
## god is watching), as do the sick, the broken and the undead, and anyone
## carrying a load finishes the trip first.
func can_shelter() -> bool:
	if not is_alive() or undead or is_held or burning or broken or is_preacher() or spectral or confined():
		return false
	if job in [Jobs.Job.SOLDIER, Jobs.Job.WORSHIPPER, Jobs.Job.CELEBRANT]:
		return false
	if health == Health.SICK or carrying != "" or indoors:
		return false
	if not state in [State.IDLE, State.TO_WORK, State.WORKING]:
		return false
	return _home_to_sleep_in()


## Drops what they are doing and goes home, in out of the rain.
func go_shelter() -> void:
	_release_site()
	_wandering = false
	_sheltering = false
	_dry_for = 0.0
	_dest = home.door_point()
	state = State.SHELTERING


func _tick_sheltering(delta: float) -> void:
	if not _home_to_sleep_in():
		_leave_shelter()  # The house burning, its roof gone, or the house gone.
		return
	if in_downpour():
		_dry_for = 0.0
	else:
		_dry_for += delta
		if _dry_for >= Balance.SHELTER_DRY_TIME:
			_leave_shelter()
			return
	if indoors:
		if wants_sleep():
			state = State.SLEEPING  # Already in bed, near enough.
		return
	_dest = home.door_point()
	if _flat(global_position, _dest) < 1.0 or _walk(delta, Balance.SHELTER_SPEED):
		_go_inside()


## The rain has passed (or the house won't do): out and back to work.
func _leave_shelter() -> void:
	_come_out()
	if state == State.SHELTERING and is_alive():
		state = State.IDLE
		_next_task()


## Off to a mat in the pest house, if the village has one free, or home to
## lie by the door, until it passes one way or the other.
func _go_home_sick() -> void:
	_release_site()
	if not _sickbed_valid() and settlement:
		var pest_house := settlement.pest_house_with_bed(global_position)
		if pest_house and pest_house.admit(self) >= 0:
			sickbed = pest_house
			settlement.mention_quarantine(self)
	if _sickbed_valid():
		_dest = _sick_spot()
	else:
		var door := home.door_point()
		_dest = door + Vector3(_rng.randf_range(-1.5, 1.5), 0.0, _rng.randf_range(0.0, 1.5))
	state = State.MOVING


## Whether this corpse can be raised: an adult body, not burned to a
## crisp, not fallen apart already, and not in the hand.
func can_rise() -> bool:
	return state == State.DEAD and not is_child and not is_held and not is_queued_for_deletion() \
		and not undead and not picked_clean and not cause_of_death in ["burned", "lightning", "decayed", "ritual"]  # A great miracle took the soul.


## Climbs out of a fresh grave: someone just spawned for the god, made
## undead, with less time left than a body raised where it fell.
func rise_from_grave() -> void:
	if not is_alive() or undead:
		return
	_become_undead(Balance.UNDEAD_LIFETIME * Balance.GRAVE_RISEN_LIFETIME)
	state = State.IDLE
	work_center = global_position
	_model.set_undead()
	_show_job()
	refresh_look()
	_next_task()


func _become_undead(lifetime: float) -> void:
	undead = true
	undead_time = lifetime
	health = Health.IMMUNE
	health_time = 0.0
	fear = 0.0
	despair = 0.0
	hope = 0.0
	broken = false
	hunger = 0.0
	if has_home():
		home.residents.erase(self)
	home = null
	job = Jobs.Job.NONE
	work_target = null
	_jail = null
	end_leisure()


## Gets up again, undead: a worker who never eats, sleeps, fears or prays,
## and falls apart after a few minutes.
func rise() -> void:
	if not can_rise():
		return
	_become_undead(Balance.UNDEAD_LIFETIME)
	cause_of_death = ""
	remove_from_group("corpses")
	add_to_group("villagers")
	add_to_group("flammable")
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	collision_mask = 0
	var p := global_position
	global_position = Vector3(p.x, terrain.height_at(p.x, p.z) if terrain else p.y, p.z)
	rotation = Vector3(0.0, rotation.y, 0.0)
	state = State.IDLE
	work_center = global_position
	_model.set_undead()
	_show_job()
	refresh_look()  # No elder's stoop or staff on the dead.
	risen.emit(self)
	_next_task()


# --- The hand -----------------------------------------------------------

func grab() -> void:
	_end_routine()  # Whatever they were about at the well or the door is over.
	# A gravedigger or mortician lifted with a body keeps their post, and
	# the body: set down, they carry it on (behaviour pass).
	if not (carrying == "body" and job in [Jobs.Job.GRAVEDIGGER, Jobs.Job.MORTICIAN]):
		_release_site()
	fire_target = null
	grave_target = null
	_pending_raid = Vector3.INF
	_wandering = false
	_leave_altar()
	if state == State.TORMENTED and pen is TorturePit and float(pen.get("suffered")) >= Balance.TITLE_PIT_TIME:
		Chronicle.grant(self, "pit")  # Lifted out alive, after all that.
	pen = null  # Lifted out of the pit or the ring.
	in_bout = false
	end_leisure()  # Picked up: out of the show, the audience or the game.
	_drop_bucket()
	var already_held := is_held
	Sound.stop(_fall_voice)
	if is_alive() and not already_held:
		say(&"yelp")
	super()
	# Fear from a recent handling is the hand's doing, not theirs: grabbing
	# someone again soon after doesn't make them a better offering.
	if is_alive() and not already_held and _since_handled >= Balance.HANDLING_MEMORY:
		fear_before_hand = fear
	_since_handled = 0.0
	if is_alive():
		Events.terrify(global_position, Balance.FEAR_OF_GRAB_ONLOOKERS, Balance.WITNESS_RADIUS)
		add_fear(Balance.FEAR_OF_GRAB)
	if is_alive():
		state = State.HELD
		_model.pose = VillagerModel.Pose.HELD
		_model.walking = false
		_model.working = false


func release(velocity: Vector3) -> void:
	_leave_altar()
	_drop_bucket()
	super(velocity)
	if not is_alive():
		return
	state = State.AIRBORNE
	_harmless_flight = false
	_rest_time = 0.0
	_landed = false
	Sound.stop(_fall_voice)
	_fall_voice = say(&"fall_scream") if velocity.length() > Balance.FALL_SCREAM_SPEED else []
	_model.pose = VillagerModel.Pose.FLAIL
	collision_mask = RESTING_MASK | VILLAGER_LAYER


## Set down gently by the hand: float to the ground, then get on with it.
func drop_at(point: Vector3) -> void:
	if entombed:
		return  # Already in the stone.
	_jail = null
	if not is_alive():
		super(point)
		return
	is_held = false
	_place_from = global_position
	if _altar_valid():
		# Feet at one end of the slab, so the body lies along it.
		_place_to = _altar.to_global(Vector3(0.0, Altar.SLAB_TOP + 0.15, -0.95))
	elif _gibbet_valid():
		_place_to = _gibbet.feet_point()  # Up into the cage.
	elif _send_valid():
		_place_to = _send_to.drop_point(self)  # Down into the pit or the ring.
	else:
		_place_to = Vector3(point.x, terrain.height_at(point.x, point.z), point.z)
	_timer = PLACE_TIME
	state = State.PLACING


# --- The gibbet ---------------------------------------------------------

var _gibbet: Gibbet


## The next gentle drop strings this villager up on [param gibbet] (or,
## with null, doesn't).
func hang_from(gibbet: Gibbet) -> void:
	_gibbet = gibbet


func _gibbet_valid() -> bool:
	return _gibbet != null and is_instance_valid(_gibbet) and not _gibbet.is_queued_for_deletion() and not _gibbet.is_occupied()


## Hanging dead from a gibbet: upright, limp.
func hang() -> void:
	_model.set_hanging()


# --- The torture pit and the arena ---------------------------------------

## The next gentle drop puts this villager in [param where] (a TorturePit
## or an Arena), or with null, doesn't.
func send_to(where: Node3D) -> void:
	_send_to = where


func _send_valid() -> bool:
	return _send_to != null and is_instance_valid(_send_to) and not _send_to.is_queued_for_deletion() and _send_to.call("can_take", self)


## Held in the pit, the arena or the prison.
func confined() -> bool:
	return state == State.TORMENTED or state == State.FIGHTING or state == State.IMPRISONED


## In chains (the prison): shown on the model.
func set_shackled(on: bool) -> void:
	if _model:
		_model.set_shackled(on)


## Breaking stones in the prison yard under the jailer's eye.
func set_labouring(on: bool) -> void:
	labouring = on and state == State.IMPRISONED


## Marched to [param prison] by the jailer (a deserter caught, a riot's
## ringleader): they walk to its gate and are locked up there. Nobody in the
## hand, in the air, on an altar or already shut away can be; anyone indoors
## is fetched out first. Returns whether they were.
func march_to(prison: Prison) -> bool:
	if not is_alive() or prison == null or is_held or confined():
		return false
	if state in [State.HELD, State.AIRBORNE, State.PLACING, State.OFFERED]:
		return false
	_rouse()  # Hauled out of the house (or out of bed) first.
	tryst_house = null
	if is_rioting():
		stop_rioting()
	if state == State.DEED:
		end_deed()
	if leisure != Leisure.NONE:
		end_leisure()
	_release_site()
	_jail = prison
	_dest = prison.gate_point()
	_path_dest = Vector3.INF
	_wandering = false
	state = State.MOVING
	return true


## Being marched to the prison.
func is_marched() -> bool:
	return _jail != null and is_instance_valid(_jail) and state == State.MOVING


## Shut in [param where] in [param kind] (TORMENTED or FIGHTING), standing
## at [param at]. Whatever they were doing stops.
func confine(where: Node3D, kind: State, at: Vector3) -> void:
	if leisure != Leisure.NONE:
		end_leisure()
	if state == State.DEED:
		end_deed()
	_release_site()
	_rouse()
	tryst_house = null
	_jail = null
	fire_target = null
	grave_target = null
	_wandering = false
	_path_dest = Vector3.INF
	# Whatever they were carrying is taken off them (a body, it is lost).
	_drop_body()
	carrying = ""
	carry_amount = 0
	pen = where
	state = kind
	global_position = at
	if _model:
		_model.set_carry("")
		# Out of the hand: the one in the pit writhes; in a cell or the
		# ring they stand (and fight) on their own feet.
		_model.pose = VillagerModel.Pose.HELD if kind == State.TORMENTED else VillagerModel.Pose.NORMAL
		_model.walking = false
		_model.working = false


## Let out of the pit or the ring, standing at [param at], and back to
## whatever their job is.
func let_out_at(at: Vector3) -> void:
	pen = null
	in_bout = false
	bout_wounds = 0
	if not is_alive() or not confined() or not is_inside_tree():
		return
	global_position = at
	_model.pose = VillagerModel.Pose.NORMAL  # On their own feet again.
	state = State.IDLE
	_timer = _rng.randf_range(1.0, 3.0)
	_next_task()


func _tick_confined(_delta: float) -> void:
	if pen == null or not is_instance_valid(pen) or pen.is_queued_for_deletion():
		let_out_at(global_position)
		return
	if state == State.FIGHTING:
		_model.walking = in_bout
		_model.working = false
		if in_bout:
			_model.engage()  # Circling on guard.
	elif state == State.IMPRISONED:
		_model.working = labouring


## In a crowd at the pit or the arena, on their feet and looking on (not
## still walking there).
func is_watching() -> bool:
	return leisure == Leisure.WATCH and _leisure_phase == 1


## Turns to face [param point].
func look_at_point(point: Vector3) -> void:
	_face(point)


## A swing in the arena at [param foe], landing if [param lands]: a wound
## the crowd roars at.
func arena_swing(foe: Villager, lands: bool) -> void:
	_face(foe.global_position)
	if _model:
		_model.swing(&"strike", _blow_power())
	Sound.play(&"strike", global_position, -3.0)
	if lands:
		foe.bout_wounds += 1
		foe._model.hit(global_position, _blow_power())
		foe.struck_down_from = global_position  # If it was the last.
	else:
		foe._model.dodge(global_position)


## Walks out of the arena a champion: a soldier three times over, in his
## own look, his fear gone, and no other work for him ever again.
## [param crowned] is false when a save is loaded: he keeps the mood he
## was saved in.
func make_champion(crowned := true) -> void:
	if not is_alive():
		return
	champion = true
	champion_wounds = 0
	bout_wounds = 0
	if crowned:
		fear = 0.0
		despair = 0.0
		broken = false
	if job != Jobs.Job.SOLDIER:
		var center := settlement.storehouse.global_position if settlement and settlement.storehouse else global_position
		set_job(Jobs.Job.SOLDIER, center)
	arms = Jobs.Arms.SPEAR
	recruit = false
	_rebuild_model()
	if crowned:
		Chronicle.grant(self, "dread" if is_dread() else "champion")


## A dread champion (Magpie's call: the arena's "super undead soldier"): one
## of the walking dead who won in the ring. A champion's strength, harder to
## put down, frightening at every blow, and bound: it no longer rots.
func is_dread() -> bool:
	return champion and undead and not spectral


## Swaps the look for a fresh one (a champion's own model).
func _rebuild_model() -> void:
	if _model:
		_model.queue_free()
	_model = VillagerModel.new()
	_model.champion = champion
	_model.dread = is_dread()
	add_child(_model)
	_show_job()
	refresh_look()
	if health == Health.SICK:
		_model.set_sick(true)
	if undead:
		_model.set_undead()
	_model.set_dread(is_dread())
	if is_frenzied():
		_model.set_frenzy(true)
	_model.set_carry(_carry_look())
	_model.set_selected(selected)
	_model.set_zeal(0.0 if spy_for else devotion, zealot and spy_for == null)  # A spy hides it.


# --- The altar ----------------------------------------------------------

## The next gentle drop lays this villager on [param altar] instead of
## setting them on their feet.
func offer_to(altar: Altar) -> void:
	if not _altar_valid():
		_job_before_offering = job
		_center_before_offering = work_center
	_altar = altar


## Lying on an altar, waiting for the end.
func is_offered() -> bool:
	return state == State.OFFERED and is_alive()


## Kneeling in the ring around [param altar] as a celebrant.
func is_kneeling_at(altar: Altar) -> bool:
	return is_alive() and job == Jobs.Job.CELEBRANT and state == State.WORKING and work_target == altar


## Where this villager is walking to.
func destination() -> Vector3:
	return _dest


func _altar_valid() -> bool:
	return _altar != null and is_instance_valid(_altar) and not _altar.is_queued_for_deletion()


func _lie_on_altar() -> void:
	state = State.OFFERED
	global_position = _place_to
	rotation = Vector3(PI * 0.5, _altar.global_rotation.y, 0.0)
	_model.pose = VillagerModel.Pose.HELD  # Wriggling.
	add_fear(0.5)
	_altar.begin(self)


## Snatched off the altar (or thrown from it): the ceremony is off.
func _leave_altar() -> void:
	var was_offered := _altar_valid()
	if was_offered:
		_altar.cancel(self)
	if state == State.OFFERED:
		rotation = Vector3(0.0, rotation.y, 0.0)
	_altar = null
	if was_offered and is_alive():
		# Reprieved: back to their old job, unless set down by another.
		set_job(_job_before_offering, _center_before_offering)


# --- War ----------------------------------------------------------------

## Sends a soldier to kill the people of other villages around
## [param point]. A soldier in the hand goes once set down. Returns
## whether they went (or will).
func raid(point: Vector3, against: Settlement = null) -> bool:
	if not is_alive() or job != Jobs.Job.SOLDIER or recruit:
		return false  # Nobody raids with their bare hands.
	return _go_raiding(point, against)


func _go_raiding(point: Vector3, against: Settlement = null) -> bool:
	if not _is_on_foot():
		if is_held or state == State.PLACING:
			_pending_raid = point
			return true
		return false
	_release_site()
	_raid_point = point
	_raid_target = against if against else Settlement.hostile_at(get_tree(), point)
	_defending = false
	_foe = null
	_scan_timer = 0.0
	_strike_timer = Balance.STRIKE_TIME * 0.5
	_raid_quiet = 0.0
	_raid_age = 0.0
	_raid_kills = 0
	raid_quota = Balance.GOOD_RAID_KILLS
	raid_time_limit = Balance.GOOD_RAID_TIME
	_wandering = false
	state = State.RAIDING
	return true


## Sends a defender against the intruders on their village's land, starting
## towards [param point]. Returns whether they went.
func defend(point: Vector3) -> bool:
	if is_defending():
		return true
	if not _is_on_foot():
		return false  # Just set down, or worse: called again next time.
	# A hunter turns their spears on raiders too (roadmap 80).
	if not (raid(point) if job == Jobs.Job.SOLDIER else (job == Jobs.Job.HUNTER and carrying == "" and _go_raiding(point))):
		return false
	_raid_target = null
	_defending = true
	return true


## Sends a soldier to fight the armed intruders on a sister village's land
## (roadmap 75), starting towards [param point]. They go home once none is
## left. Returns whether they went.
func relieve(village: Settlement, point: Vector3) -> bool:
	if job != Jobs.Job.SOLDIER or not raid(point):
		return false
	_raid_target = null
	_defending = true
	relieving = village
	return true


## Sets out with [param amount] of [param kind] for [param store], a sister
## village's (a porter, roadmap 75). Returns whether they went.
func carry_to(store: Node3D, kind: String, amount: int) -> bool:
	if not is_alive() or not _is_on_foot() or carrying != "" or store == null:
		return false
	_release_site()
	carrying = kind
	carry_amount = amount
	deliver_to = store
	if _model:
		_model.set_carry(_carry_look())
	_go_to_store()
	return state == State.TO_STORE


## Walks an idle soldier back to their post (their work centre), job and
## all. Returns whether they set off.
func return_to_post() -> bool:
	if not is_alive() or state != State.IDLE or is_held or carrying != "":
		return false
	_wandering = false
	_dest = work_center
	state = State.MOVING
	return true


func is_defending() -> bool:
	return _defending and state == State.RAIDING and is_alive()


## Sends them to beat out the fire on [param target] (one of their
## village's buildings). Returns whether they went.
func fight_fire(target: Node3D) -> bool:
	if not is_alive() or burning or is_child or broken or _bedridden() or state not in [State.IDLE, State.TO_WORK, State.WORKING, State.TO_STORE, State.FETCHING, State.DELIVERING, State.REPAIRING, State.MOURNING, State.SLEEPING, State.SHELTERING]:
		return false
	if state in [State.SLEEPING, State.SHELTERING]:
		_rouse()  # Woken (or fetched out) by the shouting.
	_release_site()
	repair_target = null
	_wandering = false
	fire_target = target
	_at_fire = false
	_water_at = settlement.water_for(target, global_position) if settlement else Vector3.INF
	if _water_at == Vector3.INF:
		_fire_phase = FirePhase.BEATING
		_dest = _fire_spot(target)
	else:
		_fire_phase = FirePhase.TO_WATER
		_dest = _water_at
	state = State.FIREFIGHTING
	return true


func is_fighting_fire() -> bool:
	return state == State.FIREFIGHTING and is_alive()


## Just outside the flames on the side they come from.
func _fire_spot(target: Node3D) -> Vector3:
	var extent: Vector3 = target.fire_extent()
	var reach := maxf(extent.x, extent.z) * 0.5 + 1.0
	var flat := Vector2(global_position.x - target.global_position.x, global_position.z - target.global_position.z)
	var dir := flat.normalized() if flat.length() > 0.01 else Vector2(1.0, 0.0)
	var p := target.global_position + Vector3(dir.x, 0.0, dir.y) * reach
	p.y = terrain.height_at(p.x, p.z) if terrain else p.y
	return p


func _tick_firefighting(delta: float) -> void:
	var fire := FireSystem.current
	if fire_target == null or not is_instance_valid(fire_target) or fire == null or not fire.is_burning(fire_target):
		_stop_firefighting()
		return
	if _fire_phase != FirePhase.BEATING:
		_tick_bucket(delta, fire)
		return
	if not _at_fire:
		if not _walk(delta, Balance.WALK_SPEED * Balance.PANIC_SPEED):
			return
		_at_fire = true  # Stay put and beat; don't re-plan every frame.
	_face(fire_target.global_position)
	_model.work_animation = &"beat"
	_model.working = true
	var target := fire_target
	if fire.fight(target, delta * _work_rate()):
		Settlement.tell_about(target, Quips.fire_beaten(Settlement.building_word(target), villager_name))
		_stop_firefighting()


## The bucket run: to the water, fill up, back to the fire, throw, again.
func _tick_bucket(delta: float, fire: FireSystem) -> void:
	var target := fire_target
	match _fire_phase:
		FirePhase.TO_WATER:
			_model.working = false
			if _walk(delta, Balance.WALK_SPEED * Balance.PANIC_SPEED):
				_fire_phase = FirePhase.FILLING
				_timer = Balance.BUCKET_FILL_TIME
		FirePhase.FILLING:
			_face(_water_at)
			_model.work_animation = &"work"
			_model.working = true
			_timer -= delta * _work_rate()
			if _timer <= 0.0:
				_model.working = false
				_model.set_carry("water")
				_fire_phase = FirePhase.TO_FIRE
				_dest = _fire_spot(target)
		FirePhase.TO_FIRE:
			if _walk(delta, Balance.WALK_SPEED * Balance.PANIC_SPEED):
				_fire_phase = FirePhase.THROWING
				_timer = Balance.BUCKET_THROW_TIME
				_face(target.global_position)
				_model.strike()
		FirePhase.THROWING:
			_face(target.global_position)
			_timer -= delta
			if _timer > 0.0:
				return
			_model.set_carry(_carry_look())
			var toward := (target.global_position - global_position)
			toward.y = 0.0
			var wet := global_position + toward.limit_length(2.5) + Vector3.UP * 1.6
			Effects.splash(get_parent(), wet)
			Sound.play(&"splash", wet)
			if fire.douse(target):
				Settlement.tell_about(target, Quips.fire_doused(Settlement.building_word(target), villager_name))
				_stop_firefighting()
				return
			# Back for more, from whichever water is nearest now.
			var water := settlement.water_for(target, global_position) if settlement else Vector3.INF
			if water != Vector3.INF:
				_water_at = water
			_dest = _water_at
			_fire_phase = FirePhase.TO_WATER


func _stop_firefighting() -> void:
	fire_target = null
	if _model:
		_model.working = false
		_model.set_carry(_carry_look())
	_next_task()


## The fire bucket goes with the firefighting: thrown, knocked, called away
## or sent off, they put it down.
func _drop_bucket() -> void:
	if _model and _model.carry_kind() == "water":
		_model.set_carry(_carry_look())


## Sends an idle follower to bury [param body]. Returns whether they went.
func bury(body: Villager) -> bool:
	if not is_alive() or undead or burning or is_child or broken or state != State.IDLE:
		return false  # The undead don't bury their own (Magpie's call).
	if not body.can_be_buried():
		return false
	_wandering = false
	grave_target = body
	body.burier = self
	_dest = body.global_position
	_timer = Balance.BURY_TIME
	state = State.BURYING
	return true


func is_burying() -> bool:
	return state == State.BURYING and is_alive()


## A body that has lain long enough, still and on the ground, with nobody
## already digging for it.
func can_be_buried() -> bool:
	if is_alive() or is_held or is_queued_for_deletion() or not is_in_group("corpses"):
		return false
	# A frozen body isn't moving, whatever stale velocity it reports.
	if dead_for < Balance.BURY_DELAY or (not freeze and linear_velocity.length() > 0.5):
		return false
	if burier and is_instance_valid(burier) and burier.is_burying() and burier.grave_target == self:
		return false
	if terrain == null:
		return true
	var ground := terrain.height_at(global_position.x, global_position.z)
	# Not under the sea, and not up on an altar or a roof.
	return ground > 0.2 and global_position.y - ground < 0.8


func _tick_burying(delta: float) -> void:
	var body := grave_target
	if body == null or not is_instance_valid(body) or body.is_alive() or body.is_held or not body.is_in_group("corpses"):
		grave_target = null
		_next_task()
		return
	if _flat(_dest, body.global_position) > 1.0:
		_dest = body.global_position
	if _flat(global_position, body.global_position) > 1.4 and not _walk(delta, Balance.WALK_SPEED):
		return
	_face(body.global_position)
	_model.work_animation = &"dig"
	_model.working = true
	_timer -= delta * _work_rate()
	if _timer > 0.0:
		return
	grave_target = null
	body.lay_to_rest(self)
	_next_task()


## Sends an idle follower into the pen to slaughter [param goat] and carry
## the meat to the store. Returns whether they went.
func slaughter(goat: Goat) -> bool:
	if not is_alive() or burning or is_child or broken or is_preacher() or state != State.IDLE or carrying != "":
		return false
	if goat == null or not goat.is_alive() or goat.is_held:
		return false
	_wandering = false
	slaughter_target = goat
	_dest = goat.global_position
	_timer = Balance.SLAUGHTER_TIME
	state = State.SLAUGHTERING
	return true


func is_slaughtering() -> bool:
	return state == State.SLAUGHTERING and is_alive()


func _tick_slaughtering(delta: float) -> void:
	var goat := slaughter_target
	if goat == null or not is_instance_valid(goat) or not goat.is_alive() or goat.is_held:
		slaughter_target = null
		_next_task()
		return
	if _flat(_dest, goat.global_position) > 1.0:
		_dest = goat.global_position
	if _flat(global_position, goat.global_position) > 1.3 and not _walk(delta, Balance.WALK_SPEED):
		return
	_face(goat.global_position)
	goat.hold_still(0.5)  # Held by the horns.
	_model.work_animation = &"beat"
	_model.working = true
	_timer -= delta * _work_rate()
	if _timer > 0.0:
		return
	slaughter_target = null
	goat.die("slaughtered")
	goat.queue_free()  # Butchered where it fell; nothing is left lying about.
	carrying = "food"
	carry_amount = Balance.GOAT_MEAT
	_model.set_carry(_carry_look())
	_go_to_store()


# --- The morgue ----------------------------------------------------------

## A mortician at work at the morgue: off for a body if one lies within
## reach and the morgue wants it, otherwise sewing at the slab while there
## are parts enough.
func _tick_mortician(delta: float) -> void:
	if not is_instance_valid(work_target):
		return
	var morgue := work_target as Morgue
	if morgue == null:
		return
	_search_cooldown -= delta
	if _search_cooldown <= 0.0:
		_search_cooldown = 2.0
		var body := morgue.nearest_body(global_position)
		if body:
			_fetch_body(body)
			return
	if not morgue.can_stitch():
		_face(morgue.slab_point())
		_model.working = false  # Waiting on the dead.
		return
	_face(morgue.slab_point())
	_model.work_animation = &"beat"
	morgue.stitch(delta * _work_rate())


func _fetch_body(body: Node3D) -> void:
	haul_target = body
	haul_kind = "grave" if work_target is Graveyard else Morgue.body_kind(body)
	body.set_meta(&"morgue_hauler", self)
	_dest = body.global_position
	_timer = Balance.MORGUE_LIFT_TIME
	state = State.HAULING


func is_hauling() -> bool:
	return state == State.HAULING and is_alive()


## Fetching a body: to it, a moment to wrap and lift it, then back to the
## morgue under it.
func _tick_hauling(delta: float) -> void:
	var morgue: Node3D = work_target as Node3D if is_instance_valid(work_target) and (work_target is Morgue or work_target is Graveyard) else null
	if morgue == null or morgue.is_queued_for_deletion():
		_drop_body()
		_next_task()
		return
	var yard := morgue as Graveyard
	if carrying == "body":
		if _walk(delta, Balance.CARRY_SPEED):
			if yard:
				var grave := yard.inter(_haul_record, self)
				_dig_at = grave.global_position
				_dig_left = Balance.BURY_TIME
			else:
				(morgue as Morgue).receive(haul_kind)
			carrying = ""
			carry_amount = 0
			haul_kind = ""
			_haul_record = {}
			_model.set_carry("")
			state = State.TO_WORK
			_dest = _dig_at if yard else Jobs.work_position(morgue, global_position, _rng)
		return
	var body := haul_target
	var still_wanted := Graveyard.body_ok(body, self) if yard else Morgue.body_kind(body, self) == haul_kind
	if body == null or not is_instance_valid(body) or body.is_queued_for_deletion() or not still_wanted:
		if body and is_instance_valid(body) and body.get_meta(&"morgue_hauler", null) == self:
			body.remove_meta(&"morgue_hauler")
		haul_target = null
		state = State.TO_WORK
		_dest = Jobs.work_position(morgue, global_position, _rng)
		return
	if _flat(_dest, body.global_position) > 1.0:
		_dest = body.global_position
	if _flat(global_position, body.global_position) > 1.3 and not _walk(delta, Balance.WALK_SPEED):
		return
	_face(body.global_position)
	_model.work_animation = &"dig"
	_model.working = true
	_timer -= delta * _work_rate()
	if _timer > 0.0:
		return
	haul_target = null
	if body is Villager:
		var dead := body as Villager
		_haul_record = {"name": dead.villager_name, "female": dead.female, "risable": dead.can_rise()}
		body.remove_from_group("corpses")
	elif body is Goat:
		body.remove_from_group("goats")
	elif body is Grave:
		body.remove_from_group("graves")
		Settlement.tell_about(body, Quips.grave_robbed((body as Grave).buried_name))
	body.queue_free()
	carrying = "body"
	carry_amount = 1
	_model.set_carry(_carry_look())
	_dest = morgue.deposit_point(global_position)


# --- The graveyard -------------------------------------------------------

## A gravedigger at the graveyard: off for a body lying within reach, then
## digging its grave in the next plot; otherwise waiting at the gate.
func _tick_gravedigger(delta: float) -> void:
	var yard := work_target as Graveyard
	if yard == null:
		return
	if _dig_left > 0.0:
		_face(_dig_at)
		_model.work_animation = &"dig"
		_model.working = true
		_dig_left -= delta * _work_rate()
		return
	_search_cooldown -= delta
	if _search_cooldown <= 0.0:
		_search_cooldown = 2.0
		var body := yard.nearest_body(global_position)
		if body:
			_fetch_body(body)
			return
	_face(yard.global_position)
	_model.working = false


## Carrying a body and sent back to work: on to the morgue if it still
## stands and they still work it, otherwise the body is dumped and lost.
func _carry_body_in() -> void:
	if job == Jobs.Job.MORTICIAN and is_instance_valid(work_target) and work_target is Morgue and not work_target.is_queued_for_deletion() and haul_kind != "":
		_dest = (work_target as Morgue).deposit_point(global_position)
		state = State.HAULING
		return
	if job == Jobs.Job.GRAVEDIGGER and is_instance_valid(work_target) and work_target is Graveyard and not work_target.is_queued_for_deletion() and haul_kind == "grave":
		_dest = (work_target as Graveyard).deposit_point(global_position)
		state = State.HAULING
		return
	_drop_body()
	_next_task()


func _drop_body() -> void:
	if haul_target and is_instance_valid(haul_target) and haul_target.get_meta(&"morgue_hauler", null) == self:
		haul_target.remove_meta(&"morgue_hauler")
	haul_target = null
	if carrying == "body":
		carrying = ""
		carry_amount = 0
		_model.set_carry("")
	haul_kind = ""
	_haul_record = {}


## Sends an idle follower to mend [param building]. Returns whether they
## went.
func repair(building: Node3D) -> bool:
	if not is_alive() or burning or is_child or broken or is_preacher() or state != State.IDLE:
		return false
	var structure := Structure.of(building)
	if structure == null or not (structure.needs_repair() or _raising(building)):
		return false
	_wandering = false
	repair_target = building
	_mended = Balance.REPAIR_STEP  # Pay up front for the first piece.
	_dest = _beside(structure)
	state = State.REPAIRING
	return true


## Whether [param building] is a tenement with a storey to build.
static func _raising(building: Node) -> bool:
	return building is Tenement and building.needs_raising()


func is_repairing() -> bool:
	return state == State.REPAIRING and is_alive()


## A spot just outside [param structure]'s walls on the side they come from.
func _beside(structure: Structure) -> Vector3:
	var c := structure.center()
	var flat := Vector2(global_position.x - c.x, global_position.z - c.z)
	var dir := flat.normalized() if flat.length() > 0.01 else Vector2(0.0, 1.0)
	var p := c + Vector3(dir.x, 0.0, dir.y) * (structure.reach() + 0.9)
	p.y = terrain.height_at(p.x, p.z) if terrain else p.y
	return p


func _tick_repairing(delta: float) -> void:
	var building := repair_target
	var structure := Structure.of(building) if building and is_instance_valid(building) else null
	if structure == null or settlement == null or not (structure.needs_repair() or _raising(building)):
		_stop_repairing()
		return
	if _flat(global_position, _dest) > 1.2 and not _walk(delta, Balance.WALK_SPEED):
		return
	_face(structure.center())
	_model.work_animation = &"work"
	_model.working = true
	if not structure.needs_repair():
		# Building a tenement's new storey: already paid for.
		if building.raise_work(delta * _work_rate()):
			_stop_repairing()
		return
	if _mended >= Balance.REPAIR_STEP:
		# Every piece of mending costs wood from the store.
		if not settlement.take_all("wood", Balance.REPAIR_WOOD):
			_stop_repairing()
			return
		_mended = 0.0
	var amount := minf(Balance.REPAIR_RATE * delta * _work_rate(), Balance.REPAIR_STEP - _mended)
	_mended += amount
	structure.repair(amount)
	if structure.integrity >= 1.0:
		Settlement.tell_about(building, Quips.mended(Settlement.building_word(building)))
		if not _raising(building):
			_stop_repairing()


func _stop_repairing() -> void:
	repair_target = null
	if _model:
		_model.working = false
	_next_task()


## Goes to kneel by [param body], a housemate who has just died. Returns
## whether they went.
func mourn(body: Villager) -> bool:
	if not is_alive() or undead or burning or broken or is_preacher() or is_held or indoors:
		return false
	if state not in [State.IDLE, State.TO_WORK, State.WORKING, State.TO_STORE, State.FETCHING, State.ROUTINE]:
		return false
	_end_routine()
	_release_site()
	_wandering = false
	if not bereaved.has(body.villager_name):
		bereaved.append(body.villager_name)
		if bereaved.size() > 3:
			bereaved.remove_at(0)
	despair = minf(1.0, despair + Balance.MOURN_DESPAIR)
	hope = maxf(hope - Balance.HOPE_MOURN_CUT, 0.0)
	_kneel_by(body.global_position, Balance.MOURN_TIME)
	return true


## Visits [param grave], the grave of someone they lost, and kneels there.
func visit_grave(grave: Node3D) -> bool:
	if not is_alive() or undead or state != State.IDLE or is_child and _rng.randf() < 0.5:
		return false
	_wandering = false
	_kneel_by(grave.global_position, Balance.GRAVE_VISIT_TIME)
	if grave is Grave and (grave as Grave).plot >= 0:
		despair = maxf(despair - Balance.GRAVE_VISIT_RELIEF, 0.0)  # Grief has somewhere to go.
	return true


func _kneel_by(point: Vector3, seconds: float) -> void:
	var a := _rng.randf() * TAU
	_mourn_at = point + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(1.2, 2.0)
	if terrain:
		_mourn_at.y = terrain.height_at(_mourn_at.x, _mourn_at.z)
	_mourn_focus = point
	_dest = _mourn_at
	_timer = seconds
	state = State.MOURNING


func is_mourning() -> bool:
	return state == State.MOURNING and is_alive()


func _tick_mourning(delta: float) -> void:
	if _flat(global_position, _mourn_at) > 1.0 and not _walk(delta, Balance.WALK_SPEED):
		return
	_face(_mourn_focus)
	_model.work_animation = &"mope"
	_model.working = true
	if _rng.randf() < delta * 0.12:
		say(&"wail", -6.0)
	_timer -= delta
	if _timer <= 0.0:
		_model.working = false
		_mourn_at = Vector3.INF
		_next_task()


# --- Despair -------------------------------------------------------------

## Joins a riot against [param target], one of the god's buildings. Returns
## whether they went.
func join_riot(target: Node3D) -> bool:
	if not is_alive() or undead or is_child or broken or is_preacher() or is_held or indoors or burning:
		return false
	if state not in [State.IDLE, State.TO_WORK, State.WORKING, State.TO_STORE, State.FETCHING, State.MOVING, State.ROUTINE]:
		return false
	_end_routine()
	_release_site()
	_wandering = false
	riot_target = target
	var structure := Structure.of(target)
	var c := structure.center() if structure else target.global_position
	var a := _rng.randf() * TAU
	_riot_spot = c + Vector3(cos(a), 0.0, sin(a)) * ((structure.reach() if structure else 3.0) + 0.5)
	if terrain:
		_riot_spot.y = terrain.height_at(_riot_spot.x, _riot_spot.z)
	_dest = _riot_spot
	_riot_blow = _rng.randf_range(0.2, 1.5)
	state = State.RIOTING
	_grudge = Friendship.nearest_enemy(self, Balance.RIOT_GRUDGE_RANGE)  # Them first (roadmap 80).
	return true


func is_rioting() -> bool:
	return state == State.RIOTING and is_alive()


func _tick_riot(delta: float) -> void:
	if riot_target == null or not is_instance_valid(riot_target) or riot_target.is_queued_for_deletion() \
			or fear >= Balance.RIOT_SCATTER_FEAR or despair <= Balance.RIOT_CALM:
		_stop_rioting()
		return
	if _grudge != null:
		_settle_grudge(delta)
		return
	if _flat(global_position, _riot_spot) > 1.0 and not _walk(delta, Balance.WALK_SPEED * 1.2):
		return
	var structure := Structure.of(riot_target)
	_face(structure.center() if structure else riot_target.global_position)
	_model.working = true
	_riot_blow -= delta
	if _riot_blow > 0.0:
		return
	_riot_blow = Balance.RIOT_BLOW_TIME * _rng.randf_range(0.8, 1.2)
	Sound.play(&"hammer", global_position, -4.0)
	if structure and structure.integrity > Balance.RIOT_FLOOR:
		# Past the floor the blows are only for show: a riot vents, it doesn't demolish.
		structure.batter(global_position + Vector3.UP * 1.2, Balance.RIOT_BLOW_DAMAGE)
	despair = maxf(despair - Balance.RIOT_RELIEF, 0.0)  # It helps, a little.
	if FireSystem.current and _rng.randf() < Balance.RIOT_TORCH_CHANCE:
		FireSystem.current.ignite(riot_target)


## Out of the riot, and back to whatever they were doing.
func stop_rioting() -> void:
	if is_rioting():
		_stop_rioting()


## A rioter going for their enemy (roadmap 80): one blow, then on to the
## god's building.
func _settle_grudge(delta: float) -> void:
	var foe := _grudge
	if not is_instance_valid(foe) or not foe.is_alive() or foe.is_held or foe.indoors or foe.state == State.AIRBORNE:
		_grudge = null
		_dest = _riot_spot
		return
	if _flat(global_position, foe.global_position) > 1.3:
		_dest = foe.global_position
		_walk(delta, Balance.WALK_SPEED * 1.3)
		return
	_face(foe.global_position)
	_model.swing(&"strike", 0.8)
	var along := foe.global_position - global_position
	along.y = 0.0
	along = along.normalized() if along.length() > 0.01 else -global_basis.z
	foe.add_fear(Balance.GRUDGE_FEAR)
	foe.knock(along * Balance.GRUDGE_KNOCK + Vector3.UP * Balance.GRUDGE_KNOCK * 0.6, true)
	Sound.play(&"smack", foe.global_position, -3.0)
	if settlement and not settlement.good:
		settlement.say(Quips.grudge_blow(villager_name, foe.villager_name))
	_grudge = null
	_dest = _riot_spot


func _stop_rioting() -> void:
	riot_target = null
	_grudge = null
	_riot_spot = Vector3.INF
	_model.working = false
	if state == State.RIOTING:
		state = State.IDLE
	_next_task()


## A broken villager walks to [param altar] to lie down on it of their own
## accord. Returns whether they went.
func volunteer(altar: Altar) -> bool:
	if not is_alive() or undead or is_child or not broken or is_held or indoors or burning or is_preacher():
		return false
	if state != State.IDLE or carrying != "":
		return false
	_volunteer_altar = altar
	_dest = altar.global_position + (global_position - altar.global_position).normalized() * (altar.footprint_radius() + 0.8)
	if terrain:
		_dest.y = terrain.height_at(_dest.x, _dest.z)
	state = State.VOLUNTEERING
	return true


func is_volunteering() -> bool:
	return state == State.VOLUNTEERING and is_alive()


func _tick_volunteering(delta: float) -> void:
	var altar := _volunteer_altar
	if altar == null or not is_instance_valid(altar) or altar.is_queued_for_deletion() or not (broken or _chosen):
		_volunteer_altar = null
		state = State.IDLE
		_next_task()
		return
	if _flat(global_position, _dest) > 1.0 and not _walk(delta, Balance.WALK_SPEED * 0.8):
		return
	if altar.is_busy():
		return  # Waiting their turn.
	_volunteer_altar = null
	fear_before_hand = fear
	offer_to(altar)
	_place_from = global_position
	_place_to = altar.to_global(Vector3(0.0, Altar.SLAB_TOP + 0.15, -0.95))
	_timer = PLACE_TIME
	state = State.PLACING
	if settlement and not _chosen:
		settlement.say(Quips.volunteered(villager_name))
	_chosen = false


## Chosen by the god at a feast: walks to [param altar] and climbs onto
## the slab. Returns whether they went.
func climb_onto(altar: Altar) -> bool:
	if not is_alive() or undead or is_held or indoors or burning:
		return false
	_chosen = true
	_volunteer_altar = altar
	_dest = altar.global_position + (global_position - altar.global_position).normalized() * (altar.footprint_radius() + 0.8)
	if terrain:
		_dest.y = terrain.height_at(_dest.x, _dest.z)
	state = State.VOLUNTEERING
	return true


# --- Ceremonies -------------------------------------------------------------

## Whether they would answer a ceremony's call now.
func can_attend() -> bool:
	if not is_alive() or undead or spectral or is_child or is_preacher() or is_held or indoors or burning:
		return false
	if is_bedridden() or is_quarantined():
		return false
	return state in [State.IDLE, State.TO_WORK, State.WORKING, State.TO_STORE, State.MOVING, State.FETCHING, State.MOURNING]


## Joins [param rite], walking to their place round its altar.
func attend(rite: Ceremony) -> void:
	if job != Jobs.Job.CELEBRANT:
		_release_site()
	_wandering = false
	_mourn_at = Vector3.INF
	_rite = rite
	_dest = rite.place_for(self)
	state = State.CEREMONY


func is_attending(rite: Ceremony) -> bool:
	return state == State.CEREMONY and _rite == rite and is_alive()


## The ceremony is over for them (or they were taken out of it): back to
## what they were doing.
func leave_ceremony() -> void:
	_rite = null
	if state == State.CEREMONY and is_alive():
		_model.working = false
		state = State.IDLE
		if job == Jobs.Job.CELEBRANT and work_target:
			# Back to their place in the ring.
			set_job(job, work_center, work_target)
		else:
			_next_task()


func _tick_ceremony(delta: float) -> void:
	if _rite == null or not is_instance_valid(_rite) or _rite.is_queued_for_deletion():
		leave_ceremony()
		return
	var place := _rite.place_for(self)
	if _flat(place, _dest) > 0.3:
		_dest = place
	if _flat(global_position, _dest) > 0.8 and not _walk(delta, Balance.WALK_SPEED * (0.6 if _rite.is_walking() else 1.0)):
		return
	_rite.arrived(self)
	_face(_rite.global_position)
	if _rite.is_kneeling():
		_model.work_animation = &"pray"
		_model.working = true
	elif not _rite.is_walking():
		# Waiting for the rest: swaying to the drums.
		_model.work_animation = &"beat"
		_model.working = true


## Walled into the monument: dead, with nothing left to see, bury, stitch
## or raise. The node itself stays until its corpse time runs out, like any
## body, so whoever still knew them (a housemate, a mourner) finds them dead
## rather than freed out from under them.
func entomb() -> void:
	entombed = true
	visible = false
	remove_from_group("corpses")
	if has_home():
		home.residents.erase(self)
	home = null
	is_held = false
	freeze = true
	linear_velocity = Vector3.ZERO
	collision_layer = 0
	collision_mask = 0


## Buried by [param digger]: gone, with a grave where they lay.
func lay_to_rest(digger: Villager) -> void:
	var at := global_position
	if terrain:
		at.y = terrain.height_at(at.x, at.z)
	var grave := Grave.new()
	grave.buried_name = villager_name
	grave.female = female
	grave.risable = can_rise()
	grave.position = at
	grave.rotation.y = rotation.y
	get_parent().add_child(grave)
	if digger.settlement:
		digger.settlement.say(Quips.buried(villager_name, digger.villager_name))
	remove_from_group("corpses")
	queue_free()


func is_raiding() -> bool:
	return state == State.RAIDING and is_alive()


## Steps a few metres away from the visibly sick (or a plague corpse) at
## [param point], dropping whatever they were doing for a moment. Returns
## whether they did. Someone walking somewhere on orders, running from
## fire or carrying goods home keeps going.
func shun(point: Vector3) -> bool:
	if not is_alive() or undead or broken or burning or health in [Health.SICK, Health.IMMUNE] or _shun_cooldown > 0.0:
		return false
	if job == Jobs.Job.HEALER and state in [State.TO_WORK, State.WORKING]:
		return false  # Going to the sick is the work.
	if state not in [State.IDLE, State.TO_WORK, State.WORKING] or carrying != "":
		return false
	var away := Vector2(global_position.x - point.x, global_position.z - point.z)
	away = away.normalized() if away.length() > 0.01 else Vector2.RIGHT.rotated(_rng.randf() * TAU)
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2]:
		var d := away.rotated(turn) * Balance.SHUN_STEP
		var p := Vector3(global_position.x + d.x, 0.0, global_position.z + d.y)
		if terrain.height_at(p.x, p.z) > 0.5:
			if state == State.WORKING:
				_release_site()
			_dest = p
			_wandering = false
			state = State.MOVING
			_shun_cooldown = Balance.SHUN_COOLDOWN
			return true
	return false


## Runs from [param point] for a while, then gets back to work (a good
## villager seeing a raider).
func flee_from(point: Vector3) -> void:
	if not _is_on_foot() or state == State.RAIDING or broken:
		return
	_end_routine()
	var away := Vector2(global_position.x - point.x, global_position.z - point.z)
	away = away.normalized() if away.length() > 0.01 else Vector2.RIGHT.rotated(_rng.randf() * TAU)
	for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var d := away.rotated(turn) * Balance.FLEE_DISTANCE
		var p := Vector3(global_position.x + d.x, 0.0, global_position.z + d.y)
		if terrain.height_at(p.x, p.z) > 0.5:
			_dest = p
			_wandering = false
			state = State.MOVING
			_search_cooldown = 3.0
			return


## Runs for [param point] because the sea is taking the land under them
## (the Drowning): whatever they were about is dropped. If the way lies over
## the sea, they wait on the shore for their village's boat like anyone
## crossing. Returns whether they went.
func run_for(point: Vector3) -> bool:
	if not is_alive() or is_held or aboard != null or confined() or not _is_on_foot():
		return false
	if state == State.MOVING and _flat(_dest, point) < 3.0:
		return true  # Already going.
	_release_site()
	_dest = point
	_wandering = false
	state = State.MOVING
	_search_cooldown = Balance.DROWN_RUN_EVERY * 2.0
	return true


func _tick_raid(delta: float) -> void:
	_raid_age += delta
	if _satisfied():
		_end_raid()
		return
	var speed := Balance.WALK_SPEED * Balance.SOLDIER_SPEED * (Balance.BLOODLUST_SPEED if is_frenzied() else 1.0) * (Balance.CHAMPION_PACE if champion else 1.0)
	if arms == Jobs.Arms.TORCH and not _defending and _tick_torch(delta, speed):
		return
	_scan_timer -= delta
	if _scan_timer <= 0.0 or (_foe != null and not _foe_valid(_foe)):
		_scan_timer = 0.5
		_foe = _pick_foe()
	if _foe == null:
		_dest = _raid_point
		if _flat(global_position, _raid_point) < 4.0 or _walk(delta, speed):
			_raid_quiet += delta
			if _raid_quiet >= Balance.RAID_GIVE_UP:
				_end_raid()
		return
	_raid_quiet = 0.0
	var gap := _flat(global_position, _foe.global_position)
	if arms == Jobs.Arms.BOW and gap > Balance.STRIKE_REACH and gap <= Balance.ARCHER_RANGE:
		_shoot_at(_foe, delta)
		return
	if gap > Balance.STRIKE_REACH:
		if gap < 4.0:
			_lunge(_foe.global_position, speed * delta)  # The path may stop short by a wall.
		else:
			if _flat(_dest, _foe.global_position) > 1.5:
				_dest = _foe.global_position  # A new path only when they've moved.
			_walk(delta, speed)
		return
	_face(_foe.global_position)
	_model.working = false
	_model.engage()  # On guard between blows, not at work.
	_strike_timer -= delta
	if _strike_timer > 0.0:
		return
	_strike_timer = Balance.STRIKE_TIME / (Balance.CHAMPION_SPEED if champion else 1.0)
	_strike(_foe)


## Whether a good god's raider has done enough: they raid to save souls,
## not to empty villages.
func _satisfied() -> bool:
	if _defending or settlement == null or not settlement.good:
		return false
	return _raid_kills >= raid_quota or _raid_age >= raid_time_limit


func _end_raid() -> void:
	_defending = false
	relieving = null
	state = State.IDLE
	# Back to the barracks or their post, or a hunter back to the lodge.
	set_job(Jobs.Job.HUNTER if job == Jobs.Job.HUNTER else Jobs.Job.SOLDIER, work_center)


## Steps straight at [param point], for the last few metres of a chase.
func _lunge(point: Vector3, step: float) -> void:
	var to := Vector2(point.x - global_position.x, point.z - global_position.z)
	var d := minf(step * _work_rate(), to.length())
	var dir := to.normalized()
	var next := Vector3(global_position.x + dir.x * d, 0.0, global_position.z + dir.y * d)
	next.y = terrain.height_at(next.x, next.z)
	global_position = next
	_face(point)
	_model.walking = true


## A torchbearer on a raid: runs at the nearest unburnt building or field
## of the raided village and holds a torch to it for TORCH_TIME until it
## catches. Returns false when nothing is left to burn (or fire can't
## take), and they fight like anyone else.
func _tick_torch(delta: float, speed: float) -> bool:
	if FireSystem.current == null:
		return false
	if not _torchable(_torch_target):
		_torch_target = _pick_torch_target()
		_torch_timer = Balance.TORCH_TIME
	if _torch_target == null:
		return false
	_raid_quiet = 0.0
	var centre := _torch_target.global_position
	var reach := _reach_of(_torch_target) + Balance.TORCH_REACH
	var gap := _flat(global_position, centre)
	if gap > reach:
		if gap < reach + 3.0:
			_lunge(centre, speed * delta)  # The path may stop short by a wall.
		else:
			var away := Vector3(global_position.x - centre.x, 0.0, global_position.z - centre.z).normalized()
			var edge := centre + away * (reach - 0.6)
			if _flat(_dest, edge) > 1.5:
				_dest = edge
			_walk(delta, speed)
		return true
	_face(centre)
	_model.working = true
	_torch_timer -= delta * (Balance.BLOODLUST_SPEED if is_frenzied() else 1.0)
	if _torch_timer > 0.0:
		return true
	var target := _torch_target
	_torch_target = null
	if FireSystem.current.ignite(target):
		var now := Time.get_ticks_msec()
		if settlement and now - _torch_news_at >= Balance.TORCH_NEWS_GAP * 1000.0:
			_torch_news_at = now
			var victims := Settlement.owner_of(target)
			settlement.say(Quips.torched(villager_name, Settlement.building_word(target), victims.village_name if victims else ""))
	return true


## Whether [param node] is still worth a torch: there, able to burn and not
## burning already.
func _torchable(node: Node3D) -> bool:
	if node == null or not is_instance_valid(node) or node.is_queued_for_deletion() or not node.is_inside_tree():
		return false
	if not node.is_in_group("flammable") or FireSystem.current.is_burning(node):
		return false
	return node.flammability() > 0.0


## The nearest thing to burn: anything of the raided village's, or of any
## other village's near where they were sent.
func _pick_torch_target() -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		if village == null or village == settlement or village.is_converted:
			continue
		var whole := village == _raid_target
		var things: Array[Node3D] = []
		things.append_array(village.buildings)
		for store in village.stores:
			things.append(store)
		for site in village.sites:
			things.append(site)
		for thing in things:
			if not _torchable(thing):
				continue
			if not whole and _flat(thing.global_position, _raid_point) > Balance.RAID_RADIUS:
				continue
			var d := _flat(thing.global_position, global_position)
			if d < best_d:
				best_d = d
				best = thing
	return best


static func _reach_of(node: Node3D) -> float:
	return node.footprint_radius() if node.has_method("footprint_radius") else 3.0


## The watchman up on [param tower]: looks out, and shoots at any enemy
## soldier or raider within WATCHTOWER_RANGE of it.
func _keep_watch(tower: Watchtower, delta: float) -> void:
	var post := tower.platform_point()
	global_position = Vector3(post.x, post.y, post.z)
	_scan_timer -= delta
	if _scan_timer <= 0.0 or (_foe != null and not _foe_valid(_foe)):
		_scan_timer = 0.5
		_foe = _watch_foe(tower)
	if _foe != null and _foe_valid(_foe):
		_shoot_at(_foe, delta)
		return
	_model.working = false
	# Looking slowly round the country.
	var look := Time.get_ticks_msec() * 0.00025 + float(get_instance_id() % 97)
	_face(post + Vector3(cos(look), 0.0, sin(look)) * 10.0)


## The nearest enemy soldier or raider within WATCHTOWER_RANGE of [param tower].
func _watch_foe(tower: Watchtower) -> Villager:
	var best: Villager = null
	var best_d := Balance.WATCHTOWER_RANGE
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not _foe_valid(v) or not (v.is_armed_soldier() or v.is_raiding()):
			continue
		if settlement.good and v.settlement.good:
			continue  # The good gods' people don't shoot at one another.
		var d := _flat(v.global_position, tower.global_position)
		if d < best_d:
			best_d = d
			best = v
	return best


## Whether they are up a watchtower keeping watch.
func is_on_watch() -> bool:
	return is_alive() and job == Jobs.Job.SOLDIER and not recruit and state == State.WORKING and work_target is Watchtower


## Back down to the ground (a watchman whose tower has gone).
func _climb_down() -> void:
	if terrain == null or not is_alive() or is_held:
		return
	var ground := terrain.height_at(global_position.x, global_position.z)
	if global_position.y - ground > 0.5:
		global_position.y = ground


## An archer at the range looses at the butts now and then.
func _practise(range_site: ArcheryRange, delta: float) -> void:
	var butt := range_site.butt_point(get_instance_id())
	_face(butt)
	_strike_timer -= delta
	if _strike_timer > 0.0:
		return
	_strike_timer = Balance.ARCHER_DRAW_TIME * _rng.randf_range(1.5, 3.0)
	_loose(null, butt + Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.3, 0.3), 0.0))


## An archer in range: stands, draws for ARCHER_DRAW_TIME and looses an
## arrow at [param foe]; the arrow lands the blow when it arrives.
func _shoot_at(foe: Villager, delta: float) -> void:
	_face(foe.global_position)
	_model.working = true
	_strike_timer -= delta * (Balance.BLOODLUST_SPEED if is_frenzied() else 1.0)
	if _strike_timer > 0.0:
		return
	_strike_timer = Balance.ARCHER_DRAW_TIME
	_loose(foe, Vector3.ZERO)


## Looses an arrow at [param foe], or (with none) at the point [param at].
func _loose(foe: Villager, at: Vector3) -> Arrow:
	if _model:
		_model.strike()
	Sound.play(&"bow", global_position)
	var hand := global_position + Vector3.UP * 1.5 + global_basis.z * -0.4
	return Arrow.loose(get_parent(), self, hand, foe, at)


## An arrow of theirs has reached [param foe]: a fright, and sometimes a
## death, unless their god turns it aside.
func land_arrow(foe: Villager) -> void:
	if foe == null or not is_instance_valid(foe) or not foe.is_alive() or foe.is_held or foe.indoors:
		return  # Too late: it falls in the dirt.
	Sound.play(&"strike", foe.global_position, -6.0)
	foe.add_fear(0.25)
	_wound(foe, Balance.ARCHER_KILL_CHANCE * (Balance.BLOODLUST_KILL if is_frenzied() else 1.0), false)


## One blow at [param foe]: a fright, and often a death, unless their god
## turns it aside. An archer caught up close only has a knife.
func _strike(foe: Villager) -> void:
	if not foe.is_alive():
		_foe = null
		return
	if _model:
		_model.swing(&"strike", _blow_power())
	Sound.play(&"strike", global_position)
	foe.add_fear(0.3)
	var kill_chance := Balance.STRIKE_KILL_CHANCE * (Balance.BLOODLUST_KILL if is_frenzied() else 1.0)
	if champion:
		kill_chance = minf(Balance.CHAMPION_KILL * (Balance.BLOODLUST_KILL if is_frenzied() else 1.0), 0.95)
	if is_dread():
		# The thing from the arena: every blow it swings frightens all round.
		Events.terrify(foe.global_position, Balance.DREAD_FEAR, Balance.DREAD_FEAR_RADIUS, true)
	if arms == Jobs.Arms.BOW:
		kill_chance *= Balance.ARCHER_MELEE
	elif arms == Jobs.Arms.TORCH:
		kill_chance *= Balance.TORCH_MELEE
	_wound(foe, kill_chance)


## How hard their blows look: a soldier's 1, a champion's more, the dread
## champion's most.
func _blow_power() -> float:
	if is_dread():
		return 1.45
	return 1.3 if champion else 1.0


## A blow or an arrow that may kill [param foe], with [param kill_chance].
## One that doesn't is dodged or taken (a blow) or felt (an arrow).
func _wound(foe: Villager, kill_chance: float, melee := true) -> void:
	if _rng.randf() >= kill_chance:
		if foe._model and melee:
			foe._model.parry(global_position, _blow_power())
		elif foe._model:
			foe._model.hit(global_position, 0.6, 0.0)
		return
	if foe.shrug_off_blow(global_position):
		return  # It takes more than one to undo a shade.
	var guardian = foe.settlement.guardian if foe.settlement else null
	if guardian and is_instance_valid(guardian) and not is_frenzied() and guardian.shield(foe):
		if foe._model:
			foe._model.hit(global_position, 0.5)  # Turned aside, but felt.
		return
	var their_village := foe.settlement
	var by_the_good := settlement != null and settlement.good
	foe.struck_down_from = global_position  # They fall away from the blow.
	foe.die("saved" if by_the_good else "slain")
	if by_the_good and is_raiding() and their_village and not their_village.good:
		Petitions.note_raid_death(their_village)  # Roadmap 72: they'll want vengeance.
	_raid_kills += 1
	if their_village and their_village.good:
		# A good village keeps its own news quiet; the player hears of it here.
		# (The player's village announces its own dead.)
		Settlement.tell(their_village, Quips.death(foe.villager_name, "slain"))
	if GameState.current and settlement == Settlement.player:
		GameState.current.enemies_slain += 1
	_foe = null


## The nearest person of another village near the raid, or null. A
## defender only goes for armed intruders on their own village's land.
func _pick_foe() -> Villager:
	var best: Villager = null
	var best_d := INF
	if _defending:
		var home := relieving if relieving != null and is_instance_valid(relieving) and not relieving.is_converted else settlement
		for node in get_tree().get_nodes_in_group("villagers"):
			var v := node as Villager
			if not _foe_valid(v) or not (v.is_armed_intruder_in(home) or home.sighted_from_watch(v)):
				continue
			var d := _flat(v.global_position, global_position)
			if d <= Balance.RAID_CHASE and d < best_d:
				best_d = d
				best = v
		return best
	var target_alive := _raid_target != null and is_instance_valid(_raid_target) and not _raid_target.is_converted
	var merciful := settlement != null and settlement.good
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if not _foe_valid(v) or (merciful and _spared(v)):
			continue
		var d := _flat(v.global_position, global_position)
		# Anyone near where they were sent and within a chase; and the raided
		# village's own people anywhere on its land, so nobody hides at the edge.
		var near := _flat(v.global_position, _raid_point) <= Balance.RAID_RADIUS and d <= Balance.RAID_CHASE
		var hunted := target_alive and v.settlement == _raid_target and _raid_target.in_influence(v.global_position)
		if not (near or hunted):
			continue
		# The evil god's soldiers know what a village can't replace.
		var score := d - (Balance.PREY_PREFERENCE if not merciful and (v.female or v.is_child) else 0.0)
		if score < best_d:
			best_d = score
			best = v
	return best


## Whom the good god's raiders won't strike: women, children, and anyone in
## a village down to its last few. Mercy will be their undoing. Merciless
## raids (IslandRules) spare only the last few.
static func _spared(v: Villager) -> bool:
	if (v.female or v.is_child) and IslandRules.raiders_spare_the_weak():
		return true
	return v.settlement != null and v.settlement.living_count() <= Balance.GOOD_MERCY_FLOOR


## Whether this is someone else's soldier (or raider) on [param village]'s
## land.
func is_armed_intruder_in(village: Settlement) -> bool:
	if village == null or settlement == village or not is_alive() or is_held:
		return false
	if Alliance.allied(settlement, village):
		return false  # A sister's spears are welcome (roadmap 75).
	if not is_armed_soldier() and state != State.RAIDING:
		return false
	return village.in_influence(global_position)


func _foe_valid(v: Villager) -> bool:
	return v != null and is_instance_valid(v) and v.is_alive() and not v.is_held and not v.indoors \
		and v.settlement != null and v.settlement != settlement and not Alliance.allied(settlement, v.settlement)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- Simulation ---------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not is_held:
		_since_handled += delta
	smarting = maxf(smarting - delta, 0.0)
	if state == State.DEAD:
		# The burial grace runs only while the body lies still and untouched.
		dead_for = 0.0 if is_held or linear_velocity.length() > 0.5 else dead_for + delta
	if state == State.AIRBORNE or (state == State.DEAD and not freeze):
		super(delta)
		if state == State.AIRBORNE:
			if _landed:
				# Tumbling bodies would roll on for ages; let them skid to a halt.
				linear_damp = maxf(linear_damp, 2.0)
				angular_damp = maxf(angular_damp, 6.0)
			_check_rest(delta)
		return
	if is_held or not is_alive():
		return
	tick(delta)
	_make_noise(delta)


## The sounds of a working day: tools at work, and coughing.
func _make_noise(delta: float) -> void:
	if burning:
		_scream_in -= delta
		if _scream_in <= 0.0:
			_scream_in = _rng.randf_range(1.6, 2.8)
			say(&"scream")
		return
	if health == Health.SICK and not indoors and _rng.randf() < delta * 0.12:
		say(&"cough")
	if not _model.working:
		_work_noise = 0.0
		return
	_work_noise -= delta
	if _work_noise > 0.0:
		return
	_work_noise = _rng.randf_range(0.55, 0.9)
	var noise := &""
	if state == State.FIREFIGHTING:
		noise = &"beat"
	elif state == State.BURYING:
		noise = &"dig"
	elif state == State.SLAUGHTERING:
		noise = &"bleat"
	elif state == State.HAULING:
		noise = &"dig"
	elif state == State.REPAIRING:
		noise = &"hammer"
	else:
		match job:
			Jobs.Job.MORTICIAN:
				noise = &"stitch"
			Jobs.Job.MASON:
				noise = &"quarry"
			Jobs.Job.BOATWRIGHT:
				noise = &"chop"
			Jobs.Job.WOODCUTTER:
				noise = &"chop"
			Jobs.Job.QUARRIER:
				noise = &"quarry"
			Jobs.Job.BUILDER:
				noise = &"hammer"
			Jobs.Job.FARMER:
				noise = &"dig"
	if noise != &"":
		Sound.play(noise, global_position)


## Advances this villager's behaviour by [param delta] seconds.
## Goes into a Bloodlust frenzy for [param seconds].
func frenzy(seconds: float) -> void:
	if not is_alive() or undead:
		return
	frenzy_time = maxf(frenzy_time, seconds)
	fear = 0.0
	_model.set_frenzy(true)


func is_frenzied() -> bool:
	return frenzy_time > 0.0 and is_alive()


func tick(delta: float) -> void:
	_shun_cooldown -= delta
	if frenzy_time > 0.0:
		frenzy_time -= delta
		fear = 0.0  # Nothing frightens them now.
		if frenzy_time <= 0.0:
			_model.set_frenzy(false)
	_model.walking = false
	_model.working = false
	_model.work_animation = &"work"
	_model.set_mood(fear, despair, broken)
	_model.set_hope(1.0 if missionary else hope)
	_model.set_zeal(0.0 if spy_for else devotion, zealot and spy_for == null)  # A spy hides it.
	_model.leisure = &""
	_model.sneaking = state == State.DEED and deed in [Deed.ARSON, Deed.KIDNAP]
	_model.sneak_pace = VillagerModel.SNEAK_PACE
	if state != State.FIREFIGHTING:
		_drop_bucket()
	if champion and champion_wounds > 0:
		_champion_heal -= delta
		if _champion_heal <= 0.0:
			champion_wounds -= 1
			_champion_heal = Balance.CHAMPION_HEAL
	if aboard != null:
		if is_instance_valid(aboard) and aboard.passengers.has(self):
			global_position = aboard.seat_of(self)
			rotation.y = aboard.rotation.y
			if aboard is FishingCanoe:
				_model.leisure = (aboard as FishingCanoe).clip_for(self)
			return
		aboard = null
		_path_dest = Vector3.INF
	if leisure != Leisure.NONE and (state != State.IDLE or job != Jobs.Job.NONE or broken or burning or is_held):
		end_leisure()  # Taken away from it: an order, a fire, the hand.
	idle_for = idle_for + delta if state == State.IDLE and job == Jobs.Job.NONE else 0.0
	play_rest = maxf(play_rest - delta, 0.0)
	_cheer = maxf(_cheer - delta, 0.0)
	if _sleeping_rough and (state != State.SLEEPING or burning):
		_rouse()  # Grabbed, set alight, or sent off: up they get.
	if burning and state == State.SLEEPING:
		state = State.MOVING
	if burning and _is_on_foot():
		_tick_burning(delta)
		return
	_food_check -= delta
	if _food_check <= 0.0:
		_food_check = Balance.FOOD_CHECK_INTERVAL
		if state in [State.IDLE, State.TO_WORK, State.WORKING, State.ROUTINE]:
			if needs_food() and not (state == State.ROUTINE and routine == Routine.MEAL):
				_go_for_food()
			elif wants_sleep():
				_go_to_bed()
	_shelter_check -= delta
	if _shelter_check <= 0.0:
		_shelter_check = 1.0
		if in_downpour() and can_shelter():
			go_shelter()
	match state:
		State.IDLE:
			_tick_idle(delta)
		State.TO_WORK:
			if not _works_open_ground() and not _site_valid():
				_next_task()
			elif _walk(delta, Balance.WALK_SPEED * _pace()):
				if job == Jobs.Job.FISHER and canoe != null:
					# Down at the canoe (roadmap 79): in they get.
					if not is_instance_valid(canoe) or not canoe.board(self):
						canoe = null
						_next_task()
					return
				state = State.WORKING
				_timer = Jobs.work_time(job)
				if job == Jobs.Job.FORAGER:
					_model.work_animation = _model.clip_or(&"forage", &"dig")  # WI-83.
				if work_target:
					_face(work_target.global_position)
				if recruit and job == Jobs.Job.SOLDIER and Jobs.arms_at(work_target) >= 0:
					arms = Jobs.arms_at(work_target) as Jobs.Arms
					_take_up_arms()
				if work_target is Watchtower and job == Jobs.Job.SOLDIER:
					global_position = (work_target as Watchtower).platform_point()  # Up the ladder.
		State.WORKING:
			if job != Jobs.Job.NONE:
				var before := float(trade_time.get(job, 0.0))
				trade_time[job] = before + delta
				if before < Balance.MASTER_TIME and before + delta >= Balance.MASTER_TIME and settlement:
					settlement.say(Quips.became_master(villager_name, Jobs.job_name(job).to_lower()))
			if broken or (not _works_open_ground() and not _site_valid()):
				_climb_down()
				_next_task()
				return
			_model.working = true
			if job == Jobs.Job.BUILDER:
				_tick_building(delta)
				return
			if job == Jobs.Job.SOLDIER:
				if work_target is Brazier:
					_face(work_target.global_position)  # Waiting round the fire.
					return
				if work_target is ArcheryRange:
					_practise(work_target as ArcheryRange, delta)
					return
				if work_target is Watchtower:
					_keep_watch(work_target as Watchtower, delta)
					return
				_face(work_target.global_position + work_target.global_basis.z * 20.0)
				return  # Drilling.
			if job == Jobs.Job.MORTICIAN:
				_tick_mortician(delta)
				return
			if job == Jobs.Job.GRAVEDIGGER:
				_tick_gravedigger(delta)
				return
			if job == Jobs.Job.HUNTER:
				_tick_hunter(delta)
				return
			if job == Jobs.Job.HEALER:
				_tick_healer(delta)
				return
			if job == Jobs.Job.BOATWRIGHT:
				var yard := work_target as Shipyard
				_face(yard.hull_point())
				_model.work_animation = &"adze"  # WI-82; the model falls back to `work`.
				_model.working = yard.labour(self, delta * _work_rate())
				return
			if job == Jobs.Job.MASON:
				var monument := work_target as Monument
				_face(monument.global_position)
				monument.labour(self, delta * _work_rate())
				return
			if job == Jobs.Job.WORSHIPPER or job == Jobs.Job.CELEBRANT:
				_face(work_target.global_position)
				var rate := Balance.BELIEF_PER_WORSHIPPER if job == Jobs.Job.WORSHIPPER else Balance.BELIEF_PER_CELEBRANT
				settlement.add_belief(rate * settlement.worship_multiplier(self) * delta)
				return
			_timer -= delta * _work_rate()
			if _timer <= 0.0:
				_finish_work()
		State.TO_STORE:
			if settlement == null or not _drop_valid():
				_go_to_store()  # Gone: somewhere else, or nowhere (idle).
			elif _walk(delta, (Balance.CARRY_SPEED if carrying != "" else Balance.WALK_SPEED) * _pace()):
				_drop_off()
		State.FIREFIGHTING:
			_tick_firefighting(delta)
		State.BURYING:
			_tick_burying(delta)
		State.SLAUGHTERING:
			_tick_slaughtering(delta)
		State.HAULING:
			_tick_hauling(delta)
		State.REPAIRING:
			_tick_repairing(delta)
		State.MOURNING:
			_tick_mourning(delta)
		State.RIOTING:
			_tick_riot(delta)
		State.ROUTINE:
			_tick_routine(delta)
		State.VOLUNTEERING:
			_tick_volunteering(delta)
		State.CEREMONY:
			_tick_ceremony(delta)
		State.SHELTERING:
			_tick_sheltering(delta)
		State.MOVING:
			if _walk(delta, Balance.WALK_SPEED):
				state = State.IDLE
				_timer = _rng.randf_range(2.0, 5.0)
				if _jail != null:
					var jail := _jail
					_jail = null
					# Only at its gate: a march cut short (a flight from a
					# raider, a shun) ends wherever they stopped, free.
					if is_instance_valid(jail) and not jail.is_queued_for_deletion() and _flat(global_position, jail.gate_point()) < 3.0 and jail.accept(self):
						return
		State.FETCHING:
			if not _site_valid() or settlement == null or not _drop_valid():
				_next_task()
			elif _walk(delta, Balance.WALK_SPEED):
				_pick_up_materials()
		State.DELIVERING:
			if not _site_valid():
				_next_task()  # Carrying, so this takes the load back to the store.
			elif _walk(delta, Balance.CARRY_SPEED):
				_hand_over_materials()
		State.PLACING:
			_tick_placing(delta)
		State.RAIDING:
			_tick_raid(delta)
		State.DEED:
			_tick_deed(delta)
		State.TORMENTED, State.FIGHTING, State.IMPRISONED:
			_tick_confined(delta)
		State.TRYST:
			_tick_tryst(delta)
		State.SLEEPING:
			_tick_sleeping(delta)
		State.OFFERED:
			if not _altar_valid():
				# The altar is gone (burned, demolished): climb down, and
				# back to work.
				_altar = null
				rotation = Vector3(0.0, rotation.y, 0.0)
				_stand_up()
				set_job(_job_before_offering, _center_before_offering)


## Standing or walking about (not held, flying or dead).
func is_on_foot() -> bool:
	return _is_on_foot()


func _is_on_foot() -> bool:
	if indoors:
		return false
	return state in [State.TRYST, State.IDLE, State.TO_WORK, State.WORKING, State.TO_STORE, State.MOVING, State.FETCHING, State.DELIVERING, State.RAIDING, State.FIREFIGHTING, State.BURYING, State.SLAUGHTERING, State.HAULING, State.REPAIRING, State.MOURNING, State.RIOTING, State.VOLUNTEERING, State.SLEEPING, State.CEREMONY, State.DEED, State.ROUTINE]


func _next_task() -> void:
	if indoors:
		return  # They'll see to it when they come out.
	_wandering = false
	if burning:
		# On fire, nothing else matters: keep running.
		if _is_on_foot():
			state = State.MOVING
		_panic_target()
		return
	if carrying == "body":
		_carry_body_in()
		return
	if carrying != "":
		_go_to_store()
		return
	if needs_food():
		_go_for_food()
		return
	if wants_sleep():
		_go_to_bed()
		return
	if broken and carrying == "":
		state = State.IDLE
		return
	if _bedridden():
		if _flat(global_position, _sick_spot()) > (1.0 if _sickbed_valid() else 3.0) or (not _sickbed_valid() and settlement and settlement.pest_house_with_bed(global_position)):
			_go_home_sick()
		else:
			_release_site()
			state = State.IDLE
			_search_cooldown = Balance.WORK_RETRY_DELAY
		return
	if job == Jobs.Job.NONE or not _find_work():
		state = State.IDLE
		_search_cooldown = Balance.WORK_RETRY_DELAY
		if job != Jobs.Job.NONE:
			_work_misses += 1
			if _work_misses >= Balance.WORK_GIVE_UP_TRIES and _gives_up_job():
				set_job(Jobs.Job.NONE, global_position)  # Nothing left to do it with: free for other work.
		return
	_work_misses = 0
	if job == Jobs.Job.BUILDER:
		_plan_building()
		return
	state = State.TO_WORK


## Whether a worker whose work is gone lays the trade down: not soldiers,
## nor those who live off the land (there's always more of it somewhere),
## nor a farmer while any field of theirs stands, even fallow.
func _gives_up_job() -> bool:
	if job in [Jobs.Job.NONE, Jobs.Job.SOLDIER, Jobs.Job.HUNTER, Jobs.Job.FISHER, Jobs.Job.FORAGER] or champion or spectral or undead:
		return false
	if job == Jobs.Job.FARMER and settlement:
		for child in settlement.get_children():
			if child is Field and not child.is_queued_for_deletion():
				return false
	return true


func _find_work() -> bool:
	if spectral:
		return false  # A shade needs no drill: it waits where it was called.
	if job == Jobs.Job.FISHER:
		# The hut's canoe wants a crew (roadmap 79).
		var crewing := FishingCanoe.wanting_crew(get_tree(), self)
		if crewing:
			crewing.sign_on(self)
			canoe = crewing
			_dest = crewing.board_point()
			return true
		# Spread fishers out along the coast near their work centre.
		var around := work_center + Vector3(_rng.randf_range(-12, 12), 0.0, _rng.randf_range(-12, 12))
		var spot := terrain.nearest_shore(around, Balance.FISH_SEARCH_RADIUS)
		if spot == Vector3.INF:
			return false
		_dest = spot
		return true
	if job == Jobs.Job.FORAGER:
		var patch := _forage_spot()
		if patch == Vector3.INF:
			return false
		_dest = patch
		return true
	if not _site_valid():
		_release_site()
		# Builders go wherever there is building to do.
		var radius := INF if job == Jobs.Job.BUILDER else Balance.WORK_SEARCH_RADIUS
		var site := Jobs.find_site(get_tree(), job, work_center, radius, self)
		if site == null:
			return false
		_claim(site)
	_dest = Jobs.work_position(work_target, global_position, _rng)
	return true


func _finish_work() -> void:
	var got := 0
	match job:
		Jobs.Job.FISHER:
			# The shallows freeze in a cold snap: little or nothing comes up.
			var ice := Weather.current.cold if Weather.current else 0.0
			# A seal colony nearby takes its share (roadmap 78), and the catch
			# comes from the nearest shoal in reach of the beach (79).
			var seals := Wildlife.seal_share_at(global_position)
			var shoal := FishShoal.nearest(get_tree(), global_position, Balance.SHOAL_SHORE_REACH)
			var want := roundi(Balance.FISH_LOAD * (1.0 - ice) * seals)
			if shoal:
				got = shoal.take(want)
			elif get_tree().get_node_count_in_group("fish_shoals") == 0:
				got = want  # A sea with no shoals in it at all (an old game).
			else:
				got = roundi(want * Balance.SHORE_FISH_BARE)
				if Wildlife.current:
					Wildlife.current.grumble(settlement, "fished_out", Quips.fished_out())
			if seals < 1.0 and Wildlife.current:
				Wildlife.current.grumble(settlement, "seals", Quips.seals_at_catch())
		Jobs.Job.FORAGER:
			got = Balance.FORAGE_FOOD
			if _forage_woods and _rng.randf() < Balance.FORAGE_HERB_CHANCE:
				_herbs = 1
		Jobs.Job.FARMER:
			var field := work_target as Field
			got = roundi(Balance.FARM_LOAD * (field.yield_factor() if field and is_instance_valid(field) else 1.0))
			var nibbled := Wildlife.nibble_at(field.global_position) if field and is_instance_valid(field) else 1.0
			if nibbled <= 0.9 and Wildlife.current:
				Wildlife.current.grumble(settlement, "rabbits", Quips.rabbits_at_harvest(roundi((1.0 - nibbled) * 100.0)))
		_:
			if _site_valid() and work_target.has_method("take"):
				got = work_target.take(Balance.GATHER_LOAD)
	if got > 0:
		carrying = Jobs.resource_of(job)
		carry_amount = got
		_model.set_carry(_carry_look())
		_go_to_store()
	else:
		_next_task()


# --- Building -----------------------------------------------------------

## Decides what a builder with a site does next: fetch whatever is still
## missing, or go and build if everything is there (or on its way).
func _plan_building() -> void:
	var site := work_target as ConstructionSite
	var need := "" if site.materials_complete() else site.next_need()
	if need == "":
		_dest = Jobs.work_position(site, global_position, _rng)
		state = State.TO_WORK
		return
	_drop_at = settlement.drop_for(global_position, need) if settlement else null
	if _drop_at == null:
		state = State.IDLE
		_search_cooldown = Balance.WORK_RETRY_DELAY
		return
	if settlement.stock.get(need, 0) <= 0:
		_wait_for(need)
		return
	_fetch_kind = need
	_fetch_amount = mini(Balance.CARRY_CAPACITY, site.unclaimed(need))
	site.reserve(self, _fetch_kind, _fetch_amount)
	_dest = _drop_at.deposit_point(global_position)
	state = State.FETCHING


func _pick_up_materials() -> void:
	if _drop_at is Storehouse:
		take_rations()  # Lunch, while they're here.
	var site := work_target as ConstructionSite
	var got := settlement.take_resource(_fetch_kind, _fetch_amount)
	if got <= 0:
		site.cancel(self)
		_wait_for(_fetch_kind)
		return
	site.reserve(self, _fetch_kind, got)
	carrying = _fetch_kind
	carry_amount = got
	_model.set_carry(_carry_look())
	_dest = Jobs.work_position(site, global_position, _rng)
	state = State.DELIVERING


func _hand_over_materials() -> void:
	var site := work_target as ConstructionSite
	var used := site.deliver(self, carrying, carry_amount)
	carry_amount -= used
	if carry_amount <= 0:
		carrying = ""
		carry_amount = 0
		_model.set_carry("")
	_face(site.global_position)
	_next_task()  # Any surplus goes back to the store.


func _tick_building(delta: float) -> void:
	var site := work_target as ConstructionSite
	if site.materials_complete():
		site.add_work(delta * _work_rate())
	elif site.next_need() != "":
		_next_task()  # Nobody is bringing what's missing; go and get it.


## Fear makes people hurry.
func _work_rate() -> float:
	var rate := settlement.work_multiplier(self) if settlement else 1.0
	if is_master():
		rate *= 1.0 + Balance.MASTER_BONUS
	if pupil and is_instance_valid(pupil) and pupil.apprentice_to == self and pupil.is_alive() \
			and _flat(pupil.global_position, global_position) <= Balance.APPRENTICE_REACH:
		rate *= 1.0 + Balance.APPRENTICE_HELP  # A second pair of small hands.
	if health == Health.SICK:
		rate *= Balance.PLAGUE_WORK_RATE
	if undead:
		rate *= Balance.UNDEAD_WORK_RATE
	elif is_elder():
		rate *= Balance.ELDER_WORK_RATE
	return rate


## The store is out of [param resource]: stand about and try again later.
func _wait_for(resource: String) -> void:
	state = State.IDLE
	_search_cooldown = Balance.WORK_RETRY_DELAY
	settlement.report_shortage(resource)


## Out of food and getting peckish, with a store that has some: time to
## fetch more. The undead, the sick abed, the offered, a missionary at work
## and anyone indoors go without for now.
func needs_food() -> bool:
	if not is_alive() or undead or indoors or missionary or rations > 0 or hunger < Balance.FETCH_FOOD_AT:
		return false
	if is_held or _bedridden() or settlement == null:
		return false
	return settlement.stock.get("food", 0) >= Balance.FOOD_PER_MEAL and settlement.store_for(global_position) != null


func _go_for_food() -> void:
	_end_routine()
	_release_site()
	_wandering = false
	_go_to_store()  # Empty-handed: they collect their meals on arrival.


## At the store: fills their pockets up to Balance.RATION_MEALS meals, as far
## as the store goes. Returns how many meals they took.
func take_rations() -> int:
	if undead or settlement == null:
		return 0
	var want := Balance.RATION_MEALS - rations
	if want <= 0:
		return 0
	var meals := mini(want, settlement.stock.get("food", 0) / Balance.FOOD_PER_MEAL)
	if meals <= 0:
		return 0
	settlement.take_resource("food", meals * Balance.FOOD_PER_MEAL)
	rations += meals
	return meals


## Off to drop their load (at the store, or a camp or quarry that takes it),
## or empty-handed to the store for food.
func _go_to_store() -> void:
	if deliver_to != null and (not is_instance_valid(deliver_to) or carrying == "" or not Alliance.allied(settlement, Settlement.owner_of(deliver_to))):
		deliver_to = null  # Fallen, kidnapped, or nothing left to bring.
	_drop_at = deliver_to if deliver_to else (settlement.drop_for(global_position, carrying, job) if settlement else null)
	if _drop_at == null:
		state = State.IDLE
		return
	_dest = _drop_at.deposit_point(global_position)
	state = State.TO_STORE


func _drop_valid() -> bool:
	return _drop_at != null and is_instance_valid(_drop_at) and not _drop_at.is_queued_for_deletion()


## At the drop: the load goes into the village's stock. Only a store has
## food to top up their pockets with; at a woodcutter's camp, they plant a
## sapling for the tree they took.
func _drop_off() -> void:
	if carrying != "":
		Sound.play(&"deliver", global_position)
	var banked := carry_amount
	if _drop_at is FishingHut and carrying == "food":
		banked -= (_drop_at as FishingHut).dry(carry_amount)  # Half on the rack (79).
	var bank := settlement
	if deliver_to != null and _drop_at == deliver_to:
		var sister := Settlement.owner_of(deliver_to)
		if sister and Alliance.allied(settlement, sister):
			bank = sister
			Alliance.delivered(self, sister, carrying, banked)
	deliver_to = null
	bank.add_resource(carrying, banked)
	if _herbs > 0:
		settlement.add_resource("herbs", _herbs)
		_herbs = 0
	var brought := carrying
	carrying = ""
	carry_amount = 0
	_model.set_carry("")
	if _drop_at is HuntingLodge and brought == "food" and job == Jobs.Job.HUNTER:
		(_drop_at as HuntingLodge).took_kill()
	if _drop_at is LumberCamp and brought == "wood":
		(_drop_at as LumberCamp).replant()
	if _drop_at is Storehouse:
		take_rations()
	_next_task()


func _tick_idle(delta: float) -> void:
	if broken:
		return  # Sits and stares.
	if _bedridden():
		_search_cooldown -= delta
		if _search_cooldown <= 0.0:
			_next_task()  # Back by the door if they wandered off.
		return  # Lies about coughing.
	if apprentice_to:
		_tick_apprentice(delta)
		return
	if leisure != Leisure.NONE:
		_tick_leisure(delta)
		return
	if job != Jobs.Job.NONE:
		_search_cooldown -= delta
		if _search_cooldown <= 0.0:
			_next_task()
			if state != State.IDLE:
				return
	if _wandering:
		if _walk(delta, Balance.SHELTER_SPEED if _sheltering else Balance.WANDER_SPEED):
			_wandering = false
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = _rng.randf_range(3.0, 7.0)
		_sheltering = _caught_in_rain()
		if _sheltering:
			# Nothing to do and wet: home, to huddle under the eaves.
			if _flat(global_position, home.door_point()) > 2.5:
				_dest = home.door_point() + Vector3(_rng.randf_range(-1.5, 1.5), 0.0, _rng.randf_range(0.0, 1.0))
				_wandering = true
			return
		var a := _rng.randf() * TAU
		var r := _rng.randf() * Balance.WANDER_RADIUS
		var p := work_center + Vector3(cos(a) * r, 0.0, sin(a) * r)
		if terrain.height_at(p.x, p.z) > 0.2:
			_dest = p
			_wandering = true


# --- The day's shape (roadmap 80) ---------------------------------------

## Whether [param kind] has been done today ([param day]).
func did_today(kind: Routine, day: int) -> bool:
	return int(_routine_days.get(kind, -1)) == day


## Stops for [param kind] at [param spot] beside [param at] (the well, the
## store) for [param seconds], on [param day]: on the way to work, at
## work, or standing about. Returns whether they stopped.
func begin_routine(kind: Routine, at: Node3D, spot: Vector3, seconds: float, day: int) -> bool:
	if not is_alive() or undead or broken or burning or is_held or indoors or carrying != "" or aboard or _bedridden():
		return false  # The sick stay put: quarantine holds through the morning.
	if state not in [State.IDLE, State.TO_WORK, State.WORKING] or is_preacher() or recruit:
		return false
	end_leisure()
	_wandering = false  # Their place at work is kept: they're coming back.
	_routine_days[kind] = day
	routine = kind
	routine_at = at
	_routine_spot = spot
	if terrain:
		_routine_spot.y = terrain.height_at(spot.x, spot.z)
	_routine_left = seconds
	_routine_deadline = seconds + Balance.ROUTINE_GRACE
	_routine_best = INF
	_routine_stall = 0.0
	_dest = _routine_spot
	_model.working = false
	_model.leisure = &""
	state = State.ROUTINE
	return true


func _tick_routine(delta: float) -> void:
	if routine == Routine.NONE or not is_instance_valid(routine_at) or routine_at.is_queued_for_deletion():
		_end_routine()
		_next_task()
		return
	_routine_deadline -= delta
	if _routine_deadline <= 0.0:
		_end_routine()  # Couldn't get there, or kept from it: on with the day.
		_next_task()
		return
	var gap := _flat(global_position, _routine_spot)
	if gap < _routine_best - 0.1:
		_routine_best = gap
		_routine_stall = 0.0
	else:
		_routine_stall += delta
	var stalled := _routine_stall > 1.0 and gap < 8.0
	if gap > 2.5 and not stalled and not _walk(delta, Balance.WALK_SPEED):
		return
	if gap > 0.4:
		# The last few steps straight in: the map's cells stop short of a
		# well's rim.
		var step := minf(Balance.WALK_SPEED * delta, gap)
		var dir := Vector3(_routine_spot.x - global_position.x, 0.0, _routine_spot.z - global_position.z).normalized()
		var next := global_position + dir * step
		next.y = terrain.height_at(next.x, next.z) if terrain else next.y
		global_position = next
		rotation = Vector3(0.0, atan2(-dir.x, -dir.z), 0.0)
		_model.walking = true
		return
	_face(routine_at.global_position)
	_model.leisure = ROUTINE_POSES[routine]
	_routine_left -= delta
	if _routine_left > 0.0:
		return
	if routine == Routine.MEAL and settlement and settlement.take_resource("food", 1) > 0:
		hunger = minf(hunger, 0.0)  # Fed for a while.
	_end_routine()
	_next_task()


const ROUTINE_POSES := {Routine.WELL: &"wash", Routine.MEAL: &"eat", Routine.PETITION: &"plead", Routine.DAZED: &"mope", Routine.ARRIVE: &"idle"}


## Breaks off the routine (a petition answered) and goes back to work.
func end_routine() -> void:
	if state != State.ROUTINE:
		return
	_end_routine()
	_next_task()


func _end_routine() -> void:
	if routine == Routine.NONE:
		return
	routine = Routine.NONE
	routine_at = null
	_routine_spot = Vector3.INF
	if _model:
		_model.leisure = &""
	if state == State.ROUTINE:
		state = State.IDLE


# --- Leisure (VillageLife) ----------------------------------------------

## Starts [param kind] of leisure in [param g] (or alone), at or towards
## [param spot].
func begin_leisure(kind: Leisure, g: VillageLife.Gathering, spot: Vector3) -> void:
	if leisure != Leisure.NONE:
		end_leisure()
	leisure = kind
	gathering = g
	_leisure_spot = spot
	_leisure_phase = 0
	_leisure_timer = 0.0
	_wandering = false
	_dest = spot


## Back to plain idleness (the show is over, or they were called away).
func end_leisure() -> void:
	if leisure == Leisure.NONE:
		return
	if leisure == Leisure.PLAY:
		play_rest = Balance.PLAY_REST
	leisure = Leisure.NONE
	gathering = null
	_wandering = false
	_timer = _rng.randf_range(1.0, 3.0)


## Drumming or telling, in place in front of an audience.
func is_performing() -> bool:
	return leisure == Leisure.PERFORM and _leisure_phase == 1


## In an audience, laughing or cheering for a moment.
func cheer() -> void:
	_cheer = 1.3


func _tick_leisure(delta: float) -> void:
	match leisure:
		Leisure.PERFORM:
			if _leisure_phase == 0:
				if _walk(delta, Balance.WALK_SPEED):
					_leisure_phase = 1
				return
			var kind := gathering.kind if gathering else VillageLife.Gathering.Kind.STORY
			_model.leisure = &"drum" if kind == VillageLife.Gathering.Kind.DRUM else &"tell"
			# Playing to the crowd: turning slowly from one side to the other.
			_leisure_timer += delta
			rotation.y += sin(_leisure_timer * 0.6) * 0.4 * delta
		Leisure.WATCH:
			if _leisure_phase == 0:
				if _walk(delta, Balance.WALK_SPEED):
					_leisure_phase = 1
				return
			if gathering and gathering.kind == VillageLife.Gathering.Kind.SPECTACLE:
				_face(gathering.spot)
				_model.leisure = &"cheer" if _cheer > 0.0 else &""  # On their feet to see.
				return
			if gathering:
				_face(gathering.spot)
				if gathering.performer and is_instance_valid(gathering.performer) and gathering.performer.is_performing():
					fear = maxf(fear - Balance.SHOW_FEAR_RELIEF * delta, 0.0)
					despair = maxf(despair - Balance.SHOW_DESPAIR_RELIEF * delta, 0.0)
			_model.leisure = &"cheer" if _cheer > 0.0 else &"listen"
		Leisure.SIT:
			# By the door at dusk (roadmap 80), looking out over the village.
			if _leisure_phase == 0:
				if _walk(delta, Balance.WALK_SPEED):
					_leisure_phase = 1
				return
			if has_home():
				_face(global_position + (global_position - home.global_position))
			_model.leisure = &"sit"
		Leisure.PLAY:
			# Chase: dashing from spot to spot round their playground.
			_leisure_timer -= delta
			if _leisure_timer <= 0.0:
				_leisure_timer = _rng.randf_range(0.8, 1.8)
				var a := _rng.randf() * TAU
				var p := _leisure_spot + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(1.5, 6.0)
				if terrain.height_at(p.x, p.z) > 0.3:
					_dest = p
			_walk(delta, Balance.PLAY_SPEED)
			_model.leisure = &"play"
		Leisure.EXPLORE:
			match _leisure_phase:
				0:
					if _walk(delta, Balance.WALK_SPEED):
						_leisure_phase = 1
						_leisure_timer = _rng.randf_range(6.0, 10.0)
				1:
					# Looking about at the view.
					_leisure_timer -= delta
					rotation.y += delta * 0.9
					if _leisure_timer <= 0.0:
						_leisure_phase = 2
						var back := settlement.storehouse.global_position if settlement and settlement.storehouse else work_center
						_dest = back + Vector3(_rng.randf_range(-6.0, 6.0), 0.0, _rng.randf_range(-6.0, 6.0))
				2:
					if _walk(delta, Balance.WALK_SPEED):
						if VillageLife.current:
							VillageLife.current.explorer_back(self)
						end_leisure()


func _tick_placing(delta: float) -> void:
	_timer -= delta
	var t := 1.0 - clampf(_timer / PLACE_TIME, 0.0, 1.0)
	global_position = _place_from.lerp(_place_to, t * t)
	if _timer <= 0.0:
		if _altar_valid():
			_lie_on_altar()
		elif _gibbet_valid():
			var gibbet := _gibbet
			_gibbet = null
			if not gibbet.hang(self):
				_set_down_beside(gibbet.global_position + gibbet.global_basis.z * 1.8)
		elif _send_valid():
			var into := _send_to
			_send_to = null
			if not into.accept(self):
				_set_down_beside(into.call("release_point", self))
		elif _gibbet != null or _send_to != null:
			# Meant for the gibbet, the pit or the ring, but it was taken
			# (or went) before they got there.
			var meant: Node3D = _gibbet if _gibbet != null else _send_to
			_gibbet = null
			_send_to = null
			var at := Vector3(global_position.x, 0.0, global_position.z)
			if is_instance_valid(meant) and not meant.is_queued_for_deletion():
				at = meant.call("release_point", self) if meant.has_method("release_point") else meant.global_position + meant.global_basis.z * 1.8
			_set_down_beside(at)
		else:
			var reprieved := _altar != null  # Meant for an altar that has gone.
			_altar = null
			_stand_up()
			if reprieved:
				set_job(_job_before_offering, _center_before_offering)


## Meant for the gibbet, the pit or the ring, but someone else got there
## first (a handful dropped at once): set down beside it instead, and taken
## as an ordinary drop there (a job, or a captive kept).
func _set_down_beside(at: Vector3) -> void:
	global_position = at
	_stand_up()
	if is_alive():
		Jobs.assign_from_drop(self, global_position)
		hang_from(null)
		send_to(null)


## Walks towards _dest along a path. Returns true on arrival (or on
## giving up).
func _walk(delta: float, speed: float) -> bool:
	var pos := global_position
	var nav := terrain.nav()
	var replan := _path_dest != _dest
	if not replan and _path_version != nav.version:
		# The map changed (a building placed, finished or burned): everyone
		# re-plans, but not all in the same frame.
		if _replan_wait < 0.0:
			_replan_wait = _rng.randf() * 0.6
		_replan_wait -= delta
		replan = _replan_wait <= 0.0
	if replan:
		_replan_wait = -1.0
		# Over the sea: walk to the shore and wait for a boat instead.
		_pickup = Fleet.current.crossing(self, pos, _dest) if Fleet.current else Vector3.INF
		_path = nav.find_path(pos, _dest if _pickup == Vector3.INF else _pickup)
		_path_index = 0
		_path_dest = _dest
		_path_version = nav.version
		_progress_best = INF
		_progress_time = 0.0
	var target := _dest if _pickup == Vector3.INF else _pickup
	var last_leg := true
	while _path_index < _path.size():
		target = _path[_path_index]
		last_leg = _path_index == _path.size() - 1
		if last_leg or Vector2(target.x - pos.x, target.z - pos.z).length() > WAYPOINT_DISTANCE:
			break
		_path_index += 1
	var to := Vector2(target.x - pos.x, target.z - pos.z)
	var dist := to.length()
	if last_leg and dist <= ARRIVE_DISTANCE:
		_stuck_time = 0.0
		if _pickup != Vector3.INF:
			return false  # On the shore, waiting for the boat.
		_path_dest = Vector3.INF
		return true
	var dir := to / dist
	if not last_leg or dist > 2.0:
		dir = _sidestep(dir)
	if _path.is_empty() or last_leg:
		dir = _steer(dir, pos)
	if dir == Vector2.ZERO:
		_stuck_time += delta
		if _stuck_time > (2.0 if _pickup == Vector3.INF else 10.0):
			_stuck_time = 0.0
			_path_dest = Vector3.INF
			if _pickup != Vector3.INF and Fleet.current:
				Fleet.current.cancel(self)  # Can't reach the shore: give up.
			_pickup = Vector3.INF
			return true
		return false
	_stuck_time = 0.0
	# Steering that circles or jitters without getting any closer (a spot
	# hard by a wall, a crowd at a door) counts as getting there.
	if _pickup == Vector3.INF:
		if _progress_index != _path_index:
			_progress_index = _path_index  # A new waypoint: measured afresh.
			_progress_best = INF
		if dist < _progress_best - Balance.WALK_PROGRESS:
			_progress_best = dist
			_progress_time = 0.0
		else:
			_progress_time += delta
			if _progress_time > Balance.WALK_NO_PROGRESS:
				_progress_time = 0.0
				_progress_best = INF
				_path_dest = Vector3.INF
				return true
	# Worn paths are quicker going.
	var trodden := 1.0 + Balance.PATH_SPEED_BONUS * terrain.path_at(pos.x, pos.z)
	var step := minf(speed * _work_rate() * trodden * delta, dist)
	var next := Vector3(pos.x + dir.x * step, 0.0, pos.z + dir.y * step)
	next.y = terrain.height_at(next.x, next.z)
	global_position = next
	_stride += step
	if _stride >= Balance.PATH_STRIDE and not undead:
		_stride = 0.0
		terrain.tread(next)
	rotation = Vector3(0.0, atan2(-dir.x, -dir.y), 0.0)
	_model.walking = true
	return false


## Leans [param dir] away from anyone in the way. Never turns a walker
## round: the push is limited, and only its sideways part counts once it
## would slow them down.
func _sidestep(dir: Vector2) -> Vector2:
	var push := Crowd.push_from(self, Balance.PERSONAL_SPACE) * 2.0
	if push == Vector2.ZERO:
		return dir
	var back := push.dot(dir)
	if back < 0.0:
		push -= dir * back  # Step aside rather than back.
		# Someone dead ahead: keep to the right, as everyone does.
		var right := Vector2(-dir.y, dir.x)
		push += right * -back
	push = push.limit_length(Balance.CROWD_SIDESTEP)
	return (dir + push).normalized()


## Keeps walkers out of the sea: if the way ahead is water, try turning.
func _steer(dir: Vector2, pos: Vector3) -> Vector2:
	if terrain.height_at(pos.x, pos.z) < 0.1:
		return dir  # Already wet: wade straight on.
	for angle: float in STEER_ANGLES:
		var d := dir.rotated(deg_to_rad(angle))
		var probe := Vector2(pos.x, pos.z) + d * 2.0
		if terrain.height_at(probe.x, probe.y) > 0.1:
			return d
	return Vector2.ZERO


# --- Zealots' deeds (roadmap 56) -----------------------------------------

## Goes out to do [param kind] to [param target] unasked: cuff a child,
## kill a goat, set a good village's building alight, or drag one of the
## good god's people home.
func begin_deed(kind: Deed, target: Node3D) -> void:
	if not is_alive() or target == null:
		return
	if leisure != Leisure.NONE:
		end_leisure()
	_release_site()
	deed = kind
	deed_target = target
	_deed_time = 0.0
	_wandering = false
	state = State.DEED
	_path_dest = Vector3.INF


func end_deed() -> void:
	deed = Deed.NONE
	deed_target = null
	if state == State.DEED:
		state = State.IDLE
		_timer = _rng.randf_range(1.0, 3.0)
		_next_task()


func _deed_valid() -> bool:
	if not is_instance_valid(deed_target) or deed_target.is_queued_for_deletion():
		return false
	match deed:
		Deed.CUFF:
			var child := deed_target as Villager
			return child.is_alive() and child.is_child and not child.is_held and child.settlement == settlement
		Deed.BUTCHER:
			var goat := deed_target as Goat
			return goat.is_alive() and not goat.is_held
		Deed.KIDNAP:
			var victim := deed_target as Villager
			return victim.is_alive() and not victim.is_held and not victim.confined() and victim.spy_for == null and victim.settlement != null and victim.settlement.good and not victim.settlement.is_converted
		Deed.ARSON:
			var owner := Settlement.owner_of(deed_target)
			if owner == null or not owner.good or owner.is_converted:
				return false  # The village came over to the god on the way: it's ours now.
			return not (FireSystem.current and FireSystem.current.is_burning(deed_target))
	return false


func _tick_deed(delta: float) -> void:
	_deed_time += delta
	if not _deed_valid() or _deed_time > Balance.ZEALOT_DEED_TIME or settlement == null:
		end_deed()
		return
	var at := deed_target.global_position
	var near := 2.0
	if deed == Deed.ARSON:
		# Up to the wall on the near side.
		var reach := 1.2 + (deed_target.call("footprint_radius") as float if deed_target.has_method("footprint_radius") else 2.5)
		var off := Vector3(global_position.x - at.x, 0.0, global_position.z - at.z)
		off = off.normalized() * reach if off.length() > 0.01 else Vector3(reach, 0.0, 0.0)
		at += off
		near = reach + 1.0
	if _dest.distance_to(at) > 1.0:
		_dest = at
	# Sneaking all the way there (over the sea by boat if they must): the
	# deed is done only within arm's reach.
	if _flat(global_position, deed_target.global_position) > near:
		_walk(delta, Balance.WALK_SPEED * Balance.ZEALOT_SNEAK)
		return
	_face(deed_target.global_position)
	_model.strike(&"cuff" if deed == Deed.CUFF else &"strike")
	match deed:
		Deed.CUFF:
			var child := deed_target as Villager
			Sound.play(&"strike", global_position, -6.0)
			Sound.play(&"yelp", child.global_position, -2.0, 0.1, 1.5)
			child.add_fear(Balance.ZEALOT_CUFF_FEAR)
			for other in settlement.villagers:
				if other != child and other != self and other.is_alive() and _flat(other.global_position, global_position) <= 12.0:
					other.add_fear(Balance.ZEALOT_CUFF_WITNESS)
			Zealotry.report(self, Quips.zealot_cuffed(villager_name, child.villager_name))
		Deed.BUTCHER:
			(deed_target as Goat).die("butchered")
			Zealotry.report(self, Quips.zealot_butchered(villager_name))
		Deed.ARSON:
			if FireSystem.current and FireSystem.current.ignite(deed_target):
				Events.terrify(deed_target.global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS, true)
				Zealotry.report(self, Quips.zealot_arson(villager_name, Settlement.building_word(deed_target), Settlement.owner_of(deed_target).village_name if Settlement.owner_of(deed_target) else ""))
		Deed.KIDNAP:
			var victim := deed_target as Villager
			var from := victim.settlement
			settlement.adopt(victim)
			victim.add_fear(0.6)
			victim.set_job(Jobs.Job.NONE, settlement.storehouse.global_position if settlement.storehouse else global_position)
			Events.terrify(victim.global_position, Balance.FEAR_OF_GRAB, Balance.WITNESS_RADIUS, true)
			Zealotry.report(self, Quips.zealot_kidnap(villager_name, victim.villager_name, from.village_name))
	end_deed()


## Set down on a far shore by a boat: they find their way on from here.
func came_ashore() -> void:
	aboard = null
	_pickup = Vector3.INF
	_path_dest = Vector3.INF
	_path = PackedVector3Array()


## The nearest enemy within [param reach] of [param from] for an archer
## shooting from a boat (roadmap 79), or null.
func boat_foe(from: Vector3, reach: float) -> Villager:
	var best: Villager = null
	var best_d := reach
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if not _foe_valid(v) or v.aboard != null:
			continue
		if settlement != null and settlement.good and (v.settlement.good or _spared(v)):
			continue
		var d := _flat(v.global_position, from)
		if d < best_d:
			best_d = d
			best = v
	return best


## Looses an arrow at [param foe] from a boat.
func loose_from_boat(foe: Villager) -> void:
	_loose(foe, Vector3.ZERO)


## Back from a canoe trip with [param amount] fish to carry up to the
## hut (roadmap 79).
func landed_catch(amount: int) -> void:
	canoe = null
	if amount <= 0 or job != Jobs.Job.FISHER:
		_next_task()
		return
	carrying = Jobs.resource_of(job)
	carry_amount = amount
	_model.set_carry(_carry_look())
	_go_to_store()


## Whether they're on the shore waiting for a boat.
func waiting_for_boat() -> bool:
	return _pickup != Vector3.INF and aboard == null and Fleet.current != null and not Fleet.current.request_of(self).is_empty()


func _face(point: Vector3) -> void:
	var d := Vector2(point.x - global_position.x, point.z - global_position.z)
	if d.length() > 0.01:
		d = d.normalized()
		rotation = Vector3(0.0, atan2(-d.x, -d.y), 0.0)


func _check_rest(delta: float) -> void:
	if linear_velocity.length() < 0.6 and angular_velocity.length() < 1.5:
		_rest_time += delta
	else:
		_rest_time = 0.0
	if _rest_time > 0.3 or sleeping:
		_stand_up()


## Back on their feet after a throw or a drop, or drowned if it was deep.
func _stand_up() -> void:
	var p := global_position
	var ground := terrain.height_at(p.x, p.z)
	if ground < -Balance.DROWN_DEPTH:
		die("drowned")
		return
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	collision_mask = 0
	global_position = Vector3(p.x, ground, p.z)
	rotation = Vector3(0.0, rotation.y, 0.0)
	_model.pose = VillagerModel.Pose.NORMAL
	state = State.IDLE
	_next_task()
	if _pending_raid != Vector3.INF:
		var point := _pending_raid
		_pending_raid = Vector3.INF
		raid(point)


func _on_body_entered(body: Node) -> void:
	if state != State.AIRBORNE:
		return
	if not _landed:
		Sound.stop(_fall_voice)  # Cut off mid-"aaaa".
		_fall_voice = []
	if not _landed and _last_speed > 4.0 and _last_speed <= Balance.LETHAL_IMPACT_SPEED:
		Sound.play(&"thud", global_position, linear_to_db(clampf(_last_speed / Balance.LETHAL_IMPACT_SPEED, 0.3, 1.0)))
		if _last_speed >= Balance.TITLE_THROW_SPEED and is_alive():
			throws_survived += 1
			if throws_survived >= Balance.TITLE_THROWS:
				Chronicle.grant(self, "thrown")
	_landed = true
	if body is Villager and (body as Villager).is_alive() and _last_speed > Balance.CRUSH_SPEED and not _harmless_flight:
		(body as Villager).die("bowled")
	if _last_speed > Balance.LETHAL_IMPACT_SPEED:
		die("splat")


func _site_valid() -> bool:
	return work_target != null and Jobs.can_work(work_target, self)


func _claim(site: Node3D) -> void:
	work_target = site
	(site.get("work_slots") as WorkSlots).claim(self)


func _release_site() -> void:
	if work_target and is_instance_valid(work_target):
		if work_target is ConstructionSite:
			(work_target as ConstructionSite).cancel(self)
		var slots: WorkSlots = work_target.get("work_slots")
		if slots:
			slots.release(self)
	work_target = null


func _on_corpse_expired(id: int) -> void:
	if id != _corpse_id or state != State.DEAD:
		return  # Got up again since.
	if is_held:
		# Still being waved about; try again shortly.
		get_tree().create_timer(10.0).timeout.connect(_on_corpse_expired.bind(id))
	else:
		queue_free()
