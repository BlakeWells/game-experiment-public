class_name Gadgets
extends RefCounted
## Motion sensors and tripod cameras: things out of the bag that are set up somewhere and tell the computers they are
## connected to what happens there. The one that stands is kept in Hauling.stands, as ["gadget", x, y, side, about], with
## `about` = {id, tag, broken, log}. Everyone who moves sets a sensor off. It cannot tell who that was, only that the
## survivor's own phone was there.

const KIND := "gadget"
## By item: its name, the seconds it takes to set up, and its sound.
const ALL := {"motion_sensor": ["Sensor", 1.2, "switch"], "tripod_camera": ["Tripod", 3.2, "screw"], UvLamps.ITEM: ["UV light", 0.0, "screw"]}
## How far to either side a sensor feels movement, never through a wall or a closed door.
const FEELS := 150.0
const EVERY := 0.25
## Who moves less than this from one look to the next counts as standing still.
const STILL := 2.0
## Seconds without movement until the next one is a new entry, and how many entries it remembers.
const QUIET := 6.0
const REMEMBERS := 12
const BEEPS := 0.35
## Seconds until the survivor says again that a computer in the room beeped.
const SAYS_AGAIN := 45.0
## Game hours that a sensor feels anything on one set of batteries. A tripod has a battery of its own that outlasts all of this.
const LASTS := 72.0
## Where hands reach on a wall, and how far a sensor stays from the ceiling and the floor.
const HIGHEST := 158.0
const LOWEST := 270.0
## Where the feet of a tripod stand.
const FOOT := 306.0

static var _pictures := {}

## The number that the last one got.
var last_tag := 0
var _game: Game
var _wait := 0.0
var _was := {}
var _said_at := -INF


func _init(game: Game) -> void:
	_game = game


static func is_one(item: Item) -> bool:
	return item != null and (ALL.has(item.id) or SetLights.is_one(item) or CanWires.is_one(item))


static func needs_floor(item: Item) -> bool:
	return item.id in ["tripod_camera", UvLamps.ITEM, CanWires.ITEM] or SetLights.is_one(item) and SetLights.ALL[item.id].where == "floor"


## How far down it reaches.
static func foot_of(item: Item) -> float:
	return CanWires.FOOT if CanWires.is_one(item) else FOOT


## A strip of diodes only holds on a wall.
static func needs_wall(item: Item) -> bool:
	return SetLights.is_one(item) and SetLights.ALL[item.id].where == "wall"


## Kept in memory, because a picture that is only drawn by hand would be thrown away too early.
static func picture(id: String, side := 1.0) -> Texture2D:
	var file := "res://art/gadgets/%s%s.png" % [id, "_left" if side < 0.0 and id == "tripod_camera" else ""]
	if not _pictures.has(file):
		_pictures[file] = load(file)
	return _pictures[file]


static func name_of(one: Array) -> String:
	return "%s %d" % [ALL[one[4].id][0], one[4].tag]


# --- setting up and taking down -----------------------------------------------------------------------------------

## `at` is the upper left corner of its picture.
func set_up(item: Item, at: Vector2, side: float) -> void:
	if SetLights.is_one(item):
		await _game.set_lights.set_up(item, at, side)
		return
	if CanWires.is_one(item):
		await _game.can_wires.set_up(item, at)
		return
	var how: Array = ALL[item.id]
	var level := _game.level
	var middle := at.x + picture(item.id).get_width() / 2.0
	if item.id == UvLamps.ITEM: # it is kept there, and takes an hour
		_game.uv_lamps.set_down(item, middle)
		return
	_game.sounds.play(how[2], _game, middle, 0.25)
	_game.be_heard(_game.survivor.position, 0.08)
	await _game.stand_facing(_game.survivor.world_x, how[1] * _game.needs.slowness())
	if _game.is_seized() or _game.level != level or not _let_go_of(item):
		return
	if item.tag == 0:
		last_tag += 1
		item.tag = last_tag
	var one := [KIND, at.x, at.y, side, {id = item.id, tag = item.tag, broken = false, log = []}]
	if item.id == "motion_sensor":
		one[4].runs_out = _game.traces.now() + item.about.get("left", LASTS)
	(_game.hauling.stands.get_or_add(level.scene_file_path, []) as Array).append(one)
	put_up(level, one)
	_game.say("%s. %s" % [name_of(one), "It is connected." if _is_linked(item.tag) else "Now a computer has to find it."])


