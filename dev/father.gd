extends "res://dev/lair.gd"
## Development only: how far sounds get, the meal, the warning, wounds, charging, what it learns and its traps.
## Give a folder for pictures, and the name of one part to run only that.


func _ready() -> void:
	seed(9)
	Extras.for_checks = true
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.mimic.hunger.level = 0.5
	get_window().unfocusable = true
	game.help.visible = false
	game.clock.running = false
	game.clock.hour = 21.0
	await wait(0.4)
	game.mimic.set_process(false)
	var gate := game.place_called(Mimic.HALLWAY).get_node("Gate") as SideDoor
	gate.locked = false
	gate.is_open = true
	var args := OS.get_cmdline_user_args()
	for part in ["sounds", "meal", "hurt", "charge", "learns", "traps", "men", "home"]:
		if args.size() < 2 or args[1] == part:
			await call("_" + part)
	print("WRONG in total: ", bad)
	get_tree().quit()


func _dark() -> void:
	game.building.live[24] = false
	game._mind_power()


func _heard(from: String, at: float, loud: float, sudden: bool, where: String, x := 400.0) -> bool:
	var m := put(where, x)
	m.met = 1
	m.sounds.clear()
	m.unrest = 0.0
	m.state = Mimic.State.LISTEN
	m.hear(Building.place(from), at, loud, sudden)
	return not m.sounds.is_empty() or m.state == Mimic.State.GO


func _sounds() -> void:
	await go("hall_24_south", 700.0)
	check("a walk is not heard round the corner", not _heard("hall_24_south", 200.0, 0.3, false, "hall_24_west", 1300.0) and not _heard("hall_24_south", 1400.0, 0.3, false, "hall_24_east", 100.0))
	check("a sprint is, one corner away", _heard("hall_24_south", 200.0, 1.0, false, "hall_24_west", 1300.0) or _heard("hall_24_south", 1400.0, 1.0, false, "hall_24_east", 100.0))
	check("but not two", not _heard("hall_24_south", 700.0, 1.0, false, "hall_24_north"))
	check("a wire with cans neither", not _heard("hall_24_south", 700.0, Tripwire.LOUD, true, "hall_24_north"))
	check("a kick two", _heard("hall_24_south", 700.0, Kick.NOISE, true, "hall_24_north"))
	check("a shot in the whole building", _heard("roof", 700.0, Pistol.LOUD, true, "hall_24_north") and _heard("hall_24_south", 700.0, Pistol.LOUD, true, "hall_25_south"))
	check("a kick not on the next floor", not _heard("hall_24_north", 100.0, Kick.NOISE, true, "hall_25_south"))


func _at_meal() -> Mimic:
	var m := put("apt_2408", 1000.0)
	m.met = 1
	m.mood.nature = Vector2.ZERO
	m.mood.now = Vector2.ZERO
	m._told_about = ""
	m._grace = 0.0
	var one := game.carrion.called("apt_2408:Corpse")
	m._meal = one
	m.x = one.x - Mimic.FEEDS_BESIDE
	m.last_meal = -1
	m._settle_down()
	m.state = Mimic.State.FEED
	m._meal_left = 1000.0
	m._sensed_ago = 0.0 # it has heard them
	m._know(m.place, game.survivor.world_x, 0.0)
	m.heard_x = game.survivor.world_x
	m.heard_in = m.place
	return m


func _meal() -> void:
	_dark()
	await go("apt_2408", 900.0)
	var at := game.carrion.called("apt_2408:Corpse").x
	await stand(at - 330.0)
	var m := _at_meal()
	live(0.5)
	await light_floor()
	m._process(0.0)
	await picture("father_eats")
	check("it eats with its whole body", m._clip == "eat")
	var warned := 0
	for i in 20:
		m = _at_meal()
		m._be_disturbed()
		warned += 1 if m.state == Mimic.State.WARN else 0
	check("disturbed at its food it mostly warns (%d of 20)" % warned, warned > 10)
	while m.state != Mimic.State.WARN:
		m = _at_meal()
		m._be_disturbed()
	var took := live(20.0, func() -> bool: return m._spoke)
	check("it comes up to them and says so (after %.1f s, %d away)" % [took, m.gap()], m._spoke and m.gap() < Mimic.SAYS_FROM + 4.0 and game.whisper.words == "LEAVE")
	game.whisper._time = 1.5
	m._said = 2.0
	m._process(0.0)
	await picture("father_leave")
	live(5.0, func() -> bool: return m._grace > 0.0)
	check("then it goes back to its food", m.state == Mimic.State.FEED and m._grace > 50.0)
	live(50.0)
	check("for a minute it lets them past", m.state == Mimic.State.FEED)
	live(15.0, func() -> bool: return m.state == Mimic.State.HUNT)
	check("after that it hunts them", m.state == Mimic.State.HUNT)
	m = _at_meal()
	m.hunger.level = 0.95
	m._be_disturbed()
	check("starving it does not warn anybody", m.state == Mimic.State.HUNT)
	m.hunger.level = 0.5


