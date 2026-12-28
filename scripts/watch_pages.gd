class_name WatchPages
extends RefCounted
## What stands on the pages beside somebody who is being watched, as blocks that WatchDock draws. It only reads: Behavior for
## what they do and know, Records for what was said and how things went, EventLog for deaths and fights. Nobody in the game
## may read any of it.
##
## A new page is a method here with its name in `fill`, and a line in Spectator.LEFT or Spectator.RIGHT.

const INK := WatchDock.INK
const DIM := WatchDock.DIM
const GOOD := WatchDock.GOOD
const BAD := WatchDock.BAD
const WARN := WatchDock.WARN
## What Behavior says that has a better place on the page Memory.
const ELSEWHERE := ["Sees", "Knows", "", "Thinks of", "Fear", "Has learned", "Last found", "Believes", "Place"]
const HOURS := [[2.0, "2 h"], [6.0, "6 h"], [24.0, "1 day"], [0.0, "All"]]
const LEVELS := {"health": ["Health", Color("eb6263")], "blood": ["Blood", Color("e24d8b")], "food": ["Food", Color("d28e05")], "water": ["Water", Color("338ced")], "rest": ["Rest", Color("9887ef")], "sanity": ["Sanity", Color("00a888")],
	"hunger": ["Hunger", Color("d28e05")], "sure": ["Sure of somebody", Color("338ced")], "roused": ["Roused", Color("9887ef")], "fury": ["Fury", Color("e76624")]}
## By faction, always the same.
const GROUPS := {"survivors": Color("338ced"), "military": Color("e76624"), "mimics": Color("00a888"), "police": Color("d28e05"), "bandits": Color("e24d8b")}
const LOUD := ["", "whispers", "", "loud", "yells", "yells", "yells"]
const SHOWS := 60
## So many people fit around somebody.
const AROUND := 14
const TRACES_OF := {"foot": "footprints", "ooze": "slime"}

## Whom the pages are about: the mimic, a Person or a Parasite.
var who: Object
## Whose lines, "them", "here" or "all"; whose events, "them", "all" or "deaths".
var lines_of := "them"
var events_of := "them"
var hours := 6.0
## In the circle: who was clicked, by id, and whether it shows everybody.
var picked := ""
var shows_all := false
var _game: Game
var _dock: WatchDock


func _init(game: Game) -> void:
	_game = game


func fill(page: String) -> Array:
	if not is_instance_valid(who):
		return []
	match page:
		"Now": return now_page()
		"Memory": return memory()
		"Diary": return diary()
		"Group": return group_page()
		"Dialog": return dialog()
		"Events": return events()
		"Ties": return ties()
		"Graphs": return graphs()
		"House": return house()
	return []


# --- words ------------------------------------------------------------------------------------------------------------------------

static func clock(at: float) -> String:
	var minutes := floori(at * 60.0 + 0.01)
	return "%02d:%02d" % [minutes / 60 % 24, minutes % 60]


## With the day when that is not today.
func when(at: float) -> String:
	return clock(at) if floori(at / 24.0) == _game.clock.day else "d%d %s" % [floori(at / 24.0), clock(at)]


func called(id: String) -> String:
	if id == "player":
		return "You"
	if id == Mind.IT:
		return "The Mimic"
	var one := _game.alife.who_is(id)
	return one.called if one is Person else _game.records.names.get(id, Behavior._first(Behavior._called(_game, id)))


func brief(id: String) -> String:
	var one := _game.alife.who_is(id)
	if one is Person:
		return one.spoken_name() if one is Folk or one is Convert and one is not TurnedSoldier else one.surname()
	return called(id).trim_prefix("The ")


func go_to(id: String) -> Callable:
	return func() -> void:
		var one := _game.alife.who_is(id)
		if one and one is not Survivor:
			_game.spectator.follow(one)


func place(path: String) -> String:
	return Behavior._here(_game, path) if path else ""


static func head(words: String, right := "") -> Dictionary:
	return {sort = "head", words = words, right = right}


static func text(words: String, color := INK, indent := 0.0) -> Dictionary:
	return {sort = "text", words = words, color = color, indent = indent}


static func row(label: String, words: String, color := INK) -> Dictionary:
	return {sort = "row", label = label, words = words, color = color}


static func gap(much := 5.0) -> Dictionary:
	return {sort = "gap", much = much}


## [[words, value], ...] for a setting of this page.
func choice(all: Array, value: Variant, set_to: Callable) -> Dictionary:
	return {sort = "buttons", all = all.map(func(one: Array) -> Array: return [one[0], one[1] == value, set_to.bind(one[1])])}


## How far off somebody is with what they believe.
func truth(id: String, at: String, x: float) -> String:
	if id in [Alife.SOMEBODY, Alife.SHOTS]:
		return ""
	var one := _game.alife.who_is(id)
	if one == null:
		return "is gone"
	var is_in := _game.alife.place_of(one)
	if is_in == at:
		var off := absf(Alife.x_of(one) - x)
		return "right" if off < 120.0 else "right place, %d steps off" % roundi(off / 32.0)
	if is_in == "" or one is Mimic and one.state == Mimic.State.AWAY:
		return "wrong, not in the building"
	return "wrong, really: " + Behavior._place(_game, is_in)


# --- the group they belong to --------------------------------------------------------------------------------------------------------------

func group_page() -> Array:
	var view: Dictionary = _game.spectator.list.views.of(who)
	if view.is_empty():
		return [text("Belongs to nobody", DIM)]
	var all := [head(view.name, "%d people" % view.people.size() if view.id != "mimics" else "")]
	if view.id == GroupViews.ALONE:
		all.append(text("%s is in no group. Two who stay together are one, and so are friends who promise to help each other." % Behavior.name_of(who), DIM))
	else:
		all.append(text(view.goal, GOOD))
		if view.why:
			all.append(text(view.why, DIM))
		if view.progress >= 0.0:
			all.append({sort = "bar", label = "Progress", value = view.progress, color = GROUPS.get(view.side, INK)})
		all.append_array(_about_group(view))
	all.append(head("Members" if view.id != GroupViews.ALONE else "Others on their own"))
	for one: Object in view.people:
		if is_instance_valid(one):
			all.append(_who_row(one))
	if view.history:
		all.append(head("What they did"))
		for one: Dictionary in view.history.slice(-8):
			all.append({sort = "line", time = when(one.at), words = one.words, tight = true})
	return all


