extends "res://dev/flats.gd"
## Development only: everybody in the building. Rooms, the army's list, both programs on a computer, posts by day, names in
## notes after a move, the ID card, the mirror, the body screen, and what the hacker has on the phone.
## After `--`: the folder for pictures.


func begin_as(career: String, woman: bool, from: int) -> void:
	if game:
		game.queue_free()
		await wait(0.2)
	Careers.next = {chosen = career, woman = woman, look = {}, seed = from}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.help.visible = false
	await wait(0.4)
	for light in game.level.find_children("*", "PixelLight", true, false):
		light.switched_on = light.kind != PixelLight.Kind.DOOR_GAP


func _ready() -> void:
	get_window().unfocusable = true
	Careers.begin({})
	var all := Residents.all()
	check("%d people, each with work and a status" % all.size(), all.size() > 30 and all.all(func(one: Dictionary) -> bool: return one.work != "" and one.status != "" and one.posts.size() > 1))
	check("everybody but moth has an age, a year and a few words about them, and a name", all.all(func(one: Dictionary) -> bool: return " " in one.name and (int(one.age) > 17 or one.body == "teen") and int(one.since) > 1973 and one.about.length() > 20 or one.name == "moth"))
	check("nobody shares a whole name", all.all(func(one: Dictionary) -> bool: return all.filter(func(other: Dictionary) -> bool: return other.name == one.name).size() == 1))
	SaveGame.pending = {alife = {civilians = [{id = "resident_unnamed", name = "Unnamed", work = "Let, name not given"}]}}
	var kept: Dictionary = Civilians.for_this_game(null)[0]
	SaveGame.pending = {}
	check("whoever lives in 2606 has her name in old saves too: %s, %s" % [kept.name, kept.work], kept.name == "Irene Calder" and kept.id == "resident_unnamed" and kept.work == "Court interpreter" and Convert.resident("unnamed").name == "Irene Calder" and Manifest.fits("2606", "Calder"))
	check("the usual list is what it was", Manifest.fits("2503", "Marsh") and Manifest.fits("2408", "Kit") and Manifest.fits("2404", "Rosa") and Manifest.on_list("2502") == "-" and Manifest.spoken("Marsh") == "D. Marsh.")
	var early := all.filter(func(one: Dictionary) -> bool: return Residents.posts(one, 1).any(func(post: Dictionary) -> bool: return post.day > Residents.LAST_ONLINE)).size()
	var late := all.filter(func(one: Dictionary) -> bool: return Residents.posts(one, 6).any(func(post: Dictionary) -> bool: return post.day > Residents.LAST_ONLINE)).size()
	check("a few write after the network has gone, more with every day (%d, %d)" % [early, late], early > 0 and late > early)
	var wrong := 0
	for from in range(1, 60):
		Careers.begin({chosen = Careers.PLAYED[from % Careers.PLAYED.size()], woman = from % 2 == 0, seed = from})
		var seen := {}
		for one: Dictionary in Residents.all():
			if one.career:
				wrong += 0 if (one.room == Residents.GONE) == (Flats.door_of(Flats.flat_of(one.career)) == "") else 1
			if one.room != Residents.GONE and one.named and one.career:
				wrong += 1 if seen.has(one.room) else 0
				seen[one.room] = true
		for room: String in Manifest.rooms():
			wrong += 1 if Manifest.RESIDENTS[room].size() > 3 else 0
		wrong += 0 if Manifest.fits("2503", Careers.surname()) else 1
	check("in 59 deals everybody is where their flat is", wrong == 0)
	Careers.begin({chosen = "nurse", seed = 1})
	var from := 1
	while Flats.where.apt_2404 == "apt_2404" or Flats.door_of(Flats.HOME) == "":
		from += 1
		Careers.begin({chosen = "nurse", seed = from})
	var now := Residents.room_of("apt_2404")
	check("a note names the room they have moved to (%s)" % now, Residents.with_rooms("Priya 2404") == "Priya " + now)

	await begin_as("nurse", true, from)
	var dinner := game.place_called(Building.place("apt_2603"))
	var card := ""
	for node in dinner.get_children():
		if "text" in node and "Marshes" in str(node.get("text")):
			card = node.text
	check("so do the place cards of the Halloways (%s)" % card.get_slice("\n", 1), Residents.room_of(Flats.HOME) in card)
	var laptop: Laptop
	for node in game.level.get_children():
		if node is Laptop:
			laptop = node
	await stand(laptop.position.x)
	laptop.use(game)
	await wait(0.3)
	laptop.screen.unlocked = true
	var desk := laptop.screen.desktop
	desk.start(desk.called("Residents"))
	await wait(0.2)
	await picture("app_residents")
	desk.called("Residents").press(3)
	await picture("app_resident")
	var longest := 0
	for i in desk.called("Residents").entries().size():
		desk.called("Residents").press(i)
		longest = maxi(longest, desk.called("Residents").most())
		if desk.called("Residents").entries()[i].title == "Irene Calder":
			await picture("app_calder")
	check("what is known of each fits on one page", longest == 0)
	check("the computer has both programs", desk.called("Residents") != null and desk.called("Landing") != null)
	desk.close_all()
	game.clock.day = 3
	desk.start(desk.called("Landing"))
	await picture("app_landing")
	desk.called("Landing").press(0)
	var newest: String = desk.called("Landing").body()[0]
	check("the newest post is from today, or says that it is from tomorrow: %s" % newest, "today" in newest or "tomorrow" in newest)
	await picture("app_newest")
	var kit := (desk.called("Landing") as DeskLanding).entries().map(func(one: Dictionary) -> String: return one.title).find("Kit Marlow")
	desk.called("Landing").press(kit)
	await picture("app_kit")
	game.computer.close()
	await wait(0.4)
	var mirror := Mirror.new()
	mirror.own_look = false
	add(mirror, Vector2(game.survivor.world_x, 210))
	mirror.use(game)
	await wait(1.4)
	check("the mirror shows a face", game.get_children().any(func(node: Node) -> bool: return node is MirrorFace))
	await picture("mirror_nurse")
	await wait(3.0)
	check("and stops", not game.get_children().any(func(node: Node) -> bool: return node is MirrorFace) and game.survivor.is_free())
	game.body_screen.open()
	await wait(0.4)
	await picture("body_woman")
	game.body_screen.close()
	game.inventory.hands[0] = Item.new("id_card")
	var ask := IdentityCheck.new(game, "", "")
	ask.step(-1)
	ask.step(0)
	check("the ID card is believed", Manifest.fits(ask.room, ask.called) and ask.called == "Duarte")
	game.bag_screen.open()
	await wait(0.4)
	await picture("bag_nurse")
	game.bag_screen.close()

	await begin_as("hacker", false, 4)
	await wait(0.2)
	await _open_phone("phone_hacker")
	var page := game.bag_screen.page as PhonePage
	page.app = "NETSCAN"
	check("the hacker's phone has a battery of its own", page.phone.charge == 1.0)
	game.mimic.place = Building.place("hall_25_east")
	game.mimic.x = 700.0
	game.mimic.state = Mimic.State.ROAM
	page.scan.start(page.phone, game)
	await wait(1.5)
	await picture("netscan_asks")
	check("a scan ends", await until(func() -> bool: return not page.scan.is_running(), 20.0))
	check("it costs battery (%.2f)" % page.phone.charge, page.phone.charge < 0.95)
	check("it finds the thing on this floor and the locks (%s)" % [page.scan.found.lines], page.scan.found.near and page.scan.found.locks.size() > 5)
	await picture("netscan_found")
	page.phone.charge = 0.0
	page.scan.start(page.phone, game)
	check("nothing works without battery", not page.scan.is_running())
	game.bag_screen.close()

	Careers.begin({chosen = "chef", woman = true, seed = 5})
	check("a game from before, with a career that is cut, goes on", Careers.chosen == "chef" and Careers.is_woman and Stats.mine("strength") == Stats.USUAL)
	check("their coat is an ordinary one now", SaveGame.items_from([{id = "turnout_coat", inside = []}], 1)[0].id == "jacket")
	Careers.begin({})
	print("WRONG in total: ", bad)
	get_tree().quit()


func _open_phone(file: String) -> void:
	game.bag_screen.open()
	await wait(0.2)
	game.bag_screen._press("Phone")
	await wait(0.4)
	await picture(file)
