class_name Records
extends Node
## What a tester may want to look back at (`game.records`): every line that anybody said anywhere, what everybody did and why,
## and how their needs and the whole building went over time. The screen for watching people shows it, see WatchPages.
## Deaths and big events are in EventLog.
##
## Nobody in the game may ever read any of this: they only know what they saw, heard or were told.
##
## It costs next to nothing: a line is written down when it is said, one person is looked at every LOOKS seconds, and a point
## of the curves is taken every EVERY hours. When there are too many points, every second one goes, so a long game keeps all
## of its days, only more roughly.

const SAID_MOST := 1500
## For each of them.
const DIARY_MOST := 120
## Real seconds between two looks at what somebody does. Everybody has their turn.
const LOOKS := 0.25
## Hours between two points of the curves, and how many there are at most.
const EVERY := 0.1
const POINTS := 480
## So many hours between two looks at somebody are no stretch of time in which anybody watched them: the clock was set, or the survivor slept.
const JUMPS := 0.3
## Curves are bytes: this is 100 percent, and NONE stands for no value.
const WHOLE := 250.0
const NONE := 255
const HOUSE := "house"
const NEEDS := Behavior.NEEDS
## In the diary, for whoever has no words for what they did in them.
const AT_ONCE := "Hours passed at once"
## Whoever stands this near in the same place, awake, hears what is said.
const OVERHEARS := 420.0
## The groups in the order in which they are drawn, by faction.
const GROUPS := {"survivors": "Residents", "military": "Soldiers", "mimics": "Converts", "police": "Police", "bandits": "Robbers"}

## The oldest first: {at, t, who, name, color, place, x, to, near, how, words, air}. `at` is in hours, `t` in real seconds, `to` and
## `near` are ids, `how` one of Loudness.Kind, `air` when it also went over the radio.
var said: Array[Dictionary] = []
## By id, the oldest first: {at, until, place, doing, why}.
var diary := {}
## By id: {what they were at: hours}.
var spent := {}
## When each point was taken, in hours. All curves have one value for each of them.
var times := PackedFloat32Array()
## By id, or HOUSE: {name: PackedByteArray}.
var curves := {}
## By id, the name of everybody who was ever seen, also of those who are gone.
var names := {}
## What each faction has, with a value for each of `times`.
var stocks: Stocks
## Set this to whom the next line is meant for, and back to [] after it.
var meant_for: Array = []
var _every := EVERY
var _looks_in := 0.0
var _turn := 0
var _digits := RegEx.create_from_string("[0-9.:]+")
var _seen_at := {}
var _game: Game


func setup(game: Game) -> void:
	_game = game
	stocks = Stocks.new(game)


func now() -> float:
	return _game.event_log.now()


func seconds() -> float:
	return GameSpeed.seconds()


# --- what is said ------------------------------------------------------------------------------------------------------

## `who` is a Person, the mimic, the survivor, or null for a voice without a body, which is then called `called`.
func heard_from(who: Object, line: String, how := Loudness.Kind.NORMAL, place := "", x := 0.0, called := "") -> void:
	var words := Speech.plain(line).strip_edges()
	if words == "" or _game.level == null:
		return
	var id := Alife.id_of(who)
	if who:
		place = _game.alife.place_of(who)
		x = Alife.x_of(who)
		called = name_of(who)
	var near := []
	for one: Person in _game.alife.everybody() + _game.converts.alive():
		if one != who and one.place == place and absf(one.x - x) < OVERHEARS and one.is_awake():
			near.append(one.id_of())
	if who is not Survivor and _game.level.scene_file_path == place and absf(_game.survivor.world_x - x) < OVERHEARS:
		near.append("player")
	var to := []
	for it: String in meant_for:
		if it != id and not it in to:
			to.append(it)
	said.append({at = now(), t = seconds(), who = id, name = called, color = color_of(who), place = place, x = x, to = to, near = near,
		how = int(how), words = words, air = to.any(func(it: String) -> bool: return it != "player" and not it in near)})
	if said.size() > SAID_MOST:
		said.pop_front()


static func name_of(who: Object) -> String:
	return "You" if who is Survivor else ("Somebody" if who == null else Behavior.name_of(who))


static func color_of(who: Object) -> Color:
	if who is Mimic:
		return Speech.PEOPLE[0]
	return Speech.color_of(who) if who is Person else BagScreen.INK


# --- what they do -------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _game == null or _game.level == null or _game.is_at_start():
		return
	_looks_in -= delta
	if _looks_in <= 0.0:
		_looks_in = LOOKS
		var all := Behavior.everybody(_game)
		if all:
			_turn = (_turn + 1) % all.size()
			_look_at(all[_turn])
			var watched := _game.spectator.watched() if _game.spectator.is_on() else null
			if watched and watched != all[_turn] and watched in all:
				_look_at(watched)
	if times.is_empty() or now() - times[-1] >= _every:
		take_point()


func _look_at(who: Object) -> void:
	var told := Behavior.of(_game, who)
	var id := Alife.id_of(who)
	names[id] = told.name
	var time := now()
	var hours: float = time - _seen_at.get(id, time)
	_seen_at[id] = time
	if hours > JUMPS: # counted as nothing, or all of it would be what they happen to do right now
		_writes(id, time - hours, time, who.place, AT_ONCE, "")
	var pages: Array = diary.get_or_add(id, [])
	if pages and pages[-1].place == who.place and _digits.sub(pages[-1].doing, "", true) == _digits.sub(told.doing, "", true): # only a number went up
		pages[-1].doing = told.doing
		pages[-1].why = told.why
		pages[-1].until = time
	else:
		if pages and hours <= JUMPS:
			pages[-1].until = time
		pages.append({at = time, until = time, place = who.place, doing = told.doing, why = told.why})
		if pages.size() > DIARY_MOST:
			pages.pop_front()
	if hours <= JUMPS:
		_spends(id, kind_of_work(who), hours)


