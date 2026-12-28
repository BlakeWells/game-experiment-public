class_name Orders
extends RefCounted
## What the survivor tells those who come along to do (`game.alife.orders`): find something, get the power to work, clear the
## stairs, board up the door, stay here, come back, go home. V opens the list for everybody within earshot, and the talk box has
## the same for one of them, see `talk_of`. Who comes along at all is up to Partners.
##
## An order is kept in `Partners.with[id].order`, so a save keeps it too:
## {what, place, x (what it is about), back ([place, x] to come back to, or []), until, found, rooms, times, saw}, and for those put
## together on OrderScreen also plan (see OrderPlan) and area ({floor, place}) of a search.
## They work with the same Deeds as everybody (`_job` picks the next one), and only on what they saw themselves. Afterwards they
## come back, say how it went and hand over what they found: `tells` and `brings`, see `run`. Words are in OrdersTalk.

## In the order of the list. Those with `ids` are things to look for: how many of them they bring.
const ALL := {
	"follow": {}, "power": {}, "food": {ids = Civilian.FOOD, many = 3}, "water": {ids = ["water"], many = 3}, "bandages": {ids = ["bandage", "disinfectant", "painkillers"], many = 2},
	"parts": {ids = Plugs.PARTS, many = 4}, "stay": {}, "home": {}, "batteries": {ids = ["batteries"], many = 2}, "stairs": {}, "board": {}, "uv": {},
	"supplies": {ids = Civilian.FOOD + ["water", "bandage", "disinfectant", "painkillers", "batteries"] + Plugs.PARTS, many = 6}, "engine": {}, "guard": {}, "patrol": {}, "return": {},
	"scout": {}, "bodies": {}, "loot": {}, "take_home": {}, "breach": {}, "knock": {}, "clear": {},
}
## So much they carry back from a search with a place of its own, however long it takes.
const CARRIES := 8
## Hours that they wait for me where they said they would be, before they go their own way.
const WAITS_FOR_ME := 6.0
## With less health than this, or bleeding, they turn round.
const HURT := 0.45
## What a friend weighs before going off alone: every floor away, every hour, against courage and how much they like me.
const PER_FLOOR := 0.15
const PER_HOUR := 0.03
const DARES := 0.25
const LIKES_ME := 0.3
## From my front door to where they put my things down.
const INSIDE := 70.0
## So far from the end of a hall a patrol turns round.
const TURNS_AT := 120.0
## Somebody who looks for people in a room sees about so much of it from one spot, and so far they stand behind each other at the door.
const SEES_IN_THERE := 420.0
const BEHIND := 44.0
## So many rooms they go through, and hours after which they come back with whatever they have.
const ROOMS := 4
const ROOMS_FOR_PLUG := 8
const LASTS := 10.0
## How many of the nearest rooms they think of before they say that nothing is left.
const THINKS_OF := 12
## The same thing is tried so often before it counts as impossible. The stairs take many hours.
const TRIES := 3
const TRIES_STAIRS := 30
## A slip with the box costs one of them, and so does every new look at it.
const TRIES_POWER := 6
## Whoever is called away from a light goes on with it.
const TRIES_UV := 12
## How loud an order is, to those beside me and to those farther off, and how near that is.
const LOUD := 0.3
const SHOUTS := 0.75
const BESIDE := 220.0
const TELLS_FROM := 180.0
## Seconds that they wait for me where they were sent off, besides Partners.WAITS.
const PATIENCE := 240.0
const TURNS_EVERY := 6.0
## So near counts as standing where they were told to.
const ON_SPOT := 8.0
## So far from the work and from each other stand those who cover it, and for so many hours at most.
const COVERS_FROM := 52.0
const COVERS_FOR := 1.0
const EVERY := 0.5
## How far somebody who scouts makes out other people, with the light on in there and without.
const SEES_LIT := 320.0
const SEES_DARK := 140.0
## Hours until they shout again that they see it, and the courage it takes to go on after a fright.
const WARNS_AGAIN := 0.5
const GOES_ON_FROM := 0.45
## Below this they cannot go on.
const TOO_TIRED := 0.08

## Those who were told to go somewhere, until I have seen them again: {id: {name, plan, at, until}}. It is what the survivor knows,
## so whoever does not come back stays in here, whatever became of them.
var sent := {}
## Halls that somebody has scouted for me and told me about: {hall: when}. They can be picked on the plan like those I was in.
var scouted := {}
## The parts of the last order, which the screen begins with.
var last := {}
var _game: Game
var _wait := 0.0


func _init(game: Game) -> void:
	_game = game


# --- what others ask ---------------------------------------------------------------------------------------------------------

func order_of(one: Person) -> Dictionary:
	return _game.alife.partners.with.get(one.id_of(), {}).get("order", {})


## They are off to do something, instead of walking behind me.
func is_at_work(one: Person) -> bool:
	return order_of(one).get("what", "stay") != "stay"


## Whether a room is open to them because it is where I was when I sent them off.
func keys_of(one: Person) -> Array:
	var order := order_of(one)
	var room := Building.home_of(Building.short(order.back[0])) if order and order.get("back") else ""
	return [room] if Building.ROOMS.has(room) else []


# --- the list ------------------------------------------------------------------------------------------------------------------

func open() -> void:
	var all := who_is_here()
	if all.is_empty() and sent.is_empty():
		_game.say(nobody_here())
		return
	var at := Pointing.person_at(_game, _game.screen.to_room(_game._mouse)) if _game.screen.has_method("to_room") else null
	OrderScreen.open(_game, all, [at] if at in all else all)


func nobody_here() -> String:
	return "I can't give the Lieutenant orders." if _is_with_superior() else "Nobody is with me."


## Those who come along, but for whoever I have sent off and not seen since, and officers near by.
func who_is_here() -> Array:
	return _game.alife.partners.all().filter(func(one: Folk) -> bool: return one.place == _here() or not sent.has(one.id_of())) + _crew()


## Only the Lieutenant is here to hear me.
func _is_with_superior() -> bool:
	return _game.alife.alive().any(func(one: Folk) -> bool: return one is Officer and one.is_my_superior() and one.place == _here() and absf(one.x - _game.survivor.world_x) < TELLS_FROM)


## The troopers do what their detective says without being asked to come along first. The Lieutenant does not, see Officer.may_come.
func _crew() -> Array:
	return _game.alife.alive().filter(func(one: Folk) -> bool: return takes_orders(one) and one.place == _here() and absf(one.x - _game.survivor.world_x) < TELLS_FROM * 2.0 and one.is_awake())


func takes_orders(one: Person) -> bool:
	if one is Officer:
		return one.may_come() and not one.is_with_somebody()
	return one is Civilian and one.data.get("obeys", "") == "police" and (not one.has_method("may_come") or one.call("may_come")) and _game.alife.holding.is_colleague() and not _game.alife.partners.has(one) and one.mind.opinions.of("player") > Opinions.DISLIKES and not _game.squad.rescue.has(one)


## They have a post of their own, and go back there when I am done with them.
func _has_post(one: Person) -> bool:
	return one is Officer or one.data.get("obeys", "") == "police"


func open_for(whom: Array) -> void:
	var all := who_is_here()
	OrderScreen.open(_game, all if whom.all(func(one: Folk) -> bool: return one in all) else whom, whom)


## With a violet light to spare that is the order itself, and else I say first which one moves.
func _open_lights(whom: Array) -> void:
	var uv := _game.uv_lamps
	var those := uv.to_choose(whom) if uv.trouble_here() == "" else []
	if those.is_empty():
		give("uv", whom)
		return
	_game.actions.open_list("Which one moves here?", those.map(func(one: UvLamps.Light) -> Array:
		return ["The one %s" % uv.where(one), "it is folded up and carried here", give.bind("uv", whom, one)]))


