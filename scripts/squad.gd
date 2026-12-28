class_name Squad
extends Node
## The two from the helicopter, James Rynn of the Navy and Conner Wells of the Marines, and what they do together. A flare brings
## them a day later, or a call from the police by radio, which brings two more men (`_musters`). They stay for three days. They rope down to floor 26, put up lamps and sandbags there and turn the power on.
## From there Conner searches the floors below while James keeps the camp, see Sweep. When somebody answers the intercom
## they come to that door, and there they want to see an ID. Whoever has none is held and tested, see Detention. The pilot, Alma Reyes, stays with the helicopter.
## Who wants to fly gives blood first: they put up a checkpoint in front of the elevator, see Screening. Then they take
## whoever is clean up to the roof, see Escort.
## They rest at the checkpoint in front of the elevator on the floor that they work on, and that moves down with them.
## What they use up comes out of the helicopter, see Supplies, and there is one kit for blood tests, see TestKit.
## They cannot kill the mimic, but they stand their ground: light on it, fire, a flashbang when it comes close. Enough of
## that sends it off. Whoever is alone calls the other one, stuns it and falls back to the camp. Only when it has come at
## them there, or has killed one of them, they run for the helicopter and hold it for a while. If it follows them there,
## they fly. Whoever is wounded is carried, see Casualty. Whoever dies stays dead: see Fallen.
##
## Everything runs by itself, also far away from the survivor.

enum Task {
	AWAY, ## Not here.
	POST, ## On the roof, each with his own day.
	SEARCH, ## Below, from door to door.
	CHECK, ## They have met somebody, and want to know who it is.
	CONTACT, ## It is there: fire, then the flashbang.
	FALL_BACK, ## Running for the helicopter.
	HOLD, ## Beside it, guns on the stairs.
	BOARD, ## Getting in.
	HOSTILE, ## Somebody whom they shoot on sight, see `outlaw`.
	CAMP, ## Behind their sandbags on floor 26, each with his own day.
	CHECKPOINT, ## In front of the elevator on floor 25, with a table and a needle.
	ESCORT, ## On the way up with somebody in handcuffs.
	ALONE, ## Only the pilot is left, and waits.
	RESCUE, ## One of them cannot walk. See Casualty.
	DETAIN, ## They have stopped somebody without an ID. See Detention.
}

const ROOF := "res://scenes/roof.tscn"
const NAMES := [["HM1 James Rynn", "james"], ["PFC Conner Wells", "conner"]]
## Who comes along when it takes more than these two, or in place of one of them who died. They wear what Wells wears.
const PRIVATES := [["PVT Evan Hayes", "private_1"], ["PVT Sam Cole", "private_2"]]
## Hours in which they set out for floor 26, and how long they rest after coming back.
const SETS_OUT := Vector2(6.0, 22.0)
## Seconds after which somebody on his way looks again whether it is still the best one.
const KEEPS_WAY := 0.6
const RESTS := 2.5
## The rope: in the hall, and at the edge of the roof. See ArmyRope and Building.army_rope.
const WINDOW := ["hall_26_north", 1013.0, 960.0]
## The elevator shaft: how they get from there to floor 25. See Lift and Building.shaft_rope.
const SHAFT := ["hall_26_north", 805.0, "hallway", 571.0]
## The generator of floor 26, seconds between two pulls, and how far it carries: nothing in the building misses that.
const PULLS_EVERY := 1.6
const GENERATOR_LOUD := 2.4
## Hours that they still wait for somebody with a clean sample when something has run out.
const WAITS_FOR_CLEAN := 2.0
const LAMPS_AT := [-70.0, 80.0, 30.0, -25.0]
const SETS_UP := 9.0
## Spots in the camp, counted from the window: where the one on guard looks out from, and where the other one lives.
const LOOKS_OUT_AT := [-150.0, 190.0]
const LOOKS_FOR := 26.0
const CAMP_AT := {"eats": [22.0, 74.0, -20.0, -64.0], "reads": [-34.0, 104.0, 50.0, -80.0], "sleeps": [130.0, -96.0, 186.0, -152.0]}
## The checkpoint: where it stands, and spots in it, counted from the elevator.
const POST_AT := {"looks": [-150.0, 205.0], "sets_up": [-60.0, 70.0, -120.0, 124.0], "eats": [-60.0, -112.0, 160.0, 214.0], "reads": [-60.0, 118.0, 170.0, -112.0], "sleeps": [-150.0, -204.0, -258.0, -312.0]}
const TABLE_AT := 62.0
## Hours that they stay down there for somebody who never comes to give blood.
const POST_LASTS := 5.0
## Seconds that they wait at a door for whoever called them, and for somebody who has to look for their ID first.
const WAITS_FOR_CALLER := 70.0
const WAITS_FOR_ID := 100.0
## Doors that they try as well while they are down there.
const ON_THE_WAY := 3
## Seconds that they wait for an answer.
const WAITS_FOR_ANSWER := 45.0
## And while a question of theirs is on the screen.
const WAITS_FOR_WORD := 60.0
## Hours until they listen again to somebody who sounded wrong.
const DISTRUSTS_FOR := 2.0
## So many hours before the helicopter leaves they get ready.
const PACKS_UP := 0.8

## Who is on guard: hours from and to, for each of them. Somebody always is. And when they sleep.
const GUARD := [[[20.0, 2.0], [8.0, 11.0], [14.0, 17.0]], [[2.0, 8.0], [11.0, 14.0], [17.0, 20.0]], [], []]
const SLEEP := [[2.0, 8.0], [20.0, 2.0], [20.0, 2.0], [2.0, 8.0]]
## Seconds that somebody has for the way back to the camp with it behind him, or when he is cut off, until the others come.
const GETS_BACK := 8.0
const CUT_OFF_FOR := 1.5
## Rest below which somebody sleeps by day as well, and up to where.
const TOO_TIRED := 0.3
const RESTED := 0.6
## Spots on the roof, counted from the helicopter's door.
const GUARDS_AT := -330.0
const EATS_AT := [-120.0, -70.0, -170.0, -220.0]
const READS_AT := [90.0, 135.0, 45.0, 185.0]
const SLEEPS_AT := [190.0, 300.0, 360.0, 420.0]
const STROLLS := Vector2(-420.0, 330.0)
## So much room somebody takes, and how far behind the first one the second one stands in a fight.
const ROOM := 50.0
const BEHIND := 58.0
## Seconds that they stand still and listen after it yelled, and how likely they were awake when it comes at night.
const HOLDS_STILL := 18.0
## How loud it is when it yells.
const YELLS := 1.6
const AWAKE := 0.6
## Hours until nobody waits any more where a flare was lit.
const FLARE_COUNTS := 1.5

## How far they shoot, and how far the lights on their guns and helmets reach. What they see and hear is in SoldierSenses.
const SEES := 640.0
const LIGHT_REACHES := 420.0
## Alone at night, between these hours, Conner goes quietly, with goggles, as long as nothing is about.
const GOES_QUIETLY := [20.0, 6.0]
## The mimic takes notice of the same light again after so many seconds.
const SHINES_AGAIN := 5.0
## Seconds of firing before the first flashbang, how many they throw in one fight, and how near it has to come to get one
## sooner.
const FIRES_FOR := 6.0
const FLASHES := 2
const TOO_NEAR := 230.0
const THROW_REACH := 430.0
const FLASHED := 5.0
## Not every one goes off in its face: how often it does, and seconds that the others give them.
const FLASHES_WELL := 0.6
const FLASHED_A_BIT := 1.8
const FLASH_AGAIN := 5.0
const FLIES := 0.7
## So near it has hold of one of them. The other one shoots it off him.
const GRABS := 26.0
const HELD_FOR := 1.3
## The chance that it kills whoever it has hold of: as it is, once it has learned to charge or to stand bullets, and how
## much more when nobody is there to shoot it off him.
const KILLS := Vector2(0.16, 0.4)
const ALONE_IS_WORSE := 2.0
## So many seconds it is dazed when they shoot it off one of them.
const SHOT_OFF := 0.6
## How much steadier they shoot with light on it and from one knee, and how much worse while it runs at them. How far a
## bullet goes off in any case is in Bullets.GUNS.
const LIT_HELPS := 1.12
const KNEELING_HELPS := 1.15
const RUNS_AT_THEM := 0.487
## They fall back while they shoot: the one in front kneels, and gets up and walks backwards past the other one, who kneels
## then. How long each stays where he is, how far behind the other one he goes, how fast, and how near it has to be.
const STAYS_PUT := Vector2(1.6, 3.2)
const FALLS_BACK := 110.0
const FALLS_BACK_AT := 88.0
const GIVES_GROUND := 460.0
## Seconds of fighting before two of them run for the camp or the helicopter, as long as nobody is dead.
const STANDS_FOR := 32.0
## Seconds without seeing it until they think it has gone, and that they stay wary after hearing it.
const LOST_AFTER := 5.0
const WARY_FOR := 14.0
## Seconds that they stop for a noise, and until they stop for the next one.
const STOPS_FOR := 2.2
const STOPS_AGAIN := 12.0
## Seconds of walking until the one behind looks back, and how long he looks.
const LOOKS_BACK_EVERY := Vector2(4.5, 8.0)
const LOOKS_BACK_FOR := 1.1
## How far a shout carries, and how much has to be left of it to understand the words.
const SHOUT := 1.7
## Seconds until the first shot at somebody whom they want dead.
const TAKES_AIM := 0.7
## How much worse they shoot at somebody who sprints, and at somebody who crouches.
const RUNNING_HELPS := 0.7
const CROUCHING_HELPS := 0.5
## Seconds without seeing them until they give up, and hours that they stay angry.
const LOSES := 7.0
## Seconds that they run after somebody they have lost sight of, from the corner where they saw them last and along the
## tracks from there, before those above begin to count. And how near to the spot is near enough.
const CHASES := 26.0
const THERE := 34.0
const STAYS_ANGRY := 0.15
## Seconds that they look for somebody who hurt their pilot.
const HUNTS_FOR := 60.0
## How far past a gate they lock it again.
const LOCKS_BEHIND := 46.0
## Seconds beside the helicopter until they believe that it is not coming. And how near they let it.
const HOLDS := 100.0
## What a bullet of the survivor's does to them, and what they can spare for one of their own.
const VEST_LEAVES := 0.3
const SPARES := ["noodles", "noodles", "water", "water", "filter", "bandage", "bandage", "bullets_45:6", "bullets_9mm:10"]
const FLY_NEAR := 620.0
const SHOT_LOUD := 3.0
const KNOCK_LOUD := 0.8
const LISTED_FIRST := 100000.0
## At the top of his voice, so that somebody at home hears it begin.
const FIRST_CRY := 4.4
const ROPE_LOUD := 1.2
const LISTENS := 10.0
const LISTENS_LONGER := 16.0
## The police have to get there first, and then there is much to say.
const WAITS_FOR_POLICE := 75.0
## So many seconds they go by a voice behind a door.
const REMEMBERS_ANSWER := 90.0
## Hours until the helicopter is back, as long as nobody else keeps its times.
const BACK_AFTER := 3.0

const ON_POST := ["On the intercom and at doors we give name, branch and hour. If one is wrong, don't answer.", "Stay on this side of the sandbags.", "There's no ground force left. We have the harbor and the air, as long as the fuel lasts.", "Mimics avoid light. If you have a flashlight, keep it on.", "Bullets slow it down, they don't stop it. If we throw a flashbang, you have ten seconds. Run.",
	"To get on the helicopter you need an ID and a clean blood test."]
const OWN_LINES := {
	"james": ["Keep your ID on you and don't touch anyone. If you're hurt, tell me.", "Mimics copy faces. Check how somebody moves before you let them get close."],
	"conner": ["I'm on point. Stay behind me and keep your light behind me.", "If I tell you to move, you move. Ask questions later."],
}

var task := Task.AWAY
## Those who are alive. `_all` also has the dead.
var men: Array[Soldier] = []
var _all: Array[Soldier] = []
## Who died: {look, called, place, x, day}.
var fallen: Array = []
var screening: Screening
var rescue: Rescue
var volunteer: Volunteer
var supplies: Supplies
var test_kit: TestKit
var test_line: TestLine
var breach: Breach
var raid: HiveRaid
var objectives: Objectives
var last_man: LastMan
var seats: SeatList
## Where the first of them was when he last called in over the radio, {place, x}, or {}. For whoever works with them.
var _reported := {}
## They are on their way to the police, see PoliceRadio.
var for_police := false
var escort: Escort
var callers: Callers
var pickup: Pickup
var detention: Detention
var gun_law: GunLaw
var craft_guard: CraftGuard
var radio: SquadRadio
## Two of a team of four on their way to the police. They are not in `men`.
var vanguard: Vanguard
var sweep: Sweep
var casualty: Casualty
var guests: Guests
var senses: SoldierSenses
var leads: Leads
var _stop_wait := 0.0
var _shine_wait := 0.0
## Lamps on the roof that somebody brought them.
var roof_lamps := 0
## They lost too many, or carried somebody out: nobody comes back before the next flare or call.
var leaves_for_good := false
## In a fight below: back to the camp, and not up to the helicopter.
var _to_camp := false
var _still_for := 0.0
## Seconds until the next look over the shoulder. Below zero he is at it.
var _looks_back_in := LOOKS_BACK_EVERY.y
var _last_scream := 0.0
## Why they shoot at the survivor: "infected", "runaway", "pilot", "reputation", "no_id", or "".
var outlaw := ""
## She only guards the helicopter.
var pilot: Pilot
## Doors they knocked at since they landed, and who answered.
var knocked := {}
var found_someone := false
var _game: Game
var _for := 0.0
var _last := -1.0
var _rest_until := 0.0
var _back_at := 0.0
var _ran_out_at := -1.0
var _hall := ""
var _door := ""
var _door_x := 0.0
var _doors_left := 0
var _inside := false
## A flat that one of them may walk into right now, because whoever he goes with is in there.
var goes_into := ""
var _inside_to := 0.0
var _flash_rests := 0.0
var _flash := {}
var _held: Soldier
var _says_wait := 0.0
var _see_wait := 0.0
var _hold_wait := 0.0
var _chased := false
var _strolls := [0.0, 0.0, 0.0, 0.0]
var _stands := [0.0, 0.0, 0.0, 0.0]
## Who the survivor is to them: {name, room, day}, or {} before they checked. It holds for that day.
var cleared := {}
var _unseen_for := 0.0
var _answered_in := ""
var _answered_at := 0.0
var _after_for := 0.0
var _after := ""
var _after_x := 0.0
## A steel shutter does not count as a detour now: on the way to a generator, or to somebody who called. See Breach.
var forces_shutters := false
## The room of whoever answered the intercom, until they have been there. And until when they wait there for an ID.
var _visits := ""
var _id_until := 0.0
## Of this fight: what they did before it, flashbangs thrown, hits, seconds without seeing it, whether it came at them or
## killed one, and whether the one it holds will die.
var _before := Task.POST
var _flashes := 0
var _hits := 0
var _lost_for := 0.0
var _came_at_us := false
var _lost_one := false
var _dies := false
var _wary := 0.0
var _looks := [0, 0.0]
## How many of them landed. When half of these are dead they call it off, see LastMan.
var landed_with := 2
## Things are bad down there: all of them fly out with whoever is clean, and come back with two more. See PoliceRadio.
var wants_men := false
## They are on their way up to get a new load or more men, and have said so.
var _packs_for_more := false
## They are on their way up, to leave.
var _packs := false
## The talk in which they find out who the survivor is, going on or over.
var last_check: IdentityCheck
var _pulls := 0
var _seconds := 0.0
## Before that hour, since the first day, they don't listen.
var distrusts_until := 0.0
var _lamps_left := 0
var _waited := 0.0
## They leave the checkpoint at that hour if nobody gives blood, and she without them.
var _post_until := 0.0
var _alone_until := 0.0
## The side on which they heard it.
var _hears_at := -1.0
## They come because of a sign: then a chain or a locked gate does not stop them.
var _by_sign := false
var _check: IdentityCheck
## They have asked, face to face. After that it is up to the survivor.
## What was on the screen a moment ago.
var _last_said := PackedStringArray()
var _asked := false
## Where they look first when they go down, as [place, x], or [].
var _target := []
var _looks_for := 0.0
var _burst := PixelLight.new()
var _glow := GunGlow.new()
## They gave the survivor what they could spare.
var has_supplied := false
## Seconds until they think about going down again, and places on the way that nobody has built yet.
var _think := 0.0
var _unseen: Array[String] = []
## Seconds that the first of them has worked on the door in front of him, 0 while he does not.
var _breaks_in := 0.0
## The way each of them is on: [what for, until when it is good, the way]. See _way_of().
var _ways := {}


func setup(game: Game) -> void:
	_game = game
	for i in NAMES.size():
		var man := Soldier.new()
		man.setup(game, self, NAMES[i][0], NAMES[i][1])
		men.append(man)
		_all.append(man)
	pilot = Pilot.new()
	pilot.setup(game, self, Pilot.NAME, "pilot")
	screening = Screening.new(game, self)
	rescue = Rescue.new(game, self)
	volunteer = Volunteer.new(game, self)
	supplies = Supplies.new(game, self)
	test_kit = TestKit.new(game, self)
	test_line = TestLine.new(game, self)
	breach = Breach.new(game, self)
	raid = HiveRaid.new(game, self)
	objectives = Objectives.new(game, self)
	last_man = LastMan.new(game, self)
	seats = SeatList.new(game, self)
	escort = Escort.new(game, self)
	callers = Callers.new(game, self)
	pickup = Pickup.new(game, self)
	detention = Detention.new(game, self)
	gun_law = GunLaw.new(game, self)
	craft_guard = CraftGuard.new(game, self)
	radio = SquadRadio.new(game, self)
	sweep = Sweep.new(game, self)
	casualty = Casualty.new(game, self)
	guests = Guests.new(game, self)
	vanguard = Vanguard.new(game, self)
	senses = SoldierSenses.new(game, self)
	leads = Leads.new(game, self)
	game.noise.connect(func(at: Vector2, loud: float) -> void: sweep.hears(game.level.scene_file_path, at.x, loud))
	game.bullets.landed.connect(func(what: Object, _place: String, _at: Vector2, by: Object) -> void:
		if what is Mimic and by is Soldier:
			_hits += 1)
	_burst.kind = PixelLight.Kind.GLOW
	_burst.reach = 150.0
	_burst.energy = 0.0
	_burst.needs_power = false
	_burst.can_falter = false


# --- the helicopter -----------------------------------------------------------------------------------------------

func _flight() -> Object:
	return _game.get("flight") as Object


func is_landed() -> bool:
	var flight := _flight()
	if flight:
		return flight.is_landed()
	var clock := _game.clock
	if _game.traces.now() < _back_at:
		return false
	return Evacuation.is_on(clock.day, clock.hour)


func door_x() -> float:
	var flight := _flight()
	return flight.door_x() if flight else 2010.0


func _fly() -> void:
	var flight := _flight()
	if last_man.is_on(): # from now on it takes a flare or a call
		leaves_for_good = true
		last_man.ends()
	if flight and wants_men and not leaves_for_good and not flight.broken:
		flight.team = Flight.FOR_CALL
		if screening.is_going_on():
			flight.expect(BACK_AFTER + 12.0)
		flight.fetch(BACK_AFTER)
	elif flight and not leaves_for_good and not flight.broken and (_packs_for_more or supplies.out_of()) and not _leaves_within(Supplies.LEAST):
		supplies.fetching = true
		if screening.is_going_on():
			flight.expect(Supplies.FETCHES_FOR + 12.0)
		flight.fetch(Supplies.FETCHES_FOR)
	elif flight:
		if screening.is_going_on() and not leaves_for_good:
			flight.expect(BACK_AFTER + 12.0)
		flight.leave_now(leaves_for_good)
	if leaves_for_good:
		screening.end()
		cleared = {}
	_packs_for_more = false
	guests.leave()
	rescue.leave()
	seats.lifts()
	_back_at = _game.traces.now() + (Supplies.FETCHES_FOR if supplies.fetching else BACK_AFTER)
	_go(Task.AWAY)


