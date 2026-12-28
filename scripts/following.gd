class_name Following
extends RefCounted
## How somebody stays behind somebody else (`game.alife.following`), the same for everybody who does: residents behind the
## soldiers, people behind the police, or whoever comes next. They go by what they sensed, never by where that person is. While
## they have them in sight they need nothing from here but `keeps_up`. Once out of sight, `search` says where to go: through the
## door, round the corner or into the elevator that they saw the other one take, then after the steps they hear, then they look
## round in there. When that has led nowhere it returns nothing, and whoever asked decides what is next.
##
## A door that somebody just went through for them is open to them, even if it is locked for everybody else: see `opens`.

## Seconds until they stop looking, and how far they look to each side of where they lost them.
const LOOKS_FOR := 22.0
const LOOKS_AS_FAR_AS := 1400.0
const NEAR := 24.0
## Where they lost them they first stand still and look both ways: in the dark that takes a moment.
const STANDS := 1.6
## So long nobody has asked for somebody, and they follow nobody any more.
const FORGETS := 1.0
## Opens the steel doors of the police.
const POLICE_CARD := "nypd_keycard"

## By id of who follows: {whom, asked, n (what they knew when they began to look), lost, ends (where they still look), room}.
var _on := {}
var _game: Game


func _init(game: Game) -> void:
	_game = game


## They have them in sight, or are looking for them. Call it every frame, or `search`, which does the same.
func keeps_up(one: Person, whom: Person) -> bool:
	return keeps_up_with(one, whom.id_of(), whom.place)


## The same for whoever is known by an id, the survivor too.
func keeps_up_with(one: Person, whom: String, at_place: String) -> bool:
	var about := _of(one, whom)
	if one.place != at_place or not one.mind.senses.has(whom):
		return false
	about.lost = 0.0
	about.at = -INF
	about.room = _room(one.place)
	return true


## Where to look for somebody who is out of sight: [place, x], or [] once there is nowhere left to look.
func search(one: Person, whom: Person, delta: float) -> Array:
	return search_for(one, whom.id_of(), delta)


func search_for(one: Person, whom: String, delta: float) -> Array:
	var about := _of(one, whom)
	var known := one.mind.senses.last_known(whom)
	if known.is_empty():
		return []
	if known.at != about.at: # news: seen, heard, or told
		about.at = known.at
		about.lost = 0.0
		about.ends = []
		about.was_there = false
		about.room = _room(known.place)
	about.lost += delta
	if about.lost > LOOKS_FOR:
		return []
	if not about.was_there:
		if one.place != known.place or absf(one.x - known.x) > NEAR:
			return [known.place, known.x]
		about.was_there = true
		about.stands = STANDS
		about.ends = _sides(one, known.x)
	if about.stands > 0.0:
		var before: float = about.stands
		about.stands -= delta
		if before > STANDS / 2.0 and about.stands <= STANDS / 2.0:
			one.facing = -one.facing
		return [one.place, one.x]
	while about.ends and (one.place != known.place or absf(one.x - about.ends[0]) <= NEAR):
		about.ends.pop_front()
	return [known.place, about.ends[0]] if about.ends else []


## They have looked everywhere they could think of.
func has_lost(one: Person, whom: String) -> bool:
	return not one.mind.senses.has(whom) and _on.get(one.id_of(), {}).get("whom", "") == whom


## They begin anew: whatever they did meanwhile does not count as looking.
func forget(one: Person) -> void:
	_on.erase(one.id_of())


## No way leads to where they wanted to look.
func cannot_get_there(one: Person) -> void:
	if _on.has(one.id_of()):
		_on[one.id_of()].lost = INF


## Rooms that are open to them because the one they follow went in there, for `Walking.find`. And they ride along.
func opens(one: Person) -> Array:
	var about: Dictionary = _on.get(one.id_of(), {})
	if about.is_empty() or _is_over(about):
		return []
	return ([about.room] if about.room else []) + ([POLICE_CARD] if _has_card(about.whom) else []) + [Walking.LIFT]


## The one ahead opens the steel doors of the police, and holds them open.
func _has_card(whom: String) -> bool:
	if whom == "player":
		return _game.inventory.has(POLICE_CARD)
	var ahead := _game.alife.person(whom) as Civilian
	var band := _game.alife.band_of(ahead) if ahead else null
	return band != null and POLICE_CARD in band.keys()


## Whether they follow anybody right now.
func is_on(one: Person) -> bool:
	return _on.has(one.id_of()) and not _is_over(_on[one.id_of()])


## Whoever walks behind somebody knows their step.
func knows_step(one: Person, by: Object) -> bool:
	var about: Dictionary = _on.get(one.id_of(), {})
	return by != null and not about.is_empty() and about.whom == Alife.id_of(by) and not _is_over(about)


func _of(one: Person, whom: String) -> Dictionary:
	var id := one.id_of()
	if not _on.has(id) or _on[id].whom != whom:
		_on[id] = {whom = whom, at = -INF, lost = 0.0, ends = [], was_there = false, room = ""}
	_on[id].asked = _game.traces.now()
	return _on[id]


func _is_over(about: Dictionary) -> bool:
	return (_game.traces.now() - about.asked) * _game.clock.seconds_per_hour > FORGETS


static func _room(place: String) -> String:
	var home := Building.home_of(Building.short(place))
	return home if Building.ROOMS.has(home) else ""


## First the longer side, because whoever comes in through a door goes on into the room. A door that is shut ends it.
func _sides(one: Person, x: float) -> Array:
	var level := _game.place_called(one.place)
	var ends := [maxf(level.walk_from + 20.0, x - LOOKS_AS_FAR_AS), minf(level.walk_to - 20.0, x + LOOKS_AS_FAR_AS)]
	for i in 2:
		var door := Walking.shut_between(_game, one.place, x, ends[i])
		if door:
			ends[i] = door.position.x + door.wall_width / 2.0 + 60.0 * signf(x - ends[i])
	if absf(ends[1] - x) > absf(ends[0] - x):
		ends.reverse()
	return ends
