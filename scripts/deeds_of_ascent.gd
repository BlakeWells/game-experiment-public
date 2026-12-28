class_name DeedsOfAscent
extends RefCounted
## What officers do on their way up, and with the soldiers once they have met them. See Ascent.


static func _ascent(life: Living) -> Ascent:
	return life.game.alife.ascent


## A look into a hall, on their floor or on the way to the next stop: is it quiet, is there light, where are the doors?
class Scout:
	extends Deed

	func _init() -> void:
		words = "scouts the way up"
		lasts = 300.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var up := DeedsOfAscent._ascent(life)
		if not up.has_begun():
			return {}
		var best := {}
		for hall: String in up.route.halls_left():
			var place := Building.place(hall)
			var x := life.band._middle(place)
			var worth := 0.35 * nearness(life, one, place, x) + (0.75 if up.route.has_rested(life.now()) else 0.35) - 0.5 * one.mind.fears(place)
			if (best.is_empty() or worth > best.worth) and life.is_due("scout_route " + hall, 5.0) and life.band._can_reach(place, x):
				best = {place = place, x = x, worth = worth}
		return best

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if one.does != Soldier.Does.LISTENS:
			one.start(Soldier.Does.LISTENS)
		var before: float = job.get("busy", 0.0)
		job.busy = before + delta
		if int(before / 3.0) != int(job.busy / 3.0):
			one.facing = -one.facing
		if job.busy < 9.0:
			return false
		at_once(life, one, job)
		one.say(PoliceTalk.SCOUTS.pick_random(), "scouts", 0.05)
		return true

	func at_once(life: Living, _one: Civilian, job: Dictionary) -> void:
		DeedsOfAscent._ascent(life).route.scouts(job.place, life.now())

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		life.did("scout_route " + Building.short(job.place))


