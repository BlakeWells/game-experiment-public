class_name ConvertHunt
extends RefCounted
## How a convert gets at the people who live here, and what ties it to the Mimic. It makes somebody out by sight, best of all
## in the dark, walks after them and calls out like somebody who needs help. Close enough, or once they see through it, the
## face opens. Whom it has killed it drags to the nest, to be eaten or turned. Flats in which it takes somebody to be it goes
## through, or knocks where the door is locked.
##
## What it sees and hears the Mimic knows at once, wherever that is, and both go by one list of suspected rooms (ItsHunt). That
## is the only thing in the game that anybody knows without having sensed it, and the designer wants it so. The convert itself has to
## have sensed it. See Convert for everything else.

## Seconds between two times that it passes on what it senses.
const SHARES := 0.25
## How fast it walks after somebody, and how fast once they are out of sight.
const FOLLOWS := 92.0
const CATCHES_UP := 124.0
## It calls after them every so many seconds. Those who take to their heels within this distance have understood.
const CALLS := Vector2(4.0, 7.0)
const RUNS_FROM_IT := 520.0
## So many seconds it plays its part, and so long it goes by where it last knew them.
const PRETENDS := 12.0
const LOSES := 24.0
## It runs to one of its own who screams, for so many seconds at the most, and opens its face this near to whoever is there.
const COMES := 168.0
const COMES_FOR := 75.0
## Seconds at the most to where shots fell, or to where the Father sends it.
const ERRAND_FOR := 240.0
const OPENS_FROM := 460.0
## At a violet lamp: seconds to fold it up, to break it, and for how long it waits there for nobody to look.
const FOLDS := 8.0
const BREAKS := 1.5
const WAITS_UNSEEN := 40.0
## Whoever sleeps or lies there it walks up to without a word.
const STANDS_OVER := 46.0
## Seconds that it leaves people be after it gave somebody up.
const RESTS := 25.0
## A room is worth going to from this suspicion on, and is left alone for so many hours after that. Seconds at each spot in there.
const WORTH_A_LOOK := 0.2
const AGAIN := 2.0
const LOOKS := Vector2(1.5, 3.5)
## With nobody in mind it goes from door to door: hours from one to the next, and hours before it is at the same one again. With
## all of them done it tries another floor.
const NEXT_DOOR := Vector2(0.3, 0.8)
const SAME_DOOR := 9.0
const LONGEST := 90.0
## After a kill it goes to the lair of the Mimic and hides there until MORNING, and for so many hours at least: one kill a day for each
## of them. On its way there it leaves residents be, but nobody who has a gun and gets in its way.
const HAS_ENOUGH := 8.0
const MORNING := 6.0
## How near the survivor may come to where it hides, and how long it stands about where there is no way to the lair.
const TOO_NEAR := 230.0
const NO_WAY_FOR := 60.0
## Pixels to a door from which it sees light below it.
const AT_DOOR := 26.0
## With a body in its hands, and how often it takes up the same one again.
const DRAGS := 44.0
const TAKES_UP := 4
## While it drags it drops the body for somebody who is this near.
const DROPS_FOR := 420.0

## The body it wants to bring home, by its id in Carrion.
var body := ""
## What one sees of that, or null.
var lug: Lugged
var _ends := true
var _steps_beside := false
var _beside_for := 0.0
var _comes_with_it := false
var _tried_body := 0
var _whom := ""
var _call_in := 0.0
## What it is on its way to: one of its own that "screams", "shots", whom the Father has "sent" it after, or a "lamp" that
## it cannot stand. And the floor of that.
var _errand := ""
var errand_on := 0
var _lamp: UvLamps.Light
var _at_lamp := 0.0
var _works := 0.0
## The one it was sent after. Of those it spares nobody.
var _ordered := ""
var _rests := 0.0
var _share_in := randf() * SHARES
## By id: the hour of the last thing about them that it passed on.
var _shared := {}
var _room := ""
var _spots: Array[float] = []
var _waits := 0.0
## By room: the hour in which it was last there.
var _been := {}
## The hour from which it tries the next door.
var _next_door := -1.0
## The hour until which it has had enough.
var _enough_until := -INF
var _no_way_until := 0.0
## How much it had taken when it was sent out of the lair.
var _hits_then := 0.0
## Called out of the lair to scare the survivor, and let out for good because too few of them were about.
var _is_called := false
## Where the hurt Father wants it for a while: the floor, up to which hour, and its own spot there as long as it has not been there.
var called_to := {}
## The cocoon that it watches over, or null.
var guards: Cocoon
var _is_out := false
var _door := ""
## The ways to where it goes, for that way only: see `_walk`.
var _path := []
var _path_for := []
var _mark := 0.0
var _sound := 0.0
var _it: Convert
var _game: Game


