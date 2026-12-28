extends "res://dev/navy.gd"
## Development only: is everybody the same size in every movement? Compares how tall each picture is with what a body of
## that size measures in that posture. A new clip has to be added to POSTURES. `-- <folder> pictures` also saves pictures
## of them beside the survivor, on the roof.

## Rows from the floor to the top of the head, cap or helmet, for people who are 132 tall when they stand. "stands" is wide,
## because of raised arms, bent knees and running.
const TALL := {
	"stands": [104, 137], "sits": [100, 115], "bends": [76, 96], "kneels": [102, 113], "low": [60, 102],
}
const POSTURES := {
	"stands": ["idle", "walk", "run", "raise", "aim", "shoot", "reload", "throw", "knock", "listen", "held", "board", "test", "draw", "hit", "drag", "radio_up", "radio", "ear_up", "ear", "radio_walk", "ear_walk", "load_up", "load", "fix_up", "fix"],
	"sits": ["sit", "eat", "read", "drink", "radio_seat_up", "radio_seat", "ear_seat_up", "ear_seat"], "kneels": ["kneel_aim", "kneel_shoot", "kneel_reload"], "bends": ["work"], "low": ["wounded", "crawl"],
}
## Asleep on a crate with a bowed head, and lying against a wall; falling, being pulled, and on the way down to one knee.
const FREE := ["sleep", "die", "dragged", "kneel", "rope", "down"]
const FLOOR := 138
## Clips in which nobody stands on both feet all the time.
const IN_THE_AIR := ["walk", "run", "rope", "radio_walk", "ear_walk", "crawl"]


func _ready() -> void:
	for look: String in ["james", "conner", "james_night", "conner_night"]:
		_measure("soldier_" + look, Soldier.CLIPS)
	_measure("soldier_pilot", Pilot.HERS)
	if "pictures" in OS.get_cmdline_user_args():
		await _show()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _measure(sheet: String, clips: Dictionary) -> void:
	var image: Image = (load("res://art/%s.png" % sheet) as Texture2D).get_image()
	for clip: String in clips:
		var posture := ""
		for one: String in POSTURES:
			if clip in POSTURES[one]:
				posture = one
		if posture == "":
			check("%s: %s has a posture" % [sheet, clip], clip in FREE)
			continue
		if sheet == "soldier_pilot" and clip == "wounded": # she lies flat
			continue
		var off_floor := 0
		var least := 999
		var most := 0
		for i in clips[clip][1] as int:
			var number: int = clips[clip][0] + i
			var at := Vector2i(posmod(number, Soldier.SHEET.x), number / Soldier.SHEET.x) * Vector2i(Soldier.PICTURE)
			var used := image.get_region(Rect2i(at, Vector2i(Soldier.PICTURE))).get_used_rect()
			var tall := FLOOR - used.position.y
			if used.end.y != FLOOR and not clip in IN_THE_AIR:
				off_floor += 1
			least = mini(least, tall)
			most = maxi(most, tall)
		check("%s: %s is %d to %d tall" % [sheet, clip, least, most], least >= TALL[posture][0] and most <= TALL[posture][1])
		check("%s: %s stands on the floor line" % [sheet, clip], off_floor == 0)


func _show() -> void:
	SaveGame.file = "user://sizes_test.save"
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
	game.flight.set_process(false)
	game.factions.set_process(false)
	mimic.set_process(false)
	for man: Soldier in squad.everybody():
		check("%s is drawn behind the survivor" % man.called, man.get_index() < game.survivor.get_index())
	at(7, 12.0)
	away()
	await go("roof", 1500.0)
	var her: Soldier = squad.pilot
	for part: Array in [["near", Soldier.Does.DRINKS, false], ["sits", Soldier.Does.READS, false], ["eats", Soldier.Does.EATS, false], ["works", Soldier.Does.WORKS, false], ["aims", Soldier.Does.AIMS, true]]:
		var x := game.survivor.world_x + (22.0 if "near" in part[0] else 60.0)
		for man: Soldier in [her] + squad.men:
			man.set_process(false)
			man.place = Squad.ROOF
			man.x = x
			man.facing = 1.0 if part[2] else -1.0
			man.start(part[1])
			man.kneels = part[2] and man != her
			x += 100.0
		for i in 40:
			for man: Soldier in [her] + squad.men:
				man._time += 0.02
				man.show_himself(0.02)
			await get_tree().process_frame
		await picture("sizes_" + part[0])
