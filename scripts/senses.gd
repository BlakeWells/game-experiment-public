class_name Senses
extends RefCounted
## The eyes, the ears, the nose and the memory of one living being, whoever that is: a person, a convert or the mimic. Give
## each their own: they know nothing but what they have sensed themselves, or were told. Nobody in the game acts on where
## somebody really is, only on what stands here. To see they have to look that way, there has to be light on it,
## nothing may stand in between, and it takes them a moment to make out what it is, longer from far away. What is behind
## them they only notice close up, or by its sound.
##
## Every frame, for each thing that could be seen: `look(id, place, x, clear, keeps, quick, delta)`, where `clear` comes from
## `sees_at`. `id` is any name, "mimic" and "player" so far. For each sound: `hears(place, x, loud)`. Then ask `has`, `suspects`,
## `sure` and `last_known`. What they do about it is up to whoever leads them: see SoldierSenses and Squad for the soldiers.

## Behind their back they notice something this near. Whoever crouches gets nearer.
const BEHIND := 80.0
const BEHIND_CROUCHING := 40.0
const BEHIND_CLEAR := 0.6
## From here on somebody suspects something. And how fast that fades again, in one second.
const SUSPECTS := 0.4
const FADES := 0.22
## Seconds out of sight until they have lost it, and how sure they still are then.
const LOSES := 0.7
## Seconds after they last saw somebody in which they still know which door or corner that was, and how near it has to be.
const SAW_LEAVE := 2.5
const SAW_LEAVE_NEAR := 260.0
const STILL_SURE := 0.7

## Everybody's eyes get used to the dark: so far they still make out somebody who moves (3 meters). Whoever keeps still is only
## seen from so much of that, and whoever crouches as well.
const IN_DARK := 240.0
const STILL_IN_DARK := 0.45
const LOW_IN_DARK := 0.65

## How far they make something out with light on it, and without any. With goggles on, the second one is `far_with_goggles`.
var far := 640.0
var far_in_dark := IN_DARK
var far_with_goggles := 380.0
## Seconds until they are sure, right in front of them in good light, and how much of that is left at the edge of their sight.
var takes := 0.5
var at_the_edge := 0.33
## Those of the mimic are 3 for quiet sounds and 5.5 for loud ones, see Mimic.EARS. And how much has to be left of a sound to
## notice it, awake and asleep.
var ears := 1.2
var notices := 0.12
var wakes := 0.35
## By id: {sure, gone, has_it, place, x, at, how}. `sure` goes from 0 to 1, `gone` is seconds since it was last in sight, and the
## rest is where and when, in hours, they last knew of it, and how: "saw", "heard", "smelled", "felt", "found", "went",
## "track" or "told". Without a place they never have.
var knows := {}
## How far they smell somebody, and how strong that is right in front of them. People smell nothing to speak of.
var scent := 0.0
## Whoever has a `place`, an `x` and a `facing`.
var _who: Node2D
var _game: Game


func _init(game: Game, who: Node2D) -> void:
	_game = game
	_who = who


func forget() -> void:
	knows.clear()


# --- what others ask ----------------------------------------------------------------------------------------------

## They have made it out, and still have it in sight.
func has(id: String) -> bool:
	return knows.has(id) and knows[id].has_it


func sure(id: String) -> float:
	return knows[id].sure if knows.has(id) else 0.0


## They saw something move, and do not know yet what.
func suspects(id: String) -> bool:
	return sure(id) >= SUSPECTS and not has(id)


## What they last knew of it: {who, place, x, at, sure, how}, or {}.
func last_known(id: String) -> Dictionary:
	if not knows.has(id) or knows[id].place == "":
		return {}
	var one: Dictionary = knows[id]
	return {who = id, place = one.place, x = one.x, at = one.at, sure = one.sure, how = one.how, n = one.n}


## Somebody tells them, points at it, or it touches them.
func be_told(id: String, place: String, x: float, how_sure := 0.8) -> void:
	var one := _of(id)
	one.sure = maxf(one.sure, how_sure)
	_note(one, place, x, "told")


## They heard it, or found something that it left. That tells them where to look, and nothing about what they see.
func notice(id: String, place: String, x: float, how := "heard") -> void:
	if not has(id):
		_note(_of(id), place, x, how)


## They stand where it should be, and there is nothing. How sure they were is gone, the place too.
func lose(id: String) -> void:
	if knows.has(id) and not has(id):
		knows[id].sure = 0.0
		knows[id].place = ""


## How long ago they last knew anything of it, in seconds, or INF.
func since(id: String) -> float:
	return (_game.traces.now() - knows[id].at) * _game.clock.seconds_per_hour if knows.has(id) and knows[id].place != "" else INF


func _of(id: String) -> Dictionary:
	return knows.get_or_add(id, {sure = 0.0, gone = 0.0, has_it = false, place = "", x = 0.0, at = -INF, how = "", n = 0})


func _note(one: Dictionary, place: String, x: float, how: String) -> void:
	one.how = how
	one.place = place
	one.x = x
	one.at = _game.traces.now()
	one.n = _game.traces.count


# --- seeing -------------------------------------------------------------------------------------------------------

## `clear` is how well they see it now. `keeps` is the same for somebody who has it in sight already and turns with it.
## `quick` is how fast they are at it: more when they expect it, less over a book.
func look(id: String, place: String, x: float, clear: float, keeps: float, quick: float, delta: float) -> void:
	if clear <= 0.0 and not knows.has(id):
		return
	var one := _of(id)
	if one.has_it and maxf(clear, keeps) > 0.0:
		one.gone = 0.0
		one.sure = 1.0
	elif one.has_it:
		one.gone += delta
		if one.gone > LOSES:
			one.has_it = false
			one.sure = STILL_SURE
	elif clear > 0.0:
		one.sure = minf(1.0, one.sure + clear * quick * delta / takes)
		if one.sure >= 1.0:
			one.has_it = true
			one.gone = 0.0
	else:
		one.sure = maxf(0.0, one.sure - FADES * delta)
	if one.has_it and one.gone <= 0.0:
		_note(one, place, x, "saw")


