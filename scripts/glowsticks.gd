class_name Glowsticks
extends RefCounted
## Glowsticks, for the survivor and for everybody else (`game.glowsticks`). Cracked, one glows for hours and leaves the hands free,
## but it cannot be switched off: whoever wears it is seen from further away. It helps them see, too. Thrown or put down it marks
## a spot, and like every light that comes on it draws looks.
##
## What the survivor has is an Item with `glows_until`. Others remember theirs in `memory.glow`: [id, until]. Those that lie
## somewhere are drawn by Stash and count as lamps of that place.

## How loud the snap is.
const SNAPS := 0.12
## The light on the Mimic of a glowstick right beside it, where a beam is 1. It gets slower by as little, and never flinches.
const ON_IT := 0.15
const HURTS_TO := 90.0
## The same for a violet one. That is like the sun, and it does flinch.
const UV_ON_IT := 1.5
const UV_HURTS_TO := 140.0
const BURNS_FROM := 0.6
## What residents have. The violet ones lie where Loot puts them.
const COMMON := ["glow_green", "glow_orange", "glow_blue", "glow_pink"]
## Who has one: residents without a flashlight, by chance. Everybody of a unit has the colour of that unit, and never runs out.
const OWNS := 0.6
const ARMY := "glow_green"
const POLICE := "glow_blue"
## A unit leaves one beside the door of a flat that it is done with, so far from the middle of the door, and one where somebody
## works in the dark. Where another one still shines well so near by, none is needed.
const BESIDE_DOOR := 30.0
const NEAR := 60.0
const SHINES_WELL := 0.5
## Below that it is too dark to work. So often they notice, in hours.
const TOO_DARK := 0.3
const LOOKS_EVERY := 0.01
## Seconds from a hand to the floor.
const FALLS := 0.35

var _game: Game
var _mine: Glowstick
## By instance id of a person: the light on them, while they are in the place on the screen. Not by person, because
## whoever is taken out of the game takes the light along, and Godot crashes on a key that is gone.
var _theirs := {}
## Worn openly right now: [place, x, how strong, id].
var _worn := []
## By name of who works: when they last looked how dark it is.
var _looked := {}


func _init(game: Game) -> void:
	_game = game


## Call once in every frame.
func update() -> void:
	Glowstick.now = _game.traces.now()
	_worn.clear()
	_mind_mine()
	for id: int in _theirs.keys():
		var one := instance_from_id(id) as Person
		if not one or not one.is_out():
			if one:
				_theirs[id].queue_free()
			_theirs.erase(id)
	for one: Soldier in _game.squad.men + _game.alife.alive():
		if one.memory.has("glow"):
			_show(one)
		if one.memory.has("done_with"):
			_leaves_flat(one)


## The one on the clothes, or else the first in a hand. Pockets and bags let nothing through, and closets have doors.
func mine() -> Item:
	for item: Item in [_game.inventory.wearing("clip")] + ([] if _game.inventory.hands_full else _game.inventory.hands):
		if item and item.id != Candle.ID and item.glows_until > Glowstick.now:
			return item
	return null


func _mind_mine() -> void:
	for place: Array in [_game.inventory.worn] + _game.inventory.places():
		for item: Item in place:
			if Candle.burns(item): # nobody walks about with one that burns
				Candle.put_out(item)
				_game.say("I blow it out.")
		if burn_down(place) and is_same(place, _game.inventory.worn):
			_game.say("My glowstick has gone dark.")
	var item := mine()
	if item == null:
		if _mine:
			_mine.queue_free()
			_mine = null
		return
	if _mine == null:
		_mine = Glowstick.new()
		_mine.hangs = true
		_game.world.add_child(_mine)
	if _mine.until != item.glows_until:
		_mine.become(item.id, item.glows_until)
	var survivor := _game.survivor
	_mine.tucked = survivor.is_hidden()
	var worn := item == _game.inventory.wearing("clip")
	_mine.position = (survivor.shoulder() + Vector2(survivor.body_side() * 6.0, 6.0) if worn else survivor.chest() + Vector2(survivor.body_side() * 9.0, 14.0)).round()
	if not survivor.is_hidden() and _game.level:
		_worn.append([_game.level.scene_file_path, survivor.world_x, Glowstick.strength_of(item.glows_until, item.id), item.id])


## What is over turns into a grey stick. True when there was one.
static func burn_down(items: Array) -> bool:
	var any := false
	for i in items.size():
		var item: Item = items[i]
		if item and item.glows_until >= 0.0 and item.glows_until <= Glowstick.now:
			items[i] = Item.new(Candle.STUB if item.id == Candle.ID else Glowstick.SPENT)
			any = true
	return any


