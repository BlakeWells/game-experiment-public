class_name RoomDoor
extends Interactable
## A door in the back wall that leads to another place.

## Minutes of pounding that one kick is worth, against boards on the other side.
const KICK_ON_BOARDS := 3.0

@export var where := "Go inside"
@export_file("*.tscn") var leads_to := ""
## Name of the node to arrive at in the other place.
@export var arrive_at := ""
## On a map of somebody's own: a door of metal. Those of this building stand in Building.METAL.
@export var metal := false


## Kicks against a door that was locked with its card or from inside.
var _boot := Kick.new()
var _booted := 0.0


func _init() -> void:
	grab = Vector2(30, 74)


func _process(delta: float) -> void:
	var before := _boot.shaken
	if _boot.update(delta):
		if boards_behind(_played()):
			_land_on_boards(_played())
		else:
			_land_boot(_played())
	if _boot.shaken != before:
		var room := Building.short(leads_to)
		var picture := get_parent().get_node_or_null("Door" + Building.ROOMS[room][0]) as Sprite2D if Building.ROOMS.has(room) else null
		if picture:
			picture.offset.x = _boot.shaken


func _land_boot(game: Game) -> void:
	var room := front_of(game)
	if room == "":
		return
	_booted += Kick.strength(game)
	if _booted < game.building.doors[Building.place(room)]:
		return
	_booted = 0.0
	give_in(game, room)
	game.sounds.play("door_breaks", game, global_position.x, 0.8)
	game.say("It's open. Everyone heard that.")


## Whoever lives in there has boarded up the door: those boards, as long as they hold, or null.
func boards_behind(game: Game) -> Barricade:
	var room := front_of(game)
	if room == "" or Building.short(leads_to) != room or not game.is_loaded(leads_to):
		return null
	var boards := game.place_called(leads_to).get_node_or_null("ToHallway/Barricade") as Barricade
	return boards if boards and boards.is_up() else null


func _land_on_boards(game: Game) -> void:
	var one := game.alife.holder_of(leads_to)
	if boards_behind(game).pound(KICK_ON_BOARDS * Kick.strength(game)):
		game.sounds.play("door_breaks", game, global_position.x, 0.8)
		game.say("It's open. Everyone heard that.")
	if one and one.living and one.place() == leads_to:
		one.living.is_kicked_at()


## The lock is gone for good. From now on only boards or furniture keep anything out.
static func give_in(game: Game, room: String) -> void:
	game.building.doors[Building.place(room)] = 0
	game.building.bolted.erase(room)
	game.mimic._dress_doors()
	if game.building.is_hall(game.level.scene_file_path): # not from inside
		game.alarms.forced(room)


## Boards can be nailed over it when a Barricade is below it in the scene.
func barricade() -> Barricade:
	for node in get_children():
		if node is Barricade:
			return node
	return null


## The apartment whose front door this is, seen from either side, or "".
func front_of(game: Game) -> String:
	if game == null or game.level == null:
		return ""
	var here := Building.short(game.level.scene_file_path)
	var there := Building.short(leads_to)
	for one: Array in [[here, there], [there, here]]:
		if Building.ROOMS.has(one[0]) and Building.ROOMS[one[0]][1] == one[1]:
			return one[0]
	return ""


## Something with a leaf that can be knocked on. A hole, a grille, a window and stairs only lead somewhere, too.
func is_a_door() -> bool:
	return not (self is Vent or self is InnerStairs or self is WeakWall or self is EscapeWindow)


func is_way_through() -> bool:
	return prompt() != "" and not (self is Vent or self is WeakWall)


## Only the front door of an apartment has one, and one looks out through it.
func has_peephole(game: Game) -> bool:
	var room := front_of(game)
	return is_a_door() and room == Building.short(game.level.scene_file_path) and Building.is_apartment(room)


