extends "res://dev/avenges.gd"
## Development only: what the Mimic makes of noises of the survivor, and what becomes of what it was at, see ItsCuriosity.
## Run it with `--headless --fixed-fps 30`. After `--` one part: noise, again, busy, door, shots, asleep, convert, body, meal, power, weld.

const HERE := "hall_24_north"


func _ready() -> void:
	seed(5)
	game = load("res://scenes/main.tscn").instantiate()
	game.saves = false
	add_child(game)
	await wait(0.5)
	m = game.mimic
	alife = game.alife
	for node: Node in [m, game.alife, game.converts, game.clock, game.squad, game.parasites]:
		node.set_process(false)
	game.clock.running = false
	game.clock.hour = 23.0
	game.converts.turning.wants_from = INF
	var asked := OS.get_cmdline_user_args()
	for part: String in ["noise", "again", "busy", "door", "shots", "asleep", "convert", "body", "meal", "power", "weld"]:
		if asked.is_empty() or asked[-1] == part:
			print("--- ", part)
			await call("_" + part)
	print("WRONG in total: ", bad)
	get_tree().quit()


func _ready_at(room: String, x: float) -> void:
	_put(room, x)
	m.calm = 0.0
	m.met = 1
	m.hunger.level = 0.3
	m.nosy.looked = 0
	game.traces.marks.clear()
	for body in game.carrion.all().duplicate():
		game.carrion.all().erase(body)
	m.knows_food.clear()


## A noise that counts as the survivor's.
func _sounds(loud: float, sudden := false, room := HERE, x := X) -> void:
	m.hear(Building.place(room), x, loud, sudden, "player")


func _shot(room := HERE, x := X) -> void:
	_sounds(Pistol.LOUD, true, room, x)


## What it did until it was done with it: how far around it walked, how long, and the states it was in.
func _watched(most := 200.0) -> Dictionary:
	var seen := {}
	var wide := [INF, -INF, INF]
	var gone := [0.0]
	var took := _live(most, func() -> bool:
		gone[0] += TICK
		seen[Mimic.State.keys()[m.state]] = true
		if m.place == Building.place(HERE) and m.state == Mimic.State.SEARCH:
			wide[0] = minf(wide[0], m.x)
			wide[1] = maxf(wide[1], m.x)
			wide[2] = minf(wide[2], gone[0])
		return not m.nosy.is_on())
	return {seen = seen, wide = wide[1] - wide[0], there = wide[2], took = took}


func _noise() -> void:
	_ready_at(HERE, X + 700.0)
	_sounds(0.6)
	check("a noise makes it listen first", m.nosy.is_on() and m.state == Mimic.State.LURE)
	var did := _watched()
	check("it goes there, walks about over %d pixels and is done after %.0f seconds" % [did.wide, did.took], did.wide > 250.0 and did.took > 25.0 and did.took < 90.0)
	check("without hunting (%s)" % [did.seen.keys()], not ["HUNT", "STALK", "GRAB", "CHARGE"].any(func(what: String) -> bool: return did.seen.has(what)))
	check("then it leaves (%s, for %.0f seconds)" % [Mimic.State.keys()[m.state], m.calm], m.state == Mimic.State.OFF and m.calm > 0.0 and m.calm <= ItsCuriosity.LEAVES_ALONE)
	_live(25.0)
	check("and is gone from there", m.place != Building.place(HERE) or absf(m.x - X) > 300.0)


## Noise after noise: it comes nearer each time, and never goes over to killing for it.
func _again() -> void:
	_ready_at(HERE, X + 700.0)
	var beat := [0.0, 0]
	var seen := {}
	_live(120.0, func() -> bool:
		beat[0] += TICK
		if beat[0] > 2.0:
			beat[0] = 0.0
			beat[1] += 1
			_sounds(0.6, beat[1] % 2 == 0, HERE, X + (beat[1] % 5) * 60.0)
		seen[Mimic.State.keys()[m.state]] = true
		return false)
	check("%d noises in two minutes do not make it hunt (%s)" % [beat[1], seen.keys()], not ["HUNT", "STALK", "GRAB", "CHARGE"].any(func(what: String) -> bool: return seen.has(what)))
	m.fury = 60.0
	m.state = Mimic.State.LISTEN
	m._lured = false
	m.nosy.forget()
	_sounds(1.0)
	_sounds(1.0)
	check("in its fury it still does (%s)" % Mimic.State.keys()[m.state], not m.nosy.is_on())
	m.fury = 0.0


