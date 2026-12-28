class_name DeedsOfFood
extends RefCounted
## Finding something to eat and to drink. Everything they take is a real thing out of a real drawer, and is gone from there.


## From drawer to drawer through a flat, their own first, until they have enough. A locked door they kick in now and then.
class Search:
	extends Deed
	const TAKES := 5.0
	const RUMMAGES := 0.5
	## No more meals than this from one round, for each of them.
	const FINDS := 2

	func _init() -> void:
		words = "searches"
		tires = true
		gets_in = true
		lasts = 300.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if life.content():
			return {}
		var home := life.home_path()
		if home and not life.uses_every_drawer() and life.game.is_loaded(home) and not _left_in(life, home).is_empty():
			return {place = home, x = _left_in(life, home)[0].position.x, worth = 0.95}
		var best := best_flat(life, one)
		if best == "":
			return {}
		return {place = best, x = life.game.building.width(best) / 2.0, worth = 0.35 + 0.6 * (1.0 - float(life.meals()) / life.enough) + (0.6 if life._is_starving(one) else 0.0) - (0.3 if life.way == "begs" else 0.0)}

	## The nearest one that they are not afraid of and get into, or "".
	func best_flat(life: Living, one: Civilian) -> String:
		var worths := {}
		for path: String in life.band._unsearched_around(1):
			worths[path] = nearness(life, one, path, 0.0) * ((0.85 if life.may_pick(Building.short(path)) else 0.45) if life.game.is_locked(Building.short(path)) else 1.0) * randf_range(0.7, 1.0) - one.mind.fears(path)
		var places := worths.keys()
		places.sort_custom(func(a: String, b: String) -> bool: return worths[a] > worths[b])
		for path: String in places: # looking for a way takes long, so the best one comes first
			if worths[path] > 0.0 and life.can_go(one, {place = path, x = life.game.building.width(path) / 2.0}, self):
				return path
		return ""

	func at_locked(_life: Living, one: Civilian, _room: String) -> Entry:
		return Entry.KICKS if one.mind.nerve() > 0.25 else Entry.LEAVES

	func _has_enough(life: Living, _one: Civilian) -> bool:
		return life.content()

	func _left_in(life: Living, path: String) -> Array:
		return life.game.place_called(path).get_children().filter(func(node: Node) -> bool:
			return node is Stash and not node is Corpse and not node.is_queued_for_deletion() and node.name != StringName(life.stores.get(path, "")) and not life.been_through.has("%s %s" % [Building.short(path), node.name]) and not life.game.alife.ransom.is_it(life, path, node))

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not job.has("at"):
			if life.game.alife.bases.is_off_limits(life, one, one.place): # now they see whose place it is
				one.say(GroupTalk.LEAVES_IT.pick_random(), "scouts", 0.5)
				life.band._looked[one.place] = life.now()
				return true
			if life.game.alife.bases.whose(one.place) and not life.game.alife.bases.lives_there(one, one.place) and not job.has("risks"):
				job.risks = true
				one.say(GroupTalk.RISKS.pick_random(), "scouts", 0.5)
			if _is_somebodys(life, one.place):
				one.say(["Somebody lives here.", "These are somebody's things. Not this one."].pick_random(), "scouts", 0.5)
				life.band._looked[one.place] = life.now()
				return true
			var left := _left_in(life, one.place)
			if left.is_empty() or _has_enough(life, one) or job.get("got", 0) >= FINDS * life.own().size():
				_has_searched(life, one.place)
				return true
			var taken := _taken(life, one, job)
			var free := left.filter(func(drawer: Stash) -> bool: return not drawer in taken)
			var last := _takes_over(life, one, job, left) if free.is_empty() else null
			if last:
				free.append(last)
			if free.is_empty(): # the others are at the last ones
				one.start(Soldier.Does.STANDS)
				job.waited = job.get("waited", 0.0) + delta
				return job.waited > TAKES * 3.0
			free.sort_custom(func(a: Stash, b: Stash) -> bool: return absf(a.position.x - one.x) < absf(b.position.x - one.x))
			job.at = free[0]
			job.busy = 0.0
		if not is_instance_valid(job.at) or job.at.get_parent() == null:
			job.erase("at")
			return false
		if not job.busy > 0.0 and not step(life, one, job.at.position.x, delta):
			if Walking.shut_between(life.game, one.place, one.x, job.at.position.x) != null: # behind a door that stays shut
				_done(life, one.place, job.at)
				job.erase("at")
			return false
		life.band._for = minf(life.band._for, 200.0)
		if busy(life, one, job, delta, "low" if job.at.on_floor or job.at.position.y > 280.0 else "search", "soft", 1.6, RUMMAGES * lerpf(0.6, 1.3, one.data.loud)) < TAKES:
			return false
		job.got = job.get("got", 0) + _take(life, one, job.at)
		job.erase("at")
		one.start(Soldier.Does.STANDS)
		return false

	## Whoever goes along takes another drawer.
	func help(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var mine: Dictionary = job.get_or_add("helpers", {}).get_or_add(one.id_of(), {})
		if not is_instance_valid(mine.get("at")):
			var taken := _taken(life, one, job)
			var left := _left_in(life, one.place).filter(func(drawer: Stash) -> bool: return not drawer in taken and Walking.shut_between(life.game, one.place, one.x, drawer.position.x) == null)
			if left.is_empty() or life.content() or job.get("got", 0) >= FINDS * life.own().size():
				one.pose = ""
				return false
			left.sort_custom(func(a: Stash, b: Stash) -> bool: return absf(a.position.x - one.x) < absf(b.position.x - one.x))
			mine.at = left[0]
			mine.busy = 0.0
		if not mine.busy > 0.0 and not step(life, one, mine.at.position.x, delta):
			return true
		if busy(life, one, mine, delta, "low" if mine.at.on_floor or mine.at.position.y > 280.0 else "search", "soft", 1.6, RUMMAGES * lerpf(0.6, 1.3, one.data.loud)) < TAKES:
			return true
		job.got = job.get("got", 0) + _take(life, one, mine.at)
		mine.erase("at")
		one.pose = ""
		one.start(Soldier.Does.STANDS)
		return true

	## What somebody else in the same room is going through or on the way to, also when they do not belong together.
	func _taken(life: Living, one: Civilian, job: Dictionary) -> Array:
		return _others_at_it(life, one, job).map(func(each: Array) -> Variant: return each[1].get("at")).filter(is_instance_valid)

	## Everybody else who searches here, each as [who, what they are at].
	func _others_at_it(life: Living, one: Civilian, job: Dictionary) -> Array:
		var all := []
		for band: Band in life.game.alife.bands:
			var theirs: Dictionary = band.living.job if band.living else {}
			if band.place() != one.place or theirs.get("deed", "") not in ["search", "supply", "find_plug", "police_job"]:
				continue
			if theirs != job or band.leader() != one:
				all.append([band.leader(), theirs])
			for id: String in theirs.get("helpers", {}):
				if id != one.id_of():
					all.append([life.game.alife.person(id), theirs.helpers[id]])
		return all

	## The last one belongs to whoever is nearer to it, not to somebody who still has to come from the other end of the flat.
	func _takes_over(life: Living, one: Civilian, job: Dictionary, left: Array) -> Stash:
		for each: Array in _others_at_it(life, one, job):
			var at: Variant = each[1].get("at")
			if is_instance_valid(each[0]) and is_instance_valid(at) and at in left and each[1].get("busy", 0.0) <= 0.0 and absf(at.position.x - one.x) < absf(at.position.x - each[0].x) - 100.0:
				each[1].erase("at")
				return at
		return null

	func _done(life: Living, path: String, drawer: Stash) -> void:
		life.has_searched("%s %s" % [Building.short(path), drawer.name])

	## Food first, then what they could use. What they leave shows that somebody was there.
	func _take(life: Living, one: Civilian, drawer: Stash) -> int:
		drawer._fill()
		life.game.alife.bases.sees_thief(one)
		var got := 0
		for i in Civilian.guns_first(drawer.items):
			var item: Item = drawer.items[i]
			if item == null:
				continue
			if _picks(life, one, item):
				one.gets(Civilian.as_taken(item))
				drawer.items[i] = null
				got += _counts(life, one, item.id)
		drawer.set_meta("searched_by", one.id_of())
		_done(life, one.place, drawer)
		life.game.traces.add(one.place, drawer.position.x, "touch", 1.0, 0.0, one.id_of())
		drawer.changed()
		if got > 0:
			one.say(one.find_words(), "finds", 0.4)
		return got

	func _picks(life: Living, one: Civilian, item: Item) -> bool:
		return item.id in Civilian.FOOD and life.meals() < life.enough or item.id == "water" and life.bottles() < Living.WAYS[life.way].water or one.wants_thing(item.id)

	## Meals found in one round, see FINDS.
	func _counts(_life: Living, _one: Civilian, id: String) -> int:
		return int(id in Civilian.FOOD)

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		if _is_somebodys(life, job.place) or life.game.alife.bases.is_off_limits(life, one, job.place):
			life.band._lives[job.place] = true
			life.band._looked[job.place] = life.now()
			return
		var was := one.place
		one.place = job.place
		var got := 0
		for drawer: Stash in _left_in(life, job.place):
			if not _has_enough(life, one) and got < FINDS * life.own().size():
				got += _take(life, one, drawer)
		_has_searched(life, job.place)
		one.place = was

	## They only see that once they are in there.
	func _is_somebodys(life: Living, path: String) -> bool:
		return Building.is_apartment(Building.short(path)) and life.band._others_in(path) != null and not life.band._is_free_to_take(path)

	func _has_searched(life: Living, path: String) -> void:
		life.band._looked[path] = life.now()
		life.band._looked["empty " + path] = life.now()
		life.game.alife.looted[path] = life.now()
		if _left_in(life, path).is_empty(): # with enough in the bag they leave some drawers for another time
			life.has_searched_all(path)


## Something to eat lies on the floor where they are. Whoever threw it there knew that.
class PickUp:
	extends Deed

	func _init() -> void:
		words = "picks something up"
		goes_out = false

	func plan(life: Living, one: Civilian) -> Dictionary:
		if Band._is_theirs(one.place) or life.game.alife.bases.is_off_limits(life, one, one.place): # what lies about in my apartment is mine
			return {}
		var best: Stash = null
		for node in life.game.place_called(one.place).get_children():
			var heap := node as Stash
			if heap == null or not heap.is_in_group("heaps") or heap.is_queued_for_deletion() or absf(heap.position.x - one.x) > 480.0 or life.game.alife.ransom.is_it(life, one.place, heap) or not heap.items.any(func(item: Item) -> bool: return item != null and _wants(life, one, item.id)):
				continue
			if Walking.shut_between(life.game, one.place, one.x, heap.position.x) == null and (best == null or absf(heap.position.x - one.x) < absf(best.position.x - one.x)):
				best = heap
		return {place = one.place, x = best.position.x, worth = 1.2, heap = best} if best else {}

	func _wants(life: Living, one: Civilian, id: String) -> bool:
		return id in Civilian.FOOD and life.meals() < life.enough + 2 or id == "water" and life.bottles() < 4 or one.wants_thing(id)

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not is_instance_valid(job.heap) or job.heap.is_queued_for_deletion():
			return true
		if busy(life, one, job, delta, "low") < 1.2:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var heap: Stash = job.heap
		life.game.alife.bases.sees_thief(one)
		for i in Civilian.guns_first(heap.items):
			if heap.items[i] and _wants(life, one, heap.items[i].id):
				one.gets(Civilian.as_taken(heap.items[i]))
				heap.items[i] = null
		heap.changed()


## The pockets of somebody who needs nothing any more. They only know of bodies they have seen.
class StripBody:
	extends Deed

	func _init() -> void:
		words = "goes through the pockets of a body"

	func plan(life: Living, one: Civilian) -> Dictionary:
		if life.content() and not one is Officer and not one.wants_gun(): # they look for more than food
			return {}
		for body in life.game.carrion.all():
			var key := "body " + body.id
			if not one.mind.found.has(key) or life.been_through.has(key):
				continue
			var at: Array = one.mind.bodies.get(key, [body.place, body.x])
			# They need not know what is in the pockets. A card that hangs there is seen, and the
			# police know which of them carried the part for their radio.
			return {place = at[0], x = at[1], worth = 1.45 if one is Officer and body.body.items.any(func(item: Item) -> bool: return item != null and item.id == Ascent.CARD) or one is Officer and life.game.alife.police_radio.is_carrier(body.id) else 0.7 - 0.3 * one.data.careful, body = body.id}
		return {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not job.has("spoke"):
			job.spoke = true
			one.say(["I'm sorry. You don't need it any more.", "Don't look. Just take it.", "Forgive me."].pick_random(), "strips", 0.0)
		if busy(life, one, job, delta, "low", "soft", 1.5, 0.3) < 5.0:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		life.been_through["body " + job.body] = life.now()
		var lies := life.game.carrion.called(job.body)
		if lies == null or lies.place != job.place:
			return
		lies.body._fill()
		for i in Civilian.guns_first(lies.body.items):
			var item: Item = lies.body.items[i]
			if item and (item.id in Civilian.FOOD or item.id == "water" or one.wants_thing(item.id)):
				one.gets(Civilian.as_taken(item))
				lies.body.items[i] = null
		lies.body.changed()


## At a tap as long as one runs, and every empty bottle with it. Once the pipes are dry they have to go and look for more.
class DrinkAtTap:
	extends Deed

	func _init() -> void:
		words = "gets water"

	func plan(life: Living, one: Civilian) -> Dictionary:
		var thirst: float = 1.0 - one.needs.levels.water
		var empty: bool = one.pack.count("bottle") > 0 and one.kit.water < Living.WAYS[life.way].water
		if thirst < 0.4 and not empty or thirst < 0.8 and one.kit.water > 0 and life.is_boarded():
			return {}
		var places := [one.place]
		if life.home_path():
			places.append(life.home_path())
		places.append_array(life.band._flats_around(1).filter(func(path: String) -> bool: return life.game.is_loaded(path) and one.mind.been.has(path) and not life.game.is_locked(Building.short(path))))
		for path: String in places:
			var tap := _tap_in(life, path)
			if tap:
				return {place = path, x = tap.position.x, worth = 0.25 + thirst * (1.3 if one.kit.water == 0 else 0.6), tap = str(tap.name)}
		return {}

	func _tap_in(life: Living, path: String) -> Faucet:
		if not life.game.is_loaded(path):
			return null
		var runs := life.may_draw(path)
		for node in life.game.place_called(path).get_children():
			if node is Faucet and (runs or node.own_water):
				return node
		return null

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var tap := life.game.place_called(one.place).get_node_or_null(job.tap) as Faucet
		if tap and life.game.blackout.is_brown() and life.is_due("told of the water", INF):
			life.did("told of the water")
			one.mind.keep_for_others("water", one.place, one.x)
		if tap == null or not tap.own_water and life.game.blackout.left_in(one.place) <= 0:
			life.did("dry " + Building.home_of(Building.short(one.place)))
			one.say("No. No, no. Not the water too.", "dry", 3.0)
			return true
		tap._runs = 0.3
		if busy(life, one, job, delta, "tap", "", 1.2, 0.2) < 4.0:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var tap := life.game.place_called(job.place).get_node_or_null(job.tap) as Faucet
		var takes := func(many: int) -> int: return many if tap and tap.own_water else life.game.blackout.draws(job.place, many)
		var half_litre: float = Item.ALL.water.gives.water
		one.needs.levels.water = minf(1.0, one.needs.levels.water + half_litre * takes.call(ceili((1.0 - one.needs.levels.water) / half_litre)))
		while one.pack.has("bottle") and takes.call(1) > 0:
			one.loses("bottle")
			one.gets("water")
