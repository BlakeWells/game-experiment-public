extends "res://dev/social.gd"
## Development only: what people of one side do for each other, see Teamwork: magazines from hand to hand, calls in a fight,
## what they say afterwards, and the tag of somebody who died. After `--`: a part to run only that, or a folder for pictures.

const TEAM_PARTS := ["fight", "peace", "calls", "real", "after", "alone", "tag", "officers", "duty", "next_door", "ran", "navy", "whole", "ammo", "civilians", "saved"]
var teams: Teamwork


func _ready() -> void:
	SaveGame.file = "user://teams_test.save"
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
	teams = alife.teams
	if not game.factions.all.has("police"):
		game.factions.all.police = Faction.new("police", {name = "Police", feels = {"mimics": -1.0, "survivors": 0.6, "military": 0.6}})
	await wait(0.4)
	game.clock.running = false
	for one: Node in [squad, game.flight, game.factions, mimic, alife]:
		one.set_process(false)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	for part: String in TEAM_PARTS:
		if what == "" or what == part:
			await _ready_for_next()
			game.alife.greetings._me_next = INF # nobody stops me in here, see dev/company for that
			await call("_" + part)
	if what and not what in TEAM_PARTS:
		await _ready_for_next()
		await _shots(what)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _ready_for_next() -> void:
	await _fresh()
	for side: Faction in game.factions.all.values(): # the people of the part before are gone
		side.members.assign(side.members.filter(func(one: Variant) -> bool: return is_instance_valid(one)))
	teams.from_save({})
	teams._dice.seed = 5
	game.needs.levels.health = 1.0 # a wound would be the first thing they speak of
	teams._said_at.clear()
	teams._spoke_at.clear()
	teams._shared_at.clear()
	game.speech._exchanges.clear()
	game.speech.history.clear()
	squad.men.assign(squad._all)
	squad.fallen.clear()
	squad.cleared = {name = "Daniel Marsh", room = "2506", day = game.clock.day}
	squad._go(Squad.Task.CAMP)
	mimic.settle()
	mimic.place = Building.place("hall_26_north")
	for i in 2:
		var man: Soldier = squad.men[i]
		man.does = Soldier.Does.ABOARD
		man.enter(Building.place(HALL), 760.0 + i * 70.0)
		man.does = Soldier.Does.STANDS
		man.facing = -1.0
		man.resupply()
		man.needs.levels.health = 1.0
		man.memory = {trust = 0.0, met = true, said = 0}
		man.mind.opinions.all.clear()
		man.mind.senses._of("player").has_it = true
	squad.pilot.does = Soldier.Does.ABOARD
	for item: Item in game.inventory.carried():
		if item.id == Teamwork.TAG or item.id.ends_with("magazine"):
			game.inventory.remove(item)


## Only what this is about, and the words.
func watch(seconds: float) -> void:
	var gone := 0.0
	while gone < seconds:
		alife.social.run(STEP)
		teams.run(STEP)
		for man in squad.everybody():
			man._for += STEP
		game.speech._go_on(STEP)
		game.clock.advance(STEP / 180.0)
		gone += STEP


func heard() -> Array:
	return game.speech.history.map(func(one: Object) -> String: return one.name.get_slice(" ", one.name.get_slice_count(" ") - 1) + ": " + one.words)


func says(words: String) -> bool:
	return heard().any(func(line: String) -> bool: return words in line)


func show_heard() -> void:
	print("      ", "\n      ".join(heard()))


func _fight() -> void:
	var a: Soldier = squad.men[0]
	var b: Soldier = squad.men[1]
	squad.task = Squad.Task.CONTACT
	a.kit.magazines = 0
	a.kit.rounds = 9
	b.kit.magazines = 3
	watch(2.0)
	show_heard()
	check("in a fight whoever has none left gets a magazine", a.kit.magazines == 1 and b.kit.magazines == 2)
	check("they ask, and the other one answers", heard().size() == 2)
	a.kit.magazines = 0
	b.kit.magazines = 1
	watch(4.0)
	check("nobody gives away the last one", b.kit.magazines == 1)
	b.kit.magazines = 4
	b.x = a.x + 400.0
	watch(4.0)
	check("nor throws it down the whole hall", b.kit.magazines == 4)
	b.enter(Building.place("hall_24_west"), a.x)
	watch(4.0)
	check("nor through walls", b.kit.magazines == 4)


