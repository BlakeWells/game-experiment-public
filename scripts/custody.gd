class_name Custody
extends RefCounted
## Whom the police take along (`game.alife.custody`). Those people walk behind an officer because they want to, and they were
## told where he goes: whoever loses sight of him walks on to the checkpoint. There they stay. A convert comes along in the same
## way, and nobody can tell it from the others until it stands in the checkpoint and its face opens.
##
## It is Rescue for people without a helicopter. Whom the soldiers take over is theirs.

const BEHIND := 78.0
const EACH := 44.0
const SLACK := 40.0
## Farther behind than this they hurry, and from here they run.
const HURRIES_FROM := 170.0
const RUNS_FROM := 380.0
## So near an officer hears their steps behind him without looking.
const HEARS_STEPS := 190.0
## Seconds without any sign of them until he turns round and waits, and until he gives them up.
const MISSES := 3.0
const GIVES_UP := 26.0
## Hours until somebody who said no is asked again.
const ASKS_AGAIN := 10.0
## So many people the officers take in by themselves, and so many there is room for, if the survivor is their detective and
## brings them. Neither the officers nor those in the cells count.
const GUESTS := 5
const ROOM_FOR := 10
## How likely people come along. Whoever knows that faces lie, or knows nothing but fear, stays.
const COMES := 0.85
## Seconds that a convert stands among them in the checkpoint until its face opens.
const WAITS := Vector2(5.0, 14.0)
## The same where nobody could see it: how likely it kills one of them, for each of the first ones it reaches, and how likely
## those who are left shoot it.
const KILLS_UNSEEN := 0.5
const SHOT_UNSEEN := 0.3
const SHOT_AT_DOOR := 0.7

## {id: {by: id of the officer, at_post: seconds}}
var with := {}
var said_no := {}
## Whether somebody has the gun already that they give for a flare.
var gave_gun := false
## For the checks and the console: how often a convert came in, and what it did there.
var brought_in := 0
var _game: Game


func _init(game: Game) -> void:
	_game = game


# --- what others ask ---------------------------------------------------------------------------------------------------------

func has(one: Person) -> bool:
	return with.has(one.id_of())


## Whether they walk along right now instead of doing what they would do by themselves.
func keeps(one: Folk) -> bool:
	return has(one) and not one.is_in_fight() and not (one.mind.senses.has(Mind.IT) and not one.mind.senses.has(with[one.id_of()].by))


func escort_of(one: Person) -> Officer:
	return _game.alife.person(with[one.id_of()].by) as Officer if has(one) else null


## Everybody whom a band takes along.
func led(band: Band) -> Array:
	var all := []
	for id: String in with:
		var by := _game.alife.person(with[id].by)
		var one := _game.alife.who_is(id) as Person
		if by and one and by in band.members:
			all.append(one)
	return all


## Whether an officer could take somebody along whom he sees: a person, for all he knows.
func may_take(one: Object, by: Officer) -> bool:
	if one is Convert:
		return not one is TurnedSoldier and not by.sees_through(one) and one.is_awake() and not has(one)
	return one is Civilian and not one is Officer and not one.is_licensed() and one.is_fit() and not has(one) and not _game.alife.holding.has(one) and not _game.squad.rescue.has(one) and not _game.squad.rescue.is_infected(one) and not _is_here(one) \
		and not one.is_in_fight() and not one.is_talking() and _game.traces.now() - said_no.get(one.id_of(), -INF) > ASKS_AGAIN and (one is Outlaw or not _game.alife.is_hostile(one, by)) \
		and not _game.alife.stops.holds(one) and not one.yields.cuffed and (not is_full() or _game.alife.stops.may_stop(one, by))


## Whoever lives in the checkpoint now, or is on the way there.
func guests() -> Array:
	return _game.alife.alive().filter(func(one: Folk) -> bool: return one is Civilian and not one is Officer and one.is_out() and (_is_here(one) or has(one) and not is_held(one)))


func is_full() -> bool:
	return not has_room()


## With `for_detective` the beds count, and not what the officers would do by themselves.
func has_room(for_detective := false) -> bool:
	return guests().size() + _game.alife.holding.looked_at() < (ROOM_FOR if for_detective else GUESTS)


## They live at the base, or are on the way there because the detective said so.
func lives_here(one: Civilian) -> bool:
	return _is_here(one)


