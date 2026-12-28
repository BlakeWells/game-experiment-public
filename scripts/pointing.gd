class_name Pointing
extends RefCounted
## What the mouse is on, and everything that can be done there. What lies on top comes first, then what it stands on,
## and with the mouse on the survivor, what they can do with what they carry. The wheel goes through all of it, a click
## or E does it. Attention draws the same list as a card, the label at the thing shows one line of it.

## How far beside a small thing the mouse may be.
const MISSES := 16.0
## This close a hand can feel what it is, also in the dark.
const FELT := 84.0
const EVERY := 0.12
## People are found this far beside them. At a door the mouse has to be right on them.
const NEAR_PEOPLE := Vector2(8, 6)
## The survivor's body, from the middle of the picture.
const BODY := Rect2(-12, -52, 24, 116)
## With more parts than this, such as a kitchen, only those right under the mouse count.
const PARTS := 2
## Added to the size of what lies below a body, so that it comes after everything else.
const UNDER := 1.0e7

## What things are called that otherwise only say what can be done with them. The class first, then what it extends.
const NAMES := {
	"SideDoor": "Door", "Gate": "Gate", "StairGate": "Locked stairs", "Shutter": "Shutter", "Blockade": "Barricade",
	"RoomDoor": "Door", "LockedDoor": "Door", "WedgedDoor": "Door", "ExitDoor": "Exit", "FloorDoor": "Door", "BalconyDoor": "Balcony door",
	"WeakWall": "Wall", "InnerStairs": "Stairs", "Closet": "Closet", "ComputerDesk": "Computer", "DesktopPc": "Computer", "Lift": "Elevator",
	"Toilet": "Toilet", "Tracker": "Motion tracker", "Tripwire": "Tripwire", "LooseCeiling": "Loose ceiling", "WindowBlinds": "Blinds",
}

## Each is {words, more, what, thing, second, of, x}: `x` is where one goes for it, `of` is the name of what it belongs to. `thing` is only set for
## what E and R do anyway.
var rows: Array[Dictionary] = []
var picked := 0
## Whether that line was looked for. Otherwise it is always the first, the plain use of what is under the mouse.
var _is_choice := false
var title := ""
var detail := ""
## In the room.
var box := Rect2()
var thing: Interactable
## Whoever the mouse is on or near. `talks_first` also counts those who only stand beside the survivor.
var person: Person
var talks_first := false
## The first line is not what the mouse is on does first, because that was done already.
var moved_on := false
var _game: Game
var _about := []
var _wait := 0.0
var _was_at := Vector2.INF


func update(game: Game, at: Vector2, delta: float) -> void:
	_game = game
	_wait -= delta
	if game.looks_closely and is_on_something() and game.attention.has_mouse(delta): # on the way to a line of the card, or on it
		if thing != null and not is_instance_valid(thing):
			forget()
			return
		var over := game.attention.row_at()
		if over >= 0:
			picked = over
			_is_choice = true
		return
	if _wait > 0.0 and at.distance_to(_was_at) < 1.5 and (thing == null or is_instance_valid(thing)):
		return
	_wait = EVERY
	_was_at = at
	_survey(at)


func forget() -> void:
	rows.clear()
	thing = null
	person = null
	talks_first = false
	moved_on = false
	title = ""
	detail = ""
	_about = []
	_wait = 0.0


## Something is there, whether or not it allows anything.
func is_on_something() -> bool:
	return title != ""


## Close enough for the hands. Further away only a click walks there.
func is_near() -> bool:
	return row().get("of", "") == "" or absf(row().x - _game.survivor.world_x) < 60.0


func row() -> Dictionary:
	return rows[picked] if picked < rows.size() else {}


## True when there was something to scroll through.
func scroll(step: int) -> bool:
	if rows.size() < 2:
		return false
	picked = posmod(picked + step, rows.size())
	_is_choice = true
	return true


## Does the picked line, after walking there if need be.
func do_it() -> void:
	var one := row()
	if one.is_empty():
		return
	if one.thing and is_instance_valid(one.thing) and not one.second:
		_game._click(one.thing)
	elif one.of == "":
		one.what.call() # to oneself: nowhere to go
	else:
		_game.actions.go_and_do(one.what, one.x)
	_wait = 0.0


# --- finding out ---

