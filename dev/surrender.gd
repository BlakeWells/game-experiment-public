extends "res://dev/grab.gd"
## Development only: people, a convert and the survivor give up, are handcuffed, get up and walk off. Give a folder for
## pictures, and parts of it by name. With "film" as the second word it only plays it, for --write-movie <file.avi> --fixed-fps 30.

const WEARS := {wears = {top = "hoodie", trousers = "jeans", shoes = "sneakers"}}
const HER := {woman = true, wears = {top = "shirt", trousers = "slacks", shoes = "boots"}}
const COP := {does = "settles", wears = {top = "swat"}}
const P := Surrender.Pose
var _driven := []


func _ready() -> void:
	await begin()
	game.mimic.set_process(false)
	game.mimic.state = Mimic.State.AWAY
	game.mimic.gone_until = INF
	game.clock.running = false
	game.survivor.place(X - 170.0)
	game.survivor.facing = 1.0
	for at: float in [X - 130.0, X, X + 130.0]:
		var lamp := PixelLight.new()
		lamp.kind = PixelLight.Kind.GLOW
		lamp.reach = 190.0
		lamp.energy = 0.16
		lamp.needs_power = false
		lamp.can_falter = false
		lamp.position = Vector2(at, 250.0)
		game.level.add_child(lamp)
	if "film" in OS.get_cmdline_user_args():
		await _film()
	else:
		var parts := {people = _people, officer = _officer, shot = _shot, unseen = _unseen, stairs = _stairs, convert = _convert, me = _me}
		var asked := Array(OS.get_cmdline_user_args()).filter(func(what: String) -> bool: return parts.has(what))
		RenderingServer.render_loop_enabled = false
		for part: String in asked if asked else parts.keys():
			await parts[part].call()
		print("WRONG in total: ", bad)
	get_tree().quit()


## So that nobody has plans of their own.
func drive(whom: Array) -> void:
	alife.set_process(false)
	_driven = whom


func _process(delta: float) -> void:
	for one: Folk in _driven:
		if one.does == Soldier.Does.STANDS:
			one._for = 0.0 # else they sit down in the middle of it
		one.live(delta)
		one.show_himself(delta)


func clear() -> void:
	drive([])
	alife.set_process(true)
	for one: Folk in alife.people.duplicate():
		alife.remove(one)
		alife.people.erase(one)
		one.queue_free()


