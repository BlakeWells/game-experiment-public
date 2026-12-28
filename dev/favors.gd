extends "res://dev/requests.gd"
## Development only: saying sorry, lies, promises, favors and living together. See Favors. After `--`: a part to run only that,
## or a folder for pictures.

const FAVORS := ["words", "sorry", "calm", "promise", "lie", "accuse", "watch", "look", "past", "host", "live", "keeps", "converts"]
const THEIRS := "apt_2404"


func _all_parts() -> Array:
	return FAVORS


func live(seconds: float, until := Callable(), it_lives := false) -> float:
	return super(seconds, func() -> bool:
		game.favors.run(STEP)
		return until.is_valid() and until.call(), it_lives)


func until_yes(one: Civilian, what: Callable, yes: Array) -> String:
	return ask_until(one, what, yes)


## Everything that can be said to somebody, topic by topic.
func sorted_for(one: Person) -> Dictionary:
	var all := {}
	var got := Dialogue.new(game.findings.talk_of(one, one.talk()), one).step(-1)
	for i in got.answers.size():
		all.get_or_add(got.topics[i], []).append(got.answers[i])
	return all


func _words() -> void:
	var one := neighbor()
	var all := sorted_for(one)
	check("a stranger can be lied to and promised food: %s" % [all.Tell], "About that thing out there..." in all.Tell and "I'll bring you something to eat. I promise." in all.Tell)
	check("but not be asked for favors: %s" % [all.keys()], not all.has("Favor") and not "Did you lose somebody?" in all.Ask)
	check("nothing to be sorry for, nobody to accuse them to", not "I'm sorry about before." in all.Tell and not "Look at this one! That's not a person!" in all.Demand)
	all = sorted_for(neighbor(30.0))
	check("a friend can be asked for more: %s" % [all.Favor], all.Favor.size() == 4 and "Did you lose somebody?" in all.Ask)
	one = neighbor(30.0)
	one.use(game)
	await wait(0.2)
	var talk := Conversation.current(game)
	check("the box begins with questions, and fits all topics: %s" % [talk.topics()], talk._topic == "Ask" and talk.topics() == ["Ask", "Tell", "Suggest", "Favor", "Trade", "Demand"])
	var high := talk.extent.y
	talk.key(KEY_TAB)
	talk.key(KEY_DOWN)
	check("keys go through them (%s)" % talk._topic, talk._topic == "Suggest" and talk.extent.y == high)
	talk.clicked(Vector2(20.0, talk._first() + 3.5 * Conversation.HIGH))
	check("so does a click (%s)" % talk._topic, talk._topic == "Favor" and talk.rows().size() == 4)
	talk.key(KEY_2)
	check("a list of its own (%d)" % talk._answers.size(), talk._topics.is_empty() and "Something else." in talk._answers)
	pick("Something else.")
	check("and back to the same topic", talk._topic == "Favor" and talk._answers.size() > 15)
	pick("Which apartment do you stay in?")
	check("after an answer everything can be asked again (%s)" % talk._says[0], talk._answers.size() > 15)
	talk._topics.fill("Ask")
	var seen := []
	for page in talk._pages("Ask"):
		seen.append_array(talk.rows().filter(func(i: int) -> bool: return i >= 0))
		check("never more than fit (%d)" % talk.rows().size(), talk.rows().size() <= Conversation.ROWS)
		talk._topic = "Ask"
		talk._page = page + 1
	talk._page = 0
	var before := opinion(one)
	pick("Which apartment do you stay in?")
	check("Escape is in the box", talk._way_out().has_area() and not talk.demands_answer())
	talk.key(KEY_ESCAPE)
	check("and says goodbye without hurting anybody: %s" % game.speech.history[-1].words, Conversation.current(game) == null and game.speech.history[-1].words == talk.goodbye() and opinion(one) == before)
	one.threaten(game)
	talk = Conversation.current(game)
	check("a hold-up is no place for that", talk.demands_answer())
	var said: int = game.speech.history.size()
	talk.key(KEY_ESCAPE)
	check("they are left without a word", Conversation.current(game) == null and game.speech.history.size() == said)


