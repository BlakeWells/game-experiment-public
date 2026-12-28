extends "res://dev/route.gd"
## Development only: USB sticks and the programs on them, computers that stay where they are, a laptop in the bag and in the hand,
## and where the hacker and the gamer begin. The hacker's way up to floor 24 is played with real keys. After `--`: the folder for
## pictures, and `start` for the beginnings only or `stick` for the rest only.


func _ready() -> void:
	SaveGame.file = "user://usb_test_%d.save" % OS.get_process_id()
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	get_window().unfocusable = true
	began = Time.get_ticks_msec()
	RenderingServer.render_loop_enabled = false
	var part := OS.get_cmdline_user_args().slice(1)
	if not "stick" in part:
		await _begin({chosen = "hacker", seed = 77})
		await _hacker()
	if not "start" in part:
		await _begin({chosen = "gamer", seed = 78})
		await _gamer()
		await _neighbor()
		await _in_hand()
		await _saved()
		_found()
	Careers.begin({})
	SaveGame.forget(SaveGame.file)
	print("WRONG in total: ", bad)
	get_tree().quit()


func _begin(who: Dictionary) -> void:
	if game:
		game.queue_free()
		await wait(0.2)
	Careers.next = who
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.help.visible = false
	game.mimic.set_process(false)
	await wait(0.4)


