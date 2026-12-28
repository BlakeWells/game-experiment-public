class_name ArmyTests
extends RefCounted
## What a tester can do with the soldiers, their test and the pilot: the longer half of "Soldiers" in the test console.

const TASKS := {
	Squad.Task.AWAY: "not here", Squad.Task.POST: "on the roof", Squad.Task.CAMP: "camp on 26", Squad.Task.CHECKPOINT: "at the elevator",
	Squad.Task.ESCORT: "taking me up", Squad.Task.ALONE: "only Reyes", Squad.Task.DETAIN: "hold me",
}

var _game: Game
var _squad: Squad


## They last as long as the commands that they made.
static func fill(console: TestConsole, game: Game) -> void:
	var it := ArmyTests.new()
	it._game = game
	it._squad = game.squad
	it._add_to(console)


static func task_words(squad: Squad) -> String:
	return TASKS.get(squad.task, Squad.Task.keys()[squad.task].to_lower().replace("_", " "))


func _add_to(console: TestConsole) -> void:
	var squad := _squad
	var test := squad.screening
	var on := console._on
	console._add("Soldiers", "Show what they see and hear", func() -> void: _game.soldier_view.visible = not _game.soldier_view.visible, KEY_NONE, func() -> String: return on.call(_game.soldier_view.visible))
	console._add("Soldiers", "They are blind and deaf", func() -> void: squad.senses.are_off = not squad.senses.are_off, KEY_NONE, func() -> String: return on.call(squad.senses.are_off))
	console._add("Soldiers", "They search right here", func() -> String:
		var man := squad.leads.follower()
		if man == null or not man.is_out():
			return "They are not here."
		squad.leads._rests = 0.0
		if squad.leads.go_to(_game.level.scene_file_path, _game.survivor.world_x, "noise", "person"):
			return "%s goes and looks." % man.surname()
		return "He is busy, or not on this floor.", KEY_NONE, func() -> String: return squad.leads.now.get("kind", ""))
	console._add("Soldiers", "Reyes brings supplies now", func() -> String:
		if squad.supplies.is_out():
			return "She is at it already."
		return "She loads the bag." if squad.supplies.send_now() else "Not now: the others have to be in their camp, with nothing about.", KEY_NONE, func() -> String: return Supplies.Step.keys()[squad.supplies.step].to_lower())
	console._add("Soldiers", "Helicopter is full of supplies again", func() -> void: squad.supplies.stock = Supplies.STOCK.duplicate(), KEY_NONE, func() -> String: return squad.supplies.in_words(squad.supplies.stock))
	console._add("Soldiers", "They may move to the next floor", func() -> String:
		for number: int in squad.sweep.still_to_do():
			if squad.sweep.secured.has(number):
				squad.sweep.floors.append(number)
		squad.sweep._next_at = 0.0
		return "As soon as they have scouted it.", KEY_NONE, func() -> String: return "they rest on %d" % squad.rests_on())
	console._add("Soldiers", "Checkpoint on 25 stands", checkpoint, KEY_NONE, func() -> String: return on.call(_game.building.checkpoint))
	console._add("Soldiers", "Blood was taken", _give_blood, KEY_NONE, func() -> String: return Screening.Stage.keys()[test.stage].to_lower())
	console._add("Soldiers", "The box is done", _finish_test, KEY_NONE, func() -> String: return "%.1f h" % test.left() if test.stage == Screening.Stage.WAITS else "")
	console._add("Soldiers", "I am infected", func() -> void:
		if test.infected:
			test.infected = false
		else:
			test.catch_it(), KEY_NONE, func() -> String: return on.call(test.infected))
	console._add("Soldiers", "It attacks them now", func() -> String:
		if not squad.is_out() or squad.men.is_empty():
			return "They are not here."
		squad.bring_it()
		return "It comes round the corner.")
	console._add("Soldiers", "It yells one floor down", func() -> String:
		if squad.men.is_empty() or not squad.men[-1].is_out():
			return "They are not here."
		var man := squad.sweep.scout()
		squad.hear_it(man.place, man.x - 500.0)
		return "They stand still and watch.")
	console._add("Soldiers", "Conner goes down now", func() -> String:
		if squad.task != Squad.Task.CAMP:
			return "They have to be in their camp."
		squad.sweep._next_at = 0.0
		return "As soon as he has nothing else to do.", KEY_NONE, func() -> String: return "floor %d" % squad.sweep.floor_now if squad.sweep.floor_now else "")
	for look: String in ["james", "conner"]:
		console._add("Soldiers", "%s is wounded" % look.capitalize(), func() -> String:
			var man := squad.called(look)
			if man == null or not man.is_out():
				return "He is not here."
			squad.casualty.bring_down(man, man.x + man.facing)
			return "The other one carries him up, and they leave.", KEY_NONE, func() -> String: return on.call(squad.casualty.wounded() != null and squad.casualty.wounded().look == look))
	console._add("Soldiers", "Helicopter is broken", func() -> void:
		_game.flight.broken = not _game.flight.broken
		if _game.flight.broken:
			squad.sweep.look_for_kit(), KEY_NONE, func() -> String: return on.call(_game.flight.broken))
	console._add("Soldiers", "Spotlights on the roof", func() -> void: squad.roof_lamps = (squad.roof_lamps + 1) % 3, KEY_NONE, func() -> String: return str(squad.roof_lamps))
	console._add("Soldiers", "Their ropes reach one floor further down", func() -> void:
		squad.sweep.add_work(Building.ROPE_TAKES), KEY_NONE, func() -> String: return "down to %d" % _game.building.rigged_to() if _game.building.rope_work >= Building.ROPE_TAKES else "nothing yet")
	console._add("Soldiers", "Elevator repaired, up to the roof door", func() -> void:
		_game.building.lift_work = 0.0 if _game.building.is_lift_done() else Building.LIFT_TAKES
		_game.building.roof_open = _game.building.roof_open or _game.building.is_lift_done(), KEY_NONE, func() -> String: return on.call(_game.building.is_lift_done()))
	console._add("Soldiers", "A bullet hits me", func() -> void: _game.be_shot(0.2))
	for look: String in ["james", "conner"]:
		console._add("Soldiers", "%s is hurt, 35 percent left" % ("Rynn" if look == "james" else "Wells"), func() -> String:
			var man := squad.called(look)
			if man == null or not man.is_out():
				return "He is not here."
			man.needs.levels.health = 0.35
			return "The medic sees to it as soon as nothing is about.", KEY_NONE, func() -> String: return "%d%%" % (squad.called(look).needs.levels.health * 100.0) if squad.called(look) else "dead")
	console._add("Soldiers", "I am gunned down", func() -> void: _game.be_shot(2.0))
	console._add("Soldiers", "Day of flights", func() -> void:
		_game.clock.day = maxi(7, Evacuation.next_day(_game.clock.day, _game.clock.hour))
		_game.clock.hour = 9.0, KEY_NONE, func() -> String: return on.call(Evacuation.is_on(_game.clock.day, _game.clock.hour)))
	console._add("Soldiers", "Handcuffs, up we go", _take_up, KEY_NONE, func() -> String: return on.call(_game.survivor.bound))
	console._add("Soldiers", "They find no ID on me", _hold_me, KEY_NONE, func() -> String: return squad.detention.words())
	console._add("Soldiers", "Handcuffs off", func() -> void: squad.escort.cuffs.take_off())
	console._add("Soldiers", "They are after me", func() -> void:
		if squad.outlaw:
			squad.outlaw = ""
			_forgive()
			squad._go(Squad.Task.CAMP if _game.building.camp else Squad.Task.POST)
		else:
			squad.turn_against("runaway"), KEY_NONE, func() -> String: return on.call(squad.outlaw != ""))
	for man in squad._all:
		console._add("Soldiers", "%s is dead" % man.surname(), _kill.bind(man), KEY_NONE, func() -> String: return on.call(not man in squad.men))
	console._add("Soldiers", "They have supplies again", func() -> void: squad.has_supplied = false)
	console._add("Soldiers", "Reyes is out cold", _knock_out, KEY_NONE, func() -> String: return on.call(squad.pilot.does == Soldier.Does.DOWN))
	console._add("Soldiers", "Reyes sleeps", func() -> String:
		if not squad.pilot.is_out():
			return "She is not here."
		squad.pilot.start(Soldier.Does.SLEEPS)
		return "")
	console._add("Soldiers", "Ladder to the construction site hangs", func() -> void: _game.building.ladder_down = not _game.building.ladder_down, KEY_NONE, func() -> String: return on.call(_game.building.ladder_down))
	console._add("Soldiers", "Steal it, and crash", func() -> void: _steal(console, false))
	console._add("Soldiers", "Steal it, and fly", func() -> void: _steal(console, true))
	console._add("Events", "Gunfight in the city", func() -> void:
		_game.clock.day = 6
		_game.clock.hour = 18.4, KEY_NONE, func() -> String: return on.call(_game.story._now.get("war", 0.0) > 0.0))
	console._add("Events", "Fires on the roofs", func() -> void:
		_game.clock.day = 5
		_game.clock.hour = 21.0, KEY_NONE, func() -> String: return on.call(_game.story._now.get("campfires", 0.0) > 0.0))


