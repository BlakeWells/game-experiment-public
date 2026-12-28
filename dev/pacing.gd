extends Node2D
## Development only: does anybody go back and forth through the same door without getting anything done? The whole building
## lives by itself from the morning of day 2 on, and the survivor is no part of it. Run it with --headless. After `--`: a seed
## and how many hours of daylight, about ten of them take two minutes. QUIET=1 in the environment keeps the Mimic away.
## SOON=1 lets the soldiers go on to floor 25 at once.

const STEP := 0.1
const NIGHT := Vector2(23.0, 7.0)
## So many times through one door within so many seconds, with nothing else done in between.
const TOO_OFTEN := 6
const WITHIN := 120.0
## What counts as being stuck there.
const IDLE := [Soldier.Does.WALKS, Soldier.Does.STANDS, Soldier.Does.GUARDS, Soldier.Does.LANDS, Soldier.Does.CLIMBS]

var game: Game
var now := 0.0
## For everybody: where they are, and [when, from, to] of each door since they last did something.
var _at := {}
var _went := {}
var _told := {}
var _army := ""


func _ready() -> void:
	var asked := OS.get_cmdline_user_args()
	var number := int(asked[0]) if asked.size() > 0 else 1
	var hours := float(asked[1]) if asked.size() > 1 else 16.0
	SaveGame.file = "user://pacing_%d.save" % number
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4000 + number * 17}
	game = load("res://scenes/main.tscn").instantiate()
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	await get_tree().create_timer(0.3).timeout
	seed(number)
	for node: Node in [game, game.clock, game.squad, game.flight, game.factions, game.mimic, game.alife, game.converts, game.blackout, game.dangers]:
		node.set_process(false)
	game.clock.running = false
	game._travelling = true # nobody sees the survivor
	_pass(fposmod(NIGHT.y - game.clock.hour, 24.0) + 0.01)
	if game.clock.day < 2:
		_pass(24.0)
	while hours > 0.0:
		if Person.is_in([NIGHT.x, NIGHT.y], game.clock.hour):
			_pass(fposmod(NIGHT.y - game.clock.hour, 24.0) + 0.01)
			_at.clear()
			_went.clear()
		_step()
		now += STEP
		hours -= STEP / game.clock.seconds_per_hour
		if OS.has_environment("SOON") and 26 in game.squad.sweep.floors and not has_meta("soon"): # the next floor right away
			set_meta("soon", true)
			for floor: int in game.squad.sweep._since:
				game.squad.sweep._since[floor] -= 48.0
			for floor in 27:
				game.squad.sweep._scouted[floor] = true
			game.squad.sweep._next_at = 0.0
		var army := "%s, %d men, %d civilians with them" % [game.squad.sweep.floors, game.squad.men.size(), game.squad.rescue.with.size()]
		if army != _army:
			_army = army
			print("      day %d, %.1f h: floors %s" % [game.clock.day, game.clock.hour, army])
		for man in game.squad.men:
			_watch(man, man.surname())
		for one: Folk in game.alife.people:
			if one.is_out() and (one is Officer or not one is Soldier):
				_watch(one, one.id_of())
	print("      until day %d, %.1f h: %s on %d, floors %s" % [game.clock.day, game.clock.hour, Squad.Task.keys()[game.squad.task], game.squad.rests_on(), game.squad.sweep.floors])
	print("WRONG in total: %d" % _told.size())
	get_tree().quit()


func _watch(one: Person, who: String) -> void:
	var was: String = _at.get(who, one.place)
	_at[who] = one.place
	if not one.does in IDLE:
		_went.erase(who)
	if was == one.place:
		return
	var went: Array = _went.get(who, [])
	if went and not (went[-1][1] == one.place and went[-1][2] == was): # somewhere else than back
		went = []
	went.append([now, was, one.place])
	_went[who] = went
	if went.size() < TOO_OFTEN or now - went[-TOO_OFTEN][0] > WITHIN:
		return
	var key := "%s %s" % [who, " and ".join([Building.short(was), Building.short(one.place)] if was < one.place else [Building.short(one.place), Building.short(was)])]
	_told[key] = _told.get(key, 0) + 1
	if _told[key] <= 4:
		print("%s day %d, %.2f h: %s, %d times. %s" % ["WRONG" if _told[key] == 1 else "     ", game.clock.day, game.clock.hour, key, went.size(), _about(one)])


func _about(one: Person) -> String:
	if one is Folk and not (one is Soldier and not one is Officer):
		var band := game.alife.band_of(one)
		return band.words() if band else ""
	var squad := game.squad
	return "%s x%d solo %s floor %d door %s target %s trip %s looks %s round %s\n        %s\n        %s" % [Squad.Task.keys()[squad.task], one.x, squad.sweep.solo, squad.sweep.floor_now, squad._door, squad._target, squad.sweep._trip, squad.sweep._looks_at_floors, squad.sweep._round, squad.men.map(func(man: Soldier) -> String: return "%s in %s x%d %s" % [man.surname(), Building.short(man.place), man.x, Soldier.Does.keys()[man.does]]), "\n        ".join(squad.doing())]


func _pass(hours: float) -> void:
	game.clock.advance(hours)
	game.converts.pass_hours(hours)
	game.alife.pass_hours(hours)
	game.mimic.pass_hours(hours)


func _step() -> void:
	game.clock.advance(STEP / game.clock.seconds_per_hour)
	for part: Callable in [game.flight._process, game.blackout._process, game.dangers._process, game.mimic._live, game.bullets.update, game.squad._process, game.alife._process, game.converts._process, game.factions._process]:
		part.call(STEP)
	if OS.has_environment("QUIET"):
		game.mimic.state = Mimic.State.AWAY
	if game.mimic.state == Mimic.State.GRAB:
		game.survivor.let_go()
		game.mimic.settle()
		game.mimic.state = Mimic.State.ROAM
