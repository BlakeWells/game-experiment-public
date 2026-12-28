class_name Withdrawal
extends RefCounted
## The police give up their base (`game.alife.withdrawal`). Until the soldiers whom they called over their radio have found them
## they patrol and hold floor 20, see Duty.holds_floor. Then they radio each other, come back to the base and go up together with the
## soldiers: first to the checkpoint for the blood test, like everybody, and from there to the helicopter, where they wait for
## their flight. From the moment they leave they are among those whom Rescue looks after; `escorted` in there marks who still
## walks behind the soldier that leads them (`guide`).
##
## They do not leave while one of them is down, for HURT_FOR hours at the most, or before the soldiers have a checkpoint. When they
## have to go without somebody, one of them stays there too, and both follow later. Whoever is with the survivor stays there
## until the survivor sends them back. Residents at the base and in the cells come along. What the soldiers see through does not.
##
## Without a radio nothing of this happens: after a flare nobody knows about them.

enum Stage {NONE, HOLDS, GATHERS, MOVES, OUT}

## Hours that they wait for somebody who cannot walk, and how many when the one who fetches them has left the medic alone.
const HURT_FOR := 2.0
const HURT_FOR_ONE := 0.4
## Seconds until everybody has to be at the base, and until the guide goes on without those who fell behind on the way.
const GATHERS_FOR := 150.0
const WAITS := 45.0
## So near to the guide they are together.
const NEAR := 620.0
const LOOKS := 1.5
## Hours that all of it takes while nobody watches.
const TAKES := 1.0
const NOTE := "nypd_gone"

const TO_ALL := "All units, {me}. The Navy is here. Back to the base. We all go up to their helicopter."
const TO_DETECTIVE := "Detective, {me}. The soldiers are here, and they take us up to their helicopter. Come to the base and walk with us, or meet us at their checkpoint on floor {floor}."
const WAITS_FOR := ["{who} is down. We don't leave without {who}. Give us some time.", "\"Copy. We hold here until {who} can walk.\""]
const NOT_YET := "\"NYPD, our checkpoint upstairs isn't set up yet. We hold here with you until it is.\""
const WITHOUT := "We can't wait any longer. {stays} stays with {who}. Both of you follow as soon as you can."
const GUESTS := "Everybody else too. You get a blood test up there. If it's clean, you fly."
const CELLS := "Cells are open. You come along, and you get tested like everybody else."
const GOES := "\"That's everybody. Stay behind me, guns up. Checkpoint first, blood test, then the helicopter.\""
const THERE := ["\"{me}. {count} from NYPD are with us. Put them in line.\"", "\"Copy. One hour each. Then up to the helicopter.\""]
const LATER := "{me} here. I'm on my way up to you."
const LEFT := "We went up with the soldiers. Their checkpoint is on floor {floor}, at the elevator. Their helicopter is on the roof. They test your blood, and whoever is clean flies out."

var stage := Stage.NONE
var _for := 0.0
## Since when they wait for somebody who is down, or -1, and whether they have said it.
var _since := -1.0
var _has_said := false
var _says_camp := false
var _looks_in := 0.0
var _passed := 0.0
var _behind := 0.0
var _ways := {}
## What is still to be said: [[who, line, over the radio too], ...].
var _lines := []
var _pause := 0.0
## Where the guide went up on a rope: {place: way}.
var _ropes := {}
var _game: Game


func _init(game: Game) -> void:
	_game = game


# --- what others ask ----------------------------------------------------------------------------------------------------------------

## The soldier they follow, or null.
func guide() -> Soldier:
	var squad := _game.squad
	if squad.vanguard.is_on():
		return squad.vanguard.first()
	return squad.leader() if squad.men and squad.is_out() else null


## Whoever came down for them stays where he is until they are ready.
func holds_guide() -> bool:
	return stage in [Stage.HOLDS, Stage.GATHERS]


func is_moving() -> bool:
	return stage == Stage.MOVES


func is_escorted(one: Folk) -> bool:
	return _game.squad.rescue.with.get(one.id_of(), {}).get("escorted", false)


func escorted() -> Array:
	return _game.squad.rescue.people().filter(is_escorted)


## Those who are still far from the guide.
func behind(man: Soldier) -> Array:
	return escorted().filter(func(one: Folk) -> bool: return not one.does in [Soldier.Does.DOWN, Soldier.Does.DEAD] and (one.place != man.place or absf(one.x - man.x) > NEAR))


## For the console and the pages about people.
func words() -> Array:
	return ["Going up with the soldiers", "The soldiers are here. The police leave their base and fly out with them"]


