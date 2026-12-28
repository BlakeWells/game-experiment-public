class_name EventLog
extends Node
## What happened in this game, for whoever tests it: every death with its cause, and the big events. The page Log of the
## test console shows it, see LogPage. Nobody in the game may ever read it: they only know what they saw, heard or were told.
##
## Deaths come in at the few places that every death goes through: Alife.lose, Squad.bury, Convert.die and Game._die.
## So whoever adds a way to die has nothing to do here, but may call `hurt` when it does harm, if nobody else says who did
## it. What nobody can explain is logged as "unknown", so that it shows.

## By cause: the word in the count, and what happened to somebody. {by} is whoever did it.
const CAUSES := {
	"mimic": ["Mimic", "was killed by the Mimic"],
	"convert": ["Converts", "was killed by {by}"],
	"shot": ["Shot", "was shot by {by}"],
	"police": ["Shot by the police", "was shot by {by}"],
	"executed": ["Executed", "was executed by {by}"],
	"stabbed": ["Stabbed", "was stabbed by {by}"],
	"axe": ["Axe", "was killed with an axe by {by}"],
	"bled": ["Bled out", "bled to death"],
	"parasite": ["Parasite", "was killed by a parasite"],
	"crushed": ["Parasite", "had their head crushed by a parasite"],
	"stabbed_through": ["Parasite", "was stabbed through the parasite on their face"],
	"cocoon": ["Cocoon", "died in a cocoon"],
	"hunger": ["Hunger", "starved"],
	"thirst": ["Thirst", "died of thirst"],
	"shock": ["Live wire", "died in a live puddle"],
	"gas": ["Gas", "choked on the gas of the dead"],
	"fell": ["Falls", "fell"],
	"console": ["Console", "was killed from the console"],
	"unknown": ["Unknown", "died, and nobody knows why"],
}
## How they came to a wound that they bled to death from.
const WOUNDS := {"mimic": "clawed by the Mimic", "convert": "clawed by {by}", "shot": "shot by {by}", "stabbed": "stabbed by {by}", "axe": "hit with an axe by {by}", "shock": "hurt in a live puddle"}
const KINDS := {"survivors": "resident", "bandits": "robber", "military": "soldier", "police": "police", "mimics": "convert"}
## Not more than this is kept, the oldest go first. The count of the dead goes on.
const MOST := 1500
## Seconds between two looks at the building.
const LOOKS := 0.5
## A fight is over after so many seconds without a shot or a wound, or when this many hours went by at once.
const FIGHT_ENDS := 12.0
const FIGHT_SKIPPED := 0.3
## Hours for which a wound explains that somebody bled to death, and a death that nobody else explains.
const WOUND_COUNTS := 48.0
const HARM_COUNTS := 0.5
const NOBODY := "somebody unknown"

## The oldest first: {at, kind, place} with `words`, or for a death {who, group, cause, by, after, note}.
var entries: Array[Dictionary] = []
## How many died of what.
var deaths := {}
## By side, see side_of: {won, lost, even}. Whoever had nobody fall and did not run has won. When both lost somebody it is even.
var fights := {}
## While a command of the test console runs: whoever dies of that died of the console.
var is_command := false
## By id, the last harm that came to somebody: {how, by, at, frame}.
var _harm := {}
## By floor: {place, who, dead, from, at, quiet}.
var _fights := {}
## The ids of the dead who are in here already.
var _dead := {}
## What the building was like at the last look.
var _was := {}
var _looks_in := 0.0
var _game: Game


func setup(game: Game) -> void:
	_game = game
	game.bullets.landed.connect(_has_hit)
	game.flight.landed.connect(func() -> void: note("soldiers", "The soldiers have landed", Squad.ROOF))
	game.flight.left.connect(func() -> void: note("soldiers", "The helicopter has left", Squad.ROOF))


## In hours, also in the middle of a night that goes by at once.
func now() -> float:
	return _game.traces.now() - _game.board.behind


## Something big that is no death.
func note(kind: String, words: String, place := "") -> void:
	_add({at = now(), kind = kind, words = words, place = place})


func _add(entry: Dictionary) -> void:
	var i := entries.size()
	while _game.board.behind > 0.0 and i > 0 and entries[i - 1].at > entry.at: # one after the other they live through the same night
		i -= 1
	entries.insert(i, entry)
	if entries.size() > MOST:
		entries.pop_front()


