class_name GroupViews
extends RefCounted
## All groups for the panels, factions too: who is in them, what they want, and how far they are. It only reads, and nobody in
## the game may read any of it. Residents make their groups themselves, see Groups. What a faction is after comes from what it
## is doing right now: a new one needs a line in `all` and a method that tells its goal.
##
## A view is {id, name, side, goal, brief, why, progress, people, homes, history, group}. `progress` is -1 where nothing can be counted,
## and `why` says what the goal hangs on now.

const ALONE := "alone"
const WITH_ME := "with_me"
## The goals of factions, for where there is little room.
const BRIEF := {"Hold out at the checkpoint": "Hold out", "Get out with the soldiers": "Get out", "Hold the base until help is here": "Hold the base", "Reach somebody over the radio": "Call for help", "Repair the radio and call for help": "Repair the radio",
	"Find a signal flare to call for help": "Find a flare", "Get everybody out of here alive": "Get out alive", "Find survivors, test them and fly them out": "Fly people out", "Turn people into its own": "Turn people", "Kill whoever is left": "Kill everybody",
	"Bring the daughters home": "Find the daughters", "Keep the family safe in 2202": "Keep them safe", "Live well off what others carry": "Rob people", "Stay alive together with you": "Stay alive"}
const NO_GOAL := "Everybody for themselves"

var _game: Game
var _kept: Array = []
var _at := -INF
var _of := []
const EVERY := 0.5


func _init(game: Game) -> void:
	_game = game


## Kept for a moment, since the panels ask for it on every frame.
func all() -> Array:
	var people := Behavior.everybody(_game)
	var now := Time.get_ticks_msec() / 1000.0
	if now - _at < EVERY and people == _of:
		return _kept
	_at = now
	_of = people
	_kept = _all_of(people)
	return _kept


func of(who: Object) -> Dictionary:
	for view: Dictionary in all():
		if who in view.people:
			return view
	return {}


func _all_of(people: Array) -> Array:
	var by := {} # id: people
	for one: Object in people:
		by.get_or_add(_id_for(one), []).append(one)
	var views := []
	for id: String in ["police", "military", "mimics", "vances", Living.ROBBERS, WITH_ME]:
		if by.has(id):
			views.append(call("_" + id, by[id]))
	for group in _game.alife.groups.all:
		if by.has(group.id):
			views.append(_of_residents(group, by[group.id]))
	for id: String in by: # a map may bring factions of its own
		if id != ALONE and not views.any(func(view: Dictionary) -> bool: return view.id == id):
			views.append(_view(id, by[id], _game.factions.of(id).wants if _game.factions.of(id) else ""))
	if by.has(ALONE):
		views.append(_view(ALONE, by[ALONE], NO_GOAL))
	return views


## Who is in which: whoever lives with the police works for what the police want.
func _id_for(one: Object) -> String:
	if one is Mimic or one is Convert:
		return "mimics"
	if one is not Folk:
		return "military"
	if _game.alife.partners.has(one):
		return WITH_ME
	var band := _game.alife.band_of(one)
	if one is Officer or band and band.living and band.living.is_shared():
		return "police"
	if VanceFamily.is_one(one.data):
		return "vances"
	if band and band.living and band.living.lives_with_player():
		return WITH_ME
	if one.faction != "survivors":
		return one.faction
	var group := _game.alife.groups.of(band)
	return group.id if group else ALONE


func _view(id: String, people: Array, goal: String, why := "", progress := -1.0) -> Dictionary:
	var side := _game.factions.of(id)
	var named: String = {ALONE: "On their own", WITH_ME: "With you", "mimics": "The Mimic", "vances": "The Vances"}.get(id, side.short if side else id.capitalize())
	return {id = id, name = named, side = id if side else "survivors", goal = goal, brief = BRIEF.get(goal, goal), why = why, progress = progress, people = people, homes = _homes(people), history = [], group = null}


func _homes(people: Array) -> Array:
	var homes := []
	for one: Object in people:
		var band := _game.alife.band_of(one) if one is Folk else null
		if band and band.home and not band.home in homes:
			homes.append(band.home)
	return homes