## The detective sends somebody who agreed: from now on that is their home. They walk there by themselves and have a bed, and nobody
## asks them for an ID or puts them in a cell first. False when there is no bed left, or no base.
func moves_in(one: Civilian) -> bool:
	if one == null or one is Officer or _is_here(one):
		return one != null and _is_here(one)
	if not has_room(true) or _game.alife.ascent.home() == "" or head_count() == 0:
		return false
	if _game.alife.holding.has(one):
		_game.alife.holding.lets_out(one)
	if _game.alife.partners.has(one):
		_game.alife.partners.drop(one)
	if _game.alife.company.size_of(_game.alife.band_of(one)) > 1:
		_game.alife.company.leave(one)
	one.mind.keep_out.lets_into(Building.place(_game.alife.ascent.home()))
	if one.living():
		one.living().stop()
		if one.living().is_shut_in():
			one.living().take_down_at_once()
	settle(one, false)
	_game.alife.quartermaster.came(one)
	return true


## Officers who are alive.
func head_count() -> int:
	return _game.alife.alive().filter(func(one: Folk) -> bool: return one is Officer).size()


static func _is_here(one: Civilian) -> bool:
	return one.living() != null and one.living().is_guest() and one.living().is_shared()


# --- taking somebody along -------------------------------------------------------------------------------------------------------

## An officer stands before them. False when they do not want to.
func ask(one: Person, by: Officer) -> bool:
	if one is Convert:
		return (one as Convert).goes_along_with(by)
	looks_into_eyes(one, by)
	var who := one as Civilian
	var comes: float = COMES - (0.45 if who.mind.knows_that("faces") else 0.0) - 0.2 * who.data.careful + who.mind.opinions.of(by.id_of()) / 200.0
	var asked := _game.alife.holding.asks_for_id(who, by)
	if asked and not _game.alife.holding.has_papers(who): # nobody asks them whether they want to
		if _game.alife.company.size_of(_game.alife.band_of(who)) > 1:
			_game.alife.company.leave(who)
		_comes_along(who, by)
		hold(who)
		_game.speech.exchange(asked)
		return true
	if Important.is_family(who) and Important.role(who) == "daughter": # they know whose daughter that is
		_comes_along(who, by)
		_game.speech.exchange(_game.alife.important.police_meet(who, by))
		_game.alife.social.did(by, "rescued", who)
		return true
	var ordered := brings_in(who, by)
	if not ordered and randf() >= comes:
		said_no[who.id_of()] = _game.traces.now()
		_game.speech.exchange(asked + [[by, PoliceTalk.at_home(_game, PoliceTalk.TAKES.pick_random())], [who, PoliceTalk.REFUSES.pick_random()], [by, PoliceTalk.at_home(_game, PoliceTalk.LEAVES_THEM.pick_random())]])
		return false
	_comes_along(who, by)
	if _game.alife.holding.looks_first(by) and not who.is_child():
		hold(who, true)
	_game.speech.exchange(asked + [[by, HoldingTalk.CELL_FIRST.pick_random() if is_held(who) else (PoliceTalk.BRINGS.pick_random() if ordered else PoliceTalk.at_home(_game, PoliceTalk.TAKES.pick_random()))], [who, (HoldingTalk.CELL_ANSWERS if is_held(who) else PoliceTalk.COMES_ALONG).pick_random()]])
	_game.alife.social.did(by, "rescued", who)
	return true


## On the floor of their base nobody is asked whether they want to, as long as there is room. Only whoever is with the
## survivor may still say no.
func brings_in(who: Civilian, by: Officer) -> bool:
	return not is_full() and by.living() is Duty and _game.building.floor_of(by.place) == (by.living() as Duty).post_floor() and not _game.alife.partners.has(who)


func _comes_along(who: Civilian, by: Officer) -> void:
	take(who, by)
	var living := who.living()
	if living:
		living.stop()
		if living.is_shut_in():
			living.take_down_at_once()
	_game.alife.band_of(who).want(Band.Wants.REST)


## They go into a cell. With `look` only for some hours, because the police want to see whether that face stays shut.
func hold(who: Person, look := false) -> void:
	with[who.id_of()].held = true
	with[who.id_of()].look = look


## On the way to a cell, see Holding.
func is_held(one: Person) -> bool:
	return has(one) and with[one.id_of()].get("held", false)


