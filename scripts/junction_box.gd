class_name JunctionBox
extends Interactable
## The switch of a hallway: an open box on the wall of each part of it, which passes the current of the floor's generator on to
## that hall and its rooms. Every one of them is broken when the game begins. It takes electrical scrap or a toolbox to repair
## it, and from then on it can be switched off and on. A small lamp inside shows its condition: green has power, amber is on but
## nothing reaches this floor. It only tells others about it: listen to `changed`.

signal changed(on: bool)

const WHOLE := preload("res://art/hall_switch.png")
const BROKEN := preload("res://art/hall_switch_broken.png")
const STRUCK := 0.9
const SPARKS := 7
const SPARKS_LAST := 0.7
const SCRAP := "electric_scrap"
const MENDS := {"electric_scrap": 2}
## Seconds of work for the survivor.
const TAKES := 5.0
## Where the lever is in the picture, down or up.
const LEVER := Rect2(-11, 3, 6, 5)

## Whether it passes current on. Saved games, own maps and everybody else know it by this name, from when a spark plug did that.
@export var plug := false:
	set(on):
		plug = on
		if on:
			broken = false
## Nobody can switch it before it is repaired.
var broken := true

var _sparks: Array[Vector2] = []
var _time := 0.0
var _was_live := false
var _glow := GlowDots.new()
var _work := Work.new()
var _with_tools := false
var _busy_for := 0.0


func _init() -> void:
	grab = Vector2(17, 23)
	visibility_layer = PixelRenderer.ART


func _ready() -> void:
	add_child(_glow)


func prompt() -> String:
	return "Repair the hall switch" if broken else ("Switch the hall off" if plug else "Switch the hall on")


func seen_as() -> String:
	return "Hall switch. " + condition()


func second_prompt() -> String:
	return "Check the switch"


func second_use(game: Game) -> void:
	game.say("%s It feeds %s." % [condition(), feeds()])


func condition() -> String:
	var game := _find_game()
	var live: bool = game == null or game.building.live[_level().floor_number]
	if broken:
		return "Broken. Two pieces of electrical scrap or a toolbox would fix it."
	if not plug:
		return "Switched off."
	return "Switched on. The power is there." if live else "Switched on, but no power reaches this floor."


## The hall and the rooms that go dark without it.
func feeds() -> String:
	var here := Building.short(_level().scene_file_path)
	var rooms := []
	for room: String in Building.ROOMS:
		if Building.ROOMS[room][1] == here and not room in Building.OWN_POWER and room != Flats.HOME:
			rooms.append({"Tech": "the machine room", "Power": "the main electrical room", "Store": "the storeroom", "Main": "the main maintenance room"}.get(Building.ROOMS[room][0], Building.ROOMS[room][0]))
	return "this hall" + (", " + " and ".join(rooms) if rooms.size() == 2 else (" and " + rooms[0] if rooms else "")) if rooms.size() < 3 else "this hall, " + ", ".join(rooms)


func _find_game() -> Game:
	return get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null


func _level() -> Level:
	var level := get_parent()
	while not level is Level:
		level = level.get_parent()
	return level as Level


func use(game: Game) -> void:
	if broken:
		_begin_repair(game)
		return
	game.be_heard(game.survivor.position, 0.1)
	game.sounds.play("pin_sets", game, global_position.x)
	set_on(not plug)


## Scrap first: tools also open doors.
func _begin_repair(game: Game) -> void:
	var has_scrap: bool = game.inventory.count(SCRAP) >= MENDS[SCRAP]
	if not has_scrap and Toolbox.mine(game) == "":
		game.say("The switch is broken. Two pieces of electrical scrap would fix it, or a toolbox. It feeds %s." % feeds())
		return
	_with_tools = not has_scrap
	_busy_for = 0.0
	_work.start(game, global_position, Work.HAMMER.merged({noise = 0.25, every = 1.0, sound = "pin_sets"}, true), false)


