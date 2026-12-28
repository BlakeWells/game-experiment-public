class_name DeedsOfHome
extends RefCounted
## Making a flat into a home: food into a drawer, boards over the door, and sometimes on to the next.


## What they do not need today goes into one drawer at home.
class Store:
	extends Deed

	func _init() -> void:
		words = "puts food by"

	func plan(life: Living, one: Civilian) -> Dictionary:
		var more: int = maxi(one.kit.rations - 1, 0) + maxi(one.kit.water - 1, 0) # one of each stays with them
		if life.band.home == "" or more < 2 and not (more > 0 and one.place == life.store_path()) or not life.game.is_loaded(life.store_path()):
			return {}
		var drawer := _drawer(life)
		return {place = life.store_path(), x = drawer.position.x, worth = 0.45 + 0.08 * more, drawer = str(drawer.name)} if drawer else {}

	func _drawer(life: Living) -> Stash:
		var now := life.store()
		if now and null in now.items:
			return now
		for node in life.game.place_called(life.store_path()).get_children():
			if node is Stash and not node is Corpse and not node.on_floor:
				node._fill()
				if node.items.count(null) >= 3:
					return node
		return null

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if busy(life, one, job, delta, "search", "soft", 1.5, 0.25) < 3.0:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var drawer := life.game.place_called(job.place).get_node_or_null(job.drawer) as Stash
		if drawer == null:
			return
		life.stores[job.place] = job.drawer
		for id: String in one.pack.duplicate():
			var is_food := id in Civilian.FOOD
			if (is_food and one.kit.rations > 1 or id == "water" and one.kit.water > 1) and null in drawer.items:
				one.loses(id)
				drawer.items[drawer.items.find(null)] = Item.new(id)
		drawer.changed()
		life.count()


## Out of it again, one of each, when they have nothing on them.
class Fetch:
	extends Deed

	func _init() -> void:
		words = "gets something to eat"

	func plan(life: Living, one: Civilian) -> Dictionary:
		var drawer := life.store()
		if drawer == null:
			return {}
		var hungry: bool = one.kit.rations == 0 and one.needs.levels.food < 0.6 and life.stored(Civilian.FOOD) > 0
		var thirsty: bool = one.kit.water == 0 and one.needs.levels.water < 0.6 and life.stored(["water"]) > 0
		return {place = life.store_path(), x = drawer.position.x, worth = 1.4} if hungry or thirsty else {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if busy(life, one, job, delta, "search") < 2.0:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, _job: Dictionary, all := false) -> void:
		for drawer: Stash in life.drawers():
			for i in drawer.items.size():
				var item: Item = drawer.items[i]
				if item and (item.id in Civilian.FOOD and (all or one.kit.rations == 0) or item.id == "water" and (all or one.kit.water == 0)):
					one.gets(item.id)
					drawer.items[i] = null
			drawer.changed()
		life.count()


