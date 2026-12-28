class_name Mimic
extends Sprite2D
## The first enemy: a dumb one. It lives by its ears. Everything it does follows from `heard_x` and
## `heard_in`, its own idea of where a sound came from, which is a guess and gets old. It never reads
## where the survivor really is, except for what it can touch, hear breathing or see moving nearby.
## It goes on living all over the building while the survivor is somewhere else: see Building.
## It is slow and patient. It goes after the traces somebody leaves, mark by mark, and once it knows that somebody is
## ahead it keeps its distance and waits for a good moment. A sprint always gets away from it, but not for long.
## Light hurts it. It keeps out of bright halls, unless something in there makes a sound. Then it goes to
## the switch of the hall first and breaks it.

signal caught
signal killed

enum State { AWAY, ROAM, LISTEN, GO, SEARCH, HUNT, BANG, GRAB, HURT, LEAVE, UNPLUG, BLIND, TRACK, STALK, LURK, OPEN, OFF, LURE, SLEEP, FEED, WATCH, CRAWL, DRAG, PURSUE, KNOCK, SPY,
	WARN, FLEE, CHARGE, LAY, WITHDRAW, CALL, VISIT, WRECK, SLIPS, WAITS_IN, LASH }

## One block of numbers for each kind of mimic: how it takes light, how bold it is, and how patient.
const TEMPERS := {
	"dumb": { # the first one: easily distracted, impatient, quick to forget
		light_slows = 0.45, # how much of its speed light takes
		light_hurts = 5.0, # seconds in the light until it flinches
		light_bears = 4.0, # seconds it stalks somebody in a bright place before it puts the light out or gives up
		dares_in = 40.0, # seconds behind somebody until it comes, less with every weakness
		calms = 0.12, # how much of being roused goes away in a second
		forgets_in = 14.0, # seconds until it no longer knows where a sound was
		searches = 16.0,
		lured = Vector2(15.0, 25.0), # seconds it searches where something was thrown
		presses = 60.0, # seconds near the survivor until it loses interest, see pressure
		relieves = 100.0,
		leaves_alone = Vector2(60.0, 150.0),
		bored = 32.0,
		visits = 0.4, # how often it looks into a room with an open door that it passes
		observes = 0.35, # how often it only watches at first, less every time
		watches = Vector2(9.0, 16.0), # seconds that takes
		watches_from = 290.0, # and from how far: just inside the picture
		comes_home = Vector2(240.0, 480.0), # seconds between two visits once it knows where they live
	},
}

const HALLWAY := "res://scenes/hallway.tscn"
const APARTMENT := "res://scenes/office_apartment.tscn"
const STAIRS := 884.0
## Where it lives when a game begins, and the hall it starts in. Where it lives now is `lives_on` and `nest`.
static var HOME := 23
static var STARTS := "res://scenes/hall_23_south.tscn"
static var NEST := "res://scenes/laundry_23.tscn"

const TALL := 184
const COLUMNS := 8
const ROWS := 28
const FEET := 177
## How far its middle is above the ground when it crawls.
## The first picture of each movement and how many there are.
const CLIPS := {"idle": [0, 4], "listen": [4, 7], "walk": [11, 14], "run": [25, 10], "bang": [35, 12], "grab": [47, 6],
	"stun": [53, 16], "flinch": [69, 7], "peek": [76, 16], "sniff": [92, 12], "door": [104, 12], "crawl": [116, 13], "scream": [129, 12], "crouch": [141, 12],
	"eat": [153, 16], "leave": [169, 14], "ooze": [183, 16], "dash": [199, 8], "limp": [207, 12]}
## What it can do in a duct. For all else it goes on crawling there.
const FITS_LOW := ["crawl", "eat", "dash"]
## Pixels covered by one round of the walking and running pictures.
const ROUND := {"walk": 62.0, "run": 150.0, "crawl": 58.0, "dash": 210.0, "limp": 50.0}
## These run through once and then go on moving between their last pictures: pictures a second, how many of the last, and
## how fast those.
const SETTLES := {"stun": [11.0, 8, 5.0], "peek": [9.0, 4, 1.6], "door": [8.0, 6, 1.6], "crouch": [10.0, 6, 1.4], "scream": [14.0, 9, 9.0], "flinch": [14.0, 1, 1.0],
	"leave": [9.0, 1, 1.0], "ooze": [7.0, 5, 5.0]}

const ROAMS := 36.0
const GOES := 52.0
## Along a trail, behind somebody, and for the last stretch. Somebody walking does 75, sneaking 34, sprinting 210.
const TRACKS := 58.0
const STALKS := 66.0
const RUNS := 128.0
## Going through a room or a hall for somebody it has lost, and how long it listens at each spot.
const SEARCHES := 84.0
const LISTENS := 1.0
## It hears so many times further than people do, but not the quiet steps of somebody who sneaks. As long as it has met
## nobody, steps at a walk are nothing to it unless they are this near.
const EARS := 3.0
const EARS_LOUD := 5.5
const QUIET := 0.15
const WALKED := 0.5
const NOT_ITS_BUSINESS := 160.0
## Anything sudden this loud calls it from the next floor at once.
const TRAP := 0.8
## Seconds it keeps running after somebody it had right in front of it, at first and once it is bold.
const CHASES := Vector2(18.0, 40.0)
## It smells people themselves: every so many seconds it may notice them, from so far at most.
const SNIFFS_AIR := 2.0
const SCENT := 1500.0
const SCENT_SURE := 0.75
const STILL := 0.2
## How far from the middle static begins, in widths of the picture (its edge is at 0.5), and what stays in full view.
const STATIC_FROM := 1.0
const STATIC_STAYS := 0.3

## It stands there and screams for so long, and not again for a while.
const SCREAMS := 1.3
const SCREAMS_AGAIN := 45.0
## A bottle in its face: seconds, less every time, but never less than this.
const STRUCK := 3.6
const STRUCK_LEAST := 2.0
## What finding out about something takes off its curiosity.
const SATISFIED := 0.15
## Without a trail it guesses where they went, so many times in a row, as long as what it knows is no older than
## this many hours.
const GUESSES := 3
const STALE := 0.5
## The smell of somebody who slept somewhere, in hours.
const BED_SMELLS := 36.0
## This angry it looks into any hiding place and breaks doors that are bolted inside.
const ANGRY := 0.5
## How far on from the end of a trail the door may be that they went through.
const DOOR_AHEAD := 520.0
## Seconds it bends down to each mark, and from how far it notices one.
const SNIFFS := 0.5
## The same on fresh blood. It never gets as fast as somebody walking.
const TRACKS_BLOOD := 71.0
const SNIFFS_BLOOD := 0.2
const SMELLS := 60.0
## How far behind somebody it stays, and how near they are when it no longer waits.
const KEEPS := 210.0
const TOO_NEAR := 105.0
## Seconds it stands still when somebody looks at it, and seconds until that works again.
const NERVE := 3.0
const NERVE_RETURNS := 12.0
## Seconds it waits at a shut door. Where this much has gathered, it knows somebody lives there and breaks in.
const LURKS := Vector2(3.0, 6.0)
const KNOWS_HOME := 3.0
## How far it goes from a door that it gave up on.
const LEAVES_DOOR := 600.0
const HEAT_FADES := 0.04
## Somebody in its nest makes it furious for so many seconds. Away from it, it notices after so long.
const FURY := 240.0
const FURY_FASTER := 1.12
## Faster towards people who shoot at it, whether anybody looks on or not.
const FASTER_AT_MEN := 1.2
const NOTICES_IN := Vector2(12.0, 30.0)
## Asleep in there it hears somebody who sneaks only after a while.
const SLEEPS_ON := 9.0
const LOOKS_AFTER_NEST := 0.2
## It drags the body there: how often it does when it comes across it, and how fast.
const DRAGS := 0.4
const DRAG_SPEED := 52.0
## With both hands on a body it minds light only this much. Violet light it minds as always.
const DRAG_LIGHT := 0.3
const BODIES_APART := [0.0, 130.0, -130.0, 65.0, -65.0]
## Nobody gets this near its food while it is this near them. Seconds of warning.
const GUARDS := 220.0
const GUARDS_FROM := 560.0
const WARNS_OFF := 3.0
## Fed, it leaves whoever is further away than this alone, after having looked at them for so many seconds.
const LETS_BE := 150.0
const BEHOLDS := 6.0
const SPARES := 90.0
## Seconds between two times that it looks for something to eat.
const FOOD_RESTS := 90.0
const MEAL_RESTS := 120.0
## Where it goes down and comes up again.
static var WAY_DOWN := "res://scenes/stairs_23.tscn"
static var WAY_DOWN_AT := 640.0
const NEW_BODIES := ["res://art/corpse.png"]
const BEHIND := 62.0
const DRAG_MARKS := 20.0
const DRAG_SOUNDS := 1.5
const MINDS_DRAGGING := 0.35
## Every so many marks it bends down for so long.
const EXAMINES_EVERY := 4
## How well it reads tracks at first, see Stats, and how many of its abilities make it one level cleverer.
const INTELLIGENCE := 2
const CLEVERER_EVERY := 3
## How far it goes the wrong way until it notices.
const WRONG_WAY := Vector2(260.0, 420.0)
const WRONG_WAY_LEAST := 120.0
const EXAMINES := 1.5
## With its face over the mark its feet are this far behind it, and its belly this far above the floor.
## Every meeting makes it bolder, up to this many. Another one only counts after so many seconds without it.
const MEETINGS := 4
const MEETS_AGAIN := 60.0
## Seconds it goes on looking for somebody it has seen: the first time, and what the later ones add.
const AFTER := Vector2(70.0, 110.0)
## With that on its mind, being near wears it out this much slower.
const WEARS_SLOWER := 0.35
## Somebody who does not go away while it watches: seconds until it comes for them, at first and later.
const STAYS_TOO_LONG := Vector2(7.0, 3.5)
## From this meeting on it looks for the place where they live, and examines doors for traces so near to them.
const SEEKS_HOME := 2
const SEEKS_WITHIN := 90.0
## Hours that somebody else's marks have to be fresher than those of the one it is following, before it goes after them instead,
## and hours that wet blood counts for.
const KEEPS_TO := 1.0
const EASY_PREY := 0.5
const COMES_BACK := 0.6
## How often it lets a hall be that it could only get to over another floor.
const STAYS_ON_FLOOR := 0.85
## From this one on it may stay outside a door for so long, but not again for a while.
const BESIEGES := 4
const SIEGE := Vector2(25.0, 45.0)
const SIEGE_AGAIN := 600.0
## From how near it presses. Pressure rises to 1 with the mimic near the survivor, or at their door, and falls with it
## elsewhere. At 1 it loses interest, goes far away and stays there for a while.
const PRESSES_FROM := 600.0
## Too long within so many pixels without anything new, and it loses interest as well.
const BORED_WITHIN := 350.0
## Seconds it may stand still at stairs, gates, the elevator, front doors and corners, and how near counts.
const IN_THE_WAY := 7.0
const WAY_WIDE := 110.0
## Seconds until it waits at the same spot again.
const WAITS_AGAIN := 240.0
## How loud a sound has to be where it stands to call it back: on its way, and once it is far away.
const CALLS_BACK := 0.35
const CALLS_BACK_LATER := 0.3
## Something loud and sudden away from the survivor draws it there. It searches for so long, less with every throw.
const LURE_LEAST := 0.1
## A shot is heard everywhere, and this much of it at least.
const SHOT_GETS_THROUGH := 0.45
## Hours in which the steps of others are nothing new to it.
const LEAVES_MEN := 1.5
## Seconds for which it keeps away after they have driven it off.
const DRIVEN_OFF := 200.0
## Louder things of theirs than this it hears wherever it is: the helicopter, the rope, the generator.
const HEARD_EVERYWHERE := 1.1
## So loud that it goes there even when it has just been there and found nobody: the helicopter, and a generator.
const LOUDEST := 2.0
## It looks for whoever makes such a noise from so many places on that floor, for so many game hours at each: through a
## grille, or on foot in one of the halls. When there is nobody it goes back to where it lives, and minds the next loud
## noise. Once it sees somebody it stalks them for so long, from grille to grille.
const LOOKS_FROM := Vector2i(2, 4)
const LOOKS_FOR := Vector2(0.08, 0.2)
const STALKS_FOR := Vector2(0.6, 2.0)
## How far it makes somebody out through a grille, and seconds after which it changes its place when they are out of sight.
const SEES_MEN := 620.0
const CHANGES_PLACE := 7.0
## After how long without a sound of them it takes them for gone. Afterwards it may wait in the tin for the survivor.
const FORGETS_MEN := 5.0
const WAITS_AFTERWARDS := 0.35
## Seconds between two moments in which it makes up its mind to go for them or not.
const MAKES_UP_MIND := 8.0
const WAITS_IN_TIN := Vector2(0.15, 0.5)
## Having looked at them it goes about its own business for so many hours, and after having found nobody.
const SEEN_ENOUGH := Vector2(1.5, 3.5)
const NOBODY_THERE := 0.3
## Seconds at one grille before it follows them to the next.
const MOVES_ALONG := 8.0
## How near the survivor has to be to the opening, and how long it looks at them before it comes down, timid and bold.
const SEES_BELOW := 240.0
const LOOKS_FIRST := Vector2(26.0, 7.0)
const LURE_FROM := 0.3
const LURE_AWAY := 120.0
const SEES_THROUGH := 0.88
const LURED_LEAST := 7.0
## This many times the same, and it has learned it.
const LEARNED := 3
## Seconds it waits where a trail keeps ending at a balcony.
const WAITS_FOR_ROPE := Vector2(4.0, 7.0)
## Seconds in front of a closet before it opens it.
const OPENS := 2.2
## Two meals a day, within so many hours from these on, and how long one takes. Every game moves them a little.
const MEALS := [12.0, 22.5]
const MEAL_WAITS := 1.5
const MEAL_TAKES := 0.75
const MEALS_VARY := [Vector2(-1.5, 1.5), Vector2(-1.5, 0.0)]
## It rests in its nest for so many hours, and is up this long before the first meal. On the first day it still lies
## there when the game begins.
const RESTS := 1.0
const UP_BEFORE := 0.5
## More confident than this it eats where the body lies, if that is in the dark.
const EATS_OUT := 0.15
static var LOG_IN := "res://scenes/apt_2502.tscn"
const FEEDS_IN := "res://scenes/apt_2408.tscn"
const FEEDS_BESIDE := 26.0
## How loud a sound has to be to wake it, and how much of one gets through to it while it eats.
const WAKES := 0.5
const FEEDING_HEARS := 0.5
const MINDS_FEEDING := 0.15
const CHEWS := 2.6
## In a room that it looks into: how many spots, and seconds until it may look in there again.
const LOOKS := Vector2i(3, 5)
const LOOKS_AGAIN := 200.0
## Seconds it still knows that there was a sound behind a door.
const REMEMBERS_SOUND := 25.0
## Seconds between two times that it tries to talk.
const TALKS := Vector2(50.0, 130.0)
## How wrong its guess is, for every pixel of distance.
const OFF := 0.12
## Sounds rouse it, quiet calms it. At 1 it comes running.
const TOUCHES := 26.0
## Seconds without a step. Before that it walks, and then holding still and the breath is no help against its touch.
const STOOD := 0.3
const HEARS_BREATH := 60.0
const HEARS_GASPING := 150.0
const HEARS_GASPING_HIDDEN := 90.0
## Light on the survivor makes them plain from this far.
const SEES := 300.0
const SEES_IN_DARK := 120.0
## The others it makes out from farther away in the dark. Its converts have better eyes, see Convert.NOTICES.
const SEES_MEN_IN_DARK := 240.0
## Seconds it searches, and seconds of trouble until it has had enough of this floor.
## Hearing nothing where the sound was, it first tries this far away, so many times, before it may come back.
const WALKS_OFF := Vector2(170.0, 300.0)
const TRIES_ELSEWHERE := 2
const HAD_ENOUGH := 110.0
const STAYS_AWAY := Vector2(70.0, 150.0)
## Seconds it walks about upstairs before it goes home.
const VISITS := Vector2(150.0, 320.0)
## Noise on the other floor adds up until it comes. Loudness above ORDINARY counts: a step a little,
## anything sudden a lot. About twelve seconds of sprinting are enough.
const ORDINARY := 0.45
const UNREST_STEP := 0.045
const UNREST_SUDDEN := 0.3
const UNREST_FADES := 0.008
const WARNS := 0.6
## How much light takes off its speed, seconds in it until it flinches, and how long that lasts.
const FLINCHES := 1.1
## The sun on it, where a beam is 1, and how slow light can make it at most.
const SUN := 1.5
const SLOWEST := 0.25
## Where next to no light is on it, it is faster than anywhere else, whatever it does.
const DARK_BELOW := 0.1
const DARK_FASTER := 1.1
## A camera with somebody behind it bothers it from this far. After so many seconds it tears it down.
## Each time it takes less, and once it has learned what they are, it needs no more than walking past.
const FEELS_EYES := 330.0
const EYES_FELT := 9.0
const LEARNS := 0.6
const KNOWS_CAMERAS := 3
## From how far it can notice a tripod camera, how likely it does, and how much more with each camera it has found.
const SEES_TRIPOD := 150.0
const NOTICES := 0.4
const NOTICES_MORE := 0.15
## How far it sees a light go on, and a flashlight pointed at it.
const SEES_SWITCH := 700.0
const SEES_UNDER_DOOR := 420.0
const BEAM := 250.0
## A beam in its face stuns it for so many seconds. Every time it takes this part of what it took before, and below
## DAZZLED_LEAST it does nothing. The beam has to be off its face for a moment before it works again.
const DAZZLED := 1.8
const GETS_USED := 0.72
const DAZZLED_LEAST := 0.45
const DAZZLES_AFTER := 0.2
const DAZZLES_AGAIN := 2.5
## Its face, in pixels above the floor, from and to, with what the width of the beam adds.
const FACE := Vector2(70.0, 190.0)
## Having learned what the beam is, it stays this far away while it points there, and comes as soon as it does not.
const OUT_OF_BEAM := 285.0
## It watches the same survivor again only after so many seconds. So near, it goes for them if it cannot back away.
const WATCHES_AGAIN := 90.0
const CORNERED := 130.0
## Seconds without anything to see or hear until it no longer knows that somebody stands there.
const LOSES_THEM := 4.0
## Following a trail to the survivor's door tells it this much of where they live. From HOME_KNOWN on it knows, and
## comes back. So much of it goes in an hour: two trails within half a day do, and half a day without one is forgotten.
const HOME_TELLS := 0.5
const HOME_KNOWN := 0.75
const HOME_FADES := 0.02
const HOME_AGAIN := 60.0
## In a duct it is slow, and never stays for long.
const IN_DUCT := 0.55
## When it wants to be somewhere, it is quicker in there.
const CLIMBS_FASTER := 1.9
const DUCT_LONGEST := 60.0
## How near to a grille a sound or the end of a trail has to be to tell it about that vent, and how loud the sound.
const NEAR_VENT := 46.0
const TRAIL_TO_VENT := 120.0
const VENT_HEARD := 0.3
const VENT_KICKED := 0.9
## How often it takes a vent it knows, from a room and from a hall.
## In a room whose grille it has never used it sometimes tries it. Once it knows that somebody crawls about in there,
## it takes vents more often, and looks into those that are this near to what it heard.
const EXPLORES_VENTS := 0.15
const VENT_LOOKS := 700.0
const TAKES_VENTS := 0.3
const TAKES_VENTS_FROM_HALL := 0.06
## The vent into the survivor's own rooms is none of its ways. It comes through there very rarely: not on the first
## day, not again for so many days, and then only with this chance each time it sets off. It crawls about overhead
## for so long, the grille rattles, and only then it breaks. With nothing to hear and no light it may turn back.
const HOME_VENT_EVERY := 3
const HOME_VENT_CHANCE := 0.01
const OVERHEAD := Vector2(11.0, 15.0)
const RATTLES := 4.0
const TURNS_BACK := 0.7
## With nothing to look for, so many seconds in one hall are enough. It finishes its way there and goes on to the next.
const LINGERS := 22.0
## Shut in on another floor, it tries again after so long, and then a locked door does not stop it.
const TRIES_AGAIN := 5.0
## Blows a front door and a door inside a flat take, seconds for each, and how many it tries without
## hearing anything new.
const FRONT_DOOR := 9
const ROOM_DOOR := 4
const BLOW := 1.3
const PATIENCE := 5
## Shut in, it gets this much angrier with every blow, and an angry one hits harder.
const RAGES := 0.015
const HITS_HARDER := 0.5
## How often it still walks right into a room after something that made a sound in there, once it was shut in that way.
const TRUSTS := 0.55
const SHUT_ROUSED := 0.6
## Seconds to fight back, and seconds it is busy with itself afterwards.
const GRIP := 2.0
const SMARTS := 3.0

var state := State.AWAY
var temper: Dictionary = TEMPERS.dumb
## Off for development scenes that are about something else.
var comes := true
var place := HALLWAY:
	set(to):
		if to != place:
			_hole = {}
		place = to
var x := STAIRS
var facing := -1.0
## What it believes: where the last sound was, and how sure it still is (0 to 1).
var heard_x := 0.0
var heard_in := HALLWAY
var sure := 0.0
var roused := 0.0
## Blows that the survivor's own front door still takes.
var front_door: int:
	get: return _game.building.doors[APARTMENT]
	set(left): _game.building.doors[APARTMENT] = left
## How badly noise from the other floor bothers it. At 1 it comes to see.
var unrest := 0.0
## Light has hurt it this much. At 1 it flinches.
var pain := 0.0
## Seconds with a beam in its face, and seconds until that works again.
var _glare := 0.0
var _glare_rests := 0.0
var _was_lit_up := false
## The beam was what stopped it.
var _blinded := false
var _watch_left := 0.0
var _watch_rests := 0.0
var _backs := false
var _unseen := 0.0
## From 0 to 1: how well it knows where the survivor lives, seconds until it may learn more, and until it drops by.
var home_known := 0.0
## How often it has met the survivor, and the seconds until meeting them counts again.
var met := 0
var _met_rests := 0.0
## Seconds left in which it does not let go.
var _after := 0.0
var _stays := 0.0
## The room whose door it is about to examine, and whether it is waiting for somebody to come out of one.
var _door_to_check := ""
var _checked := []
var _besieges := false
var _siege_rests := 0.0
## The bodies it knows of, by their id in Carrion, and the one it is dragging or eating.
var knows_food := []
## Where it takes each of them to lie, by the same id: [place, x]. Whoever takes one away behind its back fools it, see
## `_mind_bodies`.
var lies := {}
var hunger := Hunger.new()
var hunger_level: float:
	get: return hunger.level
	set(much): hunger.level = much
var _dragged: Carrion.Remains
## The body it has begun to drag home and not brought there yet, and how often something came in between.
var _unfinished := ""
var _interrupted := 0
const GIVES_BODY_UP := 8
var _drags_to := 0.0
var _meal: Carrion.Remains
var _met_body := ""
var _food_rests := 0.0
## Seconds until it tries again to get to its food or its nest, after a locked door was in the way.
var _meal_rests := 0.0
## Hours it has been hungry without food, after how many it goes below, and until when it is gone, counted from the
## first day on. 0 while it is here.
var hungry_for := 0.0
var goes_after := Hunger.HUNTS.x
var gone_until := 0.0
var _goes_below := false
## Seconds somebody has been near its food, seconds since it let somebody be, and the day the survivor last said so.
var _guarded := 0.0
## It is hitting a door that somebody blocked from the hall.
var _pounds_out := false
## At the doors in Building.CARD_DOORS: how often it hit each, and seconds since the last time.
var _card_blows := {}
var _card_time := 0.0
var _spared := -INF
var _spared_day := 0
var _beheld := 0.0
var blood_day := 0
var _to_blood := false
## Grilles that it has seen open.
var vents_noted := {}
var _vent_was := ["", 0.0]
var _drag_mark := 0.0
var _drag_sound := 0.0
var _said_drag := false
## Seconds left of being furious, and until it notices somebody in its nest.
var fury := 0.0
var mood := Mood.new()
## For the save: its nature and how it feels now.
var mood_kept: Array:
	get: return [mood.nature.x, mood.nature.y, mood.now.x, mood.now.y]
	set(kept):
		mood.nature = Vector2(kept[0], kept[1])
		mood.now = Vector2(kept[2], kept[3])
## The two halves of one axis of its mood, each from 0 to 1.
var anger: float:
	get: return mood.anger()
	set(much): mood.now.x = much if much > 0.0 else minf(mood.now.x, 0.0)
var curiosity: float:
	get: return mood.curiosity()
	set(much): mood.now.x = -much if much > 0.0 else maxf(mood.now.x, 0.0)
## How much later than usual it has its two meals, in hours. The last one it had: two for each day.
var meals_moved := [0.0, 0.0]
var last_meal := -1
var smelled_meal := -1
var _meal_left := 0.0
## What it knows of everybody, by who: place, x, side (the way they went), at (hours since the first day) and n.
var knows := {}
## How many ways it has guessed since it last knew something for certain.
var _guesses := 0
## Halls and rooms that it still has to search after an alarm, as [place, x].
var _sweep := []
var _sweeps := false
## It is on its way to the spot where somebody slept.
var _to_bed := false
## Seconds left of running after them, of screaming, and until it may again.
var _chase := 0.0
var _screams := 0.0
var _scream_rests := 0.0
var _to_sniff := SNIFFS_AIR
## Where the survivor was a moment ago.
var _saw_them := ["", 0.0]
var _notices := -1.0
var _nest_seen := 0
## How far it is bent down over the ground, from 0 to 1.
var _bent := 0.0
## How it watches somebody: down on its heels, or leaning forward.
var _crouches := false
var _examined := 0
var _home_rests := 0.0
var _home_in := 0.0
## Whether it knows of the vent there, and the day it last came through it or tried to.
var home_vent := false
var home_vent_day := -99
## How far that has got ("go", "over", "rattle"), the seconds left of it, and until the next rattle.
var _crawl := ""
var _crawl_left := 0.0
var _crawl_beat := 0.0
var _in_duct := 0.0
var _slowed := 1.0
## The last sounds that reached it, for the test view: place, x, loudness there, age.
var sounds: Array = []
var _game: Game
var _room_doors := {}
var _goal := STAIRS
var _goal_in := HALLWAY
var _wait := 0.0
var _time := 0.0
var _way := 0.0
var _clip := "idle"
var _away := 0.0
## The floor it walks about on, for how long still, and which way round.
var _floor := HOME
var _visit := 0.0
var _round := 1
var _warned := false
var _way_on := []
var _way_for := []
var _way_old := INF
var _trouble := 0.0
var _search := 0.0
var _touching := 0.0
## Cameras it tore down, seconds it was watched through each, and the one it is after.
var cameras_found := 0
var _passes := {}
var _watched := {}
var _camera: WallCamera
var _blows := 0
var _tried := 0
var _door: SideDoor
var _to_step := 0.0
## How badly its shape comes apart right now.
var _apart := 0.6
## Where it keeps finding traces of somebody, place by place. It comes back there.
var heat := {}
## How often it met each habit of the survivor's: hiding in closets, throwing, and halls they take.
var learned := {}
## How many things lay in the drawers and on the floor of each place, and how many doors stood open, last time.
var _remembers := {}
## Marks of the survivor up to this number no longer matter to it. And how far it has read the marks of each single person:
## it always knows whose a mark is. That tells it nothing about where they are now.
var _followed := 0
var _read_to := {}
## Whom it follows, or followed last, by a trail.
var _trail_of := ""
var _sniff := 0.0
var _trail_to := {}
## The place in which it has settled on a way along the trail, and where the trail really went on if that was the wrong one.
var _way_in := ""
var _turns_back := []
var _dare := 0.0
var _nerve := NERVE
var _shy := 0.0
var _stands := 0.0
var _lurk := 0.0
## The room whose door it stands at.
var _outside := ""
## From 0 to 1: how much blood is on the trail.
var _keen := 0.0
## What shows of it under that door, from inside.
var _feet := PixelLight.new()
var _to_talk := 60.0
## From 0 to 1, see is_pressing.
var pressure := 0.0
## Seconds that it still keeps away.
var calm := 0.0
## The stretch it has been in lately: place, lowest and highest x, and for how long without anything new.
var _stretch := ["", 0.0, 0.0, 0.0]
var _still := 0.0
var _still_x := 0.0
## Where it has waited, with the seconds until it may again.
var _waited := {}
## It came for a sudden noise, and only that counts until it has searched there.
var _lured := false
## Spots left to look at in the room it went into, and the last door it thought about.
var _looks := 0
var _last_door := ""
## How long it has been in this place, and whether it found no way home before.
var _lingered := ["", 0.0]
var _shut_in := false
## The door it breaks is only in its way home.
var _bangs_out := false
## Back on its own floor it does not turn round at once.
var _just_home := 0.0
var _looked_in := {}
## Rooms with a sound in them lately, with the seconds that it still knows.
var _heard_there := {}
var _in_light := 0.0
var _chew := 0.0
var _closet: Closet
var _murk := 0.0
var _darker := 0.0
## The static in the picture, from 0 to 1.
var _static := 0.0


## What it does on seeing somebody for certain, and whether it does so now.
var screech: Screech
## Somebody by the throat, off their feet.
var grab: Grab
var lash: Lash
## The intercoms, and the rooms it goes to because somebody picked up there.
var calls: ItsCalls
var calls_kept: Dictionary:
	get: return calls.to_save()
	set(kept): calls.from_save(kept)
## What it does about the light of the whole building.
var sabotage: ItsSabotage
var generators: ItsGenerators
var generators_kept: Dictionary:
	get: return generators.to_save()
	set(kept): generators.from_save(kept)
var sabotage_kept: Dictionary:
	get: return sabotage.to_save()
	set(kept): sabotage.from_save(kept)
## The rooms in which it takes somebody to be, and how it gets in there.
var hunt: ItsHunt
## For its converts, see ItsRevenge.
var revenge: ItsRevenge
## What it does about noises of the survivor, see ItsCuriosity.
var nosy: ItsCuriosity
## It must never be stuck in what it does.
var progress: ItsProgress
var hunt_kept: Dictionary:
	get: return hunt.to_save()
	set(kept): hunt.from_save(kept)
var _is_sure_of_them := false


func setup(game: Game) -> void:
	_game = game
	senses = Senses.new(game, self)
	screech = Screech.new(self, game)
	grab = Grab.new(self, game)
	lash = Lash.new(self, game)
	calls = ItsCalls.new(self, game)
	sabotage = ItsSabotage.new(self, game)
	generators = ItsGenerators.new(self, game)
	hunt = ItsHunt.new(self, game)
	revenge = ItsRevenge.new(self, game)
	nosy = ItsCuriosity.new(self, game)
	progress = ItsProgress.new(self, game)
	if Extras.has_bodies():
		knows_food.append("apt_2408:Corpse")
	_knows_its_floor()
	for what: String in Cast.of("father", "abilities"):
		abilities[what] = 1
	add_to_group("alive")
	texture = load("res://art/mimic.png")
	hframes = COLUMNS
	vframes = ROWS
	visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
	visible = false
	var glitch := ShaderMaterial.new()
	glitch.shader = load("res://shaders/mimic.gdshader")
	glitch.set_shader_parameter("grid", Vector2(COLUMNS, ROWS))
	material = glitch
	_guise.position.y = FEET - TALL / 2.0 + 1.0 - Person.FEET
	add_child(_guise)
	neighbour.setup(game)
	add_child(neighbour)
	_feet.kind = PixelLight.Kind.DOOR_GAP
	_feet.color = Color(0.5, 0.58, 0.7)
	_feet.energy = 0.5
	_feet.needs_power = false
	_feet.can_falter = false
	_feet.someone_outside = true


## By day it never goes out under the sky: not onto the roof, and not onto the fire escape either.
func stays_in() -> bool:
	return _game.clock.night() < 0.5


func _route(from: String, from_x: float, to: String, to_x: float, shuns_light := false, only_on := -1, by_tin := false, no_locks := false) -> Array:
	_game.building.shaft_is_way = hunt.shaft.is_way()
	var way := _game.building.route(from, from_x, to, to_x, shuns_light, only_on, by_tin, stays_in(), no_locks)
	_game.building.shaft_is_way = false
	return way


## In the same place as the survivor.
func is_here() -> bool:
	return state != State.AWAY and _game.level != null and place == _game.level.scene_file_path


## In the place that is on the screen, which is another one while somebody is watched for testing.
func is_shown() -> bool:
	return state != State.AWAY and _game.level != null and place == _game.shown_place()


## It watched the survivor go into a hiding place, so walking off would be silly.
var _saw_in := false
var _since_seen := INF
var _spots := 0
var _off := 1.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_feet) and _feet.get_parent() == null:
		_feet.free()


## What it sees, hears, smells and feels of everybody: the survivor under "player", all others under their own names. Whatever
## it does about somebody goes by this and by what it remembers, never by where they really are.
var senses: Senses
## Seconds since it last sensed the survivor, in whatever way.
var _sensed_ago := INF
## Where everybody else was a moment ago, by name: [place, x], and whether they moved.
var _men_were := {}
## Someone in good light, or on the move, that it has in sight already stays in sight so much further, and with less light.
const KEEPS_SIGHT := 1.8
const PLAIN_FROM := 0.55
const PLAIN_STILL := 0.3
## What comes through under a shut door of a smell and of breath.
const UNDER_DOOR := 0.3
## How strong people smell, and those who bleed. Near enough it hears them breathe.
const MEN_SMELL := 0.5
const MEN_BLEED := 0.45
const MEN_BREATHE := 90.0
## While it stands still and does nothing but watch them it hears them breathe from this far.
const BREATH_CARRIES := 460.0
## So long after it last sensed them it still knows which way they went.
const JUST_NOW := 2.5
## And for so long it walks up to them to tell them to leave.
const WARNS_FOR := 15.0
## Hours for which it goes by where it last knew the survivor.
const BELIEVES := 4.0
## What makes a noise like somebody at work, and what sounds like a thing. See `hear`.
const A_THING := "thing"
## A machine that hums on and on interests it only until it has seen from this near what that is, or has heard it for so many hours. When
## it was silent for so many hours it is news again.
const SEES_ENGINE := 220.0
const USED_TO_HUM := 0.5
const HUM_IS_NEWS := 2.0
## By place and spot: {since, last, loud, seen}, in hours.
var engines := {}


## Every frame, before it decides anything.
func _use_senses(delta: float) -> void:
	_sensed_ago += delta
	senses.scent = Cast.of("father", "scent")
	if state == State.SLEEP or is_stunned():
		senses.close_eyes()
		return
	senses.takes = 0.6
	var survivor := _game.survivor
	var spared := _game.parasites.has(survivor)
	var clear := 0.0 if spared else _clear_of_them()
	var keeps := 0.0 if spared else _keeps_them()
	senses.look("player", _game.level.scene_file_path, survivor.world_x, clear, keeps, 1.0, delta)
	if clear > 0.0 or keeps > 0.0 and senses.has("player"):
		_sensed_ago = 0.0
	elif not spared and _listens_closely() and is_here() and not survivor.holding_breath and not survivor.is_hidden() and gap() < BREATH_CARRIES * (1.0 if senses.is_open(survivor.world_x) else UNDER_DOOR):
		_sensed_ago = 0.0
		senses.notice("player", place, survivor.world_x)
		heard_in = place
		heard_x = survivor.world_x
	_sniffs_men -= delta
	var sniffs := _sniffs_men <= 0.0
	if sniffs:
		_sniffs_men = SNIFFS_AIR
	_grille = _grille_here()
	for one: Soldier in _game.alife.everybody():
		_sense_man(one, sniffs, delta)


var _sniffs_men := 0.0
## The grille that it crawls past: [the room behind it, x in there], or []. It looks through, but the survivor it only sees when it stops
## there, see State.SPY.
var _grille := []
const AT_GRILLE := 60.0
## Through a grille it sees everybody but the survivor from so much farther, and those who keep still as well.
const SEES_THROUGH_GRILLE := 1.6


func _grille_here() -> Array:
	if state == State.SPY or not Building.is_duct(place):
		return []
	for vent: Array in _game.building.vents_from(place):
		if absf(vent[3] - x) < AT_GRILLE and vent[1] != "drop" and not Building.is_duct(vent[2]):
			return [vent[2], vent[4]]
	return []


func _listens_closely() -> bool:
	return state == State.WATCH or state == State.STALK and (_stands > 0.0 or ruse == "stroll")


## Where its eyes are: [place, x]. Behind a grille that is the room below.
func _looks_from() -> Array:
	return [_spot[2], _spot[3]] if state == State.SPY and _spot else [place, x]


func _is_eye_to_eye() -> bool:
	if state == State.AWAY or _game.is_between_places() or _game.level.scene_file_path != _looks_from()[0]:
		return false
	return state != State.SPY or not _is_blind_spot()


## Out on the roof it sees nothing through a shut door.
func _is_blind_spot() -> bool:
	return Building.is_outside(_spot[2]) and not Building.is_outside(place) and not _game.building.roof_open


## How well it sees the survivor now, from 0 to 1. It is nearly blind: somebody who moves up close, or somebody in the light.
func _clear_of_them() -> float:
	var survivor := _game.survivor
	if not _is_eye_to_eye() or survivor.is_hidden() or survivor.is_hiding() or _game.cover and _game.cover.hides():
		return 0.0
	var lit := _game.exposure()
	if absf(survivor.velocity) <= 6.0 and lit <= PLAIN_FROM:
		return 0.0
	if state == State.SPY:
		return 1.0 if absf(survivor.world_x - _spot[3]) < SEES_BELOW and not _game.building.is_barred(_spot[2], _spot[3], survivor.world_x) else 0.0
	if not senses.is_open(survivor.world_x):
		return 0.0
	senses.far = Cast.of("father", "sees")
	senses.far_in_dark = Cast.of("father", "sees_in_dark")
	senses.at_the_edge = 0.5
	var clear := senses.sees_at(survivor.world_x, lit, senses.far, 0.0)
	return clear if clear > 0.0 or not _is_in_beam() else 1.0 - 0.5 * gap() / _beam_reaches()


## Whom it has in sight already it follows with its head.
func _keeps_them() -> float:
	var survivor := _game.survivor
	if not senses.has("player") or not _is_eye_to_eye() or survivor.is_hidden() or survivor.is_hiding() or _game.cover and _game.cover.hides():
		return 0.0
	var lit := _game.exposure()
	if absf(survivor.velocity) <= 6.0 and lit <= PLAIN_STILL:
		return 0.0
	var at: float = _looks_from()[1]
	var far := lerpf(Cast.of("father", "sees_in_dark"), Cast.of("father", "sees"), lit) * KEEPS_SIGHT
	return 1.0 if absf(survivor.world_x - at) < far and (state == State.SPY or senses.is_open(survivor.world_x)) else 0.0


