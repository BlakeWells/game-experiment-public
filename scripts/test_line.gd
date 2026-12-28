class_name TestLine
extends RefCounted
## Who waits for a blood test (`game.squad.test_line`). The box does one sample at a time, so everybody else stands in line
## beside the table: whom the soldiers saw first is first (SeatList), and the survivor is one of them. Nobody flies without it:
## police and whoever comes to the roof by themselves stand in the same line. The medic stays there and guards whoever
## waits, while the other one goes on with the rest. See TestKit for the box, Screening for the survivor's test and Rescue for
## that of the residents.
##
## The survivor may walk off. When it is their turn somebody knocks at their door, and the box waits an hour for them. Then
## the next one has their turn, and they are at the end of the line. Whom the soldiers like may ask to go first.
##
## A convert may stand in the line as well, with somebody's ID. It cannot give blood. What it does about that depends on how
## clever it is: see `_mind_false`.

const PLAYER := "player"
const FALSE_ONES := "convert:"
## Hours that the box waits for the survivor.
const PATIENCE := 1.0
## Pixels between the table and the first in line, and between two of them.
const FIRST := 64.0
const EACH := 50.0
## How well the soldiers have to think of somebody who wants to go first.
const FAVOUR := 0.4
## Seconds between two looks at all of this.
const LOOKS := 0.5
## How likely a convert goes along with the soldiers who see it, and hours until it thinks about that again.
const JOINS := 0.6
const JOINS_AGAIN := 6.0
## From this intelligence on it has the patience for a line, slips away before its turn, and picks its moment.
const JOINS_FROM := 2
const SLIPS_FROM := 3
const PICKS_FROM := 4
## Seconds until it shows its ID, until they let it in, and between two things it says.
const SHOWS := 2.6
const LET_IN := 6.0
const MUTTERS := Vector2(18.0, 40.0)

const HAS_ONE := ["Sure, here's my ID. I'm {whole}, from {wrong}.", "Here it is. I'm {name}, I live in {wrong}."]
const CALM := ["Do you know how long this takes?", "It's nice and warm here, with so many people.", "I don't mind waiting. I have time."]
const NERVOUS := ["Does it hurt? I don't like needles.", "How much blood do they take?", "You can go first if you want. Really, go ahead."]
const SLIPS := ["I forgot something at home. I'll be right back.", "Did somebody call me? I'll go and have a look."]

## Everybody who waits for the needle, by id, the first one first.
var order: Array[String] = []
## Whose turn it is, since which hour, and whether somebody has knocked at the survivor's door for that.
var turn := ""
var turn_from := 0.0
var has_knocked := false
## When the survivor was told that it would be their turn, or -1.
var told_turn := -1.0
var _looks_in := 0.0
var _game: Game
var _squad: Squad


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad


func _now() -> float:
	return _game.traces.now()


# --- what others ask ----------------------------------------------------------------------------------------------

## Everybody who waits, as it is now.
func waiting() -> Array[String]:
	for id: String in _squad.rescue.with:
		if not _squad.rescue.with[id].sampled and not id in order:
			order.append(id)
	order.assign(order.filter(_still_waits))
	_squad.seats.sort(order)
	return order


func _still_waits(id: String) -> bool:
	if id == PLAYER:
		return _squad.screening.stage in [Screening.Stage.DUE, Screening.Stage.AGAIN] and _squad.outlaw == ""
	if id.begins_with(FALSE_ONES):
		var one := _game.alife.who_is(id) as Convert
		return one != null and one.is_out() and one.does == Convert.Does.WAITS
	return _squad.rescue.with.has(id) and not _squad.rescue.with[id].sampled


func has(id: String) -> bool:
	return id in waiting()


## Nobody can be tested without a kit, or without somebody who can use it.
func can_work() -> bool:
	return _squad.is_out() and not _squad.test_kit.is_lost() and _squad.screening.tester().is_awake()


func is_free() -> bool:
	return not _squad.test_kit.is_running()


## Where whoever has the needle can get at them. The survivor counts for as long as the box waits for them.
func _can_come(id: String) -> bool:
	if id == PLAYER:
		return turn != PLAYER or _now() - turn_from < PATIENCE
	var man := _squad.screening.tester()
	var one := _game.alife.who_is(id) as Person
	return one != null and one.is_out() and one.place == man.place and man.mind.senses.last_known(id).get("place", "") == man.place


## Hours until the phone says that it should be the survivor's turn, or below zero.
func calls_in() -> float:
	return told_turn - _now() if told_turn >= 0.0 and has(PLAYER) else -1.0


## How many go before that one.
func ahead_of(id: String) -> int:
	var many := 0
	if turn == id:
		return 0
	if turn and turn != id and turn in waiting() and _squad.seats.at(turn) > _squad.seats.at(id):
		many = 1 # the needle is for that one already
	for other in waiting():
		if other == id:
			break
		if _can_come(other):
			many += 1
	return many