## What it hears while it works counts only when it is loud enough there.
func _busy() -> void:
	_ready_at(HERE, X)
	m.nosy.after = ""
	m.state = Mimic.State.WRECK
	m.nosy.hears(Building.place(HERE), X + 400.0, 0.2)
	check("a quiet one does not take it from its work", m.state == Mimic.State.WRECK and not m.nosy.is_on())
	m.nosy.hears(Building.place(HERE), X + 400.0, 0.6)
	check("a loud one does", m.state == Mimic.State.LURE and m.nosy.left_work == "wreck")


func _door() -> void:
	var room := "apt_2404"
	game.building.doors[Building.place(room)] = Building.ROOMS[room][4]
	_ready_at(HERE, X + 500.0)
	var shut: bool = m.nosy._locked(Building.place(room)) == room
	check("that door is locked", shut)
	m.nosy.hears(Building.place(room), 500.0, 0.6)
	_live(40.0, func() -> bool: return m.state == Mimic.State.SEARCH)
	var hall := Building.place(Building.ROOMS[room][1])
	check("behind a locked door: it comes to the door (%s %d)" % [Building.short(m.place), m.x], m.place == hall and absf(m.x - Building.ROOMS[room][2]) < 60.0)
	m.nosy.hears(Building.place(room), 500.0, 0.2)
	check("something quiet in there, and it stays outside", m.heard_in == hall)
	m.x = Building.ROOMS[room][2]
	m.nosy.hears(Building.place(room), 500.0, 0.6)
	check("something loud, and it comes in", m.heard_in == Building.place(room))
	var most := _live(60.0, func() -> bool: return m.state == Mimic.State.BANG)
	check("through the door", m.state == Mimic.State.BANG and most < 60.0)
	_live(120.0, func() -> bool: return m.place == Building.place(room) or not m.nosy.is_on())
	check("the door gives and it looks around in there, or it holds and it leaves (%s)" % Mimic.State.keys()[m.state], m.place == Building.place(room) and m.state == Mimic.State.LURE or m.state == Mimic.State.OFF)


func _shots() -> void:
	for room: String in ["hall_24_south", "hall_23_west", "hall_22_west", "hall_21_west"]:
		_ready_at(room, 700.0)
		_shot()
		check("a shot %d floors up brings it at once (%s)" % [24 - game.building.floor_of(m.place), Mimic.State.keys()[m.state]], m.nosy.after == "shot" and m.state == Mimic.State.LURE)
		var did := _watched(240.0)
		check("it is there after %.0f seconds, and walks about over %d pixels" % [did.there, did.wide], did.there < 100.0 and did.wide > 250.0)
	_ready_at("hall_20_west" if GameMap.has("hall_20_west") else "hall_20_north", 700.0)
	m.state = Mimic.State.WRECK
	_shot()
	check("four floors away it does not drop everything (%s)" % Mimic.State.keys()[m.state], m.nosy.after == "" and m.state == Mimic.State.WRECK)
	_ready_at(HERE, X + 600.0)
	m.state = Mimic.State.HURT
	m._wait = 3.0
	_shot()
	check("not while it is stunned", m.state == Mimic.State.HURT)
	_live(5.0, func() -> bool: return m.nosy.is_on())
	check("but right after that", m.nosy.after == "shot")


func _asleep() -> void:
	game.clock.day = 1
	game.clock.hour = 7.2
	_ready_at("hall_23_west", 700.0)
	m.place = m.nest
	m.x = m._sleeps_at()
	m.state = Mimic.State.SLEEP
	for i in 3: # enough to eat, so there is no need to be out
		game.carrion.leave(m.nest, 200.0 + i * 60.0, "", "bed_%d" % i).body.left = 1.0
		m.knows_food.append(game.carrion.near(m.nest, 200.0 + i * 60.0, 20.0, true).id)
	_shot()
	check("a shot one floor up gets it out of bed", m.nosy.after == "shot")
	_watched(240.0)
	_live(400.0, func() -> bool: return m.state == Mimic.State.SLEEP)
	check("afterwards it sleeps on (%s)" % Mimic.State.keys()[m.state], m.state == Mimic.State.SLEEP)
	game.clock.hour = 23.0


## A dead body on the floor, whole.
func _body_at(room: String, x: float) -> Carrion.Remains:
	var body: Carrion.Remains = game.carrion.leave(Building.place(room), x, "", "looks_%d" % randi())
	body.body.left = 1.0
	await get_tree().process_frame
	if body:
		m.knows_food.append(body.id)
	return body


