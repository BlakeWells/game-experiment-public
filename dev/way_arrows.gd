extends "res://dev/minimap.gd"
## Development only: whether the arrows at the ends of halls show where a hall goes on, and only there. After `--`: a folder
## for pictures of both ends, which need a screen (xvfb-run) and --fixed-fps 60.


func _knows() -> void:
	var arrows := game.way_arrows
	var wrong := []
	var ends := 0
	for floor_number: int in Building.HALLS:
		for hall: String in Building.HALLS[floor_number]:
			_go(hall, game.building.width(Building.place(hall)) / 2.0)
			arrows._process(0.0)
			if arrows.ink_at(-1.0) > 0.0 or arrows.ink_at(1.0) > 0.0 or not arrows.visible:
				wrong.append([hall, "middle"])
			for side: float in [-1.0, 1.0]:
				var level := game.level
				game.survivor.place(level.walk_from + 30.0 if side < 0.0 else level.walk_to - 30.0)
				var goes_on := (level.left_to if side < 0.0 else level.right_to) != ""
				ends += int(goes_on)
				if goes_on and arrows.name_at(side) != game.place_called(level.left_to if side < 0.0 else level.right_to).place_name:
					wrong.append([hall, side, arrows.name_at(side)])
				if arrows.ink_at(side) != float(goes_on) or arrows.ink_at(-side) > 0.0:
					wrong.append([hall, side])
	check("%d ends of halls have an arrow, the others none: %s" % [ends, wrong], ends > 40 and wrong.is_empty())


func _makes_room() -> void:
	var arrows := game.way_arrows
	_go("hallway", 1600.0)
	game.open_bag()
	await wait(0.3)
	check("none beside the open bag", not arrows.visible)
	game.bag_screen.close()
	await wait(0.6)
	check("there again after it", arrows.visible)
	_go("apt_2504", 700.0)
	await wait(0.1)
	check("none in a room", not arrows.visible)


func _everywhere() -> void:
	if not OS.get_cmdline_user_args():
		return
	for at: Array in [["hallway", 1540.0, 1.0, "right"], ["hall_25_south", 170.0, -1.0, "left"]]:
		_go(at[0], at[1])
		game.survivor.facing = at[2]
		await wait(4.0)
		for i in HeardSounds.MOST: # the list of sounds is as long as it gets
			game.sounds.play_from(Building.place(at[0]), ["knock_wood", "drag", "glass", "cough"][i], game, at[1] + at[2] * -300.0, 0.6)
		await wait(0.5)
		await picture("way_" + at[3])
