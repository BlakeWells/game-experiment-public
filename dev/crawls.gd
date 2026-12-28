extends "res://dev/civilians.gd"
## Development only: everybody who walks by themselves gets below a fallen ceiling, slowly and down on the floor, seen or not.
## See Crawl. After `--`: a part to run only that, or a folder for pictures.

const FALLEN := "hall_25_east"
const AWAY := 170.0
const TICK := 0.05

var _shoots := ""


func _ready() -> void:
	SaveGame.file = "user://crawls_test.save"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4711}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	alife = game.alife
	await wait(0.4)
	game.clock.running = false
	for number: int in game.building.live:
		game.building.live[number] = true
	for section: String in game.building.plugs:
		game.building.plugs[section] = true
	for one: Node in [squad, game.flight, game.factions, mimic, alife, game.converts]:
		one.set_process(false)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	_shoots = what if "/" in what else ""
	for part: String in ["each", "ways", "runs"]:
		if what == "" or _shoots or what == part:
			seed(11)
			_clear_all()
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func gap() -> LowGap:
	return game.place_called(Building.place(FALLEN)).get_node("LowGap") as LowGap


## Sends somebody from one side to the other. Returns [seconds, the picture right below it, whether they arrived].
func send(one: Object, go: Callable, frame: Callable, side: float) -> Array:
	var from := gap().middle() - side * AWAY
	var to := gap().middle() + side * AWAY
	one.place = Building.place(FALLEN)
	one.x = from
	var took := 0.0
	var below := -1
	while took < 40.0 and absf(one.x - to) > 3.0:
		go.call(to)
		took += TICK
		if below < 0 and absf(one.x - gap().middle()) < 6.0:
			below = frame.call()
			if _shoots and one.is_shown():
				await get_tree().process_frame
				game.survivor.facing = -1.0
				await wait(0.5)
				await picture("crawl_%s" % str(one.get("look") if one.get("look") else one.get_script().get_global_name()).to_lower())
	if one is CanvasItem:
		one.visible = false
	return [took, below, absf(one.x - to) <= 3.0]


## The hall is too dark for pictures.
func _shine() -> void:
	for at: float in [-60.0, 60.0]:
		var light := PixelLight.new()
		light.kind = PixelLight.Kind.GLOW
		light.reach = 190.0
		light.energy = 0.3
		light.needs_power = false
		light.can_falter = false
		light.position = Vector2(gap().middle() + at, 230.0)
		game.level.add_child(light)


func is_in(frame: int, clip: Array) -> bool:
	return frame >= clip[0] and frame < clip[0] + clip[1]


