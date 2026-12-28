extends "res://dev/converts.gd"
## Development only: how a convert keeps the survivor around, what it gets wrong, where it goes for shots and when the Mimic
## sends it, and who knows it. Give a folder for pictures or `-`, and one part:
## `comes trails again doubts words calls shots sent floors soldiers takes body blood hides hurt vents lamps heads`.


func _ready() -> void:
	seed(OS.get_environment("SEED").to_int() if OS.has_environment("SEED") else 5)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	PixelLight.restless = 0.0
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.clock.running = false
	game.clock.day = 6
	game.clock.hour = 14.0
	await wait(0.4)
	game.mimic.set_process(false)
	game.building.chained = false
	var args := OS.get_cmdline_user_args()
	for part in ["comes", "trails", "again", "doubts", "words", "calls", "shots", "sent", "floors", "soldiers", "takes", "body", "blood", "hides", "hurt", "vents", "lamps", "heads"]:
		if args.size() < 2 or args[1] == part:
			await call("_" + part)
	print("WRONG in total: ", bad)
	get_tree().quit()


func talking() -> bool:
	return Conversation.current(game) != null


func shut() -> void:
	var talk := Conversation.current(game)
	if talk:
		talk.close()


## A turned soldier in place of the convert.
func turned(look: String, hall: String, at: float, off: float) -> TurnedSoldier:
	await fresh(hall, at, off)
	one.queue_free()
	game.converts.all.clear()
	var it := game.converts.make_soldier(look, Building.place(hall), at + off)
	it.facing = -signf(off)
	it._goal = [it.place, at, 1.0]
	one = it
	return it


## As in the designer's pictures: it had tried a door not long ago, and walked by.
func _comes() -> void:
	for look in ["", "james", "conner"]:
		if look:
			await turned(look, "hall_25_south", 500.0, 300.0)
		else:
			await fresh("hall_25_south", 500.0, 300.0)
		one.asks_from = game.traces.now() + 6.0
		check("%s comes up and talks, however lately it was at a door" % (look if look else "it"), await until(talking, 12.0))
		await picture("luring_" + look)
	await turned("james", "hall_25_south", 500.0, 260.0)
	one.start(Convert.Does.GOES)
	one.memory.floor = 24
	one.asks_from = INF
	check("also on its way to another floor", await until(talking, 12.0))
	await fresh("hall_25_south", 500.0, 240.0)
	one.facing = 1.0
	one._goal = [one.place, one.x + 5.0, 30.0]
	game.inventory.in_bag()[0] = Item.new("flashlight")
	game.flashlight.on = true
	check("light on its back makes it turn round", await until(func() -> bool: return one.does == Convert.Does.BEGS, 2.0))
	game.flashlight.on = false


## They walk on without running: it comes along, says something, and does not open its face for that.
func _trails() -> void:
	await fresh("hall_25_south", 500.0, 190.0)
	await until(talking, 12.0)
	shut()
	var past := 0.0
	while past < 5.0 and game.survivor.world_x > 200.0:
		game.survivor.place(game.survivor.world_x - 70.0 * 0.05)
		await wait(0.05)
		past += 0.05
	check("it walks along (%.0f away, %s)" % [absf(one.x - game.survivor.world_x), Convert.Does.keys()[one.does]], one.does == Convert.Does.BEGS and absf(one.x - game.survivor.world_x) < 150.0)
	one.start(Convert.Does.BEGS)
	one._met_here = true
	game.survivor.place(one.x - 60.0)
	await wait(0.3)
	game.survivor.place(one.x - 500.0)
	check("whoever runs has understood", await until(func() -> bool: return one.is_open(), 3.0))


## It begins again by itself, with something else, and at last it has had enough.
func _again() -> void:
	await fresh("hall_25_south", 500.0, 190.0)
	var said := []
	for i in Lure.TALKS:
		if not await until(talking, 20.0):
			break
		said.append(one.lure._had[-1])
		shut()
	check("it begins %d times, each time about something else: %s" % [Lure.TALKS, said], said.size() == Lure.TALKS and said[0] != said[1] and said[1] != said[2])
	check("and then its patience is over", await until(func() -> bool: return one.is_open(), 70.0))
	await fresh("hall_25_south", 500.0, 190.0)
	one.lure.subject = "food"
	await until(talking, 12.0)
	check("I can say that I have to go", answer(LureTalk.LEAVES) and talking() and not one.is_open())
	check("and it does not like that", answer(LureTalk.LEAVES) and one.does == Convert.Does.STAYS)
	shut()
	check("a moment later it is there again", await until(talking, 16.0))


