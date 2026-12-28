class_name Findings
extends RefCounted
## What the survivor has found out about the monster (`game.findings`), and telling others about it. The things there are to
## find out are Mind.LESSONS, the same that everybody else can learn. They come from watching it, in person or on a camera,
## and from people who say them aloud. Somebody who was seen getting up from the dead, or with an open face, is a `case`:
## others can be warned of exactly that one.
##
## Watching is dangerous and takes time, and nobody takes in more than TAKES_IN of it a day. So hardly anybody ever knows all
## of it. A group pays with its good name only once for each thing, whoever of them hears it: see `paid`.
## What the lessons change about people is where they act, look for `knows_that` and `insight`. The words are in FindingsTalk.

const EVERY := 0.25
## How much one second of watching gives, by lesson. From Mind.KNOWS_FROM (a half) on they are sure of it.
const LEARNS := {"holes": 0.12, "guns": 0.12, "fed": 0.035, "screech": 0.2, "sleeps": 0.05, "turns": 0.35, "faces": 0.5}
## Coming to a noise and taking somebody who was alone count once for each time.
const CAME_TO_NOISE := 0.3
const TOOK_ONE := 0.5
## How much faster it goes for whoever looks closely at it, and how much slower on a camera. Each level of intelligence
## above the usual gives a little more.
const CLOSELY := 2.0
const ON_CAMERA := 0.6
const CLEVERER := 0.2
const LOOKS_AT := 160.0
## In the dark it has to be this near.
const NEAR := 260.0
## What is only hearsay is worth less, to the survivor and to whoever hears it from them.
const HEARSAY := 0.7
## New things that one person takes in on one day, and one group. News of where it is and of who is no human do not count.
const TAKES_IN := 2
## Hours until somebody who did not believe it listens again, and for how long it is news where it was.
const DOUBTS_FOR := 2.0
const NEWS_FOR := 2.0
const NOTICED_NOISE := 0.8
## For so many hours whoever picked up for it can tell why it is in that room.
const AFTER_CALL := 3.0
## Other words for the same things, in what people say.
const ALSO_SAID := {"light hurts them": ["light"], "they copy faces": ["faces"]}

## How sure they are of each lesson, from 0 to 1, and for those that they know {how, by, day, where}.
var sure := {}
var how := {}
## Those who are no human, by their id: {how, rose, called, woman, floor, day}. With how = "told" also {sure, by}, see `is_told_of`.
var cases := {}
## Where it was last: {place, x, at}, or {}.
var it := {}
## When it lay in its nest, as [from, to] in hours of the day. Part of the lesson "sleeps".
var sleeps_at := Vector2.ZERO
## Where it sleeps, as far as they know: {place, x, at, how, by}, or {}. See HiveNews for the others.
var hive := {}
## By whom and what: the hour until which that person need not be told again. INF for good.
var told := {}
## By what: who was told, for the phone.
var taught := {}
## By group: what they have given their thanks for already.
var paid := {}
## By person or group: [day, how many new things].
var _took := {}
## What they make of it in the light, see LightLore.
var lore := LightLore.new()
## What soldiers still have to pass on: {by, key, at}.
var _to_pass_on: Array = []
var _game: Game
var _wait := 0.0
var _noise := []
var _call := []
var _saw_it := false


func _init(game: Game) -> void:
	_game = game


## They know it well enough to tell others.
func knows_that(what: String) -> bool:
	return sure.get(what, 0.0) >= Mind.KNOWS_FROM


# --- watching it ------------------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait += EVERY
	_pass_on()
	if _game.needs.asleep or _game.watching_someone() or _game.is_between_places():
		_saw_it = false
		return
	var mimic := _game.mimic
	var sees := mimic.is_here() and _makes_out(mimic.x)
	if sees and not _saw_it and not mimic.looks_human() and _noise and _noise[0] == mimic.place and _game.traces.now() - _noise[1] < Mind.AFTER_NOISE:
		_noise = []
		_learn("noise", CAME_TO_NOISE, "saw")
	_saw_it = sees
	if sees and _call and not mimic.looks_human() and _call[0] == RoomCalls.room_of(mimic.place) and _game.traces.now() - _call[1] < AFTER_CALL:
		_call = []
		_learn("calls", 1.0, "saw")
	if sees:
		_study(mimic, EVERY * (CLOSELY if _looks_at(mimic.x) else 1.0), "saw")
	_look_at_hive()
	for one: Convert in _game.converts.alive():
		if one.is_here() and _makes_out(one.x):
			_see_convert(one, "saw")


