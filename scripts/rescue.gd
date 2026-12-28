class_name Rescue
extends RefCounted
## Civilians whom the soldiers find. They stop them and yell for their ID. Three out of four have one, see Residents.has_id.
## Rynn takes their blood, and from then on these people stay with the team because they want to: they walk along, wait in
## the camp and get behind the soldiers in a fight. Whoever strays is called back, and fetched if that does not help. What
## the blood says is known an hour later. The box does one of them at a time, so the others stand in line at the table, see
## TestLine. Whoever is clean is walked up to the helicopter at once by one of the soldiers while the medic stays, waits
## there at the fire and flies out. Whoever is infected is an enemy from then on.
##
## Once their only kit is lost, a quick strip has to do: nobody is left who could wait for an hour in peace, see LastMan.
##
## A nurse from the building works for them as soon as her blood is clean, see `nurse`: beside Rynn, or in his place. She
## dresses wounds with their bandages (Medics), draws the blood of the others, stays with whoever leads them and boards last.
##
## Without an ID it goes as with the survivor, see Detention. Half of them run, and are shot. The others are questioned,
## tested with a quick strip and sent home. Whoever is seen outside again after that is shot.
##
## They evacuate one floor at a time, see Sweep.evacuates. Whoever they meet before that, while they scout, shows an ID, says
## where they live and is told to go home and stay there, so that the halls are clear (`listed`). When it is the turn of
## that floor these flats come first: the soldiers knock, and whoever is on the list opens and goes along.
##
## Their own way of living only waits: Band asks `keeps` and lets `live` move them instead. Once the team is gone or has
## lost them they go on as before. Both sides go by what they see and hear, like everybody else.

enum Step {HALT, SAMPLE, RESULT, QUESTION, STRIP, LISTED}

## How near a soldier has to see somebody to stop them, and how near they stand to talk.
const NOTICES := 340.0
const TALKS := 100.0
## Between the medic and somebody who holds out an arm.
const ARM := 80.0
## Seconds: until they answer, until the check goes on, for the needle, and for a look at the tube or at the box.
const ANSWERS := 2.6
const ASKED := 6.0
const DRAWS := 7.0
const LOOKS := 4.0
## Seconds after which a check that does not get on is dropped, and until the same person is stopped again.
const TOO_LONG := 45.0
const AGAIN := 60.0
const MEDIC_NEAR := 700.0
## Hours until they know.
const TAKES := Screening.TAKES
## So much later at the most somebody looks at it, then the box is packed.
const LOOKS_LATE := 1.0
## How many of those without an ID run for it.
const RUN := 0.5
## Seconds of a questioning: until each of the lines, until the strip, and how long that takes.
const ASKS_AT := [0.0, 4.0]
const ANSWERS_AT := [2.2, 6.2]
const PRICKS := 8.0
const READS := 5.0
## Hours that somebody without an ID stays at home after that, unless there is nothing left to eat.
const STAYS_IN := 14.0
## Seconds that somebody has to come to the door, and pixels between those who come out of one flat.
const OPENS_WITHIN := 40.0
const BESIDE := 46.0
## Seconds after they last knew where a runner is that somebody still goes after them.
const HUNTS_FOR := 25.0
## Seconds that a way up to the helicopter may take.
const UP_WITHIN := 240.0
## And so many more for each floor that the camp is below the window on 26.
const EACH_FLOOR := 90.0
## They walk this far behind whoever they follow, start when it gets more than that by SLACK, and hurry or run from there.
const BEHIND := 74.0
const EACH := 48.0
const SLACK := 44.0
const HURRIES_FROM := 190.0
const RUNS_FROM := 420.0
const SHELTERS := 110.0
## Farther away than this is too far for the soldiers.
const STRAYS := 230.0
## Seconds: between two times that somebody wanders off in a camp, until they come back by themselves, between two calls,
## and until somebody goes to fetch them.
const WANDERS := Vector2(50.0, 150.0)
const WANDERS_FOR := 40.0
## Whoever is still in line does not give up their place so easily: this much slower.
const KEEPS_PLACE := 0.25
const CALLS_EVERY := 5.0
const FETCHES_AFTER := 7.0
## Seconds that one of them is out of sight until the team stops, and until it gives up.
const MISSED := 5.0
const GIVES_UP := 50.0
const CALL_LOUD := 1.1
## Seconds on a rope, and that the helicopter waits for whoever is still on the way.
const CLIMBS := 1.8
const BOARDS_WITHIN := 40.0
## The same when nothing is after them: long enough for whoever still comes up the ropes. And for the survivor, who has a seat too.
const BOARDS_IN_PEACE := 180.0
const WAITS_FOR_ME := 45.0
const LAST_CALL := ["\"Last call! You're clean, one seat is yours. Get in now, or we go without you!\"", "\"We're lifting off! You passed, there's a seat for you. Now or never!\""]
const CLEARED := ["\"%s, you're cleared. Stay by the fire. When we lift off, you're on board.\"", "\"%s. Clean, I remember. Don't wander off again, you fly with us.\""]

const HALTS := ["\"Stop right there! Hands up! Show me your ID!\"", "\"Hold it! ID! Let me see your ID!\""]
const HAS_ONE := ["Here. My ID. %s. Please don't shoot.", "I have it. I have it right here. %s."]
const HAS_NONE := ["I don't have one. I lost it. %s, I live here!", "It's gone. My bag is gone. %s. Please."]
const RUNS_OFF := ["No. No, no, no.", "I don't have one! Leave me alone!", "Don't shoot! I'm going! I'm going!"]
const QUESTIONS := [["\"No ID. Then you stay right there. Who else is with you?\"", "\"Did one of them have hold of you?\""], ["\"No ID. Don't move. How long have you been out here?\"", "\"Bitten? Scratched? Grabbed?\""]]
const REPLIES := [["Nobody. Only me.", "No. I swear."], ["Not long. I was looking for food.", "No. Nothing. I ran."]]
const GO_HOME := "\"You're clean. No ID, no flight. Go back to your apartment and stay there. If we see you out here again, we shoot.\""
const TAKE_THIS := ["\"Food and water. Take it. Ration it.\"", "\"Take these with you. Eat at home, not in the hall.\""]
const BACK := ["\"%s! Get back here!\"", "\"%s! Stay with us!\"", "\"Hey, %s! Not that way! Back to me!\""]
const WANDERS_OFF := ["I just want to look around the corner.", "I heard something over there. One second.", "I can't just stand here."]
const COMES_BACK := ["Okay. Okay, I'm coming.", "Sorry. I'm here.", "Coming!"]
const LISTS := ["\"{name}, {room}. You're on my list. Go home, lock the door and stay inside. We come for floor {floor} when it's your turn.\"", "\"{room}, copy. We evacuate one floor at a time. Go back inside and keep this hallway clear. We'll knock.\""]
const LISTS_ANSWERS := ["Okay. I'll wait. Please don't forget me.", "One floor at a time. Okay. I'm going.", "You will come back, right?"]
const CLEARS := ["\"{name}, back inside. Keep the hallway clear. We'll knock.\"", "\"Not your turn yet. Back to {room}. Now.\""]
const FROM_LIST := ["\"{name}, {room}. You're on my list. It's your turn. Come with us.\"", "\"{room}? {name}? We evacuate this floor now. Stay close to me.\""]
const OPENS := ["I'm here! Don't shoot, I'm opening!", "Coming! I'm coming out!"]
## Whoever is with them waits in the camp once it stands. Before they leave for doors, a look round or a trail they say so.
const WAITS_THERE := ["\"Go to the elevator and wait there. That's our checkpoint. Stay in the light.\"", "\"Our checkpoint is at the elevator. Go there and stay there. I finish the doors first.\""]
const STAYS_WITH := ["\"Everybody stays here at the camp. %s is with you.\"", "\"Nobody follows me. You stay with %s, right here.\""]
const STAYS := ["\"Stay here at the camp. Nobody follows me. I'm right back.\"", "\"You wait here. Don't leave the light until I'm back.\""]
const HUNTS := "\"Stay at the camp. I'm checking those tracks, and I'm not taking you near that thing.\""
const STAYS_ANSWERS := ["Okay. We wait here.", "We're not going anywhere.", "Please hurry."]
## Hours that somebody waits where the camp was, once there is none any more.
const WAITS_ALONE := 3.0
## Without a kit a drop of blood has to do at the helicopter, for a strip that knows at once.
const AT_CRAFT := ["\"Stop. Quick test first. Nobody boards without one.\"", "\"Hold it right there. Hand out. Test, then you board.\""]
## Nobody flies without the hour. Whoever comes to the roof by themselves, and police, stand in the same line as everybody else.
const DOWN_FIRST := ["\"You're %s? Good. Nobody boards without a blood test. Down the rope, get in line at our checkpoint.\"", "\"%s, hold it. Test first, then you fly. Our medic is down at the checkpoint. Take the rope.\""]
const NO_CARD := ["\"No ID, no test. No test, no flight. Go home and lock your door.\""]
const COPS_TOO := ["\"Officer, you too. One sample, one hour. Same line for everyone.\"", "\"Nobody flies without a test, badge or not. Sleeve up, officer.\""]
const COP_IS_CLEAN := "\"You're clean, officer. You have a seat. Back to your post until we lift.\""
const NOT_YET := ["In a second!", "I'm right here, it's fine!"]

## Everybody who is with them: {id: {sampled, result_at, clean}}. What else is in there is only for now.
var with := {}
## Ids of those whose blood said no.
var infected := {}
## Ids of those who ran when they were asked for an ID, or came out again after they were sent home.
var wanted := {}
## Those without an ID who were let go: {id: {until, banned}}. `banned` once the soldiers have seen them at home, or after
## that hour: from then on they shoot when they see them outside.
var sent := {}
## Those with an ID who wait at home for their turn: {id: {name, room, until, missed}}. The soldiers know what they were told and
## no more: `room` is a key of Building.ROOMS, and `missed` counts how often nobody opened there.
var listed := {}
## Who is on the way to the door because one of them has knocked: {room, ids, man, time}, or {}.
var _opens := {}
## Names of those who made it out.
var flown := []
## Clean without being with them: police who have had the test and went back to work.
var proven := {}
## By name: seconds that a strip at the helicopter has taken so far.
var _strips := {}
## They have said that everybody stays in the camp, since they last were there.
var _has_told := false
## Who walks somebody up to the helicopter: {man, id, time, back}, or {}.
var _up := {}
## Who ran after somebody and may still have to get out of a flat.
var _hunter: Soldier
## Who is on a rope after somebody, and where to: {man, place, x}, or {}. Nobody lets go of it halfway.
var _climb := {}
var _is_inside := false
## By id: which sighting of somebody he has already followed to its place, and nobody was there. Without that he would walk
## home, and set out for the same spot again as soon as he is through the door.
var _was_there := {}
## {one, man, step, time, ...}, or {}.
var _check := {}
var _next_check := {}
var _places := {}
var _boards_for := 0.0
var _has_called_me := false
var _looks_for_tested := 0.0
var _settles := false
## Seconds until they look again who still has to be sent into the line.
var _sends_in_s := 0.0
var _game: Game
var _squad: Squad
var places: WaitingPlaces


