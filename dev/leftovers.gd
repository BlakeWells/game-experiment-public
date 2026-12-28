extends "res://dev/flats.gd"
## Development only: The designer's older requests that had been missed. After `--` a part, "body", "homes", "feeds", "climb", "refused", "fed" or "cry", or a folder
## for pictures. Without anything: all parts.


func _ready() -> void:
	var only := OS.get_cmdline_user_args()
	SaveGame.file = "user://leftovers_test_%d.save" % OS.get_process_id()
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	seed(5)
	await wait(0.4)
	game.mimic.set_process(false)
	var pictures := only and only[0].begins_with("/")
	for part: String in ["body", "homes", "feeds", "cry", "fed", "climb", "refused"]:
		if (pictures or only.is_empty() or part in only) and has_method("_" + part):
			await call("_" + part)
	print("WRONG in total: ", bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


func _slot(id: String) -> int:
	return Item.SLOTS.find(id)


func _body() -> void:
	var bag := game.inventory
	bag.worn[_slot("bag")] = Item.new("duffel")
	Stats.levels["strength"] = 0
	check("the duffel bag holds eight (%d)" % bag.in_bag().size(), bag.in_bag().size() >= 8)
	bag.pockets.fill(null)
	bag.hands.fill(null)
	check("a crowbar goes into no pocket", not bag.fits(Item.new("crowbar"), bag.pockets, 0))
	bag.hands[0] = Item.new("tool_belt")
	check("the belt goes on", bag.move(bag.hands, 0, bag.worn, _slot("belt")) and bag.pockets.size() == Inventory.LOOPS + 2)
	bag.hands[0] = Item.new("crowbar")
	check("the crowbar hangs from it", bag.take(bag.hands, 0) and bag.pockets[Inventory.LOOPS] != null and bag.at_hand("crowbar"))
	check("the belt cannot hang from itself", not bag.move(bag.worn, _slot("belt"), bag.pockets, Inventory.LOOPS + 1))
	game.throwing.choose_pocket(4)
	check("and comes with the key 5", game.throwing.item != null and game.throwing.item.id == "crowbar")
	game.throwing.ready_up(null)
	var kept := SaveGame.items_of(bag.pockets)
	check("it is saved", SaveGame.items_from(kept, kept.size())[Inventory.LOOPS].id == "crowbar")
	game.survivor.wear(bag)
	game.bag_screen.open()
	await wait(0.6)
	await picture("belt_and_duffel")
	game.bag_screen.close()
	bag.move(bag.worn, _slot("belt"), bag.pockets, 0)
	check("off again, it takes the crowbar along", bag.pockets.size() == Inventory.LOOPS and bag.pockets[0].inside[0].id == "crowbar" and not bag.has("crowbar"))
	bag.move(bag.pockets, 0, bag.worn, _slot("belt"))
	check("and brings it back", bag.pockets[Inventory.LOOPS].id == "crowbar")
	bag.in_bag()[0] = Item.new("noodles")
	bag.pockets[0] = Item.new("noodles")
	check("out of the bag it takes longer", bag.digs_for(bag.in_bag()) > 0.5 and bag.digs_for(bag.pockets) == 0.0)
	var needs := game.needs
	needs.levels.sanity = 0.6
	var calm := needs.rate("rest")
	needs.levels.sanity = 0.0
	check("a mind at its end tires (%.3f, %.3f)" % [calm, needs.rate("rest")], needs.rate("rest") < calm * 1.5)
	needs.levels.sanity = 0.6
	needs.levels.rest = 0.02
	bag.hands[0] = Item.new("mug")
	check("worn out, things slip", game.fumbling.let_slip(game) and bag.hands[0] == null)
	bag.pockets.fill(null)
	bag.pockets[0] = Item.new("phone")
	check("but never the phone", not game.fumbling.let_slip(game))
	needs.levels.rest = 0.7
	var ways := func(loud: float, sudden := false) -> int: return Loudness.kind(loud, sudden)
	check("crafting is a normal sound", ways.call(Item.work_noise(["cloth"])) == Loudness.Kind.NORMAL and ways.call(Item.work_noise(["can"])) == Loudness.Kind.NORMAL)
	check("cooking too", ways.call(Stove.HISS) == Loudness.Kind.NORMAL and ways.call(Microwave.HUM) == Loudness.Kind.NORMAL)
	check("eating and drinking are low", ways.call(BagScreen._eating_noise(Item.new("noodles"))) == Loudness.Kind.LOW and ways.call(BagScreen._eating_noise(Item.new("water"))) == Loudness.Kind.LOW)
	await _patience()


func _patience() -> void:
	var desk := game.computer._desk
	var app := desk.desktop.called("Patience") as DeskPatience
	check("there is a card game", app != null and app.columns.size() == 7 and app.stock.size() == 16)
	check("one up or down fits", DeskPatience.fits(4, 0) and DeskPatience.fits(0, 7) and not DeskPatience.fits(0, 8) and not DeskPatience.fits(0, 3))
	var glow: PixelLight
	for node in game.level.find_children("*", "", true, false):
		if node is ComputerDesk:
			node.use(game)
	await wait(0.5)
	if not game.computer.visible:
		check("the computer opens", false)
		return
	desk._go(DesktopScreen.Page.DESKTOP)
	desk.desktop.start(app)
	await wait(0.3)
	game.set_process(false) # which uses it up in the same frame
	await wait(0.1)
	check("being there calms", game.needs.soothing > 0.0)
	game.set_process(true)
	var before: float = game.needs.levels.sanity
	app.columns[0] = [4]
	app.pile = [0]
	app.press(0)
	check("each card helps a little", app.columns[0].is_empty() and game.needs.levels.sanity > before)
	await picture("patience")
	game.computer.close()


func _homes() -> void:
	var without := []
	var windows := []
	for career: String in Careers.ORDER:
		var file := Flats.flat_of(career)
		var level := (load("res://scenes/%s.tscn" % file) as PackedScene).instantiate() as Level
		if not level.has_node("Slit"):
			windows.append(file)
		for node in level.get_children():
			if node is WindowBlinds and node.raised and str(node.name).begins_with("Balcony"):
				without.append(file)
		level.free()
	check("every home has a window in the bathroom (%s)" % [windows], windows.is_empty())
	check("blinds of balconies are down at first (%s)" % [without], without.is_empty())
	var empty := []
	var rooms := 0
	var medicine := 0
	var openers := 0
	var flats := 0
	for room: String in Building.ROOMS:
		if not Building.is_apartment(room):
			continue
		flats += 1
		var level := game.place_called(Building.place(room))
		if level.get_children().any(func(node: Node) -> bool: return node is Stash and "can_opener" in node.holds):
			openers += 1
		for node in level.get_children():
			if not node is Toilet:
				continue
			rooms += 1
			var span := Camp._chamber(level, node.position.x)
			var there := level.get_children().filter(func(other: Node) -> bool: return other is Stash and "cabinet" in other.what and other.position.x > span.x and other.position.x < span.y)
			if there.is_empty():
				empty.append(room)
			elif there.any(func(other: Stash) -> bool: return Array(other.holds).any(func(id: String) -> bool: return id in Extras.BATHROOM)):
				medicine += 1
	check("every bathroom has a cabinet (%s)" % [empty], empty.is_empty())
	check("about half of them have medicine (%d of %d)" % [medicine, rooms], medicine > rooms * 0.3 and medicine < rooms * 0.75)
	print("      can openers in %d of %d apartments" % [openers, flats])
	check("a hall on 26 to hide in", game.place_called(Building.place("hall_26_west")).has_node("Vent1") and game.place_called(Building.place("duct_26_west")).has_node("Out_hall_26_west"))
	check("rubbish bags can be carried", Hauling.CARRY.has("rubbish_bag"))
	var kept := Flats.seed_now
	var found := 0
	for number in [1, 2, 3]:
		Flats.seed_now = number
		for hall: String in ["hall_23_east", "hall_23_south", "hall_23_north", "hall_24_east", "hall_24_west"]:
			var level := Flats.make(Building.place(hall))
			GasCloud.add_to(level, hall)
			found += int(level.has_node("GasCloud"))
			level.free()
	Flats.seed_now = kept
	check("one cloud of gas on each of two floors (%d in 3 games)" % found, found == 6)
	var air := game.toxic_air
	var body: Carrion.Remains = game.carrion.leave(Building.place("apt_2502"), 900.0, "")
	air.gas.run(game.traces.now())
	check("a fresh body does not foul the air", air.now_at(body.body.get_parent(), 900.0) == 0.0)
	game.clock.day += 4
	air.gas.run(game.traces.now())
	check("after four days it does (%.2f)" % air.now_at(body.body.get_parent(), 900.0), air.now_at(body.body.get_parent(), 900.0) >= 0.1)
	game.clock.day -= 4
	if DisplayServer.get_name() != "headless":
		Flats.seed_now = 1
		var cloud := GasCloud.new()
		cloud.name = "GasCloud"
		cloud.position.x = 700.0
		game.place_called(Building.place("hall_24_west")).add_child(cloud)
		game._enter(Building.place("hall_24_west"), "FromLeft")
		game.survivor.let_go()
		game.survivor.place(640.0)
		game.level.set_power(true)
		await wait(2.0)
		await picture("gas")
		cloud.free()
		Flats.seed_now = kept
		for shot: Array in [["office_apartment", -150.0], ["hall_26_west", 600.0], ["apt_2501", 2000.0]]:
			game._enter(Building.place(shot[0]), "Wall")
			game.survivor.let_go()
			var level := game.level
			var toilets := level.get_children().filter(func(node: Node) -> bool: return node is Toilet)
			game.survivor.place(toilets[0].position.x + 30.0 if toilets else shot[1])
			await wait(0.8)
			await picture("home_" + shot[0])


func _feeds() -> void:
	game._enter(Building.place("apt_2502"), "Wall")
	game.survivor.let_go()
	var laptop := game.level.get_node("Laptop1") as Laptop
	game.survivor.place(laptop.position.x)
	game.level.set_power(true)
	var one := game.alife.add({id = "filmed", name = "Somebody", place = Building.place("hall_25_west"), x = 700.0, career = "nurse"})
	await wait(0.4)
	laptop.use(game)
	await wait(0.3)
	check("the laptop opens", game.computer.visible)
	laptop.screen.app = Programs.title_of("cctv_26")
	await until(func() -> bool: return laptop.screen.feed != null and not laptop.screen.feed.is_looking_for_them(), 20.0)
	var feed := laptop.screen.feed
	var places := feed.cameras.map(func(camera: WallCamera) -> String: return Building.short(camera.level().scene_file_path))
	check("cameras of 25 and 26 only (%s)" % [places], places.size() >= 4 and places.all(func(place: String) -> bool: return game.building.floor_of(Building.place(place)) in [25, 26]))
	game.building.live = {26: true, 25: true, 24: true, 23: true, 22: true, 21: true, 20: true}
	for i in feed.cameras.size(): # only one in a hall with power sends a picture
		if not feed.gets_picture():
			feed.turn_to(1)
	one.place = feed.camera.level().scene_file_path
	one.x = feed.camera.place_in_level().x - 90.0
	feed.camera.level().power = true
	await wait(0.4)
	check("people are in the picture", one in feed._flat.people and not one.visible and one._body.texture != null)
	await picture("feed_people")
	game.computer.close()
	var hacker := (load("res://scenes/flat_hacker.tscn") as PackedScene).instantiate() as Level
	check("the hacker's own laptop has them too, on its battery", "cctv_26" in hacker.get_node("Laptop1").installed and not hacker.get_node("Laptop1").needs_power)
	hacker.free()


## The Mimic lets itself down onto the balcony and looks in before it comes.
func _climb() -> void:
	game._enter(Mimic.APARTMENT, "Wall")
	game.survivor.let_go()
	game.survivor.place(960.0)
	game.level.set_power(true)
	game.clock.day = 3
	game.clock.hour = 23.5
	var m := game.mimic
	m.place = Building.place("hall_25_south")
	m.x = 700.0
	m.state = Mimic.State.ROAM
	var door: BalconyDoor = game.level.get_node("BalconyDoor")
	door._blinds().raised = true
	await wait(0.8)
	m._on_wall = 5.0
	m._climb(0.5)
	check("not to be seen yet", not is_instance_valid(m._on_balcony))
	for left: float in [3.8, 3.0, 2.2, 1.2]:
		m._climb(m._on_wall - left)
		await wait(0.1)
		await picture("climb_%d" % int(left * 10.0))
	check("seen through the glass", m._on_balcony.visible and not m.visible)
	door._blinds().raised = false
	m._climb(0.1)
	await wait(0.1)
	check("whoever lowers the blinds drives it off", not is_instance_valid(m._on_balcony) and m.place != Mimic.APARTMENT)
	door._blinds().raised = true
	await wait(0.7)
	m._on_wall = 1.0
	m._climb(0.1)
	m._climb(1.0)
	await wait(0.1)
	check("then it stands inside", m.place == Mimic.APARTMENT and not is_instance_valid(m._on_balcony))
	await picture("climb_in")


## It asked to be let in, and somebody told it to go away.
func _refused() -> void:
	var m := game.mimic
	var event := game.factions.event("plea") as PleaEvent
	var in_there := Building.place("office_apartment")
	var came := 0
	var gave_up := 0
	for try in 40:
		m.settle()
		m.place = Building.place("hallway")
		m.x = Building.ROOMS.office_apartment[2]
		m.hunger.level = 0.6
		m.knock_at("office_apartment")
		m._at_door = true
		event._heard_at = 1500.0 if try % 2 else NAN
		event._end()
		if m.state == Mimic.State.GO and m.heard_in == in_there:
			came += 1
			gave_up += 1 - try % 2
	check("sometimes it breaks in after it was sent away (%d of 20)" % came, came in range(4, 17))
	check("never when nobody answered", gave_up == 0)
	m.settle()
	m.place = Building.place("hallway")
	m.x = Building.ROOMS.office_apartment[2]
	m.knock_at("office_apartment")
	m._at_door = true
	m.break_in(in_there, 1500.0)
	game._enter(in_there, "Wall")
	game.survivor.let_go()
	m.set_process(true)
	check("it gets to work on the door, or finds another way", await until(func() -> bool: return m.state == Mimic.State.BANG or m.place != Building.place("hallway"), 30.0))
	m.set_process(false)
	m.settle()
	m.state = Mimic.State.AWAY


## Somebody it let be knows from then on what that looks like.
func _fed() -> void:
	var m := game.mimic
	var one := game.alife.add({id = "spared", name = "Somebody", place = Building.place("hall_25_west"), x = 700.0, career = "nurse"})
	m.settle()
	m.place = one.place
	m.x = one.x + 260.0
	m.state = Mimic.State.ROAM
	m.anger = 0.0
	m.hunger.level = 0.0
	check("one can see that it has eaten", m.looks_fed())
	check("nobody knows yet what that means", not one.mind.can_let_it_pass())
	one.mind.senses.be_told(Mind.IT, m.place, m.x, 1.0)
	one.mind.senses.knows[Mind.IT].has_it = true
	m.look_over(one)
	check("whoever it let be does", one.mind.can_let_it_pass() and "calmer" in " ".join(one.lines()))
	var band: Band = game.alife.band_of(one)
	check("and does not run from it any more", not band._is_foe(one, m))
	m.x = one.x + 60.0
	check("unless it is right there", band._is_foe(one, m) == game.alife.is_hostile(one, m))
	m.x = one.x + 260.0
	m.hunger.level = 0.9
	check("or hungry again", not one.mind.can_let_it_pass())
	m.state = Mimic.State.AWAY


## A soldier who calls "Contact!" is heard at home, whatever else is lost on the way.
func _cry() -> void:
	game._enter(Mimic.APARTMENT, "Wall")
	game.survivor.let_go()
	game.survivor.place(900.0)
	await wait(0.3)
	var line := "\"Contact! Light it up! Open fire!\""
	var loud := Squad.FIRST_CRY
	for from: Array in [["hallway", 700.0], ["hall_25_south", 700.0], ["hall_25_east", 600.0], ["hall_26_north", 600.0], ["hall_26_south", 600.0], ["roof", 900.0], ["hall_24_south", 700.0]]:
		game.speech.last = ""
		game.speech.say_from(line, Building.place(from[0]), from[1], loud)
		print("     %s: %.2f %s" % [from[0], game.speech.reaches(Building.place(from[0]), from[1], loud)[0], game.speech.last])
		if from[0] in ["hallway", "hall_26_north"]:
			check("from %s it is heard" % from[0], game.speech.last.begins_with("Contact!"))
	check("the first word is always there", Speech.with_gaps("Contact! Light it up!", 0.01).begins_with("Contact! ...") and Speech.cry("Contact! Light it up!") == "Contact! ...")
	check("a plain sentence has none", Speech.cry("Light it up!") == "")
