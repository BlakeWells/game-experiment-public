extends "res://dev/grab.gd"
## Development only: people and converts who are shot, how they fall and what lies there after that. Give a folder for
## pictures. With "film" as the second word it only plays them all, for --write-movie <file.avi> --fixed-fps 30.

const WEARS := {wears = {top = "hoodie", trousers = "jeans", shoes = "sneakers"}}
const HER := {woman = true, wears = {top = "shirt", trousers = "slacks", shoes = "boots"}}


func _ready() -> void:
	await begin()
	game.mimic.set_process(false)
	game.mimic.state = Mimic.State.AWAY
	game.mimic.gone_until = INF
	game.clock.running = false
	game.survivor.place(X - 170.0)
	game.survivor.facing = 1.0
	if "film" in OS.get_cmdline_user_args():
		await _film()
	else:
		GameMap.now.get_or_add("cast", {}).get_or_add("convert", {}).ragdoll = 0.0 # the fixed falls, for the others see dev/ragdolls and dev/everybody_falls
		await _people()
		await _wounded()
		await _converts()
		await _saves()
		print("WRONG in total: ", bad)
	get_tree().quit()


func clear() -> void:
	for one: Folk in alife.people.duplicate():
		alife.remove(one)
	for one in game.converts.all:
		one.queue_free()
	game.converts.all.clear()
	game.converts.used.clear()
	for one in game.carrion.all().duplicate():
		if one.made:
			for node: Node in [one.picture, one.body]:
				node.get_parent().remove_child(node)
				node.queue_free()
	for place: String in game.bullets.scars.all:
		game.bullets.scars.all[place].blood.clear()
		game.bullets.scars._redraw(place)


func falling() -> ShotFall:
	for node in game.level.get_children():
		if node is ShotFall and not node.is_queued_for_deletion():
			return node
	return null


## Shot dead from the left or the right.
func shoot(one: Folk, from: float) -> void:
	one.stains.clear()
	Blood.stain(one.stains, 1)
	one.needs.levels.health = 0.0
	alife.lose(one, _gun_at(from))


## Somebody who stands there with a gun.
func _gun_at(from: float) -> Object:
	game.survivor.place(from)
	game.survivor.facing = signf(X - from)
	return game.survivor


func ends_where_it_lies(id: String, name_of: String) -> void:
	var body := game.carrion.called(id)
	check(name_of + ": the body is there at once, and hidden", body != null and not body.picture.visible and falling() != null)
	if body == null or falling() == null:
		return
	var fall := falling()
	var last := Rect2()
	var since := 0.0
	var frames := 0
	while is_instance_valid(fall) and not fall.is_queued_for_deletion() and since < 4.0:
		last = _box(fall)
		if frames % 4 == 0:
			await picture("%s_%02d" % [name_of, frames / 4])
		await get_tree().process_frame
		since += get_process_delta_time()
		frames += 1
	var picture_of := body.picture as Sprite2D
	var lies := picture_of.get_transform() * picture_of.get_rect()
	check("%s: comes to lie where it stays, after %.1f s (%s, %s)" % [name_of, since, last, lies], picture_of.visible and last.position.distance_to(lies.position) < 4.0 and last.end.distance_to(lies.end) < 4.0)
	check(name_of + ": in a pool of blood", game.bullets.scars.all[body.place].blood.any(func(it: Array) -> bool: return it[3] == "pool" and absf(it[0] - body.x) < 2.0))
	await picture(name_of + "_lies")


func _box(fall: ShotFall) -> Rect2:
	var spots: PackedVector2Array = fall._look.outlines[fall._look._names[fall.frame]]
	var box := Rect2(fall.get_transform() * (spots[0] + fall.offset), Vector2.ZERO)
	for spot in spots:
		box = box.expand(fall.get_transform() * (spot + fall.offset))
	return box


func _people() -> void:
	for each: Array in [["front", WEARS, 1.0, X + 200.0], ["behind", HER, 1.0, X - 170.0], ["left", {career = "office", body = "old"}, -1.0, X - 170.0], ["heavy", {career = "maintenance"}, -1.0, X + 200.0]]:
		clear()
		var one := somebody("shot_" + each[0], X, each[1])
		one.facing = each[2]
		await wait(0.3)
		shoot(one, each[3])
		await get_tree().process_frame
		await ends_where_it_lies("folk:shot_" + each[0], "shot_" + each[0])
	clear()
	var by_wall := somebody("shot_wall", game.level.walk_from + 12.0, WEARS)
	by_wall.facing = 1.0
	shoot(by_wall, X)
	check("nobody falls into a wall (%s, room %s)" % [game.carrion.called("folk:shot_wall").x, game.level.space_around(by_wall.x)], game.carrion.called("folk:shot_wall").x - ShotFall.HALF >= minf(game.level.walk_from, game.level.space_around(by_wall.x).x) - 1.0)
	await wait(0.2)
	game.carrion.put(game.carrion.called("folk:shot_wall"), Mimic.HALLWAY, X)
	await wait(0.1)
	check("dragged off in the middle of it, the body is seen", game.carrion.called("folk:shot_wall").picture.visible and falling() == null)
	var unseen := somebody("shot_away", X, WEARS)
	unseen.enter(Building.place("hall_24_north"), 500.0)
	shoot(unseen, X)
	check("where nobody sees it, they just lie there", falling() == null and game.carrion.called("folk:shot_away").picture.visible)