## Since when, where they live, and what each home of theirs has in it.
func _about_group(view: Dictionary) -> Array:
	var all := []
	var group: Groups.Group = view.group
	if group:
		all.append(row("Since", when(group.founded)))
		for band: Band in _game.alife.groups.bands_of(group):
			var aim: String = group.aims.get(band.id, "")
			if aim != group.goal and group.goal:
				all.append(row(brief(band.leader().id_of()), "has not heard of the new goal yet", WARN))
	for home: String in view.homes.slice(0, 5):
		var living: Living = null
		for band in _game.alife.bands:
			if band.home == home and band.living and band.is_alive():
				living = band.living
		all.append(row("Home", place(Building.place(home)) + (", %d meals, %d water" % [living.meals(), living.bottles()] if living else "")))
	return all


# --- what they are like now -----------------------------------------------------------------------------------------------------------

func now_page() -> Array:
	var told := Behavior.of(_game, who)
	var all := [head("Does"), text(told.doing, GOOD)]
	if told.why:
		all.append(text(told.why, DIM))
	var levels := _game.records.levels_of(who)
	if who is Mimic:
		var bears: Vector2 = who.bears_now()
		all.append(head("State", "takes %d more of %d" % [ceilf(bears.x), ceilf(bears.y)]))
	else:
		all.append(head("State"))
	for id: String in LEVELS:
		if levels.has(id):
			var is_bad: bool = levels[id] > 0.7 if id in ["hunger", "fury", "roused"] else levels[id] < Behavior.LOW * 0.6
			all.append({sort = "bar", label = LEVELS[id][0], value = levels[id], color = WARN if is_bad and id != "sure" else LEVELS[id][1]})
	if who is Civilian:
		all.append({sort = "bar", label = "Anxiety", value = who.anxiety, color = WARN if who.anxiety > 0.7 else DIM})
	if who is Person and who.mind:
		all.append({sort = "bar", label = "Courage", value = who.mind.nerve(), color = INK})
	all.append_array(_senses())
	all.append(head("About"))
	for each: Array in told.rows:
		if not each[0] in ELSEWHERE and each[0] != "Stats":
			all.append(row(each[0], each[1]))
	all.append_array(_stats())
	all.append_array(_carries())
	return all


func _stats() -> Array:
	var all := [head("Stats")]
	if who is Mimic:
		all.append(row("Intelligence", "%d of 5" % who.intelligence()))
		all.append(row("Has eaten", "%d bodies" % who.bodies_eaten))
		all.append(row("Met you", "%d times" % who.met))
	elif who is Folk:
		all.append(row("Intelligence", "%d of 5" % int(who.data.intelligence)))
		if who.data.medic:
			all.append(row("Trait", "Medic"))
		for one: Array in [["brave", "Brave"], ["aim", "Aim"], ["careful", "Quiet"], ["curious", "Curious"], ["temper", "Temper"], ["loud", "Noisy"]]:
			all.append({sort = "bar", label = one[1], value = float(who.data[one[0]]), color = DIM})
	elif who is Parasite:
		all.append(row("Paces", "%d, %d when it hunts" % [Parasite.ROAMS / 32.0, Parasite.RUNS / 32.0]))
	elif who is Convert:
		all.append(row("Hits", "%d of %d" % [who.hits, who.bears()]))
	else:
		for id: String in ["intelligence", "aim"]:
			var value: Variant = Cast.of(who.look, id) if Cast.has(who.look, id) else null
			if value != null:
				all.append(row(id.capitalize(), "%d of 5" % int(value) if id == "intelligence" else str(value)))
	return all if all.size() > 1 else []


func _carries() -> Array:
	if who is not Soldier:
		return []
	var all := []
	if who is Civilian:
		var many := {}
		for id: String in who.pack:
			many[id] = many.get(id, 0) + 1
		for id: String in many:
			var name: String = Item.ALL[id].name if Item.ALL.has(id) else id.replace("_", " ")
			all.append("%s%s" % [name, " x%d" % many[id] if many[id] > 1 else ""])
	for id: String in who.kit:
		if who.kit[id] is int and who.kit[id] > 0 or who.kit[id] is float and who.kit[id] > 0.0:
			if who is not Civilian or not id in ["rations", "water"]:
				all.append("%s %d" % [id.replace("_", " "), who.kit[id]])
	return [head("Carries"), text(", ".join(all) if all else "Nothing", INK if all else DIM)]


func _knows() -> Senses:
	return who.senses if who is Mimic or who is Parasite else (who.mind.senses if who is Person and who.mind else null)


## What they have in sight, and what they are about to make out.
func _senses() -> Array:
	var senses := _knows()
	if senses == null:
		return []
	var x := Alife.x_of(who)
	var all := [head("Senses", "light here %d%%" % (clampf(_game.alife.light_at(who.place, x), 0.0, 1.0) * 100.0))]
	var any := false
	for id: String in senses.knows:
		var sure: float = senses.knows[id].sure
		if senses.has(id):
			all.append({sort = "bar", label = brief(id), value = 1.0, color = GOOD, words = "sees"})
			any = true
		elif sure > 0.05 and senses.knows[id].gone < 3.0:
			all.append({sort = "bar", label = brief(id), value = sure, color = WARN, words = "%d%%" % (sure * 100.0)})
			any = true
	if not any:
		all.append(text("Sees nobody", DIM))
	all.append(row("Sees up to", "%d steps, %d in the dark" % [senses.far / 32.0, senses.far_in_dark / 32.0], DIM))
	return all