func _init(it: Convert, game: Game) -> void:
	_it = it
	_game = game


func senses() -> Senses:
	return _it.mind.senses


func suspects() -> ItsHunt:
	return _game.mimic.hunt


# --- one mind with the Mimic ----------------------------------------------------------------------------------------

func run(delta: float) -> void:
	_rests = maxf(0.0, _rests - delta)
	_share_in -= delta
	if _share_in <= 0.0:
		_share_in = SHARES
		share()
		_mind_doors()
	_mind_touch()


## It does not walk through people, either: whoever it touches it takes, whatever it was on its way to. When it
## has had enough it goes by like anybody. While it plays a part for the survivor or the police it holds on.
func _mind_touch() -> void:
	if _it.is_open() or _it.is_talking() or _it.does in [Convert.Does.DEAD, Convert.Does.RISES, Convert.Does.STUNNED, Convert.Does.BEGS, Convert.Does.LEADS, Convert.Does.WAITS, Convert.Does.GOES_ALONG]:
		return
	for one: Folk in _game.alife.alive():
		if one.place == _it.place and absf(one.x - _it.x) < Alife.TOUCHES and not leaves_be(one) and not Grab.is_armoured(one) and not _game.building.is_barred(one.place, one.x, _it.x):
			senses().notice(one.id_of(), one.place, one.x, "felt")
			_it.open_up(one)
			return


## What it has seen or heard since the last time.
func share() -> void:
	for id: String in senses().knows:
		var known: Dictionary = senses().knows[id]
		if known.place == "" or known.how == "told" or known.at <= _shared.get(id, -INF):
			continue
		_shared[id] = known.at
		if id == Alife.SOMEBODY or id == Alife.SHOTS:
			if not _game.building.is_hall(known.place):
				suspects().suspect(Building.home_of(Building.short(known.place)), ItsHunt.HEARD)
		elif not id.begins_with("convert:") and id != Mind.IT:
			_game.mimic.is_shown_by_convert(id, known.place, known.x)


## Light below a door that it comes by.
func _mind_doors() -> void:
	var at := ""
	if _game.building.is_hall(_it.place):
		for way: Array in _game.building.ways(_it.place):
			if way[3] == Building.Way.DOOR and absf(way[1] - _it.x) < AT_DOOR:
				at = way[0]
	if at != _door:
		_door = at
		if at and _game.mimic._is_lit(at):
			suspects().suspect(Building.short(at), ItsHunt.LIGHT)
			suspects().sleepers.add_sign(at, "light")


## For the console: the rooms on both their minds.
func rooms_in_mind() -> Array:
	var hunt := suspects()
	var all := hunt.rooms_in_mind().filter(func(room: String) -> bool: return hunt.how_sure(room) >= 0.05)
	all.sort_custom(func(a: String, b: String) -> bool: return hunt.how_sure(a) > hunt.how_sure(b))
	return all


# --- whom it goes for --------------------------------------------------------------------------------------------------

## Its own kill, or whatever all of them have had that day: they are of one mind.
func has_enough() -> bool:
	return _game.traces.now() < _enough_until or suspects().is_sated(ItsHunt.EVERY_OF_THEIRS)


## That was one for today.
func has_had_one() -> void:
	var now := _game.traces.now()
	var hours: float = Cast.of("convert", "has_enough")
	_enough_until = maxf(now + hours, ceilf((now - MORNING) / 24.0) * 24.0 + MORNING) if hours > 0.0 else -INF
	_is_called = false
	_is_out = false


func must_hide() -> bool:
	return _game.traces.now() < _enough_until and _game.mimic.nest != ""


## Asked in every state in which it has nothing else to do.
func wants_to_hide() -> bool:
	return must_hide() and not _is_out and not is_called_to() and _errand == "" and _it._lived >= _no_way_until and _it.does in [Convert.Does.ROAMS, Convert.Does.GOES, Convert.Does.CALLS, Convert.Does.COMES, Convert.Does.LOOKS_IN] and not _it.is_talking()


func is_in_hiding() -> bool:
	return must_hide() and not _is_out and not is_called_to()


func is_called_to() -> bool:
	return not called_to.is_empty() and _game.traces.now() < called_to.until


## It sits in the lair, or goes about. Whoever lures, hunts, drags or has somewhere to go is busy.
func is_idle() -> bool:
	return can_be_called() or is_free() and _it.does in [Convert.Does.ROAMS, Convert.Does.GOES]


