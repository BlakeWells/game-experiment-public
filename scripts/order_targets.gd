class_name OrderTargets
extends RefCounted
## What can be ordered about whatever the mouse is on, for OrdersMenu: somebody, a door, a cabinet, things on the floor, a body, the
## furniture on the stairs, a switch or a generator, and else the spot itself and the floor around. Orders carries it out.
##
## A target is {kind, title, x, whom, ...}: `whom` are those it is said to. Work for one is done by the first of them (`doer`).

## From the middle of a door to its side, and how tall it is.
const DOOR := Vector2(30.0, 150.0)
## Orders for which I say who goes.
const GO_IN := ["clear", "supplies"]

var _game: Game


func _init(game: Game) -> void:
	_game = game


# --- what is there ---------------------------------------------------------------------------------------------------------------

## People come first, but for whoever only stands beside a door or a cabinet that the mouse is right on.
func at_mouse() -> Dictionary:
	var one := _game.alife.shouts.target(true)
	var things := _game.pointing.things_at(_game, _game.aim) + _doors_at(_game.aim)
	if one and _is_mine(one) and things.any(func(thing: Interactable) -> bool: return not _of(thing).is_empty()): # they stand in front of what I mean
		one = null
	if one and not Shouts.is_down(one) and absf(Alife.x_of(one) - _game.aim.x) > 14.0 and things.any(func(thing: Interactable) -> bool: return not _of(thing).is_empty()):
		one = null
	if one:
		return _somebody(one)
	for thing: Interactable in things:
		var found := _of(thing)
		if found:
			found.whom = with_me(found.x)
			return found
	var x := clampf(_game.aim.x, _game.level.walk_from + 20.0, _game.level.walk_to - 20.0)
	var whom := with_me(x)
	return {kind = "ground", x = x, whom = whom, title = ", ".join(whom.map(func(one: Folk) -> String: return OrderScreen._short_name(Names.shown(one))))}


## Doors are found in the dark as well: they are large, and I walk along them.
func _doors_at(at: Vector2) -> Array:
	return _game.level.get_children().filter(func(node: Node) -> bool: return node is RoomDoor and absf(node.global_position.x - at.x) < DOOR.x and at.y < _game.level.feet_y + 6.0 and at.y > _game.level.feet_y - DOOR.y)


func _is_mine(one: Object) -> bool:
	return one is Civilian and not Shouts.is_down(one) and (_game.alife.partners.has(one) or _game.alife.orders.takes_orders(one))


func _somebody(one: Object) -> Dictionary:
	var is_mine := _is_mine(one)
	return {kind = "mate" if is_mine else "person", person = one, x = Alife.x_of(one), whom = [one] if is_mine else [], title = OrdersMenu.name_of(one)}


## Those who hear me here, whoever is free first, and then the nearest.
func with_me(x: float) -> Array:
	var orders := _game.alife.orders
	var all := orders.who_is_here().filter(func(one: Folk) -> bool: return one.place == _here() and one.is_awake() and one.is_fit() and not one.is_in_fight())
	all.sort_custom(func(a: Folk, b: Folk) -> bool:
		var busy := orders.is_at_work(a)
		return absf(a.x - x) < absf(b.x - x) if busy == orders.is_at_work(b) else not busy)
	return all


## Those who come along with me and hear me here. While nobody does, whoever takes orders.
func squad(target: Dictionary) -> Array:
	var all := with_me(target.x)
	var mine := all.filter(_game.alife.partners.has)
	return mine if mine else all


func _of(thing: Interactable) -> Dictionary:
	var x := thing.global_position.x
	if thing is Corpse:
		for lies in _game.carrion.all():
			if lies.body == thing:
				return {kind = "body", x = x, body = lies.id, title = "A body"}
		return {}
	if thing is StairHeap:
		return {kind = "stairs", x = x, title = "Furniture on the stairs"} if _game.alife.orders.can_be_given("stairs", []) else {}
	if thing is JunctionBox:
		return {kind = "power", x = x, title = "Hall switch"}
	if thing is Generator:
		return {kind = "engine", x = x, title = "Generator"}
	if thing is RoomDoor:
		return _door(thing)
	var stash := thing as Stash if thing is Stash else thing.searchable()
	if stash == null or stash.on_floor and stash.is_bare():
		return {}
	return {kind = "box", x = stash.global_position.x, thing = String(stash.name), on_floor = stash.on_floor, called = "that" if stash.on_floor else "that " + stash.what, title = stash.seen_as()}


## From the hall, or from the room behind it.
func _door(door: RoomDoor) -> Dictionary:
	var room := Building.short(door.leads_to)
	var here := Building.home_of(Building.short(_here()))
	if not Building.ROOMS.has(room):
		if not Building.ROOMS.has(here) or room != Building.ROOMS[here][1]:
			return {}
		room = here
	elif Building.place(Building.ROOMS[room][1]) != _here():
		return {}
	var called := OrderPlan.called(_floor(), room)
	return {kind = "door", x = door.global_position.x, room = room, inside = room == here, called = called, title = "Door of " + called}


