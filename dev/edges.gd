extends "res://dev/alife.gd"
## Development only: nobody is ever where one cannot walk, beyond the end of a hall or in the wall of a closet, where the
## survivor would neither see nor reach them. After `--`: a part to run only that.

const EDGE_PARTS := ["walls", "flees", "backs", "days"]
## Going round a corner they are this far beyond for a moment, no further.
const A_LITTLE := 1.0
var beyond := {}


func _ready() -> void:
	SaveGame.file = "user://edges_test.save"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 55}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	alife = game.alife
	await wait(0.4)
	game.clock.running = false
	for one: Node in [game, squad, game.flight, game.factions, mimic, alife, game.converts, game.room_calls]:
		one.set_process(false)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	for part: String in EDGE_PARTS:
		if what == "" or part in what.split(","):
			seed(11)
			if part != "days":
				_clear_all()
			call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## How far somebody is beyond the edge of where they are.
func far_beyond(one: Object) -> float:
	var level := game.place_called(one.place)
	return maxf(level.walk_from - one.x, one.x - level.walk_to)


func note(one: Object, at: String) -> void:
	if one.place and far_beyond(one) > A_LITTLE:
		var key := "%s in %s %s" % [Alife.id_of(one), Building.short(one.place), at]
		beyond[key] = maxf(beyond.get(key, 0.0), roundf(far_beyond(one)))


## Every kind of place there is, but the ducts.
func rooms() -> Array:
	return Building.WIDTHS.keys().filter(func(room: String) -> bool: return Flats.exists(Building.place(room)) and not Building.is_duct(Building.place(room)))


func _tell(what: String) -> void:
	check("%s: %s" % [what, beyond.keys().slice(0, 12).map(func(key: String) -> String: return "%s by %d" % [key, beyond[key]])], beyond.is_empty())
	beyond.clear()


func _walls() -> void:
	var one := put("Resident", "survivors", HALL, 700.0, {does = "settles"})
	var it := game.converts.make(24)
	var walkers: Array = [one, squad.men[0], squad.pilot, it]
	var all := rooms()
	for room: String in all:
		var level := game.place_called(Building.place(room))
		for who: Person in walkers:
			for side: float in [-1.0, 1.0]:
				who.enter(Building.place(room), level.walk_from if side < 0.0 else level.walk_to)
				for i in 30:
					who.walk_to(level.width / 2.0 + side * 9000.0, Person.RUNS, 0.1)
				note(who, "walking")
				who.enter(Building.place(room), level.width / 2.0 + side * 9000.0)
				note(who, "coming in")
	_tell("whoever walks on stops at the end, in %d places" % all.size())


## They run from a soldier and hide, wherever they are. With holes about, which they get away from.
func _flees() -> void:
	squad.task = Squad.Task.SEARCH
	var man: Soldier = squad.men[0]
	for room: String in rooms():
		_clear_all()
		squad.task = Squad.Task.SEARCH
		game.clock.hour = 13.0
		var level := game.place_called(Building.place(room))
		for side: float in [0.1, 0.9]:
			var at := lerpf(level.walk_from, level.walk_to, side)
			var one := put("Resident %d" % (10 * side), "survivors", room, at, {does = "settles", brave = 0.1})
			one.mind.lessons.holes = 1.0
			man.enter(Building.place(room), clampf(level.width / 2.0, level.walk_from, level.walk_to))
			var hole := Alife._sign("vent", one.place, at - 20.0 * signf(side - 0.5), 0.0, Mind.IT, 0.0)
			var hole_at := one.place
			var band := alife.band_of(one)
			band._foe = man.id_of()
			band._run_from(man)
			for i in 120:
				alife._signs[hole_at] = [[hole], alife._lived]
				band._flee(one, 0.1) if band.wants == Band.Wants.FLEE else band._hide(one, 0.1)
				note(one, "running")
				if i == 10 or i == 60:
					band.want(Band.Wants.HIDE)
				if i == 40:
					band._run_from(man)
			var here := game.place_called(one.place)
			if absf(here.to_stand(one.x) - one.x) > 5.0:
				beyond["%s hides in %s at %d, half out of the picture" % [one.called, Building.short(one.place), one.x]] = 1.0
	_tell("nobody runs or hides past the edge")


## Steps back from a gun, with the wall behind them.
func _backs() -> void:
	for room: String in rooms():
		_clear_all()
		var level := game.place_called(Building.place(room))
		var one := put("Resident", "survivors", room, level.walk_to - 8.0, {does = "settles"})
		one.facing = -1.0
		alife.gunpoint._of[one.id_of()] = {saw = 1.0, aimed = 1.0, since = 0.0, way = Gunpoint.Way.BACKS, looks = 0.0, back = 3.0, went = false}
		for i in 30:
			alife.gunpoint.works(one, 0.1)
			note(one, "stepping back")
	_tell("nobody steps back into the wall")


## The whole building by itself, with the Mimic and the soldiers.
func _days() -> void:
	game.clock.day = 2
	game.clock.hour = 9.0
	mimic.settle()
	var until := Time.get_ticks_msec() + 60000
	var gone := 0.0
	while Time.get_ticks_msec() < until:
		game.clock.advance(STEP / 180.0)
		mimic._live(STEP)
		for part: Node in [game.converts, game.room_calls, game.flight, squad, game.factions, alife]:
			part._process(STEP)
		game.bullets.update(STEP)
		game.speech._go_on(STEP)
		gone += STEP
		# In a vent the Mimic comes from behind the wall.
		for one: Object in squad.everybody() + squad.guests.all + alife.alive() + game.converts.alive() + ([mimic] if mimic.state != Mimic.State.AWAY and mimic._hole.is_empty() else []):
			if one.place and game.is_loaded(one.place) and not Building.is_duct(one.place) and not (one is Soldier and not one.is_out()):
				note(one, Mimic.State.keys()[one.state] if one is Mimic else ("%s %s" % [Soldier.Does.keys()[one.does], Band.Wants.keys()[alife.band_of(one).wants]] if one is Folk else str(one.does)))
	_tell("in %.1f hours of the building, soldiers %s" % [gone / 180.0, Squad.Task.keys()[squad.task]])
