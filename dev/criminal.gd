extends "res://dev/breaker.gd"
## Development only: how the criminal begins, and what the bunker holds off. After `--`: a folder for pictures.

var bunker: BunkerDoor


func _ready() -> void:
	get_window().unfocusable = true
	await _begin("criminal")
	_what_they_have()
	await _numbers()
	await _monster()
	await _saved()
	await _end()
	await _others()
	Careers.begin({})
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _what_they_have() -> void:
	var i := game.inventory
	check("balaclava, armor, pistol and breaker", i.wearing("face").id == "balaclava" and i.wearing("jacket").id == "body_armor" and i.has("p12") and i.has(CardBreaker.ITEM))
	check("the pistol is loaded and not in the hands", i.find("p12").rounds == 12 and not i.hands.any(func(item: Item) -> bool: return item != null and item.id == "p12"))
	check("no ID on them or at home, and on the list", not i.has("id_card") and not "id_card" in _at_home() and not Careers.has_papers() and Careers.is_wanted())
	check("nobody rents by the week next to them", Flats.door_of("flat_rental") == "" and Flats.SLOTS.all(func(slot: String) -> bool: return Flats.where.get(slot) != null))
	bunker = game.level.find_children("*", "", true, false).filter(func(node: Node) -> bool: return node is BunkerDoor)[0]
	check("the bunker begins shut and locked", bunker.locked and bunker.is_blocking() and bunker.stops_mimics())


func _numbers() -> void:
	for light in game.level.find_children("*", "PixelLight", true, false):
		light.switched_on = light.kind != PixelLight.Kind.DOOR_GAP
	await wait(1.0)
	await picture("criminal_wakes")
	game.survivor.place(bunker.middle() - 34.0)
	await wait(0.4)
	check("from outside it asks for the numbers (%s)" % bunker.prompt(), bunker.prompt() == "Enter the numbers" and bunker.second_prompt() == "")
	await picture("bunker_outside")
	bunker.use(game)
	check("which the criminal knows", not bunker.locked)
	bunker.use(game)
	await wait(0.6)
	check("then it opens", bunker.is_open and not bunker.is_blocking())
	await picture("bunker_open")
	game.survivor.place(bunker.middle() + 130.0)
	bunker.use(game)
	await wait(0.6)
	check("inside there is a wheel (%s)" % bunker.second_prompt(), bunker.second_prompt() == "Turn the wheel")
	bunker.second_use(game)
	check("which locks it", bunker.locked and bunker.prompt() == "Turn the wheel back" and bunker.is_blocking())
	await picture("bunker_inside")
	check("it is no use kicking it", bunker.sturdy == 0 and bunker.pins == 0)


## At its worst, for half a minute, right in front of it.
func _monster() -> void:
	var mimic := game.mimic
	mimic.set_process(false)
	mimic.place = game.level.scene_file_path
	mimic.x = bunker.middle() - 140.0
	var nearest := 999.0
	for i in 600:
		mimic.state = Mimic.State.HUNT
		mimic.fury = 5.0
		mimic.sure = 1.0
		mimic._move(bunker.middle() + 130.0, mimic.place, 160.0, 0.05)
		nearest = minf(nearest, bunker.middle() - mimic.x)
		if i == 60:
			await picture("bunker_monster")
	check("the monster gets no further than the steel (%d away)" % nearest, nearest > 0.0 and nearest < 60.0)
	check("and does not break it", not bunker.broken and bunker.locked and bunker.is_blocking())
	bunker.locked = false
	bunker.is_open = false
	bunker.break_open()
	await wait(0.6)
	for i in 40:
		mimic.state = Mimic.State.HUNT
		mimic._move(bunker.middle() + 130.0, mimic.place, 160.0, 0.05)
	check("only shut it is thrown open, and in it comes (%d)" % (mimic.x - bunker.middle()), mimic.x > bunker.middle() and not bunker.broken)
	mimic.place = Building.place("hall_22_north")
	bunker.is_open = false


func _saved() -> void:
	bunker.locked = true
	var kept := SaveGame._keep(bunker)
	check("a saved game keeps it (%s)" % [kept.keys()], kept.get("locked") == true and kept.has("is_open"))


func _others() -> void:
	await _begin("office")
	check("nobody else finds this flat, or its owner", Flats.door_of("flat_criminal") == "" and Flats.door_of("flat_rental") != "" and not Careers.is_wanted())
	check("nor the owner's name on the list", not Residents.all().any(func(one: Dictionary) -> bool: return one.career == "criminal"))
	check("nor any of the things", not Flats.strays().any(func(one: Array) -> bool: return "p12_magazine" in str(one)))
	await _end()
