class_name Arrests
extends RefCounted
## What a survivor from the police has done with somebody who gave up, by an officer who is with them (`game.alife.arrests`): put
## handcuffs on them, search them and say what they carry, take the handcuffs off again, and bring them to a cell. It is yelled
## from OrdersMenu, and the officer does it as he would by himself: the scenes at the body are those of Stops, with `order` in them, and
## the way to the cell is an order like any other, see Orders ("cell"). Words are in ArrestTalk.
##
## Whoever is in handcuffs because of that stays on their knees as long as one of us is near. Once they are left alone they
## get up, and it goes on as with everybody in handcuffs, see Stops.
##
## After the cell he asks what to do next, over the radio when he is not near. It can be answered with the middle mouse button or on the radio
## itself. When no answer comes he returns to where he was sent off. A convert is treated like a person, until it has enough of it.

## An officer and whoever he is told to deal with may be so far apart, and I from him.
const NEAR := 900.0
const HEARS := 700.0
## Seconds that somebody in handcuffs stays there while none of us is near.
const LEFT_AFTER := 45.0
## Seconds over their pockets.
const SEARCHES_FOR := 3.4
## Seconds until he asks once more, and until he comes back without an answer.
const ASKS_AGAIN := 25.0
const NO_ANSWER := 60.0
## Seconds until he says yes to it.
const REPLIES_IN := 0.7
## How likely a stranger goes to the police when I say so, and for how many hours a convert walks there.
const COMES := 0.6
const SENT_FOR := 12.0

## In handcuffs because I said so: {id: seconds without anybody near}.
var with := {}
## An officer who waits for an answer: {by, at, again, how}, or {}.
var asks := {}
## Officers who are done at the body and step back from it: {id: [x of the body, seconds]}.
var _aside := {}
## [id of the officer, line, seconds], or [].
var _replies := []
var _wait := 0.0
var _game: Game


func _init(game: Game) -> void:
	_game = game


# --- what others ask ---------------------------------------------------------------------------------------------------------

func has(one: Object) -> bool:
	return not with.is_empty() and with.has(Alife.id_of(one))


## They are down, have their hands up, or are in handcuffs because of me.
func is_ours(one: Object) -> bool:
	return one is Person and (has(one) or _game.alife.shouts.has_given_up(one))


## Whoever of the officers here could do it: those who follow me first, and then the nearest. Null when nobody can.
func helper_for(one: Object) -> Officer:
	var here := _game.level.scene_file_path
	var x := Alife.x_of(one)
	var all := _game.alife.alive().filter(func(by: Folk) -> bool:
		return by is Officer and by.place == here and by.is_fit() and by.is_awake() and not by.is_in_fight() and not by.is_my_superior() and absf(by.x - x) < NEAR and absf(by.x - _game.survivor.world_x) < HEARS \
			and (_game.alife.partners.has(by) or _game.alife.orders.takes_orders(by)) and not _game.alife.stops.holds(by) and not by.is_with_somebody() and not _brings_somebody(by))
	all.sort_custom(func(a: Officer, b: Officer) -> bool:
		var own := _game.alife.partners.has(a)
		return own if own != _game.alife.partners.has(b) else absf(a.x - x) < absf(b.x - x))
	return all[0] if all else null


func _brings_somebody(by: Officer) -> bool:
	return _game.alife.orders.order_of(by).get("what", "") == "cell"


## Why that cannot be done now, short enough for the menu, or "".
func trouble(what: String, one: Object) -> String:
	if _game.alife.stops.holds(one):
		return "wait"
	var cuffed: bool = one is Person and one.yields.cuffed
	match what:
		"detain":
			if cuffed:
				return "already in cuffs"
		"search", "cell":
			if what == "cell" and not _game.alife.holding.can_hold():
				return "no cell left"
		"uncuff":
			if not cuffed:
				return "no handcuffs on"
	if not cuffed and not is_ours(one):
		return "has not surrendered"
	return "" if helper_for(one) else "no officer with me"


# --- giving the order ------------------------------------------------------------------------------------------------------

func words_for_yell(what: String, one: Object) -> String:
	var by := helper_for(one)
	var her := OrdersMenu.is_woman(one)
	return ArrestTalk.YELLS[what].pick_random().format({name = by.surname() if by else "Officer", them = "her" if her else "him", their = "her" if her else "his"})


## I have yelled it.
func tells(what: String, one: Person) -> void:
	if what == "base":
		one.look_at_survivor()
		one.say(sends_to_base(one)[0], "", 0.0)
		return
	var by := helper_for(one)
	if by == null or trouble(what, one) != "":
		return
	by.mind.senses.notice(one.id_of(), one.place, one.x)
	_game.speech.breaks_off(by)
	_replies = [by.id_of(), ArrestTalk.DOES[what].pick_random(), REPLIES_IN]
	if what == "cell" and one.yields.cuffed:
		_sets_off(by, one)
	else:
		_begins(by, one, what)