## Something has run out, or they need more men: they fly to the ship and are back hours later. Not while a sample is in the box, or
## for as long as whoever is clean may still come along.
func must_restock() -> bool:
	return (_packs_for_more or wants_men or supplies.out_of() != "") and not leaves_for_good and not last_man.is_on() and pilot.can_fly() and is_landed() and not _game.flight.broken and not _leaves_within(Supplies.LEAST) \
		and not test_kit.is_busy() and not seats.flies_first() and not (screening.stage == Screening.Stage.CLEAN and _waits_for_clean())


## Nobody else gives blood once they have to leave for a new load, or when the result would come after their three days.
func takes_samples() -> bool:
	return not is_landed() or not _packs_for_more and not wants_men and supplies.out_of() == "" and not _leaves_within(Screening.TAKES + PACKS_UP)


## So many hours, counted from when something ran out.
func _waits_for_clean() -> bool:
	if _ran_out_at < 0.0:
		_ran_out_at = _game.traces.now()
	return _game.traces.now() < _ran_out_at + WAITS_FOR_CLEAN


## They tell everybody who is with them. Whoever is clean comes along and flies out, all others go home until they are back.
## Once they said so, one bottle that somebody finds on the way does not change it.
func _leaves_to_restock() -> void:
	if _packs_for_more:
		return
	_packs_for_more = true
	if wants_men:
		_shout("\"Two of us aren't enough. We fly out and get two more. Back in three hours.\"", leader(), "all")
		_sends_home()
		sweep.leave_word("More men", "We fly out and come back with two more men at about %s. Stay inside." % WatchPage.clock_words(fposmod(_game.clock.hour + BACK_AFTER, 24.0)))
		return
	var what: String = Supplies.NAMES[supplies.out_of()][1]
	_shout("\"We're out of %s. We fly out and get more. Back in six hours.\"" % what, leader(), "all")
	_sends_home()
	sweep.leave_word("Out of %s" % what, "We are out of %s and fly to the ship for more. We are back at about %s. Stay inside." % [what, WatchPage.clock_words(fposmod(_game.clock.hour + Supplies.FETCHES_FOR, 24.0))])
	_ran_out_at = -1.0


## Their time is over. From now on it takes a flare or a call by radio.
func _says_when_back() -> void:
	if last_man.is_on():
		_shout("\"Time's up. We lift now. Anyone who isn't at the helicopter stays behind.\"", leader(), "all")
	else:
		_shout("\"Three days are up. We pull out. If you need us, it takes a signal flare.\"", leader(), "all")
		sweep.leave_word("", "Our three days are up. Nobody comes back by themselves. If you need us, light a signal flare on the roof. It takes a day until somebody lands. Until then stay inside.")
	_sends_home(false)


## Whoever has no result yet does not fly, and is asked first when they are back, if they come back.
func _sends_home(come_back := true) -> void:
	var others := rescue.people().filter(func(one: Folk) -> bool: return not rescue.with[one.id_of()].clean)
	if others:
		_say("\"No result, no flight. Go home, lock the door, stay quiet. %s\"" % ("We test you when we're back." if come_back else ("Wait there. A flare on the roof brings us back, with more people." if last_man.is_on() else "When you need us, light a flare on the roof.")), leader())
	for one: Folk in others:
		rescue._let_go(one)
		rescue._next_check[one.id_of()] = _game.traces.now() + Supplies.LEAST


func _hold_craft(minutes: float, runs := true) -> void:
	var flight := _flight()
	if flight:
		flight.hold(minutes, runs)


## It leaves within so many hours.
func _leaves_within(hours: float) -> bool:
	return _game.flight.hours_left() < hours


# --- what others ask ----------------------------------------------------------------------------------------------

## Two of them are here, and there is time for the flight to the ship and back.
func could_fetch_men() -> bool:
	return is_out() and men.size() in [1, 2] and not wants_men and not leaves_for_good and not last_man.is_on() and _game.flight.team < Flight.FOR_CALL and pilot.can_fly() and not _game.flight.broken and not _leaves_within(Supplies.LEAST) and (_all.size() == NAMES.size() or _all.filter(func(man: Soldier) -> bool: return man.does != Soldier.Does.DEAD).size() > men.size())


## Everybody goes up, whoever is clean flies out, and they come back with two more.
func fetches_men() -> void:
	wants_men = true


func is_out() -> bool:
	return task != Task.AWAY


## Nobody of the team is dead. For that long they come back by themselves, see Flight.
func is_whole() -> bool:
	return fallen.is_empty() and everybody().all(func(man: Soldier) -> bool: return man.does != Soldier.Does.DEAD)


func everybody() -> Array[Soldier]:
	return _all + ([pilot] as Array[Soldier])


## Both of them, or the one who is left, by the look. Or null.
func called(look: String) -> Soldier:
	for man in men:
		if man.look == look:
			return man
	return null


## Another one of them: the nearest who is up and in the same place, or else anybody.
func _partner(man: Soldier) -> Soldier:
	var best: Soldier
	for other in vanguard.men if vanguard.has(man) and vanguard.men.size() > 1 else men:
		if other == man:
			continue
		if best == null or other.is_awake() and other.place == man.place and (not best.is_awake() or best.place != man.place or absf(other.x - man.x) < absf(best.x - man.x)):
			best = other
	return best


## In a fight he goes to whoever has it in sight, else to the leader.
func _joins(man: Soldier) -> Soldier:
	for other in men:
		if other != man and _sees_it(other):
			return other
	return _partner(man) if man == leader() else leader()


## What the others call him.
static func short_name(man: Soldier) -> String:
	return "Doc" if man.look == "james" else man.surname()


## The one who walks in front and opens doors: Wells, the pointman, also when he is on his own. Rynn has the command, but he
## is the medic and walks behind.
func leader() -> Soldier:
	return sweep.scout() if sweep.solo else men[-1]


## The one behind. The same as the first when he is alone.
func _last_man() -> Soldier:
	return leader() if sweep.solo else men[0]


## Those who are on the way together.
func _together() -> Array[Soldier]:
	return [leader()] as Array[Soldier] if sweep.solo else men


## What they can spare, at the feet of whoever helped one of them. Food, water and ammunition come out of their own.
func give(what: Array, by: Soldier) -> void:
	var level := _game.place_called(by.place)
	var at := clampf(lerpf(by.x, _game.survivor.world_x, 0.6), level.walk_from + 30.0, level.walk_to - 50.0)
	for id: String in what:
		if supplies.pays(id, by):
			Stash.drop(level, Item.new(id), at)


## The floor whose checkpoint is their home for now.
func rests_on() -> int:
	if task == Task.CHECKPOINT:
		return 25
	var floor_now := test_kit.keeps_them_on() if test_kit.keeps_them_on() else sweep.camp_floor
	return floor_now if floor_now == 26 or _game.building.posts.has(floor_now) or test_kit.is_on_table(floor_now) else 26


## That checkpoint, as `_base()` has it: {place, x, eats, reads, sleeps, strolls, looks}.
func camp() -> Dictionary:
	var number := rests_on()
	if number == 26:
		return CAMP_AT.merged({place = Building.place(WINDOW[0]), x = WINDOW[1], strolls = Vector2(-60.0, 110.0), looks = LOOKS_OUT_AT})
	return POST_AT.merged({place = Checkpoint.of(number)[0], x = Checkpoint.of(number)[1], strolls = Vector2(-130.0, 170.0)})


func reported_at() -> Dictionary:
	return _reported


## The survivor took something out of their boxes, and one of them saw it.
func sees_theft(many: int) -> void:
	for man in everybody():
		if man.is_awake() and man.does != Soldier.Does.SLEEPS and _sees_survivor(man):
			_game.factions.all.military.feel(-minf(0.15, Supplies.COSTS * many))
			man.look_at_survivor()
			_say(["\"Hey! Those are ours. Put it back.\"", "\"That's our supply. We count every piece.\""].pick_random(), man)
			return


## The spot nearest to `x` where nobody stands in the way, for somebody who wants to stay there.
func free_spot(man: Soldier, at: float) -> float:
	var others: Array = everybody().filter(func(other: Soldier) -> bool: return _is_in_way(man, other)) + guests.all.filter(func(other: Soldier) -> bool: return _is_in_way(man, other))
	for i in 3:
		for other: Soldier in others:
			if absf(at - other.x) < ROOM - 2.0:
				at = other.x + ROOM * (signf(at - other.x) if absf(at - other.x) > 1.0 else (1.0 if man.look < other.look else -1.0))
	return at


func _is_in_way(man: Soldier, other: Soldier) -> bool:
	return other != man and other.is_out() and other.place == man.place and not other.is_carried and not other.does in [Soldier.Does.WALKS, Soldier.Does.CARRIES, Soldier.Does.CLIMBS]


func _anybody_here() -> bool:
	return men.any(func(man: Soldier) -> bool: return man.is_out() and man.place == _game.level.scene_file_path)


## They sit on floor 26 with the power on: from then on they use the intercoms.
func is_waiting() -> bool:
	return task == Task.CAMP and _generator() != null and _generator().running


## Their generator feeds the intercoms, and they carry a radio that is patched into them.
func hears_intercom() -> bool:
	return _game.building.camp and task in [Task.CAMP, Task.CHECKPOINT, Task.SEARCH] and _generator() != null and _generator().running


## Somewhere below the roof.
func is_below() -> bool:
	return task != Task.AWAY and men.any(func(man: Soldier) -> bool: return man.place != ROOF)


func is_dark(place: String) -> bool:
	if place == ROOF:
		return _game.clock.night() > 0.5
	return not _game.building.is_bright(place)


## Whether the mimic can hear their steps. On the roof they are far above everything.
func is_heard() -> bool:
	return task in [Task.SEARCH, Task.CHECK, Task.HOSTILE, Task.CAMP, Task.CHECKPOINT, Task.ESCORT, Task.DETAIN]


## Light weakens it, so they have theirs on whenever they are out below the roof, also where a lamp burns.
func wants_light(man: Soldier) -> bool:
	if task in [Task.CONTACT, Task.FALL_BACK, Task.HOLD, Task.CHECK, Task.HOSTILE, Task.ESCORT, Task.DETAIN] or leads.is_on() and man == leads.follower():
		return true
	return man.place != ROOF and (task == Task.RESCUE or task == Task.SEARCH and not (sweep.solo and man != leader()))


## Now and then being seen is worse: on watch on the roof at night, and alone below at night. Then they use the goggles.
func goes_quietly(man: Soldier) -> bool:
	if is_wary() or leads.is_on():
		return false
	if man.place == ROOF:
		return task in [Task.POST, Task.CAMP, Task.SEARCH, Task.CHECKPOINT, Task.ALONE, Task.BOARD]
	return task == Task.SEARCH and sweep.solo and man == leader() and Person.is_in(GOES_QUIETLY, _game.clock.hour)


## The light on the gun weakens it. While it is about, or expected, it burns, also where there are lamps.
func is_wary() -> bool:
	return _wary > 0.0 or task in [Task.CONTACT, Task.FALL_BACK, Task.HOLD]


## Somebody has said over the radio that it is near.
func be_warned() -> void:
	_wary = maxf(_wary, WARY_FOR)


func on_guard() -> Soldier:
	if men.is_empty():
		return pilot
	if sweep.solo and _partner(leader()):
		return _partner(leader())
	return men[0] if men.size() == 1 or _is_guard(0, _game.clock.hour) else men[1]


func _guards_at() -> float:
	return door_x() + GUARDS_AT


func is_cleared() -> bool:
	return outlaw == "" and (cleared.get("day", 0) == _game.clock.day or not cleared.is_empty() and screening.is_waited_for())


## Lets them go down now.
func go_down_today() -> void:
	_rest_until = _game.traces.now()
	knocked.clear()


func hangs_rope(there: bool) -> void:
	if _game.building.army_rope == there or not there and rescue.needs_rope():
		return
	_game.building.army_rope = there


func hangs_shaft_rope(there: bool, low := 25) -> void:
	if there and _game.building.is_lift_done(): # they ride
		return
	if not there and task != Task.AWAY and _game.building.rigged_to() < 26: # what is rigged stays as long as they do
		_game.building.shaft_low = _game.building.rigged_to()
		return
	if Building.has_no_shaft(low):
		low += 1
	if there and _game.building.shaft_rope and low < _game.building.shaft_low:
		_game.building.shaft_low = low
	if _game.building.shaft_rope == there or not there and rescue.needs_rope():
		return
	_game.building.shaft_low = mini(low, 25)
	_game.building.shaft_rope = there
	if there:
		_game.building.lift_at = 23 # out of the way
		for hall: String in [SHAFT[0], SHAFT[2]]:
			_game.sounds.play_from(Building.place(hall), "locked", _game, SHAFT[1] if hall == SHAFT[0] else SHAFT[3], 0.9)
			_game.hint_from(Building.place(hall), SHAFT[1] if hall == SHAFT[0] else SHAFT[3], 0.9)


## The same for the elevator shaft.
func stops_climber() -> bool:
	return _stops_climber(_game)


## Nobody whom they don't know climbs their rope.
func _stops_climber(_for_game: Game) -> bool:
	if is_cleared():
		return false
	var man := nearest(_game.level.scene_file_path, _game.survivor.world_x)
	if man and man.is_shown():
		_say("\"Get off the rope! Identify yourself!\"", man)
	else:
		_game.say("Not before they know who I am. They would shoot whoever comes up there.")
	return true


## Up to the roof they let only those whose blood was clean, whoever they are. Down from there it is enough to be known.
## With both of them dead nobody stands at the rope, and Reyes has the needle up there.
func stops_at_rope(up: bool) -> bool:
	if _stops_climber(_game):
		return true
	if not up or screening.is_clean() or men.is_empty():
		return false
	var man := nearest(_game.level.scene_file_path, _game.survivor.world_x)
	if man and man.is_shown():
		_say("\"Off the rope. Nobody goes up without a clean blood test.\"", man)
	else:
		_game.say("Not without a clean blood test. They would send me right back down.")
	return true


## In the words of `from`, who may be the one that draws the blood.
func way_out(from: Soldier = null) -> String:
	if screening.is_going_on():
		return screening.way_out()
	if needs_pilot():
		return "You fly us out. %s One sample, one hour. If you're clean, you take the controls." % needle_at(from)
	var days := roundi(_game.flight.hours_left() / 24.0)
	var leaves := "The helicopter is damaged. Nobody flies until it's repaired." if _game.flight.broken else ("We lift off within hours." if days < 1 else ("We lift off in one day." if days == 1 else "We lift off in %d days." % days))
	return "You fly out with us. %s First you need a blood test. %s It takes one hour. If you're clean, you board." % [leaves, needle_at(from)]


## Who takes the blood and where, in the words of `from`.
func needle_at(from: Soldier = null) -> String:
	var medic := screening.tester()
	if test_kit.is_lost():
		return test_kit.where_it_is()
	if medic == from:
		return "I'll take it %s." % ("right here" if screening.has_kit(medic) else ("on the roof" if medic == pilot or task in [Task.POST, Task.ALONE] else "as soon as this is over"))
	var where := "on floor %d" % _game.building.called_floor(medic.place)
	if medic == pilot or medic.place == ROOF:
		where = "on the roof"
	elif medic.place == _game.level.scene_file_path:
		where = "right here"
	elif medic.place == camp().place:
		where = "at our camp on %d" % rests_on()
	return "%s takes it, %s." % [medic.surname(), where]


## Reyes is dead, her helicopter stands on the roof, and the survivor can fly it.
func needs_pilot() -> bool:
	return Careers.can_fly() and pilot.does == Soldier.Does.DEAD and is_landed() and outlaw == "" and not men.is_empty()


func whom_they_found() -> String:
	var home := knocked.values().count("home")
	var empty := knocked.size() - home
	if knocked.is_empty() and rescue.with.is_empty():
		return "Just you. We only started."
	var silent := "" if empty == 0 else " No answer at %s." % ("one door" if empty == 1 else "%d doors" % empty)
	var others := guests.up_here().size()
	var along := rescue.with.size()
	if along:
		return "%s with us right now.%s" % ["One resident is" if along == 1 else "%d residents are" % along, silent]
	if others:
		return "%s so far, up at the fire with Reyes.%s" % [["One", "Two", "Three", "Four"][mini(others, 4) - 1], silent]
	return ("Just you so far." if home == 0 else "One door answered today.") + silent


## Somebody in that apartment has answered the intercom. They come to the door.
func come_to(room: String) -> void:
	knocked.erase(room)
	_visits = room
	if task == Task.SEARCH and sweep.floor_now and not _target: # he turns round, and then they go
		sweep.drops_trip()
		_doors_left = 0
		_door = ""
		return
	if task != Task.CAMP: # as soon as the camp stands
		go_down_today()
		return
	_target = []
	_lamps_left = 0
	sweep.solo = false
	if _game.building.floor_of(Building.place(Building.ROOMS[room][1])) == 25: # the table first, then the door
		_go(Task.CHECKPOINT)
		return
	_go_to_door(room)


func _go_to_door(room: String) -> void:
	_go(Task.SEARCH)
	sweep.solo = men.size() > 1 # James stays where he is
	_doors_left = 1
	_door = room
	_hall = Building.place(Building.ROOMS[room][1])
	_door_x = Building.ROOMS[room][2]


## Somebody has to go up, and only the one with the needle is there: the other one breaks off his round.
func calls_back(man: Soldier) -> void:
	if task != Task.SEARCH or not sweep.solo or sweep.floor_now == 0 or _target or leader() == man:
		return
	_shout("\"%s, I have one for the roof. Come back to the checkpoint.\"" % leader().surname(), man, "conner")
	sweep.drops_trip()
	_doors_left = 0
	_door = ""


## It is the survivor's turn, and one of them goes and says so at the door. The one with the needle stays.
func _knocks_for_test() -> bool:
	var room := test_line.door_to_knock()
	if room == "" or Conversation.current(_game) or is_wary() or men.any(rescue.walks_up) or leader() == screening.tester() and _partner(leader()) == null:
		return false
	_target = []
	_lamps_left = 0
	test_line.at_door = room
	_go_to_door(room)
	return true


## The survivor has shown one before, or is behind a closed door. They give them a while to get it.
func wait_for_id() -> void:
	_id_until = _seconds + WAITS_FOR_ID


## Down at once, first to a spot where somebody gave a sign.
func search_for(place: String, x: float) -> void:
	_set_out()
	found_someone = false
	_by_sign = true
	for_police = false
	_looks_for = 0.0
	var room := Building.home_of(Building.short(place))
	if Building.ROOMS.has(room): # they knock there first
		knocked.erase(room)
		_door = room
		_hall = Building.place(Building.ROOMS[room][1])
		_door_x = Building.ROOMS[room][2]
	else:
		_target = [place, x]


## To the door of the police, who called over the radio.
func visit_police() -> void:
	var home := _game.alife.ascent.home()
	look_at_noise(Building.place(home), _game.building.width(Building.place(home)) / 2.0)
	for_police = true


## Conner goes to where something was very loud, one floor up or down.
func look_at_noise(place: String, x: float) -> void:
	_go(Task.SEARCH)
	for_police = false
	found_someone = false
	_doors_left = 0
	_lamps_left = 0
	_looks_for = 0.0
	var room := Building.home_of(Building.short(place))
	_target = [Building.place(Building.ROOMS[room][1]), Building.ROOMS[room][2]] if Building.ROOMS.has(room) else [place, x]


## One of their lights is on that spot.
func lights(place: String, x: float) -> bool:
	return men.any(func(man: Soldier) -> bool: return man.is_out() and man.gun_light_on and man.place == place and (x - man.x) * man.facing > 0.0 and absf(x - man.x) < LIGHT_REACHES) or _game.alife.lights(place, x)


## The one nearest to a spot, for whoever is after them: those in the same place first. Or null.
func nearest(place: String, x: float, standing := false) -> Soldier:
	var best: Soldier
	var least := INF
	for man in men:
		if man.is_out() and (not standing or man.is_awake()):
			var far := absf(man.x - x) + (0.0 if man.place == place else 10000.0)
			if far < least:
				least = far
				best = man
	if men.is_empty() and pilot.is_out() and (not standing or pilot.is_awake()): # whoever is left
		best = pilot
	var other := _game.alife.nearest(place, x, standing)
	return other if other and (best == null or other.place == place and (best.place != place or absf(other.x - x) < absf(best.x - x))) else best