func _sorry() -> void:
	var one := neighbor()
	one.mind.opinions.remember("held_up", "player")
	var before := opinion(one)
	check("there is something to be sorry for", game.favors.holds_grudge(one))
	var got := until_yes(one, game.favors.sorry, FavorsTalk.SORRY_YES)
	check("they forgive some of it (%.0f, then %.0f): %s" % [before, opinion(one), got], opinion(one) > before + 8.0 and opinion(one) < 0.0)
	check("once for each thing", not game.favors.holds_grudge(one))


func _calm() -> void:
	var one := neighbor()
	one.needs.levels.sanity = 0.15
	one.mind.be_scared(one.place, 0.8)
	one.memory.erase("calmed")
	check("somebody in panic can be calmed", game.favors.needs_calm(one))
	var loud := Voice.panic(one)
	var got := until_yes(one, game.favors.calm, FavorsTalk.CALM_YES)
	check("and yells less (%.2f, then %.2f): %s" % [loud, Voice.panic(one), got], got != "" and Voice.panic(one) < loud - 0.3)
	check("not again right away", not game.favors.needs_calm(one))


func _promise() -> void:
	var one := neighbor()
	game.favors.promise(one)
	check("they ask for it next time: %s" % game.favors.hello(one), game.favors.hello(one) in FavorsTalk.HELLO_PROMISED.food)
	var before := opinion(one)
	one.memory.promised_food = game.traces.now() - 0.1
	live(1.0)
	check("a broken promise counts (%.0f, then %.0f): %s" % [before, opinion(one), game.favors.hello(one)], opinion(one) < before - 5.0 and game.favors.hello(one) in FavorsTalk.HELLO_BROKE)
	game.favors.promise(one)
	game.inventory.take([Item.new("beans")], 0)
	before = opinion(one)
	one.take_food()
	check("a kept one as well, on top of the food (%.0f, then %.0f)" % [before, opinion(one)], one.mind.opinions.sum_of("player", "kept_word") > 10.0 and not game.favors.has_promise(one) and not one.memory.has("broke_word"))


func _lie() -> void:
	var one := neighbor(40.0)
	var got := until_yes(one, game.favors.lie.bind(0), FavorsTalk.LIE_HERE)
	check("it is right here: %s" % got, got != "" and one.mind.is_afraid() and one.mind.fears(one.place) > 0.3)
	live(60.0, func() -> bool: return one.place == Building.place(THEIRS))
	check("they go home (%s)" % Building.short(one.place), one.place == Building.place(THEIRS))
	one = neighbor(40.0)
	got = until_yes(one, game.favors.lie.bind(1), FavorsTalk.LIE_THERE)
	check("upstairs: they are afraid of that floor, not of this one: %s" % got, one.mind.fears(Building.place(Building.HALLS[25][0])) > 0.3 and one.mind.fears(Building.place(HALL)) < 0.1)
	one.mind.be_scared(one.place, 0.9)
	got = until_yes(one, game.favors.lie_gone, FavorsTalk.LIE_GONE)
	check("gone: nothing scares them any more: %s" % got, got != "" and not one.mind.is_afraid())
	var before := opinion(one)
	mimic.place = one.place
	one.mind.senses.notice(Mind.IT, one.place, one.x + 200.0, "saw")
	one.mind.senses._of(Mind.IT).has_it = true
	game.favors._wait = 0.0
	game.favors.run(0.1)
	check("until they see it: then they know I lied (%.0f, then %.0f)" % [before, opinion(one)], opinion(one) < before - 15.0 and not game.favors._believes_me(one))


