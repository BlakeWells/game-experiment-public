class_name Holding
extends RefCounted
## Whom the police lock up (`game.alife.holding`). They ask everybody for an ID, once. Whoever has none does not live here, for
## all they know, and sits in one of the cells behind their office (Building.NYPD) until they are sure. After so many hours
## without a face that opens it is a person, and they are let out. The survivor is asked as well, see HoldingTalk, and what they
## could do harm with lies in the evidence locker meanwhile.
##
## Residents walk there behind an officer, see Custody. When no officer is left, whoever sits there gets out by themselves.

const ME := "player"
const BADGE := "police_badge"
const HOURS := 24.0
const HOURS_ME := 12.0
## Those on a wanted list.
const HOURS_WANTED := 48.0
## Whoever knows that a face can lie lets nobody in any more before they sat in a cell for so long, ID or not. False switches that off.
static var looks_at_everybody := true
const HOURS_LOOK := 4.0
## Seconds that they look through the bars when nothing moves any more.
const LOOKS_FOR := 12.0
## How near to the bars somebody gets.
const FROM_BARS := 26.0
## Hours without an officer until somebody has the door open.
const LEFT_ALONE := 5.0
## Hours between two meals.
const MEALS := 24.0 / Person.A_DAY
## Seconds to get it out of the storage, seconds after which they give up on the way there, and with how much health somebody gets a
## bandage with it.
const PICKS_UP := 2.5
const FETCHES_FOR := 60.0
const HURT := 0.75
## How near they come before they ask, how near they have to be to take hold of somebody, and seconds until they say it again.
const ASKS_FROM := 330.0
const TALKS_FROM := 96.0
const HOLDS_FROM := 120.0
const AGAIN := 7.0
## Hours that somebody has to come back with the ID that they left at home.
const GRACE := 3.0
## What goes into the evidence locker.
const TAKES := ["lockpick", "card_breaker", "fire_axe", "crowbar", "flare", "flashbang", "kitchen_knife", "shiv", "scalpel", "grinder", "welder", "bolt_cutters", "toolbox", "field_kit"]
const FADES := 0.8

## {id: {cell, since, until, fed, escaped, look}}, in hours. `look`: they have an ID, but their face has to stay shut for a while.
var inside := {}
## They have seen an ID of the survivor, or let them go.
var knows_me := false
## Who wants me in a cell and waits for my answer, and until when a no is good for.
var _wants_in := ""
var let_go_until := -INF
## Until when they wait for an ID that is still at home. -1 before anybody asked.
var grace := -1.0
var _asks := ""
var _asked := 0
var _since := 0.0
var _wait := 0.0
var _alone := 0.0
var _last := -1.0
var _is_taking := false
## Who takes me along as soon as nobody talks any more.
var _refused := ""
## An officer who walks to a cell: {by, who, what}, "meal" or "out". {} when nobody has to. A meal comes out of the storage first:
## `has` is what they carry then.
var _errand := {}
## Officers who heard something throw itself at the bars: {id: [cell, seconds that they stood there]}.
var _alarmed := {}
## A cell that stands open for the next one.
var _open_for := -1
var _game: Game


func _init(game: Game) -> void:
	_game = game


# --- what others ask -----------------------------------------------------------------------------------------------------------

func has(one: Object) -> bool:
	return inside.has(Alife.id_of(one))


## Cells there are only behind the checkpoint of floor 20, and only as long as they live there.
func can_hold() -> bool:
	return Police.post() != "" and _game.alife.ascent.home() == Police.post() and Flats.exists(cells())


static func cells() -> String:
	return Building.place(Building.NYPD.cells.room)


func door_of(cell: int) -> CellDoor:
	return _game.place_called(cells()).get_node_or_null("Cell%d" % (cell + 1)) as CellDoor


## The one with the fewest in it.
func free_cell() -> int:
	var all: Array = Building.NYPD.cells.at
	var full := func(cell: int) -> int: return inside.values().filter(func(one: Dictionary) -> bool: return one.cell == cell).size()
	return range(all.size()).reduce(func(best: int, cell: int) -> int: return cell if full.call(cell) < full.call(best) else best)


