extends "res://dev/grab.gd"
## Development only: the tentacle of the Mimic. Whom it catches, whom it goes over, and what becomes of them.

const NOWHERE := 60.0


func _ready() -> void:
	get_tree().create_timer(100.0).timeout.connect(get_tree().quit)
	await begin()
	var m := game.mimic
	_when()
	await _me()
	await _low()
	await _others()
	await _shot()
	await _hunts()
	check("nothing is left of it", m.lash._ropes == null and m.lash._stage == null and m.lash.who == null)
	print("WRONG in total: ", bad)
	get_tree().quit()


func ready_for(survivor_x: float, mimic_x: float) -> void:
	var m := game.mimic
	m.lash.drop()
	set_up(survivor_x, mimic_x, signf(survivor_x - mimic_x))
	game.needs.levels.health = 1.0
	m.abilities["lash"] = 1
	m.lash.rests = 0.0
	m._grace = NOWHERE
	m._charge_rests = NOWHERE
	m.screech._rests = NOWHERE
	m._glare_rests = NOWHERE
	m.state = Mimic.State.OFF
	game.survivor.crouching = false


func _when() -> void:
	var m := game.mimic
	ready_for(X, X + 220.0)
	var me := game.survivor
	check("it may, once it has learned it", m.lash.may(me, X))
	m.abilities.erase("lash")
	check("not before that", not m.lash.may(me, X))
	check("and it can learn it", "lash" in m._wants(""))
	ready_for(X, X + 220.0)
	check("not from right beside them", not m.lash.may(me, m.x - 60.0))
	check("not from far away", not m.lash.may(me, m.x - 600.0))
	m.lash.rests = 1.0
	check("not twice in a row", not m.lash.may(me, X))
	m.lash.rests = 0.0


func _me() -> void:
	var m := game.mimic
	var me := game.survivor
	ready_for(X, X + 220.0)
	m.lash.begin(X)
	await wait(Lash.WINDS * 0.6)
	check("there is time to get down", m.lash.part == Lash.Part.WINDS and me.world_x == X)
	await until(func() -> bool: return m.lash.has(me), 2.0)
	check("whoever stands is caught", m.lash.has(me) and game.is_held_fast())
	await until(func() -> bool: return m.lash.fall != Lash.Fall.HELD, 3.0)
	check("and thrown", m.lash.fall == Lash.Fall.FLIES)
	await until(func() -> bool: return m.lash.is_screaming(), 1.0)
	check("then it screams", m.lash.is_screaming() and m._clip != "dash")
	await until(func() -> bool: return m.lash.fall != Lash.Fall.FLIES, 3.0)
	print("      from %d to %d, health %.2f" % [X, me.world_x, game.needs.levels.health])
	check("away from it", X - me.world_x > 120.0 and X - me.world_x < 420.0)
	check("it hurts, and does not kill", game.needs.levels.health < 0.9 and game.needs.levels.health > 0.7)
	await until(func() -> bool: return not m.lash.has(me), 3.0)
	check("on their feet before it is there", not game.is_held_fast() and me.self_modulate.a == 1.0 and gap_to(me) > 150.0)
	await until(func() -> bool: return m.state == Mimic.State.CHARGE, 2.0)
	check("and then it charges", m.state == Mimic.State.CHARGE and not m.lash.is_on())
	await until(func() -> bool: return m.state != Mimic.State.CHARGE, 4.0)
	check("whoever stays there is taken hold of", m.state == Mimic.State.GRAB and m.grab.has(me))
	m.grab.let_go()
	m.state = Mimic.State.OFF
	me.let_go()
	await wait(0.2)
	# And whoever runs is out of its way.
	ready_for(X, X + 220.0)
	m.lash.begin(X)
	await until(func() -> bool: return m.lash.fall == Lash.Fall.FLIES, 3.0)
	await until(func() -> bool: return m.lash.fall == Lash.Fall.NONE, 4.0)
	await until(func() -> bool:
		me.direction = -1.0
		me.sprinting = true
		return m.state == Mimic.State.CHARGE, 3.0)
	await until(func() -> bool:
		me.direction = -1.0
		me.sprinting = true
		return m.state != Mimic.State.CHARGE, 4.0)
	print("      it is at %d, they are at %d" % [m.x, me.world_x])
	check("whoever runs gets away from the charge", m.state != Mimic.State.GRAB)
	m.state = Mimic.State.OFF
	me.direction = 0.0
	await wait(0.1)


func gap_to(me: Survivor) -> float:
	return absf(game.mimic.x - me.world_x)


func _low() -> void:
	var m := game.mimic
	ready_for(X, X + 220.0)
	m.lash.begin(X)
	await until(func() -> bool:
		game.survivor.crouching = true
		return not m.lash.is_on(), 3.0)
	check("whoever crouches is missed", m.lash.missed == 1 and game.needs.levels.health > 0.95 and game.survivor.world_x == X)
	check("and it is after them again", m.state != Mimic.State.LASH)
	game.survivor.crouching = false


