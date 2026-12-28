extends "res://dev/converts.gd"
## Development only: a dead soldier whom the Father has turned, see TurnedSoldier. Give a folder for pictures (or -), and the
## name of one part to run only that.

const PARTS := ["body", "door", "orders", "called", "prowls", "taken", "comrades", "shots", "keeps", "asleep", "reyes"]
var it: TurnedSoldier


func _ready() -> void:
	seed(5)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.clock.running = false
	game.clock.day = 6
	game.clock.hour = 14.0
	await wait(0.4)
	game.mimic.set_process(false)
	var args := OS.get_cmdline_user_args()
	for part: String in PARTS:
		if args.size() < 2 or args[1] == part:
			await call("_" + part)
	print("WRONG in total: ", bad)
	get_tree().quit()


func soldier(hall: String, at: float, off: float, look := "james") -> void:
	for old in game.converts.all:
		old.queue_free()
	game.converts.all.clear()
	game.squad.escort.cuffs.take_off(false)
	var talking := Conversation.current(game)
	if talking:
		talking.close()
	await go(hall, at)
	light_hall(true)
	if hall in Building.WIDTHS and hall.begins_with("hall"): # its switch starts broken
		light_hall(true, hall)
	it = game.converts.make_soldier(look, Building.place(hall), at + off)
	one = it
	it.facing = -signf(off)
	it.asks_from = 0.0
	game.survivor.facing = signf(off)
	it._goal = [it.place, game.survivor.position.x, 1.0] # on its way here: with its back turned it would rightly see nobody


func now(what: Convert.Does) -> Callable:
	return func() -> bool: return it.does == what


## The Father finds one, takes him home and makes one of its own of him, also with two others about.
func _body() -> void:
	var t := game.converts.turning
	await go("office_apartment", 1200.0)
	game.converts.make(25)
	game.converts.make(24)
	game.converts.set_process(false)
	var m := game.mimic
	m.arrive()
	m.place = Building.place("hall_24_south")
	m.x = 700.0
	m.met = 1
	m.hunger.level = 0.4
	var dead := game.carrion.leave(Building.place("hall_24_north"), 500.0, Fallen.PICTURE % "conner", "fallen:conner")
	dead.body.items[0] = Item.new("mp5:7")
	dead.body.stripped = true
	check("undressed he is only meat", not TurnedSoldier.can_become(dead) and t.soldier() == null)
	dead.body.stripped = false
	check("but a dead soldier it wants (%s)" % t.words(), t.wants() and t.body() != null and t.body().id == "fallen:conner")
	check("and does not eat him first", t.holds_back() == "")
	m._next_walk()
	check("it sets out for him (%s)" % m._goal_in, m._to_blood and t.picked == "fallen:conner")
	var dragged := false
	var lies_in := m.nest # it may have moved on by the time he gets up
	var up := false
	m.abilities["calls"] = 1
	m.calls.next_at = INF # nobody moves its calls on in here, so one would never end
	for i in 9000:
		game.clock.advance(0.1)
		t.run(0.1)
		m._live(0.1)
		dragged = dragged or m.state == Mimic.State.DRAG
		if m.state == Mimic.State.DRAG:
			lies_in = m.nest
		up = game.converts.alive().any(func(who: Convert) -> bool: return who is TurnedSoldier)
		if up:
			break
	check("drags him home (nest %s)" % Building.short(m.nest), dragged)
	check("and he gets up (%s)" % Mimic.State.keys()[m.state], up)
	if up:
		it = game.converts.alive().filter(func(who: Convert) -> bool: return who is TurnedSoldier)[0]
		check("there, as himself: %s, %s, %s" % [it.called, it.place, Convert.Does.keys()[it.does]], it.place == lies_in and it.called == Cast.called("conner") and it.does == Convert.Does.RISES)
		check("with blood on him, and with his rifle", it.stains.size() > 0 and it.has_gun and it.gun.rounds == 7)
		var second := game.place_called(it.place).get_children().any(func(node: Node) -> bool: return node is Stash and (node as Stash).items.any(func(item: Item) -> bool: return item != null and item.id == "mp5"))
		check("there is no second rifle", not second)
		check("the body is gone", game.carrion.called("fallen:conner") == null)
	m.state = Mimic.State.AWAY
	game.converts.set_process(true)