## What it sleeps on, or has slept on.
func _look_at_hive() -> void:
	var here := _game.level.scene_file_path
	var is_warm := here == _game.mimic.nest
	if not is_warm and not _game.mimic.dens.has(here) or not _makes_out(_game.mimic.dens.get(here, _game.mimic._sleeps_at())):
		return
	if is_warm:
		hive = {place = here, x = _game.mimic._sleeps_at(), at = _game.traces.now(), how = "saw", by = ""}
	elif hive and hive.place == here:
		hive = {}
		_game.say("It's cold. It doesn't sleep here any more.")


func knows_hive() -> bool:
	return not hive.is_empty() and _game.traces.now() - hive.at < HiveNews.KEEPS


## Somebody told them. What they saw themselves a short while ago they believe more.
func hears_of_hive(place: String, by: String, at: float) -> void:
	if knows_hive() and (hive.place == place or at <= hive.at):
		return
	hive = {place = place, x = _game.building.width(place) / 2.0, at = at, how = "told", by = by}


## "... sleeps on floor 23, in the laundry room". Nobody says how old that is, so it counts for less than what they saw today.
func _hears_hive(low: String, by: String) -> void:
	var words := low.get_slice("sleeps on floor ", 1) if "sleeps on floor " in low else ""
	for room: String in Building.ROOMS if words else {}:
		var place := Building.place(room)
		if Flats.exists(place) and words.begins_with("%d, %s" % [_game.building.floor_of(place), HiveNews.room_words(place)]):
			hears_of_hive(place, by, _game.traces.now() - NEWS_FOR)
			return


## Also from inside a closet, through the crack.
func _makes_out(x: float) -> bool:
	return _game.sight.visible_at(x) > 0.5 and (absf(x - _game.survivor.world_x) < NEAR or _game.goggles.strength > 0.5 or _game.is_lit_at(Vector2(x, 190.0)))


func _looks_at(x: float) -> bool:
	return _game.attention.amount > 0.6 and absf(_game.attention.gaze.x - x) < LOOKS_AT


## Somebody looks through a camera at that part of a place. See CameraPicture.
func on_camera(place: String, from: float, to: float, seconds: float) -> void:
	var mimic := _game.mimic
	if mimic.state != Mimic.State.AWAY and mimic.place == place and mimic.x > from and mimic.x < to:
		_study(mimic, seconds * ON_CAMERA, "camera")
	for one: Convert in _game.converts.alive():
		if one.place == place and one.x > from and one.x < to:
			_see_convert(one, "camera")


func _study(mimic: Mimic, seconds: float, by: String) -> void:
	seconds *= maxf(0.4, 1.0 + CLEVERER * (Stats.mine("intelligence") - Stats.USUAL))
	if mimic.is_turning():
		_learn("faces", LEARNS.faces * seconds, by)
	if mimic.looks_human():
		return
	it = {place = mimic.place, x = mimic.x, at = _game.traces.now()}
	if _game.converts.turning.is_working():
		_learn("turns", LEARNS.turns * seconds, by)
	for got: Array in lore.watches(_game, seconds, knows_that):
		_learn(got[0], got[1], by)
	if mimic.is_in_hole():
		_learn("holes", LEARNS.holes * seconds, by)
	if mimic.is_hurt():
		_learn("guns", LEARNS.guns * seconds, by)
	if mimic.looks_fed():
		_learn("fed", LEARNS.fed * seconds, by)
	if mimic.screech.is_on():
		_learn("screech", LEARNS.screech * seconds, by)
	if mimic.state == Mimic.State.SLEEP:
		sleeps_at = mimic.rests()
		_learn("sleeps", LEARNS.sleeps * seconds, by)


## A note of somebody who found that out. `by` is who wrote it.
func reads(tells: Array, by: String) -> void:
	for key: String in tells:
		if key.begins_with("learned:"):
			_be_told(key.trim_prefix("learned:"), by)


## Whoever sees that needs no second look.
func _see_convert(one: Convert, by: String) -> void:
	var rises := one.does == Convert.Does.RISES
	if not rises and not one.is_open():
		return
	_learn("turns" if rises else "faces", 1.0, by)
	if cases.get(one.id_of(), {how = "told"}).how == "told":
		cases[one.id_of()] = {how = by, rose = rises, called = one.called if Names.knows(one) else "", woman = one.is_woman(), floor = _game.building.floor_of(one.place), day = _game.clock.day}
	elif rises:
		cases[one.id_of()].rose = true