func _init(game: Game, squad: Squad) -> void:
	places = WaitingPlaces.new(game, squad)
	_game = game
	_squad = squad


# --- what others ask ---------------------------------------------------------------------------------------------------

## The nurse who works for them now, or null.
func nurse() -> Folk:
	for one: Folk in people():
		if _is_their_nurse(one) and one.is_awake():
			return one
	return null


func _is_their_nurse(one: Folk) -> bool:
	return Medics.is_nurse(one) and with.get(one.id_of(), {}).get("clean", false)


func has(one: Folk) -> bool:
	return with.has(one.id_of())


func is_infected(one: Object) -> bool:
	return one is Folk and infected.has(one.id_of())


## Hours until the box is done with the blood of the last of them, or below zero.
func blood_done_in() -> float:
	var most := -1.0
	for about: Dictionary in with.values():
		if about.get("sampled", false) and not about.get("clean", false) and _now() < about.result_at + LOOKS_LATE:
			most = maxf(most, maxf(0.0, about.result_at - _now()))
	return most


## The kit is gone, and what was in it.
func loses_samples() -> void:
	for about: Dictionary in with.values():
		if not about.get("clean", false):
			about.sampled = false


## They shoot at this one on sight: infected, on the run, or outside again after they were sent home.
func is_enemy(one: Object) -> bool:
	if not one is Folk:
		return false
	var id: String = one.id_of()
	return infected.has(id) or wanted.has(id)


## Told to stay at home, and that was not long ago.
func must_stay_in(one: Folk) -> bool:
	var id := one.id_of()
	return sent.has(id) and _now() < sent[id].until - Detention.TO_GET_HOME + STAYS_IN or listed.has(id) and _now() < listed[id].until and not has(one)


## Clean, and up at the fire beside the helicopter.
func is_up(one: Folk) -> bool:
	return with.get(one.id_of(), {}).get("up", false)


## He is on the way to the roof with somebody, or on his way back.
func walks_up(man: Soldier) -> bool:
	return not _up.is_empty() and _up.man == man


func _is_home(one: Folk) -> bool:
	var band := _game.alife.band_of(one)
	return band != null and band.home != "" and Building.home_of(Building.short(one.place)) == band.home


## Whether they do what the soldiers say right now, and not what they would do by themselves. With the thing before their
## eyes and nobody armed beside them everybody runs.
func keeps(one: Folk) -> bool:
	if _squad.task == Squad.Task.AWAY or not (has(one) or _is_checked(one) or _is_opening(one)):
		return false
	if one is Officer and one.can_shoot() and _game.alife.band_of(one)._enemy_in_sight() != null: # they do not hide behind anybody
		return false
	return not one.mind.senses.has(Mind.IT) or _shield(one) != null


## Whoever is with them or being looked at, and the soldier who does that.
func uses(one: Soldier) -> bool:
	return keeps(one) if one is Folk else not _check.is_empty() and _check.man == one


## Whoever is asked for a blood test right now, and the soldier who does it.
func checks(one: Soldier) -> bool:
	return not _check.is_empty() and (_check.one == one or _check.man == one)


func people() -> Array:
	return with.keys().map(func(id: String) -> Folk: return _game.alife.person(id)).filter(func(one: Folk) -> bool: return one != null and one.is_out())


## Somebody of theirs is on another floor and needs the rope.
func needs_rope() -> bool:
	return _squad.task != Squad.Task.AWAY and people().any(func(one: Folk) -> bool:
		if waits(one):
			return _game.building.camp and _game.building.floor_of(one.place) != _squad.rests_on()
		var man := _leads(one)
		return man != null and not is_up(one) and _game.building.floor_of(one.place) != _game.building.floor_of(man.place))


## Everybody who may come along is in the helicopter, or it cannot wait any longer.
func all_in() -> bool:
	if _boards_for > (BOARDS_WITHIN if _squad._chased else BOARDS_IN_PEACE):
		return true
	return not _calls_me() and not people().any(func(one: Folk) -> bool: return one.is_fit() and with[one.id_of()].clean)


## The survivor has passed the test and stands up here: they say so, and wait a little. Getting in is up to them, see Helicopter.
func _calls_me() -> bool:
	if _squad._chased or _boards_for > WAITS_FOR_ME or not _squad.screening.is_clean() or _squad.outlaw or _game.level.scene_file_path != Squad.ROOF:
		return false
	if not _has_called_me:
		_has_called_me = true
		_squad._shout(LAST_CALL.pick_random(), _squad.pilot)
	return true


## One of the soldiers has them in front of him, or they went up to him. False when it is not the time for it.
func begin(one: Folk, man: Soldier) -> bool:
	if not _check.is_empty() or not _has_time(man):
		return false
	if _game.alife.important.leaves_for_later(one):
		return false
	if not listed.has(one.id_of()) and _game.alife.important.takes(one) and _may_check(one):
		_lists_important(one)
	if listed.has(one.id_of()) and _is_free(one):
		return _minds_listed(one, man)
	if not _may_check(one):
		return false
	_go_along(one)
	_check = {one = one, man = man, step = Step.HALT, time = 0.0}
	_squad._shout(HALTS.pick_random(), man)
	_say_loud(man)
	return true


## They know the name, and nobody asks for papers.
func _lists_important(one: Folk) -> void:
	listed[one.id_of()] = {name = one.called, room = Important.ROOM, until = _now(), missed = 0}


# --- every frame, for the soldiers -------------------------------------------------------------------------------------

## True while they have no time for anything else.
func run(delta: float) -> bool:
	if _settles:
		_settles = false
		for one: Folk in people():
			settle(one)
	for id: String in with.keys():
		var one := _game.alife.person(id)
		if one == null or not one.is_out() or one.does == Soldier.Does.DEAD:
			with.erase(id)
	_boards_for = _boards_for + delta if _squad.task == Squad.Task.BOARD else 0.0
	_has_called_me = _has_called_me and _squad.task == Squad.Task.BOARD
	if _squad.task == Squad.Task.BOARD:
		_calls_me()
	_minds_tested(delta)
	_mind_ways()
	_mind_sent()
	_walk_up(delta)
	_tells_to_stay()
	_mind_door(delta)
	_sends_for_test(delta)
	if not _check.is_empty():
		if _goes_on():
			_do_check(delta)
			return true
		_drop_check()
	if not _is_quiet():
		_climb = {}
		return false
	if _climbs_on(delta):
		return true
	if with.is_empty() and _game.alife.people.is_empty():
		return false
	return _hunt(delta) or _look_for_more() or _look_after(delta)


## On the way after somebody with a rope in it, until he stands on the floor again. While he hangs there he has no time for anything
## else, see _has_time, so nobody would send him on.
func _climbs_on(delta: float) -> bool:
	if _climb.is_empty():
		return false
	var man: Soldier = _climb.man
	if not man in _squad.men or not man.does in [Soldier.Does.CLIMBS, Soldier.Does.LANDS]:
		_climb = {}
		return false
	_squad._travel(man, _climb.place, _climb.x, Soldier.HURRIES, delta)
	return true


func _goes_after(man: Soldier, place: String, x: float, speed: float, delta: float) -> void:
	_squad._travel(man, place, x, speed, delta)
	if man.does == Soldier.Does.CLIMBS:
		_climb = {man = man, place = place, x = x}


## He could not make up his mind. Whoever he was after can go.
func drops(man: Soldier) -> void:
	_climb = {}
	_hunter = null
	for one: Folk in people():
		if with[one.id_of()].get("goes", false) and _leads(one) == man:
			_let_go(one)


## They stop for nobody while they fight, carry somebody or talk to the survivor.
func _is_quiet() -> bool:
	return _squad.task in [Squad.Task.SEARCH, Squad.Task.CAMP, Squad.Task.CHECKPOINT, Squad.Task.POST] and not _squad._inside and _squad.outlaw == "" and not _squad.screening.keeps_still() and Conversation.current(_game) == null and not _squad.is_wary()


func _has_time(man: Soldier) -> bool:
	return _is_quiet() and (man in _squad.men or man is Folk and _is_their_nurse(man)) and not walks_up(man) and man.is_awake() and not _game.medics.uses(man) and not man.does in [Soldier.Does.CLIMBS, Soldier.Does.LANDS, Soldier.Does.HELD, Soldier.Does.SLEEPS, Soldier.Does.FALLS, Soldier.Does.FLINCHES, Soldier.Does.CARRIES]


func _may_check(one: Folk) -> bool:
	return _is_free(one) and not listed.has(one.id_of()) and not sent.has(one.id_of())


func _is_free(one: Folk) -> bool:
	return one is Civilian and not one is Officer and not one.is_robber() and not has(one) and not is_enemy(one) and one.is_fit() and not _game.medics.uses(one) and one.does != Soldier.Does.SLEEPS and not one.is_in_fight() and not one.is_talking() and _now() >= _next_check.get(one.id_of(), -INF)


func _is_checked(one: Folk) -> bool:
	return not _check.is_empty() and _check.one == one


func _now() -> float:
	return _game.traces.now()


func _medic() -> Soldier:
	var medic := _squad.called("james")
	return medic if medic and medic.is_awake() else null


