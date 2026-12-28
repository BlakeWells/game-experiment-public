class_name DeedsOfCleaning
extends RefCounted
## Everybody keeps the place where they live in order, one more than the other: cans go into the bin, somebody picks up what lies on the
## floor, and blood is mopped up. The Lieutenant can have that done by the people who sleep in the guest room. Mopping can be heard.
## What there is to clean up comes from Trash and Scars.

## So long a stretch of floor is cleaned from one spot.
const STRETCH := 90.0
## No one mops around somebody who still lies there.
const BODY := 80.0
## Points from which on the Lieutenant minds: a stretch with blood counts BLOODY, and a piece of rubbish 1.
const DIRTY := 3
const BLOODY := 2
const PICKS_FOR := 1.5
const MOPS_FOR := Vector2(5.0, 15.0)
## Game hours.
const TRIES_AGAIN := 0.4
const LOUD_PICK := 0.08
const LOUD_MOP := 0.28


## Everything that they would clean up in one of these places: [{x, from, to, piece, much}], from left to right. `piece` is a Litter or null.
static func spots(game: Game, place: String, blood := true, litter := true) -> Array:
	var found := []
	var level := game.place_called(place)
	if litter:
		for piece: Node2D in level.pieces():
			if piece is Litter:
				found.append({x = piece.position.x, piece = piece, much = 1})
	if blood:
		var bodies := level.stashes().filter(func(stash: Stash) -> bool: return stash is Corpse)
		var stretch := {}
		for x: float in game.bullets.scars.blood_at(place):
			if bodies.any(func(body: Stash) -> bool: return absf(body.position.x - x) < BODY):
				continue
			if stretch.is_empty() or x - stretch.from > STRETCH:
				stretch = {from = x, to = x, x = x, piece = null, much = 0}
				found.append(stretch)
			stretch.to = x
			stretch.x = (stretch.from + x) / 2.0
			stretch.much += 1
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.x < b.x)
	return found


## How bad it looks at home, all rooms together.
static func dirt(life: Living) -> int:
	var points := 0
	for place: String in life.game.trash.rooms_of(life):
		for spot: Dictionary in spots(life.game, place):
			points += 1 if spot.piece else BLOODY
	return points


static func whoever_cleans(game: Game) -> Array:
	return game.alife.alive().filter(func(one: Folk) -> bool: return one.memory.has("cleans"))


static func _is_calm_at_home(life: Living, one: Civilian) -> bool:
	return life.home_path() != "" and life.is_at_home() and not one.mind.is_afraid() and one.mind.sure_of(Mind.IT) < 0.3 and not Living.WAYS[life.way].get("robs", false) and not (life is Duty and (life as Duty).engine_comes_first())


## The room of theirs with the most to do that they can get to: {place, x, spots}, or {}.
static func _worst(life: Living, one: Civilian, deed: Deed, blood: bool, litter: bool) -> Dictionary:
	var best := {}
	for place: String in life.game.trash.rooms_of(life):
		var here := spots(life.game, place, blood, litter)
		if here and (best.is_empty() or here.size() > best.spots.size()) and life.band.is_way_to(place, here[0].x):
			best = {place = place, x = here[0].x, spots = here}
	return best


