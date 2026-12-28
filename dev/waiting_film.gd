extends "res://dev/waiting.gd"
## Development only: pictures of those who wait, frame by frame. Needs a window and --fixed-fps 30. After `--`: the folder, the
## place (camp, night, roof, roof_night, lower), where to look, how many frames, every how many of them is kept, and film.

var kept := 0


func _parts() -> Array:
	return ["film"]


func _film() -> void:
	var args := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	folder = args[0]
	_people(5 if "roof" in args[1] else 9)
	var at := Building.place(CAMP)
	match args[1]:
		"roof", "roof_night":
			at = Squad.ROOF
			for other in all:
				squad.rescue.with[other.id_of()].merge({up = true, clean = true, sampled = true}, true)
				other.enter(at, squad.rescue._spot_at_fire(other))
			for man: Soldier in [james, conner]:
				man.enter(at, squad.door_x() + (90.0 if man == james else Squad.GUARDS_AT))
				man.facing = -1.0
			squad.pilot.enter(at, squad.door_x() + Pilot.SITS_AT)
			squad._go(Squad.Task.POST)
			game.clock.hour = 20.0
		"lower":
			game.building.posts[24] = true
			squad.sweep.secured[24] = true
			squad.sweep.camp_floor = 24
			at = Checkpoint.of(24)[0]
			for man: Soldier in [james, conner]:
				man.enter(at, Checkpoint.of(24)[1] + 60.0)
	if at != Squad.ROOF:
		for i in all.size():
			squad.rescue.with[all[i].id_of()].merge({clean = i > 1, sampled = i > 1}, true)
			all[i].enter(at, squad.rescue._camp_spot(all[i])[1])
	if "night" in args[1]:
		game.clock.hour = 23.5
	if at != Squad.ROOF:
		goes(3.0)
	else:
		for other in all:
			squad.rescue.settle(other)
	if "night" in args[1]:
		for other in all:
			other.start(Soldier.Does.SLEEPS)
	print("      ", all.map(func(other: Civilian) -> String: return "%d %s %s" % [other.x, other.waits_how, Soldier.Does.keys()[other.does]]))
	game.resume(at, float(args[2]))
	game.level.set_power(true)
	game.survivor.modulate.a = 0.0
	var frames := int(args[3])
	for i in frames + 45:
		RenderingServer.render_loop_enabled = i >= 40 and (i % int(args[4]) == 0)
		game.clock.advance(1.0 / 30.0 / 180.0)
		if at == Squad.ROOF: # else they come to see who the survivor is
			for man: Soldier in squad.everybody():
				man.show_himself(1.0 / 30.0)
		else:
			squad._process(1.0 / 30.0)
		alife._process(1.0 / 30.0)
		await get_tree().process_frame
		if RenderingServer.render_loop_enabled and i >= 45:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%04d.png" % [folder, args[1], kept])
			kept += 1
	RenderingServer.render_loop_enabled = true
