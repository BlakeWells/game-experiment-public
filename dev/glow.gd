extends "res://dev/alife.gd"
## Development only: glowsticks and flashlights for the hand, on the survivor and on others, and what they do to eyes and to the
## Mimic. After `--`: the folder for pictures.

const ROOM := "hall_25_south"


func _ready() -> void:
	SaveGame.file = "user://glow_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.thought.self_modulate.a = 0.0
	game.keys_work = false
	squad = game.squad
	mimic = game.mimic
	alife = game.alife
	await wait(0.4)
	game.clock.running = false
	game.clock.hour = 23.0
	for one: Node in [squad, game.flight, game.factions, mimic, alife]:
		one.set_process(false)
	RenderingServer.render_loop_enabled = false
	_clear_all()
	game.clock.hour = 23.0
	game._show(Building.place(ROOM))
	game.level.set_power(false)
	game.survivor.world_x = 560.0
	await wait(0.3)
	await _wears()
	await _lies()
	await _torches()
	await _others()
	await _rests_and_follows()
	await _on_it()
	await _violet()
	await _sun()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func picture(file: String) -> void:
	if OS.get_cmdline_user_args():
		RenderingServer.render_loop_enabled = true # nothing is drawn in between, which saves most of the time: run it with --fixed-fps 60
		for i in 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], file])
		RenderingServer.render_loop_enabled = false


func _wears() -> void:
	var own := game.inventory
	own.hands = [null, null]
	own.pockets.fill(null)
	var stick := Item.new("glow_green")
	own.pockets[0] = stick
	check("in the dark nobody sees much", game.exposure() < 0.1 and not game.is_lit_at(game.survivor.position))
	check("a dark one goes onto the clothes", own.move(own.pockets, 0, own.worn, Inventory.CLIP) and own.wearing("clip") == stick)
	await wait(0.2)
	check("and does nothing there", game.glowsticks.mine() == null and game.exposure() < 0.1)
	game.glowsticks.crack(stick)
	await wait(1.0)
	check("cracked it glows (%.2f)" % game.exposure(), game.glowsticks.mine() == stick and absf(game.exposure() - Glowstick.SHOWS) < 0.02)
	check("the Mimic still overlooks who stands still", game.exposure() <= Mimic.PLAIN_FROM)
	check("hands can work by it", game.is_lit_at(game.survivor.position))
	await picture("green")
	var until := Item.new(stick.code())
	check("written down it is the same", is_equal_approx(until.glows_until, snappedf(stick.glows_until, 0.001)) and until.title() == "Green glowstick")
	var kept: Item = SaveGame.items_from(SaveGame.items_of(own.worn), Item.SLOTS.size())[Inventory.CLIP]
	check("and kept in the save", kept.glows_until == stick.glows_until)
	own.move(own.worn, Inventory.CLIP, own.pockets, 0)
	await wait(0.2)
	check("a pocket covers it", game.exposure() < 0.1)
	own.pockets[1] = Item.new("navy_olive")
	var was := own.worn.duplicate()
	own.move(own.pockets, 0, own.worn, Inventory.CLIP)
	own.change_into(own.pockets, 1)
	check("it stays on over a uniform", own.wearing("clip") == stick and own.wearing("bag").id == "navy_olive")
	var free := own.pockets.find(null)
	check("comes off and goes on again there", own.move(own.worn, Inventory.CLIP, own.pockets, free) and own.move(own.pockets, free, own.worn, Inventory.CLIP))
	own.worn = was
	own.worn[Inventory.CLIP] = stick
	own.clothes_changed.emit()
	game.bag_screen.open()
	var belt := Item.new("tool_belt")
	own.worn[9] = belt
	own.fasten()
	await wait(0.4)
	await picture("bag")
	var frames: Array = game.bag_screen.spots().map(func(spot: Array) -> Rect2: return spot[3])
	check("no two places lie on each other", frames.all(func(one: Rect2) -> bool: return frames.filter(func(other: Rect2) -> bool: return other.intersects(one)).size() == 1))
	var words := []
	for spot: Array in game.bag_screen.spots():
		if spot[0][spot[1]] == stick:
			words = game.bag_screen._choices(spot).map(func(one: Array) -> String: return one[0])
	check("the wheel fits it (%s)" % [words], "Take off" in words and not "Crack it" in words)
	own.worn[9] = null
	own.fasten()
	game.bag_screen.close()
	stick.glows_until = game.traces.now() + Glowstick.FADES / 2.0
	await wait(0.2)
	check("in its last hours it is weaker (%.2f)" % game.exposure(), absf(game.exposure() - Glowstick.SHOWS / 2.0) < 0.03)
	stick.glows_until = game.traces.now() - 0.01
	await wait(0.2)
	check("then it is spent", own.worn[Inventory.CLIP].id == Glowstick.SPENT and game.exposure() < 0.1)
	own.worn[Inventory.CLIP] = null