## Whoever they follow: the medic if he is with them, else the one who found them, at last the pilot.
func _leads(one: Folk) -> Soldier:
	var about: Dictionary = with.get(one.id_of(), {})
	if about.get("escorted", false) and _game.alife.withdrawal.guide():
		return _game.alife.withdrawal.guide()
	if not _up.is_empty() and not _up.back and _up.id == one.id_of():
		return _up.man
	if about.get("up", false):
		return _squad.pilot if _squad.pilot.is_out() else null
	var man := about.get("man") as Soldier
	var medic := _medic()
	if medic and medic.is_out() and (man == null or man == medic or one.mind.senses.has(medic.id_of())):
		about.man = medic
		return medic
	if man and man.is_out() and man.is_awake():
		return man
	for other in _squad.men:
		if other.is_out() and other.is_awake():
			about.man = other
			return other
	return _squad.pilot if _squad.pilot.is_out() else null


func _look_for_more() -> bool:
	for man in _squad.men:
		if not _has_time(man):
			continue
		for one: Folk in _game.alife.alive():
			if one.place != man.place or absf(one.x - man.x) > NOTICES or not man.mind.senses.has(one.id_of()):
				continue
			if (listed.has(one.id_of()) or _may_check(one)) and begin(one, man):
				return true
			if not has(one) or not one.is_fit() or with[one.id_of()].get("escorted", false):
				continue
			if _squad.test_kit.is_lost():
				if not with[one.id_of()].clean and _now() >= _next_check.get(one.id_of(), -INF):
					_check = {one = one, man = _hands_for(man, one), step = Step.STRIP, time = 0.0}
					return true
				continue
			if man != _squad.screening.tester() or not _squad.test_kit.is_with(man):
				continue
			var about: Dictionary = with[one.id_of()]
			if not about.sampled and _now() >= _next_check.get(one.id_of(), -INF) and _squad.test_line.may_give(one.id_of()):
				_check = {one = one, man = _hands_for(man, one), step = Step.SAMPLE, time = 0.0}
				return true
			if about.sampled and not about.clean and _now() >= about.result_at:
				_check = {one = one, man = _hands_for(man, one), step = Step.RESULT, time = 0.0}
				return true
	return false


## Without the medic it is the nurse who puts the needle in, if there is one beside them.
func _hands_for(man: Soldier, one: Folk) -> Soldier:
	var her := nurse()
	return her if her and man.look != "james" and her != one and her.place == one.place and absf(her.x - one.x) < MEDIC_NEAR and _has_time(her) else man


func _starts(man: Soldier, does: Soldier.Does) -> void:
	if not man is Civilian:
		man.start(does)
	else: # she has no pictures for these
		_pose(man as Civilian, "search" if does in [Soldier.Does.DRAWS, Soldier.Does.TESTS] else "")


# --- the check ---------------------------------------------------------------------------------------------------------

func _goes_on() -> bool:
	var one: Folk = _check.one if is_instance_valid(_check.one) else null
	var man: Soldier = _check.man
	return one != null and one.is_out() and one.is_fit() and one.place == man.place and _has_time(man) and _check.time < TOO_LONG and not one.mind.senses.has(Mind.IT)


func _drop_check() -> void:
	if is_instance_valid(_check.one):
		var one: Folk = _check.one
		if one is Civilian:
			one.pose = ""
		_next_check[one.id_of()] = _now() + AGAIN / _game.clock.seconds_per_hour
		_check = {}
		if not has(one):
			_lives_on(one)
	_check = {}


func _do_check(delta: float) -> void:
	for who: Soldier in [_check.one, _check.man]: # whatever they were talking about
		_game.alife.social.interrupt(who)
	var one: Civilian = _check.one
	var man: Soldier = _check.man
	_check.time += delta
	for other in _squad._together():
		if other != man and other.is_awake() and other.place == man.place and _has_time(other): # he watches the hall meanwhile
			if other.does != Soldier.Does.GUARDS:
				other.start(Soldier.Does.GUARDS)
				other.facing = -man.facing
	match _check.step:
		Step.HALT: _ask(one, man)
		Step.SAMPLE: _take_blood(one, man, delta)
		Step.RESULT: _tell_result(one, man)
		Step.QUESTION: _question(one, man)
		Step.STRIP: _strip(one, man, delta)
		Step.LISTED: _calls_on(one, man)


func _ask(one: Civilian, man: Soldier) -> void:
	man.start(Soldier.Does.AIMS if _check.time < ANSWERS else Soldier.Does.STANDS)
	_face(man, one)
	if _check.time > ANSWERS and not _check.has("answered"):
		_check.answered = true
		var lives_in := home_of(one)
		var room: String = Building.ROOMS[lives_in][0] if lives_in else str(one.data.get("room", ""))
		var name_of := one.called + (", apartment %s" % room if room else "")
		if Residents.has_id(one.data):
			one.say(HAS_ONE.pick_random() % name_of, "", 0.0)
		elif randf() < RUN:
			_runs_off(one, man)
			return
		else:
			one.say(HAS_NONE.pick_random() % name_of, "", 0.0)
	if _check.time < ASKED:
		return
	if not Residents.has_id(one.data):
		_check = {one = one, man = man, step = Step.QUESTION, time = 0.0, about = randi() % QUESTIONS.size(), said = 0, replied = 0}
		return
	if not takes_now(home_of(one)):
		_lists(one, man)
		return
	_goes_with(one, man)


## With them from now on: to the needle, or to the end of the line.
func _goes_with(one: Civilian, man: Soldier) -> void:
	_take_along(one, man)
	if _squad.test_kit.is_lost():
		_check = {one = one, man = _hands_for(man, one), step = Step.STRIP, time = 0.0}
		return
	var medic := _medic()
	var is_there := medic != null and medic.place == one.place and absf(medic.x - one.x) < MEDIC_NEAR
	if is_there and _squad.test_line.can_work() and not _squad.test_line.may_give(one.id_of()):
		with[one.id_of()].waited = true
		_squad._say("\"ID checks out. One test at a time. You're number %d in line. Stay with the doc.\"" % _squad.test_line.number_of(one.id_of()), man)
		_check = {}
		one.pose = ""
		return
	if is_there and _has_time(medic) and _squad.test_kit.is_with(medic):
		if medic != man:
			_squad._say("\"Resident, ID checks out. Your turn, Doc.\"", man)
		_check = {one = one, man = medic, step = Step.SAMPLE, time = 0.0}
		return
	if waits(one) and one.place != _squad.camp().place:
		_squad._say(WAITS_THERE.pick_random(), man)
		_check = {}
		one.pose = ""
		return
	_squad._say("\"You come with us. Stay close to me and keep quiet. The doc takes your blood at camp.\"" if medic else "\"You come with us. Stay close to me and keep quiet.\"", man)
	_check = {}
	one.pose = ""


## Somebody told them to come, and they walk up to him by themselves.
func goes_too(one: Civilian, man: Soldier) -> void:
	_go_along(one)
	_take_along(one, man)
	one.pose = ""
	if one.does == Soldier.Does.SLEEPS:
		one.start(Soldier.Does.STANDS)
	one.mind.senses.be_told(man.id_of(), man.place, man.x)


# --- one floor at a time ------------------------------------------------------------------------------------------------

## Where they live now, a key of Building.ROOMS, or "" for somebody without a home. That is what they tell the soldiers.
func home_of(one: Folk) -> String:
	var band := _game.alife.band_of(one)
	return band.home if band and Building.ROOMS.has(band.home) else ""


## Whoever lives there can come along at once: it is the turn of their floor, or it was, or the soldiers will never get there.
## The same for people without a home, and once there is only one soldier left (LastMan), who takes everybody.
func takes_now(room: String) -> bool:
	if room == "" or _squad.last_man.is_on():
		return true
	var number := _game.building.floor_of(Building.place(Building.ROOMS[room][1]))
	return number == _squad.sweep.evacuates() or not number in _squad.sweep.still_to_do()


func _words(one: Folk) -> Dictionary:
	var room: String = listed[one.id_of()].room
	return {name = one.called.get_slice(" ", one.called.get_slice_count(" ") - 1), room = Building.ROOMS[room][0], floor = _game.building.floor_of(Building.place(Building.ROOMS[room][1]))}


## Not their turn yet: they go home and wait there.
func _lists(one: Civilian, man: Soldier) -> void:
	var id := one.id_of()
	listed[id] = {name = one.called, room = home_of(one), until = _now() + STAYS_IN, missed = 0}
	_squad._say(LISTS.pick_random().format(_words(one)), man)
	one.say(LISTS_ANSWERS.pick_random(), "", 0.0)
	_sends_in(one, man)


func _sends_in(one: Civilian, man: Soldier) -> void:
	man.start(Soldier.Does.STANDS)
	one.mind.hears_of("evacuation", 0.8, "heard", man.id_of())
	_next_check[one.id_of()] = _now() + AGAIN / _game.clock.seconds_per_hour
	_check = {}
	_lives_on(one)


## One of them has somebody from the list in front of him. True when he does something about it.
func _minds_listed(one: Civilian, man: Soldier) -> bool:
	var about: Dictionary = listed[one.id_of()]
	about.room = home_of(one) if home_of(one) else about.room # they say so when they have moved
	if takes_now(about.room) or _game.alife.important.takes(one):
		_go_along(one)
		_check = {one = one, man = man, step = Step.LISTED, time = 0.0}
		return true
	var life := one.living()
	if _is_home(one) or not Building.short(one.place) in Building.HALLS.get(_game.building.floor_of(one.place), []) or life and life.job.get("deed", "") == "go_home":
		return false
	_go_along(one)
	about.until = _now() + STAYS_IN
	_face(man, one)
	_squad._say(CLEARS.pick_random().format(_words(one)), man)
	_sends_in(one, man)
	return true


func _calls_on(one: Civilian, man: Soldier) -> void:
	_face(man, one)
	man.start(Soldier.Does.STANDS)
	if not _check.has("said"):
		_check.said = true
		_squad._say(_game.alife.important.greets(one, man) if _game.alife.important.takes(one) else FROM_LIST.pick_random().format(_words(one)), man)
	if _check.time >= ANSWERS:
		_goes_with(one, man)


## Somebody on the list lives there, as far as they know.
func expects(room: String) -> bool:
	return _game.alife.important.expects(room) or listed.values().any(func(about: Dictionary) -> bool: return about.room == room)


func listed_on(number: int) -> Array:
	return listed.keys().filter(func(id: String) -> bool: return _game.building.floor_of(Building.place(Building.ROOMS[listed[id].room][1])) == number)


