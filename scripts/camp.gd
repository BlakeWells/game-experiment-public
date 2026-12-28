class_name Camp
extends RefCounted
## Where one sleeps: how well, and how safe that is. A sleeping bag makes a bed anywhere on the floor.

const BAG := "sleeping_bag"
## Where the lower edge of it lies, and how near it may come to a wall, past where one can walk.
const FLOOR := 322.0
const BESIDE_WALL := 14.0
## Among tiles, or in a hallway, nobody rests well.
const TILES := 0.65
const HALLWAY := 0.55
## The chance that something comes to the door in eight hours: with nothing in its way, and more when it knows where the survivor lives.
const COMES := 0.16
const COMES_HOME := 0.45
const SILENCED := 0.4


## The reason why it cannot lie around `x`, or "".
static func trouble(game: Game, x: float, wide := 128.0) -> String:
	var level := game.level
	if level.low or level.outdoors:
		return "There is no room for it here."
	if level.height_at(x) != 0.0:
		return "Not on the stairs."
	for node in level.get_children():
		if (node is RoomDoor and not node is Vent or node is Lift or node is SideDoor) and absf((node as Node2D).position.x - x) < 70.0:
			return "Not in front of a door."
		if node is Bed and absf(node.position.x - x) < 90.0:
			return "There is a bed right here."
	var room := level.space_around(game.survivor.world_x)
	if room.y - room.x + BESIDE_WALL * 2.0 < wide:
		return "It is too narrow for it here."
	return ""


static func lay(game: Game, at: Vector2) -> void:
	game.inventory.use_up(BAG)
	game.hauling.leave(BAG, at)
	game.sounds.play("soft", game, at.x + 64.0, 0.5)
	game.be_heard(game.survivor.position, 0.1)


## The part of a place between two inner walls.
static func _chamber(level: Level, x: float) -> Vector2:
	var span := Vector2(-INF, INF)
	for node in level.get_children():
		if node is SideDoor:
			if node.position.x <= x:
				span.x = maxf(span.x, node.position.x)
			else:
				span.y = minf(span.y, node.position.x)
	return span


static func is_bathroom(level: Level, x: float) -> bool:
	var span := _chamber(level, x)
	return level.get_children().any(func(node: Node) -> bool: return node is Toilet and node.position.x > span.x and node.position.x < span.y)


## How much an hour of sleep is worth here, from the quality of the bed.
static func rest(game: Game, quality: float) -> float:
	var good := lerpf(0.6, 1.08, quality)
	if game.building.is_hall(game.level.scene_file_path):
		good *= HALLWAY
	elif is_bathroom(game.level, game.survivor.world_x):
		good *= TILES
	return good


## From 0, out in the open, to 1: how many things are between the survivor and whatever walks the halls.
static func safety(game: Game) -> float:
	var path := game.level.scene_file_path
	var here := Building.short(path)
	var room := Building.home_of(here)
	if not Building.ROOMS.has(room):
		return 0.0
	var safe := 0.2 if room == here else 0.3
	if game.is_locked(room):
		safe += 0.3
	var x := game.survivor.world_x
	var way_out: float = Building.ROOMS[room][3] if room == here else Building.behind(here)[2]
	for node in game.level.get_children():
		if node is SideDoor and node.is_blocking() and (node.position.x - x) * (node.position.x - way_out) < 0.0:
			safe += 0.6 if node is BunkerDoor and node.locked else 0.25 if node.bolted else 0.15
		elif node is RoomDoor and node.barricade() and node.barricade().is_up():
			safe += 0.3
	if is_bathroom(game.level, x): # no window, thick walls, one door
		safe += 0.2
	if not game._is_lit():
		safe += 0.1
	return clampf(safe, 0.0, 1.0)


static func words_for_bed(quality: float) -> String:
	return "a very good bed" if quality >= 0.9 else ("a good bed" if quality >= 0.75 else ("a plain bed" if quality >= 0.6 else ("a thin mattress" if quality >= 0.45 else "hardly a bed")))


static func words_for_safety(safe: float) -> String:
	return "very safe" if safe >= 0.85 else ("fairly safe" if safe >= 0.6 else ("not very safe" if safe >= 0.35 else "not safe at all"))


## The hour of the night in which something comes, or INF.
static func visit(game: Game, hours: float) -> float:
	var mimic := game.mimic
	if mimic.state == Mimic.State.AWAY or mimic.is_asleep_time() or game.clock.day <= 1:
		return INF
	var likely := COMES + (COMES_HOME * mimic.home_known if game.level.scene_file_path == Game.APARTMENT else 0.0)
	if Radio.silenced_here(game): # it was out there, and nobody wanted to know
		likely += SILENCED
	return randf_range(0.4, 0.9) * hours if randf() < likely * (1.0 - safety(game)) * hours / 8.0 else INF


## The best bed of a place, or -1.
static func best_in(game: Game, path: String) -> float:
	var best := -1.0
	for storey: String in Building.UPSTAIRS.keys() + Building.CLOSETS.keys():
		if Building.place(Building.behind(storey)[0]) == path:
			best = best_in(game, Building.place(storey))
	if game.is_loaded(path):
		for node: Node in game.place_called(path).get_children():
			if node is Bed:
				best = maxf(best, node.comfort())
	return best