func can_be_given(what: String, whom: Array) -> bool:
	var here := _here()
	match what:
		"follow": return whom.any(func(one: Folk) -> bool: return not order_of(one).is_empty() or not _game.alife.partners.has(one))
		"home": return whom.any(_game.alife.partners.has)
		"power": return _hall_of(here) != ""
		"stairs": return _game.building.barricade_shut and Building.BARRICADE_AT.has(Building.short(here))
		"board":
			var planks := boards(here)
			return planks != null and not planks.is_up()
		"breach":
			var room := DoorBreach.door_near(_game, here, _game.survivor.world_x)
			return room != "" and whom.any(func(one: Folk) -> bool: return DeedsOfBreach.trouble(one, room) == "")
		"uv": return _game.alife.holding.is_colleague() and whom.any(func(one: Folk) -> bool: return one is Officer)
	return true


func _here() -> String:
	return _game.level.scene_file_path


## The hall whose switch feeds this place, or "" where nothing hangs on one.
func _hall_of(place: String) -> String:
	var hall := _game.building.section_of(place)
	var number := _game.building.floor_of(place)
	return hall if Building.HALLS.get(number, []).any(func(one: String) -> bool: return Building.place(one) == hall) else ""


func boards(place: String) -> Barricade:
	var room := Building.home_of(Building.short(place))
	return _game.place_called(Building.place(room)).get_node_or_null("ToHallway/Barricade") as Barricade if Building.ROOMS.has(room) and Flats.exists(Building.place(room)) else null


## In the talk box, for whoever comes along: what needs no place, and the way to the screen.
func talk_of(one: Person, tree: Dictionary) -> Dictionary:
	if tree.is_empty() or not one is Civilian or not _game.alife.partners.has(one) and not takes_orders(one):
		return tree
	var answers := [{say = OrdersTalk.JOB, topic = "Orders", "do" = func() -> Dictionary:
		_opens_soon(one)
		return {says = OrdersTalk.BACK.pick_random(), ends = true, answers = []}}]
	for what: String in ["follow", "stay", "home", "breach"]:
		if one is Officer and (what == "home" or what == "follow" and not _game.alife.partners.has(one)): # they have an answer of their own for that
			continue
		answers.append({say = OrdersTalk.SAYS[what], police = CopTalk.ORDERS[what][int(one is Officer)], topic = "Orders", "if" = can_be_given.bind(what, [one]), "do" = func() -> Dictionary:
			return {says = take(one, what), ends = true, answers = []}})
	if one is NightGuard:
		var guard := one as NightGuard
		answers.append({say = NightGuardTalk.ASK_IN, topic = "Orders", "if" = guard.may_join_crew, "do" = func() -> Dictionary:
			guard.joins_crew()
			return {says = NightGuardTalk.COMES_IN.pick_random(), ends = true, answers = []}})
		answers.append({say = NightGuardTalk.TELL_OUT, topic = "Orders", "if" = guard.is_in_crew, "do" = func() -> Dictionary:
			guard.leaves_crew()
			return {says = NightGuardTalk.GOES_OUT.pick_random(), ends = true, answers = []}})
	return Topic.new(tree, "orders", OrdersTalk.BACK.pick_random(), answers).tree


## As soon as the talk box is gone.
func _opens_soon(one: Person) -> void:
	for i in 600:
		await _game.get_tree().process_frame
		if not is_instance_valid(one) or not is_instance_valid(_game):
			return
		if Conversation.current(_game) == null and CloseUp.can_open(_game):
			open_for([one])
			return


# --- giving one ---------------------------------------------------------------------------------------------------------------

func _in_words(what: String, whom: Array) -> String:
	if what == "follow" and not whom.any(is_at_work):
		return OrdersTalk.FOLLOW_ME
	return CopTalk.ORDERS[what][int(whom.all(func(one: Folk) -> bool: return one is Officer))] if CopTalk.is_on() else OrdersTalk.SAYS[what]


func give(what: String, whom: Array, light: UvLamps.Light = null) -> void:
	var hear := _tell(_in_words(what, whom), whom)
	if what == "uv":
		hear = hear.filter(func(one: Folk) -> bool: return one is Officer)
		hear.sort_custom(func(a: Officer, b: Officer) -> bool: return UvLamps.ITEM in a.pack and not UvLamps.ITEM in b.pack)
		hear = hear.slice(0, 1)
	_answer(_workers(what, hear), func(one: Civilian) -> String: return take(one, what, light))


## The same for one with a place, a time and what comes after, see OrderPlan.
func give_plan(plan: Dictionary, whom: Array) -> void:
	if plan.what == "uv":
		_open_lights(whom)
	elif not OrderPlan.has_place(plan.what):
		give(plan.what, whom)
	else:
		if plan.what == "clear": # they share the rooms, and what they tell me afterwards
			plan.team = whom.map(func(one: Folk) -> String: return one.id_of())
			plan.shared = {stops = _spots_in(plan.room), saw = {}, met = {}}
		var hear := _tell(OrderPlan.sentence(plan), whom)
		var those := _workers(plan.what, hear, plan.get("room", ""))
		if plan.what in OrderPlan.SEARCHES and Building.ROOMS.has(plan.place) or plan.has("body"): # there is no use in two of them for that
			those = those.slice(0, 1)
		if plan.what == "scout" and plan.get("who", ""): # each of them takes other halls
			those = hear
			plan.team = hear.map(func(one: Folk) -> String: return one.id_of())
		if plan.has("near"):
			var rest := hear.filter(func(one: Folk) -> bool: return not one in those)
			_answer(those + rest, func(one: Civilian) -> String:
				return take_plan(one, plan) if one in those else _covers(one, those[0], plan, rest.find(one)))
			return
		_answer(those, take_plan.bind(plan))


## Work for one of them, and the others stand guard around it until that is done.
func _covers(one: Civilian, works: Civilian, plan: Dictionary, number: int) -> String:
	var level := _game.place_called(plan.near[0])
	var x: float = plan.near[1]
	var side := 1.0 if number % 2 else -1.0
	var far := ceilf((number + 1) / 2.0)
	if plan.what in ["breach", "knock"]: # nobody stands before the door
		var stands := DoorBreach.stand(_game, plan.room)
		x = stands[0]
		side = -stands[1]
		far = number + 1.0
	var spot := clampf(x + side * far * COVERS_FROM, level.walk_from + 20.0, level.walk_to - 20.0)
	var says := take_plan(one, {what = "guard", floor = plan.floor, place = Building.short(plan.near[0]), x = spot, hours = 0.0, after = plan.after, here = "this spot", covers = works.id_of()})
	if order_of(one).has("plan"):
		order_of(one).x = spot
		order_of(one).until = _game.traces.now() + COVERS_FOR
	return says


## Whoever they stand guard for is done, or did not go at all. When something happened to them the hour runs out.
func _has_covered(order: Dictionary) -> bool:
	if not order.plan.has("covers"):
		return false
	var works := _game.alife.person(order.plan.covers) as Civilian
	return works != null and works.is_awake() and (not order_of(works).has("plan") or order_of(works).plan.has("covers"))


## Said aloud. Whoever does not hear it goes on with what they are at. Returns those who do.
func _tell(words: String, whom: Array) -> Array:
	var here := _here()
	var x := _game.survivor.world_x
	whom = whom.filter(func(one: Variant) -> bool: return is_instance_valid(one) and (_game.alife.partners.has(one) or takes_orders(one)) and one.is_out())
	var near := whom.all(func(one: Folk) -> bool: return one.place == here and absf(one.x - x) < BESIDE)
	var loud := LOUD if near else SHOUTS
	_game.speech.say_mine(words if near else Speech.cry(words))
	_game.be_heard(_game.survivor.position, loud, true)
	_game.alife.noise(here, x, loud, _game.survivor, false, "voice")
	var hear := whom.filter(func(one: Folk) -> bool: return one.is_awake() and one.is_fit() and not one.is_in_fight() and (one.place == here and absf(one.x - x) < BESIDE or one.hears_call(here, x, loud)))
	if hear.is_empty():
		_game.say("They can't hear me from here.")
	for one: Folk in hear: # they know now where I am
		one.mind.senses.notice("player", here, x)
	return hear