func lines_for(man: Soldier) -> Array:
	match task:
		Task.CONTACT: return ["Get behind me!", "Stay down!"]
		Task.FALL_BACK: return ["Move! Back to camp!" if _to_camp else "Move! Get to the roof!"]
		Task.RESCUE: return ["Not now. I have a casualty.", "Clear the way!"]
		Task.HOLD: return ["It's right behind us. Get down!"]
	if last_man.backs_out():
		return ["The search is off. I'm getting out whoever I can reach.", "Get your ID and come with me. I leave when the day is over.", "Stay where I can see you."]
	if men.size() == 1:
		return ["I'm the only one left down here. Stay close and do what I say.", "I lost my partner. The mission hasn't changed.", "Stay where I can see you."]
	if man.needs.levels.rest < Needs.LOW:
		return ["I'm due for a rest. Make it quick."]
	var own: Array = Cast.of(man.look, "lines")
	return own.slice(0, 1) + ON_POST + own.slice(1)


## For the display for testing.
func doing() -> PackedStringArray:
	var lines := PackedStringArray(["soldiers: %s, %d s   %s   doors %d" % [Task.keys()[task].to_lower(), _for, "helicopter is here" if is_landed() else "no helicopter", knocked.size()]])
	lines.append("without an ID: " + detention.words())
	lines.append("test: %s, round %d, ready in %.1f h   in line: %s   infected %s   wanted: %s" % [Screening.Stage.keys()[screening.stage].to_lower(), screening.rounds, screening.left(), ", ".join(test_line.waiting()), screening.infected, outlaw if outlaw else "no"])
	lines.append("helicopter: %s   Reyes: %s%s   rests on %d   test kit: %s" % [supplies.in_words(supplies.stock), Supplies.Step.keys()[supplies.step].to_lower(), ", carries " + supplies.in_words(supplies.cargo) if supplies.cargo else "", rests_on(), test_kit.words()])
	lines.append("objectives: " + objectives.words())
	lines.append(breach.words())
	lines.append("follows: %s   nothing new for %d s" % [leads.words(), leads._rests] if leads._rests > 0.0 and not leads.is_on() else "follows: " + leads.words())
	for man in everybody():
		var levels := man.needs.levels
		lines.append("%s: %s, %s at %d, %s   %s" % [man.called, Soldier.Does.keys()[man.does].to_lower(), Building.short(man.place) if man.place else "-", man.x, Soldier.Sees.keys()[man.sees].to_lower().replace("_", " "), senses.words(man)])
		lines.append("   health %d  blood %d  food %d  water %d  rest %d  sanity %d   rounds %d+%d  flashbangs %d  rations %d  goggles %d" % [levels.health * 100.0, levels.blood * 100.0, levels.food * 100.0, levels.water * 100.0, levels.rest * 100.0, levels.sanity * 100.0, man.kit.rounds, man.kit.magazines, man.kit.flashbangs, man.kit.rations, man.kit.battery * 100.0])
	return lines


# --- every frame --------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _game == null or _game.level == null:
		return
	var now := _game.traces.now()
	var hours := now - _last if _last >= 0.0 else 0.0
	_last = now
	if hours > 0.2: # the survivor slept, or it was wound on for testing
		_skip(hours)
	elif hours > 0.0:
		for man in everybody():
			if man.is_out():
				man.pass_time(hours)
				sweep.pass_time(man, hours)
	_game.bullets.update(delta)
	_for += delta
	_seconds += delta
	_flash_rests = maxf(0.0, _flash_rests - delta)
	_says_wait = maxf(0.0, _says_wait - delta)
	_wary = maxf(0.0, _wary - delta)
	_still_for = maxf(0.0, _still_for - delta)
	_stop_wait = maxf(0.0, _stop_wait - delta)
	radio.update(delta)
	_mind_shot(delta)
	escort.mind_cuffs(delta)
	screening.mind_wound()
	if task == Task.AWAY:
		if is_landed():
			_step_out()
		else:
			callers.calls_flight()
	else:
		casualty.mind(delta)
		for man in everybody():
			man.live(delta)
		_guard_craft(delta)
		craft_guard.run(delta)
		screening.run(delta)
		test_line.run(delta)
		seats.run(delta)
		callers.run(delta)
		volunteer.run()
		_mind_flash(delta)
		senses.run(delta)
		if _game.mimic._scream_rests > _last_scream + 0.5: # it has just yelled
			hear_it(_game.mimic.place, _game.mimic.x)
		_last_scream = _game.mimic._scream_rests
		_mind_craft(delta)
		_look_out(delta)
		detention.mind(delta)
		gun_law.mind(delta)
		_mind_outlaw()
		_mind_uniform()
		breach.run(delta)
		objectives.run(delta)
		last_man.run()
		guests.run(delta)
		supplies.live(delta)
		vanguard.run(delta)
		sweep.lead_along(delta)
		if casualty.needs_help() and _flash.is_empty() and _held == null and task in [Task.POST, Task.SEARCH, Task.CHECK, Task.CAMP, Task.CHECKPOINT, Task.FALL_BACK, Task.HOLD, Task.ESCORT, Task.DETAIN]:
			_go(Task.RESCUE)
		leads.look(delta)
		var covers := casualty.keeps_waiting() and task in [Task.POST, Task.SEARCH, Task.CHECK, Task.CAMP, Task.CHECKPOINT, Task.ESCORT]
		if covers:
			casualty.cover()
		if not task in [Task.CONTACT, Task.FALL_BACK, Task.HOLD]:
			for man in men:
				man.kneels = false
		var stands := covers or _still_for > 0.0 and _hold_still(delta)
		_game.medics.mind_mine()
		stands = stands or _game.medics.soldiers_treat(delta)
		if not stands and leads.follow(delta) and task in [Task.SEARCH, Task.CAMP, Task.CHECKPOINT]:
			stands = not _meets_on_the_way()
		stands = task != Task.AWAY and _game.alife.soldiers_fight(delta, task in [Task.CONTACT, Task.FALL_BACK, Task.HOLD, Task.BOARD]) or stands
		stands = stands or not task in [Task.AWAY, Task.CONTACT, Task.FALL_BACK, Task.HOLD, Task.BOARD] and (_game.converts.turning.soldiers_work(delta) or _game.parasites.watch.soldiers_work(delta))
		stands = stands or sweep.solo and _look_back(leader(), delta) or screening.keeps_still() and task in [Task.SEARCH, Task.CHECK, Task.CHECKPOINT, Task.CAMP]
		stands = stands or _game.dangers.soldiers_work(delta) or _game.alife.teams.duty.soldiers_work(delta)
		stands = rescue.run(delta) or stands
		match task if not stands else Task.AWAY:
			Task.POST: _keep_post(delta)
			Task.SEARCH: _search(delta)
			Task.CHECK: _question(delta)
			Task.CONTACT: _fight(delta)
			Task.FALL_BACK: _run_back(delta)
			Task.HOLD: _hold(delta)
			Task.BOARD: _board(delta)
			Task.HOSTILE: _hunt_stranger(delta)
			Task.CAMP: _wait_below(delta)
			Task.CHECKPOINT: _keep_checkpoint(delta)
			Task.ESCORT:
				if pickup.is_on():
					pickup.run(delta)
				else:
					escort.run(delta)
			Task.ALONE: _wait_alone(delta)
			Task.RESCUE: casualty.run(delta)
			Task.DETAIN: detention.run(delta)
	for man in everybody():
		man.show_himself(delta)
	_show_flash(delta)


func _go(to: Task) -> void:
	task = to
	_for = 0.0
	_after_for = 0.0
	_inside = false
	_door = ""
	if to == Task.CONTACT:
		_saw_it_hurt = false
	if to in [Task.AWAY, Task.ALONE]:
		_shot_at = {}
	if to in [Task.CAMP, Task.POST, Task.CHECKPOINT]:
		sweep.came_back()
	if not to in [Task.SEARCH, Task.CHECK, Task.CONTACT, Task.HOSTILE, Task.FALL_BACK, Task.DETAIN]:
		sweep.solo = false
	if to in [Task.POST, Task.AWAY]: # they never leave the rope behind
		hangs_rope(false)
		hangs_shaft_rope(false)
		_game.building.camp = false
		_packs = false
		_by_sign = false
		supplies.bring_back()
		test_kit.comes_along()
		sweep.gives_up()
		if not screening.is_waited_for(): # else somebody waits for what is in the box
			_game.building.checkpoint = false
	if to == Task.CAMP and not is_cleared(): # for whoever they know it stays
		hangs_shaft_rope(false)
	if not to in [Task.SEARCH, Task.CHECK, Task.CONTACT, Task.CAMP, Task.CHECKPOINT]:
		leads.drop()
	if to in [Task.SEARCH, Task.CAMP, Task.CHECKPOINT, Task.POST, Task.ALONE, Task.AWAY]:
		pickup.stop()
	if to == Task.AWAY:
		vanguard.start_over()
		_reported = {}
		senses.forget()
		_held = null
		_flash = {}
		_visits = ""
		callers.is_met = false
		for man in everybody():
			man.is_carried = false
			man.carries = null
			man.does = Soldier.Does.ABOARD if man.does != Soldier.Does.DEAD else man.does


func _step_out() -> void:
	knocked.clear()
	found_someone = false
	_chased = false
	_lost_one = false
	if not screening.is_waited_for(): # they know whose blood that is
		cleared = {}
	var flight := _game.flight
	var fresh := leaves_for_good or flight.begins
	var full := fresh or supplies.fetching
	var were := men.duplicate()
	if fresh or wants_men:
		_musters(flight.team)
		landed_with = men.size()
	wants_men = false
	if full:
		supplies.restock()
		test_kit.start_over()
	if fresh:
		last_man.are_back()
		leaves_for_good = false
		sweep.start_over() # a new count of doors
		objectives.start_over()
		breach.start_over()
		test_line.start_over()
		seats.start_over()
		volunteer.start_over()
		_game.building.rope_work = 0.0
		leads.start_over()
		guests.arrive()
	flight.begins = false
	casualty.start_over()
	_go(Task.ALONE if men.is_empty() else Task.POST)
	_rest_until = _game.traces.now() + 0.1
	for i in men.size():
		men[i].enter(ROOF, door_x() + i * 14.0)
		men[i].facing = -1.0
		men[i].start(Soldier.Does.STANDS)
		if full or not men[i] in were:
			men[i].resupply()
		else:
			men[i].eat_up()
		men[i].stains.clear()
		men[i].needs.levels.health = maxf(men[i].needs.levels.health, 0.85)
		men[i].needs.levels.blood = 1.0
		men[i].needs.stop_bleeding()
		_strolls[i] = door_x() - 60.0 - 50.0 * i
	pilot.enter(ROOF, door_x() + 30.0)
	pilot.start(Soldier.Does.STANDS)
	pilot.resupply()
	Toolbox.deal(men)
	craft_guard.start_over()
	if flight.team == Flight.FOR_CALL and vanguard.can_go():
		vanguard.sets_out()


## Who comes this time: Rynn and Wells as long as they live, and the two privates after them. Whoever is not needed stays on the ship.
func _musters(many: int) -> void:
	var fit := func(man: Soldier) -> bool: return man.does != Soldier.Does.DEAD
	if _all.size() == NAMES.size() and _all.filter(fit).size() < many:
		_bring_privates()
	var come := []
	for look: String in (NAMES + PRIVATES).map(func(one: Array) -> String: return one[1]):
		come.append_array(_all.filter(func(man: Soldier) -> bool: return man.look == look and fit.call(man)))
	come = come.slice(0, many)
	men = _all.filter(func(man: Soldier) -> bool: return man in come)


## Two more from the ship, only once. Whoever is left of the others leads them: Wells goes in front and Rynn walks behind, as ever.
func _bring_privates() -> void:
	for i in PRIVATES.size():
		var man := Soldier.new()
		man.setup(_game, self, PRIVATES[i][0], PRIVATES[i][1])
		_all.insert(i + 1, man)
		_game.world.add_child(man)
		_game.world.move_child(man, _game.survivor.get_index())
		_game.factions.all.military.members.append(man)
		if _game.alife:
			_game.alife.knows_soldier(man)
	Toolbox.deal(men)


## Hours went by at once: what they would have done in them, half an hour at a time.
func _skip(hours: float) -> void:
	if task == Task.AWAY:
		return
	var hour := _game.clock.hour - hours
	var left := hours
	var rests := Supplies.ROOF if task in [Task.POST, Task.ALONE] or not _game.building.camp else rests_on()
	while left > 0.0:
		var part := minf(left, 0.5)
		for i in men.size():
			var man := men[i]
			if man.does == Soldier.Does.DOWN:
				continue
			supplies.top_up(man, rests)
			man.start(Soldier.Does.SLEEPS if _sleeps_at(i, hour) else (Soldier.Does.GUARDS if _keeps_guard(i) else Soldier.Does.READS))
			man.pass_time(part)
			man.have_meals()
		supplies.skip(_game.clock.day + floori(hour / 24.0), fposmod(hour, 24.0), part)
		hour += part
		left -= part
	if not is_landed() and not _game.flight.shuttles:
		_left_unseen()
		return
	if pilot.is_out():
		pilot.pass_day(hours)
		craft_guard.skip(hours)
	if men.is_empty():
		return
	if hours > 1.0 and not _game.building.camp and casualty.wounded() == null: # that is the first thing they do
		_game.building.camp = true
		hangs_rope(true)
		if _generator() and not _generator().running:
			sweep.starts_at_once(26)
	vanguard.skip(hours)
	_game.alife.withdrawal.skip(hours)
	sweep.skip(hours)
	test_line.skip(hours)
	test_kit.skip()
	seats.skip()
	if casualty.wounded(): # up at the fire, and the other one beside him
		casualty.start_over()
		for man in men:
			if man.does == Soldier.Does.DOWN:
				man.enter(ROOF, RoofCamp.FIRE_AT + Casualty.LIES_AT)
			else:
				man.enter(ROOF, RoofCamp.FIRE_AT + Casualty.LIES_AT + 60.0)
		_go(Task.POST)
		return
	var camps := _game.building.camp
	var posts := _game.building.checkpoint and task != Task.POST
	_go(Task.CHECKPOINT if posts else (Task.CAMP if camps else Task.POST))
	_settle_men()
	callers.skip(hours)


## Each at his place, where they are now, with everything that lies there.
func _settle_men() -> void:
	var base := _base()
	for i in men.size():
		men[i].start(Soldier.Does.STANDS)
		men[i].enter(base.place, base.x + (base.reads[i] if task != Task.POST else _spot_for(i)))
		men[i].eat_up()


## Where they live for now, and the spots in it: {place, x, eats, reads, sleeps, strolls}.
func _base() -> Dictionary:
	match task:
		Task.CAMP, Task.CHECKPOINT, Task.ESCORT: return camp()
		Task.SEARCH, Task.CHECK, Task.HOSTILE, Task.DETAIN when sweep.solo and _game.building.camp: return camp()
	return {place = ROOF, x = door_x(), eats = EATS_AT, reads = READS_AT, sleeps = SLEEPS_AT, strolls = STROLLS}


## It does not fly without them, and they are back in time.
func _mind_craft(delta: float) -> void:
	_hold_wait -= delta
	if _hold_wait <= 0.0:
		_hold_wait = 8.0
		if task in [Task.SEARCH, Task.CHECK, Task.CONTACT, Task.FALL_BACK, Task.HOSTILE, Task.CAMP, Task.CHECKPOINT, Task.ESCORT, Task.RESCUE, Task.DETAIN] or test_line.holds_craft() or seats.flies_first() or not pilot.can_fly():
			_hold_craft(10.0, false)
	if task == Task.POST and _is_time_to_go(PACKS_UP) and pilot.can_fly() and not _game.flight.broken:
		_go(Task.BOARD)
	elif task == Task.POST and _for > 3.0 and casualty.wounded() == null and Conversation.current(_game) == null and must_restock():
		_leaves_to_restock()
		_go(Task.BOARD)
	elif task in [Task.POST, Task.ALONE] and not is_landed() and not _game.flight.shuttles and _for > 5.0:
		_left_unseen()


## It is off, and nobody saw them get in.
func _left_unseen() -> void:
	guests.leave()
	rescue.leave(true)
	seats.lifts()
	_go(Task.AWAY)


## Their three days are over, and never before that. They wait for whoever has given blood, and for whoever is in line.
func _is_time_to_go(hours: float) -> bool:
	return _leaves_within(hours) and not _game.flight.broken and (last_man.is_on() or not test_line.holds_craft()) and not seats.flies_first()


# --- the roof -----------------------------------------------------------------------------------------------------

func is_bedtime(man: Soldier) -> bool:
	return man in men and (_sleeps_at(men.find(man), _game.clock.hour) or _catches_up(men.find(man)))


## Too tired to go anywhere, after a night of work or scouting: he sleeps by day until he can go on, one after the other.
func _catches_up(which: int) -> bool:
	var man := men[which]
	if last_man.is_on() or _base().is_empty() or man.place != _base().place or objectives.guards(man) or men.any(func(other: Soldier) -> bool: return other != man and other.does == Soldier.Does.SLEEPS):
		return false
	return man.needs.levels.rest < (RESTED if man.does == Soldier.Does.SLEEPS else TOO_TIRED)


func _sleeps_at(which: int, hour: float) -> bool:
	return last_man.sleeps(men[which]) if last_man.is_on() else Person.is_in(SLEEP[which], hour)


## Up at the helicopter they take turns. Down in the building they only stand guard for somebody, see Objectives.
func _keeps_guard(which: int) -> bool:
	return objectives.guards(men[which]) if _base().has("looks") else _is_guard(which, _game.clock.hour)


static func _is_guard(which: int, hour: float) -> bool:
	return GUARD[which].any(func(span: Array) -> bool: return Person.is_in(span, hour))


func _spot_for(which: int) -> float:
	if _sleeps_at(which, _game.clock.hour):
		return SLEEPS_AT[which]
	return GUARDS_AT if _is_guard(which, _game.clock.hour) else READS_AT[which]


func _keep_post(delta: float) -> void:
	if _meets_survivor():
		_meet()
		return
	_think -= delta
	if _think <= 0.0:
		_think = 1.0
		if _can_set_out() and sweep.secured.has(Sweep.TOP):
			var flare: Array = _game.factions.flare
			if flare and _game.traces.now() - flare[2] < FLARE_COUNTS and _game.building.knows(flare[0]) and _game.building.floor_of(flare[0]) == 26 and flare[0] != ROOF and callers.room == "":
				search_for(flare[0], flare[1]) # whoever called them is there
			else:
				_set_out()
			return
	if _rest_until <= _game.traces.now() and casualty.wounded() == null and not screening.is_going_on() and sweep.secures_roof(delta):
		return
	_have_days(delta)


## Two plans pulled at him in turn, see Soldier._mind_flips. All of them are off, and he thinks again.
func drops_plans(man: Soldier) -> void:
	if not man in men:
		return
	rescue.drops(man)
	if leads.is_on() and leads.follower() == man:
		leads.drop()
	if task == Task.SEARCH and man == leader() and not callers.is_coming() and not _packs:
		sweep.drops_trip()
		_target = []
		_door = ""
		_doors_left = 0


func _have_days(delta: float) -> void:
	for i in men.size():
		if not screening.uses(men[i]) and not rescue.walks_up(men[i]):
			_have_day(i, delta)


