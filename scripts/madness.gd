class_name Madness
extends RefCounted
## What becomes of residents who have next to no sanity left, mostly from too long in the dark (`game.alife.madness`). Once in
## every hour below BREAKS_BELOW it may happen. From then on nothing else counts for them, not even the Mimic (except for those at a wall): each kind is a
## Deed in DeedsOfMadness that says what they do all day. It wears off after LASTS, or earlier when somebody gets their sanity
## back above WELL_AGAIN: light, company and good words help.
##
## A new kind: a line in KINDS, a Deed in DeedsOfMadness.ALL, words in MadnessTalk and in Behavior.

const BREAKS_BELOW := 0.35
const WELL_AGAIN := 0.5
## How likely it is in an hour with no sanity left at all, and how many times more likely after hours in the dark.
const CHANCE := 0.35
const DARK_MAKES_WORSE := 1.6
const LASTS := Vector2(8.0, 30.0)
## What light and people around them give back in an hour, and what good words do, at most once in so many hours.
const EASES := 0.04
const WORDS_CALM := 0.15
const WORDS_EVERY := 2.0
## How often each of them comes up, before who they are counts.
const KINDS := {"screams": 20.0, "stabs": 16.0, "bangs": 18.0, "writes": 18.0, "worships": 11.0, "accuses": 13.0, "hoards": 11.0, "whispers": 3.0}
const NEEDS_BLADE := ["stabs", "accuses"]
const IN_WORDS := {"screams": "screams at the walls", "stabs": "goes after everybody with a knife", "bangs": "bangs their head against the wall", "writes": "writes notes, one after the other", "worships": "believes that the Mimic saves them",
	"accuses": "is sure that a neighbor is one of them", "hoards": "takes every light they can get", "whispers": "talks to a dead body"}

var _game: Game


func _init(game: Game) -> void:
	_game = game


## Hours went by for them.
func wears_on(one: Civilian, hours: float) -> void:
	if one.mind == null or one is Officer or one.dying or not one.is_out():
		return
	one.brow = maxf(0.0, one.brow - hours * Brow.MOST / Brow.LASTS)
	if one.mind.madness:
		if one.needs.bright >= Brightness.DIM and one.mind.senses.knows.keys().any(func(id: String) -> bool: return id != Mind.IT and one.mind.senses.has(id)):
			one._add("sanity", EASES * hours)
		if one.needs.levels.sanity >= WELL_AGAIN or _game.traces.now() >= one.mind.mad.get("until", -INF):
			comes_back(one)
		return
	if one.needs.levels.sanity >= BREAKS_BELOW:
		one.mind.mad_wait = 0.0
		return
	one.mind.mad_wait += hours
	while one.mind.mad_wait >= 1.0:
		one.mind.mad_wait -= 1.0
		if one.is_awake() and can_break(one) and randf() < chance(one):
			begin(one, pick(one))
			return


func chance(one: Civilian) -> float:
	return CHANCE * clampf(1.0 - one.needs.levels.sanity / BREAKS_BELOW, 0.0, 1.0) * (DARK_MAKES_WORSE if one.needs.dark_for > Needs.DARK_FROM.y else 1.0)


## Not while somebody looks after them, and not beside the survivor whom they follow.
func can_break(one: Civilian) -> bool:
	return one.living() != null and not one.living().is_shared() and not one.is_talking() and not one.is_in_fight() and not _game.squad.rescue.has(one) and not _game.alife.holding.has(one) \
		and not _game.alife.custody.keeps(one) and not _game.alife.partners.has(one) and not _game.alife.stops.holds(one)


func pick(one: Civilian) -> String:
	var worths := {}
	var sum := 0.0
	for kind: String in KINDS:
		if kind in NEEDS_BLADE and not one.has_blade() or kind == "whispers" and DeedsOfMadness.body_for(one).is_empty() or kind == "accuses" and _whom(one).is_empty() \
				or kind == "bangs" and DeedsOfMadness.wall_for(one.living(), one).is_empty():
			continue
		var worth: float = KINDS[kind]
		match kind:
			"stabs", "accuses": worth *= lerpf(0.4, 1.8, one.data.temper)
			"bangs", "writes", "hoards": worth *= lerpf(0.6, 1.5, one.data.careful)
			"screams": worth *= lerpf(0.6, 1.5, one.data.loud)
		worths[kind] = worth
		sum += worth
	var at := randf() * sum
	for kind: String in worths:
		at -= worths[kind]
		if at <= 0.0:
			return kind
	return "screams"