## Some things are work for one of them.
func _workers(what: String, hear: Array, room := "") -> Array:
	if what == "breach":
		if room == "":
			room = DoorBreach.door_near(_game, _here(), _game.survivor.world_x)
		hear.sort_custom(func(a: Folk, b: Folk) -> bool: return DeedsOfBreach.trouble(a, room) == "" and DeedsOfBreach.trouble(b, room) != "")
	if what == "scout" or what in OrderPlan.THINGS and what != "clear":
		return hear.slice(0, 1)
	if what in ["power", "board", "engine"]:
		hear.sort_custom(func(a: Folk, b: Folk) -> bool: return _skill(a) > _skill(b))
		return hear.slice(0, 1)
	return hear


func _answer(those: Array, takes: Callable) -> void:
	var lines := []
	for one: Folk in those:
		lines.append([one, takes.call(one)])
	for line: Array in lines.slice(0, 2): # not all of them at once
		line[0].look_at_survivor()
		line[0].say(line[1], "", 0.0)


func _skill(one: Folk) -> float:
	return float(one.data.intelligence) + (10.0 if Plugs.source(one) else 0.0)


## What they say to it. From then on they are at it, if that was a yes. `light`: the violet one that moves, or null for one to spare.
func take(one: Civilian, what: String, light: UvLamps.Light = null) -> String:
	var partners := _game.alife.partners
	if what == "home":
		_put_down(one)
		partners.drop(one)
		sent.erase(one.id_of())
		return OrdersTalk.GOES_HOME.pick_random() if not one is Officer else PoliceTalk.FACE.nodes.goes_back.says.pick_random()
	var no := _refuses(one, what)
	if no:
		return no
	_joins(one)
	sent.erase(one.id_of())
	if what == "follow":
		return _says(one, "follows", OrdersTalk.FOLLOWS)
	partners.with[one.id_of()].order = _new_order(what, _here(), _game.survivor.world_x if what != "stay" else one.x)
	if what == "breach":
		order_of(one).room = DoorBreach.door_near(_game, _here(), _game.survivor.world_x)
		return _says(one, "breaches", OrdersTalk.BREACHES)
	if what == "stay":
		order_of(one).place = one.place
		return _says(one, "stays", OrdersTalk.STAYS)
	if what == "uv":
		order_of(one).x = _game.uv_lamps.spot_here()
		order_of(one).from = [light.place, light.x] if light else []
		return _says(one, "uv", OrdersTalk.UV_GOES)
	return _says(one, "fixes", OrdersTalk.FIXES) if what == "power" else _says(one, "goes", OrdersTalk.GOES)


## Troopers have their own words for it.
static func _says(one: Civilian, kind: String, others: Array) -> String:
	return (PoliceTalk.ORDERED[kind] if one is Officer else others).pick_random()


## From here on they are with me, as long as this takes.
func _joins(one: Civilian) -> void:
	if not _game.alife.partners.has(one):
		if one.has_method("comes_along"):
			one.call("comes_along")
		else:
			_game.alife.partners.add(one)
	_end(one)


func _new_order(what: String, place: String, x: float) -> Dictionary:
	return {what = what, place = place, x = x, back = [_here(), _game.survivor.world_x], until = _game.traces.now() + LASTS, began = _game.traces.now(), found = [], rooms = [], times = {}, saw = {}}


## One from the screen. What they say to it; from then on they are at it, if that was a yes.
func take_plan(one: Civilian, plan: Dictionary) -> String:
	var no := _refuses(one, plan.what, plan.get("room", ""))
	if no == "" and not _dares(one, plan):
		no = OrdersTalk.TOO_FAR.pick_random()
	if no:
		return no
	_joins(one)
	var short: String = plan.place if plan.place else Building.HALLS[plan.floor][0]
	if plan.what == "stairs":
		short = "stairs_%d" % plan.floor
	var path := Building.place(short)
	var x: float = plan.x if is_finite(plan.x) else _game.building.width(path) / 2.0
	var order := _new_order("stay" if plan.what == "guard" else plan.what, path, x)
	order.plan = plan.duplicate()
	if plan.has("shared"):
		order.plan.erase("shared")
		order.merge(plan.shared, true)
		order.shared = plan.shared
	if plan.has("room"):
		order.room = plan.room
	if plan.what == "guard":
		order.x = AtPost.free_spot(one, _game, path, x)
	order.back = _back_to(plan.after)
	if plan.what in ["scout", "bodies"]:
		order.stops = _stops(plan, one)
		if plan.has("body"): # I show it to them
			Undertaking.knows_it_lies(one, _game.carrion.called(plan.body))
	if plan.what in OrderPlan.SEARCHES:
		order.area = {floor = plan.floor, place = plan.place}
	if plan.hours > 0.0:
		order.until = _game.traces.now() + plan.hours
	elif plan.what in ["guard", "patrol"]:
		order.until = INF
	_game.alife.partners.with[one.id_of()].order = order
	sent[one.id_of()] = {name = Names.shown(one), plan = order.plan.duplicate(), at = _game.traces.now(), until = order.until if plan.hours > 0.0 else INF}
	if plan.what in ["power", "engine"]:
		return _says(one, "fixes", OrdersTalk.FIXES)
	return _says(one, "guards", OrdersTalk.GUARDS) if plan.what in ["guard", "patrol"] else _says(one, "goes", OrdersTalk.GOES)


## Whoever runs the base sends them for something the storage lacks (`errand`), up to so many floors away. True if they go.
func send_for(one: Officer, errand: String, what: String, reach: int) -> bool:
	if take_plan(one, {what = what, floor = _game.building.floor_of(one.place), place = "", x = NAN, hours = 0.0, after = "base"}) and not is_at_work(one):
		return false
	var order := order_of(one)
	order.erase("area")
	order.reach = reach
	order.stocks = errand
	order.until = _game.traces.now() + LASTS
	return true


## [place, x], or [] for whoever stays where they are then.
func _back_to(after: String) -> Array:
	match after:
		"base": return [Building.place(OrderPlan.BASE), Building.NYPD.desk.at - 2.0 * Deed.ARM]
		"flat": return [Game.APARTMENT, _game.building.width(Game.APARTMENT) / 2.0]
		"there": return []
	return [_here(), _game.survivor.world_x]


## Officers go where they are sent. A friend thinks about how far that is, and for how long.
func _dares(one: Civilian, plan: Dictionary) -> bool:
	if _has_post(one):
		return true
	var risk: float = PER_FLOOR * absi(plan.floor - _game.building.floor_of(one.place)) + PER_HOUR * (plan.hours if plan.hours > 0.0 else 3.0) + one.mind.fears(Building.place(plan.place if plan.place else Building.HALLS[plan.floor][0]))
	return risk <= DARES + 0.6 * one.mind.brave + clampf((one.mind.opinions.of("player") - 20.0) / 100.0, 0.0, LIKES_ME)


## Nobody goes off alone while that thing is on their mind, or on an empty stomach.
func _refuses(one: Civilian, what: String, room := "") -> String:
	if what == "uv":
		return _game.uv_lamps.trouble_here()
	if what == "breach":
		if room == "":
			room = DoorBreach.door_near(_game, _here(), _game.survivor.world_x)
		var why := DeedsOfBreach.trouble(one, room)
		if why.begins_with("needs"):
			return OrdersTalk.BREACH_SHELLS % DoorBreach.shells(room)
		return OrdersTalk.BREACH_NOT.get(why, OrdersTalk.BREACH_NOT[""]).pick_random() if why else ""
	if what in ["follow", "stay", "board"]:
		return ""
	if one.needs.is_bleeding() or one.needs.levels.health < HURT:
		return OrdersTalk.HURT.pick_random()
	return OrdersTalk.AFRAID.pick_random() if not one is Officer and one.mind.is_afraid() and one.mind.nerve() < GOES_ON_FROM else ""


