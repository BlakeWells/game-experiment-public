extends "res://dev/flats.gd"
## Development only: deals the building out for several careers and counts the knives that lie in its kitchens.

const GAMES := 12


func _ready() -> void:
	var counts := [0, 0, 0]
	var least := 999
	var most := 0
	for i in GAMES:
		var career: String = Careers.PLAYED[i % Careers.PLAYED.size()]
		Careers.begin({chosen = career, seed = 500 + i * 7919})
		var all := 0
		var places := {}
		for here: String in Flats.where.keys() + Building.ROOMS.keys():
			if (here.begins_with("apt_") or here == Flats.HOME) and not here.ends_with("_closet") and ResourceLoader.exists(Flats.file_for(Building.place(here))):
				places[here] = true
		for here: String in places:
			var found := _knives(here)
			for stash: String in found:
				all += found[stash]
			var kitchen := _kitchen(here)
			if kitchen:
				var many: int = found.get(kitchen, 0)
				counts[mini(many, 2)] += 1
				if many > 2 or here == Flats.HOME and many == 0:
					check("game %d, %s has %d in the kitchen" % [i, here, many], false)
				if found != _knives(here):
					check("game %d, %s is the same when made again" % [i, here], false)
			if Flats.file_of(here) == "flat_chef":
				check("the chef has more under the rack", found.get("Stash4", 0) >= 2)
		least = mini(least, all)
		most = maxi(most, all)
	var kitchens: int = counts[0] + counts[1] + counts[2]
	check("%d kitchens: %d without a knife, %d with one, %d with two" % [kitchens, counts[0], counts[1], counts[2]], counts[0] < kitchens * 0.25 and counts[2] > kitchens * 0.15)
	check("a building has %d to %d knives" % [least, most], least >= 8 and most <= 60)
	Careers.begin({})
	print("WRONG in total: ", bad)
	get_tree().quit()


func _made(here: String) -> Level:
	var path := Building.place(here)
	var level := Flats.make(path)
	Extras.add_to(level, path)
	return level


## The name of its kitchen cabinets, or nothing.
func _kitchen(here: String) -> String:
	var level := _made(here)
	var called := ""
	for node in level.get_children():
		if node is Stash and node.what in Loot.KITCHENS:
			called = node.name
	level.free()
	return called


## How many lie where: {stash: how many}
func _knives(here: String) -> Dictionary:
	var level := _made(here)
	var found := {}
	for node in level.get_children():
		if node is Stash and "kitchen_knife" in node.holds:
			found[str(node.name)] = Array(node.holds).count("kitchen_knife")
	level.free()
	return found
