class_name ItsRadio
extends RefCounted
## The Mimic and the hand radios (`mimic.calls.radio`). It has to find one: on a body, or lying about, right where it stands. Then
## it hears that channel, and says what it has heard there in the voices that said it, on its way to wherever it goes. It stops
## for nothing. Now and then it calls for help out of some room. Only when somebody answers, the survivor or one of those whom it fools, it goes there and waits for a while.
##
## It cannot know who listens. It learns where the survivor is only when they say so on that channel.

const REACHES := 70.0
## Seconds between two looks at what lies here, hours between two times that it speaks, and until it tries when it was busy.
const LOOKS := 0.5
const EVERY := Vector2(1.2, 3.5)
const LATER := 0.2
## How often that is a call for help, and how many floors away the room may be.
const FOR_HELP := 0.5
const FAR := 2
const FAR_FOR_THEM := 5
const KINDS := {"laundry": "the laundry", "storage": "the storage room", "vending": "the vending room", "maintenance": "the maintenance room"}
## Hours that such a call holds, that it takes to get there at most, and that it waits in there.
const HOLDS := 1.0
const COMES_FOR := 1.5
const WAITS := Vector2(0.4, 0.9)
const HURRIES := 74.0
## Hours that the batteries last.
const LASTS := 60.0
const KEEPS := 8
const TALKS_IN := [Mimic.State.ROAM, Mimic.State.LISTEN, Mimic.State.GO, Mimic.State.LEAVE, Mimic.State.OFF, Mimic.State.TRACK, Mimic.State.LURK, Mimic.State.DRAG]
const FINDS_IN := TALKS_IN + [Mimic.State.FEED, Mimic.State.SEARCH, Mimic.State.VISIT, Mimic.State.LAY]

## {channel: hour until which its radio runs}
var has := {}
## {channel: lines it has heard on it}
var heard := {}
## The room it called from: {place, x, channel, until}, or {}.
var bait := {}
## Whether the survivor has answered that, and when it leaves again. -1 while it is not there yet.
var goes := false
var _leaves := -1.0
var next_at := 0.0
## For the checks and the console.
var calls := 0
var cried := 0
var _wait := 0.0
var _it: Mimic
var _game: Game


func _init(it: Mimic, game: Game) -> void:
	_it = it
	_game = game


func has_one(channel: String) -> bool:
	return has.get(channel, -INF) > _game.traces.now()


func can_answer(channel: String) -> bool:
	return has_one(channel) and _it.state in TALKS_IN + [Mimic.State.WAITS_IN]


func mind(delta: float) -> void:
	var now := _game.traces.now()
	_wait -= delta
	if _wait <= 0.0:
		_wait = LOOKS
		if _it.state in FINDS_IN:
			_look_for_one()
	if bait and now > bait.until:
		forget_bait()
	if goes and _it.state in ItsVisit.GOES_ON and _is_calm():
		_it._visit = maxf(_it._visit, 60.0)
		_it.state = Mimic.State.WAITS_IN
	if now >= next_at and _it.state in TALKS_IN and _is_calm() and not goes:
		var mine := has.keys().filter(has_one)
		next_at = now + (randf_range(EVERY.x, EVERY.y) if mine else LATER)
		if mine:
			speak(mine.pick_random())


func _is_calm() -> bool:
	return _it.sure <= 0.0 and _it.roused < 0.5 and not (_it.is_hurt() or _it._after_men or _it._lured or _it._beaten or _it.calls.visit.is_on)


# --- finding one -----------------------------------------------------------------------------------------------------------------

func _look_for_one() -> void:
	if not _game.is_loaded(_it.place):
		return
	for stash: Node in _game.place_called(_it.place).get_children():
		if not (stash is Corpse or stash is Stash and stash.is_in_group("heaps")) or absf(stash.position.x - _it.x) > REACHES:
			continue
		stash._fill()
		for i in stash.items.size():
			var channel := Handsets.channel_on(stash.items[i]) if stash.items[i] and Handsets.can_send(stash.items[i]) else ""
			if channel and not has_one(channel) and stash.items[i].charge > 0.0:
				has[channel] = _game.traces.now() + LASTS * stash.items[i].charge
				next_at = _game.traces.now() + randf_range(0.2, EVERY.x)
				stash.items[i] = null
				stash.changed()
				return


## Somebody speaks on it, `from` a place near enough.
func overhears(channel: String, line: String, from: String) -> void:
	if not has_one(channel) or not _game.handsets.reaches(from, _it.place) or _it.state in [Mimic.State.AWAY, Mimic.State.SLEEP]:
		return
	var lines: Array = heard.get_or_add(channel, [])
	lines.append(line)
	if lines.size() > KEEPS:
		lines.pop_front()


## The survivor speaks on it. When they say where they are, it knows that as well as anybody else.
func overhears_survivor(channel: String, says_where: bool) -> void:
	if not says_where or not has_one(channel) or _it.state in [Mimic.State.AWAY, Mimic.State.SLEEP, Mimic.State.GRAB]:
		return
	var here := _game.level.scene_file_path
	if not _game.handsets.reaches(here, _it.place):
		return
	_it.senses.be_told("player", here, _game.survivor.world_x)
	if Building.ROOMS.has(RoomCalls.room_of(here)):
		forget_bait()
		_it.calls.picked_up(here, _game.survivor.world_x, "player")
	else:
		_it.be_told(here, _game.survivor.world_x)


# --- speaking --------------------------------------------------------------------------------------------------------------------

