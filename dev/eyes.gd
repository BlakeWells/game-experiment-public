extends "res://dev/soldiers.gd"
## Development only: what the soldiers see and hear by themselves, what they follow, and that one can hide from them.
## After `--`: a folder for pictures, or nothing.

const HALL := "hall_25_west"
var man: Soldier


func _ready() -> void:
	SaveGame.file = "user://eyes_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	await wait(0.4)
	seed(3)
	if OS.get_cmdline_user_args():
		await _pictures()
	else:
		game.clock.running = false
		for one: Node in [squad, game.flight, game.factions, mimic]:
			one.set_process(false)
		_sees()
		_hears()
		_lights()
		_follows()
		await _hides()
		_fires_on()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## Both stand in a hall with nothing to do, looking to the right.
func stand(x := 300.0, day := 7, hour := 12.0) -> void:
	back_to_life()
	mimic.settle()
	mimic.state = Mimic.State.AWAY
	at(day, hour)
	for path: Dictionary in [game.traces.strange, game.traces.marks]:
		path.clear()
	squad.sweep.solo = false
	squad.sweep.start_over()
	squad.senses.forget()
	squad.leads.start_over()
	squad._go(Squad.Task.SEARCH)
	squad.cleared = {}
	squad.distrusts_until = 0.0
	squad.outlaw = ""
	squad._visits = ""
	squad._target = []
	squad._lamps_left = 0
	squad._wary = 0.0
	squad._still_for = 0.0
	squad._stop_wait = 0.0
	man = squad.men[0]
	for i in 2:
		squad.men[i].enter(Building.place(HALL), x - 58.0 * i)
		squad.men[i].facing = 1.0
		squad.men[i].start(Soldier.Does.STANDS)


## Only the eyes, for so many seconds: nobody moves.
func look(seconds: float) -> float:
	var gone := 0.0
	while gone < seconds and not squad.senses.sees_it(man) and not squad.senses.sees_person(man):
		squad.senses.run(STEP)
		gone += STEP
	return gone


func put_it(x: float, state := Mimic.State.ROAM) -> void:
	mimic.place = Building.place(HALL)
	mimic.x = x
	mimic.state = state


func _sees() -> void:
	game.building.live[25] = false
	stand()
	man.gun_light_on = false
	squad.men[1].gun_light_on = false
	print("      light in the hall %.2f" % squad.senses.light_at(Building.place(HALL), 700.0))
	put_it(700.0)
	look(4.0)
	check("in the dark, 400 away, he does not see it", not squad.senses.sees_it(man))
	man.gun_light_on = true
	var took := look(4.0)
	check("with his light on it he does, after a moment (%.2f s)" % took, squad.senses.sees_it(man) and took > 0.4 and took < 3.0)
	stand()
	man.gun_light_on = true
	put_it(380.0)
	var near := look(4.0)
	check("sooner when it is near (%.2f s)" % near, squad.senses.sees_it(man) and near < took)
	stand()
	man.gun_light_on = true
	man.facing = -1.0
	squad.men[1].facing = -1.0
	put_it(500.0)
	look(4.0)
	check("not behind his back", not squad.senses.sees_it(man))
	stand()
	man.gun_light_on = true
	put_it(700.0)
	mimic._hole = {low = false}
	var hole := look(9.0)
	mimic._hole = {}
	check("much later while it hangs out of the ceiling (%.2f s)" % hole, hole > took * 2.0)
	stand()
	put_it(620.0)
	run(6.0, func() -> bool: return squad.task == Squad.Task.CONTACT)
	check("then they open fire", squad.task == Squad.Task.CONTACT)


func _hears() -> void:
	for loud: float in [0.3, 0.42, 0.55, 0.9]:
		var ears := Mimic.EARS if loud < 0.5 else Mimic.EARS_LOUD
		print("      loudness %.2f: he hears it from %d, the monster from about %d" % [loud, squad.senses.of(squad.men[0]).hears_from(loud), loud * Building.CARRIES * ears])
	stand()
	man.facing = -1.0
	var reach := squad.senses.of(man).hears_from(0.42)
	check("his ears are less than half as good", reach < 0.42 * Building.CARRIES * Mimic.EARS * 0.5)
	squad.hear_steps(Building.place(HALL), man.x + reach + 60.0, 0.42)
	check("steps too far away are not heard", squad._wary == 0.0)
	squad.hear_steps(Building.place(HALL), man.x + reach - 60.0, 0.42)
	check("nearer ones are", squad._wary > 0.0 and squad._hears_at > 0.0)
	away_it()
	run(0.3)
	check("he turns round, gun and light up", man.facing > 0.0 and man.does == Soldier.Does.AIMS and man.gun_light_on)
	run(10.0, func() -> bool: return man.x > 450.0)
	check("then he goes and looks (%s)" % squad.leads.words(), man.x > 450.0)