func _repaired(game: Game) -> void:
	_work.stop()
	if _with_tools:
		if not Toolbox.use_mine(game):
			return
	else:
		for i: int in MENDS[SCRAP]:
			game.inventory.use_up(SCRAP)
	repair(game)
	game.say("That holds. The hall has power." if game.building.live[_level().floor_number] else "That holds. Now it only needs a generator that runs.")


## What somebody would repair it with: "scrap", "tools", or "" when they have neither. Scrap first, tools also open doors.
static func means(one: Person) -> String:
	if one is Civilian and one.pack.count(SCRAP) >= MENDS[SCRAP]:
		return "scrap"
	return "tools" if Toolbox.beside(one) else ""


## False when they do not have it after all.
static func pay(one: Person, with: String) -> bool:
	if with == "scrap":
		for i: int in MENDS[SCRAP]:
			if not (one as Civilian).loses(SCRAP):
				return false
		return true
	var who := Toolbox.beside(one)
	return who != null and Toolbox.spend(who)


## Somebody has put it right, and it is on.
func repair(game: Game) -> void:
	broken = false
	turn_on(game)


## Somebody else switches it off or on.
func turn_off(game: Game) -> void:
	game.sounds.play_from(_level().scene_file_path, "pin_sets", game, position.x, 0.7)
	set_on(false)


func turn_on(game: Game) -> void:
	if not broken:
		game.sounds.play_from(_level().scene_file_path, "pin_sets", game, position.x, 0.7)
		set_on(true)


## Something struck it, and it is as broken as it was before.
func knock_out(game: Game) -> void:
	if not plug:
		return
	var level := _level()
	if is_inside_tree():
		game.noise.emit(global_position, STRUCK)
	else:
		game.hint_from(level.scene_file_path, position.x, STRUCK)
	game.sounds.play_from(level.scene_file_path, "plug_out", game, position.x, 0.9)
	_throw_sparks()
	broken = true
	set_on(false)


func _throw_sparks() -> void:
	_time = SPARKS_LAST
	_sparks.clear()
	for i in SPARKS:
		_sparks.append(Vector2(randf_range(-60, 60), randf_range(-70, 10)))


func set_on(on: bool) -> void:
	plug = on
	queue_redraw()
	changed.emit(on)


func _process(delta: float) -> void:
	if is_inside_tree() and get_parent() is Level and (get_parent() as Level).power != _was_live:
		_was_live = not _was_live
		queue_redraw()
	if _time > 0.0:
		_time = maxf(0.0, _time - delta)
		_fly()
	_busy_for += _work.update(delta)
	if _busy_for >= TAKES:
		_busy_for = 0.0
		if broken: # else somebody was quicker
			_repaired(_find_game())
		_work.stop()


## Single pixels that fall and only ever get darker.
func _fly() -> void:
	var gone := SPARKS_LAST - _time
	var dots := []
	for way in _sparks:
		var at := (way * gone + Vector2(0, 160.0 * gone * gone)).floor()
		dots.append([Rect2(at, Vector2.ONE), Color(0.95, 0.72, 0.4, _time / SPARKS_LAST)])
	_glow.put(dots if _time > 0.0 else [])


func _draw() -> void:
	var picture := BROKEN if broken else WHOLE
	draw_texture(picture, -(picture.get_size() / 2.0).floor())
	draw_rect(Rect2(5, -18, 3, 2), Color("20252a"))
	if broken:
		return
	var up := Rect2(LEVER.position - Vector2(0, 0 if not plug else LEVER.size.y), LEVER.size)
	draw_rect(up, Color("8f3a32"))
	draw_rect(Rect2(up.position, Vector2(1, up.size.y)), Color("b8574a"))
	if plug:
		var live := (get_parent() as Level).power if get_parent() is Level else false
		draw_rect(Rect2(5, -18, 3, 2), Color("7fd08a") if live else Color("d09a4a"))