## One of them has knocked. Whoever is in there and hears it may open: everybody on the list, and others who have an ID and know
## that the soldiers take people out, or have the nerve.
func knocks(room: String, man: Soldier) -> void:
	_opens = {}
	var ids := []
	for one: Folk in _game.alife.alive():
		if not one is Civilian or Building.home_of(Building.short(one.place)) != room or not _would_open(one):
			continue
		var at: Array = Building.ROOMS[room]
		if not one.mind.senses.hears(Building.place(at[1]), at[2], Squad.KNOCK_LOUD, one.does == Soldier.Does.SLEEPS).is_empty():
			ids.append(one.id_of())
	if ids:
		_opens = {room = room, ids = ids, man = man, time = 0.0}
		_game.alife.person(ids[0]).say(OPENS.pick_random(), "", 0.0)


func _would_open(one: Civilian) -> bool:
	if one is Officer or one.is_robber() or has(one) or is_enemy(one) or not one.is_fit() or one.is_in_fight() or one.mind.senses.has(Mind.IT) or sent.has(one.id_of()):
		return false
	return listed.has(one.id_of()) or _game.alife.important.takes(one) or Residents.has_id(one.data) and (one.mind.believes("evacuation") or randf() < one.mind.nerve())


func is_opening(room: String) -> bool:
	return not _opens.is_empty() and _opens.room == room


func is_on_way_out(one: Folk) -> bool:
	return _is_opening(one) or _is_checked(one)


func _is_opening(one: Folk) -> bool:
	return not _opens.is_empty() and one.id_of() in _opens.ids


## They come out one after the other, and each of them goes along before the next one opens.
func _mind_door(delta: float) -> void:
	if _opens.is_empty():
		return
	var room: String = _opens.room
	_opens.time += delta if _check.is_empty() else 0.0
	_opens.ids = _opens.ids.filter(func(id: String) -> bool:
		var one := _game.alife.person(id)
		return one != null and one.is_out() and one.is_fit() and not one.mind.senses.has(Mind.IT) and Building.home_of(Building.short(one.place)) == room)
	var man: Soldier = _opens.man
	if _opens.ids.is_empty() and _check.is_empty():
		_opens = {}
		_squad.has_opened(room)
	elif _opens.time > OPENS_WITHIN or not man in _squad.men or not man.is_awake() or _squad.task != Squad.Task.SEARCH:
		for id: String in _opens.ids:
			_lives_on(_game.alife.person(id))
		_opens = {}


## From the bed or wherever they are to the door of the flat, and out.
func _comes_to_door(one: Civilian, delta: float) -> void:
	var at: Array = Building.ROOMS[_opens.room]
	if one.does == Soldier.Does.SLEEPS:
		one.start(Soldier.Does.STANDS)
	var inner := Building.behind(Building.short(one.place)) # on another storey, or in a closet
	if inner:
		if one.go(inner[2], Person.HURRIES, delta):
			one.enter(Building.place(inner[0]), inner[1])
		return
	if not one.go(at[3], Person.HURRIES, delta) or not _check.is_empty() or not _has_time(_opens.man):
		return
	var man: Soldier = _opens.man
	var hall := Building.place(at[1])
	if man.place != hall:
		return
	_go_along(one)
	_game.sounds.play_from(hall, _game.building.door_sound(one.place, hall), _game, at[2], 0.5)
	one.enter(hall, at[2] + BESIDE * (1.0 if man.x <= at[2] else -1.0))
	one.start(Soldier.Does.STANDS)
	_opens.ids.erase(one.id_of())
	if _game.alife.important.takes(one):
		_lists_important(one)
	_check = {one = one, man = man, step = Step.LISTED if listed.has(one.id_of()) else Step.HALT, time = 0.0}
	if _check.step == Step.HALT:
		_squad._shout(HALTS.pick_random(), man)


## Nobody came to the door. Once more later, and then they are off the list.
func nobody_at(room: String) -> void:
	for id: String in listed.keys():
		if listed[id].room == room:
			listed[id].missed += 1
			if listed[id].missed > 1:
				listed.erase(id)


## Hours went by at once, and the soldiers are on that floor now: whoever is on the list and at home is with them.
func collects(number: int) -> void:
	for id: String in listed_on(number):
		var one := _game.alife.person(id) as Civilian
		var man := _squad.leader()
		if one and man and one.is_out() and _is_home(one) and _is_free(one):
			_go_along(one)
			_take_along(one, man)
			settle(one)
		else:
			listed.erase(id)


## No ID, and off they go. That is all the soldiers need to see.
func _runs_off(one: Civilian, man: Soldier) -> void:
	_check = {}
	one.pose = ""
	one.say(RUNS_OFF.pick_random(), "", 0.0)
	wanted[one.id_of()] = true
	_game.alife.shoots_for(one, "ran", man)
	_squad._shout("\"Runner! Open fire!\"", man)
	_lives_on(one)
	_game.alife.band_of(one)._run_from(man)


## Somebody whom they want dead has got out of sight: the nearest of them goes after them, to where they were seen last.
## Shooting is up to Alife.soldiers_fight. True while that goes on.
func _hunt(delta: float) -> bool:
	for one: Folk in _game.alife.alive():
		if not is_enemy(one):
			continue
		var id := one.id_of()
		var best: Soldier
		var known := {}
		var stays := _squad.objectives.keeper() if _squad.men.size() > 1 and _squad.objectives.protects() else null
		var scout := _squad.sweep.scout()
		for man: Soldier in ([scout] if scout else []) + _squad.men: # the medic only when nobody else knows, and never away from people in the camp
			var his := man.mind.senses.last_known(id)
			if man != stays and his and his.at > _was_there.get(id, -INF) and _has_time(man) and not man.mind.senses.has(id) and man.mind.senses.since(id) < HUNTS_FOR and (best == null or his.at > known.at):
				best = man
				known = his
		if best == null:
			continue
		if not (_looks_round(best, delta) if best.place == known.place and (best == _hunter and _is_inside or absf(best.x - known.x) < TALKS * 0.5) else _runs_to(best, known.place, known.x, delta)):
			_was_there[id] = known.at
			continue
		_hunter = best
		for other in _squad._together():
			if other != best and _has_time(other):
				other.start(Soldier.Does.GUARDS)
		return true
	return _comes_out(delta)


## He is in the flat where somebody ran to: from the door to the other end of it.
func _looks_round(man: Soldier, delta: float) -> bool:
	_is_inside = Building.ROOMS.has(Building.home_of(Building.short(man.place)))
	if not _is_inside:
		return false
	var level := _game.place_called(man.place)
	var to := level.walk_from + 80.0 if _comes_from(man) > level.width / 2.0 else level.walk_to - 80.0
	if absf(man.x - to) < 8.0 or Walking.shut_between(_game, man.place, man.x, man.x + signf(to - man.x) * 50.0):
		return false
	if not Walking.open_ahead(_game, man.place, man.x, signf(to - man.x)):
		man.walk_to(to, Soldier.HURRIES, delta)
	return true


func _comes_from(man: Soldier) -> float:
	return Building.ROOMS[Building.home_of(Building.short(man.place))][3]


## Also through the door of a flat. False when there is no way.
func _runs_to(man: Soldier, place: String, x: float, delta: float) -> bool:
	if _squad.leads._can_get_to(man, place, x):
		_goes_after(man, place, x, Soldier.RUNS, delta)
		return true
	# Nobody who runs for it has the time to lock a door behind them.
	var feet := Walking.find(_game, man.place, man.x, place, x, [Building.home_of(Building.short(place))]) if man.place != place else []
	if feet.is_empty():
		return false
	var way: Array = feet[0]
	var level := _game.place_called(man.place)
	if man.walk_to(clampf(way[1], level.walk_from, level.walk_to), Soldier.RUNS, delta):
		_game.sounds.play_from(man.place, _game.building.door_sound(man.place, way[0]), _game, man.x, 0.4)
		_game.place_called(way[0])
		man.enter(way[0], way[2])
	return true


## Whoever ran after somebody into a flat goes back to the hall by the same door.
func _comes_out(delta: float) -> bool:
	_is_inside = false
	if _hunter == null:
		return false
	var room := Building.home_of(Building.short(_hunter.place))
	if not _hunter in _squad.men or not _has_time(_hunter) or not Building.ROOMS.has(room) or not _runs_to(_hunter, Building.place(Building.ROOMS[room][1]), Building.ROOMS[room][2], delta):
		_hunter = null
		return false
	return true


## Who, where, how long. Then a drop of blood on a strip, which knows at once whether somebody is one of them.
func _question(one: Civilian, man: Soldier) -> void:
	_face(man, one)
	var time: float = _check.time
	if _check.said < ASKS_AT.size() and time >= ASKS_AT[_check.said]:
		_squad._say(QUESTIONS[_check.about][_check.said], man)
		_check.said += 1
	if _check.replied < ANSWERS_AT.size() and time >= ANSWERS_AT[_check.replied]:
		one.say(REPLIES[_check.about][_check.replied], "", 0.0)
		_check.replied += 1
	if time < PRICKS:
		man.start(Soldier.Does.AIMS)
		return
	if not _check.has("since"):
		_check.since = time
		_squad._say("\"Quick test. Hold out your hand.\"", man)
	if time < PRICKS + READS:
		if time > PRICKS + READS * 0.5:
			_check.drawn = true
			man.start(Soldier.Does.TESTS)
		return
	man.start(Soldier.Does.STANDS)
	one.pose = ""
	_check = {}
	if one.memory.get("was_held", false):
		_is_positive(one, man)
		return
	_squad._say(GO_HOME, man)
	if _squad.supplies.feeds(one, man):
		_squad._say(TAKE_THIS.pick_random(), man)
	one.say(["Okay. Okay. I'm going.", "You can't just leave me here!"].pick_random(), "", 0.0)
	sent[one.id_of()] = {until = _now() + Detention.TO_GET_HOME, banned = _is_home(one)}
	_squad.found_someone = true
	_lives_on(one)


## What the soldiers know about those whom they sent home. They have to have seen it.
func _mind_sent() -> void:
	for id: String in sent:
		var one := _game.alife.person(id)
		if sent[id].banned:
			if one and not wanted.has(id) and not _is_home(one):
				for man in _squad.men:
					if man.is_awake() and man.mind.senses.has(id):
						wanted[id] = true
						_game.alife.shoots_for(one, "outside", man)
						_squad._shout("\"I told you to stay inside! Open fire!\"", man)
						break
			continue
		var home := one != null and _is_home(one) and _squad.men.any(func(man: Soldier) -> bool: return man.is_awake() and man.mind.senses.last_known(id).get("place", "") == one.place)
		sent[id].banned = home or _now() > sent[id].until