# --- who did what to whom ----------------------------------------------------------------------------------------------

## Somebody came to harm. `how` is one of CAUSES.
func hurt(who: Object, how: String, by: Object = null) -> void:
	_harm[Alife.id_of(who)] = {how = how, by = called(by), at = now(), frame = Engine.get_process_frames(), army = by is Soldier and not by is Folk, police = by is Officer}
	if by and how != "shock":
		clash(by, who)


## A bullet says so itself. Whatever else one person does to another right now is a blade.
func was_hit(who: Object, by: Object) -> void:
	if not _is_fresh(_harm.get(Alife.id_of(who), {})):
		hurt(who, "mimic" if by is Mimic else "convert" if by is Convert else "stabbed", by)


## What came to somebody last, one of CAUSES, or "".
func harm_of(who: Object) -> String:
	return _harm.get(Alife.id_of(who), {}).get("how", "")


## The same where only the spot is known that it came from.
func was_hit_from(who: Object, from_x: float) -> void:
	var by: Object = null
	for one: Folk in _game.alife.alive():
		if one != who and one.place == _game.alife.place_of(who) and absf(one.x - from_x) < 1.0:
			by = one
	was_hit(who, by)


func _has_hit(what: Object, _place: String, _at: Vector2, by: Variant) -> void:
	if what is Person or what is Mimic or what is Survivor:
		hurt(what, "shot", by if is_instance_valid(by) else null)


func _is_fresh(harm: Dictionary) -> bool:
	return harm.get("frame", -1) == Engine.get_process_frames()


## A body has got up, or the console has made one.
func has_turned(one: Convert, place: String, at_start := false) -> void:
	_dead.erase(one.id_of())
	if at_start:
		note("turned", "%s is a %s from the start" % [one.called, group_of(one)], place)
		return
	note("turned", "%s has turned into a %s%s" % [one.called, group_of(one), ", from the console" if is_command else ""], place)


# --- the dead ----------------------------------------------------------------------------------------------------------

## For good, or for the survivor until they wake up at home. Call it before anything about them changes.
func died(who: Object, by: Object = null) -> Dictionary:
	var id := Alife.id_of(who)
	if _dead.has(id):
		return {}
	var entry := {at = now(), kind = "death", place = _game.alife.place_of(who), who = called(who), group = group_of(who), by = "", after = "", note = ""}
	entry.merge(_why(who, by), true)
	_add(entry)
	deaths[entry.cause] = deaths.get(entry.cause, 0) + 1
	_harm.erase(id)
	if not who is Survivor:
		_dead[id] = true
	var fight: Dictionary = _fights.get(_game.building.floor_of(entry.place), {})
	if fight:
		fight.dead += 1
		fight.fell[side_of(who)] = true
	return entry


## {cause, by} with `after` for the wound they bled from, and a `note`.
func _why(who: Object, by: Object) -> Dictionary:
	var harm: Dictionary = _harm.get(Alife.id_of(who), {})
	if _is_fresh(harm):
		return _of_harm(who, harm)
	if by is Mimic:
		return {cause = "mimic", by = called(by)}
	if by is Convert:
		return {cause = "convert", by = called(by)}
	if is_command:
		return {cause = "console"}
	if by:
		return _of_harm(who, {how = "shot" if by is Survivor or not by is Folk or by.has_gun() else "stabbed", by = called(by), army = by is Soldier and not by is Folk, police = by is Officer})
	if who is Survivor:
		return {cause = "mimic", by = called(_game.mimic)} if _game.mimic.state == Mimic.State.GRAB else {cause = "unknown"}
	var hours: float = now() - harm.get("at", -INF)
	if who is Folk:
		var needs: Needs = who.needs
		if needs.levels.blood < Folk.BLEEDS_TO_DEATH or who.does == Soldier.Does.DOWN:
			var known: bool = hours < WOUND_COUNTS and WOUNDS.has(harm.how)
			return {cause = "bled", after = harm.how if known else "", by = harm.by if known else ""}
		if needs.levels.water <= 0.0 or needs.levels.food <= 0.0:
			return {cause = "thirst" if needs.levels.water <= 0.0 else "hunger", note = "no food either" if needs.levels.water <= 0.0 and needs.levels.food <= 0.0 else ""}
		return {cause = "unknown"}
	return _of_harm(who, harm) if hours < HARM_COUNTS else {cause = "unknown"}


