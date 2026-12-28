extends "res://dev/company.gd"
## Development only: groups that form by themselves, their goals, whose base is left alone, what people know of their own flat,
## and pistols that they find. See Groups, GroupViews, Bases and Living. After `--`: a part to run only that, or a folder for
## pictures of the list and the page (with xvfb and --fixed-fps 60).

const GROUPS := ["forms", "names", "chooses", "works", "reaches", "allies", "hears", "splits", "peace", "shares_out", "base", "risks", "own_flat", "pistol", "drawer_gun", "views", "keeps_it"]


func _ready() -> void:
	SaveGame.file = "user://groups_test.save"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4711}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	alife = game.alife
	await wait(0.4)
	game.clock.running = false
	for one: Node in [squad, game.flight, game.factions, mimic, alife]:
		one.set_process(false)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	if what and not what in GROUPS:
		await _album(what)
		get_tree().quit()
		return
	for part: String in GROUPS:
		if what == "" or what == part:
			await _fresh()
			alife.looted.clear()
			alife.company.asked.clear()
			alife.groups.from_save({})
			alife.greetings._me_next = INF
			game.water_works = true
			game.clock.day = 1
			game.clock.hour = 10.0
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## Two friends who live together.
func pair(more := {}) -> Array:
	var one := one_who("settles", "apt_2404", 700.0, more, "apt_2404")
	var other := one_who("settles", "apt_2404", 760.0, more, "apt_2404")
	friends(one, other)
	alife.company.join(one, other)
	alife.groups.tidy()
	return [one, other]


func _forms() -> void:
	var one := one_who("settles", "apt_2404", 700.0, {}, "apt_2404")
	alife.groups.tidy()
	check("nobody is a group alone", alife.groups.all.is_empty())
	var other := one_who("settles", "apt_2404", 760.0, {}, "apt_2404")
	friends(one, other)
	alife.company.join(one, other)
	alife.groups.tidy()
	var group := alife.groups.of_person(one)
	check("two who stay together are one: %s" % (group.called if group else ""), group != null and group == alife.groups.of_person(other) and group.called != "")
	check("and it is in the log", game.event_log.entries.any(func(entry: Dictionary) -> bool: return entry.kind == "group"))
	one.living().choose()
	check("they have a goal at once: %s" % group.goal, Groups.GOALS.has(group.goal) and alife.groups.aim_of(alife.band_of(other)) == group.goal)


func _names() -> void:
	var one := one_who("settles", "apt_2404", 700.0, {name = "Ann Halloway"}, "apt_2404")
	var other := one_who("settles", "apt_2404", 760.0, {name = "Ben Halloway"}, "apt_2404")
	alife.company.join(one, other)
	alife.groups.tidy()
	check("a family by its name: %s" % alife.groups.of_person(one).called, alife.groups.of_person(one).called == "The Halloway family")
	var third := one_who("settles", "apt_2403", 700.0, {name = "Cal Moss"}, "apt_2403")
	var fourth := one_who("settles", "apt_2403", 760.0, {name = "Dee Park"}, "apt_2403")
	alife.company.join(third, fourth)
	alife.groups.tidy()
	check("neighbors by their floor: %s" % alife.groups.of_person(third).called, alife.groups.of_person(third).called == "Floor 24 neighbors")
	var fifth := one_who("settles", "apt_2408", 700.0, {name = "Eve Moss"}, "apt_2408")
	var sixth := one_who("settles", "apt_2408", 760.0, {name = "Finn Lee"}, "apt_2408")
	alife.company.join(fifth, sixth)
	alife.groups.tidy()
	var names := alife.groups.all.map(func(group: Groups.Group) -> String: return group.called)
	check("and no two are called the same: %s" % [names], names.size() == 3 and names[0] != names[2] and names[1] != names[2])


func _chooses() -> void:
	var two := pair()
	var one: Civilian = two[0]
	var group := alife.groups.of_person(one)
	for who: Civilian in two:
		who.needs.levels.food = 0.4
	one.living().choose()
	check("hungry people with nothing put food by: %s" % group.goal, group.goal == "stock")
	check("they want more of it than each would alone (%d)" % alife.band_of(one).living.enough, alife.band_of(one).living.enough >= Groups.MEALS * 2)
	for who: Civilian in two:
		who.mind.hears_of("evacuation", 1.0, "read")
		who.mind.hears_of("flares_on_roof", 1.0, "read")
		who.data.brave = 1.0
		who.gets("beans")
		who.gets("beans")
	alife.band_of(one).leader().living().choose()
	check("with a way out that they believe in they want to leave: %s" % group.goal, Escape.PLANS.has(group.goal) and group.goal != "stays")
	check("and that is the plan of their life as well", one.living().escape.plan == group.goal)