## All of them go to the next stop, with what they need and with those who shelter there.
class MoveUp:
	extends Deed

	func _init() -> void:
		words = "moves up to the next stop"
		lasts = 1200.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var up := DeedsOfAscent._ascent(life)
		if up.may_begin(life as Duty):
			up.begin()
		if not up.has_begun() or not up.route.has_rested(life.now()) or up.route.is_there() or up.route.next_floor() == up.route.floor_now or Deeds.of("scout_route").plan(life, one) or Deeds.of("clear_stairs").plan(life, one):
			return {}
		var elevators := Building.place(up.route.next_hall())
		var rooms := Building.ROOMS.keys().filter(func(room: String) -> bool:
			var path := Building.place(room)
			return not room.begins_with("machine_") and Flats.exists(path) and life.game.building.floor_of(path) == up.route.next_floor() and not Civilians.stays_empty(room) and not life.band._is_theirs(path) and not life.band.lived_in(path) and life.is_due("base " + room, 24.0))
		# A flat if they get into one, else any room with a door, as on floor 22 with its steel doors.
		rooms.sort_custom(func(a: String, b: String) -> bool: return _far(a, elevators) < _far(b, elevators))
		for room: String in rooms:
			var to := {place = Building.place(room), x = life.game.building.width(Building.place(room)) / 2.0, worth = 1.3, room = room}
			if life.can_go(one, to, self):
				return to
		return {}

	static func _far(room: String, elevators: String) -> float:
		return float(Building.ROOMS[room][2]) + (0.0 if Building.place(Building.ROOMS[room][1]) == elevators else 5000.0) + (0.0 if Building.is_apartment(room) else 20000.0)

	func at_locked(_life: Living, _one: Civilian, _room: String) -> Entry:
		return Entry.KICKS

	## Once, before they go: out of the locker what they carry, and everybody up.
	func waits(life: Living, one: Civilian, job: Dictionary) -> bool:
		if not job.has("packed"):
			job.packed = true
			_pack(life, one)
			_leave_note(life, one, job.room)
			one.say(PoliceTalk.MOVES_UP.pick_random(), "", 0.0)
		return one.place != job.place and life.game.alife.custody.waits_for(life.band)

	## For the player, if they know them and think well of them: which room, and since when.
	func _leave_note(life: Living, one: Civilian, to: String) -> void:
		var home := life.band.home
		if home == "" or not life.band.members.any(func(who: Folk) -> bool: return LeftNotes.knows_player(who)):
			return
		var notes := life.game.left_notes
		var door := LeftNotes.beside_door(home)
		notes.leave(one.id_of(), door[0], door[1], "Note from %s" % one.called, notes.signed(PoliceTalk.NOTE.format({room = notes.room_words(to)}), "%s, NYPD" % one.called))

	func _pack(life: Living, one: Civilian) -> void:
		if DeedsOfAscent._ascent(life).base == "": # nobody comes back to the checkpoint for what is in its safe
			life.game.alife.armory.share_out(life.game.alife.alive().filter(func(other: Folk) -> bool: return other is Officer))
		for drawer: Stash in life.drawers():
			for i in drawer.items.size():
				var item: Item = drawer.items[i]
				if item and (one.wants_thing(item.id) or one.kit.rations < 4 and item.id in Civilian.FOOD or one.kit.water < 4 and item.id == "water"):
					drawer.items[i] = null
					one.gets(item.id)
			drawer.changed()
		for guest: Folk in life.game.alife.alive():
			if guest is Civilian and not guest is Officer and Custody._is_here(guest) and guest.place == one.place and guest.is_fit():
				life.game.alife.custody.take(guest, one as Officer)

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if one.does != Soldier.Does.LISTENS:
			one.start(Soldier.Does.LISTENS)
		job.busy = job.get("busy", 0.0) + delta
		if job.busy < 4.0:
			return false
		if _is_taken(life, job):
			return true
		_settle(life, job)
		one.say(PoliceTalk.SETS_UP.pick_random(), "", 0.0)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		if _is_taken(life, job):
			return
		_leave_note(life, one, job.room)
		_pack(life, one)
		_settle(life, job)
		for guest: Person in life.game.alife.custody.led(life.band):
			if guest is Folk:
				guest.enter(job.place, job.x)
				life.game.alife.custody.settle(guest)

	## Somebody lives there. They only see that once they are in it, and try another door.
	func _is_taken(life: Living, job: Dictionary) -> bool:
		var other := life.band._others_in(job.place)
		if other == null or other.living is Duty:
			return false
		life.band._lives[job.place] = true
		life.did("base " + job.room)
		return true

	func _settle(life: Living, job: Dictionary) -> void:
		DeedsOfAscent._ascent(life).arrives(job.room)
		life.band.home = job.room
		(life as Duty).comes_to_new_floor()


## The others are somewhere else by now, and said so over the radio.
class CatchUp:
	extends Deed

	func _init() -> void:
		words = "follows the others"
		speed = Person.HURRIES
		lasts = 1200.0

	func plan(life: Living, _one: Civilian) -> Dictionary:
		var to := DeedsOfAscent._ascent(life).home()
		if to == "" or life.band.home == to:
			return {}
		return {place = Building.place(to), x = life.game.building.width(Building.place(to)) * 0.4, worth = 1.8}

	func at_locked(_life: Living, _one: Civilian, _room: String) -> Entry:
		return Entry.KICKS

	func work(life: Living, one: Civilian, job: Dictionary, _delta: float) -> bool:
		at_once(life, one, job)
		return true

	func at_once(life: Living, _one: Civilian, job: Dictionary) -> void:
		life.band.home = Building.short(job.place)
		(life as Duty).comes_to_new_floor()