## The survivor was loud, or somebody was near them.
func was_loud(place: String, loud: float) -> void:
	if loud >= NOTICED_NOISE:
		_noise = [place, _game.traces.now()]


## The survivor picked up in that room, and it was that thing. See RoomCalls.
func picked_up(room: String) -> void:
	_call = [RoomCalls.room_of(room), _game.traces.now()]


## Somebody was taken, see Alife.lose.
func saw_death(place: String, x: float, was_alone: bool) -> void:
	if was_alone and place == _game.level.scene_file_path and not _game.is_between_places() and _makes_out(x):
		_learn("alone", TOOK_ONE, "saw")


## Everything that the survivor hears or is told goes through here, see Speech.
func hears(line: String, by: String) -> void:
	if by == "You":
		return
	var low := line.to_lower()
	_hears_hive(low, by)
	for what: String in Mind.LESSONS:
		if Mind.LESSONS[what].to_lower() in low:
			_be_told(what, by)
	for words: String in ALSO_SAID:
		if words in low:
			for what: String in ALSO_SAID[words]:
				_be_told(what, by)


func _be_told(what: String, by: String) -> void:
	if sure.get(what, 0.0) < HEARSAY:
		sure[what] = HEARSAY
		how[what] = {how = "told", by = by, day = _game.clock.day, where = ""}


## Somebody says that this one is no human. `is_sure`: they saw it, or know it from somebody who did. It can be wrong, and
## nothing in here may tell whether it is.
func is_told_of(id: String, called: String, woman: bool, floor_: int, is_sure: bool, by: String) -> void:
	if not cases.has(id):
		cases[id] = {how = "told", rose = false, called = called, woman = woman, floor = floor_, day = _game.clock.day, sure = is_sure, by = by}


## Somebody told them where it was.
func is_told_where(known: Dictionary) -> void:
	if known and (it.is_empty() or known.at > it.at):
		it = {place = known.place, x = known.x, at = known.at, how = "told"}


## Seeing it for themselves replaces what they were told.
func _learn(what: String, by: float, from: String) -> void:
	var is_hearsay: bool = how.get(what, {}).get("how", "") == "told"
	var before: float = sure.get(what, 0.0)
	if before >= 1.0:
		return
	var knew := knows_that(what) and not is_hearsay
	sure[what] = minf(1.0, before + by)
	if knew or not knows_that(what) or is_hearsay and sure[what] < 1.0:
		return
	sure[what] = 1.0
	how[what] = {how = from, by = "", day = _game.clock.day, where = _game.building.floor_of(_game.mimic.place) if from == "camera" else _game.building.floor_of(_game.level.scene_file_path)}
	_game.say(FindingsTalk.THOUGHTS[what])


# --- telling others -----------------------------------------------------------------------------------------------------

## The tree of a conversation face to face, with what the survivor can tell this one. The same for whoever only looks like a
## human, or it would give them away.
func talk_of(one: Person, tree: Dictionary) -> Dictionary:
	tree = _game.welcomes.talk_of(one, _game.alife.orders.talk_of(one, _game.favors.talk_of(one, _game.requests.talk_of(one, Papers.talk_of(_game, one, _game.doings.talk_of(one, _game.hearsay.talk_of(one, tree)))))))
	tree = DeathTalk.talk_of(_game, one, tree)
	if one.mind == null or tree.is_empty() or one is Civilian and one.is_robbing_me():
		return tree
	var tells := _answers(one)
	if tells.is_empty():
		return tree
	var ways: Array = [tree.start] if tree.start is String else tree.start.map(func(way: Array) -> String: return way[1])
	var all: Dictionary = tree.nodes.duplicate()
	var main := []
	for id: String in ways:
		var node: Dictionary = all[id]
		if node.get("ends", false) or node.get("answers", []).size() < 3:
			continue
		main = node.answers.duplicate()
		main.insert(1, {say = "There's something you should know.", to = "findings", "if" = has_news_for.bind(one)})
		node = node.duplicate()
		node.answers = main
		all[id] = node
	if main.is_empty():
		return tree
	all.findings = {says = FindingsTalk.asks(one), answers = tells + [{say = "That's all.", to = "findings_end"}]}
	all.findings_end = {says = FindingsTalk.ends(one), answers = main}
	for id: String in ["knew", "doubts", "full", "case", "it", "hive"] + Mind.LESSONS.keys():
		all["findings_" + id] = {says = FindingsTalk.replies(one, id)}
	all.findings_accused = {says = FavorsTalk.ACCUSED, ends = true, answers = []}
	all.findings_caught = {says = "...", ends = true, answers = []}
	return tree.merged({nodes = all}, true)