func _doubts() -> void:
	for about: Array in [["food", "What kind of food", "story"], ["alone", "", "time"], ["soldiers", "", "place"], ["sister", "What's your sister's name?", "story"]]:
		await fresh("hall_25_south", 500.0, 190.0)
		one.lure.subject = about[0]
		await until(talking, 12.0)
		if about[1]:
			check_quietly(not one.lure.slips.has(about[2]), "nothing wrong with %s yet" % about[0])
			answer(about[1])
		print("      ", about[0], ": ", " ".join(Conversation.current(game)._says))
		check("%s: whoever has listened can say so" % about[0], answer(LureTalk.DOUBT) and answer(LureTalk.DOUBTS[about[2]]))
		check("then it stands there and lets me go", not one.is_open() and one.lure.outwitted and one.does == Convert.Does.STAYS)
	await until(func() -> bool: return one.does == Convert.Does.ROAMS, 25.0)
	shut()
	check("and does not come again soon", not await until(func() -> bool: return one.does == Convert.Does.BEGS or one.is_open(), 6.0))
	await fresh("hall_25_south", 500.0, 190.0)
	one.lure.subject = "food"
	await until(talking, 12.0)
	check("the wrong guess tells nothing", answer(LureTalk.DOUBT) and answer(LureTalk.DOUBTS.who) and talking() and not one.lure.outwitted)
	check("and there is only one", not answer(LureTalk.DOUBT))


## Every line can be said: no word left in braces, and none too long for the box.
func _words() -> void:
	for look in ["", "conner"]:
		if look:
			await turned(look, "hall_25_south", 500.0, 190.0)
		else:
			await fresh("hall_25_south", 500.0, 190.0)
		for what: String in LureTalk.subjects(one) + ["officer"]:
			var tree := LureTalk.doubts(one, LureTalk.tree(one, what))
			check_quietly(tree.nodes.asks.answers.any(func(each: Dictionary) -> bool: return each.say == LureTalk.DOUBT), what + " can be doubted")
			var lines: Array = []
			for node: Dictionary in tree.nodes.values():
				lines += node.says if node.says is Array else [node.says]
			if not what in ["help", "cuffs"]:
				for each: Dictionary in tree.nodes.asks.answers:
					if each.get("do") is Callable and each.say != LureTalk.DOUBT:
						var got: Dictionary = each.do.call()
						lines += got.says if got.says is Array else [got.says]
			for line: String in lines:
				check_quietly(not "{" in line.format(one.words()), "%s: %s" % [what, line.format(one.words())])
			check_quietly(what in ["help"] or not one.lure.slips.is_empty(), what + " has something wrong in it")
			one.lure.slips.clear()
	var real := game.squad.men[0] if game.squad.men else game.squad.everybody()[0]
	var tree := LureTalk.doubts(real, real.talk())
	check("a real soldier can be asked the same", tree.nodes.values().any(func(node: Dictionary) -> bool: return node.get("answers", []).any(func(each: Dictionary) -> bool: return each.say == LureTalk.DOUBT)))


func _calls() -> void:
	await fresh("hall_25_west", 1000.0, 190.0) # not beside the live wire
	var it := game.mimic
	it.settle()
	it.place = Building.place("hall_24_south")
	it.x = 600.0
	it.state = Mimic.State.ROAM
	it.hurt_until = -INF
	await until(talking, 12.0)
	check("the Mimic is on its way (%s to %s)" % [Mimic.State.keys()[it.state], Building.short(it.heard_in)], it.state == Mimic.State.GO and it.heard_in == one.place)
	await wait(4.0)
	check("until it is there the face stays shut (%s)" % Convert.Does.keys()[one.does], not one.is_open() and talking())
	it.place = one.place
	it.x = one.x + 400.0
	check("then it opens, in the middle of a word", await until(func() -> bool: return one.is_open(), 4.0) and not talking())
	it.state = Mimic.State.AWAY


func _shots() -> void:
	await fresh("hall_25_west", 500.0, 900.0)
	await go("office_apartment", 1200.0)
	var other := game.converts.make(22)
	other.enter(Building.place("hall_22_south"), 500.0)
	one.enter(Building.place("hall_25_west"), 400.0)
	game.alife.noise(Building.place("hall_24_south"), 700.0, Alife.SHOT_LOUD, null, true)
	check("one goes to see (%s), the other does not" % [[one, other].map(func(it: Convert) -> String: return it.own._errand)], (one.own._errand == "shots") != (other.own._errand == "shots"))
	var goes := one if one.own._errand else other
	check("it gets there (%s)" % Building.short(goes.place), await until(func() -> bool: return goes.place == Building.place("hall_24_south"), 90.0))
	check("and looks about: calls out, and sees who comes", await until(func() -> bool: return goes.does == Convert.Does.CALLS or goes.is_open(), 20.0))