func speak(channel: String, for_help := randf() < FOR_HELP) -> void:
	calls += 1
	var line := ""
	var called := for_help and _picks_room(channel)
	if called:
		cried += 1
		line = (HandsetWords.ITS_HELP[channel].pick_random() as String).format({where = bait_words(), Where = BoardTalk._big(bait_words())})
	else:
		line = _in_their_words(channel)
	_game.handsets.comes_out(channel, line, _it)
	# The officers and soldiers hear it too, and may believe it, see Fooled. Else they know who should be on that channel.
	var falls := _game.handsets.fooled.hear(channel, bait.place, bait.x, Speech.how_long(line) + 1.0, _it.place) if called else ""
	if falls == Fooled.GOES:
		is_answered()
	if falls:
		return
	var there := _game.handsets.who_answers(channel, _it.place)
	if there and randf() < 0.6:
		_game.sightings.answers(there.pick_random(), HandsetWords.ASKS_IT[channel].pick_random(), Speech.how_long(line) + 1.0)


## Something that was really said there, with an end that comes twice.
func _in_their_words(channel: String) -> String:
	var lines: Array = heard.get(channel, [])
	return HandsetWords.twice(lines.pick_random()) if lines and randf() < 0.7 else HandsetWords.ITS_TALK[channel].pick_random()


## A room with an open door that it can get to, and not its own lair: as near as can be to the floor that was named last on that
## channel, because somebody there can come.
func _picks_room(channel: String) -> bool:
	var on := _game.building.floor_of(_it.place)
	var near := _named_floor(channel)
	var rooms := RoomCalls.rooms().map(Building.place).filter(func(path: String) -> bool:
		return path != _it.nest and not Building.short(path) in [Building.short(Mimic.APARTMENT), "checkpoint_20"] and _game.building.knows(path) and _it._is_unlocked(path) and absi(_game.building.floor_of(path) - on) <= (FAR if near == 0 else FAR_FOR_THEM))
	rooms.shuffle()
	if near:
		rooms.sort_custom(func(a: String, b: String) -> bool: return absi(_game.building.floor_of(a) - near) < absi(_game.building.floor_of(b) - near))
	for path: String in rooms.slice(0, 12):
		var x := spot_in(path)
		if path == _it.place or not _it._route(_it.place, _it.x, path, x).is_empty():
			bait = {place = path, x = x, channel = channel, until = _game.traces.now() + HOLDS}
			goes = false
			return true
	return false


## The last floor that somebody said they are on, or 0.
func _named_floor(channel: String) -> int:
	var lines: Array = heard.get(channel, []).duplicate()
	lines.reverse()
	for line: String in lines:
		var at := line.to_lower().find("floor ")
		if at >= 0 and line.substr(at + 6, 2).is_valid_int():
			return int(line.substr(at + 6, 2))
	return 0


## At the end that is further from the door.
func spot_in(path: String) -> float:
	var level := _game.place_called(path)
	var door: float = Building.ROOMS[Building.short(path)][3]
	return level.walk_from + 90.0 if door - level.walk_from > level.walk_to - door else level.walk_to - 90.0


func bait_words() -> String:
	if bait.is_empty():
		return ""
	var room := Building.short(bait.place)
	for kind: String in KINDS:
		if room.begins_with(kind):
			return "in %s on %d" % [KINDS[kind], _game.building.floor_of(bait.place)]
	return BoardTalk.where(_game, bait.place)


# --- waiting for whoever comes ------------------------------------------------------------------------------------------------------

func is_answered() -> void:
	if bait and not goes:
		goes = true
		_leaves = -1.0
		bait.until = _game.traces.now() + COMES_FOR


func do(delta: float) -> void:
	if not goes or bait.is_empty():
		_it._next_walk()
		return
	if _it.is_here() and _it.roused >= 1.0 and _it._has_them():
		_it._hunt()
		return
	if _finds_somebody():
		return
	_it._play("walk")
	if not _it._move(bait.x, bait.place, HURRIES, delta) or _it.state != Mimic.State.WAITS_IN:
		return
	if _it.place != bait.place: # no way there any more
		forget_bait()
		_it._next_walk()
		return
	if _leaves < 0.0:
		_leaves = _game.traces.now() + randf_range(WAITS.x, WAITS.y)
		bait.until = _leaves
	_it._play("listen")
	_it._face(Building.ROOMS[Building.short(bait.place)][3])


## Whoever comes in there is what it waited for.
func _finds_somebody() -> bool:
	return _game.alife.everybody().any(func(one: Soldier) -> bool:
		return one.is_out() and one.place == _it.place and _it.senses.since(one.id_of()) < 1.0) and _it.attack_men()


func is_waiting() -> bool:
	return goes and _leaves >= 0.0 and _it.state == Mimic.State.WAITS_IN


func forget_bait() -> void:
	bait = {}
	goes = false
	_leaves = -1.0
	if _it.state == Mimic.State.WAITS_IN:
		_it._next_walk()


func to_save() -> Dictionary:
	return {has = has.duplicate(), heard = heard.duplicate(true), bait = bait.duplicate(), goes = goes, next_at = next_at}


func from_save(kept: Dictionary) -> void:
	has = kept.get("has", {}).duplicate()
	heard = kept.get("heard", {}).duplicate(true)
	bait = kept.get("bait", {}).duplicate()
	goes = kept.get("goes", false) and not bait.is_empty()
	next_at = kept.get("next_at", 0.0)
	_leaves = -1.0