## One of the others: it sees them in the light, theirs or that of the lamps, hears them breathe close by, and smells them.
func _sense_man(one: Soldier, sniffs: bool, delta: float) -> void:
	var id := one.id_of()
	var was: Array = _men_were.get(id, ["", 0.0])
	var moves: bool = was[0] == one.place and absf(was[1] - one.x) > 0.01
	_men_were[id] = [one.place, one.x]
	var spies: bool = state == State.SPY or not _grille.is_empty() and one.place == _grille[0]
	var from := _grille if spies and state != State.SPY else _looks_from()
	if not one.is_out() or one.place != from[0] or _game.parasites.has(one):
		if senses.knows.has(id):
			senses.look(id, one.place, one.x, 0.0, 0.0, 1.0, delta)
		return
	var gap_to := absf(one.x - from[1])
	var open: bool = not (state == State.SPY and _is_blind_spot()) and not _game.building.is_barred(from[0], from[1], one.x) if spies else senses.is_open(one.x)
	var clear := 0.0
	var lit := 1.0 if one.gun_light_on else _game.squad.senses.light_at(one.place, one.x, true)
	var reach := lerpf(Cast.of("father", "sees_men_in_dark"), SEES_OUTSIDE if spies and Building.is_outside(one.place) else Cast.of("father", "sees_men"), lit) * (SEES_THROUGH_GRILLE if spies else 1.0)
	if open and gap_to < reach and (moves or spies or lit > PLAIN_STILL):
		clear = 1.0 - 0.5 * gap_to / reach
	var ahead := spies or (one.x - x) * facing >= 0.0
	senses.look(id, one.place, one.x, clear if ahead else 0.0, clear, 2.0, delta)
	if spies or senses.has(id):
		return
	if gap_to < MEN_BREATHE * (1.0 if open else UNDER_DOOR):
		senses.notice(id, one.place, one.x, "felt")
	elif sniffs and randf() < senses.smells_at(one.x, MEN_SMELL + (MEN_BLEED if one.needs.levels.health < 0.6 or one.needs.is_bleeding() else 0.0)) * (1.0 if open else UNDER_DOOR):
		senses.notice(id, one.place, clampf(one.x + randf_range(-0.25, 0.25) * gap_to, 40.0, _game.building.width(place) - 40.0), "smelled")


## What a convert of its own senses it knows in the same moment, wherever that one is: The designer's one exception from the rule that
## nobody knows what they have not sensed. For the survivor that is a place to look at, and it does not drop everything for it.
func is_shown_by_convert(who: String, where: String, at_x: float) -> void:
	if senses.has(who):
		return
	senses.be_told(who, where, at_x)
	if who == "player":
		_know(where, at_x, 0.0)


## Pixels to where it takes the survivor to be, or INF when it has no idea, or thinks that they are somewhere else.
func _to_them() -> float:
	return absf(heard_x - x) if _thinks_they_are_here() else INF


func _thinks_they_are_here() -> bool:
	return sure > 0.0 and heard_in == place


## It saw, heard or smelled them so short a while ago.
func _has_them(seconds := 0.3) -> bool:
	return senses.has("player") or _sensed_ago < seconds


## Where it thinks that the survivor is, for as long as it goes by that, or "".
func _thinks_in() -> String:
	return knows.player.place if knows.has("player") and _game.traces.now() - knows.player.at < BELIEVES else ""


## Whether it has a reason to think that somebody is in there.
func expects_them_in(room: String) -> bool:
	return _thinks_in() == room or _heard_there.has(room)


## Pixels to the survivor, or INF when it is somewhere else. For pictures and sounds, and for what touches it. What it decides
## goes by `_to_them`.
func gap() -> float:
	return absf(_game.survivor.world_x - x) if is_here() else INF


## For testing: up the stairs, right now.
func arrive() -> void:
	state = State.AWAY
	gone_until = 0.0
	var up := Building.at_stairs(_game.building.floor_of(APARTMENT))
	place = Building.place(up[0]) if Flats.has_moved() else HALLWAY
	x = up[1] if Flats.has_moved() else STAIRS
	_floor = _game.building.floor_of(place)
	_visit = VISITS.y
	_forget()
	_listen(1.5)


## Down on its own floor, walking its rounds.
func settle() -> void:
	_unfinished = ""
	_after_men = false
	_ambushes = false
	_leave_grille()
	gone_until = 0.0
	place = starts()
	x = 600.0
	_floor = lives_on
	_forget()
	_next_walk()


func _forget() -> void:
	_pounds_out = false
	_guarded = 0.0
	roused = 0.0
	sure = 0.0
	unrest = 0.0
	pain = 0.0
	_trouble = 0.0
	_search = 0.0
	_way_for = []
	_dare = 0.0
	_nerve = NERVE
	_shy = 0.0
	pressure = 0.0
	calm = 0.0
	_stretch = ["", 0.0, 0.0, 0.0]
	_still = 0.0
	_waited.clear()
	_lured = false
	nosy.forget()
	_looks = 0
	_last_door = ""
	_looked_in.clear()
	_heard_there.clear()
	_in_light = 0.0
	_blinded = false
	_watch_rests = 0.0
	_crawl = ""
	_after = 0.0
	fury = 0.0
	_chase = 0.0
	senses.forget()
	_sensed_ago = INF
	_men_were.clear()
	_screams = 0.0
	screech.forget()
	_saw_them = ["", 0.0]
	_notices = -1.0
	_met_rests = 0.0
	_besieges = false
	_sweep.clear()
	_to_bed = false
	_door_to_check = ""
	_lingered = ["", 0.0]
	_shut_in = false
	_in_duct = 0.0
	_game.building.known_vents.erase("office_apartment")
	_followed = _game.traces.count # what is older leads to where somebody was
	_trail_of = ""


func leave() -> void:
	state = State.AWAY
	visible = false
	_away = randf_range(STAYS_AWAY.x, STAYS_AWAY.y)


## Something runs there and hums. Called for as long as it does, before the sound itself comes.
func hums(where: String, at_x: float, loudness: float) -> void:
	var now := _game.traces.now()
	var one: Dictionary = engines.get_or_add(_spot_of(where, at_x), {since = now, last = now, loud = loudness, seen = false})
	if now - one.last > HUM_IS_NEWS:
		one.since = now
		one.seen = false
	one.last = now
	one.loud = loudness
	if place == where and absf(x - at_x) < SEES_ENGINE and not state in [State.AWAY, State.SLEEP]:
		one.seen = true


func _spot_of(where: String, at_x: float) -> String:
	return "%s %d" % [Building.short(where), roundi(at_x)]


## Only that hum. Whatever is louder there, like somebody who pulls the cord, it hears as ever.
func _is_used_to(where: String, at_x: float, loudness: float) -> bool:
	var one: Dictionary = engines.get(_spot_of(where, at_x), {})
	return not one.is_empty() and loudness <= one.loud and (one.seen or _game.traces.now() - one.since > USED_TO_HUM)


## A sound somewhere in the building. What gets through to it is all it knows. `sudden` is anything but steps. `who` is what one
## can tell from the sound: "player" for steps, doors and hands, A_THING for what clatters, rings or hums by itself, or the name
## of one of the others. Without it, steps are somebody and anything sudden is a thing.
func hear(where: String, at_x: float, loudness: float, sudden := false, who := "") -> void:
	if who in ["player", A_THING] and _is_used_to(where, at_x, loudness):
		sabotage.hears(where)
		return
	if who and who != "player" and who != A_THING and state != State.AWAY:
		_hears_man(who, where, at_x, loudness)
	if state in [State.AWAY, State.GRAB, State.FLEE, State.WITHDRAW] or _angry_at_men > 0.0 or is_scared(): # it has something better to do
		return
	var building := _game.building
	if not building.knows(where): # the balcony
		where = APARTMENT
	_note_noise(where, loudness if sudden else loudness * 0.3)
	if where != place and not building.is_within(where, place, Loudness.ways(loudness, sudden)):
		return
	if who == "player" and Loudness.kind(loudness, sudden) == Loudness.Kind.GUNFIRE and nosy.hears_shot(where, at_x):
		_sensed_ago = 0.0
		senses.notice("player", where, at_x)
		return
	if building.floor_of(where) != building.floor_of(place) and (sudden or calm <= 0.0 and state != State.OFF):
		_be_bothered(where, at_x, loudness, sudden)
	var thing := who == A_THING or sudden and who != "player"
	var away := thing and not (_thinks_in() == where and _thinks_they_are_here() and absf(at_x - heard_x) < LURE_AWAY)
	var trap := sudden and loudness >= TRAP
	var gunfire := Loudness.kind(loudness, sudden) == Loudness.Kind.GUNFIRE
	var ears: float = lerpf(EARS, EARS_LOUD, smoothstep(WALKED, TRAP, loudness)) if loudness > QUIET and (state != State.SLEEP or trap) else 1.0
	ears *= Cast.of("father", "hearing")
	var got := building.carry(where, at_x, loudness, place, x, ears)
	var left: float = maxf(got[0], SHOT_GETS_THROUGH) if gunfire else got[0]
	var from: float = got[1]
	if met == 0 and fury <= 0.0 and not sudden and loudness < WALKED and (where != place or absf(at_x - x) > NOT_ITS_BUSINESS):
		if left > 0.0: # it remembers the way, and nothing else
			_hear_vent(where, at_x, loudness)
		return
	if left > 0.0 and Building.is_duct(where) and learned.get("vents", 0.0) >= 1.0:
		_find_way_into(where, at_x)
	if state == State.FEED:
		left *= FEEDING_HEARS
	if sudden and where == place and loudness >= LURE_FROM and away:
		left = maxf(left, LURE_LEAST + 0.05) # something that lands in the same hall is never missed
	if left <= 0.0:
		return
	if (state == State.SLEEP or _heals_here) and who != A_THING and _stirs(where, at_x, loudness, who):
		return
	sabotage.hears(where)
	_hear_vent(where, at_x, loudness)
	sounds.append([where, at_x, left, 0.0])
	if not _minds(left, sudden):
		return
	if state in [State.SLEEP, State.FEED]:
		_annoy("woken")
		if not _beaten:
			hurt_until = 0.0
			_heals_here = false
	if state == State.HUNT:
		_chase = maxf(_chase, CHASES.x * 0.6)
	if left >= CALLS_BACK_LATER: # quiet steps do not keep it interested
		_stretch[3] = 0.0
	_heard_there[where] = REMEMBERS_SOUND
	if not thing:
		_sensed_ago = 0.0
		senses.notice("player", where, at_x)
	if not sudden and not thing:
		_know(where, at_x, signf(at_x - knows.player.x) if knows.has("player") and knows.player.place == where and absf(at_x - knows.player.x) > 2.0 else 0.0)
	if state == State.CRAWL:
		return
	if who == "player" and nosy.hears(where, at_x, left):
		return
	if sudden and left >= LURE_LEAST and away and _can_get_to(where, at_x):
		_be_lured(where, at_x)
		return
	calm = 0.0
	_warm(where, 0.05 * left)
	roused = minf(roused + left * 1.2, 1.6)
	_tried = 0
	if left < sure * 0.4: # something louder is still on its mind
		if roused >= 1.0 and state in [State.LISTEN, State.SEARCH]:
			_hunt()
		return
	heard_in = where
	heard_x = at_x + randf_range(-OFF, OFF) * (absf(from - x) + (120.0 if where != place else 0.0))
	sure = clampf(left * 2.0, 0.3, 1.0)
	_turn_to(from)


## Going away, keeping away and after something thrown, it lets quiet sounds be.
func _minds(left: float, sudden: bool) -> bool:
	if state == State.SLEEP:
		return left >= WAKES
	if state == State.FEED:
		return left >= MINDS_FEEDING
	if state == State.DRAG:
		return left >= MINDS_DRAGGING
	if state == State.LURE or _lured:
		return sudden or left >= CALLS_BACK
	if state == State.OFF:
		return left >= CALLS_BACK
	return calm <= 0.0 or left >= CALLS_BACK_LATER


## Not past a locked gate. Then the noise only makes it come nearer and listen.
func _can_get_to(where: String, at_x: float) -> bool:
	return where == place or not _route(place, x, where, at_x).is_empty()


## Goes all the way to the noise, whatever it was doing.
func _be_lured(where: String, at_x: float) -> void:
	if state in [State.GRAB, State.HURT] or state == State.HUNT and _to_them() < SMELLS or _pounds_out:
		return
	if where != place and calls.radio.is_waiting(): # whoever comes makes noise on the way
		return
	var room := Building.short(where)
	if where != place and Building.is_apartment(room) and Building.ROOMS.has(room) and randf() > pow(TRUSTS, learned.get("shut in", 0.0)): # it stops at the door and listens
		where = Building.place(Building.ROOMS[room][1])
		at_x = Building.ROOMS[room][2]
	if state == State.BANG and where == heard_in: # on its way there already
		sure = 1.0
		_tried = 0
		return
	state = State.LURE
	mood.feel("lure")
	calm = 0.0
	_lured = true
	_search = 0.0
	_dare = 0.0
	roused = 0.6
	sure = 1.0
	heard_in = where
	heard_x = at_x


## Steps, knocks and engines of others than the survivor. It knows that those are not the one it is after, so it does not
## hunt for them. But it goes and looks, every time, and nothing on its rounds is more interesting.
func hear_people(where: String, at_x: float, loudness: float, who := MEN) -> void:
	if state != State.AWAY:
		_hears_man(who, where, at_x, loudness)
	if state in [State.AWAY, State.GRAB] or not _game.building.knows(where) or state == State.DRAG and loudness < HEARD_EVERYWHERE:
		return
	if (state == State.SLEEP or _heals_here) and _stirs(where, at_x, loudness, who):
		return
	if loudness < HEARD_EVERYWHERE and _game.building.carry(where, at_x, loudness, place, x, EARS)[0] < LURE_LEAST:
		return
	_men_in = where
	_men_x = at_x
	_men_at = _game.traces.now()
	_men_moved = true
	_note_noise(where, loudness)
	if _after_men or _game.traces.now() < _leaves_men_until and (loudness < LOUDEST or is_hurt()) or state in [State.SLEEP, State.FEED] and loudness < HEARD_EVERYWHERE:
		return
	if not investigate_men(where, at_x) and loudness >= HEARD_EVERYWHERE: # as soon as it has the time
		_owes_look = [where, at_x, _game.traces.now()]


## Asleep, noise on its own floor adds up to `WAKES`, and is forgotten again within so many hours. Quieter than this only counts in
## its nest itself. Woken while it is hurt, it stays down until this share of its wounds is left, and then gets up.
const STIRS_AT := 0.4
const DOZES_OFF := 1.0 / 6.0
const UP_WITH := 0.5
var _stirred := 0.0
var _stirred_at := -INF
## What woke it: [place, x, who], until it is up.
var woken_by := []


## True while that is all it does about the noise: it is awake now, and up or about to be.
func _stirs(where: String, at_x: float, loudness: float, who: String) -> bool:
	var building := _game.building
	if building.floor_of(where) != building.floor_of(place) or loudness < STIRS_AT and where != place:
		return false
	var left: float = building.carry(where, at_x, loudness, place, x, lerpf(EARS, EARS_LOUD, smoothstep(WALKED, TRAP, loudness)) * Cast.of("father", "hearing"))[0]
	if left <= 0.0:
		return not woken_by.is_empty()
	var now := _game.traces.now()
	_stirred = maxf(0.0, _stirred - WAKES * (now - _stirred_at) / DOZES_OFF) + left
	_stirred_at = now
	if _stirred < WAKES and woken_by.is_empty():
		return false
	if woken_by.is_empty():
		_game.sounds.play_shot(place, "groan", _game, x, 0.6)
	woken_by = [where, at_x, who]
	_gets_up()
	return true


## After whoever woke it, as soon as it is well enough. Near its nest it has no respect for guns.
func _gets_up() -> bool:
	if woken_by.is_empty() or _beaten or is_hurt() and wounds > wounds_bears * UP_WITH:
		return false
	var by := woken_by
	woken_by = []
	_stirred = 0.0
	hurt_until = 0.0
	_heals_here = false
	_leaves_men_until = 0.0
	hunt.bumped[by[2]] = _game.traces.now() + ItsHunt.WOKEN_FOR
	senses.notice(by[2], by[0], by[1])
	_annoy("woken")
	if state in [State.SLEEP, State.FEED] and (by[2] == "player" or not investigate_men(by[0], by[1])):
		_be_lured(by[0], by[1])
	return true


## People whom it cannot tell apart by what it heard.
const MEN := "men"


func _hears_man(who: String, where: String, at_x: float, loudness: float) -> void:
	if state == State.SLEEP or is_stunned() or not _game.building.knows(where):
		return
	var got := _game.building.carry(where, at_x, loudness, place, x, lerpf(EARS, EARS_LOUD, smoothstep(WALKED, TRAP, loudness)) * Cast.of("father", "hearing"))
	if got[0] > 0.0:
		senses.notice(who, where, at_x + randf_range(-OFF, OFF) * (absf(got[1] - x) + (120.0 if where != place else 0.0)))


## Something that loud is not forgotten because it was busy.
func _pays_look() -> bool:
	if _owes_look.is_empty() or calm > 0.0 or _after > 0.0:
		return false
	var owed := _owes_look
	_owes_look = []
	return _game.traces.now() - owed[2] < REMEMBERS_NOISE and investigate_men(owed[0], owed[1])


func _follow_lure(delta: float) -> void:
	if nosy.still_listens(delta):
		_play("listen")
		return
	_play("walk")
	if nosy.after != "shot" and _wants_it_dark():
		return
	sure = 1.0
	if nosy.is_on():
		if _move(heard_x, heard_in, nosy.pace(), delta) and state == State.LURE:
			_begin_search()
			_search = nosy.looks_for()
		return
	if _move(heard_x, heard_in, STALKS * (CLIMBS_FASTER if _after_men and Building.is_duct(place) else 1.0), delta):
		if _after_men and (Building.is_duct(place) or _spot and _spot[0] == place and (_spot[2] == place or place == AT_ROOF_DOOR[0])):
			_spy_until = _game.traces.now() + (randf_range(WAITS_IN_TIN.x, WAITS_IN_TIN.y) if _ambushes else randf_range(LOOKS_FOR.x, LOOKS_FOR.y))
			state = State.SPY
			_lured = false
			_spies = 0.0
			_eyes_on = 0.0
			return
		_after_men = false
		_begin_search()
		_search = maxf(LURED_LEAST, randf_range(temper.lured.x, temper.lured.y) * pow(SEES_THROUGH, learned.get("throws", 0.0)))


## Done with a noise, it goes on in the direction that leads away from where it last knew the survivor.
func _move_on() -> void:
	_lured = false
	_next_walk()
	if state != State.ROAM:
		return
	_followed = _game.traces.count
	var building := _game.building
	if not building.is_hall(place): # out of the room is far enough
		return
	var from := x
	var there := _thinks_in()
	if there == place:
		from = knows.player.x
	elif there:
		var way := _route(place, x, there, knows.player.x)
		from = way[1] if way else x
	var side := signf(x - from) if x != from else facing
	var to := clampf(x + side * LEAVES_DOOR, 80.0, building.width(place) - 80.0)
	if absf(to - x) > 200.0 and not building.is_barred(place, x, to):
		_goal_in = place
		_goal = to
		return
	for way: Array in building.ways(place):
		if way[3] == Building.Way.CORNER and (way[1] - x) * side > 0.0 and not building.is_barred(place, x, way[1]):
			_goal_in = way[0]
			_goal = clampf(way[2] + (400.0 if way[2] < 200.0 else -400.0), 80.0, building.width(way[0]) - 80.0)
			return


## The section of the building that it takes the survivor to be in: a hall, or the one that their room opens to. "" when it has
## no idea.
func _survivors_section() -> String:
	var there := _thinks_in()
	return _game.building.section_of(there) if there else ""


## How much it is on top of the survivor as far as it knows, wherever that is seen from: near, at their door, or in the hall outside.
func is_pressing() -> bool:
	var there := _thinks_in()
	if there == "":
		return false
	var at_x: float = knows.player.x
	if place == there:
		return absf(at_x - x) < PRESSES_FROM
	var way := _game.building.way_to(place, there)
	if way.is_empty():
		return false
	var beyond := 0.0 if way[3] == Building.Way.DOOR else absf(at_x - way[2])
	return absf(x - way[1]) + beyond < PRESSES_FROM


## Losing interest: with too much pressure, too long in one stretch, or standing where people have to pass.
func _feel_pressure(delta: float) -> void:
	for spot: String in _waited.keys():
		_waited[spot] -= delta
		if _waited[spot] <= 0.0:
			_waited.erase(spot)
	if _chase > 0.0:
		pressure = minf(pressure, 0.6)
	if _after_men and state in [State.LURE, State.SPY]: # its mind is on them
		return
	pressure = clampf(pressure + (delta / temper.presses * (WEARS_SLOWER if _after > 0.0 or _besieges else 1.0) if is_pressing() else -delta / temper.relieves), 0.0, 1.0)
	for found: Dictionary in [_heard_there, _looked_in]:
		for spot: String in found.keys():
			found[spot] -= delta
			if found[spot] <= 0.0:
				found.erase(spot)
	if state != State.OFF:
		calm = maxf(0.0, calm - delta)
	_lingered = [place, _lingered[1] + delta if _lingered[0] == place else 0.0]
	if _stretch[0] != place or maxf(_stretch[2], x) - minf(_stretch[1], x) > BORED_WITHIN:
		_stretch = [place, x, x, 0.0]
	_stretch = [place, minf(_stretch[1], x), maxf(_stretch[2], x), _stretch[3] + delta]
	if absf(x - _still_x) > 4.0:
		_still_x = x
		_still = 0.0
	_still += delta
	if state in [State.OFF, State.LEAVE, State.LURE, State.HUNT, State.GRAB, State.HURT, State.UNPLUG, State.BLIND, State.CRAWL, State.DRAG, State.WARN, State.FLEE, State.CHARGE, State.LAY, State.WITHDRAW, State.CALL, State.VISIT, State.SLIPS, State.WAITS_IN, State.LASH] or _lured:
		return
	if state == State.BANG and sure > 0.3: # noise behind the door keeps it there
		return
	if _pounds_out:
		return
	if habit() != "":
		if pressure >= 1.0:
			_lose_interest()
		return
	if _besieges and state == State.LURK and pressure < 1.0:
		return
	if pressure >= 1.0:
		_after = 0.0
		_lose_interest()
	elif _stretch[3] > temper.bored:
		_lose_interest()
	elif state != State.BANG and _still > IN_THE_WAY and _is_in_the_way():
		if is_pressing():
			_lose_interest()
		else:
			_walk_off()


## At stairs, a gate, the elevator, a front door or a corner.
func _is_in_the_way() -> bool:
	for way: Array in _game.building.ways(place):
		if not way[3] in [Building.Way.VENT, Building.Way.RISER] and absf(way[1] - x) < WAY_WIDE:
			return true
	return _level().get_children().any(func(node: Node) -> bool: return (node is Gate or node is Lift) and absf(node.position.x - x) < WAY_WIDE)


## Far away from the survivor: its own floor, or the other side of this one.
func _lose_interest() -> void:
	if _after > 0.0 and _look_elsewhere():
		return
	var building := _game.building
	var section := _survivors_section()
	if section == "": # then away from here
		section = building.section_of(place)
	calm = randf_range(temper.leaves_alone.x, temper.leaves_alone.y) * (1.0 - 0.6 * boldness()) * (0.4 if hunger.is_hungry() else 1.0)
	_followed = _game.traces.count
	heat[place] = minf(heat.get(place, 0.0), 0.3)
	heat[section] = minf(heat.get(section, 0.0), 0.3)
	roused = 0.0
	sure = 0.0
	_dare = 0.0
	_search = 0.0
	_trouble = 0.0
	pressure = minf(pressure, 0.4) # else it would give up again before it has gone anywhere
	_closet = null
	_looks = 0
	_stretch[3] = 0.0
	var best := -INF
	for floor_number: int in range(mini(lives_on, building.floor_of(section)), maxi(lives_on, building.floor_of(section)) + 1):
		var ring: Array = Building.HALLS.get(floor_number, [])
		for i in ring.size():
			var hall := Building.place(ring[i])
			var goal := building.width(hall) / 2.0
			if hall == section: # shut in with them: the far end at least
				var from := _known_door(section)
				goal = 120.0 if from > goal else building.width(hall) - 120.0
			if hall == place and building.is_barred(place, x, goal) or hall != place and _route(place, x, hall, goal).is_empty():
				continue
			var far := 0.0 if hall != section else -10.0
			var to := ring.find(Building.short(section))
			far += (4.0 if to < 0 else float(mini(absi(i - to), 4 - absi(i - to)))) + randf() * 0.5
			if hall == place:
				far -= 1.0
			if building.is_bright(hall):
				far -= 5.0
			if far > best:
				best = far
				_goal_in = hall
				_goal = goal
	if best == -INF: # shut in
		_goal_in = place
		_goal = 120.0 if x > building.width(place) / 2.0 else building.width(place) - 120.0
	_floor = building.floor_of(_goal_in)
	_visit = maxf(_visit, calm)
	state = State.OFF


## Where in that hall it last knew the survivor, or the door that they went through.
func _known_door(section: String) -> float:
	var there := _thinks_in()
	if there == section:
		return knows.player.x
	var way := _game.building.way_to(section, there) if there else []
	return way[1] if way else x


func _go_off(delta: float) -> void:
	_play("walk")
	if _move(_goal, _goal_in, GOES, delta) and state == State.OFF:
		_listen(randf_range(2.0, 4.5))


## Not standing in the way any longer, but not gone either.
func _walk_off() -> void:
	_followed = _game.traces.count
	_search = 0.0
	sure = 0.0
	_next_walk()
	if state == State.ROAM and _goal_in == place and absf(_goal - x) < WAY_WIDE * 2.0:
		var wide := _game.building.width(place)
		var to := x + (LEAVES_DOOR if x < wide / 2.0 else -LEAVES_DOOR)
		if not _game.building.is_barred(place, x, to):
			_goal = to


## Whether it may wait around here. Never twice within some minutes.
func _may_wait() -> bool:
	var spot := "%s %d" % [place, roundi(x / BORED_WITHIN)]
	if _waited.has(spot):
		return false
	_waited[spot] = WAITS_AGAIN
	return true


func _turn_to(from: float) -> void:
	if state in [State.ROAM, State.LISTEN, State.SEARCH, State.LEAVE, State.TRACK, State.LURK, State.SLEEP, State.FEED]:
		if state == State.LURK and roused >= 1.0 and _way_on and _door_between(place, _way_on[0]):
			_start_banging(null) # somebody is in there
		elif roused < 1.0:
			_face(from)
			state = State.LISTEN
			_wait = 0.9
		else:
			_hunt()


## Too much noise on the other floor. It comes to look, without knowing exactly where.
func _be_bothered(where: String, at_x: float, loudness: float, sudden: bool) -> void:
	if sudden and loudness >= TRAP and absi(_game.building.floor_of(where) - _game.building.floor_of(place)) == 1 and state != State.HUNT:
		unrest = 1.0
	unrest += maxf(0.0, loudness - ORDINARY) * (UNREST_SUDDEN if sudden else UNREST_STEP)
	if unrest >= WARNS and not _warned:
		_warned = true
		_game.say("Something heard that. Below me." if _game.building.floor_of(where) > _game.building.floor_of(place) else "Something heard that. Above me.")
	if unrest < 1.0:
		return
	unrest = 0.0
	_goes_there(where, at_x)


## One of its own has somebody who stands and talks, and it knows that without a sound. Not when it sleeps, licks its wounds, has
## something in hand or would have to go further than it does by itself.
func is_called_over(where: String, at_x: float) -> void:
	if is_hurt() or is_asleep_time() or calm > 0.0 or not state in [State.ROAM, State.LISTEN, State.GO, State.SEARCH, State.TRACK, State.LURK, State.SPY, State.LEAVE, State.OFF] or state == State.GO and heard_in == where:
		return
	if where != place and absi(_game.building.floor_of(where) - _game.building.floor_of(place)) <= JUMPS:
		_goes_there(where, at_x)


## Somebody hurts one of its cocoons there. It feels that and comes, also out of its sleep, unless it is hurt itself or has somebody.
func feels_cocoon(where: String, at_x: float) -> void:
	if is_hurt() or _beaten or is_stunned() or is_scared() or state in [State.AWAY, State.GRAB, State.FLEE, State.WITHDRAW, State.CHARGE] or state == State.GO and heard_in == where:
		return
	calm = 0.0
	if state == State.SLEEP:
		woken_by = []
		_stirred = 0.0
	_goes_there(where, at_x)


func _goes_there(where: String, at_x: float) -> void:
	if _game.building.chained and _game.building.escape_shut and _game.building.floor_of(where) == 26 and _game.building.floor_of(place) != 26: # the stairs below the chain are as near as it gets
		where = "res://scenes/stairs_25.tscn"
		at_x = 200.0
	_floor = _game.building.floor_of(where)
	_visit = randf_range(VISITS.x, VISITS.y)
	heard_in = where
	heard_x = clampf(at_x + randf_range(-200.0, 200.0), 40.0, _game.building.width(where) - 40.0)
	_come_as_near_as_it_can()
	sure = 1.0
	_trouble = 0.0
	state = State.GO


## Behind a locked gate it cannot get at the noise. Then it comes to the hall next to it, and stands there.
func _come_as_near_as_it_can() -> void:
	var building := _game.building
	if heard_in == place or _route(place, x, heard_in, heard_x):
		return
	var best := INF
	var goal := []
	for short: String in Building.HALLS[_floor]:
		var hall: String = Building.place(short)
		for way: Array in building.ways(hall):
			if way[3] == Building.Way.DOOR or building.floor_of(way[0]) != _floor or not _route(place, x, hall, way[1]):
				continue
			var far: float = (0.0 if way[0] == heard_in else 2000.0) + absf(way[2] - heard_x)
			if far < best:
				best = far
				goal = [hall, way[1]]
	if goal:
		heard_in = goal[0]
		heard_x = clampf(goal[1], 40.0, building.width(goal[0]) - 40.0)


## A light went on somewhere, a lamp or the survivor's own.
func see_light(where: String, at_x: float) -> void:
	if state in [State.AWAY, State.GRAB, State.HUNT, State.STALK, State.HURT, State.OFF, State.LURE, State.SLEEP, State.FEED] or calm > 0.0 or _lured:
		return
	var from := at_x
	var strong := 1.0
	if where != place:
		var way := _game.building.way_to(place, where)
		if way.is_empty() or way[3] != Building.Way.DOOR or absf(way[1] - x) > SEES_UNDER_DOOR:
			return
		from = way[1]
		strong = 0.6
	elif absf(at_x - x) > SEES_SWITCH:
		return
	roused = minf(roused + 0.35 * strong, 1.6)
	heard_in = where
	heard_x = at_x
	sure = maxf(sure, 0.7 * strong)
	_turn_to(from)


func _process(delta: float) -> void:
	_live(delta)
	if _game and _game.level:
		grab.run(delta)
		lash.run(delta)
		_hide_itself(delta)
		screech.show(delta)


## Lights falter around it, the room gets darker and a murk hangs about it, so nobody ever sees it well.
## While it holds on or screeches there is less of that: the survivor needs to see what to do.
func _hide_itself(delta: float) -> void:
	# As a person it leaves the lamps alone. They go out while it turns, and around the others of its kind that show theirs.
	PixelLight.haunted_x = x if is_shown() and turned > GOES_DARK.x else _game.converts.haunts()
	PixelLight.haunted_how = smoothstep(GOES_DARK.x, GOES_DARK.y, turned) if is_shown() and turned > 0.0 else _game.converts.haunts_how()
	var near := smoothstep(620.0, 160.0, gap())
	var shows := state == State.GRAB or screech.is_on() or grab.is_on() or lash.is_on()
	_murk = move_toward(_murk, (0.45 if shows else turned) if is_shown() else 0.0, delta * (5.0 if screech.is_on() else 1.5))
	_darker = move_toward(_darker, 0.2 * near * turned, delta * 0.4)
	_game.screen.obscure(Vector2(x, position.y + 6.0), _murk if is_shown() else 0.0, _darker)
	# Static creeps into the picture shortly before it comes into view, and stays faint while it is there.
	var wanted := 0.0
	if is_here() and is_shown() and turned > 0.0:
		var from_middle := absf(_game.screen.in_picture(Vector2(x, 0.0)).x - 0.5)
		wanted = smoothstep(STATIC_FROM, 0.5, from_middle) * lerpf(STATIC_STAYS, 1.0, smoothstep(0.2, 0.5, from_middle))
	_static = move_toward(_static, wanted, delta * (0.55 if wanted > _static else 0.35))
	_game.screen.disturb(maxf(_static, _game.converts.unrest) * PixelLight.restless)


## It looks like what it is, except while it has a plan that needs a person. These are the plans: to ask for help at the
## door of somebody whose home it knows (see PleaEvent), and to walk up to somebody in a hall like a neighbour.
const RUSES := ["door", "stroll"]
## Following somebody out of their sight, it has the second idea in so many of the cases, never on the first day, never
## before they have met, and not again for so many hours. It walks about like that for part of an hour at most.
const HAS_IDEA := 0.25
const RUSE_RESTS := 18.0
const RUSE_LASTS := 0.7
## As a neighbour it calls out from there, says the same once more, comes this close, and stands there for so long.
const CALLS_FROM := 440.0
const CALLS_AGAIN := 3.6
const COMES_UP_TO := 130.0
const STANDS_BEFORE_THEM := 1.8
## Called itself, it stands still for so long and says it after that. It does so twice.
const STANDS_GREETED := 2.2
const SAYS_IN := 0.8
const GREETS := 2
const NEIGHBOUR := ["Hello? Is that you? I live here too.", "Wait. Please wait. I thought I was alone.", "There you are. I have been looking for you."]
## What it can do without showing itself.
const POSES := [State.ROAM, State.LISTEN, State.GO, State.SEARCH, State.LEAVE, State.WATCH, State.LURE, State.OFF, State.OPEN, State.UNPLUG, State.KNOCK, State.STALK, State.TRACK]
## While it turns the face can be seen first, and between these two the dark closes round it.
const GOES_DARK := Vector2(0.12, 0.85)
## This hurt it cannot hold on to that any more.
const TOO_HURT := 0.3
## 0 is a person, 1 is what it is. In between it stands there and turns.
var turned := 1.0
## The career of the resident it looks like.
var looks_like := ""
## The plan it has, or "". Hours since the first day until which it lasts, and before which it has no other.
var ruse := ""
var ruse_until := 0.0
var ruse_from := 0.0
var _had_idea := false
var _smiles := 0.0
var _calls := ""
var _called := 0
var _call_in := 0.0
var _stood := 0.0
var _guise := Guise.new()
## What one can call out to while it looks like somebody, how long it stands still for that, and how often it did.
var neighbour := Neighbour.new(self)
var _greeted := 0
var _greets := 0.0


func looks_human() -> bool:
	return turned <= 0.0


func is_turning() -> bool:
	return turned > 0.0 and turned < 1.0


## Makes it a person for that plan. Only where nobody sees it happen.
func begin_ruse(plan: String) -> bool:
	if is_shown() or state == State.AWAY or not _is_well_enough():
		return false
	ruse = plan
	ruse_until = _game.traces.now() + RUSE_LASTS
	ruse_from = _game.traces.now() + RUSE_RESTS
	turned = 0.0
	_calls = NEIGHBOUR.pick_random()
	_called = 0
	_greeted = 0
	_greets = 0.0
	_stood = 0.0
	_unseen = 0.0
	_take_looks()
	return true


func _is_well_enough() -> bool:
	return _hole.is_empty() and fury <= 0.0 and not is_hurt() and wounds < wounds_bears * TOO_HURT and not Building.is_duct(place) and not _level().low


func _can_pose() -> bool:
	return ruse != "" and (state in POSES or _smiles > 0.0) and not _hurries and _is_well_enough()


func _turn(delta: float) -> void:
	if state == State.AWAY:
		return
	if turned < 1.0 and is_shown() and not _level().low and (is_turning() or not _can_pose()):
		if turned <= 0.0:
			_time = 0.0
			_game.sounds.play_from(place, "tears_%d" % randi_range(0, 2), _game, x, 1.0)
		var before := turned
		turned = minf(1.0, turned + delta / Guise.TURNS)
		for part: Array in [[0.25, "squelch_0"], [0.5, "bones"], [0.75, "squelch_1"]]:
			if before < part[0] and turned >= part[0]:
				_game.sounds.play_from(place, part[1], _game, x, 0.8)
	elif turned < 1.0 and (is_turning() or not _can_pose() or not is_shown() and state != State.KNOCK and _game.traces.now() > ruse_until): # nobody is there to see it, or it lies in a duct
		turned = 1.0
	if turned >= 1.0:
		ruse = ""
		_smiles = 0.0


## Now and then, on the way to somebody who does not see it, it takes another way of coming.
func _think_of_ruse() -> void:
	if not state in [State.GO, State.STALK, State.TRACK]:
		_had_idea = false
		return
	if _had_idea or ruse != "" or is_shown():
		return
	_had_idea = true
	if _game.clock.day < 2 or met == 0 or _game.traces.now() < ruse_from or _after_men or _angry_at_men > 0.0 or is_angry():
		return
	if randf() < HAS_IDEA * Cast.of("father", "tricks") * pow(GETS_USED, learned.get("stroll", 0.0)):
		begin_ruse("stroll")


## As a neighbour, in plain view. It says something, and then the same again. Close to them, or when they run, it is over.
func _come_up_to(delta: float) -> void:
	var survivor := _game.survivor
	var plain := _has_them()
	_unseen = 0.0 if plain or _to_them() > BREATH_CARRIES else _unseen + delta # first it has to get there
	if _unseen > LOSES_THEM:
		_lose_sight()
		return
	if senses.has("player"):
		heard_x = survivor.world_x
		heard_in = place
	sure = maxf(sure, 0.6)
	roused = maxf(roused, 0.6)
	_call_in -= delta
	if _called < 2 and _to_them() < CALLS_FROM and _call_in <= 0.0:
		_called += 1
		_call_in = CALLS_AGAIN
		_game.speech.say_as(_calls, self, looks_like)
		_game.hint_from(place, x, 0.5)
	var far := absf(heard_x - x)
	var runs := plain and survivor.state == Survivor.State.RUN and survivor.velocity * survivor.facing * (survivor.world_x - x) > 0.0
	_greets -= delta
	if _greets > 0.0 and not runs:
		_play("idle")
		_face(heard_x)
	elif far > COMES_UP_TO:
		_play("walk")
		_move(heard_x, place, ROAMS, delta)
	else:
		_play("idle")
		_face(heard_x)
		_stood += delta
	if _stood > STANDS_BEFORE_THEM or runs and _to_them() < CALLS_FROM:
		_learn("stroll")
		_dare = 1.0
		roused = 1.6
		state = State.HUNT


