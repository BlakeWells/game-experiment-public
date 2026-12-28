class_name HighVent
extends Interactable
## A grille too high to reach, or the same hole seen from above. A grappling hook thrown at it catches, and from then on
## a rope hangs there that anything can climb. From above the rope can be pulled up and let down again.

const CLIMBS := 5.0
const NOISE := 0.25
const RATTLES := 0.6
## How near to its middle a thrown hook has to come.
const CATCHES := 26.0
const ROPE := [Color("bdb49c"), Color("857d6a"), Color("d6cdb4")]
## Where the rope ends, above the floor.
const ENDS := 26.0

@export_file("*.tscn") var leads_to := ""
@export var arrive_at := ""
## This is the end up there.
@export var above := false

var _busy := false


func _init() -> void:
	visibility_layer = PixelRenderer.ART


func is_hooked() -> bool:
	var game := _played()
	return game != null and game.building.hook_up


func prompt() -> String:
	if is_hooked():
		return ("Climb down the rope" if above else "Climb the rope") + RopeStrength.note(above)
	if above:
		return "Let the rope down" if _has_hook() else "Look down"
	return "Ready the grappling hook" if _has_hook() else "Look up"


func seen_as() -> String:
	if is_hooked():
		return "A rope, and it holds"
	return "A hole in the floor. Too deep to jump." if above else "A grille, far up. Behind it is the construction site."


func second_prompt() -> String:
	return "Pull the rope up" if above and is_hooked() else ""


func second_use(game: Game) -> void:
	if second_prompt() == "":
		return
	var hook: Array[Item] = [Item.new("grappling_hook")]
	game.building.hook_up = false
	if not game.inventory.take(hook, 0):
		Stash.drop(game.level, hook[0], position.x + 40.0)
	game.sounds.play("cloth", game, global_position.x, 0.5)
	game.say("Nothing comes up here now. And I have the way down with me.")


func use(game: Game) -> void:
	if is_hooked():
		_climb(game)
	elif not _has_hook():
		game.say("It goes straight down. I need the rope." if above else "Too high, and nothing to stand on. A hook on a rope could catch in that grille.")
	elif above:
		game.inventory.use_up("grappling_hook")
		catch(game)
	else:
		game.throwing.ready_up(game.inventory.find("grappling_hook"))
		game.say("Hold the left mouse button, aim at the grille, let go.")


## Where the hook has to go.
func mark() -> Vector2:
	return global_position + mark_at


func can_catch(at: Vector2) -> bool:
	return not above and not is_hooked() and at.distance_to(mark()) <= CATCHES


func catch(game: Game) -> void:
	game.building.hook_up = true
	game.sounds.play("grate", game, global_position.x, 0.7)
	game.noise_meter.add(RATTLES)
	game.noise.emit(global_position, RATTLES)
	game.say("It holds. Now anything can climb that." if not above else "Down it goes.")


func _climb(game: Game) -> void:
	if _busy or not game.survivor.is_free():
		return
	if game.inventory.hands_full:
		game.say("Not with this in my hands.")
		return
	if not RopeStrength.tries(game, above):
		return
	_busy = true
	game.noise.emit(global_position, NOISE)
	game.sounds.play("cloth", game, global_position.x, 0.5)
	await game.stand_facing(position.x, CLIMBS * (0.6 if above else 1.0) * game.needs.slowness())
	_busy = false
	if game.is_seized() or game.level != get_parent() or not is_hooked():
		return
	game.sounds.play("vent_crawl", game, global_position.x, 0.4)
	game.travel(leads_to, arrive_at, false)
	if above:
		RopeStrength.land(game)


func _has_hook() -> bool:
	var game := _played()
	return game != null and game.inventory.has("grappling_hook")


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not is_hooked():
		return
	var top := mark_at.y + 4.0
	if above: # over the edge, and round the leg of the grille
		draw_rect(Rect2(-32, -2, 34, 2), ROPE[0])
		draw_rect(Rect2(0, -4, 6, 6), ROPE[2])
		draw_rect(Rect2(2, 2, 3, 26), ROPE[1])
		return
	var long := Stash.FLOOR - ENDS - position.y - top
	for prong: float in [-6.0, 0.0, 6.0]: # the hook in the bars
		draw_rect(Rect2(prong - 1.0, top - 9.0, 2, 8), Color("6b7577"))
	draw_rect(Rect2(-7, top - 2.0, 14, 3), Color("59605f"))
	for i in int(long):
		var x := roundf(sin(i * 0.03) * 1.6)
		draw_rect(Rect2(x - 2.0, top + i, 4, 1), ROPE[0] if i % 7 < 5 else ROPE[1])
		if i % 34 == 20:
			draw_rect(Rect2(x - 3.0, top + i, 6, 4), ROPE[2])


func _played() -> Game:
	return get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null