func _sent() -> void:
	await fresh("hall_25_west", 500.0, 900.0)
	await go("office_apartment", 1200.0)
	one.enter(Building.place("hall_25_west"), 400.0)
	var who := _folk("Sleeper", 300.0)
	who.enter(Building.place("hall_24_south"), 900.0)
	check("somebody goes", game.converts.send(who.id_of(), who.place, who.x) == one and game.converts.is_sent_after(who.id_of()))
	check("told again it is the same one", game.converts.send(who.id_of(), who.place, who.x + 40.0) == one)
	check("and gets at them (%s, %s)" % [Building.short(one.place), Convert.Does.keys()[one.does]], await until(func() -> bool: return one.is_open() or not who.is_out(), 90.0))
	await fresh("hall_25_west", 500.0, 500.0)
	game.converts.send("folk:nobody", Building.place("hall_24_south"), 900.0)
	one.memory.talks_from = INF
	await wait(1.0)
	check("on its way it goes past me", one.does == Convert.Does.FOLLOWS and one.own._errand == "sent")
	one.use(game)
	check("unless I talk to it", one.does == Convert.Does.BEGS)
	shut()
	await wait(2.0)
	check("then it stays with me", one.does == Convert.Does.BEGS)


## They change floors by themselves, on their side, and never share one.
func _floors() -> void:
	await go("office_apartment", 1200.0)
	game.mimic.state = Mimic.State.AWAY
	for old in game.converts.all:
		old.queue_free()
	game.converts.all.clear()
	for i in 4:
		game.converts.make()
	var c := game.converts
	var side := {}
	var seen := {}
	for it: Convert in c.all:
		side[it] = c.side_of(c.floor_for(it))
		seen[it] = {}
	for it: Convert in c.all:
		print("      from %s it gets to %s" % [Building.short(it.place), c.floors().filter(func(number: int) -> bool: return it.own.gets_to(Building.place(Building.HALLS[number][0]), 500.0))])
	for i in 60 * 24:
		game.clock.advance(1.0 / 60.0)
		for it: Convert in c.all:
			it.memory.hunts_from = 0.0
			c.moves_on(it)
			seen[it][c.floor_for(it)] = true
			check_quietly(c.side_of(c.floor_for(it)) == side[it], "it stays on its side")
		check_quietly(c.all.map(func(it: Convert) -> int: return c.floor_for(it)).all(func(number: int) -> bool: return number != game.mimic.lives_on), "nobody on the floor of the hive")
		check_quietly(range(20, 27).all(func(number: int) -> bool: return c.all.filter(func(it: Convert) -> bool: return c.floor_for(it) == number).size() < 2), "no two on one floor")
	print("      floors in a day: ", seen.values().map(func(them: Dictionary) -> Array: return them.keys()))
	check("they get about", seen.values().any(func(them: Dictionary) -> bool: return them.size() > 1))


## At the first good look, before it has done anything. An officer sees a person.
func _soldiers() -> void:
	await fresh("hall_25_south", 200.0, 1000.0)
	await go("office_apartment", 1200.0)
	one.enter(Building.place("hall_25_south"), 500.0)
	one.facing = -1.0
	one.memory.talks_from = INF
	var man := game.squad.everybody()[0]
	if not man in game.squad.men:
		game.squad.men.append(man)
	man.does = Soldier.Does.STANDS
	man.resupply()
	man.gun_light_on = true
	man.enter(Building.place("hall_25_south"), 800.0)
	man.facing = -1.0
	check("a soldier knows it", await until(func() -> bool: return man.mind.knows_face(one.id_of()), 4.0))
	check("and it is an enemy", game.alife.is_hostile(man, one))
	var cop := game.alife.people.filter(func(who: Folk) -> bool: return who is Officer)
	check("an officer does not", cop.is_empty() or not cop[0].mind.knows_face(one.id_of()))


