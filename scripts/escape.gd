class_name Escape
extends RefCounted
## Getting out of this building (`living.escape`): what residents make of what they know. Nobody knows a way out by themselves.
## They read of one (Note.tells), are told of one, or see somebody who came from there, and that is kept in `mind.ways`, see
## Mind.hears_of. Whoever knows nothing looks around farther away than usual, or stays in. Whoever believes in a way out weighs
## it against staying, by who they are, and thinks again with everything new. PLANS is all there is to choose from.
##
## Nobody runs off at once. They want so many meals first, look at the next floors, move there with everything they have, and go
## on from there after a rest. What they do is in DeedsOfEscape, what is in the way in EscapeWay, their words in EscapeTalk.

## What there is to know: the police hold a floor, soldiers fly people out from the roof, a signal flare on the roof calls them, that one lies in the red locker up there,
## that another one is hidden in a room below, and that the door to the roof wants a card.
const FACTS := {"police": "There are police downstairs.", "evacuation": "Helicopters take people out.", "flare": "They land for a flare on the roof.", "flares_on_roof": "There is a flare in the red locker on the roof.", "flare_left": "Somebody hid a signal flare below.", "card": "The roof needs a keycard."}
const PLANS := {
	"seeks": {words = "Looks for a way out", deeds = ["look_for_way", "open_way"]},
	"stays": {words = "Stays in and waits it out", deeds = []},
	"down": {words = "Wants to get down to the police", deeds = ["scout_ahead", "open_way", "get_there"]},
	"up": {words = "Wants to get to the roof", deeds = ["scout_ahead", "open_way", "get_there", "light_flare"]},
	"flare": {words = "Looks for a signal flare", deeds = ["light_flare", "seek_flare", "open_way"]},
}
const ON_THE_WAY := ["down", "up"]
## How sure they have to be to act on it.
const BELIEVES := 0.5
## Another plan has to be better by so much, and without any news they think again after so many hours.
const BETTER := 0.15
const THINKS_AGAIN := 8.0
## Everybody is a little different: up to so much, for each plan, always the same.
const TASTE := 0.25
## Hours on one stop before they go on, and until they try a door again that stayed shut.
const RESTS := 5.0
const TRIES_AGAIN := 6.0
## Every flat without a flare makes them believe less that there is one.
const GIVES_UP := 0.15
## From so near they read what hangs or lies there, and for so many seconds. At home they have it in their hands.
const READS_FROM := 90.0
const READS_FOR := 3.5
const LOOKS_EVERY := 0.4
## How often somebody reads a note in a place where they were unseen.
const READS_UNSEEN := 0.7
## So many of those behind a window see a flare.
const SEES_FLARE := 0.5
## Health below which nobody sets out.
const FIT := 0.5

var plan := ""
## Since when, and how much of what they knew then was new.
var since := -INF
var thought_of := {}
## By number of a floor: the hour in which they have looked at it.
var seen := {}
## When they moved in where they live now.
var stopped_at := -INF
## On none of the next floors is there anywhere to stay.
var no_stop := false
## Flats that they have searched for a flare for nothing.
var in_vain := 0
var life: Living
var _reads := {}
var _wait := 0.0


func _init(of_life: Living) -> void:
	life = of_life


# --- what others ask -----------------------------------------------------------------------------------------------------

## Robbers live off those who stay, the police have their own way, the Vances wait for their company, and whoever lives with the survivor waits for them.
func counts() -> bool:
	return not life.is_shared() and not life.stays_put() and not Living.WAYS[life.way].get("robs", false) and not life.lives_with_player() and life.band.leader() is Civilian


func travels() -> bool:
	return plan in ON_THE_WAY and counts()


func deeds() -> Array:
	return PLANS[plan].deeds if plan and counts() else []


## Whoever knows of a way out and stays all the same shuts the door for good, fright or not.
func boards_in() -> bool:
	return plan == "stays" and counts() and life.content() and _knows_a_way(life.band.leader())


## With so many meals they set out. The careful ones want more.
func wants_meals() -> int:
	return (1 + roundi(life.caution())) * maxi(1, life.own().size()) if travels() else 0


func wants_water() -> int:
	return maxi(1, life.own().size()) if travels() else 0