func crack(stick: Item) -> void:
	if not Glowstick.COLORS.has(stick.id) or stick.glows_until >= 0.0:
		return
	stick.glows_until = _game.traces.now() + Glowstick.lasts(stick.id)
	_game.sounds.play("pin_slips", _game, _game.survivor.world_x, 0.5)
	_game.be_heard(_game.survivor.position, SNAPS)
	comes_on(_game.level.scene_file_path, _game.survivor.world_x)


## Somebody who looks that way sees it come on, or come down there.
func comes_on(place: String, x: float) -> void:
	_game.mimic.see_light(place, x)


# --- others -------------------------------------------------------------------------------------------------------------

## Decides whether they wear one, whenever they decide about their other lights. `needs_one` when it is dark and they do not hide.
func mind(one: Soldier, needs_one: bool) -> void:
	var has: Array = one.memory.get("glow", [])
	if has and has[1] <= _game.traces.now():
		one.memory.erase("glow")
		has = []
	if has:
		has[2] = needs_one
		return
	if not needs_one:
		return
	var id := _takes_out(one)
	if id:
		one.memory.glow = [id, _game.traces.now() + Glowstick.lasts(id), true]


## A new one out of their things, or "".
func _takes_out(one: Soldier) -> String:
	if one is Civilian and not one is Officer:
		for id: String in one.pack:
			if Glowstick.COLORS.has(id) and one.loses(id):
				return id
		return ""
	return unit_of(one)


## The colour of their unit, or "" for everybody who has to find one.
static func unit_of(one: Soldier) -> String:
	return POLICE if one is Officer else ("" if one is Civilian else ARMY)


func _show(one: Soldier) -> void:
	var has: Array = one.memory.glow
	var shows: bool = one.is_out() and has[2] and has[1] > Glowstick.now
	if shows:
		_worn.append([one.place, one.x, Glowstick.strength_of(has[1], has[0]), has[0]])
	if not shows and not _theirs.has(one.get_instance_id()):
		return
	if not _theirs.has(one.get_instance_id()):
		if not one.is_shown():
			return
		var light := Glowstick.new(has[0], has[1])
		light.hangs = true
		light._stick.add_to_group("alive") # only seen where the survivor can see
		one.add_child(light)
		_theirs[one.get_instance_id()] = light
	var mine: Glowstick = _theirs[one.get_instance_id()]
	mine.tucked = not shows or not one.visible
	mine.position = one.clip_spot().round()


# --- left behind --------------------------------------------------------------------------------------------------------

## They are done with that flat, and nobody is left to fetch there. Whoever is still inside leaves the glowstick on the way out.
func marks(one: Soldier, room: String) -> void:
	var at: Array = Building.ROOMS.get(room, [])
	if at.is_empty() or unit_of(one) == "":
		return
	if one.place == Building.place(at[1]):
		one.memory.erase("done_with")
		_leaves(one, one.place, _beside(at), _game.traces.now())
	else:
		one.memory.done_with = room


## The same for hours that went by at once, at the hour `when` since the first day.
func marks_unseen(one: Soldier, room: String, when := INF) -> void:
	var at: Array = Building.ROOMS.get(room, [])
	if at and unit_of(one):
		_leaves(one, Building.place(at[1]), _beside(at), minf(when, _game.traces.now()))


func _leaves_flat(one: Soldier) -> void:
	var room: String = one.memory.done_with
	if one.place == Building.place(Building.ROOMS[room][1]):
		marks(one, room)
	elif Building.home_of(Building.short(one.place)) != room: # out some other way
		one.memory.erase("done_with")


## Beside the door, on the side where there is more room.
func _beside(at: Array) -> float:
	return at[2] + (BESIDE_DOOR if at[2] < _game.building.width(Building.place(at[1])) / 2.0 else -BESIDE_DOOR)


## Call while they work somewhere. In the dark they put one down beside them.
func lights_work(one: Soldier) -> void:
	var now := _game.traces.now()
	if unit_of(one) == "" or absf(now - _looked.get(one.id_of(), -INF)) < LOOKS_EVERY:
		return
	_looked[one.id_of()] = now
	if _game.work_lights.is_seen_to(one):
		return
	if _game.squad.is_dark(one.place) and Senses.lamps_at(_game, one.place, one.x) < TOO_DARK: # their own lights are needed elsewhere
		_leaves(one, one.place, one.x - one.facing * 14.0, now)