## What is locked for good on the stairs. They have cutters and a ram. From then on anything can come up there.
class ClearStairs:
	extends Deed
	## What the building calls it, where they stand to open it, and on the way to which floors it is met, from
	## the bottom up.
	const SHUT := [["barricade_shut", "stairs_22", 270.0, 23], ["exit_shut", "stairs_low", 480.0, 24], ["chained", "stairs_25", 770.0, 26]]
	## At furniture they work this many seconds at a time.
	const STINT := 240.0
	const FORCES := 8.0

	func _init() -> void:
		by_light = true
		words = "clears the stairs"

	func plan(life: Living, _one: Civilian) -> Dictionary:
		var up := DeedsOfAscent._ascent(life)
		if not up.has_begun() or up.route.is_there() or not up.route.has_rested(life.now()):
			return {}
		for one: Array in SHUT:
			if life.game.building.get(one[0]) and up.route.floor_now < one[3] and up.route.next_floor() >= one[3]:
				return {place = Building.place(one[1]), x = one[2], worth = 1.1, what = one[0]}
		return {}

	func done(life: Living, _one: Civilian, job: Dictionary) -> float:
		return life.game.building.barricade_work / Building.BARRICADE_TAKES if job.what == "barricade_shut" else job.get("busy", 0.0) / FORCES

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if job.what == "barricade_shut":
			var worked := busy(life, one, job, delta, "pries", "door_breaks", 3.5, 0.7)
			return life.game.building.clear_barricade(delta / life.game.clock.seconds_per_hour * life.band.fit().size()) or worked > STINT
		if busy(life, one, job, delta, "beat", "locked", 1.6, 0.5) < FORCES:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		if job.what == "chained":
			life.game.squad._cut_chain()
		elif job.what == "barricade_shut":
			life.game.building.clear_barricade((life as Duty).skips * life.band.fit().size())
		else:
			life.game.building.set(job.what, false)
			life.game.mimic.hear_people(job.place, job.x, 0.8, one.id_of())


## The flight above floor 26 has come down. They throw a hook over what is left of it, and the rope stays there.
class HangRope:
	extends Deed
	const AT := 178.0

	func _init() -> void:
		words = "hangs a rope where the stairs have come down"

	func plan(life: Living, _one: Civilian) -> Dictionary:
		if life.game.building.hook_up or not DeedsOfAscent._ascent(life).may_go_out():
			return {}
		return {place = Building.place("stairs_26"), x = AT, worth = 1.7}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if busy(life, one, job, delta, "beat", "cloth", 2.0, 0.4) < 6.0:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, _one: Civilian, _job: Dictionary) -> void:
		life.game.building.hook_up = true
		life.game.sounds.play_from(Building.place("stairs_26"), "locked", life.game, AT, 0.6)


## The steel door below the roof, for whoever has the card. They do not wait for a day with helicopters, and never lock it again.
class OpenRoof:
	extends Deed

	func _init() -> void:
		words = "opens the door to the roof"

	func plan(life: Living, one: Civilian) -> Dictionary:
		var up := DeedsOfAscent._ascent(life)
		if life.game.building.roof_open or not up.may_go_out() or not Ascent.CARD in one.pack:
			return {}
		for way: Array in life.game.building.ways(Building.place("roof_access")):
			if way[0] == Squad.ROOF:
				return {place = Building.place("roof_access"), x = way[1], worth = 1.6}
		return {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if busy(life, one, job, delta, "search") < 1.5:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, _one: Civilian, _job: Dictionary) -> void:
		var doors: Array = life.game.place_called(Building.place("roof_access")).find_children("*", "RoofDoor", true, false)
		if doors:
			doors[0].open_up()
		life.game.building.roof_open = true