## Cans and wrappers from their pockets into the bin of their home.
class BinIt:
	extends Deed

	func _init() -> void:
		words = "throws something away"
		goes_out = false
		lasts = 60.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life.is_at_home() or life.game.trash.due(one).is_empty():
			return {}
		var bin := life.game.trash.bin_of(life)
		return {place = bin[0], x = bin[1] - ARM / 2.0, worth = 0.5} if bin else {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		one.facing = 1.0
		if busy(life, one, job, delta, "search", "soft", 1.2, 0.1) < 1.2:
			return false
		at_once(life, one, job)
		return true

	## Whoever came along gives them theirs.
	func at_once(life: Living, _one: Civilian, job: Dictionary) -> void:
		for other: Civilian in life.own():
			if life.is_at_home():
				life.game.trash.throw_in(other, job.place, job.x)


## Goes from one spot to the next and cleans up there. `job.spots` is what is left to do.
class CleanUp:
	extends Deed

	func _init() -> void:
		goes_out = false
		lasts = 150.0

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if job.spots.is_empty():
			return true
		var spot: Dictionary = job.spots[0]
		if spot.piece and (not is_instance_valid(spot.piece) or spot.piece.is_queued_for_deletion()): # somebody else took it
			job.spots.pop_front()
			return false
		if not job.get("there", false):
			var away := 14.0 if spot.piece else 44.0 # as far as the arm or the mop reaches
			var to: float = (spot.piece.position.x if spot.piece else spot.x)
			job.side = job.get("side", signf(to - one.x) if to != one.x else 1.0)
			if not step(life, one, to - job.side * away, delta):
				return false
			job.there = true
			job.busy = 0.0
			one.facing = job.side
		var ends := false
		if spot.piece:
			ends = busy(life, one, job, delta, "low", "soft", PICKS_FOR, LOUD_PICK) >= PICKS_FOR
		else:
			var part := busy(life, one, job, delta, "mops", "cloth", WorkArms.lasts_for("mops"), LOUD_MOP) / takes(spot)
			life.game.bullets.scars.pales(job.place, spot.from - 1.0, spot.to + 1.0, 1.0 - 0.8 * part)
			ends = part >= 1.0
		if ends:
			cleans(life, one, job.place, spot)
			job.spots.pop_front()
			job.cleaned = job.get("cleaned", 0) + 1
			job.there = false
			job.erase("side")
			one.pose = ""
		return false

	static func takes(spot: Dictionary) -> float:
		return clampf(MOPS_FOR.x + spot.much * 0.5, MOPS_FOR.x, MOPS_FOR.y)

	static func cleans(life: Living, one: Civilian, place: String, spot: Dictionary) -> void:
		if spot.piece == null:
			life.game.bullets.scars.mop(place, spot.from - 1.0, spot.to + 1.0)
			return
		life.game.trash.takes(one, spot.piece.kind, true)
		spot.piece.vanish(life.game, place)

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		for spot: Dictionary in job.spots:
			cleans(life, one, job.place, spot)
		job.spots.clear()

	## Whoever was called away before anything was clean comes back to it soon.
	static func _was_at_it(life: Living, deed: String, every: float, job: Dictionary) -> void:
		life.did(deed)
		if not job.get("cleaned", 0):
			life.done_at[deed] -= every - TRIES_AGAIN

	func done(_life: Living, _one: Civilian, job: Dictionary) -> float:
		var cleaned: float = job.get("cleaned", 0)
		return cleaned / (cleaned + job.spots.size()) if job.has("spots") and job.get("busy", 0.0) > 0.0 else -1.0


## What lies about at home. The more careful they are the sooner it bothers them.
class Tidy:
	extends CleanUp
	const EVERY := 6.0
	const AT_ONCE := 6
	## Below this they only do it once it is a real mess.
	const SLOPPY := 0.35
	const MESS := 6

	func _init() -> void:
		super()
		words = "tidies up"

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life.is_due("tidy", EVERY) or not DeedsOfCleaning._is_calm_at_home(life, one):
			return {}
		var next := DeedsOfCleaning._worst(life, one, self, false, true)
		if next.is_empty() or one.data.careful < SLOPPY and next.spots.size() < MESS:
			return {}
		next.spots = next.spots.slice(0, AT_ONCE)
		return next.merged({worth = 0.15 + 0.35 * one.data.careful})

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		_was_at_it(life, "tidy", EVERY, job)

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		life.did("tidy")


## Blood where they live. Officers leave it to the people they took in, if there are any who can do it.
class Mop:
	extends CleanUp
	const EVERY := 3.0

	func _init() -> void:
		super()
		words = "mops up blood"

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life.is_due("mop", EVERY) or not DeedsOfCleaning._is_calm_at_home(life, one):
			return {}
		if life is Duty and (DeedsOfCleaning.whoever_cleans(life.game) or life.game.alife.custody.guests().any(func(who: Civilian) -> bool: return AskToClean.may_ask_to_clean(life, who))):
			return {}
		var next := DeedsOfCleaning._worst(life, one, self, true, false)
		return next.merged({worth = 0.3 + 0.3 * one.data.careful}) if next else {}

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		_was_at_it(life, "mop", EVERY, job)

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		life.did("mop")


## The Lieutenant has had enough of it and asks one of the people from the guest room.
class AskToClean:
	extends DeedsOfPolice.AskHelp
	const EVERY_SO_OFTEN := 10.0
	const NOT_AGAIN := 12.0
	const YES := 0.75

	func _init() -> void:
		super()
		words = "asks somebody to clean up"

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life is Duty or not life.game.alife.quartermaster.is_head(one) or not life.is_at_home() or not life.is_due("ask_cleaning", EVERY_SO_OFTEN) or life.game.alife.ascent.has_begun():
			return {}
		if DeedsOfCleaning.whoever_cleans(life.game) or DeedsOfCleaning.dirt(life) < DIRTY:
			return {}
		var who := DeedsOfCleaning.whom_to_ask(life)
		return {place = who.place, x = who.x - signf(who.x - one.x) * (NEAR - 10.0), worth = 0.8, who = who.id_of()} if who else {}

	static func may_ask_to_clean(life: Living, who: Civilian) -> bool:
		return who.living() != null and who.living().is_guest() and who.living().is_shared() and who.is_fit() and who.is_awake() and not who.is_talking() and not who.is_chatting() and not who.yields.cuffed and not life.game.alife.custody.has(who) and not who.memory.has("cleans") and life.now() - who.memory.get("asked_to_clean", -INF) > NOT_AGAIN

	func may_be_asked(life: Living, who: Civilian) -> bool:
		return may_ask_to_clean(life, who)

	func words_for(yes: bool) -> Array:
		return [CleaningTalk.ASKS.pick_random(), (CleaningTalk.WILL if yes else CleaningTalk.WONT).pick_random(), (CleaningTalk.THANKS if yes else CleaningTalk.NO_HARM).pick_random()]

	func says_yes(life: Living, one: Civilian, who: Civilian) -> bool:
		who.memory.asked_to_clean = life.now()
		var yes: bool = randf() < YES + (who.data.careful - 0.5) * 0.3 + who.mind.opinions.of(one.id_of()) / 250.0
		if yes:
			DeedsOfCleaning.puts_on_duty(life.game, who)
		return yes

	func has_asked(life: Living) -> void:
		life.did("ask_cleaning")


## Somebody at the base who can be asked and is there, or null.
static func whom_to_ask(life: Living) -> Civilian:
	for who: Civilian in life.game.alife.custody.guests():
		if AskToClean.may_ask_to_clean(life, who) and Building.home_of(Building.short(who.place)) == life.band.home:
			return who
	return null


static func puts_on_duty(game: Game, who: Civilian) -> void:
	who.memory.cleans = game.traces.now()
	who.living().stop()


## Whoever said yes goes through all rooms, until nothing is left or they have done enough for a day.
class CleaningDuty:
	extends CleanUp
	const LASTS := 8.0

	func _init() -> void:
		super()
		words = "cleans up for the police"
		lasts = 240.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not one.memory.has("cleans"):
			return {}
		if life.now() - one.memory.cleans > LASTS or not life.is_guest():
			one.memory.erase("cleans")
			return {}
		if one.mind.is_afraid() or not life.is_at_home():
			return {}
		var next := DeedsOfCleaning._worst(life, one, self, true, true)
		if next.is_empty():
			one.memory.erase("cleans")
			return {}
		return next.merged({worth = 0.95})

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not super(life, one, job, delta):
			return false
		if DeedsOfCleaning._worst(life, one, self, true, true).is_empty():
			one.memory.erase("cleans")
			one.say(CleaningTalk.IS_DONE.pick_random(), "", 0.0)
		return true
