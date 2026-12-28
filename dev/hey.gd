extends "res://dev/points.gd"
## Development only: "Hey". Whoever hears it finishes the step, stands, turns and answers, and whoever has no time says so.
## The people are made up here. After `--`: a folder for pictures, then "people", "army" or "false" for one part.

const HALL := "hall_24_south"
var s: Survivor
var one: Folk
var to := 0.0


func _ready() -> void:
	seed(4)
	SaveGame.file = "user://hey_test.save"
	Menu.shown = true
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	await wait(0.6)
	game.help.visible = false
	game.clock.running = false
	s = game.survivor
	for hall: String in game.building.plugs:
		game.building.plugs[hall] = true
	for node: Node in [game.alife, game.flight, game.factions, game.squad, game.mimic]:
		node.set_process(false)
	var args := OS.get_cmdline_user_args()
	for part in ["people", "army", "false"]:
		if args.size() < 2 or args[1] == part:
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _process(delta: float) -> void:
	if one:
		one.live(delta)
		if to and not one.is_busy():
			one.walk_to(to, Person.WALKS, delta)
		one.show_himself(delta)


func soon(what: Callable, most := 5.0) -> bool:
	while most > 0.0 and not what.call():
		await get_tree().process_frame
		most -= get_process_delta_time()
	return what.call()


func shut() -> void:
	if Conversation.current(game):
		Conversation.current(game).close()
	game.hail.drop()
	game.hail._rests = 0.0
	game.hail._since = INF
	game._goal = null
	await wait(0.4)


## They walk to the right, off from the survivor.
func walks(from: float, off: float) -> void:
	await shut()
	s.place(from)
	one.enter(Building.place(HALL), from + off)
	one.start(Soldier.Does.STANDS)
	to = from + 900.0
	await wait(0.4)


func said() -> String:
	return game.speech.history[-1].words if game.speech.history else ""


func _people() -> void:
	await go(HALL, 500.0)
	one = game.alife.add({id = "hey", name = "Dana Trial", faction = "survivors", career = "nurse"})
	one.set_process(false)
	await walks(500.0, 20.0)
	check("they walk", one.does == Soldier.Does.WALKS and one.facing > 0.0)
	var noise := []
	var heard := game.speech.history.size()
	game._click(one)
	var at := one.x
	check("the survivor says it first: %s" % said(), game.speech.history.size() == heard + 1 and game.speech.history[-1].name == "You" and "Hey" in said() and Conversation.current(game) == null)
	check("a low noise", Loudness.kind(Hail.LOUD, true) == 1 and Loudness.kind(Hail.LOUD, false) == 1)
	check("they stop", await soon(func() -> bool: return game.hail.holds(one), 1.5))
	check("within a step or two (%.0f px)" % (one.x - at), one.x - at > 4.0 and one.x - at < 66.0)
	await wait(0.1)
	check("standing, and looking ahead still", one.does == Soldier.Does.STANDS and one.facing > 0.0)
	await soon(func() -> bool: return one.facing < 0.0, 1.0)
	check("then they turn", one.facing < 0.0 and Conversation.current(game) == null)
	await picture("hey_turns")
	at = one.x
	check("and answer", await soon(func() -> bool: return Conversation.current(game) != null) and Conversation.current(game).with == one and one.memory.met)
	await wait(0.5)
	check("without walking on", absf(one.x - at) < 1.0 and one.facing < 0.0)
	await picture("hey_answers")
	await shut()
	at = one.x
	await wait(0.6)
	check("afterwards they go on", one.x > at + 20.0)
	# From behind, a few steps off.
	await walks(500.0, 130.0)
	game._click(one)
	check("from further off by name or not: %s" % said(), "Hey" in said())
	check("it stops them too", await soon(func() -> bool: return game.hail.holds(one), 1.5))
	at = one.x
	check("the survivor walks up and they talk", await soon(func() -> bool: return Conversation.current(game) != null, 6.0) and absf(s.world_x - one.x) < 60.0 and one.x == at)
	# Too far away to hear it.
	await walks(400.0, 330.0)
	to = one.x + 4.0
	await wait(0.3)
	game._click(one)
	await wait(1.0)
	check("whoever is too far off does not hear it", not game.hail.is_for(one) and game._goal == one)
	check("closer it is said again, and works", await soon(func() -> bool: return Conversation.current(game) != null, 9.0))
	# Nobody comes.
	await walks(500.0, 90.0)
	game._click(one)
	await soon(func() -> bool: return game.hail.holds(one), 1.5)
	game._goal = null
	s.place(330.0)
	await wait(0.8)
	game._goal = null
	at = one.x
	check("they wait", await soon(func() -> bool: game._goal = null; return not game.hail.holds(one), 9.0) and absf(one.x - at) < 3.0)
	await wait(0.5)
	check("and go on when nobody comes", one.x > at + 10.0)
	# Again right after a talk: no second "Hey".
	await shut()
	to = 0.0
	one.start(Soldier.Does.STANDS)
	s.place(one.x - 40.0)
	game._click(one)
	await soon(func() -> bool: return Conversation.current(game) != null)
	await wait(0.1)
	Conversation.current(game).close()
	await wait(0.4)
	heard = game.speech.history.size()
	game._click(one)
	await wait(0.3)
	check("right after a talk it goes on at once", Conversation.current(game) != null)
	# No time.
	await walks(500.0, 40.0)
	one.mind.opinions.remember("robbed", "player", "me", "", "", -40.0)
	game._click(one)
	check("who has had enough says so: %s" % said(), said() in FolkTalk.HAD_ENOUGH)
	at = one.x
	await wait(1.0)
	check("and walks on", one.x > at + 40.0 and Conversation.current(game) == null)
	one.mind.opinions.all.clear()
	# Whoever else is near hears it.
	await walks(500.0, 40.0)
	var other := game.alife.add({id = "hears", name = "Other", faction = "survivors"})
	other.set_process(false)
	other.enter(Building.place(HALL), 420.0)
	other.start(Soldier.Does.STANDS)
	game._click(one)
	noise = other.mind.senses.last_known(Alife.SOMEBODY).values()
	check("others near hear somebody", not noise.is_empty())
	await shut()
	other.place = ""
	one.place = ""
	one = null


