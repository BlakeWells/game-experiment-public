extends "res://dev/police.gd"
## Development only: nobody makes anything of tracks that they watched somebody leave, or of those of a friend, while the
## Mimic and strangers still do. After `--`: a part to run only that. "count" is how often officers looked at each
## other's tracks in two hours of a day.

const MINE := ["watched", "friends", "blood", "robbed", "army", "names", "work", "workers", "camp", "furniture", "count"]


func _ready() -> void:
	SaveGame.file = "user://friends_test_%d.save" % OS.get_process_id()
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
	for node: Node in [squad, game.flight, game.factions, mimic, alife, game.converts]:
		node.set_process(false)
	post = Building.place(Police.post())
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	for part: String in MINE:
		if what == "" or what == part:
			seed(5)
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## Leaves one mark in the hall of the checkpoint and has one of them look at it.
func _finds(one: Officer, kind: String, who: String, hours := 0.1) -> void:
	game.traces.marks.clear()
	game.traces.add(one.place, one.x + 60.0, kind, 1.0, 1.0, who)
	game.traces.marks[one.place][0].at -= hours
	_looks(one)


func _looks(one: Officer) -> void:
	alife._signs.clear()
	one.mind.found.clear()
	one._said.clear()
	one.says = ""
	one.facing = 1.0
	one.mind.latest = {}
	one.mind._find_things()


func _knows_of(one: Officer, who: String) -> bool:
	return one.mind.senses.last_known(who).get("how", "") == "found"


func _in_hall() -> void:
	_set_up()
	for one: Officer in [first, second, third]:
		_rests(one)
		one.enter(_hall(), 500.0)
		one.mind.senses.forget()
		one.mind.tracks.watched.clear()
	third.place = post
	game.traces.marks.clear()


## Somebody walks past them. A resident they have never met.
func _watched() -> void:
	_in_hall()
	var guest := _person(Building.short(_hall()), 520.0)
	var id := guest.id_of()
	_finds(first, "print", id)
	check("tracks of a stranger that nobody watched are news (%s)" % first.says, first.says != "" and _knows_of(first, Alife.SOMEBODY))
	first.mind.senses.forget()
	first.facing = 1.0
	for i in 20:
		game.clock.advance(0.1 / 180.0)
		first.mind.senses.look(id, first.place, guest.x, 1.0, 1.0, 9.0, 0.1)
		first.mind.tracks.watch()
	_finds(first, "print", id, 0.0)
	check("those they watched are not (%s)" % first.says, first.says == "" and not _knows_of(first, Alife.SOMEBODY))
	first.mind.senses.forget()
	_finds(first, "print", id, 0.2)
	check("older ones of the same person still are", _knows_of(first, Alife.SOMEBODY))
	second.mind.senses.forget()
	_finds(second, "print", id, 0.0)
	check("and whoever did not watch still finds them", _knows_of(second, Alife.SOMEBODY))
	var kept: Dictionary = str_to_var(var_to_str(first.mind.to_save()))
	first.mind.tracks.watched.clear()
	first.mind.from_save(kept)
	check("a save keeps it", first.mind.tracks.has_watched(id, _hall(), game.traces.now()))
	first.mind.opinions.remember("killed", id)
	first.mind.senses.forget()
	_finds(first, "print", id, 0.0)
	check("an enemy is followed, watched or not", alife.is_hostile(first, guest) and first.mind.found.size() > 0 and _knows_of(first, id))


