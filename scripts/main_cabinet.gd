class_name MainCabinet
extends Interactable
## One of the three cabinets in the main electrical room, see MainPower. Torn open it can be repaired by hand (CabinetWork), with
## a piece of electrical scrap. Dents only have to be looked at.

const PICTURES := [preload("res://art/main_cabinet.png"), preload("res://art/main_cabinet_beaten.png"), preload("res://art/main_cabinet_broken.png")]
const PART := "electric_scrap"
const SPARKS := 9
const SPARKS_LAST := 0.8
## Its two lamps, from the middle of the picture.
const LAMPS := [Vector2(-50, -60), Vector2(-46, -60)]

## Which of MainPower.CABINETS it is.
@export_range(0, 2) var number := 0

var _sparks: Array[Vector2] = []
var _time := 0.0
var _glow := GlowDots.new()


func _init() -> void:
	grab = Vector2(54, 74)
	visibility_layer = PixelRenderer.ART


func _ready() -> void:
	add_child(_glow)


func _find_game() -> Game:
	return get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null


func is_broken() -> bool:
	var game := _find_game()
	return game != null and game.mains.is_broken(number)


func prompt() -> String:
	return "Repair the cabinet" if is_broken() else "Look at the cabinet"


func seen_as() -> String:
	return "Cabinet, floors %s. %s" % [MainPower.floors_of(number), "Torn open." if is_broken() else "It hums."]


func use(game: Game) -> void:
	var floors := MainPower.floors_of(number)
	if not is_broken():
		game.say("Floors %s hang on this one. %s" % [floors, "Something has beaten on it. It still works." if game.mains.blows[number] else "It hums."])
		return
	if not game.inventory.has(PART):
		game.say("Torn open. Floors %s hang on this. I need electrical scrap." % floors)
		return
	var work := CabinetWork.new()
	work.at = global_position
	work.on_done = _is_mended.bind(game)
	if not Handwork.start(game, work, [{clip = "to_back", time = 0.35, back = 4.0, hold = true}]):
		work.free()


func _is_mended(game: Game) -> void:
	if not is_broken() or not game.inventory.has(PART):
		return
	game.inventory.use_up(PART)
	game.clock.advance(0.3)
	game.mains.mend(number)
	game.say("That should hold. Floors %s." % MainPower.floors_of(number))


## Its picture follows what MainPower knows.
func change(sparks: bool) -> void:
	if sparks:
		_time = SPARKS_LAST
		_sparks.clear()
		for i in SPARKS:
			_sparks.append(Vector2(randf_range(-80, 80), randf_range(-90, 10)))
	queue_redraw()


## Single pixels that fall and only ever get darker.
func _process(delta: float) -> void:
	if _time <= 0.0:
		return
	_time = maxf(0.0, _time - delta)
	var gone := SPARKS_LAST - _time
	var dots := []
	for way in _sparks:
		dots.append([Rect2((way * gone + Vector2(0, 160.0 * gone * gone)).floor(), Vector2.ONE), Color(0.95, 0.72, 0.4, _time / SPARKS_LAST)])
	_glow.put(dots if _time > 0.0 else [])


func _draw() -> void:
	var game := _find_game()
	var had: int = game.mains.blows[number] if game else 0
	var picture: Texture2D = PICTURES[2 if had >= MainPower.BLOWS else (1 if had >= MainPower.BEATEN else 0)]
	draw_texture(picture, -(picture.get_size() / 2.0).floor())


func _enter_tree() -> void:
	super()
	queue_redraw()