## The needle is for that one now.
func may_give(id: String) -> bool:
	return is_free() and ahead_of(id) == 0 and (id == PLAYER or _squad.takes_samples())


## About how many hours it takes until then.
func hours_until(id: String) -> float:
	return maxf(0.0, _squad.test_kit.hours_left()) + ahead_of(id) * Screening.TAKES


## The number in line, for whoever asks.
func number_of(id: String) -> int:
	return ahead_of(id) + 1


## Somebody waits at the table, for the needle or for what the box says, so the camp stays where it is.
func holds_camp() -> bool:
	return can_work() and _squad.screening.tester() in _squad.men and (_squad.test_kit.is_busy() or not waiting().is_empty())


## The helicopter waits for a sample that is in the box, but not for the whole line: when their three days are over, or
## something has run out, whoever has not given blood goes home until they are back (Squad._sends_home).
func holds_craft() -> bool:
	return _squad.screening.is_going_on() or can_work() and _squad.test_kit.is_busy()


## With nobody else there it is the medic's job to watch the hall for them.
func guards(man: Soldier) -> bool:
	return man == _squad.screening.tester() and holds_camp() and not _squad.men.any(func(other: Soldier) -> bool: return other != man and other.is_out() and other.is_awake() and other.place == man.place)


## He cannot leave them alone, unless it is only that one who is left.
func needs(man: Soldier, but := "") -> bool:
	return man == _squad.screening.tester() and can_work() and (_squad.test_kit.is_running() or waiting().any(func(id: String) -> bool: return id != but))


## Where that one stands, counted from the table. Whoever has given blood stands behind those who wait.
func spot_of(id: String) -> float:
	var which := _in_front().find(id)
	if which < 0:
		return _squad.rescue.places.of(id).x
	var hall: Array = Checkpoint.of(_squad.rests_on())
	var level := _game.place_called(hall[0])
	return clampf(Checkpoint.table_x(_squad.rests_on()) + FIRST + EACH * which, level.walk_from + 12.0, level.walk_to - 12.0)


func is_at_table(id: String) -> bool:
	return id in _in_front()


func _in_front() -> Array:
	return waiting().filter(func(other: String) -> bool: return other != PLAYER).slice(0, WaitingPlaces.IN_LINE)


## They stand in line: the one with the needle is at the checkpoint, and so are they.
func stands_there(place: String) -> bool:
	return holds_camp() and _squad.task in [Squad.Task.CAMP, Squad.Task.CHECKPOINT, Squad.Task.SEARCH, Squad.Task.ESCORT, Squad.Task.CHECK] and place == _squad.camp().place and _squad.screening.tester().place == place and _squad._base().place == place


# --- the survivor -------------------------------------------------------------------------------------------------

## Asked for the test while somebody else has the box, or was there first.
func joins(id: String, first := false) -> void:
	if not id in order:
		order.append(id)
	if first or not _squad.seats.seen.has(id):
		_squad.seats.moves(id, first)
	if id == PLAYER:
		told_turn = _now() + hours_until(PLAYER)
		_squad.screening.note_turn(told_turn)


func leaves(id: String) -> void:
	order.erase(id)
	if turn == id:
		turn = ""
	if id == PLAYER:
		told_turn = -1.0
		has_knocked = false


## In his words.
func in_words() -> String:
	var number := number_of(PLAYER)
	var hours := hours_until(PLAYER)
	var when := "Not long now" if hours <= 0.25 else ("About one hour" if hours <= 1.0 else "About %d hours" % ceili(hours))
	return "The box takes one sample at a time. You're %s. %s. Wait here or at home. When it's your turn we knock, and we wait one hour." % ["next" if number == 1 else "number %d in line" % number, when]


## There is somebody to get past.
func can_ask_to_skip() -> bool:
	return has(PLAYER) and ahead_of(PLAYER) > 0


## Only for those whom they like. The others in line do not like it at all.
func skips() -> bool:
	if clampf(_game.factions.all.military.standing + _squad.screening.tester().mind.opinions.of(PLAYER) / 100.0, -1.0, 1.0) < FAVOUR:
		return false
	for id in waiting():
		var one := _game.alife.person(id)
		if one and _can_come(id):
			one.mind.opinions.remember("slight", PLAYER)
	order.erase(PLAYER)
	turn = ""
	joins(PLAYER, true)
	return true


## Right in front of whoever has the needle.
func _is_here() -> bool:
	var man := _squad.screening.tester()
	return man.is_out() and man.is_awake() and _squad._sees_survivor(man)


