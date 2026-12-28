class_name Groups
extends RefCounted
## People who belong together, and what they are after (`game.alife.groups`). A Band is who lives and walks together, and there
## are never more than three of them. A Group is one or more bands: it forms by itself as soon as two people stay together, and
## friends who do not want to live in one flat can still stand by each other. It has a name, and always one goal that everybody
## in it works for: what the goal needs is worth more to them than it would be otherwise, see `lifts`. Nobody in a group is
## ever an enemy of the others in it.
##
## They choose the goal together, each by who they are and what they know, and choose again when it is reached, when somebody
## is missing, when they hear something new, and every THINKS_AGAIN hours. Those who live elsewhere only learn of it when they
## meet, or over the intercom. The factions are groups as well, with a goal that comes from what they are doing: `all_of_them`
## has everybody, for the list of the spectating screen. The words are in GroupTalk.

## The goals of residents. `words`: for the panels, `brief`: where there is little room, `deeds`: what brings them nearer to it. The ways out are goals too, and there
## Escape says what they do. A new one needs a line here, one in `_wish`, one in `progress` and one in GroupTalk.
const GOALS := {
	"stock": {words = "Put food by for everybody", brief = "Food for all", deeds = ["search", "pick_up", "strip_body", "store", "fetch", "swap", "take_own"]},
	"hold": {words = "Make their home safe", brief = "A safe home", deeds = ["board_up", "light", "set_light", "candle", "store", "take_own"]},
	"power": {words = "Get the power back on their floor", brief = "Power back on", deeds = ["power", "engine", "gather_engine", "find_plug", "take_plug", "open_to_engine", "mains", "take_own"]},
	"live_off": {words = "Live off what others have", brief = "Live off others", deeds = ["rob", "search", "strip_body", "store"]},
	"wait": {words = "Hold out together until help comes", brief = "Hold out", deeds = ["board_up", "light", "set_light", "candle", "store", "fetch", "take_own", "search"]},
	"seeks": {words = "Find a way out of the building", brief = "Find a way out"},
	"down": {words = "Get down to the police together", brief = "To the police"},
	"up": {words = "Get to the roof together", brief = "To the roof"},
	"flare": {words = "Find a signal flare", brief = "Find a flare"},
}
## Deeds that somebody in a group does for its goal although they would not do them on their own. Never among the police.
const ADDS := {"stock": ["search", "store", "fetch"], "hold": ["light", "store"], "power": ["power", "engine", "find_plug", "mains"]}
## So much more what serves the goal is worth. It never gets past what somebody dies without, which begins at URGENT.
const LIFT := 0.25
const URGENT := 1.0
const THINKS_AGAIN := 8.0
## Another goal has to be better by so much, and whoever leads counts for so many.
const BETTER := 0.15
const LEADS := 2.0
## No more people than that in one group.
const MOST := 6
## Meals for each of them that they want for the goal "stock". One more every time they have reached it.
const MEALS := 2
const MOST_MEALS := 4
## With less food in them than this nobody thinks of leaving first.
const HUNGRY := 0.55
## How much they want to do nothing but hold out. Anything that makes sense is above that.
const PATIENCE := 0.2
## So near they can tell each other of a new goal.
const TALKS := 200.0
const KEEPS := 12
const EVERY := 1.0
## In the list: those who belong to nobody.
const ALONE := "alone"


class Group:
	var id := ""
	var called := ""
	## The ids of its bands. The first one founded it, and whoever leads that one leads them all.
	var bands: Array = []
	var goal := ""
	var since := -INF
	var founded := 0.0
	## What each band believes the goal to be: it takes until everybody has heard of a new one.
	var aims := {}
	## Parts of the goal that were done once, and how often each goal was reached.
	var steps := {}
	var reached := {}
	## What they knew when they chose, and how many of them there were.
	var thought_of := {}
	var many := 0
	## [{at, words}], the oldest first.
	var history: Array = []


	func to_save() -> Dictionary:
		return {id = id, called = called, bands = bands.duplicate(), goal = goal, since = since, founded = founded, aims = aims.duplicate(), steps = steps.duplicate(), reached = reached.duplicate(), thought_of = thought_of.duplicate(), many = many, history = history.duplicate(true)}


	static func out_of(kept: Dictionary) -> Group:
		var one := Group.new()
		for what: String in kept:
			var value: Variant = kept[what]
			one.set(what, value.duplicate(true) if value is Dictionary or value is Array else value)
		return one


var all: Array[Group] = []
var _counts := 0
var _wait := 0.0
var _game: Game


func _init(game: Game) -> void:
	_game = game


