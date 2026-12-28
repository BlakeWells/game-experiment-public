extends "res://dev/glow.gd"
## Development only: halls with their lamps on, with nothing, a little and more thrown back from floor and walls (PixelRenderer.HALLS_BOUNCE).
## After `--`: the folder for pictures. Run it with --fixed-fps 60.

const HALLS := {"hall_25_south": 750.0, "hall_26_north": 800.0}
const STEPS := [0.0, 1.2, 3.0]


func _wears() -> void:
	game.survivor.facing = 1.0
	for hall: String in HALLS:
		game.building.live[int(hall.get_slice("_", 1))] = true
		game.building.plugs[Building.place(hall)] = true
		game.resume(Building.place(hall), HALLS[hall])
		game.level.set_power(true)
		var lamps := []
		for node: Node in game.level.get_children():
			if node is PixelLight and node.kind == PixelLight.Kind.LAMP:
				lamps.append([int(node.position.x), node.switched_on, node.reach, node.energy, node.flicker])
				node.flicker = 0.0
		print(hall, " ", lamps)
		await wait(1.0)
		var sees := game.brightness.at(Building.place(hall), HALLS[hall] + 150.0)
		for much: float in STEPS:
			(game.screen._materials.light as ShaderMaterial).set_shader_parameter("lamp_bounce", much)
			await picture("%s_%d" % [hall, STEPS.find(much)])
		RenderingServer.render_loop_enabled = true
		var took := [0.0, 0.0]
		for turn in 6: # by turns, so that nothing else on the computer counts for one of them only
			(game.screen._materials.light as ShaderMaterial).set_shader_parameter("lamp_bounce", STEPS[1] * (turn % 2))
			await RenderingServer.frame_post_draw
			var from := Time.get_ticks_usec()
			for i in 12:
				await RenderingServer.frame_post_draw
			took[turn % 2] += (Time.get_ticks_usec() - from) / 36000.0
		RenderingServer.render_loop_enabled = false
		print("%s: a frame takes %.1f ms without it and %.1f ms with it" % [hall, took[0], took[1]])
		check("nobody sees more by it", game.brightness.at(Building.place(hall), HALLS[hall] + 150.0) == sees)


func _lies() -> void:
	pass


func _torches() -> void:
	pass


func _others() -> void:
	pass


func _rests_and_follows() -> void:
	pass


func _on_it() -> void:
	pass


func _violet() -> void:
	pass


func _sun() -> void:
	pass
