class_name DuctRiser
extends Interactable
## Upright tin between the ducts of two floors, seen from its lower or its upper end. Nobody gets up or down there until a
## short rope hangs in it: tied from above or thrown up from below. The mimic never needed one. See Building.RISERS.

const CLIMBS := 3.6
const NOISE := 0.18
const THROWS := 2.4

@export_file("*.tscn") var leads_to := ""
## The duct at its lower end, which is what the rope is remembered by.
@export var shaft := ""
## This is the end up there.
@export var above := false
## Bars across it. Something with thin arms still gets through, people do not.
@export var narrow := false

var _busy := false


func _init() -> void:
	visibility_layer = PixelRenderer.ART
	reach = 30.0


func has_rope() -> bool:
	var game := _played()
	return not narrow and game != null and game.building.duct_ropes.has(shaft)


func _floor_there() -> int:
	return Building.short(leads_to).get_slice("_", 1).to_int()


func prompt() -> String:
	if narrow:
		return "Look down" if above else "Look up"
	if has_rope():
		return ("Climb down to floor %d" if above else "Climb up to floor %d") % _floor_there() + RopeStrength.note(above)
	if _played() and _played().inventory.has("short_rope"):
		return "Tie a short rope to it" if above else "Throw a short rope up"
	return "Look down" if above else "Look up"


func seen_as() -> String:
	if has_rope():
		return "A shaft with a rope in it"
	return "A shaft down to floor %d" % _floor_there() if above else "A shaft up to floor %d" % _floor_there()


func second_prompt() -> String:
	return "Untie the rope" if above and has_rope() else ""


func second_use(game: Game) -> void:
	if second_prompt() == "" or _busy:
		return
	game.building.duct_ropes.erase(shaft)
	var rope: Array[Item] = [Item.new("short_rope")]
	if not game.inventory.take(rope, 0):
		Stash.drop(game.level, rope[0], position.x - 50.0)
	game.sounds.play("soft", game, global_position.x, 0.4)
	queue_redraw()


func use(game: Game) -> void:
	if narrow:
		game.say("Bars across it, bolted from this side. Two of them are bent apart. Not far enough for me." if above else "Bars across it, up there. Two of them are bent apart. Not far enough for me.")
		return
	if has_rope():
		_climb(game)
	elif game.inventory.has("short_rope"):
		_hang(game)
	else:
		game.say("Straight down to the next floor. With a short rope I could get back up, too." if above else "It goes up to the next floor. Smooth tin. With a short rope in it, maybe.")


## In the tin there is no standing up, so hands are busy down there without Game.stand_facing.
static func can_work(game: Game) -> bool:
	return not game.is_between_places() and not game.is_seized() and not game.survivor.is_acting() and not game.survivor.is_hiding()


static func work(game: Game, seconds: float) -> void:
	game._travelling = true
	game.survivor.direction = 0.0
	game.survivor.velocity = 0.0
	await game.get_tree().create_timer(seconds).timeout
	game._travelling = false


func _hang(game: Game) -> void:
	if _busy or not can_work(game):
		return
	_busy = true
	await work(game, (1.2 if above else THROWS) * game.needs.slowness())
	_busy = false
	if game.is_seized() or game.level != get_parent() or not game.inventory.has("short_rope"):
		return
	game.inventory.use_up("short_rope")
	game.building.duct_ropes[shaft] = true
	if above:
		game.sounds.play("soft", game, global_position.x, 0.4)
	else:
		game.sounds.play("grate", game, global_position.x, 0.5)
		game.noise.emit(global_position, 0.3)
		game.say("It caught on something up there. It holds.")
	queue_redraw()


func _climb(game: Game) -> void:
	if _busy or not can_work(game):
		return
	if game.inventory.hands_full:
		game.say("Not with this in my hands.")
		return
	if not RopeStrength.tries(game, above):
		return
	_busy = true
	game.noise.emit(global_position, NOISE)
	game.sounds.play("vent_crawl", game, global_position.x, 0.4)
	await work(game, CLIMBS * (0.6 if above else 1.0) * game.needs.slowness())
	_busy = false
	if game.is_seized() or game.level != get_parent() or not has_rope():
		return
	game.noise.emit(global_position, NOISE)
	game.travel(leads_to, "AtRiser", false)
	if above:
		RopeStrength.land(game)


## From below the rope hangs in the shaft, from above there is only the knot at the edge.
func _draw() -> void:
	if narrow:
		_draw_bars()
	if not has_rope():
		return
	if above:
		draw_rect(Rect2(-22, 2, 26, 2), Color("8d8574"))
		draw_rect(Rect2(2, 0, 5, 5), Color("a39a86"))
		draw_rect(Rect2(3, 5, 3, 9), Color("7d7566"))
		return
	var ends := 36
	for y in range(-150, ends):
		var x := roundf(sin(y * 0.05) * 1.4)
		draw_rect(Rect2(x - 1.0, y, 3, 1), Color("8d8574") if posmod(y, 7) < 5 else Color("6d6659"))
	for y: int in [-126, -96, -66, -36, -6, ends - 4]:
		draw_rect(Rect2(roundf(sin(y * 0.05) * 1.4) - 2.0, y, 5, 4), Color("a39a86"))


func _played() -> Game:
	return get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null


## Two of them bend away from each other in the middle.
func _draw_bars() -> void:
	if above:
		for i in 5:
			draw_rect(Rect2(-24 + i * 12, 2, 2, 14), Color("8b939b"))
			draw_rect(Rect2(-22 + i * 12, 2, 1, 14), Color("3d434c"))
		return
	for i in 5:
		for y in range(-150, -96):
			var bent := roundf(sin((y + 150) / 54.0 * PI) * 4.0) * (-1.0 if i == 2 else (1.0 if i == 3 else 0.0))
			draw_rect(Rect2(-22 + i * 11 + bent, y, 2, 1), Color("8b939b"))
			draw_rect(Rect2(-20 + i * 11 + bent, y, 1, 1), Color("3d434c"))
	draw_rect(Rect2(-26, -98, 54, 3), Color("59636d"))