# --- every frame -------------------------------------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	var squad := _game.squad
	_speaks(delta)
	if stage == Stage.NONE:
		if _may_begin():
			_begins()
		elif _game.alife.police_radio.are_coming() and _game.alife.door_rounds.is_secure(Police.FLOOR): # through every door of their floor, again and again
			_game.alife.door_rounds.again(Police.FLOOR)
		return
	if squad.task == Squad.Task.AWAY: # they are gone, and whoever is still here is on their own again
		_is_over()
		return
	_for += delta
	_looks_in -= delta
	if _looks_in > 0.0 and stage != Stage.MOVES:
		return
	_looks_in = LOOKS
	var man := guide()
	match stage:
		Stage.HOLDS:
			if _is_too_late(): # no time left for a test
				stage = Stage.OUT
			elif man and _is_ready(man):
				_gathers(man)
		Stage.GATHERS:
			_tells_where(man)
			if man == null:
				_lets_go()
			elif behind(man).is_empty() or _for > GATHERS_FOR:
				_goes(man)
		Stage.MOVES: _moves(man, delta)
		Stage.OUT: _takes_late()


func _may_begin() -> bool:
	return _game.alife.ascent.has_joined and _game.alife.police_radio.stage == PoliceRadio.Stage.WORKS and _game.alife.police_radio.has_contact and guide() != null and not _game.alife.police_radio.officers().is_empty()


## The helicopter is about to leave, and nobody has an hour left for a test.
func _is_too_late() -> bool:
	var squad := _game.squad
	return squad._packs or squad.task == Squad.Task.BOARD or squad.task == Squad.Task.FALL_BACK and not squad._to_camp


func _begins() -> void:
	stage = Stage.HOLDS
	_for = 0.0
	_since = -1.0
	_has_said = false
	_says_camp = false
	_passed = 0.0


func _is_over() -> void:
	stage = Stage.NONE
	_game.alife.ascent.has_joined = false
	_game.alife.police_radio.has_met = false


## Those of them who cannot walk now.
func _down() -> Array:
	return _game.alife.police_radio.officers().filter(func(one: Officer) -> bool: return one.does in [Soldier.Does.DOWN, Soldier.Does.HELD, Soldier.Does.FALLS])


func _is_ready(man: Soldier) -> bool:
	if not _game.building.camp:
		if not _says_camp:
			_says_camp = true
			_game.squad._say(NOT_YET, man)
		return false
	var down := _down()
	if down.is_empty():
		return true
	var now := _game.traces.now()
	if _since < 0.0:
		_since = now
	if not _has_said:
		_has_said = true
		var by := _chief(man)
		if by:
			_game.speech.exchange([[by, WAITS_FOR[0].replace("{who}", down[0].surname())], [man, WAITS_FOR[1].replace("{who}", down[0].surname())]])
	return now - _since > (HURT_FOR if _game.squad.vanguard.is_on() else HURT_FOR_ONE)


## Who speaks for them: whoever stands beside the guide, else anybody who is up.
func _chief(man: Soldier) -> Officer:
	var up := _game.alife.police_radio.officers().filter(func(one: Officer) -> bool: return one.is_fit())
	for one: Officer in up:
		if man and one.place == man.place:
			return one
	return up[0] if up else null


## Everybody who can come now. Beside somebody who is down the nearest one stays.
func _free() -> Array:
	var all := _game.alife.police_radio.officers().filter(func(one: Officer) -> bool: return one.is_out() and one.does != Soldier.Does.DEAD and not one in _down())
	for hurt: Officer in _down():
		var near := _carer(hurt)
		if near:
			all.erase(near)
	return all.filter(func(one: Officer) -> bool: return not _game.squad.rescue.has(one) and not _game.alife.partners.has(one) and not one.is_in_fight())


func _carer(hurt: Officer) -> Officer:
	var best: Officer
	for one: Officer in _game.alife.police_radio.officers():
		if one.is_fit() and one.place == hurt.place and not _game.squad.rescue.has(one) and (best == null or absf(one.x - hurt.x) < absf(best.x - hurt.x)):
			best = one
	return best


# --- all of them to the base ------------------------------------------------------------------------------------------------------------

