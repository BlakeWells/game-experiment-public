extends "res://dev/grab.gd"
## Development only: how converts kill people before everybody's eyes, see ConvertKill. After `--`: "film" with one of
## KillMoves.KINDS, one of CASTS and more: "you" (the survivor is the one), "soldier" (a turned soldier does it), "sleeps", "left"
## (from the right), "wall", "after" (then what is left there). Record it with --write-movie <file.avi> --fixed-fps 30. Or "look": only the bodies that are left.
## Without anything, or with the name of one part: the checks.

const CASTS := {
	"man": {woman = false, wears = {top = "shirt", trousers = "slacks", shoes = "boots"}},
	"woman": {woman = true, wears = {top = "scrubs", trousers = "scrub_trousers", shoes = "sneakers"}},
	"heavy": {woman = false, wears = {top = "scrubs_green", trousers = "slacks", shoes = "sneakers"}},
	"old": {woman = false, body = "old", wears = {top = "hoodie", trousers = "jeans", shoes = "sneakers"}},
}
const PLACE := 930.0
const PARTS := ["kinds", "freed", "too_late", "sleeps", "unseen", "leaves", "saves", "turns", "you", "vest", "among", "room", "cost"]

var it: Convert
var films := false
var most := 0.0


func _ready() -> void:
	process_priority = 100
	get_tree().create_timer(float(OS.get_environment("KILLS_FOR")) if OS.has_environment("KILLS_FOR") else 100.0).timeout.connect(get_tree().quit)
	await begin()
	game.converts.turning.wants_from = INF
	game.clock.running = false
	for node: Node in [game.squad, game.flight, game.factions]:
		node.set_process(false)
	var args := OS.get_cmdline_user_args()
	if args and args[0] in ["film", "look"]:
		films = args[0] == "film"
		await call("_" + args[0], args.slice(1))
	else:
		for part: String in PARTS:
			if args.is_empty() or args[0] == part:
				_empty()
				print("--- ", part)
				await call("_" + part)
		print("WRONG in total: ", bad)
	get_tree().quit()


func _empty() -> void:
	for one: Folk in alife.people.duplicate():
		alife.remove(one)
	for one in game.converts.all:
		one.queue_free()
	game.converts.all.clear()
	game.converts.used.clear()
	for body in game.carrion.all().duplicate():
		if body.id.begins_with("convert:"): # the next one may be called the same
			if is_instance_valid(body.picture):
				body.picture.queue_free()
			body.body.queue_free()
			game.carrion.all().erase(body)
	game.mimic.settle()
	game.mimic.senses.forget()
	game.survivor.place(PLACE - 420.0)


func makes(x: float, soldier := false) -> Convert:
	it = game.converts.make(25) if not soldier else game.converts._add("james", true)
	if soldier:
		it.memory.floor = 25
	it.enter(Mimic.HALLWAY, x)
	it.asks_from = INF
	it._calls_from = INF
	it._tries_from = INF
	it.stage = 4
	return it


## It has its face open and goes for them.
func goes_for(one: Object) -> void:
	it._prey = one if one is Folk else null
	it._prey_id = one.id_of() if one is Folk else "player"
	it.mind.senses.be_told(it._prey_id, it.place, ConvertKill.x_of(one), 1.0)
	it.start(Convert.Does.HUNTS)


## Somebody who stands there and does nothing.
func victim(called: String, x: float, cast := "man") -> Folk:
	var one := somebody(called, x, CASTS[cast])
	one.start(Soldier.Does.STANDS)
	one.facing = -1.0
	return one