func _have_day(which: int, delta: float) -> void:
	var man := men[which]
	var levels := man.needs.levels
	if man.does in [Soldier.Does.EATS, Soldier.Does.DRINKS, Soldier.Does.LANDS, Soldier.Does.DOWN, Soldier.Does.FALLS, Soldier.Does.FLINCHES]:
		return
	if man.does == Soldier.Does.CLIMBS and man.place == _base().place: # whatever that was for: he gets off the rope first
		if man._for >= Soldier.GETS_OUT:
			man.start(Soldier.Does.STANDS)
		return
	if _game.alife.greetings.walks_over(man, delta):
		return
	if sweep.walks_with_you(man, delta):
		return
	if man.is_talking():
		man.start(Soldier.Does.STANDS)
		man.look_at_survivor()
		return
	if _game.undertaking.soldier_works(man, delta):
		return
	if test_kit.tends(man, delta) or man.does == Soldier.Does.TESTS and man._for < 9.0:
		return
	var base := _base()
	var at: float = base.x
	if man.place != base.place: # back from somewhere else
		_travel(man, base.place, at + base.reads[which], Soldier.WALKS, delta)
		return
	if absf(man.x - at) < 140.0 and man.place == base.place: # food and batteries are in there
		man.eat_up()
	if _wary > 0.0 and man.does != Soldier.Does.SLEEPS: # they heard it: whatever else there is has to wait
		man.start(Soldier.Does.AIMS)
		man.facing = _hears_at
		return
	if levels.water < Person.EATS_BELOW and man.kit.water > 0:
		if man.does != Soldier.Does.SLEEPS:
			man.start(Soldier.Does.DRINKS)
			return
	var guards := _keeps_guard(which)
	if levels.food < Person.EATS_BELOW and man.does != Soldier.Does.SLEEPS:
		if man.walk_to(free_spot(man, at + base.eats[which]), Soldier.WALKS, delta):
			man.start(Soldier.Does.EATS)
		return
	if _sleeps_at(which, _game.clock.hour) or _catches_up(which):
		if man.does == Soldier.Does.SLEEPS or man.walk_to(free_spot(man, at + base.sleeps[which]), Soldier.WALKS, delta):
			man.start(Soldier.Does.SLEEPS)
		return
	if man.does == Soldier.Does.SLEEPS:
		man.start(Soldier.Does.STANDS)
	if sweep.rigs(man, delta):
		return
	if man.does == Soldier.Does.WORKS:
		man.start(Soldier.Does.STANDS)
	if guards and base.has("looks"):
		_look_out_of_camp(man, base, delta)
		return
	if guards:
		if man.walk_to(free_spot(man, _guards_at()), Soldier.WALKS, delta):
			man.start(Soldier.Does.GUARDS)
			man.facing = -1.0
		return

	if levels.sanity < 0.95 and man.does != Soldier.Does.READS and _stands[which] <= 0.0:
		if man.walk_to(free_spot(man, at + base.reads[which]), Soldier.WALKS, delta):
			_stands[which] = 40.0 # then he stretches his legs
			man.start(Soldier.Does.READS)
		return
	if man.does == Soldier.Does.READS:
		return
	_stands[which] = maxf(0.0, _stands[which] - delta)
	var spot := clampf(_strolls[which], at + base.strolls.x, at + base.strolls.y) # they may have moved since
	if man.walk_to(free_spot(man, spot), Soldier.WALKS, delta):
		man.start(Soldier.Does.STANDS)
		if randf() < delta / 7.0:
			_strolls[which] = at + randf_range(base.strolls.x, base.strolls.y)


## From one row of sandbags to the other, a good while at each.
func _look_out_of_camp(man: Soldier, base: Dictionary, delta: float) -> void:
	_looks[1] -= delta
	if _looks[1] <= 0.0:
		_looks = [1 - _looks[0], LOOKS_FOR * randf_range(0.7, 1.4)]
	if man.walk_to(free_spot(man, base.x + base.looks[_looks[0]]), Soldier.WALKS, delta):
		man.start(Soldier.Does.GUARDS)
		man.facing = -1.0 if _looks[0] == 0 else 1.0


## The pilot has a day of her own beside the helicopter. When somebody comes near, or the thing, that goes first.
func _guard_craft(delta: float) -> void:
	if not pilot.is_out() or task in [Task.BOARD, Task.HOSTILE]:
		return
	if pilot.does == Soldier.Does.SLEEPS and not Person.is_in(Pilot.SLEEPS, _game.clock.hour): # the night is over
		pilot.start(Soldier.Does.STANDS)
	if not pilot.is_awake():
		return
	if pilot.is_talking():
		pilot.start(Soldier.Does.STANDS)
		pilot.look_at_survivor()
	elif _fire_at_it(pilot):
		if pilot.place != ROOF:
			_calls_for_help()
		elif men and task in [Task.POST, Task.CAMP, Task.SEARCH, Task.CHECK, Task.CHECKPOINT]: # that calls the others up
			_fall_back()
	elif _game.alife.teams.duty.leads(pilot, delta) or supplies.run(delta):
		return
	elif not craft_guard.keeps_busy() and not screening.uses(pilot):
		pilot.have_day(delta, task == Task.HOLD or _wary > 0.0)


## It is there while she is with the others, or on her way.
func _calls_for_help() -> void:
	if not task in [Task.CAMP, Task.SEARCH, Task.CHECK, Task.CHECKPOINT]:
		return
	for man in men:
		if man.is_awake() and man.place == pilot.place:
			_contact(man)
			return
	if _says_wait <= 0.0:
		_shout("\"Contact! It's on me! Heading back to the roof!\"", pilot, "all")
	supplies.step = Supplies.Step.BACK


# --- the camp -----------------------------------------------------------------------------------------------------

func _wait_below(delta: float) -> void:
	if _meets_survivor():
		_meet()
		return
	if _visits:
		come_to(_visits)
		return
	if _game.building.checkpoint and screening.is_waited_for(): # they ran, and come back for it
		_go(Task.CHECKPOINT)
		return
	if _is_time_to_go(PACKS_UP + 0.5) and Conversation.current(_game) == null and not men.any(rescue.walks_up):
		_says_when_back()
		_pack_up()
		return
	if must_restock() and Conversation.current(_game) == null and not is_wary() and not men.any(rescue.walks_up):
		_leaves_to_restock()
		_pack_up()
		return
	if supplies.must_fetch() and Conversation.current(_game) == null and not is_wary():
		_shout("\"Reyes can't bring us anything. We're going up for supplies.\"", leader())
		_pack_up()
		return
	if _knocks_for_test():
		return
	_think -= delta
	if _think <= 0.0 and not men.any(rescue.walks_up):
		_think = 1.0
		sweep.plan()
		if task != Task.CAMP:
			return
	_have_days(delta)


func _pack_up() -> void:
	_packs = true
	supplies.pack_up(rests_on())
	test_kit.comes_along()
	_game.building.checkpoint = false
	_game.building.posts.clear()
	if _generator():
		_generator().stop()
	_go(Task.SEARCH) # with no door left that means up


# --- the checkpoint -----------------------------------------------------------------------------------------------

## In front of the elevator on floor 25: sandbags, a lamp and a table. One minds the hall, James has the needle.
func _keep_checkpoint(delta: float) -> void:
	if not _game.building.checkpoint:
		_set_up_checkpoint(delta)
		return
	var hall := Building.place(SHAFT[2])
	if men.any(func(man: Soldier) -> bool: return (man.place != hall or man.does == Soldier.Does.LANDS) and not rescue.walks_up(man)):
		for i in men.size():
			if not rescue.walks_up(men[i]) and men[i].place != hall or men[i].does == Soldier.Does.LANDS:
				_travel(men[i], hall, SHAFT[3] + POST_AT.sets_up[i], Soldier.WALKS, delta)
		return
	if _meets_survivor():
		_meet()
		return
	if _visits:
		_go_to_door(_visits)
		return
	if _is_time_to_go(PACKS_UP + 0.6) and Conversation.current(_game) == null:
		_shout("\"Time's up! We're lifting off! Last call for floor 25!\"", leader())
		_pack_up()
		return
	if must_restock() and Conversation.current(_game) == null and not is_wary():
		_leaves_to_restock()
		_pack_up()
		return
	if _knocks_for_test():
		return
	if not test_line.holds_camp() and not screening.is_going_on() and _game.traces.now() > _post_until and not men.any(rescue.walks_up) and Conversation.current(_game) == null:
		_game.building.checkpoint = false
		_go(Task.SEARCH) # back up to their camp
		return
	_have_days(delta)


func _set_up_checkpoint(delta: float) -> void:
	var hall := Building.place(SHAFT[2])
	var ready := true
	for i in men.size():
		var man := men[i]
		if man.place != hall or man.does == Soldier.Does.LANDS:
			if man.does != Soldier.Does.LANDS and man != leader() and leader().does == Soldier.Does.CLIMBS: # one after the other
				man.start(Soldier.Does.GUARDS)
			else:
				_travel(man, hall, SHAFT[3], Soldier.WALKS, delta)
			ready = false
		elif man.does == Soldier.Does.LISTENS:
			ready = ready and man._for >= SETS_UP
		else:
			if man.walk_to(SHAFT[3] + POST_AT.sets_up[i], Soldier.WALKS, delta):
				man.start(Soldier.Does.LISTENS)
			ready = false
	if ready:
		_game.building.checkpoint = true
		_post_until = _game.traces.now() + POST_LASTS
		for man in men:
			man.start(Soldier.Does.STANDS)


## Nobody came back to her. She waits until the three days are over, calls, and leaves.
func _wait_alone(_delta: float) -> void:
	if _alone_until <= 0.0:
		_alone_until = _game.traces.now() + maxf(_game.flight.hours_left() - PACKS_UP, 0.02)
	if _says_wait <= 0.0 and pilot.is_shown() and randf() < _delta / 40.0:
		_say(["\"Ground team, this is Valkyrie-Two. Report.\"", "\"Valkyrie-Two to ground team. Does anyone copy?\""].pick_random(), pilot)
		radio.calls("Valkyrie-Two to ground team. Does anyone copy?", pilot, "all", true)
	if _game.traces.now() >= _alone_until and not screening.is_waited_for() and pilot.can_fly() and Conversation.current(_game) == null:
		_go(Task.BOARD)


func _meet() -> void:
	found_someone = true
	_say("\"Stop there! Hands where I can see them. Take out your ID, slowly.\"")
	var visits := _visits
	callers.by_rope = false
	_go(Task.CHECK)
	_visits = visits
	_waited = 0.0
	_asked = false


# --- below --------------------------------------------------------------------------------------------------------

func _can_set_out() -> bool:
	var clock := _game.clock
	if screening.is_waited_for() and (_game.building.checkpoint or test_kit.keeps_them_on()): # somebody waits for them down there
		return _game.traces.now() >= _rest_until and Conversation.current(_game) == null
	if not last_man.is_on() and (clock.hour < SETS_OUT.x or clock.hour > SETS_OUT.y) or _game.traces.now() < _rest_until or casualty.wounded() or men.all(func(man: Soldier) -> bool: return man.out_of_ammo()): # without a round left they hold the roof
		return false
	if Conversation.current(_game) or men.any(func(man: Soldier) -> bool: return man.needs.levels.values().min() < 0.3 or man.does == Soldier.Does.SLEEPS):
		return false
	return true


func _set_out() -> void:
	sweep.takes_plug(leader(), 26)
	_go(Task.SEARCH)
	_target = []
	sweep.sets_out_for(26)
	_lamps_left = 0 if _game.building.camp else 2
	_waited = 0.0


## The nearest door nobody knocked at yet that they can walk to, or "".
func _next_door() -> String:
	var from := leader()
	var best := ""
	var least := INF
	var far := _walks(from.place, from.x)
	var floor_now := sweep.floor_now if sweep.floor_now else _game.building.floor_of(from.place)
	for room: String in Building.ROOMS:
		if knocked.has(room) or not Building.is_apartment(room) or _game.building.floor_of(Building.place(Building.ROOMS[room][1])) != floor_now:
			continue
		var way := _way_to(far, Building.place(Building.ROOMS[room][1]), Building.ROOMS[room][2])
		var cost: float = way[0] + (0.0 if rescue.expects(room) else LISTED_FIRST) if way else INF # where somebody waits for them comes first
		if cost < least:
			least = cost
			best = room
	return best


func _choose_door() -> void:
	_door = _next_door() if _doors_left > 0 else ""
	_inside = false
	if _door:
		_hall = Building.place(Building.ROOMS[_door][1])
		_door_x = Building.ROOMS[_door][2]


## The nearest way in from which one can get to a spot in a place, out of what `_walks` found, or [].
func _way_to(far: Dictionary, to: String, to_x: float) -> Array:
	var best := []
	for one: Array in far.get(to, []):
		var cost: float = one[0] + absf(one[1] - to_x) + breach.costs(to, one[1], to_x) + LowGap.costs(_game, to, one[1], to_x)
		if (best.is_empty() or cost < best[0]) and not _is_barred(to, one[1], to_x):
			best = [cost, one[1], one[2]]
	return best


## Every hall and staircase that can be reached on foot: {place: [[how far, where one comes in, the first way there]]},
## once for each end one can come in from, because a gate may stand between the two.
## Gates only count in places that are built, so no way leads through one that is not. `_unseen` has those.
func _walks(from: String, from_x: float) -> Dictionary:
	var building := _game.building
	_unseen.clear()
	var got := {}
	var done := {}
	var open := [[0.0, from, from_x, []]]
	while not open.is_empty():
		open.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var spot: Array = open.pop_front()
		var key := "%s %d" % [spot[1], spot[2]]
		if done.has(key):
			continue
		done[key] = true
		if not _game.is_loaded(spot[1]):
			_unseen.append(spot[1])
			continue
		if not got.has(spot[1]):
			got[spot[1]] = []
		got[spot[1]].append([spot[0], spot[2], spot[3]])
		var ways: Array = building.ways(spot[1])
		if spot[1] == ROOF and not building.army_rope: # they can let it down
			ways = [[Building.place(WINDOW[0]), WINDOW[2], WINDOW[1], Building.Way.STAIRS]]
		for way: Array in ways:
			var leaves_room: bool = way[3] == Building.Way.DOOR and building.is_hall(way[0]) and _same_flat(spot[1], from)
			leaves_room = leaves_room or way[3] == Building.Way.INSIDE and not Building.CLOSETS.has(Building.short(way[0])) and (_same_flat(way[0], from) or goes_into and _same_flat(way[0], goes_into))
			leaves_room = leaves_room or way[3] == Building.Way.DOOR and goes_into != "" and _same_flat(way[0], goes_into)
			if not (way[3] in [Building.Way.CORNER, Building.Way.STAIRS] or leaves_room):
				continue
			if Building.short(way[0]) == "roof_access": # they don't know about the room below the roof
				continue
			if Building.is_shaft(way[0], spot[1]) and (Building.has_no_shaft(building.floor_of(way[0])) or Building.has_no_shaft(building.floor_of(spot[1]))): # the shaft is shut there
				continue
			if _is_barred(spot[1], spot[2], way[1]) or building._is_chained(way, spot[1]) and not (_is_rope(way[0], spot[1]) or breach.cuts_chain() and _is_at_chain(way[0], spot[1])):
				continue
			open.append([spot[0] + absf(spot[2] - way[1]) + 40.0 + breach.costs(spot[1], spot[2], way[1]) + LowGap.costs(_game, spot[1], spot[2], way[1]), way[0], way[2], spot[3] if spot[3] else way])
	return got



static func _same_flat(one: String, other: String) -> bool:
	return Building.home_of(Building.short(one)) == Building.home_of(Building.short(other))


## Where only their own ropes lead: over the edge of the roof, and down the elevator shaft.
func _is_rope(one: String, other: String) -> bool:
	return ROOF in [one, other] or Building.is_shaft(one, other)


func _is_barred(place: String, from: float, to: float) -> bool:
	return breach.bars(place, from, to)


func _is_at_chain(one: String, other: String) -> bool:
	return _game.building._is_locked_out(Building.short(other), Building.short(one)) or _game.building.chained and [Building.short(one), Building.short(other)].all(func(short: String) -> bool: return short in ["stairs_25", "stairs_26"])


## With tools. From then on anything can come up there.
func _cut_chain() -> void:
	_game.building.chained = false
	var gate := _game.place_called(Building.place("stairs_25")).get_node_or_null("ChainGate") as StairGate
	if gate:
		gate.locked = false
		gate.is_open = true
		gate.amount = 1.0
	_game.sounds.play_from(Building.place("stairs_26"), "locked", _game, 826.0, 0.8)
	_game.mimic.hear_people(Building.place("stairs_25"), 74.0, 0.8)


## The way there, which stays the same for a moment: to look for it at every step costs too much.
func _way_of(man: Soldier, to: String, to_x: float, speed: float) -> Array:
	var asks := [man.place, to, roundf(to_x), goes_into, forces_shutters, speed < Soldier.RUNS, breach.known.size(), breach.has_tools()]
	var kept: Array = _ways.get(man, [])
	if kept and kept[0] == asks and _seconds < kept[1]:
		return kept[2]
	var found := _way_to(_walks(man.place, man.x), to, to_x)
	if found.is_empty() and _unseen.is_empty() and breach.may_force(man, speed):
		found = breach.forced_way(man, to, to_x)
	if found:
		_ways[man] = [asks, _seconds + KEEPS_WAY, found]
	return found


## One step on the way to a spot anywhere. True once there, or when there is no way.
func _travel(man: Soldier, to: String, to_x: float, speed: float, delta: float) -> bool:
	if man.does in [Soldier.Does.LANDS, Soldier.Does.FALLS, Soldier.Does.FLINCHES, Soldier.Does.DOWN]:
		return false
	if man in men and man.does != Soldier.Does.CLIMBS and _game.alife.withdrawal.is_moving() and man == _game.alife.withdrawal.guide() and _game.alife.withdrawal.waits_for_them(man, delta): # the police are behind him
		if man.does != Soldier.Does.GUARDS:
			man.start(Soldier.Does.GUARDS)
			man.facing = -man.facing
		return false
	if man.place == to and not breach.shuts(to, man.x, to_x):
		return not breach.meets(man, to_x, delta) and man.walk_to(_game.place_called(man.place).to_stand(to_x), speed, delta)
	var on_foot := _game.alife.withdrawal.way_on_foot(man, to, to_x)
	var found := [0.0, 0.0, on_foot] if on_foot else _way_of(man, to, to_x, speed)
	if found.is_empty() and _has_flat_door(man, to):
		return _through_flat(man, to, speed, delta)
	if found.is_empty():
		man.start(Soldier.Does.STANDS)
		if _unseen: # nobody has built the way there yet
			_game.place_called(_unseen[0])
			return false
		breach.no_way(man, to, to_x)
		return true
	var way: Array = found[2]
	if way.is_empty(): # it is in this place, behind something they have to open
		return not breach.meets(man, to_x, delta) and man.walk_to(_game.place_called(man.place).to_stand(to_x), speed, delta)
	var level := _game.place_called(man.place)
	if breach.meets(man, way[1], delta):
		return false
	if man.does == Soldier.Does.CLIMBS:
		if man._for >= Soldier.GETS_OUT:
			var from := man.place
			man.enter(way[0], way[2])
			man.start(Soldier.Does.LANDS)
			_game.sounds.play_from(way[0], "lift_bell" if Building.is_shaft(way[0], from) and _game.building.is_lift_done() else "cloth", _game, way[2], 0.5)
			_game.hint_from(way[0], way[2], 0.4)
			if way[0] != ROOF:
				_game.mimic.hear_people(way[0], way[2], ROPE_LOUD)
		return false
	if man.walk_to(clampf(way[1], level.walk_from, level.walk_to), speed, delta):
		if _is_rope(way[0], man.place):
			if ROOF in [way[0], man.place]:
				hangs_rope(true)
			else:
				hangs_shaft_rope(true, mini(_game.building.floor_of(way[0]), _game.building.floor_of(man.place)))
			man.start(Soldier.Does.CLIMBS)
			_game.alife.withdrawal.climbs(man, way)
			return false
		if _is_at_chain(way[0], man.place):
			if _game.building._is_locked_out(Building.short(man.place), Building.short(way[0])):
				_game.building.open_floor_22()
			else:
				_cut_chain()
		man.enter(way[0], way[2])
	return false


## He is in a flat, or has to get into one where one of them went before him. `_walks` knows nothing about those doors.
func _has_flat_door(man: Soldier, to: String) -> bool:
	var here := Building.home_of(Building.short(man.place))
	var there := Building.home_of(Building.short(to))
	return man.place != to and (Building.ROOMS.has(here) or Building.ROOMS.has(there) and (not _game.is_locked(there) or men.any(func(one: Soldier) -> bool: return Building.home_of(Building.short(one.place)) == there)))


