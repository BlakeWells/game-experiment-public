class_name Mind
extends RefCounted
## What one human being believes, remembers and has learned. It begins empty: nobody knows where the monster is, that it
## comes out of ceilings, or that anybody else is alive, before they saw it, heard it, found something it left, or were
## told by somebody who knew. Eyes and ears are in Senses, and what they do about it is up to Folk and Squad.
##
## News grows old: `sure_of` says how much one can still go by it. Lessons stay for good, change what they do, and are
## passed on only by talking. `fear` belongs to places where something bad happened, and wears off.

## Hours until news is only half as sure, by how they know.
const HALF := {"saw": 1.5, "heard": 0.6, "found": 2.5, "told": 1.0}
## How sure they were in the first place.
const WORTH := {"saw": 1.0, "heard": 0.6, "found": 0.5, "told": 0.7}
## Older than this it is no news to anybody.
const FORGETS := 24.0
## Everything there is to learn about the monster.
const LESSONS := {
	"light": "Light hurts it.", "holes": "It comes out of vents and ceilings.", "noise": "It comes to where the noise is.",
	"alone": "It takes those who are alone.", "guns": "Enough bullets drive it off.", "faces": "Not everybody who looks like a person is one.",
	"fed": "Once it has eaten it's calmer. Then it walks right past you.",
	"turns": "It makes dead people get up again.", "screech": "When it screeches, it has seen somebody.", "sleeps": "It sleeps a few hours every day, always the same ones.",
	"calls": "It calls on the intercom. If you pick up, it knows where you are.",
	"sun": "Sunlight hurts it more than any lamp.", "uv": "UV light keeps it away.",
	"cocoons": "It comes when somebody shoots at a cocoon.",
}
## They add to another one or are about something else, and do not count for how much somebody understands of it.
const EXTRA := ["sun", "uv", "cocoons"]
const KNOWS_FROM := 0.5
## What one hears from others is never quite as sure as what one saw.
const TOLD := 0.7
## A quarter of a second between two looks around.
const EVERY := 0.25
## Hours after a noise in which they put two and two together.
const AFTER_NOISE := 0.12
const NOISY := 0.8
## Hours until a place is only half as bad as it was.
const CALMS := 14.0
## How far they make out something on the floor, in the light and in the dark.
const MARKS := Vector2(240.0, 45.0)
const FRESH := 6.0
## Below Needs.SLOW_BELOW courage goes as well, down to this share of it once no sanity is left.
const BROKEN := 0.5

## Afraid enough to shut themselves in, by the worst place they know, and for how many hours after they met it: the bravest
## and the most timid.
const AFRAID := 0.28
const SHAKEN_FOR := Vector2(5.0, 24.0)

const IT := "mimic"
## So many things at most wait to be told to the neighbours.
const KEEPS_FOR_OTHERS := 10