## Somebody says "Hey" to it. It stands and turns like a neighbour would, and what it says then is what it always says.
func is_greeted() -> void:
	_greeted += 1
	if _greeted <= GREETS:
		_greets = STANDS_GREETED
		_called = mini(_called, 1)
		_call_in = SAYS_IN


func _stand_and_turn(delta: float) -> void:
	_time += delta
	_screams = maxf(0.0, _screams - delta) # whoever let it in has had that moment already
	_play("idle")
	_mind_wounds(delta)
	var hole := _hole # it goes in there afterwards
	_hole = {}
	_show()
	_hole = hole


## Somebody who lived here, and whom nobody has seen walk about yet: not the survivor, and none of its own.
func _take_looks() -> void:
	var others := Careers.ORDER.filter(func(career: String) -> bool: return career != Careers.chosen and career != looks_like and not career in _game.converts.used)
	if others:
		looks_like = others.pick_random()


func _live(delta: float) -> void:
	for sound: Array in sounds:
		sound[3] += delta
	sounds = sounds.filter(func(sound: Array) -> bool: return sound[3] < 3.0)
	if _game == null or _game.level == null:
		return
	if state == State.AWAY:
		visible = false
		_skin.visible = false
		if gone_until > 0.0:
			if _game.traces.now() >= gone_until:
				_come_up()
		elif comes:
			_away -= delta
			if _away <= 0.0:
				settle()
		return
	progress.mind(delta)
	_think_of_ruse()
	_turn(delta)
	if _smiles > 0.0: # they have opened, and look at each other
		_smiles -= delta
		_time += delta
		_play("idle")
		_face(_game.survivor.world_x)
		_show()
		return
	if is_turning() and is_shown(): # it does nothing else until all of it is out
		_stand_and_turn(delta)
		return
	if _climb(delta) or hunt.shaft.do(delta):
		return
	if _hole:
		_squeeze(delta)
		_mind_wounds(delta)
		_show()
		return
	if stays > 0.0: # in the doorway
		stays -= delta
		if stays <= 0.0:
			passing = null
		_mind_wounds(delta)
		_show()
		return
	_time += delta
	_use_senses(delta)
	_shots_felt = maxf(0.0, _shots_felt - delta / 60.0)
	_mind_noise(delta)
	_with_men = _with_men + delta if _angry_at_men > 0.0 else maxf(0.0, _with_men - delta)
	roused = maxf(0.0, roused - temper.calms * delta)
	sure = maxf(0.0, sure - delta / temper.forgets_in)
	unrest = maxf(0.0, unrest - UNREST_FADES * delta)
	if unrest == 0.0:
		_warned = false
	if not state in [State.DRAG, State.FEED]: # it stays until that is done
		_visit -= delta
	_just_home -= delta
	_way_old += delta
	if state != State.LEAVE:
		_hurries = false
	_suffer(delta)
	_cool(delta)
	if _after_men and state in [State.LISTEN, State.SEARCH, State.ROAM, State.GO, State.LEAVE, State.OFF]: # a door or a lamp was in the way
		_men_tries += 1
		if _men_tries <= MEN_TRIES and _spot:
			_go_and_look(_spot)
		else:
			_after_men = false
			_ambushes = false
	if state != State.LURK:
		_stand_in_gap("")
	if state != State.SPY and _looks_out:
		_leave_grille()
	_talk(delta)
	_mind_meeting(delta)
	_mind_nest(delta)
	_mind_food(delta)
	_mind_vents()
	_mind_chase(delta)
	_mind_work(delta)
	_mind_men(delta)
	_mind_line(delta)
	_mind_wounds(delta)
	_mind_dead(delta)
	_mind_bodies(delta)
	calls.mind(delta)
	sabotage.mind(delta)
	generators.mind(delta)
	hunt.mind(delta)
	revenge.mind(delta)
	nosy.mind(delta)
	_mind_fright(delta)
	_feel_pressure(delta)
	_in_duct = _in_duct + delta if Building.is_duct(place) else 0.0
	if _in_duct > DUCT_LONGEST and not state in [State.CRAWL, State.GRAB, State.HURT, State.HUNT, State.PURSUE, State.WITHDRAW, State.WRECK, State.SLIPS] and not (_after_men and state in [State.LURE, State.SPY]):
		_in_duct = 0.0
		_leave_duct()
	if state in [State.HUNT, State.STALK, State.SEARCH, State.BANG]:
		_trouble += delta
	_is_sure_of_them = false
	if not state in [State.GRAB, State.HURT, State.KNOCK, State.WARN, State.FLEE, State.CHARGE, State.LASH] and (state != State.LAY or _laying == "convert") and _grace <= 0.0:
		_feel(delta)
		_smell_them(delta)
	if screech.mind(delta, _is_sure_of_them):
		_show()
		return
	if _looks_over > 0.0 and state in [State.ROAM, State.GO, State.LURE, State.TRACK, State.LEAVE, State.LISTEN, State.SEARCH]:
		_looks_over -= delta
		_play("idle")
		_face(_looks_over_x)
		_show()
		return
	match state:
		State.ROAM: _roam(delta)
		State.LISTEN: _stand(delta)
		State.GO: _go(delta)
		State.SEARCH: _look_around(delta)
		State.HUNT:
			if _screams > 0.0:
				_play("scream")
				_face(heard_x)
				_show()
				return
			_play("walk")
			if roused <= 0.0 and sure <= 0.0:
				_lose_sight()
			elif _chase <= 0.0 and heard_in != place and _door_between(place, heard_in) == "" or heard_in == place and absf(heard_x - x) > KEEPS * 1.6 and _chase <= 0.0:
				_dare = 0.4 # they got away from it, so it goes back to following
				state = State.STALK
			elif heard_in == place and _has_them() and lash.may(_game.survivor, _game.survivor.world_x):
				lash.begin(_game.survivor.world_x)
			elif _may_charge():
				_begin_charge()
			elif _move(heard_x, heard_in, RUNS * (FASTER if has_ability("speed") else 1.0), delta) and state == State.HUNT:
				_lose_sight()
		State.BANG: _bang(delta)
		State.GRAB: _hold(delta)
		State.PURSUE: _pursue(delta)
		State.KNOCK:
			_play("door" if _at_door else "walk")
			if not _at_door and _move(_knocks_at, _knocks_in, ROAMS, delta) and state == State.KNOCK:
				_at_door = place == _knocks_in
				if not _at_door: # no way there
					_walk_off()
		State.HURT:
			_play("stun" if _stunned or _blinded else "flinch")
			_wait -= delta
			if _wait <= 0.0:
				_stunned = false
				if _angry_at_men > 0.0:
					state = State.PURSUE
				elif _blinded and not has_learned("flashlight") and is_here():
					_begin_watching()
				elif sure > 0.0:
					_hunt()
				else:
					_next_walk()
		State.UNPLUG: _unplug(delta)
		State.BLIND: _tear_down(delta)
		State.TRACK: _track(delta)
		State.STALK: _stalk(delta)
		State.LURK: _wait_outside(delta)
		State.OPEN: _open_closet(delta)
		State.OFF: _go_off(delta)
		State.LURE: _follow_lure(delta)
		State.WATCH: _watch(delta)
		State.CRAWL: _crawl_home(delta)
		State.SPY: _spy(delta)
		State.DRAG: _drag(delta)
		State.SLEEP: _sleep(delta)
		State.FEED: _feed(delta)
		State.WARN: _warn(delta)
		State.FLEE: _flee(delta)
		State.CHARGE: _charge(delta)
		State.LASH: _play("scream" if lash.is_screaming() else "idle") # see Lash.run
		State.WITHDRAW: _withdraw(delta)
		State.LAY: _lay(delta)
		State.CALL: calls.do(delta)
		State.WRECK: (sabotage if sabotage.is_on else generators).do(delta)
		State.VISIT: calls.visit.do(delta)
		State.WAITS_IN: calls.radio.do(delta)
		State.SLIPS: hunt.do(delta)
		State.LEAVE:
			_play("dash" if _hurries else "walk")
			if _move(500.0, starts(), RUNS * FLEES if _hurries else GOES, delta):
				_hurries = false
				_trouble = 0.0
				_floor = _game.building.floor_of(place)
				if _floor != lives_on and not _shut_in:
					mood.feel("trapped")
				_shut_in = _floor != lives_on
				if _shut_in:
					_tries_vents()
				_just_home = 0.0 if _shut_in else randf_range(60.0, 140.0)
				_visit = TRIES_AGAIN if _shut_in else VISITS.y
				_next_walk()
	_show()


## Whoever it had in front of it does not get rid of it by going through a door: it knows which one they took.
func _mind_chase(delta: float) -> void:
	var hunts := state in [State.HUNT, State.STALK, State.WATCH]
	_chase = maxf(0.0, _chase - delta)
	_screams = maxf(0.0, _screams - delta)
	if hunts and is_here() and _has_them() and _game.survivor.state == Survivor.State.RUN and _game.survivor.velocity * _game.survivor.facing * (_game.survivor.world_x - x) > 0.0:
		mood.move(Vector2(0.0, Mood.FLED * delta))
	_scream_rests = maxf(0.0, _scream_rests - delta)
	if state == State.HUNT and is_here() and _has_them() and _to_them() < _keeps() and not _game.survivor.is_hidden():
		_chase = maxf(_chase, lerpf(CHASES.x, CHASES.y, boldness()))
	if _game.is_between_places():
		return
	var here := _game.level.scene_file_path
	if here != _saw_them[0] and _saw_them[0] == place and hunts and absf(_saw_them[1] - x) < SEES_SWITCH and sure > 0.0 and _has_them(JUST_NOW):
		heard_in = here if _game.building.knows(here) else place
		heard_x = _game.survivor.world_x if _game.building.knows(here) else _saw_them[1] # the door they came out of
		_know(heard_in, heard_x, 1.0 if heard_x < _game.building.width(heard_in) / 2.0 else -1.0)
		sure = 1.0
		roused = 1.6
		if state == State.WATCH:
			state = State.STALK
		if _chase > 0.0:
			state = State.HUNT
	_saw_them = [here, _game.survivor.world_x] # to know which door it was, should it have them in sight then


## Sweat, blood and somebody unwashed hang in the air. Not every breath finds them.
func _smell_them(delta: float) -> void:
	_to_sniff -= delta
	if _to_sniff > 0.0 or not is_here() or _game.is_between_places():
		return
	_to_sniff = SNIFFS_AIR
	if state in [State.HUNT, State.WATCH, State.SLEEP, State.LURE, State.UNPLUG, State.BANG] or calm > 0.0:
		return
	if randf() > smells_them(gap()):
		return
	roused = minf(roused + 0.35, 1.6)
	if _has_them(JUST_NOW): # it knows better than that
		return
	heard_in = place
	heard_x = clampf(_game.survivor.world_x + randf_range(-0.25, 0.25) * gap(), 40.0, _game.building.width(place) - 40.0)
	sure = maxf(sure, 0.6)
	_sensed_ago = 0.0
	senses.notice("player", place, heard_x, "smelled")
	_turn_to(heard_x)


## How likely one breath is to find them from so far.
func smells_them(far: float) -> float:
	var traces := _game.traces
	var strong := 0.35 + 0.35 * traces.heat
	if traces.is_washed():
		strong *= 0.25
	var survivor := _game.survivor
	if survivor.is_hidden() or survivor.holding_breath and absf(survivor.velocity) < 6.0: # still, there is little in the air
		strong *= STILL
	if _game.body.is_bleeding():
		strong += 0.55
	return clampf(strong * (1.3 if hunger.is_hungry() else 1.0) * (1.5 if has_ability("keen") else 1.0) * (1.0 - far / Cast.of("father", "scent")), 0.0, SCENT_SURE) * (UNDER_DOOR if is_here() and not senses.is_open(survivor.world_x) else 1.0)


## Something that it does not forgive.
func _annoy(what: String) -> void:
	mood.feel(what)
	if anger >= 1.0 and fury <= 0.0 and _game.level:
		anger = 0.4
		_get_furious(heard_in, heard_x)


func is_angry() -> bool:
	return revenge.is_on() or fury > 0.0 or anger >= ANGRY


func _scream() -> void:
	if _scream_rests > 0.0:
		return
	_scream_rests = SCREAMS_AGAIN
	_screams = SCREAMS
	screech.cry()


## A bottle breaks on it.
func be_struck() -> void:
	if state in [State.AWAY, State.GRAB]:
		return
	var lasts := maxf(STRUCK_LEAST, STRUCK - 0.4 * learned.get("bottles", 0.0))
	_learn("bottles")
	heard_x = _game.survivor.world_x # it came from there
	heard_in = place
	sure = 1.0
	roused = 1.6
	calm = 0.0
	_lured = false
	_blinded = false
	_annoy("bottle")
	state = State.HURT
	_wait = lasts
	_time = 0.0
	_game.say("Right in its face. Go.")


## Seconds that it goes on after the soldiers, and what a burst and a flashbang do to it.
const PURSUES := 75.0
const SHOT_STOPS := 0.32
## How often a burst makes it stagger, how much sooner each bullet brings it round when it is dazed, and how often each one
## makes it break off once it is half gone: into a vent, to come at them again from somewhere else after so many seconds.
const STAGGERS := 0.22
const WAKES_IT := 0.25
const BREAKS_OFF := 0.16
const BREAKS_OFF_FOR := Vector2(7.0, 16.0)
const SHOT_PUSHES := 7.0
## A bullet of the survivor stops it for longer, and so many within a minute send it off for so many seconds.
const SHOT_HURTS := 0.7
const SHOTS_ENOUGH := 4.0
const SHOT_AWAY := 120.0
## The same while it avenges one of its own. And so much of that is forgiven, since it forgets one each minute.
const SHOTS_ENOUGH_IN_RAGE := 6.0
const SHOT_AWAY_IN_RAGE := 60.0
const SHOTS_COUNT := 0.5
var _scared := 0.0
var _shots_felt := 0.0
## After so long it breaks off, at a run, to come at them from somewhere else.
const MEN_ENOUGH := 150.0
var _angry_at_men := 0.0
## After being driven off it leaves the soldiers alone until then.
var _leaves_men_until := 0.0
## Where and when it last heard them, and whether that is news.
var _men_in := ""
var _men_x := 0.0
var _men_at := -INF
var _men_moved := false
## What it is able to do by now, by name. It grows with every body it eats.
var abilities := {}
## How often something kept it from getting there.
var _men_tries := 0
const MEN_TRIES := 4
## Loud noises it has not looked into yet: [place, x, when]. And for how many hours it still means to.
const REMEMBERS_NOISE := 1.5
var _owes_look := []
## The places it still wants to look from, whether it has seen somebody and stalks them, and since when it does not see them.
var _look_from := []
var _tracks := false
var _stalks_until := 0.0
var _unseen_for := 0.0
var _mind_in := MAKES_UP_MIND
## The grille it looks through, see _spot_above, until when (in hours), and what it does there.
var _spot := []
var _spy_until := 0.0
var _spies := 0.0
var _eyes_on := 0.0
## It waits in the tin for the survivor now.
var _ambushes := false
var _looks_out: HiddenFace
var _with_men := 0.0
## Soldiers it has killed and still means to take home: [place, x, until when, in hours]. It forgets them after so long, and
## one who is still this near is not left behind.
var _takes_home := []
var _way_home_in := 0.0 # until it looks for a way to him again, which is a lot of work for the computer
const LOOKS_FOR_DEAD := 0.5 # seconds
const WANTS_DEAD := 12.0
const STILL_THERE := 1100.0
## What it puts out before it goes for them, see _light_of_theirs, and how near one of them must be to see it do that.
var _cuts := []
var _blow_in := 0.0
const UNSEEN_FROM := 420.0
## It leaves at a run.
var _hurries := false
var _stunned := false
## On its way to where it heard the soldiers.
var _after_men := false


func has_ability(what: String) -> bool:
	return abilities.has(what)


## Bullets never kill it. Now and then they make it flinch and push it back a little, and mostly it just keeps coming. It
## forgets the survivor and goes for whoever fired. `part`: how much of what it bears that was, for a gun that has its own
## measure (see part_of). `scares`: how much a bullet of the survivor counts, see SHOTS_ENOUGH.
func be_shot(from_x := INF, by_men := true, bullets := 1, part := 0.0, scares := 1.0) -> void:
	if state in [State.AWAY, State.GRAB]:
		return
	var staggers: bool = not by_men or randf() < Cast.of("father", "staggers") * (0.4 if has_ability("shield") else 1.0) * (0.3 if state == State.CHARGE else 1.0)
	if from_x < INF and staggers and not is_charging():
		var level := _level()
		var to := clampf(x + signf(x - from_x) * SHOT_PUSHES, level.walk_from, level.walk_to)
		if not _game.building.is_barred(place, x, to):
			x = to
		_face(from_x)
	_shot_by_men = by_men
	if place == nest:
		_hit_in_hive = _game.traces.now()
	if not by_men:
		_be_shot_by_survivor(part, scares)
		return
	if _be_wounded(part * wounds_bears if part > 0.0 else SHOT_OF_MEN * bullets, part > 0.0):
		return
	if hunt.respects() and state in [State.FLEE, State.WITHDRAW]:
		return
	if hunt.respects(): # these again. It has not forgotten the last time, and gets off their floor
		_run_for_vent(true)
		if state == State.FLEE:
			hunt.off_floor = _game.building.floor_of(place)
			_visit = 0.0
			return
		hunt.respects_until = -INF # no way out
	_angry_at_men = PURSUES
	if from_x < INF: # muzzle flash
		senses.notice(MEN, place, from_x, "saw")
	_cuts = ["done"]
	if is_stunned():
		_wait -= WAKES_IT * bullets
	elif staggers:
		_drop_all()
		_wait = SHOT_STOPS
	elif not state in [State.PURSUE, State.HURT, State.CHARGE, State.LASH]:
		_drop_all()
		state = State.PURSUE
	if not _broke_off and not is_stunned() and (_with_men > MEN_ENOUGH or wounds > wounds_bears * 0.5 and randf() < Cast.of("father", "breaks_off") * (part * wounds_bears if part > 0.0 else float(bullets))):
		_broke_off = true
		_with_men = 0.0
		_run_for_vent(true)


## Nothing kills it. It knows who that was, and comes for them. After a few hits it has had enough and runs, and it does not forget.
func _be_shot_by_survivor(part := 0.0, scares := 1.0) -> void:
	_shots_felt += scares
	if _be_wounded(part * wounds_bears if part > 0.0 else SHOT_OF_PISTOL, part > 0.0) or is_scared(): # it runs already
		return
	_drop_all()
	_stunned = false
	_blinded = false
	_wait = SHOT_HURTS
	_annoy("bottle")
	heard_x = _game.survivor.world_x # the flash and the bang tell it
	heard_in = _game.level.scene_file_path
	senses.notice("player", heard_in, heard_x)
	_sensed_ago = 0.0
	sure = 1.0
	roused = 1.6
	calm = 0.0
	if _shots_felt >= (SHOTS_ENOUGH_IN_RAGE if revenge.is_on() else SHOTS_ENOUGH) - SHOTS_COUNT:
		_be_scared_off()


## It drops everything and runs, and until that is over it neither goes for the survivor nor listens to them. While it is out for one
## of its own that is short, and then it comes again, see ItsRevenge.
func _be_scared_off() -> void:
	_shots_felt = 0.0
	mood.feel("blinded")
	_cry(true)
	_game.converts.come_to(place, x)
	_give_up_men()
	_after = 0.0
	_chase = 0.0
	fury = 0.0
	_scared = SHOT_AWAY_IN_RAGE if revenge.is_on() else SHOT_AWAY
	calm = _scared
	_leaves_men_until = maxf(_leaves_men_until, _game.traces.now() + _scared / _game.clock.seconds_per_hour)
	_game.say("It runs. It will be back." if not revenge.is_on() else "It runs. Not for long, not after that.")


func is_scared() -> bool:
	return _scared > 0.0


func _mind_fright(delta: float) -> void:
	if _scared <= 0.0:
		return
	_scared = maxf(0.0, _scared - delta)
	calm = maxf(calm, _scared)
	sure = 0.0
	roused = minf(roused, 0.5)


## Current, not somebody: it knows of nobody to blame. While it is after someone it runs on.
func be_shocked(bullets: float) -> void:
	if state in [State.AWAY, State.GRAB] or _be_wounded(bullets):
		return
	pain = 1.0
	if state in [State.ROAM, State.GO, State.SEARCH, State.LEAVE, State.LISTEN]:
		_stunned = false
		_blinded = false
		state = State.HURT
		_wait = FLINCHES
		_time = 0.0


## Flashbangs stop working: each takes so much less of its time, and in the end it does not even blink. That goes for bangs alone,
## it never gets used to violet light.
const USED_TO_BANGS := 6.0


func be_banged(seconds: float) -> void:
	var knows: float = learned.get("flashbang", 0.0)
	if state in [State.AWAY, State.GRAB, State.FLEE, State.WITHDRAW]:
		return
	learned["flashbang"] = knows + 1.0
	if knows < USED_TO_BANGS:
		be_flashed(seconds * (1.0 - knows / USED_TO_BANGS))
	if is_here() and is_looked_at() and knows >= USED_TO_BANGS / 2.0:
		_game.say("It doesn't even blink any more." if knows >= USED_TO_BANGS else "That one hardly held it. It is getting used to them.")


## White light and a bang right in front of it: for `seconds` it neither sees nor hears.
func be_flashed(seconds: float) -> void:
	if state in [State.AWAY, State.GRAB, State.FLEE, State.WITHDRAW]:
		return
	_drop_all()
	_stunned = true
	_wait = seconds * (HARDENED if has_ability("hardened") else 1.0)
	_angry_at_men = PURSUES
	_was_stunned = true
	_cry(false)


## Too much light and too many bullets: it is gone for a good while.
func be_driven_off() -> void:
	if state in [State.AWAY, State.GRAB]:
		return
	sabotage.feels_light()
	generators.feels_light()
	_give_up_men()
	calm = DRIVEN_OFF
	_leaves_men_until = _game.traces.now() + LEAVES_MEN


## One of them is dead. It never turns its back on another one who is still near, awake or not. After that it takes the
## dead home, before anything else.
func has_killed(who: Soldier = null) -> void:
	if who and senses.since(who.id_of()) == INF: # somebody died, and it was not there
		return
	sabotage.has_killed()
	if who is Folk:
		hunt.has_killed(who)
	if _game.squad.fallen:
		var dead: Dictionary = _game.squad.fallen[-1]
		_takes_home.append([dead.place, dead.x, _game.traces.now() + WANTS_DEAD])
	if _beaten or state in [State.AWAY, State.GRAB, State.FLEE, State.WITHDRAW]:
		return
	var other := _quarry() if not who is Folk or who.can_shoot() or hunt.is_short() else {} # one is enough, if that is all it needs
	if other and other.place == place and absf(other.x - x) < STILL_THERE:
		_angry_at_men = PURSUES
		if not state in [State.PURSUE, State.CHARGE, State.HURT]:
			state = State.PURSUE
		return
	_drop_all()
	_stunned = false
	_angry_at_men = 0.0
	state = State.LISTEN
	_wait = 1.5
	_leaves_men_until = _game.traces.now() + LEAVES_MEN


## A dead soldier goes to its nest: one after the other, as soon as nobody is left to fight.
func _mind_dead(delta: float) -> void:
	_way_home_in -= delta
	if _takes_home.is_empty() or _angry_at_men > 0.0 or _after > 0.0 or is_hurt() or not state in [State.ROAM, State.LISTEN, State.SEARCH, State.GO, State.TRACK, State.LEAVE, State.OFF, State.SPY, State.LURK]:
		return
	var dead: Array = _takes_home[0]
	if dead[0] != place:
		if _way_home_in > 0.0:
			return
		_way_home_in = LOOKS_FOR_DEAD
	var one := _game.carrion.near(dead[0], dead[1], 160.0)
	if one and one.is_food() and one.place != nest and not is_shut_out(one.place) and (one.place == place or not _route(place, x, one.place, one.x).is_empty()):
		if one.place == place and absf(one.x - x) < 60.0:
			_takes_home.pop_front()
			_after_men = false
			_start_dragging(one)
		elif not (state == State.ROAM and _goal_in == one.place and absf(_goal - one.x) < 30.0):
			_after_men = false
			calm = 0.0
			state = State.ROAM
			_go_smelling(one.place, one.x)
	elif one or _game.traces.now() > dead[2]: # somebody else has him, or there is no way
		_takes_home.pop_front()


## Off, as fast as it can.
func _give_up_men() -> void:
	_drop_all()
	_stunned = false
	_angry_at_men = 0.0
	calm = 90.0
	_hurries = true
	state = State.LEAVE


func is_stunned() -> bool:
	return _stunned and state == State.HURT


## It has hold of a soldier, for as long as the other one needs.
func hold_somebody(seconds: float) -> void:
	_drop_all()
	_wait = seconds


## It does not let go before that. People have a clock of their own, which falls behind this one when the pictures come slowly.
func keep_hold(seconds: float) -> void:
	if state == State.HURT:
		_wait = maxf(_wait, seconds)


func _drop_all() -> void:
	if _hole:
		_let_go()
	if _dragged:
		_dragged = null
	sure = 0.0
	roused = 0.0
	calm = 0.0
	_lured = false
	_blinded = false
	state = State.HURT
	_time = 0.0


## Seconds that it stands over somebody who lies there before it is too late for him.
const OVER_HIM := 3.5
var _wait_over := OVER_HIM


## Seconds that it goes on believing that it gets there, or that it doesn't, before it looks for the way again. That is far too much work for every
## frame.
const SURE_OF_WAY := 0.5
var _believed := []
var _believes_for := 0.0
var _is_way_there := false


func _gets_to_them(them: Dictionary, delta: float) -> bool:
	if them.place == place:
		return true
	_believes_for -= delta
	var asked := [place, them.place]
	if _believes_for <= 0.0 or _believed != asked:
		_believed = asked
		_believes_for = SURE_OF_WAY
		_is_way_there = not _route(place, x, them.place, them.x).is_empty()
	return _is_way_there


## After the soldiers: to where it last knew one of them, and when nobody is there it looks around.
func _pursue(delta: float) -> void:
	_play("walk")
	_angry_at_men -= delta
	if _cuts_light(delta):
		return
	var them := _quarry()
	if them.is_empty() or _angry_at_men <= 0.0 or not _gets_to_them(them, delta):
		if _angry_at_men > 0.0 and _seeks(delta):
			return
		_angry_at_men = 0.0
		_seeks_for = -1.0
		_stretch[3] = 0.0
		_next_walk()
		return
	_seeks_for = -1.0
	var man: Soldier = them.man
	if them.place == place and absf(them.x - x) < 40.0:
		if man == null or man.place != place or absf(man.x - x) > MEN_BREATHE: # nobody there any more
			_lost_men_at = [place, x]
			senses.lose(them.who)
			return
		if man.does == Soldier.Does.SLEEPS: # in their bed: it bends over them, see Alife._mind_grip
			_move(man.x, place, GOES, delta)
			return
		if not man.is_awake(): # nobody stands any more
			_wait_over -= delta
			_face(man.x)
			_play("sniff")
			if _wait_over <= 0.0:
				_game.squad.finish(man)
			return
	_wait_over = Lash.OVER_THEM if man and is_same(lash.finishes, man) else OVER_HIM
	var far := absf(them.x - x)
	var runs: bool = man is Folk and man.is_running() and not man.can_shoot() and signf(man.x - x) == signf(man.facing)
	if man and not them.down and them.place == place and senses.since(them.who) < JUST_NOW and lash.may(man, man.x):
		lash.begin(man.x)
		return
	if not them.down and them.place == place and senses.since(them.who) < JUST_NOW and (_charge_rests <= 0.0 or runs and _charge_rests < AT_RUNNERS) and far > (CHARGES_FROM.x if not runs else FROM_RUNNER) and far < CHARGES_FROM.y and _is_run_free(them.x):
		_begin_charge(them.x)
		if runs:
			_winds = WINDS_AT_RUNNER
		_charge_rests = randf_range(CHARGES_AT_MEN.x, CHARGES_AT_MEN.y) * (0.6 if has_ability("charge") else 1.0)
		return
	_move(them.x, them.place, RUNS, delta)


## Whom it goes for already. Somebody else has to be so much better, in pixels, or it would turn to and fro between two of them.
const STAYS_AFTER := 1500.0
var _after_whom := ""


## The one of them that it goes for: {who, man, place, x, down}, or {}. It goes by where it saw, heard or smelled them last. Those
## in the same place come before the others, fresh news before old, and those who lie there last.
func _quarry() -> Dictionary:
	var best := {}
	var least := INF
	var all := {MEN: null}
	for one: Soldier in _game.alife.everybody():
		if one.is_out() and not hunt.spares(one):
			all[one.id_of()] = one
	for who: String in all:
		var known := senses.last_known(who)
		if known.is_empty() or _game.traces.now() - known.at > FORGETS_MEN:
			continue
		var man: Soldier = all[who]
		var ago := senses.since(who)
		var down := man != null and not man.is_awake() and man.does != Soldier.Does.SLEEPS and ago < JUST_NOW
		var far := (absf(known.x - x) if known.place == place else 10000.0) + minf(ago, 200.0) * 40.0 + (30000.0 if down else 0.0) + (400.0 if man == null else 0.0) - (STAYS_AFTER if who == _after_whom else 0.0) - (ItsRevenge.FIRST if revenge.wants(who) else 0.0)
		if far < least:
			least = far
			best = {who = who, man = man, place = known.place, x = known.x, down = down}
	_after_whom = best.get("who", "")
	return best


## Seconds it looks for them where it lost them, and how far around that. After that it gives them up.
const SEEKS := 22.0
const SEEKS_AROUND := 420.0
var _seeks_for := -1.0
var _seeks_to := 0.0
var _lost_men_at := []


## They were here. Up and down it goes, sniffs, and listens. True while it still looks.
func _seeks(delta: float) -> bool:
	if _seeks_for < 0.0:
		_seeks_for = SEEKS
		_seeks_to = x
		_sniffs_men = 0.0
	_seeks_for -= delta
	if _seeks_for <= 0.0:
		return false
	if absf(_seeks_to - x) < 8.0:
		if fmod(_seeks_for, 3.0) > 1.4:
			_play("sniff")
			return true
		var around: float = _lost_men_at[1] if _lost_men_at and _lost_men_at[0] == place else x
		var to := clampf(around + randf_range(0.4, 1.0) * SEEKS_AROUND * (1.0 if randf() < 0.5 else -1.0), _level().walk_from, _level().walk_to)
		if not _game.building.is_barred(place, x, to):
			_seeks_to = to
	_move(_seeks_to, place, GOES, delta)
	return state == State.PURSUE


## Touch, breath and movement right next to it. Standing still without breathing gives nothing away.
func _feel(delta: float) -> void:
	var survivor := _game.survivor
	if not is_here() or _game.is_between_places() or is_scared():
		_touching = 0.0
		return
	var far := gap()
	var silent := survivor.holding_breath
	var moving := absf(survivor.velocity) > 6.0
	var hidden := survivor.is_hidden()
	if _game.cover and _game.cover.hides():
		_touching = 0.0
		_since_seen += delta
		if _since_seen < 1.2 and state == State.HUNT and far < 40.0: # it saw them go down there
			_grab()
		elif _game.cover.is_found(far, state in [State.SEARCH, State.TRACK, State.HUNT, State.STALK]):
			_notice(survivor.world_x, 1.6)
			_dare = 1.0
			if far < 60.0:
				_grab()
		return
	var open := senses.is_open(survivor.world_x)
	if far < TOUCHES and open and not hidden and not (silent and not moving and state != State.HUNT and _still > STOOD): # whatever it walks into it feels
		_touching += delta
		if _touching > (0.05 if state == State.HUNT else 0.25):
			_grab()
			return
	else:
		_touching = maxf(0.0, _touching - delta)
	var gasps := HEARS_GASPING_HIDDEN if hidden else HEARS_GASPING
	if not silent and far < (gasps if survivor.winded else HEARS_BREATH) * (1.0 if open else UNDER_DOOR):
		_notice(survivor.world_x, delta * (0.7 if hidden else 1.0))
		if hidden and roused >= 1.0 and far < 44.0:
			_grab()
			return
	var clear := _clear_of_them()
	if not survivor.is_hiding():
		_since_seen = 0.0 if clear > 0.0 and _game.exposure() > PLAIN_FROM else _since_seen + delta
		_saw_in = false
	elif _since_seen < 0.5:
		_saw_in = true
	if clear > 0.0:
		_notice(survivor.world_x, delta * (1.6 if moving else 0.8) * clear)
		_is_sure_of_them = roused >= 1.0


func _is_in_beam() -> bool:
	return gap() < _beam_reaches() and _is_beam_this_way()


func _beam_reaches() -> float:
	return BEAM * _game.flashlight.far()


func _is_beam_this_way() -> bool:
	var survivor := _game.survivor
	return _game.flashlight.on and not survivor.is_hiding() and (x - survivor.world_x) * _game.flashlight.side(survivor) > 0.0


## How much light is on it, where the beam of a flashlight is 1. The sun is more than any lamp, and so is one rare glowstick.
func light_on_it() -> float:
	return maxf(maxf(sun_on_it(), _lamps_on_it()), maxf(_game.glowsticks.on_it(place, x), _game.set_lights.on_it(place, x)))


## The same for the sun alone.
func sun_on_it() -> float:
	var day := 1.0 - _game.clock.night()
	return day * Cast.of("father", "sun") * _game.place_called(place).sun_at(x) if day > 0.0 and _game.is_loaded(place) else 0.0


func _lamps_on_it() -> float:
	if _game.squad.lights(place, x): # the lights on the soldiers' guns
		return 1.0
	if _game.flight.lights(place, x): # the searchlight of the helicopter
		return 1.0
	if is_here():
		if _is_in_beam():
			return minf(1.0, _game.flashlight.kind.power)
		if _game.level.power and _game.building.is_bright(place):
			return 0.6
	elif _game.building.is_bright(place):
		return 0.6
	return 0.0


## Light never kills it, but it smokes in it, is slower and bears less. Only a beam in its face, or what burns it from close by,
## makes it flinch and stop.
func _suffer(delta: float) -> void:
	var light := light_on_it()
	var beam := is_here() and _is_in_beam()
	_dazzle(delta, beam)
	var burns := _game.glowsticks.burns_it(place, x)
	hunt.smashing.feels(delta)
	if hunt.lamps.is_lit(): # no courage helps against those
		pain = minf(1.0, pain + delta / ItsLamps.BEARS)
	if beam and light <= 1.0: # the more often it has met the beam, the less it minds. Never the sun
		light *= maxf(pow(GETS_USED, learned.get("flashlight", 0.0)), 0.3)
	# The designer's rule: it never gets used to violet light. Whatever it learns, can do or dares takes nothing off that.
	var violet := _game.glowsticks.violet_on_it(place, x)
	light = maxf(light, violet)
	var weighs := maxf(light * DRAG_LIGHT, violet) if state == State.DRAG else light
	_slowed = move_toward(_slowed, DARK_FASTER if light < DARK_BELOW else maxf(SLOWEST, 1.0 - Cast.of("father", "light_slows") * weighs), delta)
	pain = clampf(pain + delta * (maxf(light / (1.0 + 0.4 * mood.now.y), violet) / temper.light_hurts if light > 0.0 else -0.1), 0.0, 1.0)
	if burns and pain >= 1.0 and not state in [State.GRAB, State.HURT, State.BLIND, State.FLEE, State.WITHDRAW, State.LEAVE] and hunt.lamps.turns_back():
		pain = 0.25
		return
	if (beam or burns) and pain >= 1.0 and not state in [State.GRAB, State.HURT, State.BANG, State.UNPLUG, State.BLIND, State.FLEE, State.WITHDRAW, State.CHARGE]:
		pain = 0.25
		_blinded = false
		state = State.HURT
		_wait = FLINCHES
		_time = 0.0


## How long the next beam in its face would stop it, in seconds. 0 when it is used to it.
func would_be_dazzled() -> float:
	var lasts: float = Cast.of("father", "dazzled") * pow(GETS_USED, learned.get("flashlight", 0.0)) * (HARDENED if has_ability("hardened") else 1.0)
	lasts *= _game.flashlight.kind.power
	return lasts if lasts >= DAZZLED_LEAST else 0.0


## The beam hits it in the face: it stops for a moment. It also knows then where the light comes from.
## Once it has hold of somebody, no light makes it let go.
func _dazzle(delta: float, beam: bool) -> void:
	var survivor := _game.survivor
	var in_face := beam and (survivor.world_x - x) * facing > 0.0 and _beam_height() > FACE.x and _beam_height() < FACE.y
	if not in_face:
		_glare = 0.0
		_glare_rests = maxf(0.0, _glare_rests - delta)
		return
	if _glare_rests > 0.0 or state in [State.AWAY, State.GRAB, State.HURT]:
		return
	_glare += delta
	if _glare < DAZZLES_AFTER:
		return
	_glare = 0.0
	_glare_rests = DAZZLES_AGAIN
	_was_stunned = true
	var lasts := would_be_dazzled()
	var knew := has_learned("flashlight")
	_learn("flashlight")
	_annoy("light")
	roused = maxf(roused, 1.0)
	heard_x = survivor.world_x
	heard_in = place
	sure = 1.0
	_blinded = lasts > 0.0
	if lasts > 0.0:
		mood.feel("blinded")
		state = State.HURT
		sabotage.feels_light()
		generators.feels_light()
		_wait = lasts
		_time = 0.0
		_game.say("In its face. It hates that." if learned.flashlight <= 1.0 else ("Shorter this time. It is getting used to the light." if not knew else "It hardly blinked."))
	else:
		_game.say("The light does nothing to it any more.")


## How high above the floor the beam is where the mimic stands.
func _beam_height() -> float:
	var light := _game.flashlight
	return _level().floor_top - light.at.y - tan(light.angle) * absf(x - light.at.x)


