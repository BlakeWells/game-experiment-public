class_name Casualty
extends RefCounted
## One of the soldiers is down and cannot walk. As long as the thing is in the same room or hall, the other one keeps on
## shooting. Only once it is out of there and stays away does he kneel beside him, stop the bleeding and drag him up to the
## fire on the roof, very slowly, with blood all along the way. They do not leave before their three days are over: he lies
## there until he can walk again, and the other one stays with him. Meanwhile both fill up from the boxes in the helicopter.

## Chances: that a grip which does not kill leaves him unable to walk, and that being run over kills.
const CRIPPLES := 0.4
const RUN_OVER_KILLS := 0.15
## The chance that being run over knocks somebody out, and that he cannot walk afterwards. Else he gets out of the way.
## How many seconds he lies there.
const KNOCKS_OUT := 0.45
const BREAKS_SOMETHING := 0.12
const OUT_FOR := Vector2(6.0, 11.0)
const TREATS_FOR := 8.0
const LIES_AT := -270.0
## Seconds that it has to be out of the room before anybody lets go of his gun.
const CLEAR_FOR := 3.0
## They go by where they last saw or heard it for so many seconds, and keep looking there for so many.
const KNOWS_FOR := 0.6
const LOOKS_FOR := 12.0
## Pixels a second with somebody by the arm, how far behind that one lies, and how much blood is left on the way.
const DRAGS := 20.0
const BEHIND := 63.0
const BLEEDS_EVERY := 14.0
const SMELLS_EVERY := 150.0
## Hours until he is back on his feet.
const LIES_FOR := 9.0

var _treated := false
var _clear := 0.0
var _up_at := 0.0
var _to_blood := 0.0
var _to_smell := 0.0
var _game: Game
var _squad: Squad


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad


func start_over() -> void:
	_treated = false
	_up_at = 0.0
	for man in _squad.men:
		put_down(man)
		man.is_carried = false


## The one who cannot walk, or null.
func wounded() -> Soldier:
	for man in _squad.men:
		if man.is_wounded() or man.is_carried:
			return man
	return null


func helper() -> Soldier:
	for man in _squad.men:
		if man != wounded() and man.is_awake():
			return man
	return null


## Down at the fire, and nothing else can be done now.
func _is_waiting() -> bool:
	var man := wounded()
	return man != null and not man.is_carried and man.place == Squad.ROOF and _treated and not can_leave()


func can_leave() -> bool:
	return _squad._is_time_to_go(Squad.PACKS_UP) and not _game.flight.broken and _squad.pilot.can_fly() and not (_squad.test_line.holds_craft() and _squad.called("james") and _squad.called("james").is_awake())


## Whether the other one should drop everything for him now.
func needs_help() -> bool:
	return wounded() != null and helper() != null and _clear >= CLEAR_FOR and not _is_waiting()


## Somebody lies there, and it is not safe yet.
func keeps_waiting() -> bool:
	return _squad.men.any(func(man: Soldier) -> bool: return man.does == Soldier.Does.FALLS) or wounded() != null and helper() != null and _clear < CLEAR_FOR


## Meanwhile the other one stays where he is, with his gun up.
func cover() -> void:
	var other := helper()
	if other == null or other.does in [Soldier.Does.CLIMBS, Soldier.Does.LANDS, Soldier.Does.RELOADS, Soldier.Does.FLINCHES, Soldier.Does.SHOOTS]:
		return
	other.start(Soldier.Does.AIMS)
	var man := wounded()
	var known := _squad.senses.last_known(SoldierSenses.IT)
	if known and known.place == other.place and _squad.senses.since(SoldierSenses.IT) < LOOKS_FOR and known.x != other.x:
		other.facing = signf(known.x - other.x)
	elif man and man.place == other.place and man.x != other.x:
		other.facing = signf(man.x - other.x)


