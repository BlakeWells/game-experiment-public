class_name CanWires
extends RefCounted
## Wires with empty cans on them that anybody can hang across a hall or behind a door: `game.can_wires`. They need no batteries, but
## they only go off once, and then somebody has to hang them up again. One that hangs or lies somewhere is kept in Hauling.stands, as
## [KIND, x, y, side, {id, up, by, known}]: `by` as in SetLights, `known` whether the survivor knows of it. What stands there is a CanWire.
##
## Whoever walks into it makes it rattle: also the Mimic, and everybody hears where that was. Whoever hung it up steps over it, with those
## they live or walk with, and so does everybody else who walks up to it in the light. Who runs never sees it.

const KIND := "can_wire"
const ITEM := "can_wire"
## Seconds to hang one up, and where the lower end is tied, so that it crosses the whole floor.
const TAKES := 2.6
const FOOT := 329.0
## For so many seconds whoever walked into it stands still.
const STUMBLES := 0.7

var _game: Game


func _init(game: Game) -> void:
	_game = game


static func is_one(item: Item) -> bool:
	return item != null and item.id == ITEM


static func row_of(at: Vector2, by: String) -> Array:
	return [KIND, at.x, at.y, 1.0, {id = ITEM, up = true, by = by, known = by == ""}]


static func middle_of(row: Array) -> float:
	return row[1] + Gadgets.picture(ITEM).get_width() / 2.0


static func put_up(level: Level, row: Array) -> void:
	level.add_child(CanWire.of(row), true)


## All of them in a place, or anywhere: [path, row].
func all(path := "") -> Array:
	var found := []
	for each: String in ([path] if path else _game.hauling.stands.keys()):
		for row: Array in _game.hauling.stands.get(each, []):
			if row[0] == KIND:
				found.append([each, row])
	return found


func hanging() -> Array:
	return all().filter(func(found: Array) -> bool: return found[1][4].up)


func add(path: String, row: Array) -> void:
	(_game.hauling.stands.get_or_add(path, []) as Array).append(row)
	if _game.is_loaded(path):
		put_up(_game.place_called(path), row)


func remove(path: String, row: Array) -> Item:
	(_game.hauling.stands[path] as Array).erase(row)
	if _game.is_loaded(path):
		for node in _game.place_called(path).get_children():
			if node is CanWire and is_same(node.kept, row):
				node.remove_from_group("interactables")
				node.queue_free()
	return Item.new(ITEM)


# --- by the survivor ------------------------------------------------------------------------------------------------------

func set_up(item: Item, at: Vector2) -> void:
	var level := _game.level
	if await _ties(at.x + Gadgets.picture(ITEM).get_width() / 2.0) and _game.level == level and _game.gadgets._let_go_of(item):
		add(level.scene_file_path, row_of(at, ""))
		_game.say("Now I'll hear who comes. I just have to remember it's here.")


func hang_again(row: Array) -> void:
	if await _ties(middle_of(row)):
		row[4].up = true
		row[4].known = true


func take_down(row: Array) -> void:
	var hand: Array[Item] = [Item.new(ITEM)]
	if not _game.inventory.take(hand, 0):
		_game.say("No room for it.")
		return
	remove(_game.level.scene_file_path, row)
	_game.sounds.play("soft", _game, middle_of(row), 0.25)
	_game.be_heard(_game.survivor.position, 0.05)


## False when something came between.
func _ties(x: float) -> bool:
	_game.sounds.play("cloth", _game, x, 0.2)
	_game.be_heard(_game.survivor.position, 0.05)
	await _game.stand_facing(_game.survivor.world_x, TAKES * _game.needs.slowness())
	return not _game.is_seized()


# --- what it does ---------------------------------------------------------------------------------------------------------

## Somebody went across it, at so many pixels in a second, but not the survivor: CanWire sees to that.
func passes(found: Array, who: Object, speed: float) -> void:
	var row: Array = found[1]
	if not row[4].up or _steps_over(found, who, speed):
		return
	if who is Person:
		(who as Person).stays = STUMBLES
	rattles(found[0], row)


func _steps_over(found: Array, who: Object, speed: float) -> bool:
	if _game.set_lights.wears_tag(found[1][4].by, who):
		return true
	if not who is Soldier or who is Convert or speed > (Person.HURRIES + Person.RUNS) / 2.0:
		return false
	var x := middle_of(found[1])
	return who is not Folk or _game.brightness.still(found[0], x) >= Brightness.DIM or who.light_on(x) > 0.0


func rattles(path: String, row: Array) -> void:
	var x := middle_of(row)
	row[4].up = false
	row[4].known = true
	_game.sounds.play_from(path, "cans", _game, x, 1.0)
	_game.hint_from(path, x, Tripwire.LOUD)
	if _game.mimic.place != path or absf(_game.mimic.x - x) > 40.0: # it knows what it did itself
		_game.mimic.hear(path, x, Tripwire.LOUD, true, Mimic.A_THING)
	_game.alife.noise(path, x, Tripwire.LOUD, null, false, "cans")