func _notice(at_x: float, how_much: float) -> void:
	_sensed_ago = 0.0
	senses.notice("player", place, at_x, "felt")
	if state in [State.WARN, State.FLEE, State.CHARGE, State.LASH] or state == State.LAY and _laying != "convert":
		return
	if state in [State.DRAG, State.FEED, State.LAY]:
		roused = minf(roused + how_much * (FEEDING_HEARS if state == State.FEED else 1.0), 1.6)
		if roused >= 1.0 and is_here():
			_be_disturbed()
		return
	if state in [State.OFF, State.LURE, State.SLEEP] and not (nosy.is_on() and absf(at_x - x) < ItsCuriosity.FINDS_WITHIN): # only who gets in its way
		return
	_stretch[3] = 0.0
	if roused + how_much >= 1.0:
		calm = 0.0
		_lured = false
	roused = minf(roused + how_much, 1.6)
	_know(place, at_x, signf(_game.survivor.velocity) * _game.survivor.facing)
	heard_x = at_x
	heard_in = place
	sure = 1.0
	_tried = 0
	if roused >= 1.0 and state in [State.ROAM, State.LISTEN, State.GO, State.SEARCH, State.LEAVE, State.TRACK, State.LURK, State.SPY, State.CALL, State.VISIT, State.SLIPS, State.WAITS_IN] or roused >= 1.0 and state == State.LURE and nosy.is_on():
		_hunt()
	elif state in [State.ROAM, State.LEAVE, State.TRACK]:
		_face(at_x)
		state = State.LISTEN
		_wait = 0.9


## It knows that somebody is there. Close by it comes at once, else it follows and waits.
func _hunt() -> void:
	roused = maxf(roused, 1.0)
	if _lets_be() and _dare < 1.0 and _spared > -SPARES: # it has looked at them already
		_let_them_be()
		return
	if ruse == "stroll" and _dare < 1.0 and not is_angry():
		state = State.STALK
		return
	if _would_rather_watch():
		_begin_watching()
		return
	if heard_in == place and absf(heard_x - x) < (_keeps() + 60.0 if _dare >= 1.0 else TOO_NEAR) or _chase > 0.0 or is_angry() and _thinks_they_are_here() or fury > 0.0 or met == 0 and _thinks_they_are_here():
		state = State.HUNT
	elif state != State.STALK:
		state = State.STALK
		_stands = 0.0


## At first sight across a hall it may only look at them. Every time makes that less likely.
func _would_rather_watch() -> bool:
	if state in [State.STALK, State.HUNT, State.WATCH, State.HURT] or not _thinks_they_are_here() or _watch_rests > 0.0 or _dare >= 1.0 or temper.observes <= 0.0:
		return false
	if is_angry() or is_starving():
		return false
	if met == 0 or _chase > 0.0: # the first time it comes for them
		return false
	return _to_them() > _keeps() and _to_them() < 640.0 and randf() < temper.observes * (1.0 + 0.5 * curiosity) * (0.4 if hunger.is_hungry() else 1.0) * (1.0 - 0.6 * boldness()) * pow(GETS_USED, learned.get("watching", 0.0))


func _begin_watching() -> void:
	state = State.WATCH
	_crouches = randf() < 0.4
	_watch_left = randf_range(temper.watches.x, temper.watches.y) * (1.0 + 0.7 * curiosity) * pow(GETS_USED, learned.get("watching", 0.0))
	_learn("watching")
	_blinded = false
	_backs = true
	_stays = 0.0
	_unseen = 0.0
	_dare = minf(_dare, 0.4)


## Away from them, and then it stands there and looks. Afterwards it follows, or it has seen enough.
func _watch(delta: float) -> void:
	var survivor := _game.survivor
	_watch_left -= delta
	_watch_rests = WATCHES_AGAIN
	if not is_here():
		_lose_sight() # where they go to is worth knowing
		return
	var plain := _has_them()
	_unseen = 0.0 if plain else _unseen + delta
	if _unseen > LOSES_THEM:
		_lose_sight()
		return
	if plain:
		if senses.has("player"):
			heard_x = survivor.world_x
			heard_in = place
		sure = 1.0
		roused = maxf(roused, 0.5)
		var leaves := signf(survivor.velocity) * survivor.facing == signf(survivor.world_x - x) and absf(survivor.velocity) > 20.0
		_stays = maxf(0.0, _stays - delta) if leaves else _stays + delta
	if is_starving() or _stays > lerpf(STAYS_TOO_LONG.x, STAYS_TOO_LONG.y, boldness()): # they had their chance
		if _lets_be():
			_let_them_be()
			return
		_dare = 1.0
		roused = 1.6
		state = State.HUNT
		return
	if _watch_left <= 0.0:
		if _lets_be():
			_let_them_be()
			return
		state = State.STALK
		_stands = 0.0
		return
	var side := signf(x - heard_x)
	var wanted := clampf(heard_x + side * temper.watches_from, _level().walk_from, _level().walk_to)
	if _game.building.is_barred(place, x, wanted):
		wanted = x
	var left := (wanted - x) * side
	if _to_them() < CORNERED and left < 20.0 and plain:
		_dare = 1.0
		state = State.HUNT
	elif left > (6.0 if _backs else 70.0):
		_backs = true
		_play("walk")
		_move(wanted, place, STALKS, delta)
	else:
		_backs = false
		_play("crouch" if _crouches else "peek")
		_face(heard_x)


## It came after them as far as their own door.
func _learn_home() -> void:
	if _home_rests > 0.0:
		return
	_home_rests = HOME_AGAIN
	var knew := knows_home()
	home_known = minf(home_known + HOME_TELLS, 1.0)
	if knows_home():
		_home_in = randf_range(temper.comes_home.x, temper.comes_home.y)
	if _game.level.scene_file_path == APARTMENT and not knew:
		_game.say("It knows where I live." if knows_home() else "It followed me home.")


## Somebody gave the address away to one of its kind.
func is_told_home() -> void:
	if not knows_home():
		_home_in = randf_range(temper.comes_home.x, temper.comes_home.y)
	home_known = maxf(home_known, HOME_KNOWN)


## It has found out that people go through here. Of the vent at the survivor's home it only keeps in mind that there is one.
func _learn_vent(room: String) -> void:
	if not Building.VENTS.has(room):
		return
	if room == "office_apartment":
		home_vent = true
		if place != APARTMENT: # from inside it may leave that way
			return
	if Building.VENTS[room][0] != "blocked" or Building.DROPS.any(func(drop: Array) -> bool: return drop[0] == room):
		_game.building.known_vents[room] = true


## Who goes into a vent or comes out of one leaves prints and smudges at the grille. If it sees that, it goes after them.
func _mind_vents() -> void:
	if _game.is_between_places():
		return
	var here := _game.level.scene_file_path
	var was: String = _vent_was[0]
	if was and here != was and Building.is_duct(was) != Building.is_duct(here):
		for vent: Array in _game.building.vents_from(was):
			if vent[2] == here and absf(vent[3] - _vent_was[1]) < NEAR_VENT * 2.0:
				_game.traces.add(was, vent[3], "touch", 1.0, 0.0, "player", true)
				_game.traces.add(here, vent[4], "dirt", 1.0, 0.0, "player", true)
				if place == was and absf(vent[3] - x) < SEES_SWITCH and sure > 0.0 and _has_them(JUST_NOW) and state in [State.HUNT, State.STALK, State.WATCH, State.SEARCH, State.LISTEN, State.GO]:
					_learn("vents")
					_game.building.known_vents[vent[0]] = true
				break
	_vent_was = [here, _game.survivor.world_x]


## A grille that is off, and was not the last time. Somebody did that.
func _notice_vents() -> void:
	for vent: Array in _game.building.vents_from(place):
		if vent[1] != "open" and not (vent[1] == "drop" and _game.building.shafts.has(vent[0])) or vents_noted.has(vent[0]):
			continue
		vents_noted[vent[0]] = true
		if Building.VENTS[vent[0]][0] == "open": # it always was
			continue
		_learn("vents")
		mood.feel("vent")
		if state == State.ROAM and vent[0] != "office_apartment":
			_goal_in = place
			_goal = vent[3]
			_looks = maxi(_looks, 1)


## Something crawls behind the walls. It works out from which room it gets at that.
func _find_way_into(duct: String, at_x: float) -> void:
	if place == duct or _game.building.floor_of(place) != _game.building.floor_of(duct):
		return
	var best := []
	for vent: Array in _game.building.vents_along(duct, at_x):
		if vent[1] == "blocked" or vent[1] == "drop" and not _game.building.shafts.has(vent[0]) or vent[0] == "office_apartment" or vent[2] != place and not _is_unlocked(vent[2]):
			continue
		if best.is_empty() or vent[5] < best[5]:
			best = vent
	if best:
		_game.building.known_vents[best[0]] = true


## Whether somebody has gone into the vent near the sound.
func _looks_into_vent() -> bool:
	if Building.is_duct(place):
		return false
	for vent: Array in _game.building.vents_from(place):
		if vent[1] == "blocked" or vent[1] == "drop" and not _game.building.shafts.has(vent[0]) or vent[0] == "office_apartment" or absf(vent[3] - heard_x) > VENT_LOOKS: # up a shaft only by a rope
			continue
		_game.building.known_vents[vent[0]] = true
		_search = 0.0
		_looks = 0
		_goal_in = vent[2]
		_goal = clampf(vent[4] + randf_range(-260.0, 260.0), 60.0, _game.building.width(vent[2]) - 60.0)
		_way_for = []
		state = State.ROAM
		return true
	return false


## Somebody crawls, kicks or falls there.
func _hear_vent(where: String, at_x: float, loudness: float) -> void:
	if loudness < VENT_HEARD:
		return
	for vent: Array in _game.building.vents_from(where):
		if absf(vent[3] - at_x) < NEAR_VENT and (vent[1] in ["open", "drop"] or loudness >= VENT_KICKED and vent[1] != "blocked"):
			if not _game.building.known_vents.has(vent[0]) or randf() < 0.2:
				_learn("vents")
			_learn_vent(vent[0])


## A trail that ends at a grille, or one that is off.
func _find_vent(reach: float, only_open := false) -> void:
	for vent: Array in _game.building.vents_from(place):
		if absf(vent[3] - x) < reach and vent[1] != "blocked" and (vent[1] == "open" or not only_open):
			_learn_vent(vent[0])


## Through a grille: an open one, a shaft, or one that it tears off.
func _get_through_vent(way: Array) -> bool:
	var building := _game.building
	var room := Building.short(place) if Building.is_duct(way[0]) else Building.short(way[0])
	for vent: Array in building.vents_from(place):
		if vent[2] != way[0] or vent[3] != way[1]:
			continue
		if vent[1] == "blocked":
			return false
		if vent[1] in ["loose", "tight"]:
			if not _game.level.scene_file_path in [place, way[0]]: # those who are there hear it from the grille itself
				_game.sounds.play_from(place, "vent_breaks", _game, x, 0.9)
			_game.hint_from(place, x, 1.0)
			building.burst_vent(room)
			vents_noted[room] = true
	_game.sounds.play_from(place, "vent_crawl", _game, x, 0.6)
	return true


## Up or down between two floors, and through the grille in the ceiling of a hall. The first time it has to push that out.
func _get_through_hatch(way: Array) -> void:
	for path: String in [place, way[0]]:
		if not _game.building.is_hall(path):
			continue
		var hall := Building.short(path)
		if not _game.building.hatches.has(hall):
			_game.building.hatches[hall] = true
			_game.sounds.play_from(path, "vent_breaks", _game, way[1] if path == place else way[2], 0.8)
			_game.hint_from(path, way[1] if path == place else way[2], 0.8)
	_game.sounds.play_from(place, "vent_crawl", _game, x, 0.7)


## Where it can look at a spot without being there: [the duct, x in it, the hall or room, x of the opening there], or [].
## A room has its own grille, everything else on a floor the hole in the ceiling of one hall.
func _spot_above(where: String, at_x: float) -> Array:
	var building := _game.building
	if Building.is_duct(where):
		return []
	var room := Building.short(where)
	if room == "roof":
		return AT_ROOF_DOOR.duplicate()
	if Building.VENTS.has(room) and not building.is_hall(where) and where != APARTMENT and not building.is_welded(room):
		return [Building.place(Building.duct_of(room)), Building.VENTS[room][2], where, Building.VENTS[room][1]]
	for riser: Array in Building.RISERS:
		if Building.is_duct(riser[2]) and not Building.is_duct(riser[0]) and building.floor_of(Building.place(riser[0])) == building.floor_of(where):
			return [Building.place(riser[2]), riser[3], Building.place(riser[0]), riser[1]]
	return []


## In the room below the roof, right behind the door: it looks out through the gap, or listens at it while it is locked.
const AT_ROOF_DOOR := ["res://scenes/roof_access.tscn", 758.0, "res://scenes/roof.tscn", 188.0]
## How often it goes there on its rounds of the floor below, and how far it sees out there.
const LOOKS_OUT := 0.1
const SEES_OUTSIDE := 2600.0


## Now and then it has a look at the roof, while it is up there anyway.
func _looks_onto_roof() -> bool:
	if not _game.building.is_hall(place) or _game.building.floor_of(place) != 26 or not GameMap.has(AT_ROOF_DOOR[0]) or is_hurt() or calm > 0.0 or randf() > LOOKS_OUT or _route(place, x, AT_ROOF_DOOR[0], AT_ROOF_DOOR[1], false, -1, true).is_empty():
		return false
	_look_from = []
	_tracks = false
	_ambushes = false
	_go_and_look(AT_ROOF_DOOR.duplicate())
	return true


## Out there by day: it never sets a foot in that.
func _is_too_bright_for_it(where: String) -> bool:
	return Building.is_outside(where) and stays_in()


## Places on that floor from where it can look for whoever is there, in no order: behind the grilles of rooms and halls, and
## in the halls themselves.
func _lookouts(where: String) -> Array:
	var building := _game.building
	var there := building.floor_of(where)
	var all := []
	for room: String in Building.VENTS:
		if building.floor_of(Building.place(room)) == there:
			all.append(_spot_above(Building.place(room), Building.VENTS[room][1]))
	if building.floor_of(AT_ROOF_DOOR[2]) == there and GameMap.has(AT_ROOF_DOOR[0]):
		all.append(AT_ROOF_DOOR.duplicate())
	for riser: Array in Building.RISERS:
		if Building.is_duct(riser[2]) and not Building.is_duct(riser[0]) and building.floor_of(Building.place(riser[0])) == there:
			all.append([Building.place(riser[2]), riser[3], Building.place(riser[0]), riser[1]])
	for short: String in Building.HALLS.get(there, []):
		var hall := Building.place(short)
		if not _shuns(hall):
			var at := randf_range(150.0, building.width(hall) - 150.0)
			all.append([hall, at, hall, at])
	all = all.filter(func(spot: Array) -> bool: return not spot.is_empty() and (spot[0] == place or not _route(place, x, spot[0], spot[1], false, -1, true).is_empty()))
	all.shuffle()
	return all


## Something loud in the building, which nothing that listens can miss. It wants to know what that is, takes the short way
## through the tin, and looks for it from a few places on that floor. Not while it is after the survivor. True when it sets
## out.
func investigate_men(where: String, at_x: float) -> bool:
	if state in [State.AWAY, State.GRAB, State.HURT, State.HUNT, State.STALK, State.BANG, State.CRAWL, State.PURSUE, State.KNOCK, State.OPEN, State.FLEE, State.WITHDRAW, State.WAITS_IN] or is_hurt() or _angry_at_men > 0.0 or _pounds_out:
		return false
	if not _after_men:
		_look_from = _lookouts(where).slice(0, randi_range(LOOKS_FROM.x, LOOKS_FROM.y))
		var above := _spot_above(where, at_x)
		if above and (above[0] == place or not _route(place, x, above[0], above[1], false, -1, true).is_empty()) and randf() < 0.5: # right where it came from
			_look_from.push_front(above)
		if _look_from.is_empty():
			return false
		_looked_from = []
		_men_tries = 0
		_tracks = false
		_ambushes = false
	elif _look_from.is_empty():
		return false
	_dragged = null
	_go_and_look(_look_from.pop_front())
	mood.feel("lure")
	calm = 0.0
	roused = 0.6
	_visit = maxf(_visit, VISITS.y)
	return true


## From where it has looked already since it set out, as [duct or hall, x].
var _looked_from := []


## The nearest of those spots from where it has not looked yet: first all in the duct where it is, then the next one. When it has been
## everywhere it begins again.
func _nearest_lookout(spots: Array) -> Array:
	var fresh := spots.filter(func(spot: Array) -> bool: return not spot.slice(0, 2) in _looked_from)
	if fresh.is_empty():
		_looked_from = []
		fresh = spots
	var here := fresh.filter(func(spot: Array) -> bool: return spot[0] == place)
	if here:
		fresh = here
		fresh.sort_custom(func(a: Array, b: Array) -> bool: return absf(a[1] - x) < absf(b[1] - x))
	return fresh[0]


## The next place to look from. Nobody at all: it goes back to where it lives, until the next loud noise.
func _looks_on() -> void:
	if _look_from:
		var next := _nearest_lookout(_look_from)
		_look_from.erase(next)
		_go_and_look(next)
		return
	_leaves_alone(NOBODY_THERE)


func _leaves_alone(hours: float) -> void:
	_after_men = false
	_ambushes = false
	_tracks = false
	_leaves_men_until = maxf(_leaves_men_until, _game.traces.now() + hours)
	_visit = 0.0
	_leave_grille()
	if Building.is_duct(place):
		_leave_duct()
	else:
		_next_walk()


func _go_and_look(spot: Array) -> void:
	_leave_grille()
	state = State.LURE
	_after_men = true
	_spot = spot
	_looked_from.append(spot.slice(0, 2))
	_lured = true
	_search = 0.0
	_way_for = []
	_floor = _game.building.floor_of(spot[2])
	_unseen_for = 0.0
	_spy_until = _game.traces.now() + randf_range(LOOKS_FOR.x, LOOKS_FOR.y) + 0.5 # counted again once it is there
	sure = 1.0
	heard_in = spot[0]
	heard_x = spot[1]
	_men_moved = false


## Looks through the grille at whoever is there: at the soldiers, for hours if need be, or at the survivor.
func _spy(delta: float) -> void:
	var at_door: bool = _spot[2] != place and not Building.is_duct(place)
	_play("crouch" if Building.is_duct(place) else "peek" if at_door and _game.building.roof_open else "listen")
	_spies += delta
	var building := _game.building
	if roused >= 1.0 and sure > 0.4: # it has noticed the survivor
		_leave_grille()
		_after_men = false
		_hunt()
		return
	if Building.is_duct(place):
		_face(_spot[1] + 40.0)
		_show_face()
	elif at_door:
		_face(_spot[1] + 40.0)
		if building.roof_open:
			_show_face()
	elif fmod(_spies, 5.0) < delta:
		_face(x - facing * 40.0)
	var survivor := _game.survivor
	var below: bool = not _is_too_bright_for_it(_spot[2]) and senses.has("player")
	var alone: bool = not _game.alife.everybody().any(func(one: Soldier) -> bool: return one.place == _spot[2] and senses.has(one.id_of()))
	_eyes_on = _eyes_on + delta if below and alone and calm <= 0.0 else maxf(0.0, _eyes_on - delta * 0.3)
	var man := _man_in_sight()
	if man:
		_men_in = man.place
		_men_x = man.x
		_men_at = _game.traces.now()
		_unseen_for = 0.0
		if not _tracks: # that is what made the noise
			_tracks = true
			_ambushes = false
			_stalks_until = _game.traces.now() + randf_range(STALKS_FOR.x, STALKS_FOR.y)
			_mind_in = MAKES_UP_MIND
		_mind_in -= delta
		if is_starving() and _spies > 6.0 or _mind_in <= 0.0 and randf() < _wants_men(man): # whoever is down there will do
			_leave_grille()
			attack_men()
			return
		if _mind_in <= 0.0:
			_mind_in = MAKES_UP_MIND
	elif _tracks:
		_unseen_for += delta
	if _eyes_on > (3.0 if is_starving() else lerpf(LOOKS_FIRST.x, LOOKS_FIRST.y, boldness())): # and now down to them
		_come_down(_spot[2], survivor.world_x)
		return
	if _tracks:
		if _game.traces.now() >= _stalks_until: # it knows enough about them
			if randf() < _wants_men(man) * 3.0:
				_leave_grille()
				attack_men()
			elif randf() < WAITS_AFTERWARDS: # the tin is a good place to wait for somebody who uses it as well
				_tracks = false
				_ambushes = true
				_go_and_look(_spot_above(_game.building.section_of(APARTMENT), 0.0))
			else:
				_leaves_alone(randf_range(SEEN_ENOUGH.x, SEEN_ENOUGH.y))
		elif _unseen_for > CHANGES_PLACE:
			_keeps_up()
		return
	if _game.traces.now() < _spy_until:
		return
	if _ambushes:
		_leaves_alone(randf_range(SEEN_ENOUGH.x, SEEN_ENOUGH.y))
	else:
		_looks_on()


## It has noticed people who stand in line for a blood test, see TestLine. Furious it goes for them at once. Otherwise it may
## watch them, for longer than it watches others, and wait for the moment when they separate: a soldier goes away with
## somebody, or somebody walks off. Even then it is a matter of its mood whether it dares.
const LINE_EVERY := 1.0
## From so many of them that it knows of at the table on it understands that they wait there.
const LINE_FROM := 2
## How likely it stays to watch, and goes for them once they are fewer: at the least, and more by mood and hunger.
const WATCHES_LINE := 0.5
const STRIKES := 0.35
## Hours that it waits for that, and until it makes up its mind about such a line again. While it waits it holds back.
const WAITS_FOR_SPLIT := Vector2(1.0, 3.0)
const LINE_AGAIN := 2.0
const HOLDS_BACK := 0.15
## Further away than this from every gun that it knows of somebody is alone. And seconds that it still counts one.
const ALONE_FROM := 300.0
const COUNTS_FOR := 6.0
var _line_in := 0.0
var _line_from := -INF
## It watches a line: how many guns it has counted there at the most, and until which hour it waits.
var _guns_seen := 0
var _splits_until := -INF


## Those of them at the table whom it knows of: [soldiers, others], as it remembers them.
func _line_as_known() -> Array:
	var squad := _game.squad
	var known := [[], []]
	if not squad.test_line.holds_camp():
		return known
	var hall: String = squad.camp().place
	for one: Soldier in _game.alife.everybody():
		if senses.since(one.id_of()) < COUNTS_FOR and senses.last_known(one.id_of()).get("place", "") == hall:
			if one in squad.men:
				known[0].append(one)
			elif one is Folk and squad.rescue.has(one):
				known[1].append(one)
	return known


func _is_after_line() -> bool:
	return _game.traces.now() < _splits_until


func _mind_line(delta: float) -> void:
	_line_in -= delta
	if _line_in > 0.0:
		return
	_line_in = LINE_EVERY
	if is_hurt() or calm > 0.0 or not state in [State.ROAM, State.LISTEN, State.SEARCH, State.LEAVE, State.LURK, State.SPY, State.GO, State.LURE, State.TRACK, State.OFF]:
		return
	var known := _line_as_known()
	var guns: Array = known[0]
	var others: Array = known[1]
	if guns.size() + others.size() + int(_has_them()) < LINE_FROM and not _is_after_line():
		return
	if is_angry():
		if guns or others:
			attack_men()
		return
	if _is_after_line():
		_waits_for_split(guns, others)
	elif _game.traces.now() >= _line_from:
		_line_from = _game.traces.now() + LINE_AGAIN
		if randf() < WATCHES_LINE + 0.3 * maxf(0.0, mood.now.y) + (0.2 if hunger.is_hungry() else 0.0):
			_watches_line(guns + others)


## From behind a grille, if there is one near them.
func _watches_line(people: Array) -> void:
	var at := senses.last_known((people[0] as Person).id_of())
	if state != State.SPY and not investigate_men(at.place, at.x):
		return
	_guns_seen = 0
	_splits_until = _game.traces.now() + randf_range(WAITS_FOR_SPLIT.x, WAITS_FOR_SPLIT.y)
	_stalks_until = maxf(_stalks_until, _splits_until)


func _waits_for_split(guns: Array, others: Array) -> void:
	if state != State.SPY: # still on its way to where it can see them
		return
	_stalks_until = maxf(_stalks_until, _splits_until)
	_guns_seen = maxi(_guns_seen, guns.size())
	var lone: Person
	for one: Person in others:
		if senses.has(one.id_of()) and not guns.any(func(man: Soldier) -> bool: return absf(senses.last_known(man.id_of()).x - senses.last_known(one.id_of()).x) < ALONE_FROM):
			lone = one
	if guns.size() >= _guns_seen and lone == null or guns.is_empty() and others.is_empty():
		return
	_guns_seen = guns.size() # it decides once for each time
	_splits_until = maxf(_splits_until, _game.traces.now() + 0.2)
	if randf() < STRIKES + 0.3 * maxf(0.0, mood.now.y) + 0.3 * anger + (0.2 if hunger.is_hungry() else 0.0) and not _is_too_bright_for_it(_spot[2]):
		_splits_until = -INF
		attack_men()


## Whoever of them it makes out from where it is.
func _man_in_sight() -> Soldier:
	for man in _game.alife.everybody():
		if man.is_out() and man.place == _spot[2] and senses.has(man.id_of()):
			return man
	return null


## They went on. It goes to where it heard them last, or else to any other place on that floor.
func _keeps_up() -> void:
	var building := _game.building
	var next := _spot_above(_men_in, _men_x) if _men_moved else []
	_men_moved = false
	if next.is_empty() or next.slice(0, 2) == _spot.slice(0, 2) or next[0] != place and _route(place, x, next[0], next[1], false, -1, true).is_empty():
		var others := _lookouts(_men_in).filter(func(spot: Array) -> bool: return spot.slice(0, 2) != _spot.slice(0, 2) and Building.is_duct(spot[0]))
		if others.is_empty():
			_unseen_for = 0.0
			return
		next = _nearest_lookout(others)
	_go_and_look(next)


## How likely it is to go for them now, each time it makes up its mind. It is not a matter of the clock: hungry, angry and
## sure of itself it dares more, in the dark as well, and with only one of them there.
func _wants_men(man: Soldier) -> float:
	if is_hurt() or man != null and _is_too_bright_for_it(man.place):
		return 0.0
	var alone := man != null and not _game.squad.men.any(func(other: Soldier) -> bool: return other != man and other.place == man.place and senses.has(other.id_of()))
	return (HOLDS_BACK if _is_after_line() else 1.0) * hunt.eagerness() * (0.02 + 0.1 * anger + 0.06 * maxf(0.0, mood.now.y) + (0.1 if hunger.is_hungry() else 0.0) + 0.05 * _game.clock.night() + (0.05 if alone else 0.0))


## Out of the ceiling, or through the grille, and at them.
func _come_down(where: String, at_x: float) -> void:
	_leave_grille()
	_after_men = false
	_ambushes = false
	_eyes_on = 0.0
	state = State.LURE
	_lured = true
	sure = 1.0
	roused = 0.9
	calm = 0.0
	_way_for = []
	_floor = _game.building.floor_of(where)
	heard_in = where
	heard_x = at_x


func _show_face() -> void:
	if _looks_out != null or not _game.is_loaded(_spot[2]) or _spot[2] == _spot[0]:
		return
	var level := _game.place_called(_spot[2])
	_looks_out = HiddenFace.new()
	_looks_out.game = _game
	if not Building.is_duct(place): # round the edge of a door
		_looks_out.ajar = true
		_looks_out.position = level.get_node("Door").position
		level.add_child(_looks_out)
		return
	_looks_out.overhead = _game.building.is_hall(_spot[2])
	if _looks_out.overhead:
		_looks_out.position = level.get_node("CeilingHatch").position
		_looks_out.is_open = _game.building.hatches.has(Building.short(_spot[2]))
	else:
		for node in level.get_children():
			var vent := node as Vent
			if vent and absf(vent.position.x - _spot[3]) < 60.0:
				_looks_out.position = vent.middle_of_grille()
				_looks_out.is_open = vent.is_off()
	level.add_child(_looks_out)


func _leave_grille() -> void:
	_spies = 0.0
	_in_duct = 0.0 # it has a reason to be in there
	if is_instance_valid(_looks_out):
		_looks_out.queue_free()
	_looks_out = null


## Behind the grille of this hall or room, at this moment.
func looks_into(where: String) -> bool:
	return state == State.SPY and _spot[2] == where


## Never at home in there: out again at the nearest grille, whichever way it came.
func _leave_duct(except := "") -> void:
	var best := []
	for vent: Array in _game.building.vents_along(place, x):
		if vent[0] == "office_apartment" or vent[0] == except or vent[1] == "blocked" or _game.building.is_shut_in(Building.place(vent[0])):
			continue
		var far: float = vent[5] + (0.0 if _game.building.known_vents.has(vent[0]) else 500.0)
		if best.is_empty() or far < best[0]:
			best = [far, vent]
	if best.is_empty(): # every way out was welded shut
		settle()
		return
	_game.building.known_vents[best[1][0]] = true
	_way_for = []
	_lured = false
	_looks = 0
	_floor = _game.building.floor_of(best[1][2])
	_visit = maxf(_visit, VISITS.x)
	_goal_in = best[1][2]
	_goal = clampf(best[1][4] + randf_range(-200.0, 200.0), 100.0, _game.building.width(_goal_in) - 100.0)
	state = State.ROAM


## Into another room on this floor, through the wall.
func _takes_a_vent() -> bool:
	var building := _game.building
	if building.VENTS.has(Building.short(place)) and not building.is_hall(place) and not building.known_vents.has(Building.short(place)):
		return randf() < EXPLORES_VENTS * (1.0 + curiosity) and _looks_into_vent_here()
	if randf() > (TAKES_VENTS_FROM_HALL if building.is_hall(place) else TAKES_VENTS) * (1.0 + 0.4 * minf(learned.get("vents", 0.0), 4.0)):
		return false
	if not building.is_hall(place) and not building.known_vents.has(Building.short(place)):
		return false
	var rooms: Array = building.known_vents.keys().filter(func(room: String) -> bool:
		var there := Building.place(room)
		return room != "office_apartment" and there != place and building.floor_of(there) == building.floor_of(place) and not _is_lit(there))
	if rooms.is_empty():
		return false
	_goal_in = Building.place(rooms.pick_random())
	_goal = randf_range(120.0, building.width(_goal_in) - 120.0)
	return not _route(place, x, _goal_in, _goal, true).is_empty()


## Only to see where it leads.
func _looks_into_vent_here() -> bool:
	for vent: Array in _game.building.vents_from(place):
		heard_x = vent[3]
	return _looks_into_vent()


## The rare visit through the survivor's own vent. It does not know whether they are at home.
func _comes_by_vent() -> bool:
	if place == APARTMENT or _game.is_between_places() or not (home_vent or knows_home()):
		return false
	if _game.clock.day < 2 or _game.clock.day - home_vent_day < HOME_VENT_EVERY or randf() > HOME_VENT_CHANCE:
		return false
	return _set_off_through_vent()


func _set_off_through_vent() -> bool:
	var building := _game.building
	var duct := Building.place(building.duct_of("office_apartment"))
	if building.is_welded("office_apartment") and not hunt.welds.is_worth_it():
		return false
	for vent: Array in building.vents_along(duct, Building.VENTS.office_apartment[2]):
		if vent[0] == "office_apartment" or vent[1] in ["blocked", "drop"] or not _is_unlocked(vent[2]) and place != vent[2]:
			continue
		var knew: bool = building.known_vents.has(vent[0])
		building.known_vents[vent[0]] = true
		if _route(place, x, duct, Building.VENTS.office_apartment[2]):
			state = State.CRAWL
			_crawl = "go"
			_crawl_left = 200.0
			_way_for = []
			return true
		if not knew:
			building.known_vents.erase(vent[0])
	return false


func _crawl_home(delta: float) -> void:
	var duct := Building.place(_game.building.duct_of("office_apartment"))
	var spot: float = Building.VENTS.office_apartment[2]
	var at_home := _game.level.scene_file_path == APARTMENT
	if is_here() and (_hears_breathing() or _has_them(1.0)): # they crawl right into it, or it hears them in the tin
		heard_x = _game.survivor.world_x
		heard_in = place
		sure = 1.0
		_hunt()
		return
	_crawl_left -= delta
	var welded := _game.building.is_welded("office_apartment")
	match _crawl:
		"go":
			_play("walk")
			var there := _move(spot, duct, STALKS, delta)
			if state != State.CRAWL:
				return
			if there and place == duct:
				home_vent_day = _game.clock.day
				_crawl = "over"
				_crawl_left = randf_range(OVERHEAD.x, OVERHEAD.y)
				if at_home:
					_game.say("Something is crawling behind the wall.")
			elif there or _crawl_left <= 0.0:
				_next_walk()
		"over":
			_play("walk")
			_move(spot + (50.0 if int(_crawl_left / 2.5) % 2 == 0 else -50.0), duct, STALKS, delta)
			if _crawl_left <= 0.0:
				_crawl = "rattle"
				_crawl_left = RATTLES
				_crawl_beat = 0.0
				hunt.welds.begin("office_apartment")
		"rattle" when welded:
			if hunt.welds.work("office_apartment", Building.VENTS.office_apartment[1], delta):
				_decide_at_vent(at_home, true)
		"rattle":
			_play("listen")
			_crawl_beat -= delta
			if _crawl_beat <= 0.0:
				_crawl_beat = 0.8
				_game.sounds.play_from(duct, "kick", _game, spot, 0.7)
				for node in _game.place_called(APARTMENT).get_children():
					if node is Vent:
						node._kick._shake = 1.0
			if _crawl_left <= 0.0:
				_decide_at_vent(at_home)


func _decide_at_vent(at_home: bool, has_broken := false) -> void:
	_crawl = ""
	var survivor := _game.survivor
	var quiet := not _heard_there.has(APARTMENT) and not (at_home and absf(survivor.velocity) > 6.0)
	var dark := not at_home or survivor.is_hiding() or _game.exposure() < 0.3 # what it sees through the grille
	if _game.building.is_welded("office_apartment") or not has_broken and quiet and dark and randf() < TURNS_BACK:
		if at_home:
			_game.say("It is crawling away.")
		_leave_duct()
		return
	_game.building.burst_vent("office_apartment")
	_game.hint_from(APARTMENT, Building.VENTS.office_apartment[1], 1.0)
	place = APARTMENT
	x = Building.VENTS.office_apartment[1]
	_begins_to_squeeze([place, 0.0, x, Building.Way.VENT], true)
	_floor = _game.building.floor_of(APARTMENT)
	_visit = VISITS.x
	_way_for = []
	_touching = 0.0
	_game.building.known_vents["office_apartment"] = true # the way out, until it is gone
	heard_in = place
	heard_x = x + 200.0
	_begin_search()


func knows_home() -> bool:
	return home_known >= HOME_KNOWN


## Now and then it comes by. A locked door it only listens at, see _move.
func _goes_to_their_home() -> bool:
	if not knows_home() or _home_in > 0.0:
		return false
	_home_in = randf_range(temper.comes_home.x, temper.comes_home.y)
	var spot := _game.building.width(APARTMENT) / 2.0
	if _route(place, x, APARTMENT, spot, true).is_empty():
		return false
	_floor = _game.building.floor_of(APARTMENT)
	_visit = randf_range(VISITS.x, VISITS.y)
	_goal_in = APARTMENT
	_goal = spot
	return true


## Behind somebody, at a distance. It stops when they look, and gets bolder with time and with every weakness.
func _stalk(delta: float) -> void:
	if roused <= 0.0 and sure <= 0.0:
		_lose_sight()
		return
	if ruse == "stroll" and _thinks_they_are_here():
		_come_up_to(delta)
		return
	if _is_lit(place):
		_in_light += delta
		if _in_light > temper.light_bears * (1.0 + 0.7 * mood.now.y):
			_in_light = 0.0
			if not _wants_it_dark():
				_lose_interest()
			return
	else:
		_in_light = 0.0
	var survivor := _game.survivor
	var near := is_here() and _to_them() < 480.0 and _has_them(JUST_NOW)
	var bold := 1.0
	if near: # what it can hear and smell from there
		if survivor.winded:
			bold += 2.0
		if _game.body.is_bleeding():
			bold += 1.0
		if survivor.velocity == 0.0 and not survivor.holding_breath:
			bold += 0.6
		if _game.exposure() < 0.2:
			bold += 0.6
		if not is_looked_at():
			mood.move(Vector2(-Mood.UNSEEN * delta, 0.0))
	_beheld = _beheld + delta if near and _lets_be() else 0.0
	if _beheld > BEHOLDS:
		_beheld = 0.0
		_let_them_be()
		return
	bold *= (1.0 + 0.5 * mood.now.y) * (0.6 if hunger.is_fed() else (1.5 if hunger.is_hungry() else 1.0))
	if mood.now.y < -0.3 and near: # out of the dark, or not at all
		bold *= 2.0 if _game.exposure() < 0.2 else 0.5
	_dare += delta / Cast.of("father", "dares_in") * bold
	if has_learned("flashlight") and near:
		if _is_beam_this_way():
			_was_lit_up = true
			_dare = minf(_dare, 0.95)
			_keep_out_of_beam(delta)
			return
		if _was_lit_up: # off, or pointing elsewhere: now
			_was_lit_up = false
			_dare = 1.0
	if _shy > 0.0:
		_shy -= delta
		_nerve = NERVE
	elif near and _dare < 1.0 and is_looked_at():
		_nerve -= delta
		if _nerve <= 0.0:
			_dare += 0.25
			_shy = NERVE_RETURNS
		_play("listen")
		_face(survivor.world_x)
		return
	var far := absf(heard_x - x) if heard_in == place else INF
	if _dare >= 1.0 and far < _keeps() + 60.0 or far < TOO_NEAR:
		state = State.HUNT
	elif far < _keeps():
		_play("listen")
		_face(heard_x)
		_stands += delta
	elif far < _keeps() + 50.0 and _stands > 0.0:
		_play("listen") # it does not set off again for every step
	else:
		_stands = 0.0
		_play("walk")
		if _move(heard_x, heard_in, STALKS, delta) and state == State.STALK:
			_lose_sight()


## It knows how far the beam reaches, and waits in the dark behind that for the light to turn away or go out.
func _keep_out_of_beam(delta: float) -> void:
	var survivor := _game.survivor
	var side := signf(x - survivor.world_x)
	var wanted := clampf(survivor.world_x + side * OUT_OF_BEAM * _game.flashlight.far(), _level().walk_from, _level().walk_to)
	heard_x = survivor.world_x
	sure = maxf(sure, 0.5)
	if (wanted - x) * side > 6.0 or gap() > OUT_OF_BEAM * _game.flashlight.far() + 60.0:
		_play("walk")
		_move(wanted, place, STALKS, delta)
	else:
		_play("listen")
		_face(survivor.world_x)


