class_name NightRaidEvent
extends WorldEvent
## Some nights the thing goes for the helicopter. It has understood what that is for. It takes the pilot first, then it
## tears at the tail until something gives. After that nobody flies before somebody repairs it, see CraftGuard. Light on
## the roof keeps it away more often.
##
## It has heard where the helicopter came down, like everybody in the building, and that is all it knows. It walks up there,
## or climbs up the outside of the house where no way leads to the roof, which takes longer the lower it is. Up there it
## looks beside the helicopter and at the fire until it notices her.

const EVERY_LAMP := 0.4
const GIVES_UP := 260.0
## Seconds after which it takes the wall instead, seconds that it climbs for each floor, and how near to her it has to be.
const TOO_SLOW := 60.0
const CLIMBS := 5.0
const REACHES := 34.0
## Seconds that it looks in one spot up there before it tries the next.
const LOOKS := 14.0
const HOLDS := 1.1
const TEARS := 2.0

var _since := 0.0
var _has_her := -1.0
var _on_roof := 0.0


func _can_begin() -> bool:
	var squad := _game.squad
	var mimic := _game.mimic
	if not squad.is_out() or squad.pilot.place != Squad.ROOF or not _game.flight.is_landed() or _game.flight.broken or not squad.pilot.is_out() or squad.pilot.is_down() or not mimic.comes or squad.task in [Squad.Task.BOARD, Squad.Task.HOLD, Squad.Task.CONTACT, Squad.Task.RESCUE, Squad.Task.ESCORT, Squad.Task.DETAIN]:
		return false
	return not mimic.is_on_wall() and not mimic.state in [Mimic.State.AWAY, Mimic.State.GRAB, Mimic.State.HURT, Mimic.State.PURSUE, Mimic.State.HUNT] and not (mimic.has_method("is_hurt") and mimic.call("is_hurt"))


func _begin() -> void:
	_since = 0.0
	_has_her = -1.0
	_on_roof = 0.0
	if randf() < 1.0 - pow(1.0 - EVERY_LAMP, _game.squad.roof_lamps): # it stays below, and somebody hears that
		_game.squad._shout("\"Contact at the edge! The light drove it back down!\"", _game.squad.pilot, "all")
		is_running = false
		return
	_goes_up()


## By a way that it can walk or crawl, or else along the wall. Not in front of anybody's eyes.
func _goes_up() -> void:
	var mimic := _game.mimic
	var to := _where_to_look()
	if mimic.place == Squad.ROOF or _since < TOO_SLOW and not mimic._route(mimic.place, mimic.x, Squad.ROOF, to).is_empty():
		mimic._come_down(Squad.ROOF, to)
	elif not mimic.is_here():
		mimic.climbs_to(Squad.ROOF, CLIMBS * maxi(1, _game.building.floor_of(Squad.ROOF) - _game.building.floor_of(mimic.place)))


## Where it last noticed her up there, or else beside the helicopter and at the fire, in turn.
func _where_to_look() -> float:
	var known := _game.mimic.senses.last_known(_game.squad.pilot.id_of())
	if known and known.place == Squad.ROOF and _game.mimic.senses.since(_game.squad.pilot.id_of()) < LOOKS:
		return known.x
	return _game.squad.door_x() if fmod(_on_roof, LOOKS * 2.0) < LOOKS else RoofCamp.FIRE_AT


func _run(delta: float) -> bool:
	var squad := _game.squad
	var mimic := _game.mimic
	var pilot := squad.pilot
	_since += delta
	if not squad.is_out() or squad.pilot.place != Squad.ROOF or not _game.flight.is_landed() or _since > GIVES_UP or mimic.state in [Mimic.State.AWAY, Mimic.State.GRAB] or mimic.is_stunned() and _has_her < 0.0:
		return false
	if _has_her >= 0.0 and mimic.is_stunned(): # they came in time
		if pilot.does == Soldier.Does.HELD:
			pilot.start(Soldier.Does.STANDS)
			pilot.be_struck(mimic.x)
		return false
	if _has_her >= 0.0:
		_has_her += delta
		return _tear(pilot)
	if mimic.is_on_wall():
		return true
	if mimic.place != Squad.ROOF:
		if fmod(_since, 9.0) < delta:
			_goes_up()
		return true
	_on_roof += delta
	if absf(mimic.x - pilot.x) > REACHES:
		if fmod(_on_roof, 3.0) <= delta and mimic.state != Mimic.State.PURSUE:
			_goes_up()
		return true
	_has_her = 0.0
	pilot.facing = signf(mimic.x - pilot.x)
	pilot.start(Soldier.Does.HELD)
	mimic.hold_somebody(HOLDS + TEARS + 0.4)
	_game.sounds.play_from(Squad.ROOF, "mimic_hunts", _game, mimic.x, 0.9)
	squad._shout("\"Contact on the roof! I need help up here!\"", pilot, "all")
	return true


func _tear(pilot: Pilot) -> bool:
	var squad := _game.squad
	if _has_her > HOLDS and pilot.does == Soldier.Does.HELD:
		squad.craft_guard.be_hurt_by_it()
	if _has_her < HOLDS + TEARS:
		return true
	_game.flight.broken = true
	squad.sweep.look_for_kit()
	_game.sounds.play_from(Squad.ROOF, "bang", _game, squad.door_x(), 1.0)
	_game.hint_from(Squad.ROOF, squad.door_x(), 1.6)
	_game.mimic.be_driven_off()
	if _game.level.scene_file_path == Squad.ROOF:
		_game.say("Something metal tears. Something runs out of it, and it smells of fuel.")
	else:
		_game.say("Metal, tearing. Far above.")
	return false


func stop() -> void:
	super()
	_has_her = -1.0