## One step out of a flat, into one, or from one storey of it to the other. Always false: from the other side of the last door
## `_travel` goes on by itself.
func _through_flat(man: Soldier, to: String, speed: float, delta: float) -> bool:
	var name_of := Building.short(man.place)
	var room := Building.home_of(name_of)
	var other := Building.home_of(Building.short(to))
	var step := [] # to where he walks, the place behind it, and where he comes in
	if Building.behind(name_of):
		var inner := Building.behind(name_of)
		step = [inner[2], Building.place(inner[0]), inner[1]]
	elif room == other:
		var inner := Building.behind(Building.short(to))
		step = [inner[1], to, inner[2]] if inner else []
	elif Building.ROOMS.has(room):
		step = [Building.ROOMS[room][3], Building.place(Building.ROOMS[room][1]), Building.ROOMS[room][2]]
	else:
		var at: Array = Building.ROOMS[other]
		if man.place != Building.place(at[1]):
			return _travel(man, Building.place(at[1]), at[2], speed, delta) and man.place != Building.place(at[1])
		step = [at[2], Building.place(other), at[3]]
	if step.is_empty():
		return true
	var level := _game.place_called(man.place)
	if man.walk_to(clampf(step[0], level.walk_from, level.walk_to), speed, delta):
		_game.sounds.play_from(man.place, _game.building.door_sound(man.place, step[1]), _game, man.x, 0.4)
		_game.place_called(step[1])
		man.enter(step[1], step[2])
	return false


## There is a way for him, and it does not stand in it: he would have to get past it to the door.
func _can_get_back(man: Soldier, to: String, to_x: float) -> bool:
	if man.place == to:
		return true
	if not _way_of(man, to, to_x, Soldier.RUNS).is_empty():
		return true
	var room := Building.home_of(Building.short(man.place))
	if not Building.ROOMS.has(room):
		return not _unseen.is_empty() # nobody has built the way there yet
	var inner := Building.behind(Building.short(man.place))
	var door: float = inner[2] if inner else Building.ROOMS[room][3]
	return not _sees_it(man) or (_game.mimic.x - man.x) * (door - man.x) <= 0.0 or absf(_game.mimic.x - man.x) > absf(door - man.x)


## The second one stays a few steps behind and covers the way they came.
func _follow(delta: float, speed := Soldier.WALKS) -> void:
	var first := leader()
	var team := _together().filter(func(man: Soldier) -> bool: return man != first)
	for i in team.size():
		if team[i].is_awake() and not screening.uses(team[i]):
			_follows(team[i], first, FOLLOWS_AT[team.size() - 1 - i], speed, delta, i == 0)


## So far behind the first one: whoever is nearest to the front in `men` walks right behind him.
const FOLLOWS_AT := [62.0, 124.0, 186.0]


func _follows(second: Soldier, first: Soldier, gap: float, speed: float, delta: float, is_last := true) -> void:
	if second.does in [Soldier.Does.RELOADS, Soldier.Does.THROWS, Soldier.Does.LANDS, Soldier.Does.DOWN, Soldier.Does.FALLS]:
		return
	if breach.is_at_it() and second.place == first.place: # he lends a hand, or watches
		return
	if first.does == Soldier.Does.CLIMBS and second.place == first.place: # one after the other
		second.start(Soldier.Does.GUARDS)
		return
	if second.place != first.place:
		_travel(second, first.place, first.x, maxf(speed, Soldier.HURRIES), delta)
		return
	if is_last and first.does == Soldier.Does.WALKS and _look_back(second, delta): # only one of them, whoever is behind all others
		return
	var behind := first.x - first.facing * gap
	if absf(second.x - behind) > (6.0 if second.does == Soldier.Does.WALKS else 40.0):
		second.walk_to(behind, speed if absf(second.x - behind) < 130.0 else Soldier.HURRIES, delta)
	else:
		second.start(Soldier.Does.GUARDS)
		if first.does != Soldier.Does.WALKS:
			second.facing = -first.facing


func _search(delta: float) -> void:
	var first := leader()
	if sweep.solo: # the others go on with their day up there
		for i in men.size():
			if men[i] != first and not screening.uses(men[i]) and not _game.medics.uses(men[i]):
				_have_day(i, delta)
	if not callers.is_on_rope() and _meets_survivor():
		var target := _target
		_meet()
		_target = [] if target and target[0] == _game.level.scene_file_path else target # that was them
		return
	if _together().any(func(man: Soldier) -> bool: return man.is_talking()):
		for man in _together():
			if man.is_shown():
				man.start(Soldier.Does.STANDS)
				man.look_at_survivor()
		return
	if _breaks_in > 0.0:
		_break_in(delta)
		return
	if _inside:
		_look_inside(delta)
		return
	if _lamps_left > 0:
		_set_up(delta)
		return
	if callers.ropes_down(delta):
		return
	if not sweep.stacks():
		_follow(delta, maxf(callers.pace(), _game.alife.important.pace()))
	if _target:
		_go_to_sign(delta)
		return
	if sweep.solo and sweep.floor_now and not _packs and test_line.at_door == "" and _knocks_for_test():
		sweep.drops_trip()
		return
	if not _packs and sweep.works_below(delta):
		return
	if _door == "" and _doors_left > 0 and not _packs: # the first one on this floor
		_choose_door()
		if _door:
			return
		for place in _unseen:
			if _game.building.floor_of(place) == sweep.floor_now: # nobody has built that part yet
				_game.place_called(place)
				return
		sweep.has_no_door_left()
		_doors_left = 0
	if _door == "": # done for this time
		if _game.building.checkpoint and not _packs:
			_go(Task.CHECKPOINT)
			return
		if _game.building.camp and not _packs:
			var home := camp()
			if _travel(first, home.place, home.x, Soldier.WALKS, delta) and _together().all(func(man: Soldier) -> bool: return man.place == first.place and not man.does in [Soldier.Does.CLIMBS, Soldier.Does.LANDS]):
				if first.place == home.place:
					_go(Task.CAMP)
				elif sweep.camp_floor != 26: # cut off from there: the camp on 26 is still theirs
					sweep.camp_floor = 26
			return
		if _travel(first, ROOF, _guards_at(), Soldier.WALKS, delta) and _together().all(func(man: Soldier) -> bool: return man.place == ROOF):
			_rest_until = _game.traces.now() + RESTS
			_go(Task.POST)
		return
	match first.does:
		Soldier.Does.KNOCKS:
			if first._for >= 1.4:
				first.start(Soldier.Does.LISTENS)
				if _visits != _door and test_line.at_door != _door:
					rescue.knocks(_door, first)
				if _is_behind(_door):
					DoorVoice.at_door(_game, VoiceCall.new(false, _answered_through_door), _waits_at_door())
				if _is_behind(_door) or first.is_shown():
					_say("\"%s. Time is %s. %s\"" % [SoldierTalk.hails(first.surname()), VoiceCall.hour_words(_game.clock.hour), "It's your turn for the blood test. We wait one hour." if test_line.at_door == _door else (callers.at_door() if _visits == _door else "Garret Vance, we're here for you and your family. Open up." if _door == Important.ROOM and _game.alife.important.is_going() else "Anyone inside?")], first)
		Soldier.Does.LISTENS:
			if _is_behind(_door) and Conversation.current(_game):
				first._for = _waits_at_door() - 3.0 # they are talking
			elif first._for >= _waits_at_door() and _seconds >= _id_until and not rescue.is_opening(_door):
				_done_at_door(first)
		_:
			forces_shutters = callers.pace() > Soldier.WALKS
			var there := _travel(first, _hall, _door_x, maxf(callers.pace(), _game.alife.important.pace()), delta)
			forces_shutters = false
			if there:
				if first.place != _hall and callers.finds_way_round():
					return
				if first.place != _hall: # the way is gone
					if callers.is_coming():
						callers.came_for_nothing()
					knocked[_door] = "no way"
					test_line.at_door = ""
					_visits = "" if _visits == _door else _visits
					_choose_door()
					return
				first.start(Soldier.Does.KNOCKS)
				DoorVoice.knock(_game, _door, KNOCK_LOUD, 1) # once, and it is known for that
				_game.mimic.hear_people(_hall, _door_x, KNOCK_LOUD)


func _waits_at_door() -> float:
	if test_line.at_door == _door:
		return LISTENS_LONGER
	if _visits == _door:
		return WAITS_FOR_CALLER
	return LISTENS_LONGER if _knows_somebody_in(_door) else LISTENS


func _done_at_door(first: Soldier) -> void:
	if test_line.at_door == _door: # that was all he came for
		test_line.at_door = ""
		test_line.knocked()
		first.start(Soldier.Does.STANDS)
		_doors_left = 0
		_door = ""
		return
	var called := _visits == _door
	knocked[_door] = "home" if _knows_somebody_in(_door) and (is_cleared() or not called) else "nobody"
	first.start(Soldier.Does.STANDS)
	_doors_left -= 1
	rescue.nobody_at(_door)
	if _door == Important.ROOM:
		_game.alife.important.nobody_opened()
	if not called and not _knows_somebody_in(_door) and sweep.finds_someone(_hall, _door_x): # that is enough for one trip
		_doors_left = 0
		_choose_door()
		return
	if called:
		_visits = ""
		if not callers.is_met:
			callers.came_for_nothing()
		_doors_left = ON_THE_WAY if is_cleared() and not _game.building.checkpoint else 0
		if is_cleared():
			_doors_left = 0
		if not is_cleared():
			_say("\"No answer. We'll be at the elevator. Come out when you have your ID.\"" if _game.building.checkpoint else "\"No answer. We're going back up. Call again when you have your ID.\"")
			_choose_door()
			return
	if _game.is_locked(_door) and knocked[_door] == "nobody" and breach.may_break_in(_door):
		_breaks_in = 0.001
		return
	if _game.is_locked(_door) or _knows_somebody_in(_door):
		if knocked[_door] == "nobody" and objectives.is_last_knock(_door): # nobody comes back for that one
			_game.glowsticks.marks(first, _door)
		_choose_door()
	else:
		_go_in()


## Nobody has answered, and they have no key for it: with one of the tools. The other one watches the hall.
func _break_in(delta: float) -> void:
	var first := leader()
	if first.place != _hall or absf(first.x - _door_x) > 40.0 or not _game.is_locked(_door): # driven off, or somebody else has opened it
		_breaks_in = 0.0
		first.start(Soldier.Does.STANDS)
		_choose_door()
		return
	if first.does != Soldier.Does.WORKS:
		first.start(Soldier.Does.WORKS)
		if first.is_shown():
			_say("\"No answer, and it's locked. Opening it.\"", first)
	_breaks_in += delta
	if fmod(_breaks_in, Toolbox.CREAKS_EVERY) < delta:
		breach._is_loud(first, "locked", Toolbox.FORCES_LOUD)
	if _breaks_in < Toolbox.FORCES_FOR:
		return
	_breaks_in = 0.0
	first.start(Soldier.Does.STANDS)
	breach.breaks_in(_door)
	_go_in()


## Whoever lives there has come out, and is with them now or was sent back in.
func has_opened(room: String) -> void:
	if task != Task.SEARCH or _door != room:
		return
	knocked[room] = "home"
	_doors_left -= 1
	if room == Important.ROOM:
		_game.alife.important.has_opened()
	if not rescue.listed.values().any(func(one: Dictionary) -> bool: return one.room == room):
		_game.glowsticks.marks(leader(), room)
	_choose_door()


## To where the flare burned, a look round there, and from there on from door to door.
func _go_to_sign(delta: float) -> void:
	var first := leader()
	if first.does == Soldier.Does.LISTENS:
		if for_police and _game.alife.withdrawal.holds_guide():
			return
		_looks_for += delta
		if _looks_for >= (LISTENS_LONGER if not for_police else WAITS_FOR_POLICE * (2.0 if _game.alife.police_radio.comes_out() else 1.0)) or for_police and _game.alife.ascent.has_joined:
			var met := for_police and _game.alife.ascent.has_joined
			_target = []
			first.start(Soldier.Does.STANDS)
			if for_police and not met:
				_say(RadioTalk.NOBODY, first)
			elif not for_police and not _by_sign and first.is_shown():
				_say("\"Nothing here. Heading back.\"", first, "james")
			for_police = false
			_choose_door()
		return
	var level := _game.place_called(_target[0])
	goes_into = _target[0] if Building.ROOMS.has(Building.short(_target[0])) else "" # somebody lies in there, see Fooled
	var is_there := _travel(first, _target[0], clampf(_target[1], level.walk_from + 20.0, level.walk_to - 20.0), Soldier.HURRIES, delta)
	goes_into = ""
	if is_there:
		if first.place != _target[0]: # no way there
			_target = []
			_choose_door()
			return
		first.start(Soldier.Does.LISTENS)
		if for_police:
			_looks_for = 0.0
			_say(RadioTalk.ARRIVED, first)
		elif first.place == _game.level.scene_file_path:
			_say("\"%s! We saw your flare! Come out, hands where I can see them!\"" % SoldierTalk.SERVICE[leader().surname()] if _by_sign else "\"%s! Who's there? Hands where I can see them!\"" % SoldierTalk.SERVICE[leader().surname()], first)


## Lamps and sandbags on both sides of the window. Then they start the generator beside the stairs, because floor 26 has no
## power and the intercoms need it.
func _set_up(delta: float) -> void:
	if _game.building.camp:
		if not sweep.secured.has(26): # the halls first, then the light
			_follow(delta)
			sweep.secures(delta)
			return
		_start_generator(delta)
		return
	var ready := true
	for i in men.size():
		var man := men[i]
		if man.place != Building.place(WINDOW[0]):
			_travel(man, Building.place(WINDOW[0]), WINDOW[1], Soldier.WALKS, delta)
			ready = false
		elif man.does == Soldier.Does.LANDS:
			ready = false
		elif man.does == Soldier.Does.LISTENS:
			ready = ready and man._for >= SETS_UP
		elif man.walk_to(WINDOW[1] + LAMPS_AT[i], Soldier.WALKS, delta):
			man.start(Soldier.Does.LISTENS)
			ready = false
		else:
			ready = false
	if ready:
		_game.building.camp = true
		_pulls = 0
		for man in men:
			man.start(Soldier.Does.STANDS)


func _generator() -> Generator:
	return sweep.engine_of(26)


func _start_generator(delta: float) -> void:
	var first := leader()
	var engine := _generator()
	var is_there := engine != null and first.place == Building.place(Sweep.engine_at(26)[0])
	if engine == null or engine.running and not is_there or not engine.running and not sweep.takes_plug(first, 26):
		_lamps_left = 0
		sweep.solo = false
		first.start(Soldier.Does.STANDS)
		return
	sweep.solo = men.size() > 1 # it takes hours, and nobody has to watch: the other one stays in the camp
	if sweep.visits_engine(first, 26, delta):
		_lamps_left = 0
		sweep.solo = false
		if engine.running and (_last_man().is_shown() or first.is_shown()):
			_say("\"Power's on. Start with the intercoms.\"")


func _can_get_to(place: String, x: float) -> bool:
	_game.place_called(place) # a place that nobody has seen has no ways yet
	return leader().place == place or not _way_to(_walks(leader().place, leader().x), place, x).is_empty()


func _go_in() -> void:
	_inside = true
	var room := Building.place(_door)
	_game.sounds.play_from(_hall, _game.building.door_sound(_hall, room), _game, _door_x, 0.5)
	leader().enter(room, Building.ROOMS[_door][3])
	var level := _game.place_called(room)
	var to := level.walk_from + 120.0 if leader().x > level.width / 2.0 else level.walk_to - 120.0
	_inside_to = lerpf(leader().x, to, 0.65)
	for door in Senses.doors_between(_game, room, leader().x, _inside_to):
		if door.locked or door.bolted or door.stops_mimics(): # as far as that
			_inside_to = door.position.x + door.wall_width / 2.0 - signf(to - leader().x) * 40.0
			break


## Not locked: he takes a look with the light on while the other one minds the hall.
func _look_inside(delta: float) -> void:
	var first := leader()
	if not Building.ROOMS.has(_door): # called to somewhere else while he is still in there: he comes out first
		_door = Building.home_of(Building.short(first.place))
		if not Building.ROOMS.has(_door):
			_inside = false
			_choose_door()
			return
		_hall = Building.place(Building.ROOMS[_door][1])
		_door_x = Building.ROOMS[_door][2]
		_inside_to = Building.ROOMS[_door][3]
	for man in _together():
		if man != first:
			man.start(Soldier.Does.GUARDS)
	if first.does == Soldier.Does.LISTENS and first._for < 3.0:
		return
	if first.does == Soldier.Does.LISTENS:
		_inside_to = Building.ROOMS[_door][3]
		first.start(Soldier.Does.STANDS)
	var side := signf(_inside_to - first.x)
	for door: SideDoor in Senses.doors_between(_game, first.place, first.x, first.x + side * 40.0):
		if not door.is_open:
			door.is_open = true
			_game.sounds.play_from(first.place, door.opening_sound(), _game, first.x, 0.4)
		if not door.is_inside_tree(): # nobody there to see it swing
			door.amount = 1.0
		first.start(Soldier.Does.STANDS)
		return
	if first.walk_to(_inside_to, Soldier.WALKS, delta):
		if is_equal_approx(_inside_to, Building.ROOMS[_door][3]):
			first.enter(_hall, _door_x)
			_game.glowsticks.marks(first, _door)
			_choose_door()
		else:
			first.start(Soldier.Does.LISTENS)


## For the door itself, which only the survivor can answer. The soldiers never go by this.
func _is_behind(room: String) -> bool:
	return Building.home_of(Building.short(_game.level.scene_file_path)) == room


## Somebody has answered them there, or one of them has heard or seen somebody in there not long ago.
func _knows_somebody_in(room: String) -> bool:
	if _answered_in == room and _seconds - _answered_at < REMEMBERS_ANSWER:
		return true
	var known := senses.last_known(SoldierSenses.PERSON)
	return known and Building.home_of(Building.short(known.place)) == room and senses.since(SoldierSenses.PERSON) < REMEMBERS_ANSWER


## The one who follows something runs into somebody. Then that comes first.
func _meets_on_the_way() -> bool:
	if not _meets_survivor():
		return false
	leads.drop()
	return true


## They see the survivor, who is not hiding.
func _meets_survivor() -> bool:
	if is_cleared() or _game.traces.now() < distrusts_until or _seconds < _id_until or _game.survivor.is_hiding() or detention.is_sent():
		return false
	return men.any(func(man: Soldier) -> bool: return man.is_awake() and senses.sees_person(man))


## They keep their distance, one with the gun up and one with the tablet, and wait for an answer.
func _question(delta: float) -> void:
	var survivor := _game.survivor
	var talking := Conversation.current(_game)
	var asks := _last_man() if _last_man().is_shown() or not leader().is_shown() else leader()
	if sweep.solo and not asks.is_shown() and _partner(asks) and _partner(asks).is_shown():
		asks = _partner(asks)
	var done := _check == null and (is_cleared() or _game.traces.now() < distrusts_until)
	var near := false
	var follows := false
	var known := senses.last_known(SoldierSenses.PERSON)
	var at: Dictionary = known if known and not talking else ({place = _game.level.scene_file_path, x = survivor.world_x} if talking else {place = asks.place, x = asks.x + asks.facing * 60.0}) # a voice tells them where
	for i in men.size():
		var man := men[i]
		if sweep.solo and not man.is_shown(): # not both of them
			if men.any(func(other: Soldier) -> bool: return other.is_shown()):
				continue
		if man.place != at.place or not talking and not senses.sees_person(man): # where they were last seen
			if _chase(man, Soldier.RUNS, delta):
				follows = true
				continue
			if man.place != at.place:
				man.start(Soldier.Does.STANDS)
				continue
		var far := absf(man.x - at.x)
		near = near or senses.sees_person(man)
		if far > (130.0 + 66.0 * i if senses.sees_person(man) else THERE * 0.8) and not talking:
			man.walk_to(at.x, Soldier.RUNS if far > 340.0 else (Soldier.HURRIES if far > 260.0 else Soldier.WALKS), delta)
		else:
			man.start(Soldier.Does.STANDS if man == asks or done or talking else Soldier.Does.AIMS)
			man.facing = signf(at.x - man.x) if absf(at.x - man.x) > 2.0 else man.facing
	if talking:
		_waited = _waited + delta if talking._says == _last_said else 0.0
		_last_said = talking._says
		if _check == null or _check.is_done or _waited < WAITS_FOR_WORD:
			return
		talking.close()
	if _check and _check.is_done:
		_check = null
	_after_for = 0.0 if near else _after_for + delta * float(follows)
	if follows and not near: # still after them
		return
	_waited += delta
	if not done and not _asked and asks.is_shown() and asks.does == Soldier.Does.STANDS and asks._for > 0.8 and absf(survivor.velocity) < 1.0:
		check_at(asks)
		_asked = Conversation.current(_game) != null
	if done and _waited > 7.0:
		_go_on()
	elif not done and not near and _waited > 4.0:
		_say("\"Lost them. They can't be far. Search the hall.\"", asks)
		_go_on()
		_look_for_person()
	elif not done and _waited > WAITS_FOR_ANSWER:
		_say("\"No answer. We're moving on. Keep your distance.\"", asks)
		distrusts_until = _game.traces.now() + 0.5
		_go_on()