func _survey(at: Vector2) -> void:
	var before := row() if _is_choice else {}
	var was := title
	var groups := _groups(at)
	var about := groups.map(func(group: Dictionary) -> Variant: return group.sprite if group.sprite else group.things[0])
	var on_me := BODY.has_point(at - _game.survivor.position) and not _game.survivor.is_hiding()
	forget()
	_wait = EVERY
	_about = about
	_game.actions.told.clear()
	var given_up := _game.someone_to_talk_to()
	var door := _game.way_at_hand() if given_up == null or not given_up.has_given_up() else null
	person = person_at(_game, at, Vector2.ZERO if door else NEAR_PEOPLE)
	if door and on_me and not _game.looks_closely: # the survivor stands in front of them
		person = null
	var beside := person if person or _game.looks_closely else _game.someone_to_talk_to()
	var first := beside if beside == person or door == null else null
	if first:
		talks_first = first.is_open_to_talk()
		_add_group({sprite = null, things = [first] as Array[Interactable], area = 0.0, direct = true}, at)
	for group: Dictionary in groups.slice(0, 3):
		_add_group(group, at)
	if beside and first == null and is_on_something(): # at a door: talking comes after it
		_add_group({sprite = null, things = [beside] as Array[Interactable], area = 0.0, direct = true}, at)
	if on_me:
		_add_me()
	if not talks_first:
		_move_on()
	picked = 0
	_is_choice = false
	if before and title == was: # the same line stays picked while things around it change
		for i in rows.size():
			if rows[i].words == before.words and rows[i].of == before.of:
				picked = i
				_is_choice = true


## What was done once makes room for what is still left there, and in the end for the next thing nearby. All of it stays
## in the list. Looking closely only shows what is there.
func _move_on() -> void:
	if thing == null:
		return
	if thing.leads_with_second():
		var second := rows.find_custom(func(one: Dictionary) -> bool: return one.thing == thing and one.second)
		if second > 0:
			rows.push_front(rows.pop_at(second))
			moved_on = true
	elif thing in [_game.finished, _game.passed] and thing.is_exhausted() and not _game.looks_closely:
		_game.passed = thing
		var next := _game.next_after(thing)
		if next:
			var second := next.leads_with_second()
			rows = rows.filter(func(one: Dictionary) -> bool: return one.thing != next or one.second != second)
			rows.push_front({words = next.second_prompt() if second else next.prompt(), more = "", what = func() -> void: _game.actions._use(next, second), thing = next, second = second, of = next.seen_as(), x = next.global_position.x})
			moved_on = true


func _add_group(group: Dictionary, at: Vector2) -> void:
	var sprite: Sprite2D = group.sprite
	var things: Array[Interactable] = group.things
	var id := Hauling.picture_of(sprite) if sprite else ""
	var called: String = Things.called(id) if sprite and not (things and group.direct) else things[0].seen_as()
	var says_what_it_does := false # a door whose name is "Pick the lock" still has to offer that
	if things and called == things[0].prompt() and not things[0] is LookAt:
		var name_of: String = NAMES.get((things[0].get_script() as Script).get_global_name(), "")
		says_what_it_does = name_of != ""
		if says_what_it_does and called != things[0].get("where"):
			called = name_of
	var place := Hauling.box_of(sprite) if sprite and not (things and group.direct) else grab_of(things[0])
	var x := clampf(at.x, place.position.x + minf(16.0, place.size.x / 2.0), place.end.x - minf(16.0, place.size.x / 2.0))
	if title == "":
		title = called
		detail = Things.look(id) if sprite else ""
		box = place
		thing = things[0] if things else null
	for line: Array in _game.actions.rows_for(sprite, things):
		if line[0] == called and line.size() < 4: # it only says what it is
			continue
		rows.append({words = "Go in" if line[0] == called and things and called == things[0].get("where") else line[0], more = line[1], what = line[2], thing = line[3] if line.size() > 3 else null, second = line[4] if line.size() > 4 else false, of = called, x = x})


func _add_me() -> void:
	for line: Array in _game.actions.rows_for_me():
		if title == "":
			title = "Me"
			box = Rect2(BODY.position + _game.survivor.position, BODY.size)
		rows.append({words = line[0], more = line[1], what = line[2], thing = null, second = false, of = "", x = _game.survivor.world_x})


## Whoever is at or right beside a point of the room, if the survivor sees them. In a fight only right under the mouse.
static func person_at(game: Game, at: Vector2, margin := NEAR_PEOPLE) -> Person:
	var best: Person = null
	for one in people(game):
		var beside := margin if one.is_open_to_talk() else Vector2.ZERO
		if grab_of(one).grow_individual(beside.x, beside.y, beside.x, beside.y).has_point(at) and (best == null or absf(one.x - at.x) < absf(best.x - at.x)):
			best = one
	return best


## Everybody the survivor sees here and can do something with.
static func people(game: Game) -> Array[Person]:
	var found: Array[Person] = []
	for node in game.get_tree().get_nodes_in_group("interactables"):
		var one := node as Person
		if one and one.reach > 0.0 and one.is_known() and one.prompt() != "" and game.sight.visible_at(one.x) > 0.5 and (absf(one.x - game.survivor.world_x) < FELT or game.is_lit_at(one.global_position + one.mark_at)):
			found.append(one)
	return found