## In plain view, and the survivor's eyes are on it.
func is_looked_at() -> bool:
	var survivor := _game.survivor
	if not is_here() or survivor.is_hidden() or _game.is_between_places():
		return false
	return _game.sight.visible_at(x) > 0.5 and (_is_in_beam() or light_on_it() > 0.3 or gap() < 260.0)


## Nothing to hear or see any more. There may still be a trail.
func _lose_sight() -> void:
	escaped_from += 1
	if is_here() and _game.survivor.is_hiding():
		mood.feel("hid")
	_dare = minf(_dare, 0.3)
	if not _take_up_trail(Traces.GAP * 0.6, "player") and not _guess_on():
		_begin_search()


## From 0 at the first meeting to 1.
func boldness() -> float:
	return 1.0 if fury > 0.0 else clampf((met - 1.0) / (MEETINGS - 1.0) + 0.35 * mood.now.y, 0.0, 1.0)


## How far behind somebody it stays. A timid one further.
func _keeps() -> float:
	return KEEPS * (1.0 - 0.3 * mood.now.y) * (1.15 if hunger.is_fed() else 1.0)


## A bright hall, for one that is not brave enough.
func _shuns(hall: String) -> bool:
	return _game.building.is_bright(hall) and not mood.is_brave() and not revenge.is_on()


## A new game has a mimic of its own, with its own hours.
func be_somebody() -> void:
	mood.roll()
	_has_den()
	meals_moved = MEALS_VARY.map(func(span: Vector2) -> float: return snappedf(randf_range(span.x, span.y), 0.5))
	if LOG_IN: # a building of its own has no hacker
		write_log(_game.place_called(LOG_IN))


## The hours that the hacker wrote down.
func write_log(level: Node) -> void:
	var note := level.get_node_or_null("Note1") as Note
	if note:
		note.text = "WHERE IT IS\n%s to %s  laundry room\non 23, not moving\n%s and %s  it eats.\nIt takes people home for\nthat, two meals each.\nThe rest of the day and all\nnight it is out.\nIt wakes for something loud." % ([rests().x, rests().y, meal(0), meal(1)].map(WatchPage.clock_words))


## Whoever goes in there is not forgiven, once it notices.
var _said_nest := false


func _mind_nest(delta: float) -> void:
	fury = maxf(0.0, fury - delta)
	if fury > 0.0:
		pressure = minf(pressure, 0.5)
	if _game.level.scene_file_path != nest or state == State.GRAB:
		_notices = -1.0
		_said_nest = false
		return
	if fury > FURY - 20.0: # it knows already
		return
	if not _said_nest:
		_said_nest = true
		_game.say("It smells of it in here. This is where it sleeps.")
	if not is_here(): # it finds out when it comes home, see _check_nest
		_notices = -1.0
		return
	if state != State.SLEEP:
		if not _has_them():
			return
		_notices = 0.0
	elif _notices < 0.0:
		_notices = SLEEPS_ON
	_notices -= delta * (1.0 if _game.survivor.crouching else 4.0)
	if _notices <= 0.0:
		_get_furious(nest, _game.survivor.world_x)
		_game.say("It knows I'm in here.")


func _get_furious(where: String, at_x: float) -> void:
	fury = FURY
	met = maxi(met, 1)
	_after = maxf(_after, FURY)
	calm = 0.0
	pressure = 0.0
	unrest = 0.0
	_lured = false
	_looks = 0
	_trouble = 0.0
	_dare = 1.0
	heard_in = where
	heard_x = at_x
	sure = 1.0
	roused = 1.6
	_floor = _game.building.floor_of(where)
	_visit = maxf(_visit, FURY)
	_nest_seen = _game.traces.count
	if knows_home():
		_home_in = randf_range(40.0, 90.0)
		_warm(APARTMENT, KNOWS_HOME * 1.5)
	if state != State.GRAB:
		state = State.HUNT if heard_in == place else State.GO
	_scream()


## Coming home, it notices that somebody was there.
func _check_nest() -> void:
	var mark := _game.traces.near(nest, _game.building.width(nest) / 2.0, 2000.0, _nest_seen)
	_nest_seen = _game.traces.count
	if mark:
		var before := _followed
		_get_furious(nest, mark.x)
		_followed = mini(before, mark.n - 1)
		_trail_of = Traces.whose(mark) # and it knows who
		_read_to[_trail_of] = mini(_read_to.get(_trail_of, 0), mark.n - 1)
		x = clampf(x, 0.0, _game.building.width(nest))
		_trail_to = {place = nest, x = mark.x, n = mark.n, mark = mark}
		_sniff = 0.0
		state = State.TRACK


## --- The body

## What it eats next: the body it has begun with, then one at home. Only one that it knows of and can get to.
func _food() -> Carrion.Remains:
	var best: Carrion.Remains = null
	var most := -INF
	for one in _game.carrion.food():
		if not one.id in knows_food:
			continue
		var good := (2.0 if one.body.left < 1.0 else 0.0) + (1.0 if one.place == nest else 0.0)
		var at := lies_at(one)
		if good > most and not is_shut_out(at[0]) and (at[0] == place or not _route(place, x, at[0], at[1]).is_empty()):
			best = one
			most = good
	return best


## Where it takes a body to lie: [place, x]. One that it only smells is where it is.
func lies_at(one: Carrion.Remains) -> Array:
	return lies.get(one.id, [one.place, one.x])


## Rooms that it could not get into for a body, and until when it leaves whatever lies in there alone.
const SHUT_OUT := 6.0
var shut_out := {}


func finds_shut(where: String) -> void:
	shut_out[where] = _game.traces.now() + SHUT_OUT


func is_shut_out(where: String) -> bool:
	return where != place and _game.traces.now() < shut_out.get(where, -INF)


func forgets_body(id: String) -> void:
	knows_food.erase(id)
	lies.erase(id)
	if _unfinished == id:
		_unfinished = ""


## Seconds between two looks at the bodies it knows of, and how near to where one lay it has to come to see that it is gone.
const COUNTS_BODIES := 0.5
const SEES_IT_GONE := 160.0
var _counts_in := 0.0


## It notices where a body is when it is in the same room, or smells it because it still bleeds. Where one is not any more it
## only finds out by going there.
func _mind_bodies(delta: float) -> void:
	_counts_in -= delta
	if _counts_in > 0.0 or knows_food.is_empty():
		return
	_counts_in = COUNTS_BODIES
	for one in _game.carrion.all():
		if not one.id in knows_food and one.id != _unfinished:
			continue
		if one.place == place or not lies.has(one.id) or one.is_fresh() and smells_from_here(one.place):
			lies[one.id] = [one.place, one.x]
		elif lies[one.id][0] == place and absf(lies[one.id][1] - x) < SEES_IT_GONE:
			forgets_body(one.id)
			_annoy("food")


func _knows_food(one: Carrion.Remains) -> void:
	lies[one.id] = [one.place, one.x]
	if not one.id in knows_food:
		knows_food.append(one.id)
		mood.feel("mark")


## Once a day, and for each meal, the smell of fresh blood gets through to where it is. Behind a gate it only comes as
## near as it can.
func _goes_to_blood() -> bool:
	var due := meal_due()
	if _after > 0.0 or calm > 0.0 or blood_day >= _game.clock.day and (due < 0 or due == smelled_meal) or Building.is_duct(place):
		return false
	var fresh := _game.carrion.food().filter(func(one: Carrion.Remains) -> bool: return one.is_fresh() and one.place != nest and smells_from_here(one.place) and not is_shut_out(one.place))
	if fresh.is_empty():
		return false
	blood_day = _game.clock.day
	smelled_meal = due
	_go_to_body(fresh.pick_random())
	return true


func _go_to_body(one: Carrion.Remains) -> void:
	var at := lies_at(one)
	_go_smelling(at[0], at[1])


func _go_smelling(where: String, at_x: float) -> void:
	_floor = _game.building.floor_of(where)
	if _floor != lives_on:
		_visit = maxf(_visit, VISITS.y)
	heard_in = where
	heard_x = at_x
	_come_as_near_as_it_can()
	_goal_in = heard_in
	_goal = heard_x
	_looks = 0
	_to_blood = true


## Bodies and blood it smells on its own floor and on the next ones.
func smells_from_here(where: String) -> bool:
	return absi(_game.building.floor_of(where) - _game.building.floor_of(place)) <= 1


## With nothing left that it knows of it looks for a body, the hungrier the harder. On the same floor it smells one
## sooner than on another. Any fresh blood will do to begin with.
func _looks_for_food() -> bool:
	if hunger.level < Hunger.LOOKS or _food_rests > 0.0 or _after > 0.0 or calm > 0.0 or Building.is_duct(place) or _food():
		return false
	_food_rests = FOOD_RESTS * (0.5 if hunger.is_hungry() else 1.0)
	var building := _game.building
	for one in _game.carrion.food():
		if not one.id in knows_food and smells_from_here(one.place) and not is_shut_out(one.place) and (one.place == place or not _route(place, x, one.place, one.x).is_empty()) and randf() < (0.6 if building.floor_of(one.place) == building.floor_of(place) else 0.25) * (1.5 if hunger.is_hungry() else 1.0):
			_go_to_body(one)
			return true
	if not hunger.is_hungry():
		return false
	var best := {}
	var where := ""
	for path: String in _game.traces.marks:
		if not _game.building.knows(path) or not smells_from_here(path) or is_shut_out(path):
			continue
		for mark: Dictionary in _game.traces.in_place(path):
			if mark.kind == "blood" and mark.n > read_to(Traces.whose(mark)) and _game.traces.smell(mark) > (_game.traces.smell(best) if best else Traces.FAINT):
				best = mark
				where = path
	if best and building.knows(where) and not _route(place, x, where, best.x).is_empty():
		_go_smelling(where, best.x)
		return true
	return false


func _reach_blood() -> void:
	_to_blood = false
	if place != _goal_in: # as near as it gets
		finds_shut(_goal_in)
	_game.sounds.play_from(place, "mimic_breath", _game, x, 0.8)
	var one := _game.carrion.near(place, x, 70.0)
	if one and one.is_food():
		_knows_food(one)
		if one.id == _unfinished and not is_feeding_time() and _start_dragging(one):
			return
		if _eats_here():
			if is_feeding_time():
				_settle_down()
				return
		elif _start_dragging(one):
			return
	_listen(randf_range(4.0, 7.0))


## It came across it. Sometimes it takes it along.
func _takes_body() -> bool:
	if place == nest or _to_blood or _after > 0.0:
		return false
	var one := _game.carrion.near(place, x, 200.0)
	if one == null or not one.is_food():
		_met_body = ""
		return false
	if absf(one.x - x) > (60.0 if one.moved else 40.0) or _met_body == one.id:
		return false
	_met_body = one.id
	_knows_food(one)
	if one.moved and one.is_fresh() and not _eats_here(): # it was interrupted
		_reach_blood()
		return true
	if randf() > (0.9 if one.moved else DRAGS):
		return false
	return _start_dragging(one)


func _start_dragging(one: Carrion.Remains) -> bool:
	if one == null or _game.converts.drags(one) or _route(place, x, nest, _body_at()).is_empty() and place != nest:
		return false
	_dragged = one
	if _unfinished != one.id:
		_unfinished = one.id
		_interrupted = 0
	var there := _game.carrion.all().filter(func(other: Carrion.Remains) -> bool: return other.place == nest and other != one).size()
	_drags_to = _body_at() + BODIES_APART[there % BODIES_APART.size()]
	state = State.DRAG
	_way_for = []
	_drag_mark = 0.0
	_drag_sound = 0.0
	return true


## Whatever came in between, it goes back to the body it was dragging, and takes hold of it again. Only not while it is
## after somebody, or keeps away from them.
func _takes_it_up_again() -> bool:
	if _unfinished == "" or _after > 0.0 or calm > 0.0 or is_hurt():
		return false
	var one := _game.carrion.called(_unfinished)
	var at := lies_at(one) if one else []
	if one == null or not one.is_food() or at[0] == nest or is_shut_out(at[0]) or _interrupted > GIVES_BODY_UP or at[0] != place and _route(place, x, at[0], at[1]).is_empty():
		_unfinished = ""
		return false
	_interrupted += 1
	if one.place == place and absf(one.x - x) < 60.0 and _start_dragging(one):
		return true
	state = State.ROAM
	_go_to_body(one)
	return true


func _drag(delta: float) -> void:
	if _dragged == null or not is_instance_valid(_dragged.body):
		_dragged = null
		_next_walk()
		return
	_play("walk")
	var from := place
	var was := x
	var there := _move(_drags_to, nest, DRAG_SPEED, delta)
	if state != State.DRAG:
		return
	var goes := signf(x - was)
	if place != from: # through the door with it
		_game.carrion.put(_dragged, place, clampf(x, 40.0, _game.building.width(place) - 40.0)) # out of a hole it comes from behind the wall
		_drag_mark = 0.0
	elif goes != 0.0:
		var behind := clampf(x - goes * BEHIND, 40.0, _game.building.width(place) - 40.0)
		_game.carrion.put(_dragged, place, move_toward(_dragged.x, behind, DRAG_SPEED * 2.5 * delta))
		facing = -goes # backwards, with both hands on it
		_drag_mark -= absf(x - was)
		if _drag_mark <= 0.0:
			_drag_mark = DRAG_MARKS
			var fresh := _dragged.is_fresh()
			_game.traces.add_strange(place, _dragged.x, "smear" if fresh else "drag", 0.95 if fresh else 0.85, -goes, 0.0, _dragged.id)
		_drag_sound -= delta
		if _drag_sound <= 0.0:
			_drag_sound = DRAG_SOUNDS * randf_range(0.9, 1.2)
			_game.sounds.play_from(place, "drag" if _game.sounds.has_sound("drag") else "soft", _game, x, 0.75)
			if not _said_drag and _game.building.carry(place, x, 0.75, _game.level.scene_file_path, _game.survivor.world_x)[0] > 0.08:
				_said_drag = true
				_game.say("Something heavy is being dragged along.")
	if there:
		_said_drag = false
		if place == nest:
			_unfinished = ""
		_dragged = null
		_next_walk()


## Whoever comes near its food while it is there disturbs it.
func _mind_food(delta: float) -> void:
	var survivor := _game.survivor
	if not is_here() or not _has_them(JUST_NOW) or _grace > 0.0 or state in [State.AWAY, State.GRAB, State.HURT, State.HUNT, State.SLEEP, State.OFF, State.LURE, State.WARN, State.FLEE, State.CHARGE, State.WITHDRAW, State.LASH] or gap() > GUARDS_FROM or survivor.is_hidden() or survivor.crouching and gap() > GUARDS and _game.exposure() < 0.4:
		_guarded = maxf(0.0, _guarded - delta * 0.5)
		return
	var one := _game.carrion.near(place, survivor.world_x, GUARDS)
	if one == null or not one.is_food() or not one.id in knows_food:
		_guarded = maxf(0.0, _guarded - delta * 0.5)
		return
	if _guarded == 0.0:
		_game.sounds.play_from(place, "mimic_hunts", _game, x, 0.6)
	_guarded += delta
	if _guarded > WARNS_OFF:
		_guarded = 0.0
		_be_disturbed()


## It has eaten, and nobody is near it or what is left.
func _lets_be() -> bool:
	return hunger.is_fed() and met > 0 and not is_angry() and _chase <= 0.0 and _guarded == 0.0 and _thinks_they_are_here() and _to_them() > LETS_BE


## What anybody can see of that: fresh blood down its front, and it only strolls along.
func looks_fed() -> bool:
	return hunger.is_fed() and not is_angry() and state in [State.ROAM, State.LISTEN, State.LEAVE, State.FEED, State.SLEEP, State.OFF] and not looks_human()


## Somebody is right there, and it wants nothing of them now: it stops, looks at them, and goes on.
func look_over(one: Person) -> void:
	if one.mind and one.mind.senses.has(Mind.IT) and hunger.is_fed():
		one.mind.learn("fed", 0.5)
	_looks_over = LOOKS_THEM_OVER
	_looks_over_x = one.x
	if is_here() and is_looked_at() and hunger.is_fed() and _spared_day != _game.clock.day:
		_spared_day = _game.clock.day
		_game.say("It has eaten. It let them be.")


## For so many seconds, and where they are.
const LOOKS_THEM_OVER := 1.5
var _looks_over := 0.0
var _looks_over_x := 0.0


var _shot_by_men := false


## It has seen them, and goes on.
func _let_them_be() -> void:
	_lose_interest()
	_spared = 6.0
	if gap() < 640.0 and is_here() and _spared_day != _game.clock.day:
		_spared_day = _game.clock.day
		_game.say("It has eaten. It let me be.")


## What somebody who watches it would write down.
func seen_doing() -> String:
	if habit() != "":
		return habit()
	if _spared > 0.0:
		return "fed, and let me be"
	return "restless. Hungry" if hunger.is_hungry() and state in [State.ROAM, State.LISTEN, State.SEARCH, State.TRACK] else ""


## Having seen them, it does not let go for a while.
func _mind_meeting(delta: float) -> void:
	_after = maxf(0.0, _after - delta)
	_siege_rests = maxf(0.0, _siege_rests - delta)
	if state != State.LURK:
		_besieges = false
	if not is_here() or not _has_them(LOSES_THEM) or not state in [State.WATCH, State.STALK, State.HUNT, State.GRAB]:
		_met_rests = maxf(0.0, _met_rests - delta)
		return
	if _met_rests <= 0.0:
		met += 1
		if met == 1:
			_chase = CHASES.y
			_scream()
	_met_rests = MEETS_AGAIN
	_after = maxf(_after, AFTER.x + AFTER.y * boldness())
	_visit = maxf(_visit, _after) # it goes where they go
	_floor = _game.building.floor_of(place)


## They are somewhere around the place where it last knew them: this hall, or the next one.
func _look_elsewhere() -> bool:
	var building := _game.building
	var section := building.section_of(heard_in)
	var floor_number := building.floor_of(heard_in)
	if not Building.HALLS.has(floor_number) or floor_number == 26:
		return false
	var ring: Array = Building.HALLS[floor_number]
	var at := ring.find(Building.short(section))
	if at < 0:
		return false
	var steps := [0, _round, -_round]
	steps.shuffle()
	for step: int in steps:
		var hall := Building.place(ring[posmod(at + step, ring.size())])
		var goal := randf_range(120.0, building.width(hall) - 120.0)
		if hall == building.section_of(place) or _shuns(hall) or _route(place, x, hall, goal, true).is_empty():
			continue
		_floor = floor_number
		_visit = maxf(_visit, _after)
		_goal_in = hall
		_goal = goal
		_closet = null
		_looks = 0
		_search = 0.0
		_stretch[3] = 0.0
		_door_to_check = ""
		state = State.ROAM
		return true
	return false


## The other floors, up or down, but no more than JUMPS away from home. It goes to look by itself, more often the better it
## knows whoever lives there, and rather where it has been loud lately.
func _goes_up() -> bool:
	var hungry := hunger.is_hungry()
	if _floor != lives_on or _just_home > 0.0 or met < 1 and curiosity < 0.3 and not hungry and _game.clock.day < 2 or randf() > 0.32 + 0.25 * boldness() + 0.25 * curiosity + (0.3 if hungry else 0.0) + 0.2 * minf(1.0, _noise_elsewhere()):
		return false
	var building := _game.building
	var worth := {}
	for there: int in Building.HALLS:
		var first: Array = Building.at_stairs(there) if there != lives_on and absi(there - lives_on) <= JUMPS else []
		var known: bool = first and not _route(place, x, Building.place(first[0]), first[1], true).is_empty()
		if known:
			worth[there] = (0.25 if there == 26 else 1.0) + NOISE_DRAWS * floor_noise.get(there, 0.0)
	if worth.is_empty():
		return false
	var pick: float = randf() * worth.values().reduce(func(a: float, b: float) -> float: return a + b)
	for there: int in worth:
		pick -= worth[there]
		if pick <= 0.0:
			_floor = there
			break
	_visit = randf_range(VISITS.x, VISITS.y) * (1.0 + boldness())
	return _floor != lives_on


func _noise_elsewhere() -> float:
	var all := 0.0
	for there: int in floor_noise:
		all += floor_noise[there] if there != lives_on else 0.0
	return all


## From door to door on that floor, until one of them smells of them.
func _seeks_home() -> bool:
	var building := _game.building
	var home_floor := building.floor_of(APARTMENT)
	var home_hall := building.section_of(APARTMENT)
	if met < SEEKS_HOME and curiosity < 0.6 or knows_home() or building.floor_of(place) != home_floor or not building.is_hall(place) or randf() > 0.5 + 0.35 * boldness():
		return false
	if home_known >= HOME_TELLS * 0.5 and _home_rests <= 0.0 and randf() < COMES_BACK and (not building.is_barred(place, x, Building.ROOMS.office_apartment[2]) if place == home_hall else _is_free(_route(place, x, home_hall, Building.ROOMS.office_apartment[2]))): # that door smelled of somebody
		_goal_in = home_hall
		_goal = Building.ROOMS.office_apartment[2]
		_door_to_check = APARTMENT
		return true
	var here := _new_doors(place).filter(func(way: Array) -> bool: return not building.is_barred(place, x, way[1]))
	if here:
		var way: Array = here.pick_random()
		_goal_in = place
		_goal = way[1]
		_door_to_check = way[0]
		return true
	for only_on: int in ([home_floor] if randf() < STAYS_ON_FLOOR else [home_floor, -1]): # this hall is done, so on to one that is not, the near ones first
		for short: String in Building.HALLS[home_floor]:
			var hall := Building.place(short)
			if hall == place or _shuns(hall):
				continue
			for way: Array in _new_doors(hall):
				if not _route(place, x, hall, way[1], true, only_on).is_empty():
					_goal_in = hall
					_goal = way[1]
					_door_to_check = way[0]
					return true
	_checked.clear() # all of them once, then from the beginning
	return false


func _new_doors(hall: String) -> Array:
	return _game.building.ways(hall).filter(func(way: Array) -> bool: return way[3] == Building.Way.DOOR and not way[0] in _checked)


func _check_door() -> void:
	_checked.append(_door_to_check)
	var tells := not _game.traces.near(place, x, SEEKS_WITHIN, 0, "player" if _door_to_check == APARTMENT else "").is_empty() or _heard_there.has(_door_to_check) or _is_lit(_door_to_check)
	if _door_to_check == APARTMENT and tells:
		_learn_home()
	if tells and _door_between(place, _door_to_check) == "" and not _is_lit(_door_to_check): # somebody goes in and out here
		_looks = randi_range(LOOKS.x, LOOKS.y)
		_goal_in = _door_to_check
		_goal = _game.building.width(_door_to_check) / 2.0
		_door_to_check = ""
		state = State.ROAM
		return
	_door_to_check = ""
	_listen(randf_range(2.5, 4.0))


## From 1 to 5. It gets cleverer with what it learns.
func intelligence() -> int:
	var grown := (abilities.size() - int(has_ability("calls"))) / CLEVERER_EVERY if Cast.of("father", "grows") else 0
	return mini(int(Cast.of("father", "intelligence")) + grown, Stats.MOST)


## The number of the last mark that it has read of somebody, or no longer cares for. That it is done with the survivor for now says
## nothing about the others.
func read_to(who: String) -> int:
	return maxi(_followed if who == "player" else 0, _read_to.get(who, 0))


## Goes after somebody whose marks are around here, or only after `who`. False when there are none that it has not followed yet.
func _take_up_trail(reach := SMELLS, who := "") -> bool:
	if calm > 0.0 or _lured:
		return false
	var mark := _picks_trail(reach, who)
	if mark.is_empty():
		return false
	_trail_of = Traces.whose(mark)
	_keen = 0.0
	_smell_blood(mark)
	_way_in = ""
	_turns_back = []
	_trail_to = {place = mark.get("place", place), x = mark.x, n = mark.n, mark = mark}
	_sniff = 0.0
	state = State.TRACK
	return true


## Of all whose marks it smells here, it goes after the one it is following already, if that was not long ago, else after the
## freshest. Whoever bleeds is easy prey. The dead that it knows of are left alone. On a day on which it lets residents live it still
## goes after their trails, to find out where they are.
## It notices a trail wherever it crosses it, see Trails.
func _picks_trail(reach: float, only := "") -> Dictionary:
	var best := {}
	var least := INF
	var trails := _game.traces.trails
	var each := trails.near_each(place, x, reach, _followed, _read_to)
	for who: String in each:
		var mark: Dictionary = each[who]
		if who == "player": # from mark to mark, it does not see all of that line at once
			mark = trails.starts_at(place, x, reach, _followed_you()).merged({bled = mark.bled})
		if only and who != only or _knows_dead(who) or progress.lets_be(who) or not Stats.notices(intelligence(), mark.kind, _game.traces.age(mark)) or _leaves_be(who):
			continue
		var old := maxf(0.0, Stats.read(intelligence(), _game.traces.age(mark), mark.side, Stats.seed_of(mark)).age)
		old -= (KEEPS_TO if who == _trail_of else 0.0) + EASY_PREY * trails.wet(mark)
		if old < least or old == least and mark.n > best.n:
			least = old
			best = mark
	return best


func _followed_you() -> int:
	return read_to("player")


## The soldiers, while it has had enough of them.
func _leaves_be(who: String) -> bool:
	return (is_hurt() or _game.traces.now() < _leaves_men_until) and _game.squad.everybody().any(func(man: Soldier) -> bool: return man.id_of() == who)


func _knows_dead(who: String) -> bool:
	return knows_food.has("folk:" + who) or knows_food.has("fallen:" + who)


func _smell_blood(mark: Dictionary) -> void:
	_keen = maxf(_keen * 0.6, _game.traces.trails.wet(mark) if mark.has("bled") else (_game.traces.wet(mark) if mark.kind == "blood" else 0.0))


## From mark to mark. Where the next one is missing, somebody wiped it away, or stopped leaving any.
func _track(delta: float) -> void:
	if _sniff > 0.0:
		_play("listen")
		_sniff -= delta
		if _sniff > 0.0:
			return
		var on := _next_mark()
		if on.is_empty():
			_end_of_trail()
			return
		if _goes_wrong(on):
			return
		_smell_blood(on[1])
		_trail_to = {place = on[0], x = on[1].x, n = on[1].n, mark = on[1]}
	_play("walk")
	if _wants_it_dark():
		return
	if _move(_trail_to.x, _trail_to.place, lerpf(TRACKS, TRACKS_BLOOD, _keen), delta) and state == State.TRACK:
		if place != _trail_to.place: # no way through
			_find_vent(TRAIL_TO_VENT)
			_read_to[_trail_of] = _trail_to.n
			_begin_search()
			return
		if _trail_to.has("mark"):
			_read(_trail_to.mark)
		_read_to[_trail_of] = maxi(read_to(_trail_of), _trail_to.n)
		_sniff = lerpf(SNIFFS, SNIFFS_BLOOD, _keen)
		_examined += 1
		if _is_going_round():
			return
		if _examined % EXAMINES_EVERY == 1 and fury <= 0.0:
			_sniff = EXAMINES
			_game.sounds.play_from(place, "soft", _game, x, 0.3)
		_time = 0.0
		_warm(place, 0.08)
		roused = maxf(roused, 0.3)
		if _game.building.is_hall(place):
			_learn(place)


## So many marks one after the other, all within so many pixels, and it stops sniffing at them.
const ROUND_MARKS := 7
const ROUND_WITHIN := 120.0
## Where it began to count them, and how many it has read since: [place, x, how many].
var _round_here := ["", 0.0, 0]


## Whoever walks to and fro there, or behind the wall, leaves new marks faster than it reads them. That leads nowhere: it takes
## the trail to end here and looks around.
func _is_going_round() -> bool:
	if _round_here[0] != place or absf(_round_here[1] - x) > ROUND_WITHIN:
		_round_here = [place, x, 0]
	_round_here[2] += 1
	if _round_here[2] < ROUND_MARKS:
		return false
	_round_here = ["", 0.0, 0]
	_read_to[_trail_of] = _game.traces.count
	calm = maxf(calm, ItsProgress.RESTS)
	heard_x = x
	heard_in = place
	_begin_search()
	return true


## Where the trail of this one person goes on, as far as it can tell. Wiped marks only tell the cleverest something.
func _next_mark() -> Array:
	if _turns_back:
		var back := _turns_back
		_turns_back = []
		if back[1].n > read_to(_trail_of) and _game.traces.trails.line_in(back[0], _trail_of, read_to(_trail_of)):
			return back
	var on := _game.traces.next(place, x, read_to(_trail_of), _trail_of) if _trail_of == "player" else _game.traces.trails.next(place, x, read_to(_trail_of), _trail_of)
	if on and not Stats.notices(intelligence(), on[1].kind, _game.traces.age(on[1])):
		on = []
	return on if on else _game.traces.next_covered(place, x, read_to(_trail_of), intelligence(), _trail_of)


## In each place it has to find out once which way they went. If it gets that wrong it goes the other way for a stretch,
## finds nothing there, and comes back.
func _goes_wrong(on: Array) -> bool:
	if _way_in == place:
		return false
	_way_in = place
	if Stats.finds_way(intelligence(), _game.traces.age(on[1])):
		return false
	var ahead: float = signf(on[1].x - x) if on[0] == place else knows.get(Traces.whose(on[1]), {}).get("side", 0.0)
	if ahead == 0.0:
		return false
	var to := clampf(x - ahead * randf_range(WRONG_WAY.x, WRONG_WAY.y), 60.0, _game.building.width(place) - 60.0)
	if absf(to - x) < WRONG_WAY_LEAST or _game.building.is_barred(place, x, to):
		return false
	_turns_back = on
	_trail_to = {place = place, x = to, n = read_to(_trail_of)}
	return true


## The mark is gone, and what it says is known. Whatever is older than that no longer matters.
func _read(mark: Dictionary) -> void:
	_read_to[Traces.whose(mark)] = maxi(read_to(Traces.whose(mark)), mark.n)
	var told := _game.traces.learn(place, mark)
	var read := Stats.read(intelligence(), _game.traces.age(mark), told.side, Stats.seed_of(mark))
	mood.feel("mark")
	_know(told.place, told.x, read.side, _game.traces.now() - maxf(read.age, 0.0), told.who)
	_sense_trail(told.who, told.place, told.x, _game.traces.now() - maxf(read.age, 0.0))


## Where somebody's trail leads is the last that it knows of them, as of when they were there, unless it knows better.
func _sense_trail(who: String, where: String, at_x: float, at: float) -> void:
	if who == "player" or senses.has(who) or senses.last_known(who).get("at", -INF) > at + 0.001:
		return
	senses.notice(who, where, at_x, "track")
	senses.knows[who].at = at


## Only what is newer than what it knew.
func _know(where: String, at_x: float, side: float, at := -1.0, who := "player") -> void:
	at = _game.traces.now() if at < 0.0 else at
	if knows.has(who) and knows[who].at > at:
		return
	if knows.has(who) and side == 0.0 and knows[who].place == where:
		side = knows[who].side
	knows[who] = {place = where, x = at_x, side = side, at = at}
	_guesses = 0


## No trail and nothing to hear. Where would they have gone from there? On in the same direction, to the nearest way out.
func _guess_on(who := "player") -> bool:
	if not knows.has(who) or _guesses >= GUESSES or calm > 0.0 or _lured or _game.traces.now() - knows[who].at > STALE:
		return false
	var known: Dictionary = knows[who]
	var building := _game.building
	var best := []
	var least := INF
	for way: Array in building.ways(known.place):
		if way[3] in [Building.Way.VENT, Building.Way.RISER] or building._is_chained(way, known.place) or building.is_barred(known.place, known.x, way[1]):
			continue
		var there: float = (way[1] - known.x) * (known.side if known.side != 0.0 else signf(way[1] - known.x))
		if there < -70.0 or _door_between(known.place, way[0]) != "" and way[0] != APARTMENT:
			continue
		if way[3] == Building.Way.DOOR and building.is_hall(known.place) and not _heard_there.has(way[0]) and there > 260.0: # past that door they may well have walked on
			there += 300.0
		if there < least:
			least = there
			best = way
	if best.is_empty():
		return false
	var at: float = known.at
	var into := 1.0 if best[2] < building.width(best[0]) / 2.0 else -1.0
	var count := _guesses + 1
	knows[who] = {place = best[0], x = best[2], side = into, at = at}
	_guesses = count
	_closet = null
	_looks = 0
	heard_in = best[0]
	heard_x = clampf(best[2] + into * randf_range(120.0, 320.0), 60.0, building.width(best[0]) - 60.0)
	sure = 0.6
	_floor = building.floor_of(best[0])
	_visit = maxf(_visit, VISITS.x)
	state = State.GO
	return true


## An alarm: the whole floor, hall by hall.
func alarm(where: String) -> void:
	if state in [State.AWAY, State.GRAB]:
		return
	var building := _game.building
	var section := building.section_of(where)
	var floor_number := building.floor_of(where)
	_sweep.clear()
	for short: String in Building.HALLS.get(floor_number, []):
		var hall := Building.place(short)
		if hall != section:
			_sweep.append([hall, building.width(hall) * randf_range(0.3, 0.7)])
	if state == State.SLEEP or state == State.FEED:
		_annoy("woken")
	calm = 0.0
	_after = maxf(_after, 60.0)
	unrest = 1.0
	_be_bothered(where, building.width(where) / 2.0, 1.0, true)


func _next_of_sweep() -> bool:
	while _sweep:
		var next: Array = _sweep.pop_front()
		if next[0] == place or not _route(place, x, next[0], next[1]).is_empty():
			_floor = _game.building.floor_of(next[0])
			_visit = maxf(_visit, VISITS.x)
			_after = maxf(_after, 40.0)
			_goal_in = next[0]
			_goal = next[1]
			_looks = 0
			_sweeps = true
			state = State.ROAM
			return true
	return false


## Somebody slept in here. It goes to that spot, and then it knows.
func _smells_bed() -> bool:
	var slept: Dictionary = _game.last_slept
	if slept.is_empty() or slept.place != place or _game.traces.now() - slept.hour > BED_SMELLS or place == APARTMENT and knows_home() and not is_here():
		return false
	if state in [State.HUNT, State.STALK, State.WATCH, State.DRAG, State.CRAWL]:
		return false
	_to_bed = true
	_goal_in = place
	_goal = clampf(slept.x, 60.0, _game.building.width(place) - 60.0)
	_looks = 1
	state = State.ROAM
	return true


func _find_bed() -> void:
	_to_bed = false
	mood.now.x = minf(mood.now.x + SATISFIED, maxf(mood.now.x, 0.0))
	_warm(place, KNOWS_HOME * 1.5)
	if place == APARTMENT or place == _game.building.section_of(APARTMENT):
		var knew := knows_home()
		home_known = 1.0
		_home_in = randf_range(temper.comes_home.x, temper.comes_home.y)
		if is_here() and not knew:
			_game.say("It smelled my bed. It knows.")
	_looks = 0
	if fury > 0.0:
		_listen(LISTENS)
	else:
		_walk_off() # it has found out what it wanted


func _end_of_trail() -> void:
	_find_vent(TRAIL_TO_VENT)
	for node in _level().get_children():
		if node is Closet and absf(node.position.x - x) < 60.0:
			_learn("closets")
		elif node is BalconyDoor and absf(node.position.x - x) < 90.0:
			_learn("balcony " + place)
			if has_learned("balcony " + place) and _may_wait(): # they come back this way, sooner or later
				_warm(place, 0.5)
				heard_x = x
				heard_in = place
				_listen(randf_range(WAITS_FOR_ROPE.x, WAITS_FOR_ROPE.y))
				return
	if _suspects_door() or _guess_on(_trail_of if _trail_of else "player"):
		return
	heard_x = x
	heard_in = place
	_begin_search()


## The trail of somebody else that stops in a hall most likely went through the next door on their way. It takes them to be in there,
## and while it is short of somebody it goes in, see ItsHunt.
func _suspects_door() -> bool:
	if _trail_of in ["", "player"] or not _game.building.is_hall(place) or not knows.has(_trail_of):
		return false
	var side: float = knows[_trail_of].side
	var room := ""
	var least := DOOR_AHEAD
	for way: Array in _game.building.ways(place):
		var far: float = way[1] - x
		if way[3] == Building.Way.DOOR and absf(far) < least and (far * side >= 0.0 or absf(far) < 60.0) and not _game.building.is_barred(place, x, way[1]):
			least = absf(far)
			room = Building.short(way[0])
	if room == "" or Building.place(room) == APARTMENT:
		return false
	hunt.suspect(room, ItsHunt.SMELLED)
	hunt.sleepers.add_sign(room, "door", _trail_of, knows[_trail_of].at)
	return hunt.is_short() and hunt.begin(room)


## Something it met again. After a few times it counts on it.
func _learn(habit: String) -> void:
	learned[habit] = learned.get(habit, 0.0) + (0.1 if habit.begins_with("res://") else 1.0)


func has_learned(habit: String) -> bool:
	return learned.get(habit, 0.0) >= LEARNED


func _warm(where: String, by: float) -> void:
	if _game.building.knows(where):
		heat[where] = minf(heat.get(where, 0.0) + by, KNOWS_HOME * 1.5)


## Cooking, and worse, something burnt. It gets around on the same floor.
func smell_food(where: String, by: float) -> void:
	if _game.building.knows(where) and _game.building.floor_of(where) == _game.building.floor_of(place):
		_warm(where, by)


const MINDS_SUPPLY := 0.5 # seconds
var _since_supply := 0.0


func _cool(delta: float) -> void:
	var hours := delta / _game.clock.seconds_per_hour
	for where: String in heat:
		heat[where] = maxf(0.0, heat[where] - HEAT_FADES * hours)
	home_known = maxf(0.0, home_known - HOME_FADES * hours)
	hunger.pass_time(hours, 1.0 - health_left())
	_since_supply += delta
	if _since_supply >= MINDS_SUPPLY: # it looks for a way to every body it knows of
		_mind_supply(_since_supply / _game.clock.seconds_per_hour)
		_since_supply = 0.0
	mood.pull = hunger.pull() + generators.pull()
	mood.pass_time(hours * (RESTS_FASTER if state in [State.SLEEP, State.FEED] else 1.0), state != State.SLEEP)
	_food_rests -= delta
	_meal_rests -= delta
	_spared -= delta
	_home_rests -= delta
	_home_in -= delta
	_watch_rests -= delta


