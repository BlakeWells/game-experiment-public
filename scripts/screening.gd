class_name Screening
extends RefCounted
## The blood test, without which nobody flies. Whoever they know gives blood at their table in front of the elevator.
## There is one kit for it, which the medic carries, see TestKit.
## The box takes an hour for one sample, and does one at a time: whoever comes later stands in line, see TestLine. The
## phone counts the hours down, see PhoneAlert. The thing may notice that they stand there and wait. What it does about it is
## its own decision, see Mimic._mind_line.
## Whoever was ever in its arms is infected, and nothing tells them so. Clean means handcuffs and a seat, see Escort.
## Positive means that they shoot.

enum Stage {
	NONE, ## They don't know the survivor yet.
	DUE, ## They want blood.
	WAITS, ## It is in the box.
	AGAIN, ## The sample was no good. They want blood once more.
	CLEAN, ## Only the cuffs are left.
	POSITIVE, ## They know, and the survivor will find out.
}

## Hours that the box takes, and how long they keep a sample of somebody who does not come back.
const TAKES := 1.0
const KEEPS := 4.0
## Hours between two thoughts about the wound.
const ITCHES := Vector2(4.0, 9.0)
## The one with the kit is no medic: so often he has to do it over.
const BOTCHES := 0.35
## Seconds from "Don't move" to the first shot.
const TELLS := 2.6

const ITCHING := ["The place where it held me is warm. Warmer than the rest of me.", "It itches under the bandage. Deep down.", "I keep scratching where it had me. I don't notice when I start.",
	"The edges of that wound have gone dark. Like ink in water.", "I heard something two floors down. I should not be able to hear that."]

var stage := Stage.NONE
## How many samples were clean so far.
var rounds := 0
var infected := false
var _ready_at := 0.0
var _unclear := false
var _called := false
var _itches_at := 0.0
## Seconds since they told somebody infected not to move.
var _knows_for := 0.0
## Who is about to put the needle in, and how long he has been on his way for it.
var _by: Soldier
var _comes_for := 0.0
var _game: Game
var _squad: Squad


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad
	game.mimic.caught.connect(catch_it)


## It had hold of the survivor. That is all it takes.
func catch_it() -> void:
	if not infected:
		infected = true
		_itches_at = _now() + randf_range(ITCHES.x, ITCHES.y)


func _now() -> float:
	return _game.traces.now()


# --- what others ask ----------------------------------------------------------------------------------------------

## They have shown who they are.
func begin() -> void:
	if stage == Stage.NONE:
		stage = Stage.DUE
		rounds = 0


func end() -> void:
	stage = Stage.NONE
	rounds = 0
	_by = null
	_called = false
	_knows_for = 0.0


## Blood was taken, and they stay for the rest of it.
func is_going_on() -> bool:
	return stage in [Stage.WAITS, Stage.AGAIN, Stage.CLEAN, Stage.POSITIVE]


func is_clean() -> bool:
	return stage == Stage.CLEAN


func left() -> float:
	return maxf(0.0, _ready_at - _now()) if stage == Stage.WAITS else 0.0


## The same, below zero once it is over.
func ready_in() -> float:
	return _ready_at - _now()


func is_ready() -> bool:
	return stage == Stage.WAITS and _now() >= _ready_at


## They know who the survivor is and keep that in mind for as long as it takes: there is blood in the box, or they are in line.
func is_waited_for() -> bool:
	return is_going_on() or _squad.test_line.has(TestLine.PLAYER)


## Whoever has the needle: the medic, or the one who watched him, or at last the pilot.
func tester() -> Soldier:
	return _squad.test_kit.tester()


## They want blood. Anybody can be asked for it then, and says who has the needle and where.
func wants_blood() -> bool:
	if stage == Stage.NONE and _squad.is_cleared(): # from a save of before
		begin()
	return stage in [Stage.DUE, Stage.AGAIN]


func can_draw(man: Soldier) -> bool:
	return wants_blood() and man == tester() and has_kit(man)


func has_result_for(man: Soldier) -> bool:
	return is_ready() and man == tester() and has_kit(man)