func officers() -> Array:
	return _game.alife.alive().filter(func(one: Folk) -> bool: return one is Officer and one.is_fit())


## Somebody of them who is at home and awake. The Lieutenant, if she is: whoever sits there gets their food from her.
func warden() -> Officer:
	var home := _game.alife.ascent.home()
	var all := officers().filter(func(one: Officer) -> bool: return one.is_awake() and Building.home_of(Building.short(one.place)) == home and not one.is_in_fight() and not one.is_talking())
	var first := _game.alife.quartermaster.head()
	return first if first in all else all[0] if all else null


# --- locking up, and letting go ---------------------------------------------------------------------------------------------------

## Whether this officer wants to see first whether a face stays shut. Nobody told them that? Then they open their door to it.
func looks_first(by: Officer) -> bool:
	return looks_at_everybody and can_hold() and by.mind.knows_that("faces")


## How many sit there only for that. There is room kept for them.
func looked_at() -> int:
	return inside.values().filter(func(about: Dictionary) -> bool: return about.get("look", false)).size()


func is_behind_bars(one: Person) -> bool:
	var about: Dictionary = inside.get(one.id_of(), {})
	if about.is_empty() or about.escaped or one.place != cells():
		return false
	var door := door_of(about.cell)
	return door != null and Walking.is_shut(door)


## As far as somebody gets on their way there.
func up_to(one: Person, to: float) -> float:
	if not is_behind_bars(one):
		return to
	var door := door_of(inside[one.id_of()].cell)
	return minf(to, door.position.x - FROM_BARS) if door.number == 1 else maxf(to, door.position.x + door.wall_width + FROM_BARS)


## The bars give way.
func breaks_out(one: Person) -> void:
	var cell: int = inside[one.id_of()].cell
	inside.erase(one.id_of())
	door_of(cell).break_open()


## Somebody who stands in the cell, or who was brought there while nobody looked. `look`: only for some hours.
func put_in(one: Person, cell := -1, look := false) -> void:
	look = look or _game.alife.custody.with.get(one.id_of(), {}).get("look", false)
	if cell < 0:
		cell = free_cell()
		one.enter(cells(), Building.NYPD.cells.at[cell] + _beside(cell))
	_game.alife.custody.drop(one)
	inside[one.id_of()] = {cell = cell, since = _now(), until = _now() + (HOURS_LOOK if look else HOURS), fed = _now(), escaped = false, look = look}
	_open_for = -1
	one.yields.uncuff()
	_shut(cell)
	_game.speech.say(HoldingTalk.LOCKED.pick_random(), one)
	if one is Convert: # nobody knows that
		return
	var band := _game.alife.band_of(one)
	band.living.stop()
	band.want(Band.Wants.REST)
	one.start(Soldier.Does.STANDS)


## So that several do not stand in one another.
func _beside(cell: int) -> float:
	return (_in(cell) % 3 - 1) * 46.0


func _in(cell: int) -> int:
	return inside.values().filter(func(one: Dictionary) -> bool: return one.cell == cell and not one.escaped).size()


## Where an officer stands who brings somebody.
func before(cell: int) -> float:
	var door := door_of(cell)
	return door.middle() + (1.0 if door.number == 1 else -1.0) * 78.0


func opens_for_next(cell: int) -> void:
	_open_for = cell
	door_of(cell).open_up()


## Somebody who is brought goes on past the officer into the cell. False as long as it is not open yet.
func walks_in(one: Person, by: Officer, delta: float) -> bool:
	if _open_for < 0 or by.place != one.place:
		return false
	var to: float = Building.NYPD.cells.at[_open_for] + _beside(_open_for)
	if absf(one.x - to) < 6.0:
		put_in(one, _open_for)
	else:
		one.walk_to(to, Person.WALKS, delta)
	return true