## What it sees on coming in: lamps and screens left on, and what somebody ate.
func _look_round() -> void:
	_been[place] = _game.traces.now()
	if _game.building.is_hall(place):
		return
	var found := 0.0
	var things := 0
	for node in _level().get_children():
		if node is Stash:
			node._fill() # also where nobody has been yet
			things += node.items.size() - node.items.count(null)
		elif node is SideDoor and node.is_open:
			things += 100
		elif node is SwapProp and node.is_open:
			things += 1000
		if node is PixelLight and node.kind != PixelLight.Kind.DOOR_GAP and node.current_energy() > 0.0:
			found += 0.05
		elif node is Stash and node.on_floor:
			found += 0.05 * node.items.filter(func(item: Item) -> bool: return item != null and item.id in ["can", "bottle", "cloth"]).size()
	if _remembers.get(place, things) != things: # somebody took something, or left a door open
		found += 0.2
	_remembers[place] = things
	_find_vent(INF, true)
	_notice_vents()
	_warm(place, minf(found, 0.4))


## A shut door between it and the trail. It stands there and listens, and mostly goes away again.
func _wait_at_door() -> void:
	state = State.LURK
	_lurk = randf_range(LURKS.x, LURKS.y) if _may_wait() else 0.0
	if met >= BESIEGES and _after > 0.0 and _siege_rests <= 0.0 and randf() < 0.5: # they have to come out some time
		_siege_rests = SIEGE_AGAIN
		_besieges = true
		_lurk = randf_range(SIEGE.x, SIEGE.y)
	_time = 0.0


func _wait_outside(delta: float) -> void:
	_play("door")
	_lurk -= delta
	var room := _door_between(place, _way_on[0]) if _way_on else ""
	_stand_in_gap(room)
	if _lurk > 0.0:
		return
	_followed = _game.traces.count
	var heard := _heard_there.has(room) or _heard_there.has(place) or fury > 0.0 and room == APARTMENT
	if room and heard and calm <= 0.0 and heat.get(room, 0.0) >= KNOWS_HOME:
		heat[room] = KNOWS_HOME * 0.5
		_start_banging(null)
		return
	if heard:
		_warm(room, 0.4)
	_next_walk()
	if state == State.ROAM: # well away from the door first, not straight back to it
		var wide: float = _game.building.width(place)
		var away := 1.0 if x < wide / 2.0 else -1.0
		if _game.building.is_barred(place, x, x + away * LEAVES_DOOR):
			away = -away
		_goal_in = place
		_goal = clampf(x + away * LEAVES_DOOR, 80.0, wide - 80.0)


## Its feet, in the light under the door.
func _stand_in_gap(room: String) -> void:
	if room == _outside:
		return
	_outside = room
	_feet.visible = room != ""
	_feet.switched_on = room != ""
	if _feet.get_parent():
		_feet.get_parent().remove_child(_feet)
	if room == "" or not _game.is_loaded(room):
		return
	var inside := _game.place_called(room)
	_feet.position = Vector2(Building.ROOMS[Building.short(room)][3], inside.floor_top - 2.0)
	inside.add_child(_feet)


## It has found somebody in a closet before.
func _open_closet(delta: float) -> void:
	_wait -= delta
	_play("door")
	if _wait > 0.0:
		return
	_closet.open()
	_game.sounds.play_from(place, "door", _game, x, 0.7)
	if is_here() and _game.survivor.is_hiding() and absf(_game.survivor.world_x - _closet.position.x) < 30.0:
		_grab()
		return
	if _closet.leads_to and _game.level.scene_file_path == _closet.leads_to and _game.survivor.is_free(): # in after them
		place = _closet.leads_to
		x = Building.behind(Building.short(place))[2]
		_closet.shut()
		_closet = null
		_learn("closets")
		state = State.HUNT
		return
	_closet.shut()
	_listen(1.5)


## Broken words: something the survivor said, not quite right.
func _talk(delta: float) -> void:
	if not state in [State.STALK, State.LURK, State.SEARCH] or not is_here() and state != State.LURK:
		return
	_to_talk -= delta
	if _to_talk <= 0.0:
		_to_talk = randf_range(TALKS.x, TALKS.y)
		_game.hear_words(place, x)


## The last sound was something thrown. That fools it every time, but each time it searches there a little shorter.
func was_thrown(_side: float) -> void:
	if sounds.is_empty() or sounds[-1][3] > 0.0 or state == State.AWAY:
		return
	_learn("throws")


func _listen(seconds: float) -> void:
	state = State.LISTEN
	_wait = seconds
	_time = 0.0


func _stand(delta: float) -> void:
	_play("listen")
	_wait -= delta
	if _wait > 0.0:
		return
	if sure > 0.0:
		state = State.GO
	elif _search > 0.0:
		_next_spot()
	else:
		_next_walk()


## The next stretch of its rounds: from hall to hall, now and then back, sometimes to its nest.
## It has no business in the light.
func _next_walk() -> void:
	if _heals_here and is_hurt() and place == nest: # it has eaten, and is not whole yet
		state = State.SLEEP
		return
	if _beaten or not _lured and hunt.keeps_off(place): # home, before anything else
		_begin_withdrawal()
		return
	if revenge.goes_on():
		return
	_chooses_walk()
	if state == State.ROAM and not _lured and hunt.keeps_off(_goal_in):
		_floor = lives_on
		_goal_in = nest
		_goal = _sleeps_at()


func _chooses_walk() -> void:
	if nosy.is_on():
		nosy.leaves()
		return
	_to_bed = false
	_to_blood = false
	_sweeps = false
	if not _lured and (sabotage.goes_on() or generators.goes_on()):
		return
	if _lured:
		_move_on()
		return
	if _sweep and _next_of_sweep():
		return
	var building := _game.building
	_dare = 0.0
	_door_to_check = ""
	if Building.is_duct(place):
		_leave_duct()
		return
	if hunt.comes_back() or _takes_it_up_again():
		return
	if _after <= 0.0 and _trouble > HAD_ENOUGH * (1.0 + boldness()) or _floor != lives_on and _visit <= 0.0:
		state = State.LEAVE
		return
	state = State.ROAM
	if _looks > 0 and place == _goal_in and not building.is_hall(place):
		_looks -= 1
		_look_about()
		return
	_looks = 0
	if _game.converts.turning.sends_father():
		return
	if is_feeding_time() and _goes_to_blood():
		return
	var due := _due_at() if calm <= 0.0 or place == nest or not _thinks_in() == place else []
	if due and calm <= 0.0 and _route(place, x, due[0], due[1], true) or due and place == due[0]:
		_floor = building.floor_of(due[0])
		if _floor != lives_on:
			_visit = maxf(_visit, VISITS.y)
		_goal_in = due[0]
		_goal = due[1]
		return
	if _goes_below and calm <= 0.0 and _after <= 0.0:
		var down := way_down()
		if place == down[0] and absf(x - down[1]) < 10.0:
			_go_below()
			return
		if not _route(place, x, down[0], down[1]).is_empty() or place == down[0]:
			_floor = lives_on
			_goal_in = down[0]
			_goal = down[1]
			return
	if _shuns(place) and _out_of_the_light():
		return
	if calm > 0.0:
		if _lingered[1] > LINGERS * 2.0 and building.floor_of(place) != lives_on: # it wants to get away and can't, so through the door if need be
			state = State.LEAVE
		elif not _goes_on():
			_keep_away()
		return
	if fury > 0.0 and _goes_to_their_home() or _migrates() or _moves_nest() or _climbs_in():
		return
	if _goes_to_blood() or _looks_for_food() or hunt.sets_out():
		return
	if _after > 0.0 and randf() < 0.7 and _look_elsewhere():
		return
	if hunt.shaft.sets_out() or _pays_look() or _comes_by_vent() or _takes_a_vent() or _seeks_home() or _looks_onto_roof():
		return
	_goes_up()
	if _goes_to_their_home() or _goes_where_it_is_warm() or _goes_on():
		return
	if _begins_trap():
		return
	if _searches_a_room():
		return
	if _patrols():
		return
	var ring: Array = Building.HALLS[_floor]
	var here := ring.find(Building.short(building.section_of(place)))
	if here < 0: # on the way to the other floor, whose first hall is the one at the stairs
		_goal_in = Building.place(Building.at_stairs(_floor)[0])
	elif _floor == lives_on and randf() < LOOKS_AFTER_NEST:
		_goal_in = nest
		_goal = _sleeps_at()
		return
	else:
		if randf() < 0.2:
			_round = -_round
		_goal_in = Building.place(ring[posmod(here + (_round if randf() < 0.75 else 0), ring.size())])
		if _shuns(_goal_in):
			_round = -_round
			_goal_in = Building.place(ring[posmod(here + _round, ring.size())])
			if _shuns(_goal_in):
				_goal_in = Building.place(ring[here])
	_goal = randf_range(80.0, building.width(_goal_in) - 80.0)
	for i in 5: # gates and rubble may be in the way
		if _goal_in == place and not building.is_barred(place, x, _goal) or _goal_in != place and _is_free(_route(place, x, _goal_in, _goal, true)):
			return
		_goal_in = building.section_of(place)
		_goal = randf_range(80.0, building.width(_goal_in) - 80.0)
	if _goal_in != place: # at least out of the room
		_goal = clampf(Building.ROOMS[Building.home_of(Building.short(place))][2] + randf_range(-60.0, 60.0), 80.0, building.width(_goal_in) - 80.0)


## Long enough in this hall: into another one, or off this floor.
func _goes_on() -> bool:
	var building := _game.building
	if _lingered[1] < LINGERS or not building.is_hall(place):
		return false
	var ways: Array = building.ways(place).filter(func(way: Array) -> bool: return way[3] == Building.Way.CORNER and building.is_hall(way[0]) and not _shuns(way[0]) and (calm <= 0.0 or way[0] != _survivors_section()))
	ways.shuffle()
	for way: Array in ways:
		var goal := randf_range(80.0, building.width(way[0]) - 80.0)
		if building.is_barred(way[0], way[2], goal):
			goal = absf(way[2] - 90.0)
		if building.is_barred(place, x, way[1]) or building.is_barred(way[0], way[2], goal):
			continue
		_goal_in = way[0]
		_goal = goal
		return true
	if _floor == lives_on or _shut_in:
		return false
	state = State.LEAVE
	return true


## Up and down where it is, or one hall on, as long as that does not lead back to the survivor.
func _keep_away() -> void:
	var building := _game.building
	var halls := [building.section_of(place)]
	for way: Array in building.ways(halls[0]):
		if way[3] == Building.Way.CORNER:
			halls.append(way[0])
	halls = halls.filter(func(hall: String) -> bool: return hall != _survivors_section() and building.is_hall(hall) and not _shuns(hall))
	if _lingered[1] > LINGERS and halls.size() > 1:
		halls.erase(place)
	for i in 6:
		_goal_in = halls.pick_random() if halls else place
		_goal = randf_range(150.0, building.width(_goal_in) - 150.0)
		if _goal_in == place and not building.is_barred(place, x, _goal) or _goal_in != place and _is_free(_route(place, x, _goal_in, _goal, true)):
			return
	_goal_in = place
	_goal = x


## When the first (0) and the second meal (1) of the day begins.
func meal(which: int) -> float:
	return MEALS[which] + meals_moved[which]


## From when to when it lies in its nest.
func rests() -> Vector2:
	var up := meal(0) - UP_BEFORE
	return Vector2(up - RESTS, up)


func is_asleep_time() -> bool:
	var hour: float = _game.clock.hour
	if is_hurt():
		return true
	if hunt.is_out() or hunt.is_desperate() and hunt.can_find_somebody():
		return false
	if state != State.SLEEP and (_unfinished or _game.building.floor_of(place) != lives_on): # whatever it has begun comes first
		return false
	return not hunger.is_hungry() and hour < rests().y and (hour >= rests().x or _game.clock.day == 1 and hour >= 7.0)


## The meal it is time for, counted from the first day on, or -1. It does not have one twice.
func meal_due() -> int:
	for i in 2:
		var since: float = _game.clock.hour - meal(i)
		if since >= 0.0 and since < MEAL_WAITS and last_meal != _game.clock.day * 2 + i:
			return _game.clock.day * 2 + i
	return -1


func is_feeding_time() -> bool:
	return meal_due() >= 0 or hunger.is_hungry()


## Where it is now it sleeps or eats.
func _settle_down() -> void:
	state = State.SLEEP if is_asleep_time() else State.FEED
	_time = 0.0
	_meal_left = MEAL_TAKES * _game.clock.seconds_per_hour
	_eats_until_whole = false
	if state == State.SLEEP:
		return
	_meal = _game.carrion.near(place, x, 90.0, true)
	if _meal == null or not _meal.is_food():
		_next_walk()
		return
	_meal_left = nosy.meal_left(_meal, _meal_left)
	if _meal.body.bagged: # the same, and it takes a moment longer
		_game.sounds.play_from(place, "tears" if _game.sounds.has_sound("tears") else "soft", _game, x, 0.8)
		_meal.body.tear()
		_annoy("food")
	elif _meal.body.covered: # somebody was at its food
		_meal.body.covered = false
		_meal.body.queue_redraw()
		_annoy("food")


## Where it belongs at this hour, [place, x], or [].
func _due_at() -> Array:
	if _after > 0.0 or _meal_rests > 0.0: # not now
		return []
	if is_asleep_time():
		return [nest, _sleeps_at()]
	var food := _food() if is_feeding_time() else null
	if food and not hunger.is_hungry() and absi(_game.building.floor_of(lies_at(food)[0]) - _game.building.floor_of(place)) > 1: # it can wait
		return []
	return [lies_at(food)[0], beside(food)] if food else []


## Where it stands to feed on one, or to work on it: on whichever side there is room.
func beside(one: Carrion.Remains) -> float:
	var at := lies_at(one)
	var level := _game.place_called(at[0])
	var left: float = at[1] - FEEDS_BESIDE
	return clampf(left if left > level.walk_from else at[1] + FEEDS_BESIDE, level.walk_from, level.walk_to)


## What it is busy with, for whoever watches it: "asleep", "eating" or "".
func habit() -> String:
	return {State.SLEEP: "asleep", State.FEED: "eating"}.get(state, "")


var _eats_until_whole := false


## A body in its nest makes it heal faster. True while it goes there or eats.
func _eats_to_heal(delta: float) -> bool:
	var food := _food()
	if food == null or food.place != nest or place != nest:
		return false
	_play("walk")
	if _move(food.x, nest, GOES, delta) and place == nest:
		_meal = food
		_meal_left = MEAL_TAKES * _game.clock.seconds_per_hour
		_eats_until_whole = true
		_time = 0.0
		state = State.FEED
	return true


func _sleep(delta: float) -> void:
	_play("idle")
	if _gets_up():
		return
	if _heals_here and is_hurt() and not hunger.is_fed() and _eats_to_heal(delta):
		return
	if not is_asleep_time():
		_next_walk()


func _feed(delta: float) -> void:
	_play("eat")
	if _gets_up():
		return
	if _meal == null or not is_instance_valid(_meal.body) or _meal.place != place:
		_next_walk()
		return
	_face(_meal.x)
	_chew -= delta
	if _chew <= 0.0:
		_chew = CHEWS * randf_range(0.7, 1.5)
		_game.sounds.play_from(place, "tears" if _game.sounds.has_sound("tears") else "soft", _game, x, 0.5)
		_game.traces.add_strange(place, _meal.x + randf_range(-26.0, 26.0), "smear", 0.8, 0.0, 0.0, _meal.id)
	_meal_left -= delta
	if _eats_until_whole and not is_hurt() and not hunger.is_hungry(): # it has other things to do
		_meal_left = 0.0
	var more := hunger.eat(_meal.body, delta / (MEAL_TAKES * _game.clock.seconds_per_hour))
	if _meal_left > 0.0 and more:
		return
	last_meal = maxi(last_meal, meal_due())
	if not more:
		has_eaten_up()
	if not more or place == nest or randf() > DRAGS * (1.0 - mood.now.y) or not _start_dragging(_meal):
		_next_walk()


## Hungry, with nothing left to eat, it hunts for a day or two. Then it is time for a new body.
func _mind_supply(hours: float) -> void:
	if not hunger.is_hungry() or _food():
		hungry_for = 0.0
		_goes_below = false
		return
	if hungry_for == 0.0:
		goes_after = randf_range(Hunger.HUNTS.x, Hunger.HUNTS.y)
	hungry_for += hours
	_goes_below = hungry_for >= goes_after and hunt.has_no_hope()


## Down the stairs of its own floor. Nobody sees where it goes from there.
func _go_below() -> void:
	if is_here():
		_listen(3.0)
		return
	_forget()
	_goes_below = false
	hungry_for = 0.0
	state = State.AWAY
	visible = false
	gone_until = _game.traces.now() + randf_range(Hunger.GONE.x, Hunger.GONE.y)


## Up again, with something heavy behind it that still bleeds.
func _come_up() -> void:
	gone_until = 0.0
	_forget()
	place = way_down()[0]
	x = way_down()[1]
	_floor = lives_on
	var one := _new_body(place, x)
	_knows_food(one)
	if not _start_dragging(one):
		_next_walk()


## Where new bodies come from: nobody has been where it finds them, they are simply there.
func _new_body(where: String, at_x: float) -> Carrion.Remains:
	return _game.carrion.leave(where, at_x, NEW_BODIES.pick_random())


## Hours in which nobody looked: it got hungrier, and had the meals that fell into them. Not one that it is at now.
func _live_on(hours: float) -> void:
	var now: float = _game.clock.day * 24.0 + _game.clock.hour
	var at := now - hours
	while at < now:
		var step := minf(0.5, now - at)
		at += step
		if gone_until > 0.0: # it came back in the meantime, and the body is where it wanted it
			if at < gone_until:
				continue
			gone_until = 0.0
			state = State.ROAM
			_knows_food(_new_body(nest, _body_at()))
		hunger.pass_time(step)
		_mind_supply(step)
		if _goes_below:
			_goes_below = false
			hungry_for = 0.0
			state = State.AWAY
			visible = false
			gone_until = at + randf_range(Hunger.GONE.x, Hunger.GONE.y)
			continue
		var had := -1
		for i in 2:
			var which := int(at / 24.0) * 2 + i
			if fmod(at, 24.0) >= meal(i) and fmod(at, 24.0) < meal(i) + MEAL_WAITS and which > last_meal and which != meal_due():
				had = which
		if had >= 0 or hunger.is_hungry():
			var food := _food()
			if food:
				hunger.eat(food.body, 1.0)
				last_meal = maxi(last_meal, had)


## In the dark, and when it is sure of itself, it eats where the body lies.
func _eats_here() -> bool:
	return mood.now.y > EATS_OUT and not _is_lit(place) and roused < 0.3


## The survivor slept for so long. It is where the clock says by now, but never with them or outside their door.
func pass_hours(hours: float) -> void:
	if state == State.AWAY and gone_until <= 0.0:
		return
	_forget()
	_healed_meanwhile(hours)
	place = starts()
	x = 600.0
	heard_in = place
	for where: String in heat:
		heat[where] = maxf(0.0, heat[where] - HEAT_FADES * hours)
	home_known = maxf(0.0, home_known - HOME_FADES * hours)
	mood.pass_time(hours, true)
	hunt.welds.pass_hours(hours)
	_live_on(hours)
	if gone_until > 0.0:
		return
	var building := _game.building
	var home := _game.level.scene_file_path
	_migrates()
	var due := _due_at()
	if due and due[0] != home and due[0] != _survivors_section():
		place = due[0]
		x = due[1]
		_floor = building.floor_of(place)
		_visit = VISITS.y
		_settle_down()
		return
	var halls: Array = Building.HALLS[lives_on].map(func(hall: String) -> String: return Building.place(hall)).filter(func(hall: String) -> bool: return hall != _survivors_section() and not building.is_bright(hall))
	place = halls.pick_random() if halls else starts()
	x = building.width(place) * randf_range(0.3, 0.7)
	_floor = lives_on
	_next_walk()


## While the survivor slept it came as far as the hall outside, and stands there. It heard nothing yet.
func come_near(where: String, at_x: float) -> void:
	var room := Building.home_of(Building.short(where))
	var hall := _game.building.section_of(where)
	place = hall
	x = clampf(Building.ROOMS[room][2] + (260.0 if randf() < 0.5 else -260.0), 80.0, _game.building.width(hall) - 80.0) if Building.ROOMS.has(room) else clampf(at_x + (620.0 if at_x < _game.building.width(hall) / 2.0 else -620.0), 60.0, _game.building.width(hall) - 60.0)
	_floor = _game.building.floor_of(hall)
	_next_walk()
	roused = maxf(roused, 0.3)
	_game.sounds.play_from(place, "mimic_step", _game, x, 1.0)


## Lamps burn there, in a hall or in a room.
func _is_lit(path: String) -> bool:
	var building := _game.building
	if building.is_hall(path):
		return building.is_bright(path)
	return building.has_power(path) and _game.is_loaded(path) and _game.place_called(path).get_children().any(func(node: Node) -> bool:
		return node is PixelLight and node.kind == PixelLight.Kind.LAMP and node.switched_on)


## A front door that opens when somebody turns the handle, and so for a mimic as well.
func _is_unlocked(room: String) -> bool:
	return not _game.is_locked(Building.short(room))


## Now and then it looks into a room whose door it passes. Never into a bright one.
func _look_in() -> bool:
	if not _game.building.is_hall(place) or _due_at() or _goal_in == APARTMENT or _sweep or _game.building.floor_of(_goal_in) != _game.building.floor_of(place):
		return false
	for way: Array in _game.building.ways(place):
		if way[3] != Building.Way.DOOR or absf(way[1] - x) > 14.0:
			continue
		if _last_door == way[0]: # thought about already
			return false
		_last_door = way[0]
		if _looked_in.has(way[0]) or randf() > (temper.visits if _suspects(way[0]) else NO_REASON) * (1.0 + curiosity) or _door_between(place, way[0]) != "" or _is_lit(way[0]):
			return false
		if calm > 0.0 and way[0] == _thinks_in():
			return false
		_looked_in[way[0]] = LOOKS_AGAIN
		_looks = randi_range(LOOKS.x, LOOKS.y)
		_goal_in = way[0]
		_goal = way[2] + (-1.0 if way[2] > _game.building.width(way[0]) / 2.0 else 1.0) * randf_range(200.0, 450.0)
		return true
	_last_door = ""
	return false


func _look_about() -> void:
	for i in 5:
		_goal = clampf(x + randf_range(-500.0, 500.0), 120.0, _game.building.width(place) - 120.0)
		if not _game.building.is_barred(place, x, _goal):
			return
	_goal = x


## The more it has found somewhere, the more often it looks in there again.
func _goes_where_it_is_warm() -> bool:
	var best := ""
	for where: String in heat:
		if where != place and heat[where] > heat.get(best, 0.3):
			best = where
	if best == "" or randf() > minf(heat[best] * 0.2, 0.6):
		return false
	var building := _game.building
	if best != APARTMENT and not building.is_apartment(Building.home_of(Building.short(best))) and _floor == building.floor_of(best) and _searches_a_room(): # nobody sleeps on the stairs
		return true
	if _route(place, x, best, building.width(best) / 2.0, true).is_empty():
		return false
	if building.floor_of(best) != _floor:
		if _floor != lives_on:
			return false
		_floor = building.floor_of(best)
		_visit = randf_range(VISITS.x, VISITS.y)
	_goal_in = best
	_goal = randf_range(80.0, building.width(best) - 80.0)
	return true


func _roam(delta: float) -> void:
	_play("walk")
	if _game.building.is_hall(place) and (_to_blood and _wants_it_dark() or not _to_blood and _shuns(place) and _leave_the_light()):
		return
	if _looks == 0 and not _to_blood and not _shuns(place):
		_look_in()
	if _game.converts.turning.is_at_body() or _takes_body():
		return
	if not (_to_blood and _takes_home) and _take_up_trail(SMELLS * (1.5 if hunger.is_hungry() else 1.0)): # their dead first, or it would turn to and fro between the two
		return
	_trouble = maxf(0.0, _trouble - delta * 0.3)
	if _notice_camera():
		return
	if _move(_goal, _goal_in, SEARCHES if _looks > 0 and place == _goal_in or _sweeps else (GOES if _after > 0.0 or place != _goal_in and not _game.building.is_hall(place) else ROAMS * hunger.pace()), delta):
		if _to_blood:
			_reach_blood()
			return
		if _to_bed and place == _goal_in and absf(x - _goal) < 8.0:
			_find_bed()
			return
		if _door_to_check != "" and place == _goal_in and absf(x - _goal) < 6.0:
			_check_door()
			return
		var due := _due_at()
		if due and place == due[0] and absf(x - due[1]) < 6.0:
			_settle_down()
		elif _is_lit(place):
			_next_walk()
		elif has_learned(place) and calm <= 0.0 and _may_wait(): # it waits where somebody keeps coming by
			_listen(randf_range(3.0, 6.0))
		else:
			_listen(LISTENS * randf_range(1.0, 1.8) if _looks > 0 else randf_range(2.0, 4.5))


func _go(delta: float) -> void:
	_play("walk")
	if _wants_it_dark():
		return
	if roused >= 1.0 and heard_in == place:
		_hunt()
	elif _move(heard_x, heard_in, RUNS if revenge.is_on() else GOES, delta):
		_begin_search()


## No place to walk about in. It goes on to the next dark hall, or where there is none, it puts the light out.
func _leave_the_light() -> bool:
	if not _is_lit(_goal_in) and _goal_in != place:
		return false
	for way: Array in _game.building.ways(place):
		if way[3] in [Building.Way.CORNER, Building.Way.STAIRS] and not _is_lit(way[0]) and not _game.building.is_barred(place, x, way[1]) and _game.building.floor_of(way[0]) == _floor:
			_goal_in = way[0]
			_goal = clampf(way[2] + (300.0 if way[2] < 400.0 else -300.0), 80.0, _game.building.width(way[0]) - 80.0)
			return false
	return _wants_it_dark()


## Something made it come to a bright hall. Before anything else the light has to go.
func _wants_it_dark() -> bool:
	if not _game.building.is_bright(place) or not _box() or not _box().plug: # daylight has no plug
		return false
	state = State.UNPLUG
	_blows = 0
	return true


func _box() -> JunctionBox:
	return _level().get_node_or_null("JunctionBox") as JunctionBox


func _unplug(delta: float) -> void:
	var box := _box()
	if box == null or not box.plug or not _game.building.is_bright(place) and not _game.dangers.is_live_in(place):
		_go_on() # somebody else was faster
		return
	if _blows == 0:
		_play("walk")
		if _move(box.position.x - facing * 20.0, place, GOES, delta):
			_blows = 1
			_time = 0.0
		return
	_play("bang")
	_face(box.position.x)
	if _time >= BLOW:
		box.knock_out(_game)
		if _to_blood and heard_in == _goal_in and heard_x == _goal: # nothing else came up, so on to what it smells
			state = State.ROAM
			return
		_go_on()


## Somebody looks through a camera, for this many seconds more.
func be_watched(camera: WallCamera, seconds: float) -> void:
	if camera.ignored or camera.level().scene_file_path != place or absf(camera.place_in_level().x - x) > FEELS_EYES:
		return
	_watched[camera] = _watched.get(camera, 0.0) + seconds
	if _watched[camera] >= EYES_FELT * pow(LEARNS, cameras_found) and state in [State.ROAM, State.LISTEN, State.GO, State.SEARCH, State.LEAVE]:
		_turn_on(camera)


func _turn_on(camera: WallCamera) -> void:
	_camera = camera
	_blows = 0
	state = State.BLIND


## What hangs below the ceiling it only looks for once it knows what cameras are. One on three legs stands in its way, with a
## small red light on it: that it may notice each time it walks towards one, sooner the more of them it has met.
func _notice_camera() -> bool:
	for node in _level().get_children():
		if not node is WallCamera or node.broken or node.ignored:
			continue
		var away: float = node.position.x - x
		if node is TripodCamera:
			var before: bool = _passes.get(node, false)
			_passes[node] = absf(away) < SEES_TRIPOD
			if absf(away) < SEES_TRIPOD and away * facing > 0.0 and not before and randf() < minf(0.95, NOTICES + NOTICES_MORE * cameras_found):
				_turn_on(node)
				return true
		elif cameras_found >= KNOWS_CAMERAS and absf(away) < 60.0:
			_turn_on(node)
			return true
	return false


func _tear_down(delta: float) -> void:
	if hunt.smashing.is_on():
		hunt.smashing.do(delta)
		return
	if _camera.broken:
		_go_on()
		return
	var at := _camera.place_in_level().x
	if _blows == 0:
		_play("walk")
		if _move(at - facing * 16.0, place, GOES, delta):
			_blows = 1
			_time = 0.0
		return
	_play("bang")
	_face(at)
	if _time >= BLOW:
		_camera.break_it(_game)
		cameras_found += 1
		_annoy("camera")
		_go_on()


func _go_on() -> void:
	if _lured and _search <= 0.0:
		state = State.LURE
	elif sure > 0.0:
		state = State.GO
	elif _take_up_trail(Traces.GAP * 0.6): # light and cameras do not make it forget the trail
		return
	elif heard_in != place:
		state = State.GO
	else:
		_begin_search()


var _knocks_at := 0.0
var _knocks_in := ""
var _at_door := false


## To the front door of a room, where it stands and waits. What it says there: see FalseKnockEvent and PleaEvent.
func knock_at(room: String) -> void:
	_knocks_at = Building.ROOMS[room][2]
	_knocks_in = Building.place(Building.ROOMS[room][1])
	_at_door = false
	state = State.KNOCK


func is_at_door() -> bool:
	return state == State.KNOCK and _at_door


func leave_door() -> void:
	if state == State.KNOCK:
		_walk_off()


## They spoke to it and would not open. Now it knows that somebody is in there, and how it gets in is up to it: through
## the door, or another way if there is one.
func break_in(where: String, at_x: float) -> void:
	_at_door = false
	ruse = ""
	be_told(where, at_x)
	roused = maxf(roused, 1.2)


## Somebody opened. It stands a few steps off, and lets them see it before it comes. As a person it only looks at them
## at first, for so many seconds.
func is_let_in(steps_back: float, waits: float, smiles := 0.0) -> void:
	var wide := _game.building.width(place)
	var side := 1.0 if x < wide / 2.0 else -1.0
	if _game.building.is_barred(place, x, x + side * steps_back):
		side = -side
	x = clampf(x + side * steps_back, 60.0, wide - 60.0)
	be_told(place, _game.survivor.world_x)
	roused = 1.6
	_screams = waits
	_smiles = smiles
	state = State.HUNT


## It has it from themselves where they are.
func be_told(where: String, at_x: float) -> void:
	hear(where, at_x, 1.0, false, "player")
	senses.be_told("player", where, at_x)
	_sensed_ago = 0.0
	_know(where, at_x, 0.0)
	heard_in = where
	heard_x = at_x
	sure = 1.0
	calm = 0.0
	if where == APARTMENT:
		home_known = maxf(home_known, HOME_KNOWN - HOME_TELLS)
		_learn_home()
	state = State.GO


func _begin_search() -> void:
	if heard_in != place: # it could not get there
		heard_in = place
		heard_x = x
	_search = temper.searches * (SEARCHES_LONGER if _after > 0.0 and not _game.building.is_hall(place) else 1.0)
	_spots = 0
	_off = 1.0 if randf() < 0.5 else -1.0
	roused = minf(roused, 0.6)
	sure = 0.0
	_listen(1.6)


## First away from the place where the sound was, then around it. A closet nearby is worth a listen by then.
func _next_spot() -> void:
	_choose_spot()
	if state == State.SEARCH and _goal_in == place and _game.building.is_barred(place, x, _goal): # not behind what it can't pass
		_goal = clampf(2.0 * x - _goal, 60.0, _game.building.width(place) - 60.0)
		if _game.building.is_barred(place, x, _goal):
			_goal = x


func _choose_spot() -> void:
	state = State.SEARCH
	_goal_in = place
	_spots += 1
	if _search <= 0.0:
		return
	if _spots > 1 and _take_up_trail(Traces.GAP * 0.5):
		return
	var vents: float = learned.get("vents", 0.0)
	if _spots > 1 and vents >= 1.0 and randf() < 0.25 + 0.1 * minf(vents, 4.0) and _looks_into_vent():
		return
	_closet = null
	if nosy.is_on() and not _saw_in:
		_goal = nosy.next_spot()
		return
	if _saw_in:
		if _spots == 1:
			_goal = heard_x
			return
	elif _spots <= TRIES_ELSEWHERE:
		var room := _game.building.width(place) - 60.0
		if heard_x + _off * WALKS_OFF.x < 60.0 or heard_x + _off * WALKS_OFF.x > room:
			_off = -_off
		_goal = clampf(heard_x + _off * randf_range(WALKS_OFF.x, WALKS_OFF.y), 60.0, room)
		return
	var wide := lerpf(190.0, 50.0, minf(_search / temper.searches, 1.0))
	_goal = clampf(heard_x + randf_range(-wide, wide), 60.0, _game.building.width(place) - 60.0)
	if randf() < (0.75 if is_angry() else 0.45):
		for node in _level().get_children():
			if node is Closet and absf(node.position.x - heard_x) < (900.0 if is_angry() else 330.0):
				_goal = node.position.x - 14.0
				if (has_learned("closets") or is_angry()) and not node.bare:
					_closet = node


func _look_around(delta: float) -> void:
	_play("walk")
	if _wants_it_dark():
		return
	_search -= delta
	if _search <= 0.0:
		if not _game.building.is_hall(place) and not Building.is_duct(place):
			hunt.looked_through(place)
		_next_walk()
	elif _move(_goal, _goal_in, SEARCHES, delta):
		_search -= 0.8
		if _closet and state == State.SEARCH:
			state = State.OPEN
			_wait = OPENS
			_face(_closet.position.x)
		else:
			_listen(LISTENS)


## One step towards a spot, through doors and round corners if need be. True once it is there, or as near
## as it can get.
func _move(to: float, to_place: String, speed: float, delta: float) -> bool:
	var building := _game.building
	var way := []
	if to_place != place:
		if _way_for != [place, to_place] or _way_old > 1.5:
			_way_on = _route(place, x, to_place, to, false, -1, _after_men, true) if revenge.is_on() and state != State.SLIPS else [] # no time for doors, as long as there is a way round
			if _way_on.is_empty():
				_way_on = _route(place, x, to_place, to, state in [State.ROAM, State.LEAVE, State.OFF, State.DRAG, State.WITHDRAW], -1, _after_men or state in [State.WITHDRAW, State.WRECK, State.SLIPS], state == State.SLIPS)
			_way_for = [place, to_place]
			_way_old = 0.0
		way = _way_on
		if way.is_empty() or state == State.ROAM and not _to_blood and _shuns(way[0]) and building.is_hall(place): # but out of a room it has to go
			return true
		to = way[1]
		if way[3] == Building.Way.VENT: # there it goes down on its belly, a little before the hole
			to = _short_of(to)
	if hunt.lamps.turns_off(to):
		return false
	if _game.dangers.turns_off(self, to): # it has felt that water before
		state = State.UNPLUG
		_blows = 0
		return false
	var before := x
	var level := _level()
	to = clampf(to, level.walk_from, level.walk_to)
	x = move_toward(x, to, _gets_low.get_on(_game, place, x, to, speed * Cast.of("father", "pace") * _slowed * (IN_DUCT if Building.is_duct(place) else 1.0) * (FURY_FASTER if fury > 0.0 or revenge.is_on() else 1.0) * (FASTER_AT_MEN if _angry_at_men > 0.0 else 1.0), delta))
	if absf(to - before) > 3.0:
		_face(to)
	var door := _in_the_way(before)
	if door and door.get("bolted") == true and not door.is_open and state != State.DRAG:
		x = before
		if is_angry() or state == State.VISIT:
			_start_banging(door)
			return false
		_annoy("bolt")
		if _to_blood:
			finds_shut(_goal_in)
		_looks = 0
		_search = 0.0
		_chase = 0.0
		sure = 0.0
		_walk_off()
		return false
	if door:
		x = before
		if door.stops_mimics():
			return true
		if state != State.HUNT and not door.locked and not door.is_open:
			door.is_open = true
			if not door.is_inside_tree():
				door.amount = 1.0
			_game.sounds.play_from(place, door.opening_sound(), _game, x, 0.5)
			return false
		if state != State.HUNT and door.is_open: # still swinging
			if not door.is_inside_tree(): # nobody there to see it swing
				door.amount = 1.0
			return false
		if state == State.ROAM: # a locked one it leaves alone
			return true
		_start_banging(door)
		return false
	_way += absf(x - before)
	_step(absf(x - before), speed)
	if absf(x - clampf(to, level.walk_from, level.walk_to)) > 1.0:
		return false
	if way.is_empty():
		return true
	if way[3] == Building.Way.DOOR and _game.building.is_shut_in(place) and _game.building.is_hall(way[0]):
		if _dragged and state == State.DRAG:
			_dragged = null
		_find_shut_in()
		return false
	if way[3] == Building.Way.DOOR and _door_between(place, way[0]) != "" and not (state == State.WITHDRAW and way[0] == nest):
		if state in [State.LEAVE, State.OFF] and not (_shut_in and state == State.LEAVE and way[0] != APARTMENT): # it is after nobody, so it breaks nothing
			return true
		if state == State.DRAG: # it lets go of the body, breaks the door in, and takes it up again
			_dragged = null
			sure = 0.5
			heard_in = way[0]
			heard_x = way[2]
			_start_banging(null)
			return false
		if state in [State.TRACK, State.ROAM, State.STALK]:
			var visits: bool = way[0] == APARTMENT and state == State.ROAM and knows_home() # it only listens
			if way[0] == APARTMENT and state != State.ROAM and _is_after_you():
				_learn_home()
			if state == State.TRACK and _trail_to.has("mark"): # it goes on in there
				_sense_trail(_trail_of, way[0], way[2], _trail_to.mark.at)
			if state == State.ROAM and _to_blood:
				finds_shut(_goal_in)
			if visits or _heard_there.has(way[0]) or _heard_there.has(place):
				_wait_at_door()
			else: # locked, and nothing to hear behind it
				var due := _due_at()
				if due and due[0] == _goal_in: # that is for later. From another floor it goes home first, through the door if need be
					_meal_rests = MEAL_RESTS
					if _game.building.floor_of(place) != lives_on:
						state = State.LEAVE
						return false
				_looks = 0
				_walk_off()
			return false
		_start_banging(null)
		return false
	if way[3] == Building.Way.INSIDE and not Building.CARD_DOORS.has(Building.short(place)) and _game.building.is_card_shut(way[0]):
		return _break_card_door(way[0], delta)
	if way[3] == Building.Way.DOOR: # quietly, but not without a sound
		_game.sounds.play_from(place, _game.building.door_sound(place, way[0]), _game, x, 0.35)
		if _game.building.doors.get(place, 0) > 0 and not _is_unlocked(place): # from inside the lock just turns
			_game.unlock_broken(place)
			_game.building.bolted.erase(Building.short(place))
	elif way[3] == Building.Way.VENT:
		if not _get_through_vent(way):
			return true
	elif way[3] == Building.Way.RISER:
		_get_through_hatch(way)
	if way[3] in [Building.Way.VENT, Building.Way.RISER] and _begins_to_squeeze(way, false):
		return false
	if Building.is_shaft(place, way[0]):
		hunt.shaft.begin()
		return false
	return _go_through(way)


