class_name AtPost
extends RefCounted
## Whoever stands guard or walks a round is still a person: they shift from foot to foot with their arms crossed, talk to
## themselves, chat with whoever stands beside them, and eat and drink what they have when they need it. A new kind of guard duty
## only needs its deed in POSTS. How it looks is WaitLook, what they say is their own mumble().

const POSTS := ["guard_stairs", "walk_floor", "stand_watch", "guard_round", "guard_family", "guard_halls", "order_patrol"]
## Hours that they keep standing in one way, and how often of five times that is upright with the arms down.
const SHIFTS := 0.12
const UPRIGHT := 2
## So much more rarely than on the way somebody at a post talks to themselves.
const QUIETER := 2.0
## So far apart two stand who were sent to guard the same spot.
const APART := 64.0


## Whether they have got to where they stand guard, or to one of the stops of their round.
static func is_on(one: Folk, game: Game) -> bool:
	var band := game.alife.band_of(one)
	if band == null or band.living == null:
		return false
	if game.alife.partners.has(one):
		var order := game.alife.orders.order_of(one)
		if order.get("what", "") == "stay":
			return is_sentry(order) and one.place == order.place and absf(one.x - order.x) <= Orders.ON_SPOT
	var job := band.living.job
	return band.wants == Band.Wants.DO and band.leader() == one and job.get("there", false) and one.place == job.place and _is_post(job)


static func _is_post(job: Dictionary) -> bool:
	return job.deed in POSTS or job.deed == "police_job" and job.has("stint")


## Sent to guard a place, not only told to wait there.
static func is_sentry(order: Dictionary) -> bool:
	return order.get("plan", {}).get("what", "") == "guard"


## A meal does not have to wait until they are relieved. True while they have it.
static func eats(one: Civilian, job: Dictionary) -> bool:
	if not _is_post(job):
		return false
	if one.does in [Soldier.Does.EATS, Soldier.Does.DRINKS]:
		return true
	if one.mind.sure_of(Mind.IT) > 0.35:
		return false
	var levels := one.needs.levels
	if levels.food < Person.EATS_BELOW and one.kit.rations > 0:
		one.start(Soldier.Does.EATS)
	elif levels.water < Person.EATS_BELOW and one.kit.water > 0:
		one.start(Soldier.Does.DRINKS)
	return one.does in [Soldier.Does.EATS, Soldier.Does.DRINKS]


## One of WaitLook.MOTIONS, or "" while they stand with their arms down.
static func stance(one: Folk, game: Game) -> String:
	return "" if posmod(hash("%s %d" % [one.id_of(), int(game.traces.now() / SHIFTS)]), 5) < UPRIGHT else "stands"


## Where somebody stands who is sent to guard a spot, beside those who guard it already.
static func free_spot(one: Folk, game: Game, place: String, x: float) -> float:
	var taken := []
	for id: String in game.alife.partners.with:
		var order: Dictionary = game.alife.partners.with[id].get("order", {})
		if id != one.id_of() and is_sentry(order) and order.what == "stay" and order.place == place:
			taken.append(order.x)
	var width := game.building.width(place)
	for i in 2 * taken.size() + 2: # by turns to the right and to the left
		var at := x + APART * ceilf(i / 2.0) * (1.0 if i % 2 else -1.0)
		if at > APART and at < width - APART and not taken.any(func(other: float) -> bool: return absf(other - at) < APART * 0.9):
			return at
	return x