func _spends(id: String, what: String, hours: float) -> void:
	var sums: Dictionary = spent.get_or_add(id, {})
	sums[what] = sums.get(what, 0.0) + hours


## They lived through that much at once, while the survivor slept or worked. `deed` is what they did in it, or "".
func lived(who: Person, hours: float, deed: String, asleep := false) -> void:
	var id := who.id_of()
	var until := now() - _game.board.behind + hours
	names[id] = Behavior.name_of(who)
	_seen_at[id] = until
	_spends(id, "Sleeps" if asleep else (Behavior._plain(deed) if deed else "Rest"), hours)
	var doing := "Asleep" if asleep else (Behavior._first(Deeds.of(deed).words) if deed else "Resting")
	_writes(id, until - hours, until, who.place, doing, "")


## A stretch of time that is over. The same thing once more makes the last page longer.
func _writes(id: String, from: float, until: float, place: String, doing: String, why: String) -> void:
	var pages: Array = diary.get_or_add(id, [])
	if pages and pages[-1].doing == doing and pages[-1].place == place and from - pages[-1].until < 0.05:
		pages[-1].until = until
		return
	pages.append({at = from, until = until, place = place, doing = doing, why = why})
	if pages.size() > DIARY_MOST:
		pages.pop_front()


## In a word or two, so that hours of it can be added up.
func kind_of_work(who: Object) -> String:
	if who is Mimic:
		return Behavior._plain(Behavior._key(Mimic.State, who.state))
	if who is Parasite:
		return Behavior._plain(Behavior._key(Parasite.Does, who.does))
	if who is Convert:
		return Behavior._plain(Behavior._key(Convert.Does, who.does))
	var does := Behavior._key(Soldier.Does, who.does)
	if does in ["SLEEPS", "EATS", "DRINKS", "DOWN", "HELD", "READS"]:
		return Behavior._plain(does)
	if who.is_chatting() or who.is_talking():
		return "Talks"
	var band: Band = _game.alife.band_of(who) if who is Folk else null
	if band == null:
		return Behavior._plain(does)
	var job: Dictionary = band.living.job if band.living and band.wants == Band.Wants.DO else {}
	return Behavior._plain(job.deed if job else Behavior._key(Band.Wants, band.wants))


# --- curves ----------------------------------------------------------------------------------------------------------------

func take_point() -> void:
	if times.size() >= POINTS:
		_thin_out()
	var is_new := times.size()
	times.append(now())
	var many := {}
	var sums := {}
	for who: Object in Behavior.everybody(_game):
		var id := Alife.id_of(who)
		names[id] = Behavior.name_of(who)
		var levels := levels_of(who)
		for what: String in levels:
			_put(id, what, levels[what], is_new)
		if who is Person:
			many[who.faction if who is not Convert else "mimics"] = many.get(who.faction if who is not Convert else "mimics", 0) + 1
			if who is Folk and who.faction == "survivors":
				for what: String in NEEDS:
					sums[what] = sums.get(what, 0.0) + levels[what]
	for group: String in GROUPS:
		_put(HOUSE, group, many.get(group, 0) / WHOLE, is_new)
	for what: String in sums:
		_put(HOUSE, what, sums[what] / many.survivors, is_new)
	stocks.take_point(is_new)
	for id: String in curves: # whoever is gone has none
		for what: String in curves[id]:
			if curves[id][what].size() < times.size():
				curves[id][what].append(NONE)


## From 0 to 1 each.
func levels_of(who: Object) -> Dictionary:
	if who is Mimic:
		var bears: Vector2 = who.bears_now()
		return {health = bears.x / maxf(bears.y, 0.01), hunger = who.hunger.level, sure = who.sure, roused = who.roused, fury = minf(1.0, who.fury)}
	if who is Parasite:
		return {health = who.health_left()}
	if who is Convert:
		return {health = 1.0 - who.hits / float(who.bears())}
	return (who as Person).needs.levels


func _put(id: String, what: String, value: float, at: int) -> void:
	var all: Dictionary = curves.get_or_add(id, {})
	var one: PackedByteArray = all.get(what, PackedByteArray())
	while one.size() < at: # they came later
		one.append(NONE)
	one.append(roundi(clampf(value, 0.0, 1.0) * WHOLE))
	all[what] = one


func _thin_out() -> void:
	_every *= 2.0
	var kept := PackedFloat32Array()
	for i in range(0, times.size(), 2):
		kept.append(times[i])
	times = kept
	for id: String in curves:
		for what: String in curves[id]:
			var fewer := PackedByteArray()
			for i in range(0, curves[id][what].size(), 2):
				fewer.append(curves[id][what][i])
			curves[id][what] = fewer
	stocks.thin_out()


# --- keeping it --------------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {said = said.duplicate(true), diary = diary.duplicate(true), spent = spent.duplicate(true), times = times, curves = curves.duplicate(true), names = names.duplicate(), every = _every, stocks = stocks.curves.duplicate(true)}


func from_save(kept: Dictionary) -> void:
	said.assign(kept.get("said", []).duplicate(true))
	for one in said:
		one.t = -INF # it was said before the program began
	diary = kept.get("diary", {}).duplicate(true)
	spent = kept.get("spent", {}).duplicate(true)
	times = kept.get("times", PackedFloat32Array())
	curves = kept.get("curves", {}).duplicate(true)
	names = kept.get("names", {}).duplicate()
	_every = kept.get("every", EVERY)
	stocks.curves = kept.get("stocks", {}).duplicate(true)
	_seen_at = {}
