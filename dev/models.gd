extends "res://dev/night_guard.gd"
## Development only: people who are nowhere in the game yet, in a hall of the game, and all their clothes as sheets: two
## schoolgirls and two men in suits. After `--` a folder with a slash in it.

const MODELS := {
	"red": {woman = true, body = "teen", wears = {top = "school_blazer", trousers = "short_skirt", shoes = "school_boots", looks = "red_bob"}},
	"braids": {woman = true, body = "teen", wears = {top = "shirt", trousers = "school_skirt", shoes = "school_shoes", looks = "freckles"}},
	"black": {woman = true, body = "teen", wears = {top = "school_blazer", trousers = "short_skirt", shoes = "school_boots", looks = "black_bob"}},
	"silver": {woman = false, body = "", wears = {top = "charcoal_suit", trousers = "charcoal_trousers", shoes = "dress", looks = "silver"}, gun = "p12", rounds = 12, light = true, gun_light = true},
	"shades": {woman = false, body = "", wears = {top = "black_suit", trousers = "slacks", shoes = "dress", looks = "shades"}, gun = "p12", rounds = 12, light = true, gun_light = true},
	"second": {woman = false, body = "", wears = {top = "black_suit", trousers = "slacks", shoes = "dress", looks = "fade dark"}, gun = "p12", rounds = 12, light = true, gun_light = true},
}
## Who stands together in a picture, and where.
const MEN := ["silver", "shades", "second"]
const SHOTS := [["suits", ["silver", "shades"]], ["pair", ["shades", "second"]], ["girls", ["red", "black"]]]


func _pictures() -> void:
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	for id: String in MODELS if not "guns" in OS.get_cmdline_user_args() else {}:
		Folk.dressed(_about(id)).get_image().save_png(folder.path_join(id + "_sheet.png"))
	_on_duty()
	_rests(third)
	guard.enter(Building.place("hall_20_south"), 300.0)
	var hall := Building.place(NORTH)
	game.resume(hall, 760.0)
	await wait(0.3)
	game.level.set_power(true)
	alife.set_process(true)
	if "guns" in OS.get_cmdline_user_args():
		await _with_guns(hall)
		return
	for shot: Array in SHOTS:
		var there := []
		for id: String in shot[1]:
			alife.add(_about(id))
			var one := alife.person("model_" + id)
			one.enter(hall, 835.0 + 70.0 * there.size())
			one.start(Soldier.Does.STANDS)
			one.facing = 1.0 if there.is_empty() else -1.0
			there.append(one)
		game.survivor.world_x = 765.0
		game.survivor.facing = 1.0
		await wait(0.1)
		for one: Folk in there: # before anything scares them
			one.start(Soldier.Does.STANDS)
		alife.set_process(false)
		RenderingServer.render_loop_enabled = true
		for i in 5:
			await get_tree().process_frame
		await _picture(folder.path_join(shot[0] + ".png"))
		RenderingServer.render_loop_enabled = false
		alife.set_process(true)
		for one: Folk in there:
			alife.remove(one)


## The men with the lights on their guns in the dark: they come running, walk on, stop and take aim. With "guns" before the folder and
## --fixed-fps 30: a picture of each frame.
func _with_guns(hall: String) -> void:
	alife.set_process(false)
	alife.are_still = true
	game.survivor.visible = false
	for node: Node in game.get_children():
		if node is Control and not node is PixelRenderer:
			node.modulate.a = 0.0
	game.level.set_power(false)
	var there := []
	for id: String in MEN:
		alife.add(_about(id))
		var one := alife.person("model_" + id)
		one.enter(hall, 610.0 - 84.0 * there.size())
		one.facing = 1.0
		one.start(Soldier.Does.WALKS)
		one._kind = "run"
		one.set_light(true)
		there.append(one)
	RenderingServer.render_loop_enabled = true
	for i in 120:
		for one: Folk in there:
			var by := 5.0 if i < 40 else 62.0 / 30.0 if i < 70 else 0.0
			if i == 40:
				one._kind = "walk"
			elif i == 70:
				one.start(Soldier.Does.STANDS)
			elif i == 85:
				one.start(Soldier.Does.AIMS)
			one.x += by
			one._way += by
			one.set_light(true)
			one.show_himself(1.0 / 30.0)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(folder.path_join("guns_%03d.jpg" % i), 0.95)


func _about(id: String) -> Dictionary:
	return Folk.DATA.merged(MODELS[id], true).merged({id = "model_" + id, name = "Model", career = "", way = "", home = ""}, true)
