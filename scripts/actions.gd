class_name Actions
extends Control
## Alt and the right mouse button on anything: a list of what can be done with it. The game goes on meanwhile.
## The list is made of what the thing does anyway (E and R) and of what Things says about its picture. A picked action
## walks there first. What was done to a piece of furniture is kept in `done` and `moved`, also in a save.

const ROW := 14.0
const WIDE := 176.0
const FONT := BagScreen.FONT
const SHOVE := 44.0
const SHARP := ["shiv", "glass_shard", "screwdriver", "fire_axe"]
## The chance that taking a device apart goes well, by the tool.
const CAREFUL := {"screwdriver": 0.6, "power_driver": 0.72}
const FINDS := ["trash_bag:2", "batteries", "cloth", "matches", "scrap_metal", "bandage", "noodles", "electric_scrap", "cigarettes", "lighter"]

## By the path of the place: [name of the picture's node, what] for everything that only works once.
## A grille that was taken apart, among its screws. A mended door holds this share of its blows, and of no fewer than these.
const SCRAPPED := -1.0
const SOFT := ["pouf", "bean_bag"]
const RINSE_TAKES := 4.0
const MENDED := 0.5
const LEAST_BLOWS := 6.0

var done := {}
## By the path of the place: how far each pushed picture is from where it stood.
var moved := {}
## When something last did good, in hours, by "path node what".
var last := {}

var title := ""
var detail := ""
## Each is [words, detail, what to do].
var choices: Array = []
var chosen := 0
var _game: Game
var _at := Vector2.ZERO
var _x := 0.0
var _from := 0.0
var _spot: ActionSpot
var _is_free := false


func setup(game: Game) -> void:
	_game = game
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


# --- finding things ---

## The picture that lies on top at this spot, or null.
func sprite_at(at: Vector2) -> Sprite2D:
	var best: Sprite2D = null
	for node in _game.level.get_children():
		var sprite := node as Sprite2D
		if sprite == null or not sprite.visible or sprite.texture == null or sprite.centered or sprite.is_queued_for_deletion() or not Things.ALL.has(Hauling.picture_of(sprite).get_slice("_bare", 0)):
			continue
		var box := Hauling.box_of(sprite)
		if box.grow(2.0).has_point(at) and (best == null or box.get_area() <= Hauling.box_of(best).get_area()):
			best = sprite
	return best


## Everything usable that belongs to the picture, or that lies under the mouse.
func things_at(at: Vector2, sprite: Sprite2D) -> Array[Interactable]:
	var found: Array[Interactable] = []
	var box := Hauling.box_of(sprite).grow(3.0) if sprite else Rect2()
	for node in _game.level.get_children():
		var thing := node as Interactable
		if thing == null or thing is Fitting or thing is ActionSpot or thing.is_queued_for_deletion() or not thing.is_known():
			continue
		var spot := thing.global_position + thing.mark_at + thing.grab_at
		var under := thing.grab.x > 0.0 and absf(at.x - spot.x) < thing.grab.x and absf(at.y - spot.y) < thing.grab.y
		var on_the_floor := thing is Litter or thing is Stash and (thing as Stash).on_floor
		if under or sprite and not on_the_floor and box.has_point(thing.global_position):
			found.append(thing)
	return found


func open_at(at: Vector2) -> bool:
	close()
	var sprite := sprite_at(at)
	var things := things_at(at, sprite)
	var person := Pointing.person_at(_game, at)
	if person: # people first, then what is behind them
		things.push_front(person)
	if sprite == null and things.is_empty():
		return false
	if not (_game.is_lit_at(at) or absf(at.x - _game.survivor.world_x) < 70.0):
		_game.say("I can't make that out from here.")
		return false
	var id := Hauling.picture_of(sprite) if sprite else ""
	title = Things.called(id) if sprite and not person else things[0].seen_as()
	detail = Things.look(id) if sprite and not person else ""
	_x = at.x
	if sprite:
		var box := Hauling.box_of(sprite)
		_x = clampf(at.x, box.position.x + minf(16.0, box.size.x / 2.0), box.end.x - minf(16.0, box.size.x / 2.0))
	for thing in things:
		_add_uses(thing)
		if thing is Bed:
			detail = "It is " + Camp.words_for_bed(thing.comfort()) + "."
	if sprite:
		_add_actions(sprite, id)
	if choices.is_empty():
		_add("Look closer", "", func() -> void: _game.say(detail if detail else title + "."))
	choices = choices.slice(0, 11)
	_at = at
	_from = _game.survivor.world_x
	chosen = 0
	visible = true
	queue_redraw()
	return true


## A list that belongs to no place: what is picked happens right away, and it stays open while the survivor walks.
func open_list(called: String, rows: Array) -> void:
	close()
	title = called
	detail = ""
	choices = rows
	_is_free = true
	_at = _game.survivor.position + Vector2(0, -90)
	_from = _game.survivor.world_x
	chosen = 0
	visible = true
	queue_redraw()


## The drawers and boxes that rows_for has listed so far. Empty it before each round.
var told: Array[Stash] = []


