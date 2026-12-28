extends "res://dev/civilians.gd"
## Development only: how fast the Mimic is in the dark and in light, on its rounds, in a chase and with a body. Run it with `--headless`.

const TICK := 0.05


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.saves = false
	add_child(game)
	await wait(0.5)
	alife = game.alife
	game.mimic.set_process(false)
	game.clock.running = false
	game.clock.hour = 23.0
	var walks := {}
	for lit: bool in [false, true]:
		for how: Mimic.State in [Mimic.State.ROAM, Mimic.State.DRAG, Mimic.State.PURSUE]:
			walks[[how, lit]] = _pace(how, lit)
			print("      %s %s: %.1f pixels a second" % [Mimic.State.keys()[how], "in light" if lit else "in the dark", walks[[how, lit]]])
	check("on its rounds the dark makes it a tenth faster", absf(walks[[Mimic.State.ROAM, false]] - Mimic.ROAMS * 1.1) < 0.6)
	check("in a chase as well", absf(walks[[Mimic.State.PURSUE, false]] - Mimic.RUNS * 1.1) < 2.0)
	check("light holds it up as before", absf(walks[[Mimic.State.PURSUE, true]] - Mimic.RUNS * (1.0 - 0.6 * Cast.of("father", "light_slows"))) < 2.0)
	check("a body in the dark", walks[[Mimic.State.DRAG, false]] > 55.0)
	check("a body in light: hardly slower", walks[[Mimic.State.DRAG, true]] > 45.0 and walks[[Mimic.State.DRAG, true]] < walks[[Mimic.State.DRAG, false]])
	print("WRONG in total: ", bad)
	get_tree().quit()


## Three seconds of it through a hall of floor 24.
func _pace(how: Mimic.State, lit: bool) -> float:
	var m := game.mimic
	m.settle()
	m.place = Building.place("hall_24_north")
	m.x = 1500.0
	game.building.live[24] = lit
	game.building.plugs[game.building.section_of(m.place)] = lit
	for node in game.place_called(m.place).get_children():
		if node is PixelLight and node.kind == PixelLight.Kind.LAMP:
			node.switched_on = lit
	m._way_for = []
	m._slowed = 1.0
	var light := 0.6 if lit else 0.0
	if absf(m.light_on_it() - light) > 0.01:
		check("the hall is %s (%.2f)" % ["lit" if lit else "dark", m.light_on_it()], false)
	for i in 80:
		m.state = how
		m._suffer(TICK)
	var from := m.x
	for i in 60:
		m.state = how
		m._suffer(TICK)
		m._move(200.0, m.place, {Mimic.State.ROAM: Mimic.ROAMS, Mimic.State.DRAG: Mimic.DRAG_SPEED, Mimic.State.PURSUE: Mimic.RUNS}[how], TICK)
	return absf(m.x - from) / (60 * TICK)