func _others() -> void:
	var m := game.mimic
	alife.process_mode = Node.PROCESS_MODE_DISABLED # so that nobody runs away or gets down
	var cop := somebody("Ortiz", X, {career = "police", wears = {top = "swat"}, gun = "mp5", vest = true})
	var man: Soldier = game.squad.called("james")
	man.does = Soldier.Does.STANDS
	for one: Soldier in [cop, man]:
		one.enter(Mimic.HALLWAY, X)
		one.start(Soldier.Does.STANDS)
		ready_for(X - 500.0, X + 200.0)
		one.kneels = true
		m.lash.begin(X)
		await until(func() -> bool: return not m.lash.is_on(), 3.0)
		check("%s on their knees: missed" % one.called, one.x == X and one.does != Soldier.Does.HELD)
		one.kneels = false
		ready_for(X - 500.0, X + 200.0)
		m.lash.begin(X)
		await until(func() -> bool: return m.lash.has(one), 3.0)
		check("%s, plates and all: caught" % one.called, m.lash.has(one) and one.does == Soldier.Does.HELD)
		await wait(0.1)
		check("%s is drawn once" % one.called, m.lash.is_drawing(one) and not one.visible)
		await until(func() -> bool: return m.lash.fall == Lash.Fall.LIES, 3.0)
		m.state = Mimic.State.OFF
		m._wait = NOWHERE
		await until(func() -> bool: return not m.lash.has(one), 4.0)
		alife.process_mode = Node.PROCESS_MODE_INHERIT
		await wait(0.1)
		alife.process_mode = Node.PROCESS_MODE_DISABLED
		print("      %s from %d to %d, does %s, shown %s, health %.2f" % [one.called, X, one.x, Soldier.Does.keys()[one.does], one.visible, one.needs.levels.health])
		check("%s was thrown away from it, and is there again" % one.called, X - one.x > 100.0 and one.visible and one.does in [Soldier.Does.STANDS, Soldier.Does.DOWN] and one.needs.levels.health > 0.5)
		one.enter(Mimic.HALLWAY, X)
		one.start(Soldier.Does.STANDS)
		one.kneels = false
		ready_for(X - 500.0, X + 200.0)
		m._angry_at_men = NOWHERE
		m.lash.begin(X)
		await until(func() -> bool: return m.lash.prey != null and not m.lash.is_on(), 5.0)
		alife.process_mode = Node.PROCESS_MODE_INHERIT
		await until(func() -> bool: return m.state != Mimic.State.CHARGE, 4.0)
		check("%s: at the end it attacks" % one.called, one.does in [Soldier.Does.FALLS, Soldier.Does.DOWN, Soldier.Does.FLINCHES] and m.state == Mimic.State.PURSUE)
		await until(func() -> bool:
			if not one is Folk: # his team is not in the building, and only a team that is lives
				one.live(get_process_delta_time())
			return one.does == Soldier.Does.DEAD, 9.0)
		check("%s: and finishes them" % one.called, one.does == Soldier.Does.DEAD)
		alife.process_mode = Node.PROCESS_MODE_DISABLED
		one.does = Soldier.Does.ABOARD
	alife.process_mode = Node.PROCESS_MODE_INHERIT


func _shot() -> void:
	var m := game.mimic
	ready_for(X, X + 220.0)
	m.lash.begin(X)
	await until(func() -> bool: return m.lash.has(game.survivor), 3.0)
	await wait(0.1)
	m.state = Mimic.State.HURT
	m._wait = NOWHERE
	await wait(0.1)
	check("hurt, it lets go", not m.lash.is_on() and m.lash.fall != Lash.Fall.HELD)
	await until(func() -> bool: return not m.lash.has(game.survivor), 4.0)
	print("      part %d, fall %d, state %s, held %s" % [m.lash.part, m.lash.fall, Mimic.State.keys()[m.state], game.survivor.is_held])
	check("and they are free", not game.is_held_fast() and not game.survivor.is_held)


## By itself, once it hunts.
func _hunts() -> void:
	var m := game.mimic
	ready_for(X, X + 260.0)
	m._grace = 0.0
	m.sure = 1.0
	m.state = Mimic.State.HUNT
	m._chase = 10.0 # else it follows at a distance
	await until(func() -> bool:
		m.sure = 1.0
		return m.state == Mimic.State.LASH, 4.0)
	print("      state %s, gap %d, %s" % [Mimic.State.keys()[m.state], gap_to(game.survivor), m.lash.may(game.survivor, game.survivor.world_x)])
	check("hunting them, it does that by itself", m.state == Mimic.State.LASH)
	await until(func() -> bool: return not m.lash.is_on(), 4.0)
	m.lash.drop()
