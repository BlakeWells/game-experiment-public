class_name Detention
extends RefCounted
## What the soldiers do with a survivor who has no ID. Without one nobody flies, and they have no time for somebody whom
## they cannot place. The one who asked keeps his gun on them, they have to stand still, and he puts handcuffs on them.
## Then a drop of their blood goes on a quick strip. The medic does that if he is there, else whoever has them. It finds
## somebody who is infected in seconds. For the helicopter it takes the box and an hour, see Screening.
##
## Infected means that they shoot. Clean means that the cuffs come off, and an order: home, and stay there. They let the
## survivor go there. Once they have seen them go in, or when there was more than enough time for it, whoever they see
## outside again is shot. They only know what one of them has seen.
##
## An ID ends all of it, also held up to the peephole after that.
##
## The Criminal and the Hacker are on their wanted list. Without anything over the face the soldiers know who that is from close up, and ask
## nothing. With a mask on they take the mask off once the cuffs are on. A clean strip means arrest then, and not home.

enum Step {
	NONE,
	HOLD, ## Gun up. Nobody moves until the cuffs are on.
	TEST, ## A drop of blood.
	RESULT, ## He looks at the strip.
	SENT, ## Let go, and told to stay at home.
	ARREST, ## Whoever is wanted is taken along, and then it is over.
}

## Seconds that the order stays on the screen, and until he comes closer with the cuffs.
const ORDERS := 4.0
const WATCHES := 2.4
## An arm's length for the cuffs, and for the needle.
const REACH := 46.0
## How far somebody may shift their feet, what counts as running, and how often they say it before they shoot.
const MAY_MOVE := 46.0
const RUNS := 190.0
const TELLS := 2
## Seconds until they notice the next step.
const AGAIN := 1.6
## Seconds that the strip takes, and between "Positive" and the first shot.
const READS := 11.0
const STEPS_BACK := 1.6
## Hours that somebody has to get home when nobody sees them go in, and the last hint before that is over.
const TO_GET_HOME := 1.5
const LAST_CALL := 0.15
## Seconds between two times that they send somebody on.
const SENDS_ON := 14.0

const STAY := ["\"I said don't move!\"", "\"Last warning! One more step and I shoot!\""]
const GO_HOME := ["\"Go home. Now.\"", "\"You heard me. Back to your apartment.\"", "\"No ID, no help. Move along.\""]
## How near a bare face has to be until they know somebody from their list.
const KNOWS_FACE_FROM := 230.0
## Seconds between the arrest and the end.
const TAKES_AWAY := 5.0

const LAST := "\"Last warning. Get inside your apartment, or we shoot.\""

var step := Step.NONE
## They have seen an ID of the survivor before. Then they only wait until it is back.
var knows_face := false
## At home, or it is long enough: from now on they shoot when they see them outside.
var is_banned := false
var _guard: Soldier
var _time := 0.0
var _place := ""
var _x := 0.0
var _told := 0
var _told_for := 0.0
var _broken_off := false
var _is_recognized := false
var _wait := 0.0
var _until := 0.0
var _said_last := false
var _sends_in := 0.0
var _game: Game
var _squad: Squad


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad


# --- what others ask ----------------------------------------------------------------------------------------------

## Two of them, or at least one, stand in front of somebody whom they have never seen an ID of.
func can_hold() -> bool:
	return not knows_face and not is_holding() and _shown() != null


## They have somebody in their hands right now.
func is_holding() -> bool:
	return step in [Step.HOLD, Step.TEST, Step.RESULT, Step.ARREST]


## Told to go home. Nobody asks them for an ID any more.
func is_sent() -> bool:
	return step == Step.SENT


## They have seen the ID. That is all they wanted, whatever was before.
func knows_papers() -> void:
	knows_face = true
	step = Step.NONE
	is_banned = false
	if _squad.outlaw == "no_id":
		_squad.outlaw = ""


## For the console and for testing.
func words() -> String:
	return Step.keys()[step].to_lower() + (", banned" if is_banned else "")


## Whoever is told in a talk that there is no ID.
func begin() -> void:
	_guard = _shown()
	if _guard == null:
		return
	_enter(Step.HOLD)
	_place = _game.level.scene_file_path
	_x = _game.survivor.world_x
	_told = 0
	_told_for = 0.0
	_broken_off = false
	is_banned = false
	_is_recognized = false
	if _squad._visits: # that was who had called
		_squad.knocked[_squad._visits] = "home"
	_squad._visits = ""
	_squad.callers.forget()
	_squad._go(Squad.Task.DETAIN)


func _enter(next: Step) -> void:
	step = next
	_time = 0.0
	_wait = 0.0


## The nearest of the two who stands here and is on his feet.
func _shown() -> Soldier:
	var best: Soldier
	for man in _squad.men:
		if man.is_awake() and man.is_shown() and (best == null or absf(man.x - _game.survivor.world_x) < absf(best.x - _game.survivor.world_x)):
			best = man
	return best


# --- every frame --------------------------------------------------------------------------------------------------