## What they do in there: eat what they are given, sleep, and keep still when it comes.
func live(one: Folk) -> void:
	var levels := one.needs.levels
	one.kneels = one.mind.senses.has(Mind.IT)
	if one.kneels:
		one.start(Soldier.Does.LISTENS)
	elif one.does in [Soldier.Does.EATS, Soldier.Does.DRINKS]:
		return
	elif levels.food < Person.EATS_BELOW and one.kit.rations > 0:
		one.start(Soldier.Does.EATS)
	elif levels.water < Person.EATS_BELOW and one.kit.water > 0:
		one.start(Soldier.Does.DRINKS)
	elif Person.is_in(one.schedule[0], _game.clock.hour):
		one.start(Soldier.Does.SLEEPS)
	elif one.does != Soldier.Does.STANDS:
		one.start(Soldier.Does.STANDS)


func hours_left(one: Object) -> float:
	return maxf(0.0, inside[Alife.id_of(one)].until - _now())


# --- who lives here ---------------------------------------------------------------------------------------------------------------

## Three out of four can show one. What only looks like one of them has the same luck, always the same for one name.
func has_papers(one: Person) -> bool:
	return Residents.has_id(one.data) or one.data.get("important", "") != "" if one is Civilian else Residents.has_id({name = one.called})


## What is said about it, for Speech.exchange: [] when they know them already, or have nowhere to lock anybody up.
func asks_for_id(one: Person, by: Officer) -> Array:
	if not can_hold() or one.memory.get("showed_id", false) or Important.is_family(one):
		return []
	var has_one := has_papers(one)
	one.memory.showed_id = has_one
	var said := [[by, HoldingTalk.ASKS.pick_random()], [one, (HoldingTalk.HAS_ONE if has_one else HoldingTalk.HAS_NONE).pick_random() % one.called]]
	return said if has_one else said + [[by, HoldingTalk.NO_ID.pick_random()]]


# --- doors ------------------------------------------------------------------------------------------------------------------------

func _shut(cell: int) -> void:
	var door := door_of(cell)
	if door:
		door.lock_up()


func _open(cell: int) -> void:
	var door := door_of(cell)
	if door and _in(cell) == 0:
		door.open_up()


## An officer opens, or nobody does and they got out alone.
func lets_out(one: Object, by: Officer = null) -> void:
	var id := Alife.id_of(one)
	if not inside.has(id):
		return
	var about: Dictionary = inside[id]
	inside.erase(id)
	_open(about.cell)
	if one is Survivor:
		_lets_me_out(by)
		return
	if one is Convert:
		if by: # it held out, and now it is one of them
			one.memory.showed_id = true
			_game.alife.custody.take(one, by)
			one.start(Convert.Does.GOES_ALONG)
			_game.speech.exchange([[by, (HoldingTalk.LETS_OUT_SOON if about.get("look", false) else HoldingTalk.LETS_OUT).pick_random()], [one, HoldingTalk.IS_OUT.pick_random()]])
		return
	one.kneels = false
	if by: # a day in there, and still a person: there is room for that
		one.memory.showed_id = true
		if one.faction == Living.ROBBERS: # nobody wants them there
			_game.alife.custody.sends_home(one)
			by.say(HoldingTalk.SENDS_ROBBER_HOME.pick_random(), "", 0.0)
			return
		_game.alife.custody.settle(one, false)
		_game.speech.exchange([[by, (HoldingTalk.LETS_OUT_SOON if about.get("look", false) else HoldingTalk.LETS_OUT).pick_random()], [one, HoldingTalk.IS_OUT.pick_random()]])


# --- the survivor -----------------------------------------------------------------------------------------------------------------

func wants_my_papers() -> bool:
	return not knows_me and can_hold() and not has(_game.survivor) and not is_colleague()


## A survivor from the police is their detective, and every one of them knows that face, with a badge or without.
func is_colleague() -> bool:
	return Careers.chosen == "police"


func wears_badge() -> bool:
	var worn := _game.inventory.wearing("clip")
	return worn != null and worn.id == BADGE


## An ID with my face on it. False when the name is on their list.
func is_shown_id(by: Officer) -> bool:
	if Careers.is_wanted():
		is_refused(by)
		return false
	knows_me = true
	_asks = ""
	return true


func is_refused(by: Officer) -> void:
	_refused = by.id_of()


func gives_time() -> void:
	grace = _now() + GRACE
	_asks = ""