func _let_go_of(item: Item) -> bool:
	for place: Array in _game.inventory.places():
		var i := place.find(item)
		if i >= 0:
			place[i] = null
			_game.inventory.clothes_changed.emit()
			return true
	return false


## Makes the thing itself out of what is kept of it.
static func put_up(level: Level, one: Array) -> void:
	if not ALL.has(one[4].id):
		return
	var made: Interactable = TripodCamera.new() if one[4].id == "tripod_camera" else MotionSensor.new()
	made.stand(one)
	level.add_child(made, true)


## Back into the bag. A broken one only gives parts.
func take_down(thing: Interactable, one: Array) -> void:
	var item := Item.new("electric_scrap" if one[4].broken else one[4].id)
	if not one[4].broken:
		item.tag = one[4].tag
		if one[4].has("runs_out"):
			item.about.left = maxf(0.0, one[4].runs_out - _game.traces.now())
	var hand: Array[Item] = [item]
	if not _game.inventory.take(hand, 0):
		_game.say("No room for it.")
		return
	(_game.hauling.stands[_game.level.scene_file_path] as Array).erase(one)
	thing.remove_from_group("interactables")
	thing.queue_free()
	_game.sounds.play("soft", _game, thing.global_position.x, 0.25)
	_game.be_heard(_game.survivor.position, 0.05)


## Whether there is anything left in it.
func is_running(one: Array) -> bool:
	return _game.traces.now() < one[4].get("runs_out", INF)


func fill_up(one: Array) -> void:
	one[4].runs_out = _game.traces.now() + LASTS


## Two new ones out of my pockets.
func change_batteries(one: Array) -> void:
	_game.sounds.play("switch", _game, _game.survivor.position.x, 0.2)
	await _game.stand_facing(_game.survivor.world_x, 1.6 * _game.needs.slowness())
	if _game.is_seized() or not _game.inventory.has("batteries"):
		return
	_game.inventory.use_up("batteries")
	fill_up(one)
	_game.say("New batteries. That lasts three days.")


## Everything that is set up anywhere: [path of the place, what is kept of it], in the order of their numbers.
func all() -> Array:
	var found := []
	for path: String in _game.hauling.stands:
		for one: Array in _game.hauling.stands[path]:
			if one[0] == KIND and ALL.has(one[4].id):
				found.append([path, one])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[1][4].tag < b[1][4].tag)
	return found


## Why a sensor would not stay there, or "".
static func trouble_on_wall(level: Level, at: Vector2) -> String:
	for node in level.get_children():
		if (node is RoomDoor or node is Lift or node is Closet) and absf(at.x - node.position.x) < 32.0 and not node is Vent:
			return "Not on a door."
		if node is SideDoor and absf(at.x - node.position.x - node.wall_width / 2.0) < node.wall_width / 2.0 + 6.0:
			return "Not on a door."
		if node is WindowLight and at.y < 230.0 and Array(node.panes).any(func(pane: Vector2) -> bool: return at.x > node.position.x + pane.x - 4.0 and at.x < node.position.x + pane.y + 4.0):
			return "It won't stick to glass."
	return ""


# --- movement -----------------------------------------------------------------------------------------------------