## Whatever else they do meanwhile.
func mind(delta: float) -> void:
	if is_holding() and _squad.task != Squad.Task.DETAIN:
		_broken_off = true
		if not _squad.task in [Squad.Task.CONTACT, Squad.Task.HOSTILE]: # something worse came between
			_let_be()
	elif Careers.is_wanted() and step == Step.NONE:
		_mind_wanted()
	elif is_sent() and _squad.outlaw == "" and not _game._dying:
		_mind_order(delta)


## A bare face from close up is enough.
func _mind_wanted() -> void:
	if _squad.outlaw or _squad.is_masked() or _game._dying or not _squad.task in GunLaw.CALM:
		return
	for man in _squad.men:
		if man.is_awake() and man.is_shown() and absf(man.x - _game.survivor.world_x) < KNOWS_FACE_FROM and _squad._sees_survivor(man):
			var talking := Conversation.current(_game)
			if talking:
				talking.close()
			begin()
			_is_recognized = true
			_squad._shout("\"%s! You're on our wanted list. Hands up, and don't move!\"" % Careers.surname(), man)
			return


func _is_home(place: String) -> bool:
	return Building.home_of(Building.short(place)) == Building.home_of(Building.short(Game.APARTMENT))


## Home by now? They go by where they saw the survivor last.
func _mind_order(delta: float) -> void:
	if not _squad.is_out():
		return
	var seen := _squad.everybody().any(_squad._sees_survivor)
	var now := _game.traces.now()
	if not is_banned:
		var known := _squad.senses.last_known(SoldierSenses.PERSON)
		is_banned = known and _is_home(known.place) or now > _until and _said_last or now > _until + LAST_CALL
	if not seen or _is_home(_game.level.scene_file_path) or not _squad.task in [Squad.Task.POST, Squad.Task.SEARCH, Squad.Task.CAMP, Squad.Task.CHECKPOINT, Squad.Task.ALONE]:
		return
	if is_banned:
		_squad.turn_against("no_id")
		return
	_sends_in -= delta
	if now > _until - LAST_CALL and not _said_last:
		_said_last = true
		_until = maxf(_until, now + LAST_CALL)
		_squad._say(LAST)
	elif _sends_in <= 0.0 and Conversation.current(_game) == null:
		_sends_in = SENDS_ON
		_squad._say(GO_HOME.pick_random())


func run(delta: float) -> void:
	if _squad.men.is_empty():
		_let_be()
		_squad._go(Squad.Task.ALONE)
		return
	if _game._dying or not is_holding():
		_let_be()
		_squad._go_on()
		return
	if _guard == null or not _guard.is_awake() or not _guard in _squad.men:
		_guard = _shown()
	if _guard == null or _broken_off and not _goes_on():
		_let_be()
		_squad._go_on()
		return
	if _game.is_seized() or _game.is_between_places():
		return
	_time += delta
	if not _stands_still(delta):
		return
	match step:
		Step.HOLD: _hold(delta)
		Step.TEST: _test(delta)
		Step.RESULT: _read(delta)
		Step.ARREST: _take_away(delta)


## It came between them. Nobody is blamed for running from that, but whoever is still there stays.
func _goes_on() -> bool:
	if not _squad.men.any(_squad._sees_survivor):
		return false
	_broken_off = false
	_guard = _shown()
	_place = _game.level.scene_file_path
	_x = _game.survivor.world_x
	return _guard != null


## Nothing came of it. The next one who meets them starts again. Cuffs that are on stay on.
func _let_be() -> void:
	if is_holding():
		step = Step.NONE
	_guard = null


func _stands_still(delta: float) -> bool:
	_told_for = maxf(0.0, _told_for - delta)
	var off := absf(_game.survivor.world_x - _x)
	var here := _game.level.scene_file_path == _place
	if here and off < MAY_MOVE and not _game.survivor.is_hiding():
		return true
	if not here or off > RUNS or _told >= TELLS and _told_for <= 0.0:
		_squad.turn_against("runaway")
		step = Step.NONE
		return false
	if _told_for <= 0.0:
		_squad._shout(STAY[_told], _guard)
		_told += 1
		_told_for = AGAIN
		_x = _game.survivor.world_x
	return true


## Whoever has nothing to do with it keeps his gun up, a few steps away.
func _cover(busy: Array, delta: float) -> void:
	for man in _squad.men:
		if man in busy or not man.is_awake() or man.does in [Soldier.Does.LANDS, Soldier.Does.RELOADS]:
			continue
		if man.place != _place:
			if not _squad.sweep.solo:
				_squad._travel(man, _place, _x, Soldier.HURRIES, delta)
			continue
		var to := _x + 130.0 * (signf(man.x - _x) if man.x != _x else 1.0)
		if absf(man.x - _x) > 200.0:
			man.walk_to(to, Soldier.HURRIES, delta)
		elif man.does != Soldier.Does.AIMS:
			man.start(Soldier.Does.AIMS)
		man.facing = signf(_x - man.x) if absf(_x - man.x) > 2.0 else man.facing


