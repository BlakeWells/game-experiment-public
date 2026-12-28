extends "res://dev/arrests.gd"
## Development only: name and health of everybody who comes along, see RollCall. After `--`: one part, or a folder for pictures (needs a
## window and --fixed-fps 60).

const HERE := ["shows", "sight", "news", "unknown", "dies", "away", "many"]


func _ready() -> void:
	parts = HERE
	super()


func _begin() -> void:
	await super()
	game.roll_call.lines.clear()


## So many seconds go by for it, and for nobody else.
func _passes(seconds := 1.2) -> void:
	for i in int(seconds / 0.1):
		game.sight.update(game, 0.1)
		game.roll_call._process(0.1)


func _names() -> Array:
	return game.roll_call.shown().map(func(line: Dictionary) -> String: return line.name)


func _shows() -> void:
	_passes()
	check("he comes along and it says so: %s" % [_names()], _names() == [second.called] and game.roll_call.visible)
	_passes(8.0)
	check("nothing new, and it is gone", _names().is_empty() and not game.roll_call.visible and alife.partners.has(second))
	_passes(20.0)
	check("and stays away", _names().is_empty())


func _sight() -> void:
	_passes(8.0)
	second.enter(Building.place("ready_20"), 300.0)
	second.needs.levels.health = 0.5
	_passes()
	check("hurt in another room: I don't know", _names().is_empty())
	game.survivor.facing = -1.0
	second.enter(Building.place(WHERE), 640.0)
	_passes()
	check("back beside me, and I see it", _names() == [second.called] and game.roll_call.lines[second.id_of()].health == 0.5)


func _news() -> void:
	_passes(8.0)
	var was: float = second.needs.levels.health
	second.needs.levels.health = was - 0.01
	_passes()
	check("a scratch is no news", _names().is_empty())
	for health: float in [0.704, 0.31, 0.9, 0.002]:
		_passes(8.0)
		check("quiet before", _names().is_empty())
		second.needs.levels.health = health
		_passes()
		check("%.3f comes up as %d" % [health, RollCall.points(health)], _names() == [second.called] and RollCall.points(health) == ceili(health * 100.0))
	second.goes_back()
	_passes(2.0)
	check("he goes back to his post and is off it", game.roll_call.lines.is_empty())


func _unknown() -> void:
	second.goes_back()
	var one := _somebody({}, false)
	alife.partners.add(one)
	_passes()
	check("a stranger has no name: %s" % [_names()], _names() == [Names.describe(one)] and _names() != [one.called])
	Names.learn(game, one.called)
	_passes()
	check("until I know it: %s" % [_names()], _names() == [one.called])


func _dies() -> void:
	_passes(8.0)
	second.be_hurt(2.0)
	second.die()
	alife.partners.run()
	_passes()
	check("dead: %s" % [game.roll_call.lines], _names() == [second.called] and game.roll_call.shown()[0].dead)
	_passes(8.0)
	check("and gone after a while", game.roll_call.lines.is_empty())


func _away() -> void:
	game.bag_screen.visible = true
	_passes(8.0)
	check("not while I look into the bag", _names().is_empty())
	game.bag_screen.visible = false
	_passes()
	check("it waited for me", _names() == [second.called])


func _follow(many: int) -> Array:
	var all := []
	for i in many:
		var one := put("follower_%d" % i, "survivors", WHERE, 560.0 + i * 34.0, {does = "settles", home = "apt_2006", pack = [], sleeps = [23.0, 5.0], loud = 0.2, careful = 0.2, brave = 0.9, temper = 0.1, papers = true}) as Civilian
		alife.partners.add(one)
		all.append(one)
	return all


func _many() -> void:
	_follow(8)
	_passes()
	check("nine of them, six lines: %d" % _names().size(), game.roll_call.lines.size() == 9 and _names().size() == RollCall.MOST)


func _films() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	RenderingServer.render_loop_enabled = false
	await _begin()
	game.set_process(true)
	alife.set_process(true)
	second.needs.levels.health = 0.86
	var more := _follow(2)
	more[0].called = "Irene Calder"
	Names.learn(game, more[0].called)
	more[0].needs.levels.health = 0.44
	more[1].needs.levels.health = 0.18
	await wait(2.5)
	await _shot("1_three")
	await wait(7.0)
	await _shot("2_quiet")
	more[0].needs.levels.health = 0.31
	await wait(1.5)
	await _shot("3_one_hurt")
	more[1].be_hurt(2.0)
	more[1].die()
	await wait(1.2)
	game.help.visible = true
	Settings.fps = true
	game.saves = true
	await wait(0.3)
	await _shot("4_dead_keys_fps")
	game.saves = false
