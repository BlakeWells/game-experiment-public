extends "res://dev/flats.gd"
## Development only: floor 23 and those below. Its two gates with a key, a card, a pick and nothing; and whether the mimic finds its way
## to every hall and flat down there and into every career's flat, in several deals. After `--`: the folder for pictures.

const HALLS := ["hall_23_north", "hall_23_east", "hall_23_south", "hall_23_west"]
const BELOW := ["hall_22_north", "hall_22_east", "hall_22_south", "hall_22_west", "hall_21_north", "hall_21_east", "hall_21_south", "hall_21_west", "hall_20_north", "hall_20_east", "hall_20_south", "hall_20_west"]


func begin(from: int) -> void:
	if game:
		game.queue_free()
		await wait(0.2)
	Careers.next = {chosen = Careers.PLAYED[from % Careers.PLAYED.size()], seed = from}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.help.visible = false
	await wait(0.3)


func _ready() -> void:
	get_window().unfocusable = true
	await begin(3)
	var gates := []
	for hall: String in HALLS:
		for node in game.place_called(Building.place(hall)).get_children():
			if node is SecurityGate:
				gates.append([hall, node])
	check("two gates, one on each side of the stairs (%s)" % [gates.map(func(one: Array) -> String: return one[0])], gates.size() == 2 and gates.all(func(one: Array) -> bool: return one[1].locked))
	await _gates(gates)
	for from in [3, 21, 40]:
		await begin(from)
		_routes(from)
	Careers.begin({})
	print("WRONG in total: ", bad)
	get_tree().quit()


func _gates(gates: Array) -> void:
	var hall: String = gates[0][0]
	var gate := gates[0][1] as SecurityGate
	game.resume(Building.place(hall), gate.middle() - 40.0)
	await wait(0.5)
	await picture("gate_" + hall)
	for list: Array in [game.inventory.hands, game.inventory.pockets]:
		list.fill(null)
	gate.use(game)
	await wait(0.2)
	check("with nothing at hand it stays shut", gate.locked)
	game.inventory.pockets[0] = Item.new("staff_card")
	game.level.set_power(false)
	gate.use(game)
	await wait(0.2)
	check("a card does nothing without power", gate.locked)
	game.level.set_power(true)
	gate.use(game)
	await wait(0.2)
	check("with power it opens it, and stays", not gate.locked and game.inventory.has("staff_card"))
	gate.locked = true
	gate.is_open = false
	game.inventory.pockets[0] = Item.new("master_key")
	game.level.set_power(false)
	gate.use(game)
	await wait(0.2)
	check("the master key needs no power, and stays", not gate.locked and game.inventory.has("master_key"))
	gate.locked = true
	gate.is_open = false
	game.inventory.pockets[0] = Item.new("lockpick")
	check("it can be picked, with 5 pins", gate.lock.can_pick(game) and gate.pins == 5)


func _routes(from: int) -> void:
	var building := game.building
	var home := Building.place("hall_24_south")
	var lost := []
	var shut_out := []
	for hall: String in HALLS + BELOW:
		for at: float in [250.0, Building.WIDTHS[hall] - 250.0]:
			if building.route(home, 900.0, Building.place(hall), at, false, -1, true).is_empty():
				shut_out.append("%s %d" % [hall, at])
	check("deal %d: with both gates locked it still gets round through the ducts (%s)" % [from, shut_out], shut_out.is_empty())
	for hall: String in HALLS + ["hallway"]:
		for node in game.place_called(Building.place(hall)).get_children():
			if node is Gate:
				node.locked = false
				node.is_open = true
	for hall: String in HALLS + BELOW:
		if building.route(home, 900.0, Building.place(hall), Building.WIDTHS[hall] - 250.0).is_empty():
			lost.append(hall)
	for room: String in Building.ROOMS:
		if Building.ROOMS[room][1] in HALLS + BELOW or Flats.career_of(Flats.file_of(room)):
			var inside: float = Building.WIDTHS[room] / 2.0
			if building.route(home, 900.0, Building.place(room), inside).is_empty():
				lost.append(room)
			if building.route(Building.place(room), inside, home, 900.0).is_empty():
				lost.append("out of " + room)
	check("deal %d: with them open it walks to every hall and room of 23 to 20 and every career's flat, and back (%s)" % [from, lost], lost.is_empty())