func _take_blood(one: Civilian, man: Soldier, delta: float) -> void:
	if not _check.has("since"):
		var to := one.x + ARM * (signf(man.x - one.x) if man.x != one.x else 1.0)
		if absf(man.x - to) > 6.0 and _check.time < 12.0:
			_goes(man, to, delta)
			return
		_check.since = _check.time
		_squad._say("\"%s, you're next. Sleeve up and hold still.\"" % _first(one) if with[one.id_of()].get("waited", false) else "\"Blood sample. Sleeve up and hold still.\"", man)
	_face(man, one)
	var gone: float = _check.time - _check.since
	if gone < DRAWS:
		_starts(man, Soldier.Does.DRAWS)
		return
	if not _check.has("drawn"):
		_check.drawn = true
		one.say(["Ow. Okay. Is that it?", "What are you looking for in there?"].pick_random(), "", 0.0)
	if gone < DRAWS + LOOKS:
		_starts(man, Soldier.Does.TESTS)
		return
	var about: Dictionary = with[one.id_of()]
	about.sampled = true
	about.result_at = _now() + TAKES
	_squad.supplies.feeds(one, man)
	_squad._say("\"Results in one hour. Wait here at the camp until then.\"", man)
	_starts(man, Soldier.Does.STANDS)
	one.pose = ""
	_check = {}


## No kit: a drop of blood on a strip, which knows at once.
func _strip(one: Civilian, man: Soldier, delta: float) -> void:
	if not _check.has("since"):
		var to := one.x + ARM * (signf(man.x - one.x) if man.x != one.x else 1.0)
		if absf(man.x - to) > 6.0 and _check.time < 12.0:
			_goes(man, to, delta)
			return
		_check.since = _check.time
		_squad._say("\"Quick test. Hold out your hand.\"", man)
	_face(man, one)
	var gone: float = _check.time - _check.since
	if gone < READS:
		if gone > READS * 0.5:
			_check.drawn = true
			_starts(man, Soldier.Does.TESTS)
		return
	_starts(man, Soldier.Does.STANDS)
	one.pose = ""
	_check = {}
	if one.memory.get("was_held", false):
		_is_positive(one, man)
		return
	with[one.id_of()].merge({sampled = true, result_at = _now(), clean = true}, true)
	_squad._say("\"%s, you're clean. Stay with me. You fly out with us.\"" % _first(one), man)
	_starts_work(one)


func _goes(man: Soldier, to: float, delta: float) -> void:
	if man is Folk:
		man.go(to, Person.WALKS, delta)
	else:
		man.walk_to(to, Soldier.WALKS, delta)


func _starts_work(one: Folk) -> void:
	if Medics.is_nurse(one):
		one.data.medic = true
		one.say("I'm a nurse. Give me your bandages, I'll look after your people.", "", 0.0)


func _tell_result(one: Civilian, man: Soldier) -> void:
	_face(man, one)
	if _check.time < LOOKS:
		_starts(man, Soldier.Does.TESTS)
		return
	_starts(man, Soldier.Does.STANDS)
	one.pose = ""
	_check = {}
	if not one.memory.get("was_held", false):
		with[one.id_of()].clean = true
		if one is Officer and _game.alife.withdrawal.stage != Withdrawal.Stage.OUT:
			proven[one.id_of()] = true
			_squad._say(COP_IS_CLEAN, man)
			_let_go(one)
			return
		if Medics.is_nurse(one):
			_squad._say("\"%s, you're clean. You ride with us.\"" % _first(one), man)
			_starts_work(one)
			return
		_squad._say("\"%s, you're clean. We'll take you up to the helicopter.\"" % _first(one), man)
		_squad.calls_back(man)
		one.say((["Copy. About time.", "Good to know."] if one is Officer else ["Thank you. Thank you.", "Oh, thank God."]).pick_random(), "", 0.0)
		return
	_is_positive(one, man)


func _is_positive(one: Civilian, man: Soldier) -> void:
	with.erase(one.id_of())
	infected[one.id_of()] = true
	_squad._shout("\"Positive! Step away from %s!\"" % ("her" if one.data.woman else "him"), man)
	one.say("No. No, I'm fine! Look at me! I'm fine!", "", 0.0)
	_lives_on(one)


func _face(man: Soldier, one: Folk) -> void:
	man.facing = signf(one.x - man.x) if one.x != man.x else man.facing


## By the first name, once they have said it.
func _first(one: Folk) -> String:
	return one.spoken_name()


# --- up to the helicopter ----------------------------------------------------------------------------------------------

## Whoever is clean goes up from the camp at once, one after the other, with one of the soldiers in front. The other one stays,
## and that is the medic as long as somebody else waits for a test. The last one of them has no time to wait for that.
func _walk_up(delta: float) -> void:
	for one: Folk in people(): # they came up with the team anyway
		if with[one.id_of()].clean and not is_up(one) and not Medics.is_nurse(one) and one.place == Squad.ROOF and (_up.is_empty() or _up.id != one.id_of()):
			with[one.id_of()].up = true
	if not _squad.task in [Squad.Task.CAMP, Squad.Task.CHECKPOINT]:
		if not _up.is_empty():
			_up.back = true
		return
	if _up.is_empty():
		if _is_quiet() and _check.is_empty() and _game.building.camp:
			_sets_out_up()
		return
	var man: Soldier = _up.man
	if not man in _squad.men or not man.is_awake():
		_up = {}
		return
	_up.time += delta
	if _up.back:
		var camp := _squad.camp() # it may have moved on meanwhile
		if _squad._travel(man, camp.place, camp.x - 60.0, Soldier.WALKS, delta) and man.place == camp.place:
			_up = {}
		return
	var one := _game.alife.person(_up.id)
	if one == null or not has(one) or not one.is_fit() or _up.time > UP_WITHIN + EACH_FLOOR * (26 - _squad.rests_on()):
		_up.back = true
		return
	if one.place != man.place and man.does != Soldier.Does.CLIMBS or one.place == man.place and absf(one.x - man.x) > STRAYS: # he waits for them
		if man.does != Soldier.Does.LANDS:
			man.start(Soldier.Does.STANDS)
			man.facing = signf(one.x - man.x) if one.place == man.place and one.x != man.x else man.facing
		return
	if _squad._travel(man, Squad.ROOF, RoofCamp.FIRE_AT + 60.0, Soldier.WALKS, delta) and man.place == Squad.ROOF and one.place == Squad.ROOF:
		with[one.id_of()].up = true
		_up.back = true
		_squad._say("\"Wait here by the fire. When we lift off, you're on board.\"", man)


func _sets_out_up() -> void:
	var camp: String = _squad.camp().place
	for one: Folk in people():
		var about: Dictionary = with[one.id_of()]
		if not about.clean or is_up(one) or Medics.is_nurse(one) or not one.is_fit() or one.does == Soldier.Does.SLEEPS or one.place != camp:
			continue
		for man in _squad.men:
			if _has_time(man) and man.place == one.place and man.mind.senses.has(one.id_of()) and (_squad.last_man.is_on() or not _squad.test_line.needs(man)):
				_up = {man = man, id = one.id_of(), time = 0.0, back = false}
				about.wanders = 0.0
				_squad._say("\"%s, on your feet. I'm taking you up to the helicopter.\"" % _first(one), man)
				return


## Around the oil drum, until the engine starts.
func _waits_at_fire(one: Folk, delta: float) -> void:
	if one.does == Soldier.Does.SLEEPS:
		one.waits_how = places.of(one.id_of(), true).how
	if one.does in [Soldier.Does.EATS, Soldier.Does.DRINKS, Soldier.Does.SLEEPS]:
		return
	var at := _spot_at_fire(one)
	if absf(one.x - at) > 6.0:
		one.go(at, Person.WALKS, delta)
		return
	if one.needs.levels.food < Person.EATS_BELOW and one.kit.rations > 0:
		one.start(Soldier.Does.EATS)
	elif one.needs.levels.water < Person.EATS_BELOW and one.kit.water > 0:
		one.start(Soldier.Does.DRINKS)
	elif Person.is_in(one.schedule[0], _game.clock.hour):
		one.start(Soldier.Does.SLEEPS)
	elif one.does != Soldier.Does.LISTENS:
		one.start(Soldier.Does.LISTENS)
	one.waits_how = places.of(one.id_of(), true).how
	one.facing = places.of(one.id_of(), true).side


func _spot_at_fire(one: Folk) -> float:
	return places.of(one.id_of(), true).x


# --- keeping them together ----------------------------------------------------------------------------------------------

## Whoever sees somebody go round a corner knows where to go. That holds for the soldiers, for those behind them and for
## whoever the soldiers are after.
func _mind_ways() -> void:
	for one: Soldier in _squad.everybody() + _game.alife.alive().filter(func(other: Folk) -> bool: return has(other) or sent.has(other.id_of()) or is_enemy(other)):
		var id := one.id_of()
		var was: Array = _places.get(id, [])
		if was and was[0] != one.place and was[0] and one.place:
			Senses.saw_leave(_game, id, was[0], was[1], one.place, one.x)
		_places[id] = [one.place, one.x]


## Whoever strays is called, and fetched if that does not help. True while the team waits for that.
func _look_after(delta: float) -> bool:
	for one: Folk in people():
		var about: Dictionary = with[one.id_of()]
		var man := _leads(one)
		if about.get("escorted", false): # whoever leads them waits for them, see Withdrawal
			continue
		if waits(one): # only who is in the camp himself can miss them there
			man = _keeps_watch(one) if about.get("there", false) else null
		if man == null or not man in _squad.men or not one.is_fit() or walks_up(man):
			continue
		about.calls_in = maxf(0.0, about.get("calls_in", 0.0) - delta)
		var sees: bool = _squad.men.any(func(other: Soldier) -> bool: return other.is_awake() and other.place == one.place and other.mind.senses.has(one.id_of())) or _is_vouched_for(one)
		var strays: bool = sees and about.get("wanders", 0.0) > 0.0 and (one.place != man.place or absf(one.x - man.x) > (TALKS if about.get("goes", false) else STRAYS)) # whoever is on his way to them goes all the way
		if sees and not strays:
			about.missed = 0.0
			about.goes = false
			about.fetched = false
			continue
		if man.does in [Soldier.Does.SLEEPS, Soldier.Does.CLIMBS, Soldier.Does.LANDS] or _game.medics.uses(man):
			continue
		about.missed = about.get("missed", 0.0) + delta
		if not strays and about.missed < MISSED:
			continue
		if about.missed > GIVES_UP:
			_squad._say("\"%s is gone. We move on.\"" % _first(one), man)
			_let_go(one)
			continue
		_fetch(one, man, about, delta)
		return true
	return false


