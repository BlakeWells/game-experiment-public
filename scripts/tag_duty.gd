class_name TagDuty
extends RefCounted
## What each comrade of a dead soldier or officer does about it (`game.alife.teams.duty`). It is one of three things, and it is
## kept in `who` of the entry in Teamwork.tags:
##
## - "goes": was in the same room or hall, or one next to it. As soon as it is safe they go to the body and take the tag.
## - "asks": was as near as that, but had to run. They ask the survivor to bring it, and the news of the death is part of that.
## - "" for everybody else: they only tell the survivor of it, once they know it themselves.
##
## At home, at the base of the police, nobody has to ask for one: as soon as one of the officers knows that it lies there, on a body or
## on a shelf or the floor, one of them goes and gets it, however long ago that was. See `_minds_at_home`.
##
## Whoever took the tag tells of the death as well. Nobody tells the survivor of the same death twice, see `may_tell`: that
## holds for everybody, also for people who had nothing to do with the dead.

## Rooms and halls between them and the death, at the most.
const STEPS := 1
## How loud a death is for whoever stands behind the next door.
const LOUD := 1.7
## As long as they are this sure of where it is, nobody kneels down beside a body.
const SAFE := 0.2
## Hours after which whoever did not get to the body gives up on it.
const TRIES_FOR := 2.0
## Hours for which it is news.
const NEWS := 24.0
## From so near they see that he still has it, when they come across the body later.
const FINDS_FROM := 300.0
## Where they kneel, how close is close enough, and seconds that it takes.
const BESIDE := 34.0
const THERE := 46.0
const TAKES := 4.0
## Seconds that soldiers try to get there before they let it be.
const WALKS_FOR := 60.0

## Seconds that they have been on the way, and at it: {id of the one: [on the way, at it]}.
var _busy := {}
var _team: Teamwork
var _game: Game


func _init(team: Teamwork, game: Game) -> void:
	_team = team
	_game = game


func _now() -> float:
	return _game.traces.now()


# --- who does what ------------------------------------------------------------------------------------------------------

## A few times a second.
func run(people: Array[Soldier]) -> void:
	for id: String in _team.tags:
		var tag: Dictionary = _team.tags[id]
		if tag.done:
			continue
		if not tag.has("who"):
			_settle(id, people)
		for one in people:
			if one.faction == tag.side:
				_follow(id, tag, one)


## Right after it happened: whoever was near enough and noticed it.
func _settle(id: String, people: Array[Soldier]) -> void:
	var tag: Dictionary = _team.tags[id]
	tag.who = {}
	for one in people:
		if one.faction != tag.side or not one.is_awake() or one.id_of() == id or not _is_near(one, tag):
			continue
		if not knows(one, id) and (one.place == tag.place or not one.hears_call(tag.place, tag.x, LOUD)):
			continue
		one.mind.trauma.loses(id, "told", tag.place) # through a door they only heard it
		tag.who[one.id_of()] = "goes"


func _follow(id: String, tag: Dictionary, one: Soldier) -> void:
	var key := one.id_of()
	if one is Officer and _minds_at_home(id, tag, one):
		return
	if tag.who.get(key, "") != "goes":
		if not tag.asked and one.is_awake() and is_safe(one) and _comes_across(id, one):
			tag.who[key] = "goes"
			tag.since = _now()
		return
	if runs(one) and not _is_near(one, tag) or _now() - tag.get("since", tag.at) > TRIES_FOR:
		tag.who[key] = "asks"
		_busy.erase(key)


## A tag that lies somewhere in their base, as far as this officer knows. True while it is their own business.
func _minds_at_home(id: String, tag: Dictionary, one: Soldier) -> bool:
	var key := one.id_of()
	var is_mine: bool = tag.who.get(key, "") == "goes"
	var sees := _lies_before(id, one)
	if sees:
		tag.place = one.place
		tag.x = sees[0]
		tag.erase("gone")
	elif not is_mine and knows(one, id):
		for lies in [Undertaking.known(one, "folk:" + id), Undertaking.known(one, "fallen:" + id)]:
			if lies and is_at_home(lies[0]) and [lies[0], lies[1]] != tag.get("gone", []): # they saw it there since
				tag.place = lies[0]
				tag.x = lies[1]
	if not is_at_home(tag.place) or [tag.place, tag.x] == tag.get("gone", []):
		return false
	if is_mine:
		return true
	if not sees and not knows(one, id):
		return false
	for other: String in tag.who: # one of them is enough
		var who := _game.alife.person(other) if tag.who[other] == "goes" else null
		if who and who.is_fit() and who.is_awake():
			return true
	tag.who[key] = "goes"
	tag.since = _now()
	return true


static func is_at_home(place: String) -> bool:
	return Police.post() != "" and Building.home_of(Building.short(place)) == Police.post()