func _go_on() -> void:
	_check = null
	_waited = 0.0
	_go(Task.SEARCH)
	if is_cleared() and _visits: # that was who had called
		knocked[_visits] = "home"
		_visits = ""
		_doors_left = ON_THE_WAY if leader().place != camp().place and not _game.building.checkpoint else 0
	elif _visits and _game.traces.now() < distrusts_until:
		_visits = ""
	elif _visits:
		_doors_left = 1
		_door = _visits
		_hall = Building.place(Building.ROOMS[_door][1])
		_door_x = Building.ROOMS[_door][2]
		return
	if leader().place == ROOF and not _game.building.camp:
		_go(Task.POST)
	elif _lamps_left == 0:
		_choose_door()


## Asks for room and name, face to face.
func check_at(man: Soldier) -> void:
	if _game.traces.now() < distrusts_until:
		_say("\"You failed the check. Keep your distance.\"", man)
		return
	if detention.is_holding():
		return
	if detention.is_sent() and not IdentityCheck.has_card(_game):
		_say(Detention.GO_HOME.pick_random(), man)
		return
	var words := "%s. Time is %s." % [SoldierTalk.hails(man.surname()), VoiceCall.hour_words(_game.clock.hour)]
	var before := last_check
	var check := new_check(words, "Seems fine then. Hands down." if not Careers.is_valued() else "Seems fine then. Hands down. Good to have you.", IdentityCheck.Way.FACE)
	check.and_then = Dialogue.new(_game.findings.talk_of(man, man.talk()), man)
	if Conversation.open(_game, man.global_position, man.called, check.step, man):
		_check = check
		_waited = 0.0
	else: # they are talking already
		last_check = before


## For anybody who asks for them. Only who has shown an ID is known to them after that. Whoever has none and stands in
## front of them is held, see Detention.
func new_check(first: String, last: String, way: IdentityCheck.Way) -> IdentityCheck:
	var check := IdentityCheck.new(_game, first, last, way)
	last_check = check
	check.holds = way == IdentityCheck.Way.FACE and detention.can_hold()
	check.passed.connect(func() -> void:
		if way == IdentityCheck.Way.VOICE:
			return
		_id_until = 0.0
		detention.knows_papers()
		cleared = {name = check.called, room = check.room, day = _game.clock.day}
		screening.begin()
		callers.meets(check.is_military)
		_game.factions.all.military.feel(0.35 if Careers.is_valued() else 0.2))
	check.has_none.connect(func() -> void:
		if check.holds:
			detention.begin()
		else:
			wait_for_id())
	check.failed.connect(func() -> void:
		distrusts_until = _game.traces.now() + DISTRUSTS_FOR * (0.5 if Careers.is_valued() else 1.0) * clampf(1.0 - _game.factions.all.military.standing, 0.5, 1.6)
		_game.factions.all.military.feel(-0.1))
	return check


## The survivor holds the card up to the peephole, or speaks through the door.
func _answered_through_door(at: Node2D) -> void:
	if not Building.ROOMS.has(_door): # they have just turned to go
		return
	_answered_in = _door
	_answered_at = _seconds
	for man in _together(): # there is somebody behind that door
		senses.of(man).be_told(SoldierSenses.PERSON, Building.place(_door), Building.ROOMS[_door][3])
	var name_of := leader().surname()
	if is_cleared() and callers.is_coming() and callers.how != Callers.How.INTERCOM:
		callers.meets(true)
		leader()._for = WAITS_FOR_CALLER
		_say("\"Copy, %s. Come out. You're coming with us.\"" % cleared.name, leader())
		return
	if is_cleared():
		_say("\"Copy, %s. The box is free. Come to our checkpoint on %d.\"" % [cleared.name, rests_on()] if test_line.at_door == _door else "\"Copy, %s. We know you're in there.\"" % cleared.name, leader())
		return
	if _game.traces.now() < distrusts_until:
		_say("\"You failed the check. Stay inside.\"", leader())
		return
	if not IdentityCheck.has_card(_game) and (detention.is_sent() or outlaw == "no_id" or not Careers.has_papers()): # nothing to wait for
		_visits = ""
		callers.forget()
		_id_until = 0.0
		leader()._for = WAITS_FOR_CALLER
		_say("\"No ID, no flight. Stay inside and keep this door shut.\"", leader())
		return
	var check := new_check("%s. We're at your door." % SoldierTalk.hails(name_of), callers.at_open_door(), IdentityCheck.Way.DOOR)
	check.passed.connect(func() -> void: leader()._for = WAITS_FOR_CALLER) # no need to wait any longer
	Conversation.open(_game, at.global_position, SoldierTalk.hails(name_of), check.step, null, false)


# --- somebody whom they want dead -------------------------------------------------------------------------------------

## Another face, as far as they can tell. Nobody has to wear one.
func is_masked() -> bool:
	return _game.inventory.wearing("face") != null


## He has made them out, see SoldierSenses.
func _sees_survivor(man: Soldier) -> bool:
	return not man.does in [Soldier.Does.CLIMBS, Soldier.Does.LANDS, Soldier.Does.HELD] and senses.sees_person(man)


func _mind_outlaw() -> void:
	if outlaw and task in [Task.POST, Task.SEARCH, Task.CHECK, Task.CAMP, Task.CHECKPOINT, Task.ALONE] and not _game._dying and everybody().any(_sees_survivor):
		_turn_on_stranger()


## Whether they have seen that somebody walks about in the uniform of one of them.
var knows_uniform := false
const UNIFORM_LINES := {"navy_olive": "\"That's Doc's gear. Who the hell are you? ID. Now.\"", "navy_grey": "\"That's Wells's kit. Who the hell are you? ID. Now.\"",
	"navy_flight": "\"That's Reyes's vest. Where did you get that? ID. Now.\""}
const UNIFORM_COSTS := 0.4
## One that was in somebody's closet, see Loot.UNIFORM: none of them is missing it.
const UNIFORM_FOUND := "\"That's our kit. Where'd you get it? ID. Now.\""


## Whether one of them died in such a uniform.
func _is_of_fallen(id: String) -> bool:
	return fallen.any(func(one: Dictionary) -> bool: return Fallen.OUTFITS.get(one.look, "") == id)


## Close up they know whose it was. Whoever they had cleared has to show the ID again. If it was a dead friend's, they
## think less of them.
func _mind_uniform() -> void:
	if knows_uniform or not _game.looks_like_soldier() or outlaw or not task in [Task.POST, Task.SEARCH, Task.CAMP, Task.CHECKPOINT, Task.ALONE] or _game._dying or Conversation.current(_game):
		return
	for man in everybody():
		if man.is_awake() and absf(man.x - _game.survivor.world_x) < SoldierSenses.UNIFORM_FROM and _sees_survivor(man):
			knows_uniform = true
			_id_until = 0.0
			cleared = {}
			var id: String = _game.inventory.outfit().id
			var friends := _is_of_fallen(id)
			if friends:
				_game.factions.all.military.feel(-UNIFORM_COSTS)
			man.facing = signf(_game.survivor.world_x - man.x)
			_say(UNIFORM_LINES[id] if friends else UNIFORM_FOUND, man)
			return


func _turn_on_stranger() -> void:
	var talking := Conversation.current(_game)
	if talking:
		talking.close()
	if _inside and _last_man().place == _game.level.scene_file_path:
		leader().enter(_hall, _door_x)
	_check = null
	_go(Task.HOSTILE)
	_unseen_for = 0.0
	_say({"infected": "\"Infected! Open fire!\"", "runaway": "\"There's the runner! Open fire!\"", "pilot": "\"There's the attacker! Open fire!\"", "reputation": "\"That's the one killing people! Open fire!\"",
		"no_id": "\"No ID, and told to stay inside. Open fire!\""}.get(outlaw, "\"Contact! Open fire!\""))


## They fire as long as they see them.
func _hunt_stranger(delta: float) -> void:
	var survivor := _game.survivor
	var seen := false
	var chases := false
	var known := senses.last_known(SoldierSenses.PERSON)
	for man in everybody():
		if man.does in [Soldier.Does.DOWN, Soldier.Does.FALLS, Soldier.Does.FLINCHES]:
			continue
		if man == pilot and (senses.last_known(SoldierSenses.PERSON, pilot).get("place", "") != man.place or not pilot.is_awake()) or not man.is_out():
			continue
		if outlaw == "pilot" and _after_for == 0.0 and man.place != _after and not senses.last_known(SoldierSenses.PERSON).get("place", "") == man.place and man.does != Soldier.Does.LANDS: # they come for her
			_travel(man, _after, _after_x, Soldier.RUNS, delta)
			continue
		if man.does in [Soldier.Does.RELOADS, Soldier.Does.LANDS]:
			continue
		if not _sees_survivor(man):
			if man != pilot and _chase(man, Soldier.RUNS, delta):
				chases = true
			elif known and man.place == known.place and absf(man.x - known.x) > 60.0 and not _game._dying:
				man.walk_to(known.x, Soldier.WALKS, delta)
			elif man.does != Soldier.Does.CLIMBS:
				man.start(Soldier.Does.AIMS)
			continue
		seen = true
		man.facing = signf(survivor.world_x - man.x) if survivor.world_x != man.x else man.facing
		if not man.does in [Soldier.Does.AIMS, Soldier.Does.SHOOTS]:
			man.start(Soldier.Does.AIMS)
		if man.does == Soldier.Does.AIMS and man._for < TAKES_AIM or not man.is_ready():
			continue
		if man.fire():
			_shoot_at_survivor(man)
	if chases and not seen and _after_for == 0.0 and _says_wait <= 0.0:
		_say(["\"Around the corner! Go!\"", "\"That way! Stay on them!\""].pick_random())
	_after_for = 0.0 if seen else _after_for + delta * float(chases)
	_unseen_for = 0.0 if seen or chases else _unseen_for + delta
	if _unseen_for > (LOSES if outlaw != "pilot" else HUNTS_FOR) or _game._dying:
		if not _game._dying:
			_say("\"Lost them. Search the area.\"")
			distrusts_until = _game.traces.now() + STAYS_ANGRY
		if men.is_empty():
			_go(Task.ALONE)
		elif leader().place == ROOF:
			_go(Task.POST)
		else:
			_go_on()
			_look_for_person()


## After the survivor, to where somebody saw them go, and from there along their tracks. False when that leads nowhere.
func _chase(man: Soldier, speed: float, delta: float) -> bool:
	if _after_for > CHASES or _game._dying or not man.is_awake() or man.does in [Soldier.Does.HELD, Soldier.Does.DOWN]:
		return false
	if man.does == Soldier.Does.CLIMBS:
		return true
	var known := senses.last_known(SoldierSenses.PERSON)
	if known and man.place == known.place and absf(man.x - known.x) < THERE and senses.track_on(man):
		known = senses.last_known(SoldierSenses.PERSON)
	if known.is_empty() or man.place == known.place and absf(man.x - known.x) < THERE:
		return false
	if absi(_game.building.floor_of(man.place) - _game.building.floor_of(known.place)) > 1 or not leads._can_get_to(man, known.place, known.x):
		return false
	_travel(man, known.place, known.x, speed, delta)
	return true


## From where they last saw somebody they go on by what they find there.
func _look_for_person() -> void:
	var at := senses.last_known(SoldierSenses.PERSON)
	if at and task in [Task.SEARCH, Task.CAMP, Task.CHECKPOINT]:
		leads.go_to(at.place, at.x, "seen", "person")


func _shoot_at_survivor(man: Soldier) -> void:
	var survivor := _game.survivor
	_sound_shots(man)
	_game.mimic.hear(man.place, man.x, SHOT_LOUD, true, man.id_of())
	_aim_at_survivor(man)


func _aim_at_survivor(man: Soldier) -> void:
	var survivor := _game.survivor
	_game.bullets.fire_at(man, man.place, muzzle_of(man), survivor, "p12_hers" if man.look == "pilot" else "mp5", man.burst, (RUNNING_HELPS if survivor.sprinting else 1.0) * (CROUCHING_HELPS if survivor.crouching else 1.0) * Cast.of(man.look, "aim"))


## One bullet of theirs went into the survivor.
func hit_survivor(takes: float, from_x: float) -> void:
	if outlaw == "infected" and _game.needs.levels.health <= takes: # they make sure
		_game.survivor.collapse(from_x)
		Ending.begin(_game, "Positive. They kept their distance until I stopped moving.")
		return
	_game.be_shot(takes, from_x)


## From now on they shoot at the survivor on sight. Whoever only has no ID has done nothing to them.
func turn_against(why: String) -> void:
	outlaw = why
	cleared = {}
	_visits = ""
	callers.forget()
	pickup.step = Pickup.Step.NONE
	screening.end()
	var talking := Conversation.current(_game)
	if talking:
		talking.close()
	_check = null
	_go(Task.HOSTILE)
	_unseen_for = 0.0
	var known := senses.last_known(SoldierSenses.PERSON)
	if known.is_empty() or why == "pilot" and senses.since(SoldierSenses.PERSON) > REMEMBERS_ANSWER: # to where she was, and on from there
		known = {place = pilot.place, x = pilot.x}
	_after = known.place
	_after_x = known.x
	if not why in ["no_id", "armed"]: # they know nothing bad of them
		_game.factions.all.military.feel(-1.0)


# --- contact ------------------------------------------------------------------------------------------------------

func _sees_it(man: Soldier) -> bool:
	return man.is_out() and man.place == _game.mimic.place and senses.sees_it(man)


func _look_out(delta: float) -> void:
	_see_wait -= delta
	if _see_wait > 0.0 or task in [Task.CONTACT, Task.FALL_BACK, Task.HOLD, Task.BOARD, Task.ALONE] or task == Task.RESCUE and _gap() == INF:
		return
	_see_wait = 0.2
	_shine_wait -= 0.2
	if _shine_wait <= 0.0 and is_heard():
		for man in men:
			if man.gun_light_on and man.is_out():
				_game.mimic.see_light(man.place, man.x)
				_shine_wait = SHINES_AGAIN
	for man in men:
		if not man.is_awake() or man.does == Soldier.Does.HELD:
			continue
		if _sees_it(man): # also when it only walks past, or away
			_contact(man)
			return
		if senses.of(man).suspects(SoldierSenses.IT):
			_turn_to(man, _game.mimic.x, ["\"Movement, front.\"", "\"Something's back there. Put a light on it.\"", "\"I've got movement.\""], true)
		elif senses.of(man).suspects(SoldierSenses.PERSON) and not _has_told_them_off(man):
			_turn_to(man, _game.survivor.world_x, ["\"Who's there?\"", "\"You there! Step into the light!\""], false)


## Something is there, and he does not know yet what. He stops and points his gun and his light at it.
func _turn_to(man: Soldier, x: float, lines: Array, is_it: bool) -> void:
	if not task in [Task.POST, Task.SEARCH, Task.CAMP, Task.CHECKPOINT]:
		return
	if _still_for <= 0.0 and man.is_shown() and _says_wait <= 0.0 and Conversation.current(_game) == null:
		_say(lines.pick_random(), man)
	_still_for = maxf(_still_for, 0.6)
	if is_it:
		_wary = maxf(_wary, WARY_FOR * 0.5)
	if x != man.x:
		_hears_at = signf(x - man.x)
		man.facing = _hears_at


## One step of the mimic, or its fist on a door. Whoever hears it has his light on and looks that way. That is no reason
## to run.
func hear_steps(place: String, x: float, loud: float, bangs := false) -> void:
	if task in [Task.AWAY, Task.CONTACT, Task.FALL_BACK, Task.BOARD]:
		return
	for man in men:
		var got := senses.hears(man, place, x, loud)
		if got.is_empty() or senses.sees_it(man):
			continue
		senses.of(man).notice(SoldierSenses.IT, place, x)
		var in_tin := Building.is_duct(place)
		if _wary <= 0.0 and man.is_shown() and Conversation.current(_game) == null:
			_say((["\"It's at a door. It's trying to get in.\"", "\"Banging. Lights on.\""] if bangs else ["\"Movement in the vents.\"", "\"It's in the ducts. Watch the grilles.\""] if in_tin else ["\"Hold. I hear something.\"", "\"Something's in the hall. Lights on.\"", "\"Footsteps. Not ours.\""]).pick_random(), man)
		_wary = WARY_FOR
		_hears_at = 1.0 if got[1] > man.x else -1.0
		if man.does == Soldier.Does.SLEEPS:
			man.start(Soldier.Does.STANDS)
		_stop_for_noise()
		if task == Task.SEARCH and man == leads.follower() and not in_tin: # in the camp they let it come to them
			leads.go_to(place, x, "noise", "it")
		return


## Steps, or something that fell, and it was none of them.
func hear_somebody(man: Soldier, place: String, x: float, from_x: float) -> void:
	if task == Task.HOSTILE:
		senses.of(man).notice(SoldierSenses.PERSON, place, x)
		return
	if not task in [Task.SEARCH, Task.CAMP, Task.CHECKPOINT, Task.POST] or _together().any(_game.hail.is_for) or man.is_talking():
		return
	var is_known := _has_told_them_off(man)
	senses.of(man).notice(SoldierSenses.PERSON, place, x)
	if is_known:
		return
	_hears_at = 1.0 if from_x > man.x else -1.0
	if man.does == Soldier.Does.SLEEPS:
		man.start(Soldier.Does.STANDS)
	if man.is_shown() and _stop_wait <= 0.0 and _says_wait <= 0.0 and Conversation.current(_game) == null:
		_say(["\"Someone's there.\"", "\"Quiet. I heard something.\"", "\"Noise, over there. Check it.\""].pick_random(), man)
	_stop_for_noise()
	if man == leads.follower():
		if Building.is_duct(place) and not Building.is_duct(man.place): # as far as the grille
			leads.go_to(man.place, from_x, "noise", "person")
		else:
			leads.go_to(place, x, "noise", "person")


## Somebody calls for help. Who has never seen one of those faces goes there to help. Who has goes there to shoot.
func hears_plea(man: Soldier, place: String, x: float, by: Convert) -> void:
	if not task in [Task.SEARCH, Task.CAMP, Task.CHECKPOINT, Task.POST] or man.is_talking() or man != leads.follower() or leads.is_on():
		return
	var knows_them: bool = man.mind.knows_that("faces") or Cast.of("convert", "seen_through")
	if not leads.go_to(place, x, "noise", "person"):
		return
	if knows_them:
		man.mind.remember_face(by.id_of(), false)
	if _says_wait <= 0.0:
		_say(["\"That's what the last one said. Weapons up.\"", "\"Don't answer it. Light on it, and shoot.\""].pick_random() if knows_them else ["\"Civilian. Hold on! We're coming!\"", "\"Somebody's hurt. I'll go and look.\""].pick_random(), man)


## Their goggles show how warm somebody is. One of those is as cold as the room, whatever its face looks like, and the whole team hears that.
func recognizes(man: Soldier, one: Convert) -> void:
	man.mind.learn("faces", 1.0)
	man.mind.remember_face(one.id_of())
	for other: Soldier in everybody():
		if other != man and other.is_awake():
			other.mind.learn("faces", 1.0)
			other.mind.remember_face(one.id_of(), false)
	_say(["\"No heat on that one. That's not a person. Shoot it!\"", "\"It's cold. It's one of them! Open fire!\""].pick_random(), man)


