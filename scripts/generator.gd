class_name Generator
extends Interactable
## A generator. It needs a spark plug and a few strong pulls, and then it can be heard everywhere.
## It only tells others that it runs: listen to `running_changed`. The Mimic wrecks one that has run for days (ItsGenerators).
## Then it takes an hour, electrical scrap and another plug.

signal running_changed(on: bool)

const PULLS := 3
const PULL_TAKES := 0.75
const PULL_NOISE := 0.7
const HUMS := 0.6
## The same for whoever listens for it over hours: the deep part of it goes through walls and floors.
const DRONES := 1.4
const HUM_EVERY := 1.5
const PICTURE := preload("res://art/generator.png")
## How far below this node it stands on the floor, and where its plug and its lamp are.
const GROUND := 26.0
const SOCKET_AT := Vector2(20, -4)
const LAMP_AT := Vector2(-14, -31)
const LINES := ["Nothing.", "It coughed."]
## Hours to put a wrecked one right.
const REPAIR_TAKES := 1.0
const PART := "electric_scrap"
const SPARKS := 9
const SPARKS_LAST := 0.7

var has_plug := false
var running := false
## Which of Plugs.FIT is in it, and hours of use that are left in that one. 0 is as good as new. See PlugWear.
var plug_id := "spark_plug"
var plug_hours := 0.0
## Somebody else started it, so whoever listens knows that its noise is not the survivor.
var by_others := false
## Torn apart, and how much of the repair is done, from 0 to 1. Its parts are paid for as soon as that is above 0.
var wrecked := false
var repaired := 0.0
## How far somebody who is stealing its plug has got, from 0 to 1.
var loosened := 0.0
var _pulled := 0
var _pulling := 0.0
var _game: Game
var _hum: Hum
var _glow := GlowDots.new()
var _work := Work.new()
var _sparks: Array[Vector2] = []
var _spark_time := 0.0


## Goes on while the survivor is in another place, where this generator does not get any time.
class Hum extends Node:
	var game: Game
	var place := ""
	var at := Vector2.ZERO
	## Whoever listens knows that it is not the survivor.
	var of_others := false
	var _wait := 0.0

	func _init() -> void:
		add_to_group("generator_hums")

	func _process(delta: float) -> void:
		_wait -= delta
		if _wait > 0.0:
			return
		_wait = HUM_EVERY
		game.mimic.hums(place, at.x, HUMS)
		if game.level.scene_file_path == place:
			if of_others:
				game.show_sound(at, HUMS)
				return
			game.noise.emit(at, HUMS)
		elif not of_others:
			game.mimic.hear(place, at.x, HUMS, false, Mimic.A_THING)


func _init() -> void:
	grab = Vector2(44, 40)
	grab_at = Vector2(0, -14)
	visibility_layer = PixelRenderer.ART


func _ready() -> void:
	add_child(_glow)


func prompt() -> String:
	if wrecked:
		return "Repair the generator"
	if running:
		return "Switch it off"
	return "Hold to pull the cord" if has_plug else "Start the generator"


## A plug can be carried on to another floor.
func second_prompt() -> String:
	return "Take the plug out" if has_plug and not running and not wrecked else super()


func second_use(game: Game) -> void:
	if not has_plug or running or wrecked:
		super(game)
		return
	if not game.inventory.take([_as_item()], 0):
		game.say("I can't carry any more.")
		return
	_empty()
	_pulled = 0
	game.be_heard(game.survivor.position, 0.1)
	game.sounds.play("pin_sets", game, global_position.x)


## What was in it. Null when it was empty.
func take_plug() -> Item:
	if not has_plug:
		return null
	stop()
	var item := _as_item()
	_empty()
	return item


func _as_item() -> Item:
	var item := Item.new(plug_id)
	if plug_hours > 0.0:
		item.lasts = plug_hours
	return item


func fit(item: Item) -> void:
	has_plug = true
	plug_id = item.id
	plug_hours = item.lasts
	loosened = 0.0
	queue_redraw()


func _empty() -> void:
	has_plug = false
	plug_id = "spark_plug"
	plug_hours = 0.0
	loosened = 0.0
	queue_redraw()


func seen_as() -> String:
	if wrecked:
		return "Generator. Torn apart. %s" % ("%d%% repaired." % (repaired * 100.0) if repaired > 0.0 else "It takes two pieces of electrical scrap and an hour.")
	if not has_plug:
		return "Generator. No spark plug."
	return "Generator. %s, %s left in it." % [Item.ALL[plug_id].name, Item.time_left(plug_hours if plug_hours > 0.0 else Item.PLUG_LASTS[plug_id]).to_lower()]