## Where they are led to: the checkpoint, or the cells behind it.
func arrives(who: Civilian) -> void:
	if is_held(who) and _game.alife.holding.can_hold():
		_game.alife.holding.put_in(who)
	else:
		settle(who)


## Somebody came to the checkpoint by themselves and stands in it. An officer who is there has a look at them, gives them
## something to eat and to drink, and they stay. False when they are not wanted there, or when nobody holds it any more.
func receives(one: Person) -> bool:
	if one.place != Building.place(_game.alife.ascent.home()):
		return false
	var officers := _game.alife.alive().filter(func(who: Folk) -> bool: return who is Officer and who.is_fit())
	var there := officers.filter(func(who: Officer) -> bool: return who.place == one.place and who.is_awake() and not who.is_in_fight())
	if officers.is_empty():
		return false
	there.sort_custom(func(a: Officer, b: Officer) -> bool: return absf(a.x - one.x) < absf(b.x - one.x))
	var by: Officer = there[0] if there else null
	if one is Convert:
		return by != null and (one as Convert).goes_along_with(by)
	var who := one as Civilian
	if who == null or who is Officer or _is_here(who):
		return who != null and not who is Officer
	_game.alife.quartermaster.came(who)
	if is_full():
		if by == null:
			return false
		said_no[who.id_of()] = _game.traces.now()
		_shares(who, by)
		_game.speech.exchange([[by, StopTalk.FULL.pick_random()], [who, StopTalk.FULL_ANSWERS.pick_random()], [by, StopTalk.FULL_ADVICE.pick_random()]])
		return false
	if by == null: # all of them are out, or asleep: they sit down and wait
		settle(who)
		return true
	by.mind.senses.notice(who.id_of(), who.place, who.x)
	if who.is_robber() or _game.alife.is_hostile(who, by):
		by.say(PoliceTalk.SENDS_AWAY.pick_random(), "", 0.0)
		return false
	looks_into_eyes(who, by)
	var asked := _game.alife.holding.asks_for_id(who, by)
	if asked and not _game.alife.holding.has_papers(who):
		_comes_along(who, by)
		hold(who)
		_game.speech.exchange(asked)
		return true
	if _game.alife.holding.looks_first(by):
		_comes_along(who, by)
		hold(who, true)
		_game.speech.exchange(asked + [[by, HoldingTalk.CELL_FIRST.pick_random()], [who, HoldingTalk.CELL_ANSWERS.pick_random()]])
		return true
	var gave := _shares(who, by)
	settle(who, false)
	_game.speech.exchange(asked + [[by, PoliceTalk.WELCOMES.pick_random()], [who, PoliceTalk.CAME.pick_random()], [by, (PoliceTalk.GIVES if gave else PoliceTalk.HAS_NOTHING).pick_random()]])
	return true


## A meal and a bottle out of the locker, or out of the officer's own bag if there is more than one in it.
func _shares(who: Civilian, by: Officer) -> bool:
	var gave := false
	for what: Array in [[Civilian.FOOD, "fed"], [["water"], "watered"]]:
		var id := _out_of_locker(by, what[0])
		if id == "":
			for own: String in by.pack.duplicate():
				if id == "" and own in what[0] and by.pack.count(own) > 1 and by.loses(own):
					id = own
		if id:
			who.gets(id)
			_game.alife.social.did(by, what[1], who)
			gave = gave or what[1] == "fed"
	return gave


static func _out_of_locker(by: Officer, ids: Array) -> String:
	for drawer: Stash in by.living().drawers() if by.living() else []:
		for i in drawer.items.size():
			var item: Item = drawer.items[i]
			if item and item.id in ids:
				drawer.items[i] = null
				drawer.changed()
				return item.id
	return ""


## Without an ID, still in handcuffs.
func takes_to_cell(one: Person, by: Officer) -> void:
	if one is Convert:
		take(one, by)
		hold(one)
		(one as Convert).start(Convert.Does.GOES_ALONG)
		return
	var who := one as Civilian
	if _game.alife.company.size_of(_game.alife.band_of(who)) > 1:
		_game.alife.company.leave(who)
	_comes_along(who, by)
	hold(who)