## They know what is in their own drawers. Whatever they could use now they go and get.
class TakeOwn:
	extends Deed

	func _init() -> void:
		words = "gets something of their own"
		goes_out = false

	func plan(life: Living, one: Civilian) -> Dictionary:
		if one.place != life.home_path() or not life.is_in_own_flat():
			return {}
		for drawer: Stash in life.drawers():
			if drawer.items.any(func(item: Item) -> bool: return item != null and one.wants_thing(item.id)):
				return {place = one.place, x = drawer.position.x, worth = 0.7, drawer = str(drawer.name)}
		return {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if busy(life, one, job, delta, "search", "soft", 1.5, 0.2) < 2.0:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var drawer := life.game.place_called(job.place).get_node_or_null(job.drawer) as Stash
		if drawer == null:
			return
		one.takes_what_helps(drawer.items)
		drawer.changed()
		life.count()


## Something gave them a fright: now the door. With two boards it is a real barricade, otherwise whatever stands around.
class BoardUp:
	extends Deed
	const WITH_BOARDS := 7.0
	const WITH_JUNK := 12.0

	func _init() -> void:
		words = "boards up the door"

	func plan(life: Living, _one: Civilian) -> Dictionary:
		if not Living.WAYS[life.way].stays or life.band.home == "" or life.lives_with_player() or not (life.is_afraid() or life.escape.boards_in() or life.game.alife.groups.wants_door(life.band)) or life.is_boarded() or life.boards(life.band.home) == null:
			return {}
		return {place = life.home_path(), x = Building.ROOMS[life.band.home][3] - Deed.ARM, worth = 1.1}

	func _room(life: Living, _job: Dictionary) -> String:
		return life.band.home

	func done(_life: Living, _one: Civilian, job: Dictionary) -> float:
		return job.get("busy", 0.0) / (WITH_JUNK if job.junk else WITH_BOARDS) if job.has("junk") else -1.0

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var up := life.boards(_room(life, job))
		if up == null or up.is_up() or up._work.is_going():
			return true
		if not job.has("junk"):
			job.junk = one.pack.count("slat") < Barricade.NEEDS
			one.say(["It's out there. It's not coming in here.", "Shut. It stays shut now.", "Whoever is out there stays out there."].pick_random(), "boards", 0.0)
		up.makeshift = job.junk
		one.facing = 1.0
		var takes: float = WITH_JUNK if job.junk else WITH_BOARDS
		var done := busy(life, one, job, delta, "beat", "hammer", 0.8, 0.7 if job.junk else 1.15) / takes
		up.built = clampf(done, 0.02, 0.98)
		up.queue_redraw()
		if done < 1.0:
			return false
		at_once(life, one, job)
		return true

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		var up := life.boards(_room(life, job)) if _room(life, job) else null
		if up and not up.is_up() and not up._work.is_going():
			up.built = 0.0
			up.queue_redraw()

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var up := life.boards(_room(life, job))
		if up == null or up.is_up():
			return
		up.makeshift = one.pack.count("slat") < Barricade.NEEDS
		for i in 0 if up.makeshift else Barricade.NEEDS:
			one.loses("slat")
		up.built = 1.0
		up.left = Barricade.JUNK_HOLDS if up.makeshift else up.holds
		up.queue_redraw()
		life.did("board_up")


## Before anybody moves they go and see the other flat for themselves. Whoever has no home stays right there if it is good, all
## others go back for their things: see Move.
class Scout:
	extends Deed
	const EVERY := 1.0
	const SPOTS := [0.3, 0.7, 0.5]
	const LOOKS := 3.0
	## This afraid of a place they would not live there.
	const TOO_SCARED := 0.3

	func _init() -> void:
		words = "looks at another flat"

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life.wants_out() or life.next_home != "" and life.band.home or not life.is_due("scout", EVERY):
			return {}
		var rooms: Array = Building.ROOMS.keys().filter(func(room: String) -> bool: return is_free(life, one, room) and life.now() - life.band._looked.get("home " + room, -INF) > 12.0)
		if life.band.home:
			rooms.shuffle()
			if life.way == "wanders": # another floor first, if they can get there
				var here := life.game.building.floor_of(life.home_path())
				var away := func(room: String) -> bool: return life.game.building.floor_of(Building.place(room)) != here
				rooms = rooms.filter(away) + rooms.filter(func(room: String) -> bool: return not away.call(room))
		else: # without a roof the nearest one will do
			rooms.sort_custom(func(a: String, b: String) -> bool: return life.band._far_to(a) < life.band._far_to(b))
		for room: String in rooms:
			var path := Building.place(room)
			if life.band._can_reach(path, _spot(life, path, 0)):
				return {place = path, x = _spot(life, path, 0), worth = 1.3 if life.has_to_go() else 1.05, room = room}
		life.did("scout")
		return {}

	## As far as they know, or, once they are `there`, as it is.
	static func is_free(life: Living, one: Civilian, room: String, there := false) -> bool:
		var path := Building.place(room)
		return room != life.band.home and not one.mind.keep_out.bars(path) and Building.is_apartment(room) and Flats.exists(path) and not Civilians.stays_empty(room) and not (life.band._others_in(path) != null if there else life.band.lived_in(path)) and not life.game.is_locked(room) and one.mind.fears(path) < TOO_SCARED

	func _spot(life: Living, path: String, i: int) -> float:
		return life.game.building.width(path) * SPOTS[i]

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var at: int = job.get("at", 0)
		if not job.get("stands", false):
			var x := _spot(life, one.place, at)
			job.stands = Walking.shut_between(life.game, one.place, one.x, x) != null or step(life, one, x, delta)
			return false
		one.start(Soldier.Does.STANDS)
		job.busy = job.get("busy", 0.0) + delta
		if job.busy < LOOKS:
			return false
		job.busy = 0.0
		job.stands = false
		job.at = at + 1
		if job.at < SPOTS.size():
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		life.did("scout")
		life.band._looked["home " + job.room] = life.now()
		var path := Building.place(job.room)
		if not is_free(life, one, job.room, true) or life.game.carrion.all().any(func(body: Carrion.Remains) -> bool: return body.place == path and body.is_fresh()):
			one.say(["No. Not this one.", "Something happened in here. No.", "I would not sleep a minute in here."].pick_random(), "scouts", 0.0)
			return
		if life.band.home == "":
			life.band.home = job.room
			life.must_go = false
			one.say("This will do. Nobody lives here any more.", "home", 0.0)
			return
		life.next_home = job.room
		one.say(["This could work. I'll get my things.", "Quiet. One door. Yes, this one.", "Better than where I am. I'll be back."].pick_random(), "scouts", 0.0)


## Somewhere else, with everything they have, once they have seen it. Those who were robbed or scared go sooner. For the player,
## if they know them and like them, they leave a note that says where.
class Move:
	extends Deed

	func _init() -> void:
		words = "packs up"

	func plan(life: Living, one: Civilian) -> Dictionary:
		if life.band.home == "" or life.next_home == "" or not life.game.is_loaded(life.home_path()):
			return {}
		if not Scout.is_free(life, one, life.next_home): # it is not what it was
			life.next_home = ""
			return {}
		var drawer := life.store()
		return {place = life.home_path(), x = drawer.position.x if drawer else life.game.building.width(life.home_path()) / 2.0, worth = 1.3 if life.has_to_go() else 1.1, to = life.next_home}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if busy(life, one, job, delta, "search", "soft", 1.4, 0.3) < 5.0:
			return false
		one.say(["Not another night in here.", "Time to go. Somewhere quieter.", "I've been here too long. It learns."].pick_random(), "moves", 0.0)
		var before := one.place
		at_once(life, one, job)
		one.place = before
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		(Deeds.of("fetch") as Fetch).at_once(life, one, job, true)
		life.take_down_at_once()
		for found: Array in life.game.set_lights.all(life.home_path()):
			if life.own().any(func(each: Civilian) -> bool: return each.data.id == found[1][4].by):
				one.gets(life.game.set_lights.remove(found[0], found[1]).code())
		for found: Array in life.game.can_wires.all(life.home_path()):
			if life.own().any(func(each: Civilian) -> bool: return each.data.id == found[1][4].by):
				one.gets(life.game.can_wires.remove(found[0], found[1]).code())
		life.stores.erase(life.home_path())
		life.counted.erase(life.home_path())
		if life.tells_player():
			LeaveWord.write(life, one, life.band.home, job.to)
		life.band.home = job.to
		life.old_home = job.to
		life.next_home = ""
		life.must_go = false
		life.moves_at = life.next_move()
		life.escape.stopped_at = life.now()


## Whoever had to run from home, or lost it, had no time for a note. They go back for it once they live somewhere else.
class LeaveWord:
	extends Deed
	const TOO_SCARED := 0.5

	func _init() -> void:
		words = "leaves word for somebody"

	func plan(life: Living, one: Civilian) -> Dictionary:
		if life.old_home == "" or life.band.home == "" or life.old_home == life.band.home or not life.tells_player():
			return {}
		var door := LeftNotes.beside_door(life.old_home)
		if one.mind.fears(door[0]) > TOO_SCARED or not life.band._can_reach(door[0], door[1]):
			return {}
		return {place = door[0], x = door[1], worth = 1.0}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if busy(life, one, job, delta, "tap", "paper", 1.5, 0.1) < 3.0:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, _job: Dictionary) -> void:
		write(life, one, life.old_home, life.band.home)
		life.old_home = life.band.home

	static func write(life: Living, one: Civilian, from: String, to: String) -> void:
		var notes := life.game.left_notes
		var door := LeftNotes.beside_door(from)
		var words: String = (CivilianTalk.GONE_IN_FEAR if one.mind.fears(Building.place(from)) > Scout.TOO_SCARED else CivilianTalk.GONE).pick_random()
		notes.leave(one.id_of(), door[0], door[1], "Note from %s" % one.called, notes.signed("To %s.\n%s" % [Building.ROOMS[Flats.HOME][0], words.format({room = notes.room_words(to)})], one.called))


