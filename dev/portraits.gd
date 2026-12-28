extends "res://dev/navy.gd"
## Development only: the portrait of each of the three soldiers beside their words, on its PDA screen, and the pilot at her meal.


func _ready() -> void:
	SaveGame.file = "user://portraits_test.save"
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
	squad.set_process(false)
	at(7, 12.0)
	away()
	await go("roof", 1700.0)
	for man: Soldier in [squad.men[0], squad.men[1], squad.pilot]:
		check("%s has a portrait, and just one" % man.look, man.face() != null and Array(DirAccess.get_files_at("res://art/faces")).filter(func(file: String) -> bool: return file.begins_with(man.look) and file.ends_with(".png")).size() == 1)
		var talk := Conversation.open(game, game.survivor.position, man.called, func(_which: int) -> Dictionary: return {says = "Stay where I can see you. How many of you are up here?", answers = ["Just me.", "Who are you?"]}, man, false)
		check("they talk", talk != null)
		await wait(0.25)
		await picture("portrait_%s_first" % man.look)
		await wait(2.4)
		await picture("portrait_%s" % man.look)
		talk.close()
		await wait(0.2)
	print("WRONG in total: %d" % bad)
	get_tree().quit()