static func grab_of(one: Interactable) -> Rect2:
	return Rect2(one.global_position + one.mark_at + one.grab_at - one.grab, one.grab * 2.0)


## Everything there that is more than a picture, what lies on top first.
func things_at(game: Game, at: Vector2) -> Array:
	_game = game
	var all := []
	for group: Dictionary in _groups(at):
		all.append_array(group.things)
	return all


## From the smallest to the largest: {sprite, things, area, direct}.
func _groups(at: Vector2) -> Array[Dictionary]:
	var sprites: Array[Sprite2D] = []
	var things: Array[Interactable] = []
	for node in _game.level.get_children():
		if node.is_queued_for_deletion():
			continue
		var sprite := node as Sprite2D
		if sprite and sprite.visible and sprite.texture and not sprite.centered and Things.ALL.has(Hauling.picture_of(sprite).get_slice("_bare", 0)):
			sprites.append(sprite)
		var one := node as Interactable
		if one and not one is Fitting and not one is ActionSpot and one.grab.x > 0.0 and one.reach > 0.0 and one.is_known() and one.seen_as() != "" and absf(one.global_position.x - at.x) < 260.0:
			things.append(one)
	var found: Array[Dictionary] = []
	if not (_game.is_lit_at(at) or absf(at.x - _game.survivor.world_x) < FELT):
		return found
	var owned := {}
	for one in things:
		var owner := _owner_of(one, sprites)
		if owner:
			owned.get_or_add(owner, []).append(one)
		elif grab_of(one).has_point(at):
			found.append({sprite = null, things = [one] as Array[Interactable], area = grab_of(one).get_area(), direct = true})
	for sprite in sprites:
		var under := Hauling.box_of(sprite).grow(2.0).has_point(at)
		var direct: Array[Interactable] = []
		var others: Array[Interactable] = []
		for one: Interactable in owned.get(sprite, []):
			if grab_of(one).has_point(at):
				direct.append(one)
			else:
				others.append(one)
		if not under and direct.is_empty():
			continue
		direct.sort_custom(func(a: Interactable, b: Interactable) -> bool: return grab_of(a).get_center().distance_to(at) < grab_of(b).get_center().distance_to(at))
		# What is small enough to be a thing of its own, such as a laptop on a desk, comes before what it is on.
		for one: Interactable in direct.duplicate():
			if grab_of(one).get_area() < Hauling.box_of(sprite).get_area() * 0.5:
				direct.erase(one)
				found.append({sprite = null, things = [one] as Array[Interactable], area = grab_of(one).get_area(), direct = true})
		if not under and direct.is_empty():
			continue
		if owned.get(sprite, []).size() <= PARTS:
			direct.append_array(others)
			others.clear()
			direct = direct.filter(func(one: Interactable) -> bool: return not found.any(func(group: Dictionary) -> bool: return one in group.things))
		var area := Hauling.box_of(sprite).get_area()
		found.append({sprite = sprite, things = direct, area = area, direct = owned.get(sprite, []).size() > PARTS})
	if found.is_empty(): # a small thing just missed
		var least := MISSES
		for one in things:
			var place := grab_of(one)
			var off := at.distance_to(at.clamp(place.position, place.end))
			if off < least:
				least = off
				found = [{sprite = null, things = [one] as Array[Interactable], area = 0.0, direct = true}]
	if found.any(func(group: Dictionary) -> bool: return group.things.any(func(one: Interactable) -> bool: return one is Corpse)):
		for group in found:
			if _is_under_bodies(group):
				group.area += UNDER
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.area < b.area)
	return found


## Blood and what was trodden into the floor: a body lies on top of it, however small it is.
static func _is_under_bodies(group: Dictionary) -> bool:
	if group.sprite:
		return Hauling.picture_of(group.sprite).begins_with("blood")
	return group.things[0] is Litter or group.things[0] is BrokenGlass


## The smallest picture that a thing is a part of. What lies on the floor belongs to nothing.
static func _owner_of(one: Interactable, sprites: Array[Sprite2D]) -> Sprite2D:
	if one is Litter or one is Corpse or one is WeakWall or one is Stash and (one as Stash).on_floor:
		return null
	var best: Sprite2D = null
	for sprite in sprites:
		var place := Hauling.box_of(sprite).grow(3.0)
		if (place.has_point(one.global_position + one.mark_at) or place.has_point(one.global_position)) and (best == null or place.get_area() < Hauling.box_of(best).grow(3.0).get_area()):
			best = sprite
	return best
