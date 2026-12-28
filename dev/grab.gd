extends "res://dev/hunted.gd"
## Development only: whom the Mimic lifts by the throat, what becomes of them, and the ways out of it.
## Give a folder for pictures.

const X := 640.0
## Alife lets no more time than this pass for people in one picture, so a slow computer must not count more either.
const LONGEST := 0.1
var alife: Alife


func _ready() -> void:
	await begin()
	if "armour" in OS.get_cmdline_user_args():
		await _armour()
		print("WRONG in total: ", bad)
		get_tree().quit()
		return
	await _kills()
	await _others()
	await _lying()
	await _driven_off()
	await _survivor()
	await _armour()
	print("WRONG in total: ", bad)
	get_tree().quit()


func begin() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	alife = game.alife
	game.mimic.hunger.level = 0.5
	get_window().unfocusable = true
	game.keys_work = false
	game.help.visible = false
	seed(4)
	await wait(0.5)
	for one: Folk in alife.people.duplicate():
		alife.remove(one)
		alife.people.erase(one)
		one.queue_free()
	game.travel(Mimic.HALLWAY, "OutsideMyDoor")
	await wait(1.0)
	game.level.set_power(true)
	game.flashlight.on = true


## Somebody without a life of their own, so that they stay there.
func somebody(called: String, x: float, more := {}) -> Folk:
	var one := alife.add({id = called, name = called, faction = "survivors"}.merged(more, true))
	alife._comes(one)
	one.enter(Mimic.HALLWAY, x)
	return one


## Weak enough that nobody of the kind gets away.
func meets(one: Folk, from := 70.0) -> void:
	one.needs.levels.health = 0.45
	set_up(one.x - 175.0, one.x + from, -1.0)
	game.survivor.facing = 1.0
	one.facing = 1.0
	game.mimic._angry_at_men = 60.0
	game.mimic._glare_rests = 60.0
	game.mimic.senses.be_told(one.id_of(), one.place, one.x, 1.0)


func until(what: Callable, seconds: float) -> bool:
	while seconds > 0.0:
		if what.call():
			return true
		await get_tree().process_frame
		seconds -= minf(get_process_delta_time(), LONGEST)
	return false


func _kills() -> void:
	var m := game.mimic
	var one := somebody("grab_man", X, {wears = {top = "hoodie", trousers = "jeans", shoes = "sneakers"}})
	meets(one, 30.0)
	await wait(0.4)
	check("it takes somebody without armor by the throat", m.grab.has(one) or alife.seize(one) and m.grab.has(one)) # it may have run into them before
	var seen := {}
	var highest := 0.0
	var since := 0.0
	while one.does != Soldier.Does.DEAD and since < 6.0:
		if not seen.has(m.grab.part):
			seen[m.grab.part] = since
			await get_tree().process_frame
			await picture("grab_%s" % Grab.Part.keys()[m.grab.part].to_lower())
		highest = maxf(highest, m.grab._at.y - Grab.GRIPS[5].y)
		await get_tree().process_frame
		since += minf(get_process_delta_time(), LONGEST)
	check("lifts them off the ground (%d pixels), breaks their neck and lets them fall (%s)" % [highest, seen.keys().map(func(it: int) -> String: return Grab.Part.keys()[it])], highest > 55.0 and (seen.size() >= 8 or Tumble.is_on() and seen.has(Grab.Part.FALLS)))
	check("they are dead %.1f seconds later" % since, one.does == Soldier.Does.DEAD and since < 4.5)
	var body := game.carrion.called("folk:grab_man")
	check("their body lies there, and nothing of the grab is left", body != null and not m.grab.is_on() and not m.grab._body.visible)
	await wait(0.2)
	await picture("grab_lies")


func _others() -> void:
	var one := somebody("grab_vest", X, {vest = true})
	meets(one, 30.0)
	await wait(0.2)
	check("somebody in a vest is held, not lifted", alife.seize(one) and not game.mimic.grab.is_on())
	alife.remove(one)
	alife.people.erase(one)
	one.queue_free()
	var free := 0
	var doubles := {}
	for i in 100: # out of sight there is nothing to show, and the odds are the same
		one = somebody("grab_%d" % i, 300.0)
		one.place = "res://scenes/hall_24_south.tscn"
		game.mimic.place = one.place
		game.mimic.x = 310.0
		game.mimic.state = Mimic.State.PURSUE
		alife.seize(one)
		doubles[game.mimic.grab.is_on()] = true
		one._for = 99.0
		alife._mind_grip()
		free += int(one.does != Soldier.Does.DEAD)
		alife.remove(one)
		alife.people.erase(one)
		one.queue_free()
	check("unseen it happens too, and few get away (%d of 100)" % free, free > 2 and free < 25 and doubles.keys() == [false])


