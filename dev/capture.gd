extends Node
## Development only: renders set moments to PNG so they can be checked.
const APARTMENT := "res://scenes/office_apartment.tscn"
const HALLWAY := "res://scenes/hallway.tscn"
## File name, place, hour, where the survivor stands, facing, flashlight, then node settings.
const SHOTS := [
	["apt_lamps", APARTMENT, 21.5, 1190.0, 1.0, false, {}],
	["apt_desk", APARTMENT, 21.5, 800.0, -1.0, false, {"CeilingLamp:switched_on": false, "ScreenGlow:switched_on": true, "HoodLamp:switched_on": true, "BathroomDoor:amount": 1.0, "BathroomDoor:is_open": true, "BedLamp:switched_on": false}],
	["bath", APARTMENT, 21.5, 110.0, -1.0, false, {}],
	["apt_dark", APARTMENT, 21.5, 760.0, 1.0, true, {"BathroomLamp:switched_on": false, "ScreenGlow:switched_on": false, "HoodLamp:switched_on": false}],
	["apt_evening", APARTMENT, 17.6, 1250.0, -1.0, false, {}],
	["hall_dark", HALLWAY, 22.5, 1000.0, 1.0, false, {}],
	["hall_torch", HALLWAY, 22.5, 1000.0, -1.0, true, {}],
	["hall_plant", HALLWAY, 22.5, 330.0, 1.0, true, {}],
	["hall_lit", HALLWAY, 22.5, 700.0, 1.0, false, {"FireHose:visible": true}],
	["apt_torch", APARTMENT, 21.5, 950.0, 1.0, true, {"CeilingLamp:switched_on": false}],
	["fridge", APARTMENT, 21.5, 610.0, -1.0, false, {"FridgeGlow:switched_on": true}],
	["apt_noon", APARTMENT, 12.0, 1150.0, -1.0, false, {"CeilingLamp:switched_on": false, "BedLamp:switched_on": false}],
	["hall_west", HALLWAY, 22.5, 200.0, -1.0, true, {}],
	["hall_noon", HALLWAY, 12.0, 1360.0, 1.0, false, {}],
	["hall_noon_torch", HALLWAY, 12.0, 640.0, 1.0, true, {}],
]


func _ready() -> void:
	var main: Game = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.keys_work = false
	main.clock.running = false
	main.help.visible = false
	main.inventory.worn[Item.SLOTS.find("shoulder")] = Item.new("flashlight")
	main.inventory.clothes_changed.emit()
	var out: String = OS.get_cmdline_user_args()[0]
	for shot: Array in SHOTS:
		main._enter(shot[1], main.level.get_path_to(main.level.get_child(0)) if main.level.scene_file_path == shot[1] else "Wall")
		main.clock.hour = shot[2]
		main.survivor.place(shot[3])
		main.survivor.facing = shot[4]
		main.flashlight.on = shot[5]
		main.aim = Vector2(shot[3] + 200.0 * shot[4], 250)
		for setting: String in shot[6]:
			var parts := setting.split(":")
			main.level.get_node(parts[0]).set(parts[1], shot[6][setting])
		main.level.set_power(shot[0] != "hall_dark" and not shot[5])
		for k in 30:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, shot[0]])
	main._enter(APARTMENT, "StartHere")
	main.survivor.place(906.0)
	main.use_nearest()
	var desk: DesktopScreen = main.computer._desk
	for page: Array in [["pc_start", 100], ["pc_sign_in", 130], ["pc_wrong", 12], ["pc_desktop", 200]]:
		if page[0] == "pc_wrong":
			desk.typed = "hunter"
			desk._try_password()
			desk.typed = "4011"
		elif page[0] == "pc_desktop":
			desk.typed = DesktopScreen.PASSWORD
			desk._try_password()
		for k: int in page[1]:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, page[0]])
	get_tree().quit()