## It sounds like metal and cannot be kicked in. The doors of the stairwells are fire doors.
func is_metal() -> bool:
	if metal or MapLinks.is_stairs(Building.short(leads_to)):
		return true
	var here := Building.short((get_parent() as Level).scene_file_path) if get_parent() is Level else ""
	return MapLinks.is_stairs(here) or Building.is_metal(Building.short(leads_to)) or Building.ROOMS.has(here) and Building.ROOMS[here][1] == Building.short(leads_to) and Building.is_metal(here)


## The same, if it can be locked from here: from inside, or with its card. A broken lock never can.
func locks_room(game: Game) -> String:
	var room := front_of(game)
	var inside := room != "" and leads_to == Building.place(Building.ROOMS[room][1])
	return room if room != "" and (inside or game.inventory.has_card(room)) and game.building.doors[Building.place(room)] > 0 else ""


func prompt() -> String:
	var boards := barricade()
	return "Listen" if boards and boards.is_up() else where


## First the lock, then the boards.
func second_prompt() -> String:
	var game := _played()
	var room := locks_room(game)
	var boards := barricade()
	if game and room == "" and game.breach.is_ready_for(self):
		return MyBreach.WORDS
	if boards_behind(game) and not game.building.bolted.has(front_of(game)) and not (boards and boards.is_up()):
		return "Kick"
	if room == "" and front_of(game) != "" and game.building.bolted.has(front_of(game)):
		return "" if is_metal() else "Kick"
	if room != "" and not game.building.bolted.has(room) and not (boards and boards.is_up()):
		return "Lock the door"
	if boards and boards.outside and room != "" and not boards.is_up() and game.building.bolted.has(room): # its card first
		return "Unlock the door"
	if boards and boards.prompt() != "":
		return boards.prompt()
	return "Unlock the door" if room != "" else super()


func second_use(game: Game) -> void:
	var doing := second_prompt()
	if doing == MyBreach.WORDS:
		game.breach.start(self)
	elif doing == "Kick":
		_boot.start(game, global_position + Vector2(18, 0))
	elif doing in ["Lock the door", "Unlock the door"]:
		_turn_key(game, locks_room(game), doing == "Lock the door")
	elif doing == super.second_prompt():
		super(game)
	elif doing != "":
		barricade().use(game)


func _turn_key(game: Game, room: String, shut: bool) -> void:
	if shut:
		game.building.bolted[room] = true
	else:
		game.building.bolted.erase(room)
	game.sounds.play("locked", game, global_position.x, 0.4)
	game.be_heard(game.survivor.position, 0.08)


func use(game: Game) -> void:
	var boards := barricade()
	if boards and boards.is_up():
		game.say(boards.words())
		return
	var wedge := game.building.boards_outside(game.level.scene_file_path) if game.building.is_hall(leads_to) else null
	if wedge and wedge.is_up():
		game.say("It won't open. Something blocks it from the hall.")
		return
	if is_a_door() and game.actions.blocks_door(game.level) and game.building.is_hall(leads_to):
		game.say("There is furniture in front of it.")
		return
	if game.building.bolted.has(front_of(game)):
		var room := locks_room(game)
		if room == "" and Building.is_apartment(front_of(game)) and CardBreaker.can(game):
			CardBreaker.start(game, global_position + Vector2(18, 0), _turn_key.bind(game, front_of(game), false))
			return
		if room == "":
			game.say(("Locked. Metal, so kicking is no use. I need its card." if is_metal() else "Locked. I need its card.") if Building.is_apartment(front_of(game)) else "I locked that from the inside.")
			game.sounds.play("locked", game, global_position.x, 0.5)
			return
		_turn_key(game, room, false)
	if boards_behind(game):
		game.say("Not locked. Something is wedged against it from inside. Somebody lives in there.")
		game.sounds.play("locked", game, global_position.x, 0.5)
		return
	game.travel(leads_to, arrive_at)


func _played() -> Game:
	return get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null
