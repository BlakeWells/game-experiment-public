class_name Deed
extends RefCounted
## One thing that people can do in the world: search a flat, drink at a tap, board up a door, beg at one. Extend it for each,
## give it a line in Deeds.ALL, and name it in one of the ways of living (Living.WAYS). Anybody who lives that way does it
## from then on, seen or not. A deed keeps nothing: what somebody is busy with right now is their `job`.
##
## job = {place, x, worth, ...}: where it is done, how much it matters now, and whatever else the deed wants to remember.

## So far from the middle of a door they stand to knock or hammer at it.
const ARM := 40.0
## So far from whoever works the others stand guard, and from each other.
const GUARDS_FROM := 72.0

enum Entry {LEAVES, KICKS}

## For the console: what they are up to, "searches", "begs".
var words := "does something"
## How fast they go there, and whether somebody with boards over their door takes them down for it.
var speed := Person.WALKS
var goes_out := true
## Whether they pick a lock on the way there, if they can.
var gets_in := false
## Also where they were told to stay away from, see KeepOut.
var goes_anywhere := false
## Also on the floor where the monster sleeps, see HiveNews.
var dares := false
## Whether they rest after it before they go out again.
var tires := false
## Whether they are after somebody, so that no other noise takes them off it. Only the monster does.
var after_somebody := false
## Seconds after which they let it be.
var lasts := 240.0
## Whether it takes long enough to set up a light for it first where it is dark, see WorkLights.
var by_light := false


## The best thing of this kind to do now, or {}. `worth` goes from 0 to 1; needs that kill are above that.
func plan(_life: Living, _one: Civilian) -> Dictionary:
	return {}


## What they do about a locked door on the way.
func at_locked(_life: Living, _one: Civilian, _room: String) -> Entry:
	return Entry.LEAVES


## Whether they stand still on the way there for a moment.
func waits(_life: Living, _one: Civilian, _job: Dictionary) -> bool:
	return false


## Every frame once they are there. True when it is done.
func work(_life: Living, _one: Civilian, _job: Dictionary, _delta: float) -> bool:
	return true


## Whether they know by now that there is something to do, so that a light is worth it.
func wants_light(_job: Dictionary) -> bool:
	return by_light


## The same for somebody who goes along with them and is there too. False when there is nothing for a second pair of hands.
func help(_life: Living, _one: Civilian, _job: Dictionary, _delta: float) -> bool:
	return false


## The same at once, while nobody could see it.
func at_once(_life: Living, _one: Civilian, _job: Dictionary) -> void:
	pass


## How much of it is done, from 0 to 1, whoever did it. For all work that takes a while and has an end; -1 when it has none, or nobody
## has begun. Behavior shows it in percent.
func done(_life: Living, _one: Civilian, _job: Dictionary) -> float:
	return -1.0


## All of the line that Behavior shows, for work that is counted in another way than in percent. "" for the usual one.
func says(_life: Living, _one: Civilian, _job: Dictionary) -> String:
	return ""


## They stop, done or not.
func stop(_life: Living, one: Civilian, _job: Dictionary) -> void:
	one.pose = ""


# --- for all of them ------------------------------------------------------------------------------------------------------

## Goes to a spot in the place where they are. True once there.
static func step(life: Living, one: Civilian, x: float, delta: float, how_fast := Person.WALKS) -> bool:
	var level := life.game.place_called(one.place)
	return one.go(clampf(level.to_stand(x), level.walk_from + 12.0, level.walk_to - 12.0), how_fast, delta)


## Whoever has nothing to do while one of them works at `at`: apart from it and from each other, with their backs to it.
static func guards(life: Living, one: Civilian, at: float, worker: Civilian, delta: float) -> void:
	var all := life.game.alife.people.filter(func(other: Folk) -> bool: return other != worker and other.place == one.place and other.is_fit() and other.living() != null)
	var which := all.find(one) + 1
	var side := 1.0 if which % 2 else -1.0
	var level := life.game.place_called(one.place)
	var spot := at + side * GUARDS_FROM * ceilf(which / 2.0)
	if spot < level.walk_from + 12.0 or spot > level.walk_to - 12.0: # no room on that side
		side = -side
		spot = at + side * GUARDS_FROM * (ceilf(which / 2.0) + 1.0)
	one.pose = ""
	if step(life, one, spot, delta):
		one.facing = side
		var does := Soldier.Does.GUARDS if one is Officer else Soldier.Does.STANDS
		if one.does != does:
			one.start(does)


## Whoever leads is 0, and everybody who came along 1, 2 and so on: how far behind the first one they stand.
static func rank(life: Living, one: Civilian) -> int:
	var others := life.band.fit().filter(func(other: Folk) -> bool: return other != life.band.leader())
	return others.find(one) + 1


## One motion of WorkArms after the other out of `moves`: [which, how many times, its sound, how loud that is]. `hands` keeps where
## they are in that: {move, since}. Call it every frame. True whenever they go on to the next.
static func moves_on(life: Living, one: Civilian, hands: Dictionary, moves: Array, delta: float) -> bool:
	var move: Array = moves[hands.get_or_add("move", 0) % moves.size()]
	var takes := WorkArms.lasts_for(move[0])
	if one.does != Soldier.Does.WORKS or one.pose != move[0]:
		one.start(Soldier.Does.WORKS)
		one.pose = move[0]
		hands.since = 0.0
	hands.get_or_add("since", 0.0) # already in that pose from other work
	if move[2] and fposmod(hands.since - WorkArms.hits(move[0]), takes) < delta:
		life.be_loud(one, move[3], move[2])
	hands.since += delta
	if hands.since < takes * move[1]:
		return false
	hands.since = 0.0
	hands.move = (hands.move + 1) % moves.size()
	return true


## Hands at work in some pose, and a sound every so often. Call it every frame.
static func busy(life: Living, one: Civilian, job: Dictionary, delta: float, pose: String, sound := "", every := 1.0, loud := 0.0) -> float:
	if one.does != Soldier.Does.WORKS or one.pose != pose:
		one.start(Soldier.Does.WORKS)
		one.pose = pose
	job.busy = job.get("busy", 0.0) + delta
	if every > 0.0 and loud > 0.0 and fposmod(job.busy - WorkArms.hits(pose), every) < delta:
		life.be_loud(one, loud, sound)
	return job.busy


static func distance(life: Living, one: Civilian, place: String, x: float) -> float:
	var building := life.game.building
	if one.place == place:
		return absf(one.x - x)
	return 1200.0 + 2600.0 * absi(building.floor_of(place) - building.floor_of(one.place)) + (0.0 if building.section_of(place) == building.section_of(one.place) else 900.0)


## From 1, right here, to near 0, some floors away.
static func nearness(life: Living, one: Civilian, place: String, x: float) -> float:
	return 1.0 / (1.0 + distance(life, one, place, x) / 3000.0)


## Where to stop in front of somebody, an arm's length away on their own side.
static func before(one: Civilian, news: Dictionary, away: float) -> float:
	return news.x + away * (signf(one.x - news.x) if one.place == news.place and one.x != news.x else 1.0)