## One of them has just seen or heard it in the room of the wounded or of whoever could help.
func _is_it_here() -> bool:
	var known := _squad.senses.last_known(SoldierSenses.IT)
	return known and _squad.senses.since(SoldierSenses.IT) < KNOWS_FOR and [wounded(), helper()].any(func(man: Soldier) -> bool: return man != null and man.place == known.place)


## Every frame, whatever they do.
func mind(delta: float) -> void:
	var man := wounded()
	if man == null:
		_clear = 0.0
		return
	_clear = 0.0 if _is_it_here() else _clear + delta
	if man.place == Squad.ROOF and _treated and not man.is_carried and _up_at > 0.0 and _game.traces.now() >= _up_at:
		_up_at = 0.0
		man.needs.levels.health = maxf(man.needs.levels.health, 0.6)
		man.start(Soldier.Does.STANDS)
		_squad._shout("\"I'm good. I can walk. Give me my weapon.\"", man)


## He falls, and lies there.
func bring_down(man: Soldier, from_x: float) -> void:
	if _squad.vanguard.has(man): # far from the medic: he gets up again as long as the other one watches over him
		if _squad.vanguard._mate(man):
			knock_out(man, from_x)
		elif man.is_awake():
			_squad._lose(man)
		return
	if not man in _squad.men or man.does in [Soldier.Does.DOWN, Soldier.Does.FALLS]:
		return
	if wounded(): # somebody has to be able to help
		knock_out(man, from_x)
		return
	put_down(man)
	man.comes_to = 0.0
	man.be_struck(from_x, 2)
	man.needs.levels.health = minf(man.needs.levels.health, 0.3)
	man.kneels = false
	_treated = false
	man.fall(func() -> void: man.start(Soldier.Does.DOWN))
	var other := _squad._partner(man)
	if other and other.is_awake() and other.place != man.place:
		_squad._calls_in_vain(man, other)
	elif other and other.is_awake():
		_squad._shout("\"%s is down! Hold on, I'll get to you!\"" % man.surname(), other)


## He lies there for a moment, and then he gets up again.
func knock_out(man: Soldier, from_x: float) -> void:
	if man.does in [Soldier.Does.DOWN, Soldier.Does.FALLS]:
		return
	put_down(man)
	man.be_struck(from_x)
	man.be_hurt(0.1)
	man.kneels = false
	man.comes_to = randf_range(OUT_FOR.x, OUT_FOR.y)
	man.fall(func() -> void: man.start(Soldier.Does.DOWN))
	var other := _squad._partner(man)
	if other and other.is_awake() and other.place != man.place:
		_squad._calls_in_vain(man, other)
	elif other and other.is_awake():
		_squad._shout("\"%s, get up! On your feet!\"" % man.surname(), other)


## Whoever he carries lies on the floor again.
func put_down(man: Soldier) -> void:
	if man.carries == null:
		return
	var other := man.carries
	man.carries = null
	other.is_carried = false
	other.enter(man.place, man.x - man.facing * BEHIND)
	other.start(Soldier.Does.DOWN)


## In place of whatever they were doing.
func run(delta: float) -> void:
	var man := wounded()
	var other := helper()
	if man == null or other == null:
		_squad._go(Squad.Task.CAMP if _game.building.camp else Squad.Task.POST)
		return
	if _clear <= 0.0: # it is back
		put_down(other)
		cover()
		return
	if other.carries:
		_carry(other, man, delta)
		return
	if other.does in [Soldier.Does.RELOADS, Soldier.Does.FLINCHES]:
		return
	if other.place != man.place or (absf(other.x - man.x) > 72.0 or absf(other.x - man.x) < 52.0) and other.does != Soldier.Does.WORKS:
		_squad._travel(other, man.place, man.x + (64.0 if other.x > man.x else -64.0), Soldier.RUNS, delta)
		return
	if not _treated:
		other.facing = signf(man.x - other.x)
		if other.does != Soldier.Does.WORKS:
			other.start(Soldier.Does.WORKS)
			if other.is_shown():
				_squad._say("\"Look at me. I'm putting pressure on it. Keep breathing.\"" if other.look == "james" else "\"Pressure on the wound. I've got it. Stay with me, Doc.\"", other)
		if other._for >= TREATS_FOR:
			_treated = true
			man.needs.levels.health = 0.4
			man.needs.stop_bleeding()
			_up_at = 0.0
		return
	if man.place == Squad.ROOF and absf(man.x - RoofCamp.FIRE_AT) < 400.0 and not can_leave():
		_lies_at_fire()
		_squad._go(Squad.Task.POST)
		return
	other.carries = man
	man.is_carried = true
	_squad._shout("\"I've got you. We're moving you to the roof. Don't try to help.\"" if other.look == "james" else "\"I've got you, Doc. We're going up to the roof.\"", other)