func _works() -> void:
	var two := pair()
	var band := alife.band_of(two[0])
	var group := alife.groups.of(band)
	group.goal = "hold"
	group.since = INF # they do not choose again in here
	group.many = 2
	group.thought_of = {}
	for who: Civilian in two:
		who.mind.ways.clear()
	group.aims[band.id] = "hold"
	check("what the goal needs is worth more", alife.groups.lifts(band, "board_up", 0.4) > 0.6 and alife.groups.lifts(band, "visit", 0.4) == 0.4)
	check("but never more than what they die without", alife.groups.lifts(band, "board_up", 0.9) <= Groups.URGENT and alife.groups.lifts(band, "board_up", 1.4) == 1.4)
	check("nobody is afraid, and they board the door all the same", not band.living.is_afraid() and not Deeds.of("board_up").plan(band.living, band.leader()).is_empty())
	band.leader().enter(Building.place("apt_2404"), 900.0)
	do(band.leader(), "board_up", 60.0)
	alife.groups._notes_steps(group, band.living)
	check("it counts (%.2f)" % alife.groups.progress(group), band.living.is_boarded() and alife.groups.progress(group) > 0.3)
	check("once is enough", not alife.groups.wants_door(band))
	band.living.boards("apt_2404").built = 0.0


func _reaches() -> void:
	var two := pair()
	var band := alife.band_of(two[0])
	var group := alife.groups.of(band)
	band.living.choose()
	group.goal = "stock"
	group.aims[band.id] = "stock"
	for i in 8:
		two[i % 2].gets("beans")
	check("all of the food is there (%.2f)" % alife.groups.progress(group), alife.groups.progress(group) >= 1.0)
	var liked: float = two[0].mind.opinions.of(two[1].id_of())
	band.living.choose()
	check("they reached it, and it is written down", group.reached.get("stock", 0) == 1 and group.history.any(func(entry: Dictionary) -> bool: return "Reached" in entry.words))
	check("they like each other more for it", two[0].mind.opinions.of(two[1].id_of()) > liked)
	check("and have another goal: %s" % group.goal, group.goal != "")
	for i in 12:
		two[i % 2].gets("beans")
	var times: int = group.reached.get("stock", 0)
	for i in 5:
		band.living.choose()
	check("with more than enough nobody reaches the same goal over and over: %s" % group.goal, group.goal != "stock" and group.reached.get("stock", 0) <= times + 1)


func _allies() -> void:
	var one := one_who("settles", HALL, 700.0, {}, "apt_2404")
	var other := one_who("settles", HALL, 760.0, {}, "apt_2408")
	check("strangers do not", not alife.groups.could_ally(one, other))
	friends(one, other)
	check("friends can stand by each other", alife.groups.could_ally(one, other))
	var group := alife.groups.ally(one, other)
	alife.groups.tidy()
	check("two homes, one group", alife.band_of(one) != alife.band_of(other) and alife.groups.are_together(one, other) and alife.groups.all.size() == 1 and group.bands.size() == 2)
	check("each knows the other's door", "apt_2408" in one.memory.homes.values() and "apt_2404" in other.memory.homes.values())
	for i in 5:
		var more := one_who("settles", HALL, 700.0, {}, "apt_2403")
		friends(one, more)
		if alife.groups.could_ally(one, more):
			alife.groups.ally(one, more)
	check("no more than six (%d)" % alife.groups.people_of(group).size(), alife.groups.people_of(group).size() == Groups.MOST)


func _hears() -> void:
	var one := one_who("settles", HALL, 700.0, {}, "apt_2404")
	var other := one_who("settles", HALL, 760.0, {}, "apt_2408")
	friends(one, other)
	var group := alife.groups.ally(one, other)
	other.enter(Building.place("hall_22_south"), 500.0)
	one.living().choose()
	alife.groups.tidy()
	check("whoever is far away has not heard of the goal", group.goal != "" and alife.groups.aim_of(alife.band_of(one)) == group.goal and alife.groups.aim_of(alife.band_of(other)) == "")
	other.enter(Building.place(HALL), 740.0)
	alife.groups.tidy()
	check("until they meet", alife.groups.aim_of(alife.band_of(other)) == group.goal)


func _splits() -> void:
	var two := pair()
	check("one group", alife.groups.all.size() == 1)
	alife.company.leave(two[1])
	alife.groups.tidy()
	check("whoever goes is out of it, and one alone is none", alife.groups.all.is_empty())


func _peace() -> void:
	var one := one_who("settles", HALL, 700.0, {}, "apt_2404")
	var other := one_who("settles", HALL, 760.0, {}, "apt_2408")
	friends(one, other)
	alife.groups.ally(one, other)
	one.mind.opinions.remember("shot", other.id_of())
	one.mind.opinions.remember("robbed", other.id_of())
	check("nobody in a group is an enemy of the others", not alife.is_hostile(one, other))