func _friends() -> void:
	_in_hall()
	for kind: String in ["print", "run", "bloody", "dirt"]:
		_finds(first, kind, third.id_of())
		check_quiet(first.says == "" and not _knows_of(first, third.id_of()) and not _knows_of(first, Alife.SOMEBODY) and first.mind.latest.is_empty(), "a colleague's %s is nothing" % kind)
	check("the marks stay on the floor for everybody else", game.traces.in_place(_hall()).size() == 1)
	check("and the Mimic can still follow them", not game.traces.near(_hall(), 540.0, 200.0, 0, third.id_of()).is_empty())
	var guest := _person(Building.short(_hall()), 520.0)
	guest.mind.opinions.remember("fed", "player")
	guest.data.curious = 0.9
	guest.x = 500.0
	for liked: bool in [true, false]:
		if not liked:
			guest.mind.opinions.all.clear()
		game.traces.marks.clear()
		game.traces.add(_hall(), 535.0, "print")
		alife._signs.clear()
		guest.mind.found.clear()
		guest.facing = 1.0
		guest.mind._find_things()
		check("a curious resident %s my tracks (%s)" % ["leaves alone" if liked else "looks at", guest.says], (guest.mind.senses.last_known("player").is_empty() and guest.mind.senses.last_known(Alife.SOMEBODY).is_empty()) == liked)


func check_quiet(ok: bool, what: String) -> void:
	if not ok:
		check(what, false)


## A friend who bleeds is looked for once, not over and over.
func _blood() -> void:
	_in_hall()
	var id := third.id_of()
	_finds(first, "blood", id)
	check("fresh blood of a colleague counts (%s)" % first.says, "Kowalski" in first.says and _knows_of(first, id) and alife.band_of(first)._wonders(first.mind.senses.last_known(id)))
	first.mind.senses.forget()
	game.clock.advance(0.5)
	_finds(first, "blood", id)
	check("but not again half an hour later", first.says == "" and not _knows_of(first, id))
	game.clock.advance(1.0)
	first.mind.senses.be_told(id, _hall(), 700.0)
	first.mind.senses.knows[id].how = "saw"
	_finds(first, "blood", id)
	check("and not once they have seen her since", first.says == "" and not _knows_of(first, id))


## A friend who steals still gives themselves away at home.
func _robbed() -> void:
	_in_hall()
	var one := _person("apt_2404", 300.0, {home = "apt_2404"})
	one.enter(one.living().home_path(), 300.0)
	one.mind.opinions.remember("fed", "player")
	game.traces.marks.clear()
	game.traces.add(one.place, 340.0, "print")
	alife._signs.clear()
	one.facing = 1.0
	one.mind.found.clear()
	one.mind._find_things()
	check("a friend's tracks at home: not a word", one.says == "" and one.mind.tracks.hello() == "")
	check("but they remember them if something is missing", one.mind.tracks.who_was_in(one.place, game.traces.now() - 1.0) == "player")


## The soldiers have met me, and watch me walk about. They do not know yet who I am.
func _army() -> void:
	_in_hall()
	var man: Soldier = squad.men[0]
	var place := Building.place("hall_24_south")
	man.enter(place, 400.0)
	squad.cleared = {}
	squad.outlaw = ""
	man.memory.met = true
	man.mind.tracks.watched.clear()
	game.traces.marks.clear()
	game.traces.add(place, 460.0, "print")
	var reads := func() -> bool: return squad.leads.signs_in(place).any(func(clue: Dictionary) -> bool: return clue.who == "person")
	check("soldiers follow my tracks", reads.call())
	man.mind.tracks.watched.append({who = "player", place = place, from = game.traces.now() - 0.01, to = game.traces.now()})
	check("not those they watched me leave", not reads.call())
	squad.outlaw = "test"
	check("unless they hunt me", reads.call())
	squad.outlaw = ""


func _names() -> void:
	_in_hall()
	check("ranks are never a name (%s, %s, %s)" % [first.spoken_name(), second.spoken_name(), alife.social.name_of(third.id_of())], first.spoken_name() == "Trooper Delgado" and second.spoken_name() == "Trooper Boyd" and alife.social.name_of(third.id_of()) == "Lt. Kowalski")
	check("others go by their first name", _person(Building.short(_hall()), 900.0).spoken_name() == "Dana")
	var guest := _person(Building.short(_hall()), 520.0)
	guest.data.curious = 0.9
	guest.mind.opinions.remember("chat", second.id_of())
	guest.x = 500.0
	game.traces.marks.clear()
	game.traces.add(_hall(), 535.0, "print", 1.0, 1.0, second.id_of())
	alife._signs.clear()
	guest.facing = 1.0
	guest.mind.found.clear()
	guest.mind._find_things()
	check("whoever knows him says so (%s)" % guest.says, "Trooper Boyd" in guest.says)
	check("officers wear boots", guest.mind.tracks._shoes(second.id_of()) == "Boots")


