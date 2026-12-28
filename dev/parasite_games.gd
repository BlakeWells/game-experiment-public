extends Node2D
## Development only: how many people the parasites get in a whole game, beside everything else that kills. The real game runs
## with everything in it, frame by frame, only the survivor is left alone. Run it with --headless --fixed-fps 30.
## After `--`: the number of the game, and how many days. Prints the log as it grows, in the way of dev/weeks, so
## `dev/weeks.py` reads it too; `dev/parasite_games.py` counts what is about the parasites.

var game: Game
var _said := 0
var _latched := {}
var _hours := 0.0
var _last := 0.0


func _ready() -> void:
	var asked := OS.get_cmdline_user_args()
	var number := int(asked[0]) if asked else 1
	var days := float(asked[1]) if asked.size() > 1 else 3.0
	SaveGame.file = "user://parasite_games_%d.save" % number
	Settings.file = SaveGame.file + ".cfg"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = number}
	seed(number)
	game = load("res://scenes/main.tscn").instantiate()
	game.saves = false
	add_child(game)
	game.keys_work = false
	for i in 5:
		await get_tree().process_frame
	seed(number)
	game.mimic.be_somebody() # what a real new game does
	game.mimic.settle()
	game.converts.begin()
	game.parasites.begin()
	print("GAME %d" % number)
	_count(0)
	var began := Time.get_ticks_msec()
	var starts := game.traces.now()
	_last = starts
	var told := 0
	while game.traces.now() < starts + days * 24.0:
		_leaves_survivor_out()
		await get_tree().process_frame
		_watch()
		if game.traces.now() - starts >= (told + 1) * 24.0:
			told += 1
			_count(told)
	print("DEATHS ", game.event_log.deaths)
	print("END %d after %.0f s" % [number, (Time.get_ticks_msec() - began) / 1000.0])
	get_tree().quit()


## Nobody sees, hears or needs the survivor.
func _leaves_survivor_out() -> void:
	game._travelling = true
	for id: String in game.needs.levels:
		game.needs.levels[id] = 1.0
	if game.mimic.state == Mimic.State.GRAB and (game.mimic.grab.who is Survivor or not game.mimic.grab.is_on()):
		game.mimic.grab.stop()
		game.survivor.let_go()
		game.mimic.settle()
		game.mimic.state = Mimic.State.ROAM


func _watch() -> void:
	var log := game.event_log
	if _said > log.entries.size():
		_said = 0
	while _said < log.entries.size():
		var entry: Dictionary = log.entries[_said]
		print("LOG %d %05.2f %s | %s | %s" % [int(entry.at / 24.0), fposmod(entry.at, 24.0), entry.kind, EventLog.words_of(entry), Building.short(entry.place)])
		_said += 1
	if _said >= EventLog.MOST:
		log.entries.clear()
		_said = 0
	var now := game.traces.now()
	_hours += (now - _last) * game.parasites.alive().size()
	_last = now
	for one: HeadStruggle in game.parasites.struggles:
		var id := one.get_instance_id()
		var was: int = _latched.get(id, -1)
		if one.phase != was:
			_latched[id] = one.phase
			print("FACE %d %05.2f %s %s%s" % [int(now / 24.0), fposmod(now, 24.0), HeadStruggle.Phase.keys()[one.phase], EventLog.called(one.who) if is_instance_valid(one.who) else "-", " masked" if one.is_masked else (" crushed" if one.is_crushed else "")])


func _count(day: int) -> void:
	var sums := {}
	for one: Person in game.squad._all + [game.squad.pilot] + game.alife.people + game.converts.alive():
		if one is Convert or one.does != Soldier.Does.DEAD:
			var group := game.event_log.group_of(one)
			sums[group] = sums.get(group, 0) + 1
	var them := game.parasites
	print("DAY %d %s" % [day, str(sums).replace(" ", "")])
	print("SMALL %d alive %d killed %d struggles %d cocoons %d webs %d hours %.1f in %s" % [day, them.alive().size(), them.killed, them.struggles.size(), them.cocoons.size(), them.webs.all.size(), _hours, ", ".join(them.alive().map(func(one: Parasite) -> String: return Building.short(one.place)))])