func away_it() -> void:
	mimic.state = Mimic.State.AWAY


func _lights() -> void:
	stand()
	run(0.2)
	check("out below by day his light is on", man.gun_light_on)
	game.building.live[25] = true
	run(0.2)
	check("also where a lamp burns", man.gun_light_on)
	game.building.live[25] = false
	stand(300.0, 7, 22.0)
	squad.sweep.solo = true
	man = squad.leader()
	man._choose_light()
	check("alone at night he goes quietly, with goggles", man.sees == Soldier.Sees.NIGHT_VISION)
	squad._wary = 5.0
	man._choose_light()
	check("until something is about", man.gun_light_on)


func _follows() -> void:
	stand()
	for i in 5:
		game.traces.add_strange(Building.place(HALL), 420.0 + 100.0 * i, "ooze", 1.0, 1.0)
	var seen := {}
	run(30.0, func() -> bool:
		if squad.leads.is_on():
			seen[squad.leads.now.kind] = true
		return man.x > 800.0)
	check("they follow slime to its end (at %d, %s)" % [man.x, seen.keys()], man.x > 800.0 and seen.has("ooze"))
	run(60.0, func() -> bool: return not squad.leads.is_on())
	check("search there, and then it is over", not squad.leads.is_on())
	check("all of it is known now", squad.leads.signs_in(Building.place(HALL)).filter(func(clue: Dictionary) -> bool: return clue.kind == "ooze").is_empty())
	stand()
	game.traces.add(Building.place(HALL), 420.0, "blood", 1.0, 1.0)
	run(3.0, func() -> bool: return squad.leads.is_on())
	check("the blood of the survivor as well", squad.leads.is_on() and squad.leads.now.who == "person")


func _hides() -> void:
	game.building.live[25] = true
	await go(HALL, 620.0)
	game.building.live[25] = false
	game.level.set_power(false)
	stand()
	for one in squad.men:
		one.gun_light_on = false
	game.survivor.crouching = true
	look(5.0)
	check("crouching in the dark they do not see me", not squad.senses.sees_person(man))
	game.survivor.crouching = false
	man.gun_light_on = true
	look(5.0)
	check("standing in their light they do", squad.senses.sees_person(man))
	stand()
	man.facing = -1.0
	squad.men[1].facing = -1.0
	game.be_heard(game.survivor.position, 0.6)
	check("they hear me run", squad._hears_at > 0.0 and squad._still_for > 0.0)
	stand()
	game.survivor.state = Survivor.State.HIDDEN
	squad.leads.go_to(Building.place(HALL), 620.0, "noise", "person")
	var there := false
	for i in 900:
		squad._process(STEP)
		game.survivor.state = Survivor.State.HIDDEN
		there = there or absf(man.x - 620.0) < 60.0
		if there and not squad.leads.is_on():
			break
	check("in a closet they search beside me and go on", there and not squad.leads.is_on() and squad.task == Squad.Task.SEARCH)


## It walks away from the only one who stands, in plain sight.
func _fires_on() -> void:
	game.survivor.crouching = true # out of the line of fire
	game.survivor.state = Survivor.State.IDLE
	for hurt: bool in [false, true]:
		stand()
		squad.casualty.knock_out(squad.men[1], 0.0)
		put_it(520.0)
		run(4.0, func() -> bool: return squad.task == Squad.Task.CONTACT)
		mimic._beaten = hurt
		mimic.wounds = mimic.wounds_bears if hurt else 0.0
		var rounds: int = man.kit.rounds + man.kit.magazines * 30
		for i in 80:
			mimic.state = Mimic.State.LEAVE
			mimic.x = minf(mimic.x + 3.0, 900.0)
			squad._process(STEP)
		var fired: int = rounds - man.kit.rounds - man.kit.magazines * 30
		check("he keeps shooting while it walks away%s (%d rounds)" % [", also when it is beaten" if hurt else "", fired], fired >= 9)
	mimic.wounds = 0.0
	mimic._beaten = false


## Watched from the survivor's flat, so that nobody is in their way.
func _pictures() -> void:
	game.building.live[25] = false
	stand(330.0)
	game.spectator.watch(2)
	game.soldier_view.visible = true
	for i in 6:
		game.traces.add_strange(Building.place(HALL), 480.0 + 70.0 * i, "ooze", 1.0, 1.0)
	await wait(1.7)
	await picture("eyes_trail")
	game.soldier_view.visible = false
	await wait(0.4)
	await picture("eyes_lights")
	put_it(man.x + 420.0, Mimic.State.LISTEN)
	game.soldier_view.visible = true
	await wait(0.5)
	await picture("eyes_suspects")
