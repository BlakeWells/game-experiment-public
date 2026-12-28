extends "res://dev/father.gd"
## Development only: the Father's own. They notice, knock, ask, lead, open up, and die. Give a folder for pictures, and the
## name of one part to run only that.

var one: Convert


func _ready() -> void:
	seed(5)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	PixelLight.restless = 0.0 # a lamp that dims for a moment would stay dim, as no frame passes in here
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.clock.running = false
	game.clock.day = 6
	game.clock.hour = 14.0
	await wait(0.4)
	game.mimic.set_process(false)
	var args := OS.get_cmdline_user_args()
	for part in ["asks", "door", "leads", "runs", "light", "shots", "keeps", "men", "lures", "wary", "blind"]:
		if args.size() < 2 or args[1] == part:
			await call("_" + part)
	print("WRONG in total: ", bad)
	get_tree().quit()


## A new one in that hall, so far from the survivor.
func fresh(hall: String, at: float, off: float) -> void:
	for old in game.converts.all:
		old.queue_free()
	game.converts.all.clear()
	game.converts.used.clear()
	var talking := Conversation.current(game)
	if talking:
		talking.close()
	await go(hall, at)
	one = game.converts.make(25)
	one.enter(Building.place(hall), at + off)
	one.facing = -signf(off) if off != 0.0 else 1.0
	light_hall(true)
	one.own.suspects().last_kill = -INF # whoever died in the checks before does not count for its day
	one.asks_from = 0.0
	one._goal = [one.place, at, 1.0] # on its way here: with its back turned it would rightly see nobody
	game.survivor.facing = signf(off)


func until(done: Callable, most := 8.0) -> bool:
	var past := 0.0
	while past < most:
		if done.call():
			return true
		await wait(0.05)
		past += 0.05
	return false


func answer(words: String) -> bool:
	var talk := Conversation.current(game)
	if talk == null:
		return false
	for i in talk._answers.size():
		if (talk._answers[i] as String).begins_with(words):
			talk._take(talk._next.call(i))
			return true
	return false


func _asks() -> void:
	await fresh("hall_25_south", 500.0, 190.0)
	one.lure.subject = "help"
	check("a name from the building (%s)" % one.called, one.called != "" and one.career != Careers.chosen)
	var other := game.converts.make()
	check("the next one keeps to another floor", other != null and game.converts.floor_for(one) != game.converts.floor_for(other))
	check("it comes up and speaks", await until(func() -> bool: return Conversation.current(game) != null, 12.0))
	check("near, but not too near (%.0f)" % absf(one.x - game.survivor.world_x), absf(one.x - game.survivor.world_x) > 40.0)
	await light_floor()
	await picture("convert_asks")
	check("one can ask who it is", answer("Who are you"))
	print("      ", one.words())
	await wait(0.3)
	await picture("convert_who")
	check("then one can call it out", answer("That's not where"))
	check("that opens it", one.is_open())
	for i in 4:
		await until(func() -> bool: return one.stage >= i + 1, 3.0)
		await picture("convert_open_%d" % i)
	game.survivor.place(one.x - 420.0)
	await wait(0.6)
	await picture("convert_runs")


func _door() -> void:
	await fresh("hallway", 500.0, 300.0)
	await go("office_apartment", 1200.0)
	one.enter(Building.place("hallway"), 1000.0)
	one._tries_from = INF
	one._calls_from = INF
	await wait(3.0)
	check("it does not know that somebody is in there", one.does == Convert.Does.ROAMS)
	one.asks_from = 0.0
	game.be_heard(game.survivor.position, 2.0)
	check("until it hears them (%s)" % one.mind.senses.last_known(Alife.SOMEBODY), one.mind.senses.last_known(Alife.SOMEBODY).get("place", "") == Building.place("office_apartment"))
	check("then it knocks there", await until(func() -> bool: return is_instance_valid(one._voice), 25.0))
	var voice := one._voice
	voice.use(game)
	await wait(0.4)
	await picture("convert_door")
	check("one can talk through the door", answer("Which flat"))
	check("and send it away", answer("Go away") and one.does == Convert.Does.ROAMS and one.asks_from > game.traces.now())
	Conversation.current(game).close()