## The door of the survivor's flat, once somebody should knock there: a key of Building.ROOMS, or "".
func door_to_knock() -> String:
	if turn != PLAYER or has_knocked or _now() - turn_from > PATIENCE or _squad.men.size() < 2 or _is_here():
		return ""
	var room := Building.short(Game.APARTMENT)
	return room if Building.ROOMS.has(room) else ""


## The door where he is going to say so.
var at_door := ""


## He has knocked, or they talked at the door: from now on they wait an hour.
func knocked() -> void:
	has_knocked = true
	turn_from = _now()


# --- every frame --------------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	_looks_in -= delta
	if _looks_in > 0.0:
		return
	_looks_in = LOOKS
	if not can_work():
		turn = ""
		return
	waiting()
	if turn and (not turn in order or turn != PLAYER and not _can_come(turn)):
		turn = ""
	if turn == PLAYER and _now() - turn_from >= PATIENCE:
		_misses_turn()
	if turn == "" and is_free():
		for id in waiting():
			if _can_come(id):
				_begin_turn(id)
				break
	if turn == PLAYER and _is_here() and _squad.task in [Squad.Task.CAMP, Squad.Task.CHECKPOINT, Squad.Task.SEARCH]:
		if not has_knocked and Conversation.current(_game) == null:
			knocked()
			_squad._say("\"%s, you're next. Come to me when you're ready.\"" % str(_squad.cleared.get("name", "You")).get_slice(" ", 0), _squad.screening.tester())


func _begin_turn(id: String) -> void:
	turn = id
	turn_from = _now()
	has_knocked = false


## An hour, and nobody came. With nobody else there they keep their place, but nobody waits for them any more.
func _misses_turn() -> void:
	if not order.any(func(id: String) -> bool: return id != PLAYER and _can_come(id)):
		leaves(PLAYER)
		return
	_squad.seats.moves(PLAYER, false)
	turn = ""
	has_knocked = false
	told_turn = _now() + hours_until(PLAYER)
	_squad._say("\"No show. Next in line.\"", _squad.screening.tester())


## Hours went by at once: whoever was next gave blood as soon as the box was free.
func skip(hours: float) -> void:
	if not can_work():
		return
	var free := maxf(_now() - hours, _now() + _last_result())
	if turn == PLAYER and turn_from < _now() - hours + 0.02: # they were waiting for the survivor already
		if turn_from + PATIENCE > _now():
			return
		free = maxf(free, turn_from + PATIENCE)
		_misses_turn()
	while free < _now():
		var next := ""
		for id: String in waiting().duplicate():
			if not id.begins_with(FALSE_ONES):
				next = id
				break
			_slips_off(_game.alife.who_is(id) as Convert)
		if next == "":
			break
		if next != PLAYER:
			var about: Dictionary = _squad.rescue.with[next]
			about.sampled = true
			about.result_at = free + Screening.TAKES
			free += Screening.TAKES
			continue
		if free + PATIENCE > _now():
			_begin_turn(PLAYER)
			turn_from = free
			break
		if waiting().all(func(id: String) -> bool: return id == PLAYER or id.begins_with(FALSE_ONES)):
			leaves(PLAYER)
			break
		_squad.seats.moves(PLAYER, false)
		told_turn = _now() + hours_until(PLAYER)
		free += PATIENCE


## From now until the box was or will be free, in hours. May be long ago.
func _last_result() -> float:
	var last := -INF
	if _squad.screening.stage == Screening.Stage.WAITS:
		last = _squad.screening.ready_in()
	for about: Dictionary in _squad.rescue.with.values():
		if about.sampled and not about.clean:
			last = maxf(last, about.result_at - _now())
	return last


# --- one of them who is none ---------------------------------------------------------------------------------------

static func wits_of(one: Convert) -> int:
	if not one.memory.has("wits"):
		one.memory.wits = clampi(roundi(Cast.of("convert", "intelligence")) + randi_range(-1, 2), 1, Stats.MOST)
	return one.memory.wits


## It has seen one of the soldiers, and he has seen it. A clever one shows an ID and goes along. True when it does.
func takes_in(one: Convert, man: Soldier) -> bool:
	if one is TurnedSoldier or not man in _squad.men or _now() < one.memory.get("joins_at", -INF) or wits_of(one) < JOINS_FROM:
		return false
	if not man.mind.senses.has(one.id_of()) or man.mind.knows_face(one.id_of()) or not _squad.rescue._has_time(man) or not can_work() or one.place != man.place or _game.building.floor_of(one.place) != _squad.rests_on():
		return false
	one.memory.joins_at = _now() + JOINS_AGAIN
	if randf() > JOINS:
		return false
	one.memory.line = {since = 0.0, man = man.id_of(), said = 0, mutters = randf_range(MUTTERS.x, MUTTERS.y)}
	one.start(Convert.Does.WAITS)
	_squad._shout(Rescue.HALTS.pick_random(), man)
	_squad.rescue._say_loud(man)
	return true


