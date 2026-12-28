class_name Vent
extends RoomDoor
## A grille of the ventilation, in a room or in the duct behind the rooms. A loose one gives way to a kick, which
## everyone hears. A tight one has to be unscrewed, by hand: see ScrewWork. From inside the duct one kick opens either. A few are welded shut:
## only a crowbar gets those open, from both sides, see VentPryWork. Shafts in the floor of the duct lead down
## and only down. Whether a grille is off is remembered in Building.vents_open, for both of its sides.

## Crawling in and out is not quiet either.
const CRAWL_NOISE := 0.47
const FALL_NOISE := 0.7
## Kicks that a loose grille takes.
const KICKS := 2.0
## Seconds before the feet land, from inside.
const KICK_OUT := 0.45

## The room it belongs to, by its short name.
@export var room := ""
## "loose", "tight", "blocked", "open" or "drop". Of the first three only until it is off.
@export var kind := "loose"
## The grille, which shakes and goes missing.
@export var grille: NodePath

var _kick := Kick.new()
var _kicked := 0.0
var _with: Game
var _busy := false


func _init() -> void:
	super()
	grab = Vector2(30, 20)
	reach = 30.0


## Each time the place comes on screen: it may have been torn off while nobody was here.
func _enter_tree() -> void:
	super() # else nobody can choose it
	if is_node_ready():
		_show()


func _ready() -> void:
	_show()


func is_off() -> bool:
	var game := _played()
	if game != null and game.building.vents_sealed.has(room):
		return false
	return _kind() == "open" or game != null and game.building.vents_open.has(room)


## Welded by the survivor or from the start is the same.
func _kind() -> String:
	var game := _played()
	return "blocked" if kind != "drop" and game != null and game.building.vents_sealed.has(room) else kind


func _has_rope() -> bool:
	return _played().building.shafts.has(room)


## Whoever cannot hold on to it still gets down there the way it goes without one.
func _takes_rope() -> bool:
	return _has_rope() and RopeStrength.can(true)


## Where the opening is, in the room.
func middle_of_grille() -> Vector2:
	var picture := get_node_or_null(grille) as Sprite2D
	if picture == null:
		return position
	return picture.position + picture.offset + (Vector2.ZERO if picture.centered else picture.texture.get_size() / 2.0)


func _in_duct() -> bool:
	return get_parent() is Level and (get_parent() as Level).low


func prompt() -> String:
	if _kind() == "drop":
		return "Climb down the rope" + RopeStrength.note(true) if _takes_rope() else "Drop down the shaft"
	if is_off():
		return "Climb out" if _in_duct() else ("Crawl into the vent" if Building.has_low_vent(room) else "Climb into the vent")
	if _can_pry():
		return "Pry the bars off"
	if _kind() != "blocked" and _in_duct():
		return "Kick it out"
	if _kind() != "blocked":
		if _tool() != "":
			return "Unscrew the grille"
		if _kind() == "loose":
			return "Work the last screw loose"
	return "Try the grille"


func seen_as() -> String:
	if _kind() == "drop":
		return "A shaft with a rope in it" if _has_rope() else "A shaft. Too steep to climb back up without a rope."
	if is_off():
		return "An open vent"
	return {"loose": "A loose grille", "tight": "A grille, screwed tight", "blocked": "A grille, welded shut"}.get(_kind(), "A vent")


func second_prompt() -> String:
	if kind == "drop":
		if _has_rope():
			return "Untie the rope"
		return "Tie a short rope to it" if _played().inventory.has("short_rope") else ""
	return "Kick it in" if _kind() == "loose" and not is_off() and not _in_duct() else ""


func second_use(game: Game) -> void:
	if second_prompt() == "":
		return
	if kind == "drop":
		_tie(game)
		return
	_with = game
	_kick.start(game, global_position)


func use(game: Game) -> void:
	if kind == "drop" and _takes_rope():
		game.noise.emit(global_position, Shaft.NOISE)
		game.sounds.play("vent_crawl", game, global_position.x, 0.4)
		game.travel(leads_to, arrive_at, false)
		RopeStrength.land(game)
	elif kind == "drop":
		game.travel(leads_to, arrive_at)
		game.say("No way back up from here.")
		game.fall_into(FALL_NOISE)
	elif is_off():
		game.noise.emit(global_position, CRAWL_NOISE * Careers.much("vents"))
		game.sounds.play("vent_crawl", game, global_position.x, 0.6)
		game.travel(leads_to, arrive_at)
	elif _can_pry():
		_pry(game)
	elif _kind() == "blocked":
		game.say("I welded that myself. It will hold, as long as nothing knows that I am in here." if game.building.vents_sealed.has(room) else "Welded shut. Hands do nothing. A crowbar might, and everybody would hear.")
	elif _in_duct():
		_kick_out(game)
	elif (_tool() != "" or _kind() == "loose"):
		_unscrew(game)
	elif _kind() == "loose":
		game.say("One screw left, and it wobbles. A kick would do it. Everyone would hear.")
	else:
		game.say("Four tight screws. A screwdriver would do. Or a strip of metal, if I am careful.")