func _peace() -> void:
	var a: Soldier = squad.men[0]
	var b: Soldier = squad.men[1]
	watch(3.0)
	check("with full bags nobody asks for anything", heard().is_empty())
	a.kit.magazines = 1
	a.kit.rations = 0
	a.kit.flashbangs = 0
	b.kit.magazines = 5
	b.kit.flashbangs = 2
	b.kit.rations = 3
	watch(95.0)
	show_heard()
	check("they even out magazines (%d and %d)" % [a.kit.magazines, b.kit.magazines], absi(a.kit.magazines - b.kit.magazines) <= 1 and a.kit.magazines + b.kit.magazines == 6)
	check("a flashbang and a meal", a.kit.flashbangs == 1 and b.kit.flashbangs == 1 and a.kit.rations == 1 and b.kit.rations == 2)
	check("and that is remembered", a.mind.opinions.of("conner") > 10.0)
	var pilot := squad.pilot
	pilot.enter(a.place, a.x + 60.0)
	pilot.does = Soldier.Does.STANDS
	a.kit.magazines = 0
	b.enter(Building.place("hall_24_west"), a.x)
	watch(40.0)
	check("her magazines do not fit his gun", a.kit.magazines == 0)


func _calls() -> void:
	var a: Soldier = squad.men[0]
	var b: Soldier = squad.men[1]
	squad.task = Squad.Task.CONTACT
	a.mind.senses._of(Mind.IT).has_it = true
	b.mind.senses._of(Mind.IT).has_it = true
	watch(0.5)
	a.does = Soldier.Does.RELOADS
	watch(1.7)
	check("reloading is called, and covered", heard().size() == 2)
	a.kit.magazines = 0
	a.kit.rounds = 30
	watch(2.0)
	a.does = Soldier.Does.THROWS
	watch(2.0)
	mimic.place = a.place
	mimic._stunned = true
	mimic.state = Mimic.State.HURT
	watch(3.0)
	show_heard()
	check("so is a flashbang, and that it is stunned", heard().size() >= 4)
	var before := heard().size()
	mimic._stunned = false
	watch(0.5)
	a.mind.senses._of(Mind.IT).has_it = false
	b.mind.senses._of(Mind.IT).has_it = false
	mimic.state = Mimic.State.CHARGE
	watch(3.0)
	check("nobody calls what they do not see", heard().size() == before)
	mimic.settle()


## A real fight, from the first shot to the last word.
func _real() -> void:
	game.building.chained = false
	game.clock.day = 8
	game.clock.hour = 12.0
	squad._last = -1.0
	squad._go(Squad.Task.AWAY)
	squad._back_at = 0.0
	game.flight.broken = false
	game.flight.stay(Flight.STAYS)
	game.flight._go(Flight.State.LANDED)
	for i in 400:
		game.clock.advance(STEP / 180.0)
		game.flight._process(STEP)
		squad._process(STEP)
	squad._go(Squad.Task.SEARCH)
	for i in 2:
		squad.men[i].enter(Building.place(HALL), 760.0 + i * 60.0)
	game.speech.history.clear()
	mimic.settle()
	mimic.place = Building.place(HALL)
	mimic.x = 250.0
	mimic.state = Mimic.State.ROAM
	mimic.hear(mimic.place, 780.0, 1.0)
	game.survivor.position.x = 1000.0
	game.survivor.world_x = 1000.0
	var gone := 0.0
	var fought := false
	while gone < 150.0:
		game.clock.advance(STEP / 180.0)
		mimic._live(STEP)
		game.bullets.update(STEP)
		game.flight._process(STEP)
		squad._process(STEP)
		alife._process(STEP)
		game.speech._go_on(STEP)
		fought = fought or squad.task == Squad.Task.CONTACT
		gone += STEP
		if fought and gone > 60.0 and squad.task != Squad.Task.CONTACT and teams._talks.is_empty() and teams.meets.is_empty() and game.speech._exchanges.is_empty():
			break
	show_heard()
	print("      ", squad.men.size(), " alive, ", Squad.Task.keys()[squad.task], ", tags ", teams.tags.keys(), ", ", squad.men.map(func(man: Soldier) -> Variant: return man.memory.get("fight")))
	check("a real fight is called out", fought and heard().size() > 5)


