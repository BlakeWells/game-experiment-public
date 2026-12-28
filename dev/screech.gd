extends "res://dev/hunted.gd"
## Development only: when it screeches, whom that stuns and for how long, and that one can still get away.
## Give a folder for pictures.


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.mimic.hunger.level = 0.5
	get_window().unfocusable = true
	game.keys_work = false
	game.help.visible = false
	seed(4)
	await wait(0.5)
	game.travel(Mimic.HALLWAY, "OutsideMyDoor")
	await wait(1.0)
	game.level.set_power(true)
	await _close()
	await _again()
	await _far()
	await _low()
	await _others()
	print("WRONG in total: ", bad)
	get_tree().quit()


## In full light, standing still, with the mimic looking that way. It knows already, all but the last of it.
func meet_at(survivor_x: float, mimic_x: float) -> void:
	set_up(survivor_x, mimic_x, signf(survivor_x - mimic_x))
	game.survivor.facing = 1.0
	game.mimic._glare_rests = 60.0 # the beam in its face is for dev/dazzled
	game.mimic.roused = 0.9


func screeches(seconds := 1.5) -> bool:
	return await until(func() -> bool: return game.mimic.screech.is_on(), seconds)


func _close() -> void:
	var m := game.mimic
	var s := game.survivor
	set_up(700.0, 820.0, -1.0)
	m.roused = 0.0
	s.holding_breath = true
	game.noise.emit(Vector2(700, 300), 0.3)
	check("a sound alone does not make it screech", not await screeches(0.5))
	meet_at(700.0, 840.0)
	game.flashlight.on = true
	check("it screeches when it is certain", await screeches())
	check("the survivor is stunned (%s)" % s._clip, s.is_stunned() and s._clip == "cringe")
	var from := s.world_x
	s.sprinting = true
	s.direction = -1.0
	var lasted := 0.0
	var shots := 0
	while s.is_stunned() and lasted < 2.0:
		if lasted > shots * 0.12:
			await picture("close_%d" % shots)
			shots += 1
		await get_tree().process_frame
		lasted += get_process_delta_time()
	check("for about half a second (%.2f)" % lasted, lasted > 0.35 and lasted < 0.65)
	check("and does not move meanwhile", absf(s.world_x - from) < 2.0)
	for i in 100: # the keys are read every frame
		s.sprinting = true
		s.direction = -1.0
		if i == 12:
			await picture("runs")
		await get_tree().process_frame
	await until(func() -> bool:
		s.sprinting = true
		s.direction = -1.0
		return not m.screech.is_on(), 2.0)
	check("whoever runs then is away before it moves (%d ahead)" % m.gap(), m.gap() > 200.0)
	s.direction = 0.0
	s.sprinting = false


func _again() -> void:
	var m := game.mimic
	meet_at(700.0, 840.0)
	await screeches()
	await until(func() -> bool: return not m.screech.is_on(), 2.0)
	m.screech._rests = 0.0
	m.x = 840.0
	m.state = Mimic.State.LISTEN
	m._wait = 60.0
	check("not a second time while it still sees them", not await screeches(1.0))
	m.screech._unseen.survivor = Screech.LOST_AFTER + 1.0
	game.survivor.let_go()
	game.survivor.place(700.0)
	m.x = 840.0
	m.facing = -1.0
	m.roused = 0.9
	m.state = Mimic.State.LISTEN
	m._wait = 60.0
	check("but again after it had lost them", await screeches())


func _far() -> void:
	await wait(1.0)
	meet_at(700.0, 950.0)
	check("from further away as well", await screeches(2.5))
	check("without a stun (%d away)" % game.mimic.gap(), not game.survivor.is_stunned())
	await wait(0.25)
	await picture("far")
	meet_at(700.0, 840.0)
	game.mimic.turned = 0.0
	game.mimic.ruse = "stroll"
	game.mimic.ruse_until = INF
	game.mimic._smiles = 5.0
	check("never while it looks like a person", not await screeches(0.7))
	game.mimic.turned = 1.0
	game.mimic.ruse = ""


func _low() -> void:
	var s := game.survivor
	s.crouching = true
	meet_at(700.0, 840.0)
	s.crouching = true
	s.crouch_at_once()
	check("somebody who sneaks", await screeches(2.5))
	check("stays down (%s)" % s._clip, s.is_stunned() and s._clip == "low_breath")
	await wait(0.2)
	await picture("low")
	var stood := false
	for i in 40:
		stood = stood or s.state == Survivor.State.IDLE
		await get_tree().process_frame
	check("and does not stand up afterwards", not stood)
	s.crouching = false


## Two soldiers in one hall: one screech for both, and none while it only looks at them through a grille.
func _others() -> void:
	var m := game.mimic
	var here := Mimic.HALLWAY
	game.flashlight.on = false
	game.squad.set_process(false)
	set_up(300.0, 1000.0)
	m.set_process(false)
	for i in 2:
		var man := game.squad.men[i]
		man.place = here
		man.x = 1120.0 + 40.0 * i
		man.does = Soldier.Does.STANDS
		man.gun_light_on = true
	m.screech.forget()
	m.state = Mimic.State.SPY
	check("silent while it spies on soldiers", not m.screech.mind(0.05, false))
	m.state = Mimic.State.ROAM
	m.facing = -1.0
	check("and with its back to them", not m.screech.mind(0.05, false))
	m.facing = 1.0
	for i in 40:
		m._use_senses(0.05)
	check("it screeches at a soldier in front of it", m.screech.mind(0.05, false))
	var again := 0
	for i in 400:
		var was := m.screech.is_on()
		m.screech.mind(0.05, false)
		again += 1 if m.screech.is_on() and not was else 0
	check("once for both, as long as it sees them", again == 0)
	check("the survivor is too far off to be stunned", not game.survivor.is_stunned())
