extends "res://dev/belongings.gd"
## Development only: bare beds, single pieces of rubbish and bins, intercoms, showers, standing on the balcony, the
## phone in the hand, light under other doors, and that no switch hangs in front of furniture. Give a folder.


func first(type: Variant) -> Interactable:
	for node in game.level.get_children():
		if is_instance_of(node, type) and not node.is_queued_for_deletion():
			return node
	return null


func _ready() -> void:
	SaveGame.file = "user://homely_test.save"
	SaveGame.forget(SaveGame.file)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.keys_work = false
	await wait(0.4)
	_switches()
	await _beds()
	await _rubbish()
	await _intercom()
	await _shower()
	await _balcony()
	await _phone()
	await _lights()
	print("%d WRONG in total: %d" % [bad, bad])
	get_tree().quit()


func _switches() -> void:
	var worst := []
	for room: String in Building.ROOMS.keys() + Building.HALLS[24] + Building.HALLS[25] + Building.HALLS[26]:
		var place := game.place_called(Building.place(room))
		for node in place.get_children():
			if not (node is LightSwitch and node.on_wall or node is Intercom):
				continue
			var box := Rect2(node.position - Vector2(5, 7), Vector2(10, 13))
			for sprite in place.get_children():
				if sprite is Sprite2D and sprite.visible and sprite.texture and sprite.name != "Wall" and not sprite.centered and Rect2(sprite.position, sprite.texture.get_size()).intersects(box):
					var image: Image = sprite.texture.get_image()
					var at := Vector2i(node.position - sprite.position).clamp(Vector2i.ZERO, image.get_size() - Vector2i.ONE)
					if image.get_pixelv(at).a > 0.5:
						worst.append("%s: %s on %s" % [room, node.name, sprite.name])
	check("no switch or intercom hangs on furniture %s" % [worst], worst.is_empty())
	var bare := []
	for room: String in Building.ROOMS:
		var place := game.place_called(Building.place(room))
		if room not in ["storage_24", "mailroom_20", "security_26"] and not room.begins_with("machine_") and not place.get_children().any(func(node: Node) -> bool: return node is Intercom):
			bare.append(room)
	check("every apartment has an intercom %s" % [bare], bare.is_empty())


func _beds() -> void:
	await go("office_apartment", 1272.0)
	var bed := first(Bed) as Bed
	var before := bed.comfort()
	check("a bed says how good it is: " + bed.prompt(), bed.prompt().contains("bed"))
	bed.second_use(game)
	check("without the blanket it is worse", bed.comfort() < before - 0.1)
	game.inventory.hands = [null, null]
	bed.second_use(game)
	var dressed := game.level.get_children().filter(func(node: Node) -> bool: return node is Sprite2D and Hauling.picture_of(node).ends_with("_bare2"))
	check("and looks bare without its sheet, %s" % bed.prompt(), dressed.size() == 1 and bed.comfort() < before - 0.3)
	await picture("homely_bed")


func _rubbish() -> void:
	check("the first home is tidy", first(Litter) == null)
	await go("apt_2507", 1100.0)
	game.inventory.hands = [null, null]
	var pieces := game.level.get_children().filter(func(node: Node) -> bool: return node is Litter)
	check("there is some to pick up: %d" % pieces.size(), pieces.size() > 3)
	game.needs.levels.sanity = 0.5
	var cans := game.inventory.count("can")
	for piece: Litter in pieces:
		piece.use(game)
	check("all of it is gone, nothing is in the bag, and it feels better", pieces.all(func(node: Node) -> bool: return node.is_queued_for_deletion()) and game.inventory.count("can") == cans and game.inventory.hands == [null, null] and game.needs.levels.sanity > 0.5)
	await wait(0.1)
	var kept := SaveGame.keep_place(game.level)
	check("picked up stays picked up", kept.gone.size() >= pieces.size())
	await go("office_apartment", 1272.0)


