extends "res://dev/knife_fight.gd"
## Development only: people go through doors while somebody looks on, see DoorPass. After `--`: a part to run only that, and a
## folder for pictures.

const PASSES := ["group", "back", "metal", "stairs", "inside", "armed", "convert", "turned", "hurt", "player", "unseen", "still", "mimic", "hunts", "guise", "breaks"]
const A := {wears = {trousers = "jeans", shoes = "sneakers", top = "red_hoodie"}}
const B := {wears = {trousers = "scrub_trousers", shoes = "sneakers", top = "scrubs"}, woman = true}
const ROOM := "apt_2408"

var folder := ""
var _part := ""
var number := 0


func _ready() -> void:
	SaveGame.file = "user://door_passes_test.save"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4711}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.keys_work = false
	squad = game.squad
	mimic = game.mimic
	alife = game.alife
	await wait(0.4)
	game.clock.running = false
	for one: Node in [squad, game.flight, game.factions, mimic, alife, game.converts]:
		one.set_process(false)
	var words := OS.get_cmdline_user_args()
	for word in words:
		folder = word if "/" in word else folder
	for part: String in PASSES:
		if words.is_empty() or part in words or words.size() == 1 and folder:
			seed(3)
			_part = part
			number = 0
			_clear_all()
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func door_x() -> float:
	return Building.ROOMS[ROOM][2]


func passes() -> Array:
	return game.level.get_children().filter(func(node: Node) -> bool: return node is DoorPass and not node.is_queued_for_deletion())


## Real frames. `each` is called in every one of them, and people are shown after it. True once `until` is.
func frames(most: float, people: Array, each := Callable(), until := Callable()) -> bool:
	var gone := 0.0
	var next := 0.0

	while gone < most:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		gone += delta
		if each.is_valid():
			each.call(delta)
		for one: Node2D in people:
			one._time += delta
			one.show_now()
		if folder and gone >= next and passes():
			next = gone + 0.12
			await RenderingServer.frame_post_draw
			if passes().is_empty():
				continue
			var door: Control = passes()[0]
			var middle := game.screen.to_screen(door.global_position + door.size / 2.0)
			get_viewport().get_texture().get_image().get_region(Rect2i(Vector2i(middle) - Vector2i(150, 190), Vector2i(300, 400))).save_png("%s/%s_%02d.png" % [folder, _part, number])
			number += 1
		if until.is_valid() and until.call():
			return true
	return false


func at_door(more := {}, off := -8.0) -> Civilian:
	var one := one_who("settles", HALL, door_x() + off, more)
	one.set_light(false)
	one.start(Soldier.Does.WALKS)
	one.show_now()
	return one


func is_over() -> bool:
	return passes().is_empty()


## In with a friend, on their own feet.
func _group() -> void:
	await go(HALL, door_x() - 200.0)
	(game.level.get_node("Door2408") as Sprite2D).texture = load("res://art/door.png") # it is broken from the start
	var one := at_door(A, -70.0)
	var other := at_door(B, -110.0)
	var most := [0, 0.0]
	var walks := func(delta: float) -> void:
		for who: Civilian in [one, other]:
			who.living().band.travel(who, Building.place(ROOM), 900.0, Person.WALKS, delta)
		most[0] = maxi(most[0], passes().size())
		if passes():
			most[1] = maxf(most[1], passes()[0]._open)
	await frames(6.0, [one, other], walks, func() -> bool: return one.place == Building.place(ROOM) and other.place == one.place and is_over())
	check("two go in through one door that opens once (%s)" % [most], most == [1, 1.0] and one.place == Building.place(ROOM) and other.place == one.place)
	check("the door is as before", (game.level.get_node("Door2408") as Sprite2D).self_modulate.a == 1.0 and is_over())