## He has it with him, or stands beside the table with it, and nothing keeps him from using it.
func has_kit(man: Soldier) -> bool:
	return man.is_awake() and _squad.test_kit.is_with(man) and not _squad.task in [Squad.Task.AWAY, Squad.Task.CONTACT, Squad.Task.FALL_BACK, Squad.Task.HOLD, Squad.Task.BOARD, Squad.Task.HOSTILE, Squad.Task.RESCUE, Squad.Task.ESCORT]


## The kit is gone, and the sample with it.
func loses_sample() -> void:
	if stage == Stage.WAITS:
		stage = Stage.DUE if rounds == 0 else Stage.AGAIN
		_called = false
		_unclear = false
	_by = null


## Nobody walks off with the needle in his hand, or while they aim at somebody who is infected.
func keeps_still() -> bool:
	return _by != null or stage == Stage.POSITIVE and _knows_for > 0.0


## He has his hands full with it.
func uses(man: Soldier) -> bool:
	return man == _by


func way_out() -> String:
	match stage:
		Stage.WAITS:
			var hours := ceilf(left())
			return "The test is still running. %s. The helicopter waits for the result. Stay close." % ("Any minute now" if hours <= 0.0 else ("About one more hour" if hours <= 1.0 else "About %d more hours" % hours))
		Stage.AGAIN: return "That sample was no good. We need another one, then one more hour. The helicopter waits."
		Stage.CLEAN when _squad.needs_pilot(): return "You're clean. Go up to the helicopter and take the controls."
		Stage.CLEAN: return "You're clean. We cuff you, then we take you up to the helicopter."
	return "Stay where I can see you."


# --- blood --------------------------------------------------------------------------------------------------------

## In a talk. Returns what he says to that.
func draw_by(man: Soldier) -> String:
	if not can_draw(man):
		return "needle_not_here"
	if not _squad.test_line.may_give(TestLine.PLAYER):
		_squad.test_line.joins(TestLine.PLAYER)
		return "in_line"
	_by = man
	return "needle_wound" if infected and rounds == 0 else "needle"


## The talk is over: now the arm.
func _put_needle_in(delta: float) -> void:
	if _by == null or Conversation.current(_game) or Handwork.is_going_on():
		return
	var man := _by
	var survivor := _game.survivor
	var gap := absf(man.x - survivor.world_x)
	if gap > 260.0 or man.place != _game.level.scene_file_path:
		_by = null
		return
	var side := signf(man.x - survivor.world_x) if gap > 0.0 else 1.0
	_comes_for += delta
	if absf(gap - Rescue.ARM) > 8.0 and _comes_for < 4.0: # an arm's length away
		man.walk_to(survivor.world_x + Rescue.ARM * side, Soldier.WALKS, delta)
		return
	_comes_for = 0.0
	var work := NeedleWork.new()
	work.careless = not _is_in_good_hands(man)
	work.dark = infected
	work.on_done = _took_blood.bind(man)
	if survivor.is_free():
		survivor.facing = side
	if not Handwork.start(_game, work, [{clip = "throw", time = 1.0, hold = true, pictures = [7]}] if survivor.is_free() else []):
		work.free()
		_by = null
	else:
		man.start(Soldier.Does.DRAWS)
		man.look_at_survivor()


## The medic does it, or a nurse stands by: one from the building, or the survivor.
func _is_in_good_hands(man: Soldier) -> bool:
	var nurse := _squad.rescue.nurse()
	return man.look == "james" or Careers.chosen == "nurse" or nurse != null and nurse.place == man.place


func _took_blood(man: Soldier) -> void:
	_by = null
	_squad.test_line.leaves(TestLine.PLAYER)
	stage = Stage.WAITS
	_ready_at = _now() + TAKES
	_unclear = not _is_in_good_hands(man) and randf() < BOTCHES
	_called = false
	_knows_for = 0.0
	_game.needs.take({"health": -0.01})
	if man.is_shown():
		man.start(Soldier.Does.TESTS)
	_game.speech.say("\"Results in one hour. Stay close. I'll call you.\"", man)
	_note()


func _note() -> void:
	_writes("It takes one hour.\nTaken at %s.\nThey know at %s.\n\nThey are %s." % [WatchPage.clock_words(_game.clock.hour), _clock_at(_ready_at), _where()])