func use(game: Game) -> void:
	_game = game
	if wrecked:
		_begin_repair(game)
	elif running:
		_run(false)
		game.be_heard(game.survivor.position, 0.1)
	elif not has_plug:
		var mine := game.inventory.spark_plug()
		if mine == null:
			game.say("The spark plug is missing.")
			return
		game.inventory.remove(mine)
		fit(mine)
		game.sounds.play("pin_sets", game, global_position.x)
		game.say("It fits. Now the cord.")
	elif game.survivor.is_free():
		_pulling = 0.001
		var side := signf(global_position.x - game.survivor.world_x)
		if side != 0.0:
			game.survivor.facing = side
		game.survivor.act([{clip = "drink", time = PULL_TAKES * 0.55, pictures = [1, 2, 3]}, {clip = "drink", time = 1.0, pictures = [3], hold = true}])


## Goes on until the survivor moves, and later from where it was left.
func _begin_repair(game: Game) -> void:
	if repaired <= 0.0:
		if game.inventory.places().reduce(func(sum: int, place: Array) -> int: return sum + place.reduce(func(more: int, item: Item) -> int: return more + (item.count if item and item.id == PART else 0), 0), 0) < Plugs.WRECK[PART]:
			game.say("Torn apart. It takes two pieces of electrical scrap, an hour, and then another plug.")
			return
		if not game.survivor.is_free():
			return
		for i: int in Plugs.WRECK[PART]:
			game.inventory.use_up(PART)
		repaired = 0.001
	_work.start(game, global_position, Work.HAMMER.merged({noise = 0.4, every = 1.0}, true), false)


## Hours that somebody worked on it. True once it is whole again.
func repair(hours: float) -> bool:
	if wrecked:
		repaired = minf(1.0, maxf(repaired, 0.001) + hours / REPAIR_TAKES)
		if repaired >= 1.0:
			wrecked = false
			repaired = 0.0
			queue_redraw()
	return not wrecked


## The Mimic is done with it. Whatever plug was in there is gone.
func wreck() -> void:
	stop()
	_empty()
	wrecked = true
	repaired = 0.0
	_spark_time = SPARKS_LAST
	_sparks.clear()
	for i in SPARKS:
		_sparks.append(Vector2(randf_range(-80, 80), randf_range(-90, 10)))
	queue_redraw()


## Single pixels that fall and only ever get darker.
func _fly(delta: float) -> void:
	_spark_time = maxf(0.0, _spark_time - delta)
	var gone := SPARKS_LAST - _spark_time
	var dots := []
	for way in _sparks:
		dots.append([Rect2((way * gone + Vector2(0, 160.0 * gone * gone)).floor(), Vector2.ONE), Color(0.95, 0.72, 0.4, _spark_time / SPARKS_LAST)])
	_glow.put(dots if _spark_time > 0.0 else [])


func _process(delta: float) -> void:
	if _spark_time > 0.0:
		_fly(delta)
	var worked := _work.update(delta)
	if worked > 0.0 and repair(worked / _game.clock.seconds_per_hour):
		_work.stop()
		_game.say("Whole again. Now it needs a plug.")
	if _pulling <= 0.0:
		return
	var survivor := _game.survivor
	if not (Input.is_physical_key_pressed(KEY_E) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)) or not survivor.is_acting() or _game.is_seized():
		_pulling = 0.0
		if survivor.is_acting() and not _game.is_seized():
			survivor.let_go()
		return
	_pulling += delta
	if _pulling < PULL_TAKES:
		return
	_pulling = 0.0
	_pulled += 1
	survivor.act([{clip = "drink", time = 0.3, pictures = [2, 1, 0]}])
	_game.noise_meter.add(PULL_NOISE)
	_game.noise.emit(global_position, PULL_NOISE)
	_game.sounds.play("cord", _game, global_position.x, 0.8)
	if _pulled >= PULLS:
		_run(true)
	else:
		_game.say(LINES[mini(_pulled, LINES.size()) - 1])


## Somebody else starts it, with a plug of their own.
func start_for(game: Game, place: String) -> void:
	_game = game
	wrecked = false
	repaired = 0.0
	loosened = 0.0
	has_plug = true
	queue_redraw()
	if not running:
		by_others = true
		_run(true, place)