## The last one of a long line stands out of a soldier's sight in a dark hall, but whoever walks before them says that they are there.
func _is_vouched_for(one: Folk) -> bool:
	return people().any(func(other: Folk) -> bool:
		return other != one and other.place == one.place and other.is_awake() and other.mind.senses.has(one.id_of()) and _squad.men.any(func(man: Soldier) -> bool: return man.is_awake() and man.place == other.place and man.mind.senses.has(other.id_of())))


func _fetch(one: Folk, man: Soldier, about: Dictionary, delta: float) -> void:
	for other in _squad._together():
		if other != man and _has_time(other):
			other.start(Soldier.Does.GUARDS)
	if about.calls_in <= 0.0:
		about.calls_in = CALLS_EVERY
		_squad._shout(BACK.pick_random() % _first(one), man)
		_say_loud(man)
		_is_called(one, man)
	var known: Dictionary = man.mind.senses.last_known(one.id_of())
	if about.missed < FETCHES_AFTER or known.is_empty() or not _has_time(man):
		man.start(Soldier.Does.STANDS)
		if known and known.place == man.place and known.x != man.x:
			man.facing = signf(known.x - man.x)
		return
	about.goes = true
	if known.place == man.place and absf(known.x - man.x) < TALKS + 6.0:
		man.start(Soldier.Does.STANDS)
		if one.place == man.place and man.mind.senses.has(one.id_of()) and not about.get("fetched", false):
			about.fetched = true
			about.wanders = 0.0
			_squad._say("\"I can't protect you over there. You stay next to me. Clear?\"", man)
			one.say(COMES_BACK.pick_random(), "", 0.0)
		return
	_goes_after(man, known.place, known.x, Soldier.HURRIES, delta)


## A call is a sound like any other: they have to hear it, the others in the building do too, and so does the thing.
func _say_loud(man: Soldier) -> void:
	_game.alife.noise(man.place, man.x, CALL_LOUD, man, false, "voice")
	_game.mimic.hear_people(man.place, man.x, CALL_LOUD)


func _is_called(one: Folk, man: Soldier) -> void:
	var senses := one.mind.senses
	var heard := senses.hears(man.place, man.x, CALL_LOUD, one.does == Soldier.Does.SLEEPS)
	if heard.is_empty():
		return
	if not senses.has(man.id_of()):
		senses.notice(man.id_of(), man.place, man.x)
	var about: Dictionary = with[one.id_of()]
	about.lost = 0.0
	if about.get("wanders", 0.0) <= 0.0:
		return
	about.called = about.get("called", 0) + 1
	if about.called > 1 or randf() > one.data.temper:
		about.wanders = 0.0
		one.say(COMES_BACK.pick_random(), "", 0.0)
	else:
		one.say(NOT_YET.pick_random(), "", 0.0)


# --- every frame, for those who come along ------------------------------------------------------------------------------

## In place of what they would do by themselves, see Band.run.
func live(one: Folk, delta: float) -> void:
	var band := _game.alife.band_of(one)
	if band.wants != Band.Wants.REST or not band.goal.is_empty():
		band.living.stop()
		band.want(Band.Wants.REST)
	one.kneels = false
	one.waits_how = ""
	if _climbs(one, delta):
		return
	if not _check.is_empty() and _check.man == one: # she has the needle
		return
	if _is_checked(one):
		_is_looked_at(one as Civilian, delta)
		return
	if _is_opening(one):
		_comes_to_door(one as Civilian, delta)
		return
	var about: Dictionary = with[one.id_of()]
	if one.place == Squad.ROOF and (_squad.task == Squad.Task.BOARD and not _game.flight.shuttles and (about.clean or _squad.test_kit.is_lost()) or _squad.seats.calls_in(one)):
		if one.go(_door_spot(one), Person.RUNS, delta) and proves(one, delta) and one.go(_squad.door_x(), Person.RUNS, delta):
			if _squad.seats.has_seat(one):
				_squad.seats.takes()
				_flies(one)
			else:
				_let_go(one)
		return
	var shield := _shield(one)
	if shield and (one.mind.senses.has(Mind.IT) or shield.is_in_fight()):
		_get_behind(one, shield, delta)
		return
	if is_up(one) and one.place == Squad.ROOF:
		_waits_at_fire(one, delta)
		return
	if waits(one):
		_waits_in_camp(one, about, delta)
		return
	about.there = false
	var man := _leads(one)
	if man:
		_follow(one, man, about, delta)


# --- waiting in the camp -------------------------------------------------------------------------------------------------

## Nobody gets to the helicopter without a finished test that was clean, whoever it is. The survivor has Screening for that.
func may_go_up(one: Folk) -> bool:
	return with.get(one.id_of(), {}).get("clean", false) or proven.has(one.id_of())


## They stay in the camp, or go there by themselves, whatever the soldiers are at. Only these follow a soldier: whoever is
## being walked up, whoever has a clean test when the team leaves, and whoever they found and who cannot get to the camp alone.
func waits(one: Folk) -> bool:
	var about: Dictionary = with.get(one.id_of(), {})
	if about.is_empty() or about.get("escorted", false) and not _leaves_now() or is_up(one) or not _up.is_empty() and not _up.back and _up.id == one.id_of():
		return false
	if _leaves_now():
		return not about.clean
	if _game.alife.important.walks_behind(one, about.get("man")):
		return false
	if not _game.building.camp: # they look round before they set it up
		var man := _leads(one)
		return not about.clean and man != null and _is_above(man.place)
	return one.place == _squad.camp().place or _finds_camp(one, about)


## They go up to the helicopter, all of them.
func _leaves_now() -> bool:
	return _squad._packs or _squad.task in [Squad.Task.HOLD, Squad.Task.BOARD, Squad.Task.POST, Squad.Task.ALONE] or _squad.task == Squad.Task.FALL_BACK and not _squad._to_camp


func _is_above(place: String) -> bool:
	return place == Squad.ROOF or _game.building.floor_of(place) > 26


## On foot, as long as they know a way. Looked up once for each place they are in.
func _finds_camp(one: Folk, about: Dictionary) -> bool:
	var camp := _squad.camp()
	var key := "%s %s" % [one.place, camp.place]
	if about.get("camp_from", "") != key:
		about.camp_from = key
		about.finds_camp = not Walking.find(_game, one.place, one.x, camp.place, camp.x, _game.alife.following.opens(one)).is_empty()
	return about.finds_camp


func _settles_at(one: Folk) -> void:
	one.waits_how = _how_in_camp(one)
	if one.waits_how != "stands":
		one.facing = places.of(one.id_of()).side


## Only while the line stands there do the first ones in it stay on their feet.
func _how_in_camp(one: Folk) -> String:
	var how: String = places.of(one.id_of()).how
	return "stands" if _in_line(one) or one is Officer and how == "hugs" else how


func _in_line(one: Folk) -> bool:
	return not with[one.id_of()].clean and _squad.test_line.stands_there(one.place) and _squad.test_line.is_at_table(one.id_of())


## Where they wait: in line while there is one and it is soon their turn, else at a place of their own.
func _camp_spot(one: Folk) -> Array:
	var camp := _squad.camp()
	if not with[one.id_of()].clean and _squad.test_line.stands_there(camp.place):
		return [camp.place, _squad.test_line.spot_of(one.id_of())]
	return [camp.place, places.of(one.id_of()).x]


## At the door of the helicopter, or behind the others who still have to show that they are clean.
func _door_spot(one: Folk) -> float:
	if may_go_up(one):
		return _squad.door_x()
	var before := 0
	for other: Folk in people():
		if other == one:
			break
		before += int(other.place == Squad.ROOF and not may_go_up(other))
	return _squad.door_x() - EACH * before


## So far behind the soldier, one after the other, and on the far side of them where the hall ends.
func _beside(man_x: float, side: float, from: float, which: int, level: Level) -> float:
	var room := man_x - level.walk_from - 12.0 if side < 0.0 else level.walk_to - 12.0 - man_x
	var fit := maxi(0, int(floorf((room - from) / EACH)) + 1) if room >= from else 0
	if which >= fit:
		return clampf(man_x - side * (from + EACH * (which - fit)), level.walk_from + 12.0, level.walk_to - 12.0)
	return man_x + side * (from + EACH * which)


## The one who sees after them there, or null while everybody is out.
func _keeps_watch(one: Folk) -> Soldier:
	var best: Soldier
	for man in _squad.men:
		if man.is_awake() and man.place == _squad.camp().place and (best == null or absf(man.x - one.x) < absf(best.x - one.x)):
			best = man
	return best


func _waits_in_camp(one: Folk, about: Dictionary, delta: float) -> void:
	var camp := _squad.camp()
	if not _game.building.camp or _leaves_now(): # it is gone, and so are they
		about.alone = about.get("alone", 0.0) + delta / _game.clock.seconds_per_hour
		if about.alone > WAITS_ALONE:
			_let_go(one)
			return
	else:
		about.alone = 0.0
	if one.place != camp.place:
		if one.does in [Soldier.Does.SLEEPS, Soldier.Does.EATS, Soldier.Does.DRINKS]:
			one.start(Soldier.Does.STANDS)
		if _go_to(one, camp.place, camp.x, Person.HURRIES, delta): # no way there any more
			about.camp_from = ""
			if one.does != Soldier.Does.LISTENS:
				one.start(Soldier.Does.LISTENS)
		return
	about.there = true
	if one.does == Soldier.Does.SLEEPS:
		_settles_at(one)
		return
	var man := _keeps_watch(one)
	if man and _wander(one, man, about, delta):
		return
	var at := _camp_spot(one)
	if absf(one.x - at[1]) > (3.0 if one.does == Soldier.Does.WALKS else 14.0) and not one.does in [Soldier.Does.EATS, Soldier.Does.DRINKS]:
		one.go(at[1], Person.WALKS, delta)
		return
	_waits(one, man)
	_settles_at(one)