## The same for one thing on its own, without opening anything: each is [words, detail, what to do], and for what E and
## R do anyway also the thing and whether it is R.
func rows_for(sprite: Sprite2D, things: Array[Interactable]) -> Array:
	var kept := [title, detail, choices]
	choices = []
	detail = Things.look(Hauling.picture_of(sprite)) if sprite else ""
	for thing in things:
		_add_uses(thing)
		_add_contents(thing)
	if sprite:
		_add_actions(sprite, Hauling.picture_of(sprite))
	var made := choices.filter(func(one: Array) -> bool: return one[0] != "Look closer")
	title = kept[0]
	detail = kept[1]
	choices = kept[2]
	return made


## One drawer can belong to several things under the mouse. It is only offered once.
func _add_contents(thing: Interactable) -> void:
	var stash := thing as Stash if thing is Stash else thing.searchable()
	if stash == null:
		return
	if stash in told:
		choices = choices.filter(func(one: Array) -> bool: return one.size() < 4 or one[3] != thing or one[4] == thing is Stash)
	else:
		told.append(stash)


## Everything about oneself is behind one of these. Whoever is badly hurt sees to that first.
func rows_for_me() -> Array:
	var made := [["Open my inventory", "", _game.open_bag]]
	var medical := ["Medical", _game.body.summary() if _game.body.injuries or _game.needs.stage("blood") == 0 else "low on blood", _game.open_body]
	if _game.body.is_urgent():
		made.push_front(medical)
	else:
		made.append(medical)
	if Threat.guests(_game):
		made.append([Threat.YELL, "very loud", Threat.yell.bind(_game)])
	if _game.inventory.has("phone"):
		made.append(["Open my phone", "", _game.open_phone])
	return made


## Right away when it is within arm's reach, otherwise after walking there.
func go_and_do(what: Callable, x: float) -> void:
	_x = x
	if absf(_game.survivor.world_x - x) < 44.0 and _game.survivor.is_free():
		what.call()
	else:
		_send(what)


func close() -> void:
	visible = false
	_is_free = false
	choices = []


func _add(words: String, more: String, what: Callable, whose := []) -> void:
	if not choices.any(func(one: Array) -> bool: return one[0] == words):
		choices.append([words, more, what] + whose)


## E and R of a thing, and what else its kind allows.
func _add_uses(thing: Interactable) -> void:
	if thing.prompt() != "":
		_add(thing.prompt(), "", func() -> void: _use(thing, false), [thing, false])
	if thing.second_prompt() != "":
		_add(thing.second_prompt(), "", func() -> void: _use(thing, true), [thing, true])
	if thing is Civilian and thing.yields.cuffed and not _game.alife.stops.holds(thing) and not _game.alife.custody.has(thing) and not _game.alife.holding.has(thing):
		_add("Get the handcuffs off", "", func() -> void: _game.alife.stops.is_freed_by_me(thing))
	if thing is Person and (thing.is_guest() or thing.can_be_searched()) and thing.can_be_threatened():
		_add("Threaten", "", (thing as Person).be_threatened.bind(_game))
	if thing is Folk and (_game.alife.partners.has(thing) or _game.alife.orders.takes_orders(thing)):
		_add("Tell them what to do", "or press V", _game.alife.orders.open_for.bind([thing]))
	if thing is Faucet:
		_add("Wash my face", "a minute", _wash_face.bind(thing))
		if _game.traces.has_method("clean_shoes"):
			_add("Clean my shoes", "3 minutes, water runs", _clean_shoes.bind(thing))
	if thing is Laptop and not thing is DesktopPc:
		_add("Take it", "a hand, or a place in the bag", _game.hauling.pick_up_laptop.bind(thing))
		_add("Take it apart for parts", _odds(), _scrap_laptop.bind(thing))
	if thing is Vent and thing.kind != "drop" and not (thing as Vent)._in_duct() and _game.building.vents_open.has(thing.room) and not _game.building.screws.get(thing.room, []).has(SCRAPPED):
		_add("Take the grille apart", "one metal scrap", _scrap_grille.bind(thing))
	if thing is Vent and thing.kind != "drop" and not (thing as Vent)._in_duct() and thing._kind() != "blocked" and _game.inventory.has("welder"):
		_add("Weld it shut", "for good, one metal scrap" if Vent.weld_needs(_game) == "" else "needs welder in hand, mask on, metal scrap", (thing as Vent).weld.bind(_game))
	if thing is RoomDoor and thing.front_of(_game) != "" and _game.building.doors[Building.place(thing.front_of(_game))] <= 0:
		_add("Repair the door", _mending(), mend.bind(thing))
	var boards := (thing as RoomDoor).barricade() if thing is RoomDoor else null
	if boards and boards.prompt() != "" and boards.prompt() != thing.second_prompt() and thing.second_prompt() != "Kick": # the lock comes first, but both work
		_add(boards.prompt(), "", func() -> void: boards.use(_game))
	if thing is RoomDoor and thing.is_a_door():
		_add("Listen at the door", "", _listen.bind(thing))
		if thing.has_peephole(_game):
			_add("Look through the peephole", "", _peep.bind(thing))
		var breaches := _game.breach.row_for(thing)
		if breaches:
			_add(breaches[0], breaches[1], _game.breach.start.bind(thing))
		_add("Knock", "it may be heard", _knock_door.bind(thing))
		if thing.front_of(_game) != "":
			_add("Call through the door", "it may be heard", _call_through.bind(thing))
	if thing is Gate and thing.can_be_shot():
		var gun := Pistol.for_locks(_game)
		if gun:
			var shots := Pistol.shots_for_lock(gun)
			_add("Shoot the lock", "%s, very loud, for good" % ("one shell" if gun.id == "shotgun" else "%d bullets" % shots), _game.pistol.shoot_open.bind(thing))
	if thing is Corpse and thing.has_outfit():
		_add("Take the uniform off", "it takes a while, and is heard", (thing as Corpse).undress.bind(_game))
	if thing is Corpse and thing.can_be_bagged():
		_add("Put it in a bag", _game.undertaking.says(thing), _game.undertaking.begin.bind(thing))
	if thing is Corpse and thing.bagged:
		_add("Look at the bag", "", _game.say.bind("I can still see the shape of a face."))
	elif thing is Corpse and not thing.covered:
		_add("Cover it with a sheet", "" if _game.inventory.has("sheet") else "needs a sheet", _cover.bind(thing))