func _film(args: Array) -> void:
	var from_right := "left" in args
	var way := -1.0 if from_right else 1.0
	var at_x := 1560.0 if "wall" in args else PLACE
	game.survivor.place(at_x - 250.0)
	game.survivor.facing = 1.0
	for called: String in ["BurstCase", "Suitcase", "HandMarks", "BinPic", "Pushchair"]: # nothing in the way
		if game.level.has_node(called):
			game.level.get_node(called).visible = false
	var cast := "man"
	for one: String in args:
		if CASTS.has(one):
			cast = one
	game.converts.wanted_kill = args[0]
	makes(at_x - 190.0 * way if not from_right else at_x + 190.0, "soldier" in args)
	var one: Object = game.survivor if "you" in args else victim("film", at_x, cast)
	if "you" in args:
		game.survivor.place(at_x)
	elif "sleeps" in args:
		one.start(Soldier.Does.SLEEPS)
	await wait(1.0)
	goes_for(one)
	it.x = at_x - way * 120.0
	it.facing = way
	print("begins at frame %d" % Engine.get_process_frames())
	for i in 240:
		if one is Folk and it.kill == null and one.is_out():
			one.does = Soldier.Does.SLEEPS if "sleeps" in args else Soldier.Does.STANDS
			one.facing = -way
		await get_tree().process_frame
	if "after" in args: # what is left, in good light and from near by
		_goes_away()
		game.level.set_power(true)
		game.survivor.place(at_x - 150.0 * way)
		var light := PixelLight.new()
		light.energy = 0.5
		light.reach = 420.0
		light.spread = 1.3
		light.needs_power = false
		light.position = Vector2(at_x - 10.0, game.level.feet_y - 150.0)
		game.level.add_child(light)
		await wait(2.0)
	get_tree().quit()


func _goes_away() -> void:
	for other in game.converts.all:
		other.queue_free()
	game.converts.all.clear()


func _process(_delta: float) -> void:
	if game == null or game.survivor == null or not films:
		return
	PixelLight.haunted_x = INF
	game.status.visible = false
	game._rings.visible = false
	game.label.visible = false
	game.heard.visible = false
	game.speech.visible = false
	game.thought.visible = false
	game.flashlight.on = true
	game.flashlight.kind = Flashlight.KINDS.flashlight.merged({energy = 1.05}, true)


## The bodies only, in one picture.
func _look(args: Array) -> void:
	var all := Image.create_empty(900, 60 * CASTS.size(), false, Image.FORMAT_RGBA8)
	all.fill(Color("3a3c40"))
	var y := 0
	for cast: String in CASTS:
		var x := 0
		for how: String in KillFigure.LEFT:
			var image := (KillFigure.left_of(Folk.DATA.merged(CASTS[cast], true), how).picture as ImageTexture).get_image()
			all.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i(x + 8, y + 56 - image.get_height()))
			x += 180
		y += 60
	all.resize(all.get_width() * 2, all.get_height() * 2, Image.INTERPOLATE_NEAREST)
	all.save_png(args[0])


# --- checks ------------------------------------------------------------------------------------------------------------------

func body_of(called: String) -> Carrion.Remains:
	return game.carrion.called("folk:" + called)


## One of each kind, from both sides, for all bodies.
func _kinds() -> void:
	var casts := CASTS.keys()
	for i in KillMoves.KINDS.size():
		var how: String = KillMoves.KINDS[i]
		_empty()
		var one := victim("dies_" + how, PLACE, casts[i])
		game.converts.wanted_kill = how
		makes(PLACE + (20.0 if i % 2 else -20.0))
		await wait(0.2)
		goes_for(one)
		var began := await until(func() -> bool: return it.kill != null, 2.0)
		check("%s: it begins, and they are held" % how, began and one.does == Soldier.Does.HELD and it.kill.kind == how)
		await wait(0.3)
		check("only the stage draws them", not one.visible and not it.visible)
		var dead := await until(func() -> bool: return not one.is_out(), 3.0)
		var body := body_of(one.data.id)
		check("they die, and the body stays hidden until they lie there", dead and body != null and not body.picture.visible)
		var over := await until(func() -> bool: return it.kill == null, 5.0)
		check("then it lies there", over and body.picture.visible and ShotLook.read(body.look).pose == how)
		check("the body says how it was killed", body.body.seen_as() == Corpse.KILLED[how])
		check("it goes on, bloody", it.does != Convert.Does.KILLS and it.guilt.kills.size() == 1 and not it.stains.is_empty())
		var of: Array = game.bullets.scars.gore[one.place][-1]
		print("      %d drops, %d run down, %d pools, %d guts" % [of[1].size(), of[2].size(), of[3].size(), of[4].size()])
		check("blood all around", of[GoreMarks.SPECKS].size() > 120 and of[GoreMarks.RUNS].size() > 3 and of[GoreMarks.POOLS].size() > 0)
	game.converts.wanted_kill = ""
	_empty()
	victim("console", PLACE, casts[0])
	await wait(0.2)
	var by_console := game.converts.kill_here()
	check("the console can have it done", by_console != null and by_console.kill != null)


