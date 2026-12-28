class_name Undertaking
extends Node
## Putting the dead into bags, and dragging them away from where people live. It takes 20 minutes, whoever does it, and what is done
## stays done. Out of a bag no gas comes, see CorpseGas, until the monster tears it open for what is in there, see Hunger.
##
## The survivor needs a trash bag or a sheet. Everybody else takes what they have at home, and police and soldiers have body bags.
## Residents and officers do it as a Deed, see DeedsOfDead, and soldiers here, while they have nothing else to do. All of them only
## know of bodies that they found themselves.

## Hours for one body.
const TAKES := 1.0 / 3.0
## What the survivor can take for it, the better one first, and what becomes of it.
const OUT_OF := {"trash_bag": "plastic", "sheet": "sheet"}
## What a mind calls a body in a bag, see Mind.found: nobody sees who is in there.
const IN_BAG := "bag "
## From the middle of a bag to its end, and to whoever pulls on that.
const END := 58.0
const APART := 98.0
## Soldiers bend down to it and walk backwards.
const APART_LOW := 80.0
## How fast they get along with it, how far it slides from one sound to the next, and how loud that is.
const PACE := 44.0
const SLIDES := 60.0
const LOUD := 0.3
## The same for the survivor, compared with their usual pace.
const SLOWER := 0.55
## Seconds between two sounds of somebody at work on a bag, and how loud those are.
const RUSTLES := 2.6
const RUSTLES_LOUD := 0.15
const KNEELS_FROM := 34.0
## Seconds to open a bag and look for the pockets.
const OPENS := 2.0
## On a landing they leave them at one end or the other, where whoever pulls stands then.
const ENDS := [270.0, 612.0]
## Seconds between two looks of a soldier for something like that to do, and after which somebody is no longer at it.
const LOOKS := 3.0
const GONE := 2.0

## What the survivor drags along, or null.
var tows: Carrion.Remains
var _wraps: Corpse
var _to_rustle := 0.0
## Where each of those lay that somebody drags, by id, and how far it slid since it was last heard.
var _at := {}
## Who is at work on which body: {id: [who, second]}.
var _busy := {}
## The soldier who is at it: {man, id, place, x, to, second}.
var _soldier := {}
var _to_look := 0.0
var _game: Game


func setup(game: Game) -> void:
	_game = game


func _process(delta: float) -> void:
	_mind_work(delta)
	_mind_towing()


# --- the survivor -----------------------------------------------------------------------------------------------------------

func _found() -> String:
	for id: String in OUT_OF:
		if _game.inventory.has(id):
			return id
	return ""


## For the row in the list of what can be done.
func says(body: Corpse) -> String:
	if body.wrapped > 0.0:
		return "%d more minutes" % minutes(body)
	return "20 minutes" if _found() else "needs a trash bag or a sheet"


static func minutes(body: Corpse) -> int:
	return ceili((1.0 - body.wrapped) * TAKES * 60.0)


func is_wrapping() -> bool:
	return _wraps != null


## Down beside it, until it is shut or they walk off.
func begin(body: Corpse) -> void:
	var survivor := _game.survivor
	if not body.can_be_bagged() or not survivor.is_free() or _game.hauling.is_hauling():
		return
	if body.wrapped == 0.0:
		var id := _found()
		if id == "":
			_game.say("With what? A big trash bag would do. Or a sheet.")
			return
		_game.inventory.use_up(id)
		body.wraps_in = OUT_OF[id]
	body._meet(_game)
	var x := body.global_position.x
	var side := signf(x - survivor.world_x) if absf(x - survivor.world_x) > 4.0 else survivor.facing
	var space := _game.level.space_around(survivor.world_x)
	if x - side * KNEELS_FROM < space.x or x - side * KNEELS_FROM > space.y:
		side = -side
	var spot := clampf(x - side * KNEELS_FROM, space.x, space.y)
	var far := absf(spot - survivor.world_x)
	if far > 3.0:
		survivor.facing = signf(spot - survivor.world_x)
	survivor.act([{clip = "walk", time = 0.05 + far / 110.0, x = spot, rounds = 0.1 + far / 90.0}, {clip = "crouch", time = 0.3, pictures = [0, 1, 2], turns = side},
		{clip = "crouch", time = 1.0, pictures = [2], hold = true, works = "bags"}])
	_wraps = body
	_to_rustle = 0.0