func take(one: Person, by: Officer) -> void:
	with[one.id_of()] = {by = by.id_of(), at_post = 0.0}
	one.mind.senses.be_told(by.id_of(), by.place, by.x)
	by.mind.senses.be_told(one.id_of(), one.place, one.x)


func drop(one: Person) -> void:
	if one.yields.cuffed: # nobody has the key any more
		one.memory.was_cuffed = _game.traces.now()
	with.erase(one.id_of())


func drop_all(band: Band) -> void:
	for one: Person in led(band):
		drop(one)


## Who was taught how to tell them apart holds a lamp to every face before they take anybody along, with the guns up. True
## when that was no person.
func looks_into_eyes(one: Person, by: Officer) -> bool:
	if not by.looks_into_eyes():
		return false
	by.say(PoliceTalk.EYES.pick_random(), "", 0.0)
	if not one is Convert or randf() >= Officer.SEES_IN_LIGHT:
		return false
	for other: Officer in _game.alife.band_of(by).fit():
		other.mind.remember_face(one.id_of(), other == by)
		if other.place == one.place and other.has_gun():
			other.start(Soldier.Does.AIMS)
	is_doubted(one, by)
	return true


## An officer believes that one of them is no person. It has nothing to lose any more.
func is_doubted(one: Convert, by: Officer) -> void:
	by.say(PoliceTalk.DOUBTS.pick_random(), "", 0.0)
	by.mind.remember_face(one.id_of())
	drop(one)
	one.open_up(by)


# --- every frame ------------------------------------------------------------------------------------------------------------------

func run(_delta: float) -> void:
	for id: String in with.keys():
		var one := _game.alife.who_is(id) as Person
		var by := _game.alife.person(with[id].by)
		if one == null or not one.is_out() or by == null or not by.is_fit() or one is Convert and one.is_open() or one is Folk and _game.squad.rescue.has(one):
			with.erase(id)
			continue
		if one.place == by.place and absf(one.x - by.x) < HEARS_STEPS and Walking.shut_between(_game, one.place, one.x, by.x) == null:
			by.mind.senses.notice(id, one.place, one.x)


## In place of what they would do by themselves, see Band.run.
func live(one: Folk, delta: float) -> void:
	var by := escort_of(one)
	if by == null:
		return
	if one.does == Soldier.Does.SLEEPS:
		one.start(Soldier.Does.STANDS)
	one.kneels = by.is_in_fight()
	if by.is_in_fight():
		if one.does != Soldier.Does.LISTENS:
			one.start(Soldier.Does.LISTENS)
		return
	if is_held(one) and _game.alife.holding.can_hold():
		if one.place == Holding.cells() and _game.alife.holding.walks_in(one, by, delta):
			return
	elif one.place == Building.place(_game.alife.ascent.home()):
		settle(one)
		return
	var to := follows(one, by, delta)
	if to.is_empty():
		if one.does != Soldier.Does.STANDS:
			one.start(Soldier.Does.STANDS)
			one.facing = signf(by.x - one.x) if by.x != one.x else one.facing
		return
	if _game.alife.band_of(one).travel(one, to[0], to[1], to[2], delta) and one.place != to[0]:
		_game.alife.following.cannot_get_there(one)


## Where somebody goes who walks behind an officer: [place, x, how fast], or [] while they stand near enough. Out of sight
## they go after him through the door they saw him take, see Following. Only then do they walk on to the checkpoint.
func follows(one: Person, by: Officer, delta: float) -> Array:
	if not _game.alife.following.keeps_up(one, by):
		var to := _game.alife.following.search(one, by, delta)
		if to:
			return [to[0], to[1], Person.HURRIES]
		var post := Building.place(_game.alife.ascent.home())
		return [post, _game.building.width(post) * 0.5, Person.HURRIES]
	var gap := absf(by.x - one.x)
	var wants := BEHIND + EACH * maxi(0, with.keys().find(one.id_of()))
	if gap <= wants + (4.0 if one._way > 0.0 and one is Folk and one.does == Soldier.Does.WALKS else SLACK):
		return []
	return [by.place, by.x - signf(by.x - one.x) * wants, Person.RUNS if gap > RUNS_FROM else (Person.HURRIES if gap > HURRIES_FROM else Person.WALKS)]


