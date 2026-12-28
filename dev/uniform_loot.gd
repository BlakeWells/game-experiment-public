extends "res://dev/flats.gd"
## Development only: in how many games a grey uniform hangs in the soldier's closet, that it is nowhere else, and what the
## soldiers make of it.

const GAMES := 400
const LAID_OUT := 6


func _ready() -> void:
	var with := 0
	var at_home := [0, 0]
	var opened := {true: 0, false: 0}
	for i in GAMES:
		var career: String = Careers.PLAYED[i % Careers.PLAYED.size()]
		Careers.begin({chosen = career, seed = 500 + i * 7919})
		var closet := Flats.door_of("flat_soldier") + "_closet"
		var found := Loot.everything().filter(func(one: Array) -> bool: return one[2].begins_with("navy_"))
		with += found.size()
		if career == "soldier":
			at_home[0] += found.size()
			at_home[1] += 1
		if found.size() > 1 or found and found[0] != [closet, "InCloset1", "navy_grey"]:
			check("game %d: %s" % [i, found], false)
		if opened[not found.is_empty()] < LAID_OUT:
			opened[not found.is_empty()] += 1
			var level := Flats.make(Building.place(closet))
			Extras.add_to(level, Building.place(closet))
			var hangs := level.get_children().any(func(node: Node) -> bool: return node is Stash and "navy_grey" in node.holds)
			check("game %d (%s): %s in %s" % [i, career, "it hangs" if hangs else "none", closet], hangs == not found.is_empty())
			level.free()
	check("%d of %d games have one" % [with, GAMES], with > GAMES * 0.18 and with < GAMES * 0.32)
	check("as the soldier: %d of %d" % at_home, at_home[0] > 0 and at_home[0] < at_home[1] / 2)
	check("a new one is whole", Item.new("navy_grey").whole == 1.0)
	var squad := Squad.new()
	check("nobody is missing it", not squad._is_of_fallen("navy_grey"))
	squad.fallen = [{look = "james"}]
	check("nor when the other one is dead", not squad._is_of_fallen("navy_grey"))
	squad.fallen.append({look = "conner"})
	check("they know a dead friend's", squad._is_of_fallen("navy_grey"))
	squad.free()
	Careers.begin({})
	print("WRONG in total: ", bad)
	get_tree().quit()
