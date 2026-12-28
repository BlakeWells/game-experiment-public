extends "res://dev/npcs.gd"
## Development only: a convert that wants to its floor and can't get there on foot, in the hall where the survivor is, with all
## grilles of the floor but that hall's welded shut. It has to leave, and must not step in and out of the door again and again, or look for a way
## through the building in every frame: both made the game slow. Watched for testing it stays the same. Runs with `--headless`.

const HALL := "hall_22_east"


func _ready() -> void:
	SaveGame.file = "user://no_way_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	await wait(0.5)
	for watched: bool in [false, true]:
		await _leaves_once(watched)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _leaves_once(watched: bool) -> void:
	for room: String in Building.VENTS:
		if room.ends_with("_22") or room.begins_with("storage_22") or room.begins_with("apt_22"):
			game.building.vents_sealed[room] = true
	game._enter(Building.place(HALL), "Wall")
	game.survivor.place(300.0)
	var one := game.converts.make(25)
	one.enter(Building.place(HALL), 1100.0)
	one.asks_from = INF
	if watched:
		game.spectator.follow(one)
	var crossed := 0
	var place := one.place
	var out := false
	for i in 1200:
		await get_tree().process_frame
		if one.place != place:
			place = one.place
			crossed += 1
		out = out or not one.is_here()
	var how := "watched" if watched else "with nobody watching it"
	check("it leaves the hall where the survivor is, %s" % how, out)
	check("and does not go to and fro through a door (%d times in 20 s)" % crossed, crossed <= 6)
	check("its home is still floor 25", game.converts.home_floor(one) == 25 or not watched)
	game.spectator.stop()
	one.die()
