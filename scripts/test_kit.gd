class_name TestKit
extends RefCounted
## The only kit for blood tests that the soldiers have (`game.squad.test_kit`). Rynn carries it. After he has drawn blood the
## box stands on the table of the nearest checkpoint until it is done, for the survivor as well as for residents, one sample at a
## time (see TestLine), and then he takes it along again. When he dies with it, it lies with his body: somebody has to bring it to one of the others then.

enum At {
	WITH, ## In the bag of `holder`.
	TABLE, ## On the table of the checkpoint on `number`.
	LOOSE, ## An item like any other, with his body or wherever somebody took it.
}

const ITEM := "blood_kit"
const NEAR := 700.0
## Seconds that he works at the table to set it up or to pack it.
const PUTS := 4.0

var at := At.WITH
var holder := "james"
var number := 0
## Whose body it was left with: {called, place}.
var lost := {}
var _game: Game
var _squad: Squad


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad


func _alive(look: String) -> Soldier:
	if look == "pilot":
		return _squad.pilot if _squad.pilot.does != Soldier.Does.DEAD else null
	return _squad.called(look)


## Who does the test: whoever has the kit, or the medic, the one who watched him, and at last the pilot.
func tester() -> Soldier:
	if at == At.WITH and _alive(holder):
		return _alive(holder)
	for look: String in ["james", "conner"]:
		if _alive(look):
			return _alive(look)
	return _squad.pilot


## He can use it right where he is.
func is_with(man: Soldier) -> bool:
	match at:
		At.WITH: return man.look == holder
		At.TABLE: return man.place == Checkpoint.of(number)[0] and absf(man.x - Checkpoint.table_x(number)) < NEAR
	return false


## Blood of somebody is in the box, or nobody has looked yet at what it says.
func is_busy() -> bool:
	return hours_left() >= 0.0


## Until the sample in it is done. Below zero there is none.
func hours_left() -> float:
	return maxf(_squad.screening.left() if _squad.screening.stage == Screening.Stage.WAITS else -1.0, _squad.rescue.blood_done_in())


## It cannot take the next one yet.
func is_running() -> bool:
	return hours_left() > 0.0


func is_on_table(which: int) -> bool:
	return at == At.TABLE and number == which


func is_lost() -> bool:
	return at == At.LOOSE


## The floor where it stands and works, or 0. They rest beside it.
func keeps_them_on() -> int:
	return number if at == At.TABLE else 0


# --- every frame -------------------------------------------------------------------------------------------------------

## In his free time: onto the table with it, or back into the bag. True while he is at it.
func tends(man: Soldier, delta: float) -> bool:
	if at == At.LOOSE or man != tester() or man == _squad.pilot:
		return false
	var here := Checkpoint.floor_at(man.place)
	if here == 0 or not Checkpoint.is_there(_game, here) or at == At.WITH and not is_busy() or at == At.TABLE and (is_busy() or here != number):
		return false
	var spot := Checkpoint.table_x(here)
	if absf(man.x - spot) > 2.0:
		if man.does == Soldier.Does.TESTS and man._for < PUTS: # he labels the tube first
			return true
		man.walk_to(spot, Soldier.WALKS, delta)
		return true
	if man.does != Soldier.Does.TESTS or man._for < PUTS:
		man.start(Soldier.Does.TESTS)
		man.facing = 1.0
		return true
	man.start(Soldier.Does.STANDS)
	if at == At.WITH:
		at = At.TABLE
		number = here
	else:
		at = At.WITH
		holder = man.look
		number = 0
	return false


## They pack up everything, or hours went by. A box that still works stays where it is.
func comes_along() -> void:
	if at == At.TABLE and not is_busy() and _squad.men:
		at = At.WITH
		holder = tester().look
		number = 0


## Hours went by at once.
func skip() -> void:
	comes_along()
	if at == At.WITH and is_busy() and _game.building.camp and _alive(holder) and holder != "pilot":
		at = At.TABLE
		number = _squad.rests_on()


# --- lost and found ----------------------------------------------------------------------------------------------------

func _lose(where: Dictionary) -> void:
	at = At.LOOSE
	number = 0
	lost = where
	_squad.screening.loses_sample()
	_squad.rescue.loses_samples()


## He is dead. True when it lies with him now.
func died(man: Soldier) -> bool:
	if at != At.WITH or holder != man.look:
		return false
	_lose({called = man.surname(), place = man.place})
	return true


## With nobody left to look after it.
func can_be_taken(which: int) -> bool:
	return is_on_table(which) and _squad.men.is_empty()


func take_from_table() -> void:
	var one := [Item.new(ITEM)]
	if not _game.inventory.take(one, 0):
		Stash.drop(_game.level, one[0], _game.survivor.world_x)
	_lose({called = "", place = _game.level.scene_file_path})


func give_to(man: Soldier) -> void:
	_game.inventory.use_up(ITEM)
	at = At.WITH
	holder = man.look
	lost = {}


## Fresh from the ship. Without the medic nobody has a new one.
func start_over() -> void:
	if _squad.called("james"):
		at = At.WITH
		holder = "james"
		number = 0
		lost = {}


## For whoever asks for a test that nobody can do.
func where_it_is() -> String:
	if lost.get("called", "") == "":
		return "We lost our only test kit. Bring it to me, and I can test you."
	var place: String = lost.place
	var level := _game.building.floor_of(place)
	return "%s had our only test kit on him. He died %s. Find his body, bring me the kit, and I can test you." % ["Doc" if lost.called == "Rynn" else lost.called, "on the roof" if place == Squad.ROOF else "on floor %d" % level]


## For the display for testing.
func words() -> String:
	match at:
		At.WITH: return "with " + holder
		At.TABLE: return "on the table on %d" % number
	return "lost"


func to_save() -> Dictionary:
	return {at = at, holder = holder, number = number, lost = lost.duplicate()}


func from_save(kept: Dictionary) -> void:
	at = kept.get("at", At.WITH) as At
	holder = kept.get("holder", tester().look) # an old game: whoever did it then
	number = kept.get("number", 0)
	lost = kept.get("lost", {}).duplicate()
