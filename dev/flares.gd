extends "res://dev/desk.gd"
## Development only: one signal flare in the red locker on the roof, which is broken open, and one hidden on floors 21 to 24, with a clue
## on every floor. Who writes about that, the main maintenance room on floor 23, and what the Navy says about
## evacuation on day 1. Give a folder for pictures.

const ROOM := "maintenance_23"
## Computers and notes that say that the ones from the roof are gone.
const TOLD_IN := ["apt_2506", "flat_maintenance", "flat_guard", "maintenance_23", "storage_24"]
## So many different buildings are searched for flares, and for so many more only the dice are looked at.
const GAMES := 3
const DEALT := 400


func _desk() -> void:
	_is_rare()
	await _roof()
	await _room()
	await _map()
	_clues()
	await _article()


func _flares_in(level: Node) -> int:
	return level.find_children("*", "Stash", true, false).reduce(func(sum: int, stash: Stash) -> int:
		return sum + Array(stash.holds).count("flare") + stash.items.filter(func(item: Item) -> bool: return item != null and item.id == "flare").size(), 0)


## Every place of the building, made anew for other seeds, and whatever people have on them.
func _is_rare() -> void:
	var where := Flats.where.duplicate()
	var was := Flats.seed_now
	var wrong := {}
	var places := 0
	var clues := {}
	var on_paper := 0
	for number in GAMES:
		Flats.lay_out(Flats.roll(100 + number, "pilot"), 100 + number)
		var lies := Loot.flare()
		var total := 0
		for room: String in Building.WIDTHS:
			var path := Building.place(room)
			if not Flats.exists(path):
				continue
			var level := Flats.make(path)
			Extras.add_to(level, path)
			places += 1
			var found := _flares_in(level)
			total += found
			if room == "roof":
				total -= found
				found -= 1
			for node in level.get_children():
				if node is Laptop and node.has_meta(FlareClue.TELLS) or node is Note and FlareClue.TELLS in node.tells:
					clues[game.building.floor_of(path)] = clues.get(game.building.floor_of(path), 0) + 1
					on_paper += int(node is Note)
					if number == 0:
						print("      %s: %s" % [room, (node.files[-1] if node is Laptop else node.title + "|" + node.text).replace("\n", " ")])
			if found != (1 if lies and Building.place(lies[0][0]) == path else 0):
				wrong["%s %d" % [room, number]] = found
			level.free()
		if total != lies.size():
			wrong["total %d" % number] = [total, lies]
	var with_one := 0
	var spots := {}
	for number in DEALT:
		Flats.lay_out(where, number + 1)
		var all := Loot.everything().filter(func(one: Array) -> bool: return one[2] == "flare")
		with_one += all.size()
		if all:
			spots[all[0][0]] = true
			if not game.building.floor_of(Building.place(all[0][0])) in Loot.FLARE_FLOORS:
				wrong["floor of seed %d" % number] = all
		if "flare" in Loot.pockets() or all.size() > 1:
			wrong["seed %d" % number] = all
	Flats.lay_out(where, was)
	check("never more than one in a building, where the dice say, in %d places %s" % [places, wrong], places > 200 and wrong.is_empty())
	check("there is one in every game (%d of %d), in %d different places" % [with_one, DEALT, spots.size()], with_one == DEALT and spots.size() > 8)
	check("a clue on every floor, some on paper and some on computers (%s, %d on paper)" % [clues, on_paper], FlareClue.FLOORS.all(func(number: int) -> bool: return clues.get(number, 0) == GAMES) and on_paper > 0 and on_paper < GAMES * FlareClue.FLOORS.size())
	check("nobody starts with one", Careers.ALL.values().all(func(one: Dictionary) -> bool: return not "flare" in one.get("pockets", []) + one.get("bag", []) + one.get("at_home", []).map(func(row: Array) -> String: return row[1])))
	check("nor does anybody carry one", game.alife.people.all(func(one: Folk) -> bool: return not "flare" in one.pack))


func _roof() -> void:
	for hour: float in [12.0, 23.0]:
		game.clock.hour = hour
		await go("roof", 860.0)
		await wait(0.4)
		await picture("flares_roof_%d" % hour)
	game.clock.hour = 12.0
	var locker := game.level.get_node("FlareLocker") as Stash
	game.survivor.place(locker.position.x)
	await wait(0.3)
	check("the locker is what is used there", game._selected() == locker)
	locker._fill()
	check("the locker on the roof is broken open and has one left", locker.items.any(func(item: Item) -> bool: return item != null and item.id == "flare"))