func _begins(by: Officer, one: Person, what: String) -> void:
	var stops := _game.alife.stops
	_game.alife.social.interrupt(by)
	_game.alife.gunpoint.is_over_for(one)
	stops.scenes[by.id_of()] = {who = one.id_of(), step = {"detain": Stops.Step.CUFFS, "cell": Stops.Step.CUFFS, "search": Stops.Step.SEARCHES, "uncuff": Stops.Step.FREES}[what],
		at = 0.0, robs = false, order = what, said = true, was_cuffed = one.yields.cuffed}
	if not one.yields.is_down():
		one.yields.go(Surrender.Pose.KNEELS)


## From Stops: he is done at the body.
func is_done(by: Officer, one: Person, scene: Dictionary) -> void:
	if scene.order != "cell":
		_aside[by.id_of()] = [one.x, 0.0]
	match scene.order:
		"detain":
			_keeps(one)
			_answers(one, ArrestTalk.CUFFED)
		"cell":
			_keeps(one)
			_sets_off(by, one)
		"search":
			_tells_what(by, one)
			if one is Convert and one.is_open():
				return
			if one.yields.cuffed:
				_keeps(one)
			else:
				_game.alife.shouts.goes_down(one)
		"uncuff":
			with.erase(one.id_of())
			_game.alife.shouts.stands_up(one)
			_answers(one, StopTalk.FREE)


## From Stops: something came between. Whoever had handcuffs on before that keeps them.
func breaks_off(one: Person, scene: Dictionary) -> void:
	if one.yields.cuffed:
		_keeps(one)
	elif scene.order != "uncuff":
		one.yields.go(Surrender.Pose.STANDS)


func _keeps(one: Person) -> void:
	with[one.id_of()] = 0.0
	one.memory.was_cuffed = _game.traces.now()
	one.yields.go(Surrender.Pose.KNEELS)


func _answers(one: Person, lines: Array) -> void:
	_game.speech.say(lines.pick_random(), one)


# --- searching -----------------------------------------------------------------------------------------------------------------

## What he found, and the name on the ID. Weapons he puts on the floor, where I can take them.
func _tells_what(by: Officer, one: Person) -> void:
	if one is Convert: # it has no pockets to speak of, and does not like to be touched
		by.say(ArrestTalk.COLD.pick_random(), "", 0.0)
		one.open_up(by)
		return
	var who := one as Civilian
	var lines := []
	var weapon := SurrenderTalk.weapon_of(who)
	var rest: Array = who.pack.filter(func(id: String) -> bool: return not id in Civilian.BLADES)
	if weapon:
		who.throws_weapons()
		lines.append([by, ArrestTalk.WEAPON.pick_random().format({weapon = weapon})])
	lines.append([by, (ArrestTalk.CARRIES if rest else ArrestTalk.CARRIES_NOTHING).pick_random().format({things = ArrestTalk.things(rest)})])
	lines.append([by, _reads_id(who)])
	who.memory.searched_by = by.id_of()
	for each: Person in [by, one]: # whatever they were talking about can wait
		_game.speech.breaks_off(each)
	_game.speech.exchange(lines)


func _reads_id(who: Civilian) -> String:
	if not _game.alife.holding.has_papers(who):
		return ArrestTalk.NO_ID.pick_random()
	who.memory.showed_id = true
	Names.learn(_game, who.called)
	var room: String = who.living().old_home if who.living() and who.living().old_home else _game.alife.band_of(who).home
	var flat := Building.is_apartment(room) and Building.ROOMS.has(room)
	return (ArrestTalk.ID_FLAT if flat else ArrestTalk.ID).pick_random().format({name = who.called, flat = Building.ROOMS[room][0] if flat else ""})


# --- to a cell -------------------------------------------------------------------------------------------------------------------

func _sets_off(by: Officer, one: Person) -> void:
	var orders := _game.alife.orders
	var holding := _game.alife.holding
	var cell := holding.free_cell()
	var follows := _game.alife.partners.has(by)
	if not _game.alife.band_of(by).is_way_to(Holding.cells(), holding.before(cell)):
		by.say(ArrestTalk.NO_WAY.pick_random(), "", 0.0)
		_keeps(one)
		return
	orders._joins(by)
	with.erase(one.id_of())
	one.yields.go(Surrender.Pose.STANDS)
	_game.alife.custody.takes_to_cell(one, by)
	var order := orders._new_order("cell", Holding.cells(), holding.before(cell))
	order.who = one.id_of()
	order.cell = cell
	order.follows = follows
	_game.alife.partners.with[by.id_of()].order = order
	_answers(one, ArrestTalk.TO_CELL)


