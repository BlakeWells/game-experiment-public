class_name Bystanders
extends RefCounted
## Whoever is around while the survivor takes a shower has something to say about it (`game.alife.bystanders`). It is a joke and
## nothing more: nobody thinks better or worse of the survivor for it. Everybody says one thing for each shower at most, and
## one of them says another when the survivor stands before them afterwards, still dripping. Nobody jokes in danger, or right
## after somebody close to them died. Words are in ShowerTalk.

## How near they have to be, and seconds after the water starts and between two of them.
const NEAR := 420.0
const STARTS := 2.6
const GAP := 3.2
## So many speak up while it runs or right after it.
const MOST := 2
## Hours that the survivor drips, and seconds of peace before somebody mentions it.
const DRIPS := 0.2
const PEACE := 9.0
const PATIENCE := 15.0
const BESIDE := 200.0
const NOT_AGAIN := 14
## What converts do while they still pass for people and have time for a word.
const AT_EASE := [Convert.Does.ROAMS, Convert.Does.STAYS, Convert.Does.WAITS, Convert.Does.FOLLOWS, Convert.Does.GOES_ALONG]

var _is_on := false
var _is_bath := false
var _wait := 0.0
var _until := -INF
## Seconds that somebody has left to finish what they are saying to another one.
var _waits_for := 0.0
## Who has said something about this one, by id.
var _spoke := {}
var _left := 0
var _drips_until := -INF
var _said: Array[String] = []
var _game: Game


func _init(game: Game) -> void:
	_game = game


## The water runs.
func begins(is_bath: bool) -> void:
	_is_on = true
	_is_bath = is_bath
	_wait = STARTS
	_left = MOST
	_spoke.clear()
	_drips_until = -INF


## And stops. Whoever could not be heard over it says it now.
func ends() -> void:
	_is_on = false
	_wait = 0.8 if _left > 0 else PEACE
	_until = _now() + DRIPS
	_waits_for = PATIENCE


## The survivor comes out of it washed and wet.
func drips() -> void:
	_until = _now() + DRIPS
	_drips_until = _until


func _now() -> float:
	return _game.traces.now()


func run(delta: float) -> void:
	if not _is_on and _now() > _until:
		return
	_wait -= delta
	_waits_for -= 0.0 if _is_on else delta
	if _wait > 0.0 or _game.is_seized() or Conversation.current(_game):
		return
	_wait = 0.5
	if _left > 0:
		var one := _next(NEAR, true)
		if one:
			_spoke[one.id_of()] = true
			_left -= 1
			_says(one, words_of(one, false))
			_wait = GAP if _is_on or _left > 0 else PEACE
			return
	if _is_on:
		return
	if _left > 0 and _waits_for > 0.0 and _spoke.is_empty(): # they may be in the middle of something else
		return
	if _left > 0: # nobody was there for the shower itself
		_left = 0
		_wait = PEACE if _spoke else 1.0
		return
	if _now() < _drips_until:
		var one := _next(BESIDE, false)
		if one:
			_drips_until = -INF
			_says(one, words_of(one, true))


## Who is nearest of those who can say something and be understood. For the shower only whoever has not said anything yet.
func _next(far: float, for_wash: bool) -> Person:
	var best: Person
	for one: Person in _game.alife.everybody() + _game.converts.alive():
		if (not for_wash or not _spoke.has(one.id_of())) and absf(_off(one)) < minf(far, absf(_off(best)) if best else INF) and could_say(one) and (for_wash or _sees(one)) \
				and _lines(one, not for_wash).any(_arrives.bind(one)):
			best = one
	return best


func _off(one: Person) -> float:
	return one.x - _game.survivor.world_x