func _answers(one: Person) -> Array:
	var all := []
	for key: String in _news():
		all.append({say = FindingsTalk.says(self, key), police = FindingsTalk.says_as_police(self, key), to = "findings_knew", "if" = is_news_for.bind(one, key), do = tell.bind(one, key)})
	return all


## What there is to tell, the most urgent first: "it", "case:<id>" and the lessons.
func _news() -> Array:
	var all := []
	if it and _game.traces.now() - it.at < NEWS_FOR:
		all.append("it")
	if knows_hive():
		all.append("hive:" + hive.place)
	var about := _game.converts.alive().map(func(one: Convert) -> String: return one.id_of())
	for id: String in cases:
		if id in about or cases[id].how == "told" and _lives(id):
			all.append("case:" + id)
	return all + Mind.LESSONS.keys().filter(knows_that)


func _lives(id: String) -> bool:
	var who := _game.alife.person(id)
	return who != null and who.is_out()


func is_news_for(one: Person, key: String) -> bool:
	return told.get(one.id_of(), {}).get(key, -INF) < _game.traces.now()


func has_news_for(one: Person) -> bool:
	return _news().any(func(key: String) -> bool: return is_news_for(one, key))


## The survivor says it. Returns what they answer, as a node of the tree.
func tell(one: Person, key: String) -> String:
	var mine: Dictionary = told.get_or_add(one.id_of(), {})
	var now := _game.traces.now()
	if one is Convert:
		mine[key] = INF
		if key == "case:" + one.id_of():
			(one as Convert).open_up()
			return "findings_caught"
		return "findings_" + key.get_slice(":", 0)
	if _is_doubted(one):
		mine[key] = now + DOUBTS_FOR
		return "findings_doubts"
	if key == "case:" + one.id_of(): # to their face, and they are no such thing
		mine[key] = INF
		_game.alife.social.did(_game.survivor, "accused", one)
		return "findings_accused"
	if key == "it":
		mine[key] = now + NEWS_FOR / 2.0
		for other: Soldier in _who_overhears(one):
			_tell_where(other, false)
		return "findings_it" if _tell_where(one) else "findings_knew"
	if key.begins_with("hive:"):
		mine[key] = INF
		if not one.mind.hive.is_told(hive.place, hive.x, hive.at, "player"):
			return "findings_knew"
		taught.get_or_add(key, []).append(Names.shown(one))
		_overhear(one, key)
		_soldiers_pass_on(one, key)
		_thank(one, key)
		return "findings_hive"
	var is_case := key.begins_with("case:")
	var knew: bool = one.mind.knows_face(key.trim_prefix("case:")) if is_case else one.mind.knows_that(key)
	if not knew and not is_case and not _has_room(one):
		return "findings_full"
	mine[key] = INF
	_put(one, key, 1.0 if is_case or how.get(key, {}).get("how", "") != "told" else HEARSAY)
	if knew:
		return "findings_knew"
	taught.get_or_add(key, []).append(Names.shown(one))
	if not is_case:
		_count(one)
	_overhear(one, key)
	_soldiers_pass_on(one, key)
	_thank(one, key)
	return "findings_case" if is_case else "findings_" + key


func _soldiers_pass_on(one: Person, key: String) -> void:
	if one is Soldier and not one is Folk:
		_to_pass_on.append({by = one.id_of(), key = key, at = _game.traces.now()})


func _is_doubted(one: Person) -> bool:
	return one.mind.opinions.of("player") <= Opinions.DISLIKES or Social.has_name(one.faction) and _game.alife.social.name_with(one.faction) <= Social.COLD


func _tell_where(one: Person, is_thanked := true) -> bool:
	var known := one.mind.senses.last_known(Mind.IT)
	if one.mind.senses.has(Mind.IT) or known and known.at > it.at - 0.05:
		return false
	one.mind.senses.be_told(Mind.IT, it.place, it.x)
	one.mind.senses.knows[Mind.IT].at = it.at # it is as old as it was
	if is_thanked and (known.is_empty() or it.at - known.at > 1.0):
		_thank(one, "it %d" % _game.clock.day)
	return true


