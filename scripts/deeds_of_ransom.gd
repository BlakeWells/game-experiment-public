class_name DeedsOfRansom
extends RefCounted
## A daughter of the Vances is worth something to her father, see Ransom. The first four are for the two robbers, the last one is
## for him and his men.


static func holds(one: Civilian) -> bool:
	return one is Outlaw and not one._game.alife.ransom.held.is_empty()


## Both of them walk up to her, without the gun, and she has to come along to their flat.
class LeadAway:
	extends Deed
	const EVERY := 12.0
	const FROM := 70.0
	## Once they are beside her they talk to her on the way, while she runs on no farther than this.
	const BESIDE := 120.0
	const FOLLOWS := 40.0
	const TALKS := 1.4
	## Not with me so close to her.
	const BESIDE_HER := 260.0

	func _init() -> void:
		words = "takes a daughter of the Vances along"
		after_somebody = true
		speed = Person.HURRIES
		lasts = 600.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var ransom := life.game.alife.ransom
		if DeedsOfRansom.holds(one): # still on the way
			var whom := ransom.girl()
			return {place = life.home_path(), x = life.band.spot_at_home(one), worth = 3.0, girl = whom.who(), leads = true} if whom and not whom.is_in_that_room() else {}
		if not one is Outlaw or life.band.home == "" or not life.is_due("lead_away", EVERY) or (one as Outlaw).partner_here() == null or DeedsOfOutlaw.HoldUp.has_wound_to_dress(one):
			return {}
		for girl: Folk in life.game.alife.family.daughters():
			if girl is Runaway and one.mind.senses.has(girl.id_of()) and _can_take(life, girl) and life.band._can_reach(life.home_path(), life.band.spot_at_home(one)):
				return {place = girl.place, x = girl.x + signf(one.x - girl.x) * FROM, worth = 1.7, girl = girl.who()}
		return {}

	static func _can_take(life: Living, girl: Runaway) -> bool:
		var game := life.game
		return girl.can_be_led_away() and not (game.shown_place() == girl.place and absf(game.survivor.world_x - girl.x) < BESIDE_HER)

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if job.has("leads"): # home, all of them
			return true
		var girl := life.game.alife.person(job.girl) as Runaway
		job.busy = job.get("busy", 0.0) + delta
		if girl == null or job.busy > FOLLOWS or not _can_take(life, girl):
			return true
		if girl.place != one.place: # she runs, and they go where they saw her go
			var known := one.mind.senses.last_known(girl.id_of())
			if known.is_empty() or known.place == one.place and absf(known.x - one.x) < FROM:
				return true
			job.merge({place = known.place, x = known.x, there = false}, true)
			return false
		var gap := absf(girl.x - one.x)
		if gap > FROM + 6.0:
			step(life, one, girl.x + signf(one.x - girl.x) * FROM, delta, Person.RUNS)
			if gap > BESIDE:
				return false
		else:
			one.facing = signf(girl.x - one.x)
			one.start(Soldier.Does.STANDS)
		if not job.has("said"):
			job.said = true
			one.say(OutlawTalk.TAKES_HER.pick_random(), "", 0.0)
		job.talks = job.get("talks", 0.0) + delta
		if job.talks < TALKS:
			return false
		life.did("lead_away")
		life.game.alife.ransom.begins(girl, one as Outlaw)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var girl := life.game.alife.person(job.girl) as Runaway
		if job.has("leads") or girl == null or girl.place != one.place or not _can_take(life, girl):
			return
		life.did("lead_away")
		life.game.alife.ransom.begins(girl, one as Outlaw)


## They look after her every so often: nobody stays where nobody holds them.
class GuardGirl:
	extends Deed
	const EVERY := 1.0
	const STAYS := 60.0

	func _init() -> void:
		words = "watches a daughter of the Vances"
		speed = Person.HURRIES
		lasts = 120.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not DeedsOfRansom.holds(one):
			return {}
		var girl := life.game.alife.ransom.girl()
		if girl == null or not girl.is_in_that_room() or life.now() - girl.run_of().get("saw_holder", 0.0) < EVERY or not life.is_due("guard_girl", EVERY):
			return {}
		return {place = life.home_path(), x = life.band.spot_at_home(one), worth = 1.6}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		job.busy = job.get("busy", 0.0) + delta
		var girl := life.game.alife.ransom.girl()
		one.start(Soldier.Does.STANDS)
		if girl and girl.place == one.place and girl.x != one.x:
			one.facing = signf(girl.x - one.x)
		if girl and job.busy < STAYS:
			return false
		life.did("guard_girl")
		return true

	func at_once(life: Living, _one: Civilian, _job: Dictionary) -> void:
		life.did("guard_girl")


