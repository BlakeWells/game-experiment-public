class_name Police
extends RefCounted
## Officers of the NYPD who hold the security checkpoint on floor 20. Who they are stands in maps/factions.json, under the
## roster of "police": each entry says under "is" what a person of the map would say (see Folk.DATA). What they do with a day
## are the ways "patrols" and "guards" in Living.WAYS, how they decide is in Duty, what they can do in DeedsOfPolice, whom they
## take along in Custody, and what they say in PoliceTalk.

const SIDE := "police"
## Where they are posted.
const FLOOR := 20
## What somebody gets who brings them a signal flare, once.
const THANKS := ["shotgun:8", "shells_12:4"]
## What lies in the drawers of their checkpoint when the game begins, on top of what each of them carries: food and water for
## three of them and three days, see Person.A_DAY.
const SUPPLIES := {"mre": 7, "beans": 4, "noodles": 3, "water": 14, "medkit": 7}
## Where they hung a note about their checkpoint before the furniture went onto the stairs.
const FIRST_NOTES := ["stairs_21", "hall_21_south", "stairs_23", "hall_24_west"]
## No floor gets more of them than that.
const NOTES_EACH := 2

## Short name of the checkpoint, or "" on a map without one.
static func post() -> String:
	var room: String = Building.POLICE_POST[0]
	return room if Building.ROOMS.has(room) and Flats.exists(Building.place(room)) else ""


## Their entries for Alife.add. Like the residents they are only in games that were dealt, and in a place that has the checkpoint.
static func for_this_game() -> Array:
	return roster() if Flats.seed_now != 0 and not GameMap.is_own() else []


static func roster() -> Array:
	var at := post()
	var group: Dictionary = Factions.read().factions.get(SIDE, {})
	if at == "":
		return []
	return group.get("roster", []).filter(func(one: Dictionary) -> bool: return one.has("is")).map(func(one: Dictionary) -> Dictionary:
		return one["is"].merged({id = one.id, name = one.name, faction = SIDE, home = at}))


# --- their notes on the walls, for whoever comes by: where they are, and that anybody can come ------------------------------------

static func first_notes(game: Game) -> void:
	if for_this_game().is_empty():
		return
	for room: String in FIRST_NOTES:
		var place := Building.place(room)
		game.left_notes.put(_note(place, note_spot(game, place), PoliceTalk.FIRST_NOTE.format({room = _where(game, post())}), post()))


## One that says where they live now. What it said there before comes down.
static func hang_note(game: Game, by: Person, place: String) -> void:
	var home := game.alife.ascent.home()
	var words: String = PoliceTalk.WALL_NOTES.pick_random().format({room = _where(game, home)})
	if home == post():
		words += "\n" + PoliceTalk.WALL_STAIRS
	elif game.alife.ascent.has_begun():
		words += "\n" + PoliceTalk.WALL_MOVES
	game.left_notes.take_down(SIDE, place)
	var one := _note(place, note_spot(game, place), game.left_notes.signed(words, "%s, NYPD" % by.called), home)
	game.left_notes.leave(one.by, one.place, one.x, one.title, one.text, one.tells, one.leads_to)


## "the checkpoint on floor 20, north hall", or the number of the flat where they stay on their way up.
static func _where(game: Game, room: String) -> String:
	return "the checkpoint on " + game.left_notes.hall_words(Building.place(Building.ROOMS[room][1])) if room == post() else game.left_notes.room_words(room)


static func _note(place: String, x: float, text: String, leads_to: String) -> Dictionary:
	return {by = SIDE, place = place, x = x, title = PoliceTalk.WALL_TITLE, text = text, tells = ["police"], leads_to = leads_to}


## Whether a note in this place says where they live now.
static func has_note(game: Game, place: String) -> bool:
	return game.left_notes.all.any(func(one: Dictionary) -> bool: return one.by == SIDE and one.place == place and one.leads_to == game.alife.ascent.home())


## Beside the door between a hall and the stairs, where everybody comes by. In other halls beside the first door of a flat.
static func note_spot(game: Game, place: String) -> float:
	var short := Building.short(place)
	for door: Node in game.place_called(place).get_children():
		if door is RoomDoor and (short.begins_with("stairs") or "/stairs" in door.leads_to):
			return door.position.x - LeftNotes.BESIDE
	for room: String in Building.ROOMS:
		if Building.ROOMS[room][1] == short:
			return LeftNotes.beside_door(room)[1]
	return game.building.width(place) / 2.0


# --- what they live on ----------------------------------------------------------------------------------------------------------

## The room with the shelves and the gun safe, behind the rooms they live in. On maps that have none it is the post itself.
static func storage() -> String:
	var room := Building.place(Building.NYPD.storage)
	return room if post() == Building.POLICE_POST[0] and Flats.exists(room) else Building.place(post())


## Once, before anybody has been in there.
static func fill_storage(game: Game) -> void:
	if for_this_game().is_empty():
		return
	var all := game.place_called(storage()).get_children().filter(func(node: Node) -> bool: return node is Stash and not node is Corpse and not node.on_floor and node.name != &"Evidence")
	all.sort_custom(func(a: Stash, b: Stash) -> bool: return a.name == &"Storage" and b.name != &"Storage")
	var things := []
	for id: String in SUPPLIES:
		for i in SUPPLIES[id]:
			things.append(id)
	for drawer: Stash in all:
		drawer._fill()
		while things and null in drawer.items:
			drawer.items[drawer.items.find(null)] = Item.new(things.pop_front())
		drawer.changed()


## In front of the gun safe.
static func safe_at(game: Game) -> float:
	for node: Node in game.place_called(storage()).get_children():
		if node.name.begins_with("GunSafe"):
			return node.position.x + 30.0
	return game.building.width(storage()) / 2.0