## Whoever leaves the camp for doors, a look round or a trail tells them, once each time.
func _tells_to_stay() -> void:
	var trail := _squad.leads.is_on()
	if _squad.task in [Squad.Task.CAMP, Squad.Task.CHECKPOINT] and not trail:
		_has_told = false
		return
	if _has_told or _squad.task != Squad.Task.SEARCH and not trail or _squad._says_wait > 0.0 or _leaves_now() or not _game.building.camp:
		return
	var man := _squad.leads.follower() if trail else _squad.leader()
	if man == null or man.place != _squad.camp().place or not man.is_awake():
		return
	var there := people().filter(func(one: Folk) -> bool: return one.place == man.place and waits(one) and one.is_awake() and one.mind.senses.has(man.id_of()))
	if there.is_empty():
		return
	_has_told = true
	var other := _squad._partner(man)
	var is_kept := other != null and other.place == man.place and other.is_awake()
	if trail and _squad.leads.now.get("who", "") == "it":
		_squad._say(HUNTS, man)
	else:
		_squad._say(STAYS_WITH.pick_random() % other.surname() if is_kept else STAYS.pick_random(), man)
	there[0].say(STAYS_ANSWERS.pick_random(), "", 0.0)


# --- the same test for everybody ------------------------------------------------------------------------------------------

## Whoever came to the roof by themselves is sent down into the line by the pilot. Police who go with the soldiers have their turn
## when nobody else waits, and go back to work after it.
func _sends_for_test(delta: float) -> void:
	_sends_in_s -= delta
	if _sends_in_s > 0.0 or not _game.building.camp or not _is_quiet() or not _squad.test_line.can_work() or _leaves_now():
		return
	_sends_in_s = LOOKS
	var pilot := _squad.pilot
	var medic := _squad.screening.tester()
	for one: Folk in _game.alife.alive():
		if one.place == Squad.ROOF and pilot.is_out() and pilot.is_awake() and pilot.place == Squad.ROOF and _may_check(one) and pilot.mind.senses.has(one.id_of()):
			if not Residents.has_id(one.data):
				_squad._say(NO_CARD[0], pilot)
				sent[one.id_of()] = {until = _now() + Detention.TO_GET_HOME, banned = false}
				_lives_on(one)
				continue
			_go_along(one)
			_take_along(one, _squad.leader())
			_squad._say(DOWN_FIRST.pick_random() % _first(one), pilot)
		elif one is Officer and _game.alife.ascent.has_joined and one.place == medic.place and absf(one.x - medic.x) < MEDIC_NEAR and not has(one) and not may_go_up(one) and one.is_fit() and one.does != Soldier.Does.SLEEPS and not one.is_in_fight() and not one.is_talking() \
				and medic.mind.senses.has(one.id_of()) and _now() >= _next_check.get(one.id_of(), -INF) and _squad.test_line.is_free() and _squad.test_line.waiting().is_empty() and _squad.takes_samples():
			_go_along(one)
			with[one.id_of()] = {sampled = false, result_at = 0.0, clean = false, man = medic}
			_squad._say(COPS_TOO.pick_random(), medic)
			return


## Whoever has a clean test and is on their own up here belongs to them again, as soon as one of them sees it.
func _minds_tested(delta: float) -> void:
	_looks_for_tested -= delta
	if _looks_for_tested > 0.0 or proven.is_empty():
		return
	_looks_for_tested = LOOKS
	for one: Folk in _game.alife.alive():
		if one.place != Squad.ROOF or not proven.has(one.id_of()) or not _may_fly(one):
			continue
		var by: Array = _squad.everybody().filter(func(man: Soldier) -> bool: return man.is_out() and man.is_awake() and man.place == Squad.ROOF and man.mind.senses.has(one.id_of()))
		if by:
			_go_along(one)
			with[one.id_of()] = {sampled = true, result_at = _now(), clean = true, man = _squad.leader(), up = true}
			_squad._say(CLEARED.pick_random() % _first(one), by[0])


## Without a kit. Call every frame while they stand at the door. True once they may get in.
func proves(one: Folk, delta: float) -> bool:
	if may_go_up(one):
		return true
	if is_enemy(one) or not one is Civilian or not _squad.test_kit.is_lost():
		return false
	var id := one.id_of()
	if not _strips.has(id):
		_strips[id] = 0.0
		var by: Soldier = _squad.pilot
		for man in _squad.men:
			if man.place == Squad.ROOF and man.is_awake() and man.is_out():
				by = man
		_squad._say(AT_CRAFT.pick_random(), by)
	_strips[id] += delta
	if _strips[id] < READS:
		_pose(one as Civilian, "gives_arm")
		return false
	_strips.erase(id)
	(one as Civilian).pose = ""
	one.start(Soldier.Does.STANDS)
	if one.memory.get("was_held", false):
		infected[id] = true
		with.erase(id)
		_squad._shout("\"Positive! Step away from the helicopter!\"", _squad.pilot)
		_lives_on(one)
		return false
	proven[id] = true
	if with.has(id):
		with[id].clean = true
	return true


func _is_looked_at(one: Civilian, delta: float) -> void:
	var man: Soldier = _check.man
	if _check.step == Step.HALT or _check.step == Step.QUESTION and not _check.has("since"):
		if absf(man.x - one.x) > TALKS + 20.0 and _check.time > ANSWERS and not one.go(man.x + TALKS * signf(one.x - man.x), Person.WALKS, delta):
			return
		_pose(one, "hands_up")
	elif _check.has("since") and not _check.has("drawn"):
		_pose(one, "gives_arm")
	else:
		_pose(one, "")
	one.facing = signf(man.x - one.x) if man.x != one.x else one.facing


func _pose(one: Civilian, pose: String) -> void:
	var does := Soldier.Does.WORKS if pose else Soldier.Does.LISTENS
	if one.does != does or one.pose != pose:
		one.start(does)
		one.pose = pose


## The nearest of them with a gun whom they see, or null.
func _shield(one: Folk) -> Soldier:
	var best: Soldier
	for man in _squad.everybody():
		if man.is_awake() and man.is_out() and man.place == one.place and one.mind.senses.has(man.id_of()) and (best == null or absf(man.x - one.x) < absf(best.x - one.x)):
			best = man
	return best


## The soldier between them and it, and low.
func _get_behind(one: Folk, man: Soldier, delta: float) -> void:
	var it := one.mind.senses.last_known(Mind.IT)
	var side := signf(man.x - it.x) if it and it.place == one.place and it.x != man.x else -man.facing
	var level := _game.place_called(one.place)
	var to := _beside(man.x, side, SHELTERS, _number(one), level)
	if absf(one.x - to) > 30.0 or one.does == Soldier.Does.WALKS and absf(one.x - to) > 4.0:
		one.go(to, Person.RUNS, delta)
		return
	if one.does != Soldier.Does.LISTENS:
		one.start(Soldier.Does.LISTENS)
	one.kneels = true
	one.facing = -side


func _number(one: Folk) -> int:
	return with.keys().find(one.id_of())


func _follow(one: Folk, man: Soldier, about: Dictionary, delta: float) -> void:
	var sees := _game.alife.following.keeps_up(one, man)
	if one.does == Soldier.Does.SLEEPS: # somebody shakes them when they leave
		if man.place == one.place and absf(man.x - one.x) < 340.0:
			return
		one.start(Soldier.Does.STANDS)
	if sees:
		about.lost = 0.0
		if _wander(one, man, about, delta):
			return
		if not about.clean and _squad.test_line.stands_there(one.place):
			_stands_in_line(one, man, delta)
			return
		var gap := absf(man.x - one.x)
		var side := signf(one.x - man.x) if one.x != man.x else -1.0
		var spot := _beside(man.x, side, BEHIND, _number(one), _game.place_called(one.place))
		if signf(spot - man.x) != side: # the hall ends behind the soldier
			if absf(one.x - spot) > (4.0 if one.does == Soldier.Does.WALKS else 14.0):
				one.go(spot, Person.WALKS, delta)
			else:
				_waits(one, man)
			return
		var wants := absf(spot - man.x)
		var goes := one.does == Soldier.Does.WALKS
		if gap > wants + (4.0 if goes else SLACK):
			if one.does in [Soldier.Does.EATS, Soldier.Does.DRINKS]:
				one.start(Soldier.Does.STANDS)
			one.go(man.x - signf(man.x - one.x) * wants, Person.RUNS if gap > RUNS_FROM else (Person.HURRIES if gap > HURRIES_FROM else Person.WALKS), delta)
		else:
			_waits(one, man)
		return
	about.lost = about.get("lost", 0.0) + delta
	var to := _game.alife.following.search(one, man, delta)
	if to:
		if _go_to(one, to[0], to[1], Person.HURRIES, delta) and (one.place != to[0] or absf(one.x - to[1]) > Following.NEAR):
			_game.alife.following.cannot_get_there(one)
		elif one.place == to[0] and absf(one.x - to[1]) <= 1.5 and one.does != Soldier.Does.LISTENS:
			one.start(Soldier.Does.LISTENS)
		return
	if _game.building.camp and _squad.task != Squad.Task.POST: # they were told where that is
		var camp := _squad.camp()
		if not _go_to(one, camp.place, camp.x, Person.HURRIES, delta):
			return
	if one.does != Soldier.Does.LISTENS:
		one.start(Soldier.Does.LISTENS)
	if fmod(about.lost, 9.0) < delta and one is Civilian and not one is Officer:
		one.say(["Where are you? Hello?", "Wait! Don't leave me here!", "Doc? Anybody?"].pick_random(), "", 0.0)
		_game.alife.noise(one.place, one.x, CALL_LOUD, one, false, "voice")
		_game.mimic.hear_people(one.place, one.x, CALL_LOUD)
		for other in _squad.men:
			if other.is_awake() and other.mind.senses.hears(one.place, one.x, CALL_LOUD):
				other.mind.senses.notice(one.id_of(), one.place, one.x)