## They are here and have a mind for jokes.
func could_say(one: Person) -> bool:
	if not one.is_out() or one.place != _game.shown_place() or one.is_talking() or _game.speech.is_in_exchange(one):
		return false
	if one is Convert:
		return one.does in AT_EASE and not one.is_exposed()
	var man := one as Soldier
	if man == null or man.mind == null or not man.is_awake() or man.is_in_fight() or man.mind.sure_of(Mind.IT) > Thoughts.HUSH or _game.alife.is_hostile(man, _game.survivor):
		return false
	if _game.alife.stops.holds(man) or _game.medics.uses(man) or _game.medics.is_needed(man) or man.does in [Soldier.Does.AIMS, Soldier.Does.SHOOTS, Soldier.Does.HELD, Soldier.Does.FLINCHES]:
		return false
	var band := _game.alife.band_of(man) if man is Folk else null
	return (band == null or not band.wants in [Band.Wants.HIDE, Band.Wants.HUNT, Band.Wants.LOOK]) and (man.mind.madness != "" or not _grieves(man)) # it does not keep anybody from their work


func _grieves(one: Soldier) -> bool:
	return one.mind.losses.any(func(loss: Dictionary) -> bool: return loss.close == "close" and _now() - loss.at < Thoughts.FRESH)


## Whether they have the survivor before their eyes, and not only the sound of water.
func _sees(one: Person) -> bool:
	return one is Convert or _game.alife.clear_to(one, _game.survivor) > 0.0


func words_of(one: Person, drips: bool) -> String:
	var from := _lines(one, drips)
	var clear := from.filter(_arrives.bind(one))
	from = clear if clear else from
	var fresh := from.filter(func(line: String) -> bool: return not line in _said)
	var line: String = (fresh if fresh else from.filter(func(each: String) -> bool: return each != _said[-1] or from.size() == 1)).pick_random()
	_said.erase(line)
	_said.append(line)
	if _said.size() > NOT_AGAIN:
		_said.pop_front()
	return line


func _lines(one: Person, drips: bool) -> Array:
	return _list_of(one, drips).map(func(line: String) -> String: return line.format({wash = "bath" if _is_bath else "shower", washing = "taking a bath" if _is_bath else "showering"}))


## Whether every word of it gets through the water to the survivor. They say some lines lower than others.
func _arrives(line: String, one: Person) -> bool:
	return _game.speech.reaches(one.place, one.x, Voice.REACH[Voice.kind(line, one, Speech.TALK)])[0] >= Speech.UNDERSTOOD


func _list_of(one: Person, drips: bool) -> Array:
	if one is Convert:
		return ShowerTalk.DRIPS_CONVERTS if drips else ShowerTalk.CONVERTS
	var man := one as Soldier
	if man.mind.madness:
		return ShowerTalk.DRIPS_INSANE if drips else ShowerTalk.INSANE
	if not drips and not _sees(man):
		return ShowerTalk.HEARS
	if man is Officer:
		if _game.alife.holding.is_colleague():
			return PoliceTalk.by_rank(man, ShowerTalk.DRIPS_DETECTIVE, ShowerTalk.DRIPS_LIEUTENANT) if drips else PoliceTalk.by_rank(man, ShowerTalk.DETECTIVE, ShowerTalk.LIEUTENANT)
		return ShowerTalk.DRIPS_POLICE if drips else ShowerTalk.POLICE
	if man is not Folk:
		return ShowerTalk.DRIPS_MILITARY if drips else ShowerTalk.MILITARY
	var likes := man.mind.opinions.of("player")
	if likes <= Opinions.DISLIKES:
		return ShowerTalk.DRIPS_FOES if drips else ShowerTalk.FOES
	if drips:
		return ShowerTalk.DRIPS
	if man is Civilian and man.living() and man.living().home_path() == man.place:
		return ShowerTalk.OWNERS
	return ShowerTalk.FRIENDS if likes >= Opinions.LIKES else ShowerTalk.NEIGHBORS


func _says(one: Person, words: String) -> void:
	if one is Soldier and one.does == Soldier.Does.STANDS and one.mind.madness == "":
		one.look_at_survivor()
	_game.speech.say(words, one)