func _end(one: Civilian) -> void:
	var about: Dictionary = _game.alife.partners.with[one.id_of()]
	var life := one.living()
	if is_at_work(one):
		if not about.order.what in ["power", "engine"]:
			about.brings = about.get("brings", []) + about.order.found
		life.stop()
		one.pose = ""
		one.start(Soldier.Does.STANDS)
		life.band.want(Band.Wants.REST)
	about.erase("order")
	about.waits = 0.0
	_game.alife.following.forget(one)


# --- what to do next ------------------------------------------------------------------------------------------------------------

## From Band, as long as nothing is after them.
func decide(one: Civilian) -> void:
	var band := one.living().band
	var order := order_of(one)
	if band.wants != Band.Wants.DO or not one.living().is_busy() or not order.get("ends", false) and (_is_over(order) or _is_hurt(one)):
		next(one)


## The time is up.
func _is_over(order: Dictionary) -> bool:
	return _game.traces.now() >= order.until


func _is_hurt(one: Civilian) -> bool:
	return one.needs.is_bleeding() or one.needs.levels.health < HURT


## From Living, whenever something is done or did not work.
func next(one: Civilian) -> void:
	var life := one.living()
	life.stop()
	var job := _job(one, life)
	if job.is_empty():
		_is_done(one)
	else:
		life._begin(job)


## The next step, or {} once they are back where they were sent off.
func _job(one: Civilian, life: Living) -> Dictionary:
	var order := order_of(one)
	if order.what == "power":
		_looks(one, life, order)
	var job := {}
	if one.mind.is_afraid() and one.mind.nerve() < GOES_ON_FROM and not one is Officer:
		order.scared = true
	if _is_hurt(one):
		order.hurt = true
	if not order.get("scared", false) and not order.get("hurt", false) and not life._is_starving(one) and not _is_over(order):
		match order.what:
			"return": pass
			"engine": job = _engine(one, life, order)
			"patrol": job = _patrol(one, life, order)
			"scout": job = _next_stop(one, life, order)
			"bodies": job = _clears_bodies(one, life, order)
			"loot", "take_home": job = _fetches(one, life, order)
			"breach", "knock": job = _at_door(one, life, order)
			"clear": job = _clears_room(one, life, order)
			"power": job = _power(one, life, order)
			"stairs":
				if _game.building.barricade_shut:
					job = _try(one, life, order, "clear_way", order.place, Deeds.of("clear_way")._beside(Building.short(order.place)), TRIES_STAIRS)
			"board":
				var planks := boards(order.place)
				if planks and not planks.is_up():
					var room := Building.home_of(Building.short(order.place))
					job = _try(one, life, order, "order_board", Building.place(room), Building.ROOMS[room][3] - Deed.ARM)
			"uv": job = _light(one, life, order)
			"cell":
				if not _game.alife.custody.led(life.band).is_empty():
					job = _try(one, life, order, "order_cell", order.place, order.x)
					if job:
						job.who = order.who
						job.cell = order.cell
			_:
				if order.found.size() < _many(order):
					job = _room_to_search(one, life, order, ROOMS if not order.has("area") else Building.ROOMS.size())
	if job.is_empty() and not order.get("scared", false) and not order.get("hurt", false) and not _is_over(order):
		job = _goes_to_see(one, life, order)
	if job:
		return job
	order.ends = true
	if order.what == "cell": # he asks first where to go
		return {}
	return _back(one, life, order)


## On another floor, and no way there: they go as near as they get, and see it for themselves before they say so.
func _goes_to_see(one: Civilian, life: Living, order: Dictionary) -> Dictionary:
	if not order.has("plan") or order.what == "clear" or order.get("looked", false) or not (order.get("blocked", false) or _never_got_there(order)):
		return {}
	order.looked = true
	var to: int = order.plan.floor
	var mine := _game.building.floor_of(one.place)
	while to != mine: # from there back to here
		var stairs := "stairs_%d" % to
		if Flats.exists(Building.place(stairs)):
			var job := _try(one, life, order, "order_look", Building.place(stairs), _game.building.width(Building.place(stairs)) / 2.0)
			if job:
				return job
		to += signi(mine - to)
	var hall := Building.at_stairs(mine)
	for flight: Array in Building.STAIRS: # the way down from floor 24 has a door of its own
		if order.plan.floor < mine and flight[2] == "stairs_low" and flight[0] in Building.HALLS.get(mine, []):
			hall = [flight[0], flight[1]]
	return _try(one, life, order, "order_look", Building.place(hall[0]), hall[1]) if hall else {}


## How many things they bring.
func _many(order: Dictionary) -> int:
	return CARRIES if order.has("area") else ALL[order.what].many


## They fetch the violet light, carry it over and set it up.
func _light(one: Civilian, life: Living, order: Dictionary) -> Dictionary:
	var uv := _game.uv_lamps
	var there := uv.near(order.place, order.x)
	if there and there.is_up():
		return {}
	var brings: bool = there != null or UvLamps.ITEM in one.pack
	var light := there
	if not brings:
		light = uv.near(order.from[0], order.from[1]) if order.from else uv.folded()
		if light == null: # somebody was faster
			return {}
	var job := _try(one, life, order, "order_uv", order.place if brings else light.place, (order.x if brings else light.x) - Deed.ARM / 2.0, TRIES_UV)
	if job:
		job.does = "sets up" if brings else "fetches"
	return job


## Once more, unless it did not work before.
func _try(one: Civilian, life: Living, order: Dictionary, deed: String, place: String, x: float, most := TRIES) -> Dictionary:
	var key := deed + " " + place
	var job := {deed = deed, place = place, x = x, worth = 1.0}
	if order.times.get(key, 0) >= most or not life.can_go(one, job, Deeds.of(deed)):
		return {}
	order.times[key] = order.times.get(key, 0) + 1
	return job


func _back(one: Civilian, life: Living, order: Dictionary) -> Dictionary:
	if order.back.is_empty():
		return {}
	var place: String = order.back[0]
	var x: float = order.back[1]
	if one.place == place and absf(one.x - x) < BESIDE and Walking.shut_between(_game, one.place, one.x, x) == null:
		return {}
	var job := _try(one, life, order, "order_back", place, x)
	var room := Building.home_of(Building.short(place))
	if job.is_empty() and Building.ROOMS.has(room): # it is shut by now, so they wait outside
		var hall := Building.place(Building.ROOMS[room][1])
		if one.place != hall:
			job = _try(one, life, order, "order_back", hall, Building.ROOMS[room][2] - Deed.ARM)
	return job


## One that nobody has been through lately, near where I sent them off, and not one where somebody else of us already is.
func _room_to_search(one: Civilian, life: Living, order: Dictionary, most: int) -> Dictionary:
	if order.rooms.size() >= most:
		return {}
	var building := _game.building
	var from := building.floor_of(order.place)
	var now := _game.traces.now()
	var band := life.band
	var eats: bool = order.what in ["food", "water"]
	var taken := _game.alife.partners.all().filter(func(other: Folk) -> bool: return other != one and is_at_work(other)).map(func(other: Civilian) -> String: return other.living().job.get("place", ""))
	var worths := {}
	for room: String in Building.ROOMS:
		var path := Building.place(room)
		var floors := absi(building.floor_of(path) - from)
		if room == band.home or Band._is_theirs(path) or not _is_in_area(order, room, floors) or path in order.rooms or path in taken or not Flats.exists(path):
			continue
		if eats and (one.mind.searched.knows(path) or now - band._looked.get(path, -INF) < 12.0):
			continue
		var holder := _game.alife.holder_of(path)
		if holder != null and holder != band and not _game.alife.is_hostile(one, holder.leader()):
			continue
		var worth := 1.0 if path == one.place else Deed.nearness(life, one, path, 0.0) * (0.45 if _game.is_locked(room) else 1.0) - one.mind.fears(path) - 0.2 * floors
		if worth > -0.5 or order.has("area"): # I said there, however far it is
			worths[path] = worth
	var places := worths.keys()
	places.sort_custom(func(a: String, b: String) -> bool: return worths[a] > worths[b])
	for path: String in places.slice(0, THINKS_OF):
		var job := _try(one, life, order, "order_find", path, building.width(path) / 2.0 if path != one.place else one.x, 1)
		if job:
			order.rooms.append(path)
			return job
	return {}


