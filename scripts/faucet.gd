class_name Faucet
extends Interactable
## A tap: E drinks from it, R fills an empty bottle or does whatever `otherwise` does.

## A tank of its own: runs when the mains are off.
@export var own_water := false
@export var otherwise: NodePath
## Where the water leaves the tap and how far it falls, from this node.
@export var falls_from := Vector2.ZERO
@export var falls := 12.0
## Height of the counter the survivor leans over.
@export var counter_y := 240.0

## Far enough that whoever drank here can go on from the same spot.
const REACH := 46.0
## Filling one bottle.
const FILLS := 1.3
const DRINK := {"water": 0.3}
const COLD := Color("a9c6d2")
## What is left in the pipes after the water main broke.
const BROWN := Color("8a6a44")

var _runs := 0.0
## The survivor has seen here what the water looks like now.
var _told := false
var _time := 0.0
## Set while somebody leans over this tap.
var _drinker: Survivor
var _needs: Needs
## E is still held.
var _again := false


func _ready() -> void:
	reach = maxf(reach, REACH)


func prompt() -> String:
	return "Drink from the tap"


func seen_as() -> String:
	return "Tap"


func use(game: Game) -> void:
	if not _turn_on(game, 0.0) or not game.survivor.drink_at(global_position.x + falls_from.x, counter_y):
		return
	_runs = 2.4
	game._chosen = self # not whatever is nearer to where one stands while drinking
	_drinker = game.survivor
	_needs = game.needs
	_drinker.drank.connect(_swallow)


func _swallow() -> void:
	_needs.take(DRINK)
	if _drains(_played(), 1) and _played()._held(KEY_E) > 0.0 and _needs.levels.water < 0.99:
		_again = true


## Walking off before the first swallow gives nothing, now or at the next tap.
func _leave() -> void:
	if _drinker.drank.is_connected(_swallow):
		_drinker.drank.disconnect(_swallow)
	_drinker = null
	_again = false
	_runs = 0.0
	queue_redraw()


func second_prompt() -> String:
	if _bottle():
		return "Fill bottle" if _played().inventory.count("bottle") == 1 else "Fill %d bottles" % _played().inventory.count("bottle")
	var other := get_node_or_null(otherwise) as Interactable # a broken mirror is gone
	return other.prompt() if other else ""


func second_use(game: Game) -> void:
	if _bottle():
		var many := game.inventory.count("bottle")
		if not own_water:
			many = mini(many, _left(game))
		if _turn_on(game, FILLS * many + 0.2):
			game._chosen = self
			game.inventory.fill_all("bottle", "water", many)
			_drains(game, many)
			await game.stand_facing(game.survivor.world_x, FILLS * many)
	elif get_node_or_null(otherwise):
		(get_node(otherwise) as Interactable).use(game)


func _bottle() -> bool:
	var game := _played()
	return game != null and game.inventory.has("bottle")


func _played() -> Game:
	return get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null


func _turn_on(game: Game, seconds: float) -> bool:
	if not own_water and _left(game) <= 0:
		game.say("It coughs. Nothing comes out.")
		return false
	if not own_water and game.blackout.is_brown() and not _told:
		_told = true
		game.say("Brown. That is only what's left in the pipes.")
	_runs = seconds
	return true


## Half-litres that still come out of it.
func _left(game: Game) -> int:
	return game.blackout.left_in(_path(game))


func _path(game: Game) -> String:
	return (get_parent() as Level).scene_file_path if get_parent() is Level else game.level.scene_file_path


## So much was taken. False when that was the last of it.
func _drains(game: Game, many: int) -> bool:
	if own_water:
		return true
	game.blackout.draws(_path(game), many)
	if _left(game) > 0:
		return true
	game.say("That was the last of it.")
	return false


func _process(delta: float) -> void:
	if _again:
		_again = false
		_drinker.sip_again()
		_runs = 2.0
	if _drinker and not _drinker.is_acting():
		_leave()
	if _runs > 0.0:
		_runs -= delta
		_time += delta
		queue_redraw()


func _draw() -> void:
	if _runs <= 0.0:
		return
	var game := _played()
	var color := BROWN if not own_water and game and game.blackout.is_brown() else COLD
	draw_rect(Rect2(falls_from, Vector2(2, falls)), color)
	# Darker drops slide down in it, slowly enough to follow.
	for i in 2:
		var y := fposmod(_time * 14.0 + i * falls / 2.0, falls)
		draw_rect(Rect2(falls_from + Vector2(i, floorf(y)), Vector2(1, 2)), color.darkened(0.25))
	draw_rect(Rect2(falls_from + Vector2(-2, falls), Vector2(6, 1)), color.darkened(0.12))
