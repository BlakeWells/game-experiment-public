extends "res://dev/belongings.gd"
## Development only: eating out of a can, from the bag and without it, and stopping halfway. Give a folder for pictures:
## one of the game, and "eats", a board of everybody in different clothes.

const PEOPLE := [
	[{trousers = "jeans", shoes = "sneakers", top = "old_hoodie", face = "n95"}, false, ""],
	[{trousers = "scrub_trousers", shoes = "sneakers", top = "scrubs", bag = "bag"}, true, ""],
	[{trousers = "slacks", shoes = "felt_shoes", top = "shirt_plain", jacket = "cardigan"}, false, "old"],
	[{trousers = "jeans", shoes = "boots", top = "work_shirt", looks = "redbeard"}, false, ""],
]


func eats() -> bool:
	return game.survivor._clip == "eat_can"


func _ready() -> void:
	_everybody()
	SaveGame.file = "user://eats_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await wait(0.8)
	game.mimic.state = Mimic.State.AWAY
	game.mimic.set_process(false)
	await go("hall_25_south", 700.0)
	var pockets: Array = game.inventory.pockets
	for id: String in ["open_beans", "hot_beans"]:
		pockets[0] = Item.new(id)
		var before: float = game.needs.levels.food
		game.needs.levels.food = 0.3
		game.bag_screen.use_carried(pockets, 0)
		await wait(0.3)
		check("%s are eaten out of the can" % id, eats())
		if id == "open_beans":
			await wait(0.6)
			await picture("eats_game")
		check("until they are gone", await until(func() -> bool: return pockets[0].id == "can", 6.0) and not eats() and game.needs.levels.food > 0.5)
		game.needs.levels.food = before
	pockets[0] = Item.new("open_beans")
	game.open_bag()
	await wait(0.3)
	game.bag_screen._begin_to_use([pockets, 0])
	await wait(0.5)
	check("from the bag too", eats() and game.bag_screen.is_busy())
	await picture("eats_bag")
	game.bag_screen.close()
	await wait(0.2)
	check("closing the bag stops it, and nothing is eaten", not eats() and game.survivor.is_free() and pockets[0].id == "open_beans")
	game.open_bag()
	await wait(0.3)
	game.bag_screen._begin_to_use([pockets, 0])
	check("and to the end", await until(func() -> bool: return pockets[0].id == "can", 6.0))
	await wait(0.2)
	check("then the arms go down", not eats() and game.survivor.is_free())
	game.bag_screen.close()
	pockets[0] = Item.new("noodles")
	check("noodles are no can", not game.bag_screen._is_canned(pockets[0]))
	pockets[0] = Item.new("open_beans")
	game.survivor.crouch_at_once()
	game.open_bag()
	await wait(0.3)
	game.bag_screen._begin_to_use([pockets, 0])
	await wait(0.3)
	check("down on the knees nobody gets up for it", not eats() and game.bag_screen.is_busy())
	print("WRONG in total: %d" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


func _everybody() -> void:
	var clip: Array = Wardrobe.CLIPS.eat_can
	var board := Image.create_empty(Wardrobe.FRAME.x * clip[1], Wardrobe.FRAME.y * PEOPLE.size(), false, Image.FORMAT_RGBA8)
	board.fill(Color("6d7878"))
	for row in PEOPLE.size():
		var one: Array = PEOPLE[row]
		var look := Wardrobe.compose(one[0], one[1], false, false, 0, one[2]).get_image()
		var stands := 0
		for i: int in clip[1]:
			var picture_of := look.get_region(Wardrobe._cell(clip[0] + i))
			stands += 1 if picture_of.get_used_rect().end.y == look.get_region(Wardrobe._cell(Wardrobe.SIDE)).get_used_rect().end.y else 0
			board.blend_rect(picture_of, Rect2i(Vector2i.ZERO, Wardrobe.FRAME), Vector2i(i, row) * Wardrobe.FRAME)
		check("person %d stands on the floor in all pictures" % row, stands == clip[1])
	if OS.get_cmdline_user_args():
		board.save_png(OS.get_cmdline_user_args()[0] + "/eats.png")