func _mind_work(delta: float) -> void:
	if _wraps == null:
		return
	var survivor := _game.survivor
	if not is_instance_valid(_wraps) or not _wraps.is_inside_tree() or not survivor.is_acting() or _game.is_seized() or not _wraps.can_be_bagged():
		_stop(is_instance_valid(_wraps) and not _game.is_seized())
		return
	if survivor.direction != 0.0 or _game.is_busy_elsewhere():
		_stop(true)
		return
	if survivor.works_on() == "":
		return
	_to_rustle -= delta
	if _to_rustle <= 0.0:
		_to_rustle = RUSTLES
		_game.sounds.play("cloth", _game, survivor.world_x, 0.4)
		_game.be_heard(survivor.position, RUSTLES_LOUD)
	if _wraps.wrap(delta / (TAKES * _game.clock.seconds_per_hour), "plastic"):
		_stop(true)
		_game.say("Nobody has to see that now. Or smell it.")


func _stop(gets_up: bool) -> void:
	_wraps = null
	if gets_up and _game.survivor.works_on():
		_game.survivor.act([{clip = "crouch", time = 0.3, pictures = [2, 1, 0]}])
	elif gets_up and _game.survivor.is_acting():
		_game.survivor.let_go()


## Open, a look at what they had on them, and shut again.
func open(body: Corpse) -> void:
	if not _game.survivor.is_free():
		return
	_game.be_heard(_game.survivor.position, RUSTLES_LOUD)
	await _game.kneel_beside(body.global_position.x, KNEELS_FROM, OPENS * _game.needs.slowness())
	while is_inside_tree() and not _game.survivor.is_free() and not _game.is_seized(): # up again first
		await get_tree().process_frame
	if is_instance_valid(body) and body.is_inside_tree() and not _game.is_seized():
		body._search(_game)


func take_hold(body: Corpse) -> void:
	if _game.hauling.is_hauling() or not _game.survivor.is_free():
		return
	if not null in _game.inventory.hands:
		_game.say("I need a free hand for that.")
		return
	for one in _game.carrion.all():
		if one.body == body:
			if is_taken(one, null) or _game.mimic._dragged == one or _game.converts.drags(one):
				_game.say("Somebody else has hold of it.")
				return
			tows = one
	if tows:
		_at.erase(tows.id)
		_game.inventory.hands_full = true
		_game.sounds.play("cloth", _game, _game.survivor.world_x, 0.5)


func let_go() -> void:
	if tows == null:
		return
	_at.erase(tows.id)
	tows = null
	_game.inventory.hands_full = false
	_game.survivor.tows_to = Vector2.INF


func _mind_towing() -> void:
	if tows == null:
		return
	var survivor := _game.survivor
	if not _pulls(tows, _game.level.scene_file_path, survivor.world_x, survivor.body_side()):
		let_go()
		return
	survivor.tows_to = end_of(tows, survivor.world_x)
	survivor.tows_in = tows.body.bagged
	if _slid(tows):
		_game.sounds.play("drag" if _game.sounds.has_sound("drag") else "soft", _game, survivor.world_x, 0.5)
		_game.be_heard(survivor.position, LOUD)


# --- dragging, for all of them ----------------------------------------------------------------------------------------------

## The bag comes along behind whoever stands at `x`. False when it is out of their hands.
func _pulls(one: Carrion.Remains, place: String, x: float, side: float, apart := APART) -> bool:
	if not is_instance_valid(one.body) or one.body.bagged == "":
		return false
	var was: Array = _at.get_or_add(one.id, [one.place, one.x, 0.0])
	if was[0] != one.place or absf(was[1] - one.x) > 2.0: # something else pulls on it
		return false
	if one.place != place:
		_game.carrion.put(one, place, clampf(x - side * apart, 40.0, _game.building.width(place) - 40.0))
	elif absf(one.x - x) > apart:
		var to := x + signf(one.x - x) * apart
		was[2] += absf(to - one.x)
		_game.carrion.put(one, place, to)
	was[0] = one.place
	was[1] = one.x
	return true


func _slid(one: Carrion.Remains) -> bool:
	if _at[one.id][2] < SLIDES:
		return false
	_at[one.id][2] = 0.0
	return true


## The end that they pull on, from the middle of their body.
func end_of(one: Carrion.Remains, x: float) -> Vector2:
	return Vector2(one.x - signf(one.x - x) * END - x, Survivor.FEET + Corpse.NEARER.x - 9.0)