## One of them has just seen the face of somebody open. He shouts it, and whoever hears that knows it too.
func saw_face(man: Soldier, one: Convert) -> void:
	_say("\"That's not a person! Shoot it!\"", man)
	for other: Soldier in everybody():
		if other != man and other.is_awake() and senses.hears(other, man.place, man.x, SHOUT):
			other.mind.learn("faces", 1.0)
			other.mind.remember_face(one.id_of(), false)


## They have dealt with whoever is about here. A step from there is no reason to stop again.
func _has_told_them_off(man: Soldier) -> bool:
	if is_cleared():
		return true
	return _game.traces.now() < distrusts_until and senses.last_known(SoldierSenses.PERSON).get("place", "") == man.place


func _stop_for_noise() -> void:
	if _stop_wait <= 0.0:
		_stop_wait = STOPS_AGAIN
		_still_for = maxf(_still_for, STOPS_FOR)


func _contact(man: Soldier) -> void:
	if _inside and man != leader(): # the other one is out of that room at once
		leader().enter(_hall, _door_x)
	_before = task
	if man.carries: # he needs his hands
		casualty.put_down(man)
	_go(Task.CONTACT)
	sweep.has_fought()
	_chased = true
	_check = null
	_flashes = 0
	_hits = 0
	_lost_for = 0.0
	_came_at_us = false
	_lost_one = false
	var talking := Conversation.current(_game)
	if talking and talking.with is Soldier:
		talking.close()
	var away := _partner(man)
	if away and away.is_awake() and away.place != man.place:
		_shout("\"Contact! %s, I need you here, now!\"" % short_name(away), man, "", FIRST_CRY)
	else:
		_shout("\"Contact! Light it up! Open fire!\"", man, "", FIRST_CRY)
	for one in men:
		if one.is_awake():
			one.start(Soldier.Does.AIMS)
			if one != man and one.place == man.place: # he points at it
				one.facing = signf(_game.mimic.x - one.x) if _game.mimic.x != one.x else one.facing
				senses.of(one).be_told(SoldierSenses.IT, _game.mimic.place, _game.mimic.x)


## Aims and fires, if he can see it. True when he does.
func _fire_at_it(man: Soldier) -> bool:
	if man.does in [Soldier.Does.HELD, Soldier.Does.THROWS, Soldier.Does.RELOADS, Soldier.Does.DOWN, Soldier.Does.FALLS, Soldier.Does.FLINCHES] or not _sees_it(man):
		return false
	var mimic := _game.mimic
	man.facing = signf(mimic.x - man.x) if mimic.x != man.x else man.facing
	if not man.does in [Soldier.Does.AIMS, Soldier.Does.SHOOTS]:
		man.start(Soldier.Does.AIMS)
	if man.does == Soldier.Does.AIMS and man._for < 0.45 or not man.is_ready():
		return true
	if man.fire():
		_shoot(man)
	return true


## The bullets fly from here on, see Bullets. Where one lands is up to how steady he is: light on it helps, and it is hard to
## follow while it runs at him.
func _shoot(man: Soldier) -> void:
	_sound_shots(man)
	var mimic := _game.mimic
	var steady: float = (LIT_HELPS if senses.light_at(mimic.place, mimic.x) > 0.5 else 1.0) * (RUNS_AT_THEM if mimic.is_charging() else 1.0) * (KNEELING_HELPS if man.is_on_knee() else 1.0) * Cast.of(man.look, "aim")
	_game.bullets.fire_at(man, man.place, muzzle_of(man), mimic, "p12_hers" if man.look == "pilot" else "mp5", man.burst, steady)


## Where his barrel ends, in the picture of the place he is in.
func muzzle_of(man: Soldier) -> Vector2:
	var end := Soldier.KNEELING_BARREL if man.is_on_knee() else man.barrel
	return Vector2(man.x + man.facing * end.x, _game.bullets.feet_at(man.place, man.x) - Person.FEET + end.y)


func _sound_shots(man: Soldier, many := 3) -> void:
	var where := man.place
	var at := man.x
	_glow.fired(_game, where, at)
	if man.look == "pilot": # a pistol
		for i in many:
			get_tree().create_timer(i * 0.11).timeout.connect(func() -> void: _game.sounds.play_shot(where, "p12_shot", _game, at))
	else:
		_game.sounds.play_shot(where, "mp5_burst", _game, at)
	_game.hint_from(where, at, SHOT_LOUD)


## It is hurt, and runs.
func _has_enough() -> bool:
	if _game.mimic.is_hurt() and senses.since(SoldierSenses.IT) < SAW_IT_RUN:
		_saw_it_hurt = true
	return _saw_it_hurt


## Seconds after which nobody who lost sight of it can say whether it is still coming.
const SAW_IT_RUN := 2.0
var _saw_it_hurt := false


func _fight(delta: float) -> void:
	_mind_grip(delta)
	if task != Task.CONTACT: # that was the last of them
		return
	var mimic := _game.mimic
	var fires := false
	_form_up(delta)
	for man in men:
		if man.does in [Soldier.Does.HELD, Soldier.Does.LANDS, Soldier.Does.DOWN, Soldier.Does.FALLS, Soldier.Does.FLINCHES]:
			continue
		if _backs == man:
			fires = true
			_fire_walking(man, delta)
			continue
		if _sees_it(man):
			fires = _fire_at_it(man) or fires
			continue
		var other := _joins(man)
		if other and other.place != man.place and (_sees_it(other) or (man == leader()) == sweep.solo): # they stay together, and only one of them comes, or they would change places
			_travel(man, other.place, other.x - other.facing * BEHIND, Soldier.RUNS, delta)
		elif not man.does in [Soldier.Does.RELOADS, Soldier.Does.THROWS]:
			man.start(Soldier.Does.AIMS)
	_lost_for = 0.0 if fires or _held else _lost_for + delta
	var near := _gap()
	_came_at_us = _came_at_us or near < TOO_NEAR and mimic.state == Mimic.State.PURSUE
	if _is_throwing() or _held or men.any(func(man: Soldier) -> bool: return man.does == Soldier.Does.FALLS):
		return
	if casualty.needs_help(): # it is out of the room
		_wary = WARY_FOR
		_go(Task.RESCUE)
	elif _has_enough(): # it may still have to get past them
		if _gap() == INF:
			_win()
	elif (near < TOO_NEAR or near < THROW_REACH and _for > FIRES_FOR and _flashes == 0) and _flashes < FLASHES and _throw_flash():
		_flashes += 1
	elif _game.building.camp and leader().place != Building.place(WINDOW[0]) and leader().place != ROOF and _can_get_back(leader(), Building.place(WINDOW[0]), WINDOW[1]) and _flashes > 0 and mimic.is_stunned() and (sweep.solo or _came_at_us and _for > _stands_for()):
		_fall_back(true)
	elif last_man.goes_on() and _lost_one and _for > 2.0 and _game.building.camp and not leader().place in [Building.place(WINDOW[0]), ROOF]: # only as far as the camp
		_fall_back(true)
	elif _lost_one and _for > 2.0 and not last_man.goes_on() or _came_at_us and _for > _stands_for() and _flashes >= FLASHES and near < TOO_NEAR and not mimic.is_stunned() and _flash_rests <= 0.0 or men.all(func(man: Soldier) -> bool: return man.out_of_ammo()):
		_fall_back()
	elif _lost_for > LOST_AFTER:
		_shout("\"Lost visual. Stay sharp.\"", leader())
		var at := senses.last_known(SoldierSenses.IT)
		_after_fight()
		if at and men.size() > 1 and not sweep.solo and task == Task.SEARCH: # together they look for it
			leads.go_to(at.place, at.x, "seen", "it")


## Light, bullets and a flashbang at once are more than it wants.
func _win() -> void:
	_shout("\"It's running! Watch the vents!\"" if men.size() > 1 else "\"It's falling back! Holding here!\"", leader())
	_after_fight()


## Back to what they were doing.
func _after_fight() -> void:
	_chased = false
	_wary = WARY_FOR
	for man in men:
		if man.kit.rounds < man.full.rounds and man.kit.magazines > 0:
			man.start(Soldier.Does.RELOADS)
	match _before:
		Task.RESCUE: _go(Task.RESCUE)
		Task.SEARCH:
			_go(Task.SEARCH)
			if _visits:
				_go_to_door(_visits)
			elif _lamps_left == 0:
				_choose_door()
		Task.CHECK: _go_on()
		_: _go(_before)


## Up to the helicopter, or only to the camp: from there on it is up to the thing.
func _fall_back(to_camp := false) -> void:
	if task != Task.FALL_BACK:
		_to_camp = to_camp
		_go(Task.FALL_BACK)
		_shout("\"It's stunned! Fall back to 26! Move!\"" if to_camp else "\"Fall back! Get to the helicopter!\"" if men.size() > 1 else "\"Reyes, spin it up! I'm coming to you!\"", leader(), "pilot")


## Loud enough for the halls around. What of it is understood is up to Speech. Without quotation marks it is no words.
## `to` is who is meant, by the look, or "all": whoever of them is far away gets it over the radio.
func _shout(line: String, from: Soldier, to := "", loud := SHOUT) -> void:
	_says_wait = 4.0
	line = _for_who_is_left(line, from)
	if to:
		to = _who_hears(to, from)
		_reports(from)
		radio.calls(Speech.plain(line), from, to)
	if not from.is_out():
		return
	if line.begins_with("\""):
		_game.records.meant_for = radio.meant(from, to)
		_game.speech.say(line, from, loud)
		_game.records.meant_for = []
		if _game.watching_someone():
			return
	elif _game.watching_someone():
		return
	elif _game.speech.reaches(from.place, from.x, loud)[0] > Speech.MURMUR:
		_game.say(line)
	_game.hint_from(from.place, from.x, loud)


## How near it is to the one it is nearest to.
## Most lines are for Rynn or for Wells. Once that one is dead they are for whoever is with the other one.
func _for_who_is_left(line: String, from: Soldier) -> String:
	if called("james") or not ", Doc" in line:
		return line
	var other := _partner(from)
	return line.replace(", Doc", ", " + short_name(other) if other else "")


func _who_hears(to: String, from: Soldier) -> String:
	if to in ["all", "pilot"] or called(to) or _partner(from) == null:
		return to
	return _partner(from).look


func _gap() -> float:
	var least := INF
	for man in men:
		if _sees_it(man):
			least = minf(least, absf(_game.mimic.x - man.x))
	return least


func _is_throwing() -> bool:
	return not _flash.is_empty() or men.any(func(man: Soldier) -> bool: return man.does == Soldier.Does.THROWS)


## Whoever is nearest and has one left throws. False when that is not possible now.
func _throw_flash() -> bool:
	if _flash_rests > 0.0 or _game.mimic.is_stunned():
		return false
	var ready := men.filter(func(man: Soldier) -> bool: return man.kit.flashbangs > 0 and man.does != Soldier.Does.HELD and _sees_it(man) and absf(_game.mimic.x - man.x) < THROW_REACH)
	if ready.is_empty():
		return false
	ready.sort_custom(func(a: Soldier, b: Soldier) -> bool: return absf(a.x - _game.mimic.x) < absf(b.x - _game.mimic.x))
	var man: Soldier = ready[0]
	man.kit.flashbangs -= 1
	man.facing = signf(_game.mimic.x - man.x) if _game.mimic.x != man.x else man.facing
	man.start(Soldier.Does.THROWS)
	_flash = {place = man.place, from = man.x + man.facing * 14.0, to = _game.mimic.x, time = -0.4, by = man}
	return true


func _mind_flash(delta: float) -> void:
	if _flash.is_empty():
		return
	_flash.time += delta
	var by: Soldier = _flash.by
	if _flash.time > 0.35 and by.does == Soldier.Does.THROWS:
		by.start(Soldier.Does.STANDS)
	if _flash.time < FLIES:
		return
	_flash_rests = FLASH_AGAIN
	burst(_flash.place, _flash.to)
	_flash = {}
	if by.does == Soldier.Does.THROWS:
		by.start(Soldier.Does.STANDS)


## A flashbang goes off there, whoever threw it.
func burst(where: String, at: float) -> void:
	_game.sounds.play_flashbang(where, _game, at)
	_game.hint_from(where, at, SHOT_LOUD)
	_game.mimic.hear(where, at, SHOT_LOUD, true, Mimic.A_THING)
	if _game.mimic.place == where and absf(_game.mimic.x - at) < 300.0:
		_game.mimic.be_banged(FLASHED if randf() < FLASHES_WELL else FLASHED_A_BIT)
	for one: Convert in _game.converts.alive():
		if one.place == where and absf(one.x - at) < 300.0:
			one.be_dazed()
	if _game.shown_place() == where:
		_burst.position = Vector2(at, _game.survivor.ground() + 20.0)
		_bright = 1.0


var _bright := 0.0
var _lit := 0.0


## One soft swell of light that takes a third of a second to rise and three to go. It never flashes.
func _show_flash(delta: float) -> void:
	if _burst.get_parent() == null and pilot.get_parent():
		pilot.get_parent().add_child(_burst)
		pilot.get_parent().add_child(_glow)
	if _bright > 0.0:
		_lit = move_toward(_lit, 1.0, delta * 3.0)
		if _lit >= 1.0:
			_bright = 0.0
	else:
		_lit = move_toward(_lit, 0.0, delta / 3.0)
	_burst.energy = 2.2 * smoothstep(0.0, 1.0, _lit) * lerpf(0.5, 1.0, PixelLight.restless)
	_burst.switched_on = _lit > 0.01


## It has hold of one. The other one gets it off him, and if there is no other, he does it himself. Or it is too late.
func _mind_grip(_delta: float) -> void:
	var mimic := _game.mimic
	if _held:
		if _held._for >= HELD_FOR:
			var man := _held
			_shoot(_partner(man) if _partner(man) and _partner(man).is_awake() else man)
			_held = null
			if _dies:
				_lose(man, mimic)
			else:
				mimic.be_flashed(SHOT_OFF)
				man.mind.trauma.was_held(man.place)
				man.start(Soldier.Does.STANDS)
				if man in men and (randf() < Casualty.CRIPPLES or man.needs.levels.health < 0.45):
					casualty.bring_down(man, mimic.x)
				else:
					man.be_struck(mimic.x)
		return
	if mimic.state != Mimic.State.PURSUE:
		return
	for man in men:
		if man.is_awake() and man.does != Soldier.Does.FLINCHES and man.place == mimic.place and absf(man.x - mimic.x) < GRABS:
			_held = man
			senses.of(man).be_told(SoldierSenses.IT, mimic.place, mimic.x, 1.0)
			_dies = randf() < _deadly(man)
			man.start(Soldier.Does.HELD)
			man.be_hurt(0.3)
			mimic.hold_somebody(HELD_FOR + 0.2)
			_game.sounds.play_from(man.place, "mimic_hunts", _game, man.x, 0.8)
			if _partner(man):
				_shout("\"It's got %s! Get it off him!\"" % man.surname(), _partner(man))
			return


## Nobody stands any more, and it is over one of them.
func finish(man: Soldier) -> void:
	if man is Folk:
		_game.alife.finish(man)
		return
	if man.is_out() and man.does == Soldier.Does.DOWN:
		_game.sounds.play_from(man.place, "mimic_hunts", _game, man.x, 0.9)
		_lose(man, _game.mimic)


## By now it can run somebody down, or stand bullets.
func _has_learned() -> bool:
	return ["charge", "shield"].any(func(what: String) -> bool: return _game.mimic.abilities.has(what))


## Brave ones hold out longer before they run, and those who have looked at it for too long run sooner.
func _stands_for() -> float:
	var steady := 0.0
	for man in men:
		steady += man.mind.steadiness() * man.mind.trauma.courage() / men.size()
	return STANDS_FOR * Cast.braver(men.map(func(man: Soldier) -> String: return man.look)) * (steady if men else 1.0)


func _deadly(man: Soldier) -> float:
	return minf(1.0, Cast.of(man.look, "killed_later" if _has_learned() else "killed") * (ALONE_IS_WORSE if men.size() == 1 else 1.0))


## He is dead. What he carried lies with him, and the other one is on his own from now on.
func _lose(man: Soldier, by: Object = null) -> void:
	var other := _partner(man)
	if _inside and men and man == leader():
		_inside = false
	casualty.put_down(man)
	bury(man, by)
	if other == null and men: # the two on their way to the police go on with the mission
		other = men[0]
	leaves_for_good = men.is_empty()
	_lost_one = true
	_game.mimic.has_killed(man)
	if _game.level.scene_file_path == man.place and absf(_game.survivor.world_x - man.x) < 500.0:
		_game.needs.take({"sanity": -0.12})
	if other and other.place != man.place: # all he has is a radio that stays silent
		_calls_in_vain(man, other)
	elif other:
		other.mind.trauma.loses(man.id_of(), "found", man.place) # unless he saw it happen
		_shout("\"%s is down! He's gone!\"" % man.surname(), other)
	else:
		_shout("A scream, and then nothing.", man)
		_alone_until = 0.0
		_game.building.camp = false
		_go(Task.ALONE)


func _calls_in_vain(man: Soldier, other: Soldier) -> void:
	var line := "\"%s, come in. %s, answer me! ... He's not answering.\"" % [man.surname(), man.surname()]
	_shout(line, other)
	radio.calls(Speech.plain(line), other, man.look, true)
	other.mind.trauma.loses(man.id_of(), "told", man.place)


## Nobody comes back from that. A body lies there from now on.
func bury(man: Soldier, by: Object = null) -> void:
	_game.alife.soldier_dies(man, by, _game.event_log.died(man, by))
	_game.alife.thoughts.soldier_died(man, by)
	if man.carries:
		casualty.put_down(man)
	men.erase(man)
	if vanguard.has(man):
		vanguard.loses(man)
	elif men.is_empty() and vanguard.is_on(): # nobody is left up there but them
		vanguard.joins_up()
	last_man.count(man)
	fallen.append({look = man.look, called = man.called, place = man.place, x = man.x, day = _game.clock.day})
	man.needs.levels.health = 0.0
	man.comes_to = 0.0
	if man.is_shown() and Tumble.is_on():
		Fallen.leave(_game, man, by, true)
		man.die()
		return
	if not man.is_shown() or not man.is_awake(): # nobody sees him fall
		Fallen.leave(_game, man)
		man.die()
		return
	man.be_struck(man.x + man.facing, 2)
	man.does = Soldier.Does.STANDS
	man.fall(func() -> void:
		Fallen.leave(_game, man)
		man.die())


## The survivor's pistol hit one of them. Their vests take most of it, and then they shoot back.
func was_shot(man: Soldier) -> void:
	if _game.parasites.crushes(man):
		return
	if man == pilot:
		craft_guard.be_shot()
		return
	var hurt: bool = man.needs.levels.health <= 0.35
	man.be_hurt(VEST_LEAVES)
	if not hurt:
		man.be_struck(_game.survivor.world_x)
	var where := man.place
	var at := man.x
	if hurt:
		bury(man)
		_game.needs.take({"sanity": -0.2})
	if men.is_empty():
		outlaw = "pilot"
		_alone_until = 0.0
		_go(Task.ALONE)
	elif outlaw in ["", "armed"] or task != Task.HOSTILE:
		if _knows_who_shot():
			turn_against("pilot")
			return
		_wary = maxf(_wary, WARY_FOR)
		if _shot_at.is_empty():
			_shot_at = {place = where, x = at, left = randf_range(ASKS_IN.x, ASKS_IN.y)}


## Seconds until a shot out of the dark has been talked over, or until the other one has called and got no answer.
const ASKS_IN := Vector2(9.0, 18.0)
## Where one of them was shot by nobody whom they saw: {place, x, left}, or {}.
var _shot_at := {}


## One of them noticed the survivor just now, or was in the same hall and saw the flash.
func _knows_who_shot() -> bool:
	return everybody().any(func(one: Soldier) -> bool:
		return one.is_awake() and one.is_out() and (one.mind.senses.since(SoldierSenses.PERSON) < Alife.STILL_IN_MIND or one.place == _game.shown_place() and senses.of(one).is_open(_game.survivor.world_x)))