## Where I sent them, or else around where I told them to.
func _is_in_area(order: Dictionary, room: String, floors: int) -> bool:
	if not order.has("area"):
		return floors <= order.get("reach", 1)
	if order.area.place == "":
		return _game.building.floor_of(Building.place(room)) == order.area.floor
	return room == order.area.place or Building.ROOMS[room][1] == order.area.place


## From one end of each hall to the other, round and round.
func _patrol(one: Civilian, life: Living, order: Dictionary) -> Dictionary:
	var halls: Array = [order.plan.place] if order.plan.place else Building.HALLS[order.plan.floor]
	var taken := {}
	for i in halls.size() * 2:
		var leg: int = order.get("leg", 0)
		order.leg = leg + 1
		var path := Building.place(halls[leg / 2 % halls.size()])
		var job := {deed = "order_patrol", place = path, x = TURNS_AT if leg % 2 == 0 else _game.building.width(path) - TURNS_AT, worth = 1.0}
		if not life.can_go(one, job, Deeds.of("order_patrol")):
			continue
		if _is_walked(one, job):
			taken = job
			continue
		order.went = true
		return job
	order.went = order.get("went", false) or not taken.is_empty()
	return taken


## Whether somebody else on a patrol is on the way to that very spot: two never walk side by side.
func _is_walked(one: Civilian, job: Dictionary) -> bool:
	for id: String in _game.alife.partners.with:
		var other := _game.alife.who_is(id) as Civilian
		if other and other != one and order_of(other).get("what", "") == "patrol" and other.living():
			var there := other.living().job
			if there.get("deed", "") == job.deed and there.place == job.place and there.x == job.x:
				return true
	return false


# --- a floor from end to end, and one thing ---------------------------------------------------------------------------------------------

## Both ends of each hall there: [hall, x].
func _stops(plan: Dictionary, one: Civilian) -> Array:
	var stops := []
	var halls: Array = [plan.place] if plan.place in Building.HALLS[plan.floor] else ([] if plan.has("body") else Building.HALLS[plan.floor])
	var team: Array = plan.get("team", [])
	if team.size() > 1 and halls.size() > 1:
		var number := team.find(one.id_of()) % halls.size()
		halls = range(halls.size()).filter(func(i: int) -> bool: return i % team.size() == number).map(func(i: int) -> String: return halls[i])
	for hall: String in halls:
		stops.append_array([[hall, TURNS_AT], [hall, Building.WIDTHS[hall] - TURNS_AT]])
	return stops


## The nearest one that is left. On their way there they see what lies in between.
func _next_stop(one: Civilian, life: Living, order: Dictionary) -> Dictionary:
	while order.stops:
		order.stops.sort_custom(func(a: Array, b: Array) -> bool:
			return Deed.distance(life, one, Building.place(a[0]), a[1]) < Deed.distance(life, one, Building.place(b[0]), b[1]))
		var stop: Array = order.stops.pop_front()
		var job := _try(one, life, order, "order_scout", Building.place(stop[0]), stop[1], 2)
		if job:
			return job
		order.get_or_add("shut", {})[stop[0]] = true
	return {}


## From the deed: they stand there and look.
func has_scouted(one: Civilian, hall: String) -> void:
	order_of(one).saw[hall] = _game.building.has_power(Building.place(hall))


## The bodies that they know of, one after the other, and else on through the halls until they come across one.
func _clears_bodies(one: Civilian, life: Living, order: Dictionary) -> Dictionary:
	var tried: Array = order.get_or_add("tried", [])
	for lies in _game.carrion.all():
		if lies.id in tried or order.plan.has("body") and lies.id != order.plan.body or not order.plan.has("body") and not _is_to_clear(one, lies, order):
			continue
		var at := Undertaking.known(one, lies.id)
		if at.is_empty() or _game.undertaking.is_taken(lies, one) or _game.undertaking.away_from(at[0]).is_empty():
			continue
		tried.append(lies.id)
		var side := signf(one.x - at[1]) if one.place == at[0] and one.x != at[1] else 1.0
		var job := _try(one, life, order, "order_bag", at[0], at[1] + side * Undertaking.KNEELS_FROM)
		if job:
			job.merge({body = lies.id, smells = false})
			return job
	return _next_stop(one, life, order)


func _is_to_clear(one: Civilian, lies: Carrion.Remains, order: Dictionary) -> bool:
	return _game.undertaking.is_in_the_way(one, lies, order.plan.floor) and (order.plan.place == "" or Undertaking.known(one, lies.id)[0] == Building.place(order.plan.place))


## How many of them lie where nobody lives now, as far as they know.
func _cleared(one: Civilian, order: Dictionary) -> int:
	return order.get("tried", []).filter(func(id: String) -> bool:
		var at := Undertaking.known(one, id)
		return not at.is_empty() and at[2] and _game.building.floor_of(at[0]) == order.plan.floor and at[0] != order.place).size()


## Out of that drawer, heap or pocket, and then home with it if I said so.
func _fetches(one: Civilian, life: Living, order: Dictionary) -> Dictionary:
	if not order.has("took"):
		return _try(one, life, order, "order_loot", order.place, order.x)
	if order.what == "loot" or order.found.is_empty():
		return {}
	var at := storage()
	return _try(one, life, order, "order_put_by", at[0], at[1], 2) if at else {}


## What I showed them, or null when it is not there any more.
func thing_of(order: Dictionary) -> Stash:
	if order.plan.has("body"):
		var lies := _game.carrion.called(order.plan.body)
		return lies.body if lies and lies.place == order.place and absf(lies.x - order.x) < 160.0 else null
	return _game.place_called(order.place).get_node_or_null(order.plan.thing) as Stash


## [place, x] of where my things go: the storage of the police for one of them, and else my apartment. [] when nothing fits in there.
func storage() -> Array:
	if not _game.alife.holding.is_colleague():
		var door: float = Building.ROOMS[Building.short(Game.APARTMENT)][3]
		return [Game.APARTMENT, door + (INSIDE if door < _game.building.width(Game.APARTMENT) / 2.0 else -INSIDE)]
	var drawer := _game.alife.quartermaster.with_room()
	return [(drawer.get_parent() as Node).scene_file_path, drawer.position.x] if drawer else []


func puts_by(one: Civilian) -> void:
	var order := order_of(one)
	for id: String in order.found.duplicate():
		if not id in one.pack:
			continue
		if _game.alife.holding.is_colleague():
			if not _game.alife.quartermaster.put_in(Item.new(id)):
				return # the rest comes to me
		else:
			Stash.drop(_game.place_called(one.place), Item.new(id), one.x)
		one.loses(id)
		order.found.erase(id)
		order.stored = order.get("stored", []) + [id]


## At the door that I pointed at. How it is breached is up to DeedsOfBreach.
func _at_door(one: Civilian, life: Living, order: Dictionary) -> Dictionary:
	if order.has("tried"):
		return {}
	order.tried = true
	var room: String = order.room
	var hall := Building.place(Building.ROOMS[room][1])
	var job := {}
	if order.what == "knock":
		job = _try(one, life, order, "order_knock", hall, Building.ROOMS[room][2] - Deed.ARM)
	elif DeedsOfBreach.trouble(one, room) == "":
		job = _try(one, life, order, "breach", hall, DoorBreach.stand(_game, room)[0])
	if job:
		job.merge({room = room, ordered = true, warned = true})
	return job


## Where they have to look so that nobody is left in there: [place, x], in every storey and closet of it.
func _spots_in(room: String) -> Array:
	var spots := []
	for name: String in Building.storeys(room) + Building.CLOSETS.keys().filter(func(closet: String) -> bool: return Building.home_of(closet) == room):
		if not Flats.exists(Building.place(name)):
			continue
		var level := _game.place_called(Building.place(name))
		var many := maxi(1, roundi((level.walk_to - level.walk_from) / SEES_IN_THERE))
		for i in many:
			spots.append([name, lerpf(level.walk_from, level.walk_to, (i + 0.5) / many)])
	return spots