## Every frame while somebody else has hold of one. They let go by themselves when it is no longer there.
func follow(one: Soldier) -> void:
	if one.tows == null:
		return
	if not _pulls(one.tows, one.place, one.x, one.facing if one.facing else 1.0, APART if one is Folk else APART_LOW):
		drop(one)
		return
	_busy[one.tows.id] = [one, GameSpeed.seconds()]
	knows_it_lies(one, one.tows)
	if _slid(one.tows):
		_game.sounds.play_from(one.place, "drag" if _game.sounds.has_sound("drag") else "soft", _game, one.x, 0.5)
		_be_heard(one, LOUD)


func drop(one: Soldier) -> void:
	if one.tows:
		_at.erase(one.tows.id)
	one.tows = null


## There is nothing left to hold on to. See Melting.
func gives_up(lies: Carrion.Remains) -> void:
	if tows == lies:
		let_go()
	var who: Array = _busy.get(lies.id, [])
	if who and is_instance_valid(who[0]) and who[0] is Soldier and who[0].tows == lies:
		drop(who[0])


func _be_heard(one: Soldier, loud: float) -> void:
	_game.hint_from(one.place, one.x, loud)
	_game.alife.noise(one.place, one.x, loud, one)
	_game.mimic.hear_people(one.place, one.x, loud, one.id_of())


# --- what others know and do --------------------------------------------------------------------------------------------------

## Where they last saw that one, as [place, x, whether it was in a bag], or [].
static func known(one: Soldier, id: String) -> Array:
	if one.mind == null:
		return []
	for key: String in [IN_BAG + id, "body " + id]:
		if one.mind.found.has(key) and one.mind.bodies.has(key):
			return one.mind.bodies[key] + [key.begins_with(IN_BAG)]
	return []


static func knows_it_lies(one: Soldier, lies: Carrion.Remains) -> void:
	var key := (IN_BAG if lies.body.bagged else "body ") + lies.id
	if not one.mind.found.has(key):
		one.mind.found[key] = one.mind._game.traces.now()
	one.mind.bodies[key] = [lies.place, lies.x]


## It is not where they thought, or there is nothing more to do about it.
static func forget(one: Soldier, id: String) -> void:
	one.mind.bodies.erase(IN_BAG + id)
	one.mind.bodies.erase("body " + id)


## Somebody else is at it right now.
func is_taken(lies: Carrion.Remains, by: Soldier) -> bool:
	if lies == tows or by != null and lies.body == _wraps:
		return true
	var who: Array = _busy.get(lies.id, [])
	return not who.is_empty() and is_instance_valid(who[0]) and who[0] != by and GameSpeed.seconds() - who[1] < GONE


## One moment of work on it. True once it is shut.
func wraps(one: Soldier, lies: Carrion.Remains, delta: float) -> bool:
	_busy[lies.id] = [one, GameSpeed.seconds()]
	one.facing = signf(lies.x - one.x) if lies.x != one.x else one.facing
	var is_shut := lies.body.wrap(delta / (TAKES * _game.clock.seconds_per_hour), bag_of(one))
	if is_shut:
		knows_it_lies(one, lies)
	return is_shut


static func bag_of(one: Soldier) -> String:
	if one is Officer or not one is Folk:
		return "army"
	return "sheet" if posmod(hash(one.id_of()), 3) == 0 else "plastic"


## Nobody lives on the landings, and the door to the hall shuts. The police have a cold room for them.
static func is_away(place: String) -> bool:
	return Building.short(place).begins_with("stairs") or Building.is_outside(place) or Building.short(place) == Building.NYPD.morgue.room


## Where `one` takes a body from there, as [place, x of whoever pulls], or [].
func away_from(place: String, one: Soldier = null) -> Array:
	if is_away(place):
		return []
	var cold := _cold_room(place, one)
	if cold:
		return cold
	var landing := Building.place("stairs_%d" % _game.building.floor_of(place))
	if not _game.building.knows(landing):
		return []
	var there := [0, 0]
	for lies in _game.carrion.all():
		if lies.place == landing:
			there[int(lies.x > 440.0)] += 1
	return [landing, ENDS[int(there[1] <= there[0])]]