func _survive(more := {}) -> void:
	var it := {seconds = 9.0, held = false, health = 1.0, fired = 100}
	var meet: Dictionary = {people = {"james": it.duplicate(), "conner": it.duplicate()}, since = teams._now - 20.0, last = teams._now - 40.0, me = false, lost = [], drove_off = true, place = squad.men[0].place}.merged(more, true)
	teams.meets[Mind.IT] = meet


func _after() -> void:
	var a: Soldier = squad.men[0]
	var b: Soldier = squad.men[1]
	a.kit.magazines = 2
	a.kit.flashbangs = 1
	b.kit.magazines = 3
	_survive()
	watch(25.0)
	show_heard()
	check("afterwards they count, with the real numbers", says("Two mags, one flash") and says("Three mags, two flash"))
	check("and talk about it", heard().size() == 5)
	check("it brings them closer", a.mind.opinions.of("conner") > 10.0 and b.mind.opinions.of("james") > 10.0)
	check("I was not there", a.mind.opinions.of("player") == 0.0)
	game.speech.history.clear()
	_survive({me = true, people = {"james": {seconds = 9.0, held = true, health = 1.0, fired = 0}, "conner": {seconds = 9.0, held = false, health = 1.0, fired = 0}}})
	watch(40.0)
	show_heard()
	check("the other one speaks of what happened to him, and one of them to me", heard().size() == 6)
	check("having stood there with them counts for me", a.mind.opinions.of("player") > 10.0)
	var tree := a.talk()
	print("      greets with ", tree.start)
	var talk := Dialogue.new(tree, a)
	var first := talk.step(-1)
	print("      ", first.says, "  ", first.answers)
	check("and he says so when I talk to him", tree.start == "together" and TeamworkTalk.FRESH_ANSWERS.fought in first.answers)
	print("      ", talk.step(first.answers.find(TeamworkTalk.FRESH_ANSWERS.fought)).says)
	check("the next time he does not", a.talk().start != "together")
	check("the tree of everybody else stays as it is", not SoldierTalk.JAMES.nodes.has("together") and SoldierTalk.JAMES.nodes.again.answers == SoldierTalk.FOR_JAMES)


func _alone() -> void:
	squad.men[0].enter(Building.place("hall_26_north"), 800.0)
	squad.men[0].does = Soldier.Does.STANDS
	_survive({people = {"conner": {seconds = 9.0, held = false, health = 1.0, fired = 0}}})
	watch(3.0)
	check("whoever was alone reports it by radio", squad.radio.is_on())
	for i in 400:
		squad._says_wait = 0.0
		squad._wary = 0.0
		squad.radio.update(STEP)
		watch(STEP)
	show_heard()
	check("and is asked how he is", heard().size() >= 2)
	squad.radio._talk.clear()
	_survive({people = {"conner": {seconds = 9.0, held = false, health = 1.0, fired = 0}}})
	squad.men.erase(squad.called("james"))
	watch(3.0)
	check("nobody reports to somebody who is dead", not squad.radio.is_on())