# --- what they remember ------------------------------------------------------------------------------------------------------------

func memory() -> Array:
	if who is Mimic:
		return _its_memory()
	if who is Parasite:
		return _small_memory()
	if who is not Person or who.mind == null:
		return [text("Remembers nothing.", DIM)]
	var mind: Mind = who.mind
	var all := _on_their_mind(mind)
	all.append(head("Where they think others are"))
	var news := mind.news()
	for id: String in [Mind.IT, "player"]:
		if not news.any(func(one: Dictionary) -> bool: return one.who == id):
			all.append(text("%s: no idea" % called(id), DIM))
	for one: Dictionary in news.slice(0, 10):
		all.append_array(_belief(one.who, one.place, one.x, one.at, one.sure, Behavior.HOW.get(one.how, Behavior._first(one.how)).to_lower()))
	all.append(head("Where the Mimic sleeps"))
	if mind.hive.knows():
		var about: Dictionary = mind.hive.known
		all.append(text("%s, floor %d" % [place(about.place), mind.hive.floor_of_it()], GOOD if about.place == _game.mimic.nest else WARN))
		all.append(text("%s %s%s" % [{"saw": "Seen", "found": "Followed the trail,"}.get(about.how, "Told"), "by %s, " % called(about.by) if about.by else "", when(about.at)], DIM, 5.0))
	else:
		all.append(text("No idea", DIM))
	all.append_array(_ways_out())
	all.append_array(_haunted_by(mind.trauma))
	all.append(head("Places they fear"))
	var fears := mind.fear.keys().filter(func(at: String) -> bool: return mind.fears(at) > 0.04)
	fears.sort_custom(func(a: String, b: String) -> bool: return mind.fears(a) > mind.fears(b))
	for at: String in fears.slice(0, 6):
		all.append({sort = "bar", label = place(at), value = mind.fears(at), color = WARN})
	if fears.is_empty():
		all.append(text("Nothing scares them" if mind.brave >= 1.0 else "None", DIM))
	all.append(head("Sounds they remember"))
	var heard := mind.heard.duplicate()
	heard.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at > b.at)
	for one: Dictionary in heard.slice(0, 6):
		var words: String = HearsayTalk.SOUNDS.get(one.what, Behavior._first(one.what))
		all.append({sort = "line", time = when(one.at), words = "%s, %s%s%s" % [words, Behavior._place(_game, one.place), ", %d times" % one.n if one.n > 1 else "", ". Knows it was the Mimic" if one.is_it else (". Knows it was you" if one.mine else "")], color = INK})
	if heard.is_empty():
		all.append(text("None", DIM))
	all.append(head("What they know about it", "%d%% of all" % (mind.insight() * 100.0)))
	var lessons := mind.lessons.keys()
	lessons.sort_custom(func(a: String, b: String) -> bool: return mind.lessons[a] > mind.lessons[b])
	for id: String in lessons:
		if mind.lessons[id] > 0.02:
			all.append(text("%s %s" % [Mind.LESSONS.get(id, id), "" if mind.knows_that(id) else "Not sure yet, %d%%" % (mind.lessons[id] * 100.0)], INK if mind.knows_that(id) else DIM))
	if lessons.is_empty():
		all.append(text("Nothing", DIM))
	if mind.keep_out.all:
		all.append(head("Told to stay away from"))
		for one: Dictionary in mind.keep_out.all:
			all.append(text("%s, by %s, until %s" % ["Floor %d" % one.floor if one.floor else place(one.place), called(one.by), when(one.until)]))
	var gas: Dictionary = mind.keep_out.gas
	if gas:
		all.append(head("Knows of gas from the dead"))
		for at: String in gas:
			all.append(text("%s, level %d" % [place(at), gas[at][0]], BAD if mind.keep_out.chokes_in(at) else INK))
	if mind.untold:
		all.append(head("Would tell the neighbours"))
		for one: Dictionary in mind.untold:
			all.append(text("%s, %s, %s" % [_news_words(one), Behavior._place(_game, one.place), when(one.at)]))
	var faces := mind.found.keys().filter(func(key: String) -> bool: return key.begins_with("face:"))
	if faces:
		all.append(head("Knows they are no people"))
		all.append(text(", ".join(faces.map(func(key: String) -> String: return called(key.trim_prefix("face:")))), BAD))
	all.append(head("Was last in"))
	var been := mind.been.keys()
	been.sort_custom(func(a: String, b: String) -> bool: return mind.been[a] > mind.been[b])
	for at: String in been.slice(0, 8):
		all.append({sort = "line", time = when(mind.been[at]), words = place(at), color = INK})
	return all


## The worst first. The bar is how much it hurts now.
func _haunted_by(trauma: Trauma) -> Array:
	if trauma.all.is_empty():
		return []
	var all := [head("What haunts them"), text("%s, %d%% in all" % [Trauma.WAYS[trauma.way()], roundi(trauma.weight() * 100.0)], WARN)]
	for one: Dictionary in trauma.worst_first().slice(0, 6):
		var much := trauma.pain(one)
		all.append({sort = "bar", label = one.called if one.called else "It", value = much, color = BAD, words = "%d%%" % roundi(much * 100.0)})
		all.append(text("%s in %s, %s" % [trauma.words(one), Behavior._place(_game, one.place), when(one.at)], INK, 5.0))
	return all


const STOOD := {"close": "was close", "known": "knew them", "foe": "did not like them", "stranger": "never met them"}


## The last thought that came up in them, and the dead who come back to them.
func _on_their_mind(mind: Mind) -> Array:
	var all := [head("On their mind")]
	if mind.thought:
		all.append({sort = "line", time = when(mind.thought.at), words = mind.thought.words, color = GOOD})
	else:
		all.append(text("Nothing yet", DIM))
	for loss: Dictionary in mind.losses.filter(func(one: Dictionary) -> bool: return mind.trauma.of_dead(one.id).is_empty()): # the others are in _haunted_by
		all.append({sort = "line", time = when(loss.at), words = "%s %s, %s%s" % [{"saw": "Saw the death of", "found": "Found the body of"}.get(loss.how, "Was told of the death of"), loss.name, STOOD[loss.close], ", killed by " + brief(loss.by) if loss.by else ""], color = INK})
	return all