## He waits for those who are behind, and after a while he goes on without them.
func waits_for(band: Band) -> bool:
	var first := band.leader()
	for one: Person in led(band):
		var gone: float = first.mind.senses.since(one.id_of())
		if first.mind.senses.has(one.id_of()):
			continue
		if gone > GIVES_UP:
			first.say(PoliceTalk.LOST_THEM.pick_random(), "lost", 0.1)
			drop(one)
		elif gone > MISSES:
			var known := first.mind.senses.last_known(one.id_of())
			if known and known.place == first.place and absf(known.x - first.x) > 4.0:
				first.facing = signf(known.x - first.x)
			elif fmod(gone, 2.4) < 0.05:
				first.facing = -first.facing
			return true
	return false


## They live there from now on, and eat what the officers bring.
func settle(one: Folk, says := true) -> void:
	drop(one)
	one.yields.uncuff()
	var band := _game.alife.band_of(one)
	if band == null or band.living == null:
		return
	band.home = _game.alife.ascent.home()
	band.living.also.clear()
	band.living.live_so("shelters")
	one.start(Soldier.Does.STANDS)
	if says:
		one.say(PoliceTalk.SETTLES.pick_random(), "", 0.0)
	band.want(Band.Wants.REST, [Building.place(band.home), 0.0])
	band._until = 60.0


## Out of the cell and out of the base. They live on as before.
func sends_home(one: Folk) -> void:
	drop(one)
	one.yields.uncuff()
	said_no[one.id_of()] = _game.traces.now()
	one.start(Soldier.Does.STANDS)
	_game.alife.band_of(one).want(Band.Wants.REST)


## All of them are there. What stands among them is another thing.
func is_done(band: Band) -> bool:
	return led(band).is_empty()


# --- where nobody could see it ----------------------------------------------------------------------------------------------------

## It stands in the checkpoint and is about to open. Nobody there thought of that.
func has_come_in(one: Convert) -> void:
	brought_in += 1
	drop(one)
	for who: Folk in _game.alife.alive():
		if who is Officer and who.place == one.place:
			who.freezes()


## They fetched one of its own while the survivor slept.
func comes_in_unseen(one: Convert, band: Band) -> void:
	var post := Building.place(_game.alife.ascent.home())
	if post == Building.place("") or post == _game.shown_place():
		return
	var first := band.leader() as Officer
	if first and first.looks_into_eyes() and randf() < Officer.SEES_IN_LIGHT: # it did not get as far as the door
		for who: Folk in band.members:
			who.mind.remember_face(one.id_of())
		if randf() < SHOT_AT_DOOR:
			_game.event_log.hurt(one, "shot", first)
			one.die()
		return
	if first and _game.alife.holding.looks_first(first):
		_game.alife.holding.put_in(one, -1, true)
		return
	brought_in += 1
	_game.place_called(post)
	one.enter(post, _game.building.width(post) * randf_range(0.3, 0.7))
	var there: Array = _game.alife.alive().filter(func(who: Folk) -> bool: return who.place == post or who in band.members)
	for who: Folk in there:
		who.enter(post, _game.building.width(post) * randf_range(0.2, 0.8))
	there.shuffle()
	while there and one.is_out():
		if randf() < KILLS_UNSEEN * (1.0 - Officer.ON_GUARD * (first.insight() if first else 0.0)):
			_game.alife.lose(there.pop_back(), one)
		if randf() < SHOT_UNSEEN * there.filter(func(who: Folk) -> bool: return who.can_shoot()).size():
			_game.event_log.hurt(one, "shot", there.filter(func(who: Folk) -> bool: return who.can_shoot())[0])
			one.die()
		elif randf() < 0.35: # the others ran
			break
	for who: Folk in there:
		who.mind.learn("faces", 1.0)
		who.mind.remember_face(one.id_of())
		who.mind.be_scared(post, 0.5)


# --- keeping it ---------------------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	var kept := {}
	for id: String in with:
		if not id.begins_with("convert:"): # those begin anew, see Converts.from_save
			kept[id] = with[id].duplicate()
	return {with = kept, said_no = said_no.duplicate(), gave_gun = gave_gun, brought_in = brought_in}


func from_save(kept: Dictionary) -> void:
	with = kept.get("with", {}).duplicate(true)
	said_no = kept.get("said_no", {}).duplicate()
	gave_gun = kept.get("gave_gun", false)
	brought_in = kept.get("brought_in", 0)