## The helicopter on the roof and both at the elevator, with everything that they brought.
func checkpoint() -> String:
	var squad := _squad
	if _game.building.checkpoint:
		_game.building.checkpoint = false
		squad.screening.end()
		squad._go(Squad.Task.CAMP if _game.building.camp else Squad.Task.POST)
		return "They pack it up."
	if squad.men.is_empty():
		return "Both of them are dead."
	if not squad.is_out():
		_game.flight._back_at = 0.0
		_game.flight.stay(Flight.STAYS)
		_game.flight._go(Flight.State.LANDED)
		squad._step_out()
	squad.outlaw = ""
	_forgive()
	for i in squad.men.size():
		squad.men[i].enter(Building.place(Squad.SHAFT[2]), Squad.SHAFT[3] + Squad.POST_AT.sets_up[i])
		squad.men[i].start(Soldier.Does.STANDS)
	squad.hangs_rope(true)
	squad._go(Squad.Task.CHECKPOINT)
	squad.hangs_shaft_rope(true)
	_game.building.camp = true
	_game.building.checkpoint = true
	squad._post_until = _game.traces.now() + Squad.POST_LASTS
	return "On floor 25, in front of the elevator."


func _know_me() -> void:
	_squad.distrusts_until = 0.0
	_squad.cleared = {name = Manifest.ME, room = Manifest.HOME, day = _game.clock.day}
	_squad.screening.begin()