## Nothing is drawn between the pictures, which makes this check much faster without a graphics card.
func picture(file: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await get_tree().process_frame
	await super(file)
	RenderingServer.render_loop_enabled = false


func here() -> String:
	return Building.short(game.level.scene_file_path)


func _hacker() -> void:
	var level := game.level
	check("the hacker wakes up in 2301 (%s, floor %d)" % [level.place_name, level.floor_number], here() == Flats.HOME and level.floor_number == 23 and level.place_name == "Apartment 2301" and Flats.file_of(Flats.HOME) == "flat_hacker")
	check("somebody else lives in 2503", Flats.where.get("apt_2503", "") not in ["", "flat_hacker"] and not Flats.where.has("apt_2301"))
	var laptop := level.get_children().filter(func(node: Node) -> bool: return node is Laptop)[0] as Laptop
	check("with a laptop that has both programs", not laptop is DesktopPc and Array(laptop.installed) == ["cctv_26", Programs.NETSCAN])
	check("a lockpick and a stick at home", holder("lockpick") != "" and holder(Item.STICK) != "")
	await picture("hacker_home")
	await go("ToHallway", "hall_23_west")
	check("the door is the hacker's own", (thing("To2301") as LockedDoor).prompt() == "Go home")
	RenderingServer.render_loop_enabled = true # the way round the corner waits for a picture
	await walk(-40.0)
	await until(func() -> bool: return here() == "hall_23_south", 15.0)
	await wait(0.5)
	RenderingServer.render_loop_enabled = false
	done("the corner leads to the stairs", here() == "hall_23_south")
	await go("ToStairs", "stairs_23")
	RenderingServer.render_loop_enabled = true
	await over_stairs(KEY_A, "stairs_low")
	RenderingServer.render_loop_enabled = false
	var out: Node = game.level.get_children().filter(func(node: Node) -> bool: return node is ExitDoor)[0]
	await go(out.name, "hall_24_south")


func pc() -> DesktopPc:
	for node in game.level.get_children():
		if node is DesktopPc:
			return node
	return null


func push_on(on: DesktopScreen, id: String) -> void:
	var box: Variant = on.buttons().get(id)
	check("there is %s" % id, box != null)
	if box != null:
		on.pointer = (box as Rect2).get_center()
		on.click()
		on.desktop.release()
	await wait(0.1)


func _open(on: Laptop, title: String) -> LaptopScreen:
	on.use(game)
	await wait(0.2)
	on.screen.unlocked = true
	on.screen.desktop.start(on.screen.desktop.called(title))
	await wait(0.2)
	return on.screen


func _drive(on: LaptopScreen) -> DeskDrive:
	return on.desktop.called("USB") as DeskDrive


func _gamer() -> void:
	check("the gamer wakes up on 25", here() == Flats.HOME and game.level.floor_number == 25 and Flats.file_of(Flats.HOME) == "flat_gamer")
	var own := pc()
	check("at a computer with the hacker's programs", own != null and Array(own.installed) == ["cctv_26", Programs.NETSCAN])
	game.survivor.place(own.position.x)
	check("that cannot be taken along", not str(game.actions.rows_for(null, [own] as Array[Interactable])).contains("Take it"))
	game.survivor.place(own.position.x)
	await wait(0.3)
	await picture("gamer_pc")
	var screen := await _open(own, "USB")
	await picture("usb_none")
	check("without a stick there is nothing to press", _drive(screen).buttons().is_empty())
	var item := Item.new(Item.STICK)
	game.inventory.pockets.fill(null)
	game.inventory.pockets[0] = item
	await push_on(screen, "copy:cctv_26")
	await wait(1.0)
	await picture("usb_copying")
	check("copied", await until(func() -> bool: return "cctv_26" in item.programs(), 12.0))
	await push_on(screen, "copy:netscan")
	check("both fit", await until(func() -> bool: return item.programs().size() == 2, 12.0))
	await wait(0.2)
	await picture("usb_full")
	screen.desktop.start(screen.desktop.called("NETSCAN"))
	await wait(0.6)
	await picture("netscan")
	screen.desktop.close_all()
	screen.desktop.is_menu_open = true
	await wait(0.2)
	await picture("menu")
	game.computer.close()
	game.level.set_power(false)
	await wait(1.0)
	await picture("gamer_pc_dark")
	own.use(game)
	await wait(0.2)
	check("without power it stays dark", not game.computer.visible)
	game.level.set_power(true)


func _neighbor() -> void:
	game._show(Building.place("apt_2408"))
	await wait(0.3)
	game.level.set_power(true)
	var other := pc()
	game.survivor.place(other.position.x)
	await wait(0.4)
	await picture("kit_pc")
	var screen := await _open(other, "USB")
	check("Kit has neither program", not screen.has_program("cctv_26") and not screen.has_program("netscan"))
	await push_on(screen, "install:cctv_26")
	check("installed from the stick", await until(func() -> bool: return screen.has_program("cctv_26"), 12.0))
	check("and it stays on the stick", "cctv_26" in game.inventory.find(Item.STICK).programs())
	await wait(0.2)
	await picture("usb_installed")
	screen.desktop.start(screen.desktop.called(Programs.title_of("cctv_26")))
	await until(func() -> bool: return screen.feed != null and screen.feed.camera != null)
	await wait(0.5)
	check("the cameras work there", screen.feed != null and screen.feed.camera != null)
	await picture("cameras")
	game.computer.close()
	game._show(Building.place("apt_2502"))
	await wait(0.3)
	game.level.set_power(true)
	game.survivor.place(pc().position.x)
	await wait(0.4)
	await picture("moth_pc")


func _in_hand() -> void:
	var laptop := game.level.get_children().filter(func(node: Node) -> bool: return node is Laptop and not node is DesktopPc)[0] as Laptop
	game.inventory.hands.fill(null)
	game.hauling.pick_up_laptop(laptop)
	await wait(0.1)
	var item := game.inventory.find(Item.LAPTOP)
	check("the laptop is an item now", item != null and item.about.owner_name == "moth" and "cctv_26" in item.about.installed)
	var bag := Item.new("bag")
	game.inventory.worn[Item.SLOTS.find("bag")] = bag
	check("it fits into a bag", game.inventory.in_bag() != [] and game.inventory.fits(item, game.inventory.in_bag(), 0))
	game.inventory.hands.fill(null)
	game.inventory.in_bag()[0] = item
	game.bag_screen._use_laptop(item)
	await wait(0.2)
	check("in the bag it cannot be used", not game.computer.visible)
	game.inventory.in_bag()[0] = null
	game.inventory.hands[0] = item
	await until(is_ready)
	game.hauling.use_laptop(item)
	await wait(0.3)
	check("in the hand it can", game.computer.visible)
	var screen := game.computer._shown as LaptopScreen
	screen.unlocked = true
	screen.desktop.start(screen.desktop.called("USB"))
	await push_on(screen, "install:netscan")
	check("a stick works on it too", await until(func() -> bool: return screen.has_program("netscan"), 12.0))
	game.computer.close()
	await wait(0.3)
	check("which stays on it, and nothing is left in the room", str(item.about).contains("netscan") and game.level.get_children().all(func(node: Node) -> bool: return not node is Laptop or node is DesktopPc))
	await press(KEY_TAB)
	await wait(0.6)
	await picture("bag")
	await press(KEY_TAB)


func _saved() -> void:
	check("saved", SaveGame.write(game))
	var kept := SaveGame.read()
	remove_child(game)
	game.free()
	SaveGame.pending = kept
	Careers.next = {}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.help.visible = false
	await wait(0.5)
	var item := game.inventory.find(Item.LAPTOP)
	check("the carried laptop comes back", item != null and item.about.owner_name == "moth" and str(item.about).contains("netscan"))
	check("the stick with its programs too", game.inventory.find(Item.STICK).programs().size() == 2)
	game._show(Building.place("apt_2408"))
	await wait(0.3)
	game.level.set_power(true)
	pc().use(game)
	await wait(0.2)
	check("and what was installed on Kit's computer", pc().screen != null and pc().screen.has_program("cctv_26"))
	game.computer.close()


## One on floor 24 in every game, and few elsewhere.
func _found() -> void:
	var sure := 0
	var more := 0
	for i in 200:
		Flats.seed_now = 1000 + i
		var lie := Loot.everything().filter(func(one: Array) -> bool: return one[2] == Item.STICK)
		sure += int(lie.any(func(one: Array) -> bool: return one[0] in ["storage_24", "machine_room", "apt_2408"]))
		more += lie.size() - 1
	check("a stick on floor 24 in %d of 200 games, %.2f more on average" % [sure, more / 200.0], sure == 200 and more > 60 and more < 600)