## They want me in a cell, and say so. Nobody puts handcuffs on me before I have said yes.
func wants_me_in(by: Officer) -> void:
	if _is_taking or not can_hold() or Conversation.current(_game) != null or not _game.survivor.is_free():
		return
	_wants_in = by.id_of()
	by.use(_game)


func waits_for_me(by: Officer) -> bool:
	return _wants_in == by.id_of()


func goes_in(by: Officer) -> void:
	_wants_in = ""
	takes_me(by)


## I said no, or nothing. They remember it, and try again some hours later.
func does_not_go_in(by: Officer) -> void:
	_wants_in = ""
	let_go_until = _now() + GRACE
	by.mind.opinions.remember("slight", "player")
	by.memory.walked_off = true


## I have agreed to it, now or when I got down on the ground.
func takes_me(by: Officer) -> void:
	if _is_taking or _game.is_seized() or _game.is_between_places() or not can_hold():
		return
	_is_taking = true
	var cell: int = inside[ME].cell if inside.has(ME) else free_cell()
	_game._travelling = true
	if not _game.squad.escort.cuffs.is_on:
		_game.squad.escort.cuffs.put_on(true, true)
		by.say(HoldingTalk.CUFFS.pick_random(), "", 0.0)
	var tween := _game.create_tween()
	tween.tween_interval(1.6)
	tween.tween_property(_game.fade, "color:a", 1.0, FADES)
	await tween.finished
	if not is_instance_valid(by) or not by.is_fit() or _game._dying: # something got them before they had me in there
		_lets_go()
		return
	_take_things()
	inside[ME] = {cell = cell, until = _now() + (HOURS_WANTED if Careers.is_wanted() else HOURS_ME), fed = _now() - MEALS, escaped = false}
	_game.clock.advance(0.2)
	_game.resume(cells(), Building.NYPD.cells.at[cell])
	if is_instance_valid(by): # they may have died in these two seconds
		by.enter(cells(), lerpf(Building.NYPD.cells.at[cell], _game.building.width(cells()) / 2.0, 0.8))
	_shut(cell)
	_game.squad.escort.cuffs.take_off(false)
	_game.survivor.yields.uncuff()
	_game.survivor.yields.go(Surrender.Pose.STANDS)
	tween = _game.create_tween()
	tween.tween_property(_game.fade, "color:a", 0.0, FADES)
	await tween.finished
	_game._travelling = false
	_is_taking = false
	if is_instance_valid(by):
		by.say(HoldingTalk.WANTED if Careers.is_wanted() else HoldingTalk.IN_CELL.pick_random(), "", 0.0)


## Whoever wanted to lock me up is dead, so I stay where I am.
func _lets_go() -> void:
	_game.squad.escort.cuffs.take_off(false)
	_game.survivor.yields.uncuff()
	_game.survivor.yields.go(Surrender.Pose.STANDS)
	_game.create_tween().tween_property(_game.fade, "color:a", 0.0, FADES)
	_game._travelling = false
	_is_taking = false


## As much as fits into the evidence locker. The rest stays with me.
func _take_things() -> void:
	var locker := evidence()
	if locker == null:
		return
	locker._fill()
	for item: Item in _game.inventory.carried():
		if (Guns.ALL.has(item.id) or Guns.holds(item.id) or item.id.begins_with("bullets") or item.id.begins_with("shells") or item.id in TAKES) and null in locker.items:
			_game.inventory.remove(item)
			item.set_meta("mine", true)
			locker.items[locker.items.find(null)] = item
	locker.changed()


func evidence() -> Stash:
	return _game.place_called(Building.place(Police.post())).get_node_or_null("Evidence") as Stash


func _lets_me_out(by: Officer) -> void:
	knows_me = true
	if by == null:
		return
	var locker := evidence()
	for i in locker.items.size() if locker else 0:
		var item: Item = locker.items[i]
		if item and item.has_meta("mine"):
			locker.items[i] = null
			if not _game.inventory.take([item], 0):
				Stash.drop(_game.level, item, _game.survivor.world_x)
	if locker:
		locker.changed()
	by.say(HoldingTalk.LETS_ME_OUT.pick_random(), "", 0.0)