## Shots and shells, one after another.
func _takes() -> void:
	var shots := []
	var shells := []
	for i in 12:
		for gun: String in ["mp5", "shotgun"]:
			var it := await turned("james", "hall_25_south", 300.0, 400.0)
			it.open_up()
			var many := 0
			while it.is_out() and it.does != Convert.Does.FALLS and many < 60:
				many += 1
				for k in Bullets.GUNS[gun].get("pellets", 1):
					if it.is_out() and it.does != Convert.Does.FALLS:
						it.be_shot(200.0, it.worth_of(Bullets.GUNS[gun]))
			(shots if gun == "mp5" else shells).append(many)
	check("so many bullets: %s" % [shots], shots.min() >= 10 and shots.max() <= 20)
	check("so many shells: %s" % [shells], shells.min() >= 5 and shells.max() <= 8)


func _body() -> void:
	for where: Array in [["hall_25_south", 500.0], ["stairs_24", 0.0]]:
		await go(where[0], where[1])
		var level := game.level
		var x: float = where[1]
		while where[0] == "stairs_24" and x < level.walk_to and not (level.is_on_stairs(x) and level.is_on_stairs(x + 50.0) and level.is_on_stairs(x - 50.0)):
			x += 10.0
		game.survivor.place(clampf(x - 110.0, level.walk_from, level.walk_to))
		light_hall(true)
		game.carrion.leave(level.scene_file_path, x, "res://art/dead_turned_james.png", "convert:james")
		await wait(1.5) # until the camera is there
		await light_floor()
		await picture("body_" + str(where[0]))
	check("they lie there", true)


## Each kill leaves blood on it, and makes it easier to see through, for whoever sees it in the light.
func _blood() -> void:
	await fresh("hall_25_south", 700.0, 200.0)
	await light_floor()
	one.asks_from = INF
	one.memory.talks_from = INF
	var who := _folk("Witness", 1000.0)
	who.enter(one.place, one.x - 170.0)
	who.facing = 1.0
	check("nothing on it to begin with", one.stains.is_empty() and one.guilt.suspicion() == 0.0)
	for i in 3:
		one.guilt.has_killed()
	check("three kills: %s" % one.guilt.words(), absf(one.guilt.suspicion() - 0.6) < 0.01 and one.stains.size() == 9)
	await wait(0.3)
	one.x = game.survivor.world_x + 120.0
	await wait(0.1)
	await picture("blood")
	check("until it is rolled nobody sees more than blood", not who.mind.knows_face(one.id_of()))
	var hits := 0
	for i in 400:
		one.guilt.shows_until = -INF
		one.guilt._next = game.traces.now()
		one.guilt.run()
		hits += int(one.guilt.shows())
	check("a roll hits six times in ten (%d of 400)" % hits, hits > 200 and hits < 280)
	one.guilt.shows_until = game.traces.now() + 1.0
	who.x = one.x - 100.0
	check("then who sees it knows it: %s" % who.says, await until(func() -> bool:
		one.x = who.x + 100.0
		who.facing = 1.0
		return who.mind.knows_face(one.id_of()), 6.0))
	var kept: Dictionary = one.guilt.to_save()
	one.guilt.from_save(kept)
	check("a saved one keeps it", one.guilt.kills.size() == 3 and one.guilt.shows())
	for i in 3:
		one.guilt.kills[i] -= Guilt.WEARS_OFF + 0.1
	one.guilt.run()
	check("after a day it has worn off", one.guilt.kills.is_empty() and one.stains.is_empty())


func check_quietly(is_right: bool, what: String) -> void:
	if not is_right:
		check(what, false)