func _intercom() -> void:
	var one := first(Intercom) as Intercom
	check("the one at home is broken at first", one.broken)
	one.broken = false
	check("repaired, it works", not one.broken and one.can_speak(game))
	one.second_use(game)
	check("it can be turned down", one.volume == 1)
	await go("apt_2504", 1360.0)
	var other := first(Intercom) as Intercom
	other.broken = true
	check("one that is broken", other.broken and other.prompt() == "Look at the intercom")
	game.inventory.pockets[1] = Item.new("electric_scrap")
	check("scrap repairs it", other.prompt() == "Repair it")
	await other.use(game)
	check("it works again and the scrap is used", not other.broken and not game.inventory.has("electric_scrap"))


func _shower() -> void:
	for room: String in ["office_apartment", "apt_2508"]:
		await go(room, 120.0)
		var one := first(Shower) as Shower
		game.needs.levels.sanity = 0.4
		var clothes := game.inventory.worn.duplicate()
		game.flashlight.on = true
		one.use(game)
		await wait(6.0)
		check("%s: no flashlight under the water" % room, not game.flashlight.on)
		await picture("homely_shower_" + room)
		check("%s: without clothes, behind a mosaic" % room, one._veil != null and one._left > 0.0)
		await until(func() -> bool: return not game._travelling and game.survivor.is_free(), 14.0)
		check("%s: dressed again and calmer" % room, game.inventory.worn == clothes and game.needs.levels.sanity > 0.7 and game.survivor.is_free())
		check("%s: the light is back as it was" % room, game.flashlight.on)
		game.flashlight.on = false


func _balcony() -> void:
	await go("office_apartment", 1055.0)
	game.go_out(game.balcony_door())
	await until(func() -> bool: return game._looking and not game._travelling, 6.0)
	await wait(1.0)
	check("one stands there first", game._upright and not game.survivor.is_acting())
	game._use_rope(KEY_C)
	await wait(1.0)
	check("C leans on the railing", game.survivor.is_acting() and not game._upright)
	game._use_rope(KEY_C)
	await wait(1.0)
	check("C stands up", game._upright and not game.survivor.is_acting())
	await picture("homely_standing")
	game.balcony_of = "apt_2403"
	game._dress_balcony(game.level)
	game._open_from_outside()
	await wait(1.0)
	check("the glass breaks while standing, and nobody leans again", game.balcony_door().broken and game._upright and not game.survivor.is_acting())
	game._use_rope(KEY_C)
	await wait(0.8)
	check("C leans again", not game._upright and game.survivor.is_acting())
	game.balcony_of = "office_apartment"
	game._upright = true
	game.go_in()
	await until(func() -> bool: return not game._travelling and game.survivor.is_free(), 6.0)
	check("and back inside", game.level.scene_file_path == Game.APARTMENT)


func _phone() -> void:
	game.bag_screen.open()
	var phone := game.inventory.find("phone")
	game.bag_screen.page = PhonePage.new(phone)
	await wait(0.8)
	var light: PhoneLight = game.world.get_children().filter(func(node: Node) -> bool: return node is PhoneLight)[0]
	check("the phone is held up", light._phone.visible and game.survivor.is_acting())
	await picture("homely_phone")
	game.bag_screen.close()
	await wait(0.3)
	check("and put away", not light._phone.visible and game.survivor.is_free())


func _lights() -> void:
	await go("apt_2504", 200.0)
	var lamp: PixelLight = game.level.get_node("Lamp1")
	lamp.switched_on = true
	await go("hallway", 1000.0)
	var lit := func() -> bool: return game.level.get_children().any(func(node: Node) -> bool: return node is PixelLight and node.kind == PixelLight.Kind.DOOR_GAP and absf(node.position.x - 1098.0) < 40.0 and node.switched_on)
	check("the bathroom lamp left on in 2504 shows under its door", lit.call())
	await picture("homely_gap")
	lamp.switched_on = false
	await go("hall_25_west", 500.0)
	await go("hallway", 1000.0)
	check("and nothing once it is off", not lit.call())