## One that has had its kill for today only scares the survivor there, unless they hurt it.
func is_called(number: int, spot: Array, until: float) -> void:
	_hits_then = _it.hits
	_is_called = is_in_hiding()
	called_to = {floor = number, until = until, first = [spot[0], spot[1], randf_range(4.0, 12.0)]}
	_it._goal = []
	_it._no_way_until = 0.0
	_it.start(Convert.Does.ROAMS)


## It goes up and down there as long as that cocoon hangs. Told again and again, see CocoonWatch.
func keeps_watch(cocoon: Cocoon) -> void:
	if guards != cocoon:
		guards = cocoon
		_is_called = false
		called_to = {first = [cocoon.place, cocoon.x, randf_range(4.0, 9.0)]}
		_it._goal = []
		_it._no_way_until = 0.0
		if _it.does == Convert.Does.HIDES:
			_it.start(Convert.Does.ROAMS)
	called_to.merge({floor = _game.building.floor_of(cocoon.place), until = _game.traces.now() + 0.5}, true)
	called_to.get_or_add("first", [])


## Somebody hurts a cocoon there. It runs to it and opens its face for whoever it finds, whatever it has had that day. False when it cannot.
func defends(place: String, x: float) -> bool:
	if _it.is_open() or not _it.is_out() or _it.does in [Convert.Does.RISES, Convert.Does.STUNNED, Convert.Does.HUNTS, Convert.Does.DEAD] or not gets_to(place, x):
		return false
	_enough_until = -INF
	_is_called = false
	senses().notice(Alife.SOMEBODY, place, x, "heard")
	_whom = Alife.SOMEBODY
	if _errand != "cocoon" or _it.does != Convert.Does.FOLLOWS:
		_errand = "cocoon"
		_it.start(Convert.Does.FOLLOWS)
	return true


## It sits in the lair, or is on its way there.
func can_be_called() -> bool:
	return _it.does == Convert.Does.HIDES and not _it.is_talking()


## One that has had its kill does nothing worse to the survivor than that, as long as nobody hurts it and they stay out of the lair.
func only_scares() -> bool:
	return _is_called and must_hide() and _it.hits <= _hits_then and _it.place != _game.mimic.nest


## In the ventilation, on the way to somewhere.
func is_crawling() -> bool:
	return Building.is_duct(_it.place)


## Each has its own in there.
func corner() -> float:
	return _it._within(_game.mimic._body_at() + 70.0 * (_it._brood.all.find(_it) - 1.5))


func hide(delta: float) -> void:
	var nest := _game.mimic.nest
	_is_called = false
	called_to = {}
	if not must_hide() or _it._for > 5.0 and _it._brood.lets_out(_it):
		_is_out = true
		_it.start(Convert.Does.ROAMS)
	elif _it.place == nest and _it._sees_survivor() and absf(_game.survivor.world_x - _it.x) < TOO_NEAR:
		if _it.is_open():
			_it.leaves_rest()
		else:
			_it.open_up()
	elif _it.place == nest and absf(_it.x - corner()) < 4.0:
		_it.stage = 4
		_it._play("idle")
	elif not _walk(nest, corner(), COMES if _it._for < 8.0 and _it.is_here() else FOLLOWS, delta, true):
		_no_way_until = _it._lived + NO_WAY_FOR
		_it.start(Convert.Does.ROAMS)


## True for those whom it lets go by for now, also when they know its face: word of that gets round to everybody.
func leaves_be(one: Soldier) -> bool:
	return has_enough() and one is Folk and not one.can_shoot() and (_ordered == "" or one.id_of() != _ordered)


## A resident it sees, the nearest, asleep or awake. Nobody with a gun, and nobody while a soldier is in sight: those it calls
## and lets come.
func prey() -> Folk:
	var best: Folk
	for one: Soldier in _game.alife.everybody():
		if one.place != _it.place or not one.is_out() or not senses().has(one.id_of()):
			continue
		if one is not Folk or one.can_shoot():
			if one.is_awake():
				return null
			continue
		if best == null or absf(one.x - _it.x) < absf(best.x - _it.x):
			best = one
	return best


## True when there is somebody to go after, and it does.
func finds() -> bool:
	if _rests > 0.0 or has_enough():
		return false
	var one := prey()
	if one == null:
		return false
	_whom = one.id_of()
	_errand = ""
	_call_in = 0.0
	_it._lost = 0.0
	_it.told.clear()
	_it.start(Convert.Does.FOLLOWS)
	return true


func whom() -> Soldier:
	return _game.alife.who_is(_whom) as Soldier if _whom else null