func _lying() -> void:
	var m := game.mimic
	for how: Soldier.Does in [Soldier.Does.SLEEPS, Soldier.Does.DOWN]:
		var called: String = Soldier.Does.keys()[how].to_lower()
		var one := somebody("grab_" + called, X)
		meets(one, 20.0)
		game.survivor.place(X - 140.0)
		one.facing = -1.0 if how == Soldier.Does.DOWN else 1.0
		one.start(how)
		one.comes_to = 60.0
		if how == Soldier.Does.DOWN:
			alife.finish(one)
		else:
			alife.seize(one)
		await get_tree().process_frame
		await get_tree().process_frame
		check("%s: it pulls them up" % called, m.grab.has(one) and m.grab._body.visible)
		check("%s: up from where they lie" % called, await until(func() -> bool: return m.grab.part == Grab.Part.RISES, 1.0))
		await wait(0.15)
		await picture("grab_%s_rises" % called)
		check("%s: and lifts them" % called, await until(func() -> bool: return m.grab.part == Grab.Part.HOLDS, 1.5))
		check("%s: they die like the others" % called, await until(func() -> bool: return one.does == Soldier.Does.DEAD, 5.0) and not m.grab.is_on())


func _driven_off() -> void:
	var m := game.mimic
	var one := somebody("grab_lucky", X)
	meets(one, 30.0)
	await wait(0.2)
	alife.seize(one)
	await wait(0.9)
	m.state = Mimic.State.FLEE
	await wait(0.15)
	check("driven off, it drops them", m.grab.part == Grab.Part.FALLS)
	await wait(1.0)
	check("and they live", one.is_awake() and not m.grab.is_on() and one.visible and alife._held == null)
	alife.remove(one)
	alife.people.erase(one)
	one.queue_free()


func _survivor() -> void:
	var m := game.mimic
	var s := game.survivor
	game.inventory.pockets[1] = Item.new("bottle")
	set_up(X, X + 40.0, -1.0)
	m._grab()
	await wait(1.1)
	check("the survivor is lifted too", game.is_seized() and m.grab.has(s) and s.self_modulate.a == 0.0)
	await picture("grab_survivor")
	await press(KEY_E)
	await wait(0.1)
	check("a bottle gets them out of it, and they drop", not game.is_seized() and m.grab.part == Grab.Part.FALLS)
	await wait(0.8)
	check("onto their feet", s.is_free() and s.self_modulate.a == 1.0 and not m.grab.is_on())
	for i in game.inventory.pockets.size():
		game.inventory.pockets[i] = null
	game.inventory.hands.fill(null)
	set_up(X, X + 40.0, -1.0)
	m._grab()
	await until(func() -> bool: return game._dying, 5.0)
	check("else it breaks their neck, and it gets dark", game._dying and m.grab.is_deadly())
	await until(func() -> bool: return not game._dying and not game._travelling, 8.0)
	check("afterwards they are at home, whole", game.level.scene_file_path == Mimic.APARTMENT and s.is_free() and s.self_modulate.a == 1.0 and not m.grab.is_on() and m.state == Mimic.State.AWAY)


func _armour() -> void:
	var m := game.mimic
	var s := game.survivor
	game.travel(Mimic.HALLWAY, "OutsideMyDoor")
	await wait(1.0)
	var at := Item.SLOTS.find("jacket")
	game.inventory.pockets[1] = Item.new("bottle")
	for id: String in ["body_armor", "police_vest", "navy_grey"]:
		game.inventory.worn.fill(null)
		var vest := Item.new(id)
		game.inventory.worn[Item.SLOTS.find(vest.slot())] = vest
		s.wear(game.inventory)
		set_up(X, X + 40.0, -1.0)
		m._grab()
		await wait(0.4)
		check("in %s the survivor is held, not lifted, and needs no bottle for it" % id, game.is_seized() and not m.grab.is_on() and game._escape().is_empty())
		await picture("grab_%s" % id)
		var health: float = game.needs.levels.health
		check("the plates give, and the survivor is free", await until(func() -> bool: return not game.is_seized(), 2.0) and s.is_free() and vest.is_broken)
		check("unhurt, with everything still in the pockets", is_equal_approx(game.needs.levels.health, health) and game.inventory.has("bottle"))
		var since := 0.0
		s.place(X - 160.0)
		while m.state == Mimic.State.HURT and since < 6.0:
			await get_tree().process_frame
			since += get_process_delta_time()
		check("it needs %.1f seconds before it comes again" % since, since > 2.0)
		m.settle()
		check("broken, it stops neither blows nor bullets, and says so", vest.lets_through() == 1.0 and vest.bullet_share("torso") == 1.0 and "\n".join(vest.details()).contains("broken") and Item.new(vest.code()).is_broken)
		await picture("torn_%s" % id)
	game.inventory.worn.fill(null)
	game.inventory.worn[at] = Item.new("police_vest:broken")
	s.wear(game.inventory)
	set_up(X, X + 40.0, -1.0)
	m._grab()
	await wait(0.9)
	check("the next time it lifts them as if there was no vest", m.grab.has(s))
	await picture("grab_torn")
	await press(KEY_E)
	await wait(1.0)
	m.settle()
	game.inventory.worn[at] = Item.new("police_vest")
	set_up(X, X + 40.0, -1.0)
	m._grab()
	await wait(0.4)
	check("a new vest holds once again", game.is_seized() and not m.grab.is_on())
	await until(func() -> bool: return not game.is_seized(), 2.0)
	m.settle()
