extends "res://dev/loose.gd"
## Development only: the survivor's ID. It is in a pocket of the jacket at home, with the code for the computer, a closer look shows it, and the soldiers accept it
## for room and name. Give a folder for pictures.


func _ready() -> void:
	SaveGame.file = "user://papers_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	get_window().unfocusable = true
	await wait(0.6)
	game.mimic.state = Mimic.State.AWAY
	game.mimic.set_process(false)
	game.clock.running = false
	await _find()
	await _show()
	print("WRONG in total: %d" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


func point_at(where: Vector2, seconds: float) -> void:
	while seconds > 0.0:
		await get_tree().process_frame
		seconds -= get_process_delta_time()
		var e := InputEventMouseMotion.new()
		e.position = game.screen.to_screen(where)
		Input.parse_input_event(e)


func _find() -> void:
	await go("office_apartment", 1385.0)
	var hook := game.level.get_node("LookJacket") as Hook
	check("nothing on the shelf any more", all(func(node: Node) -> bool: return node is Loose and node.item.id == "id_card").is_empty())
	await point_at(hook.global_position + Vector2(0, 10), 0.4)
	check("the jacket has pockets (%s)" % hook.prompt(), hook.prompt() == "Search the pockets" and hook.second_prompt() == "Look at jacket")
	await picture("id_jacket")
	hook.use(game)
	await wait(1.6)
	await picture("id_pockets")
	var box := game.bag_screen.searched()
	check("they can be searched", box != null)
	var pockets := hook.searchable()
	for i in pockets.items.size():
		if pockets.items[i]:
			game.inventory.take(pockets.items, i)
	if box:
		game.bag_screen.close()
	await wait(0.6)
	check("the ID and the code for the computer were in there", game.inventory.has("id_card") and game.inventory.has("passcode"))
	check("the code is the right one", DesktopScreen.PASSWORD in Item.ALL.passcode.note)
	check("after that it is a jacket like before", hook.prompt() == "Look at jacket")
	game.bag_screen.open()
	await wait(0.4)
	game.bag_screen._inspected = game.inventory.find("passcode")
	await wait(0.2)
	await picture("id_code")
	game.bag_screen._inspected = game.inventory.find("id_card")
	await wait(0.2)
	await picture("id_close")
	game.bag_screen._inspected = null
	game.bag_screen.close()
	await wait(0.4)
	var kept := SaveGame.collect(game)
	SaveGame.apply(game, kept)
	await wait(0.5)
	check("a saved game keeps it, and the pockets stay empty", game.inventory.has("id_card") and (game.level.get_node("LookJacket") as Hook)._is_empty())


func _check() -> IdentityCheck:
	return Conversation.current(game)._next.get_object() as IdentityCheck


func _pick(value: Variant) -> bool:
	var options := _check()._options
	for i in options.size():
		if is_same(options[i][1], value):
			Conversation.current(game).pick(i)
			return true
	return false


func _show() -> void:
	var squad := game.squad
	var man := squad.men[0]
	var check_now := IdentityCheck.new(game, "", "", IdentityCheck.Way.VOICE)
	check_now.step(-1)
	check("not through a door", not check_now._options.any(func(one: Array) -> bool: return is_same(one[1], IdentityCheck.CARD)))
	squad.cleared = {}
	squad.check_at(man)
	await wait(1.0)
	await picture("id_asked")
	check("face to face it can be shown", _pick(IdentityCheck.CARD))
	await wait(2.5)
	await picture("id_shown")
	check("room and name are settled, one question is left", _check().room == "2503" and _check().called == "Marsh" and _check()._stage == "question" and _check().questions_left == 1 and not squad.is_cleared())
	_pick(2)
	await wait(0.3)
	check("and that is enough", squad.is_cleared() and squad.cleared.name == "Marsh")
	Conversation.current(game).close()
	await wait(0.2)
	squad.cleared = {}
	game.inventory.lose("id_card")
	squad.check_at(man)
	await wait(0.2)
	check("without it there is nothing to show", not _pick(IdentityCheck.CARD))
	Conversation.current(game).close()