## Somebody goes through a door or round a corner. Whoever had them in sight until then knows which way they went.
static func saw_leave(game: Game, id: String, from: String, from_x: float, to: String, to_x: float) -> void:
	if not (game.building.ways(from) + game.building.back_ways(from, [Following.POLICE_CARD])).any(func(way: Array) -> bool: return way[0] == to) and not Building.is_shaft(from, to): # the numbers above the elevator show where it stops
		return
	for man: Soldier in game.alife.everybody():
		if man.is_awake() and man.is_out() and man.mind:
			man.mind.senses._saw_go(id, from, from_x, to, to_x)
	for one: Convert in game.converts.all:
		if one.is_awake():
			one.mind.senses._saw_go(id, from, from_x, to, to_x)
	if game.mimic.state != Mimic.State.AWAY:
		game.mimic.senses._saw_go(id, from, from_x, to, to_x)


func _saw_go(id: String, from: String, from_x: float, to: String, to_x: float) -> void:
	if not knows.has(id):
		return
	var one: Dictionary = knows[id]
	if one.how != "saw" or one.place != from or absf(one.x - from_x) > SAW_LEAVE_NEAR or (_game.traces.now() - one.at) * _game.clock.seconds_per_hour > SAW_LEAVE:
		return
	one.has_it = false
	one.sure = STILL_SURE
	_note(one, to, to_x, "went")


## How well they read what is on the floor, from 1 to 5: see Stats.
func reads_tracks() -> int:
	if _who is Mimic:
		return _who.intelligence()
	if _who is Convert:
		return int(Cast.of("convert", "intelligence"))
	return _who.data.intelligence if _who is Folk else int(Cast.of(_who.look, "intelligence"))


## Where they lost somebody there are fresh tracks: that is where they look next. False when there are none.
func track(id: String) -> bool:
	if not knows.has(id) or has(id):
		return false
	var one: Dictionary = knows[id]
	var found := _game.traces.tracks_ahead(one.place, one.x, one.n, reads_tracks())
	if found.is_empty():
		return false
	_note(one, found[0], found[1].x, "track")
	one.n = found[1].n
	return true


## Asleep or out cold: nothing is in sight any more. What they knew they still know.
func close_eyes() -> void:
	for id: String in knows:
		knows[id].sure = 0.0
		knows[id].has_it = false


## How well they see something at that spot of the place they are in, from 0 to 1. `shows` is how much of it there is to see in
## the dark, see STILL_IN_DARK.
func sees_at(x: float, lit: float, reach_in_light := far, behind := BEHIND, goggles := false, shows := 1.0) -> float:
	var gap: float = x - _who.x
	if gap * _who.facing < 0.0:
		return BEHIND_CLEAR if absf(gap) < behind else 0.0
	var reach := lerpf(far_in_dark * shows, reach_in_light, lit)
	if goggles:
		reach = maxf(reach, far_with_goggles)
	return lerpf(1.0, at_the_edge, absf(gap) / reach) if absf(gap) < reach else 0.0


## How much of the survivor there is to see in the dark.
static func shows_in_dark(survivor: Survivor) -> float:
	return (STILL_IN_DARK if absf(survivor.velocity) < 6.0 else 1.0) * (LOW_IN_DARK if survivor.crouching else 1.0)


## Nothing solid stands between them and that spot.
func is_open(x: float) -> bool:
	return doors_between(_game, _who.place, _who.x, x).all(func(door: SideDoor) -> bool: return not door.hides()) # bars hide nobody


## Closed doors in the walls inside, the nearest first.
static func doors_between(game: Game, place: String, from: float, to: float) -> Array:
	var doors := []
	for door in game.place_called(place).side_doors():
		if (door.position.x - from) * (door.position.x - to) < 0.0 and not door is LowGap and door.is_blocking():
			doors.append(door)
	if doors.size() > 1:
		doors.sort_custom(func(a: SideDoor, b: SideDoor) -> bool: return absf(a.position.x - from) < absf(b.position.x - from))
	return doors


## How much light the lamps and windows of a place throw on a spot, from 0 to 1. Whatever people carry comes on top.
static func lamps_at(game: Game, place: String, x: float, for_it := false) -> float:
	return game.brightness.still(place, x, for_it)


# --- hearing ------------------------------------------------------------------------------------------------------

## What they hear of a sound: [how much is left of it, where in their place it comes from], or [].
## `far` is for what is made to be heard, such as a scream: it loses so much less on its way.
func hears(place: String, x: float, loud: float, asleep := false, far := 1.0) -> Array:
	if not _game.building.knows(place) or not _game.building.knows(_who.place):
		return []
	var got := _game.building.carry(place, x, loud, _who.place, _who.x, ears * far)
	return got if got[0] >= (wakes if asleep else notices) else []


# --- smelling -----------------------------------------------------------------------------------------------------

## How likely one breath is to find somebody at that spot of the place they are in, who smells `strong`. Walls and shut doors
## keep it in.
func smells_at(x: float, strong: float) -> float:
	return clampf(strong * (1.0 - absf(x - _who.x) / scent), 0.0, 1.0) if scent > 0.0 and is_open(x) else 0.0


## How far a sound of that loudness carries to them along a hall.
func hears_from(loud: float) -> float:
	return maxf(0.0, loud - notices) * Building.CARRIES * ears