func _of_residents(group: Groups.Group, people: Array) -> Dictionary:
	var words: String = Groups.GOALS[group.goal].words if group.goal else "Talking about what to do next"
	return _view(group.id, people, words, _why(group), _game.alife.groups.progress(group) if group.goal else -1.0).merged({name = group.called, brief = Groups.GOALS[group.goal].brief if group.goal else "No goal yet", history = group.history, group = group}, true)


func _why(group: Groups.Group) -> String:
	var bands := _game.alife.groups.bands_of(group)
	match group.goal:
		"stock":
			var meals: int = bands.reduce(func(sum: int, band: Band) -> int: return sum + band.living.meals(), 0)
			return "%d meals for %d people, they want %d for each" % [meals, _game.alife.groups.people_of(group).size(), _game.alife.groups._meals_for(group)]
		"wait": return "They have what they need for now"
		"hold": return "A door that holds, light, and a meal for everybody"
		"power": return "Look at the generator, find a plug, get it to run"
		"down", "up": return "%d floors to go" % group.steps.get("left", 0) if group.steps.has("left") else "They pack first"
		"flare": return "Room after room, until they have one"
		"seeks": return "Nobody has told them of a way yet"
	return ""


# --- the factions -------------------------------------------------------------------------------------------------------------------------

func _police(people: Array) -> Dictionary:
	var radio := _game.alife.police_radio
	if not people.any(func(one: Object) -> bool: return one is Officer):
		return _view("police", people, "Hold out at the checkpoint", "None of the officers are left")
	if _game.alife.ascent.has_joined:
		return _view("police", people, "Get out with the soldiers", "The soldiers are with them", 0.9)
	if radio.is_on_its_way() or _game.flight.is_called():
		return _view("police", people, "Hold the base until help is here", "A team is on its way", 0.8)
	match radio.stage:
		PoliceRadio.Stage.WORKS: return _view("police", people, "Reach somebody over the radio", "It works again", 0.7)
		PoliceRadio.Stage.FITTED: return _view("police", people, "Repair the radio and call for help", "The part is in, %d hours of work left" % radio.hours_left(), 0.4 + 0.3 * clampf(radio.worked / PoliceRadio.TAKES, 0.0, 1.0))
	if radio.carrier:
		return _view("police", people, "Repair the radio and call for help", "One of them has the part", 0.4)
	if radio.is_gone:
		return _view("police", people, "Find a signal flare to call for help", "The part for their radio is gone")
	return _view("police", people, "Repair the radio and call for help", "The part lies on floor 23, and they hold floor 20 meanwhile", 0.3 * clampf(radio.pried / maxf(radio.pries_for, 0.01), 0.0, 1.0))


func _military(people: Array) -> Dictionary:
	var squad := _game.squad
	if squad.task in [Squad.Task.CONTACT, Squad.Task.FALL_BACK, Squad.Task.BOARD, Squad.Task.HOLD]:
		return _view("military", people, "Get everybody out of here alive", "They have met something")
	return _view("military", people, "Find survivors, test them and fly them out", "Nobody flies without a clean blood test")


func _mimics(people: Array) -> Dictionary:
	var made := people.filter(func(one: Object) -> bool: return one is Convert and not one is TurnedDaughter).size()
	if made < Converts.MOST:
		return _view("mimics", people, "Turn people into its own", "%d of %d converts" % [made, Converts.MOST], float(made) / Converts.MOST)
	var left := _game.alife.alive().filter(func(one: Folk) -> bool: return one is Civilian).size()
	return _view("mimics", people, "Kill whoever is left", "%d people are left" % left, 1.0 - float(left) / maxi(1, _game.alife.people.size()))


func _vances(people: Array) -> Dictionary:
	var missing := _game.alife.family.missing().size()
	if missing > 0:
		return _view("vances", people, "Bring the daughters home", "%d of %d are missing" % [missing, VanceFamily.DAUGHTERS.size()], 1.0 - float(missing) / VanceFamily.DAUGHTERS.size())
	return _view("vances", people, "Keep the family safe in 2202", "Lights on, guards at the door")


func _bandits(people: Array) -> Dictionary:
	return _view(Living.ROBBERS, people, "Live well off what others carry", "And never sit in a cell again")


func _with_me(people: Array) -> Dictionary:
	return _view(WITH_ME, people, "Stay alive together with you", "They do what you ask of them")