func with_papers() -> void:
	game.inventory.worn[Item.SLOTS.find("face")] = Item.new("n95")
	game.inventory.pockets[0] = Item.new("id_card")


func _army() -> void:
	with_papers() # or they shoot
	var squad := game.squad
	await go("hall_25_south", 700.0)
	game.clock.day = 14
	game.clock.hour = 10.0
	squad.cleared = {day = 14}
	squad._last = -1.0
	squad._back_at = 0.0
	game.flight.broken = false
	game.flight._not_before = 0.0
	game.flight.stay(Flight.STAYS)
	game.flight._go(Flight.State.LANDED)
	squad.set_process(true)
	game.flight.set_process(true)
	print("      out: ", await soon(func() -> bool: return squad.is_out() and squad.men[0].is_out() and squad.men[1].is_out(), 20.0))
	squad._go(Squad.Task.SEARCH)
	squad._doors_left = 3
	for i in 2:
		squad.men[i].enter(Building.place("hall_25_south"), 740.0 + i * 50.0)
	squad.set_process(true)
	var walking := func(it: Soldier) -> bool: return it.is_shown() and it.does == Soldier.Does.WALKS
	var found := await soon(func() -> bool: return squad.men.any(walking), 25.0)
	var man: Soldier = squad.men.filter(walking).front()
	check("they walk about (%s)" % (man.called if man else "nobody"), found)
	if man == null:
		return
	squad.cleared = {day = 14, name = "Trial"}
	s.place(man.x - 60.0 * man.facing)
	s.facing = man.facing
	print("      %s, %s, known %s, busy '%s'" % [Squad.Task.keys()[squad.task], Soldier.Does.keys()[man.does], squad.is_cleared(), man.turns_away()])
	game._click(man)
	check("a soldier stops for it: %s" % said(), "Hey" in said() and await soon(func() -> bool: return game.hail.holds(man), 1.5))
	check("and talks", await soon(func() -> bool: return Conversation.current(game) != null, 6.0) and Conversation.current(game).with == man)
	await wait(0.4)
	var at := squad.men.map(func(it: Soldier) -> float: return it.x)
	await wait(0.8)
	check("both stand meanwhile", at == squad.men.map(func(it: Soldier) -> float: return it.x))
	await picture("hey_soldier")
	await shut()
	squad.set_process(false)
	s.place(man.x - 40.0)
	man.start(Soldier.Does.STANDS)
	for busy in 2:
		await shut()
		if busy == 0:
			squad.task = Squad.Task.HOLD
		else:
			squad.task = Squad.Task.SEARCH
			man.carries = squad.men[1 - squad.men.find(man)]
		game._click(man)
		check("%s: %s" % [["in a fight", "with a wounded man"][busy], said()], said() in SoldierTalk.BUSY[man.look] and not game.hail.is_for(man))
		await wait(1.2)
		check("and no talk", Conversation.current(game) == null)
	man.carries = null
	# Whoever they do not know yet.
	await shut()
	squad.cleared = {}
	squad.set_process(true)
	squad.task = Squad.Task.POST
	game._click(man)
	check("who is not known yet gets checked", await soon(func() -> bool: return Conversation.current(game) != null, 4.0))
	await shut()
	squad.set_process(false)
	squad._go(Squad.Task.AWAY)