## From Orders: he has brought them there, or lost them on the way.
func is_back_from_cell(by: Civilian, order: Dictionary) -> void:
	var who := _game.alife.who_is(order.who) as Person
	var how := "cell" if who and _game.alife.holding.has(who) else "lost"
	if not order.follows: # he has work of his own, and goes back to it
		_game.alife.partners.drop(by)
		_says(by, ArrestTalk.IS_IN[how].pick_random())
		return
	var stays := _game.alife.orders._new_order("stay", by.place, by.x)
	stays.back = order.back
	_game.alife.partners.with[by.id_of()].order = stays
	asks = {by = by.id_of(), at = 0.0, again = false, how = how, back = order.back}
	_says(by, "%s %s" % [ArrestTalk.IS_IN[how].pick_random(), ArrestTalk.WHAT_NEXT.pick_random()])


## Over the radio, and aloud for whoever stands beside him.
func _says(by: Civilian, line: String) -> void:
	_game.sightings.send(by, line, Speech.LOW, false)


func who_asks() -> Officer:
	return _game.alife.person(asks.by) as Officer if asks else null


## Whether he would hear an answer: beside me, or by radio.
func can_answer() -> bool:
	var by := who_asks()
	if by == null or not by.is_awake():
		return false
	return _is_beside(by) or _game.handsets.one_for(Handsets.POLICE) != null and _game.handsets.reaches(_game.level.scene_file_path, by.place)


func _is_beside(by: Officer) -> bool:
	return by.place == _game.level.scene_file_path and absf(by.x - _game.survivor.world_x) < Orders.BESIDE * 1.5


## Said to him. `aloud` is false when RadioPanel shows it already. Returns what he says to it.
func answer(comes: bool, aloud := true) -> String:
	var by := who_asks()
	if by == null:
		return ""
	var beside := _is_beside(by)
	var line := words_for(comes)
	asks = {}
	if aloud:
		_game.speech.say_mine(line)
		_game.be_heard(_game.survivor.position, Handsets.TALKS)
		if not beside:
			_game.handsets.keep(Handsets.POLICE, line, true)
			_game.mimic.calls.radio.overhears_survivor(Handsets.POLICE, comes)
	if comes:
		_comes(by, [_game.level.scene_file_path, _game.survivor.world_x])
	else:
		_game.alife.partners.drop(by)
	var says: String = (ArrestTalk.REGROUPS if comes else ArrestTalk.OWN_WORK).pick_random()
	if not aloud:
		pass
	elif beside:
		by.say(says, "", 0.0)
	else:
		_game.handsets.reply(Handsets.POLICE, by, says)
	return says


## What I say. By radio he has to be told where I am.
func words_for(comes: bool) -> String:
	if not comes:
		return ArrestTalk.OWN
	return ArrestTalk.WITH_ME if who_asks() and _is_beside(who_asks()) else ArrestTalk.COME.format({here = BoardTalk.where(_game, _game.level.scene_file_path)})


func _comes(by: Officer, back: Array) -> void:
	var order := _game.alife.orders._new_order("return", by.place, by.x)
	order.back = back
	order.silent = true
	_game.alife.partners.with[by.id_of()].order = order
	_game.alife.partners.with[by.id_of()].waits = 0.0


# --- to the police by themselves ----------------------------------------------------------------------------------------------

## Somebody is told that they can rest with the police. What they say, and whether the talk is over.
func sends_to_base(one: Person) -> Array:
	if not _game.alife.holding.can_hold():
		return [ArrestTalk.NOBODY_THERE.pick_random()]
	if one is Convert:
		one.memory.to_police = _game.traces.now() + SENT_FOR
		one.start(Convert.Does.GOES_ALONG)
		return [ArrestTalk.GOES_THERE.pick_random(), true]
	var who := one as Civilian
	var life := who.living()
	var room := _game.alife.ascent.home()
	var custody := _game.alife.custody
	if not custody.has_room(true):
		return [ArrestTalk.NO_BED.pick_random()]
	if not life.band.is_way_to(Building.place(room), _middle(room)):
		return [ArrestTalk.CANNOT_GET_THERE.pick_random()]
	var likely := COMES + (0.25 if life.band.home == "" else 0.0) + who.mind.sure_of(Mind.IT) * 0.3 + (0.2 if life.meals() == 0 else 0.0) - (0.2 if who.mind.knows_that("faces") else 0.0)
	if not _game.alife.partners.has(who) and not _game.requests._agrees(who, "police", likely):
		return [ArrestTalk.STAYS_AWAY.pick_random()]
	who.memory.erase("told_inside")
	who.memory.sent_to_police = true # the Lieutenant may have asked for somebody, see Quartermaster.came
	if not custody.moves_in(who):
		return [ArrestTalk.NOBODY_THERE.pick_random()]
	return [ArrestTalk.GOES_THERE.pick_random(), true]


