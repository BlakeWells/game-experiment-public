extends "res://dev/navy.gd"
## Development only: nobody stands on a body. Every kind of body lies nearer to the viewer than the line where people
## walk, and is drawn over their boots. After `--`: a folder for pictures.


func _ready() -> void:
	SaveGame.file = "user://underfoot_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	await wait(0.4)
	game.clock.running = false
	for one: Node in [squad, game.flight, game.factions, mimic]:
		one.set_process(false)
	at(7, 12.0)
	away()
	var found := game.carrion.all()
	check("there are bodies from the beginning", found.size() >= 2)
	for one in found:
		_lies(one, one.id)
	# The two that come with the building, and the pockets of one.
	for one: Carrion.Remains in found.slice(0, 3):
		await go(Building.short(one.place), one.x + 6.0)
		await picture("under_" + one.id.replace(":", "_"))
	# Those who die while the game runs.
	await go("hall_26_north", 900.0)
	game.building.live[26] = true
	(game.level.get_node("JunctionBox") as JunctionBox).set_on(true)
	var x := 860.0
	for look: String in ["dead_james", "dead_convert_nurse", "corpse"]:
		_lies(game.carrion.leave(game.level.scene_file_path, x, "res://art/%s.png" % look), look)
		x += 170.0
	await wait(0.3)
	for part: Array in [["soldier", 860.0], ["convert", 1030.0], ["stranger", 1200.0]]:
		game.survivor.world_x = part[1]
		await wait(0.4)
		await picture("under_" + part[0])
	# Carried off to another room by something.
	var last: Carrion.Remains = game.carrion._all.back()
	game.carrion.put(last, found[0].place, 700.0)
	_lies(last, "carried off")
	# Down, but alive, and pulled along.
	var man: Soldier = squad.men[0]
	var other: Soldier = squad.men[1]
	for one: Array in [["wounded", false], ["pulled", true]]:
		for he: Soldier in [man, other]:
			he.set_process(false)
			he.place = game.level.scene_file_path
		man.x = 1420.0
		other.x = 1420.0 + Casualty.BEHIND
		man.facing = 1.0
		other.facing = 1.0
		man.start(Soldier.Does.DOWN)
		man.is_carried = one[1]
		other.start(Soldier.Does.CARRIES if one[1] else Soldier.Does.STANDS)
		game.survivor.world_x = 1400.0
		for i in 40:
			for he: Soldier in [man, other]:
				he.show_himself(0.05)
			await get_tree().process_frame
		check(one[0] + ": in front of whoever walks", man.z_index > game.survivor.z_index and man.position.y > other.position.y)
		check("%s: opaque (%.2f)" % [one[0], man._body.self_modulate.a], man._body.self_modulate.a > 0.95)
		await picture("under_" + one[0])
	man.start(Soldier.Does.STANDS)
	man.is_carried = false
	for i in 40:
		man.show_himself(0.05)
	check("back on his feet he stands where everybody stands", man.position.y == other.position.y and man.z_index == 0)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _lies(one: Carrion.Remains, called: String) -> void:
	var level := one.body.get_parent() as Level
	var picture_of := one.picture as Sprite2D
	check(called + " has a picture", picture_of != null)
	if picture_of == null or level.low:
		return
	var low := (picture_of.get_transform() * picture_of.get_rect()).end.y
	check("%s ends at %d, below the boots at %d" % [called, low, level.feet_y], low > level.feet_y + 10.0 and low < level.floor_bottom)
	check(called + " covers the boots", low - picture_of.get_rect().size.y <= level.feet_y - 14.0)
	check(called + " is drawn over them", picture_of.z_index > game.survivor.z_index)
	check(called + " can be found by the mouse", absf(one.body.position.y - (low - 14.0)) < 1.0)