func _lies() -> void:
	var stick := Item.new("glow_orange")
	game.inventory.pockets[0] = stick
	game.throwing.item = stick
	game.throwing._landing = Vector2(760.0, Stash.FLOOR)
	game.throwing._let_fly()
	var heap := func() -> bool: return get_tree().get_nodes_in_group("heaps").any(func(one: Stash) -> bool: return stick in one.items)
	await wait(1.2)
	check("a thrown one lands and glows", heap.call() and stick.glows_until > 0.0 and game.is_lit_at(Vector2(760.0, 300.0)))
	check("others see by it (%.2f)" % Senses.lamps_at(game, Building.place(ROOM), 780.0), Senses.lamps_at(game, Building.place(ROOM), 780.0) > 0.4)
	await picture("thrown")
	stick.glows_until = game.traces.now() + 0.001
	for one: Glowstick in get_tree().get_nodes_in_group("glowsticks"):
		one.until = stick.glows_until
	game.clock.advance(0.01)
	await wait(0.3)
	check("and goes dark there", not game.is_lit_at(Vector2(760.0, 300.0)))
	for one: Stash in get_tree().get_nodes_in_group("heaps"):
		one.items.fill(null)
		one.changed()


func _torches() -> void:
	var own := game.inventory
	var shoulder := Item.SLOTS.find("shoulder")
	own.worn[shoulder] = null
	own.pockets.fill(null)
	own.hands = [null, null]
	game.aim = Vector2(900.0, 230.0)
	game.survivor.facing = 1.0
	for id: String in ["penlight", "hand_torch", "heavy_torch"]:
		own.hands = [Item.new(id), null]
		game._switch_flashlight()
		await wait(0.8)
		check("%s shines from the hand" % id, game.flashlight.on and game.held_light.is_out() and game.flashlight.at.x > game.survivor.world_x + 18.0 and game.flashlight.kind == Flashlight.KINDS[id])
		check("  and shows its owner (%.2f)" % game.exposure(), is_equal_approx(game.exposure(), Flashlight.KINDS[id].shows))
		await picture(id)
		game._switch_flashlight()
	own.hands = [null, null]
	own.pockets[2] = Item.new("hand_torch")
	game._switch_flashlight()
	check("F takes it out of a pocket", game.flashlight.on and own.hands[0] != null and own.pockets[2] == null)
	var before: float = own.hands[0].charge
	for i in 60:
		game._drain_batteries(1.0)
	check("a minute costs it power (%.3f)" % (before - own.hands[0].charge), is_equal_approx(before - own.hands[0].charge, 60.0 / 1500.0))
	own.hands[1] = Item.new("p12")
	own.hands[1].rounds = 5
	own.hands[1].charge = 0.0
	game.throwing.ready_up(own.hands[1])
	await wait(0.6)
	check("beside a gun it shines on", game.held_light.is_out() and game.pistol.is_ready())
	await picture("with_gun")
	own.hands[1].charge = 0.5
	await wait(0.1)
	check("the light on the gun comes first", game.flashlight.on and game.flashlight.from_gun and not game.held_light.is_out())
	game.throwing.ready_up(null)
	await wait(0.2)
	check("the gun is put away again", not game.pistol.hands._gun.visible and game.held_light.is_out())
	own.worn[shoulder] = Item.new("flashlight")
	own.hands[0].charge = 0.0
	game.flashlight.on = false
	game._switch_flashlight()
	check("with that one dead it is the shoulder's turn", game.flashlight.on and game.flashlight.kind == Flashlight.KINDS.flashlight)
	await wait(0.2)
	check("which leaves the hands alone", not game.held_light.is_out() and not game.survivor.armed)
	game.flashlight.on = false
	own.hands = [null, null]
	own.worn[shoulder] = null