func _each() -> void:
	for sees: bool in [true, false]:
		game.resume(Building.place(FALLEN) if sees else game.APARTMENT, gap().middle() + 150.0 if sees else 1200.0)
		if sees and _shoots:
			game.survivor.facing = -1.0
			_shine()
		await wait(0.2)
		var how := "seen" if sees else "unseen"
		var low := func(one: Person, clip: Array, body: Sprite2D) -> Callable:
			return func() -> int:
				one.show_himself(TICK) if one is Soldier else one.show_themselves()
				return -2 if not sees else 1 if is_in(body.frame, clip) else 0
		var all := []
		var civilian := one_who("settles", FALLEN, 900.0)
		all.append([civilian, Folk.PICTURES.sneak, Person.RUNS, civilian._body])
		for man: Soldier in squad.men + [squad.pilot]:
			man.start(Soldier.Does.STANDS)
			all.append([man, man.clips.crawl, Person.RUNS, man._body])
		var convert := game.converts.make(25)
		convert.does = Convert.Does.HUNTS
		all.append([convert, Folk.PICTURES.sneak, Convert.RUNS_AT, convert._body])
		for one: Array in all:
			var who: Person = one[0]
			for side: float in [1.0, -1.0]:
				var got: Array = await send(who, func(to: float) -> void: who.walk_to(to, one[2], TICK), low.call(who, one[1], one[3]), side)
				var free: float = AWAY * 2.0 / one[2]
				check("%s, %s: %s runs through in %.1f seconds instead of %.1f" % [how, "to the right" if side > 0.0 else "to the left", who.called if who.called else who.get_script().get_global_name(), got[0], free], got[2] and got[0] > free + 2.0 and got[0] < free + 6.0)
				check("  down on the floor below it", got[1] != 0 and got[1] != -1)
			who.place = game.APARTMENT
		var hurt: Soldier = squad.men[0]
		var other: Soldier = squad.men[1]
		other.carries = hurt
		var dragged: Array = await send(other, func(to: float) -> void: other.walk_to(to, Casualty.DRAGS, TICK), low.call(other, other.clips.crawl, other._body), 1.0)
		check("%s: somebody who drags another one gets through too, in %.1f seconds" % [how, dragged[0]], dragged[2] and dragged[1] != 0)
		other.carries = null
		other.place = game.APARTMENT
		mimic.state = Mimic.State.HUNT
		mimic.fury = 0.0
		var beast: Array = await send(mimic, func(to: float) -> void:
			mimic._play("walk")
			mimic._move(to, mimic.place, Mimic.RUNS, TICK), func() -> int:
			mimic._show()
			return -2 if not sees else 1 if is_in(mimic.frame, Mimic.CLIPS.crawl) else 0, -1.0)
		check("%s: the Mimic gets through in %.1f seconds, on its belly" % [how, beast[0]], beast[2] and beast[0] > 4.0 and beast[1] != 0 and beast[1] != -1)
		mimic.state = Mimic.State.AWAY
		convert.place = ""


## They know that there is a way, and take another one when that is as good.
func _ways() -> void:
	var here := Building.place(FALLEN)
	var left := gap().middle() - AWAY
	var right := gap().middle() + AWAY
	check("the hall is not shut for the Mimic and converts", not game.building.is_barred(here, left, right))
	check("soldiers know the way", not squad._way_to(squad._walks(here, left), here, right).is_empty())
	check("and people", Walking.shut_between(game, here, left, right) == null)
	check("it can be looked through", Senses.doors_between(game, here, left, right).is_empty())
	check("everybody counts what it costs", LowGap.costs(game, here, left, right) > 0.0 and LowGap.costs(game, here, right, right + 100.0) == 0.0)


## The Mimic does not throw itself through it, and whoever is chased gains nothing and loses nothing.
func _runs() -> void:
	var here := Building.place(FALLEN)
	game.resume(here, gap().middle() + 200.0)
	await wait(0.2)
	mimic.place = here
	mimic.x = gap().middle() - 200.0
	mimic.state = Mimic.State.HUNT
	check("it does not charge through", not mimic._is_run_free(game.survivor.world_x))
	mimic.facing = 1.0
	mimic._begin_charge()
	check("and a charge ends before it (%d of %d)" % [mimic._charges_to, gap().middle()], mimic._charges_to < gap().middle() - LowGap.UNDER)
	mimic.state = Mimic.State.AWAY
	var one := one_who("settles", FALLEN, gap().middle() - AWAY)
	one.place = here
	game.resume(game.APARTMENT, 1200.0)
	one.living()._ate = true
	one.living().job = {deed = "search", place = here, x = gap().middle() + AWAY, worth = 1.0}
	one.living().band.want(Band.Wants.DO, [here, gap().middle() + AWAY])
	live(14.0, func() -> bool: return one.x > gap().middle() + AWAY - 40.0)
	check("somebody who has business on the other side gets there (%d)" % (one.x - gap().middle()), one.x > gap().middle() + 80.0)
	var man: Soldier = squad.men[0]
	man.start(Soldier.Does.STANDS)
	man.enter(Building.place("hall_25_south"), 300.0)
	var to := gap().middle() - AWAY
	var took := 0.0
	while took < 60.0 and not (man.place == here and absf(man.x - to) < 3.0):
		squad._travel(man, here, to, Person.WALKS, TICK)
		took += TICK
	check("a soldier on his way finds through it (%s %d, %.0f seconds)" % [Building.short(man.place), man.x, took], man.place == here and absf(man.x - to) < 3.0)
