class_name Ransom
extends RefCounted
## The two robbers take a daughter of the Vances along to their flat and want food and water from her father for her. Nobody
## hurts her: she waits in their flat, see Runaway.is_led_away. She is free when he pays, when his men, the police or I get her
## out of there, when nobody is left to hold her, or after two days for nothing. DeedsOfRansom is what everybody does about it.

## Hours after which they let her go for nothing, and until they ask her father again.
const KEEPS := 48.0
const ASKS_EVERY := 5.0
const PRICE := {"food": 3, "water": 2}
## How often he pays when he has it. With both of his men there he rather sends them.
const PAYS := 0.75
const PAYS_WITH_MEN := 0.5
## Hours until whoever brings it has to be there, or they ask again.
const LATEST := 8.0
## So far from the end of the stairs it may lie.
const WITHIN := 80.0

## {girl, room, since}, and once her father has said yes {agreed, lies}: since when, and whether it lies on the landing. {} when they
## hold nobody.
var held := {}
var _game: Game


func _init(game: Game) -> void:
	_game = game


func girl() -> Runaway:
	return _game.alife.person(held.girl) as Runaway if held else null


func begins(whom: Runaway, by: Outlaw) -> void:
	held = {girl = whom.who(), room = by.living().band.home, since = _game.traces.now()}
	whom.is_led_away(by, held.room)


func run() -> void:
	if held.is_empty():
		return
	var whom := girl()
	if whom == null or not whom.is_out() or whom.run_of().stage != "held":
		held = {}
	elif _game.traces.now() - held.since > KEEPS:
		ends("they let her go", OutlawTalk.LETS_HER_GO)
	elif held.has("agreed") and _game.traces.now() - held.agreed > LATEST:
		_forgets_deal()


func ends(why: String, says := []) -> void:
	var whom := girl()
	var by := whom.holder() if whom else null
	if by and says and by.place == whom.place and by.is_awake():
		by.say(says.pick_random(), "", 0.0)
	held = {}
	if whom:
		whom.goes_free(why)


## Her father has heard it, over the intercom or through his door. Whether he pays.
func is_asked(father: VanceMan) -> bool:
	var living := father.living()
	var has_it: bool = living.stored(Civilian.FOOD) >= PRICE.food and living.stored(["water"]) >= PRICE.water
	if has_it and randf() < (PAYS_WITH_MEN if _game.alife.family.guards().size() > 1 else PAYS):
		held.agreed = _game.traces.now()
		return true
	_game.alife.family.is_told_held(held.girl, held.room)
	return false


## Nothing lies there: somebody else has it, or nobody came.
func _forgets_deal() -> void:
	held.erase("agreed")
	held.erase("lies")


func is_cheated() -> void:
	_forgets_deal()


## The stairs of their own floor, as [place, x].
func landing() -> Array:
	return EscapeWay.landing(_game.building.floor_of(Building.place(held.room)))


## Whether that is what her father pays: neither those who bring it nor those who wait for it take it like any food on a floor.
func is_it(life: Living, place: String, thing: Node2D) -> bool:
	if not held.has("lies") or not life.band.leader() is Outlaw and not life.band.leader() is VanceMan:
		return false
	var at := landing()
	return place == at[0] and absf(thing.position.x - at[1]) < WITHIN


func to_save() -> Dictionary:
	return held.duplicate(true)


func from_save(kept: Dictionary) -> void:
	held = kept.duplicate(true)