func _others() -> void:
	var place := Building.place(ROOM)
	alife.are_still = true
	var a := put("a", "test_a", ROOM, 660.0, {career = "maintenance", light = true, does = "settles"})
	var b := put("b", "test_a", ROOM, 850.0, {career = "nurse", woman = true, light = false, does = "settles"})
	a.facing = -1.0
	b.facing = -1.0
	var band := alife.band_of(a)
	band.wants = Band.Wants.LOOT
	b.memory.glow = ["glow_pink", game.traces.now() + 5.0, true]
	a.set_light(true)
	for one: Folk in [a, b]:
		one.start(Soldier.Does.STANDS)
	for i in 40:
		for one: Folk in [a, b]:
			one.show_himself(0.03)
		await get_tree().process_frame
	check("somebody holds a flashlight", a._torch != null and a._torch.visible and a._lamp.switched_on)
	check("and somebody wears a glowstick", game.glowsticks._theirs.has(b.get_instance_id()) and game.glowsticks._theirs[b.get_instance_id()].strength() > 0.9)
	check("which others see (%.2f)" % game.glowsticks.at(place, 850.0), absf(game.glowsticks.at(place, 850.0) - Glowstick.SHOWS) < 0.02 and game.glowsticks.at(place, 1100.0) == 0.0)
	await picture("others")
	game.glowsticks.mind(b, false)
	await wait(1.2)
	check("who hides puts it away", game.glowsticks.at(place, 850.0) == 0.0 and game.glowsticks._theirs[b.get_instance_id()].strength() == 0.0)
	alife.lose(b, null)
	await wait(0.3)
	check("it burns on beside the dead", get_tree().get_nodes_in_group("heaps").any(func(one: Stash) -> bool: return one.items.any(func(item: Item) -> bool: return item != null and item.id == "glow_pink" and item.glows_until > 0.0)))
	alife.lose(a, null)
	for i in 5:
		a.show_himself(0.5) # as the game does with everybody
	check("and the flashlight is with whoever had it", game.carrion.called("folk:a").body.items.any(func(item: Item) -> bool: return item != null and Flashlight.is_held(item.id)))
	for one: Stash in get_tree().get_nodes_in_group("heaps"):
		one.items.fill(null)
		one.changed()
	var packs := {}
	for i in 300:
		var dice := RandomNumberGenerator.new()
		dice.seed = i
		var about := Civilians._entry({name = "Somebody %d" % i, room = "", work = "", career = "", home = "", body = ""}, dice)
		packs[about.light] = packs.get(about.light, []) + [about.pack.any(func(id: String) -> bool: return Glowstick.COLORS.has(id))]
	check("some of those without a flashlight own a glowstick (%d of %d)" % [packs[false].count(true), packs[false].size()], packs[false].count(true) > packs[false].size() / 3 and not true in packs[true])


## Whoever sits down with a light on has a whole body, and whoever comes along keeps the light on.
func _rests_and_follows() -> void:
	var place := Building.place(ROOM)
	var a := put("c", "test_c", ROOM, 700.0, {career = "", wears = {top = "shirt", jacket = "suit", trousers = "slacks", shoes = "dress"}, light = true, does = "settles", careful = 0.9})
	var b := put("d", "test_d", ROOM, 860.0, {career = "nurse", woman = true, light = false, does = "settles", careful = 0.9})
	b.pack.append("glow_pink")
	var look := func() -> void:
		for i in 40:
			for one: Folk in [a, b]:
				one.show_himself(0.03)
			await get_tree().process_frame
	for one: Folk in [a, b]:
		one.facing = -1.0
		one.start(Soldier.Does.STANDS)
	a.set_light(true)
	await look.call()
	check("a man in a suit holds his light", a._torch.visible and a._torch._near[0].visible)
	await picture("suit")
	var band := alife.band_of(a)
	band.wants = Band.Wants.REST
	a._for = 60.0
	await look.call()
	var sits: bool = a._wait_look != null and a._wait_look.visible and not a._wait_look._kind in WaitLook.ON_FEET
	check("sitting he has his own arms, and the light lies there", sits and a._torch.visible and not a._torch._near[0].visible and not a._torch._far[0].visible)
	await picture("sits")
	for one: Folk in [a, b]:
		alife.band_of(one).wants = Band.Wants.REST
		alife.band_of(one)._light(one)
	check("at rest careful people have none on", not a.gun_light_on and not b.memory.get("glow", [0, 0, false])[2])
	for one: Folk in [a, b]:
		alife.partners.add(one)
		one.mind.senses.notice("player", place, game.survivor.world_x)
		alife.partners.live(one, 0.05)
		alife.band_of(one)._light(one)
	check("behind me he keeps his light on", a.gun_light_on)
	check("and she her glowstick", b.memory.get("glow", [0, 0, false])[2])
	await look.call()
	await picture("follow")
	alife.band_of(a).wants = Band.Wants.HIDE
	alife.band_of(a)._light(a)
	check("not while they hide", not a.gun_light_on)
	for one: Folk in [a, b]:
		alife.partners.drop(one)
		one.does = Soldier.Does.DEAD
		one.show_himself(1.0)
		alife.remove(one)
	await wait(0.2)