## [x] of that tag when it lies in the room where they are, on somebody whose face they see, on a shelf that they went to or on the floor.
func _lies_before(id: String, one: Soldier) -> Array:
	if not one.is_awake() or not is_at_home(one.place):
		return []
	var lies := body_of(id)
	if lies and lies.place == one.place and absf(lies.x - one.x) < FINDS_FROM and item_in(lies, id) >= 0 and Undertaking.known(one, lies.id):
		return [lies.x]
	var holder := _shelf_with(id, one)
	return [holder.global_position.x] if holder else []


## What lies about in that room, and shelves. Those they only look into from right in front of them.
func _shelf_with(id: String, one: Soldier) -> Stash:
	for node: Node in _game.place_called(one.place).get_children():
		if node is Stash and not node is Corpse and node.items.any(func(item: Item) -> bool: return _is_tag(item, id)) \
				and absf(node.position.x - one.x) < (FINDS_FROM if node.is_in_group("heaps") else THERE):
			return node
	return null


static func _is_tag(item: Item, id: String) -> bool:
	return item != null and item.id == Teamwork.TAG and item.room.get_slice("/", 0) == id


func _is_near(one: Soldier, tag: Dictionary) -> bool:
	return one.place == tag.place or _game.building.is_within(one.place, tag.place, STEPS)


## They have found the body, and stand before it now.
func _comes_across(id: String, one: Soldier) -> bool:
	if not knows(one, id):
		return false
	var lies := body_of(id)
	return lies != null and lies.place == one.place and absf(lies.x - one.x) < FINDS_FROM and item_in(lies, id) >= 0 and one.mind.found.has("body " + lies.id)


func knows(one: Soldier, id: String) -> bool:
	return one.mind != null and not one.mind.trauma.of_dead(id).is_empty()


## On the run from something right now.
func runs(one: Soldier) -> bool:
	if one is Folk:
		var band := _game.alife.band_of(one)
		return band != null and band.wants in [Band.Wants.FLEE, Band.Wants.HIDE]
	return _game.squad.task in [Squad.Task.FALL_BACK, Squad.Task.HOLD, Squad.Task.BOARD]


func is_safe(one: Soldier) -> bool:
	return not runs(one) and not one.is_in_fight() and one.mind.sure_of(Mind.IT) < SAFE and not (one is not Folk and _game.squad.is_wary())


## The dead one whose tag they still want to get themselves, or "".
func goes_for(one: Soldier) -> String:
	for id: String in _team.tags:
		var tag: Dictionary = _team.tags[id]
		if not tag.done and tag.side == one.faction and tag.get("who", {}).get(one.id_of(), "") == "goes":
			return id
	return ""


## The one whose tag they ask the survivor for, or "". One of them asks for all of them.
func asks_for(one: Soldier) -> String:
	for id: String in _team.tags:
		var tag: Dictionary = _team.tags[id]
		if one is Officer and is_at_home(tag.place) and not tag.has("gone"): # they get that one themselves
			continue
		if not tag.done and not tag.asked and tag.side == one.faction and tag.get("who", {}).get(one.id_of(), "") == "asks" and not has_told(one, id):
			return id
	return ""


# --- getting it ---------------------------------------------------------------------------------------------------------

func body_of(id: String) -> Carrion.Remains:
	for kind: String in ["folk:", "fallen:"]:
		var lies := _game.carrion.called(kind + id)
		if lies:
			return lies
	return null


func item_in(lies: Carrion.Remains, id: String) -> int:
	return lies.body.items.find_custom(_is_tag.bind(id))


## They look where they know that it lies. Who moved it since, or took the tag, is not theirs to know. `for_whom` is who wanted to
## get it, when somebody else of the patrol does it.
func takes(one: Soldier, id: String, for_whom := "") -> bool:
	var tag: Dictionary = _team.tags[id]
	var whose := for_whom if for_whom else one.id_of()
	var lies := body_of(id)
	var shelf := _shelf_with(id, one) if is_at_home(one.place) else null
	if shelf:
		if absf(shelf.global_position.x - one.x) > THERE:
			tag.x = shelf.global_position.x
			return false
		shelf.items[shelf.items.find_custom(_is_tag.bind(id))] = null
		shelf.changed()
		_has_it(one, id)
		return true
	if lies == null or lies.place != one.place or absf(lies.x - one.x) > FINDS_FROM:
		if is_at_home(tag.place): # they look for it again once they see it
			tag.gone = [tag.place, tag.x]
			tag.who.erase(whose)
			return false
		tag.who[whose] = "asks" # it was carried off
		return false
	if absf(lies.x - one.x) > THERE: # a few steps further, they see him from here
		tag.x = lies.x
		return false
	one.mind.trauma.loses(id, "found", one.place)
	one.mind.found["body " + lies.id] = _now()
	var at := item_in(lies, id)
	if at < 0:
		tag.gone = [tag.place, tag.x]
		tag.who.erase(whose)
		return false
	lies.body.items[at] = null
	lies.body.changed()
	_has_it(one, id)
	return true