## Up to an arm's length. True once there, or when something is in the way for too long.
func _steps_up(man: Soldier, reach: float, delta: float) -> bool:
	_wait += delta
	var side := signf(man.x - _x) if man.x != _x else 1.0
	if absf(absf(man.x - _game.survivor.world_x) - reach) < 8.0 or _wait > 6.0:
		man.look_at_survivor()
		return true
	man.walk_to(_game.survivor.world_x + reach * side, Soldier.WALKS, delta)
	return false


func _hold(delta: float) -> void:
	_cover([_guard] if _time > ORDERS + WATCHES else [], delta)
	if _time < ORDERS:
		return
	var talking := Conversation.current(_game)
	if talking:
		talking.close()
	if _time < ORDERS + WATCHES:
		return
	if _wait == 0.0:
		_squad._say("\"Turn around. Hands behind your back.\"", _guard)
	if not _steps_up(_guard, REACH, delta):
		return
	if not _squad.escort.cuffs.is_on:
		_squad.escort.cuffs.put_on()
	_guard.start(Soldier.Does.STANDS)
	_enter(Step.TEST)
	if Careers.is_wanted() and not _is_recognized:
		_take_mask_off()
		return
	_squad._say("\"You stay cuffed until I've seen your blood.\"" if _tester() == _guard else "\"Cuffed. Test this one, Doc.\"", _guard)


## The medic, if he is here. Everybody has a few of those strips.
func _tester() -> Soldier:
	var medic := _squad.screening.tester()
	return medic if medic.place == _place and medic.is_awake() else _guard


func _test(delta: float) -> void:
	var medic := _tester()
	_cover([medic], delta)
	if Handwork.is_going_on() or not _steps_up(medic, Rescue.ARM, delta):
		return
	if medic.does != Soldier.Does.DRAWS:
		_squad._say("\"Quick test. Give me your hand and hold still.\"", medic)
	var work := NeedleWork.new()
	work.careless = medic.look != "james"
	work.dark = _squad.screening.infected
	work.on_done = _has_blood.bind(medic)
	if Handwork.start(_game, work):
		medic.start(Soldier.Does.DRAWS)
		medic.look_at_survivor()
	else:
		work.free()


func _has_blood(medic: Soldier) -> void:
	if step != Step.TEST:
		return
	_enter(Step.RESULT)
	medic.start(Soldier.Does.TESTS)
	_squad._say("\"Give it a few seconds. Don't move.\"", medic)


func _read(delta: float) -> void:
	var medic := _tester()
	_cover([medic], delta)
	if _time < READS:
		if medic.does != Soldier.Does.TESTS:
			medic.start(Soldier.Does.TESTS)
		medic.look_at_survivor()
		return
	if not _squad.screening.infected:
		if Careers.is_wanted():
			_arrest()
			return
		_squad._say("\"You're clean.\"", medic)
		_send_home()
		return
	if _wait == 0.0:
		_squad._shout("\"Positive! Step back!\"", medic)
	_wait += delta
	medic.start(Soldier.Does.AIMS)
	medic.look_at_survivor()
	if _wait > STEPS_BACK:
		step = Step.NONE
		_squad.turn_against("infected")


func _take_mask_off() -> void:
	_is_recognized = true
	var worn := _game.inventory.worn
	worn[Item.SLOTS.find("face")] = null
	_squad._say("\"Mask off. That's %s, from the wanted list. Test the blood first.\"" % Careers.surname(), _guard)


func _arrest() -> void:
	var had := _game.inventory.has("card_breaker")
	_enter(Step.ARREST)
	_squad.found_someone = true
	_squad._say("\"Clean. And this opens every card lock in the building. You're under arrest.\"" if had else "\"Clean. You're under arrest.\"", _guard)


## The end of it. They have a seat for whoever they arrest, and it does not lead to freedom.
func _take_away(delta: float) -> void:
	_cover([_guard], delta)
	_guard.look_at_survivor()
	if _time > TAKES_AWAY:
		step = Step.NONE
		Ending.begin(_game, "Arrested. They flew me out in handcuffs, to a cell on the ship.")


## The cuffs come off, and that is all they get.
func _send_home() -> void:
	_squad.escort.cuffs.take_off()
	_enter(Step.SENT)
	is_banned = _is_home(_place) # they are there already
	_until = _game.traces.now() + TO_GET_HOME
	_said_last = false
	_sends_in = SENDS_ON
	_squad.found_someone = true
	_squad._shout("\"No ID, no flight. Go back to your apartment and stay there. If we see you out here again, we shoot.\"", _guard)
	_guard = null
	_squad._go_on()


func to_save() -> Dictionary:
	return {step = step, knows_face = knows_face, banned = is_banned, until = _until, said_last = _said_last}


## Whatever they were in the middle of is over.
func from_save(kept: Dictionary) -> void:
	step = kept.get("step", Step.NONE) as Step
	knows_face = kept.get("knows_face", _squad.cleared.size() > 0)
	is_banned = kept.get("banned", false)
	_until = kept.get("until", 0.0)
	_said_last = kept.get("said_last", false)
	_guard = null
	if is_holding():
		step = Step.NONE
		_squad.escort.cuffs.take_off(false)