func _tag() -> void:
	var a: Soldier = squad.men[0]
	var b: Soldier = squad.men[1]
	b.kit.magazines = 4
	_falls(b)
	teams.run(1.0)
	squad.task = Squad.Task.FALL_BACK
	a.enter(Building.place("hall_26_north"), 700.0)
	teams.run(1.0)
	squad.task = Squad.Task.CAMP
	squad._wary = 0.0
	a.enter(Building.place(HALL), 760.0) # he is back, and has not seen him yet
	a.mind.found.clear()
	check("he had to run", role(a, "conner") == "asks")
	game.speech.history.clear()
	var body: Corpse = game.carrion.called("fallen:conner").body
	var tag: Array = body.items.filter(func(item: Item) -> bool: return item != null and item.id == "dog_tag")
	check("his tag is on the body: %s" % (tag[0].title() if tag else "no"), tag.size() == 1 and tag[0].title() == "Dog tag of PFC Conner Wells")
	check("and the rest of it too", body.items.any(func(item: Item) -> bool: return item != null and item.id == "mp5"))
	game.survivor.position.x = 700.0
	game.survivor.world_x = 700.0
	await wait(0.3)
	watch(4.0)
	show_heard()
	check("the other one calls me over", a.memory.has("called_me") and heard().size() == 1)
	var talk := Dialogue.new(a.talk(), a)
	var first := talk.step(-1)
	print("      ", first)
	check("he asks for the tag and says where", "Wells" in first.says and "24" in first.says and first.answers.size() == 3 and Names.ASKS in first.answers)
	var next := talk.step(0)
	print("      ", next)
	check("I say yes, and the phone has it", teams.tags.conner.accepted and game.inventory.find("phone").notes[0][0] == "Wells's dog tag")
	print("      ", game.inventory.find("phone").notes[0])
	check("he does not ask twice", str(a.talk().start) != "tag_ask")
	check("without it there is nothing to give", not a.has_tag_for_me())
	game.carrion.put(game.carrion.called("fallen:conner"), Building.place("hall_24_west"), 500.0)
	check("wherever the body is dragged, the tag goes with it", tag[0] in body.items)
	var kept := SaveGame.items_from(JSON.parse_string(JSON.stringify(SaveGame.items_of([tag[0]]))), 1)
	check("a saved game keeps whose it is", kept[0].title() == tag[0].title())
	check("it fits into a pocket", game.inventory.take(body.items, body.items.find(tag[0])))
	talk = Dialogue.new(a.talk(), a)
	first = talk.step(-1)
	print("      ", first)
	var before := opinion(a)
	var give: int = first.answers.find("I have Wells's dog tag.")
	check("now I can give it back", give >= 0)
	next = talk.step(give)
	print("      ", next)
	check("he thanks me, and it is worth something (%d, group %d)" % [opinion(a) - before, alife.social.name_with("military")], opinion(a) - before > 30.0 and alife.social.name_with("military") >= 12.0)
	check("it is gone from my pocket and the phone, and nobody asks again", not game.inventory.has("dog_tag") and teams.missing(a) == "" and not "I have Wells's dog tag." in next.answers)
	check("he lays something down for me", Stash.heap_at(game.level, lerpf(a.x, game.survivor.world_x, 0.6)).items.any(func(item: Item) -> bool: return item != null and item.id == "mre"))


func _officers() -> void:
	for man in squad.men:
		away(man)
	var a := put("Frank Delgado", "police", HALL, 720.0, {gun = "p12", rounds = 12, brave = 1.0})
	var b := put("Nina Kowalski", "police", HALL, 800.0, {gun = "p12", rounds = 12, brave = 1.0, woman = true})
	for one: Folk in [a, b]:
		one.mind.senses._of("player").has_it = true
		one.memory.met = true
	a.kit.magazines = 0
	b.kit.magazines = 4
	a.kit.flashbangs = 0
	b.kit.flashbangs = 2
	watch(60.0)
	show_heard()
	check("officers share as well", a.kit.magazines == 2 and b.kit.magazines == 2 and a.kit.flashbangs == 1)
	alife.lose(b, mimic)
	var body: Corpse = game.carrion.called("folk:" + b.data.id).body
	var tag: Array = body.items.filter(func(item: Item) -> bool: return item != null and item.id == "dog_tag")
	check("theirs is a dog tag as well: %s" % (tag[0].title() if tag else "no"), tag.size() == 1)
	var talk := Dialogue.new(teams.talk_of(a, FolkTalk.FACE), a)
	print("      ", talk.step(-1).says)
	game.inventory.take(body.items, body.items.find(tag[0]))
	check("a soldier would not take it", teams.carried("military") == null and teams.carried("police") != null)
	check("%s" % a.give_tag(), opinion(a) > 30.0)
	check("it is worth it to the other one", teams.tags[b.id_of()].done)


func officer(called: String, place: String, x: float) -> Officer:
	var one := put(called, "police", place, x, {does = "guards", home = "apt_2404", pack = [], gun = "p12", rounds = 12, brave = 0.9, careful = 0.3, loud = 0.4, temper = 0.1, sleeps = [2.0, 3.0]}) as Officer
	one.memory.met = true
	return one


func role(one: Soldier, dead: String) -> String:
	return teams.tags[dead].who.get(one.id_of(), "")