func _back() -> void:
	await go(HALL, door_x() - 200.0)
	var one := at_door(A)
	one.place = Building.place(ROOM)
	one.x = Building.ROOMS[ROOM][3]
	one.enter(Building.place(HALL.get_file().get_basename()), door_x())
	var from := one.x
	check("whoever comes out is not seen at once", one.passing != null and not one.visible)
	var took := [0.0]
	await frames(4.0, [one], func(delta: float) -> void:
		took[0] += delta
		one.go(door_x() - 160.0, Person.WALKS, delta), func() -> bool: return one.x != from)
	check("and walks on once they are through (%.2f s)" % took[0], took[0] > 0.5 and took[0] < 1.1)
	await frames(0.05, [one])
	check("then they are seen", one.visible and one.passing == null)
	await frames(3.0, [one], func(delta: float) -> void: one.go(door_x() - 160.0, Person.WALKS, delta), is_over)
	check("and it falls shut", is_over())


func _metal() -> void:
	var room: String = Building.METAL.keys()[0] if Building.METAL is Dictionary else Building.METAL[0]
	for name: String in Building.METAL:
		if Building.ROOMS.has(name) and Building.is_apartment(name):
			room = name
			break
	var hall: String = Building.ROOMS[room][1]
	var x: float = Building.ROOMS[room][2]
	await go(hall, x - 200.0)
	var man: Soldier = squad.men[0]
	man.start(Soldier.Does.WALKS)
	man.place = Building.place(hall)
	man.x = x
	man.facing = 1.0
	man.show_now()
	man.enter(Building.place(room), Building.ROOMS[room][3])
	check("a soldier goes through a door of metal, %s" % room, passes().size() == 1 and not man.is_shown())
	await frames(3.0, [], Callable(), is_over)
	man.enter(Building.place(hall), x)
	check("and comes out again", man.passing != null)
	await frames(3.0, [man], Callable(), is_over)
	check("and is there", man.visible)
	man.place = ""
	man.start(Soldier.Does.ABOARD)


func _stairs() -> void:
	await go("stairs_24", 300.0)
	var one := one_who("settles", "hall_24_west", 808.0, B)
	one.enter(Building.place("stairs_24"), 440.0)

	check("through the door of the stairs", one.passing != null)
	await frames(3.0, [one], Callable(), is_over)
	one.start(Soldier.Does.WALKS)
	one.enter(Building.place("hall_24_west"), 808.0)
	check("both ways", passes().size() == 1)
	await frames(3.0, [one], Callable(), is_over)


func _inside() -> void:
	await go(ROOM, Building.ROOMS[ROOM][3] - 200.0)
	var one := at_door(B)
	one.enter(Building.place(ROOM), Building.ROOMS[ROOM][3])
	check("seen from inside", one.passing != null)
	await frames(3.0, [one], Callable(), is_over)
	check("they are in", one.visible)


func _armed() -> void:
	await go(HALL, door_x() - 200.0)
	var one := at_door(A.merged({gun = "shotgun", rounds = 4, vest = true}))
	await frames(0.3, [one])
	one.enter(Building.place(ROOM), 1500.0)
	check("with a gun", passes().size() == 1 and passes()[0]._people[0].bodies.is_empty())
	await frames(3.0, [one], Callable(), is_over)


func _convert() -> void:
	await go(HALL, door_x() - 200.0)
	var one: Convert = game.converts.make()
	one.place = Building.place(ROOM)
	one.x = 1500.0
	one.enter(Building.place("hall_24_south"), door_x())
	check("a convert comes out", one.passing != null)
	await frames(3.0, [one], Callable(), is_over)
	check("and is seen", one.visible)
	one.place = ""


func _turned() -> void:
	await go(HALL, door_x() - 200.0)
	var one: TurnedSoldier = game.converts.make_soldier("conner", Building.place(ROOM), 1500.0)
	one.enter(Building.place("hall_24_south"), door_x())
	check("a turned soldier, too", one.passing != null)
	await frames(3.0, [one], Callable(), is_over)
	check("and is seen", one.visible)
	one.place = ""


func _hurt() -> void:
	await go(HALL, door_x() - 200.0)
	var one := at_door(A)
	one.place = Building.place(ROOM)
	one.enter(Building.place("hall_24_south"), door_x())
	await frames(0.1, [one])
	one.needs.levels.health -= 0.3
	await frames(0.1, [one])
	check("whoever is hit in the doorway is seen at once", one.visible and one.stays == 0.0)
	await frames(3.0, [one], Callable(), is_over)
	check("and it falls shut", is_over())