func _shares_out() -> void:
	var one := one_who("settles", HALL, 700.0, {}, "apt_2404")
	var other := one_who("settles", HALL, 760.0, {}, "apt_2408")
	friends(one, other)
	alife.groups.ally(one, other)
	for i in 4:
		one.gets("beans")
	while other.a_meal():
		other.loses(other.a_meal())
	var lines := alife.company.bring_up(other, one)
	check("whoever has plenty gives to those with nothing: %s" % [lines.map(func(line: Array) -> String: return line[1])], other.kit.rations == 1 and one.kit.rations == 3)


func _base() -> void:
	var post := Building.place(Police.post())
	var one := one_who("settles", "hall_21_south", 700.0, {}, "")
	one.mind.been.clear()
	one.mind.ways.clear()
	check("whoever never heard of the police knows nothing of their base", not alife.bases.knows(one, post))
	one.mind.hears_of("police", 1.0, "read", "", Police.post())
	check("whoever read of it does, and leaves it alone", alife.bases.is_off_limits(one.living(), one, post) and not post in one.living().band._flats_around(2))
	one.mind.ways.clear()
	one.mind.been[Building.place(Building.ROOMS[Police.post()][1])] = 1.0
	check("so does whoever stood before that door", alife.bases.is_off_limits(one.living(), one, post))
	var cop: Officer = put("base_cop", "police", Police.post(), 600.0, {does = "guards", home = Police.post(), gun = "p12"})
	check("the officers themselves may", not alife.bases.is_off_limits(cop.living(), cop, post))
	one.mind.been.clear()
	one.enter(post, 700.0)
	one.living().job = {deed = "search", place = post, x = 700.0, worth = 1.0}
	var before := food_in(Police.post())
	check("in there they see whose it is, and go", Deeds.of("search").work(one.living(), one, one.living().job, 0.1) and food_in(Police.post()) == before)
	check("nobody shoots them for that", not alife.is_hostile(cop, one))


func _risks() -> void:
	var post := Building.place(Police.post())
	var one := one_who("settles", Police.post(), 700.0, {brave = 0.9, temper = 0.8}, "")
	one.mind.brave = 0.9
	var cop: Officer = put("base_cop", "police", Police.post(), 600.0, {does = "guards", home = Police.post(), gun = "p12"})
	one.needs.levels.food = 0.1
	while one.a_meal():
		one.loses(one.a_meal())
	check("somebody who starves and dares goes in all the same (%.2f)" % one.mind.nerve(), alife.bases.dares(one.living(), one) and not alife.bases.is_off_limits(one.living(), one, post))
	alife.bases.sees_thief(one)
	check("unseen nothing happens", not alife.is_hostile(cop, one))
	cop.mind.senses._of(one.id_of()).has_it = true
	alife.bases.sees_thief(one)
	check("whoever is seen at the drawers is their enemy (%.2f)" % alife.feels(cop, one), alife.is_hostile(cop, one))
	check("and it is in the log", game.event_log.entries.any(func(entry: Dictionary) -> bool: return entry.kind == "theft"))


func _own_flat() -> void:
	var one := one_who("settles", "apt_2404", 700.0, {}, "apt_2404")
	one.data.id = Civilians.ID + "own_flat"
	var life := one.living()
	life._ate = false
	var drawers := game.place_called(one.place).get_children().filter(func(node: Node) -> bool: return node is Stash and not node is Corpse and not node.on_floor)
	drawers[-1]._fill()
	drawers[-1].items[0] = Item.new("bandage")
	life._has_eaten_at_home(one)
	check("they know their own flat", life.is_in_own_flat() and life.meals() >= food_in("apt_2404") and life.stored(["bandage"]) > 0)
	life.enough = 6
	var job := Deeds.of("search").plan(life, one)
	check("nobody searches their own drawers: %s" % job.get("place", ""), job.get("place", "") != one.place)
	one.pack.erase("bandage")
	check("they go straight to what they need", not Deeds.of("take_own").plan(life, one).is_empty() and do(one, "take_own", 60.0) and "bandage" in one.pack)
	check("and to their food", life.drawers().size() == drawers.filter(func(node: Node) -> bool: return not node.is_queued_for_deletion()).size())
	drawers[-1].items[0] = Item.new("beans")
	life.count()
	drawers[-1].items[0] = null
	life._mind_store(one)
	check("they notice when something is gone from any of them", life.wronged.has("stole"))
	life.band.home = "apt_2408"
	check("another flat they have to look through", not life.is_in_own_flat())