# --- every frame ------------------------------------------------------------------------------------------------------------------

func _now() -> float:
	return _game.traces.now()


func run(delta: float) -> void:
	_mind_me(delta)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 1.0
	var hours := clampf(_now() - _last, 0.0, 12.0) if _last >= 0.0 else 0.0
	_last = _now()
	if inside.is_empty():
		return
	_alone = 0.0 if officers() else _alone + hours
	if inside.has(ME) and not inside[ME].escaped and _is_in_cell():
		_make_bunk()
	if not can_hold() and officers(): # they live somewhere else now, and nobody is left behind locked up
		for id: String in inside.keys():
			lets_out(_game.alife.who_is(id))
		return
	if _errand and (not _game.alife.person(_errand.by) or not _game.alife.person(_errand.by).is_fit()):
		_errand = {}
	var by := warden()
	for id: String in inside.keys():
		var about: Dictionary = inside[id]
		var one: Variant = _game.alife.who_is(id)
		if id != ME and (one == null or not one.is_out() or one is Folk and _game.squad.rescue.has(one)): # dead, or with the soldiers
			inside.erase(id)
			_open(about.cell)
		elif _alone >= LEFT_ALONE:
			lets_out(one)
		elif id != ME and _open_for < 0 and door_of(about.cell) and not Walking.is_shut(door_of(about.cell)): # somebody opened it
			lets_out(one)
			_game.speech.say(HoldingTalk.FREED.pick_random(), one)
		elif about.escaped or by == null:
			continue
		elif _errand.is_empty() and (_now() >= about.until or _now() - about.fed >= MEALS):
			_errand = {by = by.id_of(), who = id, what = "out" if _now() >= about.until else "meal"}


## Whether an officer is on the way to a cell.
func sends(one: Folk) -> bool:
	return not _errand.is_empty() and _errand.by == one.id_of()


## One step of that. False when there is nothing to do.
func goes_there(one: Folk, band: Band, delta: float) -> bool:
	if not sends(one):
		return false
	if not inside.has(_errand.who) or inside[_errand.who].escaped or not can_hold():
		_errand = {}
		return false
	var about: Dictionary = inside[_errand.who]
	if one.does == Soldier.Does.SLEEPS:
		one.start(Soldier.Does.STANDS)
	if _errand.what == "meal" and not _errand.has("has"):
		if _fetches(one as Officer, band, delta):
			return true
		if not _errand.has("has"): # there is no way in, or nothing left
			about.fed = _now()
			_errand = {}
			return false
	if one.place != cells() or absf(one.x - before(about.cell)) > 8.0:
		if band.travel(one, cells(), before(about.cell), Person.WALKS, delta) and one.place != cells():
			_errand = {}
		return true
	var who: Variant = _game.alife.who_is(_errand.who)
	one.facing = signf(Building.NYPD.cells.at[about.cell] - one.x)
	one.start(Soldier.Does.STANDS)
	if who and _errand.what == "out":
		lets_out(who, one)
	elif who:
		_feed(who, about, one)
	_errand = {}
	return true


## Nothing else in the building sounds like that, and it comes from behind their own office.
func is_heard_by(one: Officer, it: Convert) -> void:
	if not _alarmed.has(one.id_of()) and can_hold() and one.place in [cells(), Building.place(_game.alife.ascent.home()), DeedsOfScreens.WatchScreens.room(), Building.place("hall_20_north")]:
		_alarmed[one.id_of()] = [inside[it.id_of()].cell, 0.0]
		one.say(HoldingTalk.AT_THE_BARS.pick_random(), "", 0.0)