## Shot in time it lets go of them.
func _freed() -> void:
	var one := victim("freed", PLACE)
	makes(PLACE - 20.0)
	await wait(0.2)
	goes_for(one)
	await until(func() -> bool: return it.kill != null, 2.0)
	await wait(0.7)
	it.be_shot(PLACE - 300.0)
	check("a bullet stops it", it.does == Convert.Does.STUNNED)
	var free := await until(func() -> bool: return it.kill == null, 1.0)
	check("they are free, hurt, and drawn as ever", free and one.is_out() and one.does != Soldier.Does.HELD and one.needs.levels.health < 0.8 and await until(func() -> bool: return one.visible, 0.5))
	check("nobody lies there", body_of("freed") == null)


## Shot a moment later it is over for them, and the body falls all the same.
func _too_late() -> void:
	game.converts.wanted_kill = "bites"
	var one := victim("too_late", PLACE)
	makes(PLACE - 20.0)
	await wait(0.2)
	goes_for(one)
	await until(func() -> bool: return not one.is_out(), 4.0)
	it.be_shot(PLACE - 300.0, Convert.STAGGERS)
	await wait(0.2)
	check("it is drawn as itself again", it.visible and it.does == Convert.Does.STUNNED)
	await until(func() -> bool: return game.converts.kills.is_empty(), 5.0)
	check("the body lies there", body_of("too_late") != null and body_of("too_late").picture.visible)
	game.converts.wanted_kill = ""


func _sleeps() -> void:
	var one := victim("sleeper", PLACE)
	one.start(Soldier.Does.SLEEPS)
	makes(PLACE - 20.0)
	await wait(0.2)
	goes_for(one)
	await until(func() -> bool:
		if it.kill == null: # nothing wakes them
			one.does = Soldier.Does.SLEEPS
		return it.kill != null, 2.0)
	check("whoever lies there is dug up", it.kill != null and it.kill.kind == "mauls")
	await until(func() -> bool: return it.kill == null, 7.0)
	check("and dead", not one.is_out() and body_of("sleeper").picture.visible)


## Nobody looks: at once, but one finds it.
func _unseen() -> void:
	var where := Building.place("hall_25_south")
	var one := victim("unseen", PLACE)
	one.enter(where, 700.0)
	makes(PLACE)
	it.enter(where, 690.0)
	it._prey = one
	it._take()
	var body := body_of("unseen")
	check("over at once", not one.is_out() and it.kill == null and body != null and body.picture.visible)
	check("torn like the others", ShotLook.read(body.look).pose in KillMoves.KINDS and game.bullets.scars.gore[where][-1][GoreMarks.SPECKS].size() > 100)


## The survivor goes away in the middle of it.
func _leaves() -> void:
	for early: bool in [true, false]:
		_empty()
		var one := victim("left_%s" % early, PLACE)
		makes(PLACE - 20.0)
		await wait(0.2)
		goes_for(one)
		await until(func() -> bool: return it.kill != null, 2.0)
		if early:
			await wait(0.4)
		else:
			await until(func() -> bool: return not one.is_out(), 4.0)
		game.travel(Game.APARTMENT, "")
		await wait(1.2)
		check("behind their back it goes on to the end", not one.is_out() and game.converts.kills.is_empty() and body_of(one.data.id).picture.visible and it.does != Convert.Does.KILLS)
		game.travel(Mimic.HALLWAY, "OutsideMyDoor")
		await wait(1.2)