func _door() -> void:
	await soldier("hallway", 500.0, 300.0)
	await go("office_apartment", 1200.0)
	it.enter(Building.place("hallway"), 1000.0)
	it.asks_from = 0.0
	it._calls_from = INF
	it._tries_from = INF
	game.be_heard(game.survivor.position, 2.0)
	check("it hears where somebody is and goes there", await until(now(Convert.Does.KNOCKS), 25.0))
	check("and speaks at the door", await until(func() -> bool: return is_instance_valid(it._voice), 8.0))
	print("      \"", game.speech.last, "\"")
	check("in their words, with the wrong branch", "HM1 Rynn, Marines" in game.speech.last)
	it._voice.use(game)
	await wait(0.4)
	await picture("turned_door")
	check("one can ask for the blood test", answer("What about the blood"))
	await wait(0.2)
	check("and say that one comes out", answer("I'm coming out") and it.does == Convert.Does.OUTSIDE)
	if Conversation.current(game):
		Conversation.current(game).close()
	await go("hallway", it.x - 70.0)
	light_hall(true)
	check("out there it gives its orders", await until(func() -> bool: return Conversation.current(game) != null, 8.0))


func _orders() -> void:
	await soldier("hallway", 508.0, 330.0)
	it.lure.subject = "cuffs"
	check("it comes up", await until(now(Convert.Does.BEGS), 5.0))
	check("and talks", await until(func() -> bool: return Conversation.current(game) != null, 12.0))
	check("it asks for hands, not for an ID", answer("Don't you need my blood"))
	check("one can let it", answer("Fine. Put the handcuffs on"))
	check("the cuffs are on", game.squad.escort.cuffs.is_on)
	game.needs.levels.sanity = 0.7 # the parts before may have used it up
	var sanity: float = game.needs.levels.sanity
	check("then it lets go of itself", await until(now(Convert.Does.OPENS_UP), 8.0))
	check("it drops the rifle", await until(func() -> bool: return not it.has_gun, 2.0) and it._find_gun() != [])
	check("one can run while it turns", not game.is_seized())
	check("and then it hunts", await until(now(Convert.Does.HUNTS), 6.0))
	check("sanity has dropped (%.2f)" % (sanity - game.needs.levels.sanity), sanity - game.needs.levels.sanity > 0.15)
	check("whoever stands there is dead", await until(func() -> bool: return game._dying, 6.0))
	await until(func() -> bool: return not game._dying, 9.0)
	check("the handcuffs are off after that", not game.squad.escort.cuffs.is_on)


func _called() -> void:
	await soldier("hallway", 508.0, 330.0, "conner")
	it.lure.subject = "cuffs"
	await until(func() -> bool: return Conversation.current(game) != null, 14.0)
	check("who knows him says so", answer("Wells is a Marine"))
	check("and it opens", it.is_open())
	await soldier("hallway", 508.0, 330.0, "conner")
	it.lure.subject = "cuffs"
	it.start(Convert.Does.BEGS) # else it may walk off the other way first
	await until(func() -> bool: return Conversation.current(game) != null, 14.0)
	var said := answer("No. I'm staying")
	check("a first no is only an order (said %s, talk %s, %s, asks from %.2f)" % [said, Conversation.current(game), Convert.Does.keys()[it.does], it.asks_from], said and not it.is_open())


## It finds nobody any more, goes from door to door, and then back to the rifle.
func _prowls() -> void:
	await soldier("hallway", 508.0, 330.0)
	it.open_up()
	check("it turns", await until(now(Convert.Does.HUNTS), 6.0))
	var lies: Array = it.gun_at.duplicate()
	await go("apt_2406", 500.0)
	it._prowls = 14.0
	check("without them it goes from door to door", await until(now(Convert.Does.PROWLS), Cast.of("convert", "forgets") + 25.0))
	check("with that face", it.is_open() and it._how_open() == 1.0)
	check("beats at one", await until(now(Convert.Does.BANGS), 20.0))
	check("after a while it goes back for the rifle", await until(now(Convert.Does.FETCHES), 25.0))
	check("closes up there", await until(now(Convert.Does.SHUTS), 40.0) and it.place == lies[0] and absf(it.x - lies[1]) < 60.0)
	check("and is a soldier with a rifle again", await until(now(Convert.Does.ROAMS), 6.0) and it.has_gun and not it.is_open() and it._find_gun() == [])


