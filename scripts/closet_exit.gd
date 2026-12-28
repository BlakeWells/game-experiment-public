class_name ClosetExit
extends RoomDoor
## The louvred door of a closet, from inside. The slats let one look out.


func seen_as() -> String:
	return "The closet door"


func second_prompt() -> String:
	return "Look through the slats"


func second_use(game: Game) -> void:
	if not game.survivor.is_free():
		return
	await game.stand_facing(position.x, 0.8)
	if game.is_seized() or game.level != get_parent():
		return
	var mimic := game.mimic
	if mimic.state != Mimic.State.AWAY and mimic.place == leads_to:
		var way: Array = game.building.ways(leads_to).filter(func(one: Array) -> bool: return one[0] == game.level.scene_file_path)[0]
		var far := absf(mimic.x - way[1])
		game.needs.take({"sanity": -0.05 if far < 120.0 else -0.02})
		game.say("It stands right in front of the slats." if far < 70.0 else ("It is close. Something long moves past the gap." if far < 260.0 else "It is in the room. At the far end, I think."))
	elif game.building.has_power(leads_to) and game.place_called(leads_to).get_children().any(func(node: Node) -> bool: return node is PixelLight and node.kind == PixelLight.Kind.LAMP and node.switched_on):
		game.say("The room is empty. The light is on.")
	else:
		game.say("Dark out there. Nothing moves.")