func _accuse() -> void:
	var one := neighbor()
	var other := one_who("settles", HALL, 800.0, {}, "")
	other.enter(one.place, one.x + 90.0)
	other.mind.learn("faces", 1.0)
	check("with somebody near they can be accused", "Look at this one! That's not a person!" in sorted_for(one).Demand)
	var believed := 0
	for i in 60:
		other.mind.opinions.all.clear()
		one.mind.opinions.all.clear()
		game.favors.accuse(one)
		believed += int(other.mind.opinions.of(one.id_of()) < 0.0)
		game.speech._exchanges.clear()
	check("some believe it, some do not (%d of 60)" % believed, believed > 10 and believed < 55)
	check("whoever is accused minds it (%.0f)" % opinion(one), opinion(one) < -10.0)
	check("and one can be sorry for that", game.favors.holds_grudge(one))


func _watch() -> void:
	var one := neighbor(40.0)
	one.needs.levels.food = 0.9
	one.needs.levels.water = 0.9
	var got := until_yes(one, game.favors.watch, FavorsTalk.WATCH_YES)
	var x := one.x
	live(120.0)
	check("they stay where I asked them to (%s, %.0f px off): %s" % [one.living().job.get("deed", ""), one.x - x, got], one.living().job.get("deed", "") == "watch" and one.place == Building.place(HALL) and absf(one.x - x) < 30.0)
	game.clock.hour = 23.5
	one.memory.watches_until = game.traces.now() + 3.0
	one.living().choose()
	live(3.0)
	check("also at night", one.living().job.get("deed", "") == "watch" and one.is_awake())
	one.says = ""
	mimic.place = one.place
	one.mind.senses.notice(Mind.IT, one.place, one.x + 200.0, "saw")
	one.mind.senses._of(Mind.IT).has_it = true
	game.favors._wait = 0.0
	game.favors.run(0.1)
	check("they shout when it comes: %s" % one.says, one.says in FavorsTalk.WARNS and not game.favors.is_watching(one))


func _look() -> void:
	_open_up()
	var one := next_door(40.0)
	for part: String in ["food", "water"]:
		one.needs.levels[part] = 0.95
	one.pack.assign(["beans", "beans", "water", "water"])
	one.counts()
	for hall: String in Building.HALLS[game.building.floor_of(_my_hall())]:
		for node: Node in game.place_called(Building.place(hall)).get_children():
			if node is LockedDoor and node.leads_to != Building.place(Flats.HOME):
				node.locked = false
				for drawer: Node in game.place_called(node.leads_to).get_children():
					if drawer is Stash and not drawer is Corpse and not drawer.on_floor:
						drawer._fill()
						drawer.items[0] = Item.new("batteries")
						drawer.changed()
	var got := until_yes(one, game.favors.look_for.bind("batteries"), FavorsTalk.LOOK_YES)
	check("they set out: %s" % got, got != "" and one.living().job.get("deed", "") == "look_for")
	var took := live(500.0, func() -> bool: return one.memory.get("looks_for", {}).get("found", [0]).size() >= 2)
	check("and find them in other people's drawers (%.0f s, %s)" % [took, one.memory.get("looks_for", {})], game.favors.share_of(one) == ["batteries"])
	live(400.0, func() -> bool: return not one.memory.has("looks_for"))
	var hall := game.place_called(_my_hall())
	var lies := hall.get_children().filter(func(node: Node) -> bool: return node is Stash and node.is_in_group("heaps") and node.items.any(func(item: Item) -> bool: return item != null and item.id == "batteries"))
	check("half of it lies in front of my door, the rest is theirs", lies.size() == 1 and "batteries" in one.pack)
	one.memory.looks_for = {what = "food", until = game.traces.now() + 5.0, found = ["beans", "beans"], tried = 1}
	one.pack.assign(["beans", "beans", "beans"])
	one.counts()
	got = game.favors.found(one)[0]
	check("asked for it they hand over my half at once: %s" % got, game.inventory.has("beans") and one.pack.size() == 2 and not one.memory.has("looks_for"))