## What somebody else welded was done in a hurry. The survivor's own plate holds.
func _can_pry() -> bool:
	return _kind() == "blocked" and not _played().building.vents_sealed.has(room) and _played().inventory.has("crowbar")


## One bar after the other. Those that are off stay off.
func _pry(game: Game) -> void:
	var work := VentPryWork.new()
	var posture := []
	if not _in_duct(): # nobody stands up in there
		work.at = global_position
		posture = [{clip = "to_back", time = 0.35, back = 4.0, hold = true}]
	work.off = game.building.screws.get_or_add(room, [0.0, 0.0, 0.0, 0.0])
	work.on_done = _take_off.bind(game)
	if not Handwork.start(game, work, posture):
		work.free()


## With both feet, from inside. The screws are not made for that, so once is enough.
func _kick_out(game: Game) -> void:
	if _busy or not DuctRiser.can_work(game):
		return
	_busy = true
	await DuctRiser.work(game, KICK_OUT)
	_busy = false
	if game.is_seized() or game.level != get_parent() or is_off():
		return
	game.noise_meter.add(Kick.NOISE)
	game.sounds.play("kick", game, global_position.x, 0.9)
	game.building.burst_vent(room)
	game.noise.emit(global_position, Kick.NOISE)


func _tie(game: Game) -> void:
	if _has_rope():
		game.building.shafts.erase(room)
		var rope: Array[Item] = [Item.new("short_rope")]
		if not game.inventory.take(rope, 0):
			Stash.drop(game.level, rope[0], position.x)
	else:
		game.inventory.use_up("short_rope")
		game.building.shafts[room] = true
	game.sounds.play("soft", game, global_position.x, 0.4)
	queue_redraw()


## The knot of the rope, round the edge of the shaft.
func _draw() -> void:
	if kind == "drop" and _played() and _has_rope():
		draw_rect(Rect2(-22, 2, 26, 2), Color("8d8574"))
		draw_rect(Rect2(2, 0, 5, 5), Color("a39a86"))
		draw_rect(Rect2(3, 5, 3, 9), Color("7d7566"))


## A plate over it, welded by hand. Nothing gets through that any more, the survivor neither.
func weld(game: Game) -> void:
	var missing := weld_needs(game)
	if missing:
		game.say(missing)
		return
	var work := WeldWork.new()
	work.at = global_position
	work.on_done = _seal.bind(game)
	if not Handwork.start(game, work, [{clip = "to_back", time = 0.35, back = 4.0, hold = true}]):
		work.free()


static func weld_needs(game: Game) -> String:
	var bag := game.inventory
	if bag.hands[0] == null or bag.hands[0].id != "welder":
		return "I need the welder in both hands."
	if not bag.worn.any(func(item: Item) -> bool: return item != null and item.id == "welding_mask"):
		return "Not without a welding mask. I like my eyes."
	return "" if bag.has("scrap_metal") else "I need a piece of metal to weld over it."


func _seal(game: Game) -> void:
	game.inventory.use_up("scrap_metal")
	game.building.vents_open.erase(room)
	game.building.vents_sealed[room] = true
	for node: Node in game.place_called(leads_to).get_children():
		if node is Vent:
			node._show()
	_show()
	game.say("That holds. Nothing comes through there again.")


func _give(game: Game) -> void:
	_kicked += Kick.strength(game)
	if _kicked >= KICKS:
		game.building.burst_vent(room)
		game.noise.emit(global_position, 1.0)


## Off for good.
func fly_off() -> void:
	var game := _played()
	if game and game.level == get_parent():
		game.sounds.play("vent_breaks", game, global_position.x, 0.9)
	_show()


func _process(delta: float) -> void:
	if _kick.update(delta):
		_give(_with)
	var picture := get_node_or_null(grille) as Sprite2D if grille else null
	if picture:
		picture.offset.x = _kick.shaken


## The best thing to turn screws with, or "" for bare fingers.
func _tool() -> String:
	var bag := _played().inventory
	return bag.driver() if bag.driver() else ("scrap_metal" if bag.has("scrap_metal") else "")


## The screws come out one by one, by hand. Those that are out stay out.
func _unscrew(game: Game) -> void:
	var work := ScrewWork.new()
	work.at = global_position
	work.tool = _tool()
	var left: Array = [1.0, 0.0, 1.0, 1.0] if _kind() == "loose" else [0.0, 0.0, 0.0, 0.0]
	work.out = game.building.screws.get_or_add(room, left)
	work.on_done = _take_off.bind(game)
	if not Handwork.start(game, work, [{clip = "to_back", time = 0.35, back = 4.0, hold = true}]):
		work.free()


func _take_off(game: Game) -> void:
	game.building.vents_open[room] = true
	for node: Node in game.place_called(leads_to).get_children(): # the other side of the same hole
		if node is Vent:
			node._show()
	_show()


func _show() -> void:
	if grille:
		(get_node(grille) as Sprite2D).texture = load("res://art/vent_open.png" if is_off() else {"blocked": "res://art/vent_blocked.png"}.get(_kind(), "res://art/vent.png"))