## Whether that noise is something they would go and look at.
func _wonders_at(one: Officer, by: Object, x: float, place := "", what := "bang", loud := 0.8) -> bool:
	one.mind.senses.knows.erase(Alife.SOMEBODY)
	alife.band_of(one)._looked.erase(Alife.SOMEBODY)
	alife.noise(place if place else _hall(), x, loud, by, false, what)
	return one.mind.senses.last_known(Alife.SOMEBODY).get("how", "") == "heard" and not alife.band_of(one)._something_new().is_empty()


func _sees(one: Officer, id: String, x: float, seconds := 0.0) -> void:
	one.mind.senses.be_told(id, _hall(), x)
	one.mind.senses.knows[id].how = "saw"
	one.mind.senses.knows[id].at -= seconds / 180.0


func _later(seconds: float) -> void:
	game.clock.advance(seconds / 180.0)


## I take furniture apart, and they look the other way.
func _work() -> void:
	_in_hall()
	var me := game.survivor
	for one: Officer in [first, second, third]:
		one.mind.work.all.clear()
	check("a noise that nobody can place is looked at", _wonders_at(first, me, 700.0))
	_sees(first, "player", 700.0, 3.0)
	check("not when they have just seen me there", not _wonders_at(first, me, 700.0))
	for i in 5:
		_later(20.0)
		check_quiet(not _wonders_at(first, me, 720.0), "blow %d of the same work is nothing" % i)
	check("nor as long as it goes on", first.mind.work.all.has("player"))
	check("a noise from further off is", _wonders_at(first, me, 1200.0))
	check("a scream is, from the same spot", _wonders_at(first, me, 700.0, "", "yells"))
	check("somebody else's at that spot does not count as mine", _wonders_at(first, _person(Building.short(_hall()), 1000.0), 1000.0))
	check("whoever did not see me wonders", _wonders_at(second, me, 700.0))
	first.mind.senses.knows.erase(Alife.SOMEBODY)
	first.mind._tell(second.mind)
	check("until somebody tells them", second.mind.work.all.has("player") and alife.band_of(second)._something_new().is_empty() and not _wonders_at(second, me, 700.0))
	game.clock.advance(2.0)
	first.mind.work.went_on("player", _hall(), 700.0, 2.0)
	check("two hours of it at once are still the same work", not _wonders_at(first, me, 700.0))
	_later(60.0)
	check("after a long pause it is a noise like any other", _wonders_at(first, me, 700.0))
	first.mind.opinions.remember("shot", "player")
	_sees(first, "player", 700.0, 3.0)
	check("an enemy at work is never nothing", _wonders_at(first, me, 700.0))
	mimic.place = _hall()
	mimic.x = 700.0
	mimic.state = Mimic.State.ROAM
	first.mind.opinions.all.clear()
	alife.noise(_hall(), 700.0, 0.8, mimic)
	check("nor is the Mimic", not first.mind.work.all.has(Mind.IT))
	mimic.state = Mimic.State.AWAY


## They hammer next to each other.
func _workers() -> void:
	_in_hall()
	var id := third.id_of()
	third.start(Soldier.Does.WORKS)
	third.pose = "low"
	first.mind.work.all.clear()
	check("a noise of a colleague nobody saw", _wonders_at(first, third, 760.0))
	_sees(first, id, 760.0, 3.0)
	check("is only work once they saw her at it", not _wonders_at(first, third, 760.0))
	third.start(Soldier.Does.FLINCHES)
	check("but not when something hits her", _wonders_at(first, third, 760.0))