func begin(one: Civilian, kind: String) -> void:
	_game.alife.company.leave(one, true)
	one.mind.madness = kind
	one.mind.mad = {until = _game.traces.now() + randf_range(LASTS.x, LASTS.y), n = 0}
	if kind == "bangs":
		WallArms.look_of(one.data, Folk.key_of(one.data)) # takes a tenth of a second, better now than when somebody looks
	if kind == "accuses":
		var whom := _whom(one)
		one.mind.mad.whom = whom.get("id", "")
		one.mind.mad.name = whom.get("name", "that one")
		one.mind.mad.since = _game.traces.now()
	_game.event_log.note("mad", "%s has lost their mind and %s" % [one.called, IN_WORDS[kind]], one.place)
	one.say(MadnessTalk.BEGINS[kind].pick_random(), "", 0.0)
	var life := one.living()
	life.stop()
	if one.does == Soldier.Does.SLEEPS: # nobody like that lies still
		one.start(Soldier.Does.STANDS)
	life.band.want(Band.Wants.REST)


func comes_back(one: Civilian) -> void:
	one.mind.madness = ""
	one.mind.mad = {}
	one.kneels = false
	one.needs.levels.sanity = maxf(one.needs.levels.sanity, WELL_AGAIN)
	one.needs.dark_for = 0.0
	_game.event_log.note("mad", "%s has come to their senses" % one.called, one.place)
	one.say(MadnessTalk.COMES_BACK.pick_random(), "", 0.0)
	var life := one.living()
	if life:
		life.stop()
		life.band.want(Band.Wants.REST)


## Somebody talks to them kindly.
func calms(one: Civilian) -> void:
	if _game.traces.now() - one.mind.mad.get("calmed", -INF) < WORDS_EVERY:
		return
	one.mind.mad.calmed = _game.traces.now()
	one._add("sanity", WORDS_CALM)


## Somebody healthy whom they know of, the surest first: {id, name}. Whoever they know well has more to fear from them.
func _whom(one: Civilian) -> Dictionary:
	for news: Dictionary in one.mind.news():
		var other := _game.alife.person(news.who) as Civilian
		if other and not other is Officer and other != one:
			return {id = news.who, name = other.called.get_slice(" ", 0)}
	for other: Folk in _game.alife.alive(): # neighbors on one floor know each other
		if other is Civilian and not other is Officer and other != one and one.mind.opinions.has_any(other.id_of()):
			return {id = other.id_of(), name = other.called.get_slice(" ", 0)}
	return {}


# --- in place of everything that Band and Living would do -------------------------------------------------------------------

## For Band._decide. A fight goes on until they lose sight of whoever it is.
func decide(band: Band, one: Civilian) -> bool:
	if one.mind.madness == "" or band.living == null:
		return false
	if one.mind.madness == "bangs" and (one.mind.senses.has(Mind.IT) or band.wants in [Band.Wants.FLEE, Band.Wants.HIDE]): # what is in there is not as bad as what stands behind them
		return false
	if band.wants == Band.Wants.FIGHT:
		band._unseen += Band.THINKS * float(not band._chases)
		band._chases = false
		var foe := _game.alife.who_is(band._foe)
		if foe == null or band._unseen > Band.KNIFE_LOSES or foe is Soldier and (foe.does in [Soldier.Does.DOWN, Soldier.Does.DEAD] or not foe.is_out()) or _game.alife.place_of(foe) != one.place:
			one.in_hand = ""
			band.want(Band.Wants.REST)
		return true
	var foe := DeedsOfMadness.attacks(band.living, one)
	if foe:
		one.say(MadnessTalk.ATTACKS.pick_random().replace("{who}", one.mind.mad.get("name", "")) if one.mind.madness == "accuses" else MadnessTalk.lines(one).pick_random(), "mad fight", 0.05)
		band.turns_on(foe)
		return true
	if band.wants != Band.Wants.DO or not band.living.is_busy():
		band.living.choose()
	return true


## For Living.choose.
func takes_over(life: Living, one: Civilian) -> bool:
	if one.mind.madness == "":
		return false
	var next := Deeds.best(life, one, ["mad_" + one.mind.madness])
	if next:
		life._begin(next)
	else:
		life._rest(0.05)
	return true


## A part of an hour that nobody sees.
func skip(life: Living, one: Civilian, hours: float) -> void:
	var deed := Deeds.of("mad_" + one.mind.madness)
	var job := deed.plan(life, one)
	if job:
		one.enter(job.place, job.x)
		deed.at_once(life, one, job)
	one.pass_time(hours)
