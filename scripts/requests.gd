class_name Requests
extends RefCounted
## What the survivor asks of somebody about where they are (`game.requests`): which apartment they stay in, to stay inside, to
## come over and talk, and to leave. All of it is part of the usual conversation, see `talk_of`. Whether they do
## it is up to them: it depends on what they think of the survivor, how they are, and who they are. Words are in RequestsTalk.
##
## Leaving is KeepOut and DeedsOfLeaving, the same as after a threat, and the rough way is Threat itself. A guest is the deed
## Guest in DeedsOfPeople. What only looks like a person is asked the same things, and an invitation tells it where I live.

## From 0 to 1, for somebody who neither likes nor dislikes the survivor, and what one point of opinion adds.
const STAYS_IN := 0.4
const LEAVES := 0.4
const COMES := 0.3
const PER_POINT := 0.012
## So much is left of LEAVES where they live on that floor.
const AT_HOME := 0.2
## Hours: how long they stay in, how long they keep away, how long an invitation stands, how long a no stays a no, and how
## long a guest keeps away afterwards.
const INSIDE_FOR := 8.0
const AWAY_FOR := 12.0
const STANDS_FOR := 2.0
const MEANS_IT := 1.5
const NOT_AGAIN := 3.0

var _game: Game


func _init(game: Game) -> void:
	_game = game


## Residents, and what only looks like one. Officers and soldiers have their own words.
static func can_ask(one: Person) -> bool:
	return one.mind != null and (one is Civilian and not one is Officer and one.living() and not one.is_robbing_me() or one is Convert and not one is TurnedSoldier)


## The tree of a conversation with these in it.
func talk_of(one: Person, tree: Dictionary) -> Dictionary:
	if not can_ask(one) or tree.is_empty():
		return tree
	var asks := func(what: Callable) -> Callable: return func() -> Dictionary: return Topic.reply("requests", what, one)
	var here := func() -> bool: return is_guest(one)
	var lives_here := func() -> bool: return _game.favors.is_roommate(one)
	var elsewhere := func() -> bool: return not here.call() and not lives_here.call()
	return Topic.new(tree, "requests", RequestsTalk.of(one, "back"), [
		{say = "Which apartment do you stay in?", topic = "Ask", once = _trust.bind(one), do = asks.call(home), "if" = func() -> bool: return not lives_here.call()},
		{say = "It's not safe out here. Stay inside.", topic = "Suggest", do = asks.call(stay_inside), "if" = func() -> bool: return not here.call()},
		{say = "words", police = ArrestTalk.REST, topic = "Suggest", do = asks.call(func(who: Person) -> Array: return _game.alife.arrests.sends_to_base(who)), "if" = func() -> bool: return _game.alife.arrests.can_send(one)},
		{say = "Come to my apartment. We can talk there.", topic = "Suggest", do = asks.call(invite), "if" = func() -> bool: return elsewhere.call() and has_home()},
		{say = "I need to be alone now. Could you go?", topic = "Demand", do = asks.call(see_out), "if" = here},
		{say = "You can't live with me any more.", topic = "Demand", do = asks.call(_game.favors.move_out), "if" = lives_here},
		{say = "Could you stay off this floor for a while? Please.", topic = "Demand", do = asks.call(leave), "if" = elsewhere},
		{say = "Get lost. Now.", topic = "Demand", do = get_rough.bind(one), "if" = func() -> bool: return is_guest(one) or one.can_be_threatened()},
	]).tree


func has_home() -> bool:
	return Flats.exists(Building.place(Flats.HOME)) and Building.ROOMS.has(Flats.HOME)


func is_guest(one: Person) -> bool:
	return Band._is_theirs(one.place) and not _game.favors.is_roommate(one)


# --- what they say to it: [words, whether the talk is over] ----------------------------------------------------------------

## How much of it they tell goes by what they think of the survivor.
func _trust(one: Person) -> String:
	var likes := one.mind.opinions.of("player")
	return "home %s" % ("friend" if likes >= Opinions.LIKES else ("foe" if likes <= Opinions.DISLIKES else "stranger"))


## Where somebody sleeps is worth something to whoever wants to rob them.
func home(one: Person) -> Array:
	if one is Convert:
		return [RequestsTalk.of(one, "home")]
	var who := one as Civilian
	var room := who.living().band.home
	if room == "":
		return [RequestsTalk.NO_HOME.pick_random()]
	if who.lies_to_me():
		return [RequestsTalk.HOME.pick_random() % _wrong_room(who)]
	var likes := who.mind.opinions.of("player")
	if likes >= Opinions.LIKES:
		who.memory.told_home = room
		return [RequestsTalk.HOME.pick_random() % Building.ROOMS[room][0]]
	if likes <= Opinions.DISLIKES:
		return [RequestsTalk.HOME_REFUSED.pick_random()]
	return [RequestsTalk.HOME_FLOOR.pick_random() % _game.building.floor_of(Building.place(room))]