func _give_blood() -> String:
	if not _game.building.checkpoint:
		checkpoint()
	if _squad.men.is_empty():
		return "Nobody is left to take it."
	_know_me()
	if _squad.screening.stage in [Screening.Stage.DUE, Screening.Stage.AGAIN]:
		_squad.screening._took_blood(_squad.screening.tester())
		return "An hour from now they know."
	return "They have it already."


func _finish_test() -> String:
	var test := _squad.screening
	if test.stage != Screening.Stage.WAITS:
		return "They need blood first."
	test._ready_at = _game.traces.now()
	return "Ask Rynn." if _squad.called("james") else "Ask whoever is left."


func _take_up() -> String:
	if not _game.building.checkpoint:
		checkpoint()
	if _squad.men.is_empty():
		return "Nobody is left to take me up."
	_know_me()
	if not _game.level.scene_file_path == Building.place(Squad.SHAFT[2]):
		if not _game.teleport(Building.place(Squad.SHAFT[2])):
			return "Not now."
	_game.survivor.place(Squad.SHAFT[3] + 140.0)
	_squad.screening.stage = Screening.Stage.CLEAN
	_squad.screening._ready_at = _game.traces.now()
	_squad.escort.begin()
	return "To the elevator, and up the rope."


## As if somebody without one had just told them so.
func _hold_me() -> String:
	var squad := _squad
	squad.detention.knows_face = false
	squad.cleared = {}
	if not squad.detention.can_hold():
		return "One of them has to stand here."
	squad.detention.begin()
	return "Don't move."


func _kill(man: Soldier) -> String:
	if not man in _squad.men:
		_squad.fallen = _squad.fallen.filter(func(one: Dictionary) -> bool: return one.look != man.look)
		man.does = Soldier.Does.ABOARD
		man.needs.levels.health = 1.0
		_squad.men = _squad._all.filter(func(one: Soldier) -> bool: return one == man or one in _squad.men)
		if _squad.is_out():
			man.enter(Squad.ROOF, _squad.door_x() - 60.0)
			man.start(Soldier.Does.STANDS)
			if _squad.task == Squad.Task.ALONE:
				_squad._go(Squad.Task.POST)
		return "Alive again. The body stays."
	if not man.is_out():
		return "He is not here."
	_squad._lose(man)
	return "In %s." % _game.menu._place(man.place)


func _knock_out() -> String:
	var pilot := _squad.pilot
	if pilot.does == Soldier.Does.DOWN:
		pilot.start(Soldier.Does.STANDS)
		_squad.craft_guard._alarm = -1.0
		return ""
	if not pilot.is_out():
		return "She is not here."
	_squad.craft_guard._knock_out()
	return "For three hours. The others miss her soon."


func _steal(console: TestConsole, can_fly: bool) -> void:
	console.close()
	StolenFlight.begin(_game, can_fly)


## Else their name alone would set the soldiers on them again.
func _forgive() -> void:
	var group: Faction = _game.factions.all.military
	group.standing = maxf(group.standing, 0.0)
	_squad.detention.step = Detention.Step.NONE