var senses: Senses
## What they think of each of the others, and why.
var opinions: Opinions
## What they went through and cannot shake off.
var trauma: Trauma
## Who died, who did it and why, as far as they know it.
var deaths: KnownDeaths
## Where they were told to stay away from.
var keep_out: KeepOut
## Whose recent traces they saw.
var tracks: WhoseTracks
## Who is at work where, as far as they know.
var work: KnownWork
## Where the monster sleeps, as far as they know.
var hive: HiveNews
## From 0 to 1 each.
var lessons := {}
## From when to when they believe it sleeps, in hours of the day. Zero while they do not know.
var sleeps_at := Vector2.ZERO
## By place: [how bad, hour].
var fear := {}
## By place: when they were last there, in hours.
var been := {}
## Which flats they know to be searched already.
var searched: Searched
## What they do since they lost their mind, one of Madness.KINDS, or "". What they need for it, and hours below the edge of it.
var madness := ""
var mad := {}
var mad_wait := 0.0
## Sounds they can tell somebody about: {what, place, x, at, is_it, mine, n}. See Hearsay.
var heard := []
## Talks of the survivor that they could make out: {id, name, about, at, asked}. See Overhearing.
var overheard := []
## What they found, by a name of its own. Nothing is news twice.
var found := {}
## Where the bodies lay that they found, by the same name: [place, x]. Nobody tells them when one is taken away.
var bodies := {}
## Whom they saw die, or were told about: {id, name, close, how, by, kind, at, said}, and what goes through their head: {what,
## words, at}, with `loss` for one of those. See Thoughts.
var losses := []
var thought := {}
## The last thing that they noticed, for whoever leads them and for the console: {what, place, x, at}.
var latest := {}
## What they noticed or understood themselves and would tell the neighbours, until they have written it down: {what, who, place,
## x, at}. See Board.
var untold: Array = []
## The ways out of this building that they have heard of, see Escape.FACTS: {sure, how, who, room, at}, and who has told them of
## which already: "id fact".
var ways := {}
var told_by: Array = []
## From 0 to 1. At 1 no place scares them. What is left of it when they have seen too much is `nerve`.
var brave := 0.5
## When and where they were last loud themselves, or somebody next to them.
var _noise := []
## The hour when they last had it before their eyes, or it came for them.
var met_it := -INF
## What they make of it in the light, and what of that they still want to write down.
var lore := LightLore.new()
var to_write := []
var _saw_it_before := false
var _wait := 0.0
var _who: Person
var _game: Game


func _init(game: Game, who: Person, with: Senses = null) -> void:
	_game = game
	_who = who
	senses = with if with else Senses.new(game, who)
	opinions = Opinions.new(game)
	trauma = Trauma.new(game, who)
	deaths = KnownDeaths.new(game, who)
	keep_out = KeepOut.new(game, who)
	tracks = WhoseTracks.new(game, who)
	work = KnownWork.new(game, who)
	hive = HiveNews.new(game, who)
	searched = Searched.new(game, who)
	_wait = randf() * EVERY


# --- news ---------------------------------------------------------------------------------------------------------

## How much they can still go by what they know of somebody, from 0 to 1.
func sure_of(id: String) -> float:
	var known := senses.last_known(id)
	if known.is_empty():
		return 0.0
	return 1.0 if senses.has(id) else WORTH.get(known.how, 0.5) * pow(0.5, (_game.traces.now() - known.at) / HALF.get(known.how, 1.0))


## Everybody and everything they know about, the surest first: [{who, place, x, at, sure, how}].
func news() -> Array:
	var all := []
	for id: String in senses.knows:
		var one := senses.last_known(id)
		if one and _game.traces.now() - one.at < FORGETS:
			one.sure = sure_of(id)
			all.append(one)
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.sure > b.sure)
	return all


## Two of them talk. Each learns what is newer to the other, and what the other has understood. Returns how much was new.
func talk_with(other: Mind) -> int:
	return _tell(other) + other._tell(self)


func _tell(other: Mind) -> int:
	if is_its_own() or other.is_its_own():
		return 0
	var told := _game.dangers.tell(_who, other._who)
	other.work.learn_from(work)
	for one: Dictionary in news():
		if one.who == other._who.id_of() or other.senses.has(one.who):
			continue
		var theirs := other.senses.last_known(one.who)
		if theirs.is_empty() or one.at > theirs.at + 0.02:
			other.senses.notice(one.who, one.place, one.x, "told")
			other.senses.knows[one.who].at = one.at # it is as old as it was
			other.senses.knows[one.who].is_alarm = one.how == "found" or senses.knows[one.who].get("is_alarm", false)
			told += 1
	for what: String in lessons:
		if lessons[what] * TOLD > other.lessons.get(what, 0.0) + 0.01:
			told += 0 if other.knows_that(what) else 1
			other.lessons[what] = lessons[what] * TOLD
			if what == "sleeps":
				other.sleeps_at = sleeps_at
	for key: String in found:
		if key.begins_with("face:") and not other.found.has(key):
			other.found[key] = found[key]
			told += 1
	for place: String in fear:
		if other.brave < 1.0 and fears(place) * TOLD > other.fears(place):
			other.fear[place] = [fears(place) * TOLD, _game.traces.now()]
	other.keep_out.hears_of_gas(keep_out)
	for one: Dictionary in trauma.all: # who is dead, to somebody who knew them
		if Trauma.KINDS[one.what].rank > 0 and other.opinions.has_any(one.who) and other.trauma.loses(one.who, "told", one.place):
			told += 1
	deaths.tells(other.deaths)
	return told + other.hive.hears_from(hive)