func _of_harm(who: Object, harm: Dictionary) -> Dictionary:
	var rescue := _game.squad.rescue
	if harm.how == "shot" and harm.get("army", false) and who is Folk and rescue.is_enemy(who):
		return {cause = "executed", by = harm.by, note = "wanted" if rescue.wanted.has(who.id_of()) else "failed the blood test"}
	return {cause = "police" if harm.how == "shot" and harm.get("police", false) else harm.how, by = harm.by}


static func called(who: Object) -> String:
	if who == null:
		return ""
	if who is Survivor:
		return "you"
	if who is Mimic:
		return "the Mimic"
	return who.called + (" (convert)" if who is Convert else "")


func group_of(who: Object) -> String:
	if who is Survivor or who is Mimic:
		return ""
	if who is Parasite:
		return "parasite"
	if who is Convert:
		return "turned soldier" if who is TurnedSoldier else "convert"
	if who is Pilot:
		return "pilot"
	var group := _game.factions.of(who.faction)
	return KINDS.get(who.faction, group.called.to_lower() if group else who.faction)


# --- fights ------------------------------------------------------------------------------------------------------------

## One of them shoots at the other, or does them harm.
func clash(one: Object, other: Object) -> void:
	if one == null or other == null or one == other or _game.alife.place_of(one) != _game.alife.place_of(other):
		return
	var place := _game.alife.place_of(other)
	var number := _game.building.floor_of(place)
	if not _fights.has(number):
		_fights[number] = {place = place, who = [], sides = {}, fell = {}, ran = "", dead = 0, from = now(), at = now(), quiet = 0.0}
		note("fight", "A fight begins: %s against %s" % [called(one), called(other)], place)
	var fight: Dictionary = _fights[number]
	fight.at = now()
	fight.quiet = 0.0
	for who: Object in [one, other]:
		if not called(who) in fight.who:
			fight.who.append(called(who))
		fight.sides[side_of(who)] = true


func _mind_fights(delta: float) -> void:
	for number: int in _fights.keys():
		var fight: Dictionary = _fights[number]
		fight.quiet += delta
		if fight.quiet >= FIGHT_ENDS or now() - fight.at > FIGHT_SKIPPED:
			_fights.erase(number)
			_count_fight(fight)
			_add({at = now(), kind = "fight", place = fight.place, words = "The fight is over after %d min, %s: %s" % [maxi(1, roundi((fight.at - fight.from) * 60.0)), "%d dead" % fight.dead if fight.dead else "nobody died", ", ".join(fight.who)]})


## "Mimic", "You", or the group.
func side_of(who: Object) -> String:
	return "Mimic" if who is Mimic else ("You" if who is Survivor else group_of(who).capitalize())


func _count_fight(fight: Dictionary) -> void:
	var sides: Array = fight.get("sides", {}).keys()
	var beaten := sides.filter(func(side: String) -> bool: return side == fight.ran if fight.ran else fight.fell.has(side))
	for side: String in sides:
		_count_for(side, "even" if beaten.is_empty() or beaten.size() == sides.size() else ("lost" if side in beaten else "won"))


func _count_for(side: String, how: String) -> void:
	var sums: Dictionary = fights.get_or_add(side, {won = 0, lost = 0, even = 0})
	sums[how] += 1


## Two groups met where nobody saw it, and it is over already.
func fought_unseen(place: String, won: String, lost: String, dead: int) -> void:
	_count_for(KINDS.get(won, won).capitalize(), "won")
	_count_for(KINDS.get(lost, lost).capitalize(), "lost")
	if not _fights.has(_game.building.floor_of(place)):
		note("fight", "A fight that you did not see: %s won against %s, %s" % [KINDS.get(won, won), KINDS.get(lost, lost), "%d dead" % dead if dead else "nobody died"], place)


# --- what can be seen of the building ----------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _game == null or _game.level == null:
		return
	_looks_in -= delta
	if _looks_in > 0.0:
		return
	_mind_fights(LOOKS - _looks_in)
	_looks_in = LOOKS
	_look_for_dead()
	_look_at_building()