func _hurt() -> void:
	_dark()
	await go("hall_24_south", 700.0)
	var m := put("hall_24_south", 1000.0)
	m.wounds = 0.0
	m.state = Mimic.State.PURSUE
	m._broke_off = true # not halfway already, which it does now and then
	var shots := 0
	while m.state != Mimic.State.FLEE and shots < 60:
		m.be_shot(700.0)
		shots += 1
	check("%d bullets of the soldiers and it runs" % shots, shots >= 18 and shots <= 42 and m.is_hurt() and m.is_charging())
	live(1.0)
	m._process(0.0)
	await picture("father_flees")
	var before := game.body.injuries.size()
	m.place = game.level.scene_file_path
	m.x = 640.0
	m._way_for = []
	m._flees_to = [m.place, 900.0, Building.place("duct_24_south"), 330.0, Building.Way.RISER]
	live(6.0, func() -> bool: return m.state != Mimic.State.FLEE)
	check("up into the ceiling, not simply gone (%s)" % Building.short(m.place), m.state == Mimic.State.WITHDRAW and Building.is_duct(m.place))
	var ways := {}
	var home := live(280.0, func() -> bool:
		ways[Building.short(m.place)] = true
		return m.state == Mimic.State.SLEEP)
	check("then it crawls home (%s)" % ", ".join(ways.keys()), home and ways.size() >= 2 and m._withdraws_for > 0.0)
	check("over whoever stands in the way", game.body.injuries.size() == before + 1)
	check("into the vent, and it lies in its nest", m.state == Mimic.State.SLEEP and m.place == Mimic.NEST and m.is_hurt())
	check("it learned something from that (%s)" % ", ".join(m.abilities.keys()), m.abilities.has("shield"))
	live(3.0)
	check("and stays there", m.state == Mimic.State.SLEEP)
	game.clock.hour += 0.5
	live(1.0)
	check("until it is whole again", m.state != Mimic.State.SLEEP and not m.is_hurt())
	game.clock.hour = 21.0
	m = put("hall_24_south", 1000.0)
	m.abilities.clear()
	shots = 0
	while m.state != Mimic.State.FLEE and shots < 60:
		m.be_shot(700.0, false)
		shots += 1
	check("%d bullets of the pistol do as well" % shots, shots >= 8 and shots <= 22)
	m._scared = 0.0 # the next parts want it brave
	m._shots_felt = 0.0
	m.hurt_until = 0.0
	m._beaten = false
	m.abilities.clear()


func _charge() -> void:
	_dark()
	game.body.injuries.clear()
	game.needs.levels.health = 1.0
	await go("hall_24_south", 700.0)
	var m := put("hall_24_south", 1000.0)
	m.abilities.charge = 1
	m.met = 3
	m._charge_rests = 0.0
	sees_them(m)
	m.state = Mimic.State.HUNT
	m._chase = 20.0
	live(3.0, func() -> bool: return m.state == Mimic.State.CHARGE)
	check("it goes down on its hands", m.state == Mimic.State.CHARGE)
	live(1.2)
	m._process(0.0)
	await picture("father_charges")
	live(4.0, func() -> bool: return m.state != Mimic.State.CHARGE)
	check("runs them down and past them", game.body.injuries.size() == 1 and m.x < 640.0 and m.state == Mimic.State.HURT)
	m.abilities.clear()
	game.body.injuries.clear()


func _learns() -> void:
	var m := game.mimic
	m.abilities.clear()
	m.grew_on = 0
	m.bodies_eaten = 0
	m.escaped_from = 0
	m._was_stunned = false
	game.clock.day = 2
	m.has_eaten_up()
	m.has_eaten_up()
	check("one thing a day from bodies (%s)" % ", ".join(m.abilities.keys()), m.abilities.size() == 1)
	for day in range(3, 13):
		game.clock.day = day
		m.has_eaten_up()
	check("in the end all but one (%s)" % ", ".join(m.abilities.keys()), m.abilities.size() >= 9)
	check("making others is nothing it learns from eating", not m.has_ability("convert") and m.grow() == "convert")
	check("doors give way sooner now", m.strength() > 0.9)
	m.abilities.clear()
	check("than in the beginning", m.strength() < 0.5)
	game.clock.day = 1