## What somebody says when I talk to them, or they to me because of `why`.
func opens(one: Soldier) -> Dictionary:
	var why := Openers.choose(game, one)
	alife.greetings.going = [{one = one, whom = "player", reason = why, step = Greetings.Step.COMES}] if why else []
	var first := Dialogue.new(Openers.begins(game, one, teams.talk_of(one, FolkTalk.FACE)), one).step(-1)
	alife.greetings.going = []
	print("      %s, because of \"%s\": %s" % [one.called, why.get("what", ""), first.says])
	return first.merged({why = why.get("what", "")})


## Three officers and a death in the hall: one beside it, one who ran, one somewhere else.
func _duty() -> void:
	for man in squad.men:
		away(man)
	var dead := officer("Officer Marcus Boyd", HALL, 900.0)
	var near := officer("Sgt. Frank Delgado", HALL, 760.0)
	_unhurt()
	var far := officer("Lt. Ray Kowalski", "hall_22_north", 700.0)
	for one: Officer in [near, far]:
		one.mind.opinions.remember("comrade", dead.id_of(), "me")
	var id := dead.id_of()
	alife.lose(dead, null)
	teams.run(1.0)
	check("who was in the same hall means to get the tag, and the one two floors below does nothing", role(near, id) == "goes" and role(far, id) == "")
	check("as long as he does he asks for nothing and says nothing", not Openers.choose(game, near).get("what", "") in ["death", "tag"] and not thought_aloud(near))
	var job := Deeds.of("take_tag").plan(near.living(), near)
	check("it is the next thing that he does", job.get("worth", 0.0) > 2.0 and near.living().deeds().has("take_tag") and near.living().can_go(near, job, Deeds.of("take_tag")))
	live(60.0, func() -> bool: return teams.tags[id].done)
	show_heard()
	var body: Corpse = game.carrion.called("folk:" + id).body
	check("he has taken it", teams.tags[id].get("taken_by", "") == near.id_of() and body.items.all(func(item: Item) -> bool: return item == null or item.id != "dog_tag"))
	alife.greetings.told.clear()
	var first := opens(near)
	check("he tells me of it, with the tag in his pocket", first.why == "death" and "Boyd" in first.says and "dog tag" in first.says and not teams.tags[id].asked)
	alife.greetings.told.clear()
	first = opens(near)
	check("once", first.why != "death" and not "Boyd" in first.says and not thought_aloud(near))
	game.clock.advance(5.0)
	check("and not as older news either", opens(near).why != "death")
	check("the one below does not know it", not teams.duty.knows(far, id) and Openers.choose(game, far).get("what", "") != "death")
	far.mind.trauma.loses(id, "told", near.place)
	first = opens(far)
	check("once he was told he only tells me", first.why == "death" and "wasn't there" in first.says and not first.answers.has(TeamworkTalk.FRESH_ANSWERS.tag_yes))
	alife.lose(near, null)
	check("who dies with it has both on him", game.carrion.called("folk:" + near.id_of()).body.items.filter(func(item: Item) -> bool: return item != null and item.id == "dog_tag").size() == 2)


## Nothing else about me that they would speak of first.
func _unhurt() -> void:
	game.needs.levels.health = 1.0
	game.body.injuries.clear()
	alife.holding.knows_me = true


func thought_aloud(one: Soldier) -> bool:
	var before: int = game.speech.history.size()
	for loss: Dictionary in one.mind.losses:
		alife.thoughts.says(one, {what = "loss", loss = loss.id, words = "x", at = game.traces.now()})
	return game.speech.history.size() > before


func _next_door() -> void:
	for man in squad.men:
		away(man)
	var dead := officer("Officer Marcus Boyd", HALL, 900.0)
	var beside: Array = game.building.ways(Building.place(HALL)).filter(func(way: Array) -> bool: return way[3] == Building.Way.CORNER)[0]
	var near := officer("Sgt. Frank Delgado", Building.short(beside[0]), beside[2])
	near.mind.opinions.remember("comrade", dead.id_of(), "me")
	alife.lose(dead, null)
	teams.run(1.0)
	check("from the next hall he heard it, and goes as well", role(near, dead.id_of()) == "goes")
	_unhurt()
	live(90.0, func() -> bool: return teams.tags[dead.id_of()].done)
	show_heard()
	check("he comes back with the tag", teams.tags[dead.id_of()].get("taken_by", "") == near.id_of())