## Somebody is dead who did not come through any of the usual places.
func _look_for_dead() -> void:
	var is_first := _was.is_empty()
	for one: Soldier in _game.squad.everybody() + _game.alife.people:
		var id := one.id_of()
		if one.does != Soldier.Does.DEAD:
			if one.is_out() and one.does != Soldier.Does.FALLS:
				_dead.erase(id) # the console brings soldiers back
		elif is_first:
			_dead[id] = true
		elif not _dead.has(id):
			died(one)


func _look_at_building() -> void:
	var walls := _game.building
	var mimic := _game.mimic
	var is_now := {
		live = walls.live.duplicate(), water = _game.water_works, blackout = _game.blackout.happened, beaten = mimic.is_hurt(),
		flees = mimic.state in [Mimic.State.FLEE, Mimic.State.WITHDRAW], chained = walls.chained, escape_shut = walls.escape_shut,
		exit_shut = walls.exit_shut, floor_22_shut = walls.floor_22_shut,
	}
	var before := _was
	_was = is_now
	if before.is_empty():
		return
	if is_now.blackout and not before.blackout:
		note("power", "An explosion next door")
	for number: int in is_now.live:
		if before.live.get(number, is_now.live[number]) != is_now.live[number]:
			note("power", "Power is back on floor %d" % number if is_now.live[number] else "Power has failed on floor %d" % number)
	if is_now.water != before.water:
		note("water", "The water runs again" if is_now.water else "The water has failed")
	var here := walls.floor_of(mimic.place)
	if _fights.has(here) and (is_now.beaten and not before.beaten or is_now.flees and not before.flees):
		_fights[here].ran = "Mimic"
	if is_now.beaten and not before.beaten:
		var harm: Dictionary = _harm.get(Mind.IT, {})
		note("mimic", "The Mimic is beaten" + (" by " + harm.by if harm and harm.by and now() - harm.at < HARM_COUNTS else ""), mimic.place)
	elif is_now.flees and not before.flees and not is_now.beaten:
		note("mimic", "The Mimic flees", mimic.place)
	for what: Array in [["chained", "The chain on the stairs to floor 26 is off", "stairs_25"], ["escape_shut", "The gate on the fire escape is open", "escape_25"], ["exit_shut", "The exit door is open", "stairs_low"], ["floor_22_shut", "The door to floor 22 is open", "stairs_22"]]:
		if before[what[0]] and not is_now[what[0]]:
			note("barricade", what[1], Building.place(what[2]))


# --- in words, and keeping it ------------------------------------------------------------------------------------------

static func words_of(entry: Dictionary) -> String:
	if entry.kind != "death":
		return entry.words
	var by: String = entry.by if entry.by else NOBODY
	var words: String = CAUSES.get(entry.cause, ["", "died: " + entry.cause])[1].format({by = by})
	if entry.who == "you":
		words = "were " + words.trim_prefix("was ") if words.begins_with("was ") else words
	words = "%s%s %s" % [entry.who.left(1).to_upper() + entry.who.substr(1), " (%s)" % entry.group if entry.group and not "(" in entry.who else "", words]
	if entry.after:
		words += ", " + WOUNDS[entry.after].format({by = by})
	return words + (", " + entry.note if entry.note else "")


static func word_for(cause: String) -> String:
	return CAUSES[cause][0] if CAUSES.has(cause) else cause.capitalize()


func to_save() -> Dictionary:
	return {entries = entries.duplicate(true), deaths = deaths.duplicate(), won = fights.duplicate(true), harm = _harm.duplicate(true), fights = _fights.duplicate(true)}


func from_save(kept: Dictionary) -> void:
	entries.assign(kept.get("entries", []).duplicate(true))
	deaths = kept.get("deaths", {}).duplicate()
	fights = kept.get("won", {}).duplicate(true)
	_harm = kept.get("harm", {}).duplicate(true)
	for id: String in _harm:
		_harm[id].frame = -1
	_fights = kept.get("fights", {}).duplicate(true)
	for number: int in _fights: # from before sides were counted
		_fights[number].merge({sides = {}, fell = {}, ran = ""})
	_dead = {}
	_was = {}
