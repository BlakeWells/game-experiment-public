extends Node
## Development only: every way from one place to the next, with every career at home and the flats dealt anew each time.
## Whoever comes through a door stands in front of the door that leads back, and that is where the front door is drawn.

func _ready() -> void:
	SaveGame.file = "user://ways_test.save"
	Menu.shown = true
	var good := 0
	var wrong := 0
	for career: String in Careers.PLAYED:
		SaveGame.forget(SaveGame.file)
		Careers.next = {chosen = career, woman = false, look = {}, seed = 40 + Careers.ORDER.find(career)}
		var game: Game = load("res://scenes/main.tscn").instantiate()
		add_child(game)
		if Careers.chosen != career or Flats.where[Flats.HOME] != Flats.flat_of(career):
			print("WRONG %s is not at home" % career)
			wrong += 1
		await get_tree().process_frame
		await get_tree().process_frame
		game.mimic.set_process(false)
		game.set_process(false)
		var places := ["hallway"]
		for room: String in Building.ROOMS:
			for one: String in [room, Building.ROOMS[room][1]]:
				if not one in places and Flats.exists(Building.place(one)):
					places.append(one)
		for one: String in Building.CLOSETS.keys() + Building.UPSTAIRS.keys():
			if not one in places and Flats.exists(Building.place(one)):
				places.append(one)
		for here: String in places:
			var level := game.place_called(Building.place(here))
			for node in level.get_children():
				if not node is RoomDoor or node is InnerStairs or node.leads_to == "":
					continue
				var there: String = Building.short(node.leads_to)
				if not Flats.exists(node.leads_to):
					print("WRONG %s %s.%s leads to nothing: %s" % [career, here, node.name, there])
					wrong += 1
					continue
				var to := game.place_called(node.leads_to)
				var mark := to.get_node_or_null(NodePath(node.arrive_at)) as Node2D
				var x: float = mark.position.x if mark else -1.0
				var back := to.get_children().filter(func(n: Node) -> bool: return (n is RoomDoor or n is Closet) and Building.short(n.leads_to) == here and absf(n.position.x - x) < 14.0)
				var front := to.get_node_or_null("FrontDoor") as Sprite2D
				if node.is_a_door() and front and not here in Building.CLOSETS and not Building.UPSTAIRS.has(here) and absf(front.position.x + 29.0 - x) > 10.0:
					back.clear()
				if mark == null or back.is_empty():
					print("WRONG %s %s.%s -> %s (%s) mark %s at %.0f" % [career, here, node.name, there, Flats.file_of(there), node.arrive_at, x])
					wrong += 1
				else:
					good += 1
		game.queue_free()
		await get_tree().process_frame
	print("ok %d ways lead where they should" % good if wrong == 0 else "WRONG %d ways of %d" % [wrong, good + wrong])
	SaveGame.forget(SaveGame.file)
	get_tree().quit()
