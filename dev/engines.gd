extends Node
## Development only: a generator hums in the main electrical room and the Mimic stands beside it. It has a look, and then it has to go
## on with its life: hunting, walking about. Also while the survivor watches that room. Give nothing after `--`.

const STEP := 0.1
var game: Game
var it: Mimic
var bad := 0


func check(what: String, right: bool) -> void:
	print("%s  %s" % ["ok   " if right else "WRONG", what])
	bad += int(not right)


func _ready() -> void:
	SaveGame.file = "user://engines_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	await get_tree().create_timer(0.5).timeout
	seed(4)
	it = game.mimic
	game.clock.running = false
	for one: Node in [game, game.squad, game.flight, game.factions, it, game.alife, game.converts]:
		one.set_process(false)
	for watched: bool in [false, true]:
		_beside_it(watched)
	_is_news()
	_cord()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _hum(at: float, watched: bool) -> void:
	it.hums(MainPower.path(), at, Generator.HUMS)
	if watched: # what Generator.Hum does in the place that is shown
		it.hear(MainPower.path(), at, Generator.HUMS, true, Mimic.A_THING)
	else:
		it.hear(MainPower.path(), at, Generator.HUMS, false, Mimic.A_THING)


func _beside_it(watched: bool) -> void:
	it.settle()
	it.engines.clear()
	it.met = 2
	it.hunger.level = 0.63
	it.place = MainPower.path()
	it.x = 760.0
	it._floor = 26
	it._visit = 60.0
	it.state = Mimic.State.LISTEN
	game.clock.day = 4
	game.clock.hour = 10.5
	var stood := 0.0
	var longest := 0.0
	var left := false
	var waits := 0.0
	var said := ""
	for i in 3000: # five minutes
		game.clock.advance(STEP / game.clock.seconds_per_hour)
		waits -= STEP
		if waits <= 0.0:
			waits = Generator.HUM_EVERY
			_hum(700.0, watched)
		var was := [it.place, it.x]
		it._live(STEP)
		stood = stood + STEP if was == [it.place, it.x] else 0.0
		longest = maxf(longest, stood)
		if OS.has_environment("TRACE") and Mimic.State.keys()[it.state] != said:
			said = Mimic.State.keys()[it.state]
			print("%.1f %s %s %.0f roused %.2f sure %.2f" % [i * STEP, said, Building.short(it.place), it.x, it.roused, it.sure])
		if it.place != MainPower.path():
			left = true
			break
	check("%s: it goes on (stood still for %.0f s at the most, %s)" % ["watched" if watched else "alone", longest, Building.short(it.place)], left and longest < 30.0)


func _is_news() -> void:
	it.settle()
	it.engines.clear()
	_hum(700.0, false)
	check("an engine that it never saw is worth a look", not it._is_used_to(MainPower.path(), 700.0, Generator.HUMS))
	it.place = MainPower.path()
	it.x = 760.0
	_hum(700.0, false)
	check("once seen it is not", it._is_used_to(MainPower.path(), 700.0, Generator.HUMS))
	game.clock.advance(Mimic.HUM_IS_NEWS + 0.5)
	it.x = 1500.0
	it.hums(MainPower.path(), 700.0, Generator.HUMS)
	check("silent for hours and then on again: news", not it._is_used_to(MainPower.path(), 700.0, Generator.HUMS))


func _cord() -> void:
	it.hums(MainPower.path(), it.x, Generator.HUMS)
	check("somebody who pulls the cord is heard", not it._is_used_to(MainPower.path(), it.x, Generator.PULL_NOISE))