func _past() -> void:
	var one := neighbor(30.0)
	var before := opinion(one)
	var got: String = game.favors.was(one)[0]
	check("who they were: %s" % got, got.length() > 15 and not "{" in got)
	check("it brings us closer, once (%.0f, then %.0f), and stays the same" % [before, opinion(one)], opinion(one) > before + 5.0 and game.favors.was(one)[0] == got)
	print("      ", game.favors.lost(one)[0])


func _host() -> void:
	var one := neighbor(40.0)
	var got := until_yes(one, game.favors.host, FavorsTalk.HOST_YES)
	check("they have me over: %s" % got, "2404" in got and game.favors.is_hosting(one))
	live(60.0, func() -> bool: return one.place == Building.place(THEIRS))
	check("they go home and wait", one.place == Building.place(THEIRS))
	check("I am welcome there", alife.band_of(one)._is_welcome(one))
	one.mind.lessons.faces = 1.0
	for node: Node in game.place_called(Building.place(Building.ROOMS[THEIRS][1])).get_children():
		if node is LockedDoor and node.leads_to == Building.place(THEIRS):
			node.locked = true
			one.at_door = node
	check("and they open, whatever they know of faces", one.let_in() == "opens" and not game.is_locked(THEIRS))
	game.resume(Building.place(THEIRS), 500.0)
	await wait(0.6)
	check("one sleeps better there", game.favors.rests_better() > 0.0)


func _live() -> void:
	_open_up()
	game.building.bolted.erase(Flats.HOME)
	var one := next_door(60.0)
	one.needs.levels.food = 0.9
	one.needs.levels.water = 0.9
	var got := until_yes(one, game.favors.move_in, FavorsTalk.MOVE_YES)
	check("they move in with me (%.0f): %s" % [opinion(one), got], got != "" and game.favors.is_roommate(one) and opinion(one) > 40.0)
	alife.greetings._me_next = INF # or they stop to talk to me on the way
	check("it is no visit", not game.requests.is_guest(one))
	live(600.0, func() -> bool: return one.place == Building.place(Flats.HOME))
	check("they come, also through a locked door (%s)" % Building.short(one.place), one.place == Building.place(Flats.HOME))
	var drawers := one.living().drawers()
	check("and share every drawer (%d)" % drawers.size(), drawers.size() > 2)
	game.resume(Building.place(Flats.HOME), 900.0)
	await wait(0.6)
	drawers[0].items[0] = Item.new("beans")
	one.pack.clear()
	one.counts()
	one.needs.levels.food = 0.4
	one.living().choose()
	live(700.0, func() -> bool: return one.needs.levels.food > 0.6)
	check("they eat what is there (%.2f)" % one.needs.levels.food, one.needs.levels.food > 0.6)
	one.mind.opinions.all.clear()
	one.says = ""
	live(20.0)
	check("nobody sends me out of my own apartment (%s)" % one.says, alife.band_of(one)._warned == 0)
	one.mind.be_scared(one.place, 0.6)
	check("nor boards my door up", Deeds.of("board_up").plan(one.living(), one).is_empty())
	check("somebody else could join, three at most", Favors.MOST == 3 and not alife.company.could_join(one, one))
	check("in the list: %s" % [sorted_for(one).Demand], "You can't live with me any more." in sorted_for(one).Demand and not "I need to be alone now. Could you go?" in sorted_for(one).Demand)
	got = game.favors.move_out(one)[0]
	live(300.0, func() -> bool: return one.place != Building.place(Flats.HOME))
	check("told to go they go, and mind it (%s, %.0f): %s" % [Building.short(one.place), opinion(one), got], one.place != Building.place(Flats.HOME) and not game.favors.is_roommate(one) and opinion(one) < 0.0)


