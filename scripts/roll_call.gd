class_name RollCall
extends Control
## Name and health of everybody who comes along, in the lower left corner (`game.roll_call`), in the manner of StatusIcons on the
## other side: a line comes up softly when there is news of somebody within sight, and leaves again. News is that they have come
## along, that their health has changed, or that they died. Nothing blinks. Names are only those the survivor knows, see Names.

const ICON := 12.0
const BAR := 34.0
const ROW := 15.0
## From the left and the lower edge, or the line of keys there. The counter of pictures per second lies below.
const AT := Vector2(12, 14)
## The most lines at a time. Whoever is worst off comes first when there are more.
const MOST := 6
## In seconds: how often it looks, how long a line stays after the news, and how long it takes to come or go.
const LOOKS_AGAIN := 0.2
const STAYS := 6.0
const FADES := 0.9
## So much has to change before it is news.
const NEWS := 0.03
const PLATE := Color(0.03, 0.035, 0.045, 0.6)
const DEAD := Color("8b8d92")

## By id, of everybody who comes along and was seen doing so: {name, health: from 0 to 1 as last seen, told: the health of the last
## news, left: seconds, in_sight, alpha, place: where its line is, counted from below, dead}.
var lines := {}
var _rests := 0.0
var _game: Game


func setup(game: Game) -> void:
	_game = game
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


func _process(delta: float) -> void:
	_rests -= delta
	if _rests <= 0.0:
		_rests = LOOKS_AGAIN
		look_again()
	fade(delta)
	visible = not shown().is_empty() and not (_game.computer.visible or _game.is_at_start() or _game.watching_someone())
	if not visible:
		return
	var zoom := BagScreen.zoom_for(_game.size)
	scale = Vector2.ONE * zoom
	var floor_at := _game.help.position.y if _game.help.visible else _game.size.y
	position = Vector2(AT.x * zoom, floor_at - (AT.y + ICON) * zoom).round()
	queue_redraw()


## Something else is in that corner, or needs the eyes.
func is_put_away() -> bool:
	return _game._is_looking_after_things() or _game.attention.amount > 0.0 or _game._dying or _game.is_seized() or Conversation.current(_game) != null or OrderScreen.current(_game) != null


## Out of a hundred. Only the dead have none.
static func points(health: float) -> int:
	return clampi(ceili(health * 100.0), 1, 100) if health > 0.0 else 0


## The lines that can be seen now, the lowest first.
func shown() -> Array:
	return lines.values().filter(func(line: Dictionary) -> bool: return line.alpha > 0.0)


## In the same place, in the picture, and no closed door between. Looking the other way changes nothing: the survivor knows who
## walks right behind.
func is_in_sight(one: Folk) -> bool:
	if not one.is_shown():
		return false
	var at := _game.screen.to_screen(Vector2(one.x, 200.0)).x
	var walls := _game.sight.walls_around(_game.level, _game.survivor.world_x)
	return at > 0.0 and at < _game.size.x and one.x > walls.x and one.x < walls.y


func look_again() -> void:
	var partners := _game.alife.partners
	for one: Folk in partners.all():
		var id := one.id_of()
		if not one.is_out() or not is_in_sight(one):
			if lines.has(id) and one.is_out():
				lines[id].in_sight = false
			continue
		if not lines.has(id) or lines[id].dead:
			lines[id] = {told = INF, left = 0.0, alpha = 0.0, place = -1.0, dead = false}
		var line: Dictionary = lines[id]
		line.name = Names.shown(one)
		line.health = clampf(one.needs.levels.health, 0.0, 1.0)
		line.in_sight = true
		if absf(line.health - line.told) > NEWS:
			line.told = line.health
			line.left = STAYS
	for id: String in lines.keys():
		var line: Dictionary = lines[id]
		var one := _game.alife.person(id)
		if line.dead:
			continue
		if one and one.does == Soldier.Does.DEAD and line.in_sight: # it happened before my eyes
			line.merge({dead = true, health = 0.0, left = STAYS}, true)
		elif one == null or not partners.has(one): # no longer with me
			line.left = 0.0
			line.in_sight = false
			if line.alpha <= 0.0:
				lines.erase(id)


func fade(delta: float) -> void:
	var away := is_put_away()
	var wanted := lines.values().filter(func(line: Dictionary) -> bool: return line.left > 0.0 and line.in_sight)
	wanted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.health < b.health)
	wanted = wanted.slice(0, MOST)
	var slot := 0.0
	for id: String in lines.keys():
		var line: Dictionary = lines[id]
		if not away: # news waits for the eyes
			line.left -= delta
		line.alpha = move_toward(line.alpha, 1.0 if line in wanted and not away else 0.0, delta / FADES)
		if line.alpha > 0.0:
			line.place = slot if line.place < 0.0 else lerpf(line.place, slot, 1.0 - exp(-delta * 6.0))
			slot += 1.0
		else:
			line.place = -1.0
			if line.dead and line.left <= 0.0:
				lines.erase(id)


# --- drawing --------------------------------------------------------------------------------------------------------------

func _draw() -> void:
	for line: Dictionary in shown():
		var at := Vector2(0, roundf(-line.place * ROW))
		var left := ICON + 5.0 + BAR + 5.0
		var name_at := left + 20.0 # as wide as 100
		draw_rect(Rect2(at - Vector2(2, 1), Vector2(name_at + Words.width(line.name) + 5.0, ICON + 2.0)), Color(PLATE, PLATE.a * line.alpha))
		StatusIcons.draw_level(self, "health", at, 1.0, line.health, line.alpha)
		if line.dead:
			_write(at + Vector2(ICON + 5.0, 9), "dead", Color(DEAD, line.alpha))
		else:
			StatusIcons.draw_bar(self, "health", at + Vector2(ICON + 5.0, 5), BAR, line.health, line.alpha)
			_write(at + Vector2(left, 9), str(points(line.health)), Color(DEAD, line.alpha))
		_write(at + Vector2(name_at, 9), line.name, Color(DEAD if line.dead else BagScreen.INK, line.alpha))


func _write(at: Vector2, words: String, color: Color) -> void:
	draw_string(BagScreen.FONT, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)
