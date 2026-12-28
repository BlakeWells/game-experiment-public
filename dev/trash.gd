extends "res://dev/nypd.gd"
## Development only: people step on litter and glass, leave cans behind when they eat, throw them into the bin at the base, tidy up and
## mop blood, and the Lieutenant puts a guest on cleaning duty. After `--`: one of the parts, or a folder ending in "/" for pictures, which
## needs a window.

const TRASH_PARTS := ["steps", "eats", "bins", "tidies", "mops", "blood_goes", "assigned", "i_ask", "limits", "kept", "cost"]
## A hall that nobody lives in.
var FLOOR_21 := Building.place("hall_21_south")


func _ready() -> void:
	SaveGame.file = "user://trash_test.save"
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
	runs = alife.quartermaster
	await wait(0.4)
	game.clock.running = false
	for node: Node in [squad, game.flight, game.factions, mimic, alife, game.converts]:
		node.set_process(false)
	post = Building.place(Police.post())
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	if what in ["hours", "weeks"]:
		call("_" + what)
	for part: String in TRASH_PARTS if not "/" in what else ["pictures"]:
		if what == "" or what == part or "/" in what:
			folder = what
			seed(5)
			_set_up()
			_sweep()
			game.clock.hour = 17.0
			for one: Officer in [first, second, third]:
				_rests(one)
			print("-- ", part)
			await call("_film" if part == "pictures" else "_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _sweep() -> void:
	game.trash.all.clear()
	for path: String in game._places:
		var level: Level = game._places[path]
		for piece: Node2D in level.pieces().duplicate():
			level.remove_child(piece)
			piece.queue_free()
		game.bullets.scars.mop(path, -INF, INF)


func _rooms_here() -> Array:
	return first.living().game.trash.rooms_of(first.living())


## They walk from one side of it to the other and back, so many times. How often a noise that loud was made near `x`.
func _walks_over(one: Civilian, x: float, times: int, quietly := false, how_fast := Person.WALKS) -> int:
	var listener := _person("hall_21_south", x + 130.0, {name = "Lena Ears"})
	var many := 0
	for i in times:
		one.x = x - 60.0
		one.place = FLOOR_21
		var gone := 0.0
		game.trash._was.clear()
		while one.x < x + 60.0 and gone < 12.0:
			listener.mind.heard.clear()
			one.go(x + 62.0, how_fast, 0.05, quietly)
			listener.mind.heard.clear()
			game.trash.run(0.05)
			many += listener.mind.heard.size()
			gone += 0.05
	alife.lose(listener, null)
	return many


func _steps() -> void:
	game.place_called(FLOOR_21)
	var one := _person("hall_21_south", 500.0)
	for kind: String in ["can", "bottle", "cup"]:
		game.trash.lay(FLOOR_21, 700.0, kind)
		var piece: Litter = game.place_called(FLOOR_21).pieces()[0]
		var quiet := _walks_over(one, 700.0, 6, true)
		check("whoever sneaks does not step on the %s" % kind, quiet == 0 and piece.steps == 0)
		var heard := _walks_over(one, 700.0, 14)
		check("somebody who walks over a %s flattens it (%d steps), and %d noises are heard" % [kind, piece.steps, heard], piece.is_flat() and (heard > 0 or kind == "cup"))
		check("   and is silent from then on", _walks_over(one, piece.position.x, 6) == 0)
		check("   the mark on it is theirs", game.traces.in_place(FLOOR_21).any(func(mark: Dictionary) -> bool: return mark.kind == "litter" and mark.who == one.id_of()))
		check("   and it is kept", game.trash.all[FLOOR_21][0].steps == piece.steps)
		_sweep()
	var glass := BrokenGlass.new()
	glass.position = Vector2(700, 312)
	game.place_called(FLOOR_21).add_child(glass)
	var loud := _walks_over(one, 700.0, 3)
	check("glass cracks below them: %d times on three ways" % loud, loud >= 6)
	mimic.senses.knows.clear()
	mimic.place = FLOOR_21
	mimic.x = 1100.0
	mimic.state = Mimic.State.ROAM
	_walks_over(one, 700.0, 1)
	check("the Mimic hears who it was", mimic.senses.knows.has(one.id_of()))
	var ears := _person("hall_21_south", 1100.0)
	mimic.x = 640.0
	game.trash._was.clear()
	var got := 0
	for i in 20:
		mimic.x += 7.0
		ears.mind.heard.clear()
		game.trash.run(0.2)
		got += ears.mind.heard.size()
	check("and its own feet are heard on glass (%d)" % got, got > 0)
	mimic.state = Mimic.State.AWAY
	_sweep()
	var hallway := game.place_called(Mimic.HALLWAY)
	check("nothing is left of the old wire in there", not hallway.pieces().any(func(node: Node) -> bool: return node is Tripwire))


func _eats() -> void:
	var one := _person("hall_21_south", 500.0, {pack = ["beans", "noodles", "mre", "water", "water", "water"], careful = 0.2})
	alife.band_of(one).want(Band.Wants.REST)
	alife.band_of(one)._think = 9999.0
	for i in 3:
		one.eat()
	one.drink()
	check("three meals: %s" % [one.memory.trash.map(func(piece: Array) -> String: return piece[0])], one.memory.trash.map(func(piece: Array) -> String: return piece[0]).slice(0, 3) == ["can", "cup", "bag"])
	var from: float = game.traces.now()
	var many: int = one.memory.trash.size()
	var fell := []
	while one.memory.trash and game.traces.now() - from < 1.0:
		game.clock.advance(0.5 / 60.0)
		game.trash.run(0.2)
		while fell.size() < many - one.memory.trash.size():
			fell.append((game.traces.now() - from) * 60.0)
	check("they let go of it after %s game minutes" % [fell.map(func(at: float) -> int: return roundi(at))], fell.size() == many and fell.min() >= 5.0 and fell.max() <= 21.0)
	var here: Array = game.trash.all[FLOOR_21]
	check("and it lies there, beside each other", here.size() == many and game.place_called(FLOOR_21).pieces().size() == many)
	var soldier_like := {}
	one.kit.water = 1
	one.pack = ["water"]
	soldier_like = {before = one.memory.trash.size()}
	game.water_works = true
	var life := one.living()
	one.drink()
	check("an empty bottle is kept as long as there is a tap (%s)" % life.taps_run(), one.pack.has("bottle") == life.taps_run() and (one.memory.trash.size() > soldier_like.before) == not life.taps_run())


func _bins() -> void:
	var kitchen := Building.place("checkpoint_20_up")
	game.place_called(kitchen)
	game.trash._bins.clear()
	var bin := game.trash.bin_of(first.living())
	check("the police have a bin: %s" % [bin], bin.size() == 2 and bin[0] == kitchen)
	first.enter(post, 700.0)
	for kind: String in ["can", "bottle"]:
		game.trash.takes(first, kind, true)
	_sees_to_it(first, "bin_trash", func() -> bool: return not first.memory.has("trash"))
	var there: Bin = game.place_called(kitchen).get_children().filter(func(node: Node) -> bool: return node is Bin)[0]
	check("an officer goes there and throws %d pieces in" % there.thrown, there.thrown == 2)
	check("and nothing on the floor", game.trash.count() == 0)


## Somebody with a flat of their own.
func _resident(more := {}) -> Civilian:
	var home := "apt_2101"
	for room: String in Building.ROOMS:
		if Building.is_apartment(room) and game.building.floor_of(Building.place(room)) == 21 and Flats.exists(Building.place(room)):
			home = room
			break
	game.place_called(Building.place(home))
	_sweep()
	var one := _person(home, 500.0, {home = home, careful = 0.8, loud = 0.2}.merged(more, true))
	alife.band_of(one).home = home
	one.needs.levels.merge({food = 1.0, water = 1.0}, true)
	return one


func _does(one: Civilian, deed: String, most := 90.0) -> bool:
	var life := one.living()
	life.stop()
	var next := Deeds.of(deed).plan(life, one)
	if next.is_empty():
		return false
	next.deed = deed
	life._begin(next)
	goes(most, func() -> bool:
		return life.job.get("deed", "") != deed)
	return true


func _tidies() -> void:
	var one := _resident()
	var home := one.place
	for i in 3:
		game.trash.lay(home, 420.0 + 60.0 * i, ["can", "cup", "paper"][i])
	check("a careful resident sees what lies about at home", _does(one, "tidy"))
	check("   and picks it up", game.trash.count() == 0 and game.place_called(home).pieces().is_empty() and one.memory.get("trash", []).size() == 3)
	game.clock.advance(1.0)
	for i in 10:
		game.trash.run(0.2)
	check("   it stays off that floor", game.trash.count() == 0)
	one.enter(FLOOR_21, 600.0)
	for i in 10:
		game.trash.run(0.2)
	check("   and falls out in the hall: %d" % game.trash.all.get(FLOOR_21, []).size(), game.trash.all.get(FLOOR_21, []).size() == 3)
	var sloppy := _resident({careful = 0.1})
	game.trash.lay(sloppy.place, 420.0, "can")
	check("somebody careless does not mind one can", Deeds.of("tidy").plan(sloppy.living(), sloppy).is_empty())


func _blood(place: String, x: float) -> void:
	var scars := game.bullets.scars
	scars.died(place, x, 1.0)
	scars.pool(place, x)
	game.traces.add(place, x + 20.0, "blood", 1.0)
	game.traces.add_strange(place, x + 10.0, "smear", 1.0, 1.0)


func _blood_goes() -> void:
	var scars := game.bullets.scars
	game.place_called(FLOOR_21)
	_blood(FLOOR_21, 600.0)
	var marks := scars.new_gore(FLOOR_21)
	var entry: Array = marks[0].of
	entry[GoreMarks.SPECKS].append([610.0, 300.0, 2, 2, 1])
	entry[GoreMarks.POOLS].append([620.0, 320.0, 10.0, 0.0, 10.0])
	entry[GoreMarks.GUTS].append(PackedVector2Array([Vector2(600, 320), Vector2(610, 322)]))
	entry[GoreMarks.SKULL].append(Vector2(630, 320))
	game.traces.add(FLOOR_21, 900.0, "blood", 1.0)
	game.traces.add(FLOOR_21, 604.0, "print", 1.0)
	var before := scars.blood_at(FLOOR_21).size()
	scars.mop(FLOOR_21, 500.0, 700.0)
	check("of %d marks only the one further off is left: %s" % [before, scars.blood_at(FLOOR_21)], before > 7 and scars.blood_at(FLOOR_21) == [900.0])
	check("a footprint is no blood", game.traces.in_place(FLOOR_21).any(func(mark: Dictionary) -> bool: return mark.kind == "print"))


func _mops() -> void:
	var one := _resident()
	var home := one.place
	_blood(home, 560.0)
	for i in 8: # it frightens them at first
		alife.band_of(one).want(Band.Wants.REST)
		one.living().done_at.erase("mop")
		one.mind.from_save({})
		if game.bullets.scars.blood_at(home).is_empty() or not _does(one, "mop"):
			break
	check("blood at home is mopped up: %s" % [game.bullets.scars.blood_at(home)], game.bullets.scars.blood_at(home).is_empty())
	var door: Array = Building.ROOMS[Building.short(home)]
	mimic.senses.knows.clear()
	mimic.place = Building.place(door[1])
	mimic.x = door[2]
	mimic.state = Mimic.State.ROAM
	one.x = 560.0
	one.living().be_loud(one, DeedsOfCleaning.LOUD_MOP, "cloth")
	check("   the Mimic hears that right outside of the door (%s %.0f, room %s %.0f)" % [Building.short(mimic.place), mimic.x, Building.short(one.place), one.x], mimic.senses.knows.has(one.id_of()))
	mimic.state = Mimic.State.AWAY
	_blood(post, 700.0)
	_runs(true)
	first.enter(post, 500.0)
	for i in 12:
		first.living().done_at.erase("mop")
		first.mind.from_save({}) # fresh blood puts them on alert
		_rests(first)
		if _starts(first, "mop"):
			goes(20.0, func() -> bool: return game.bullets.scars.blood_at(post).is_empty() or first.living().job.get("deed", "") != "mop")
	check("officers without guests do it themselves", game.bullets.scars.blood_at(post).is_empty())


func _assigned() -> void:
	var guest := _taken_in(900.0)
	guest.data.careful = 1.0
	alife.band_of(guest)._think = 9999.0
	var head := runs.head()
	head.enter(post, 700.0)
	_blood(post, 560.0)
	game.trash.lay(post, 1000.0, "can")
	check("an officer leaves it to a guest", Deeds.of("mop").plan(second.living(), second).is_empty())
	for i in 6: # they may say no
		if guest.memory.has("cleans"):
			break
		guest.memory.erase("asked_to_clean")
		head.living().done_at.erase("ask_cleaning")
		_starts(head, "assign_cleaning")
		goes(25.0, func() -> bool: return guest.memory.has("cleans"))
	check("the Lieutenant puts a guest on cleaning duty", guest.memory.has("cleans"))
	check("   and only asks again much later", Deeds.of("assign_cleaning").plan(head.living(), head).is_empty())
	goes(6.0)
	for i in 5:
		if guest.memory.has("cleans"):
			_does(guest, "clean_duty", 120.0)
	check("   who mops and picks up until nothing is left (%d)" % DeedsOfCleaning.dirt(head.living()), DeedsOfCleaning.dirt(head.living()) == 0 and not guest.memory.has("cleans"))
	var next := {place = Building.place("wash_20"), x = 200.0, worth = 1.0}
	check("an officer may clean all rooms of the base alone", (head.living() as Duty)._may_go_out(head, next.place, "mop"))


func _i_ask() -> void:
	var head := runs.head()
	await _meet(head)
	check("there is nothing to say while it is clean", not _can_say(head, CleaningTalk.MY_ASK))
	_blood(post, 560.0)
	check("with blood on the floor I can say so", _can_say(head, CleaningTalk.MY_ASK))
	var said: String = _says(head, CleaningTalk.MY_ASK).says
	check("nobody is there for it: %s" % said, said in CleaningTalk.OURSELVES)
	var guest := _taken_in(900.0)
	said = _says(head, CleaningTalk.MY_ASK).says
	check("a guest gets it: %s" % said, guest.memory.has("cleans") and guest.spoken_name() in said)
	said = _says(head, CleaningTalk.MY_ASK).says
	check("and is on it: %s" % said, said == CleaningTalk.ALREADY % guest.spoken_name())


func _limits() -> void:
	for i in 40:
		game.trash.lay(FLOOR_21, 700.0 + i, "can")
	check("%d pieces in one place at the most" % game.trash.all[FLOOR_21].size(), game.trash.all[FLOOR_21].size() == Trash.MOST_HERE and game.place_called(FLOOR_21).pieces().size() == Trash.MOST_HERE)
	for place: String in game._places.keys() + Building.HALLS.values().reduce(func(all: Array, some: Array) -> Array: return all + some, []).map(func(hall: String) -> String: return Building.place(hall)):
		for i in Trash.MOST_HERE:
			game.trash.lay(place, 300.0 + 30.0 * i, "cup")
	check("%d in the whole building" % game.trash.count(), game.trash.count() <= Trash.MOST)


func _kept() -> void:
	game.trash.lay(FLOOR_21, 700.0, "can", "me")
	var piece: Litter = game.place_called(FLOOR_21).pieces()[0]
	piece.step_on(game, FLOOR_21, 1.0, 2, "somebody")
	var kept: Dictionary = bytes_to_var(var_to_bytes(game.trash.to_save()))
	var level := Level.new()
	var other := Trash.new(game)
	other.from_save(kept)
	other.fit_out(level, FLOOR_21)
	check("a saved game keeps it, flat as it is", level.pieces().size() == 1 and (level.pieces()[0] as Litter).is_flat())
	level.free()


## Some hours of a whole building as it is, with everybody in it. Not among the parts: `-- hours`.
func _hours() -> void:
	var made := 0
	var had := 0
	for i in 6000:
		game.clock.advance(0.1 / 180.0)
		mimic._live(0.1)
		squad._process(0.1)
		alife._process(0.1)
		game.speech._process(0.1)
		if i % 1000 == 999:
			var flat := 0
			for place: String in game.trash.all:
				flat += game.trash.all[place].filter(func(row: Dictionary) -> bool: return row.steps > 0).size()
			made = game.trash.count()
			had = alife.alive().reduce(func(all: int, one: Folk) -> int: return all + one.memory.get("trash", []).size(), 0)
			print("   %.1f h: %d alive, %d pieces lie about, %d stepped on, %d in pockets. %s" % [(i + 1) / 1800.0, alife.alive().size(), made, flat, had, game.trash.all.keys().map(func(place: String) -> String: return Building.short(place))])


## Two weeks of it, most of that at once as when the survivor sleeps. Nor is this: `-- weeks`.
func _weeks() -> void:
	mimic.state = Mimic.State.AWAY
	for i in 14 * 6:
		game.clock.advance(4.0)
		alife.pass_hours(4.0)
		for k in 30:
			game.clock.advance(0.1 / 180.0)
			alife._process(0.1)
		if i % 12 == 11:
			var most := ""
			for place: String in game.trash.all:
				if most == "" or game.trash.all[place].size() > game.trash.all[most].size():
					most = place
			print("   day %d: %d alive, %d pieces in %d places, the most %d in %s" % [game.clock.day, alife.alive().size(), game.trash.count(), game.trash.all.values().filter(func(here: Array) -> bool: return not here.is_empty()).size(), game.trash.all.get(most, []).size(), Building.short(most)])


## What it takes with many people and as much rubbish as there can be, in milliseconds a frame.
func _cost() -> void:
	for i in 30:
		var one := _person("hall_21_south", 300.0 + 30.0 * i, {careful = 0.5})
		one.set_meta("way", 1.0)
	for i in Trash.MOST_HERE:
		game.trash.lay(FLOOR_21, 300.0 + 60.0 * i, "can")
	var folk := alife.alive()
	var took := 0
	var most := 0
	for i in 1200:
		for one: Folk in folk:
			one.x = 300.0 + fposmod(one.x - 300.0 + 1.3, 900.0)
		var began := Time.get_ticks_usec()
		game.trash.run(1.0 / 60.0)
		var gone := Time.get_ticks_usec() - began
		took += gone
		most = maxi(most, gone)
	print("   %d people in one hall full of cans: %.3f ms a frame, %.2f ms at the most" % [folk.size(), took / 1200.0 / 1000.0, most / 1000.0])
	check("hardly anything", took / 1200.0 < 300.0)


func _film() -> void:
	alife.are_still = true
	game.survivor.modulate.a = 0.0
	game.resume(post, 480.0)
	for node: Node in game.level.get_children():
		if node is PixelLight and node.name.begins_with("Lamp"):
			node.switched_on = true
	game.level.set_power(true)
	for one: Officer in [first, second, third]:
		one.enter(Building.place("ready_20"), 300.0)
	_blood(post, 520.0)
	for i in 5:
		game.trash.lay(post, 330.0 + 30.0 * i, ["can", "cup", "bottle", "bag", "box"][i])
	var guest := _taken_in(400.0)
	alife.band_of(guest)._think = 9999.0
	DeedsOfCleaning.puts_on_duty(game, guest)
	game.speech.set_process(false)
	await wait(1.0)
	await _picture(folder + "before.png")
	var life := guest.living()
	var next := Deeds.of("clean_duty").plan(life, guest)
	next.deed = "clean_duty"
	next.spots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.piece == null and b.piece != null)
	life.job = next
	var shot := 0
	for i in 1500: # only the hands, so that nothing comes between
		if Deeds.of("clean_duty").work(life, guest, next, 1.0 / 30.0):
			break
		guest._for += 1.0 / 30.0
		guest.show_himself(1.0 / 30.0)
		RenderingServer.render_loop_enabled = i % 4 == 0
		await get_tree().process_frame
		if i % 4 == 0:
			await _picture(folder + "film_%03d.png" % shot)
			shot += 1
	RenderingServer.render_loop_enabled = true
	await wait(0.3)
	await _picture(folder + "after.png")