func _on_it() -> void:
	var own := game.inventory
	it_at(ROOM, 592.0)
	mimic.facing = -1.0
	check("no light on it", mimic.light_on_it() == 0.0)
	own.worn[Inventory.CLIP] = Item.new("glow_blue")
	own.worn[Inventory.CLIP].glows_until = game.traces.now() + 8.0
	await wait(0.2)
	check("a glowstick beside it weakens it a little (%.2f)" % mimic.light_on_it(), absf(mimic.light_on_it() - Glowsticks.ON_IT) < 0.05 and not mimic._is_in_beam())
	mimic.x = 760.0
	check("and not from far away", mimic.light_on_it() == 0.0)
	game.survivor.facing = 1.0
	for one: Array in [["penlight", false, 0.0], ["hand_torch", true, 1.0], ["heavy_torch", true, 1.0]]:
		own.hands = [Item.new(one[0]), null]
		game.flashlight.on = false
		game._switch_flashlight()
		await wait(0.1)
		check("%s reaches it 200 away: %s" % [one[0], one[1]], mimic._is_in_beam() == one[1])
	var strong := mimic.would_be_dazzled()
	game.flashlight.be("hand_torch")
	var usual := mimic.would_be_dazzled()
	game.flashlight.be("penlight")
	check("it is blinded for as long as the light is strong (%.2f %.2f %.2f)" % [strong, usual, mimic.would_be_dazzled()], strong > usual and usual > mimic.would_be_dazzled())
	mimic.state = Mimic.State.LISTEN
	mimic.roused = 0.0
	mimic.calm = 0.0
	mimic.facing = 1.0
	game.glowsticks.comes_on(Building.place(ROOM), 600.0)
	check("it turns to one that comes on", mimic.heard_x == 600.0 and mimic.roused > 0.0)


## The violet one: like the sun from close by, and it flinches. The survivor understands it by watching.
func _violet() -> void:
	var own := game.inventory
	own.hands = [null, null]
	game.flashlight.on = false
	game.survivor.world_x = 560.0
	it_at(ROOM, 600.0)
	mimic.facing = -1.0
	mimic.pain = 0.0
	mimic.learned.clear()
	own.worn[Inventory.CLIP] = Item.new(Glowstick.UV)
	game.glowsticks.crack(own.worn[Inventory.CLIP])
	check("a violet one lasts %.1f h" % Glowstick.UV_LASTS, absf(own.worn[Inventory.CLIP].glows_until - game.traces.now() - Glowstick.UV_LASTS) < 0.01)
	await wait(1.2)
	check("beside it that is more than a beam (%.2f)" % mimic.light_on_it(), mimic.light_on_it() > 1.3)
	await _smokes()
	await picture("violet")
	var bears := mimic.bears_now().y
	var past := 0.0
	while past < 8.0 and mimic.state != Mimic.State.HURT:
		mimic._suffer(0.05)
		past += 0.05
	check("it flinches after %.1f s, moves at %.2f and bears %d" % [past, mimic._slowed, bears], mimic.state == Mimic.State.HURT and mimic._slowed < 0.5)
	await _never_used_to_it()
	mimic.x = 720.0
	check("from further away it does nothing", mimic.light_on_it() == 0.0)
	mimic.x = 600.0
	game.findings.from_save({})
	game.findings._study(mimic, LightLore.TAKES, "saw")
	game.findings._study(mimic, LightLore.TAKES, "saw")
	check("once proves nothing", not game.findings.knows_that("light") and game.findings.sure.get("light", 0.0) > 0.0)
	var times := 1
	while times < 12 and not game.findings.knows_that("uv"):
		game.clock.day += 1
		game.findings._study(mimic, LightLore.TAKES, "saw")
		times += 1
	check("whoever watches it %d times understands: first light, then UV" % times, times == 6 and game.findings.knows_that("light") and not game.findings.knows_that("sun"))
	check("  and has it on the phone", FindingsPage.all(game).any(func(row: Array) -> bool: return "UV" in str(row)))
	var kept := game.findings.to_save()
	game.findings.from_save({})
	game.findings.from_save(kept)
	check("  and in the save", game.findings.knows_that("uv"))
	own.worn[Inventory.CLIP] = Item.new("glow_green")
	own.worn[Inventory.CLIP].glows_until = game.traces.now() + 8.0
	await wait(0.2)
	check("a green one is still weak", mimic.light_on_it() < 0.2 and not game.glowsticks.burns_it(mimic.place, mimic.x))
	own.worn[Inventory.CLIP] = null
	var least := 99
	var most := 0
	for number in range(1, 30):
		Flats.seed_now = number
		var laid := Loot.everything().filter(func(one: Array) -> bool: return one[2] == Glowstick.UV)
		var there := laid.all(func(one: Array) -> bool: return (load(Building.place(Flats.file_of(one[0]))) as PackedScene).instantiate().has_node(one[1]))
		if not there:
			check("each lies in something that is there %s" % [laid], false)
		least = mini(least, laid.size())
		most = maxi(most, laid.size())
	check("%d to %d of them in a game" % [least, most], least >= 1 and most <= 3)


