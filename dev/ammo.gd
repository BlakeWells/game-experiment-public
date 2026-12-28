extends "res://dev/knives.gd"
## Development only: deals the building out for every career and counts the guns and rounds that lie on each floor.

const PER_CAREER := 5
const FLOORS := [25, 24, 23]


func _ready() -> void:
	var sums := {}
	var games := 0
	var by_place := {}
	var least := 999
	var most := 0
	var total := 0
	var counted := 0
	for career: String in Careers.PLAYED:
		for i in PER_CAREER:
			Careers.begin({chosen = career, seed = 900 + i * 7919})
			games += 1
			var early := ""
			var lies := {}
			var here_is := {}
			for here: String in Flats.where.keys() + Building.ROOMS.keys() + Building.CLOSETS.keys():
				here_is[here] = true
			for here: String in Building.HALLS.values().reduce(func(all: Array, one: Array) -> Array: return all + one, []):
				here_is[here] = true
			for here: String in here_is:
				if not ResourceLoader.exists(Flats.file_for(Building.place(here))):
					continue
				var level := _made(here)
				for node in level.get_children():
					if not node is Stash:
						continue
					for id: String in node.holds:
						var what := id.get_slice(":", 0)
						if not what in ["p12", "mp5", "shotgun", "p12_magazine", "mp5_magazine", "bullets_45", "bullets_9mm", "shells_12"]:
							continue
						var item := Item.new(id)
						var many := item.rounds if Guns.is_gun(item) or Guns.holds(what) else item.count
						var key := [int(level.floor_number), what]
						var sum: Array = sums.get_or_add(key, [0, 0, 999, 0])
						sum[0] += 1
						sum[1] += many
						if int(level.floor_number) in FLOORS:
							var short := "shells" if what == "shells_12" else ".45"
							lies[short] = lies.get(short, 0) + many
						by_place[[here, node.name, id]] = by_place.get([here, node.name, id], 0) + 1
						if what == "p12" and here != "apt_2406":
							early += here if many == 12 and "bullets_45:12" in node.holds and not node.on_floor else "WITHOUT ROUNDS"
							if i == 0:
								print("      %s: %s in %s, %s (%s)" % [career, id, here, node.name, node.what])
				level.free()
			if not career in ["police", "criminal"]:
				var wanted: String = Loot.SIDEARM_AT[career][0] if Loot.SIDEARM_AT.has(career) else "apt_2504"
				check("%s, game %d: one full pistol with a box, in %s" % [career, i, early], early == wanted)
			else:
				check("the detective and the criminal have one already", early == "")
			if not career in ["police", "criminal"]: # they have it on them
				least = mini(least, lies.get(".45", 0))
				most = maxi(most, lies.get(".45", 0))
				total += lies.get(".45", 0)
				counted += 1
			check("the shells on 25 to 23 are few: %d" % lies.get("shells", 0), lies.get("shells", 0) >= 8 and lies.get("shells", 0) <= 24)
	for key: Array in sums:
		print("      floor %d %s: %.2f places, %.1f rounds a game" % [key[0], key[1], sums[key][0] / float(games), sums[key][1] / float(games)])
	check("pistol rounds on 25 to 23: %d to %d in a game, %d on average" % [least, most, total / counted], least >= 50 and most <= 100)
	for key: Array in by_place:
		if by_place[key] > games / 4:
			print("      often: %s %d of %d" % [key, by_place[key], games])
	Careers.begin({})
	print("WRONG in total: ", bad)
	get_tree().quit()