## Out in the open, once nobody is on the way. Whoever has no flare yet looks for one up there.
class SendSignal:
	extends Deed
	const AT := 1500.0

	func _init() -> void:
		words = "signals with a flare"
		speed = Person.HURRIES
		lasts = 700.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var up := DeedsOfAscent._ascent(life)
		if up.fired or not up.may_go_out() or not (life as Duty).flies_now() or not life.is_due("signal", 6.0) or not life.band._can_reach(Squad.ROOF, AT):
			return {}
		return {place = Squad.ROOF, x = AT, worth = 2.0}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not "flare" in one.pack:
			return _looks_for_one(life, one, job, delta)
		if busy(life, one, job, delta, "low") < 2.0:
			return false
		at_once(life, one, job)
		return true

	## Whatever lies on this roof, one heap and box after the other.
	func _looks_for_one(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not job.has("left"):
			job.left = life.game.place_called(one.place).get_children().filter(func(node: Node) -> bool: return node is Stash)
			job.left.sort_custom(func(a: Stash, b: Stash) -> bool: return absf(a.position.x - one.x) < absf(b.position.x - one.x))
		if job.left.is_empty():
			life.did("signal")
			if life is Duty:
				DeedsOfAscent._ascent(life).found_none = true
			return true
		var heap: Stash = job.left[0]
		if not step(life, one, heap.position.x, delta):
			return false
		if busy(life, one, job, delta, "low" if heap.on_floor else "search", "soft", 1.5, 0.2) < 2.5:
			return false
		job.busy = 0.0
		job.left.pop_front()
		if heap.takes("flare"):
			one.gets("flare")
			one.say(PoliceTalk.FOUND_IT.pick_random(), "", 0.0)
		return false

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		life.did("signal")
		if not one.loses("flare"):
			var locker := life.game.place_called(Squad.ROOF).get_node_or_null("FlareLocker") as Stash # nobody watches them look
			if locker == null or not locker.takes("flare"):
				DeedsOfAscent._ascent(life).found_none = true
				return
		DeedsOfAscent._ascent(life).fired = true
		life.game.burn_flare(job.place, one.x + 20.0, one.id_of())
		one.say(PoliceTalk.SIGNALS.pick_random(), "", 0.0)


## Their flare burns, or there was none left. They wait on the roof for whoever comes.
class AwaitThem:
	extends Deed

	func _init() -> void:
		words = "waits for the helicopter"
		lasts = 120.0

	func plan(life: Living, _one: Civilian) -> Dictionary:
		var up := DeedsOfAscent._ascent(life)
		if not (up.fired or up.found_none) or up.has_joined or not up.found_none and not (life as Duty).flies_now() and not life.game.flight.is_called() and life.game.squad.task == Squad.Task.AWAY:
			return {}
		return {place = Squad.ROOF, x = SendSignal.AT - 160.0, worth = 1.4}

	func work(_life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if one.does != Soldier.Does.LISTENS:
			one.start(Soldier.Does.LISTENS)
		job.busy = job.get("busy", 0.0) + delta
		return job.busy > 40.0


## With the soldiers, wherever they last said they are.
class Assist:
	extends Deed
	const NEAR := 240.0

	func _init() -> void:
		words = "helps the soldiers"
		speed = Person.HURRIES
		lasts = 300.0

	func plan(life: Living, _one: Civilian) -> Dictionary:
		var at := DeedsOfAscent._ascent(life).soldiers_at()
		if at.is_empty() or life.game.building.is_duct(at.place):
			return {}
		return {place = at.place, x = clampf(at.x - NEAR * 0.5, 60.0, life.game.building.width(at.place) - 60.0), worth = 1.6}

	func work(_life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if one.does != Soldier.Does.LISTENS:
			one.start(Soldier.Does.LISTENS)
		job.busy = job.get("busy", 0.0) + delta
		if fmod(job.busy, 7.0) < delta:
			one.facing = -one.facing
		return job.busy > 15.0


## Beside the helicopter, and beside whoever waits in it to get out of here.
class GuardFlight:
	extends Deed

	func _init() -> void:
		words = "guards the helicopter"
		speed = Person.HURRIES
		lasts = 1200.0

	func plan(life: Living, _one: Civilian) -> Dictionary:
		if not DeedsOfAscent._ascent(life).are_soldiers_here():
			return {}
		return {place = Squad.ROOF, x = life.game.squad.door_x() - 190.0, worth = 1.9}

	func work(_life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if one.does != Soldier.Does.LISTENS:
			one.start(Soldier.Does.LISTENS)
			one.facing = -1.0
		job.busy = job.get("busy", 0.0) + delta
		return job.busy > 60.0