## Steel, and no handle on this side. It only takes the trouble when it is after somebody in there. True when it lets it be.
func _break_card_door(room: String, delta: float) -> bool:
	if not state in [State.HUNT, State.PURSUE, State.GO, State.TRACK]:
		return true
	_play("bang")
	_card_time += delta
	if _card_time < BLOW:
		return false
	_card_time = 0.0
	var short := Building.short(room)
	_card_blows[short] = _card_blows.get(short, 0) + 1
	var gives: bool = _card_blows[short] >= Building.CARD_DOOR_HOLDS
	_game.sounds.play_from(place, "door_breaks" if gives else "bang_metal", _game, x, 1.0)
	if is_here():
		_game.show_sound(Vector2(x, 220), 0.9)
	else:
		_game.hint_from(place, x, 1.0)
	_game.alife.noise(place, x, 1.0, self)
	if gives:
		_game.building.forced[short] = true
	return false


## Not on the trail of somebody else.
func _is_after_you() -> bool:
	return state != State.TRACK or _trail_of in ["", "player"]


## The door it is just coming out of, which draws it meanwhile, see DoorPass. And for how many seconds it does not go on yet.
var passing: DoorPass
var stays := 0.0


func show_now() -> void:
	_show()


## While it looks like somebody only they are seen, and they walk like anybody else.
func pieces() -> Array:
	return ([] if turned <= 0.0 else [self]) + _guise.find_children("*", "Sprite2D", true, false)


func walk_pictures() -> Vector2i:
	if turned > 0.0 and turned < 1.0:
		return Vector2i.ZERO
	var clip: Array = Wardrobe.CLIPS.walk if turned <= 0.0 else CLIPS[_clip if _clip in ["walk", "run", "dash", "limp"] else "walk"]
	return Vector2i(clip[0], clip[1])


func harm() -> float:
	return wounds


func rushes() -> bool:
	return state in [State.HUNT, State.FLEE, State.WITHDRAW]


## Now it is on the other side.
func _go_through(way: Array) -> bool:
	var from := place
	var from_x := x
	if place == APARTMENT: # that vent is none of its ways, see HOME_VENT_EVERY
		_game.building.known_vents.erase("office_apartment")
	if way[0] == APARTMENT and state in [State.TRACK, State.STALK] and _is_after_you():
		_learn_home()
	place = way[0]
	x = way[2]
	passing = null
	stays = 0.0
	if way[3] == Building.Way.DOOR:
		DoorPass.show_way(_game, self, from, from_x, place, x)
	_look_round()
	_touching = 0.0
	_way_for = []
	if way[3] in [Building.Way.VENT, Building.Way.RISER]:
		_begins_to_squeeze(way, true)
	if way[3] == Building.Way.DOOR and _smells_bed():
		return false
	if place == nest and fury <= 0.0 and state in [State.ROAM, State.LEAVE, State.OFF, State.TRACK]:
		_check_nest()
	return false


## The room whose front door still stands between two places, or "".
func _door_between(a: String, b: String) -> String:
	for room: String in [a, b]:
		if room == place and room == a and not _is_blocked_inside(room) and not _game.building.is_shut_in(room):
			continue
		if _game.building.doors.has(room) and not _is_unlocked(room):
			return room
	return ""


func _in_the_way(before: float) -> SideDoor:
	if x == before:
		return null
	for node in _level().get_children():
		var door := node as SideDoor
		if door == null or door is LowGap or not door.is_blocking() and not door.bars_mimics():
			continue
		var middle := door.position.x + door.wall_width / 2.0
		if absf(middle - x) < 24.0 + door.wall_width / 2.0 and (middle - x) * facing > 0.0 or (middle - before) * (middle - x) < 0.0: # in one long step it would be past it
			return door
	return null


## Something stands in front of the door on this side.
func _is_blocked_inside(room: String) -> bool:
	if _barricade(room) and _barricade(room).is_up():
		return true
	return _game.place_called(room).get_children().any(func(node: Node) -> bool: return node is WedgedDoor and not node.cleared)


## No door leads out of here: whatever grille there is in the rooms along this hall, it finds it now.
func _tries_vents() -> void:
	var building := _game.building
	if Building.is_duct(place) or not _route(place, x, starts(), 500.0).is_empty():
		return
	for way: Array in building.ways(place):
		var room := Building.short(way[0])
		if way[3] != Building.Way.DOOR or not Building.VENTS.has(room) or way[0] == APARTMENT:
			continue
		for vent: Array in building.vents_from(way[0]):
			if vent[1] == "blocked":
				continue
			building.known_vents[room] = true
			for other: Array in building.vents_along(vent[2], vent[4]):
				if other[1] != "blocked" and other[0] != "office_apartment":
					building.known_vents[other[0]] = true


## Out of a bright hall by the nearest corner that is dark behind.
func _out_of_the_light() -> bool:
	var building := _game.building
	var best := []
	for way: Array in building.ways(place):
		if way[3] in [Building.Way.CORNER, Building.Way.STAIRS] and not _is_lit(way[0]) and not building._is_chained(way, place) and not building.is_barred(place, x, way[1]) and (best.is_empty() or absf(way[1] - x) < absf(best[1] - x)):
			best = way
	if best.is_empty():
		return false
	_goal_in = best[0]
	_goal = clampf(best[2] + (300.0 if best[2] < 400.0 else -300.0), 80.0, building.width(best[0]) - 80.0)
	return true


## Whether it gets anywhere on this way without breaking something.
func _is_free(way: Array) -> bool:
	return not way.is_empty() and (way[3] != Building.Way.DOOR or _door_between(place, way[0]) == "")


## The door does not give: somebody shut it in here. If it knows another way out it takes that, else it pounds until
## the way is free.
func _find_shut_in() -> void:
	var building := _game.building
	if not building.known_shut.has(place):
		building.known_shut[place] = true
		mood.feel("trapped")
		_learn("shut in")
		_scream()
		_way_for = []
		var on := _route(place, x, Building.place(Building.ROOMS[Building.short(place)][1]), _way_on[2] if _way_on else 0.0)
		if on and on[3] == Building.Way.DOOR: # not to that spot, but there may be a vent to somewhere else
			on = []
			for vent: Array in building.vents_from(place):
				if building.known_vents.has(vent[0]) and vent[1] != "blocked" and building.vents_along(vent[2], vent[4]).any(func(other: Array) -> bool: return other[0] != vent[0] and other[1] != "blocked"):
					on = [vent[2], vent[3], vent[4], Building.Way.VENT]
		if on:
			calm = 0.0
			_lured = false
			_looks = 0
			state = State.ROAM
			_goal_in = on[0]
			_goal = on[2]
			return
	_start_banging(null)
	_pounds_out = true


func _pound_out() -> void:
	var building := _game.building
	var boards := building.boards_outside(place)
	if boards == null or not boards.is_up(): # somebody took it away
		_get_out()
		return
	mood.move(Vector2(RAGES, 0.0))
	var gone := boards.pound(BLOW * 60.0 / _game.clock.seconds_per_hour * (1.0 + HITS_HARDER * anger))
	_shake_door(place, maxi(1, building.doors.get(place, 1)))
	if gone:
		_game.sounds.play_from(place, "door_breaks", _game, x, 1.0)
		_get_out()


## Whoever did that is not far.
func _get_out() -> void:
	_pounds_out = false
	_game.building.known_shut.erase(place)
	_lured = false
	calm = 0.0
	_way_for = []
	_looks = 0
	heard_in = Building.place(Building.ROOMS[Building.short(place)][1])
	heard_x = Building.ROOMS[Building.short(place)][2]
	sure = SHUT_ROUSED
	roused = maxf(roused, SHUT_ROUSED)
	_after = maxf(_after, AFTER.x)
	state = State.GO


func _start_banging(door: SideDoor) -> void:
	if door == null and state in [State.PURSUE, State.HUNT, State.GO, State.STALK, State.TRACK] and _way_on and hunt.instead_of_door(Building.short(_door_between(place, _way_on[0]))):
		return
	_pounds_out = false
	_door = door
	_bangs_out = state == State.LEAVE
	_tried = 0
	_time = 0.0
	_blows = 0
	state = State.BANG


## A new sound keeps it going. Silence does not, and it wanders off.
func _bang(delta: float) -> void:
	_play("bang")
	if _door and not _door.is_blocking():
		_go_on_through()
		return
	if int(_time / BLOW) <= _blows:
		return
	_blows += 1
	if _pounds_out:
		_pound_out()
		return
	_tried += 1
	var metal := _bangs_on_metal()
	if randf() > strength() / (Building.METAL_HOLDS if metal else 1.0): # its whole weight, and the door holds
		_sound_blow(metal or _door_is_steel(), false, 0.8)
		_strain()
		return
	var left := 0
	if _door:
		left = _room_doors.get(_door, ROOM_DOOR) - 1
		_room_doors[_door] = left
		_sound_blow(_door_is_steel(), left <= 0)
		if is_here():
			_game.show_sound(Vector2(_door.middle(), 220), 0.9)
		if left <= 0:
			_door.break_open()
	else:
		var room := _door_between(place, _way_on[0]) if _way_on else ""
		if room == "":
			_go_on_through()
			return
		if _barricade(room) and _barricade(room).is_up(): # the boards have to go first
			_barricade(room).pound(BLOW * 60.0 / _game.clock.seconds_per_hour)
			_shake_door(room, maxi(1, _game.building.doors[room]))
			if _tried >= PATIENCE:
				_door_held(room)
			return
		left = maxi(0, _game.building.doors[room] - 1)
		_game.building.doors[room] = left
		if left <= 0:
			_game.building.bolted.erase(Building.short(room))
		_shake_door(room, left)
	if _bangs_out and sure <= 0.0:
		if left <= 0 or _tried >= PATIENCE:
			_way_for = []
			state = State.LEAVE
	elif left <= 0:
		sure = maxf(sure, 0.5)
		_go_on_through()
	elif _tried >= PATIENCE:
		_after_men = false
		_door_held(_door_between(place, _way_on[0]) if _door == null and _way_on else "")


## It has had enough of this door. Is there another way in, it takes that.
func _door_held(room: String) -> void:
	mood.feel("held")
	if not nosy.is_on() and hunt.door_held(Building.short(room)):
		return
	_begin_search()
	_search = 6.0


## Metal gives much less often. Boards behind it are still only boards.
func _bangs_on_metal() -> bool:
	if _door or not _way_on:
		return false
	var room := _door_between(place, _way_on[0])
	return room != "" and Building.is_metal(Building.short(room)) and _game.building.doors.get(room, 0) > 0 and not (_barricade(room) and _barricade(room).is_up())


## The door is out of the way. On its way up to the soldiers it stays on that way.
func _go_on_through() -> void:
	if nosy.is_on():
		state = State.LURE
	elif _after_men and roused < 1.0:
		_go_and_look(_spot)
	elif calls.visit.is_on and roused < 1.0:
		state = State.LISTEN
	elif sure > 0.0:
		_hunt()
	else:
		state = State.LISTEN


## One blow against a door, and with the last one it breaks as well.
func _sound_blow(steel: bool, breaks: bool, loud := 1.0) -> void:
	_game.sounds.play_from(place, "bang_metal" if steel else "door_bang", _game, x, loud)
	if breaks:
		_game.sounds.play_from(place, "door_breaks", _game, x, 1.0)


func _door_is_steel() -> bool:
	return _door is Gate or _door is Shutter or _door is BunkerDoor


## A blow against the front door of a room, seen from either side of it.
func _shake_door(room: String, left: int) -> void:
	var here := _game.level.scene_file_path
	_dress_doors()
	_sound_blow(Building.is_metal(Building.short(room)), left == 0)
	var sprite := _door_sprite(room, here)
	if sprite == null:
		_game.hint_from(place, x, 1.0)
		return
	_game.show_sound(sprite.position + Vector2(29, 60), 1.0)
	sprite.offset.x = 2.0
	sprite.create_tween().tween_property(sprite, "offset:x", 0.0, 0.25)
	if left == 0 and here != room:
		_game.unlock_broken(room)
	if here == room:
		_game.needs.take({"sanity": -0.004})
		var whole: int = Building.ROOMS[Building.short(room)][4]
		if left == whole - 1 or left == whole and _blows == 1:
			_game.say("Something is at the door.")
		elif _barricade(room).is_up() if _barricade(room) else false:
			return
		elif left == 2:
			_game.say("It won't hold.")
		elif left == 0:
			_game.say("It's inside.")


func _barricade(room: String) -> Barricade:
	if _game.building.is_shut_in(room):
		return _game.building.boards_outside(room)
	return _game.place_called(room).get_node_or_null("ToHallway/Barricade") as Barricade


func _door_sprite(room: String, here: String) -> Sprite2D:
	if here == room:
		return _game.level.get_node_or_null("FrontDoor") as Sprite2D
	return _game.level.get_node_or_null("Door" + Building.ROOMS[Building.short(room)][0]) as Sprite2D


## Front doors look as battered from both sides.
func _dress_doors() -> void:
	var here := _game.level.scene_file_path
	for room: String in _game.building.doors:
		var sprite := _door_sprite(room, here)
		if sprite:
			var left: int = _game.building.doors[room]
			var whole: int = Building.ROOMS[Building.short(room)][4]
			var look: Array = ["door_metal", "door_metal_dented", "door_metal_broken"] if Building.is_metal(Building.short(room)) else ["door", "door_cracked", "door_broken"]
			if left > 0: # somebody has put a new lock in
				_game.building.shot_out.erase(Building.short(room))
			if _game.building.shot_out.has(Building.short(room)):
				DoorBreach.dress(sprite, Building.is_metal(Building.short(room)))
				continue
			sprite.texture = load("res://art/%s.png" % look[2 if left == 0 else (0 if left > whole / 2 else 1)])


func _grab() -> void:
	if is_turning() and is_shown(): # that moment is theirs
		return
	mood.feel("caught")
	state = State.GRAB
	_wait = Cast.of("father", "grip")
	_time = 0.0
	_has_won = false
	if lash.has(_game.survivor):
		lash.hands_over()
	_face(_game.survivor.world_x)
	if grab.can_lift(_game.survivor):
		grab.seize(_game.survivor)
	caught.emit()


## Seconds from the broken neck until it gets dark, and until the picture is dark.
const DARK_AFTER := 0.75
const DARK_IN := 0.8
var _has_won := false


## Seconds that it pulls at the plates of the survivor before they give.
const PLATES_HOLD := 0.8


func _hold(delta: float) -> void:
	if grab.has(_game.survivor) or _has_won:
		_lift(delta)
		return
	_play("grab")
	x = move_toward(x, _game.survivor.world_x - facing * 42.0, 160.0 * delta)
	_wait -= delta
	if _game.inventory.plates():
		if _time > PLATES_HOLD:
			fight_off()
			_game.vest_holds()
		return
	if _wait <= 0.0:
		if comes:
			settle()
		else:
			leave()
		killed.emit()


## The same with the survivor off their feet. It stays there until nobody sees any more that it goes.
func _lift(delta: float) -> void:
	_wait -= delta
	if _has_won:
		if _wait <= 0.0:
			_has_won = false
			grab.stop()
			if comes:
				settle()
			else:
				leave()
	elif grab.is_deadly():
		if _wait <= 0.0:
			_has_won = true
			_wait = DARK_IN
			killed.emit()
	elif _wait <= 0.0:
		grab.kill()
		_wait = DARK_AFTER


## Something in its face. It lets go, but it is not dead, and now it knows.
func fight_off() -> void:
	grab.let_go()
	_annoy("fought")
	state = State.HURT
	_wait = SMARTS
	_time = 0.0
	x = clampf(x - facing * 34.0, _level().walk_from, _level().walk_to)
	heard_x = _game.survivor.world_x
	heard_in = place
	sure = 1.0


## Heavy, dragging steps. The survivor hears them from outside the picture too.
func _step(moved: float, speed: float) -> void:
	_to_step -= moved
	if _to_step > 0.0:
		return
	_to_step = ROUND.walk / 2.0
	var loud := 0.55 if speed >= RUNS else (0.3 if speed == STALKS else 0.42)
	_game.hint_from(place, x, loud)
	if not Building.is_duct(place):
		_game.traces.add_strange(place, x, "foot", 0.7, facing, _game.bloody_soles.under(Mind.IT), Mind.IT)
	if Building.is_duct(place): # tin gives every movement away
		if state == State.WITHDRAW: # beaten, it does not care who hears it
			_game.sounds.play_shot(place, "vent_crawl", _game, x, 0.75)
		else:
			_game.sounds.play_from(place, "vent_crawl", _game, x, loud + 0.6)
		return
	_game.sounds.play_from(place, "mimic_step", _game, x, loud + 0.25)


func _level() -> Level:
	return _game.place_called(place)


func _face(at_x: float) -> void:
	if absf(at_x - x) > 1.0:
		facing = signf(at_x - x)


func _play(clip: String) -> void:
	if clip != _clip:
		_clip = clip
		_time = 0.0


func _show() -> void:
	visible = is_shown() and passing == null
	_bent = move_toward(_bent, 1.0 if state == State.TRACK and _sniff > 0.15 else 0.0, get_process_delta_time() * 1.8)
	var clip := _clip
	if _level().low or low() > 0.5: # there is no room in there to stand up, whatever it does and however hurt it is
		clip = clip if clip in FITS_LOW else "crawl"
	elif _bent > 0.0: # down on its hands, the face over the mark
		clip = "sniff"
	elif clip == "walk" and is_hurt() or clip == "walk" and wounds >= wounds_bears * 0.6:
		clip = "limp"
	var first: int = CLIPS[clip][0]
	var count: int = CLIPS[clip][1]
	var index := 0
	match clip:
		"sniff": index = int(_bent * 6.0) if _bent < 1.0 else 6 + int(pingpong(_time * 5.0, 5.0))
		"crawl": index = int(_way / ROUND.crawl * count) % count
		"stun", "peek", "door", "crouch", "scream", "flinch":
			var at := int(_time * SETTLES[clip][0])
			var last: int = SETTLES[clip][1]
			index = at if at < count - last else count - last + int(pingpong((_time - (count - last) / SETTLES[clip][0]) * SETTLES[clip][2], last - 1.0))
		"walk", "run", "dash", "limp": index = int(_way / ROUND[clip] * count) % count
		"eat": index = int(_time * 9.0) % count
		"bang": index = int(fposmod(_time / BLOW + 0.55, 1.0) * count)
		"grab": index = mini(int(_time * 9.0), count - 1) if _time < 0.6 else count - 1 - int(_time * 4.0) % 2
		"listen": index = mini(int(_time * 7.0), count - 1)
		_: index = int(_time * (0.5 if state == State.SLEEP else 2.0)) % count
	_take_sheet()
	if _hole.is_empty():
		frame = grab.picture() if grab.is_on() else (lash.picture() if lash.has_arm_out() else first + index)
	flip_h = facing < 0.0
	# Worse when it hunts, and worse the harder somebody tries to make it out.
	var wanted: float = {State.HUNT: 1.15, State.STALK: 0.95, State.BANG: 1.0, State.GRAB: 1.0, State.HURT: 1.4}.get(state, 0.8)
	if grab.is_on() or lash.has_arm_out():
		wanted = 0.7
	if screech.is_on(): # for once it holds still enough to make out what that is
		wanted = 0.45
	_apart = lerpf(_apart, minf(wanted + 0.4 * _game.attention.amount, 1.4), 0.05)
	var look := material as ShaderMaterial
	look.set_shader_parameter("amount", (maxf(_apart, Guise.shakes(turned)) if is_turning() else _apart) * PixelLight.restless)
	look.set_shader_parameter("there", smoothstep(Guise.FACE_FIRST, 0.95, turned))
	_guise.show_as(looks_like, turned, facing, clip, _time, _way)
	position = Vector2(floorf(x), _game.survivor.ground() - roundf(_level().height_at(x)) + 68.0 - FEET + TALL / 2.0 - 1.0)
	rotation = 0.0
	scale = Vector2.ONE
	_lifted = maxf(0.0, _lifted - get_process_delta_time() * 420.0)
	position.y -= roundf(_lifted)
	if (grab.is_on() or lash.has_arm_out()) and _hole.is_empty():
		position += Vector2(Grab.BESIDE * facing, FEET - TALL / 2.0 - Grab.FEET + Grab.CELL / 2.0)
	_show_squeezing()
	_smoke()
	# In front of the survivor once it is close, and of closet doors, but behind the slabs that it crawls below.
	z_index = 2 if low() <= 0.0 else 0
	visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER | (PixelRenderer.ACTOR if gap() < 90.0 else 0)


## Where the mouth is while it stands, how tall it is, and the same when it is down on the ground.
const MOUTH := Vector2(20.0, -138.0)
const MOUTH_LOW := Vector2(44.0, -40.0)
var _skin := LightHiss.new()


## Light makes its skin smoke, and it hisses at it.
func _smoke() -> void:
	if _skin.get_parent() == null:
		get_parent().add_child(_skin)
	var low: bool = _level().low or _hole and _hole.low
	var mouth := MOUTH_LOW if low else MOUTH
	_skin.visible = visible
	if _skin.burn(get_process_delta_time(), light_on_it() if visible and turned >= 1.0 else 0.0, position + Vector2(0.0, FEET - TALL / 2.0), Vector2(mouth.x * facing, mouth.y), 60.0 if low else 160.0):
		_game.sounds.play_from(place, "mimic_hiss", _game, x, 0.6)


## --- Busy, and disturbed

## Seconds in which whoever it told to leave can go past it, how near it comes to say so, and how long that takes.
const GRACE := 60.0
const SAYS_FROM := 62.0
const SAYS := 3.2
const SPEAKS_AT := 1.1
## How often it goes for them at once instead, before anger and boldness.
const NO_WARNING := 0.12
## This hungry it no longer bothers with any of that.
const STARVING := 0.88
## Asleep and at its food its mood changes so much faster.
const RESTS_FASTER := 3.0
## How often it looks into a room that it has no reason to look into, and how much longer it searches one where it saw somebody.
const NO_REASON := 0.15
## How often it picks some room on its floor and searches it, and how much noise on a floor counts when it chooses one.
const PICKS_A_ROOM := 0.4
const NOISE_DRAWS := 2.5
const SEARCHES_LONGER := 2.4
var _grace := 0.0
## What it was doing: the state, and which piece of work it has already told somebody to keep away from.
var _busy := State.ROAM
var _told_about := ""
var _said := 0.0
var _spoke := false
## When it was in each place last, in hours since the first day.
var _been := {}


## Rooms in which it knows exactly where to lie: [room, where it sleeps, where a body goes]. In others see _dens_on.
static var NESTS := [["laundry_23", 270.0, 660.0], ["storage_22_north", 300.0, 480.0], ["laundry_22", 640.0, 780.0]]
const FIRST_MOVES := 3
## After so many hours on one floor it may move to another to hunt there: one of these, no more than JUMPS floors away. That
## is as far as it goes by itself, too. How often it does when it could, and how much more often when it is hungry.
const MIGRATES_EVERY := 168.0
const MIGRATES_TO := [22, 23, 25]
const JUMPS := 2
const MIGRATES := 0.65
const HUNGRY_MIGRATES := 0.25
var nest := NEST
var has_moved := false
var lives_on := HOME
## Hours since the first day from which on it thinks about that, 24 being the first midnight. And every place where it has slept: where in it.
var migrates_from := 24.0 + MIGRATES_EVERY + randf_range(0.0, 12.0)
var dens := {}


func _spot_in_nest(which: int) -> float:
	for one: Array in NESTS:
		if Building.place(one[0]) == nest:
			return clampf(one[which], 80.0, _game.building.width(nest) - 80.0)
	return clampf(_game.building.width(nest) * (0.3 if which == 1 else 0.5), 80.0, _game.building.width(nest) - 80.0)


## The hall of its floor where it begins its rounds.
func starts() -> String:
	return STARTS if lives_on == HOME else _game.building.section_of(nest)


## Where it goes down to fetch somebody: [place, x].
func way_down() -> Array:
	var stairs := Building.place("stairs_%d" % lives_on)
	return [stairs, WAY_DOWN_AT] if lives_on != HOME and _game.building.knows(stairs) else [WAY_DOWN, WAY_DOWN_AT]


func _sleeps_at() -> float:
	return _spot_in_nest(1)


func _body_at() -> float:
	return _spot_in_nest(2)


## Rooms on a floor that would do: nobody it knows of lives there, and it gets in, through the wall if need be. Best those
## with an open door.
func _dens_on(number: int) -> Array:
	var building := _game.building
	var rooms := Building.ROOMS.keys().filter(func(room: String) -> bool:
		var path := Building.place(room)
		return building.floor_of(path) == number and Flats.exists(path) and not Civilians.stays_empty(room) and path != nest and path != _game.shown_place() and not room in Building.OWN_POWER \
			and not building.is_shut_in(path) and not expects_them_in(path) and hunt.who_is_in(room) == "" and hunt.score(room) < ItsHunt.LIGHT and (_is_unlocked(path) or _finds_grille(room)))
	var open := rooms.filter(func(room: String) -> bool: return _is_unlocked(Building.place(room)))
	return open if open else rooms


func _moves_into(room: String) -> void:
	if _finds_grille(room): # it always has a second way in and out
		_game.building.known_vents[room] = true
	if not nest in dens: # the first one, too, is still there, and cold
		dens[nest] = _sleeps_at()
	nest = Building.place(room)
	_has_den()
	_knows_its_floor()
	_nest_seen = _game.traces.count
	_goal_in = nest
	_goal = _sleeps_at()
	for i in 3:
		_game.traces.add_strange(nest, _goal + 60.0 * i, "ooze", 1.0, 1.0, 0.0, Mind.IT)


## Every hole near the floor of its own halls: else a locked flat would be its shortest way up.
func _knows_its_floor() -> void:
	for room: String in Building.VENTS:
		if Building.has_low_vent(room) and _game.building.floor_of(Building.place(room)) == lives_on and Building.VENTS[room][0] == "open":
			_game.building.known_vents[room] = true


## What it lies on is there from now on.
func _has_den() -> void:
	if not nest in dens:
		dens[nest] = _sleeps_at()
	if _game.is_loaded(nest):
		Den.fit_out(_game.place_called(nest), nest, self)


## A week on this floor, and it may be time for another, with more to hunt. It goes by what it has heard and by whom it
## knows of. `now` for the console: without waiting, and for certain.
func _migrates(now := false) -> bool:
	if not now:
		if _game.traces.now() < migrates_from or is_here() or is_hurt() or _unfinished or state == State.AWAY or _after > 0.0 or _game.shown_place() == nest:
			return false
		var wants: float = Cast.of("father", "migrates") + (HUNGRY_MIGRATES if hunger.is_hungry() else 0.0)
		if wants <= 0.0 or randf() > wants: # it likes it here, for another week
			migrates_from = _game.traces.now() + MIGRATES_EVERY
			return false
	var best := _finds_den(MIGRATES_TO.filter(func(number: int) -> bool: return number != lives_on and absi(number - lives_on) <= JUMPS), _prey_on)
	if best.is_empty():
		migrates_from = _game.traces.now() + 1.0
		return false
	_goes_to_live(best)
	return true


## Of all rooms on those floors that would do and that it gets to from here the one on the best floor, as [floor, room], or [].
func _finds_den(floors: Array, how_good: Callable) -> Array:
	var best := []
	var most := -INF
	for number: int in floors:
		if not Building.HALLS.has(number):
			continue
		var rooms := _dens_on(number)
		rooms.shuffle()
		for room: String in rooms:
			var path := Building.place(room)
			var knew: bool = _game.building.known_vents.get(room, false)
			_game.building.known_vents[room] = true # to see whether it would get in
			var way := _route(place, x, path, _game.building.width(path) * 0.3)
			if not knew:
				_game.building.known_vents.erase(room)
			if way.is_empty():
				continue
			var good: float = randf() + how_good.call(number)
			if good > most:
				most = good
				best = [number, room]
			break
	return best


func _goes_to_live(to: Array) -> void:
	var was := lives_on
	lives_on = to[0]
	_floor = lives_on
	migrates_from = _game.traces.now() + MIGRATES_EVERY
	has_moved = false
	_moves_into(to[1])
	_game.converts.hive_moved(was, lives_on)


## Shot at in its nest, it holds that against the place for so many hours: beaten within them, it does not go back there.
const HIVE_FIGHT := 0.5
var _hit_in_hive := -INF


## They came to where it sleeps and drove it off. That place is done for, and it runs to another one, one floor up or down.
## Where there is none, somewhere else on this floor. False when it finds nothing at all and has to come back here.
func leaves_hive() -> bool:
	_hit_in_hive = -INF
	var was := nest
	var to := _finds_den([lives_on - 1, lives_on + 1], func(number: int) -> float: return -_guns_on(number))
	if to.is_empty():
		to = _finds_den([lives_on], func(_number: int) -> float: return 0.0)
	if to.is_empty():
		return false
	_goes_to_live(to)
	_game.event_log.note("mimic", "Driven out of its hive, it moves to floor %d" % lives_on, was)
	if _game.shown_place() == was and not _game.watching_someone():
		_game.say("It gave up its nest. It won't sleep here again.")
	return true


## How many of the armed it knows to be on a floor.
func _guns_on(number: int) -> float:
	return senses.knows.keys().filter(func(who: String) -> bool:
		var known: Dictionary = senses.last_known(who)
		var one := _game.alife.who_is(who) as Soldier
		return one != null and (one is not Folk or one.can_shoot()) and not known.is_empty() and known.place != "" and _game.building.floor_of(known.place) == number).size()


## How much there is to hunt on a floor, as far as it knows.
func _prey_on(number: int) -> float:
	var good: float = floor_noise.get(number, 0.0)
	for who: String in knows:
		if knows[who].get("place", "") and _game.building.floor_of(knows[who].place) == number:
			good += 0.5
	if knows_home() and _game.building.floor_of(APARTMENT) == number:
		good += 0.5
	return good


## Nothing left to eat around here. Once it takes everything that is its own somewhere else on that floor.
func _moves_nest() -> bool:
	if has_moved or not is_starving() or _game.clock.day < FIRST_MOVES or is_here():
		return false
	var free := _dens_on(lives_on).filter(func(room: String) -> bool: return _is_unlocked(Building.place(room)) and not _route(place, x, Building.place(room), _game.building.width(Building.place(room)) * 0.3).is_empty())
	if free.is_empty():
		return false
	has_moved = true
	_moves_into(free.pick_random())
	return true


## --- Along the outside of the house

## Seconds from the wall to the glass, and how long before that it can be heard.
const CLIMBS_FOR := Vector2(18.0, 40.0)
const HEARD_OUTSIDE := 6.0
var _on_wall := 0.0
var _on_balcony: BalconyClimber


## Where it goes on the outside: "" for the balcony of the survivor's flat, or the roof.
var _climbs_to := ""
## It found the blinds down, and does not try that again before this hour.
var glass_shut_until := -1000.0
const TRIES_GLASS_AGAIN := 30.0


## A balcony door whose blinds are up or that stands open is a way in for it, at night. Whether they are it only sees once it
## hangs there.
func _climbs_in() -> bool:
	if not has_ability("climbs") or not knows_home() or _home_in > 0.0 or _game.clock.night() < 0.5 or place == APARTMENT or is_here() or _game.traces.now() < glass_shut_until:
		return false
	_home_in = randf_range(temper.comes_home.x, temper.comes_home.y)
	return climbs_to_balcony()


## Up to the balcony of the survivor's flat, from where it looks whether it gets in.
func climbs_to_balcony() -> bool:
	_leave_grille()
	_climbs_to = ""
	_on_wall = randf_range(CLIMBS_FOR.x, CLIMBS_FOR.y)
	return true


## Along the outside of the house, to the roof or down from it, where no other way leads there, in so many seconds.
func climbs_to(where: String, seconds: float) -> void:
	_leave_grille()
	_climbs_to = where
	_on_wall = seconds


func is_on_wall() -> bool:
	return _on_wall > 0.0 or hunt.shaft.is_on()


## Somewhere in the elevator shaft, where nobody can see or hit it.
func is_out_of_reach() -> bool:
	return hunt.shaft.is_hidden()


func _open_window() -> BalconyDoor:
	for node in _game.place_called(APARTMENT).get_children():
		var door := node as BalconyDoor
		if door and (door.is_open or door.broken or door._blinds().raised):
			return door
	return null


## Out there it is only seen through the glass, for the last seconds. True as long as it is.
func _climb(delta: float) -> bool:
	if _on_wall <= 0.0:
		return false
	visible = false
	var before := _on_wall
	_on_wall -= delta
	if _climbs_to:
		if _on_wall > 0.0:
			return true
		place = _climbs_to
		x = _level().walk_to
		_floor = _game.building.floor_of(place)
		_way_for = []
		_climbs_to = ""
		return false
	var glass := _glass()
	if glass and before > HEARD_OUTSIDE and _on_wall <= HEARD_OUTSIDE:
		_game.sounds.play_from(APARTMENT, "drag", _game, glass.position.x, 0.5)
		_game.hint_from(APARTMENT, glass.position.x, 0.6)
		if _game.shown_place() == APARTMENT:
			_game.say("Something is on the balcony.")
	if _on_wall > BalconyClimber.COMES_DOWN: # it cannot see the glass yet
		return true
	var door := _open_window()
	if door == null: # shut, or somebody was quicker
		_on_wall = 0.0
		glass_shut_until = _game.traces.now() + TRIES_GLASS_AGAIN
		_leave_balcony()
		if _game.shown_place() == APARTMENT:
			_game.say("Something scratches at the glass, and lets go.")
		return false
	if _on_wall > 0.0:
		if not is_instance_valid(_on_balcony):
			_on_balcony = BalconyClimber.at(door)
		_on_balcony.show_at(_on_wall)
		return true
	_leave_balcony()
	place = APARTMENT
	x = door.position.x
	_floor = _game.building.floor_of(APARTMENT)
	_visit = randf_range(VISITS.x, VISITS.y)
	_way_for = []
	_game.sounds.play_from(APARTMENT, "door", _game, x, 0.7)
	if _clear_of_them() > 0.0 or _hears_breathing():
		_go_for_them()
	else:
		_begin_search()
		_search = LURED_LEAST
	return false


func _glass() -> BalconyDoor:
	for node in _game.place_called(APARTMENT).get_children():
		if node is BalconyDoor:
			return node
	return null


## Somebody is close by and breathes. Whoever holds their breath or hides is not there for it, and a shut door takes most of it.
func _hears_breathing() -> bool:
	var survivor := _game.survivor
	return is_here() and not _game.is_between_places() and not survivor.holding_breath and not survivor.is_hidden() and not survivor.is_hiding() and gap() < HEARS_GASPING * (1.0 if senses.is_open(survivor.world_x) else UNDER_DOOR)


func _leave_balcony() -> void:
	if is_instance_valid(_on_balcony):
		_on_balcony.queue_free()


func is_starving() -> bool:
	return hunger.level >= STARVING


## The survivor is in its way while it has something to do. It comes up to them and tells them to go, once. Or it has had
## enough of them already.
func _be_disturbed() -> void:
	if _grace > 0.0 or state == State.WARN:
		return
	var work := "%d %s" % [_game.clock.day, _dragged.id if _dragged else (_meal.id if _meal else place)]
	if work == _told_about or is_starving() or is_angry() or randf() < NO_WARNING + 0.25 * boldness():
		_go_for_them()
		return
	_told_about = work
	_busy = state
	state = State.WARN
	_said = 0.0
	_spoke = false
	roused = 0.0
	met = maxi(met, 1)
	_met_rests = MEETS_AGAIN


func _go_for_them() -> void:
	_grace = 0.0
	_dragged = null
	calm = 0.0
	_lured = false
	_dare = 1.0
	roused = 1.6
	sure = 1.0
	if _has_them(JUST_NOW) or _hears_breathing():
		heard_x = _game.survivor.world_x
	elif _thinks_in() == place:
		heard_x = knows.player.x
	elif heard_in != place:
		heard_x = x
	heard_in = place
	_chase = maxf(_chase, CHASES.x * 0.5)
	state = State.HUNT


## Up to them, face to face.
func _warn(delta: float) -> void:
	if not is_here() or _game.is_between_places() or not _has_them(WARNS_FOR):
		_back_to_work()
		return
	var at := _game.survivor.world_x if _has_them(JUST_NOW) else heard_x
	_face(at)
	if _said == 0.0 and absf(at - x) > SAYS_FROM:
		_play("walk")
		var was := x
		_move(at + signf(x - at) * (SAYS_FROM - 6.0), place, STALKS * 1.3, delta)
		if state == State.WARN and absf(x - was) > 0.01:
			return
	_play("leave")
	_said += delta
	if _said > SPEAKS_AT and not _spoke:
		_spoke = true
		_game.whisper.say(_game, "LEAVE", x + facing * 24.0)
		_game.sounds.play_from(place, "leave" if _game.sounds.has_sound("leave") else "mimic_breath", _game, x, 1.0)
		_game.needs.take({"sanity": -0.04})
	if _said > SAYS:
		_grace = GRACE
		_back_to_work()


func _back_to_work() -> void:
	roused = 0.0
	sure = 0.0
	if _busy == State.DRAG and _dragged:
		state = State.DRAG
	elif _busy == State.FEED and _meal and is_instance_valid(_meal.body):
		state = State.FEED
	else:
		_next_walk()


## It lets them past for a minute. Who is still there after that is hunted.
func _mind_work(delta: float) -> void:
	if _grace <= 0.0 or state == State.WARN:
		return
	_grace -= delta
	if _thinks_in() != place and not state in [State.DRAG, State.FEED]: # they have gone, as far as it knows
		_grace = 0.0
		return
	if _grace > 0.0:
		return
	if is_here() and _thinks_in() == place:
		_go_for_them()


## Somebody was in there, or something was heard behind that door.
func _suspects(room: String) -> bool:
	return _heard_there.has(room) or heat.get(room, 0.0) > 0.3 or knows.has("player") and knows.player.place == room


