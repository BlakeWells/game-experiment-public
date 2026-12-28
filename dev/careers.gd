extends "res://dev/flats.gd"
## Development only: begins a game as each career. They wake up in their own flat with their own things, everything in
## there works, everybody else's flat can be entered, and a save brings all of it back. After `--`: a folder for
## pictures and, if wanted, one career, or "pictures" for a picture of every home.


func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	var only := words[1] if words.size() > 1 else ""
	for career: String in Careers.PLAYED:
		if only in ["", "pictures", career]:
			await _begin_as(career, only == "")
	Careers.begin({})
	print("WRONG in total: ", bad)
	get_tree().quit()


func _begin_as(career: String, visits: bool) -> void:
	Careers.next = {chosen = career, woman = Careers.ORDER.find(career) % 2 == 1, look = {}, seed = 77 + Careers.ORDER.find(career)}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	await wait(0.3)
	var one: Dictionary = Careers.ALL[career]
	var wrong := []
	if Careers.chosen != career or game.level.scene_file_path != (Building.place(one.begins[0]) if one.has("begins") and Careers.begins_at() else Game.APARTMENT):
		wrong.append("not where they begin")
	if has_papers_on_them() != game.inventory.has("id_card"):
		wrong.append("ID card in the wrong place")
	if game.level.scene_file_path != Game.APARTMENT: # what is in there is only there once it is shown
		game._show(Game.APARTMENT)
	if Flats.where[Flats.HOME] != Flats.flat_of(career):
		wrong.append("not in their own flat")
	for id: String in [Careers.top()] + one.worn:
		if game.inventory.worn.all(func(item: Item) -> bool: return item == null or item.id != id):
			wrong.append("does not wear " + id)
	for id: String in one.pockets + one.hands + one.bag:
		if id and not game.inventory.has(id.get_slice(":", 0)):
			wrong.append("does not have " + id)
	if not game.inventory.has_card(Flats.HOME):
		wrong.append("has no key")
	for need: String in ["StartHere", "ToHallway", "Intercom"] + ([] if Flats.has_moved() else ["WallHole"]): # only 2503 is next to 2502
		if not game.place_called(Game.APARTMENT).has_node(need):
			wrong.append("there is no " + need)
	var card := false
	var hours := 0.0
	for node in game.place_called(Game.APARTMENT).get_children():
		if node is Stash:
			card = card or (node as Stash).items.any(func(item: Item) -> bool: return item != null and item.id == "id_card")
			for item: Item in node.items:
				if item:
					hours += Item.ALL[item.id].get("gives", {}).get("food", 0.0) + (0.5 if Item.ALL[item.id].has("opens") else 0.0)
	if card != Careers.has_papers_at_home():
		wrong.append("no ID card at home" if not card else "an ID card at home")
	if hours < 0.45:
		wrong.append("hardly any food (%.1f)" % hours)
	if DisplayServer.get_name() != "headless":
		game.help.visible = false
		game.level.set_power(true)
		for light in game.level.find_children("*", "PixelLight", true, false):
			light.switched_on = true
		await wait(1.0)
		await picture("home_" + career)
	if visits:
		for door: String in Flats.where:
			game._show(Building.place(door))
			await get_tree().process_frame
			if game.level.scene_file_path != Building.place(door) or not game.level.has_node("ToHallway"):
				wrong.append(door + " does not open")
			elif Building.place(Building.ROOMS[door][1]) != game.level.get_node("ToHallway").leads_to:
				wrong.append(door + " leads to the wrong hall")
			elif not game.place_called(Building.place(Building.ROOMS[door][1])).has_node(game.level.get_node("ToHallway").arrive_at):
				wrong.append("nowhere to arrive from " + door)
			if absf(game.level.get_node("ToHallway").position.x - Building.ROOMS[door][3]) > 3.0:
				wrong.append("the door of %s is not where the building thinks" % door)
			for node in game.level.get_children():
				if node is Vent and node.kind != "drop" and absf(node.position.x - Building.VENTS[door][1]) > 3.0:
					wrong.append("the vent of %s is not where the building thinks" % door)
			if Building.CLOSETS.has(door + "_closet"):
				game._show(Building.place(door + "_closet"))
				await get_tree().process_frame
				if game.level.get_node("Exit").leads_to != Building.place(door):
					wrong.append("the closet of %s leads elsewhere" % door)
		game._show(Building.place(Flats.HOME))
		var kept := SaveGame.collect(game)
		var where := Flats.where.duplicate()
		Careers.begin({})
		Careers.begin(JSON.parse_string(JSON.stringify(kept.career)))
		if Careers.chosen != career or Flats.where != where:
			wrong.append("the save forgets who it was: %s %s" % [Careers.chosen, kept.career])
	check("%-12s %s" % [career, "begins at home, %.1f food" % hours if wrong.is_empty() else ", ".join(wrong)], wrong.is_empty())
	game.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func has_papers_on_them() -> bool:
	return Careers.has_papers() and not Careers.has_papers_at_home()