func _saves() -> void:
	var one := victim("saved", PLACE)
	game.converts.wanted_kill = "halves"
	makes(PLACE - 20.0)
	await wait(0.2)
	goes_for(one)
	await until(func() -> bool: return not one.is_out(), 4.0)
	await until(func() -> bool: return game.converts.kills.is_empty(), 6.0)
	game.converts.wanted_kill = ""
	var was := body_of("saved").x
	var gore: Array = game.bullets.scars.gore[one.place].duplicate(true)
	SaveGame.file = "user://convert_kills.save"
	var kept: Dictionary = bytes_to_var(var_to_bytes(SaveGame.collect(game)))
	check("halves and gore are in what is saved", kept.carrion.has("folk:saved") and kept.scars.gore[one.place].size() == gore.size() and kept.scars.gore[one.place][-1][GoreMarks.LEGS].size() == 4)
	game.bullets.scars.from_save(kept.scars)
	check("and come back", absf(kept.carrion["folk:saved"].x - was) < 1.0 and game.bullets.scars.gore[one.place][-1] == gore[-1])
	KillFigure._left.clear()
	Folk._dressed.clear()
	check("the body can be made from its name", Folk.lying(kept.carrion["folk:saved"].look).get_width() > 40)


## Which bodies the Mimic can still use.
func _turns() -> void:
	for how: String in KillMoves.KINDS:
		var body := game.carrion.leave(Mimic.HALLWAY, 700.0, ShotLook.key_of(Folk.DATA.merged(CASTS.man, true), how), "folk:turn_" + how)
		check("%s: %s" % [how, "stays dead" if how in ConvertKill.FOR_GOOD else "can get up again"], ConvertKill.can_rise(body) == (how not in ConvertKill.FOR_GOOD) and body.is_food())
		game.carrion.put(body, Building.place("hall_25_south"), 500.0)
		check("can be dragged elsewhere", body.place == Building.place("hall_25_south"))


func _you() -> void:
	game.survivor.place(PLACE)
	makes(PLACE - 60.0)
	await wait(0.2)
	goes_for(game.survivor)
	it.mind.senses.notice("player", it.place, PLACE)
	check("it has the survivor", await until(func() -> bool: return it.kill != null and it.kill.who == game.survivor, 3.0))
	await wait(0.4)
	check("who is drawn by the stage", game.survivor.self_modulate.a == 0.0 and not game._dying)
	check("and dies of it", await until(func() -> bool: return game._dying, 6.0))
	check("and still nobody stands beside the body", game.survivor.self_modulate.a == 0.0)
	check("and wakes up as always", await until(func() -> bool: return not game._dying and game.survivor.is_free() and game.survivor.self_modulate.a > 0.9, 14.0))
	check("nothing is left over", game.converts.kills.is_empty())
	game.travel(Mimic.HALLWAY, "OutsideMyDoor")
	await wait(1.0)


## Plates save the survivor once, from converts as well.
func _vest() -> void:
	var at := Item.SLOTS.find("jacket")
	var before: Item = game.inventory.worn[at]
	game.inventory.worn[at] = Item.new("police_vest")
	game.survivor.wear(game.inventory)
	game.survivor.place(PLACE)
	makes(PLACE - 60.0)
	await wait(0.2)
	goes_for(game.survivor)
	it.mind.senses.notice("player", it.place, PLACE)
	check("it has hold of the vest", await until(func() -> bool: return it.does == Convert.Does.KILLS, 3.0) and it.kill == null)
	check("which breaks, and the survivor is free", await until(func() -> bool: return it.does == Convert.Does.STUNNED, 2.0) and game.inventory.worn[at].is_broken and game.survivor.is_free() and not game._dying)
	await wait(1.5)
	check("there is time to run", it.does == Convert.Does.STUNNED and not game._dying)
	goes_for(game.survivor)
	check("the next time it kills as always", await until(func() -> bool: return it.kill != null and it.kill.who == game.survivor, 4.0))
	await until(func() -> bool: return game._dying, 6.0)
	await until(func() -> bool: return not game._dying and game.survivor.is_free() and game.survivor.self_modulate.a > 0.9, 14.0)
	game.inventory.worn[at] = before
	game.survivor.wear(game.inventory)
	game.travel(Mimic.HALLWAY, "OutsideMyDoor")
	await wait(1.0)