## What one of them knows from now on.
func _put(one: Person, key: String, how_sure: float) -> void:
	if key.begins_with("hive:"):
		if hive and "hive:" + hive.place == key:
			one.mind.hive.is_told(hive.place, hive.x, hive.at, "player")
		return
	if key.begins_with("case:") and not cases[key.trim_prefix("case:")].get("sure", true): # nobody has seen that
		one.mind.opinions.remember("suspected", key.trim_prefix("case:"))
		return
	if key.begins_with("case:"):
		one.mind.remember_face(key.trim_prefix("case:"), false)
		one.mind.learn("faces", how_sure)
		return
	if key == "sleeps" and sleeps_at != Vector2.ZERO:
		one.mind.sleeps_at = sleeps_at
	one.mind.learn(key, maxf(0.0, how_sure - one.mind.lessons.get(key, 0.0)))


## Whoever is near enough to make out the words hears it too, but only as something that somebody said.
func _overhear(one: Person, key: String) -> void:
	for other: Soldier in _who_overhears(one):
		_put(other, key, HEARSAY)


func _who_overhears(one: Person) -> Array:
	return _game.alife.overhears.who_hears(_game.level.scene_file_path, _game.survivor.world_x, Voice.NOISE[Loudness.Kind.NORMAL], one).filter(func(other: Soldier) -> bool: return not _is_doubted(other))


## Once for each thing in a group. Residents are no group, each of them is glad to hear it.
func _thank(one: Person, key: String) -> void:
	var by := one.faction if Social.has_name(one.faction) else one.id_of()
	var had: Dictionary = paid.get_or_add(by, {})
	if had.has(key):
		return
	had[key] = true
	_game.alife.social.did(_game.survivor, "taught" if Mind.LESSONS.has(key) else "warned", one)


func _who_takes(one: Person) -> Array:
	return [one.id_of(), "group " + one.faction] if Social.has_name(one.faction) else [one.id_of()]


func _has_room(one: Person) -> bool:
	return _who_takes(one).all(func(id: String) -> bool: return _took.get(id, [0, 0])[0] != _game.clock.day or _took[id][1] < TAKES_IN)


func _count(one: Person) -> void:
	for id: String in _who_takes(one):
		var before: Array = _took.get(id, [0, 0])
		_took[id] = [_game.clock.day, before[1] + 1 if before[0] == _game.clock.day else 1]


## Soldiers call it in. Whoever lives to do so tells all the others. Everybody else passes it on when they meet, see Mind.
func _pass_on() -> void:
	for one: Dictionary in _to_pass_on.duplicate():
		var who := _game.alife.who_is(one.by) as Soldier
		if who == null or who.does == Soldier.Does.DEAD:
			_to_pass_on.erase(one)
			continue
		if not who.is_awake() or who.is_in_fight() or who.is_talking() or _game.traces.now() - one.at < Social.REPORTS_AFTER / _game.clock.seconds_per_hour:
			continue
		_to_pass_on.erase(one)
		var others := _game.squad.everybody().filter(func(man: Soldier) -> bool: return man != who and man.is_out() and man.is_awake())
		for man: Soldier in others:
			_put(man, one.key, HEARSAY)
		if others:
			_game.squad._shout("\"%s\"" % FindingsTalk.reports(self, one.key), who, "all")
		return


# --- keeping it ---------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {sure = sure.duplicate(), how = how.duplicate(true), cases = cases.duplicate(true), it = it.duplicate(), hive = hive.duplicate(), sleeps_at = sleeps_at, told = told.duplicate(true),
		taught = taught.duplicate(true), paid = paid.duplicate(true), took = _took.duplicate(true), passes = _to_pass_on.duplicate(true), call = _call.duplicate()}


func from_save(kept: Dictionary) -> void:
	sure = kept.get("sure", {}).duplicate()
	how = kept.get("how", {}).duplicate(true)
	cases = kept.get("cases", {}).duplicate(true)
	it = kept.get("it", {}).duplicate()
	hive = kept.get("hive", {}).duplicate()
	sleeps_at = kept.get("sleeps_at", Vector2.ZERO)
	told = kept.get("told", {}).duplicate(true)
	taught = kept.get("taught", {}).duplicate(true)
	paid = kept.get("paid", {}).duplicate(true)
	_took = kept.get("took", {}).duplicate(true)
	_to_pass_on = kept.get("passes", []).duplicate(true)
	_call = kept.get("call", []).duplicate()
