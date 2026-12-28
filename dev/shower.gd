extends "res://dev/service.gd"
## What people say while the survivor takes a shower: `Godot dev/shower.tscn -- part`, or nothing for all of them, or a folder
## for pictures. See Bystanders.

const SHOWERS := ["words", "kinds", "once", "danger", "drips", "whole"]
const BATH := "apt_2404"

var b: Bystanders


func _all_parts() -> Array:
	return SHOWERS


## Somebody beside the survivor, in the hall.
func beside(likes := 0.0) -> Civilian:
	b = alife.bystanders
	for man: Soldier in game.squad.everybody():
		man.place = ""
	game.survivor.world_x = 640.0
	var one := neighbor(likes)
	one.x = game.survivor.world_x + 60.0
	one.facing = -1.0
	return one


## Runs it for so many seconds and returns what was said.
func hear(seconds: float) -> Array:
	var from: int = game.speech.history.size()
	for i in int(seconds * 10.0):
		b.run(0.1)
	return game.speech.history.slice(from).map(func(one: Speech.Heard) -> String: return one.words)


func wash(is_bath := false) -> Array:
	game.washing = true
	b.begins(is_bath)
	var said := hear(9.0)
	game.washing = false
	b.ends()
	return said + hear(3.0)


func _words() -> void:
	var bad := []
	for list: String in ["NEIGHBORS", "FRIENDS", "FOES", "OWNERS", "POLICE", "DETECTIVE", "LIEUTENANT", "MILITARY", "INSANE", "CONVERTS", "HEARS", "DRIPS", "DRIPS_FOES", "DRIPS_POLICE", "DRIPS_DETECTIVE", "DRIPS_LIEUTENANT", "DRIPS_MILITARY", "DRIPS_INSANE", "DRIPS_CONVERTS"]:
		var lines: Array = (ShowerTalk as Script).get_script_constant_map()[list]
		for line: String in lines:
			var said := line.format({wash = "shower", washing = "showering"})
			if "{" in said or said.length() > 100 or lines.size() < 2:
				bad.append(line)
	check("every line is whole: %s" % [bad], bad.is_empty())


func _kinds() -> void:
	var one := beside()
	check("a stranger", b._list_of(one, false) == ShowerTalk.NEIGHBORS)
	check("a friend", b._list_of(beside(40.0), false) == ShowerTalk.FRIENDS)
	check("somebody who dislikes me", b._list_of(beside(-40.0), false) == ShowerTalk.FOES)
	one = beside()
	one.mind.madness = "screams"
	check("somebody who lost their mind", b._list_of(one, false) == ShowerTalk.INSANE and b.could_say(one))
	check("an officer", b._list_of(officer(700.0), false) == ShowerTalk.POLICE)
	check("a soldier", b._list_of(sailor(700.0), false) == ShowerTalk.MILITARY)
	var same := true
	var before := ""
	for i in 40:
		var line := b.words_of(beside(-40.0) if i == 0 else one, i % 2 == 1)
		same = same and line != before
		before = line
	check("never the same twice in a row", same)


func _once() -> void:
	var one := beside()
	var opinion := one.mind.opinions.of("player")
	var said := wash()
	check("they say one thing: %s" % [said], said.size() == 1)
	check("and think the same of me as before", one.mind.opinions.of("player") == opinion)
	said = wash(true)
	check("again the next time, of a bath: %s" % [said], said.size() == 1 and not "shower" in said[0])
	one.x = game.survivor.world_x + 330.0
	game.washing = true
	b.begins(false)
	check("too far away to be heard over the water", hear(9.0).is_empty())
	game.washing = false
	b.ends()
	said = hear(3.0)
	check("they say it once the water stops: %s" % [said], said.size() == 1)


func _danger() -> void:
	var one := beside()
	one.mind.senses.notice(Mind.IT, one.place, one.x + 100.0, "saw")
	check("nobody jokes while they know that it is near (%.2f)" % one.mind.sure_of(Mind.IT), wash().is_empty())
	one = beside()
	one.mind.losses.append({id = "x", name = "Marcus", close = "close", how = "saw", by = "", kind = "civilian", at = game.traces.now(), said = -INF})
	check("or right after a friend died", wash().is_empty())
	one = beside()
	one.start(Soldier.Does.SLEEPS)
	check("or in their sleep", wash().is_empty())


func _drips() -> void:
	beside()
	wash()
	b.drips()
	var said := hear(30.0)
	check("one more while I drip: %s" % [said], said.size() == 1)
	wash()
	b.drips()
	game.clock.advance(Bystanders.DRIPS * 1.5)
	check("not when I am dry again", hear(30.0).is_empty())


## A real one, in a flat.
func _whole() -> void:
	var one := beside()
	await go_in(one)
	var from: int = game.speech.history.size()
	var shower := game.level.find_children("*", "Interactable", true, false).filter(func(it: Node) -> bool: return it is Shower)[0] as Shower
	game.teleport(Building.place(BATH), shower.global_position.x + 20.0) # on its side of the bathroom door
	await wait(3.0)
	shower._wash(game)
	for i in 40:
		await wait(1.0)
		one.x = shower.global_position.x + 70.0 # or they go about their day
	var said: Array = game.speech.history.slice(from).map(func(each: Speech.Heard) -> String: return each.name + ": " + each.words)
	var known := []
	for list: Variant in (ShowerTalk as Script).get_script_constant_map().values():
		known.append_array(list.map(func(line: String) -> String: return line.format({wash = "shower", washing = "showering"})))
	said = said.filter(func(line: String) -> bool: return line.get_slice(": ", 1) in known) # they talk about other things too
	check("a real shower: %s" % [said], said.size() in [1, 2] and not game.washing)
	alife.set_process(false)


func go_in(one: Civilian) -> void:
	game.teleport(Building.place(BATH), 300.0)
	await wait(3.0)
	one.enter(Building.place(BATH), 380.0)
	one.start(Soldier.Does.STANDS)
	alife.set_process(true)


func _shots(folder: String) -> void:
	var one := beside()
	await go_in(one)
	alife.set_process(false)
	var shower := game.level.find_children("*", "Interactable", true, false).filter(func(it: Node) -> bool: return it is Shower)[0] as Shower
	var x := shower.global_position.x
	game.teleport(Building.place(BATH), x + 20.0)
	await wait(3.0)
	one.enter(Building.place(BATH), x + 75.0)
	one.start(Soldier.Does.STANDS)
	one.facing = -1.0
	one.show_himself(0.1)
	for lamp: PixelLight in get_tree().get_nodes_in_group("pixel_lights"):
		if absf(lamp.global_position.x - x) < 300.0:
			lamp.set("on", true)
	shower._wash(game)
	one.data.loud = 0.6
	one.data.careful = 0.1
	for i in 50:
		await wait(0.1)
		b.run(0.1)
	await take("%s/shower.png" % folder)
	await wait(9.0)
	one.use(game)
	await wait(1.5)
	await take("%s/talk.png" % folder)
	if Conversation.current(game):
		Conversation.current(game).key(KEY_ESCAPE)
	await wait(0.6)
	await take("%s/bye.png" % folder)


func take(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(file)