func stop() -> void:
	if running:
		_run(false)


## So many hours of use for the plug in it.
func wear(hours: float, game: Game) -> void:
	if plug_hours <= 0.0:
		plug_hours = Item.PLUG_LASTS[plug_id]
	plug_hours -= hours
	if plug_hours <= 0.0:
		burn_out(game)


## Of a real one the cracked rest lies in front of it and can be repaired. Of the others nothing is left.
func burn_out(game: Game) -> void:
	var level := get_parent() as Level
	var here := level.scene_file_path
	var was := plug_id
	game.sounds.play_from(here, "plug_out", game, position.x, 0.6)
	stop()
	_empty()
	if was == "spark_plug":
		Stash.drop(level, Item.new(Plugs.BROKEN), position.x)
	if game.level.scene_file_path == here:
		game.say("The %s has burnt out." % (Item.ALL[was].name as String).to_lower())


func _run(on: bool, place := "") -> void:
	running = on
	_pulled = 0
	if on:
		_begin_to_hum(place if place else _game.level.scene_file_path)
	else:
		by_others = false
		if _hum:
			_hum.queue_free()
		_hum = null
		_glow.put([])
	running_changed.emit(on)


func _draw() -> void:
	var corner := Vector2(-PICTURE.get_width() / 2.0, GROUND - PICTURE.get_height()).floor()
	if wrecked:
		_draw_wreck(corner)
		return
	draw_texture(PICTURE, corner)
	draw_rect(Rect2(SOCKET_AT, Vector2(12, 7)), Color("23272e"))
	if has_plug:
		draw_rect(Rect2(SOCKET_AT + Vector2(1, 2), Vector2(5, 3)), Color("c08a3e") if plug_id != "spark_plug" else Color("d9d6cc"))
		draw_rect(Rect2(SOCKET_AT + Vector2(6, 1), Vector2(2, 5)), Color("8b939a"))
		draw_rect(Rect2(SOCKET_AT + Vector2(8, 2), Vector2(3, 3)), Color("5b626c"))


## The hood is bent, the doors are torn off, and what was behind them hangs out.
func _draw_wreck(corner: Vector2) -> void:
	draw_texture(PICTURE, corner, Color(0.62, 0.6, 0.6))
	for hole: Rect2 in [Rect2(10, 36, 26, 27), Rect2(54, 7, 29, 56)]:
		draw_rect(Rect2(corner + hole.position, hole.size), Color("14171b"))
		draw_rect(Rect2(corner + hole.position, Vector2(hole.size.x, 1)), Color("4a3a26"))
	for part: Array in [[12, 50, 11, 11, "2c3238"], [25, 45, 9, 16, "383f46"], [57, 40, 17, 21, "2c3238"], [60, 35, 8, 5, "4b545c"], [76, 47, 5, 14, "383f46"], [57, 22, 23, 3, "383f46"]]:
		draw_rect(Rect2(corner + Vector2(part[0], part[1]), Vector2(part[2], part[3])), Color(part[4]))
	for wire: Array in [[14, 36, "8a3a34", 12], [20, 36, "b08a3e", 8], [59, 8, "8a3a34", 24], [65, 8, "5f8fa8", 13], [76, 8, "b08a3e", 30]]:
		for i: int in wire[3]:
			draw_rect(Rect2(corner + Vector2(wire[0] + roundf(2.0 * sin(i * 0.45)), wire[1] + i), Vector2.ONE), Color(wire[2]))
	# four claws went across the panel, and one of the doors lies in front of it
	for i in 4:
		for k in 15:
			draw_rect(Rect2(corner + Vector2(10 + i * 6 + k * 0.4, 10 + k), Vector2.ONE), Color("0e1013"))
	draw_rect(Rect2(corner + Vector2(46, 76), Vector2(52, 3)), Color("5a4329"))
	draw_rect(Rect2(corner + Vector2(48, 75), Vector2(47, 1)), Color("7a5c38"))


func _begin_to_hum(place: String) -> void:
	_hum = Hum.new()
	_hum.game = _game
	_hum.of_others = by_others
	_hum.place = place
	_hum.at = position
	_game.add_child(_hum)
	_glow.put([[Rect2(LAMP_AT, Vector2(2, 2)), Color("86ab8c")]])


## After a saved game was opened, wherever the survivor is.
func carry_on(game: Game, place: String) -> void:
	_game = game
	if running and _hum == null:
		_begin_to_hum(place)