## They have eaten, have something with them, and nothing has frightened them.
func is_ready() -> bool:
	return life.meals() >= wants_meals() and life.bottles() >= wants_water() and not life.is_afraid() and life.own().all(func(one: Civilian) -> bool: return one.is_fit() and one.needs.levels.health >= FIT)


## So near to where they want to go that food can wait.
func is_near() -> bool:
	return travels() and absi(floor_now() - target_floor()) <= DeedsOfEscape.GetThere.FROM


func has_rested() -> bool:
	return life.now() - stopped_at >= RESTS


## Where the police are, as far as they know.
func police_room() -> String:
	var room: String = life.band.leader().mind.ways.get("police", {}).get("room", "")
	return room if Building.ROOMS.has(room) else Police.post()


func target_floor() -> int:
	if plan == "down" and police_room():
		return life.game.building.floor_of(Building.place(police_room()))
	return Building.HALLS.keys().max()


func floor_now() -> int:
	return life.game.building.floor_of(life.home_path() if life.band.home else life.band.place())


## From -1, down, to 1. Whoever only looks for a way goes down more often than up, always the same way.
func side() -> int:
	if plan in ON_THE_WAY:
		return signi(target_floor() - floor_now())
	return 1 if _taste("up or down") > TASTE * 0.4 and floor_now() < Building.HALLS.keys().max() or floor_now() <= Building.HALLS.keys().min() else -1


# --- making up their minds -------------------------------------------------------------------------------------------------

## Call it whenever they choose what to do next.
func think(one: Civilian) -> void:
	if not counts():
		plan = ""
		return
	_share()
	_learns_from_people(one)
	var now := life.now()
	var knows := {}
	for key: String in one.mind.ways:
		knows[key] = one.mind.believes(key)
	if plan and knows == thought_of and now - since < THINKS_AGAIN and life.game.alife.groups.plan_for(life.band) in ["", plan]:
		return
	thought_of = knows
	since = now
	var all := worths(one)
	var best: String = all.keys().reduce(func(a: String, b: String) -> String: return b if all[b] > all[a] else a)
	var together := life.game.alife.groups.plan_for(life.band)
	if together: # they have settled that among themselves
		best = together
	if best == plan or together == "" and all.has(plan) and all[best] < all[plan] + BETTER:
		return
	var was := plan
	plan = best
	seen.clear()
	no_stop = false
	if was == "" and not _knows_a_way(one): # that is only how they are
		return
	life.next_home = ""
	life.game.event_log.note("escape", "%s: %s" % [one.called, PLANS[plan].words.to_lower()], one.place)
	one.say(EscapeTalk.DECIDES[plan].pick_random(), "", 0.0)


func _knows_a_way(one: Civilian) -> bool:
	return ["police", "evacuation", "flare", "flares_on_roof", "flare_left"].any(one.mind.believes)


## What each plan is worth to them, of those that they know enough for.
func worths(one: Civilian) -> Dictionary:
	var mind := one.mind
	var need := life.desperation()
	var all := {"stays": 0.4 + 0.6 * life.caution() + (0.5 if life.way == "hoards" else 0.0) - (0.35 if life.way == "wanders" else 0.0) + (0.2 if life.is_afraid() else 0.0) - 0.35 * need}
	if mind.believes("police") and Police.post():
		all["down"] = 0.62 + 0.3 * need - 0.04 * absi(floor_now() - life.game.building.floor_of(Building.place(police_room())))
	if mind.believes("evacuation") or mind.believes("flares_on_roof"):
		all["up"] = (0.65 if mind.believes("flares_on_roof") else 0.55) + 0.35 * one.data.brave + 0.2 * need - 0.04 * (Building.HALLS.keys().max() - floor_now())
	if (mind.believes("flare") or mind.believes("flare_left") or "flare" in one.pack) and life.way != "begs":
		all["flare"] = (1.0 if "flare" in one.pack else 0.45 if mind.believes("flare_left") else -0.3 if mind.believes("flares_on_roof") else 0.0) + 0.35 + 0.35 * one.data.curious + 0.15 * one.data.brave + 0.1 * need - GIVES_UP * in_vain
	if all.size() == 1:
		all["seeks"] = 0.3 + 0.35 * (1.0 - life.caution()) + 0.25 * one.data.curious + 0.2 * need
	for what: String in all:
		all[what] += _taste(what)
	return all