const HEARD_OF := {"saw": "Saw it", "read": "Read it", "found": "Found out", "told": "Was told"}


## What residents have heard of getting out of here, from whom, and what they make of it.
func _ways_out() -> Array:
	var life: Living = who.living() if who is Civilian else null
	if life == null or life.escape.plan == "" and who.mind.ways.is_empty():
		return []
	var all := [head("Way out", Escape.PLANS[life.escape.plan].words if life.escape.plan else "")]
	for way: String in who.mind.ways:
		var one: Dictionary = who.mind.ways[way]
		all.append({sort = "line", time = when(one.at), words = "%s %s, %d%% sure" % [Escape.FACTS[way], "Told by " + called(one.who) if one.how == "told" and one.who else HEARD_OF.get(one.how, "Heard it"), roundi(one.sure * 100.0)], color = INK if who.mind.believes(way) else DIM})
	if who.mind.ways.is_empty():
		all.append(text("Has heard of none", DIM))
	return all


func _news_words(one: Dictionary) -> String:
	if one.what.begins_with("learned:"):
		return "Understood that " + Behavior.LEARNED.get(one.what.trim_prefix("learned:"), one.what.trim_prefix("learned:"))
	return Behavior._first(Behavior.LATEST.get(one.what, "found " + one.what)) + (" (%s)" % called(one.who) if one.who else "")


## What somebody believes about where somebody is, and below it what is true.
func _belief(id: String, at: String, x: float, hour: float, sure: float, how: String) -> Array:
	var real := truth(id, at, x)
	var words := "%s, %s" % [Behavior._place(_game, at), Behavior._ago(_game, hour)]
	var color := DIM if real == "" else (GOOD if real.begins_with("right") else WARN)
	return [{sort = "bar", label = Behavior._first(brief(id)), value = sure, color = color, words = "%d%%" % (sure * 100.0)}, text((how + " " if how else "") + words, INK, 5.0)] + ([text(real, color, 5.0)] if real else [])


## Where it takes people to sleep and why, and which flats it has crossed out.
func _its_sleepers(it: Mimic) -> Array:
	var known := it.hunt.sleepers
	var all := [head("Where it thinks people sleep")]
	var places := known.places()
	for one: Array in places.slice(0, 8):
		var room: String = one[1]
		all.append({sort = "bar", label = place(Building.place(room)), value = one[0], words = "%d%%" % roundi(one[0] * 100.0), color = WARN if one[0] >= ItsSleepers.SURE else DIM})
		var why := known.why(room)
		all.append(text(Behavior._first(why if why else "one of those left on this floor"), DIM, 5.0))
	if places.is_empty():
		all.append(text("No idea yet", DIM))
	var out := known.ruled_out()
	if out:
		all.append(row("Ruled out", ", ".join(out.map(func(room: String) -> String: return place(Building.place(room))))))
	return all


func _its_memory() -> Array:
	var it: Mimic = who
	var all := [head("Where it thinks people are")]
	var known := it.knows.keys().filter(func(id: String) -> bool: return it.knows[id].get("place", "") != "")
	known.sort_custom(func(a: String, b: String) -> bool: return it.knows[a].at > it.knows[b].at)
	for id: String in known.slice(0, 10):
		var one: Dictionary = it.knows[id]
		all.append_array(_belief(id, one.place, one.x, one.at, clampf(1.0 - (_game.traces.now() - one.at) / 6.0, 0.0, 1.0), ""))
	if known.is_empty():
		all.append(text("It knows of nobody", DIM))
	if it.sure > 0.05:
		all.append(row("Listens to", "%s, %d%% sure" % [Behavior._place(_game, it.heard_in), it.sure * 100.0]))
	all.append_array(_its_sleepers(it))
	all.append(head("Tracks and noise it met"))
	var rooms := it.heat.keys().filter(func(at: String) -> bool: return it.heat[at] > 0.05)
	rooms.sort_custom(func(a: String, b: String) -> bool: return it.heat[a] > it.heat[b])
	for at: String in rooms.slice(0, 5):
		all.append({sort = "bar", label = place(at), value = it.heat[at] / 3.0, words = "%.1f" % it.heat[at], color = DIM})
	var sounds := it._heard_there.keys()
	if sounds:
		all.append(row("Heard in", ", ".join(sounds.map(func(at: String) -> String: return Behavior._place(_game, at if "/" in at else Building.place(at))))))
	if rooms.is_empty() and sounds.is_empty():
		all.append(text("None", DIM))
	all.append(head("Noise by floor"))
	var floors := it.floor_noise.keys().filter(func(number: int) -> bool: return it.floor_noise[number] > 0.02)
	floors.sort()
	for number: int in floors:
		all.append({sort = "bar", label = "Floor %d" % number, value = it.floor_noise[number] / 3.0, words = "%.1f" % it.floor_noise[number], color = DIM})
	if floors.is_empty():
		all.append(text("Quiet everywhere", DIM))
	all.append(head("Last sounds"))
	var last := it.sounds.duplicate()
	last.reverse()
	for one: Array in last.slice(0, 5):
		all.append(text("%s, %d%% loud, %d s ago" % [place(one[0]), one[2] * 100.0, one[3]]))
	if last.is_empty():
		all.append(text("None", DIM))
	all.append(head("Homes"))
	all.append(row("Nest", "%s, floor %d" % [place(it.nest), it.lives_on]))
	all.append(row("Rests", "%s to %s" % [clock(it.rests().x + 24.0), clock(it.rests().y + 24.0)]))
	all.append({sort = "bar", label = "Your home", value = it.home_known / Mimic.HOME_KNOWN, color = WARN})
	all.append(row("Bodies", "Knows where %d lie" % it.knows_food.size()))
	all.append(row("Traps", ", ".join(it.traps.map(func(one: Array) -> String: return "%s in %s" % [one[0], Behavior._place(_game, one[1])])) if it.traps else "None"))
	all.append(head("Your habits it has learned"))
	for habit: String in it.learned:
		var name: String = place(habit) if habit.begins_with("res") else Behavior._plain(habit)
		all.append({sort = "bar", label = name, value = it.learned[habit] / Mimic.LEARNED, words = "%.1f of %d" % [it.learned[habit], Mimic.LEARNED], color = WARN})
	if it.learned.is_empty():
		all.append(text("None", DIM))
	return all


