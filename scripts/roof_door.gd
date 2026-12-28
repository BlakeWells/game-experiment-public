class_name RoofDoor
extends RoomDoor
## The door between the roof and the room below it, one node on each side. An electric lock holds it, and there is one card
## for that: the police have it. The hacker's breaker gets past the reader too. In maps of one's own it can be held by steel
## straps instead, which come off with a crowbar. Building.roof_open remembers it for both sides: once open, it stays open.

signal opened

const CARD := "roof_card"
## Made by the Hacker. It opens the reader in a close-up of its own.
const BREAKER := "card_breaker"
const BREAKS := "res://scripts/card_breaker.gd"
const READER := preload("res://art/card_reader.png")
const RED := Color("c0503c")
const GREEN := Color("6fae7c")

@export_enum("straps", "card") var kept_by := "straps"
## The straps in the room, seen as long as they hold.
@export var straps: NodePath
## Where the card reader hangs, from the middle of the door.
@export var reader := Vector2.ZERO

## How far each strap has come off, from 0 to 1.
var pried := [0.0, 0.0, 0.0, 0.0]
var _was_sealed := true

var is_sealed: bool:
	get:
		var game := _played()
		return game != null and not game.building.roof_open


func _init() -> void:
	super()
	visibility_layer = PixelRenderer.ART


func prompt() -> String:
	if not is_sealed:
		return super()
	if kept_by == "card":
		return "Hold the roof card to the reader" if _has(CARD) else ("Break the card reader" if _has(BREAKER) else "Try the door")
	return "Pry it open" if _has("crowbar") else "Try the door"


func seen_as() -> String:
	if is_sealed:
		return "A steel door with a card lock" if kept_by == "card" else "A steel door, strapped shut"
	return "The door to the roof" if Building.short(leads_to) == "roof" else "The way inside"


func second_prompt() -> String:
	return "" if is_sealed else super()


func use(game: Game) -> void:
	if not is_sealed:
		super(game)
	elif kept_by == "card":
		_try_card(game)
	elif _has("crowbar"):
		var work := PryWork.new()
		work.at = global_position
		work.off = pried
		work.on_done = _come_off.bind(game)
		if not Handwork.start(game, work, [{clip = "to_back", time = 0.35, back = 4.0, hold = true}]):
			work.free()
	else:
		_rattle(game)
		game.say("Steel straps, bolted into the wall. Bare hands do nothing. A crowbar would.")


func _try_card(game: Game) -> void:
	if _has(CARD):
		game.sounds.play("beep", game, global_position.x, 0.5)
		open_up()
		game.say("Green. It's open, and it stays open.")
	elif _has(BREAKER) and ResourceLoader.exists(BREAKS):
		(load(BREAKS) as GDScript).call("start", game, global_position + reader, func() -> void: open_up())
	else:
		_rattle(game)
		game.say("It wants a card. The frame is steel, a crowbar would only scratch it." if _has("crowbar") else "It wants a card. The police had one, up here everybody knew that.")


func _rattle(game: Game) -> void:
	game.sounds.play("locked", game, global_position.x, 0.5)
	game.be_heard(game.survivor.position, 0.15)


func _come_off(game: Game) -> void:
	open_up()
	game.say("It's open.")


## `by_force` is somebody breaking through, which the whole floor hears.
func open_up(by_force := false) -> void:
	var game := _played()
	if game == null or game.building.roof_open:
		return
	game.building.roof_open = true
	if by_force:
		if game.level == get_parent():
			game.sounds.play("door_breaks", game, global_position.x, 0.9)
			game.noise_meter.add(1.0)
		game.mimic.hear((get_parent() as Level).scene_file_path, position.x, 1.0, true)
	opened.emit()


func _has(what: String) -> bool:
	var game := _played()
	return game != null and game.inventory.has(what)


func _process(delta: float) -> void:
	super(delta)
	if straps:
		(get_node(straps) as CanvasItem).visible = is_sealed
	if is_sealed != _was_sealed:
		_was_sealed = is_sealed
		queue_redraw()


func _draw() -> void:
	if kept_by != "card":
		return
	draw_texture(READER, reader - Vector2(7, 12))
	draw_rect(Rect2(reader + Vector2(-3, -3), Vector2(6, 1)), RED if is_sealed else GREEN)