func _here() -> String:
	return _game.level.scene_file_path


func _floor() -> int:
	return _game.building.floor_of(_here())


# --- what can be done about it -----------------------------------------------------------------------------------------------------

## [id, words, why not] for each.
func rows(target: Dictionary) -> Array:
	var all := []
	match target.kind:
		"person": return _about_somebody(target.person)
		"door": all = _about_door(target)
		"box":
			all = [["loot", "PICK THAT UP FOR ME" if target.on_floor else "SEARCH IT, BRING ME EVERYTHING", ""], ["take_home", "TAKE IT TO THE BASE" if _has_base() else "TAKE IT TO MY APARTMENT", ""]]
		"body":
			all = [["loot", "SEARCH THE BODY", ""], ["take_home", "TAKE WHAT IT HAS TO THE BASE" if _has_base() else "TAKE WHAT IT HAS TO MY PLACE", ""], ["bodies", "TAKE THE BODY AWAY", ""]]
		"stairs": all = [["stairs", "CLEAR THE STAIRS", ""]]
		"power": all = [["power", "GET THE POWER ON", ""]]
		"engine": all = [["engine", "FIX THE GENERATOR", ""]]
		_: return _about_here(target)
	return all + [["guard", "GUARD THIS SPOT" if target.kind != "door" else "GUARD THIS DOOR", ""], _follow(target), ["screen", "ANOTHER FLOOR, MORE", ""]]


func _about_door(target: Dictionary) -> Array:
	var all := []
	if not target.inside:
		if Deeds.of("breach"):
			all.append(["breach", "BREACH THE DOOR", _why_no_breach(target)])
		all.append(["clear", "SEARCH THE ROOM FOR HOSTILES", _why_no_clear(target)])
		if target.room != Flats.HOME:
			if Building.is_apartment(target.room):
				all.append(["knock", "KNOCK", ""])
			all.append(["supplies", "SEARCH THE ROOM FOR SUPPLIES", ""])
	var boards := _game.alife.orders.boards(Building.place(target.room))
	if boards:
		all.append(["board", "BOARD IT UP", "boarded up already" if target.inside and boards.is_up() else ""])
	return all


## The first officer who can do it goes to the front of `whom`.
func _why_no_breach(target: Dictionary) -> String:
	var why := "no officer with me"
	for one: Civilian in target.whom:
		if one is Officer:
			var no: String = Deeds.of("breach").call("trouble", one, target.room)
			if no == "":
				target.breaches = one
				return ""
			why = no
	return why


## A door that is locked has to be breached for that, by one of them.
func _why_no_clear(target: Dictionary) -> String:
	return "locked, %s" % _why_no_breach(target) if _game.is_locked(target.room) and _why_no_breach(target) else ""


## Who goes in there, once there is more than one to choose from: [id, words, why not] again, with the ones that are meant behind it.
func asks_who(target: Dictionary, what: String) -> Array:
	if not what in GO_IN or not target.get("room", "") or target.whom.size() < 2:
		return []
	var all: Array = target.whom.filter(is_instance_valid)
	var called := func(one: Folk) -> String: return OrderScreen._short_name(Names.shown(one)).to_upper()
	var rows := [["who", "BOTH OF THEM" if all.size() == 2 else "ALL %d OF THEM" % all.size(), "", all]]
	if all.size() > 2:
		rows.append(["who", "TWO: %s, %s" % [called.call(all[0]), called.call(all[1])], "", all.slice(0, 2)])
	for one: Folk in all:
		rows.append(["who", "ONLY " + called.call(one), "", [one]])
	if what == "clear" and not target.get("inside", false) and _game.is_locked(target.room):
		for row: Array in rows:
			row[2] = _why_no_breach({whom = row[3], room = target.room})
			if row[2]:
				row[2] = "locked, " + row[2]
	return rows


## The spot, the room and the floor.
func _about_here(target: Dictionary) -> Array:
	var all := [_follow(target), ["guard", "GUARD THIS SPOT", ""]]
	var number := _floor()
	var room := Building.home_of(Building.short(_here()))
	if Building.ROOMS.has(room) and room != Flats.HOME and room != OrderPlan.BASE:
		all.append(["clear", "SEARCH THIS ROOM FOR HOSTILES", ""])
		all.append(["room", "SEARCH THIS ROOM FOR SUPPLIES", ""])
		target.merge({room = room, inside = true, called = OrderPlan.called(number, room)})
	if Building.HALLS.has(number):
		all.append(["food", "SEARCH FLOOR %d FOR FOOD" % number, ""])
		all.append(["supplies", "SEARCH FLOOR %d FOR SUPPLIES" % number, ""])
		all.append(["bodies", "CLEAR THE BODIES, FLOOR %d" % number, ""])
		for to: int in [number + 1, number - 1]:
			if Building.HALLS.has(to):
				all.append(["scout:%d" % to, "SCOUT FLOOR %d" % to, ""])
	if target.whom.any(_game.alife.partners.has):
		all.append(["home", "BACK TO YOUR POST" if target.whom.all(func(one: Folk) -> bool: return one is Officer) else "STOP FOLLOWING ME", ""])
	all.append(["screen", "ANOTHER FLOOR, MORE", ""])
	return all