func _traps() -> void:
	_dark()
	await go("hall_24_south", 700.0)
	var m := put("hall_24_south", 1100.0)
	m.facing = -1.0
	m.lay_trap("ooze")
	live(2.4)
	m._process(0.0)
	await light_floor()
	await picture("father_lays")
	live(3.0)
	check("it leaves slime", m.traps.size() == 1 and game.level.has_node(NodePath(str(m.traps[0][4]))))
	put("hall_24_north", 400.0)
	for one: Array in [["wire", 960.0], ["spikes", 860.0]]:
		m.traps.append([one[0], game.level.scene_file_path, one[1], game.traces.now(), "Its%d" % one[1]])
		ItsTrap.put_up(game.level, m.traps[-1])
	await wait(0.3)
	await picture("father_traps")
	var kept := SaveGame.collect(game)
	check("a save keeps them", kept.mimic.traps.size() == 3)
	game.body.injuries.clear()
	var spikes := game.level.get_node("Its860") as ItsTrap
	spikes._before = 840.0
	game.survivor.place(864.0)
	await wait(0.2)
	check("spikes go through the leg", game.body.injuries.any(func(one: Body.Injury) -> bool: return one.kind == "fracture") and m.traps.size() == 2)
	check("who sits in them cannot walk", game.survivor.is_acting())
	await wait(ItsTrap.STUCK + 0.5)
	game.survivor.place(948.0)
	var wire := game.level.get_node("Its960") as ItsTrap
	wire._before = 940.0
	game.survivor.place(964.0)
	await wait(0.2)
	check("the wire rattles", m.traps.size() == 1 and "Bones on a string. It put this here. For me." in game.said)
	game.traces.marks.clear()
	game.survivor.place(1060.0)
	game.survivor.crouch_at_once()
	(game.level.get_node(NodePath(str(m.traps[0][4]))) as ItsTrap)._rests = 0.0
	await wait(0.3)
	check("crouched the slime stays off", game.traces._soles != "ooze")
	game.body.injuries.clear()


func _men() -> void:
	var m := put("hall_24_south", 700.0)
	check("without soldiers there is nobody to attack", not m.attack_men(true))


## The whole picture, brighter than the game shows it.
func picture(file: String) -> void:
	if OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		image.adjust_bcs(1.7, 1.0, 1.0)
		image.save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], file])


## Another hive once it starves, and along the wall to an open window.
func _home() -> void:
	await go("office_apartment", 700.0)
	var m := put("hall_24_south", 700.0)
	game.clock.day = 4
	m.hunger.level = 0.95
	var went := false
	for i in 20:
		went = went or m._moves_nest()
	check("it moves its hive, once (%s)" % Building.short(m.nest), went and m.nest != Mimic.NEST and m.has_moved and not m._moves_nest())
	check("and stays on that floor", game.building.floor_of(m.nest) == m.lives_on)
	m._lie_down()
	check("it lies down there", m.place == m.nest and m.x > 60.0 and m.x < game.building.width(m.nest) - 60.0)
	m.hurt_until = 0.0
	m.nest = Mimic.NEST
	m.hunger.level = 0.4
	m = put("hall_25_south", 700.0)
	m.met = 2
	m.home_known = 1.0
	m._home_in = 0.0
	m.abilities = {"climbs": 1}
	game.clock.hour = 23.5
	var door := m._open_window()
	if door == null:
		var level := game.place_called(Mimic.APARTMENT)
		door = level.get_children().filter(func(node: Node) -> bool: return node is BalconyDoor)[0]
	door._blinds().raised = false
	door._blinds().raised = true
	check("at night it comes over the balcony", m._climbs_in())
	live(m._on_wall - 1.0)
	check("nobody sees it on the wall", m._on_wall > 0.0 and not m.visible)
	live(1.5)
	check("then it is inside, and comes (%s)" % Mimic.State.keys()[m.state], m.place == Mimic.APARTMENT and m.state in [Mimic.State.HUNT, Mimic.State.LISTEN, Mimic.State.SEARCH]) # by whether it notices them at once
	m._home_in = 0.0
	m = put("hall_25_south", 700.0)
	m._home_in = 0.0
	check("again", m._climbs_in())
	door._blinds().raised = false
	live(m._on_wall + 1.0)
	check("whoever lowers them in time keeps it out", m.place != Mimic.APARTMENT and m._on_wall == 0.0)
	check("boards are the loudest work there is", Loudness.ways(1.15, true) == 3 and Loudness.ways(0.7, true) == 1)