## The designer's rule: it can get used to flashbangs and flashlights, never to violet light. The same Mimic, new and after it has
## learned everything, can do everything and dares everything, with and without a beam on it as well.
func _never_used_to_it() -> void:
	var was := [mimic.learned.duplicate(), mimic.abilities.duplicate(), mimic.mood.now]
	mimic.facing = 1.0 # a beam in its face would stop it by itself
	for far: float in [40.0, 80.0, 90.0, 110.0]:
		mimic.x = game.survivor.world_x + far
		game.flashlight.on = false
		mimic.learned.clear()
		mimic.abilities.clear()
		mimic.mood.now = Vector2.ZERO
		var new := _in_it()
		for habit: String in ["flashlight", "glowstick", "violet lamps", "light", "sun"]:
			mimic.learned[habit] = 50.0
		for ability: String in Mimic.ABILITIES:
			mimic.abilities[ability] = 1.0
		mimic.mood.now = Vector2(1, 1)
		for beam: bool in [false, true]:
			game.flashlight.on = beam
			var old := _in_it()
			check("%d px: it moves at %.2f and hurts by %.2f, as on the first day%s" % [far, old[0], old[1], ", with a beam too" if beam else ""], old[0] <= new[0] + 0.001 and old[1] >= new[1] - 0.001 and new[1] > 0.0)
	game.flashlight.be("hand_torch")
	game.glowsticks._worn.clear()
	var plain := _in_it()
	check("a beam alone it is used to (%.2f, %.2f)" % plain, plain[0] > 0.8)
	game.flashlight.on = false
	await wait(0.1)
	mimic.learned = was[0]
	mimic.abilities = was[1]
	mimic.mood.now = was[2]
	mimic.facing = -1.0


## What two seconds do to it: how fast it still is, and the pain.
func _in_it() -> Array:
	mimic.state = Mimic.State.GO
	mimic.pain = 0.0
	mimic._slowed = 1.0
	for i in 40:
		mimic._suffer(0.05)
	return [mimic._slowed, mimic.pain]


## Sunlight weighs more than a beam, blinds keep it out, and nights have none.
func _sun() -> void:
	var home := Building.place("office_apartment")
	var level := game.place_called(home)
	var blinds := level.get_node("Blinds") as WindowBlinds
	var window := level.get_node("Window") as WindowLight
	var at := window.position.x + window.panes[0].x + 20.0
	mimic.settle()
	mimic.place = home
	mimic.x = at
	game.clock.hour = 12.0
	blinds.raised = true
	check("sun on it, in a place nobody looks at (%.2f)" % mimic.light_on_it(), absf(mimic.light_on_it() - Mimic.SUN) < 0.01)
	var sunny := mimic.bears_now().y
	blinds.raised = false
	check("blinds keep most of it out (%.2f)" % mimic.light_on_it(), mimic.light_on_it() < 0.3)
	var full := mimic.bears_now().y
	check("in the sun it bears %d of %d, in a beam %d" % [sunny, full, full * Mimic.BEARS_IN_LIGHT], sunny < full * Mimic.BEARS_IN_LIGHT)
	blinds.raised = true
	game.clock.hour = 23.0
	check("no sun at night", mimic.light_on_it() == 0.0)
	game.place_called(Squad.ROOF)
	mimic.place = Squad.ROOF
	mimic.x = 600.0
	check("none on the roof either", mimic.sun_on_it() == 0.0)
	game.clock.hour = 12.0
	check("and by day all of it", mimic.sun_on_it() == Mimic.SUN)
	game._show(home)
	game.survivor.world_x = at - 90.0
	mimic.place = home
	mimic.x = at + 40.0
	mimic.facing = -1.0
	await wait(1.0)
	check("the same on the screen (%.2f)" % mimic.light_on_it(), mimic.light_on_it() > 1.3)
	await _smokes()
	await picture("sun")


func _smokes() -> void:
	for i in 60:
		mimic._show()
		mimic._smoke()
		await get_tree().process_frame