## I leave while the door is open.
func _player() -> void:
	await go(HALL, door_x() - 200.0)
	var hall := game.level
	var one := at_door(A)
	one.place = Building.place(ROOM)
	one.enter(Building.place("hall_24_south"), door_x())
	await frames(0.2, [one])
	await go(ROOM, 900.0)
	check("nothing stays behind", one.passing == null and one.stays == 0.0 and (hall.get_node("Door2408") as Sprite2D).self_modulate.a == 1.0 and not hall.get_children().any(func(node: Node) -> bool: return node is DoorPass))


func _unseen() -> void:
	await go("hall_24_north", 300.0)
	var one := at_door(A)
	one.enter(Building.place(ROOM), 1500.0)
	one.enter(Building.place("hall_24_south"), door_x())
	check("nobody waits where nobody looks", one.passing == null and one.stays == 0.0)


## Checks and hours that pass at once have no frames in between.
func _still() -> void:
	await go(HALL, door_x() - 200.0)
	var one := at_door(A)
	one.place = Building.place(ROOM)
	one.enter(Building.place("hall_24_south"), door_x())
	var steps := 0
	while not one.go(door_x() - 100.0, Person.WALKS, STEP) and steps < 300:
		steps += 1
	check("they get on without a picture in between (%d steps)" % steps, steps < 120)


## It walks out of a flat by itself. How long that took, from the door on.
func _it_comes(state: Mimic.State, speed: float) -> float:
	await go(HALL, door_x() - 200.0)
	it_at(ROOM, 900.0, state)
	mimic._way_for = []
	mimic._go_through([Building.place("hall_24_south"), 0.0, door_x(), Building.Way.DOOR])
	check("it is in the doorway", mimic.passing != null and not mimic.visible)
	mimic.self_modulate.a = 0.0 # as it was where nobody saw it
	for i in 2:
		await get_tree().process_frame
	check("and seen there", passes()[0]._people[0].all.get_children().all(func(one: Node2D) -> bool: return one.self_modulate.a > 0.9))
	var took := [0.0]
	await frames(3.0, [], func(delta: float) -> void:
		took[0] += delta if mimic.stays > 0.0 else 0.0
		if mimic.stays > 0.0:
			mimic._live(delta)
		else:
			mimic._time += delta
			mimic._way += speed * delta
			mimic._show(), is_over)
	check("and then in the hall (%.2f s)" % took[0], mimic.visible and mimic.passing == null and is_over())
	return took[0]


func _mimic() -> void:
	mimic._play("walk")
	var took := await _it_comes(Mimic.State.ROAM, 60.0)
	check("in its own time", took > 0.6 and took < 0.9)
	mimic._go_through([Building.place(ROOM), 0.0, 1500.0, Building.Way.DOOR])
	check("and in again", passes().size() == 1 and mimic.passing == null and not mimic.is_shown())
	await frames(3.0, [mimic], Callable(), is_over)
	mimic.settle()


func _hunts() -> void:
	mimic._play("dash")
	var took := await _it_comes(Mimic.State.HUNT, 200.0)
	check("behind somebody it throws the door open", took < 0.35)
	mimic.settle()


func _guise() -> void:
	mimic.looks_like = "nurse"
	mimic.turned = 0.0
	mimic._play("walk")
	await _it_comes(Mimic.State.ROAM, 60.0)
	mimic.looks_like = ""
	mimic.turned = 1.0
	mimic.settle()


## A shut door it still has to break down.
func _breaks() -> void:
	var room := "apt_2404"
	var hall: String = Building.ROOMS[room][1]
	await go(hall, Building.ROOMS[room][2] - 240.0)
	game.building.doors[Building.place(room)] = 2
	it_at(hall, Building.ROOMS[room][2] - 60.0, Mimic.State.HUNT)
	mimic._way_for = []
	mimic.sure = 1.0
	mimic.roused = 1.0
	mimic._move(700.0, Building.place(room), 200.0, 0.02)
	for i in 40:
		if mimic.state == Mimic.State.BANG:
			break
		mimic._move(700.0, Building.place(room), 200.0, 0.02)
	check("it stands before a shut door and bangs, the door does not swing", mimic.state == Mimic.State.BANG and passes().is_empty() and mimic.place == Building.place(hall))
	mimic.settle()