func _taste(what: String) -> float:
	return TASTE * ((absi(hash("%s %s" % [life.band.leader().id_of(), what])) % 2001) / 1000.0 - 1.0)


## Whoever lives together tells each other everything.
func _share() -> void:
	var all := life.own()
	for one: Civilian in all:
		for other: Civilian in all:
			if one != other and one.place == other.place:
				for key: String in one.mind.ways:
					var fact: Dictionary = one.mind.ways[key]
					if fact.at > other.mind.ways.get(key, {}).get("at", -INF):
						other.mind.ways[key] = fact.duplicate()


## Somebody in uniform came from somewhere, and does not look lost.
func _learns_from_people(one: Civilian) -> void:
	for news: Dictionary in one.mind.news():
		if news.how != "saw":
			continue
		var who := life.game.alife.who_is(news.who)
		if who is Officer and not one.mind.ways.has("police"):
			one.mind.hears_of("police", 0.55, "saw", news.who)
		elif who is Soldier and not who is Folk and not one.mind.ways.has("evacuation"):
			one.mind.hears_of("evacuation", 0.55, "saw", news.who)


# --- reading ----------------------------------------------------------------------------------------------------------------

## They pass something that hangs there for everybody, and stop to read it. True as long as that takes.
func reads(one: Folk, delta: float) -> bool:
	if one != life.band.leader() or life.is_shared():
		return false
	if _reads:
		if not is_instance_valid(_reads.note) or one.mind.sure_of(Mind.IT) > 0.8:
			_reads = {}
			return false
		_reads.left -= delta
		if _reads.left > 0.0:
			return true
		_has_read(one, _reads.note)
		_reads = {}
		return false
	_wait -= delta
	if _wait > 0.0:
		return false
	_wait = LOOKS_EVERY
	for note: Note in _new_to(one, one.place):
		if (absf(note.position.x - one.x) < READS_FROM or one.place == life.home_path()) and Walking.shut_between(life.game, one.place, one.x, note.position.x) == null:
			_reads = {note = note, left = READS_FOR}
			one.stand_still()
			one.facing = signf(note.position.x - one.x) if note.position.x != one.x else one.facing
			return true
	return false


func _new_to(one: Folk, place: String) -> Array:
	return life.game.place_called(place).get_children().filter(func(node: Node) -> bool: return node is Note and not node.tells.is_empty() and not one.mind.found.has(_name_of(node, place)))


static func _name_of(note: Note, place: String) -> String:
	return "note:%s %s %d" % [note.title, Building.short(place), note.position.x]


## They read it long ago, at home.
func knows_notes(one: Folk, place: String) -> void:
	for note: Note in _new_to(one, place):
		one.mind.found[_name_of(note, place)] = life.now()
		for key: String in note.tells:
			one.mind.hears_of(key, 1.0, "read", "", note.leads_to)


func _has_read(one: Folk, note: Note) -> void:
	one.mind.found[_name_of(note, one.place)] = life.now()
	var is_new := false
	for key: String in note.tells:
		if key.begins_with("learned:"):
			var lesson := key.trim_prefix("learned:")
			one.mind.learn(lesson, maxf(0.0, Findings.HEARSAY - one.mind.lessons.get(lesson, 0.0)))
			continue
		is_new = one.mind.hears_of(key, 1.0, "read", "", note.leads_to) or is_new
		if is_new:
			one.mind.latest = {what = "note", place = one.place, x = note.position.x, at = life.now()}
	if is_new:
		one.say(EscapeTalk.READS.get(note.tells[0], EscapeTalk.READS[""]).pick_random(), "", 0.0)


## They were in a place and nobody watched.
func reads_unseen(one: Folk, place: String) -> void:
	if life.is_shared():
		return
	for note: Note in _new_to(one, place):
		if randf() < READS_UNSEEN:
			_has_read(one, note)


## Computers that anybody can read, and papers without a word for others: whoever looks for a flare reads those too.
static func says_where_flares_are(game: Game, place: String) -> bool:
	for node in game.place_called(place).get_children():
		var words := ""
		if node is Note:
			words = node.text
		elif node is Laptop and node.password == "" and node.battery > 0.0:
			words = "\n".join(node.mails) + "\n" + "\n".join(node.files)
		words = words.to_lower().replace("\n", " ")
		if "flare" in words and "red locker" in words and "roof" in words:
			return true
	return false