func _use(thing: Interactable, second: bool) -> void:
	if not is_instance_valid(thing) or thing.is_queued_for_deletion():
		return
	if second:
		thing.second_use(_game)
	elif not _game.hail.takes(thing):
		thing.use(_game)
	_game.note_used(thing)


func _add_actions(sprite: Sprite2D, id: String) -> void:
	for what: String in Things.does(id):
		match what:
			"sit": _add("Sit down for a while", "15 minutes", _sit.bind(sprite))
			"cushions": _once(sprite, what, "Look between the cushions", "", _find.bind(0.45, "Crumbs, and a hair that is not human."))
			"rummage": _once(sprite, what, "Rummage through it", "5 minutes", _find.bind(0.6, "Nothing I could use."))
			"behind": _once(sprite, what, "Look behind it", "", _find.bind(0.18, "Dust, and the shape of where it always stood."))
			"under": _once(sprite, what, "Look under it", "", _find.bind(0.25, "Nothing. I looked twice."))
			"cut": _once(sprite, what, "Cut cloth from it", "2 pieces" if _has_sharp() else "needs something sharp", _cut)
			"push":
				_add("Push it to the left", "loud", _push.bind(sprite, -1.0))
				_add("Push it to the right", "loud", _push.bind(sprite, 1.0))
			"scrap": _once(sprite, what, "Take out the electronics", _odds(id), _scrap)
			"smash": _once(sprite, what, "Smash the glass", "very loud", _smash)
			"read": _once(sprite, what, "Read a chapter", "25 minutes", _read)
			"play": _add("Play a little", "it carries far", _play.bind(sprite, id))
			"train": _add("Train a little", "makes tired, clears the head", _train.bind(sprite))
			"wipe": _once(sprite, what, "Wipe it down", "10 minutes", _wipe)
			"water": _add("Water it", "" if _game.inventory.has("water") else "needs a bottle of water", _water.bind(sprite, id))
			"knock": _add("Knock on it", "it may be heard", _knock.bind(sprite))
	if Cover.words_for(id):
		_add(Cover.words_for(id), "not as good as a closet", func() -> void: Cover.begin(_game, sprite))
	for node in _game.level.get_children():
		if node is Fitting and node.sprite == sprite:
			if Hauling.CARRY.has(node.id):
				_add("Carry it", "both hands", func() -> void: _use(node, false))
			else:
				_add("Take it apart", _boards(node.id), func() -> void: _use(node, false))
	_add("Look closer", "", func() -> void: _game.say(detail if detail else title + "."))


## Offered until it was done. `what_to_do` gets the picture first.
func _once(sprite: Sprite2D, what: String, words: String, more: String, what_to_do: Callable) -> void:
	if not is_done(sprite, what):
		_add(words, more, func() -> void:
			if is_instance_valid(sprite) and not is_done(sprite, what):
				what_to_do.call(sprite))


func is_done(sprite: Sprite2D, what: String) -> bool:
	return (done.get(_game.level.scene_file_path, []) as Array).has([str(sprite.name), what])


func _mark(sprite: Sprite2D, what: String) -> void:
	(done.get_or_add(_game.level.scene_file_path, []) as Array).append([str(sprite.name), what])


## True at most once in so many hours.
func _may(sprite: Node, what: String, hours: float) -> bool:
	var key := "%s %s %s" % [Building.short(_game.level.scene_file_path), sprite.name, what]
	var now := _game.clock.day * 24.0 + _game.clock.hour
	if now - last.get(key, -INF) < hours:
		return false
	last[key] = now
	return true


## Boards, or the strength that they ask for.
func _boards(id: String) -> String:
	var lacks := Stats.lacks_strength(_game, Hauling.strength_for(id))
	return lacks if lacks else "%d boards, loud without a screwdriver" % Hauling.WOOD[id]


func _odds(id := "") -> String:
	var lacks := Stats.lacks_strength(_game, Hauling.strength_for(id))
	if lacks:
		return lacks
	var tool := _game.inventory.driver()
	return "needs a screwdriver" if tool == "" else "%d%%, a mistake is loud" % roundi(CAREFUL[tool] * 100.0)


func _has_sharp() -> bool:
	return SHARP.any(func(id: String) -> bool: return _game.inventory.has(id))


# --- picking one ---