## Then they go there and look for whoever did it.
func _mind_shot(delta: float) -> void:
	if _shot_at.is_empty():
		return
	_shot_at.left -= delta
	if _shot_at.left > 0.0:
		return
	var there := _shot_at
	_shot_at = {}
	if men.is_empty() or task == Task.HOSTILE or not is_out():
		return
	var gone := men.filter(func(one: Soldier) -> bool: return one.place == there.place).is_empty()
	if not men.any(func(one: Soldier) -> bool: return one.is_awake() and _game.handsets.reaches(one.place, there.place)): # too far away to miss an answer
		_shot_at = there
		return
	turn_against("pilot")
	if senses.since(SoldierSenses.PERSON) > REMEMBERS_ANSWER:
		_after = there.place
		_after_x = there.x
	_shout("\"No answer. Somebody fired on us. Find them.\"" if gone else "\"Somebody fired on us. Find them.\"", leader())


## A bullet from anybody but the survivor. The vest takes most of it. Too many bring him down, and then they kill him.
func hit_by_others(man: Soldier, hurts: float, from_x: float) -> void:
	if _game.parasites.crushes(man):
		return
	var weak: bool = man.needs.levels.health <= 0.3
	_game.event_log.was_hit_from(man, from_x)
	man.be_hurt(hurts)
	if not weak:
		man.be_struck(from_x)
	elif man == pilot:
		craft_guard.be_shot()
	elif man.does == Soldier.Does.DOWN and man.comes_to <= 0.0:
		_lose(man)
	else:
		casualty.bring_down(man, from_x)


## The thing runs into one of them on its way out.
func run_over(man: Soldier) -> void:
	if man is Folk:
		_game.alife.run_over(man)
		return
	casualty.run_over(man)


## It yelled somewhere. Whoever hears that stands still, lights on, and waits for it.
func hear_it(place: String, x: float, loud := YELLS, far := 1.0) -> void:
	if not is_out() or men.is_empty():
		return
	for man in men:
		if not man.is_out() or not man.does in [Soldier.Does.SLEEPS] and not man.is_awake():
			continue
		var got := senses.of(man).hears(place, x, loud, man.does == Soldier.Does.SLEEPS, far)
		if got.is_empty():
			continue
		_hears_at = 1.0 if got[1] > man.x else -1.0
		senses.of(man).notice(SoldierSenses.IT, place, x)
		if man.does == Soldier.Does.SLEEPS:
			man.start(Soldier.Does.STANDS)
		if _still_for <= 0.0 and task in [Task.POST, Task.SEARCH, Task.CAMP, Task.CHECKPOINT]:
			_shout(["\"Hold. That was it. Watch the hall.\"", "\"Nobody moves. Listen.\"", "\"Stop. Lights on. Let it come to us.\""].pick_random(), man)
		_still_for = HOLDS_STILL
		_wary = maxf(_wary, HOLDS_STILL)


## Something breaks a welded grille, again and again: they go no nearer, turn there with their guns up, and wait for it.
func hears_weld(place: String, x: float) -> void:
	hear_it(place, x, ItsWelds.LOUD)
	for man: Soldier in men:
		if man.is_awake() and man.place == place and not man.is_in_fight() and not man.does in [Soldier.Does.AIMS, Soldier.Does.SHOOTS, Soldier.Does.RELOADS, Soldier.Does.HELD]:
			man.facing = signf(x - man.x) if x != man.x else man.facing
			man.start(Soldier.Does.AIMS)


## It is about to set off for them in the dark. Sometimes one of them was awake anyway.
func attacked_by_night() -> void:
	if randf() > AWAKE:
		return
	_wary = WARY_FOR
	for man in men:
		if man.does == Soldier.Does.SLEEPS:
			man.start(Soldier.Does.STANDS)
			return


## Guns up on both sides, the one in front on his knee. False when they have to finish something first.
func _hold_still(_delta: float) -> bool:
	if not task in [Task.POST, Task.SEARCH, Task.CAMP, Task.CHECKPOINT] or Conversation.current(_game) or men.any(func(man: Soldier) -> bool: return man.does in [Soldier.Does.CLIMBS, Soldier.Does.LANDS]):
		return false
	for man in men:
		if not man.is_awake() or man.does in [Soldier.Does.RELOADS, Soldier.Does.FLINCHES]:
			continue
		man.start(Soldier.Does.AIMS)
		man.facing = _hears_at
		var other := _partner(man)
		man.kneels = other != null and other.place == man.place and absf(other.x - man.x) < 160.0 and (man.x - other.x) * man.facing > 0.0
	return true


## On the way through the halls the one behind turns round now and then, and catches up after that. Whoever is alone has to
## stop for it. True while he is at it.
func _look_back(man: Soldier, delta: float) -> bool:
	if task != Task.SEARCH or _looks_back_in > 0.0 and man.does != Soldier.Does.WALKS:
		return false
	var before := _looks_back_in
	_looks_back_in -= delta
	if _looks_back_in > 0.0:
		return false
	if before > 0.0:
		man.facing = -man.facing
	man.start(Soldier.Does.STANDS)
	if _looks_back_in < -LOOKS_BACK_FOR:
		_looks_back_in = randf_range(LOOKS_BACK_EVERY.x, LOOKS_BACK_EVERY.y)
	return true


## The one who steps back in a fight, or null, the one who is on his way past the other, and seconds until the next one goes.
var _backs: Soldier
var _passes: Soldier
var _stays := 0.0


## In a fight the nearer one kneels, and the other one stands behind him and shoots over his head. When it comes near they
## give ground, one after the other: whoever is in front gets up and walks backwards past the other one, shooting.
func _form_up(delta: float) -> void:
	_backs = null
	var mimic := _game.mimic
	for man in men:
		man.kneels = false
	var here := men.filter(func(man: Soldier) -> bool: return man.is_awake() and man.does != Soldier.Does.HELD and _sees_it(man))
	if here.is_empty():
		_passes = null
		return
	here.sort_custom(func(a: Soldier, b: Soldier) -> bool: return absf(a.x - mimic.x) < absf(b.x - mimic.x))
	var front: Soldier = here[0]
	var near := absf(front.x - mimic.x)
	var gives := near < GIVES_GROUND and not mimic.is_stunned()
	if here.size() < 2:
		_passes = null
		if gives and _steps_back(front):
			_backs = front
		return
	var rear: Soldier = here[1]
	if (front.x - mimic.x) * (rear.x - mimic.x) < 0.0: # it is between them
		_passes = null
		return
	_stays -= delta
	if _passes and (not _passes in here or absf(_passes.x - mimic.x) - absf((front if _passes != front else rear).x - mimic.x) >= FALLS_BACK or not _steps_back(_passes)):
		_passes = null
		_stays = randf_range(STAYS_PUT.x, STAYS_PUT.y)
	if _passes == null and gives and _stays <= 0.0 and front.does in [Soldier.Does.AIMS, Soldier.Does.SHOOTS] and _steps_back(front) and _steps_back(rear):
		_passes = front
	if _passes:
		_backs = _passes
		var stays := front if _passes != front else rear
		stays.kneels = stays.does in [Soldier.Does.AIMS, Soldier.Does.SHOOTS, Soldier.Does.RELOADS]
		return
	front.kneels = front.does in [Soldier.Does.AIMS, Soldier.Does.SHOOTS, Soldier.Does.RELOADS]
	if absf(front.x - rear.x) < BEHIND - 8.0 and rear.does in [Soldier.Does.AIMS, Soldier.Does.WALKS, Soldier.Does.STANDS] and _steps_back(rear):
		_backs = rear
	elif rear.does == Soldier.Does.WALKS:
		rear.start(Soldier.Does.AIMS)


## There is room behind him.
func _steps_back(man: Soldier) -> bool:
	man.facing = signf(_game.mimic.x - man.x) if _game.mimic.x != man.x else man.facing
	return man.room_behind() > 30.0


## Backwards, one step after the other, and a burst whenever the gun is ready.
func _fire_walking(man: Soldier, delta: float) -> void:
	if man.does == Soldier.Does.RELOADS or man.does == Soldier.Does.THROWS or man.does == Soldier.Does.SHOOTS and man._for < 0.28:
		return
	if man.is_ready() and _sees_it(man):
		if man.fire():
			_shoot(man)
		return
	man.back_off(delta, FALLS_BACK_AT)


## For testing: the thing comes for them now, whatever else it had in mind. It has to come all the way.
func bring_it() -> void:
	var mimic := _game.mimic
	if men.is_empty() or mimic.state in [Mimic.State.GRAB, Mimic.State.HURT, Mimic.State.PURSUE] or mimic.has_method("is_hurt") and mimic.call("is_hurt"):
		return
	var to := leader()
	if mimic.state == Mimic.State.AWAY:
		mimic.settle()
	mimic._leaves_men_until = 0.0
	mimic._come_down(to.place, to.x)


## Once, for somebody who wore a uniform too. It lies at their feet.
func supply() -> String:
	has_supplied = true
	var near := nearest(_game.level.scene_file_path, _game.survivor.world_x)
	give(SPARES, near)
	return "supplies"


func _run_back(delta: float) -> void:
	_mind_grip(delta)
	if task != Task.FALL_BACK:
		return
	var there := true
	var is_cut_off := false
	var to := Building.place(WINDOW[0]) if _to_camp else ROOF
	for i in men.size():
		var man := men[i]
		if man.does in [Soldier.Does.HELD, Soldier.Does.THROWS, Soldier.Does.FALLS, Soldier.Does.FLINCHES]:
			there = false
			continue
		if man.does == Soldier.Does.DOWN:
			continue
		if man.does == Soldier.Does.RELOADS:
			man._for += delta # on the run, hastily
		var spot: float = (WINDOW[1] + LAMPS_AT[i]) if _to_camp else door_x() - 40.0 - BEHIND * i
		if not _can_get_back(man, to, spot): # cut off: he stands his ground. Not a step first, or he never gets to shoot
			there = false
			is_cut_off = true
			if not _fire_at_it(man) and man.does == Soldier.Does.WALKS:
				man.start(Soldier.Does.AIMS)
		elif not _travel(man, to, spot, Soldier.RUNS, delta):
			there = false
		elif man.place != to:
			there = false
			_fire_at_it(man)
			is_cut_off = true
		elif not _fire_at_it(man) and man.does == Soldier.Does.WALKS: # he is there, and covers the others until they are
			man.start(Soldier.Does.AIMS)
	if not _is_throwing() and _held == null and _gap() < TOO_NEAR:
		_throw_flash()
	if _to_camp and not there and _needs_the_others(to, is_cut_off): # he does not get away from it: whoever is in the camp goes to him
		_go(Task.CONTACT)
		return
	if task == Task.FALL_BACK and there:
		if _to_camp:
			_after_fight_at_camp()
			return
		_go(Task.HOLD)


## One of them is on his way back to the camp and does not get there, while another one stands in it.
func _needs_the_others(camp_at: String, is_cut_off: bool) -> bool:
	if _for < (CUT_OFF_FOR if is_cut_off or _held else GETS_BACK) or not men.any(func(man: Soldier) -> bool: return man.place == camp_at and man.is_awake() and man != _held):
		return false
	return men.any(func(man: Soldier) -> bool: return man.place != camp_at and (man == _held or _sees_it(man)))


## Behind their sandbags again, with both eyes on the hall.
func _after_fight_at_camp() -> void:
	_chased = false
	sweep.camp_floor = 26 # that is the nearest one now
	_go(Task.CAMP)
	_wary = WARY_FOR
	_still_for = HOLDS_STILL
	_shout("\"We hold here. Keep the lights on the hall.\"", leader())


func _hold(delta: float) -> void:
	_mind_grip(delta)
	if task != Task.HOLD:
		return
	_hold_craft(3.0, false)
	var known := senses.last_known(SoldierSenses.IT)
	var it_comes: bool = known and known.place == ROOF and senses.since(SoldierSenses.IT) < 8.0
	_form_up(delta)
	for i in men.size():
		var man := men[i]
		if man.does in [Soldier.Does.DOWN, Soldier.Does.FALLS, Soldier.Does.FLINCHES] or _backs == man:
			continue
		if not _fire_at_it(man) and not man.does in [Soldier.Does.HELD, Soldier.Does.THROWS, Soldier.Does.RELOADS]:
			if man.walk_to(door_x() - 40.0 - BEHIND * i, Soldier.HURRIES, delta):
				man.start(Soldier.Does.AIMS)
				man.facing = -1.0
	if it_comes and _gap() < THROW_REACH and not _is_throwing():
		_throw_flash()
	if casualty.needs_help():
		_go(Task.RESCUE)
	elif not it_comes and _for > HOLDS:
		_rest_until = _game.traces.now() + (0.1 if test_line.holds_craft() else RESTS)
		_go(Task.POST)


func _board(delta: float) -> void:
	if _game.flight.shuttles: # she is on her way back to them
		for i in men.size():
			if men[i].is_awake() and men[i].place == ROOF and men[i].walk_to(door_x() - 60.0 - 50.0 * i, Soldier.WALKS, delta) and men[i].does != Soldier.Does.GUARDS:
				men[i].start(Soldier.Does.GUARDS)
		return
	var all_in := true
	for man in men:
		if not man.is_out():
			continue
		if man.does == Soldier.Does.DOWN and casualty.helper(): # not without him
			_go(Task.RESCUE)
			return
		all_in = false
		if man.does == Soldier.Does.BOARDS:
			if man._for > 0.7:
				man.start(Soldier.Does.ABOARD)
		elif man.walk_to(door_x(), Soldier.RUNS if _chased else Soldier.WALKS, delta):
			man.start(Soldier.Does.BOARDS)
	if all_in and vanguard.is_waited_for():
		return
	if all_in and rescue.all_in() and not pilot.is_out() and pilot.can_fly():
		_fly()
	elif pilot.is_out() and pilot.place != ROOF and pilot.is_awake():
		_travel(pilot, ROOF, door_x(), Soldier.RUNS, delta)
	elif pilot.is_out(): # hers is the first seat
		if pilot.does == Soldier.Does.BOARDS:
			if pilot._for > 0.7:
				pilot.start(Soldier.Does.ABOARD)
		elif pilot.walk_to(door_x(), Soldier.RUNS if _chased else Soldier.WALKS, delta):
			pilot.start(Soldier.Does.BOARDS)


# --- the rest -----------------------------------------------------------------------------------------------------

## Over the radio he says where he is.
func _reports(man: Soldier) -> void:
	if man and men and man == leader():
		_reported = {place = man.place, x = man.x}


## One of them says it. Without `man` it is whoever stands nearest to the survivor.
func _say(line: String, man: Soldier = null, to := "") -> void:
	_says_wait = 4.0
	if man == null:
		man = nearest(_game.level.scene_file_path, _game.survivor.world_x)
	line = _for_who_is_left(line, man if man else leader())
	if to:
		to = _who_hears(to, man if man else leader())
		_reports(man if man else leader())
		radio.calls(Speech.plain(line), man if man else leader(), to)
	_game.records.meant_for = radio.meant(man if man else leader(), to)
	_game.speech.say(line, man if man else leader(), Speech.loud_of(line))
	_game.records.meant_for = []


func to_save() -> Dictionary:
	return {knows_uniform = knows_uniform, task = task, men = _all.map(func(man: Soldier) -> Dictionary: return man.to_save()), here = men.map(func(man: Soldier) -> String: return man.look), landed_with = landed_with, wants_men = wants_men, knocked = knocked.duplicate(), found = found_someone, cleared = cleared.duplicate(), distrusts = distrusts_until, sweep = sweep.to_save(), casualty = casualty.to_save(), guests = guests.to_save(), roof_lamps = roof_lamps, for_good = leaves_for_good, rest = _rest_until, back = _back_at, pilot = pilot.to_save(), camps = _game.building.camp, visits = _visits, screening = screening.to_save(), rescue = rescue.to_save(), volunteer = volunteer.to_save(), supplies = supplies.to_save(), test_kit = test_kit.to_save(), test_line = test_line.to_save(), breach = breach.to_save(), raid = raid.to_save(), vanguard = vanguard.to_save(), objectives = objectives.to_save(), escort = escort.to_save(), callers = callers.to_save(), pickup = pickup.to_save(), detention = detention.to_save(), supplied = has_supplied, outlaw = outlaw, fallen = fallen.duplicate(true), craft = craft_guard.to_save(), post_until = _post_until, alone_until = _alone_until, checkpoint = _game.building.checkpoint, packs_for_more = _packs_for_more, last_man = last_man.to_save(), seats = seats.to_save(), last = _game.traces.now()}


## What they were in the middle of ends with the program: they are in their camp or on the roof again, or still away.
func from_save(kept: Dictionary) -> void:
	if kept.is_empty():
		return
	_go(Task.AWAY)
	fallen = kept.get("fallen", []).duplicate(true)
	knows_uniform = kept.get("knows_uniform", false)
	_packs_for_more = kept.get("packs_for_more", false)
	landed_with = kept.get("landed_with", men.size())
	wants_men = kept.get("wants_men", false)
	if kept.men.size() > _all.size():
		_bring_privates()
	men.clear()
	for i in mini(_all.size(), kept.men.size()):
		_all[i].does = Soldier.Does.ABOARD
		_all[i].from_save(kept.men[i])
		if fallen.any(func(one: Dictionary) -> bool: return one.look == _all[i].look):
			_all[i].die()
		elif not kept.has("here") or _all[i].look in kept.here:
			men.append(_all[i])
	screening.from_save(kept.get("screening", {}))
	rescue.from_save(kept.get("rescue", {}))
	volunteer.from_save(kept.get("volunteer", {}))
	supplies.from_save(kept.get("supplies", {}))
	test_kit.from_save(kept.get("test_kit", {}))
	test_line.from_save(kept.get("test_line", {}))
	breach.from_save(kept.get("breach", {}))
	objectives.from_save(kept.get("objectives", {}))
	last_man.from_save(kept.get("last_man", {}))
	seats.from_save(kept.get("seats", {}))
	escort.from_save(kept.get("escort", {}))
	callers.from_save(kept.get("callers", {}))
	pickup.from_save(kept.get("pickup", {}))
	detention.from_save(kept.get("detention", {}))
	has_supplied = kept.get("supplied", false)
	outlaw = kept.get("outlaw", "")
	_post_until = kept.get("post_until", 0.0)
	_alone_until = kept.get("alone_until", 0.0)
	knocked = kept.knocked.duplicate()
	found_someone = kept.found
	cleared = kept.get("cleared", {}).duplicate()
	distrusts_until = kept.get("distrusts", 0.0)
	leaves_for_good = kept.get("for_good", false)
	roof_lamps = kept.get("roof_lamps", 0)
	_rest_until = kept.rest
	_back_at = kept.back
	_last = kept.last
	task = kept.task as Task
	pilot.from_save(kept.get("pilot", {}))
	if fallen.any(func(one: Dictionary) -> bool: return one.look == "pilot"):
		pilot.die()
	_visits = kept.get("visits", "")
	craft_guard.from_save(kept.get("craft", {}))
	if _game.flight.shuttles:
		pilot.does = Soldier.Does.ABOARD
	elif task != Task.AWAY and not pilot.is_down() and (not pilot.is_out() or pilot.place != ROOF):
		pilot.enter(ROOF, door_x() - 120.0)
		pilot.start(Soldier.Does.STANDS)
	if task != Task.AWAY and task != Task.POST:
		var camps: bool = kept.get("camps", false)
		var posts: bool = kept.get("checkpoint", false)
		if men.is_empty():
			_go(Task.ALONE)
			return
		_go(Task.CHECKPOINT if posts else (Task.CAMP if camps else Task.POST))
		_game.building.camp = camps
		_game.building.checkpoint = posts
		_game.building.army_rope = camps or posts
		_game.building.shaft_rope = _game.building.shaft_rope or posts
		_settle_men()
	guests.from_save(kept.get("guests", {}))
	vanguard.from_save(kept.get("vanguard", {}))
	raid.from_save(kept.get("raid", {}))
	sweep.from_save(kept.get("sweep", {}))
	if task in [Task.CAMP, Task.CHECKPOINT]: # now they know which floor that is
		_settle_men()
	casualty.from_save(kept.get("casualty", {}))
	if task == Task.POST:
		_rest_until = maxf(_rest_until, _last + 0.5)