func _gathers(man: Soldier) -> void:
	stage = Stage.GATHERS
	_for = 0.0
	var by := _chief(man)
	if by == null: # none of them can walk, or lives
		_lets_go()
		_game.squad.vanguard.recall()
		return
	_on_air(by, _fill(TO_ALL, by))
	if _game.alife.holding.is_colleague():
		_on_air(by, _fill(TO_DETECTIVE, by))
	var down := _down()
	if down:
		var near := _carer(down[0])
		if near:
			_lines.append([by, WITHOUT.replace("{who}", down[0].surname()).replace("{stays}", near.surname()), false])
	_opens_cells(by)
	for one: Officer in _free():
		_takes(one, man)
	var others := _others()
	if others:
		_lines.append([by, GUESTS, false])
	for one: Folk in others:
		_takes(one, man)
	_game.event_log.note("radio", "The police leave their base and go up with the soldiers", man.place)


## Over their own radios, and aloud where they stand.
func _on_air(by: Officer, line: String) -> void:
	_lines.append([by, line, true])


## One line after the other, so that each of them can be read.
func _speaks(delta: float) -> void:
	_pause -= delta
	if _lines.is_empty() or _pause > 0.0:
		return
	var next: Array = _lines.pop_front()
	if not is_instance_valid(next[0]) or not next[0].is_out() or not next[0].is_awake() or next[0].is_in_fight():
		return
	_game.speech.say(next[1], next[0])
	if next[2] and _game.level.scene_file_path != next[0].place:
		_game.handsets.comes_out(Handsets.POLICE, next[1], next[0])
	_pause = Speech.how_long(next[1]) + 0.4


func _fill(line: String, by: Person) -> String:
	return line.replace("{me}", by.surname()).replace("{floor}", str(_game.squad.rests_on()))


func _home() -> String:
	return Building.place(_game.alife.ascent.home())


## Whoever was taken in at the base, and the night guard, who hears them call on his floor.
func _others() -> Array:
	var rescue := _game.squad.rescue
	return _game.alife.alive().filter(func(one: Folk) -> bool:
		if not one is Civilian or one is Officer or not one.is_awake() or not one.is_fit() or (one as Civilian).is_robber() or rescue.has(one) or rescue.is_enemy(one) or _game.alife.partners.has(one) or one.is_in_fight():
			return false
		return one in _game.alife.custody.guests() or one is NightGuard and _game.building.floor_of(one.place) == _game.building.floor_of(_home()))


## A person comes along. The soldiers see at once what is none, and that one stays behind its bars.
func _opens_cells(by: Officer) -> void:
	var holding := _game.alife.holding
	var opened := false
	for id: String in holding.inside.keys():
		var one: Object = _game.alife.who_is(id)
		if one == null or one is Convert:
			continue
		holding.lets_out(one, by)
		opened = true
	if opened:
		_lines.append([by, CELLS, false])


func _takes(one: Folk, man: Soldier) -> void:
	var rescue := _game.squad.rescue
	var clean: bool = rescue.proven.has(one.id_of())
	if one.does == Soldier.Does.SLEEPS:
		one.start(Soldier.Does.STANDS)
	rescue._go_along(one)
	rescue.with[one.id_of()] = {sampled = clean, result_at = _game.traces.now(), clean = clean, man = man, escorted = stage in [Stage.GATHERS, Stage.MOVES]}
	rescue.listed.erase(one.id_of())
	rescue.sent.erase(one.id_of())
	_game.squad.seats.notes(one.id_of())
	one.mind.senses.be_told(man.id_of(), man.place, man.x)


## The guide says over the radio where he is.
func _tells_where(man: Soldier) -> void:
	if man == null:
		return
	for one: Folk in escorted():
		if one.does == Soldier.Does.SLEEPS:
			one.start(Soldier.Does.STANDS)
		if one.is_awake() and not one.mind.senses.has(man.id_of()):
			one.mind.senses.be_told(man.id_of(), man.place, man.x)


# --- up ---------------------------------------------------------------------------------------------------------------------------------------

func _goes(man: Soldier) -> void:
	stage = Stage.MOVES
	_for = 0.0
	_behind = 0.0
	_ways.clear()
	_ropes.clear()
	_game.squad._say(GOES, man)
	var at := Police.note_spot(_game, _hall()) if _hall() else 0.0
	if at:
		_game.left_notes.leave(NOTE, _hall(), at, "Note of the police", _game.left_notes.signed(LEFT.replace("{floor}", str(_game.squad.rests_on())), "NYPD"))
	_game.squad.vanguard.leads()


func _hall() -> String:
	var home := Building.short(_home())
	return Building.place(Building.ROOMS[home][1]) if Building.ROOMS.has(home) else ""