## Whoever puts an officer into a bag takes the tag first.
func takes_before_bagging(one: Soldier, lies: Carrion.Remains) -> void:
	for item: Item in lies.body.items.duplicate():
		if item and item.id == Teamwork.TAG:
			var id := item.room.get_slice("/", 0)
			if _team.tags.has(id) and not _team.tags[id].done and _team.tags[id].side == one.faction:
				lies.body.items[lies.body.items.find(item)] = null
				lies.body.changed()
				_has_it(one, id)


func _has_it(one: Soldier, id: String) -> void:
	var tag: Dictionary = _team.tags[id]
	tag.done = true
	tag.taken_by = one.id_of()
	_game.sounds.play_from(one.place, "soft", _game, one.x, 0.4)
	if one.is_shown():
		_team._say(one, TeamworkTalk.takes(_team, one, tag))


## Which tags of others somebody has on them.
func held_by(id: String) -> Array:
	return _team.tags.keys().filter(func(dead: String) -> bool: return _team.tags[dead].get("taken_by", "") == id)


## One frame of getting it, for soldiers and their pilot. Officers have a deed for that, see DeedsOfPolice.TakeTag. True while he
## is busy with it.
func leads(man: Soldier, delta: float) -> bool:
	var id := goes_for(man)
	if id == "" or not man.is_awake() or man.is_talking() or man.does in [Soldier.Does.HELD, Soldier.Does.CLIMBS, Soldier.Does.LANDS, Soldier.Does.CARRIES, Soldier.Does.FALLS, Soldier.Does.FLINCHES, Soldier.Does.RELOADS]:
		return false
	var tag: Dictionary = _team.tags[id]
	if not is_safe(man):
		if man.place != tag.place or man.is_in_fight() or runs(man) or man.does == Soldier.Does.AIMS:
			return false
		man.start(Soldier.Does.AIMS) # he does not leave him, and waits until it is over
		return true
	var busy: Array = _busy.get_or_add(man.id_of(), [0.0, 0.0])
	busy[0] += delta
	if busy[0] > WALKS_FOR:
		tag.who[man.id_of()] = "asks"
		_busy.erase(man.id_of())
		return false
	if man.place != tag.place or absf(man.x - tag.x) > THERE:
		var side := signf(man.x - tag.x) if man.place == tag.place and man.x != tag.x else 1.0
		if man == _game.squad.pilot and man.place == tag.place:
			man.walk_to(tag.x + side * BESIDE, Soldier.HURRIES, delta)
		else:
			_game.squad._travel(man, tag.place, tag.x + side * BESIDE, Soldier.HURRIES, delta)
		return true
	if man.does != Soldier.Does.WORKS:
		man.start(Soldier.Does.WORKS)
	man.facing = signf(tag.x - man.x) if tag.x != man.x else man.facing
	busy[1] += delta
	if busy[1] >= TAKES:
		_busy.erase(man.id_of())
		man.start(Soldier.Does.STANDS)
		takes(man, id)
	return true


## The team waits for him, with its guns up.
func soldiers_work(delta: float) -> bool:
	var squad := _game.squad
	if not squad.task in [Squad.Task.POST, Squad.Task.SEARCH, Squad.Task.CAMP, Squad.Task.CHECKPOINT]:
		return false
	var busy := false
	for man in squad.men:
		busy = not busy and leads(man, delta) or busy
	if busy:
		for man in squad.men:
			if man.does == Soldier.Does.WALKS and goes_for(man) == "":
				man.start(Soldier.Does.GUARDS)
	return busy


# --- telling the survivor -----------------------------------------------------------------------------------------------

func has_told(one: Person, id: String) -> bool:
	return id in one.memory.get("told_dead", [])


## Whether that death would be news from them. Not while they mean to get the tag, and not on its own when they have to ask for it.
func may_tell(one: Person, id: String) -> bool:
	if id == "" or one == null:
		return true
	return not has_told(one, id) and not (one is Soldier and id in [goes_for(one), asks_for(one)])


func told(one: Person, id: String) -> void:
	if id and not has_told(one, id):
		one.memory.told_dead = one.memory.get("told_dead", []) + [id]


## A comrade of whose death they have not told the survivor yet, or "".
func news_of(one: Soldier) -> String:
	for id: String in _team.tags:
		var tag: Dictionary = _team.tags[id]
		if tag.side == one.faction and tag.has("who") and _now() - tag.at < NEWS and knows(one, id) and may_tell(one, id):
			return id
	return ""


## The last one of theirs who died, as far as they know, or "".
func last_dead(one: Soldier) -> String:
	var ids: Array = _team.tags.keys().filter(func(id: String) -> bool: return _team.tags[id].side == one.faction and knows(one, id))
	return ids[-1] if ids else ""