## A parasite forgets after some seconds. What it leaves behind lasts longer.
func _small_memory() -> Array:
	var one: Parasite = who
	var all := [head("Where it thinks people are")]
	var known := one.senses.knows.keys().map(one.senses.last_known).filter(func(it: Dictionary) -> bool: return not it.is_empty())
	known.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at > b.at)
	for it: Dictionary in known.slice(0, 10):
		all.append_array(_belief(it.who, it.place, it.x, it.at, clampf(1.0 - one.senses.since(it.who) / Parasite.FORGETS, 0.0, 1.0), Behavior.HOW.get(it.how, Behavior._first(it.how)).to_lower()))
	if known.is_empty():
		all.append(text("It knows of nobody", DIM))
	if one._heard:
		all.append(row("Heard", "%s, %s" % [Behavior._place(_game, one._heard[0]), Behavior._ago(_game, one._heard[2])]))
	var them := _game.parasites
	all.append(head("Their cocoons", "each becomes a convert"))
	for cocoon in them.cocoons:
		var part: float = clampf(inverse_lerp(cocoon.since, cocoon.ripe_at, _game.traces.now()), 0.0, 1.0)
		all.append({sort = "bar", label = brief(Alife.id_of(cocoon.who)), value = part, words = "%d%%" % (part * 100.0), color = WARN})
	if them.cocoons.is_empty():
		all.append(text("None", DIM))
	all.append(head("Their webs"))
	for web: Dictionary in them.webs.all:
		all.append(text("%s, %d%% whole" % [place(web.place), web.whole * 100.0]))
	if them.webs.all.is_empty():
		all.append(text("None", DIM))
	return all


# --- what they did ------------------------------------------------------------------------------------------------------------------------

func diary() -> Array:
	var id := Alife.id_of(who)
	var all := []
	var spent: Dictionary = _game.records.spent.get(id, {})
	var kinds := spent.keys().filter(func(what: String) -> bool: return spent[what] > 0.02)
	kinds.sort_custom(func(a: String, b: String) -> bool: return spent[a] > spent[b])
	var total: float = kinds.reduce(func(sum: float, what: String) -> float: return sum + spent[what], 0.0)
	if kinds:
		all.append(head("How the time went", "%.1f h seen" % total))
		all.append({sort = "bars", rows = kinds.slice(0, 7).map(func(what: String) -> Array: return [what, spent[what], "%d%%" % roundi(spent[what] / total * 100.0), DIM])})
	all.append(head("What they did", "newest first"))
	var pages: Array = _game.records.diary.get(id, [])
	for i in range(pages.size() - 1, maxi(-1, pages.size() - SHOWS), -1):
		var one: Dictionary = pages[i]
		var lasted := roundi((one.until - one.at) * 60.0)
		all.append({sort = "line", time = when(one.at), words = one.doing + (", " + _long(lasted) if lasted > 0 else ""), color = INK, tight = true})
		all.append(text("%s%s" % [one.why + ". " if one.why else "", place(one.place)], DIM, WatchDock.time_of(all[-1])))
		all.append(gap(4.0))
	if pages.is_empty():
		all.append(text("Nothing yet", DIM))
	return all


static func _long(minutes: int) -> String:
	return "%d min" % minutes if minutes < 100 else "%.1f h" % (minutes / 60.0)


# --- what was said ------------------------------------------------------------------------------------------------------------------------

func dialog() -> Array:
	var id := Alife.id_of(who)
	var all := [choice([[brief(id), "them"], ["This place", "here"], ["Everybody", "all"]], lines_of, func(to: String) -> void: lines_of = to)]
	var said := _game.records.said
	var here: String = who.place
	for i in range(said.size() - 1, -1, -1):
		var one: Dictionary = said[i]
		var is_mine: bool = one.who == id or id in one.to
		if lines_of == "them" and not is_mine and not id in one.near or lines_of == "here" and one.place != here:
			continue
		all.append(line_of(one, is_mine or lines_of != "them", lines_of == "all"))
		if all.size() > SHOWS:
			break
	if all.size() == 1:
		all.append(text("Nobody has said anything yet." if lines_of == "all" else "Nothing was said so far.", DIM))
	return all


func line_of(one: Dictionary, is_mine := true, with_place := false) -> Dictionary:
	var to := []
	if one.to:
		to.append("to " + ", ".join(one.to.map(brief)))
	elif not is_mine:
		to.append("overheard")
	if one.air:
		to.append("radio")
	if LOUD[one.how]:
		to.append(LOUD[one.how])
	if with_place:
		to.append(Behavior._place(_game, one.place))
	var block := {sort = "line", time = when(one.at), name = one.name, color = one.color, to = ", ".join(to), words = one.words, fades = 1.0 if is_mine else 0.6}
	if one.who and one.who != "player":
		block.go = go_to(one.who)
	return block


# --- what happened -------------------------------------------------------------------------------------------------------------------------

func events() -> Array:
	var id := Alife.id_of(who)
	var all := [choice([[brief(id), "them"], ["Everybody", "all"], ["Deaths", "deaths"]], events_of, func(to: String) -> void: events_of = to)]
	var entries := _game.event_log.entries
	for i in range(entries.size() - 1, -1, -1):
		var one: Dictionary = entries[i]
		if events_of == "them" and not is_about(one) or events_of == "deaths" and one.kind != "death":
			continue
		all.append({sort = "line", time = when(one.at), words = EventLog.words_of(one), color = LogPage.COLORS.get(one.kind, INK), tight = one.place != ""})
		if one.place:
			all.append(text(place(one.place), DIM, WatchDock.time_of(all[-1])))
			all.append(gap(4.0))
		if all.size() > SHOWS * 3:
			break
	if all.size() == 1:
		all.append(text("Nothing has happened to them yet." if events_of == "them" else "Nothing has happened yet.", DIM))
	return all


