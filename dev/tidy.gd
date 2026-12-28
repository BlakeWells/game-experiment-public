extends "res://dev/looks.gd"
## Development only: brooms, cleaning spray, gloves, quiet shoes, what clothes say about themselves, and the guide.
## After `--`: a folder for pictures.


func marks(kinds: Array) -> int:
	return game.traces.in_place(game.level.scene_file_path).filter(func(mark: Dictionary) -> bool: return mark.kind in kinds).size()


func lay(kind: String, spots: Array) -> void:
	for x: float in spots:
		game.traces.add(game.level.scene_file_path, x, kind)


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	await wait(0.5)
	game.mimic.set_process(false)
	var inventory := game.inventory
	for one: Array in Extras.TIDY:
		var stash := game.place_called(Building.place(one[0])).get_node_or_null(one[1]) as Stash
		check("%s lies in %s" % [one[2], one[0]], stash != null and one[2] in stash.holds)
	_things(inventory)
	await _wipes(inventory)
	await _screens(inventory)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _things(inventory: Inventory) -> void:
	var gloves := Item.new("work_gloves")
	check("gloves go on the hands", inventory.fits(gloves, inventory.worn, Item.SLOTS.find("hands")) and not inventory.fits(gloves, inventory.worn, 0))
	check("bare hands leave more than gloves", inventory.leaves("touch") == 1.0)
	inventory.worn[Item.SLOTS.find("hands")] = gloves
	check("gloves leave a quarter", is_equal_approx(inventory.leaves("touch"), 0.25))
	check("they say so: %s" % [gloves.effects()], "Smudges: -75%" in gloves.effects())
	check("a coat says it is warm: %s" % [Item.new("coat").effects()], "Warmth: +7 degrees" in Item.new("coat").effects())
	var old := SaveGame.items_from(SaveGame.items_of(inventory.worn.slice(0, 8)), Item.SLOTS.size())
	check("clothes from an older save fit", old.size() == Item.SLOTS.size() and old.slice(8).all(func(item: Item) -> bool: return item == null))
	inventory.hands.fill(null)
	var welder := Item.new("welder")
	check("a welder only goes into the hands", not inventory.fits(welder, inventory.pockets, 0) and not inventory.fits(welder, inventory.in_bag(), 0) and inventory.fits(welder, inventory.hands, 0))
	inventory.hands[0] = welder
	check("and leaves no hand free", not inventory.fits(Item.new("can"), inventory.hands, 1))
	inventory.hands[0] = Item.new("can")
	check("nor goes beside something", not inventory.fits(welder, inventory.hands, 1) and inventory.fits(welder, inventory.hands, 0))
	inventory.hands.fill(null)
	check("a welding mask is too big for a pocket", not inventory.fits(Item.new("welding_mask"), inventory.pockets, 0))


## The button at the lower left is pressed, once the closer look has begun. How the mouse gets there is in `dev/trails`.
func cleans() -> void:
	await wait(0.1)
	check("a new look does not clean", not game.attention.cleans)
	game.attention.press(game.attention.clean_button().get_center())


## Cleans a mark until it is gone, or for so long.
func rub(x: float, longest: float) -> void:
	var seen: Array = game.traces.in_place(game.level.scene_file_path)
	var mark: Dictionary = seen.filter(func(one: Dictionary) -> bool: return absf(one.x - x) < 1.0)[0]
	right_mouse(true)
	await cleans()
	var left := longest
	while left > 0.0 and mark in game.traces.in_place(game.level.scene_file_path):
		await point_at(Vector2(mark.x, mark.y), 0.1)
		left -= 0.1
	right_mouse(false)
	await wait(0.3)