func _keeps() -> void:
	var one := neighbor(60.0)
	game.favors.promise(one)
	one.memory.looks_for = {what = "food", until = 99.0, found = ["beans"], tried = 1}
	one.living().band.home = Flats.HOME
	var kept: Variant = str_to_var(var_to_str(one.to_save()))
	one.memory.clear()
	one.from_save(kept)
	check("a saved game keeps promises and favors", game.favors.has_promise(one) and game.favors.is_looking(one) and one.memory.looks_for.found == ["beans"])


func _converts() -> void:
	var it := game.converts.make(25)
	it.enter(Building.place(HALL), 700.0)
	var alike := func(theirs: Dictionary, plain: Dictionary) -> Array: # what is in one of them and not in the other, or under another topic
		var other := []
		var own: Array = [it.talk(), neighbor().talk()].map(func(tree: Dictionary) -> Array: return tree.nodes.values().reduce(func(all: Array, node: Dictionary) -> Array: return all + node.get("answers", []), []).map(func(answer: Dictionary) -> String: return answer.say))
		for topic: String in Topic.ALL.slice(1): # the first is what belongs to its own story
			for line: String in theirs.get(topic, []) + plain.get(topic, []):
				if (line in theirs.get(topic, [])) != (line in plain.get(topic, [])) and not line in own[0] + own[1] + ["Hey. Breathe. Look at me.", "Look at this one! That's not a person!"]:
					other.append(topic + ": " + line)
		return other
	var differs: Array = alike.call(sorted_for(it), sorted_for(neighbor()))
	check("the same choices as anybody, under the same topics (%s)" % [differs], differs.is_empty())
	for i in 5:
		it.mind.opinions.remember("fed", "player")
	differs = alike.call(sorted_for(it), sorted_for(neighbor(40.0)))
	check("also as a friend (%s)" % [differs], differs.is_empty())
	for what: Callable in [game.favors.promise, game.favors.lie.bind(1), game.favors.lie_gone, game.favors.watch, game.favors.look_for.bind("food"), game.favors.found, game.favors.host, game.favors.was, game.favors.lost, game.favors.sorry, game.favors.calm]:
		var got: Array = what.call(it)
		check("it answers: %s" % got[0], got[0] != "")
	game.favors.move_in(it)
	check("asked to live with me it knows my door", it.memory.knows_home)
	neighbor()
	game.favors.accuse(it)
	await wait(0.2)
	check("accused in front of others it opens up", it.is_open() or it.does == Convert.Does.OPENS_UP)
	it.queue_free()
	game.converts.all.clear()


## A friend with everything that can be asked of them, and the two of us at home.
func _shots(what: String) -> void:
	alife.are_still = true
	alife.set_process(true) # it draws them
	_open_up()
	var one := neighbor(40.0)
	one.data.woman = true
	one.called = "Emi Sato"
	game.resume(Building.place(HALL), one.x - 60.0)
	await wait(0.6)
	game.level.set_power(true)
	one.set_light(true)
	one.facing = -1.0
	one.show_himself(0.1)
	one.use(game)
	await wait(0.3)
	for each: Array in [["favors_0", "Ask"], ["favors_1", "Favor"], ["favors_2", "Demand"]]:
		Conversation.current(game)._spoken = 100.0
		one.show_himself(0.1)
		Conversation.current(game).choose(each[1])
		await wait(0.1)
		await _take(what, each[0])
	Conversation.current(game).close()
	await wait(0.3)
	game.favors._settle(one, alife.band_of(one))
	game.resume(Building.place(Flats.HOME), 900.0)
	await wait(0.6)
	one.enter(Building.place(Flats.HOME), 980.0)
	one.living().stop()
	alife.band_of(one).want(Band.Wants.REST)
	one.start(Soldier.Does.STANDS)
	one._for = 100.0
	for i in 3:
		one.show_himself(0.1)
		await wait(0.1)
	await _take(what, "favors_home")