func _pistol() -> void:
	var one := one_who("settles", HALL, 700.0)
	var body := game.carrion.leave(one.place, 760.0, "", "folk:test_dead").body
	body.carry(["bullets_45:6", "p12:4", "shotgun:2"])
	one.mind.found["body folk:test_dead"] = 1.0
	one.living().enough = 1
	one.gets("beans")
	one.gets("water")
	one.gets("water")
	check("also with enough to eat they look for a gun", one.living().content() and not Deeds.of("strip_body").plan(one.living(), one).is_empty())
	do(one, "strip_body", 60.0)
	check("and take it, with what fits (%d rounds)" % one.rounds_left(), one.has_gun() and one.can_shoot() and one.rounds_left() == 10 and not body.items.any(func(item: Item) -> bool: return item != null and item.id == "p12"))
	check("a shotgun stays", body.items.any(func(item: Item) -> bool: return item != null and item.id == "shotgun"))
	check("nobody takes a second one", not one.wants_thing("p12") and one.wants_thing("bullets_45"))
	one.gets("p12_magazine:12")
	check("a magazine is as good as loose rounds", one.rounds_left() == 22)
	one.kit.rounds = 0
	one._loads()
	check("it loads", one.kit.rounds == 12 and one.kit.loose == 6)
	var kept := one.to_save()
	one.data.gun = ""
	one.from_save(kept)
	check("a saved game keeps it", one.has_gun() and one.rounds_left() == 18)
	check("whoever dies leaves it: %s" % [one.belongings()], one.belongings().any(func(id: String) -> bool: return id.begins_with("p12")) and "bullets_45:12" in one.belongings())
	one.throws_weapons()
	check("told to, they throw it down", not one.has_gun())
	var girl := Runaway.new()
	check("children keep their hands off", not girl.uses_found_guns())
	girl.free()


func _drawer_gun() -> void:
	var one := one_who("settles", "apt_2404", 700.0)
	var drawer: Stash = game.place_called(one.place).get_children().filter(func(node: Node) -> bool: return node is Stash and not node is Corpse and not node.on_floor)[0]
	drawer._fill()
	drawer.items[0] = Item.new("bullets_45:5")
	drawer.items[1] = Item.new("p12:3")
	Deeds.of("search")._take(one.living(), one, drawer)
	check("they take one out of a drawer as well (%d)" % one.rounds_left(), one.has_gun() and one.rounds_left() == 8)
	one.set_light(true)
	one.start(Soldier.Does.AIMS)
	check("and can hold it", one.shows_gun())
	live(0.3)


func _views() -> void:
	var two := pair()
	var alone := one_who("settles", HALL, 500.0, {}, "apt_2408")
	put("view_cop", "police", HALL, 800.0, {does = "guards", home = Police.post(), gun = "p12"})
	two[0].living().choose()
	var views := GroupViews.new(game)
	var all := views.all()
	for view: Dictionary in all:
		print("      %s (%d): %s, %.2f. %s" % [view.name, view.people.size(), view.goal, view.progress, view.why])
	check("everybody is in exactly one", all.reduce(func(sum: int, view: Dictionary) -> int: return sum + view.people.size(), 0) == Behavior.everybody(game).size())
	check("the police are one, with a goal", all[0].id == "police" and all[0].goal != "")
	check("so are those two", views.of(two[0]).get("group") == alife.groups.of_person(two[1]))
	check("the rest is on its own, at the end", all[-1].id == GroupViews.ALONE and alone in all[-1].people)


func _keeps_it() -> void:
	var two := pair()
	two[0].living().choose()
	var group := alife.groups.of_person(two[0])
	var kept: Dictionary = str_to_var(var_to_str(alife.groups.to_save()))
	alife.groups.from_save({})
	alife.groups.from_save(kept)
	var now := alife.groups.of_person(two[1])
	check("a saved game keeps the groups", now != null and now != group and now.called == group.called and now.goal == group.goal and now.aims == group.aims and now.history == group.history)


func _album(folder: String) -> void:
	for one: Node in [game.factions, alife]:
		one.set_process(true)
	game.mimic.set_process(false)
	var people := alife.alive().filter(func(one: Folk) -> bool: return one is Civilian and alife.groups.can_have(alife.band_of(one)))
	for i in [0, 3, 6]:
		friends(people[i], people[i + 1])
	alife.company.join(people[0], people[1])
	alife.company.join(people[3], people[4])
	alife.groups.ally(people[6], people[7])
	alife.groups.tidy()
	for one: Folk in people:
		one.living().choose()
	game.spectator.follow(people[0])
	game.spectator.left.turn_to("Group")
	await wait(2.0)
	get_viewport().get_texture().get_image().save_png(folder.path_join("groups.png"))
	game.spectator.list.fold("police")
	game.spectator.list.fold(alife.groups.of_person(people[3]).id)
	game.spectator.follow(people[6])
	await wait(1.5)
	get_viewport().get_texture().get_image().save_png(folder.path_join("groups_folded.png"))