## Whoever lives at the base of the police takes the dead of that floor into its cold room, one behind the other, as long as there is room.
func _cold_room(place: String, one: Soldier) -> Array:
	var post := Police.post()
	var band := _game.alife.band_of(one) if one else null
	if post == "" or band == null or band.home != post or _game.building.floor_of(place) != _game.building.floor_of(Building.place(post)):
		return []
	var room := Building.place(Building.NYPD.morgue.room)
	if not _game.building.knows(room):
		return []
	for x: float in Building.NYPD.morgue.at:
		var to := [room, x]
		if not _game.carrion.all().any(func(lies: Carrion.Remains) -> bool: return lies.place == room and absf(lies.x - left_at(to)) < END):
			return to
	return []


## Where a body comes to lie that somebody pulled to there: behind them, towards the door.
func left_at(to: Array) -> float:
	var door: float = Building.UPSTAIRS[Building.short(to[0])][2] if Building.UPSTAIRS.has(Building.short(to[0])) else 440.0
	return to[1] + signf(door - to[1]) * APART


## Whether that one is something to see to for somebody who lives on `floor_number`.
func is_in_the_way(one: Soldier, lies: Carrion.Remains, floor_number: int) -> bool:
	var at := known(one, lies.id)
	return not at.is_empty() and _game.building.floor_of(at[0]) == floor_number and not (at[2] and is_away(at[0])) and not Building.is_duct(at[0]) and not Building.is_outside(at[0])


# --- soldiers ---------------------------------------------------------------------------------------------------------------

## A soldier at the camp who has nothing else to do sees to the dead on that floor. True while he is at it.
func soldier_works(man: Soldier, delta: float) -> bool:
	if _soldier and _soldier.man != man:
		if not is_instance_valid(_soldier.man) or GameSpeed.seconds() - _soldier.second > GONE:
			_soldier_stops()
		return false
	if not _is_free(man):
		if _soldier:
			_soldier_stops()
		return false
	if _soldier.is_empty():
		_to_look -= delta
		if _to_look > 0.0:
			return false
		_to_look = LOOKS
		for lies in _game.carrion.all():
			if is_in_the_way(man, lies, _game.building.floor_of(_game.squad.camp().place)) and not is_taken(lies, man):
				var at := known(man, lies.id)
				_soldier = {man = man, id = lies.id, place = at[0], x = at[1], to = [], second = 0.0}
				break
		if _soldier.is_empty():
			return false
	_soldier.second = GameSpeed.seconds()
	var lies := _game.carrion.called(_soldier.id)
	if _soldier.to:
		follow(man)
		if man.tows == null or _game.squad._travel(man, _soldier.to[0], _soldier.to[1], PACE, delta):
			_soldier_stops()
		return true
	if man.place != _soldier.place or absf(man.x - _soldier.x) > KNEELS_FROM + 12.0:
		if not _game.squad._travel(man, _soldier.place, _soldier.x + KNEELS_FROM * (signf(man.x - _soldier.x) if man.place == _soldier.place and man.x != _soldier.x else 1.0), Soldier.WALKS, delta):
			return true
	if lies == null or lies.place != man.place or absf(lies.x - man.x) > 160.0 or lies.body.changes or lies.body.left <= 0.0 or is_taken(lies, man):
		forget(man, _soldier.id)
		_soldier_stops()
		return true
	if lies.body.bagged == "":
		if man.does != Soldier.Does.WORKS:
			man.start(Soldier.Does.WORKS)
			_game.squad._say("\"%s\"" % ["Bagging this one. It's in the air already.", "Somebody has to do it. Give me twenty.", "Rest easy. I've got you."].pick_random(), man)
		if not wraps(man, lies, delta):
			return true
	knows_it_lies(man, lies)
	_soldier.to = away_from(lies.place, man)
	if _soldier.to.is_empty():
		_soldier_stops()
	else:
		man.tows = lies
		_at.erase(lies.id)
	return true


func _is_free(man: Soldier) -> bool:
	var squad := _game.squad
	return man.mind != null and squad.task in [Squad.Task.CAMP, Squad.Task.CHECKPOINT] and not squad.is_wary() and not squad.is_bedtime(man) and not man.is_talking() \
		and man.needs.levels.water >= Person.EATS_BELOW and man.needs.levels.food >= Person.EATS_BELOW and man.does != Soldier.Does.SLEEPS


func _soldier_stops() -> void:
	var man: Soldier = _soldier.man if is_instance_valid(_soldier.man) else null
	_soldier = {}
	if man:
		drop(man)
		if man.does in [Soldier.Does.WORKS, Soldier.Does.CARRIES]:
			man.start(Soldier.Does.STANDS)