## Another flat for whoever has enough and wants more. It counts as theirs from then on, and others stay out of it.
class Claim:
	extends Deed

	func _init() -> void:
		words = "takes over a flat"
		gets_in = true

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life.content() or life.also.size() + 1 >= Living.MOST_HOMES or not life.is_due("claim", 8.0):
			return {}
		for path: String in life.band._flats_around(1):
			var room := Building.short(path)
			if Building.is_apartment(room) and not Civilians.stays_empty(room) and not life.is_mine(room) and life.can_go(one, {place = path, x = life.game.building.width(path) / 2.0}, self):
				return {place = path, x = life.game.building.width(path) * 0.5, worth = 1.0}
		return {}

	func at_locked(_life: Living, _one: Civilian, _room: String) -> Entry:
		return Entry.KICKS

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not job.has("busy"):
			one.say(["This one is ours now, too.", "Anybody in here? No? Then it's mine."].pick_random(), "claims", 0.0)
		if busy(life, one, job, delta, "low", "soft", 1.5, 0.5) < 8.0:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, _one: Civilian, job: Dictionary) -> void:
		var room := Building.short(job.place)
		if not room in life.also:
			life.also.append(room)
		life.enough = mini(life.enough + 1, 7)
		life.did("claim")


## Somebody has moved in with the others: all of them go and get the things from the old flat, before anybody else does.
class Bring:
	extends Deed

	func _init() -> void:
		words = "fetches things from an old flat"

	func plan(life: Living, one: Civilian) -> Dictionary:
		if life.to_bring.is_empty() or life.band.home == "":
			return {}
		var room: String = life.to_bring[0][0]
		var path := Building.place(room)
		if room == life.band.home or one.mind.fears(path) > LeaveWord.TOO_SCARED:
			life.to_bring.pop_front()
			return {}
		var drawer := life.game.place_called(path).get_node_or_null(life.stores.get(path, "none")) as Stash
		return {place = path, x = drawer.position.x if drawer else life.game.building.width(path) / 2.0, worth = 1.05, room = room}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if busy(life, one, job, delta, "search", "soft", 1.4, 0.3) < 5.0:
			return false
		one.say(CompanyTalk.PACKS.pick_random(), "", 0.0)
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var drawer := life.game.place_called(job.place).get_node_or_null(life.stores.get(job.place, "none")) as Stash
		if drawer:
			for i in drawer.items.size():
				if drawer.items[i] and (drawer.items[i].id in Civilian.FOOD or drawer.items[i].id == "water"):
					one.gets(drawer.items[i].id)
					drawer.items[i] = null
			drawer.changed()
		life.stores.erase(job.place)
		life.counted.erase(job.place)
		for about: Array in life.to_bring.filter(func(each: Array) -> bool: return each[0] == job.room):
			life.to_bring.erase(about)
			var whose := life.game.alife.person(about[1]) as Civilian
			if whose and whose in life.own() and LeftNotes.knows_player(whose) and not life.lives_with_player() and whose.faction != Living.ROBBERS:
				LeaveWord.write(life, whose, job.room, life.band.home)


