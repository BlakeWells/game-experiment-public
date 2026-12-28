extends "res://dev/social.gd"
## Development only: blood that a fight left on a wall has a picture, not a pale box, and whoever stands before the light of a
## card reader covers it. Needs a screen: xvfb-run, with --fixed-fps 60. After `--`: a folder for pictures.

const WEST := "hall_26_west"


func _ready() -> void:
	SaveGame.file = "user://stains_test.save"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4711}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	alife = game.alife
	await wait(0.4)
	RenderingServer.render_loop_enabled = false
	game.clock.running = false
	for one: Node in [squad, game.flight, game.factions, mimic, alife]:
		one.set_process(false)
	await _fresh()
	alife.are_still = true
	game.inventory.worn[Item.SLOTS.find("shoulder")] = Item.new("flashlight")
	game.inventory.clothes_changed.emit()
	game.resume(Building.place(WEST), 1040.0)
	game.survivor.facing = -1.0
	game.aim = Vector2(900, 240)
	game.level.set_power(true)
	game.flashlight.on = true
	await wait(0.8)
	var scars: Scars = game.bullets.scars
	var now: float = game.traces.now()
	# Both hits as they were in the designer's game: beside the machine room, half behind the frame of its door.
	for one: Array in [[974.0, 185.0, now - 9.0, "hit", 2, false, false], [962.0, 201.0, now - 9.0, "hit", 0, false, false]]:
		scars._keep(Building.place(WEST), "blood", one)
	await wait(0.4)
	var bare := await _seen()
	var wall := _at(bare, Vector2(980, 212)) # low in the first picture, where it is empty
	var beside := _at(bare, Vector2(1001, 212))
	check("the empty corner of a stain shows the wall (%s, beside it %s)" % [wall, beside], absf(wall.get_luminance() - beside.get_luminance()) < 0.05 and beside.get_luminance() > 0.1)
	var light := _at(bare, Vector2(809, 211))
	check("the card reader shines (%.2f)" % light.get_luminance(), light.get_luminance() > 0.3)
	var man := soldier(806.0)
	man.enter(Building.place(WEST), 806.0)
	man.facing = 1.0
	man.start(Soldier.Does.AIMS)
	one_who("settles", Building.place(WEST), 872.0).facing = -1.0
	alife.set_process(true)
	for k in 40:
		man.show_himself(1.0 / 60.0)
		await get_tree().process_frame
	check("he is in the picture", man.is_visible_in_tree())
	var with_him := await _seen()
	var hidden := _at(with_him, Vector2(809, 211))
	check("not through somebody who stands before it (%.2f)" % hidden.get_luminance(), hidden.get_luminance() < light.get_luminance() * 0.6)
	var folder := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	if folder:
		DirAccess.make_dir_recursive_absolute(folder)
		with_him.save_png(folder + "/stains.png")
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _seen() -> Image:
	RenderingServer.render_loop_enabled = true
	for k in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	RenderingServer.render_loop_enabled = false # quicker; needs --fixed-fps 60
	return picture


## The colour of a spot of the room in a picture of the screen.
func _at(picture: Image, spot: Vector2) -> Color:
	var screen := game.screen
	var at := (spot - screen._shown_from + Vector2(0.5, 0.5)) * Vector2(picture.get_size()) / Vector2(screen.view_size())
	return picture.get_pixelv(Vector2i(at))