## What only looks like a person is on its way there. People live there from the moment they say yes, see Custody.moves_in.
func is_sent(one: Person) -> bool:
	return one.memory.get("to_police", -INF) > _game.traces.now()


## Whoever can be told so.
func can_send(one: Person) -> bool:
	return _game.alife.holding.is_colleague() and Requests.can_ask(one) and not one is Outlaw and not one is NightGuard and not _game.alife.holding.has(one) and not _game.alife.custody.has(one) and not (one is Civilian and Custody._is_here(one)) and not one.yields.cuffed


func _middle(room: String) -> float:
	return _game.building.width(Building.place(room)) * 0.5


# --- every frame ------------------------------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	if _replies:
		_replies[2] -= delta
		if _replies[2] <= 0.0:
			var by := _game.alife.person(_replies[0])
			if by and by.is_awake():
				by.say(_replies[1], "", 0.0)
			_replies = []
	_mind_question(delta)
	if with.is_empty():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	for id: String in with.keys():
		var one := _game.alife.who_is(id) as Person
		if one == null or not one.is_out() or not one.yields.cuffed or _game.alife.custody.has(one) or _game.alife.holding.has(one) or one is Convert and one.is_open():
			with.erase(id)
			continue
		if _game.alife.stops.holds(one):
			continue
		with[id] = 0.0 if _is_watched(one) else with[id] + 0.5
		if with[id] > LEFT_AFTER: # nobody cares any more
			with.erase(id)
			one.memory.was_cuffed = _game.traces.now()
			one.yields.go(Surrender.Pose.STANDS)


func _is_watched(one: Person) -> bool:
	if one.place == _game.level.scene_file_path:
		return true
	return _game.alife.alive().any(func(by: Folk) -> bool: return by is Officer and by.place == one.place and by.is_fit())


func _mind_question(delta: float) -> void:
	if asks.is_empty():
		return
	var by := who_asks()
	if by == null or not by.is_fit() or not _game.alife.partners.has(by) or _game.alife.orders.is_at_work(by): # dead, or told something else meanwhile
		asks = {}
		return
	if by.is_in_fight() or by.is_talking():
		return
	asks.at += delta
	if asks.at > ASKS_AGAIN and not asks.again:
		asks.again = true
		_says(by, ArrestTalk.ASKS_AGAIN.pick_random())
	elif asks.at > NO_ANSWER:
		var back: Array = asks.back
		asks = {}
		_says(by, ArrestTalk.NO_ANSWER.pick_random())
		_comes(by, back)


## On their knees, and still. False when they do as they like.
func works(one: Person, delta: float) -> bool:
	if _aside and one is Officer and _aside.has(one.id_of()):
		return _steps_back(one as Officer, delta)
	if not has(one):
		return false
	one.stand_still()
	if one is Folk:
		if one.is_in_fight() or _game.alife.band_of(one).wants in [Band.Wants.FLEE, Band.Wants.HIDE]:
			one.yields.go(Surrender.Pose.STANDS)
			return false
		one.kneels = false
		if one.does != Soldier.Does.STANDS:
			one.start(Soldier.Does.STANDS)
	if one.yields.pose != Surrender.Pose.KNEELS and not one.is_talking():
		one.yields.go(Surrender.Pose.KNEELS)
	return true


## Off to the side where he stood, so that I can see who that is.
func _steps_back(by: Officer, delta: float) -> bool:
	var about: Array = _aside[by.id_of()]
	about[1] += delta
	var side := signf(by.x - about[0]) if by.x != about[0] else 1.0
	if about[1] > 3.0 or absf(by.x - about[0]) >= Stops.APART - 4.0:
		_aside.erase(by.id_of())
		by.stand_still()
		by.facing = -side
		return false
	by.go(clampf(about[0] + side * Stops.APART, 40.0, _game.building.width(by.place) - 40.0), Person.WALKS, delta)
	return true


# --- keeping it ---------------------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {with = with.keys().filter(func(id: String) -> bool: return not id.begins_with("convert:")), asks = asks.duplicate(true)}


func from_save(kept: Dictionary) -> void:
	with.clear()
	for id: String in kept.get("with", []):
		with[id] = 0.0
	asks = kept.get("asks", {}).duplicate(true)