## The soldiers have let them go and told them to stay at home, see Rescue.
class GoHome:
	extends Deed

	func _init() -> void:
		words = "goes home"
		speed = Person.HURRIES

	func plan(life: Living, one: Civilian) -> Dictionary:
		if life.band.home == "" or one.place == life.home_path() or not (life.game.squad.rescue.must_stay_in(one) or life.game.requests.is_told_inside(one)):
			return {}
		return {place = life.home_path(), x = life.band.spot_at_home(one), worth = 3.0}


## Furniture blocks the stairs between floor 23 and floor 22. Whoever lives near it takes some of it away now and then.
class ClearWay:
	extends Deed
	const EVERY := 4.0
	## Seconds at a time, and what that is in hours when nobody sees it.
	const STINT := 200.0
	const AT_ONCE := 1.0
	const NERVE := 0.35

	func _init() -> void:
		by_light = true
		words = "takes furniture off the stairs"
		tires = true
		lasts = STINT + 120.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var building := life.game.building
		if not building.barricade_shut or life.is_afraid() or one.mind.nerve() < NERVE or not life.is_due("clear_way", EVERY):
			return {}
		var number := building.floor_of(life.home_path() if life.band.home else one.place)
		if number < 21 or number > 24:
			return {}
		var side := "stairs_23" if number > 22 else "stairs_22"
		return {place = Building.place(side), x = _beside(side), worth = 0.7}

	## An arm's length away from the heap.
	func _beside(side: String) -> float:
		return Building.BARRICADE_AT[side] + (Deed.ARM if side == "stairs_22" else -Deed.ARM)

	func done(life: Living, _one: Civilian, _job: Dictionary) -> float:
		return life.game.building.barricade_work / Building.BARRICADE_TAKES

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		life.did("clear_way")
		one.facing = -1.0 if job.place == Building.place("stairs_22") else 1.0
		var worked := busy(life, one, job, delta, "hauls", "drag", 4.0, 0.5)
		return life.game.building.clear_barricade(delta / life.game.clock.seconds_per_hour) or worked > STINT

	func at_once(life: Living, _one: Civilian, _job: Dictionary) -> void:
		life.did("clear_way")
		life.game.building.clear_barricade(AT_ONCE)