func update(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY
	var sensors := all().filter(func(found: Array) -> bool: return found[1][4].id == "motion_sensor" and is_running(found[1]))
	var armed := _game.set_lights.armed()
	var wires := _game.can_wires.hanging()
	if sensors.is_empty() and armed.is_empty() and wires.is_empty():
		_was.clear()
		return
	var now := {}
	var moving := []
	for who: Object in Behavior.everybody(_game) + [_game.survivor]:
		if who is Parasite: # too low for the beam
			continue
		var is_me := who == _game.survivor
		var id := who.get_instance_id()
		now[id] = [_game.level.scene_file_path if is_me else who.place, _game.survivor.world_x if is_me else who.x]
		var before: Array = _was.get(id, [])
		if before and before[0] == now[id][0] and absf(now[id][1] - before[1]) > STILL:
			moving.append(now[id] + [signf(now[id][1] - before[1]), is_me, who, before[1]])
	_was = now
	for one: Array in moving:
		for found: Array in sensors:
			var sensor: Array = found[1]
			var x: float = sensor[1] + picture("motion_sensor").get_width() / 2.0
			if found[0] == one[0] and absf(one[1] - x) < FEELS and not is_walled_off(_game.place_called(one[0]), x, one[1]):
				_feel(found[0], sensor, one[2], one[3])
		for found: Array in armed:
			var x := SetLights.middle_of(found[1])
			if found[0] == one[0] and absf(one[1] - x) < FEELS and not is_walled_off(_game.place_called(one[0]), x, one[1]):
				_game.set_lights.passes(found, one[4])
		for found: Array in wires:
			if found[0] == one[0] and not one[3] and (one[1] - CanWires.middle_of(found[1])) * (one[5] - CanWires.middle_of(found[1])) <= 0.0:
				_game.can_wires.passes(found, one[4], absf(one[1] - one[5]) / EVERY)


## A closed door is between the two. Also for places that are not on the screen.
static func is_walled_off(level: Level, a: float, b: float) -> bool:
	return level.get_children().any(func(node: Node) -> bool:
		if not node is SideDoor or not node.is_blocking():
			return false
		var door: float = node.position.x + node.wall_width / 2.0
		return door > minf(a, b) and door < maxf(a, b))


## How far one sees from `x` to that side: to the next closed door, or to the end of the place.
static func wall_from(level: Level, x: float, side: float) -> float:
	var end := level.width if side > 0.0 else level.start
	for node in level.get_children():
		if node is SideDoor and node.is_blocking():
			var door: float = node.position.x + node.wall_width / 2.0
			if (door - x) * side > 0.0 and (door - end) * side < 0.0:
				end = door
	return end


## One entry: when it began, when it ended, which way it went last, and whether that was only the survivor.
func _feel(path: String, one: Array, side: float, is_me: bool) -> void:
	var now := _game.traces.now()
	for node in _game.place_called(path).get_children():
		if node is MotionSensor and node.kept == one:
			node.blink()
	var log: Array = one[4].log
	for i in range(log.size() - 1, -1, -1):
		if log[i][3] == is_me:
			if (now - log[i][1]) * _game.clock.seconds_per_hour < QUIET:
				log[i][1] = now
				log[i][2] = side
				return
			break
	log.append([now, now, side, is_me])
	if log.size() > REMEMBERS:
		log.pop_front()
	if not is_me:
		_tell(path, one)


# --- computers ----------------------------------------------------------------------------------------------------

## Every computer in the places that were entered, and the laptops that the survivor carries: [path, x, what it keeps].
func _computers() -> Array:
	var found := []
	for path: String in _game._places:
		for node: Node in (_game._places[path] as Level).get_children():
			if node is Laptop and not node.in_hand and not node.is_queued_for_deletion():
				found.append([path, node.position.x, node.links(), node.battery > 0.0 and (not node.needs_power or node.plugged and _game._places[path].power)])
			elif node is ComputerDesk:
				var light := node.get_node_or_null(node.light) as PixelLight
				found.append([path, node.position.x, _game.computer._desk.links, _game._places[path].power and light != null and light.switched_on])
	for item: Item in _game.inventory.carried():
		if item.id == Item.LAPTOP:
			found.append([_game.level.scene_file_path, _game.survivor.world_x, Laptop.links_in(item.about), item.about.get("battery", 1.0) > 0.0 and not item.about.get("needs_power", false)])
	return found


func _is_linked(tag: int) -> bool:
	return _computers().any(func(one: Array) -> bool: return tag in one[2].tags)


## A connected computer beeps wherever it stands, if its sound is on. Only the survivor cares about that sound: nobody else
## goes by it yet.
func _tell(path: String, one: Array) -> void:
	var here := _game.level.scene_file_path
	for computer: Array in _computers():
		if not one[4].tag in computer[2].tags or not computer[3]:
			continue
		if not computer[2].quiet:
			_game.sounds.play_from(computer[0], "beep", _game, computer[1], BEEPS)
			var now := GameSpeed.seconds()
			if computer[0] == here and not _game.computer.visible and now - _said_at > SAYS_AGAIN:
				_said_at = now
				_game.say("The computer. %s, %s." % [name_of(one), where(path)])
	var shown := _game.computer._shown
	if _game.computer.visible and shown.is_signed_in() and one[4].tag in shown.links.tags:
		shown.desktop.tell([name_of(one), "Movement, " + where(path)])


func where(path: String) -> String:
	var called := _game.place_called(path).place_name
	return called if called else "Somewhere"


func to_save() -> Dictionary:
	return {last_tag = last_tag}


func from_save(kept: Dictionary) -> void:
	last_tag = kept.get("last_tag", 0)