# --- lessons and fear ----------------------------------------------------------------------------------------------

## It belongs to the Mimic. There is nothing about it to understand, and nothing to be afraid of.
func is_its_own() -> bool:
	return _who is Convert


func learn(what: String, by: float) -> void:
	if is_its_own():
		return
	var before := knows_that(what)
	lessons[what] = clampf(lessons.get(what, 0.0) + by, 0.0, 1.0)
	if not before and knows_that(what):
		_note("learned:" + what, _who.place, _who.x)
		keep_for_others("learned:" + what, _who.place, _who.x)


func knows_that(what: String) -> bool:
	return lessons.get(what, 0.0) >= KNOWS_FROM


## They learn about a way out, from a note, a person or their own eyes. True when they believe it now and did not before.
## What one hears twice, from two people, is more likely to be true.
func hears_of(way: String, sure: float, how: String, who := "", room := "") -> bool:
	var before := believes(way)
	var had: Dictionary = ways.get(way, {sure = 0.0, how = how, who = who, room = ""})
	var is_own := how != "told"
	ways[way] = {sure = maxf(had.sure, sure) if is_own else 1.0 - (1.0 - had.sure) * (1.0 - sure), how = how if is_own or had.sure < sure else had.how, who = who, room = room if room else had.room, at = _game.traces.now()}
	if not before and believes(way):
		_note("learned:way", _who.place, _who.x)
		if is_own and way != "card":
			keep_for_others("way:" + way, _who.place, _who.x)
		return true
	return false


func believes(way: String) -> bool:
	return ways.has(way) and ways[way].sure >= Escape.BELIEVES


## How much of everything there is to know they have understood, from 0 to 1. What they only heard from others counts less,
## so 1 takes somebody who has seen it all, or was told all of it by somebody who did.
func insight() -> float:
	var sum := 0.0
	for what: String in LESSONS:
		sum += lessons[what] if knows_that(what) and not what in EXTRA else 0.0
	return sum / (LESSONS.size() - EXTRA.size())


## Whether it lies in its nest now, as far as they know.
func thinks_it_sleeps() -> bool:
	return knows_that("sleeps") and _game.clock.hour >= sleeps_at.x and _game.clock.hour < sleeps_at.y


## They saw this one with its face open. It can close it again, but not for them.
func knows_face(id: String) -> bool:
	return found.has("face:" + id)


## `saw_it`: with their own eyes. What somebody only told them they do not pass on as if they had been there.
func remember_face(id: String, saw_it := true) -> void:
	if saw_it and not knows_face(id):
		keep_for_others("face", _who.place, _who.x, id)
		_game.sightings.noted(_who, "face", _who.place, _who.x, id)
	found["face:" + id] = _game.traces.now()
	if saw_it:
		found["saw:" + id] = _game.traces.now()


## Whoever is fearless is not, whatever happens.
func be_scared(place: String, by: float) -> void:
	if brave < 1.0 and not is_its_own():
		fear[place] = [minf(1.0, fears(place) + by * (1.5 - brave)), _game.traces.now()]


func fears(place: String) -> float:
	var now: float = fear[place][0] * pow(0.5, (_game.traces.now() - fear[place][1]) / CALMS) if fear.has(place) else 0.0
	return maxf(now, trauma.haunts(place)) if brave < 1.0 else now


## How much of their courage is left, from BROKEN to 1.
func steadiness() -> float:
	return lerpf(BROKEN, 1.0, clampf(_who.needs.levels.sanity / Needs.SLOW_BELOW, 0.0, 1.0))