## After a kill it goes home and stays there. The Mimic can call it out to scare me, and with too few of them about it comes out by itself.
func _hides() -> void:
	await fresh("hall_25_west", 1000.0, 190.0)
	check("six bullets, or three shells", one.bears() == 6 and is_equal_approx(one.worth_of(Bullets.GUNS.shotgun) * Bullets.GUNS.shotgun.pellets, 2.0))
	one.memory.kills = 1
	check("ten after a kill", one.bears() == 10)
	one.memory.kills = 5
	check("and never more than fourteen (eight shells: %.1f)" % (14.0 / one.worth_of(Bullets.GUNS.shotgun) / Bullets.GUNS.shotgun.pellets), one.bears() == 14)
	one.memory.erase("kills")
	await go("office_apartment", 1200.0)
	GameMap.now.cast = {"convert": {"out": 0}}
	one.enter(Building.place("hall_24_south"), 500.0)
	var who := _folk("Victim", 300.0)
	who.enter(one.place, 700.0)
	one._prey = who
	one._take()
	check("a kill, and it hides until tomorrow (%.1f h)" % (one.own._enough_until - game.traces.now()), one.own.must_hide() and one.memory.kills == 1 and one.own._enough_until - game.traces.now() > 7.9)
	one.own.body = ""
	one._close()
	check("in the lair", await until(func() -> bool: return one.place == game.mimic.nest and one.does == Convert.Does.HIDES, 90.0))
	check("with its face open all the time", await until(func() -> bool: return one.stage == 4 and one.is_open(), 20.0))
	game.converts.send("folk:nobody", Building.place("hall_24_south"), 900.0)
	check("it is not sent after anybody else", one.does == Convert.Does.HIDES)
	await go("hall_24_south", 700.0)
	check("but after me", game.converts.send("player", game.shown_place(), 700.0) == one)
	one.enter(game.shown_place(), 900.0)
	check("only to scare", one.own.only_scares())
	one.open_up()
	check("it comes at me, and is gone again", await until(func() -> bool: return one.does == Convert.Does.HIDES, 12.0) and not game._dying and not game.is_seized())
	check("back in the lair", await until(func() -> bool: return one.place == game.mimic.nest, 90.0))
	game.converts.send("player", game.shown_place(), 700.0)
	one.enter(game.shown_place(), 900.0)
	check_quietly(one.own.only_scares(), "called once more")
	one.hits += 1.0
	check("whoever shoots at it gets the real thing", not one.own.only_scares())
	one.start(Convert.Does.ROAMS)
	await until(func() -> bool: return one.place == game.mimic.nest and one.does == Convert.Does.HIDES, 90.0)
	GameMap.now.cast = {}
	check("with all of them hiding it comes out", await until(func() -> bool: return not one.own.is_in_hiding() and one.does != Convert.Does.HIDES, 20.0) and one.own.has_enough())


## The Mimic is beaten, and all that have nothing to do come there, each to a hall of its own, and go home later.
func _hurt() -> void:
	await go("office_apartment", 1200.0)
	for old in game.converts.all:
		old.queue_free()
	game.converts.all.clear()
	var c := game.converts
	c._called_at = -INF
	for number: int in [22, 26, 21, 24]:
		c.make(number)
	var busy: Convert = c.all[3]
	busy.own._sets_out("shots", Alife.SHOTS, Building.place("hall_21_north"))
	var hidden: Convert = c.all[0]
	hidden.enter(game.mimic.nest, hidden.own.corner())
	hidden.own.has_had_one()
	hidden.start(Convert.Does.HIDES)
	var it := game.mimic
	it.settle()
	it.place = Building.place("hall_24_south")
	it.x = 700.0
	it.state = Mimic.State.ROAM
	it._be_wounded(1.0)
	check("a scratch calls nobody", c.alive().all(func(one: Convert) -> bool: return not one.own.is_called_to()))
	it._be_wounded(1000.0)
	var come := c.alive().filter(func(one: Convert) -> bool: return one.own.is_called_to())
	check("beaten it calls all that are idle, also the hidden one (%d)" % come.size(), come.size() == 3 and hidden in come and not busy in come)
	check("not again at once", c.come_to(Building.place("hall_24_south"), 700.0) == 0)
	check("that floor, all of them get there", await until(func() -> bool: return come.all(func(one: Convert) -> bool: return game.building.floor_of(one.place) == 24), 150.0))
	await until(func() -> bool: return come.all(func(one: Convert) -> bool: return one.own.called_to.first.is_empty()), 5.0)
	await wait(6.0)
	var halls := {}
	for one: Convert in come:
		halls[one._goal[0] if one._goal else one.place] = true
	check("and spread out (%s)" % [halls.keys().map(Building.short)], halls.size() >= 2 and come.all(func(one: Convert) -> bool: return one.does == Convert.Does.ROAMS))
	c.from_save(c.to_save())
	check("saved and back", c.alive().filter(func(one: Convert) -> bool: return one.own.is_called_to()).size() == 3)
	for one: Convert in c.alive():
		if one.own.called_to:
			one.own.called_to.until = -INF
	await wait(0.5)
	check("later each goes back to its own (%s)" % [c.alive().map(func(one: Convert) -> String: return Convert.Does.keys()[one.does])], c.alive()[0].does == Convert.Does.HIDES and c.alive()[1].does == Convert.Does.GOES)
	it.settle()
	it.place = Building.place("hall_24_south")
	it.x = 700.0
	c._called_at = -INF
	it._be_scared_off()
	check("scared off by the survivor's shots it calls them as well", c.alive().any(func(one: Convert) -> bool: return one.own.is_called_to()))
	it.settle()