## In line, and that is when it should be their turn.
func note_turn(at: float) -> void:
	_writes("I'm in line. One sample takes an hour.\nMy turn at about %s.\nThey knock at my door and wait one hour.\n\nThey are %s." % [_clock_at(at), _where()])


func _clock_at(at: float) -> String:
	return WatchPage.clock_words(fposmod(_game.clock.hour + at - _now(), 24.0))


func _where() -> String:
	return "on the roof" if tester().place == Squad.ROOF else "at the elevator, floor %d" % _squad.rests_on()


## One note about it on the phone, always the newest.
func _writes(words: String) -> void:
	var phone := _game.inventory.find("phone")
	if phone == null:
		return
	const TITLE := "Blood test"
	phone.notes = phone.notes.filter(func(note: Array) -> bool: return note[0] != TITLE)
	phone.notes.push_front([TITLE, words, _game.level.place_name, _game.clock.day])


## What the strip says. Nobody knows that before it is time.
func _is_positive() -> bool:
	return infected


## In a talk, once it is ready. Returns what he says.
func read_by(_man: Soldier) -> String:
	if _is_positive():
		stage = Stage.POSITIVE
		_knows_for = 0.0
		return "positive"
	if _unclear:
		_unclear = false
		stage = Stage.AGAIN
		_squad.test_line.joins(TestLine.PLAYER, true)
		return "unclear"
	rounds += 1
	stage = Stage.CLEAN
	return "clean"


# --- every frame --------------------------------------------------------------------------------------------------

## Goes on whether they are here or not.
func mind_wound() -> void:
	if infected and _now() > _itches_at and not _game.is_busy_elsewhere() and not _game._dying and Conversation.current(_game) == null and _game.mimic.gap() > 900.0:
		_itches_at = _now() + randf_range(ITCHES.x, ITCHES.y)
		_game.say(ITCHING.pick_random())


func run(delta: float) -> void:
	_put_needle_in(delta)
	if is_going_on() and _now() > _ready_at + KEEPS and _squad.task != Squad.Task.ESCORT and Conversation.current(_game) == null:
		end()
		_squad.cleared = {}
		return
	match stage:
		Stage.WAITS:
			if _squad.men.is_empty() and not _squad.test_kit.is_with(_squad.pilot): # the box stands down there with nobody to look at it
				stage = Stage.DUE
				return
			if is_ready():
				_tell(delta)
		Stage.POSITIVE:
			if Conversation.current(_game) == null:
				_tell(delta)


## Clean: they call. Not clean: they wait until they see the survivor.
func _tell(delta: float) -> void:
	if _squad.task not in [Squad.Task.CHECKPOINT, Squad.Task.CAMP, Squad.Task.POST, Squad.Task.SEARCH]:
		return
	if stage == Stage.POSITIVE or _is_positive():
		if not _squad.men.any(_squad._sees_survivor):
			return
		if _knows_for == 0.0:
			var talking := Conversation.current(_game)
			if talking:
				talking.close()
			stage = Stage.POSITIVE
			_game.speech.say("\"Don't move! Stay right there!\"", _squad.nearest(_game.level.scene_file_path, _game.survivor.world_x))
		_knows_for += delta
		for man in _squad.men:
			if man.is_shown():
				man.look_at_survivor()
				man.start(Soldier.Does.AIMS)
		if _knows_for > TELLS:
			_squad.turn_against("infected")
	elif not _called and Conversation.current(_game) == null:
		_called = true
		_squad._shout("\"%s! Your result is in! Report to me!\"" % _squad.cleared.get("name", "You"), tester())


func to_save() -> Dictionary:
	return {stage = stage, rounds = rounds, infected = infected, ready_at = _ready_at, unclear = _unclear, called = _called, itches_at = _itches_at}


func from_save(kept: Dictionary) -> void:
	stage = kept.get("stage", Stage.NONE) as Stage
	rounds = kept.get("rounds", 0)
	infected = kept.get("infected", false)
	_ready_at = kept.get("ready_at", 0.0)
	_unclear = kept.get("unclear", false)
	_called = kept.get("called", false)
	_itches_at = kept.get("itches_at", 0.0)
	_by = null
	_knows_for = 0.0