func _wounded() -> void:
	clear()
	var one := somebody("hurt", X, WEARS)
	one.facing = 1.0
	Blood.stain(one.stains, 1)
	one.bring_down(4.0)
	await wait(0.6)
	await picture("wounded_falls")
	check("somebody wounded falls as well", falling() != null and not one._body.visible)
	await wait(1.2)
	check("and lies there", one.does == Soldier.Does.DOWN and falling() != null)
	await picture("wounded_lies")
	shoot(one, X + 200.0)
	await wait(0.2)
	check("shot there, nobody gets up to fall again", game.carrion.called("folk:hurt").picture.visible and absf(game.carrion.called("folk:hurt").x - X) < 1.0 and falling() == null)
	clear()
	one = somebody("up_again", X, WEARS)
	Blood.stain(one.stains, 1)
	one.bring_down(1.5)
	one.comes_to = 0.5
	alife.band_of(one)
	await wait(1.1)
	one.start(Soldier.Does.STANDS)
	one.does = Soldier.Does.STANDS
	await wait(0.2)
	check("back on their feet they look as before", one._body.visible and falling() == null)


func a_convert(career: String, facing: float, runs := false) -> Convert:
	var one := game.converts._add(career)
	one.enter(Mimic.HALLWAY, X)
	one.facing = facing
	one._dress()
	one.does = Convert.Does.HUNTS if runs else Convert.Does.STAYS
	one._clip = "run" if runs else "idle"
	return one


func _converts() -> void:
	game.converts.set_process(false)
	for each: Array in [["office", 1.0, false, X + 200.0], ["nurse", -1.0, true, X - 170.0], [Convert.key_for(_resident()), 1.0, false, X + 200.0]]:
		clear()
		var one := a_convert(each[0], each[1], each[2])
		one.stage = 4
		one.show_themselves()
		for piece: Sprite2D in [one._face, one._claws]: # else the face slips down to the belly
			check("its face and claws are cut out like its body", Vector2i(piece.texture.get_size()) / Vector2i(piece.hframes, piece.vframes) == Wardrobe.FRAME)
		one.stage = 0
		one.show_themselves()
		await wait(0.2)
		_gun_at(each[3])
		one.be_shot(each[3], one.bears())
		await get_tree().process_frame
		await ends_where_it_lies("convert:" + each[0], "convert_" + each[0])
		var body := game.carrion.called("convert:" + each[0])
		check("it is seen what it was (%s)" % body.body.seen_as(), body.body.was_convert and ShotLook.read(body.look).convert)
	game.converts.set_process(true)
	GameMap.now.erase("cast")


func _resident() -> Dictionary:
	return Residents.all().filter(func(one: Dictionary) -> bool: return Convert.key_for(one) != "")[0]


## Also converts that were kept looking like a neighbour asleep.
func _saves() -> void:
	var id := "convert:" + Convert.key_for(_resident())
	var kept: Dictionary = JSON.parse_string(JSON.stringify(game.carrion.to_save()))
	var about: Dictionary = ShotLook.read(kept[id].look).about
	kept[id].look = Folk.key_of(about)
	clear()
	game.carrion.from_save(kept)
	var body := game.carrion.called(id)
	check("a convert from an older save lies there as one", body != null and ShotLook.read(body.look).convert and body.body.was_convert)
	kept = game.carrion.to_save()
	check("and is kept", ShotLook.read(kept[id].look).convert)


func _film() -> void:
	game.converts.set_process(false)
	game.flashlight.on = false
	for at: float in [X - 90.0, X + 90.0]: # so that one sees all of it
		var lamp := PixelLight.new()
		lamp.kind = PixelLight.Kind.GLOW
		lamp.reach = 190.0
		lamp.energy = 0.16
		lamp.needs_power = false
		lamp.can_falter = false
		lamp.position = Vector2(at, 250.0)
		game.level.add_child(lamp)
	for each: Array in [["a", WEARS, 1.0, X + 135.0, false], ["b", HER, 1.0, X - 135.0, false], ["c", {career = "maintenance"}, 1.0, X + 135.0, true]]:
		clear()
		var one := somebody("film_" + each[0], X, each[1])
		one.facing = each[2]
		game.survivor.place(each[3])
		game.survivor.facing = signf(X - each[3])
		seed(3 if each[4] else 1)
		await wait(0.7)
		shoot(one, each[3])
		await wait(2.4)
	for each: Array in [["office", 1.0, false, X + 135.0], ["nurse", -1.0, true, X - 135.0], [Convert.key_for(_resident()), 1.0, false, X + 135.0]]:
		clear()
		var one := a_convert(each[0], each[1], each[2])
		game.survivor.place(each[3])
		game.survivor.facing = signf(X - each[3])
		if each[2]:
			one.x = X + 60.0
			one.stage = 4
		for i in 20:
			if each[2]:
				one.x -= 6.0
				one._way += 6.0
			one.show_themselves()
			await get_tree().process_frame
		one.be_shot(each[3], one.bears())
		await wait(3.2)