func _ran() -> void:
	for man in squad.men:
		away(man)
	var dead := officer("Officer Marcus Boyd", HALL, 900.0)
	var near := officer("Sgt. Frank Delgado", HALL, 760.0)
	_unhurt()
	near.mind.opinions.remember("comrade", dead.id_of(), "me")
	var id := dead.id_of()
	alife.lose(dead, null)
	teams.run(1.0)
	alife.band_of(near).wants = Band.Wants.FLEE
	near.enter(Building.place("hall_22_north"), 700.0)
	teams.run(1.0)
	check("who had to run asks for it", role(near, id) == "asks")
	alife.band_of(near).wants = Band.Wants.REST
	near.enter(Building.place(HALL), 480.0)
	near.facing = 1.0
	await wait(0.3)
	near.mind.found.clear()
	check("he does not also mumble the news", not thought_aloud(near))
	var first := opens(near)
	check("he comes to me for that, and the news is part of it", first.why == "tag" and "Boyd" in first.says and "dog tag" in first.says and first.answers.has(TeamworkTalk.FRESH_ANSWERS.tag_yes))
	alife.greetings.told.clear()
	first = opens(near)
	check("that was all", not first.why in ["death", "tag"] and not "Boyd" in first.says)


func _navy() -> void:
	var a: Soldier = squad.men[0]
	var b: Soldier = squad.men[1]
	squad.task = Squad.Task.CAMP
	squad._wary = 0.0
	_falls(b)
	teams.run(1.0)
	check("a soldier beside it goes himself", role(a, "conner") == "goes")
	squad._wary = 5.0
	check("not while it may come back", teams.duty.soldiers_work(STEP) and a.does == Soldier.Does.AIMS)
	squad._wary = 0.0
	var gone := 0.0
	while gone < 30.0 and not teams.tags.conner.done:
		teams.duty.soldiers_work(STEP)
		a._for += STEP
		gone += STEP
	show_heard()
	check("he has it after %.0f seconds" % gone, teams.tags.conner.get("taken_by", "") == "james")
	var first := opens(a)
	check("and tells me once", first.why == "death" and "Wells" in first.says and Openers.choose(game, a).get("what", "") != "death")


## The same with the whole game running: an officer who had to run comes over by himself, and a soldier goes for the tag.
func _whole() -> void:
	var a: Soldier = squad.men[0]
	squad.pilot.does = Soldier.Does.STANDS
	squad.pilot.place = Squad.ROOF
	game.building.camp = true
	squad.task = Squad.Task.SEARCH
	squad._door = ""
	squad._doors_left = 0
	squad._wary = 0.0
	_unhurt()
	alife.set_process(true)
	Engine.time_scale = 3.0
	squad._last = game.traces.now()
	squad.set_process(true)
	_falls(squad.men[1])
	for i in 20:
		await wait(1.0)
		if teams.tags.conner.done:
			break
	check("he gets it in the middle of everything else (%s, %s)" % [role(a, "conner"), Squad.Task.keys()[squad.task]], teams.tags.conner.get("taken_by", "") == "james")
	squad.set_process(false)
	alife.set_process(false)
	for man in squad.everybody():
		away(man)
	var dead := officer("Officer Marcus Boyd", HALL, 1100.0)
	var near := officer("Sgt. Frank Delgado", HALL, 800.0)
	near.mind.opinions.remember("comrade", dead.id_of(), "me")
	alife.lose(dead, null)
	teams.run(1.0)
	teams.tags[dead.id_of()].who[near.id_of()] = "asks"
	near.mind.found["body folk:" + dead.id_of()] = 0.0
	game.carrion.put(game.carrion.called("folk:" + dead.id_of()), Building.place("hall_24_west"), 500.0) # it was carried off
	near.facing = -1.0
	alife.greetings._me_next = 0.0
	game.speech.history.clear()
	alife.set_process(true)
	var talk: Conversation = null
	for i in 60:
		await wait(0.5)
		talk = Conversation.current(game)
		if talk:
			break
	show_heard()
	check("he comes over and asks", talk != null and teams.tags[dead.id_of()].asked and says("tag"))
	check("and has not said it before that", heard().filter(func(line: String) -> bool: return "Boyd" in line).size() <= 1)
	alife.set_process(false)
	Engine.time_scale = 1.0