func _leads() -> void:
	await fresh("hall_25_south", 500.0, 190.0)
	one.lure.subject = "help"
	await until(func() -> bool: return Conversation.current(game) != null, 12.0)
	check("one can go along", answer("Yes, I") and one.does == Convert.Does.LEADS)
	print("      to ", one._to)
	var to: Array = one._to
	var past := 0.0
	while past < 40.0 and one.does == Convert.Does.LEADS:
		await wait(0.1)
		past += 0.1
		if one.place != game.shown_place():
			await go(Building.short(one.place), one.x - 90.0)
		game.survivor.place(clampf(one.x - 90.0, game.level.walk_from, game.level.walk_to))
	check("it opens at the closet (%.0f s, %s %.0f)" % [past, Building.short(one.place), one.x], one.is_open() and one.place == to[0] and absf(one.x - to[1]) < 40.0)
	await until(func() -> bool: return one.stage == 4)
	await light_floor()
	await picture("convert_closet")
	check("and that is the end", await until(func() -> bool: return game._dying, 6.0))
	await until(func() -> bool: return not game._dying, 8.0)


func _runs() -> void:
	await fresh("hall_25_south", 500.0, 190.0)
	await until(func() -> bool: return Conversation.current(game) != null, 12.0)
	game.survivor.place(one.x - 500.0)
	check("whoever runs is hunted", await until(func() -> bool: return one.does == Convert.Does.HUNTS, 6.0))
	var next := ""
	for way: Array in game.building.ways(one.place):
		if way[3] == Building.Way.CORNER and not game.building.is_barred(one.place, one.x, way[1]):
			next = Building.short(way[0])
			await go(next, way[2] + (150.0 if way[2] < 500.0 else -150.0))
			break
	await wait(1.0)
	print("      ", Building.short(one.place), " ", one.x, " ", Convert.Does.keys()[one.does])
	check("also into the next hall", await until(func() -> bool: return one.place == game.shown_place(), 12.0) or game._dying)


func _light() -> void:
	await fresh("hall_25_south", 500.0, 260.0)
	one.open_up()
	await until(func() -> bool: return one.does == Convert.Does.HUNTS, 4.0)
	game.survivor.place(one.x - 220.0)
	game.survivor.facing = 1.0
	game.inventory.in_bag()[0] = Item.new("flashlight")
	game.flashlight.on = true
	check("light stops it", await until(func() -> bool: return one.does == Convert.Does.STUNNED, 1.0))
	await picture("convert_light")
	game.flashlight.on = false


func _shots() -> void:
	await fresh("hall_25_south", 500.0, 260.0)
	game.mimic.state = Mimic.State.ROAM
	game.mimic.place = Building.place("hall_24_south")
	game.mimic.x = 600.0
	var line := game.converts.in_line(500.0, 1.0, 600.0)
	check("a shot meets it", line == one)
	one.be_shot(500.0)
	check("the first opens it", one.is_out() and one.does in [Convert.Does.OPENS_UP, Convert.Does.STUNNED])
	var took := 1
	while one.is_out() and took < 30:
		one.be_shot(500.0)
		took += 1
	check("%d bullets kill it" % took, not one.is_out() and took >= 6)
	check("a body lies there", game.carrion.called("convert:" + one.career) != null)
	check("the Father comes (%s to %s)" % [Mimic.State.keys()[game.mimic.state], game.mimic.heard_in], game.mimic.state in [Mimic.State.LURE, Mimic.State.GO] and game.mimic.heard_in == one.place)
	await light_floor()
	await picture("convert_dead")


func _keeps() -> void:
	await fresh("hall_25_south", 500.0, 260.0)
	one.hits = 1
	var kept := game.converts.to_save()
	game.converts.from_save(kept)
	var again: Convert = game.converts.all[0]
	check("saved and back", again.called == one.called and again.hits == 1 and again.place == one.place)


func _men() -> void:
	await fresh("hall_25_south", 500.0, 900.0)
	await go("hall_25_south", 200.0)
	var died := 0
	for i in 6:
		await fresh("hall_25_south", 200.0, 1000.0)
		var man := game.squad.men[0] if game.squad.men else game.squad.everybody()[0]
		if not man in game.squad.men:
			game.squad.men.append(man)
		man.does = Soldier.Does.STANDS
		man.resupply()
		man.facing = -1.0
		man.gun_light_on = true
		man.enter(Building.place("hall_25_south"), 1440.0) # the shutter at 1096 is down
		var stand := func() -> void: # else he walks off to where the others have their post
			game.squad.task = Squad.Task.POST
			man.x = minf(man.x, 1440.0)
		stand.call()
		one.facing = 1.0
		await until(func() -> bool:
			stand.call() # else he walks off to the helicopter
			return one.is_open() or not one.is_out(), 30.0)
		check("it does not talk to soldiers (%s, sees him %.1f)" % [Convert.Does.keys()[one.does], one.mind.senses.sure(man.id_of())], one.is_open() or not one.is_out())
		await until(func() -> bool:
			stand.call()
			return false, 1.0)
		print("      he: sees it ", man.mind.senses.sure(one.id_of()), " ", Soldier.Does.keys()[man.does], " ", Squad.Task.keys()[game.squad.task], " hostile ", game.alife.is_hostile(man, one), " light ", man.gun_light_on, " bright ", game.building.is_bright(man.place))
		await until(func() -> bool:
			stand.call()
			return not one.is_out() or not man in game.squad.men, 15.0)
		died += 0 if one.is_out() else 1
		check("one of the two is dead (%s)" % ("the soldier" if one.is_out() else "it"), one.is_out() != (man in game.squad.men))
	check("alone against one soldier it does not always win (%d of 6 died)" % died, died >= 1)


