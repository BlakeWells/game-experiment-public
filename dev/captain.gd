extends "res://dev/flats.gd"
## Development only: a new game as police officer. It begins in the base, and the officers there take orders. After `--`: the
## folder for a picture, which needs a window.


func _ready() -> void:
	SaveGame.file = "user://captain_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	SaveGame.pending = {}
	Briefing.happens = false
	Careers.next = {chosen = "police", woman = false, look = {}, seed = 4711}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.help.visible = false
	await wait(1.0)
	check("it begins in the base (%s, %.0f)" % [game.level.scene_file_path.get_file(), game.survivor.world_x], game.level.scene_file_path == Building.place("checkpoint_20"))
	check("the flat on 25 is still mine", game.inventory.has_card(Flats.HOME) and game.building.floor_of(Game.APARTMENT) == 25)
	var crew: Array = game.alife.alive().filter(func(one: Folk) -> bool: return one is Officer)
	check("three officers know their detective", crew.size() == 3 and crew.all(func(one: Officer) -> bool: return one.memory.met and one.mind.opinions.of("player") >= Opinions.LIKES and one.is_player_police()))
	if OS.get_cmdline_user_args():
		await picture("captain")
	var has := {}
	for item: Item in game.inventory.hands + game.inventory.pockets:
		if item:
			has[item.id] = item.rounds
	print("   ", has.keys(), "  belt: ", game.inventory.pockets.slice(Inventory.OWN_POCKETS).map(func(item: Item) -> String: return item.id if item else ""))
	check("a pistol with 12 rounds and one flashbang, nothing lost", has.get("p12", 0) == 12 and has.has("flashbang") and has.has("phone") and has.has("receiver") and has.has("police_radio") and game.inventory.has("nypd_keycard") and game.inventory.has("id_card"))
	check("a police backpack on the back, with room for eight", game.inventory.wearing("bag") != null and game.inventory.wearing("bag").id == "police_pack" and game.inventory.in_bag().size() >= 8)
	check("no other pistol waits in the desk", Loot.sidearm().is_empty())
	var at: int = game.inventory.quick().find_custom(func(item: Item) -> bool: return item != null and item.id == "p12")
	game.throwing.choose_pocket(at)
	await wait(0.3)
	check("the gun is in my hand", game.pistol.gun() != null)
	check("soldiers let an officer carry it", not game.squad.gun_law.is_survivor_armed())
	var stopped := false
	var said := {}
	for i in 1500:
		await get_tree().process_frame
		stopped = stopped or game.alife.stops.has_me() or game.alife.holding._asks != ""
		for one: Officer in crew:
			said[one.says] = true
	print("   ", said.keys())
	check("nobody stops me, gun in hand", not stopped and crew.all(func(one: Officer) -> bool: return one.does != Soldier.Does.AIMS and one.trusts_colleague()))
	var boss: Officer = crew.filter(func(who: Officer) -> bool: return CopTalk.is_boss(who))[0]
	boss.enter(game.level.scene_file_path, game.survivor.world_x + 60.0)
	boss.x = game.survivor.world_x + 60.0
	check("the Lieutenant takes no orders and does not come along", boss.is_my_superior() and not boss.may_come() and not game.alife.orders.takes_orders(boss) and not boss in game.alife.orders.who_is_here())
	var asks := Dialogue.new(game.alife.orders.talk_of(boss, boss.talk()), boss)
	var got := asks.step(-1)
	var plea: int = got.answers.find("Could you come with me, Lieutenant?")
	check("asked to come along, she says no: %s" % (asks.step(plea).says if plea >= 0 else got.answers), plea >= 0 and not boss.comes_with_me())
	check("no order to her among the answers: %s" % [got.answers], not got.answers.has(CopTalk.TO_COPS["Come with me."]) and not got.answers.has(CopTalk.TO_COPS["I have a job for you."]))
	var one: Officer = crew.filter(func(who: Officer) -> bool: return not CopTalk.is_boss(who))[0]
	if one.place != game.level.scene_file_path:
		one.enter(game.level.scene_file_path, game.survivor.world_x + 90.0)
	one.x = game.survivor.world_x + 90.0
	await wait(0.2)
	check("a trooper: %s" % one.called, one.called.begins_with("Trooper "))
	check("without following me he is not mine yet, and hears orders", not one.comes_with_me() and one in game.alife.orders._crew())
	var tree := Dialogue.new(game.alife.orders.talk_of(one, one.talk()), one)
	print("   ", tree.step(-1))
	game.alife.orders.give("stay", [one])
	check("he does what I say: %s" % one.says, one.comes_with_me() and game.alife.orders.order_of(one).get("what", "") == "stay")
	game.alife.orders.give("food", [one])
	check("and goes for food: %s" % one.says, game.alife.orders.is_at_work(one))
	game.alife.orders.give("home", [one])
	check("and back to the others: %s" % one.says, not one.comes_with_me())
	for path: String in ["ToHallway", "Up", "ToReady", "ToCells", "ToCameras"]:
		var door := game.level.get_node_or_null(path) as RoomDoor
		check("%s is open to me" % path, door != null and not (door is LockedDoor and door.locked and not game.inventory.has("nypd_keycard")))
	game.level.get_node("ToHallway").use(game)
	check("I get out into the hall", await until(func() -> bool: return game.level.scene_file_path == Building.place("hall_20_north"), 8.0))
	Careers.begin({})
	SaveGame.forget(SaveGame.file)
	print("WRONG in total: ", bad)
	get_tree().quit()