func _room() -> void:
	await go("hall_23_south", 1109.0)
	await picture("flares_hall")
	var door := game.level.get_node("ToMain") as LockedDoor
	check("the door is locked, and of metal", door.locked and Building.is_metal(ROOM) and door.leads_to == Building.place(ROOM))
	var b := game.building
	var way := b.route(Building.place("hall_23_north"), 600.0, Building.place(ROOM), 700.0)
	check("there is a way there for everybody (%d)" % way.size(), way.size() > 0)
	for x: float in [250.0, 720.0, 1200.0]:
		await go(ROOM, x)
		await wait(0.3)
		await picture("flares_room_%d" % x)
	for hall: String in b.plugs:
		b.plugs[hall] = true
	for x: float in [250.0, 720.0, 1200.0]:
		await go(ROOM, x)
		game.level.set_power(true)
		for light in game.level.find_children("*", "PixelLight", true, false):
			light.switched_on = true
		await wait(0.8)
		await picture("flares_lit_%d" % x)
	check("no flares in there any more, but tools instead", not game.level.has_node("FlareLocker") and "repair_kit" in (game.level.get_node("Stash5") as Stash).holds)
	game.survivor.place(99.0)
	(game.level.get_node("ToHallway") as RoomDoor).use(game)
	await wait(1.5)
	check("the way out leads back to its door (%s, %d)" % [Building.short(game.level.scene_file_path), game.survivor.world_x], Building.short(game.level.scene_file_path) == "hall_23_south" and absf(game.survivor.world_x - 1109.0) < 20.0)


func _map() -> void:
	if not game.inventory.has("phone"):
		game.inventory.pockets[2] = Item.new("phone")
	await go(ROOM, 200.0)
	await go("hall_23_south", 1000.0)
	game.bag_screen.open()
	game.bag_screen._open_phone(game.bag_screen._carried("phone"))
	await wait(0.3)
	var phone := game.bag_screen.page as PhonePage
	phone.app = "Map"
	phone.map_floor = 23
	await wait(0.2)
	await picture("flares_map")
	var cells := Building.ROOMS.keys().filter(func(room: String) -> bool: return Building.ROOMS[room][1] in Building.HALLS[23]).map(func(room: String) -> Rect2: return MapPage.room_at(23, room))
	check("no two rooms of 23 lie on each other on the map", range(cells.size()).all(func(a: int) -> bool: return range(a).all(func(b: int) -> bool: return not cells[a].intersects(cells[b]))))
	game.bag_screen.close()


func _clues() -> void:
	for file: String in TOLD_IN:
		var place := GameMap.make(file)
		var words := ""
		for node in place.get_children():
			if node is Laptop:
				words += " ".join(node.mails) + " ".join(node.files)
			elif node is Note:
				words += " " + node.text
		words = words.to_lower().replace("\n", " ")
		check("%s says that they are gone from the roof" % file, "flare" in words and "red locker" in words and "roof" in words and ("gone" in words or "broke" in words))
		check("   and nothing about the old place", not "maintenance on 23, not" in words and not "main maintenance, 23" in words and not "room, floor 23" in words)
		place.free()
	var told := Residents.all().filter(func(one: Dictionary) -> bool: return Residents.posts(one, 1).any(func(post: Dictionary) -> bool: return "flares" in post.text and "roof" in post.text and ("took" in post.text or "gone" in post.text)))
	check("and so does Landing: %s" % [told.map(func(one: Dictionary) -> String: return one.name)], told.size() == 2)


func _article() -> void:
	var navy: Array = DeskNews.articles().filter(func(one: Dictionary) -> bool: return "Navy" in one.by)
	check("the Navy has one article, on day 1", navy.size() == 1 and navy[0].day == 1)
	var words: String = navy[0].text
	check("it asks for a flare and an ID, and for no mask", "signal flare" in words and "photo ID" in words and "do not need a mask" in words)
	check("and that many cases are empty by now", "Many of these cases have been opened" in words)
	check("its days are those of the flights", "days %d, %d, %d and %d" % Evacuation.DAYS in words and "days %d and %d" % Evacuation.FULL in words and "%02d00 to %d00" % [Evacuation.HOURS.x, Evacuation.HOURS.y] in words)
	game.clock.day = 1
	await go("office_apartment", 906.0)
	(all(func(node: Node) -> bool: return node is ComputerDesk)[0] as ComputerDesk).use(game)
	screen()._go(DesktopScreen.Page.SIGN_IN)
	screen().typed = DesktopScreen.PASSWORD
	screen()._try_password()
	await wait(2.6)
	await tap("News")
	await picture("flares_news")
	await tap(0)
	var news := screen().desktop.top() as DeskNews
	check("it opens", news.item == 0)
	await picture("flares_article")
