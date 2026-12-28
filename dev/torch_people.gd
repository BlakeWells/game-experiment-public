extends "res://dev/glow.gd"
## Development only: residents of every body as they are in the game, walking and standing in the dark with a flashlight, to both sides.
## After `--`: the folder for pictures, and a body (man, woman, old or heavy). Run it with --fixed-fps 60.


func _wears() -> void:
	var place := Building.place(ROOM)
	alife.are_still = true
	game.survivor.world_x = 300.0
	var people := []
	var body := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "old"
	for about: Dictionary in Residents.all():
		var is_like: String = about.get("body", "") if about.get("body", "") else "woman" if about.get("woman", false) else "man"
		if is_like != body or people.size() == 4 or not about.get("wears", ""):
			continue
		var data := {career = "", woman = about.get("woman", false), body = about.get("body", ""), light = true, does = "settles", wears = {}}
		for id: String in str(about.wears).split(" ", false):
			data.wears[Item.new(id).slot()] = id
		var one := put("p%d" % people.size(), "group_%d" % people.size(), ROOM, 400.0 + people.size() * 75.0, data)
		one.facing = 1.0 if people.size() % 2 else -1.0
		one.set_light(true)
		people.append(one)
	for clip: String in ["stands", "walk", "run"]:
		for one: Folk in people:
			one.start(Soldier.Does.STANDS if clip == "stands" else Soldier.Does.WALKS)
			if clip != "stands":
				one._kind = clip
		for shot in 4:
			for i in 14:
				for n in people.size():
					people[n]._way += 1.0 if clip == "walk" else 2.6
					people[n].show_himself(1.0 / 60.0)
				await get_tree().process_frame
			await picture("%s_%s_%d" % [body, clip, shot])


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