func _follow(target: Dictionary) -> Array:
	return ["follow", "FOLLOW ME", "" if _game.alife.orders.can_be_given("follow", target.whom) else "already with me"]


func _has_base() -> bool:
	return _game.alife.holding.is_colleague()


## A stranger, or somebody who has given up. Only a police officer has officers for most of it.
func _about_somebody(one: Object) -> Array:
	var cuffed: bool = one is Person and one.yields.cuffed
	var all := [["away", "GO AWAY", "in handcuffs" if cuffed else ""], ["down", "ON THE GROUND", "in handcuffs" if cuffed else ("already down" if Shouts.is_down(one) else "")]]
	var is_resident := one is Civilian and not one is Officer or one is Convert and not one is TurnedSoldier
	if not is_resident:
		return all
	if not cuffed and not Shouts.is_down(one):
		all.push_front(["come", "FOLLOW ME", "" if _game.favors.is_friend(one) else "does not know me well enough"])
	if not _game.alife.holding.is_colleague():
		return all
	var arrests := _game.alife.arrests
	var whom := OrdersMenu.them(one).to_upper()
	all.append(["uncuff", "UNCUFF %s" % whom, arrests.trouble("uncuff", one)] if cuffed else ["detain", "DETAIN %s" % whom, arrests.trouble("detain", one)])
	all.append(["search", "SEARCH %s" % whom, arrests.trouble("search", one)])
	all.append(["cell", "TAKE %s TO A CELL" % whom, arrests.trouble("cell", one)])
	all.append(["base", "GO TO THE POLICE HQ", "no bed left" if not _game.alife.custody.has_room(true) else ("" if arrests.can_send(one) else ("in handcuffs" if cuffed else "not now"))])
	return all


# --- doing it -----------------------------------------------------------------------------------------------------------------------

func do_it(target: Dictionary, what: String, who := []) -> void:
	var orders := _game.alife.orders
	if target.kind == "person":
		if not is_instance_valid(target.person):
			return
		if what == "come":
			_asks_along(target.person)
		else:
			_game.yelling.yell_at(target.person, what)
		return
	var whom: Array = (who if who else target.whom).filter(is_instance_valid)
	if whom.is_empty():
		return
	match what:
		"follow", "home": orders.give(what, whom)
		"screen": orders.open_for(whom)
		_:
			var one: Folk = target.get("breaches") if what == "breach" else whom[0]
			var plan := plan_for(target, what)
			if what == "clear":
				plan.who = "You two go" if whom.size() == 2 else ("All of you go" if whom.size() > 2 else OrderScreen._short_name(Names.shown(whom[0])) + ", go")
			elif who.size() > 1:
				plan.who = "Both of you" if whom.size() == 2 else "All of you"
			if whom.size() > 1:
				plan.near = [_here(), target.x]
			orders.give_plan(plan, whom if who else [one])


## The parts of it as OrderPlan has them. `here` is for a spot that has no better name.
func plan_for(target: Dictionary, what: String) -> Dictionary:
	var plan := {what = what.get_slice(":", 0), floor = _floor(), place = Building.short(_here()), x = target.x, hours = 0.0, after = "me"}
	match plan.what:
		"scout": plan.merge({floor = what.get_slice(":", 1).to_int(), place = "", x = NAN}, true)
		"food": plan.merge({place = "", x = NAN}, true)
		"room": plan.merge({what = "supplies", place = Building.home_of(plan.place), x = NAN}, true)
		"supplies": plan.merge({place = target.room if target.kind == "door" else "", x = NAN}, true)
		"bodies":
			if target.kind == "body":
				plan.body = target.body
			else:
				plan.merge({place = "", x = NAN}, true)
		"guard": plan.here = "this door" if target.kind == "door" else "this spot"
		"power": plan.x = NAN
		"engine", "stairs": plan.merge({place = "", x = NAN}, true)
		"board": plan.merge({place = target.room, x = NAN}, true)
		"breach", "knock", "clear": plan.merge({room = target.room, called = target.called}, true)
		"loot", "take_home":
			if target.kind == "body":
				plan.merge({body = target.body, called = "that body"}, true)
			else:
				plan.merge({thing = target.thing, called = target.called, on_floor = target.on_floor}, true)
	return plan


## Not an order: they say yes or no, as they do in the talk box.
func _asks_along(one: Person) -> void:
	_game.speech.say_mine("Follow me.")
	_game.be_heard(_game.survivor.position, Orders.LOUD, true)
	_game.alife.noise(_here(), _game.survivor.world_x, Orders.LOUD, _game.survivor, false, "voice")
	one.look_at_survivor()
	one.say(_game.favors.come(one)[0], "", 0.0)