## Up the shaft or by the elevator, and on to the fire or the helicopter.
func _carry(other: Soldier, man: Soldier, delta: float) -> void:
	_squad._hold_craft(5.0, false)
	var to := _squad.door_x() if can_leave() else RoofCamp.FIRE_AT + LIES_AT
	var was := other.place
	var there := _squad._travel(other, Squad.ROOF, to, DRAGS, delta)
	man.place = other.place
	var level := _game.place_called(other.place)
	man.x = clampf(other.x - other.facing * BEHIND, level.walk_from, level.walk_to)
	man.facing = other.facing
	if other.place == was and not other.does in [Soldier.Does.CLIMBS, Soldier.Does.LANDS]:
		_bleed(man, DRAGS * delta)
	if not there:
		return
	if other.place != Squad.ROOF: # no way: they wait here
		put_down(other)
		return
	if can_leave():
		other.carries = null
		man.is_carried = false
		man.does = Soldier.Does.ABOARD
		other.start(Soldier.Does.BOARDS)
		_squad.leaves_for_good = true
		_squad._go(Squad.Task.BOARD)
	else:
		put_down(other)
		_lies_at_fire()
		_squad._go(Squad.Task.POST)


func _lies_at_fire() -> void:
	if _up_at <= 0.0:
		_up_at = _game.traces.now() + LIES_FOR
		for one in _squad.men:
			_squad.supplies.top_up(one, Supplies.ROOF)


## A broad smear all along, and now and then a pool that can be smelled.
func _bleed(man: Soldier, way: float) -> void:
	_to_blood -= way
	_to_smell -= way
	if _to_blood <= 0.0:
		_to_blood = BLEEDS_EVERY
		_game.traces.add_strange(man.place, man.x, "smear", 1.0, man.facing, 0.0, man.id_of())
		_squad.leads.know(man.place, man.x, 24.0) # they know whose that is
	if _to_smell <= 0.0:
		_to_smell = SMELLS_EVERY
		_game.traces.add(man.place, man.x, "blood", 1.0, man.facing, man.id_of())


## The thing ran into him: straight through them, or on its way to a vent.
func run_over(man: Soldier) -> void:
	if not man.is_out() or man.does in [Soldier.Does.DOWN, Soldier.Does.FALLS]:
		return
	if man == _squad.pilot:
		_squad.craft_guard.be_hurt_by_it()
		return
	var luck := randf()
	if _squad.men.size() > 1 and man.needs.levels.health <= 0.3 and luck < RUN_OVER_KILLS * 3.0: # never both of them this way
		_squad._lose(man, _game.mimic)
	elif luck < BREAKS_SOMETHING:
		bring_down(man, _game.mimic.x)
	elif luck < BREAKS_SOMETHING + KNOCKS_OUT:
		knock_out(man, _game.mimic.x)
	else:
		man.be_struck(_game.mimic.x)
		man.be_hurt(0.05)


func to_save() -> Dictionary:
	var man := wounded()
	return {who = man.look if man else "", treated = _treated, up_at = _up_at}


func from_save(kept: Dictionary) -> void:
	_treated = kept.get("treated", false)
	_up_at = kept.get("up_at", 0.0)
	var man := _squad.called(kept.get("who", ""))
	if man:
		man.start(Soldier.Does.DOWN)
