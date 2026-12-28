extends "res://dev/flats.gd"
## Development only: opens a game saved before there were careers (dev/old_day4.save).


func _ready() -> void:
	var kept := SaveGame.read("res://dev/old_day4.save")
	SaveGame.file = "user://oldsave_test.save"
	check("the file is from before careers", not kept.is_empty() and not kept.has("career"))
	SaveGame.pending = kept
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	await wait(0.5)
	check("it opens as the office worker, on day 4 in 2401", Careers.chosen == "office" and not Careers.is_woman and game.clock.day == 4 and game.level.scene_file_path == Building.place("apt_2401"))
	check("with what was in the hands", game.inventory.has("crowbar"))
	check("and the building as it was, floor 23 included", Flats.where.apt_2504 == "apt_2504" and Flats.where.apt_2401 == "apt_2401" and Flats.where[Flats.HOME] == Flats.HOME and Flats.where.has("apt_2301"))
	game.resume(Building.place("hall_23_east"), 700.0)
	await wait(0.3)
	check("one can walk on floor 23", game.level.floor_number == 23)
	var again := SaveGame.collect(game)
	check("saved again it has a career", again.career.chosen == "office")
	print("WRONG in total: ", bad)
	get_tree().quit()
