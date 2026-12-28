extends "res://dev/soldiers.gd"
## Development only: does anybody of a team of four twitch, turn to and fro or walk faster than people can? Every frame of
## the game counts here, as somebody who jumps between two states does so from one frame to the next. Run it with --headless.
## After `--`: seconds of play. In the environment: TEAM=2 lands two of them, SKIP=6 begins so
## many hours later, LINK=1 lets the police call them.

const FRAME := 1.0 / 30.0
## In one second.
const TURNS := 4
const CHANGES := 8

var _seen := {}
var _told := {}


func _ready() -> void:
	SaveGame.file = "user://squad_motion.save"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4711}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	squad = game.squad
	mimic = game.mimic
	await get_tree().create_timer(0.3).timeout
	for node: Node in [game, game.clock, game.squad, game.flight, game.factions, game.mimic, game.alife, game.converts, game.blackout, game.dangers]:
		node.set_process(false)
	game._travelling = true # nobody sees the survivor
	var asked := OS.get_cmdline_user_args()
	var left := float(asked[0]) if asked else 600.0
	seed(3)
	game.flight.team = int(OS.get_environment("TEAM")) if OS.has_environment("TEAM") else Flight.FOR_CALL
	at(4, 8.5)
	if OS.has_environment("SKIP"): # so many hours later
		var hours := float(OS.get_environment("SKIP"))
		game.clock.advance(hours)
		game.alife.pass_hours(hours)
	if OS.has_environment("LINK"):
		game.alife.police_radio.stage = PoliceRadio.Stage.WORKS
		game.alife.police_radio.has_contact = true
	var before := ""
	var slow := 0.0
	while left > 0.0:
		left -= FRAME
		game.clock.advance(FRAME / game.clock.seconds_per_hour)
		game.flight._process(FRAME)
		squad._process(FRAME)
		slow += FRAME
		if slow > 0.2: # what the others do does not have to be that fine
			game.alife._process(slow)
			slow = 0.0
		for man in squad.everybody():
			_watch(man)
		var words := "%d men, %s on %d, solo %s" % [squad.men.size(), Squad.Task.keys()[squad.task], squad.rests_on(), squad.sweep.solo]
		if words != before:
			before = words
			print("      %.2f h: %s %s" % [game.clock.hour, words, squad.objectives.now])
	print("WRONG in total: %d" % _told.size())
	get_tree().quit()


func _watch(man: Soldier) -> void:
	var was: Dictionary = _seen.get_or_add(man, {x = man.x, place = man.place, facing = man.facing, does = man.does, turns = 0, changes = 0, way = 0.0, frames = 0, states = {}})
	was.turns += int(man.facing != was.facing)
	was.changes += int(man.does != was.does)
	was.way += absf(man.x - was.x) if man.place == was.place else 0.0
	was.states[Soldier.Does.keys()[man.does]] = true
	was.frames += 1
	was.merge({x = man.x, place = man.place, facing = man.facing, does = man.does}, true)
	if was.frames < 30:
		return
	for what: Array in [["turns", was.turns > TURNS, was.turns], ["changes", was.changes > CHANGES, was.changes], ["too fast", was.way > Person.RUNS * 1.05, int(was.way)]]:
		if what[1]:
			var key := "%s %s %s" % [man.surname(), what[0], Squad.Task.keys()[squad.task]]
			_told[key] = _told.get(key, 0) + 1
			if _told[key] <= 3:
				print("%s %s, %d in a second, at %.2f h: %s\n          %s" % ["WRONG" if _told[key] == 1 else "     ", key, what[2], game.clock.hour, "/".join(was.states.keys()), "  ".join(squad.men.map(func(one: Soldier) -> String: return "%s %s x%.1f %s" % [one.surname(), Building.short(one.place), one.x, Soldier.Does.keys()[one.does]]))])
	_seen.erase(man)
