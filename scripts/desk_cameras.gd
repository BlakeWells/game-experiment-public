class_name DeskCameras
extends DeskApp
## What the wall cameras of some floors see (`net`, see Cctv), and the tripods this computer is connected to. They only run while
## this window is in front. Beside the picture is a plan of the floor with all of them, see CameraMap.

## Null on the computer on the desk, and on laptops that only know the survivor's own cameras.
var laptop: Laptop
## Which cameras of the building: a key of Cctv.NETS. Empty for the survivor's own ones.
var net := ""
var game: Game
var feed: CameraPicture
var map: CameraMap
## The camera whose floor the plan was turned to.
var _followed: WallCamera
var _time := 0.0
## The number of the tripod that was asked for, until it is found.
var _wanted := 0


func _init(of: Laptop, for_game: Game) -> void:
	title = "Cameras"
	icon = 2
	laptop = of
	game = for_game
	extent = Vector2(CameraPicture.SIZE) + Vector2(12 + CameraMap.SIZE.x, 26)


## The program for one network of cameras.
static func of_net(id: String, for_game: Game) -> DeskCameras:
	var app := DeskCameras.new(null, for_game)
	app.net = id
	app.title = Cctv.title_of(id)
	return app


## All of it fits on the screen, wherever other windows are.
func opened() -> void:
	at = at.min(Vector2(DesktopScreen.SIZE) - extent - Vector2(2, TITLE + Desktop.BAR + 2.0)).max(Vector2.ZERO)


func process(delta: float, in_front: bool) -> void:
	if not in_front or not (game.computer.visible and game.computer._shown == screen):
		closed()
		return
	if feed == null:
		feed = CameraPicture.new()
		if net:
			feed.setup(game, null, screen.links.tags, Cctv.places_of(net))
		else:
			feed.setup(game, laptop, screen.links.tags)
		screen.add_child(feed)
		map = CameraMap.new(game)
	if _wanted and feed.turn_to_tag(_wanted):
		_wanted = 0
	feed.look(delta)
	_time += delta
	if feed.camera != _followed:
		_followed = feed.camera
		if _followed:
			map.show_floor_of(_followed)


func show_tag(tag: int) -> void:
	_wanted = tag


func closed() -> void:
	if feed:
		feed.free()
		feed = null
		map = null
		_followed = null


func buttons() -> Dictionary:
	var y := area().end.y - 18.0
	var all := {"<": Rect2(area().position.x + 4.0, y, 24, 14), ">": Rect2(area().position.x + CameraPicture.SIZE.x - 20.0, y, 24, 14)}
	if map:
		var there := map.buttons(feed.cameras)
		for id: String in there:
			all[id] = Rect2((there[id] as Rect2).position + _map_at(), (there[id] as Rect2).size)
	return all


func _map_at() -> Vector2:
	return area().position + Vector2(8 + CameraPicture.SIZE.x, 4)


func press(id: Variant) -> void:
	if feed == null:
		return
	if id.begins_with("floor:"):
		map.shown = map.floors(feed.cameras)[id.to_int()]
	elif id.begins_with("camera:"):
		feed.turn_to(id.to_int() - feed.index)
	else:
		feed.turn_to(-1 if id == "<" else 1)


func key(event: InputEventKey) -> bool:
	if event.keycode in [KEY_LEFT, KEY_RIGHT]:
		press("<" if event.keycode == KEY_LEFT else ">")
		return true
	return false


func draw() -> void:
	var all := buttons()
	var picture := Rect2(area().position + Vector2(4, 4), Vector2(CameraPicture.SIZE))
	var middle := picture.get_center()
	screen.draw_rect(picture, DesktopScreen.INK)
	screen._button(all["<"], "<", DesktopScreen.LINE)
	screen._button(all[">"], ">", DesktopScreen.LINE)
	if feed == null:
		screen._middle("Paused", middle.x, middle.y - 4.0, DesktopScreen.DIM)
		return
	map.draw(screen, _map_at(), feed, 0.5 + 0.5 * cos(_time * Minimap.PULSE * TAU))
	if feed.camera == null:
		screen._middle("Connecting" if feed.is_looking_for_them() else "No cameras found", middle.x, middle.y - 4.0, DesktopScreen.DIM)
		return
	if not feed.gets_picture():
		screen.draw_rect(picture, Color("15181b"))
		screen._middle("NO SIGNAL", middle.x, middle.y - 8.0, DesktopScreen.DIM, 2)
		screen._middle("Broken" if feed.camera.broken else "No power there", middle.x, middle.y + 14.0, DesktopScreen.LINE)
	else:
		screen.draw_texture(feed.picture(), picture.position)
	screen._middle("%d/%d  %s" % [feed.index + 1, feed.cameras.size(), feed.name_of_it()], middle.x, all["<"].position.y + 3.0, DesktopScreen.PALE)
