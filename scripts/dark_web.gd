class_name DarkWeb
extends Interactable
## What the parasites spin across a hall or around a grille. Some of it hangs behind and some before whoever goes through, it lies
## around them, and like all that is of the Mimic it slips out of place now and then, see web.gdshader. How it looks is in WebArt,
## where they are and what they do in Webs.

## The look that they have, one of WebArt.STYLES.
const LOOK := "veil"
const WIDE := 170
## It goes a little below the edge of the floor.
const BELOW := 6.0
const ROUND := Vector2i(96, 76)

static var look := LOOK
## Those that were painted before: a room shows the same ones again when somebody comes back.
static var _painted := {}
const KEEPS := 24

## How much of it is left, from 0 to 1.
var whole := 1.0
## Whoever is in it: how far from its middle, or INF.
var caught_at := INF
var kind := "curtain"
## What Webs knows of it.
var web := {}
var _layers: Array[Sprite2D] = []
var _wide := 0
## Painting takes an eighth of a second, too long for one frame, so another thread does it.
var _task := -1
var _art := []
var _key := []
var _time := 0.0
var _caught := 0.0


## `height` is from the ceiling to the floor. A round one has its middle where it stands.
func _init(its_seed := 0, height := 231.0, its_kind := "curtain") -> void:
	kind = its_kind
	reach = 44.0
	mark_at = Vector2(0, -110) if kind == "curtain" else Vector2.ZERO
	label_at = mark_at + Vector2(0, -20)
	grab = Vector2(34, 90) if kind == "curtain" else Vector2(30, 24)
	_time = fposmod(its_seed * 0.37, 9.0)
	var size := Vector2i(WIDE, int(height + BELOW)) if kind == "curtain" else ROUND
	_wide = size.x
	_key = [look, its_seed, size]
	for i in 2:
		var picture := Sprite2D.new()
		picture.visibility_layer = PixelRenderer.ART
		picture.position = Vector2(0, BELOW - size.y / 2.0) if kind == "curtain" else Vector2.ZERO
		picture.z_as_relative = false
		picture.z_index = 2 * i if kind == "curtain" else 0
		var its_look := ShaderMaterial.new()
		its_look.shader = preload("res://shaders/web.gdshader")
		picture.material = its_look
		add_child(picture)
		_layers.append(picture)
	if _painted.has(_key):
		_hang_up(_painted[_key])
	else:
		_task = WorkerThreadPool.add_task(_paint.bind(look, its_seed, size))


func _paint(style: String, its_seed: int, size: Vector2i) -> void:
	_art = WebArt.paint(style, its_seed, size.x, size.y)


func _hang_up(pictures: Array) -> void:
	for i in _layers.size():
		_layers[i].texture = pictures[i]


## Takes over what the other thread has painted. With `waits` it is there afterwards in any case.
func take_picture(waits := false) -> void:
	if _task < 0 or not waits and not WorkerThreadPool.is_task_completed(_task):
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	var pictures := _art.map(func(art: Image) -> ImageTexture: return ImageTexture.create_from_image(art))
	_art = []
	if _painted.size() >= KEEPS:
		_painted.erase(_painted.keys()[0])
	_painted[_key] = pictures
	_hang_up(pictures)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _task >= 0: # it must not paint for somebody who is gone
		WorkerThreadPool.wait_for_task_completion(_task)


func is_known() -> bool:
	return not web.is_empty() and whole > 0.3


func prompt() -> String:
	return "Tear it down" if is_known() else ""


func seen_as() -> String:
	return "A black web. It twitches when I come near" if is_known() else ""


func use(game: Game) -> void:
	if not game.survivor.is_free() or not is_known():
		return
	var webs := game.parasites.webs
	var blade := Parasites.BLADES.any(func(id: String) -> bool: return game.inventory.has(id))
	var takes := (Webs.TEAR_BLADE if blade else Webs.TEAR) * game.needs.slowness()
	game.stand_facing(game.survivor.world_x, takes)
	for i in 6: # strand by strand
		await get_tree().create_timer(takes / 6.0).timeout
		if game.is_seized() or game.level != get_parent() or not webs.all.has(web):
			return
		web.whole = 0.99 - (i + 1) / 6.0
		game.sounds.play("cloth", game, global_position.x, 0.5)
		game.noise.emit(game.survivor.position, 0.3)
	webs.remove(web)


func live(delta: float) -> void:
	take_picture()
	_time += delta
	_caught = move_toward(_caught, 0.0 if caught_at == INF else 1.0, delta * 4.0)
	for picture in _layers:
		var its_look := picture.material as ShaderMaterial
		its_look.set_shader_parameter("time", _time)
		its_look.set_shader_parameter("whole", whole)
		its_look.set_shader_parameter("glitch", PixelLight.restless)
		its_look.set_shader_parameter("pushed", _caught)
		if caught_at != INF:
			its_look.set_shader_parameter("caught", caught_at + _wide / 2.0)