## Always the same one.
func _wrong_room(who: Civilian) -> String:
	var rooms := Building.ROOMS.keys().filter(func(room: String) -> bool: return Building.is_apartment(room) and not who.living().is_mine(room) and room != Flats.HOME and str(Building.ROOMS[room][0]).is_valid_int())
	return Building.ROOMS[rooms[absi(hash(who.id_of())) % rooms.size()]][0]


func stay_inside(one: Person) -> Array:
	if one is Convert:
		return [RequestsTalk.of(one, "inside")]
	var who := one as Civilian
	var life := who.living()
	if life.band.home == "":
		return [RequestsTalk.INSIDE_WHERE.pick_random()]
	if is_told_inside(who):
		return [RequestsTalk.INSIDE_AGREED.pick_random()]
	if life.meals() == 0 and who.needs.levels.food < 0.6:
		return [RequestsTalk.INSIDE_HUNGRY.pick_random()]
	if not _agrees(who, "inside", STAYS_IN + (life.caution() - 0.5) * 0.8 + who.mind.sure_of(Mind.IT) * 0.4):
		return [RequestsTalk.INSIDE_NO.pick_random()]
	who.memory.told_inside = _game.traces.now() + INSIDE_FOR
	who.mind.opinions.remember("warned", "player")
	life.choose()
	return [RequestsTalk.INSIDE_YES.pick_random()]


## By the survivor, or by the soldiers who will come back, see LastMan. Hunger and thirst count for more, see Living.
func is_told_inside(one: Person) -> bool:
	return maxf(one.memory.get("told_inside", 0.0), one.memory.get("army_told", 0.0)) > _game.traces.now()


func invite(one: Person) -> Array:
	if one is Convert:
		one.is_invited()
		return [RequestsTalk.of(one, "invited"), true]
	var who := one as Civilian
	var life := who.living()
	if is_invited(who):
		return [RequestsTalk.COMES_ALREADY.pick_random(), true]
	if who.mind.keep_out.bars(Building.place(Flats.HOME)):
		return [RequestsTalk.WAS_THERE.pick_random()]
	if who.mind.is_afraid() or who.mind.sure_of(Mind.IT) > 0.5:
		return [RequestsTalk.TOO_AFRAID.pick_random()]
	var likes := who.mind.opinions.of("player")
	if likes <= Opinions.DISLIKES or not _agrees(who, "invited", COMES + (who.anxiety - Company.AT_FIRST) * 0.8 - (0.3 if who.mind.knows_that("faces") and likes < Opinions.LIKES else 0.0)):
		return [RequestsTalk.COMES_NOT.pick_random()]
	if not life.band.is_way_to(_door()[0], _door()[1]):
		return [RequestsTalk.NO_WAY.pick_random()]
	who.memory.invited = _game.traces.now() + STANDS_FOR
	who.memory.erase("told_inside")
	who.memory.erase("guest_since")
	life.choose()
	return [RequestsTalk.COMES.pick_random() % Building.ROOMS[Flats.HOME][0], true]


func is_invited(one: Person) -> bool:
	return one.memory.get("invited", 0.0) > _game.traces.now()


## In front of the survivor's apartment: [hall, x].
func _door() -> Array:
	var room: Array = Building.ROOMS[Flats.HOME]
	return [Building.place(room[1]), room[2] - Deed.ARM]


func leave(one: Person) -> Array:
	if one is Convert:
		return [RequestsTalk.of(one, "leave")]
	var who := one as Civilian
	var at_home := Threat.lives_here(who)
	if not _agrees(who, "leave", LEAVES - (float(who.data.temper) - 0.3) * 0.4, AT_HOME if at_home else 1.0):
		return [(RequestsTalk.LEAVES_NOT_HOME if at_home else RequestsTalk.LEAVES_NOT).pick_random()]
	return [RequestsTalk.LEAVES.pick_random(), true] if who.goes_away(true, AWAY_FOR, true) else [RequestsTalk.NO_WAY.pick_random()]


func see_out(one: Person) -> Array:
	if one is Convert:
		one._leave_door()
		return [RequestsTalk.of(one, "leave"), true]
	end_visit(one as Civilian)
	one.living().is_sent_away()
	return [RequestsTalk.SEES_OUT.pick_random(), true]


## They go, and do not come again right away.
func end_visit(who: Civilian) -> void:
	who.memory.erase("invited")
	who.memory.erase("guest_since")
	who.mind.keep_out.stay_out_of(Building.place(Flats.HOME), "player", NOT_AGAIN)


## The other way to ask. In my own apartment that is a yell, anywhere else a threat, see Threat.
func get_rough(one: Person) -> void:
	(func() -> void:
		if Band._is_theirs(one.place):
			Threat.yell(_game)
		elif one.can_be_threatened():
			one.threaten(_game)).call_deferred() # once this talk is over


## A no holds for a while, so that asking again does not help.
func _agrees(who: Civilian, what: String, likely: float, share := 1.0) -> bool:
	var now := _game.traces.now()
	var no: Dictionary = who.memory.get_or_add("no_to", {})
	if now - no.get(what, -INF) < MEANS_IT:
		return false
	if randf() < clampf((likely + who.mind.opinions.of("player") * PER_POINT) * share, 0.0, 0.97):
		return true
	no[what] = now
	return false