## Their name is in it. For the mimic that is also whatever it killed. In the log all parasites have one name.
func is_about(entry: Dictionary) -> bool:
	if who is Parasite:
		return entry.kind == "parasite" or "parasite" in EventLog.words_of(entry)
	var name := EventLog.called(who)
	return EventLog.words_of(entry).to_lower().contains(name.to_lower())


# --- who thinks what of whom ------------------------------------------------------------------------------------------------------------------

static func color_for(value: float) -> Color:
	if absf(value) < 5.0:
		return Color(DIM, 0.55)
	return Color(DIM.lerp(GOOD if value > 0.0 else BAD, clampf(0.35 + absf(value) / 60.0, 0.0, 1.0)), 0.9)


static func thick_for(value: float) -> float:
	return 3.0 if absf(value) >= Opinions.TRUSTS else (2.0 if absf(value) >= Opinions.LIKES else 1.0)


func opinion(from: String, of: String) -> float:
	var one := _game.alife.who_is(from)
	return one.mind.opinions.of(of) if one is Person and one.mind else 0.0


func ties() -> Array:
	var all := [choice([[brief(Alife.id_of(who)), false], ["Everybody", true]], shows_all, func(to: bool) -> void:
		shows_all = to
		picked = "")]
	all.append_array(_web() if shows_all else (_its_ties() if who is Mimic else (_small_ties() if who is Parasite else _ring())))
	return all


func _node(id: String, value: float, back: float, worth: String) -> Dictionary:
	return {who = _game.alife.who_is(id), name = brief(id), line = color_for(value), thick = thick_for(value), ring = color_for(back), worth = worth, on = picked == id,
		picks = func() -> void: picked = "" if picked == id else id}


## Whom they know, and who knows them. The strongest first.
func known_to(id: String) -> Array:
	var ids := {}
	if who is Person and who.mind:
		for one: String in who.mind.opinions.everybody():
			ids[one] = absf(who.mind.opinions.of(one)) + 1.0
		for one: String in who.mind.senses.knows:
			if one != Mind.IT and who.mind.senses.knows[one].place and _game.alife.who_is(one):
				ids.get_or_add(one, 0.0)
	for one: Person in _game.alife.everybody():
		if one != who and one.mind and one.mind.opinions.has_any(id):
			ids[one.id_of()] = maxf(ids.get(one.id_of(), 0.0), absf(one.mind.opinions.of(id)))
	var band: Band = _game.alife.band_of(who) if who is Folk else null
	if band:
		for one in band.members:
			if one != who:
				ids[one.id_of()] = maxf(ids.get(one.id_of(), 0.0), 20.0)
	ids.erase(id)
	var sorted := ids.keys()
	sorted.sort_custom(func(a: String, b: String) -> bool: return ids[a] > ids[b])
	return sorted


func _ring() -> Array:
	var id := Alife.id_of(who)
	var ids := known_to(id)
	if ids.is_empty():
		return [text("Knows nobody yet.", DIM)]
	var all := []
	var nodes := ids.slice(0, AROUND).map(func(one: String) -> Dictionary: return _node(one, opinion(id, one), opinion(one, id), "%+d" % roundi(opinion(id, one))))
	all.append({sort = "circle", middle = {who = who}, all = nodes})
	all.append(text("Line and number: what %s thinks of them. Frame: what they think of %s.%s" % [brief(id), brief(id), " %d more are not shown." % (ids.size() - AROUND) if ids.size() > AROUND else ""], DIM))
	if picked in ids:
		all.append_array(_between(id, picked))
		all.append_array(_between(picked, id))
		all.append({sort = "buttons", all = [["Watch " + brief(picked), false, go_to(picked)]]} if picked != "player" else gap())
	else:
		all.append(text("Click somebody for the reasons."))
	return all


## What one of them thinks of the other and why.
func _between(from: String, of: String) -> Array:
	var one := _game.alife.who_is(from)
	if one is not Person or one.mind == null:
		return []
	var value: float = one.mind.opinions.of(of)
	var all := [head("%s of %s" % [brief(from), brief(of)], "%s %+d" % [_feeling(value), roundi(value)])]
	var reasons: Array = one.mind.opinions.reasons(of)
	for each: Array in reasons.slice(0, 8):
		all.append({sort = "line", time = "%+d" % roundi(each[1]), words = "%s, %s" % [one.mind.opinions.why(each[0]), when(each[0].at)], color = color_for(each[1] * 3.0)})
	if reasons.is_empty():
		all.append(text("No opinion yet", DIM))
	return all


static func _feeling(value: float) -> String:
	return Opinions.word(value).trim_suffix(" you")