## Whoever of those I sent in opens a locked door, or null when none of them can (any more).
func _opener(order: Dictionary) -> Civilian:
	for id: String in order.plan.team:
		var one := _game.alife.person(id) as Civilian
		if one and one.is_out() and one.is_awake() and order_of(one).get("what", "") == "clear" and order_of(one).room == order.room and not order_of(one).get("ends", false) and DeedsOfBreach.trouble(one, order.room) == "":
			return one
	return null


## One shoots the lock out while the others stand beside the door, and then all of them go in, each to another corner.
func _clears_room(one: Civilian, life: Living, order: Dictionary) -> Dictionary:
	var room: String = order.room
	if Building.home_of(Building.short(one.place)) != room and _game.is_locked(room):
		var opener := _opener(order)
		var hall := Building.place(Building.ROOMS[room][1])
		var stands := DoorBreach.stand(_game, room)
		if opener == null:
			return {}
		if opener == one:
			var opens := _try(one, life, order, "breach", hall, stands[0])
			if opens:
				opens.merge({room = room, ordered = true, warned = true})
			return opens
		var waits := _try(one, life, order, "order_stack", hall, stands[0] - stands[1] * BEHIND * maxi(1, order.plan.team.find(one.id_of())))
		if waits:
			waits.room = room
		return waits
	var left: Array = order.get("sweeps", [])
	order.erase("sweeps")
	if left and int(left[2]) < TRIES: # a fight or something else came between
		order.stops.append(left)
	elif left:
		order.shared.missed = true
	while order.stops:
		order.stops.sort_custom(func(a: Array, b: Array) -> bool:
			return Deed.distance(life, one, Building.place(a[0]), a[1]) < Deed.distance(life, one, Building.place(b[0]), b[1]))
		var spot: Array = order.stops.pop_front()
		var job := _try(one, life, order, "order_sweep", Building.place(spot[0]), spot[1], order.stops.size() + TRIES * 4)
		if job:
			order.sweeps = [spot[0], spot[1], (int(spot[2]) if spot.size() > 2 else 0) + 1]
			return job
		order.shared.missed = true
	return {}


## From the deed: they stood there and looked around.
func has_swept(one: Civilian) -> void:
	var order := order_of(one)
	order.get("saw", {})[Building.short(one.place)] = true
	order.erase("sweeps")


## People stay out of closets, but whoever searches a room for hostiles has to look in there as well.
func goes_into(who: Object, closet: String) -> bool:
	var order := order_of(who) if who is Civilian else {}
	return order.get("what", "") == "clear" and order.room == Building.home_of(Building.short(closet))


func still_opens(one: Civilian) -> bool:
	return order_of(one).get("what", "") == "clear" and _opener(order_of(one)) != null


## The first of them tells me, and the others only that it is true.
func _what_was_in_there(one: Civilian, order: Dictionary) -> String:
	var shared: Dictionary = order.get("shared", {})
	if shared.has("told"):
		return (OrdersTalk.FOUGHT_TOO if shared.has("fought") else OrdersTalk.CLEAR_TOO).pick_random()
	shared.told = true
	return OrdersTalk.cleared(one, order)


## Only the generator of a floor, whatever the lamps there do.
func _engine(one: Civilian, life: Living, order: Dictionary) -> Dictionary:
	var engine := Sweep.engine_at(_game.building.floor_of(order.place))
	if one.place == Building.place(engine[0]) and _game.building.is_engine_on(_game.building.floor_of(order.place)):
		order.fixed = order.saw.get("engine", "runs") != "runs" or order.get("fixed", false)
		order.saw.engine = "runs"
	return {} if order.saw.get("engine", "") == "runs" else _at_engine(one, life, order, engine)


## Whether they take it with them. For the power that is what the hall switch takes, or a plug for the
## generator or what makes one, and no more than that.
func wants_thing(one: Civilian, id: String) -> bool:
	var order := order_of(one)
	if not order.what in ["power", "engine"]:
		return id in ALL[order.what].get("ids", []) and order.found.size() < _many(order)
	if _lacks_scrap(order):
		return id == JunctionBox.SCRAP and one.pack.count(id) < JunctionBox.MENDS[id] or id in Toolbox.ITEMS and Toolbox.uses(one) == 0
	return Plugs.wants(one, id, order.saw.get("engine", "") == "wrecked")


## The generator is all right, or does not matter yet, and the switch of the hall is broken.
func _lacks_scrap(order: Dictionary) -> bool:
	return order.saw.get("box", "") == "broken" and not order.saw.get("engine", "") in ["no plug", "wrecked"]


func has_enough(one: Civilian) -> bool:
	var order := order_of(one)
	if order.is_empty():
		return true
	return _has_part(one, order) if order.what in ["power", "engine"] else order.found.size() >= _many(order)


func _has_part(one: Civilian, order: Dictionary) -> bool:
	return JunctionBox.means(one) != "" if _lacks_scrap(order) else has_plug(one, order.saw.get("engine", "") == "wrecked")


## One in the bag, or what it takes to make it. `wrecked`: and what the generator needs besides.
static func has_plug(one: Civilian, wrecked := false) -> bool:
	return Plugs.source(one, wrecked) != ""


# --- the power -------------------------------------------------------------------------------------------------------------------

## They go from the lamp that is dark back to where its power comes from, and look at each part themselves: the hall, its
## switch, the generator, and the cabinets on 26. What they saw is in `saw`: light "on" or "dark", box "good", "broken", "again",
## "wire" or "dead", engine and mains what they were found to be. After whatever they put right they look at the lamps again.
func _looks(one: Civilian, life: Living, order: Dictionary) -> void:
	var hall := _hall_of(order.place)
	var number := _game.building.floor_of(hall)
	var saw: Dictionary = order.saw
	var engine := Sweep.engine_at(number)
	if one.place == hall:
		var box := _game.dangers.box_for(hall)
		saw.light = "on" if _game.building.has_power(hall) else "dark" # that can be seen from anywhere in it
		if saw.light == "on":
			saw.box = "good"
		elif box and absf(one.x - box.position.x) < 2.0 * Deed.ARM and order.times.has("power " + hall):
			saw.dead = not _game.building.live.get(number, false)
			saw.box = "wire" if not (Deeds.of("power") as DeedsOfLight.Power)._wires(life, one, box, true).is_empty() else ("good" if box.plug else ("broken" if life.needs_scrap else "again"))
	elif engine and one.place == Building.place(engine[0]) and _game.building.is_engine_on(number): # and that can be heard
		knows_engine(one, "runs")
	elif one.place == MainPower.path():
		saw.mains = "good" if _game.mains.carries(number) else "broken"


func _power(one: Civilian, life: Living, order: Dictionary) -> Dictionary:
	var hall := _hall_of(order.place)
	var saw: Dictionary = order.saw
	var box := _game.dangers.box_for(hall)
	var engine := Sweep.engine_at(_game.building.floor_of(hall))
	var state: String = saw.get("engine", "")
	if not saw.has("light"):
		return _try(one, life, order, "order_look", hall, _beside_door(order.place, hall), TRIES_POWER)
	if saw.light == "on":
		if engine.is_empty() or state == "runs" or not _game.blackout.has_mains(_game.building.floor_of(hall)):
			return _switch(one, life, order)
	elif box and saw.get("box", "") == "":
		var job := _at_box(one, life, order, hall, box)
		if job:
			return job
		saw.box = "no way"
		saw.dead = true # all that is left to look at
	if saw.get("box", "") == "wire":
		return {}
	if engine and state != "runs": # the box gets nothing, or there is none, or it is no use before that
		if saw.light == "on" or box == null or saw.get("dead", false):
			return _at_engine(one, life, order, engine)
	if saw.light == "on":
		return {}
	if box and saw.get("box", "") in ["broken", "again"]:
		return _at_box(one, life, order, hall, box) if saw.box == "again" or JunctionBox.means(one) else _room_to_search(one, life, order, ROOMS_FOR_PLUG)
	if saw.get("box", "") == "no way" or saw.has("mains"):
		return {}
	var which := MainPower.cabinet_for(_game.building.floor_of(hall)) if MainPower.exists() else -1
	var up := _try(one, life, order, "mains", MainPower.path(), _game.mains.x_of(which) - Deed.ARM) if which >= 0 else {} # nothing else is left
	if up.is_empty():
		saw.mains = "no way"
	return up