## How long the guide has been waiting for those who fell behind. True while he should.
func waits_for_them(man: Soldier, delta: float) -> bool:
	if behind(man).is_empty():
		_behind = 0.0
		return false
	_behind += delta
	return _behind < WAITS


## Where nobody has been yet nothing is in the way, as far as Walking can tell. So all of it is built before he believes it.
func _finds(man: Soldier, to: String, x: float) -> Array:
	var found := []
	for i in 5:
		found = Walking.find(_game, man.place, man.x, to, x)
		var is_new := false
		for way: Array in found:
			if not _game.is_loaded(way[0]):
				_game.place_called(way[0])
				is_new = true
		if not is_new:
			break
	return found


## He takes a rope, and they come up on it after him, whether there are stairs to that floor or not.
func climbs(man: Soldier, way: Array) -> void:
	if is_moving() and man == guide():
		_ropes[man.place] = way


func rope_from(one: Folk, to: String) -> Array:
	var way: Array = _ropes.get(one.place, []) if is_moving() and is_escorted(one) else []
	return way if way and _game.building.floor_of(way[0]) <= _game.building.floor_of(to) else []


## Whoever leads them or walks behind them takes the stairs, like the others, and no rope while there is a way without. The next step
## of it, see Building.ways, or [].
func way_on_foot(man: Soldier, to: String, x: float) -> Array:
	if not is_moving() or man.place == to or man.does == Soldier.Does.CLIMBS or not (_game.squad.vanguard.has(man) or not _game.squad.vanguard.is_on() and man in _game.squad._together()):
		return []
	var key := "%s %s" % [man.place, to]
	if _ways.get(man.look, [""])[0] != key:
		var found := _finds(man, to, x)
		_ways[man.look] = [key, found[0] if found else []]
	return _ways[man.look][1]


func _moves(man: Soldier, _delta: float) -> void:
	if man == null:
		_lets_go()
		return
	if fmod(_for, LOOKS) < _delta:
		_tells_where(man)
	var camp: String = _game.squad.camp().place
	var rescue := _game.squad.rescue
	if _game.squad.vanguard.is_on() and not _game.squad.vanguard.is_leading(): # called off
		_lets_go()
		return
	for one: Folk in escorted():
		if one.place == camp:
			rescue.with[one.id_of()].erase("escorted")
	if escorted().is_empty() or man.place == camp and not waits_for_them(man, _delta):
		_says_there(man)
		_lets_go()


func _says_there(man: Soldier) -> void:
	var many := _game.squad.rescue.people().filter(func(one: Folk) -> bool: return one is Officer).size()
	if many == 0:
		return
	_game.squad._say(THERE[0].replace("{me}", man.surname()).replace("{count}", RadioTalk.count(many)), man)
	var medic := _game.squad.called("james")
	if medic and medic != man and medic.has_hand_free():
		_game.speech.exchange([[medic, THERE[1]]])


## From now on they find their way to the checkpoint by themselves, and wait there like everybody else.
func _lets_go() -> void:
	for about: Dictionary in _game.squad.rescue.with.values():
		about.erase("escorted")
	stage = Stage.OUT
	_for = 0.0


## Whoever was hurt, stayed with somebody or was with the survivor, and can come now.
func _takes_late() -> void:
	var squad := _game.squad
	if _is_too_late() or not _game.building.camp or squad.men.is_empty():
		return
	for one: Officer in _free():
		if one.is_awake() and one.does != Soldier.Does.SLEEPS:
			_takes(one, squad.leader())
			_on_air(one, LATER.replace("{me}", one.surname()))


# --- hours at once, and keeping it -----------------------------------------------------------------------------------------------------

func skip(hours: float) -> void:
	if stage == Stage.NONE and _may_begin():
		_begins()
	if stage in [Stage.NONE, Stage.OUT] or not _game.building.camp:
		return
	_passed += hours
	var man := guide()
	if _passed < TAKES or man == null or _is_too_late():
		return
	stage = Stage.OUT
	var by := _chief(man)
	if by:
		_opens_cells(by)
	for one: Folk in _free() + _others():
		_takes(one, man)
	_lets_go()
	_lines.clear()
	for one: Folk in _game.squad.rescue.people():
		if one is Officer or not one.place == _game.squad.camp().place:
			_game.squad.rescue.settle(one)
	_game.squad.vanguard.is_back()


func to_save() -> Dictionary:
	return {stage = stage, passed = _passed, since = _since}


func from_save(kept: Dictionary) -> void:
	stage = kept.get("stage", Stage.NONE)
	_passed = kept.get("passed", 0.0)
	_since = kept.get("since", -1.0)
	_for = 0.0