## Let in among several it takes one after the other, as fast as ever.
func _among() -> void:
	var one := victim("among_1", PLACE)
	var two := victim("among_2", PLACE + 60.0)
	makes(PLACE - 20.0)
	it.memory.among_them = 2
	await wait(0.2)
	it._prey = one
	it.mind.senses.notice(two.id_of(), it.place, two.x)
	it._take()
	check("the first at once", not one.is_out() and it.kill == null)


## Close to a wall, and on stairs or in ducts not at all.
func _room() -> void:
	var fits := ConvertKill._fitting(game, Mimic.HALLWAY, game.level.walk_to - 10.0, 1.0)
	print("      at the wall: ", fits, "   ", game.level.space_around(game.level.walk_to - 10.0), " ", game.level.walk_to)
	for x in range(100, int(game.level.width), 150):
		print("      ", x, " ", ConvertKill._fitting(game, Mimic.HALLWAY, x, 1.0).keys(), ConvertKill._fitting(game, Mimic.HALLWAY, x, -1.0).keys())
	check("nobody is thrown through a wall", fits.keys().all(func(how: String) -> bool: return fits[how] + KillMoves.ROOM[how] <= game.level.walk_to + 0.1))
	var counts := {}
	for i in 400:
		var how := ConvertKill.pick(ConvertKill._fitting(game, Mimic.HALLWAY, PLACE, 1.0), PLACE, false)
		counts[how] = counts.get(how, 0) + 1
	print("      out of 400: ", counts)
	check("all four happen", counts.size() == 4)


## What it costs in one picture, in milliseconds: when it begins, on average and at worst. With xvfb-run it counts drawing, too.
func _cost() -> void:
	for how: String in KillMoves.KINDS:
		_empty()
		var one := victim("cost_" + how, PLACE)
		game.converts.wanted_kill = how
		makes(PLACE - 20.0)
		await wait(1.0)
		var quiet := await _pictures(20)
		one.start(Soldier.Does.HELD)
		it.start(Convert.Does.KILLS)
		var since := Time.get_ticks_usec()
		it.kill = game.converts.show_kill(it, one)
		var begins := (Time.get_ticks_usec() - since) / 1000.0
		var kill := it.kill
		var sum := 0.0
		var worst := 0.0
		var many := 0
		game.converts.set_process(false)
		while is_instance_valid(kill) and not kill.is_over():
			since = Time.get_ticks_usec()
			kill.run(1.0 / 30.0)
			var took := (Time.get_ticks_usec() - since) / 1000.0
			sum += took
			worst = maxf(worst, took)
			many += 1
			if many % 5 == 0:
				await get_tree().process_frame
		game.converts.set_process(true)
		var after := await _pictures(20)
		print("      %s: begins %.1f, then %.2f a picture, at worst %.1f. All of the game: before %.1f, with the blood there %.1f" % [how, begins, sum / many, worst, quiet, after])
	check("measured", true)
	game.converts.wanted_kill = ""


func _pictures(many: int) -> float:
	var all := []
	for i in many:
		var since := Time.get_ticks_usec()
		await get_tree().process_frame
		all.append((Time.get_ticks_usec() - since) / 1000.0)
	all.sort()
	return all[many / 2]