## Where a room leads to the hall, so that they need not go farther than they have to.
func _beside_door(place: String, hall: String) -> float:
	var room := Building.home_of(Building.short(place))
	return Building.ROOMS[room][2] if place != hall and Building.ROOMS.has(room) and Building.place(Building.ROOMS[room][1]) == hall else _game.building.width(hall) / 2.0


func _at_box(one: Civilian, life: Living, order: Dictionary, hall: String, box: JunctionBox) -> Dictionary:
	return _try(one, life, order, "power", hall, box.position.x - Deed.ARM, TRIES_POWER)


## To the generator, or for what it lacks. When they cannot get in, they go and see at the door whether that is why.
func _at_engine(one: Civilian, life: Living, order: Dictionary, engine: Array) -> Dictionary:
	var saw: Dictionary = order.saw
	var state: String = saw.get("engine", "")
	if state in ["no plug", "wrecked"] and not has_plug(one, state == "wrecked"):
		return _room_to_search(one, life, order, ROOMS_FOR_PLUG)
	var job := _try(one, life, order, "order_engine", Building.place(engine[0]), engine[1] - Deed.ARM, TRIES_POWER)
	if job or state != "" or not Building.ROOMS.has(engine[0]):
		return job
	var hall := Building.place(Building.ROOMS[engine[0]][1])
	var door: float = Building.ROOMS[engine[0]][2]
	if one.place != hall or absf(one.x - door) > 2.0 * Deed.ARM:
		job = _try(one, life, order, "order_look", hall, door - Deed.ARM)
	if job.is_empty():
		saw.engine = "locked" if one.place == hall and _game.is_locked(engine[0]) else "no way"
	return job


## The lamps of the hall burn. In the room where they were asked it may still be nothing but the switch.
func _switch(one: Civilian, life: Living, order: Dictionary) -> Dictionary:
	if order.place == _hall_of(order.place) or not _game.building.has_power(order.place):
		return {}
	for node: Node in _game.place_called(order.place).get_children():
		if node is LightSwitch and node.on_wall and node.leaves_dark():
			return _try(one, life, order, "order_switch", order.place, node.position.x, TRIES_POWER)
	return {}


## Whatever they put right may be all that was wrong.
func _looks_again(order: Dictionary, was_wrong := true) -> void:
	if was_wrong:
		order.fixed = true
	order.saw.erase("light")
	order.saw.erase("mains")
	order.saw.erase("dead")
	if order.saw.get("box", "") != "good":
		order.saw.erase("box")


func knows_engine(one: Civilian, what: String) -> void:
	var order := order_of(one)
	if order:
		var was: String = order.saw.get("engine", "")
		if what == "runs" and was != "runs":
			_looks_again(order, was != "")
		order.saw.engine = what


## The switch of the hall works, and it is on.
func lit_hall(one: Civilian) -> void:
	if order_of(one).get("what", "") == "power":
		_looks_again(order_of(one))


## The cabinets on 26 are whole again.
func mended_mains(one: Civilian) -> void:
	if order_of(one).get("what", "") == "power":
		_looks_again(order_of(one))


# --- afterwards -------------------------------------------------------------------------------------------------------------------

func _is_done(one: Civilian) -> void:
	var order := order_of(one)
	var about: Dictionary = _game.alife.partners.with[one.id_of()]
	if order.what == "cell":
		_end(one)
		_game.alife.arrests.is_back_from_cell(one, order)
		return
	if order.has("plan") and order.plan.has("covers") and not order.has("saw_it") and not _is_hurt(one): # nothing to tell: they walk behind me again
		_end(one)
		sent.erase(one.id_of())
		return
	about.tells = _result(one, order)
	_end(one)
	if order.get("stocks", ""): # that was for the storage of the base, and they go back to what they did before
		_game.alife.quartermaster.is_back(one, order.stocks, about.get("brings", []).filter(func(id: String) -> bool: return id in one.pack))
		sent.erase(one.id_of())
		_game.alife.partners.drop(one)
		return
	about.waits = -PATIENCE
	if order.has("plan"): # it may take me longer than that to be there
		var stays := _new_order("stay", one.place, one.x)
		stays.waiting = order.plan.after
		stays.until = _game.traces.now() + WAITS_FOR_ME if order.back else INF
		about.order = stays


func _result(one: Civilian, order: Dictionary) -> String:
	if order.get("scared", false):
		return OrdersTalk.SCARED.pick_random()
	if order.get("hurt", false):
		return OrdersTalk.HURT_BACK.pick_random()
	if order.has("plan") and _never_got_there(order):
		var to: String = order.get("room", order.plan.place)
		var is_shut: bool = Building.ROOMS.has(to) and _game.is_locked(to)
		return (OrdersTalk.LOCKED if is_shut else OrdersTalk.BLOCKED).pick_random() % OrderPlan.full_name(order.plan.floor, to)
	match order.what:
		"scout":
			(_game.alife.partners.with[one.id_of()] as Dictionary).scouted = order.saw.keys()
			return OrdersTalk.scouted(one, order)
		"bodies":
			if order.plan.has("body"):
				return (OrdersTalk.BODY_DONE if _cleared(one, order) else OrdersTalk.BODY_NOT).pick_random()
			return OrdersTalk.bodies(_cleared(one, order), order.tried.size() if order.has("tried") else 0)
		"loot", "take_home":
			if not order.has("took"):
				return OrdersTalk.CANNOT_GET_THERE.pick_random()
			if order.has("stored"):
				return (OrdersTalk.STORED_BASE if _game.alife.holding.is_colleague() else OrdersTalk.STORED_HOME).pick_random() % OrdersTalk.things(order.stored)
			if order.found.is_empty():
				return OrdersTalk.EMPTY.pick_random()
			if order.what == "take_home":
				return OrdersTalk.NOT_STORED.pick_random()
		"clear": return _what_was_in_there(one, order)
		"breach": return (OrdersTalk.BREACHED_NOT if _game.is_locked(order.room) else OrdersTalk.BREACHED).pick_random()
		"knock": return (OrdersTalk.SOMEBODY_IN if order.get("answered", false) else OrdersTalk.NOBODY_IN).pick_random()
		"return", "patrol": return OrdersTalk.SAW_IT.pick_random() % order.saw_it if order.has("saw_it") else OrdersTalk.QUIET.pick_random()
		"engine": return OrdersTalk.engine(order, _has_part(one, order))
		"power": return OrdersTalk.power(order, _has_part(one, order))
		"stairs": return (OrdersTalk.STAIRS_NOT if _game.building.barricade_shut else OrdersTalk.STAIRS_DONE).pick_random()
		"board":
			var planks := boards(order.place)
			return (OrdersTalk.BOARDS_DONE if planks and planks.is_up() else OrdersTalk.BOARDS_NOT).pick_random()
		"uv": return (OrdersTalk.UV_DONE if order.get("fixed", false) else OrdersTalk.UV_NOT).pick_random()
	var found: Array = order.found.filter(func(id: String) -> bool: return id in one.pack)
	return OrdersTalk.FOUND.pick_random() % OrdersTalk.things(found) if found else (OrdersTalk.NO_WAY if order.rooms.is_empty() else OrdersTalk.FOUND_NOTHING).pick_random()


func _never_got_there(order: Dictionary) -> bool:
	match order.what:
		"patrol": return not order.get("went", false)
		"clear": return order.saw.is_empty()
		"scout", "bodies": return order.saw.is_empty() and order.get("tried", []).is_empty()
		"return": return order.get("blocked", false)
	return order.has("area") and order.rooms.is_empty()


