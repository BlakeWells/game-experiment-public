class_name Electric
extends Appliance
## A heater or a cooler on wheels: carried like other furniture, plugged into an outlet, and it changes how warm the
## room is. Whether it is plugged in and runs is kept with the furniture, see Hauling.

## By its picture: its name, what it does to the room in degrees, and a look at it.
const ALL := {
	"heater": ["Oil heater", 11.0, "An old oil heater on wheels. Slow, warm and silent."],
	"portable_ac": ["Portable air conditioner", -9.0, "It blows cold air, if it gets power."],
	"spy_desk": ["Tracking device", 0.0, "Home-made. It listens to the whole building and draws what moves."],
}

var sprite: Sprite2D
var id := "heater"


## 0 is unplugged, 1 plugged in, 2 running.
static func state_of(level: Level, of: Sprite2D) -> int:
	if of.has_meta("stands"):
		return int((of.get_meta("stands") as Array)[3])
	var game := level.get_tree().get_first_node_in_group("game") as Game if level.is_inside_tree() else null
	return int(game.hauling.plugs.get("%s|%s" % [level.scene_file_path, of.name], 1)) if game else 1


## Whether a thing with a cord is in its outlet. Lamps and the like always are, where there is one.
static func is_in(level: Level, of: Sprite2D) -> bool:
	return not ALL.has(Hauling.picture_of(of)) or state_of(level, of) > 0


func _init() -> void:
	super()
	own_look = false


func _state(to: int) -> void:
	var game := get_tree().get_first_node_in_group("game") as Game
	if sprite.has_meta("stands"):
		(sprite.get_meta("stands") as Array)[3] = to
	else:
		game.hauling.plugs["%s|%s" % [(get_parent() as Level).scene_file_path, sprite.name]] = to
	on = to == 2
	queue_redraw()


func prompt() -> String:
	return "Turn it off" if on else "Turn it on"


func second_prompt() -> String:
	return "Pull the plug" if state_of(get_parent(), sprite) > 0 else "Plug it in"


func seen_as() -> String:
	return ALL[id][0]


func use(game: Game) -> void:
	if state_of(get_parent(), sprite) == 0:
		second_use(game)
		if state_of(get_parent(), sprite) == 0:
			return
	_state(1 if on else 2)
	game.sounds.play("switch", game, global_position.x)
	if on and not _has_power(game):
		game.say("Nothing. No power.")


func second_use(game: Game) -> void:
	if state_of(get_parent(), sprite) > 0:
		_state(0)
	elif not Outlet.reaches(get_parent(), position.x):
		game.say("The cord doesn't reach an outlet from here.")
		return
	else:
		_state(1)
	game.sounds.play("switch", game, global_position.x, 0.4)


func runs(game: Game) -> bool:
	return on and _has_power(game)


func work(game: Game, place: String, _seconds: float) -> void:
	if runs(game):
		game.climate.push(place, ALL[id][1])


## The cooler's fan covers a little.
func masks() -> float:
	var game := get_tree().get_first_node_in_group("game") as Game
	return 0.12 if id == "portable_ac" and game and runs(game) else 0.0


## A small lamp shows that it runs.
func _draw() -> void:
	if on:
		draw_rect(Rect2(6, -sprite.texture.get_height() / 2.0 + 4.0, 2, 1), Color("d98a4e") if id == "heater" else Color("7fb0c0"))