## Over the intercom of their flat, or through the door of 2202.
class AskRansom:
	extends Deed
	const RINGS := 3.0
	const LISTENS := 8.0

	func _init() -> void:
		words = "wants a ransom from Garret Vance"
		lasts = 60.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var ransom := life.game.alife.ransom
		if not DeedsOfRansom.holds(one) or ransom.held.has("agreed") or not life.is_due("ask_ransom", Ransom.ASKS_EVERY) or ransom.girl() == null or not ransom.girl().is_in_that_room():
			return {}
		var intercom := RoomCalls.intercom_in(life.game.place_called(life.home_path()))
		if intercom and intercom.can_speak(life.game) and life.game.room_calls.can_ring(Building.place(VanceFamily.HOME)):
			return {place = life.home_path(), x = intercom.position.x, worth = 1.5, calls = true}
		var door: Array = Building.ROOMS[VanceFamily.HOME]
		return {place = Building.place(door[1]), x = door[2] - ARM, worth = 1.0} if life.band._can_reach(Building.place(door[1]), door[2] - ARM) else {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		job.busy = job.get("busy", 0.0) + delta
		one.start(Soldier.Does.STANDS)
		one.facing = 1.0
		if not job.has("rings"):
			job.rings = true
			if job.has("calls"):
				life.be_loud(one, 0.4, "switch")
			else:
				DoorVoice.knock(life.game, VanceFamily.HOME, 0.6, 3)
				life.game.alife.noise(one.place, one.x, 0.8, one, false, "knock")
				life.game.mimic.hear_people(one.place, one.x, 0.8, one.id_of())
		if job.busy < RINGS:
			return false
		if not job.has("said"):
			job.said = true
			_asks(life, one, job.has("calls"))
		return job.busy > RINGS + LISTENS

	func _asks(life: Living, one: Civilian, calls: bool) -> void:
		life.did("ask_ransom")
		var ransom := life.game.alife.ransom
		var father := life.game.alife.family.father()
		if ransom.held.is_empty():
			return
		if father == null or father.place != Building.place(VanceFamily.HOME) or not RoomCalls.can_talk(father):
			one.say(OutlawTalk.NOBODY_ANSWERS.pick_random(), "", 0.0)
			life.done_at["ask_ransom"] = life.now() - Ransom.ASKS_EVERY + 1.0
			return
		var name_of := VanceFamily.first_name(ransom.held.girl)
		var wants: String = (OutlawTalk.WANTS_RANSOM.pick_random() as String).format({girl = name_of})
		var pays := ransom.is_asked(father)
		var says: String = ((OutlawTalk.FATHER_PAYS if pays else OutlawTalk.FATHER_REFUSES).pick_random() as String).format({girl = name_of})
		life.game.event_log.note("daughter", "%s wants food and water from Garret Vance for %s%s: he %s" % [one.called, name_of, " over the intercom" if calls else "", "pays" if pays else "sends his men"], one.place)
		life.game.speech.exchange([[one, wants], [father, says]])

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		_asks(life, one, job.has("calls"))


## What her father had brought to the stairs of their floor.
class FetchRansom:
	extends Deed
	const SEARCHES := 3.0
	## Hours after he said yes when they go and look.
	const AFTER := 0.5

	func _init() -> void:
		words = "gets the ransom"
		speed = Person.HURRIES

	func plan(life: Living, one: Civilian) -> Dictionary:
		var ransom := life.game.alife.ransom
		if not DeedsOfRansom.holds(one) or not ransom.held.has("agreed") or life.now() - ransom.held.agreed < AFTER or not life.is_due("fetch_ransom", AFTER):
			return {}
		var at := ransom.landing()
		return {place = at[0], x = at[1], worth = 1.55} if at else {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if busy(life, one, job, delta, "search", "soft", 1.4, 0.2) < SEARCHES:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var ransom := life.game.alife.ransom
		life.did("fetch_ransom")
		if ransom.held.is_empty():
			return
		var got := 0
		for node: Node in life.game.place_called(job.place).get_children():
			var heap := node as Stash
			if heap == null or not heap.is_in_group("heaps") or absf(heap.position.x - job.x) > Ransom.WITHIN:
				continue
			for i in heap.items.size():
				var item: Item = heap.items[i]
				if item and (item.id in Civilian.FOOD or item.id == "water"):
					one.gets(item.code())
					heap.items[i] = null
					got += 1
			heap.changed()
		if got >= Ransom.PRICE.food:
			one.say(OutlawTalk.IS_PAID.pick_random(), "", 0.0)
			ransom.ends("her father has paid")
		elif ransom.held.has("lies"): # it was there, and somebody was faster
			one.say(OutlawTalk.NOTHING_THERE.pick_random(), "", 0.0)
			ransom.is_cheated()


## Garret, or one of his men, takes it out of the drawers at home and puts it down where he was told.
class PayRansom:
	extends Deed

	func _init() -> void:
		words = "brings the ransom"
		speed = Person.HURRIES
		goes_anywhere = true
		dares = true
		lasts = 600.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var ransom := life.game.alife.ransom
		if not one is VanceMan:
			return {}
		if not ransom.held.has("agreed") or ransom.held.has("lies"):
			one.memory.erase("ransom")
			return {}
		var at := ransom.landing()
		if at.is_empty() or not life.band._can_reach(at[0], at[1]):
			return {}
		if one.memory.has("ransom"): # something came between, and he still has it
			return {place = at[0], x = at[1], worth = 1.7, brings = one.memory.ransom}
		if life.game.alife.people.any(func(other: Folk) -> bool: return other is VanceMan and other != one and other.is_fit() and (other.memory.has("ransom") or other.living() and other.living() != life and other.living().job.get("deed", "") == "pay_ransom")):
			return {}
		if (one as VanceMan).is_father() and life.game.alife.family.guards().any(func(other: Folk) -> bool: return other.is_fit() and other.place == one.place):
			return {} # his men do that
		var drawer := _whose(life).store()
		return {place = life.home_path(), x = drawer.position.x, worth = 1.7} if drawer else {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var ransom := life.game.alife.ransom
		if ransom.held.is_empty() or not ransom.held.has("agreed"):
			return true
		if job.has("brings"):
			if busy(life, one, job, delta, "low") < 2.0:
				return false
			_puts_down(life, one, job)
			return true
		if busy(life, one, job, delta, "search", "soft", 1.4, 0.2) < 3.0:
			return false
		if not _takes(life, one, job):
			ransom.is_cheated()
			return true
		var at := ransom.landing()
		job.merge({place = at[0], x = at[1], there = false, busy = 0.0}, true)
		one.pose = ""
		return false

	## Garret has the food in his own drawer, and his men take it from there.
	static func _whose(life: Living) -> Living:
		var father := life.game.alife.family.father()
		return father.living() if father and father.living() else life

	func _takes(life: Living, one: Civilian, job: Dictionary) -> bool:
		job.brings = []
		for what: Array in [[Civilian.FOOD, Ransom.PRICE.food], [["water"], Ransom.PRICE.water]]:
			for id: String in what[0]:
				while job.brings.filter(func(each: String) -> bool: return each in what[0]).size() < what[1] and _whose(life).takes_from_drawer(id, one):
					job.brings.append(id)
					one.gets(id)
		_whose(life).count()
		if job.brings.size() < Ransom.PRICE.food:
			return false
		one.memory.ransom = job.brings
		return true

	func _puts_down(life: Living, one: Civilian, job: Dictionary) -> void:
		var level := life.game.place_called(job.place)
		for id: String in job.brings:
			if one.loses(id):
				Stash.drop(level, Item.new(id), job.x, 40.0)
		one.memory.erase("ransom")
		life.game.alife.ransom.held.lies = true
		one.say(OutlawTalk.PUTS_IT_DOWN.pick_random(), "", 0.0)

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var ransom := life.game.alife.ransom
		if not ransom.held.has("agreed") or not job.has("brings") and not _takes(life, one, job):
			return
		var at := ransom.landing()
		_puts_down(life, one, {place = at[0], x = at[1], brings = job.brings})