## The hall on this floor that it has not been in for the longest time.
func _patrols() -> bool:
	if not Building.HALLS.has(_floor) or _floor == 26 or randf() < 0.3:
		return false
	var building := _game.building
	var best := ""
	for short: String in Building.HALLS[_floor]:
		var hall := Building.place(short)
		if hall == place or _shuns(hall) or best and _been.get(hall, -INF) >= _been.get(best, -INF):
			continue
		if _is_free(_route(place, x, hall, building.width(hall) / 2.0, true)):
			best = hall
	if best == "":
		return false
	_goal_in = best
	_goal = randf_range(120.0, building.width(best) - 120.0)
	for i in 4:
		if _is_free(_route(place, x, best, _goal, true)):
			return true
		_goal = randf_range(120.0, building.width(best) - 120.0)
	return false


## --- The soldiers at night

## How often it goes for them in a night, before its mood has a say in it.
const NIGHT_ATTACKS := 0.12
var _night := -1
var _attacks_at := INF


func _mind_men(_delta: float) -> void:
	if _game.clock.night() < 0.9 or _game.squad.men.is_empty() or _game.traces.now() - _men_at > FORGETS_MEN or is_hurt(): # it has to know of them
		return
	var night: int = _game.clock.day + (1 if _game.clock.hour > 12.0 else 0)
	if night != _night: # it makes up its mind once
		_night = night
		var wants := NIGHT_ATTACKS + 0.4 * anger + 0.25 * maxf(0.0, mood.now.y) + (0.35 if hunger.is_hungry() else 0.0)
		wants *= hunt.eagerness()
		_attacks_at = _game.traces.now() + randf_range(0.5, 6.0) if randf() < wants else INF
	if _game.traces.now() < _attacks_at or not state in [State.ROAM, State.LISTEN, State.SPY, State.TRACK, State.OFF, State.LURK]:
		return
	_attacks_at = INF
	attack_men()


## To where it last saw, heard or smelled one of them. For the console and for tests it can be told where they are.
func attack_men(told := false) -> bool:
	if is_hurt():
		return false
	if state == State.AWAY:
		settle()
	if told:
		var man := _game.squad.nearest(place, x)
		if man:
			senses.be_told(man.id_of(), man.place, man.x)
	var them := _quarry()
	if them.is_empty() or _is_too_bright_for_it(them.place):
		return false
	_leave_grille()
	_after_men = false
	_ambushes = false
	_leaves_men_until = 0.0
	if _game.squad.has_method("attacked_by_night"):
		_game.squad.call("attacked_by_night")
	_come_down(them.place, them.x)
	_angry_at_men = PURSUES * 4.0 # the way there is long
	_seeks_for = -1.0
	_cuts = _light_of_theirs(them.place) if not them.man is Folk or them.man.has_gun() else [] # nobody else can use the light against it
	state = State.PURSUE
	return true


## What gives them light, and it can get at unseen: their generator, or else the box of the hall they are in. Light makes it
## weaker, so that goes first. [what, place, x], or [].
func _light_of_theirs(where_they_are: String) -> Array:
	var watched := func(where: String, at_x: float) -> bool:
		return _game.alife.everybody().any(func(other: Soldier) -> bool:
			var known := senses.last_known(other.id_of())
			return known and known.place == where and absf(known.x - at_x) < UNSEEN_FROM)
	var level: int = _game.building.floor_of(where_they_are)
	for short: String in Building.HALLS.get(level, []) + ["stairs_%d" % level, Building.GENERATORS.get(level, [""])[0]]:
		var hall := Building.place(short)
		if short == "" or not GameMap.has(short) or level in Blackout.LIT or _game.blackout.has_mains(level) and not hunt.lamps.knows_on(level): # with the mains on, stopping it only puts out violet lamps. Where the survivor begins it waits for days, see ItsGenerators
			continue
		var engine := _game.place_called(hall).get_node_or_null("Generator") as Generator
		if engine and engine.running and not watched.call(hall, engine.position.x) and (hall == place or not _route(place, x, hall, engine.position.x).is_empty()):
			return ["generator", hall, engine.position.x]
	var box := _game.place_called(where_they_are).get_node_or_null("JunctionBox") as JunctionBox
	if box and box.plug and _game.building.is_bright(where_they_are) and not watched.call(where_they_are, box.position.x) and (where_they_are == place or not _route(place, x, where_they_are, box.position.x).is_empty()):
		return ["box", where_they_are, box.position.x]
	return []


## Goes there first and puts it out. True while it is busy with that. Being shot at makes it forget about it.
func _cuts_light(delta: float) -> bool:
	if _cuts.is_empty() or _cuts[0] == "done":
		return false
	var level := _game.place_called(_cuts[1])
	var engine := level.get_node_or_null("Generator") as Generator
	var box := level.get_node_or_null("JunctionBox") as JunctionBox
	var burns: bool = engine != null and engine.running if _cuts[0] == "generator" else box != null and box.plug
	if not burns or place != _cuts[1] and _route(place, x, _cuts[1], _cuts[2]).is_empty():
		_cuts = ["done"]
		return false
	if place != _cuts[1] or absf(x - _cuts[2]) > 24.0:
		_blow_in = BLOW
		_move(_cuts[2] - facing * 20.0, _cuts[1], GOES, delta)
		return true
	_play("bang")
	_face(_cuts[2])
	_blow_in -= delta
	if _blow_in > 0.0:
		return true
	if _cuts[0] == "generator":
		engine.stop() # only off: what it does to one that has run for days is up to ItsGenerators
		_game.sounds.play_from(place, "bang", _game, x, 0.9)
		_game.hint_from(place, x, 0.9)
	else:
		box.knock_out(_game)
	_cuts = ["done"]
	return true


## --- Through a hole in the wall or the ceiling

## So many seconds it takes to get in, and as many to get out again on the other side. Time to get away from it.
const SQUEEZES := 3.5
## Its pictures for that, each this wide and high: first those of climbing up into a hole, then those of lying down and
## pulling itself along the floor. The row its feet stand on, and how far right of the middle its body is.
const HOLE_ART := preload("res://art/mimic_vents.png")
const HOLE_GRID := Vector2i(7, 5)
const HOLE_CELL := 256
const HOLE_FEET := 249
const HOLE_BESIDE := 18.0
const CLIMBING := 17
const UP_TO_WALL := 13
const LYING := 7
const PULLING := 10
## How often it pulls, how far before the hole it lies down, how far it has to pull until its feet are in, and the share of
## the time that lying down takes.
const PULLS := 3
const LIES_BEFORE := 74.0
const FEET_BEHIND := 140.0
const LIES_DOWN := 0.3
## Which hole: {way, out (coming out of it), done (from 0 to 1), low, x, line (the edge it goes in at), from, side}.
var _hole := {}
## So far above the ground it lost its hold.
var _lifted := 0.0


func is_in_hole() -> bool:
	return not _hole.is_empty()


## Where it lies down for a hole near the floor. A higher one it goes right up to.
func _short_of(at_x: float) -> float:
	var hole := _opening_at(place, at_x)
	return at_x - signf(at_x - x) * minf(absf(at_x - x), LIES_BEFORE) if hole and hole.low else at_x


## What is there to see of an opening: whether it is near the floor, and the edge that hides whoever goes in.
func _opening_at(where: String, at_x: float) -> Dictionary:
	var level := _game.place_called(where)
	for node in level.get_children():
		if absf(node.position.x - at_x) > 60.0 if node is Vent or node is CeilingHatch else true:
			continue
		if node is CeilingHatch:
			return {low = false, x = node.position.x, line = node.position.y + 4.0}
		if (node as Vent).kind == "drop":
			continue
		var middle := (node as Vent).middle_of_grille()
		var is_low := level.low or middle.y > 215.0
		return {low = is_low, x = middle.x, line = middle.y + (14.0 if is_low else 11.0)}
	return {}


## False when there is nothing to see of that: between two ducts, or from inside one where nobody is.
func _begins_to_squeeze(way: Array, out: bool) -> bool:
	if Building.is_duct(place) and (Building.is_duct(way[0]) or not is_shown()):
		return false
	var hole := _opening_at(place, x)
	if hole.is_empty():
		return false
	var level := _level()
	_hole = hole
	_hole.way = way
	_hole.out = out
	_hole.done = 0.0
	_hole.from = x
	_hole.side = signf(hole.x - x) if absf(hole.x - x) > 1.0 else facing
	if out: # towards the longer side of the room
		_hole.side = 1.0 if level.walk_to - hole.x > hole.x - level.walk_from else -1.0
	facing = _hole.side
	_time = 0.0
	_lifted = 0.0
	_squeeze(0.0)
	return true


func _squeeze(delta: float) -> void:
	var before: float = _hole.done
	_hole.done = minf(before + delta / SQUEEZES, 1.0)
	var way: Array = _hole.way
	var done: float = _hole.done
	var share := 1.0 - done if _hole.out else done
	if _hole.low:
		var start: float = _hole.x - _hole.side * LIES_BEFORE
		if _hole.out:
			start = clampf(_hole.x + _hole.side * LIES_BEFORE, _level().walk_from, _level().walk_to)
		if share < LIES_DOWN:
			x = lerpf(start if _hole.out else _hole.from, start, share / LIES_DOWN)
		else:
			var goes := _pulled((share - LIES_DOWN) / (1.0 - LIES_DOWN)) if not _hole.out else 1.0 - _pulled(1.0 - (share - LIES_DOWN) / (1.0 - LIES_DOWN))
			x = lerpf(start, _hole.x + (FEET_BEHIND if not _hole.out else -FEET_BEHIND) * _hole.side, goes)
	else:
		x = _hole.x
	for beat: float in [0.35, 0.6, 0.85]:
		if before < beat and done >= beat:
			_game.sounds.play_from(place, "vent_crawl", _game, _hole.x, 0.6)
			_game.hint_from(place, _hole.x, 0.7)
	if done < 1.0:
		return
	var out: bool = _hole.out
	_hole = {}
	if out:
		return
	x = way[1]
	if state == State.FLEE:
		_get_away()
	else:
		_go_through(way)


## How far it has come by pulling: the arms bend and drag it on, then they reach ahead while it lies still.
func _pulled(share: float) -> float:
	var at := share * PULLS
	return (floorf(at) + smoothstep(0.0, 0.7, fmod(at, 1.0))) / PULLS if share < 1.0 else 1.0


## Hit while it hangs there or lies halfway in: back down onto its feet.
func _let_go() -> void:
	if not _hole.low:
		_lifted = maxf(0.0, (HOLE_FEET - _hole_line()) * 0.4)
	else:
		x = _hole.x - _hole.side * LIES_BEFORE * (-1.0 if _hole.out else 1.0)
	x = clampf(x, _level().walk_from, _level().walk_to)
	_hole = {}


## The edge of the hole, as a row of its picture.
func _hole_line() -> float:
	return HOLE_FEET - (_feet_at() - _hole.line)


func _feet_at() -> float:
	return _game.survivor.ground() - roundf(_level().height_at(x)) + 67.0


## The pictures for a hole are on a sheet of their own.
func _take_sheet() -> void:
	var grid := HOLE_GRID if _hole else (Grab.GRID if grab.is_on() else (Lash.GRID if lash.has_arm_out() else Vector2i(COLUMNS, ROWS)))
	if hframes == grid.x:
		return
	frame = 0
	texture = HOLE_ART if _hole else (Grab.ART if grab.is_on() else (Lash.ART if lash.has_arm_out() else load("res://art/mimic.png")))
	hframes = grid.x
	vframes = grid.y
	var look := material as ShaderMaterial
	look.set_shader_parameter("grid", Vector2(grid))
	look.set_shader_parameter("head", Vector2(78.0, 130.0) if _hole else (Vector2(30.0, 82.0) if grab.is_on() or lash.has_arm_out() else Vector2(6.0, 58.0)))
	look.set_shader_parameter("seen", Vector4(-9999.0, -9999.0, 9999.0, 9999.0))


func _show_squeezing() -> void:
	if _hole.is_empty():
		return
	var share: float = 1.0 - _hole.done if _hole.out else _hole.done
	var seen := Vector4(-9999.0, -9999.0, 9999.0, 9999.0)
	var up := 0.0
	if _hole.low:
		if share < LIES_DOWN:
			frame = CLIMBING + mini(int(share / LIES_DOWN * LYING), LYING - 1)
		else:
			var beat := fmod((share - LIES_DOWN) / (1.0 - LIES_DOWN) * PULLS, 1.0)
			if _hole.out:
				beat = fmod((1.0 - share) / (1.0 - LIES_DOWN) * PULLS, 1.0)
			frame = CLIMBING + LYING + clampi(int((beat / 0.7 if beat < 0.7 else (1.0 - beat) / 0.3) * PULLING), 0, PULLING - 1)
		up = (_feet_at() - _hole.line) * smoothstep(0.0, LIES_DOWN, share)
		# Beyond the middle of the hole it is behind the wall. The pictures all look to the right.
		var edge: float = HOLE_CELL / 2.0 + HOLE_BESIDE + (_hole.x - x) * facing
		if _hole.out:
			seen.x = edge
		else:
			seen.z = edge
	else:
		var in_wall: bool = _hole.line > 110.0 # not as far up, and until it has its arms in there it stands in front of it
		frame = mini(int(share * 1.12 * (UP_TO_WALL if in_wall else CLIMBING)), CLIMBING - 1)
		up = 60.0 * smoothstep(0.86, 1.0, share)
		seen.y = _hole_line() + up - (90.0 * smoothstep(0.42, 0.26, share) if in_wall else 0.0)
	position = Vector2(floorf(x) - HOLE_BESIDE * facing, _feet_at() - HOLE_FEET + HOLE_CELL / 2.0 - roundf(up))
	(material as ShaderMaterial).set_shader_parameter("seen", seen)


## --- Wounds, and what it learns

## So many bullets of the soldiers' guns it takes before it runs, on the first day and later. One of a pistol counts the same, whoever fires it.
## In light it bears only this share of that.
const BEARS := Vector2(20.0, 40.0)
## It is that strong from this day on, and one is so much stronger or weaker than another.
const GROWN_UP := 8.0
const DIFFERS := 2.0
const SHOT_OF_MEN := 1.0
const SHOT_OF_PISTOL := 1.0
const BEARS_IN_LIGHT := 0.7
const SHIELDED := 0.8
## So many of them heal in an hour, and no more than so many as long as it fights. In its nest so many percent of its health heal
## each minute of the clock, more while it is fed or eats there. All of that costs it food, see Hunger. Without any health left it
## lies there until it is whole again, and goes out on a hunt then, see ItsHunt.comes_back. Noise near its nest gets it up sooner,
## see `_stirs`.
const HEALS := 4.0
const HEALS_IN_FIGHT := 1.5
const HEALS_IN_NEST := 5.0
const HEALS_FED := 10.0
const FLEES := 1.5
const CRIES_AGAIN := Vector2(3.5, 6.0)
const DRIPS_EVERY := 150.0
## It gets home within so many seconds at the most.
const GETS_HOME := 260.0
const FASTER := 1.18
const HARDENED := 0.5
## From how near and how far it charges, how fast, how far, and seconds until the next time.
const CHARGES_FROM := Vector2(150.0, 420.0)
const CHARGES := 300.0
const CHARGES_FAR := 560.0
const CHARGES_AGAIN := 25.0
## Somebody unarmed who runs away from it is faster than it walks. It leaps after them at once, from nearer by and again sooner.
const FROM_RUNNER := 40.0
const WINDS_AT_RUNNER := 0.15
const AT_RUNNERS := 6.5
const CHARGES_AT_MEN := Vector2(6.0, 11.0)
const WINDS_UP := 0.8
var wounds := 0.0
var wounds_bears := BEARS.x
var _tougher := randf_range(-DIFFERS, DIFFERS)
## It lies in its nest until then, in hours since the first day.
var hurt_until := 0.0
var _heals_here := false
## What it has eaten up, how often somebody got away from it, and the day it learned the last thing.
var bodies_eaten := 0
var escaped_from := 0
var grew_on := 0
var _was_stunned := false
## Where the hole is: [hall or room, x, duct, x in there, which way that is].
var _flees_to := []
## It has had enough, and is on its way back to where it sleeps. It stays that way until it lies there.
var _beaten := false
## It has already gone off once in this fight, to come from somewhere else.
var _broke_off := false
## Seconds until it gives up getting there, and until the next cry.
var _withdraws_for := 0.0
var _cries_in := 0.0
var _drips_in := 0.0
var _ran_men: Array[Soldier] = []
var _ran_over := false
var _charges_to := 0.0
var _gets_low := Crawl.new()
var _charge_rests := 0.0
var _winds := 0.0


## What is left of its health and how much it has at the most, in bullets. Both are smaller in light. Without any left it runs
## for its nest.
func bears_now() -> Vector2:
	return Vector2(maxf(0.0, wounds_bears - wounds), wounds_bears) * _bears_in_light()


## From 0 to 1.
func health_left() -> float:
	return clampf(1.0 - wounds / maxf(wounds_bears, 0.01), 0.0, 1.0)


func _is_fighting() -> bool:
	return _angry_at_men > 0.0 or _shots_felt > 0.0 or state in [State.HUNT, State.PURSUE, State.CHARGE, State.FLEE, State.WITHDRAW, State.GRAB, State.HURT, State.LASH]


## Percent of its health that come back in a minute of the clock.
func heals_now() -> float:
	if _beaten:
		return 0.0
	if place == nest and not _is_fighting():
		return HEALS_FED if hunger.is_fed() or state == State.FEED else HEALS_IN_NEST
	var heals: float = Cast.of("father", "heals")
	return (minf(heals, HEALS_IN_FIGHT) if _is_fighting() else heals) / maxf(wounds_bears, 0.01) * 100.0 / 60.0


## What light leaves of its health. In more than a beam it is less still.
func _bears_in_light() -> float:
	var light := light_on_it()
	return pow(Cast.of("father", "in_light"), maxf(light, 1.0)) if light > 0.3 else 1.0


func is_hurt() -> bool:
	return _beaten or _game != null and hurt_until > _game.traces.now()


func is_charging() -> bool:
	return state in [State.FLEE, State.CHARGE]


## Another hole in it. True when that was one too many. `exact` is for a gun with its own measure: light and what it has learned
## change nothing about that.
func _be_wounded(by: float, exact := false) -> bool:
	wounds += by if exact else by * 1.0 / _bears_in_light() * (SHIELDED if has_ability("shield") else 1.0)
	_leak()
	if wounds < wounds_bears or _beaten:
		_cry(false)
		return state == State.FLEE
	_beaten = true
	hunt.was_driven_off(_shot_by_men)
	revenge.gives_up()
	_game.converts.come_to(place, x)
	_cry(true)
	if _game.traces.now() - _hit_in_hive < HIVE_FIGHT:
		leaves_hive()
	if state == State.FLEE:
		return true
	_drop_all()
	_run_for_vent()
	return true


## It screams when it is hurt, so loud that it gets through five floors: at first and at the end with all it has, and in
## between again and again.
func _cry(all: bool) -> void:
	if _cries_in > 0.0 and not all:
		return
	_game.sounds.play_shot(place, "screech" if all or wounds < 4.0 or _cries_in < -20.0 else "mimic_hurt", _game, x, 1.0)
	_game.hint_from(place, x, 1.6)
	_game.squad.hear_it(place, x)
	_cries_in = randf_range(CRIES_AGAIN.x, CRIES_AGAIN.y)


## What runs out of it is black, and sticks.
func _leak() -> void:
	_game.traces.add_strange(place, x, "ooze", 1.0, facing, 0.0, Mind.IT)


## How much of it is left, from 0 to 1.
func health() -> float:
	return 0.0 if is_hurt() else clampf(1.0 - wounds / wounds_bears, 0.0, 1.0)


## What it takes on this day.
func _toughness() -> float:
	return lerpf(Cast.of("father", "bears"), Cast.of("father", "bears_later"), _grown()) + _tougher


## From 0 on the first day to 1.
func _grown() -> float:
	return clampf((_game.clock.day - 1.0) / (GROWN_UP - 1.0), 0.0, 1.0)


## The part of what it bears that one shot takes, when so many beat it on the first day and once it is grown up.
func part_of(shots: Vector2) -> float:
	return 1.0001 / lerpf(shots.x, shots.y, _grown())


## The nearest hole in a wall or a ceiling that it can get to without a door in between, and through whoever stands in the way.
## With `comes_again` it is not done with them, and then only when there is one in here.
func _run_for_vent(comes_again := false) -> void:
	var building := _game.building
	var best := INF
	_flees_to = []
	for riser: Array in Building.RISERS:
		var where := Building.place(riser[0])
		if building.is_hall(where) and building.floor_of(where) == building.floor_of(place):
			var far := absf(riser[1] - x) if where == place else 2500.0
			if far < best and (where == place and not building.is_barred(place, x, riser[1]) or where != place and _is_free(_route(place, x, where, riser[1]))):
				best = far
				_flees_to = [where, riser[1], Building.place(riser[2]), riser[3], Building.Way.RISER]
	for room: String in Building.VENTS:
		var where := Building.place(room)
		if building.floor_of(where) != building.floor_of(place) or building.is_welded(room):
			continue
		var far: float = absf(Building.VENTS[room][1] - x) if where == place else 1200.0 + absf(Building.ROOMS[room][2] - x if Building.ROOMS.has(room) and Building.place(Building.ROOMS[room][1]) == place else 1500.0)
		if far < best and (where == place or _is_free(_route(place, x, where, Building.VENTS[room][1]))):
			best = far
			_flees_to = [where, Building.VENTS[room][1], Building.place(Building.duct_of(room)), Building.VENTS[room][2], Building.Way.VENT]
	if comes_again and (_flees_to.is_empty() or _flees_to[0] != place):
		return
	state = State.FLEE
	_ran_over = false
	_ran_men.clear()
	_way_for = []
	_angry_at_men = 0.0
	_after = 0.0
	_chase = 0.0
	fury = 0.0
	_grace = 0.0


## Straight there, and through whoever stands in the way. Then up into the ceiling.
func _flee(delta: float) -> void:
	_play("dash")
	_run_down()
	_drip(delta)
	if _flees_to and not _move(_short_of(_flees_to[1]) if place == _flees_to[0] and _flees_to[4] == Building.Way.VENT else _flees_to[1], _flees_to[0], RUNS * FLEES, delta) or state != State.FLEE:
		return
	if _flees_to and place == _flees_to[0]:
		if not _begins_to_squeeze([_flees_to[2], _flees_to[1], _flees_to[3], _flees_to[4]], false):
			_get_away()
	else: # no hole anywhere near: on foot, then
		_begin_withdrawal()


## Into the tin, which gives every movement away.
func _get_away() -> void:
	var way := [_flees_to[2], _flees_to[1], _flees_to[3], _flees_to[4]]
	if way[3] == Building.Way.RISER:
		_get_through_hatch(way)
	else:
		_game.building.known_vents[Building.short(place)] = true
		_get_through_vent(way)
	_game.sounds.play_shot(place, "vent_breaks", _game, x, 0.8)
	_game.hint_from(place, x, 1.0)
	if is_here():
		_game.say("Into the vents. It is hurt." if _beaten else "Up into the vents. It isn't done.")
	place = way[0]
	x = way[2]
	_begin_withdrawal()


func _begin_withdrawal() -> void:
	state = State.WITHDRAW
	_way_for = []
	_withdraws_for = GETS_HOME if _beaten or hunt.keeps_off(place) else randf_range(BREAKS_OFF_FOR.x, BREAKS_OFF_FOR.y)


## Home through the ducts, step by step, and everybody can hear where it is. Or only round to another hole.
func _withdraw(delta: float) -> void:
	_play("run" if _level().low else "dash")
	_withdraws_for -= delta
	if wounds > 0.0:
		_drip(delta)
	if _beaten:
		if _cries_in < -8.0:
			_game.sounds.play_shot(place, "groan", _game, x, 0.6)
			_cries_in = randf_range(-3.0, 0.0)
		if _move(_sleeps_at(), nest, RUNS * FLEES, delta) and state == State.WITHDRAW or _withdraws_for <= 0.0:
			_lie_down()
		return
	if hunt.respects():
		if _move(_sleeps_at(), nest, GOES, delta) and state == State.WITHDRAW or _withdraws_for <= 0.0:
			_broke_off = false
			_floor = lives_on
			_visit = 0.0
			state = State.LISTEN
			_wait = 2.0
		return
	var level := _level()
	if _move(level.walk_from + 60.0 if fmod(_withdraws_for, 8.0) > 4.0 else level.walk_to - 60.0, place, GOES, delta) and state != State.WITHDRAW:
		return
	if _withdraws_for <= 0.0:
		_next_walk()
		attack_men()


func _drip(delta: float) -> void:
	_drips_in -= delta * RUNS
	if _drips_in <= 0.0:
		_drips_in = DRIPS_EVERY
		_leak()


## In its nest it licks its wounds, and it does not forget what made them.
func _lie_down() -> void:
	_shots_felt = 0.0 # at rest in its nest it is no longer in a fight, however many hit it before
	_forget()
	var gone := 1.0 - health_left()
	woken_by = []
	_stirred = 0.0
	_heals_here = true
	_beaten = false
	_broke_off = false
	_tougher = randf_range(-DIFFERS, DIFFERS)
	wounds_bears = _toughness()
	wounds = gone * wounds_bears
	_angry_at_men = 0.0
	place = nest
	x = _sleeps_at()
	_floor = lives_on
	_visit = VISITS.y
	state = State.SLEEP
	hurt_until = _whole_at()
	_leaves_men_until = hurt_until
	_time = 0.0
	grow("shot")


func _whole_at() -> float:
	return _game.traces.now() + (1.0 - health_left()) * 100.0 / maxf(heals_now(), 0.01) / 60.0


## What it needed from its nest in hours that nobody watched.
func _healed_meanwhile(hours: float) -> void:
	var part := minf(1.0 - health_left(), hours * 60.0 * HEALS_IN_NEST / 100.0)
	wounds -= part * wounds_bears
	hunger.heals(part)
	if wounds < 0.01:
		wounds = 0.0
		_beaten = false
		_heals_here = false
		hurt_until = 0.0


func _mind_wounds(delta: float) -> void:
	_charge_rests -= delta
	_cries_in -= delta
	wounds_bears = _toughness()
	if _angry_at_men <= 0.0 and not state in [State.FLEE, State.WITHDRAW, State.PURSUE, State.HURT]:
		_broke_off = false
	if _heals_here and not is_hurt(): # whole again, also after hours that nobody counted
		_heals_here = false
		hunger.heals(1.0 - health_left())
		wounds = 0.0
	if not _beaten and wounds > 0.0:
		var part := minf(1.0 - health_left(), heals_now() / 100.0 * delta / _game.clock.seconds_per_hour * 60.0)
		wounds = maxf(0.0, wounds - part * wounds_bears)
		hunger.heals(part)
		if _heals_here:
			hurt_until = _whole_at()


## Somebody it runs into at full speed goes down. Once for each run.
func _run_down() -> void:
	var survivor := _game.survivor
	if not _ran_over and is_here() and gap() < 34.0 and not survivor.is_hidden() and not _game.is_between_places():
		_ran_over = true
		survivor.stumble()
		_game.body.hurt(["left_arm", "right_arm", "left_leg"].pick_random(), "sprain")
		_game.needs.take({"health": -0.14, "sanity": -0.05})
		_game.sounds.play("kick", _game, survivor.world_x)
		_game.say("It ran right over me.")
	for man in _game.alife.everybody():
		if man.is_awake() and man.place == place and absf(man.x - x) < 34.0 and not man in _ran_men: # each of them once
			_ran_men.append(man)
			_game.squad.call("run_over", man)


func _may_charge() -> bool:
	return has_ability("charge") and _charge_rests <= 0.0 and _has_them(JUST_NOW) and _to_them() > CHARGES_FROM.x and _to_them() < CHARGES_FROM.y and _is_run_free(heard_x)


## Nothing in between that stops a charge, or that it has to crawl below.
func _is_run_free(to: float) -> bool:
	return not _level().low and not _game.building.is_barred(place, x, to) and LowGap.between(_game, place, x, to) == null


## From 0 to 1: how far down it is to get through below a fallen ceiling.
func low() -> float:
	return _gets_low.low(_game, place, x)


func _begin_charge(at_x := INF) -> void:
	_charge_rests = CHARGES_AGAIN
	state = State.CHARGE
	_winds = WINDS_UP
	_ran_over = false
	_ran_men.clear()
	_face(at_x if at_x < INF else heard_x)
	_charges_to = clampf(x + facing * CHARGES_FAR, _level().walk_from, _level().walk_to)
	var fallen := LowGap.between(_game, place, x, _charges_to)
	if fallen: # as far as that
		_charges_to = fallen.middle() - facing * (Crawl.REACH + 1.0)
	_game.sounds.play_from(place, "mimic_hunts", _game, x, 1.0)


## Down on its hands, and then a straight line. It cannot turn, and it needs a moment afterwards.
func _charge(delta: float) -> void:
	_winds -= delta
	if _winds > 0.0:
		_play("sniff")
		return
	_play("dash")
	if lash.gets_them(): # whom it threw there
		return
	_run_down()
	if _move(_charges_to, place, CHARGES, delta) and state == State.CHARGE:
		_stunned = false
		_blinded = false
		state = State.HURT
		_wait = 1.2 if _angry_at_men <= 0.0 else 0.6
		_time = 0.0


## How likely a blow is to do something to a door. It struggles with them, most of all in the beginning.
func strength() -> float:
	return clampf(0.4 + 0.05 * (abilities.size() - int(has_ability("calls"))) + (0.25 if has_ability("strong") else 0.0) + (0.15 if fury > 0.0 else 0.0), 0.0, 1.0)


func _strain() -> void:
	var room := _door_between(place, _way_on[0]) if _way_on else ""
	var sprite := _door_sprite(room, _game.level.scene_file_path) if room else null
	if sprite:
		_game.show_sound(sprite.position + Vector2(29, 60), 0.8)
		sprite.offset.x = 1.0
		sprite.create_tween().tween_property(sprite, "offset:x", 0.0, 0.3)
	if _tried >= PATIENCE + 2:
		_door_held(room)


## What it can learn, and what that takes.
const ABILITIES := {
	"hardened": "light and bangs stop it for half as long", "noise_traps": "it strings wires", "spikes": "it sets spikes",
	"speed": "it is faster", "climbs": "it climbs the walls outside and comes in where a window is open", "shield": "bullets do half as much",
	"charge": "it charges", "strong": "doors give way sooner", "keen": "it smells people from further away", "convert": "it makes others",
	"lash": "it throws a tentacle out of its arm that catches everybody who stands", # see Lash
	"calls": "it calls rooms over the intercom and comes where somebody picks up", # learned by listening, see ItsCalls
}


## One more thing it can do. `why` is "body", "shot" or "" for the console. No more than one a day, except after wounds.
func grow(why := "") -> String:
	if not Cast.of("father", "grows") and why != "" or why == "body" and grew_on >= _game.clock.day:
		return ""
	for what in _wants(why):
		if not abilities.has(what):
			abilities[what] = _game.clock.day
			grew_on = _game.clock.day
			return what
	return ""


## What it would learn next, best first. Making others is nothing that it learns from eating, see Turning.
func _wants(why: String) -> Array:
	var best := []
	if why == "shot":
		best = ["shield", "lash", "charge"]
	if _was_stunned:
		best.append("hardened")
	if escaped_from >= 3:
		best.append("speed")
	if escaped_from >= 1: # so that it gets them the next time
		best.append("lash")
	best.append_array(["noise_traps", "lash", "spikes", "strong"])
	if bodies_eaten >= 3:
		best.append("climbs")
	best.append_array(["keen", "charge", "speed"])
	best.append_array(["shield", "hardened"])
	if why == "":
		best.append_array(["climbs", "convert", "calls"])
	return best


## Nothing is left of a body.
func has_eaten_up() -> void:
	bodies_eaten += 1
	grow("body")


func _way_to_there(where: String, at_x: float) -> bool:
	return where == place or not _route(place, x, where, at_x).is_empty()


## --- Its own traps

## How many it keeps, how far from the survivor's door, how often it lays one where it finds tracks, and seconds between two.
const MOST_TRAPS := 5
const LAYS := 0.35
const LAYS_AGAIN := 240.0
const LAYS_FOR := 3.4
## Hours that it stays near spikes and waits, and that a trap lasts.
const TRAP_WAITS := Vector2(0.5, 2.0)
const TRAP_LASTS := 40.0
## [kind, place, x, when, name]
var traps := []
var _laying := ""
var _lay_rests := 60.0
var _watches_trap := 0.0


func _begins_trap() -> bool:
	var now := _game.traces.now()
	for trap: Array in traps.duplicate():
		if now - trap[3] > TRAP_LASTS:
			traps.erase(trap)
	if now < _watches_trap and traps: # not far from it, in the dark
		var last: Array = traps[-1]
		var to := clampf(last[2] + (420.0 if last[2] < _game.building.width(last[1]) / 2.0 else -420.0), 80.0, _game.building.width(last[1]) - 80.0)
		if _is_free(_route(place, x, last[1], to, true)) or place == last[1]:
			if place == last[1] and absf(x - to) < 30.0:
				_listen(randf_range(8.0, 16.0))
				return true
			_goal_in = last[1]
			_goal = to
			return true
	if _lay_rests > now or _level().low or Building.is_duct(place) or _to_them() < 700.0 or absf(x - _level().walk_from) < 60.0 or absf(x - _level().walk_to) < 60.0:
		return false
	var worth: float = maxf(heat.get(place, 0.0), 1.0 if knows_home() and place in [APARTMENT, _game.building.section_of(APARTMENT)] else 0.0)
	if worth < 0.3 or randf() > LAYS * minf(worth, 1.5) or traps.any(func(trap: Array) -> bool: return trap[1] == place and absf(trap[2] - x) < 160.0) or _is_in_the_way():
		return false
	var kinds := ["ooze"]
	if has_ability("noise_traps"):
		kinds.append("wire")
	if has_ability("spikes"):
		kinds.append("spikes")
	lay_trap(kinds.pick_random())
	return true


func lay_trap(kind: String) -> void:
	_laying = kind
	_wait = LAYS_FOR
	_time = 0.0
	state = State.LAY


func _lay(delta: float) -> void:
	if _laying == "convert": # bent over a body
		_game.converts.turning.work(delta)
		return
	_play("ooze" if _laying == "ooze" else "sniff")
	_bent = 1.0 if _laying != "ooze" else 0.0
	_wait -= delta
	if _wait > 0.0:
		return
	_bent = 0.0
	var at := x + facing * 40.0
	var now := _game.traces.now()
	traps.append([_laying, place, at, now, "Its%d" % (randi() % 100000)])
	if traps.size() > MOST_TRAPS:
		var old: Array = traps.pop_front()
		if _game.is_loaded(old[1]):
			var node := _game.place_called(old[1]).get_node_or_null(old[4])
			if node:
				node.queue_free()
	if _game.is_loaded(place):
		ItsTrap.put_up(_game.place_called(place), traps[-1])
	_lay_rests = now + LAYS_AGAIN / _game.clock.seconds_per_hour
	if _laying == "spikes" and randf() < 0.5:
		_watches_trap = now + randf_range(TRAP_WAITS.x, TRAP_WAITS.y)
	x -= facing * 4.0
	if place in [APARTMENT, _game.building.section_of(APARTMENT)]: # it stays near, to see who steps into it
		_visit = maxf(_visit, VISITS.y * 1.5)
	_next_walk()


## The survivor went into one. It knows where, unless it is asleep.
func trap_went_off(trap: Array) -> void:
	traps = traps.filter(func(one: Array) -> bool: return one[4] != trap[4])
	if state in [State.AWAY, State.SLEEP, State.GRAB, State.FLEE, State.WITHDRAW]:
		return
	_know(trap[1], trap[2], 0.0)
	_warm(trap[1], 0.4)


## --- What there is to hear in the building

## How loud it has been on each floor lately. That is where it goes to look, when it goes to look.
var floor_noise := {}
const NOISE_FADES := 2.5


func _note_noise(where: String, loudness: float) -> void:
	var there := _game.building.floor_of(where)
	floor_noise[there] = minf(floor_noise.get(there, 0.0) + loudness * 0.15, 3.0)


func _mind_noise(delta: float) -> void:
	for there: int in floor_noise:
		floor_noise[there] = maxf(0.0, floor_noise[there] - floor_noise[there] * delta / (NOISE_FADES * _game.clock.seconds_per_hour))


## The other flats are ruled out, so it goes and smells at the survivor's door. It only learns anything there if there is something.
func _checks_last_flat() -> bool:
	var hall := _game.building.section_of(APARTMENT)
	var at: float = Building.ROOMS.office_apartment[2]
	if _home_rests > 0.0 or APARTMENT in _checked or place != hall and not _is_free(_route(place, x, hall, at, true)) or place == hall and _game.building.is_barred(place, x, at):
		return false
	_goal_in = hall
	_goal = at
	_door_to_check = APARTMENT
	return true


## A room on the floor it is on, whose door is not locked, and where it has not been for a while: the one in which it is likeliest that
## somebody sleeps. So it goes through a floor flat by flat, see ItsSleepers.
func _searches_a_room() -> bool:
	if not Building.HALLS.has(_floor) or randf() > PICKS_A_ROOM * (1.0 + 0.5 * curiosity):
		return false
	var building := _game.building
	var rooms := Building.ROOMS.keys().filter(func(room: String) -> bool:
		var path := Building.place(room)
		return building.floor_of(path) == _floor and path != APARTMENT and path != place and path != nest and not _looked_in.has(path) and building.is_apartment(room) and (_is_unlocked(path) or _finds_grille(room)) and not _is_lit(path) and not building.is_shut_in(path))
	if building.floor_of(APARTMENT) == _floor and not knows_home() and hunt.sleepers.chance("office_apartment") >= ItsSleepers.LEFT_OVER / 2.0 and _checks_last_flat():
		return true
	for room: String in hunt.sleepers.to_check(rooms).slice(0, 4):
		var path := Building.place(room)
		var goal := randf_range(150.0, maxf(160.0, building.width(path) - 150.0))
		if not _is_unlocked(path): # in through the wall, then
			building.known_vents[room] = true
		if not _is_free(_route(place, x, path, goal, true)):
			continue
		_looked_in[path] = LOOKS_AGAIN
		_looks = randi_range(LOOKS.x, LOOKS.y)
		_goal_in = path
		_goal = goal
		return true
	return false


## A grille that it can push out: it does not need to have been told where one is.
func _finds_grille(room: String) -> bool:
	return Building.VENTS.has(room) and Building.VENTS[room][0] != "drop" and not _game.building.is_welded(room)