# --- who belongs to whom --------------------------------------------------------------------------------------------------------

func of(band: Band) -> Group:
	if band == null:
		return null
	for group in all:
		if band.id in group.bands:
			return group
	return null


func of_person(one: Folk) -> Group:
	return of(_game.alife.band_of(one))


func are_together(one: Object, other: Object) -> bool:
	if all.is_empty() or one is not Folk or other is not Folk:
		return false
	var mine := of_person(one)
	return mine != null and mine == of_person(other)


func bands_of(group: Group) -> Array:
	return _game.alife.bands.filter(func(band: Band) -> bool: return band.id in group.bands)


func people_of(group: Group) -> Array:
	var people := []
	for id: String in group.bands:
		for band in _game.alife.bands:
			if band.id == id:
				people.append_array(band.members.filter(func(one: Folk) -> bool: return one.is_out()))
	return people


## The police, those they took in, the Vances, robbers by trade and whoever is with the survivor have their own groups.
func can_have(band: Band) -> bool:
	return band.living != null and not band.living.is_shared() and not band.living.stays_put() and not band.living.lives_with_player() and band.leader() is Civilian and band.leader().faction == "survivors" \
		and not band.members.any(func(one: Folk) -> bool: return _game.alife.partners.has(one) or _game.alife.company.is_with_soldiers(one))