func pick(index: int) -> void:
	if index < 0 or index >= choices.size():
		return
	var what: Callable = choices[index][2]
	var words: String = choices[index][0]
	var at_once := _is_free or words == "Look closer"
	close()
	if at_once:
		what.call()
		return
	_send(what)


func _send(what: Callable) -> void:
	if is_instance_valid(_spot):
		_spot.queue_free()
	_spot = ActionSpot.new()
	_spot.doing = what
	_spot.position = Vector2(_x, 280)
	_spot.reach = 40.0
	_game.level.add_child(_spot)
	_game._goal = _spot


func _process(_delta: float) -> void:
	if is_instance_valid(_spot) and _game._goal != _spot and _game._chosen != _spot:
		_spot.queue_free()
	if not visible:
		return
	if _game.is_busy_elsewhere() or _game.is_seized() or _game.survivor.is_hiding() or not _is_free and absf(_game.survivor.world_x - _from) > 40.0:
		close()
		return
	var over := _row_at(_pointer())
	if over >= 0 and _game._mouse_rests < 0.2:
		chosen = over
	queue_redraw()


## True when the key belongs to the list.
func press(key: Key) -> bool:
	if not visible:
		return false
	match key:
		KEY_ESCAPE, KEY_TAB: close()
		KEY_UP: chosen = posmod(chosen - 1, choices.size())
		KEY_DOWN, KEY_X: chosen = posmod(chosen + 1, choices.size())
		KEY_E, KEY_ENTER: pick(chosen)
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9: pick(key - KEY_1)
		_: return false
	return true


## A click anywhere else puts the list away.
func click() -> void:
	var over := _row_at(_pointer())
	if over >= 0:
		pick(over)
	else:
		close()


func _zoom() -> float:
	return maxf(1.0, BagScreen.zoom_for(get_viewport_rect().size))


func _pointer() -> Vector2:
	return _game._mouse / _zoom()


func box() -> Rect2:
	var room := get_viewport_rect().size / _zoom()
	var tall := 34.0 + choices.size() * ROW
	var at := (_game.screen.to_screen(_at) / _zoom() + Vector2(10, -20)).floor()
	return Rect2(at.clamp(Vector2(4, 4), (room - Vector2(WIDE + 4.0, tall + (32.0 if _game.help.visible else 4.0))).max(Vector2(4, 4))), Vector2(WIDE, tall))


func row(index: int) -> Rect2:
	var frame := box()
	return Rect2(frame.position + Vector2(3, 18 + index * ROW), Vector2(WIDE - 6.0, ROW))


func _row_at(at: Vector2) -> int:
	for i in choices.size():
		if row(i).has_point(at):
			return i
	return -1


func _draw() -> void:
	if not visible or choices.is_empty():
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _zoom())
	var frame := box()
	draw_rect(frame, Color(0.055, 0.06, 0.075, 0.93))
	draw_rect(frame, BagScreen.LINE, false, 1.0)
	_write(frame.position + Vector2(6, 12), title.to_upper(), BagScreen.INK)
	draw_rect(Rect2(frame.position + Vector2(4, 16), Vector2(WIDE - 8.0, 1)), BagScreen.LINE)
	for i in choices.size():
		var line := row(i)
		if i == chosen:
			draw_rect(line, Color(1, 1, 1, 0.1))
		_write(line.position + Vector2(3, 10), "%d" % (i + 1) if i < 9 else "", BagScreen.LINE)
		_write(line.position + Vector2(12, 10), choices[i][0], BagScreen.INK if i == chosen else BagScreen.DIM)
	_write(Vector2(frame.position.x + 6, frame.end.y - 5), choices[chosen][1], Color("c9a86a"))


func _write(at: Vector2, words: String, color: Color) -> void:
	draw_string(FONT, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)


# --- what the actions do ---

func _is_quiet() -> bool:
	if _game.mimic.gap() < 500.0:
		_game.say("Not now.")
		return false
	return true


## Works at it with the hands for some seconds. False when something came in between.
func _busy(seconds: float, sound := "", loud := 0.1) -> bool:
	var game := _game
	if not game.survivor.is_free():
		return false
	if sound != "":
		game.sounds.play(sound, game, _x, minf(1.0, loud * 2.0))
	game.be_heard(game.survivor.position, loud)
	await game.stand_facing(game.survivor.world_x, seconds * game.needs.slowness())
	return not game.is_seized()


func _sit(sprite: Sprite2D) -> void:
	if not _is_quiet():
		return
	_sink(sprite)
	await _game.pass_quietly(0.25)
	_game.needs.take({"rest": 0.03})
	if _may(sprite, "sit", 6.0):
		_game.needs.take({"sanity": 0.04})
		_game.say("Five minutes. Then fifteen.")
	else:
		_game.say("I can't sit still.")