## Somebody of the people comes when it calls.
func _folk(called: String, at: float, more := {}) -> Folk:
	var who := game.alife.add({id = called, name = called, faction = "survivors", home = ""}.merged(more, true))
	game.alife._comes(who)
	who.enter(Building.place("hall_25_south"), at)
	who.start(Soldier.Does.STANDS)
	return who


func _lures() -> void:
	light_hall(true)
	await fresh("hall_25_south", 300.0, 0.0)
	await go("office_apartment", 1200.0)
	one.enter(Building.place("hall_25_south"), 300.0)
	one.asks_from = 0.0
	one._calls_from = 0.0
	var who := _folk("Test A", 900.0, {curious = 1.0})
	who.facing = 1.0
	check("it calls for help, or goes after them calling", await until(func() -> bool: return one.does in [Convert.Does.CALLS, Convert.Does.FOLLOWS], 5.0))
	check("somebody comes to help (%.0f away)" % absf(who.x - one.x), await until(func() -> bool: return one.is_open(), 25.0))
	print("      opened with them %.0f away, %s" % [absf(who.x - one.x), Band.Wants.keys()[game.alife.band_of(who).wants]])
	check("and is dead soon", await until(func() -> bool: return not who.is_out(), 6.0))
	check("then it is a person again", await until(func() -> bool: return not one.is_open(), 6.0) and one.stage == 0)
	game.alife.people.clear()
	game.alife.bands.clear()


## Who knows such faces does not come, is hunted all the same, and remembers the face for good.
func _wary() -> void:
	await fresh("hall_25_south", 300.0, 0.0)
	await go("office_apartment", 1200.0)
	var got_away := 0
	for i in 6:
		await fresh("hall_25_south", 300.0, 0.0)
		await go("office_apartment", 1200.0)
		one.enter(Building.place("hall_25_south"), 980.0)
		one.asks_from = 0.0
		one._calls_from = 0.0
		one.facing = -1.0
		var who := _folk("Test %d" % i, 560.0)
		who.facing = 1.0
		who.mind.learn("faces", 1.0)
		await until(func() -> bool: return one.is_open(), 20.0)
		print("      ", one.mind.senses.knows, " wary ", one._wary, " ", one._bait, " lit ", game.alife.light_at(one.place, who.x), " ", who.x)
		if i == 0:
			check("it gives up pretending (%s, %.0f away)" % [Convert.Does.keys()[one.does], absf(who.x - one.x)], one.is_open())
		await until(func() -> bool: return not who.is_out() or not one.is_open(), 45.0)
		print("      ran to ", Building.short(who.place), " ", int(who.x), ", ", Band.Wants.keys()[game.alife.band_of(who).wants], ", it ", int(one.x))
		got_away += 1 if who.is_out() else 0
		if who.is_out():
			check("whoever got away knows that face", who.mind.knows_face(one.id_of()))
		game.alife.people.clear()
		game.alife.bands.clear()
	print("      %d of 6 got away" % got_away)
	check("some may get away, not nearly all (chance decides, over many it is about one in three)", got_away <= 4)


## Nobody seen, nobody heard: it knows of nobody, however near they are.
func _blind() -> void:
	light_hall(false)
	await fresh("hall_25_south", 500.0, 420.0)
	one._calls_from = INF
	one._tries_from = INF
	one.facing = 1.0
	game.survivor.facing = -1.0
	game.survivor.crouch_at_once()
	one.start(Convert.Does.STAYS)
	await wait(4.0)
	check("behind its back in the dark it does not notice them", one.mind.senses.last_known("player").is_empty())
	one.open_up()
	await until(func() -> bool: return not one.is_open(), 8.0)
	check("and has nobody to hunt", not one.is_open() and not game._dying)


func light_hall(on: bool, which := "hall_25_south") -> void:
	var hall := Building.place(which)
	game.building.live[25] = on
	game.building.plugs[hall] = on
	for node in game.place_called(hall).get_children():
		if node is PixelLight and node.kind == PixelLight.Kind.LAMP:
			node.switched_on = on
	game._mind_power()