## A vent is only a way to somewhere. While the survivor watches from elsewhere it goes on, and never strolls about in there.
func _vents() -> void:
	await fresh("hall_25_west", 1000.0, 190.0)
	await go("office_apartment", 1200.0)
	one.enter(Building.place("duct_24_south"), 500.0)
	one.start(Convert.Does.ROAMS)
	check("it does not walk about in there (%s, %s)" % [Convert.Does.keys()[one.does], Behavior.of(game, one).doing], await until(func() -> bool: return one.does == Convert.Does.GOES, 1.0) and "vent" in Behavior.of(game, one).doing)
	game.spectator.follow(one)
	check("and is out soon, watched or not (%s)" % Building.short(one.place), await until(func() -> bool: return not one.own.is_crawling(), 60.0))
	game.spectator.stop()


## What the Mimic makes of UV lights, and what a convert does about them.
func _lamps() -> void:
	await fresh("hall_25_west", 1000.0, 190.0)
	await go("office_apartment", 1200.0)
	var hall := Building.place("hall_24_south")
	var uv := game.uv_lamps
	var it := game.mimic
	var lamps := it.hunt.lamps
	var engine: Generator = game.building.generator_of(24)
	uv.update()
	engine.start_for(game, Building.place("machine_24"))
	var lamp := uv.put(hall, 700.0)
	uv.go_on(lamp, 1.0)
	uv.update()
	check("it burns", uv.burn_in(hall))
	one.enter(Building.place("hall_23_south"), 500.0)
	one.start(Convert.Does.ROAMS)
	for time: int in [1, 2, 3]:
		it.settle()
		it.place = hall
		it.x = 690.0
		it.state = Mimic.State.ROAM
		var turned := lamps.turns_back()
		check("time %d: it is turned back (met %d, %s, errand %s)" % [time, lamps.met, "knows the spot" if lamps.knows.has(hall) else "doesn't know why", one.own._errand],
			turned and lamps.met == time and lamps.knows.has(hall) == (time > 1) and (one.own._errand == "lamp") == (time > 2))
		game.clock.advance(1.0)
	check("one goes there with its human face: %s" % Behavior.of(game, one).doing, one.stage == 0 and one.does == Convert.Does.FOLLOWS)
	var who := _folk("Watcher", 300.0)
	who.enter(hall, 760.0)
	who.facing = -1.0
	check("it gets there", await until(func() -> bool: return one.place == hall and absf(one.x - 700.0) < 30.0, 120.0))
	who.enter(Building.place("hall_22_south"), 300.0)
	check("folds it up, without opening its face", await until(func() -> bool: return not lamp.is_up(), 70.0) and one.stage == 0 and lamp in uv.lights and not game.converts.shatters)
	check("then it is free again (%s)" % Convert.Does.keys()[one.does], one.own._errand == "")
	uv.go_on(lamp, 1.0)
	uv.update()
	one.start(Convert.Does.ROAMS)
	check("set up again: the next one is sent", game.converts.sabotages(lamp))
	check("and breaks it for good", await until(func() -> bool: return not lamp in uv.lights, 150.0) and game.converts.shatters)
	uv.from_save(uv.to_save())
	lamps.from_save(lamps.to_save())
	check("saved", lamps.met == 3)


## A bullet in the head counts three times. How many of those that others fire at the chest get there?
func _heads() -> void:
	await fresh("hall_25_west", 1000.0, 190.0)
	var bullets := game.bullets
	var body := bullets.body_of(one)
	check("the head is the top of it", bullets.is_head(one, body.position.y + 4.0) and not bullets.is_head(one, body.get_center().y))
	one.memory.kills = 9
	for gun: String in ["mp5", "handgun"]:
		for far: float in [150.0, 400.0]:
			var heads := 0
			var hits := 0
			for i in 150:
				one.hits = 0.0
				one.start(Convert.Does.ROAMS)
				one.enter(Building.place("hall_25_west"), 1190.0)
				bullets.fire_at(null, one.place, Vector2(1190.0 - far, body.position.y + body.size.y * 0.35), one, gun)
				for step in 90:
					bullets.update(1.0 / 60.0)
				hits += int(one.hits > 0.0)
				heads += int(one.hits > 2.0)
			print("      %s from %d: %d of 150 hit, %d in the head" % [gun, far, hits, heads])
			check("few in the head by chance", heads < maxi(hits, 1) * 0.35)