## What is soft all through gives way under somebody and comes back up once they stand again.
func _sink(sprite: Sprite2D) -> void:
	if not Hauling.picture_of(sprite) in SOFT:
		return
	var foot := sprite.position.y + sprite.texture.get_height()
	var press := func(part: float) -> void:
		sprite.scale.y = 1.0 - part
		sprite.position.y = foot - sprite.texture.get_height() * (1.0 - part)
	var tween := sprite.create_tween()
	tween.tween_method(press, 0.0, 0.3, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(1.5)
	tween.tween_method(press, 0.3, 0.0, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)


func _find(sprite: Sprite2D, chance: float, nothing: String) -> void:
	var what: String = {"boxes": "rummage", "parcel": "rummage", "burst_case": "rummage", "pushchair": "rummage", "rubbish_bag": "rummage"}.get(Hauling.picture_of(sprite), "")
	if what == "":
		var can := Things.does(Hauling.picture_of(sprite))
		what = "cushions" if "cushions" in can else ("under" if "under" in can else "behind")
	if not await _busy(1.4, "soft", 0.12):
		return
	_mark(sprite, what)
	if what == "rummage":
		_game.clock.advance(0.08)
	# The same thing lies there every time the same game is played on.
	var luck := posmod(hash("%s %s" % [sprite.name, _game.level.scene_file_path]), 1000) / 1000.0
	if luck < chance:
		var item := Item.new(FINDS[posmod(hash("%s!" % sprite.name + _game.level.scene_file_path), FINDS.size())])
		_give(item)
		_game.say(item.title() + ".")
	else:
		_game.say(nothing)


func _give(item: Item) -> void:
	var held := [item]
	if not _game.inventory.take(held, 0):
		Stash.drop(_game.level, item, _game.survivor.world_x)


func _cut(sprite: Sprite2D) -> void:
	if not _has_sharp():
		_game.say("I need something sharp.")
	elif await _busy(2.4, "soft", 0.15):
		_mark(sprite, "cut")
		for i in 2:
			_give(Item.new("cloth"))
		_game.say("Good cloth. Sorry, whoever you are.")


## Furniture scrapes over the floor, with everything that belongs to it. In front of a door it keeps it shut.
func _push(sprite: Sprite2D, side: float) -> void:
	var level := _game.level
	var above := _game.hauling.burden(level, sprite)
	if above:
		_game.say("There is a %s on it." % above)
		return
	var box := Hauling.box_of(sprite)
	var space := level.space_around(box.get_center().x)
	if box.position.x + side * SHOVE < space.x - 30.0 or box.end.x + side * SHOVE > space.y + 30.0:
		_game.say("It won't go any further.")
		return
	if not _game.survivor.is_free():
		return
	_game.survivor.facing = side
	_game.sounds.play("drag", _game, box.get_center().x, 0.8)
	Stats.practise(_game, "push")
	_game.noise.emit(Vector2(box.get_center().x, 300), 0.6)
	_game._travelling = true
	var at := _game.survivor.world_x
	_game.survivor.act([{clip = "walk", time = 1.3, x = clampf(at + side * SHOVE, space.x, space.y), rounds = 1.0}])
	var parts := _belongings(level, sprite)
	var before := sprite.position.x
	var soaked := _game.bullets.scars.soaked
	var keys := {}
	for part in parts:
		if part is Sprite2D:
			keys[part] = Soaked.key_of(part)
	for i in 11:
		_shift(sprite, parts, before + side * SHOVE * (i + 1) / 11.0 - sprite.position.x)
		await _game.get_tree().create_timer(0.11).timeout
	_game._travelling = false
	for part in parts:
		if is_instance_valid(part) and part is Sprite2D and part.has_meta("stands"):
			part.get_meta("stands")[1] = part.position.x
			soaked.pushed(level, part, keys[part])
	var kept: Dictionary = moved.get_or_add(level.scene_file_path, {})
	kept[str(sprite.name)] = kept.get(str(sprite.name), 0.0) + side * SHOVE
	_game.needs.take({"rest": -0.01})
	if blocks_door(level):
		_game.say("Nothing gets through that door now.")


## `all` is false for a place that was just made: what somebody stood there is kept where it was last.
func _belongings(level: Level, sprite: Sprite2D, all := true) -> Array[Node]:
	var box := Hauling.box_of(sprite)
	var found: Array[Node] = []
	for node in level.get_children():
		if node is Loose:
			if box.grow(1.0).intersects(Hauling.box_of(node.sprite)) and (all or not node.sprite.has_meta("stands")):
				found.append_array([node, node.sprite])
			continue
		if node != sprite and node is Node2D and box.has_point(node.position) and (node is Interactable and not node is RoomDoor and not node is LightSwitch and not node is SideDoor and not node is Litter and not node is Intercom and not node is Vent and not node is WindowBlinds and not node is BalconyDoor and not node is ActionSpot and not (node is Stash and node.on_floor) or node is PixelLight and node.kind == PixelLight.Kind.GLOW):
			found.append(node)
	return found


static func _shift(sprite: Sprite2D, parts: Array[Node], by: float) -> void:
	sprite.position.x = roundf(sprite.position.x + by)
	for part in parts:
		if is_instance_valid(part):
			part.position.x = roundf(part.position.x + by)


## Pushed furniture stands in front of the way out of this place.
func blocks_door(level: Level) -> bool:
	for called: String in moved.get(level.scene_file_path, {}):
		var sprite := level.get_node_or_null(called) as Sprite2D
		if sprite == null or sprite.is_queued_for_deletion():
			continue
		var box := Hauling.box_of(sprite)
		for node in level.get_children():
			if node is RoomDoor and node.is_a_door() and node.position.x > box.position.x and node.position.x < box.end.x:
				return true
	return false


func _tool_or_say() -> String:
	var tool := _game.inventory.driver()
	if tool == "":
		_game.say("I need a screwdriver for that.")
	return tool


## Some parts come out whole. One slip, and something bursts for everyone to hear.
func _take_out(tool: String) -> bool:
	_game.clock.advance(0.12)
	Stats.practise(_game, "parts")
	if randf() < CAREFUL[tool]:
		_game.sounds.play("scrap", _game, _x, 0.5)
		_give(Item.new("electric_scrap"))
		_game.say("Relays, wire, a board. This is worth something.")
		return true
	_game.sounds.play("pops", _game, _x, 1.0)
	_game.noise.emit(Vector2(_x, 260), 0.95)
	_game.say("It burst. Everyone heard that.")
	if randf() < 0.3:
		_game.body.hurt("right_arm" if randf() < 0.5 else "left_arm", "cut")
	return false


func _scrap(sprite: Sprite2D) -> void:
	if not _game.hauling.is_strong_enough(Hauling.picture_of(sprite)):
		return
	var tool := _tool_or_say()
	if tool == "" or not await _busy(3.0 if tool == "power_driver" else 4.5, "screw", 0.3 if tool == "power_driver" else 0.18):
		return
	_mark(sprite, "scrap")
	_take_out(tool)
	_kill(_game.level, sprite)


## What a door still needs before it can be mended.
func _mending() -> String:
	var bag := _game.inventory
	var lacks := PackedStringArray()
	for one: Array in [[bag.has("slat"), "a board"], [bag.has("scrap_metal"), "metal scrap"], [bag.driver() != "", "a screwdriver"]]:
		if not one[0]:
			lacks.append(one[1])
	return "needs " + " and ".join(lacks) if lacks else "a board and metal scrap"


## A broken door hangs in its frame again. A front door takes its card as before, but half the blows.
func mend(door: Interactable) -> void:
	if _mending().begins_with("needs"):
		_game.say("It %s." % _mending())
		return
	_x = _game.survivor.world_x
	if not await _busy(5.0, "screw", 0.35) or not is_instance_valid(door) or _mending().begins_with("needs"):
		return
	_game.inventory.use_up("slat")
	_game.inventory.use_up("scrap_metal")
	_game.clock.advance(0.2)
	if door is SideDoor:
		door.mend()
	else:
		var room: String = door.front_of(_game)
		_game.building.doors[Building.place(room)] = ceili(maxf(Building.ROOMS[room][4], LEAST_BLOWS) * MENDED)
		if door is LockedDoor:
			door.mend()
		_game.mimic._dress_doors()
	_game.say("It hangs a little crooked. It closes.")


func _scrap_grille(vent: Vent) -> void:
	if _tool_or_say() == "" or not await _busy(2.5, "screw", 0.2):
		return
	(_game.building.screws.get_or_add(vent.room, []) as Array).append(SCRAPPED)
	_give(Item.new("scrap_metal"))


func _scrap_laptop(laptop: Laptop) -> void:
	var tool := _tool_or_say()
	if tool == "" or not await _busy(4.0, "screw", 0.18) or not is_instance_valid(laptop):
		return
	_take_out(tool)
	laptop.remove_from_group("interactables")
	laptop.queue_free()


## It never runs again, and looks like it.
func _kill(level: Level, sprite: Sprite2D) -> void:
	for part in _belongings(level, sprite):
		if part is Television or part is Microwave or part is WashingMachine or part is DesktopPc:
			if part.get("light"):
				(part.get_node(part.light) as PixelLight).switched_on = false
			part.remove_from_group("interactables")
			part.queue_free()
	sprite.modulate = Color(0.62, 0.62, 0.66)


func _smash(sprite: Sprite2D) -> void:
	if not _game.survivor.is_free():
		return
	_game.survivor.facing = signf(_x - _game.survivor.world_x) if absf(_x - _game.survivor.world_x) > 3.0 else _game.survivor.facing
	_game.survivor.act([{clip = "throw", time = 0.7, pictures = [2, 3, 5, 6, 7]}])
	await _game.get_tree().create_timer(0.42).timeout
	_mark(sprite, "smash")
	_game.sounds.play("glass", _game, _x, 1.0)
	_game.noise.emit(Vector2(_x, 240), 1.0)
	Stash.drop(_game.level, Item.new("glass_shard"), _x)
	_break(_game.level, sprite)
	if randf() < 0.25:
		_game.body.hurt("right_arm", "cut")
	_game.say("Everyone heard that.")


func _break(level: Level, sprite: Sprite2D) -> void:
	for part in _belongings(level, sprite):
		if part is Mirror or part is Television:
			if part is Television:
				(part.get_node(part.light) as PixelLight).switched_on = false
			part.remove_from_group("interactables")
			part.queue_free()
	var cracks := Cracks.new()
	cracks.over = Hauling.box_of(sprite).size
	sprite.add_child(cracks)


func _read(sprite: Sprite2D) -> void:
	if not _game.is_lit_at(sprite.position + sprite.texture.get_size() / 2.0):
		_game.say("Too dark to read.")
		return
	if not _is_quiet():
		return
	_mark(sprite, "read")
	await _game.pass_quietly(0.4)
	_game.needs.take({"sanity": 0.07})
	_game.say(Stats.study(_game, ""))


func _play(sprite: Sprite2D, id: String) -> void:
	var sound: String = {"guitar": "guitar", "record_player": "record"}.get(id, "piano")
	if not await _busy(4.2, sound, 0.55):
		return
	_game.noise.emit(Vector2(_x, 260), 0.65)
	if _may(sprite, "play", 8.0):
		_game.needs.take({"sanity": 0.09})
		_game.say("I had forgotten that I can do this.")
	else:
		_game.say("Once was enough.")


func _train(sprite: Sprite2D) -> void:
	if _game.needs.levels.rest < 0.3:
		_game.say("I can hardly stand.")
		return
	if not await _busy(4.0, "step", 0.3):
		return
	_game.clock.advance(0.3)
	Stats.practise(_game, "train")
	Stats.practise(_game, "lift")
	_game.needs.take({"rest": -0.07, "water": -0.04})
	_game.traces.heat = minf(1.0, _game.traces.heat + 0.35)
	if _may(sprite, "train", 10.0):
		_game.needs.take({"sanity": 0.07})
	_game.say("My head is quiet. The rest of me is not.")


func _wipe(sprite: Sprite2D) -> void:
	if not await _busy(3.0, "soft", 0.08):
		return
	_mark(sprite, "wipe")
	_game.clock.advance(0.16)
	_game.needs.take({"sanity": 0.03})
	_game.say("Clean. As if that mattered. It does.")


func _water(sprite: Sprite2D, id: String) -> void:
	if not _game.inventory.has("water"):
		_game.say("With what?")
		return
	if not await _busy(1.8, "soft", 0.05):
		return
	_game.inventory.use_up("water")
	if _may(sprite, "water", 20.0):
		_game.needs.take({"sanity": 0.02 if id == "dead_plant" else 0.05})
	_game.say("It is dead. I know." if id == "dead_plant" else "Drink. One of us should be fine.")


## With the knuckles, facing it. False when something came in between.
func knock_at(x: float) -> bool:
	_x = x
	return await _rap("knock_wood", 2, 0.2)


## The same, with one of the recordings, see DoorVoice.
func _rap(what: String, times: int, loud: float) -> bool:
	if not _game.survivor.is_free():
		return false
	_game.sounds.play(what, _game, _x, minf(1.0, loud * 2.0), DoorVoice.begins(what, times))
	return await _busy(DoorVoice.lasts(what, times) + 0.4, "", loud)


func _knock(sprite: Sprite2D) -> void:
	var what := "knock_wood" if Hauling.picture_of(sprite) == "wet_floor" else "knock_metal"
	if not await _rap(what, 2, 0.3):
		return
	_game.noise.emit(Vector2(_x, 250), 0.5)
	if _game.needs.levels.sanity >= 0.3:
		_game.say("Hollow.")
		return
	await _game.get_tree().create_timer(1.1).timeout # something knocks back, twice
	if is_instance_valid(sprite) and sprite.is_inside_tree():
		_game.sounds.play(what, _game, sprite.global_position.x, 0.4, DoorVoice.begins(what, 2))


## Cold, out of the bottle. Face, neck, arms.
func rinse() -> void:
	_x = _game.survivor.world_x
	if not _game.inventory.has("water") or not await _busy(RINSE_TAKES, "soft", 0.12):
		return
	_game.inventory.use_up("water")
	if not _game.inventory.take([Item.new("bottle")], 0):
		Stash.drop(_game.level, Item.new("bottle"), _game.survivor.world_x)
	_game.traces.rinsed()
	_game.needs.take({"sanity": 0.02})
	_game.clock.advance(0.05)
	_game.say(["Cold. Better.", "Half a litre I can't drink any more. Worth it."].pick_random())


func _wash_face(tap: Faucet) -> void:
	if not tap._turn_on(_game, 2.2) or not await _busy(2.0, "", 0.12):
		return
	if _may(tap, "face", 4.0):
		_game.needs.take({"sanity": 0.03, "rest": 0.01})
	_game.traces.grime = maxf(0.0, _game.traces.grime - 0.08)
	_game.say("Cold. Good.")


func _clean_shoes(tap: Faucet) -> void:
	if not tap._turn_on(_game, 4.0) or not await _busy(3.8, "", 0.2):
		return
	_game.traces.call("clean_shoes")
	_game.clock.advance(0.05)
	_game.say("No more dirt on the floor. For now.")


## What is on the other side: [seconds away in steps, or INF].
func _behind(door: RoomDoor) -> float:
	var mimic := _game.mimic
	if mimic.state == Mimic.State.AWAY or mimic.place != door.leads_to:
		return INF
	var there := _game.place_called(door.leads_to).get_node_or_null(door.arrive_at) as Node2D
	return absf(mimic.x - there.position.x) if there else INF


func _listen(door: RoomDoor) -> void:
	if not await _busy(1.6, "", 0.02):
		return
	var far := _behind(door)
	if far < 90.0 and _game.mimic.looks_human():
		_game.say("Somebody stands right behind this door. I can't hear them breathe.")
		return
	_game.say("It is right behind this door." if far < 90.0 else ("Steps. Dragging. Not far." if far < 420.0 else ("Something is in there." if far < INF else "Nothing. I think.")))


func _peep(door: RoomDoor) -> void:
	if not await _busy(1.2, "", 0.02):
		return
	var far := _behind(door)
	if far < 60.0 and _game.mimic.looks_human():
		_game.needs.take({"sanity": -0.02})
		var bright := _game.building.is_bright(door.leads_to)
		_game.say("%s, by the clothes. Right up against the door. Not blinking." % Careers.ALL[_game.mimic.looks_like].name if bright else "Somebody stands there in the dark. They don't move at all.")
	elif far < 60.0:
		_game.needs.take({"sanity": -0.05})
		_game.say("Black. Something is standing against it.")
	elif far < 260.0:
		_game.needs.take({"sanity": -0.02})
		_game.say("It is out there. It is looking the other way. I think it is.")
	else:
		var bright := _game.building.is_bright(door.leads_to) if _game.building.is_hall(door.leads_to) else true
		_game.say("An empty hall." if bright else "Only black. The lights are off out there.")


## Heard on the other side as well.
func _knock_door(door: RoomDoor) -> void:
	_x = door.global_position.x
	var panicked: bool = _game.mimic.state == Mimic.State.HUNT and _game.mimic.is_here() or _game.needs.levels.sanity < 0.25
	var what := DoorVoice.sound_of(door.is_metal(), panicked)
	if not await _rap(what, 7 if panicked else 3, 0.35):
		return
	_game.noise.emit(_game.survivor.position, 0.7)
	var there := _game.place_called(door.leads_to).get_node_or_null(door.arrive_at) as Node2D
	if there:
		_game.mimic.hear(door.leads_to, there.position.x, 0.7, true)
	if not await _listens_at(door):
		return
	var one := _who_answers(door.leads_to, there.position.x) as Civilian if there else null
	if one:
		one.answer_through(door)
		return
	_game.say("Nobody answers." if _behind(door) == INF else "Something came closer.")


const CALLS := ["Hello? Is anybody there?", "Is somebody there?", "Hello? Say something."]
## How far from the door somebody still answers.
const ANSWERS_FROM := 280.0
const ANSWERS_AFTER := 1.1


## A moment of silence before somebody answers. No conversation can begin while the survivor still turns away from the door.
## False when something came in between.
func _listens_at(door: RoomDoor) -> bool:
	await _game.get_tree().create_timer(ANSWERS_AFTER).timeout
	for i in 60:
		if _game.is_between_places() or _game.is_seized() or not is_instance_valid(door) or door.get_parent() != _game.level:
			return false
		if _game.survivor.is_free():
			return true
		await _game.get_tree().process_frame
	return false


## Whoever stands on the other side answers, if they want to. It hears that as well, and it can talk.
func _call_through(door: RoomDoor) -> void:
	if not await _busy(0.5, "", 0.0):
		return
	var line: String = CALLS.pick_random()
	_game.speech.note("You", line)
	_game.said.append(line)
	_game.be_heard(_game.survivor.position, 0.45)
	var there := _game.place_called(door.leads_to).get_node_or_null(door.arrive_at) as Node2D
	if there == null:
		return
	_game.mimic.hear(door.leads_to, there.position.x, 0.45, true)
	if not await _listens_at(door):
		return
	var one := _who_answers(door.leads_to, there.position.x)
	if one is Folk:
		one.answer_through(door)
	elif one:
		_game.speech.say_from("Identify yourself! Name and room number!" if one is Soldier else Cast.of("convert", "knocks").pick_random(), one.place, one.x, Speech.SHOUT, Speech.How.DOOR)
	elif _behind(door) < ANSWERS_FROM:
		_game.hear_words(door.leads_to, _game.mimic.x)
	else:
		_game.say("Nobody answers.")


func _who_answers(place: String, x: float) -> Person:
	var best: Person = null
	var all: Array = _game.alife.everybody() + _game.converts.alive()
	for one: Person in all:
		if one.place != place or absf(one.x - x) > (ANSWERS_FROM if not one is Civilian else INF) or one is Soldier and (not one.is_awake() or one.is_in_fight()) or one is Convert and one.is_open():
			continue
		if best == null or absf(one.x - x) < absf(best.x - x):
			best = one
	return best


func _cover(body: Corpse) -> void:
	if not _game.inventory.has("sheet"):
		_game.say("With what?")
	elif await _busy(2.2, "soft", 0.12):
		_game.inventory.use_up("sheet")
		body.covered = true
		body.queue_redraw()
		_game.needs.take({"sanity": 0.08})
		_game.say("It is not much. It is something.")


# --- places and saves ---

## Call for every place that was just made, after Hauling.
func fit_out(level: Level, path: String) -> void:
	for called: String in moved.get(path, {}):
		var sprite := level.get_node_or_null(called) as Sprite2D
		if sprite and not sprite.is_queued_for_deletion():
			_shift(sprite, _belongings(level, sprite, false), moved[path][called])
	for one: Array in done.get(path, []):
		var sprite := level.get_node_or_null(one[0]) as Sprite2D
		if sprite == null or sprite.is_queued_for_deletion():
			continue
		if one[1] == "scrap":
			_kill(level, sprite)
		elif one[1] == "smash":
			_break(level, sprite)


func to_save() -> Dictionary:
	return {done = done.duplicate(true), moved = moved.duplicate(true), last = last.duplicate()}


func from_save(kept: Dictionary) -> void:
	done = kept.get("done", {}).duplicate(true)
	moved = kept.get("moved", {}).duplicate(true)
	last = kept.get("last", {}).duplicate()