## Beside the table, one behind the other, and a step on whenever somebody is done.
func _stands_in_line(one: Folk, man: Soldier, delta: float) -> void:
	var at := _squad.test_line.spot_of(one.id_of())
	if absf(one.x - at) > (3.0 if one.does == Soldier.Does.WALKS else 14.0) and not one.does in [Soldier.Does.EATS, Soldier.Does.DRINKS]:
		one.go(at, Person.WALKS, delta)
		return
	_waits(one, man)
	one.waits_how = _how_in_camp(one)


## In the camp they eat, drink and sleep, and sit on the floor for the rest of the time.
func _waits(one: Folk, man: Soldier) -> void:
	if with[one.id_of()].get("escorted", false): # nobody eats or lies down on the way
		if one.does != Soldier.Does.LISTENS:
			one.start(Soldier.Does.LISTENS)
		return
	if one.does in [Soldier.Does.EATS, Soldier.Does.DRINKS, Soldier.Does.SLEEPS]:
		return
	if _squad.hears_intercom() and (man == null or man.does != Soldier.Does.WALKS or waits(one)):
		if one.needs.levels.food < Person.EATS_BELOW and one.kit.rations > 0:
			one.start(Soldier.Does.EATS)
			return
		if one.needs.levels.water < Person.EATS_BELOW and one.kit.water > 0:
			one.start(Soldier.Does.DRINKS)
			return
		if Person.is_in(one.schedule[0], _game.clock.hour):
			one.start(Soldier.Does.SLEEPS)
			return
	if one.does != Soldier.Does.STANDS:
		one.start(Soldier.Does.STANDS)
		one.facing = signf(man.x - one.x) if man and man.x != one.x else one.facing


## Nobody stands still for hours. True while they are off somewhere.
func _wander(one: Folk, man: Soldier, about: Dictionary, delta: float) -> bool:
	if one is Officer or about.get("escorted", false):
		return false
	if about.get("wanders", 0.0) > 0.0:
		about.wanders -= delta
		if man.place != one.place or _squad.is_wary():
			about.wanders = 0.0
		if about.wanders > 0.0:
			if one.go(about.to, Person.WALKS, delta) and one.does != Soldier.Does.LISTENS:
				one.start(Soldier.Does.LISTENS)
			return true
		return false
	if not _squad.is_waiting() or man.does == Soldier.Does.WALKS or one.does != Soldier.Does.STANDS:
		return false
	about.wanders_in = about.get("wanders_in", randf_range(WANDERS.x, WANDERS.y)) - delta * (KEEPS_PLACE if not about.sampled and _squad.test_line.holds_camp() else 1.0)
	if about.wanders_in > 0.0:
		return false
	about.erase("wanders_in")
	wanders_off(one)
	return about.get("wanders", 0.0) > 0.0


func wanders_off(one: Folk) -> void:
	var about: Dictionary = with[one.id_of()]
	var level := _game.place_called(one.place)
	for side: float in [1.0, -1.0] if randf() < 0.5 else [-1.0, 1.0]:
		var to := one.x + side * randf_range(330.0, 450.0)
		if to > level.walk_from + 30.0 and to < level.walk_to - 30.0 and places.is_free(one, to) and Walking.shut_between(_game, one.place, one.x, to) == null:
			about.to = to
			about.wanders = WANDERS_FOR
			about.called = 0
			one.say(WANDERS_OFF.pick_random(), "", 0.0)
			return


# --- on the way ----------------------------------------------------------------------------------------------------------

## On foot, and along the soldiers' ropes. True once there, and when there is no way.
func _go_to(one: Folk, to: String, x: float, speed: float, delta: float) -> bool:
	if one.place == to and Walking.shut_between(_game, to, one.x, x) == null:
		return one.go(x, speed, delta)
	var way := _next_way(one, to, x)
	if way.is_empty():
		return true
	var level := _game.place_called(one.place)
	if not one.go(clampf(way[1], level.walk_from, level.walk_to), speed, delta):
		return false
	_game.place_called(way[0])
	if _squad._is_rope(way[0], one.place):
		with[one.id_of()].rope = [way[0], way[2], 0.0]
		return false
	if way[3] == Building.Way.DOOR:
		_game.sounds.play_from(one.place, _game.building.door_sound(one.place, way[0]), _game, one.x, 0.4)
	one.enter(way[0], way[2])
	return false


func _next_way(one: Folk, to: String, x: float) -> Array:
	var rope := _game.alife.withdrawal.rope_from(one, to)
	if rope:
		return rope
	var about: Dictionary = with[one.id_of()]
	var key := "%s %s" % [one.place, to]
	if about.get("key", "") != key or about.way.is_empty():
		about.key = key
		var feet := Walking.find(_game, one.place, one.x, to, x, _game.alife.following.opens(one))
		if feet:
			about.way = feet[0]
		else:
			var found := _squad._way_to(_squad._walks(one.place, one.x), to, x)
			about.way = found[2] if found else []
	return about.way


func _climbs(one: Folk, delta: float) -> bool:
	var about: Dictionary = with.get(one.id_of(), {})
	if not about.has("rope"):
		return false
	var rope: Array = about.rope
	rope[2] += delta
	if one is Civilian:
		_pose(one, "climb")
	if rope[2] >= CLIMBS:
		about.erase("rope")
		one.enter(rope[0], rope[1])
		one.start(Soldier.Does.STANDS)
		if one is Civilian:
			one.pose = ""
		_game.sounds.play_from(one.place, "cloth", _game, one.x, 0.5)
		_game.hint_from(one.place, one.x, 0.4)
	return true


# --- coming and going ----------------------------------------------------------------------------------------------------

## They drop what they were at.
func _go_along(one: Folk) -> void:
	_game.alife.custody.drop(one)
	var band := _game.alife.band_of(one)
	band.living.stop()
	band.want(Band.Wants.REST)
	if band.living.is_shut_in():
		band.living.take_down_at_once()


func _take_along(one: Folk, man: Soldier) -> void:
	with[one.id_of()] = {sampled = false, result_at = 0.0, clean = false, man = man}
	listed.erase(one.id_of())
	_squad.seats.notes(one.id_of())
	_squad.found_someone = true
	_game.alife.social.did(man, "rescued", one)
	_game.event_log.note("saved", "%s goes with the soldiers" % one.called, one.place)


## Police who fly out with the team, after a test that was clean.
func takes_officer(one: Officer) -> void:
	_go_along(one)
	with[one.id_of()] = {sampled = true, result_at = _now(), clean = true, man = _squad.leader()}


func _let_go(one: Folk) -> void:
	if with.get(one.id_of(), {}).get("clean", false): # they do not have to do that again
		proven[one.id_of()] = true
	with.erase(one.id_of())
	_next_check[one.id_of()] = _now() + AGAIN / _game.clock.seconds_per_hour
	_lives_on(one)


## Back to their own way of living, at once.
func _lives_on(one: Folk) -> void:
	one.kneels = false
	if one is Civilian:
		one.pose = ""
	var band := _game.alife.band_of(one)
	if band == null or band.living == null or not one.is_fit():
		return
	one.start(Soldier.Does.STANDS)
	band.want(Band.Wants.REST)
	band.living.choose()


func _flies(one: Folk) -> void:
	with.erase(one.id_of())
	flown.append(one.called)
	_game.event_log.note("saved", "%s is flown out" % one.called, one.place)
	_game.alife.remove(one)


## The helicopter is off. Whoever is up there with a clean test is in it, the others are on their own again. `unseen` means that
## hours went by at once: there was time enough to bring up everybody who had passed, and to fly twice.
func leave(unseen := false) -> void:
	_check = {}
	_opens = {}
	_up = {}
	boards_all() # before the others are on their own: whoever still waits for a test does not get in like that
	for one: Folk in people():
		if with[one.id_of()].clean and (unseen or one.place == Squad.ROOF and _squad.seats.has_seat(one)):
			_squad.seats.takes()
			_flies(one)
		else:
			_let_go(one)
	with.clear()


## Residents who came up to the roof by themselves run for it as well before it lifts off, if they have proven that they are clean.
func boards_all() -> void:
	for one: Folk in _game.alife.alive():
		if one.place == Squad.ROOF and may_board(one) and may_go_up(one):
			_flies(one)


func _may_fly(one: Folk) -> bool:
	return one is Civilian and not one is Officer and one.is_fit() and one.living() != null and one.living().escape.counts() and not has(one) and not is_enemy(one)


func may_board(one: Folk) -> bool:
	return _may_fly(one) and one.is_awake() \
		and _next_check.get(one.id_of(), -INF) <= _now() # the soldiers have just sent them home


## They climb in while it stands there with the engine running.
func boards(one: Folk) -> void:
	_flies(one)


## Beside the others, wherever those live now: after hours that went by at once, and in a game that was loaded.
func settle(one: Folk) -> void:
	if is_up(one):
		one.enter(Squad.ROOF, _spot_at_fire(one))
		one.waits_how = places.of(one.id_of(), true).how
		one.facing = places.of(one.id_of(), true).side
		return
	if waits(one) and _game.building.camp:
		var at := _camp_spot(one)
		one.enter(at[0], at[1])
		_settles_at(one)
		with[one.id_of()].there = true
		return
	var man := _leads(one)
	if man == null or man.place == "":
		return
	var level := _game.place_called(man.place)
	one.enter(man.place, _beside(man.x, -1.0, BEHIND, _number(one), level))
	one.mind.senses.be_told(man.id_of(), man.place, man.x)


func to_save() -> Dictionary:
	var kept := {}
	for id: String in with:
		kept[id] = {sampled = with[id].sampled, result_at = with[id].result_at, clean = with[id].clean, up = with[id].get("up", false), escorted = with[id].get("escorted", false)}
	return {with = kept, infected = infected.duplicate(), wanted = wanted.duplicate(), sent = sent.duplicate(true), listed = listed.duplicate(true), flown = flown.duplicate(), proven = proven.duplicate()}


func from_save(kept: Dictionary) -> void:
	with = kept.get("with", {}).duplicate(true)
	infected = kept.get("infected", {}).duplicate()
	wanted = kept.get("wanted", {}).duplicate()
	sent = kept.get("sent", {}).duplicate(true)
	listed = kept.get("listed", {}).duplicate(true)
	_opens = {}
	_up = {}
	flown = kept.get("flown", []).duplicate()
	proven = kept.get("proven", {}).duplicate()
	_strips.clear()
	_has_told = false
	_check = {}
	for one: Folk in people():
		one.data.medic = one.data.medic or _is_their_nurse(one)
	_settles = not with.is_empty()