## One of its own screams, and it heard that: two of them are worse than one. It knows where that was, and nothing else. For somebody
## without a gun it only comes when it has not had enough.
func answers(by: Convert) -> void:
	if _it.is_open() or _it.is_talking() or not _it.does in [Convert.Does.ROAMS, Convert.Does.GOES, Convert.Does.CALLS, Convert.Does.LOOKS_IN, Convert.Does.COMES, Convert.Does.OUTSIDE, Convert.Does.DRAGS, Convert.Does.FOLLOWS]:
		return
	if has_enough() and by._prey is Folk and not (by._prey as Folk).can_shoot():
		return
	senses().notice(Alife.SOMEBODY, by.place, by.x, "heard")
	_whom = Alife.SOMEBODY
	_errand = "screams"
	_it.start(Convert.Does.FOLLOWS)


## Nothing keeps it from going where it is needed.
func is_free() -> bool:
	return not _it.is_open() and not _it.is_talking() and _it.is_out() and _errand == "" and _it.does in [Convert.Does.ROAMS, Convert.Does.GOES, Convert.Does.CALLS, Convert.Does.LOOKS_IN, Convert.Does.COMES]


func is_sent_after(id: String) -> bool:
	return _ordered == id


## The Father wants that one. It knows what the Father knew, and no more. Whoever talks to it on the way holds it up for good.
func is_sent(id: String, place: String, x: float) -> void:
	if not senses().has(id):
		senses().be_told(id, place, x)
	if _errand == "sent" or is_free() or can_be_called():
		if _errand != "sent":
			_hits_then = _it.hits
			_is_called = can_be_called()
		_sets_out("sent", id, place)
		_ordered = id


## With its human face: anybody may carry a lamp about.
func is_sent_to_lamp(light: UvLamps.Light) -> void:
	_hits_then = _it.hits
	_is_called = can_be_called()
	_lamp = light
	_at_lamp = 0.0
	_works = 0.0
	_sets_out("lamp", "", light.place)


func _sees_to_lamp(delta: float) -> void:
	if not _lamp in _game.uv_lamps.lights or not _lamp.is_up() or _it._for > ERRAND_FOR * 2.0:
		_gives_up()
		return
	if _it.place != _lamp.place or absf(_it.x - _lamp.x) > 22.0:
		if not _walk(_lamp.place, _lamp.x - signf(_lamp.x - _it.x) * 18.0, Person.WALKS if _it.is_here() else CATCHES_UP, delta, true):
			_gives_up()
		return
	_it.facing = signf(_lamp.x - _it.x) if _lamp.x != _it.x else _it.facing
	_at_lamp += delta
	if _works <= 0.0 and _at_lamp < WAITS_UNSEEN and _who_watches():
		_it._play("idle")
		return
	_it._play("raise")
	_works += delta
	var breaks := _it._brood.shatters or _lamp.undone > 0
	if _works < (BREAKS if breaks else FOLDS):
		return
	_it._brood.shatters = breaks
	_game.event_log.note("mimic", "%s, a convert, %s a UV light" % [_it.called, "breaks" if breaks else "folds up"], _it.place)
	for one: Person in _who_watches(): # nobody human does that
		one.mind.learn("faces", 1.0)
		one.mind.remember_face(_it.id_of())
	if breaks:
		_game.uv_lamps.shatter(_lamp, _it)
	else:
		_game.uv_lamps.undo(_lamp)
	_gives_up()


func _who_watches() -> Array:
	return _game.alife.everybody().filter(func(one: Person) -> bool: return one.mind != null and one.place == _it.place and one.is_out() and one.is_awake() and one.mind.senses.has(_it.id_of()))


## With the face shut, like anybody who wants to know what that was.
func goes_after_shots(place: String, x: float) -> void:
	senses().notice(Alife.SHOTS, place, x + randf_range(-60.0, 60.0), "heard")
	_sets_out("shots", Alife.SHOTS, place)


func _sets_out(why: String, whom_: String, place: String) -> void:
	_whom = whom_
	_errand = why
	errand_on = _game.building.floor_of(place)
	if _it.does != Convert.Does.FOLLOWS:
		_it.start(Convert.Does.FOLLOWS)


## It has nothing to do any more but its rounds.
func is_done() -> void:
	_errand = ""
	_ordered = ""
	errand_on = 0


## To where that was. Whoever it meets there it treats as it always does.
func _runs_errand(delta: float) -> void:
	if _errand == "lamp":
		_sees_to_lamp(delta)
		return
	if (_errand == "shots" or _whom == "player") and _it._meets_survivor():
		return
	if _errand == "sent" and _whom != "player" and senses().has(_whom) or _errand == "shots" and prey() and not has_enough():
		if _errand == "shots":
			_whom = prey().id_of()
		_errand = ""
		_it._lost = 0.0
		_it._for = 0.0
		_it.told.clear()
		return
	if _errand == "shots" and _it._in_sight() and not leaves_be(_it._in_sight()):
		_it._begin_calling()
		return
	var known := senses().last_known(_whom)
	if known.is_empty() or _it._for > ERRAND_FOR:
		_gives_up()
		return
	if known.place == _it.place and absf(known.x - _it.x) < 8.0:
		_looks_about(known.place)
	elif not _walk(known.place, known.x, CATCHES_UP, delta, true):
		_looks_about(known.place)


