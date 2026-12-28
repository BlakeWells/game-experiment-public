class_name DeedsOfFavor
extends RefCounted
## What somebody does because the survivor asked them to, see Favors.


## They stand where they were asked to and look both ways. What happens when they see something is up to Favors.run.
class Watch:
	extends Deed
	const TURNS_EVERY := 6.0

	func _init() -> void:
		words = "keeps watch for the player"
		lasts = 3600.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life.game.favors.is_watching(one) or life._is_starving(one):
			return {}
		var at: Array = one.memory.watches_at
		return {place = at[0], x = at[1], worth = 1.9}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if one.does != Soldier.Does.STANDS and one.does != Soldier.Does.LISTENS:
			one.start(Soldier.Does.STANDS)
		if not one.is_talking():
			job.busy = job.get("busy", 0.0) + delta
			if job.busy > TURNS_EVERY:
				job.busy = 0.0
				one.facing = -1.0 if one.facing > 0.0 else 1.0
		return not life.game.favors.is_watching(one)


## Drawer after drawer for something that the survivor needs. Half of it they lay down in front of the door.
class LookFor:
	extends DeedsOfFood.Search
	const FLATS := 3
	const KNOCKS_FOR := 1.8

	func _init() -> void:
		super()
		words = "looks for something for the player"
		tires = false

	func plan(life: Living, one: Civilian) -> Dictionary:
		var wants: Dictionary = one.memory.get("looks_for", {})
		if wants.is_empty() or life._is_starving(one) or one.mind.is_afraid():
			return {}
		if not _is_done(life, one):
			var best := best_flat(life, one)
			if best:
				return {place = best, x = life.game.building.width(best) / 2.0, worth = 1.25}
			if wants.found.is_empty() and life.now() < wants.until: # everything is shut or empty for now
				return {}
		if life.lives_with_player():
			return {place = life.home_path(), x = life.game.building.width(life.home_path()) / 2.0, worth = 1.3, brings = true}
		var door := life.game.requests._door()
		return {place = door[0], x = door[1], worth = 1.3, brings = true}

	func _is_done(life: Living, one: Civilian) -> bool:
		var wants: Dictionary = one.memory.looks_for
		return wants.found.size() >= Favors.THINGS[wants.what].many or wants.tried >= FLATS or life.now() > wants.until

	func _has_enough(life: Living, one: Civilian) -> bool:
		return not one.memory.has("looks_for") or _is_done(life, one)

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not one.memory.has("looks_for"): # I have asked for it already
			return true
		if not job.has("brings"):
			if not super(life, one, job, delta):
				return false
			one.memory.looks_for.tried += 1
			return true
		if one.is_talking():
			return false
		job.busy = job.get("busy", 0.0) + delta
		if job.busy < KNOCKS_FOR and Building.home_of(Building.short(one.place)) != Flats.HOME:
			one.facing = 1.0
			one.pose = "beat"
			if one.does != Soldier.Does.WORKS:
				one.start(Soldier.Does.WORKS)
			if int(job.busy / 0.6) >= int(job.get("knocks", 0)):
				job.knocks = int(job.busy / 0.6) + 1
				DoorVoice.knock(life.game, Flats.HOME, 0.4)
				life.game.alife.noise(one.place, one.x, 0.55, one, false, "knock")
				life.game.mimic.hear_people(one.place, one.x, 0.55, one.id_of())
			return false
		one.pose = ""
		one.start(Soldier.Does.STANDS)
		var mine := life.game.favors.share_of(one)
		one.say((FavorsTalk.AT_DOOR if mine else FavorsTalk.FOUND_NONE).pick_random(), "", 0.0)
		_lay_down(life, one)
		return true

	func _lay_down(life: Living, one: Civilian) -> void:
		for id: String in life.game.favors.share_of(one):
			one.loses(id)
			Stash.drop(life.game.place_called(one.place), Item.new(id), one.x + 24.0)
		one.memory.erase("looks_for")

	## Only what I asked for, and what they want themselves as always.
	func _take(life: Living, one: Civilian, drawer: Stash) -> int:
		drawer._fill()
		var wants: Dictionary = one.memory.looks_for
		var got := 0
		for i in drawer.items.size():
			var item: Item = drawer.items[i]
			if item and item.id in Favors.THINGS[wants.what].ids and wants.found.size() < Favors.THINGS[wants.what].many:
				one.gets(Toolbox.as_kept(item))
				wants.found.append(item.id)
				drawer.items[i] = null
				got += 1
		return got + super(life, one, drawer)

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		if not one.memory.has("looks_for"):
			return
		if not job.has("brings"):
			super(life, one, job)
			one.memory.looks_for.tried += 1
			return
		var was := one.place
		one.place = job.place
		_lay_down(life, one)
		one.place = was