## Nothing is drawn but the pictures that are kept, which is much faster. It needs --fixed-fps 60.
func picture(file: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await RenderingServer.frame_post_draw
	await super(file)
	RenderingServer.render_loop_enabled = false


func there(yields: Surrender, seconds := 5.0) -> bool:
	await get_tree().process_frame
	return await until(yields.is_there, seconds)


func _people() -> void:
	for each: Array in [["man", WEARS], ["woman", HER], ["old", {career = "office", body = "old"}]]:
		clear()
		var one := somebody("gives_up_" + each[0], X, each[1])
		one.facing = 1.0
		await wait(0.2)
		check("nothing is drawn before", not one.yields.visible and one._body.frame != Surrender.NOTHING)
		one.yields.go(P.HANDS_UP)
		check(each[0] + ": hands up", await there(one.yields) and one.yields.visible and not one.yields.is_down() and one._body.frame != Surrender.NOTHING)
		await picture(each[0] + "_1_up")
		one.yields.go(P.KNEELS)
		check(each[0] + ": on the knees", await there(one.yields) and one.yields.is_down() and not one.yields.is_lying())
		await picture(each[0] + "_2_kneels")
		one.yields.go(P.LIES)
		check(each[0] + ": flat on the floor, and only drawn once", await there(one.yields) and one.yields.is_lying() and one._body.frame == Surrender.NOTHING)
		await picture(each[0] + "_3_lies")
		var from := one.x
		one.go(X + 100.0, Folk.WALKS, 0.1)
		check("nobody walks lying down", one.x == from)
		one.yields.cuff()
		check(each[0] + ": in handcuffs", await there(one.yields) and one.yields._cuffs[0].visible)
		await picture(each[0] + "_4_cuffed")
		var kept: Dictionary = one.to_save().duplicate(true)
		one.facing = -1.0
		await get_tree().process_frame
		check("nobody turns round on the floor", one.facing == 1.0 or one.yields.scale.x == 1.0)
		one.yields.uncuff()
		one.yields.set_at_once(P.STANDS)
		one.from_save(kept)
		check("both are saved", one.yields.cuffed and one.yields.is_lying())
		one.yields.go(P.STANDS)
		check(each[0] + ": gets up with them", await there(one.yields, 8.0) and not one.yields.is_down() and one.yields.visible)
		var walks := func() -> bool: return one.go(X + 60.0, Folk.WALKS, get_process_delta_time())
		await until(walks, 0.5)
		await picture(each[0] + "_5_walks_cuffed")
		check("and walks", one.x > from + 8.0)
		one.yields.uncuff()
		one.start(Soldier.Does.STANDS)
		check(each[0] + ": and is as before", await there(one.yields) and await until(func() -> bool: return not one.yields.visible, 2.0) and one._body.frame != Surrender.NOTHING)


func _officer() -> void:
	clear()
	var cop := somebody("cop", X - 34.0, COP) as Civilian
	var one := somebody("held", X, WEARS)
	cop.facing = 1.0
	one.facing = 1.0
	drive([cop, one])
	one.yields.go(P.LIES)
	cop.pose = "cuffs"
	cop.start(Soldier.Does.WORKS)
	check("an officer bends down over them", await until(func() -> bool: return cop.yields.pose == P.HANDLES and cop.yields.is_there(), 3.0))
	await there(one.yields)
	await picture("officer_cuffs")
	cop.pose = ""
	cop.start(Soldier.Does.STANDS)
	check("and stands up again", await there(cop.yields) and await until(func() -> bool: return not cop.yields.visible, 3.0))


func _shot() -> void:
	clear()
	var one := somebody("shot_lying", X, WEARS)
	one.facing = 1.0
	one.yields.go(P.LIES)
	await there(one.yields)
	one.yields.cuff()
	await there(one.yields)
	one.be_shot(X - 60.0, 9.0, game.survivor)
	await wait(3.2)
	var body := game.carrion.called("folk:shot_lying")
	var pose: String = ShotLook.read(body.look).pose if body else ""
	print("      %s, %.1f" % [pose, body.x - X])
	check("shot on the floor they stay where they lie, face down", body != null and body.picture.visible and Ragdoll.is_name(pose) and Ragdoll.shape_of(pose)[Ragdoll.TRUNK] > 1.0 and absf(body.x - X) < 30.0)
	await picture("shot_lying")
	one = somebody("hurt_lying", X + 150.0, WEARS)
	one.yields.go(P.LIES)
	await there(one.yields)
	Blood.stain(one.stains, 1)
	one.bring_down(20.0)
	await wait(1.0)
	check("wounded there they lie there wounded", one.does == Soldier.Does.DOWN and not one.yields.visible and not one.yields.is_down())


func _unseen() -> void:
	clear()
	var one := somebody("unseen", X, WEARS)
	one.enter(Building.place("hall_24_north"), 500.0)
	one.yields.go(P.LIES)
	one.yields.cuff()
	one.live(0.01)
	check("where nobody looks they lie there at once", one.yields.is_there() and one.yields.is_lying())
	one.enter(Mimic.HALLWAY, X)
	await wait(0.1)
	check("and still do in another place", one.yields.is_lying() and one.yields.cuffed and one.yields.visible)


## Whoever is led away in handcuffs gets through doors and down the stairs like anybody.
func _stairs() -> void:
	clear()
	var one := somebody("led_away", X, WEARS)
	alife.set_process(false)
	one.enter(Building.place("hall_25_west"), 800.0) # past the live wire
	one.yields.cuff()
	var to := Building.place("hall_24_north")
	var places := {}
	var gone := 0.0
	while gone < 90.0: # by the clock: a frame can be as short as it likes
		gone += get_process_delta_time()
		places[one.place] = true
		if alife.band_of(one).travel(one, to, 400.0, Person.WALKS, get_process_delta_time()):
			break
		one.live(get_process_delta_time())
		await get_tree().process_frame
	check("in handcuffs they get through doors and down the stairs: %s, %.0f, %s" % [places.keys().map(func(path: String) -> String: return path.get_file().get_basename()), one.x, Soldier.Does.keys()[one.does]], one.place == to and one.yields.cuffed)
	one.yields.go(P.LIES)
	var x := one.x
	var was_in := one.place
	alife.band_of(one).travel(one, Mimic.HALLWAY, X, Person.WALKS, 0.1)
	check("lying down they go nowhere", one.x == x and one.place == was_in)


func _convert() -> void:
	clear()
	game.converts.set_process(false)
	var one := game.converts._add("office")
	one.enter(Mimic.HALLWAY, X)
	one.facing = 1.0
	one._dress()
	one.does = Convert.Does.STAYS
	one.yields.go(P.LIES)
	one.yields.cuff()
	var waited := 0.0
	while waited < 7.0:
		waited += get_process_delta_time()
		one.yields.live(get_process_delta_time())
		one.show_themselves()
		if one.yields.is_there():
			break
		await get_tree().process_frame
	check("a convert lies there in handcuffs like anybody", one.yields.is_there() and one.yields.is_drawn_down())
	await picture("convert_cuffed")
	one.start(Convert.Does.HUNTS)
	one.show_themselves()
	check("its face opens: the cuffs burst", not one.yields.cuffed and not one.yields.is_down() and not one.yields.visible and one._body.frame != Surrender.NOTHING and one._face.visible)
	one.queue_free()
	game.converts.all.clear()
	game.converts.set_process(true)


func _me() -> void:
	clear()
	var me := game.survivor
	var cuffs := game.squad.escort.cuffs
	me.place(X)
	me.facing = 1.0
	me.crouching = true
	await wait(0.4)
	me.crouching = false
	me.yields.go(P.HANDS_UP)
	check("me: hands up", await there(me.yields) and me.yields.visible and me.is_bound())
	await wait(0.2)
	await picture("me_1_up")
	me.yields.go(P.KNEELS)
	check("me: on the knees", await there(me.yields) and me.frame == Surrender.NOTHING and not me.is_free())
	await picture("me_2_kneels")
	me.yields.go(P.LIES)
	await there(me.yields)
	me.direction = 1.0
	await wait(0.3)
	check("me: on the floor, and not going anywhere", me.yields.is_lying() and absf(me.world_x - X) < 1.0)
	await picture("me_3_lies")
	me.yields.cuff()
	check("me: in handcuffs", await there(me.yields) and cuffs.is_on and cuffs.behind and not me.bound)
	await picture("me_4_cuffed")
	check("no way out of them down there", not cuffs.is_known())
	me.yields.go(P.STANDS)
	check("me: up again", await there(me.yields, 8.0) and me.is_free() and me.frame != Surrender.NOTHING)
	check("now they can be worked open", cuffs.is_known())
	var kept: Dictionary = JSON.parse_string(JSON.stringify(game.squad.escort.to_save()))
	cuffs.take_off(false)
	check("taken off", not me.yields.cuffed)
	game.squad.escort.from_save(kept)
	await wait(0.2)
	check("saved with them", cuffs.is_on and cuffs.behind and me.yields.cuffed)
	for i in 40:
		me.direction = 1.0
		await get_tree().process_frame
	check("me: walks with them", me.world_x > X + 2.0 and me.yields.visible)
	await picture("me_5_walks_cuffed")
	me.yields.uncuff()
	await wait(1.0)
	check("me: free", not cuffs.is_on and not me.is_bound() and not me.yields.visible)
	me.yields.go(P.LIES)
	await there(me.yields)
	me.be_struck(X + 100.0)
	me.collapse(X + 100.0)
	await wait(0.2)
	check("shot on the floor: the usual fall", not me.yields.is_down() and me.frame != Surrender.NOTHING)
	me.let_go()


func _film() -> void:
	game.flashlight.on = false
	game.survivor.place(X + 60.0)
	game.survivor.facing = -1.0
	var cop := somebody("cop", X - 120.0, COP) as Civilian
	var one := somebody("held", X, WEARS)
	cop.facing = 1.0
	one.facing = 1.0
	var her := somebody("her", X + 150.0, HER)
	her.facing = -1.0
	drive([cop, one, her])
	var me := game.survivor.yields
	await wait(0.8)
	one.yields.go(P.HANDS_UP)
	await wait(0.25)
	her.yields.go(P.HANDS_UP)
	me.go(P.HANDS_UP)
	await wait(1.2)
	one.yields.go(P.KNEELS)
	await wait(0.5)
	me.go(P.KNEELS)
	her.yields.go(P.KNEELS)
	await wait(1.6)
	one.yields.go(P.LIES)
	await wait(1.6)
	await until(func() -> bool: return cop.go(X - 36.0, Folk.WALKS, get_process_delta_time()), 4.0)
	cop.pose = "cuffs"
	cop.start(Soldier.Does.WORKS)
	await wait(1.0)
	one.yields.cuff()
	await wait(1.4)
	cop.pose = ""
	cop.start(Soldier.Does.STANDS)
	me.go(P.LIES)
	await wait(0.8)
	one.yields.go(P.STANDS)
	await wait(1.6)
	me.cuff()
	await wait(3.2)
	await until(func() -> bool: return one.go(X - 80.0, Folk.WALKS, get_process_delta_time()), 3.0)
	one.start(Soldier.Does.STANDS)
	me.go(P.STANDS)
	her.yields.go(P.STANDS)
	await wait(4.5)
	for i in 50:
		game.survivor.direction = -1.0
		await get_tree().process_frame
	await wait(0.6)