## In a flat it goes through the whole of it, or knocks when it does not get in. Anywhere else it calls for help, and sees who comes.
func _looks_about(place: String) -> void:
	var room := Building.home_of(Building.short(place))
	if _it._is_flat_here(room):
		_errand = ""
		goes_to(room)
	elif _it.place == place and not has_enough():
		_it._begin_calling()
	else:
		_gives_up()


func _comes(delta: float) -> void:
	var known := senses().last_known(Alife.SOMEBODY)
	var one := _it._in_sight()
	if one and absf(one.x - _it.x) < OPENS_FROM and not leaves_be(one):
		_it.open_up(one)
	elif _it._sees_survivor() and absf(senses().last_known("player").x - _it.x) < OPENS_FROM:
		_it.open_up()
	elif known.is_empty() or _it._for > (ERRAND_FOR if _errand == "cocoon" else COMES_FOR) or known.place == _it.place and absf(known.x - _it.x) < 8.0 or not _walk(known.place, known.x, COMES, delta, true):
		_gives_up()


func follow(delta: float) -> void:
	if _errand in ["screams", "cocoon"]:
		_comes(delta)
		return
	if _errand:
		_runs_errand(delta)
		return
	var one := whom()
	var known := senses().last_known(_whom)
	if one == null or not one.is_out() or known.is_empty() or senses().since(_whom) > LOSES or leaves_be(one):
		_gives_up()
		return
	var gap := absf(known.x - _it.x) if known.place == _it.place else INF
	if senses().has(_whom):
		var helpless: bool = not one.is_awake()
		var near := STANDS_OVER if helpless else Convert.LEAPS_FROM
		var runs: bool = one is Folk and (one as Folk).is_running() and one.is_in_fight() and gap < RUNS_FROM_IT
		if gap < near and _it._is_clear_to(known.x) or not helpless and (runs or _it._for > PRETENDS):
			_it.open_up(one)
			return
		if not helpless:
			_calls_after_them(delta)
		_walk(known.place, known.x, FOLLOWS, delta)
		return
	_calls_after_them(delta)
	if gap < 8.0:
		if senses().track(_whom): # the floor says where they went
			return
		_it._play("idle") # it looks about
		if fmod(_it._for, 1.2) < delta:
			_it.facing = -_it.facing
		_it._lost += delta
		if _it._lost > 3.0:
			_gives_up()
	elif not _walk(known.place, known.x, CATCHES_UP, delta): # shut in its face
		var room := Building.home_of(Building.short(known.place))
		_whom = ""
		if _it._is_flat_here(room):
			_it._room = room
			_it.start(Convert.Does.COMES)
		else:
			_gives_up()


## So that others hear it, too, and come out.
func _calls_after_them(delta: float) -> void:
	_call_in -= delta
	if _call_in <= 0.0:
		_call_in = randf_range(CALLS.x, CALLS.y)
		_game.speech.say(_it.line("calls" if randf() < 0.5 else "pleads"), _it, Speech.SHOUT)
		_it._brood.call_for_help(_it, Convert.CALL_LOUD)


func _gives_up() -> void:
	_whom = ""
	_errand = ""
	_rests = RESTS
	_it._goal = []
	_it.start(Convert.Does.ROAMS)


# --- rooms ----------------------------------------------------------------------------------------------------------------

## The room on its floor in which one of them takes somebody to be, or "". The survivor's own is only knocked at.
func room_to_try() -> String:
	if has_enough():
		return ""
	var best := ""
	var most := WORTH_A_LOOK
	for room: String in suspects().rooms_in_mind():
		var worth := maxf(suspects().score(room), suspects().sleepers.worth(room))
		if worth > most and _game.traces.now() - _been.get(room, -INF) > AGAIN and _it._is_flat_here(room):
			best = room
			most = worth
	if best or _game.traces.now() < _next_door:
		return best
	var left := doors_left() if _next_door > 0.0 else [] # not at once
	_next_door = _game.traces.now() + randf_range(NEXT_DOOR.x, NEXT_DOOR.y)
	return left.pick_random() if left else ""


## The flats on its floor at which it has not been for a long time. The survivor's it only tries now and then, see
## Convert._door_to_try.
func doors_left() -> Array:
	var now := _game.traces.now()
	return Building.ROOMS.keys().filter(func(room: String) -> bool:
		return now - _been.get(room, -INF) > SAME_DOOR and _it._is_flat_here(room) and Building.place(room) != Mimic.APARTMENT)