## In place of what it does otherwise, see Convert.live.
func lives(one: Convert, delta: float) -> void:
	var about: Dictionary = one.memory.get("line", {})
	if about.is_empty() or not can_work() or _squad.is_wary() or _game.building.floor_of(one.place) != _squad.rests_on():
		_slips_off(one)
		return
	about.since += delta
	var man := _game.alife.who_is(about.man) as Soldier
	if about.since < LET_IN:
		one._play("idle")
		if man and man.place == one.place and man.x != one.x:
			one.facing = signf(man.x - one.x)
		if about.said == 0 and about.since > SHOWS:
			about.said = 1
			_game.speech.say(HAS_ONE.pick_random().format(one.words()), one)
		return
	if about.said == 1:
		about.said = 2
		if not one.id_of() in order:
			order.append(one.id_of())
		if man:
			_squad._say("\"ID checks out. Get in line at the table. You're number %d.\"" % number_of(one.id_of()), man)
	if _mind_false(one):
		return
	var camp := _squad.camp()
	if one.go(camp.place, spot_of(one.id_of()), Person.WALKS, delta):
		one._play("idle")
		one.facing = -1.0
	about.mutters -= delta * (2.5 if _is_nervous(one) else 1.0)
	if about.mutters <= 0.0:
		about.mutters = randf_range(MUTTERS.x, MUTTERS.y)
		_game.speech.say((NERVOUS if _is_nervous(one) else CALM).pick_random(), one)


## The needle comes nearer.
func _is_nervous(one: Convert) -> bool:
	return one.id_of() in order and hours_until(one.id_of()) < Screening.TAKES / 2.0


## A dull one stands there until it is called and then goes for whoever holds the needle. A clever one is gone before that. The
## cleverest also sees when only one of them is left to guard the others, and then it does not wait. True when it is over.
func _mind_false(one: Convert) -> bool:
	var id := one.id_of()
	var wits := wits_of(one)
	var man := _squad.screening.tester()
	if wits >= PICKS_FROM and one.mind.senses.has(man.id_of()) and absf(man.x - one.x) < Convert.LEAPS_FROM * 2.0 and not _others_seen_by(one, man):
		_attacks(one, man)
		return true
	if wits >= SLIPS_FROM:
		if _is_nervous(one) and hours_until(id) < Screening.TAKES / 8.0:
			_game.speech.say(SLIPS.pick_random(), one)
			_slips_off(one)
			return true
	elif turn == id and one.mind.senses.has(man.id_of()):
		_squad._say("\"You're next. Sleeve up and hold still.\"", man)
		_attacks(one, man)
		return true
	return false


func _others_seen_by(one: Convert, man: Soldier) -> bool:
	return _squad.men.any(func(other: Soldier) -> bool: return other != man and one.mind.senses.since(other.id_of()) < 20.0)


func _attacks(one: Convert, man: Soldier) -> void:
	leaves(one.id_of())
	one.memory.erase("line")
	one.open_up(man)


func _slips_off(one: Convert) -> void:
	leaves(one.id_of())
	one.memory.erase("line")
	one.memory.joins_at = _now() + JOINS_AGAIN
	one.asks_from = _now() + 0.5
	one._goal = []
	one.start(Convert.Does.ROAMS)


## The survivor has caught one in the line: it said where it lives, or did not stand the light, or they saw its face.
func false_one_known() -> Convert:
	for id in waiting():
		if id.begins_with(FALSE_ONES):
			var one := _game.alife.who_is(id) as Convert
			if one.said_where() or one.memory.get("blinked", false) or one.memory.get("known", false):
				return one
	return null


## They look at it once more, with the guns up. That is enough.
func warn() -> void:
	var one := false_one_known()
	if one == null:
		return
	var id := one.id_of()
	for man: Soldier in _squad.everybody():
		if man.is_awake() and man.place == one.place:
			man.mind.learn("faces", 1.0)
			man.mind.remember_face(id)
	_game.factions.all.military.feel(0.3)
	_attacks(one, _squad.screening.tester())


# --- coming and going ----------------------------------------------------------------------------------------------

func start_over() -> void:
	order.clear()
	turn = ""
	has_knocked = false
	told_turn = -1.0


func to_save() -> Dictionary:
	return {order = order.duplicate(), turn = turn, turn_from = turn_from, has_knocked = has_knocked, told_turn = told_turn}


func from_save(kept: Dictionary) -> void:
	start_over()
	order.assign(kept.get("order", []))
	turn = kept.get("turn", "")
	turn_from = kept.get("turn_from", 0.0)
	has_knocked = kept.get("has_knocked", false)
	told_turn = kept.get("told_turn", -1.0)