# --- seeing and hearing -------------------------------------------------------------------------------------------------------

## A flare burns where it can be seen from outside. Whoever stands behind a window may see it.
static func flare_burns(game: Game, place: String, by: String) -> void:
	if not Evacuation.can_be_seen(place):
		return
	for one: Folk in game.alife.alive():
		if one is Civilian and one.is_awake() and one.id_of() != by and Evacuation.can_be_seen(one.place) and (one.place == place or randf() < SEES_FLARE):
			one.mind.hears_of("flare", 0.6, "saw")
			one.mind.hears_of("evacuation", 0.4, "saw")


## An officer calls into the halls. Whoever makes out the words knows where the police are.
static func is_called_out(game: Game, by: Folk, loud: float) -> void:
	for one: Folk in game.alife.alive():
		if one is Civilian and not one is Officer and one.is_awake() and game.building.carry(by.place, by.x, loud, one.place, one.x)[0] > 0.15:
			one.mind.hears_of("police", 0.55, "heard", by.id_of(), game.alife.ascent.home())


# --- telling others -------------------------------------------------------------------------------------------------------------

## What one of them knows and the other does not. Returns what they say, or []. The other one may believe it or not.
static func talk(game: Game, one: Soldier, other: Soldier) -> Array:
	for pair: Array in [[one, other], [other, one]]:
		var teller := pair[0] as Civilian
		var to := pair[1] as Civilian
		if teller == null or to == null or to is Officer or to.living() == null or teller.living() == null:
			continue
		for key: String in FACTS:
			if not _can_tell(game, teller, to, key):
				continue
			to.mind.told_by.append("%s %s" % [teller.id_of(), key])
			var believed := to.mind.hears_of(key, trust(teller, to, key), "told", teller.id_of(), _room_of(game, teller, key))
			var lines := [[teller, EscapeTalk.tells(game, teller, key)], [to, (EscapeTalk.BELIEVES if believed else EscapeTalk.DOUBTS).pick_random()]]
			if believed:
				var had := to.living().escape.plan
				to.living().escape.think(to)
				if to.living().escape.plan != had and to.living().escape.plan != "":
					lines[1] = [to, EscapeTalk.DECIDES[to.living().escape.plan].pick_random()]
				elif teller.living().escape.travels():
					lines.append([teller, EscapeTalk.GOES[teller.living().escape.plan].pick_random()])
			return lines
	return []


static func _can_tell(game: Game, teller: Folk, to: Civilian, key: String) -> bool:
	if to.mind.believes(key) or "%s %s" % [teller.id_of(), key] in to.mind.told_by:
		return false
	return key == "police" and game.alife.ascent.home() != "" if teller is Officer else teller.mind.believes(key)


static func _room_of(game: Game, teller: Folk, key: String) -> String:
	if key == "flare_left":
		return teller.mind.ways.get(key, {}).get("room", "")
	return "" if key != "police" else (game.alife.ascent.home() if teller is Officer else teller.mind.ways.police.get("room", ""))


## How much of it the other one believes, from 0 to 1.
static func trust(teller: Folk, to: Civilian, key: String) -> float:
	var saw: bool = teller is Officer or teller.mind.ways.get(key, {}).get("how", "") in ["read", "saw", "found"]
	return clampf(0.72 + (0.15 if saw else 0.0) - 0.4 * to.data.careful + to.mind.opinions.of(teller.id_of()) / 100.0, 0.05, 0.95)


# --- keeping it ------------------------------------------------------------------------------------------------------------------

func words() -> String:
	return "" if plan == "" or not counts() else PLANS[plan].words


func to_save() -> Dictionary:
	return {plan = plan, since = maxf(since, -999.0), thought_of = thought_of.duplicate(), seen = seen.duplicate(), stopped_at = maxf(stopped_at, -999.0), no_stop = no_stop, in_vain = in_vain}


func from_save(kept: Dictionary) -> void:
	plan = kept.get("plan", "") if PLANS.has(kept.get("plan", "")) else ""
	for what: String in ["since", "thought_of", "seen", "stopped_at", "no_stop", "in_vain"]:
		if kept.has(what):
			set(what, kept[what].duplicate() if kept[what] is Dictionary else kept[what])