## In through the door if it is open, or else it knocks.
func goes_to(room: String) -> void:
	_been[room] = _game.traces.now()
	if Building.place(room) == Mimic.APARTMENT or _game.is_locked(room):
		_it._room = room
		_it.start(Convert.Does.COMES)
		return
	_room = room
	_spots.clear()
	_waits = 0.0
	_it.start(Convert.Does.LOOKS_IN)


## Up and down in there. It sees whom it sees, nobody tells it where they are.
func look_in(delta: float) -> void:
	if _it._meets_survivor() or finds():
		return
	if _it._in_sight():
		_it._begin_calling()
		return
	var path := Building.place(_room)
	if _it._for > LONGEST:
		_it._leave_door()
		return
	if _it.place != path:
		if not _walk(path, Building.ROOMS[_room][3], Person.WALKS, delta, true):
			_it._leave_door()
		return
	if _spots.is_empty():
		var wide := _game.building.width(path)
		_spots = [_it._within(wide * 0.15), _it._within(wide * 0.5), _it._within(wide * 0.85)]
		if absf(_it.x - _spots[0]) > absf(_it.x - _spots[2]):
			_spots.reverse()
	if absf(_it.x - _spots[0]) > 4.0:
		if _walk(path, _spots[0], Person.WALKS, delta):
			return
	else:
		_it._play("idle")
		_waits += delta
		if _waits < LOOKS.x or _waits < LOOKS.y and randf() > delta:
			return
	_waits = 0.0
	_spots.pop_front()
	if _spots.is_empty(): # nobody
		suspects().looked_through(path)
		_it._leave_door()


# --- what it brings home ----------------------------------------------------------------------------------------------------

## The Mimic knows of that one at once.
func has_killed(one: Person) -> void:
	_it._brood.killed[_game.clock.day] = _it._brood.killed.get(_game.clock.day, 0) + 1
	suspects().has_got(one as Soldier) # it lets people live for a while then, whoever did it
	_it._brood.last_kill = _game.traces.now()
	_it.memory.kills = int(_it.memory.get("kills", 0)) + 1
	_it.guilt.has_killed()
	has_had_one()
	var lies := _game.carrion.called("folk:" + str(one.data.id)) if one is Folk else _game.carrion.near(_it.place, _it.x, 120.0)
	if lies == null:
		return
	_game.mimic._knows_food(lies)
	body = lies.id
	_tried_body = 0


## True when there is a body that it can bring home, and it goes for it.
func takes_up() -> bool:
	var one := _lies()
	if one == null:
		return false
	_tried_body += 1
	_path_for = []
	_mark = 0.0
	_sound = 0.0
	_steps_beside = false
	_comes_with_it = false
	_it.stage = 4
	_it.start(Convert.Does.DRAGS)
	return true


## What is left to bring home, or null.
func _lies() -> Carrion.Remains:
	if body == "":
		return null
	var one := _game.carrion.called(body)
	if one == null or not one.is_food() or _game.mimic.nest == "" or not one.id in _game.mimic.knows_food or _game.mimic.lies_at(one)[0] == _game.mimic.nest or _tried_body >= TAKES_UP or _game.mimic._dragged == one:
		body = ""
		return null
	return one