## Their courage as it is right now. Ask this one before anything that takes courage.
func nerve() -> float:
	return minf(1.0, brave * steadiness() * trauma.courage())


## They made a noise, or somebody beside them did.
func was_loud(loud: float) -> void:
	if loud >= NOISY:
		_noise = [_who.place, _game.traces.now()]


## Of those places, the one that they have not seen for the longest time and are least afraid of. Or "".
func stalest(places: Array) -> String:
	var best := ""
	var most := -INF
	for place: String in places:
		var worth := minf(_game.traces.now() - been.get(place, -48.0), 48.0) * randf_range(0.7, 1.0) - fears(place) * 40.0
		if worth > most:
			most = worth
			best = place
	return best


## Whether something gave them a real fright lately: they met it, or what they saw, found or were told scares them.
func is_afraid() -> bool:
	return _game.traces.now() - met_it < lerpf(SHAKEN_FOR.y, SHAKEN_FOR.x, clampf(brave, 0.0, 1.0)) or fear.keys().any(func(place: String) -> bool: return fears(place) >= AFRAID)


# --- looking around ------------------------------------------------------------------------------------------------

## Call it every frame while they are awake.
func watch(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait += EVERY
	been[_who.place] = _game.traces.now()
	_watch_it()
	trauma.watch()
	tracks.watch()
	_find_things()
	if to_write and _who is Civilian and _who.living() and _who.place == _who.living().home_path() and not senses.has(IT):
		LightLore.writes_down(_game, _who, to_write.pop_front())


## What there is to understand while they have it before their eyes.
func _watch_it() -> void:
	var mimic := _game.mimic
	if not senses.has(IT):
		_saw_it_before = false
		return
	if not _saw_it_before:
		_saw_it_before = true
		met_it = _game.traces.now()
		be_scared(_who.place, 0.12 if can_let_it_pass() else 0.35)
		_note("it", mimic.place, mimic.x)
		if not mimic.looks_human():
			keep_for_others("it", mimic.place, mimic.x)
			_game.sightings.noted(_who, "it", mimic.place, mimic.x)
		if _noise and _game.traces.now() - _noise[1] < AFTER_NOISE:
			learn("noise", 0.35)
	studies(1.0)


## What it does can be read off it, by whoever sees it or has it on a screen. `much` is how long, in looks of EVERY seconds.
func studies(much: float) -> void:
	var mimic := _game.mimic
	if not is_its_own():
		for got: Array in lore.watches(_game, EVERY * much, knows_that):
			learn(got[0], got[1])
			if knows_that(got[0]):
				to_write.append(got[0])
	if mimic.is_in_hole():
		learn("holes", 0.2 * much)
	if mimic.is_hurt():
		learn("guns", 0.1 * much)
	if mimic.screech.is_on():
		learn("screech", 0.06 * much)
	if _game.converts.turning.is_working():
		learn("turns", 0.15 * much)
	if mimic.state == Mimic.State.SLEEP:
		sleeps_at = mimic.rests()
		hive.sees(mimic.place, mimic.x, true)
		learn("sleeps", 0.1 * much)


## It has eaten, anybody can see that, and they know what it means.
func can_let_it_pass() -> bool:
	return knows_that("fed") and _game.mimic.looks_fed()


## Somebody was taken or killed, and they saw it. `known` is what they know of it, see KnownDeaths.
func saw_death(where: String, x: float, was_alone: bool, by_it := true, who := "", known := {}) -> void:
	be_scared(where, 0.6)
	trauma.loses(who, "saw", where)
	_note("death", where, x)
	if known.is_empty() or deaths.may_say(known): # nobody tells on themselves
		keep_for_others("death", where, x, who, known)
	if by_it or known.get("how", "") == "did" or KnownDeaths.is_its(known):
		_game.sightings.noted(_who, "death", where, x, who, known)
	if by_it and was_alone:
		learn("alone", 0.5)


## Whose body that is, for whoever knew them. To everybody else it is a body.
func _knows_body(id: String) -> void:
	var dead := id.get_slice(":", 1) if id.begins_with("folk:") or id.begins_with("fallen:") else ""
	var body := (_game.alife.person(dead) if dead else null) as Person
	if body:
		deaths.found(body, _who.place)
	if dead and opinions.has_any(dead):
		trauma.loses(dead, "found", _who.place)


## What lies about: slime, blood, brass, bodies, holes and doors that somebody broke in.
func _find_things() -> void:
	var signs: Array = _game.alife.signs_in(_who.place)
	if hive.known and hive.known.place == _who.place and _makes_out(hive.known.x) and not signs.any(func(sign: Dictionary) -> bool: return sign.kind == "hive"):
		hive.misses(_who.place)
	for sign: Dictionary in signs:
		if sign.kind == "hive":
			_look_at_hive(sign)
			continue
		var lies: bool = sign.key.begins_with("body ") or sign.key.begins_with(Undertaking.IN_BAG)
		if found.has(sign.key) and found[sign.key] >= sign.at - 0.5:
			if lies and bodies.get(sign.key, [_who.place, sign.x]) != [_who.place, sign.x] and _makes_out(sign.x): # somebody moved it
				bodies[sign.key] = [_who.place, sign.x]
			continue
		if sign.has("by") and _game.alife.is_one_of_theirs(_who, sign.by):
			continue
		if sign.kind == "touch" and not is_at_home(): # nobody looks for smudges anywhere else
			continue
		if not _makes_out(sign.x):
			continue
		found[sign.key] = _game.traces.now()
		if lies:
			bodies[sign.key] = [_who.place, sign.x]
		if sign.key.begins_with("body "):
			_knows_body(sign.key.trim_prefix("body "))
			_game.alife.thoughts.found_dead(_who, sign.key)
		if sign.has("by") and tracks.passes_over(sign):
			continue
		var is_nothing: bool = sign.has("by") and not tracks.cares() # most residents pass by all tracks but the monster's
		var who: String = tracks.finds(sign) if sign.has("by") else sign.who
		if is_nothing: # it only comes back to them when something is missing at home; blood still frightens them
			who = ""
		if _game.traces.now() - sign.at < FRESH and who != "" and who != _who.id_of() and sign.at > senses.last_known(who).get("at", -INF):
			senses.notice(who, _who.place, sign.x, "found")
			senses.knows[who].at = sign.at
		if sign.has("by"):
			if not is_nothing:
				tracks.remark(sign.by)
			if not sign.kind in Traces.BLOODY and (is_nothing or sign.by != "player") or sign.kind == "touch": # a neighbour's prints are nothing to think about
				continue
		if sign.kind == "vent" or sign.kind == "hatch":
			learn("holes", 0.12)
		if sign.bad > 0.0:
			be_scared(_who.place, sign.bad)
		_note(sign.kind, _who.place, sign.x)
		if sign.kind in ["drag", "smear"]:
			hive.follows(_who.place, sign.x)
		if sign.kind != "bloody":
			keep_for_others("tracks" if sign.who == IT else sign.kind, _who.place, sign.x)


func _makes_out(x: float) -> bool:
	var reach := lerpf(MARKS.x, MARKS.y, 1.0 - _game.alife.light_at(_who.place, x))
	var gap := x - _who.x
	return absf(gap) <= reach and gap * _who.facing >= -20.0 and senses.is_open(x)


## Where it sleeps, or has slept. That goes on being news, as it may have come or gone since the last time.
func _look_at_hive(sign: Dictionary) -> void:
	if not is_its_own() and _makes_out(sign.x) and hive.sees(_who.place, sign.x, sign.is_warm):
		_note("hive" if sign.is_warm else "cold_hive", _who.place, sign.x)


func is_at_home() -> bool:
	var one := _who as Civilian
	return one != null and one.living() != null and one.living().is_at_home()


func _note(what: String, place: String, x: float) -> void:
	latest = {what = what, place = place, x = x, at = _game.traces.now()}


## Only what they know from their own eyes and ears, or have understood. The same thing in the same place is only told once.
func keep_for_others(what: String, place: String, x: float, who := "", death := {}) -> void:
	if not _who is Civilian or not Board.is_news(what):
		return
	for one: Dictionary in untold:
		if one.what == what and one.who == who and (what.begins_with("learned:") or what.begins_with("way:") or _game.board.is_same_spot(what, one.place, place)):
			one.place = place
			one.x = x
			one.at = _game.traces.now()
			return
	untold.append({what = what, who = who, place = place, x = x, at = _game.traces.now(), death = death})
	if untold.size() > KEEPS_FOR_OTHERS:
		untold.pop_front()


# --- keeping it ----------------------------------------------------------------------------------------------------

func words() -> String:
	var parts := []
	for one: Dictionary in news().slice(0, 3):
		parts.append("%s %s in %s, %d%%" % [one.how, one.who, Building.short(one.place), one.sure * 100.0])
	var learned := lessons.keys().filter(knows_that)
	return "%s   learned: %s" % [", ".join(parts) if parts else "knows of nobody", ", ".join(learned) if learned else "nothing"]


func to_save() -> Dictionary:
	return {lessons = lessons.duplicate(), to_write = to_write.duplicate(), sleeps_at = sleeps_at, fear = fear.duplicate(true), been = been.duplicate(), found = found.duplicate(), bodies = bodies.duplicate(true), untold = untold.duplicate(true), ways = ways.duplicate(true), told_by = told_by.duplicate(), met_it = maxf(met_it, -999.0), knows = senses.knows.duplicate(true), opinions = opinions.to_save(), trauma = trauma.to_save(), deaths = deaths.to_save(), keep_out = keep_out.to_save(), gas = keep_out.gas.duplicate(true), tracks = tracks.to_save(), hive = hive.to_save(), heard = heard.duplicate(true), overheard = overheard.duplicate(true), losses = losses.duplicate(true), thought = thought.duplicate(), searched = searched.to_save(), madness = madness, mad = mad.duplicate(), dark_for = _who.needs.dark_for}


func from_save(kept: Dictionary) -> void:
	lessons = kept.get("lessons", {}).duplicate()
	to_write = kept.get("to_write", []).duplicate()
	sleeps_at = kept.get("sleeps_at", Vector2.ZERO)
	fear = kept.get("fear", {}).duplicate(true)
	been = kept.get("been", {}).duplicate()
	madness = kept.get("madness", "")
	mad = kept.get("mad", {}).duplicate()
	_who.needs.dark_for = kept.get("dark_for", 0.0)
	searched.from_save(kept.get("searched", {}))
	found = kept.get("found", {}).duplicate()
	bodies = kept.get("bodies", {}).duplicate(true)
	untold = kept.get("untold", []).duplicate(true)
	if is_its_own(): # from before, or from who they were
		lessons.clear()
		fear.clear()
	ways = kept.get("ways", {}).duplicate(true)
	told_by = kept.get("told_by", []).duplicate()
	met_it = kept.get("met_it", -INF)
	senses.knows = kept.get("knows", {}).duplicate(true)
	heard = kept.get("heard", []).duplicate(true)
	overheard = kept.get("overheard", []).duplicate(true)
	losses = kept.get("losses", []).duplicate(true)
	thought = kept.get("thought", {}).duplicate()
	opinions.from_save(kept.get("opinions", []))
	trauma.from_save([] if is_its_own() else kept.get("trauma", []))
	deaths.from_save(kept.get("deaths", {}))
	keep_out.from_save(kept.get("keep_out", []))
	keep_out.gas = kept.get("gas", {}).duplicate(true)
	tracks.from_save(kept.get("tracks", {}))
	hive.from_save(kept.get("hive", {}))
	senses.close_eyes()