## To the bars, and there they see what it is, see Band. False when nobody called for them.
func runs_there(one: Folk, band: Band, delta: float) -> bool:
	var id := one.id_of()
	if not _alarmed.has(id):
		return false
	var before := before(_alarmed[id][0])
	if one.does == Soldier.Does.SLEEPS:
		one.start(Soldier.Does.STANDS)
	if one.place != cells() or absf(one.x - before) > 60.0:
		if band.travel(one, cells(), before, Person.RUNS, delta) and one.place != cells():
			_alarmed.erase(id)
		return true
	one.facing = signf(Building.NYPD.cells.at[_alarmed[id][0]] - one.x)
	if _game.squad.is_dark(one.place):
		one.set_light(true)
	one.start(Soldier.Does.AIMS if one.can_shoot() else Soldier.Does.STANDS)
	_alarmed[id][1] += delta
	if _alarmed[id][1] > LOOKS_FOR:
		one.start(Soldier.Does.STANDS)
		_alarmed.erase(id)
	return true


## To the storage, and there everything for one meal out of the drawers. True while they are at it.
func _fetches(by: Officer, band: Band, delta: float) -> bool:
	var drawer := band.living.store() if band.living else null
	if drawer == null:
		return false
	var there := band.living.store_path()
	if by.place != there or absf(by.x - drawer.global_position.x) > 40.0:
		band.travel(by, there, drawer.global_position.x, Person.WALKS, delta)
		_errand.walks = _errand.get("walks", 0.0) + delta
		return _errand.walks < FETCHES_FOR
	_errand.at = _errand.get("at", 0.0) + delta
	by.facing = 1.0
	if by.does != Soldier.Does.WORKS:
		by.start(Soldier.Does.WORKS)
		by.pose = "search"
	if _errand.at < PICKS_UP:
		return true
	by.pose = ""
	by.start(Soldier.Does.STANDS)
	var has := []
	for what: Array in [Civilian.FOOD, ["water"]] + ([["bandage"]] if _is_hurt(_errand.who) else []):
		var id := Custody._out_of_locker(by, what)
		if id:
			has.append(id)
	if has:
		_errand.has = has
	return not has.is_empty()


func _is_hurt(id: String) -> bool:
	if id == ME:
		return _game.needs.levels.health < HURT or _game.body.is_bleeding()
	var who: Variant = _game.alife.who_is(id)
	return who is Folk and (who.needs.levels.health < HURT or who.needs.is_bleeding())


func _feed(one: Variant, about: Dictionary, by: Officer) -> void:
	about.fed = _now()
	for id: String in _errand.has:
		if one is Civilian:
			one.gets(id)
		else:
			Stash.drop(_game.place_called(cells()), Item.new(id), Building.NYPD.cells.at[about.cell] + (12.0 if id == "water" else -12.0))
	var lines: Array = HoldingTalk.BRINGS_BANDAGE if "bandage" in _errand.has else HoldingTalk.BRINGS
	by.say((lines if _game.alife.quartermaster.is_head(by) else HoldingTalk.BRINGS_TROOPER).pick_random(), "", 0.0)


# --- asking me for an ID -----------------------------------------------------------------------------------------------------------

## They stop for it, see Band.run.
func asks(one: Person) -> bool:
	return _asks != "" and one.id_of() == _asks


func works(one: Folk, delta: float) -> bool:
	if not asks(one):
		return false
	var me := _game.survivor
	if absf(me.world_x - one.x) > TALKS_FROM and _since > 1.2:
		one.go(me.world_x - signf(me.world_x - one.x) * (TALKS_FROM - 12.0), Person.WALKS, delta)
	else:
		one.look_at_survivor()
		if one.does != Soldier.Does.STANDS:
			one.start(Soldier.Does.STANDS)
	return true