## Backwards, with both hands on it, and with its real face. The Mimic fetches those that it cannot get home itself. Where somebody
## can see it, it has to bend down to it first, see Lugged.
func drag(delta: float) -> void:
	_it.stage = 4
	var one := _game.carrion.called(body)
	if one == null or _game.mimic._dragged == one or _game.mimic.lies_at(one)[0] == _game.mimic.nest and _it.place != one.place:
		_lets_go(true)
		return
	if _sees_somebody():
		return
	var has := lug if is_instance_valid(lug) and lug.part != Lugged.Part.OVER else null
	if one.place != _it.place or has == null and absf(one.x - _it.x) > Mimic.BEHIND + 30.0 and not _steps_beside:
		_steps_beside = false
		var at := _game.mimic.lies_at(one)
		if one.place == _it.place:
			at = [one.place, one.x]
		elif at[0] == _it.place and absf(at[1] - _it.x) < Mimic.SEES_IT_GONE: # somebody took it away
			_game.mimic.forgets_body(body)
			_lets_go(true)
			return
		if not _walk(at[0], at[1], FOLLOWS, delta):
			_lets_go(true)
		return
	var nest := _game.mimic.nest
	if has and has.is_going_down():
		if has.part == Lugged.Part.RISES and has.now > Lugged.TAKES[Lugged.Part.RISES] - 0.06:
			_lets_go(_ends)
		return
	var there := _game.carrion.all().filter(func(other: Carrion.Remains) -> bool: return other.place == nest and other != one).size()
	var to: float = _game.mimic._body_at() + Mimic.BODIES_APART[there % Mimic.BODIES_APART.size()]
	var from := _it.place
	var was := _it.x
	if _it.place == nest and absf(_it.x - to) <= 4.0:
		_puts_down(has)
		return
	var shows := _it.is_here() and _it.low() <= 0.0
	if shows and not _takes_hold(one, nest, to, has, delta):
		return
	if not _walk(nest, to, DRAGS * (has.pace() if has else 1.0), delta, true):
		_game.mimic._takes_home.append([one.place, one.x, _game.traces.now() + Mimic.WANTS_DEAD])
		_puts_down(has)
		return
	var wide := _game.building.width(_it.place)
	var goes := signf(_it.x - was)
	if _it.place != from: # through the door with it
		_comes_with_it = true
		_game.carrion.put(one, _it.place, clampf(_it.x, 40.0, wide - 40.0))
		if _it.place == nest:
			_it._brood.brought += 1
		if _it.is_here() and _it.low() <= 0.0:
			_comes_with_it = false
			lug = Lugged.begin(_game, one, _it, _way_to(nest, to), true)
			_it.facing = -lug.goes
	elif goes != 0.0:
		if has == null:
			_game.carrion.put(one, _it.place, move_toward(one.x, clampf(_it.x - goes * Mimic.BEHIND, 40.0, wide - 40.0), DRAGS * 2.5 * delta))
		elif has.doll:
			_game.carrion.put(one, _it.place, clampf(has.middle(), 40.0, wide - 40.0))
		_it.facing = -goes
		_mark -= absf(_it.x - was)
		if _mark <= 0.0:
			_mark = Mimic.DRAG_MARKS
			var fresh := one.is_fresh()
			_game.traces.add_strange(_it.place, one.x, "smear" if fresh else "drag", 0.95 if fresh else 0.85, -goes)
		_sound -= delta
		if _sound <= 0.0:
			_sound = Mimic.DRAG_SOUNDS * randf_range(0.9, 1.2)
			_game.sounds.play_from(_it.place, "drag" if _game.sounds.has_sound("drag") else "soft", _game, _it.x, 0.75)
	_game.mimic.lies[one.id] = [one.place, one.x]


## Walks around the body to the side where it wants to go, bends down and takes hold of it. True once it can pull.
func _takes_hold(one: Carrion.Remains, nest: String, to: float, has: Lugged, delta: float) -> bool:
	var goes := _way_to(nest, to)
	if has:
		if has.goes == goes or absf(_it.x - to) < 24.0 and _it.place == nest:
			_it.facing = -goes
			return has.part == Lugged.Part.PULLS
		has.puts_down() # it goes on to the other side from here
		_ends = false
		return false
	if is_instance_valid(lug): # that still comes to rest
		return false
	if _comes_with_it:
		_comes_with_it = false
		_it.facing = -goes
		lug = Lugged.begin(_game, one, _it, goes, true)
		return false
	var spot: float = _it._within(Lugged.spot_for(one, goes))
	if absf(_it.x - spot) > 3.0:
		_steps_beside = true
		_it.walk_to(spot, FOLLOWS * 0.7, delta)
		_beside_for += delta
		if _beside_for < 6.0:
			return false
	_steps_beside = false
	_beside_for = 0.0
	_it.facing = -goes
	lug = Lugged.begin(_game, one, _it, goes)
	return false


## 1 when the way there leads to the right from here.
func _way_to(to: String, to_x: float) -> float:
	var next := to_x
	if _it.place != to:
		if _path_for != [_it.place, to] or _path.is_empty():
			_path_for = [_it.place, to]
			_path = Walking.find(_game, _it.place, _it.x, to, to_x, [], {}, _it)
			if _path.is_empty():
				var first := _through_vents(to, to_x)
				_path = [first] if first else []
		if _path:
			next = _path[0][1]
	return 1.0 if next >= _it.x else -1.0


## Bends down with it once more, if somebody could see that.
func _puts_down(has: Lugged) -> void:
	if has:
		_ends = true
		has.puts_down()
	else:
		_lets_go(true)


func _lets_go(for_good: bool) -> void:
	if for_good:
		body = ""
	_it._close()


