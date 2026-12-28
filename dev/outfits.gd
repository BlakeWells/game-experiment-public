extends Node
## Development only: pictures of outfits, the inventory screen and hiding.
func _ready() -> void:
	var main: Game = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.keys_work = false
	main.clock.running = false
	main.clock.hour = 21.5
	main.help.visible = false
	var out: String = OS.get_cmdline_user_args()[0]
	var s := main.survivor
	var closet: Closet = main.level.get_node("Closet")
	for shot: Array in [
		["o_start", 1400.0, [], 40], ["o_office", 800.0, ["shirt", "suit", "dress", "flashlight"], 40], ["o_home", 560.0, ["tee_white", "jeans", "boots"], 40],
		["o_bag", 1486.0, [], 20], ["o_hide1", 1470.0, [], 24], ["o_hide2", 1486.0, [], 110], ["o_hide3", 1486.0, [], 50], ["o_breath", 1230.0, [], 50],
	]:
		for id: String in shot[2]:
			var item := Item.new(id)
			main.inventory.worn[Item.SLOTS.find(item.slot())] = item
		if shot[0] == "o_home":
			main.inventory.worn[1] = null
			main.inventory.worn[4] = null
		main.inventory.clothes_changed.emit()
		if shot[0] == "o_bag":
			main.inventory.worn[4] = Item.new("bag")
			main.inventory.pockets[0] = Item.new("water")
			main.inventory.pockets[1] = Item.new("batteries")
			main.inventory.in_bag()[0] = Item.new("beans")
			main.inventory.clothes_changed.emit()
			main.bag_screen.open()
		elif shot[0].begins_with("o_hide"):
			main.bag_screen.close()
			if shot[0] == "o_hide1":
				s.place(shot[1])
				main.hide_in(closet)
			s.wants_to_hold = shot[0] == "o_hide3"
		elif shot[0] == "o_breath":
			s.come_out()
			for k in 90:
				await get_tree().process_frame
			s.place(shot[1])
			s.wants_to_hold = true
		else:
			s.place(shot[1])
			main.flashlight.on = shot[0] == "o_office"
		for k: int in shot[3]:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, shot[0]])
	var began := Time.get_ticks_usec()
	main.inventory.clothes_changed.emit()
	print("changing clothes takes ms ", (Time.get_ticks_usec() - began) / 1000.0)
	get_tree().quit()