func _leaves(one: Soldier, place: String, x: float, when: float) -> void:
	var id := unit_of(one)
	var until := when + Glowstick.lasts(id)
	if until <= _game.traces.now():
		return
	var level := _game.place_called(place)
	var old := _lying(level, x)
	for heap in old:
		if heap.items.any(func(item: Item) -> bool: return item != null and item.glows_until >= 0.0 and Glowstick.strength_of(item.glows_until, item.id) > SHINES_WELL):
			return
	for heap in old: # they take the grey ones away
		for i in heap.items.size():
			if heap.items[i] and heap.items[i].id == Glowstick.SPENT:
				heap.items[i] = null
		heap.changed()
	var stick := Item.new("%s:%.3f" % [id, until])
	if level == _game.level and one.is_shown():
		_lets_fall(one, level, stick, x)
	else:
		_lands(level, stick, x)
	_game.sounds.play_from(place, "pin_slips", _game, x, 0.4)


func _lying(level: Level, x: float) -> Array[Stash]:
	var all: Array[Stash] = []
	for node in level.get_children():
		var heap := node as Stash
		if heap and heap.is_in_group("heaps") and not heap.is_queued_for_deletion() and absf(heap.position.x - x) < NEAR:
			Glowsticks.burn_down(heap.items)
			all.append(heap)
	return all


func _lets_fall(one: Soldier, level: Level, stick: Item, x: float) -> void:
	var falls := Sprite2D.new()
	falls.texture = stick.floor_picture()
	falls.visibility_layer = PixelRenderer.ART | PixelRenderer.SCREEN
	falls.add_child(Glowstick.new(stick.id, stick.glows_until))
	falls.position = Vector2(one.x + one.facing * 10.0, Stash.FLOOR - level.height_at(one.x) - 50.0)
	level.add_child(falls)
	var way := falls.create_tween().set_parallel()
	way.tween_property(falls, "position:x", x, FALLS)
	way.tween_property(falls, "position:y", Stash.FLOOR - level.height_at(x) - 2.0, FALLS).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	way.chain().tween_callback(func() -> void:
		falls.queue_free()
		_lands(level, stick, x))


func _lands(level: Level, stick: Item, x: float) -> void:
	Stash.drop(level, stick, x)
	comes_on(level.scene_file_path, x)


# --- what it does -------------------------------------------------------------------------------------------------------

## How well somebody at `x` can be seen by what people there wear, themselves too, from 0 to 1.
func at(place: String, x: float) -> float:
	var lit := 0.0
	for one: Array in _worn:
		if one[0] == place:
			lit = maxf(lit, one[2] * smoothstep(Glowstick.SHOWS_TO, Glowstick.SHOWS_TO * 0.35, absf(one[1] - x)))
	return lit * Glowstick.SHOWS


## The light of glowsticks on the Mimic, worn or lying about, where a beam is 1.
func on_it(place: String, x: float) -> float:
	return maxf(_near_it(place, x, false) * ON_IT, violet_on_it(place, x))


## The violet part of that alone. Nothing makes the Mimic mind it less, see Mimic._suffer.
func violet_on_it(place: String, x: float) -> float:
	return _near_it(place, x, true) * UV_ON_IT


## So near to a violet one, or to a lamp of that kind, that it cannot bear it.
func burns_it(place: String, x: float) -> bool:
	return _near_it(place, x, true) > BURNS_FROM


func _near_it(place: String, x: float, violet: bool) -> float:
	var lit := 0.0
	var reach := UV_HURTS_TO if violet else HURTS_TO
	if violet:
		lit = _game.uv_lamps.at(place, x)
	for one: Array in _worn:
		if one[0] == place and (one[3] == Glowstick.UV) == violet:
			lit = maxf(lit, one[2] * smoothstep(reach, reach * 0.4, absf(one[1] - x)))
	if _game.level and place == _game.level.scene_file_path:
		for light: Glowstick in _game.get_tree().get_nodes_in_group("glowsticks"):
			if (light.id == Glowstick.UV) == violet and _game.level.is_ancestor_of(light):
				lit = maxf(lit, light.strength() * smoothstep(reach, reach * 0.4, absf(light.global_position.x - x)))
	return lit


## What is left of one on somebody who died lies beside them. For Alife.lose.
func fall_off(one: Soldier, level: Level, x: float) -> void:
	var has: Array = one.memory.get("glow", [])
	one.memory.erase("glow")
	if has and has[1] > _game.traces.now():
		Stash.drop(level, Item.new("%s:%.3f" % [has[0], has[1]]), x + one.facing * 24.0)