func _wipes(inventory: Inventory) -> void:
	game._enter(Building.place("hall_25_west"), "Wall")
	await wait(0.4)
	var box := game.level.get_node("Litter1") as Interactable
	var beside := box.global_position.x + 14.0
	game.survivor.place(beside - 24.0)
	game.traces.marks.clear()
	lay("print", [beside])
	await rub(beside, 4.0)
	check("a mark beside a takeaway box can be wiped", marks(["print"]) == 0 and is_instance_valid(box))
	game.survivor.place(1000.0)
	var dry := ["print", "scuff", "dirt", "hair"]
	for tool: String in ["", "hand_broom", "broom"]:
		game.traces.marks.clear()
		inventory.hands = [Item.new(tool) if tool else null, null]
		lay("print", [860.0, 970.0, 1020.0, 1050.0, 1100.0, 1300.0])
		await rub(1020.0, 5.0)
		print("      %s: %d prints left of 6: %s" % [tool if tool else "bare hands", marks(dry), game.traces.in_place(game.level.scene_file_path).map(func(one: Dictionary) -> String: return "%s %.0f %.2f" % [one.kind, one.x, game.traces.left(one)])])
		check("%s takes the right number away" % (tool if tool else "bare hands"), marks(dry) == {"": 5, "hand_broom": 3, "broom": 2}[tool])
	game.traces.marks.clear()
	inventory.hands = [Item.new("broom"), null]
	game.survivor.place(600.0)
	lay("print", range(620, 900, 30))
	lay("blood", [760.0])
	right_mouse(true)
	await cleans()
	key(KEY_D, true)
	var left := 8.0
	while game.survivor.world_x < 900.0 and left > 0.0:
		await point_at(Vector2(game.survivor.world_x + 60.0, 318.0), 0.1)
		left -= 0.1
	key(KEY_D, false)
	right_mouse(false)
	print("      swept from 600 to %.0f, %.1f s left: %d prints of 10, blood %d" % [game.survivor.world_x, left, marks(["print"]), marks(["blood"])])
	check("walking with a broom sweeps, but no blood", marks(["print"]) <= 5 and marks(["blood"]) == 1)
	game.traces.marks.clear()
	game.survivor.place(1000.0)
	await wait(0.4)
	for i in inventory.pockets.size():
		if inventory.pockets[i] and inventory.pockets[i].id in ["cloth", "water"]:
			inventory.pockets[i] = null
	var spray := Item.new("cleaner")
	inventory.hands = [spray, null]
	lay("blood", [1020.0])
	await rub(1020.0, 5.0)
	check("spray takes blood off at once", marks(["blood"]) == 0)
	check("and is used up bit by bit (%d)" % spray.sips, spray.sips == 11)


func _screens(inventory: Inventory) -> void:
	game._enter(Building.place("office_apartment"), "Wall")
	game.survivor.place(700.0)
	inventory.worn[Item.SLOTS.find("shoes")] = Item.new("felt_shoes")
	inventory.worn[Item.SLOTS.find("face")] = Item.new("n95")
	inventory.clothes_changed.emit()
	await wait(0.6)
	var bag := game.bag_screen
	bag.open()
	await wait(0.4)
	var seen := bag.spots().filter(func(spot: Array) -> bool: return spot[2] == Inventory.WORN)
	check("a place for each piece of clothing, none on top of another", seen.size() == Item.SLOTS.size() and not seen.any(func(a: Array) -> bool: return seen.any(func(b: Array) -> bool: return a != b and (a[3] as Rect2).intersects(b[3]))))
	await picture("tidy_bag")
	bag._inspected = inventory.worn[Item.SLOTS.find("shoes")]
	await picture("tidy_inspect")
	bag._inspected = null
	bag._open_phone(Item.new("phone"))
	var page := bag.page as PhonePage
	await picture("tidy_home")
	page.app = "Guide"
	var pages := page._parts()
	check("the guide lists all topics on %d pages" % pages, pages == ceili(Guide.TOPICS.size() / 5.0))
	await picture("tidy_guide")
	var longest := 0
	for i in Guide.TOPICS.size():
		page.message = i
		page.part = 0
		longest = maxi(longest, page._parts())
	print("      longest topic: %d screens" % longest)
	page.message = 6
	await picture("tidy_topic")
	page.click(page.buttons().home.get_center())
	check("back to the list", page.message == -1 and page.app == "Guide")
	bag.close()