## Everybody at once: a line between two is what they think of each other on average.
func _web() -> Array:
	var people: Array = Behavior.everybody(_game).filter(func(one: Object) -> bool: return one is Person and one.mind != null and one is not Convert)
	var ids := people.map(func(one: Person) -> String: return one.id_of())
	ids.append("player")
	var nodes := []
	for id: String in ids:
		var node := _node(id, 0.0, 0.0, "")
		var one := _game.alife.who_is(id)
		node.ring = GROUPS.get(one.faction, DIM) if one is Person else INK
		nodes.append(node)
	var chords := []
	for i in ids.size():
		for k in range(i + 1, ids.size()):
			var there := opinion(ids[i], ids[k])
			var back := opinion(ids[k], ids[i])
			var both: float = there if ids[k] == "player" else (there + back) / 2.0
			if absf(there) < 5.0 and absf(back) < 5.0:
				continue
			var is_far: bool = picked != "" and picked != ids[i] and picked != ids[k]
			chords.append([i, k, Color(color_for(both), 0.12 if is_far else 0.85), thick_for(both)])
	var all := [{sort = "circle", middle = {}, all = nodes, chords = chords}, text("Lines: what two think of each other. Frames: their group. Click somebody to see only their lines.", DIM)]
	if picked in ids:
		all.append(head(called(picked)))
		for id: String in ids:
			if id != picked and (absf(opinion(picked, id)) >= 1.0 or absf(opinion(id, picked)) >= 1.0):
				all.append(row(brief(id), "thinks %+d, gets %+d" % [roundi(opinion(picked, id)), roundi(opinion(id, picked))] if picked != "player" else "thinks %+d of you" % roundi(opinion(id, picked))))
		if picked != "player":
			all.append({sort = "buttons", all = [["Watch " + brief(picked), false, go_to(picked)]]})
	return all


## It has no opinions. Around it stands who knows about it, and whom it knows of.
func _its_ties() -> Array:
	var it: Mimic = who
	var ids := {}
	for id: String in it.knows:
		if it.knows[id].get("place", ""):
			ids[id] = it.knows[id].at
	for one: Person in _game.alife.everybody():
		if one.mind and one.mind.met_it > -900.0:
			ids.get_or_add(one.id_of(), one.mind.met_it)
	if ids.is_empty():
		return [text("It knows of nobody, and nobody has met it yet.", DIM)]
	var sorted := ids.keys()
	sorted.sort_custom(func(a: String, b: String) -> bool: return ids[a] > ids[b])
	var nodes := []
	for id: String in sorted.slice(0, AROUND):
		var node := _node(id, 0.0, 0.0, "")
		var known: bool = it.knows.has(id) and it.knows[id].get("place", "") != ""
		node.line = Color(WARN, 0.9) if known else Color(DIM, 0.3)
		node.thick = 2.0 if known else 1.0
		var one := _game.alife.who_is(id)
		node.ring = BAD if one is Person and one.mind and one.mind.met_it > -900.0 else DIM
		nodes.append(node)
	var all := [{sort = "circle", middle = {who = who}, all = nodes}, text("Orange line: it knows of them. Red frame: they have met it.", DIM)]
	if picked in sorted:
		all.append(head(called(picked)))
		if it.knows.has(picked):
			all.append(row("It thinks", "%s, %s" % [Behavior._place(_game, it.knows[picked].place), Behavior._ago(_game, it.knows[picked].at)]))
			all.append(row("Really", truth(picked, it.knows[picked].place, it.knows[picked].x)))
		var one := _game.alife.who_is(picked)
		if one is Person and one.mind:
			all.append(row("Met it", when(one.mind.met_it) if one.mind.met_it > -900.0 else "Never"))
			all.append(row("Understands", "%d%% of what there is to know" % (one.mind.insight() * 100.0)))
	return all


## Around a parasite stands whom it knows of, and whom they have on their hook or wrapped up.
func _small_ties() -> Array:
	var one: Parasite = who
	var them := _game.parasites
	var ids := them.struggles.filter(func(it: HeadStruggle) -> bool: return it.has_it()).map(func(it: HeadStruggle) -> String: return Alife.id_of(it.who))
	for cocoon in them.cocoons:
		if not Alife.id_of(cocoon.who) in ids:
			ids.append(Alife.id_of(cocoon.who))
	for id: String in one.senses.knows:
		if one.senses.last_known(id) and not id in ids:
			ids.append(id)
	if ids.is_empty():
		return [text("It knows of nobody, and nobody is in a cocoon.", DIM)]
	var nodes := []
	for id: String in ids.slice(0, AROUND):
		var node := _node(id, 0.0, 0.0, "")
		var known := not one.senses.last_known(id).is_empty()
		node.line = Color(WARN, 0.9) if known else Color(DIM, 0.3)
		node.thick = 2.0 if known else 1.0
		node.ring = BAD if them.struggle_of(_game.alife.who_is(id)) or them.is_wrapped(_game.alife.who_is(id)) else DIM
		nodes.append(node)
	var all := [{sort = "circle", middle = {who = who}, all = nodes}, text("Orange line: it knows of them. Red frame: it is on their head, or they are in a cocoon.", DIM)]
	if picked in ids:
		all.append(head(called(picked)))
		if picked != "player":
			all.append({sort = "buttons", all = [["Watch " + brief(picked), false, go_to(picked)]]})
	return all


# --- curves -----------------------------------------------------------------------------------------------------------------------------------

func _range() -> Dictionary:
	return choice(HOURS.map(func(one: Array) -> Array: return [one[1], one[0]]), hours, func(to: float) -> void: hours = to)


func chart(of: String, what: String, name: String, color: Color, unit := "%") -> Dictionary:
	var times := _game.records.times
	var bytes: PackedByteArray = _game.records.curves.get(of, {}).get(what, PackedByteArray())
	var values := []
	var most := 1.0
	var from := maxf(times[0] if times else 0.0, times[-1] - hours if hours and times else -INF)
	for i in bytes.size():
		var value: float = NAN if bytes[i] == Records.NONE else (bytes[i] / Records.WHOLE if unit == "%" else float(bytes[i]))
		values.append(value)
		if unit != "%" and not is_nan(value) and times[i] >= from:
			most = maxf(most, value)
	return {sort = "chart", name = name, color = color, times = times.slice(0, values.size()), values = values, from = from, to = times[-1] if times else 1.0, most = most, unit = unit}


## Two beside each other.
func _in_pairs(charts: Array) -> Array:
	var all := []
	for i in range(0, charts.size(), 2):
		all.append({sort = "charts", all = charts.slice(i, i + 2)})
	return all