func _convert() -> void:
	_ready_at("hall_23_west", 700.0)
	var turning := game.converts.turning
	turning.wants_from = 0.0
	m.hunger.level = 0.0
	var body := await _body_at("hall_23_west", 800.0)
	check("there is a body", body != null)
	turning.sends_father()
	_live(60.0, func() -> bool: return turning.is_working())
	check("it turns it", turning.is_working())
	_live(1000.0, func() -> bool: return turning.done.get(body.id, 0.0) >= 0.5)
	var half: float = turning.done.get(body.id, 0.0)
	m.hunger.level = 0.5 # not full any more by then
	_shot()
	check("a shot takes it away from it half way", m.nosy.after == "shot" and half >= 0.5)
	_watched(240.0)
	check("nothing of it is lost (%.2f)" % turning.done.get(body.id, 0.0), is_equal_approx(turning.done.get(body.id, 0.0), half))
	var back := _live(240.0, func() -> bool: return turning.is_working())
	check("it is back at it %.0f seconds later" % back, turning.is_working())
	var rest := _live(1000.0, func() -> bool: return turning.changing.has(body.id))
	var whole := Turning.TAKES * game.clock.seconds_per_hour
	check("and needs only the rest: %.0f of %.0f seconds" % [rest, whole], turning.changing.has(body.id) and rest < whole * 0.6)
	turning.stop(body.id)
	turning.wants_from = INF


func _body() -> void:
	_ready_at("hall_24_west", 700.0)
	var body := await _body_at("hall_24_west", 700.0)
	check("it drags one home", body != null and m._start_dragging(body))
	_live(6.0)
	var at: float = body.x
	check("it has got somewhere", absf(at - 700.0) > 30.0)
	_sounds(1.0, false, "hall_24_west", 200.0)
	check("a loud noise, and it lets go", m.state == Mimic.State.LURE and m._dragged == null and m.nosy.left_work == "body")
	_watched()
	check("the body stays where it is", is_equal_approx(body.x, at))
	var back := _live(90.0, func() -> bool: return m.state == Mimic.State.DRAG)
	check("and it takes it up again there after %.0f seconds" % back, m.state == Mimic.State.DRAG and absf(body.x - at) < 60.0)


func _meal() -> void:
	game.clock.hour = 22.6
	_ready_at(Building.short(m.nest), 300.0)
	m.hunger.level = 0.8
	m.last_meal = -1
	var body := await _body_at(Building.short(m.nest), 360.0)
	m.x = m.beside(body)
	m._settle_down()
	check("it eats (%s)" % Mimic.State.keys()[m.state], m.state == Mimic.State.FEED)
	_live(40.0)
	var left: float = m._meal_left
	var of_it: float = body.body.left
	_shot()
	check("until there is a shot", m.nosy.after == "shot" and m.nosy.left_work == "meal")
	_watched(240.0)
	_live(240.0, func() -> bool: return m.state == Mimic.State.FEED)
	check("then it eats on, what is left (%.0f of %.0f seconds)" % [m._meal_left, left], m.state == Mimic.State.FEED and absf(m._meal_left - left) < 1.0 and body.body.left <= of_it)


func _power() -> void:
	_ready_at("hall_26_north", 600.0)
	m.generators.begin(26)
	m.generators._blows = 4
	_shot("hall_26_north", 1500.0)
	check("a shot takes it away from a generator", m.nosy.after == "shot" and m.generators.is_on)
	_watched(240.0)
	check("it goes back to that with its blows counted (%s, %d)" % [Mimic.State.keys()[m.state], m.generators._blows], m.state == Mimic.State.WRECK and m.generators._blows == 4)
	m.generators.gives_up()


func _weld() -> void:
	_ready_at(HERE, X)
	var welds := m.hunt.welds
	welds.can = true
	var room := "apt_2404"
	welds.begin(room)
	for i in 600:
		welds.work(room, 600.0, TICK)
	var left: float = welds._left
	welds.begin("apt_2403")
	check("another grille is as whole as ever", is_equal_approx(welds._left, ItsWelds.TAKES))
	welds.begin(room)
	check("the one it was at needs only the rest (%.0f of %.0f seconds)" % [welds._left, ItsWelds.TAKES], is_equal_approx(welds._left, left) and left < ItsWelds.TAKES - 15.0)
