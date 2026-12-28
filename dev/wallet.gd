extends "res://dev/boxes.gd"
## Development only: the wallet. The keycard starts in there, cards that are found go in by themselves, everything in it
## works as if it were in a pocket, it opens with a click, and a saved game keeps it. A game from before there was one gets
## it. Give a folder for pictures.


func _ready() -> void:
	SaveGame.file = "user://wallet_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	get_window().unfocusable = true
	await wait(0.6)
	game.mimic.state = Mimic.State.AWAY
	game.mimic.set_process(false)
	game.clock.running = false
	_everybody()
	await _cards()
	await _mouse()
	await _kept()
	print("WRONG in total: %d" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


func inside() -> Array:
	return game.inventory.list(Inventory.WALLET)


func holds(id: String) -> bool:
	return inside().any(func(item: Item) -> bool: return item != null and item.id == id)


func _everybody() -> void:
	var was := Careers.chosen
	for career: String in Careers.PLAYED:
		Careers.chosen = career
		var one := Inventory.new()
		Careers.dress(one)
		var all := one.carried()
		check(career + " starts with one wallet and the keycard in it", all.filter(func(item: Item) -> bool: return item.id == "wallet").size() == 1 and one.list(Inventory.WALLET).any(func(item: Item) -> bool: return item != null and item.id == "keycard") and one._first_card().is_empty())
	Careers.chosen = was


func _cards() -> void:
	await go("office_apartment", 640.0)
	var mine := game.inventory
	check("the card in it opens the own door", mine.has_card("office_apartment"))
	var stash := await _open_with(["id_card", "other_id:Ada Falk", "keycard:apt_2504", "bandage"])
	for i in 3:
		await press_at(at(stash.items, i), MOUSE_BUTTON_LEFT)
	check("cards go in with one click", holds("id_card") and holds("other_id") and mine.has_card("apt_2504") and stash.items[0] == null)
	bag().close()
	check("the ID in it can be shown", IdentityCheck.has_card(game) and mine.at_hand("id_card"))
	check("what is in it is carried, once", mine.count("id_card") == 1 and mine.carried().filter(func(item: Item) -> bool: return item.id == "id_card").size() == 1)
	check("nothing but cards fits", not mine.fits(Item.new("bandage"), inside(), 11) and not mine.fits(Item.new("wallet"), inside(), 11) and mine.fits(Item.new("roof_card"), inside(), 11))
	var other := mine.find("other_id")
	mine.remove(other)
	check("somebody can take one out of it", not mine.has("other_id"))
	mine.take([other], 0)
	for i in 40: # half asleep, and in a struggle
		game._drop_something()
		Fumbling.new().let_slip(game)
	check("it never falls out of a pocket", mine.has("wallet") and mine.has("id_card"))
	for i in inside().size():
		if inside()[i] == null:
			inside()[i] = Item.new("keycard:apt_2502")
	check("a full one leaves the next card to the pockets", mine.take([Item.new("roof_card")], 0) and not holds("roof_card") and mine.has("roof_card"))
	mine.remove(mine.find("roof_card"))
	for i in range(5, 12):
		inside()[i] = null


func _mouse() -> void:
	var mine := game.inventory
	for item: Item in [Item.new("key_card"), Item.new("roof_card"), Item.new("staff_card"), Item.new("police_badge"), Item.new("military_id")]:
		mine.take([item], 0)
	var wallet := mine.wallet()
	var i := mine.pockets.find(wallet)
	bag().open()
	await wait(0.4)
	await picture("wallet_closed")
	await press_at(at(mine.pockets, i), MOUSE_BUTTON_LEFT)
	check("a click opens it", bag().is_wallet_open() and at(inside(), 0).x > 0.0)
	var boxes := bag().spots()
	check("nothing lies on top of something else", boxes.all(func(a: Array) -> bool: return boxes.all(func(b: Array) -> bool: return is_same(a, b) or not (a[3] as Rect2).intersects(b[3]))))
	await wait(0.3)
	await picture("wallet_open")
	await ring(inside(), 1)
	check("a card can be looked at and taken out", "Inspect" in words() and "Take out" in words())
	await picture("wallet_ring")
	var card: Item = inside()[1]
	await choose("Take out")
	check("then it is loose", not card in inside() and card in mine.carried())
	var from := mine.pockets if card in mine.pockets else mine.in_bag()
	await drag(at(from, from.find(card)), at(mine.pockets, i))
	check("dragged onto the wallet it is in there again", card in inside() and wallet == mine.pockets[i])
	await drag(at(inside(), inside().find(card)), at(inside(), 11))
	check("cards can be sorted", inside()[11] == card)
	await press_at(at(mine.pockets, i), MOUSE_BUTTON_LEFT)
	check("another click closes it", not bag().is_wallet_open())
	bag().close()
	var stash := await _open_with(["bandage"])
	await press_at(at(mine.pockets, i), MOUSE_BUTTON_LEFT)
	check("it opens beside a cupboard too", bag().is_wallet_open() and wallet in mine.pockets)
	await wait(0.2)
	await picture("wallet_beside")
	await press_at(at(inside(), 11), MOUSE_BUTTON_LEFT)
	check("a click puts a card in there", card in stash.items and not card in mine.carried())
	await press_at(at(stash.items, stash.items.find(card)), MOUSE_BUTTON_LEFT)
	bag().close()
	game.hauling.stand(card, game.survivor.world_x)
	check("a card can be stood somewhere right out of it", not card in mine.carried())
	await wait(0.2)


func _kept() -> void:
	var mine := game.inventory
	var many := inside().size() - inside().count(null)
	var kept := SaveGame.collect(game)
	SaveGame.apply(game, kept)
	await wait(0.4)
	check("a saved game keeps all of it (%d)" % many, inside().size() - inside().count(null) == many and mine.has_card("apt_2504"))
	mine.pockets.fill(null)
	mine.pockets[1] = Item.new("keycard:office_apartment")
	mine.pockets[2] = Item.new("id_card")
	kept = SaveGame.collect(game)
	kept.erase("wallet")
	SaveGame.apply(game, kept)
	await wait(0.4)
	check("a game from before gets one with its cards", mine.pockets[1] == mine.wallet() and mine.pockets[2] == null and holds("id_card") and mine.has_card("office_apartment"))