func _false() -> void:
	var mimic := game.mimic
	var convert := game.converts.make(25)
	var hall: String = Building.HALLS[game.converts.floor_for(convert)][0]
	await go(hall, 900.0)
	convert.enter(Building.place(hall), 960.0)
	convert.asks_from = INF
	convert._goal = [convert.place, 1200.0, 30.0]
	await wait(0.6)
	print("      %s at %.0f, barred %s" % [Convert.Does.keys()[convert.does], convert.x, game.building.is_barred(convert.place, convert.x, convert._goal[1])])
	check("a convert walks about", convert.does == Convert.Does.ROAMS and convert.x != 960.0)
	convert.memory.leads = false
	game._click(convert)
	await soon(func() -> bool: return game.hail.holds(convert), 1.0)
	var at := convert.x
	var from := Time.get_ticks_msec()
	check("it stops and answers too", await soon(func() -> bool: return Conversation.current(game) != null, 6.0) and absf(convert.x - at) < 3.0)
	check("but takes too long (%.1f s)" % ((Time.get_ticks_msec() - from) / 1000.0), Time.get_ticks_msec() - from > 1100)
	await shut()
	convert.queue_free()
	game.converts.all.clear()
	# The neighbour.
	await go("hall_25_south", 900.0)
	mimic.settle()
	mimic.met = 1
	mimic.fury = 0.0
	mimic.wounds = 0.0
	mimic.place = Building.place("hallway")
	mimic.x = 1200.0
	mimic.state = Mimic.State.ROAM
	check("a neighbour sets out", mimic.begin_ruse("stroll"))
	mimic.be_told(Building.place("hall_25_south"), s.world_x)
	mimic.place = Building.place("hall_25_south")
	mimic.x = 560.0
	mimic._hunt()
	mimic.set_process(true)
	await soon(func() -> bool: return mimic.gap() < 290.0, 10.0)
	var person := mimic.neighbour
	check("one can talk to it like to anybody", person.is_shown() and person.prompt() == "Talk" and person.seen_as() == Names.describe(mimic))
	print("      on the picture %s, a soldier would be at %.0f" % [person.global_position, s.ground() + Person.FEET])
	await picture("hey_neighbour")
	var x := mimic.x
	game._click(person)
	check("it stops", await soon(func() -> bool: return mimic._greets > 0.0, 0.5))
	await wait(1.2)
	check("and says what it always says: %s" % said(), said() == mimic._calls and absf(mimic.x - x) < 4.0 and Conversation.current(game) == null)
	check("then it comes on", await soon(func() -> bool: return absf(mimic.x - x) > 20.0, 4.0))
	mimic.set_process(false)
	mimic.state = Mimic.State.AWAY