## Whoever comes near while it has a body in its hands. It does not pretend any more.
func _sees_somebody() -> bool:
	var one := prey()
	if _it._sees_survivor() and (one == null or absf(_game.survivor.world_x - _it.x) < absf(one.x - _it.x)):
		one = null
	elif one == null or absf(one.x - _it.x) > DROPS_FOR:
		return false
	_it._prey = one
	_it._prey_id = one.id_of() if one else "player"
	_it._lost = 0.0
	_it._was_at = ["", 0.0]
	_it.screams()
	_it.start(Convert.Does.HUNTS)
	return true


## Hours went by in which nobody looked.
func pass_hours() -> void:
	var one := _lies()
	if one and one.place != _game.shown_place() and _game.mimic.lies_at(one)[0] == one.place:
		_game.carrion.put(one, _game.mimic.nest, _game.mimic._body_at())
		_game.mimic.lies[one.id] = [one.place, one.x]
		_it._brood.brought += 1
		body = ""
	_whom = ""


# --- getting there ------------------------------------------------------------------------------------------------------------

## Whether there is any way there, through the ventilation, too.
func gets_to(to: String, to_x: float) -> bool:
	return _it.place == to or not Walking.find(_game, _it.place, _it.x, to, to_x).is_empty() or not _through_vents(to, to_x).is_empty()


## To a spot anywhere in the building. False when there is no way, or none left. `by_vents`: where there is no way on
## foot it crawls through the ventilation, by the ways that the Mimic knows, as long as the survivor is not there to see it.
func _walk(to: String, to_x: float, speed: float, delta: float, by_vents := false) -> bool:
	if _it.place == to:
		Walking.open_ahead(_game, to, _it.x, signf(to_x - _it.x))
		_it.walk_to(_it._within(to_x), speed, delta)
		return Walking.shut_between(_game, to, _it.x, to_x) == null
	_find_path(to, to_x, by_vents)
	if _path.is_empty():
		_path_for = []
		return false
	var way: Array = _path[0]
	Walking.open_ahead(_game, _it.place, _it.x, signf(way[1] - _it.x))
	if _it.walk_to(_it._within(way[1]), speed, delta):
		if way[3] == Building.Way.DOOR:
			if _game.is_locked(Building.short(way[0])) or _is_shut_in(): # locked in the meantime
				_path_for = []
				return false
			_game.sounds.play_from(_it.place, _game.building.door_sound(_it.place, way[0]), _game, _it.x, 0.4)
		elif way[3] in [Building.Way.VENT, Building.Way.RISER] and not _crawls(way):
			_path_for = []
			return false
		_it.enter(way[0], way[2])
		_path_for = []
	return true


## Looks for the way once for each place that it comes through.
func _find_path(to: String, to_x: float, by_vents: bool) -> void:
	var wanted := [_it.place, to]
	if _path_for == wanted:
		return
	_path_for = wanted
	_path = Walking.find(_game, _it.place, _it.x, to, to_x, [], {}, _it)
	if _path.is_empty() and by_vents:
		var first := _through_vents(to, to_x)
		_path = [first] if first else []


## Where it goes first on its way there by any means, or "".
func goes_first_to(to: String, to_x: float) -> String:
	_find_path(to, to_x, true)
	return _path[0][0] if _path else ""


## A lock opens from the inside. Boards and steel do not.
func _is_shut_in() -> bool:
	if _game.building.is_shut_in(_it.place):
		return true
	var boards := _game.place_called(_it.place).get_node_or_null("ToHallway/Barricade") as Barricade
	return boards != null and boards.is_up()


func _through_vents(to: String, to_x: float) -> Array:
	return _game.mimic._route(_it.place, _it.x, to, to_x, false, -1, true, true)


## Through a grille or a hatch. False when the survivor would see that, or it does not open.
func _crawls(way: Array) -> bool:
	if _game.level.scene_file_path in [_it.place, way[0]]:
		return false
	if way[3] == Building.Way.VENT:
		for room: String in [Building.short(_it.place), Building.short(way[0])]:
			if not Building.is_duct(Building.place(room)) and Building.VENTS.has(room) and _game.building._vent_state(room, way) in ["loose", "tight"]:
				_game.sounds.play_from(_it.place, "vent_breaks", _game, _it.x, 0.9)
				_game.building.burst_vent(room)
	_game.sounds.play_from(_it.place, "vent_crawl", _game, _it.x, 0.6)
	return true


func to_save() -> Dictionary:
	return {body = body, been = _been.duplicate(), enough_until = maxf(_enough_until, -999.0), is_out = _is_out, called_to = called_to.duplicate(true)}


func from_save(kept: Dictionary) -> void:
	body = kept.get("body", "")
	_been = kept.get("been", {}).duplicate()
	_enough_until = kept.get("enough_until", -INF)
	_is_out = kept.get("is_out", false)
	called_to = kept.get("called_to", {}).duplicate(true)
