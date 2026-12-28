class_name WeakWall
extends RoomDoor
## A thin wall between two apartments. An axe makes a hole in it, which then works like a door. The wall in the
## other place opens with it. What has been done stays done.

signal opened

const PICTURES := 4
const SIZE := Vector2i(64, 92)
const DUST := 7

## What gets through, and how fast compared with an axe.
const TOOLS := {"fire_axe": 1.0, "crowbar": 0.45}

## Game minutes of chopping.
@export var minutes := 10.0
@export_file("*.tscn") var twin_place := ""
## Name of the wall in that place.
@export var twin_name := ""

## From 0 to 1.
var done := 0.0
var _work := Work.new()
var _game: Game
var _dust: Array = []
static var _holes: Array[Texture2D] = []


func _init() -> void:
	grab = Vector2(32, 44)
	where = "Climb through"
	reach = Work.CHOP.arm + 10.0
	visibility_layer = PixelRenderer.ART


func is_open() -> bool:
	return done >= 1.0


## A door beside it comes first, until there is an axe in the bag.
func distance_from(x: float) -> float:
	var game := get_tree().get_first_node_in_group("game") as Game
	return super(x) + (0.0 if is_open() or game and _tool(game) else 40.0)


func prompt() -> String:
	if is_open():
		return super()
	var game := get_tree().get_first_node_in_group("game") as Game
	return "Hold to break through" if game and _tool(game) else "Knock on the wall"


static func _tool(game: Game) -> String:
	for id: String in TOOLS:
		if game.inventory.has(id):
			return id
	return ""


## A hole has no lock, whichever room it leads to.
func front_of(_game_now: Game) -> String:
	return ""


func use(game: Game) -> void:
	if is_open():
		super(game)
	elif _tool(game):
		_game = game
		_work.start(game, global_position, Work.CHOP, true)
	else:
		if not await game.actions.knock_at(global_position.x):
			return
		game.say("Hollow. An axe would get through, or a crowbar with patience.")


## The whole hole at once, here only.
func open_up() -> void:
	if is_open():
		return
	done = 1.0
	queue_redraw()
	opened.emit()


func _process(delta: float) -> void:
	for bit: Array in _dust:
		bit[1].y += 220.0 * delta
		bit[0] += bit[1] * delta
	if _dust:
		_dust = _dust.filter(func(bit: Array) -> bool: return bit[0].y < bit[2])
		queue_redraw()
	var worked := _work.update(delta)
	if worked == 0.0:
		return
	if _work.struck:
		for i in DUST:
			_dust.append([Vector2(randf_range(-16, 16), randf_range(-24, 14)), Vector2(randf_range(-26, 26), randf_range(-40, 0)), randf_range(42, 56)])
	done += worked * TOOLS[_tool(_game)] / (minutes / 60.0 * _game.clock.seconds_per_hour)
	queue_redraw()
	if is_open():
		done = 0.0
		open_up()
		_work.stop()
		_game.sounds.play("wall_falls", _game, global_position.x)
		_game.say("I can get through.")
		if twin_place != "":
			var twin := _game.place_called(twin_place).get_node_or_null(twin_name) as WeakWall
			if twin:
				twin.open_up()


func _draw() -> void:
	if done > 0.0:
		var hole := hole_picture(mini(int(done * (PICTURES - 1)), PICTURES - 1))
		draw_texture(hole, -Vector2(SIZE) / 2.0)
	for bit: Array in _dust:
		draw_rect(Rect2((bit[0] as Vector2).floor(), Vector2.ONE), Color("b9b2a4"))


## Broken plaster, laths behind it, and the dark behind those.
static func hole_picture(stage: int) -> Texture2D:
	if _holes.is_empty():
		var rough := FastNoiseLite.new()
		rough.seed = 5
		rough.frequency = 0.11
		for i in PICTURES:
			_holes.append(ImageTexture.create_from_image(_carve(i, rough)))
	return _holes[stage]


static func _carve(stage: int, rough: FastNoiseLite) -> Image:
	var image := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	var middle := Vector2(SIZE) / 2.0
	var wide: float = [0.34, 0.58, 0.8, 0.94][stage]
	var deep: float = [0.0, 0.3, 0.58, 0.8][stage]
	for y in SIZE.y:
		for x in SIZE.x:
			var off := (Vector2(x, y) + Vector2(0.5, 0.5) - middle) / middle
			var far := pow(pow(absf(off.x), 2.4) + pow(absf(off.y), 2.4), 1.0 / 2.4) + rough.get_noise_2d(x, y) * 0.3
			var splinter := rough.get_noise_2d(x * 3.0, floorf(y / 7.0) * 40.0) * 0.5
			var color := Color.TRANSPARENT
			if far < deep + (splinter if y % 7 < 4 else 0.12):
				color = Color("08090b")
			elif far < wide:
				color = Color("7c5c3c") if y % 7 < 4 else Color("1d1a18")
				if y % 7 == 0:
					color = Color("9a7650")
				if off.y < 0.0 and far > wide - 0.09:
					color = color.darkened(0.5)
			elif far < wide + 0.07:
				color = Color("cfc8b8") if off.y > -0.2 else Color("8f897d")
			image.set_pixel(x, y, color)
	return image