func _falls(man: Soldier) -> void:
	squad.bury(man)
	man._then = Callable()
	if man.does != Soldier.Does.DEAD: # he falls first
		Fallen.leave(game, man)
		man.die()


func _ammo() -> void:
	var a: Soldier = squad.men[0]
	a.kit.magazines = 1
	check("without any there is nothing to offer", not a.needs_ammo())
	game.inventory.take([Item.new("mp5_magazine:30")], 0)
	var talk := Dialogue.new(a.talk(), a)
	var first := talk.step(-1)
	print("      ", first)
	check("I can give one who runs short a magazine", TeamworkTalk.FRESH_ANSWERS.ammo in first.answers)
	print("      ", talk.step(first.answers.find(TeamworkTalk.FRESH_ANSWERS.ammo)).says)
	check("he has it now, and thinks better of me", a.kit.magazines == 2 and not game.inventory.has("mp5_magazine") and opinion(a) > 10.0)
	squad.cleared = {}
	check("somebody they have not checked gets none of this", a.talk() == SoldierTalk.JAMES)


func _civilians() -> void:
	for man in squad.men:
		away(man)
	var a := one_who("settles", HALL, 700.0)
	var b := one_who("settles", HALL, 760.0, {}, "apt_2408")
	var it := {seconds = 9.0, held = false, health = 1.0, fired = 0}
	_survive({people = {a.id_of(): it, b.id_of(): it.duplicate()}, drove_off = false, place = a.place})
	watch(12.0)
	show_heard()
	check("neighbours who got away from it together say so", heard().size() == 2 and a.mind.opinions.of(b.id_of()) > 10.0)
	a.gets("noodles")
	a.gets("noodles")
	watch(40.0)
	check("but they are no team, and keep what is theirs", b.kit.rations == 0)
	alife.lose(b, mimic)
	check("and wear no tag", teams.tags.is_empty())


func _saved() -> void:
	teams.tags = {"conner": {called = "PFC Conner Wells", side = "military", she = false, place = squad.men[0].place, x = 1.0, at = 3.0, asked = true, accepted = true, done = false}}
	squad.men[0].mind.trauma.loses("conner", "told", squad.men[0].place)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(alife.to_save()))
	teams.from_save({})
	teams.from_save(kept.teams)
	check("a saved game remembers who is missing", teams.missing(squad.men[0]) == "conner" and teams.tags.conner.accepted)
	alife.from_save({people = [], bands = []})
	check("an older one has nobody", teams.tags.is_empty())
	var wrong := []
	for side: String in TeamworkTalk.VOICES:
		for kind: String in TeamworkTalk.SURVIVED[side].map(func(one: Array) -> String: return one[0]):
			if kind != "" and not kind in ["held", "lost", "hurt", "drove_off"]:
				wrong.append(kind)
	check("every line has a reason to be said", wrong.is_empty())


func _shots(_folder: String) -> void:
	var a: Soldier = squad.men[0]
	var b: Soldier = squad.men[1]
	b.x = a.x + 150.0
	game.survivor.place(600.0)
	game.level.set_power(true)
	squad.task = Squad.Task.CONTACT
	for man in squad.men:
		man.does = Soldier.Does.AIMS
	a.kit.magazines = 0
	a.kit.rounds = 6
	b.kit.magazines = 4
	var from := Time.get_ticks_msec()
	var taken := 0
	while Time.get_ticks_msec() - from < 4000 and taken < 3:
		var delta := get_process_delta_time()
		teams.run(delta)
		for man in squad.men:
			man._time += delta
			man.show_himself(delta)
		var flying := game.level.get_children().filter(func(node: Node) -> bool: return node is Sprite2D and node.texture and node.texture.get_size() == Item.new("mp5_magazine").floor_picture().get_size() and node.is_in_group("alive"))
		if flying and flying[0].position.x < b.position.x - 40.0 - taken * 25.0:
			taken += 1
			await picture("toss_%d" % taken)
		else:
			await get_tree().process_frame
	squad.task = Squad.Task.CAMP
	for man in squad.men:
		man.does = Soldier.Does.STANDS
	squad.bury(b)
	b.x = 980.0
	Fallen.leave(game, b)
	b.die()
	for i in 30:
		a.show_himself(0.05)
		b.show_himself(0.05)
		await get_tree().process_frame
	a.use(game)
	await wait(3.0)
	await picture("asks")