func run(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY
	tidy()


## Whoever lives together is a group. One that has nobody left but one is none.
func tidy() -> void:
	for group: Group in all.duplicate():
		group.bands = group.bands.filter(func(id: String) -> bool:
			return _game.alife.bands.any(func(band: Band) -> bool: return band.id == id and Company.size_of(band) > 0 and can_have(band)))
		if people_of(group).size() < 2:
			all.erase(group)
			_game.event_log.note("group", "%s is no more" % group.called)
	for band in _game.alife.bands:
		if Company.size_of(band) > 1 and of(band) == null and can_have(band):
			_found([band])
	_pass_on()


func _found(bands: Array) -> Group:
	var group := Group.new()
	_counts += 1
	group.id = "group_%d" % _counts
	group.bands = bands.map(func(band: Band) -> String: return band.id)
	group.founded = _game.traces.now()
	group.called = _name_for(people_of(group))
	all.append(group)
	_tells(group, "%s found together" % _list(people_of(group)))
	_game.event_log.note("group", "%s: %s" % [group.called, _list(people_of(group))])
	return group


static func _list(people: Array) -> String:
	return ", ".join(people.map(func(one: Folk) -> String: return one.called))


func _tells(group: Group, words: String) -> void:
	group.history.append({at = _game.traces.now(), words = words})
	if group.history.size() > KEEPS:
		group.history.pop_front()


## A family by its name, neighbors by their floor, everybody else by whoever leads them. No two are called the same.
func _name_for(people: Array) -> String:
	var first: Folk = people[0]
	var names := []
	if people.all(func(one: Folk) -> bool: return one.surname() == first.surname()):
		names.append("The %s family" % first.surname())
	elif people.any(func(one: Civilian) -> bool: return one.living() and Living.WAYS[one.living().way].get("robs", false)):
		names.append("%s's gang" % first.surname())
	else:
		var floors := {}
		for one: Folk in people:
			if one.data.home:
				floors[_game.building.floor_of(Building.place(one.data.home))] = true
		if floors.size() == 1:
			names.append("Floor %d neighbors" % floors.keys()[0])
	for one: Folk in people:
		names.append("%s's group" % one.surname())
	for name: String in names:
		if not all.any(func(group: Group) -> bool: return group.called == name):
			return name
	return "%s's group %d" % [first.surname(), _counts]


## Two bands became one, see Company.join: `guest` is gone after this. If both had a group those are one as well, unless
## that would be too many.
func joined(band: Band, guest: Band) -> void:
	var mine := of(band)
	var theirs := of(guest)
	if theirs:
		theirs.bands.erase(guest.id)
	if mine == null and theirs:
		theirs.bands.append(band.id)
		theirs.aims[band.id] = theirs.goal
	elif mine and theirs and mine != theirs and people_of(mine).size() + people_of(theirs).size() <= MOST:
		mine.bands.append_array(theirs.bands)
		all.erase(theirs)
	var now := of(band)
	if now:
		_tells(now, "%s moved in with %s" % [_list(guest.members), band.leader().called])


## Two friends do not want one home, but they could stand by each other.
func could_ally(one: Object, other: Object) -> bool:
	if one is not Civilian or other is not Civilian:
		return false
	var mine := _game.alife.band_of(one)
	var theirs := _game.alife.band_of(other)
	if mine == null or theirs == null or mine == theirs or not can_have(mine) or not can_have(theirs) or one.is_robber() != other.is_robber():
		return false
	var ours := of(mine)
	if ours and ours == of(theirs) or _many(mine) + _many(theirs) > MOST:
		return false
	return one.mind.opinions.of(other.id_of()) >= Opinions.LIKES and other.mind.opinions.of(one.id_of()) >= Opinions.LIKES


func _many(band: Band) -> int:
	return people_of(of(band)).size() if of(band) else Company.size_of(band)


## From now on they are one group in more than one home.
func ally(one: Civilian, other: Civilian) -> Group:
	var mine := _game.alife.band_of(one)
	var theirs := _game.alife.band_of(other)
	var group := of(mine)
	var second := of(theirs)
	if group == null and second == null:
		group = _found([mine, theirs])
	elif group == null:
		group = second
		group.bands.append(mine.id)
		_tells(group, "%s joined" % _list(mine.members))
	elif second == null:
		group.bands.append(theirs.id)
		_tells(group, "%s joined" % _list(theirs.members))
	else:
		_tells(group, "%s joined" % second.called)
		group.bands.append_array(second.bands)
		all.erase(second)
	for pair: Array in [[one, other], [other, one]]:
		if pair[1].living().band.home:
			pair[0].memory.get_or_add("homes", {})[pair[1].id_of()] = pair[1].living().band.home
	_exchange(group, mine, theirs)
	return group


## Two of one group meet. Whoever has more than enough gives a meal to those who have none left. Returns what they say, or [].
func helps(one: Object, other: Object) -> Array:
	if not are_together(one, other) or _game.alife.band_of(one) == _game.alife.band_of(other):
		return []
	for pair: Array in [[one, other], [other, one]]:
		var giver := pair[0] as Civilian
		var poor := pair[1] as Civilian
		if giver.kit.rations > 1 and giver.living().meals() > maxi(2, giver.living().own().size()) and poor.living().meals() == 0:
			var meal := giver.a_meal()
			giver.loses(meal)
			poor.gets(meal)
			poor.mind.opinions.remember("fed", giver.id_of())
			return [[giver, GroupTalk.GIVES.pick_random()], [poor, CompanyTalk.THANKS.pick_random()]]
	return []


# --- what they are after ----------------------------------------------------------------------------------------------------------

## What this band works for, as far as it knows, or "".
func aim_of(band: Band) -> String:
	var group := of(band)
	return group.aims.get(band.id, "") if group else ""


## What Escape should make of it: one of its plans, or "" for those who are in no group.
func plan_for(band: Band) -> String:
	var aim := aim_of(band)
	return "" if aim == "" else (aim if Escape.PLANS.has(aim) else "stays")


## What they do for the goal on top of how they live.
func adds(band: Band) -> Array:
	return ADDS.get(aim_of(band), [])


## What this deed is worth to them, with what the goal adds to it.
func lifts(band: Band, deed: String, worth: float) -> float:
	if all.is_empty() or worth >= URGENT:
		return worth
	var aim := aim_of(band)
	if aim == "" or deed not in (Escape.PLANS[aim].deeds if Escape.PLANS.has(aim) else GOALS[aim].deeds):
		return worth
	return minf(URGENT, worth + LIFT)


## Whether they board up the door although nothing has frightened them: once is enough.
func wants_door(band: Band) -> bool:
	return aim_of(band) == "hold" and not of(band).steps.has("%s door" % band.id)


## Called whenever one of their bands chooses what to do next.
func think(life: Living, one: Civilian) -> void:
	var group := of(life.band)
	if group == null or not one.is_awake():
		return
	var reachable := bands_of(group).filter(func(band: Band) -> bool: return band == life.band or can_tell(life.band, band))
	_notes_steps(group, life)
	var is_reached: bool = group.goal != "" and progress(group) >= 1.0
	if is_reached and life.band.id == group.bands[0]:
		_reaches(group, one)
	var knows := {}
	for key: String in one.mind.ways:
		knows[key] = one.mind.believes(key)
	var many := people_of(group).size()
	if not is_reached and group.goal and _game.traces.now() - group.since < THINKS_AGAIN and many == group.many and (knows == group.thought_of or life.band.id != group.bands[0]):
		return
	if life.band.id != group.bands[0]: # it is not up to them alone, but they can bring it up
		if not reachable.any(func(band: Band) -> bool: return band.id == group.bands[0]):
			return
	group.thought_of = knows
	group.many = many
	group.since = _game.traces.now()
	_chooses(group, reachable, one)


func _chooses(group: Group, reachable: Array, speaker: Civilian) -> void:
	var sums := {}
	var stays := {}
	var weights := 0.0
	for band: Band in reachable:
		for who: Civilian in band.living.own():
			var weight := LEADS if who == band.leader() and band.id == group.bands[0] else 1.0
			weights += weight
			for goal: String in GOALS:
				if not Escape.PLANS.has(goal):
					stays[goal] = stays.get(goal, 0.0) + weight * _wish(group, goal, band.living, who)
			var ways := band.living.escape.worths(who) if band.living.escape.counts() else {"stays": 1.0}
			for goal: String in Escape.PLANS: # somebody who has never heard of it does not want to go there
				sums[goal] = sums.get(goal, 0.0) + weight * ways.get(goal, 0.0)
	var best := _best(sums, group.goal if Escape.PLANS.has(group.goal) else "stays", weights)
	if best not in ["stays", group.goal] and _is_short_of_food(reachable): # nobody sets out for anywhere with nothing in the bag
		best = "stock"
	if best == "stays":
		best = _best(stays, group.goal, weights)
	if best == group.goal:
		return
	var was := group.goal
	group.goal = best
	group.steps.clear()
	for band: Band in reachable:
		_hears(group, band)
	_tells(group, "New goal: %s" % GOALS[best].words.to_lower())
	_game.event_log.note("group", "%s: %s" % [group.called, GOALS[best].words.to_lower()], speaker.place)
	speaker.say(GroupTalk.GOALS[best].pick_random(), "", 0.0)
	if was == "" or Escape.PLANS.has(best):
		return
	for band: Band in reachable:
		band.living.done_at.erase("board_up")


## Somebody is hungry, and there is not even one meal for each of them.
static func _is_short_of_food(bands: Array) -> bool:
	return bands.any(func(band: Band) -> bool: return band.living.meals() < band.living.own().size() and band.living.own().any(func(one: Civilian) -> bool: return one.needs.levels.food < HUNGRY and not Living.WAYS[band.living.way].get("robs", false)))


static func _best(sums: Dictionary, now: String, weights: float) -> String:
	var best: String = sums.keys().reduce(func(a: String, b: String) -> String: return b if sums[b] > sums[a] else a)
	return now if sums.has(now) and sums[now] > 0.0 and sums[best] < sums[now] + BETTER * weights else best


## How much one of them wants that now. 0 when it makes no sense, or is done.
func _wish(group: Group, goal: String, life: Living, one: Civilian) -> float:
	var robs: bool = Living.WAYS[life.way].get("robs", false)
	if robs != (goal == "live_off"):
		return 0.0
	match goal:
		"wait": # everything else is done
			return PATIENCE
		"stock":
			if _food_part(group, bands_of(group)) >= 1.0:
				return 0.0
			return 0.45 + 0.6 * (1.0 - _food_part(group, bands_of(group))) + 0.3 * (1.0 - one.needs.levels.food) + 0.2 * one.data.careful
		"hold":
			if life.band.home == "" or not Living.WAYS[life.way].stays or life.is_boarded() and life.meals() >= life.own().size():
				return 0.0
			return 0.35 + (0.5 if life.is_afraid() else 0.0) + 0.35 * one.data.careful + 0.2 * (1.0 - one.mind.nerve())
		"power":
			if life.band.home == "" or life.is_due("dead floor", DeedsOfLight.Power.DEAD_FLOOR) and not life.needs_plug or not DeedsOfEngine.is_up_to_it(life, one):
				return 0.0
			return 0.55 + 0.6 * one.mind.nerve()
		"live_off":
			return 1.0
	return 0.0


## It is done, and that brings them closer.
func _reaches(group: Group, one: Civilian) -> void:
	group.reached[group.goal] = group.reached.get(group.goal, 0) + 1
	_tells(group, "Reached: %s" % GOALS[group.goal].words.to_lower())
	_game.event_log.note("group", "%s reached their goal: %s" % [group.called, GOALS[group.goal].words.to_lower()], one.place)
	one.say(GroupTalk.REACHED.pick_random(), "", 0.0)
	var people := people_of(group)
	for who: Civilian in people:
		for other: Civilian in people:
			if who != other:
				who.mind.opinions.remember("achieved", other.id_of())
	group.goal = ""


# --- how it gets around -------------------------------------------------------------------------------------------------------------

## Whether two bands can talk now: some of them stand near each other, or both are at home and their intercoms have power.
func can_tell(one: Band, other: Band) -> bool:
	for who: Folk in one.members:
		for whom: Folk in other.members:
			if who.is_out() and whom.is_out() and who.is_awake() and whom.is_awake() and who.place == whom.place and absf(who.x - whom.x) < TALKS:
				return true
	return one.living.is_at_home() and other.living.is_at_home() and one.leader().is_awake() and other.leader().is_awake() and _game.building.has_power(one.living.home_path()) and _game.building.has_power(other.living.home_path())


func _hears(group: Group, band: Band) -> void:
	if group.aims.get(band.id, "") == group.goal:
		return
	group.aims[band.id] = group.goal
	band.living.goal_meals = _meals_for(group) * maxi(1, band.living.own().size()) if group.goal == "stock" else 0


func _meals_for(group: Group) -> int:
	return mini(MOST_MEALS, MEALS + group.reached.get("stock", 0))


## Those who have not heard of the new goal yet, as soon as somebody who knows it can tell them.
func _pass_on() -> void:
	for group in all:
		if group.bands.size() < 2 or group.goal == "":
			continue
		var bands := bands_of(group)
		for band: Band in bands:
			if group.aims.get(band.id, "") == group.goal:
				continue
			for other: Band in bands:
				if other != band and group.aims.get(other.id, "") == group.goal and can_tell(other, band):
					_exchange(group, other, band)
					break


## What one band knows of ways out the other one knows too from now on, and both what they are after.
func _exchange(group: Group, one: Band, other: Band) -> void:
	for pair: Array in [[one, other], [other, one]]:
		for key: String in pair[0].leader().mind.ways:
			if pair[0].leader().mind.believes(key) and not pair[1].leader().mind.believes(key):
				pair[1].leader().mind.ways[key] = pair[0].leader().mind.ways[key].duplicate()
	if group.goal:
		_hears(group, one)
		_hears(group, other)


# --- how far they are ---------------------------------------------------------------------------------------------------------------

func _food_part(group: Group, bands: Array) -> float:
	var has := 0
	var wants := 0
	for band: Band in bands:
		var each := _meals_for(group) * band.living.own().size()
		has += mini(band.living.meals(), each)
		wants += each
	return float(has) / maxi(1, wants)


## What one of the bands did for the goal once stays done, also when they take their boards down to go out.
func _notes_steps(group: Group, life: Living) -> void:
	match group.goal:
		"hold":
			for step: Array in [["door", life.is_boarded()], ["light", life.is_at_home() and _game.alife.light_at(life.home_path(), life.band.leader().x) > 0.3], ["food", life.meals() >= life.own().size()]]:
				if step[1]:
					group.steps["%s %s" % [life.band.id, step[0]]] = true
		"power":
			for step: Array in [["looked", life.engine != ""], ["plug", life.engine in ["has plug", "runs"] or Plugs.source(life.band.leader(), life.engine == "wrecked") != ""], ["runs", life.engine == "runs"],
				["light", life.is_at_home() and _game.building.has_power(life.home_path())]]:
				if step[1]:
					group.steps[step[0]] = true
			if group.steps.has("light"): # however that came
				for step: String in ["looked", "plug", "runs"]:
					group.steps[step] = true
		"down", "up":
			var way := life.escape
			group.steps.get_or_add("from", absi(way.floor_now() - way.target_floor()))
			group.steps["left"] = absi(way.floor_now() - way.target_floor())
			if way.is_ready():
				group.steps.ready = true


## From 0 to 1. It only counts what is there, so the panels may ask for it.
func progress(group: Group) -> float:
	match group.goal:
		"stock": return _food_part(group, bands_of(group))
		"hold": return float(group.steps.size()) / (3.0 * maxi(1, group.bands.size()))
		"power": return group.steps.size() / 4.0
		"live_off", "wait": return minf(0.99, _food_part(group, bands_of(group)))
		"down", "up": return minf(0.99, (0.25 if group.steps.get("ready", false) else 0.0) + 0.74 * (1.0 - float(group.steps.get("left", 1)) / maxi(1, group.steps.get("from", 1))))
		"flare":
			return 0.7 if people_of(group).any(func(one: Civilian) -> bool: return "flare" in one.pack) else minf(0.5, 0.1 * bands_of(group).reduce(func(sum: int, band: Band) -> int: return sum + band.living.escape.in_vain, 0))
		"seeks": return minf(0.9, 0.2 * bands_of(group).reduce(func(sum: int, band: Band) -> int: return sum + band.living.escape.seen.size(), 0))
	return 0.0


# --- keeping it ------------------------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {all = all.map(func(group: Group) -> Dictionary: return group.to_save()), counts = _counts}


func from_save(kept: Dictionary) -> void:
	all.assign(kept.get("all", []).map(Group.out_of))
	_counts = int(kept.get("counts", 0))