## For all who come along, seen or not.
func run(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY
	_sees_who_is_back()
	for one: Folk in _game.alife.partners.all():
		if one.is_in_fight() and order_of(one).get("what", "") == "clear" and Building.home_of(Building.short(one.place)) == order_of(one).room:
			order_of(one).get("shared", {}).fought = true
		if not one is Civilian or not one.is_awake() or one.is_in_fight() or one.is_talking():
			continue
		var about: Dictionary = _game.alife.partners.with[one.id_of()]
		var order := order_of(one)
		if order.has("plan"):
			_remembers_it(one, order)
		if order.get("what", "") == "stay" and _stops_waiting(one, about, order):
			continue
		if order.get("what", "") == "stay" and one.mind.senses.has(Mind.IT) and not _game.mimic.looks_human() and about.get("warned", -INF) < _game.traces.now() - WARNS_AGAIN:
			about.warned = _game.traces.now()
			one.say(FavorsTalk.WARNS.pick_random(), "", 0.0)
		elif (about.get("tells", "") or about.get("brings", [])) and not is_at_work(one) and _is_with_me(one):
			_reports(one, about)
		elif not one is Officer:
			_minds_needs(one)


## Where that thing was when they noticed it, for what they say afterwards.
func _remembers_it(one: Civilian, order: Dictionary) -> void:
	if order.what == "scout" and _game.building.floor_of(one.place) == order.plan.floor:
		_remembers_people(one, order)
	if order.what == "clear" and Building.home_of(Building.short(one.place)) == order.room:
		_remembers_people(one, order)
	if not one.mind.senses.has(Mind.IT) or _game.mimic.looks_human():
		return
	var short := Building.short(one.mind.senses.last_known(Mind.IT).get("place", ""))
	if short in Building.HALLS.get(_game.building.floor_of(Building.place(short)), []) or Building.ROOMS.has(short):
		order.saw_it = OrderPlan.full_name(_game.building.floor_of(Building.place(short)), short)


## Whoever they came across there, as they looked at that moment. The false ones are people like all others until their face is open.
func _remembers_people(one: Civilian, order: Dictionary) -> void:
	var far := SEES_LIT if _game.building.has_power(one.place) else SEES_DARK
	for other: Person in _game.alife.everybody() + _game.converts.alive():
		if other == one or other.id_of() in order.plan.get("team", []) or other.place != one.place or absf(other.x - one.x) > far or not one.mind.senses.is_open(other.x) or other is Convert and (other as Convert).is_open():
			continue
		order.get_or_add("met", {})[other.id_of()] = other.called if Names.knows(other) else OrdersTalk.somebody(Names.describe(other))


## The hours of a guard are over, or they cannot get there, or I have not come for too long. True when they do something else now.
func _stops_waiting(one: Civilian, about: Dictionary, order: Dictionary) -> bool:
	if order.has("plan") and (_is_over(order) or _has_covered(order) or order.get("blocked", false) or _is_hurt(one)):
		order.what = "return"
		if not order.get("blocked", false):
			order.until = _game.traces.now() # nothing is left but the way back
		if order.back.is_empty() and not order.get("blocked", false):
			_is_done(one)
		return true
	if order.has("waiting") and _is_over(order):
		_put_down(one)
		_game.alife.partners.drop(one)
		return true
	return false


## Whoever stands before me again is not missing, dead or alive.
func _sees_who_is_back() -> void:
	for id: String in sent.keys():
		var one := _game.alife.person(id)
		if one == null or one.place != _here() or absf(one.x - _game.survivor.world_x) > TELLS_FROM or not is_order_over(one):
			continue
		sent.erase(id)


func is_order_over(one: Folk) -> bool:
	return not one.is_out() or not order_of(one).has("plan") and not (_game.alife.partners.with.get(one.id_of(), {}) as Dictionary).has("tells")


func _is_with_me(one: Civilian) -> bool:
	return one.place == _here() and absf(one.x - _game.survivor.world_x) < TELLS_FROM and one.mind.senses.has("player") and Conversation.current(_game) == null and _game.alife.partners.keeps(one)


func _reports(one: Civilian, about: Dictionary) -> void:
	one.look_at_survivor()
	var things: Array = about.get("brings", []).filter(func(id: String) -> bool: return id in one.pack)
	one.say(about.get("tells", "") if about.get("tells", "") else OrdersTalk.FOUND.pick_random() % OrdersTalk.things(things), "", 0.0)
	for hall: String in about.get("scouted", []):
		scouted[hall] = _game.traces.now()
	about.erase("scouted")
	about.erase("tells")
	about.erase("brings")
	about.waits = 0.0
	for id: String in things:
		if one.loses(id):
			one.hand_over(id)
	sent.erase(one.id_of())
	var after: String = order_of(one).get("waiting", "")
	if after in ["me", "flat"]: # with me again
		about.erase("order")
	elif after == "base" and _has_post(one):
		_game.alife.partners.drop(one)


## Whoever starves or cannot stand any more goes, and so does whoever has had enough of me.
func _minds_needs(one: Civilian) -> void:
	var why := []
	if one.living()._is_starving(one):
		why = OrdersTalk.LEAVES_HUNGRY
	elif one.needs.levels.rest < TOO_TIRED:
		why = OrdersTalk.LEAVES_TIRED
	elif one.mind.opinions.of("player") < 0.0:
		why = OrdersTalk.LEAVES_ANGRY
	if why:
		_put_down(one)
		_game.alife.partners.drop(one)
		one.say(why.pick_random(), "", 0.0)


## Before they go for good: what they found for me lies there.
func _put_down(one: Civilian) -> void:
	var about: Dictionary = _game.alife.partners.with.get(one.id_of(), {})
	if about.is_empty():
		return
	_end(one)
	for id: String in about.get("brings", []):
		if one.loses(id):
			Stash.drop(_game.place_called(one.place), Item.new(id), one.x + 24.0)
	about.erase("brings")


# --- staying ----------------------------------------------------------------------------------------------------------------------

## They stand where I told them to, and look both ways. True as long as that is what they do.
func stays(one: Civilian, delta: float) -> bool:
	var order := order_of(one)
	if order.get("what", "") != "stay":
		return false
	if one.place != order.place or absf(one.x - order.x) > ON_SPOT:
		if one.living().band.travel(one, order.place, order.x, Person.WALKS, delta) and one.place != order.place:
			order.blocked = true
			order.place = one.place # no way back there
			order.x = one.x
		return true
	_game.alife.partners._stands(one)
	order.turns = order.get("turns", 0.0) + delta
	if order.turns > TURNS_EVERY and one.does == Soldier.Does.STANDS:
		order.turns = 0.0
		one.facing = -1.0 if one.facing > 0.0 else 1.0
	return true


# --- hours at once ----------------------------------------------------------------------------------------------------------------

## One step of it, unseen. True when they are at something, and not with me.
func at_once(one: Civilian, hours: float) -> bool:
	if order_of(one).is_empty():
		return false
	if is_at_work(one):
		var life := one.living()
		life.stop()
		var job := _job(one, life)
		if job.is_empty():
			_is_done(one)
			return false
		var room := Building.home_of(Building.short(job.place))
		if Building.ROOMS.has(room) and not room in life.band.keys() and _game.is_locked(room):
			if life.may_pick(room):
				life.pick_open(room)
			else:
				life.band.break_in(room)
				life.kicked_at = _game.traces.now()
		_game.place_called(job.place)
		Deeds.of(job.deed).at_once(life, one, job)
		one.enter(job.place, clampf(job.x, 40.0, _game.building.width(job.place) - 40.0))
	elif order_of(one).has("plan") and one.place != order_of(one).place:
		var order := order_of(one)
		if one.living().band.is_way_to(order.place, order.x):
			one.enter(order.place, order.x)
		else:
			order.blocked = true
	one.does = Soldier.Does.STANDS
	one.pass_time(hours)
	one.have_meals()
	return true
