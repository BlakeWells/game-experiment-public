class_name Searched
extends RefCounted
## Which flats somebody knows to be searched to the end (`mind.searched`): those they went through themselves, and those that
## they heard somebody name. Nobody searches such a flat again. It is passed on only in words, so whoever is near enough to
## make them out learns it too, whoever they were meant for. See Overhearing.places.

## So many flats in one breath, and none further away than so many floors.
const TELLS := 3
const NEAR := 2
## Every line that says so has these words in it, and the numbers of the flats.
const SIGN := "been through "
const LINES := [
	"I've been through %s. Nothing left.",
	"Don't bother with %s. I've been through it all.",
	"I've already been through %s. It's all gone.",
]
const HEARS := ["Saves me the trouble.", "Good to know. I'll look elsewhere.", "All right. Not there, then."]
const HEARS_IN_UNIFORM := ["Copy. We'll skip those.", "Understood."]

## By place: {at, by}. `by` is empty when they were in there themselves.
var all := {}

var _game: Game
var _who: Person


func _init(game: Game, who: Person) -> void:
	_game = game
	_who = who


func knows(path: String) -> bool:
	return all.has(path)


## They have been through all of it.
func did(path: String) -> void:
	all[path] = {at = _game.traces.now(), by = ""}


func hears(path: String, by: String) -> void:
	if not all.has(path):
		all[path] = {at = _game.traces.now(), by = by}


## Those they were in themselves, the oldest first.
func own() -> Array:
	return all.keys().filter(func(path: String) -> bool: return all[path].by == "")


## What is worth telling somebody else here: near, and new to them as far as one can see. The latest comes first.
func new_to(other: Person) -> Array:
	var here := _game.building.floor_of(_who.place)
	var news := all.keys().filter(func(path: String) -> bool:
		return not other.mind.searched.knows(path) and absi(_game.building.floor_of(path) - here) <= NEAR and number(path) != "" and not _lives_there(path))
	news.sort_custom(func(a: String, b: String) -> bool: return all[a].at > all[b].at)
	return news.slice(0, TELLS)


## Nobody gives away their own door.
func _lives_there(path: String) -> bool:
	var band: Band = _game.alife.band_of(_who) if _who is Folk else null
	return band != null and band.home != "" and Building.home_of(Building.short(path)) == band.home


## What is written on the door, or "" for what has no number.
static func number(path: String) -> String:
	var words: String = Building.ROOMS.get(Building.short(path), [""])[0]
	return words if words.is_valid_int() else ""


## Said to `other`: [[who, line], ...] for Speech.exchange, or nothing.
func lines_for(other: Person) -> Array:
	var news := new_to(other)
	if news.is_empty():
		return []
	var answers: Array = HEARS if other is Civilian else HEARS_IN_UNIFORM
	return [[_who, (LINES.pick_random() as String) % named(news)], [other, answers.pick_random()]]


static func named(places: Array) -> String:
	var numbers := places.map(number)
	return numbers[0] if numbers.size() == 1 else "%s and %s" % [", ".join(numbers.slice(0, -1)), numbers[-1]]


## The flats that such a line names.
static func named_in(line: String) -> Array:
	if not SIGN in line:
		return []
	return Building.ROOMS.keys().map(Building.place).filter(func(path: String) -> bool: return number(path) != "" and number(path) in line)


func to_save() -> Dictionary:
	return all.duplicate(true)


func from_save(kept: Dictionary) -> void:
	all = kept.duplicate(true)