func _taken() -> void:
	await soldier("hallway", 508.0, 330.0)
	it._drop_gun()
	var found := it._find_gun()
	check("the rifle lies there", found != [])
	found[0].items[found[1]] = null
	it._prowls = 0.0
	it.stage = 4
	await go("apt_2406", 500.0)
	it.start(Convert.Does.FETCHES)
	check("somebody took it: it closes up all the same", await until(now(Convert.Does.ROAMS), 50.0) and not it.has_gun)
	check("and walks about with empty hands", it._picture()[0] == false)


## A comrade is fooled from afar, not up close.
func _comrades() -> void:
	await soldier("hallway", 300.0, 900.0, "conner")
	var man: Soldier = game.squad.men[0]
	man.enter(it.place, it.x - 260.0)
	man.start(Soldier.Does.STANDS)
	man.facing = 1.0
	it.asks_from = INF
	check("they are not enemies", not game.alife.is_hostile(man, it))
	man.mind.senses.notice(it.id_of(), it.place, it.x)
	for i in 40:
		man.mind.senses.look(it.id_of(), it.place, it.x, 1.0, 1.0, 1.6, 0.1)
		it._mind_comrades(0.1)
	check("until he sees who that is", man.mind.knows_face(it.id_of()) and game.alife.is_hostile(man, it))
	print("      \"", game.speech.last, "\"")
	man.start(Soldier.Does.ABOARD)
	man.place = ""


func _shots() -> void:
	await soldier("hallway", 508.0, 330.0)
	it.be_shot(508.0)
	check("one shot opens it", it.is_out() and it.is_open())
	it.be_shot(508.0)
	check("two do not kill it, it wears a vest", it.is_out() and it.does != Convert.Does.FALLS)
	await wait(0.2)
	it.be_shot(508.0, it.bears() - it.hits - 1.0)
	check("one before the last it still stands (%d)" % it.bears(), it.bears() >= 10.0 and it.does != Convert.Does.FALLS)
	it.be_shot(508.0)
	check("the last one does", it.does in [Convert.Does.FALLS, Convert.Does.DEAD])
	check("it falls", await until(func() -> bool: return not it.is_out(), 3.0))
	check("and lies there in uniform", game.carrion.called("convert:james") != null)
	check("nobody turns it again", game.converts.turning.soldier() == null)
	check("the rifle lies there too", it._find_gun() != [])
	await picture("turned_dead")


func _keeps() -> void:
	await soldier("hallway", 508.0, 330.0)
	it._drop_gun()
	var kept: Dictionary = bytes_to_var(var_to_bytes(game.converts.to_save())) # as in a saved game
	game.converts.from_save(kept)
	var again := game.converts.all[0] as TurnedSoldier
	check("saved and back", again != null and again.called == it.called and not again.has_gun and again.gun_at.size() == 2 and again.stains.size() == it.stains.size())


## Hours in which nobody looked, in the middle of it.
func _asleep() -> void:
	await soldier("hallway", 508.0, 330.0)
	it.open_up()
	await until(func() -> bool: return not it.has_gun, 2.0)
	await go("apt_2406", 500.0)
	game.converts.pass_hours(3.0)
	check("after hours it is a soldier with a rifle again", not it.is_open() and it.has_gun and it._how_open() == 0.0)
	for who: Dictionary in [Behavior.of(game, it)]:
		check("the console has words for it (%s)" % who.get("doing", "?"), who.size() > 0)


## The pilot has a pistol, no rifle and no pictures of her own for a knock.
func _reyes() -> void:
	check("her body is taken like the others", TurnedSoldier.can_become(game.carrion.leave(Building.place("hall_24_north"), 500.0, Fallen.PICTURE % "pilot", "fallen:pilot")))
	await soldier("hallway", 508.0, 330.0, "pilot")
	it.start(Convert.Does.KNOCKS)
	check("she knocks with an empty hand", not it._picture()[0] and it._picture()[1] >= TurnedSoldier.OWN.bare_knock[0])
	it.lure.subject = "cuffs"
	it.start(Convert.Does.BEGS)
	check("and talks", await until(func() -> bool: return Conversation.current(game) != null, 12.0))
	check("one can let it", answer("Fine. Put the handcuffs on"))
	check("she drops the pistol", await until(func() -> bool: return not it.has_gun, 10.0) and it._find_gun() != [])
	check("and hunts", await until(now(Convert.Does.HUNTS), 6.0))
	it.pull_together()
	check("she has it again later", it.has_gun and it._find_gun() == [])