func _mind_me(delta: float) -> void:
	if inside.has(ME) and not inside[ME].escaped and not _is_taking and not _is_in_cell():
		inside[ME].escaped = true
	if _refused and Conversation.current(_game) == null:
		var who := _game.alife.person(_refused) as Officer
		_refused = ""
		if who and _can_ask(who) and who.place == _game.shown_place():
			wants_me_in(who)
	if _wants_in:
		if Conversation.current(_game) == null: # not a word about it
			var who := _game.alife.person(_wants_in) as Officer
			_wants_in = ""
			if who:
				does_not_go_in(who)
		return
	if _game.alife.stops.has_me():
		_asks = ""
		return
	if _is_taking or knows_me and not inside.has(ME) or is_colleague() and not inside.has(ME) or not can_hold() or _game._dying or not _game.survivor.is_free() and _asks == "":
		_asks = ""
		return
	if inside.has(ME) and not inside[ME].escaped:
		_asks = ""
		return
	if _asks == "":
		var one := _who_sees_me(ASKS_FROM)
		if one == null or not inside.has(ME) and _now() < grace or _now() < let_go_until:
			return
		_asks = one.id_of()
		_asked = 0
		_since = 0.0
		one.say((HoldingTalk.ESCAPED if inside.has(ME) else HoldingTalk.HALT).pick_random(), "", 0.0)
		return
	var by := _game.alife.person(_asks) as Officer
	_since += delta
	if by == null or not _can_ask(by) or not by.mind.senses.has("player"):
		if by and by.is_fit() and _asked > 0 and not inside.has(ME): # I walked away from it
			by.mind.opinions.remember("slight", "player")
			by.memory.walked_off = true
		_asks = ""
		return
	if by.is_talking():
		_since = 0.0
		return
	var near := absf(by.x - _game.survivor.world_x)
	if inside.has(ME) and near < HOLDS_FROM and _since > 1.0:
		_asks = ""
		wants_me_in(by)
	elif near < TALKS_FROM + 20.0 and _since > 1.6 and _asked < 2 and _game.survivor.is_free() and Conversation.current(_game) == null:
		_asked = 2
		_since = 0.0
		if _game.alife.stops.wants_me_down():
			_game.alife.stops.tells_me(by)
		else:
			by.use(_game)
	elif _since > AGAIN:
		_since = 0.0
		_asked += 1
		if _asked >= 3:
			by.mind.opinions.remember("slight", "player")
			if near < HOLDS_FROM: # that was a clear answer
				wants_me_in(by)
			else:
				let_go_until = _now() + GRACE
			_asks = ""
		else:
			by.say(HoldingTalk.HALT_AGAIN.pick_random(), "", 0.0)


func _is_in_cell() -> bool:
	if _game.level.scene_file_path != cells():
		return false
	var door := door_of(inside[ME].cell)
	return door == null or door.holds(_game.survivor.world_x)


## What is left of a night in there.
func _make_bunk() -> void:
	if _game.level.get_node_or_null("Bunk") == null:
		var bunk := CellBunk.new()
		bunk.name = "Bunk"
		bunk.position = Vector2(Building.NYPD.cells.at[inside[ME].cell] + (-66.0 if inside[ME].cell == 0 else 66.0), 266.0)
		_game.level.add_child(bunk)


func _can_ask(one: Officer) -> bool:
	return one.is_awake() and one.is_fit() and one.is_shown() and not one.is_in_fight() and not one.is_with_somebody() and not _game.alife.is_hostile(one, _game.survivor) \
		and not _game.alife.gun_orders.holds(one) and one.mind.sure_of(Mind.IT) < GunOrders.WORRIED


func _who_sees_me(from: float) -> Officer:
	for one: Officer in officers():
		if _can_ask(one) and not one.is_busy() and one.mind.senses.has("player") and absf(one.x - _game.survivor.world_x) < from and not _game.survivor.is_hidden():
			return one
	return null


# --- keeping it -------------------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {inside = inside.duplicate(true), knows_me = knows_me, let_go_until = let_go_until, grace = grace, alone = _alone, mine = _mine().map(func(item: Item) -> int: return evidence().items.find(item))}


func _mine() -> Array:
	if inside.is_empty() or evidence() == null:
		return []
	return evidence().items.filter(func(item: Item) -> bool: return item != null and item.has_meta("mine"))


func from_save(kept: Dictionary) -> void:
	inside = kept.get("inside", {}).duplicate(true)
	knows_me = kept.get("knows_me", false)
	let_go_until = kept.get("let_go_until", -INF)
	grace = kept.get("grace", -1.0)
	_alone = kept.get("alone", 0.0)
	_asks = ""
	_errand = {}
	_last = -1.0
	for i: int in kept.get("mine", []):
		var locker := evidence()
		if locker and i < locker.items.size() and locker.items[i]:
			locker.items[i].set_meta("mine", true)