## The soldiers in their camp.
func _camp() -> void:
	_in_hall()
	var man: Soldier = squad.men[0]
	var place := game.level.scene_file_path
	squad._go(Squad.Task.CHECKPOINT)
	for one in squad.men:
		one.enter(place, 400.0)
		one.start(Soldier.Does.GUARDS)
		one.memory.met = false
		one.mind.work.all.clear()
		one.mind.senses.forget()
	squad.cleared = {}
	squad.outlaw = ""
	var asks := func() -> bool:
		squad._hears_at = 0.0
		squad.leads.drop()
		for one in squad.men:
			one.mind.senses.knows.erase("player")
		squad.senses.hear_survivor(place, 520.0, 0.8)
		return squad.men.any(func(one: Soldier) -> bool: return one.mind.senses.last_known("player").get("how", "") == "heard")
	check("soldiers look for whoever makes a noise", asks.call())
	man.memory.met = true
	man.mind.work.all.player = {place = place, x = 520.0, at = game.traces.now()}
	check("not when they have talked to me and know what I do there", not asks.call())
	squad.outlaw = "test"
	check("unless they hunt me", asks.call())
	squad.outlaw = ""


## The real thing: I take the furniture on the stairs apart, two hours at a time, and they stand there and look elsewhere.
func _furniture() -> void:
	_set_up(4, true)
	var stairs := Building.place("stairs_20")
	var at: float = Building.POST_AT["stairs_20"]
	var away := signf(game.building.width(stairs) / 2.0 - at)
	await _i_am("stairs_20", at + away * 60.0)
	await wait(0.3)
	game.needs.levels.rest = 1.0
	var heap: StairHeap = game.level.get_children().filter(func(node: Node) -> bool: return node is StairHeap)[0]
	for knows: bool in [false, true]:
		for one: Officer in [first, second, third]:
			_rests(one)
			one.enter(stairs, at + away * 500.0)
			one.facing = away
			one.mind.senses.forget()
			one.mind.work.all.clear()
			alife.band_of(one)._looked.clear()
			if knows:
				one.mind.senses.be_told("player", stairs, game.survivor.world_x)
				one.mind.senses.knows.player.how = "saw"
		var looks := {} # asked at every blow, as they would decide then
		var asks := func(_at: Vector2, _loud: float) -> void:
			for one: Officer in [first, third]:
				if not alife.band_of(one)._something_new().is_empty():
					looks[one.surname()] = true
		game.noise.connect(asks)
		for round in 2:
			await heap._work(game)
		game.noise.disconnect(asks)
		check("furniture, %s: %s would go and look" % ["they saw me begin" if knows else "nobody saw me", looks.keys()], looks.is_empty() == knows)
	check("and it was worked on", game.building.post_work > 0.0)


## Two hours of an ordinary day of theirs.
func _count() -> void:
	_set_up(1, true)
	_engine(false)
	game.clock.hour = 7.0
	var words := []
	var looks := []
	var last := {}
	var was := {}
	goes(360.0, func() -> bool:
		for one: Officer in [first, second, third]:
			if one.says != last.get(one, ""):
				last[one] = one.says
				if OS.has_environment("TRACE") and one.says:
					print("%.2f %s: %s" % [game.clock.hour, one.surname(), one.says])
					if "This is fresh" in one.says:
						print("  ", one.mind.latest, alife.band_of(one).goal, one.mind.news())
				if one.says and ("shoes" in one.says or "came through here" in one.says or "was just here" in one.says):
					words.append(one.surname() + ": " + one.says)
		for band in alife.bands:
			var now := band.goal if band.wants == Band.Wants.LOOK else []
			if now and now != was.get(band, []):
				for id: String in band.leader().mind.senses.knows:
					var it: Dictionary = band.leader().mind.senses.knows[id]
					if it.how == "found" and it.place == now[0] and it.x == now[1]:
						looks.append("%s after %s" % [band.leader().surname(), id])
			was[band] = now
		return false)
	print("      words about tracks: ", words)
	print("      went to look at tracks: ", looks)
	check("officers leave each other's tracks alone (%d words, %d looks)" % [words.size(), looks.size()], words.is_empty() and looks.is_empty())