func graphs() -> Array:
	var id := Alife.id_of(who)
	var curves: Dictionary = _game.records.curves.get(id, {})
	var all := [_range()]
	if curves.is_empty() or _game.records.times.size() < 2:
		all.append(text("The first points come after a few minutes of game time.", DIM))
		return all
	var from := _range_from()
	all.append(head(Behavior.name_of(who), "from %s to %s" % [when(from), when(_game.records.times[-1])]))
	all.append_array(_in_pairs(LEVELS.keys().filter(func(what: String) -> bool: return curves.has(what)).map(func(what: String) -> Dictionary: return chart(id, what, LEVELS[what][0], LEVELS[what][1]))))
	all.append(head("Change", "in that time"))
	for what: String in LEVELS:
		if curves.has(what):
			var one := chart(id, what, "", INK)
			var seen := range(one.values.size()).filter(func(i: int) -> bool: return one.times[i] >= from and not is_nan(one.values[i]))
			if seen.size() > 1:
				var lows: Array = seen.map(func(i: int) -> float: return one.values[i])
				all.append(row(LEVELS[what][0], "%+d%%, lowest %d%%, highest %d%%" % [roundi((lows[-1] - lows[0]) * 100.0), roundi(lows.min() * 100.0), roundi(lows.max() * 100.0)]))
	all.append_array(_totals(id))
	return all


func _range_from() -> float:
	var times := _game.records.times
	return maxf(times[0], times[-1] - hours if hours else -INF)


## What can be counted about one of them.
func _totals(id: String) -> Array:
	var said := 0
	var got := 0
	for one in _game.records.said:
		said += int(one.who == id)
		got += int(id in one.to)
	var killed := _game.event_log.entries.filter(func(one: Dictionary) -> bool: return one.kind == "death" and one.by == EventLog.called(who))
	var all := [head("Counted"), row("Lines", "%d said, %d said to them" % [said, got]), row("Has killed", "%d: %s" % [killed.size(), ", ".join(killed.map(func(one: Dictionary) -> String: return one.who))] if killed else "Nobody")]
	if who is Person and who.mind:
		all.append(row("Places", "%d seen" % who.mind.been.size()))
	return all


# --- the whole building --------------------------------------------------------------------------------------------------------------------------

func house() -> Array:
	var all := [_range()]
	var records := _game.records
	var people := Behavior.everybody(_game)
	if records.times.size() > 1:
		all.append(head("Alive", "%d now" % people.filter(func(one: Object) -> bool: return one is Person).size()))
		var house_of: Dictionary = records.curves.get(Records.HOUSE, {})
		var groups := Records.GROUPS.keys().filter(func(group: String) -> bool: return house_of.has(group) and Array(house_of[group]).any(func(value: int) -> bool: return value > 0 and value != Records.NONE))
		all.append_array(_in_pairs(groups.map(func(group: String) -> Dictionary: return chart(Records.HOUSE, group, Records.GROUPS[group], GROUPS[group], ""))))
		var needs := ["food", "rest", "sanity", "health"].filter(func(what: String) -> bool: return house_of.has(what))
		if needs:
			all.append(head("Residents on average"))
			all.append_array(_in_pairs(needs.map(func(what: String) -> Dictionary: return chart(Records.HOUSE, what, LEVELS[what][0], LEVELS[what][1]))))
	var log_of := _game.event_log
	var total: int = log_of.deaths.values().reduce(func(sum: int, by: int) -> int: return sum + by, 0)
	all.append(head("Deaths by cause", "%d in all" % total))
	var causes := log_of.deaths.keys()
	causes.sort_custom(func(a: String, b: String) -> bool: return log_of.deaths[a] > log_of.deaths[b])
	if causes:
		all.append({sort = "bars", rows = causes.map(func(cause: String) -> Array: return [EventLog.word_for(cause), log_of.deaths[cause], str(log_of.deaths[cause]), BAD])})
		all.append_array(_deaths_by("group", "Deaths by group"))
	else:
		all.append(text("Nobody has died yet", DIM))
	all.append(head("Killed by the Mimic, day by day"))
	var days := {}
	for one in log_of.entries:
		if one.kind == "death" and one.cause == "mimic":
			var day := floori(one.at / 24.0)
			days[day] = days.get(day, 0) + 1
	if days:
		all.append({sort = "bars", rows = range(maxi(1, _game.clock.day - 9), _game.clock.day + 1).map(func(day: int) -> Array: return ["Day %d" % day, days.get(day, 0), str(days.get(day, 0)), WARN])})
	else:
		all.append(text("Nobody so far", DIM))
	all.append(head("Fights", "won, lost, even"))
	for side: String in log_of.fights:
		var sums: Dictionary = log_of.fights[side]
		all.append({sort = "bar", label = side, value = sums.won / float(maxi(1, sums.won + sums.lost + sums.even)), words = "%d, %d, %d" % [sums.won, sums.lost, sums.even], color = GOOD})
	if log_of.fights.is_empty():
		all.append(text("None are over yet", DIM))
	all.append(head("Everybody", "health, food, sanity"))
	for one: Object in people:
		all.append(_who_row(one))
	return all


func _deaths_by(key: String, title: String) -> Array:
	var sums := {}
	for one in _game.event_log.entries:
		if one.kind == "death":
			var group: String = one[key] if one[key] else "you"
			sums[group] = sums.get(group, 0) + 1
	var groups := sums.keys()
	groups.sort_custom(func(a: String, b: String) -> bool: return sums[a] > sums[b])
	return [head(title), {sort = "bars", rows = groups.map(func(group: String) -> Array: return [Behavior._first(group), sums[group], str(sums[group]), DIM])}]


func _who_row(one: Object) -> Dictionary:
	var levels := _game.records.levels_of(one)
	var id := Alife.id_of(one)
	var pages: Array = _game.records.diary.get(id, [])
	return {sort = "who", who = one, name = Behavior.name_of(one), right = place(one.place), words = pages[-1].doing if pages else "", go = go_to(id),
		levels = ["health", "food", "sanity"].filter(func(what: String) -> bool: return levels.has(what)).map(func(what: String) -> Array: return [levels[what], LEVELS[what][1]]) if one is Soldier else []}
