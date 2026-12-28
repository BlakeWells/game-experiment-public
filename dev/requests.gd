extends "res://dev/company.gd"
## Development only: asking people where they stay, to stay in, to come over and to leave. See Requests. After `--`: a part to
## run only that, or a folder for pictures.

const REQUESTS := ["home", "inside", "guest", "nobody", "through", "leave", "rough", "convert", "list"]


func _ready() -> void:
	SaveGame.file = "user://requests_test.save"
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
	for part: String in _all_parts():
		if what == "" or what == part:
			await _fresh()
			alife.looted.clear()
			alife.company.asked.clear()
			alife.quarrels.from_save({})
			game.water_works = true
			game.clock.day = 1
			game.clock.hour = 10.0
			await call("_" + part)
	if what and not what in _all_parts():
		await _fresh()
		await _shots(what)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _all_parts() -> Array:
	return REQUESTS


func neighbor(likes := 0.0) -> Civilian:
	var one := one_who("settles", HALL, 700.0, {}, "apt_2404")
	for i in 12:
		var now := one.mind.opinions.of("player")
		if likes > 0.0 and now < likes:
			one.mind.opinions.remember("fed" if i % 2 else "deep", "player")
		elif likes < 0.0 and now > likes:
			one.mind.opinions.remember("insult", "player")
	return one


func _my_hall() -> String:
	return Building.place(Building.ROOMS[Flats.HOME][1])


## The same on my floor, wherever that is.
func next_door(likes := 0.0) -> Civilian:
	var one := neighbor(likes)
	var number := game.building.floor_of(_my_hall())
	var rooms := Building.ROOMS.keys().filter(func(room: String) -> bool: return Building.is_apartment(room) and Flats.exists(Building.place(room)) and not Civilians.stays_empty(room) and game.building.floor_of(Building.place(room)) == number)
	one.living().band.home = rooms[0]
	one.enter(Building.place(Building.ROOMS[rooms[0]][1]), Building.ROOMS[rooms[0]][2])
	return one


## As often as it takes for a yes, or "" when there is none.
func ask_until(one: Civilian, what: Callable, yes: Array) -> String:
	for i in 300:
		one.memory.erase("no_to")
		var got: String = what.call(one)[0]
		if yes.any(func(line: String) -> bool: return got == line or "%" in line and got.begins_with(line.get_slice("%", 0)) and got.ends_with(line.get_slice("%", 1).substr(1))):
			return got
	print("      never: %s" % what.call(one)[0])
	return ""


func _home() -> void:
	var one := neighbor()
	one.data.temper = 0.1
	var got: String = game.requests.home(one)[0]
	check("a stranger gets the floor at most: %s" % got, "24" in got and not "2404" in got and not one.memory.has("told_home"))
	check("also when asked who they are: %s" % one.words().who, not "2404" in one.words().who)
	one = neighbor(30.0)
	got = game.requests.home(one)[0]
	check("a friend gets the number (%.0f): %s" % [opinion(one), got], "2404" in got)
	one.memory.met = true
	check("and finds it in the phone", ContactsPage.people_met(game).any(func(each: Array) -> bool: return "Stays in 2404" in each[1]))
	one = neighbor(-30.0)
	one.data.temper = 0.1
	check("whoever dislikes me keeps it: %s" % game.requests.home(one)[0], game.requests.home(one)[0] in RequestsTalk.HOME_REFUSED)
	one.data.temper = 0.9
	got = game.requests.home(one)[0]
	check("or lies: %s" % got, not "2404" in got and got.contains("2"))


func _inside() -> void:
	var one := neighbor(30.0)
	one.kit.rations = 3
	one.needs.levels.food = 0.9
	one.needs.levels.water = 0.9
	var got := ask_until(one, game.requests.stay_inside, RequestsTalk.INSIDE_YES)
	check("they agree to stay in: %s" % got, got != "")
	check("and like to be told", one.mind.opinions.reasons("player").any(func(each: Array) -> bool: return each[0].what == "warned" if each[0] is Dictionary else "warned" in str(each[0])))
	live(60.0, func() -> bool: return one.place == Building.place("apt_2404"))
	check("they go home (%s)" % Building.short(one.place), one.place == Building.place("apt_2404"))
	var out := [false]
	live(240.0, func() -> bool:
		out[0] = out[0] or one.place != Building.place("apt_2404")
		return out[0])
	check("and stay there", not out[0])
	one.kit.rations = 0
	one.needs.levels.food = 0.1
	check("hunger counts for more", not one.living()._is_told_to_stay_in(one))


## A way from the stairs to my door, as if I had been through there. Before that nobody could come.
func _open_up() -> void:
	for node: Node in game.place_called(_my_hall()).get_children():
		if node is SideDoor:
			node.locked = false
			node.is_open = true


func _guest() -> void:
	var early := neighbor(40.0) # floors away from me
	for i in 30:
		early.memory.erase("no_to")
		if game.requests.invite(early)[0] in RequestsTalk.NO_WAY:
			break
	check("while everything is shut they cannot come, and say so", not game.requests.is_invited(early))
	_clear_all()
	_open_up()
	game.building.bolted.erase(Flats.HOME)
	for node: Node in game.place_called(_my_hall()).get_children():
		if node is LockedDoor and node.leads_to == Building.place(Flats.HOME):
			node.locked = false
	var one := next_door(40.0)
	one.set_light(true)
	var got := ask_until(one, game.requests.invite, RequestsTalk.COMES)
	check("they say yes: %s" % got, str(Building.ROOMS[Flats.HOME][0]) in got and game.requests.is_invited(one))
	game.resume(Building.place(Flats.HOME), 900.0)
	await wait(0.8)
	var took := live(200.0, func() -> bool: return one.living().job.get("asked", 0.0) > 0.0)
	check("they walk to my door and knock (%.0f s, %s)" % [took, Building.short(one.place)], one.place == _my_hall() and is_instance_valid(one.living().job.get("voice")))
	live(20.0)
	check("and do not walk in unasked", one.place == _my_hall())
	one.living().job.voice.use(game)
	await wait(0.2)
	var talk := Conversation.current(game)
	check("one can talk to them through the door", talk != null and talk.with == null and "Come in." in talk._answers)
	talk.pick(talk._answers.find("Come in."))
	talk.close()
	await wait(0.2)
	live(30.0, func() -> bool: return one.memory.has("guest_since"))
	check("let in, they come in", one.place == Building.place(Flats.HOME) and one.mind.opinions.reasons("player").size() > 0)
	live(12.0)
	check("and stand with me (%.0f px)" % absf(one.x - game.survivor.world_x), absf(one.x - game.survivor.world_x) < 200.0)
	one.use(game)
	await wait(0.2)
	talk = Conversation.current(game)
	check("a talk as ever, with other first words: %s" % " ".join(talk._says), " ".join(talk._says) in RequestsTalk.AT_MINE)
	talk.close()
	await wait(0.1)
	live(260.0, func() -> bool: return one.place != Building.place(Flats.HOME))
	check("after a while they go home by themselves", one.place != Building.place(Flats.HOME) and not game.requests.is_invited(one))
	check("no second visit right away: %s" % game.requests.invite(one)[0], game.requests.invite(one)[0] in RequestsTalk.WAS_THERE)


func _nobody() -> void:
	_open_up()
	var one := next_door(40.0)
	check("they say yes", ask_until(one, game.requests.invite, RequestsTalk.COMES) != "")
	var before := opinion(one)
	live(420.0, func() -> bool: return not one.memory.has("invited"))
	check("nobody is home: they wait, leave and mind it (%.0f, then %.0f)" % [before, opinion(one)], not game.requests.is_invited(one) and opinion(one) < before)


func _through() -> void:
	_open_up()
	var one := next_door(40.0)
	ask_until(one, game.requests.invite, RequestsTalk.COMES)
	game.resume(Building.place(Flats.HOME), 900.0)
	await wait(0.8)
	game.building.bolted[Flats.HOME] = true
	live(200.0, func() -> bool: return one.living().job.get("asked", 0.0) > 0.0)
	var door := Dialogue.new(RequestsTalk.GUEST, one)
	var got: Array = door.first().answers
	check("with the bolt on I have to open first (%s)" % [got], not "Come in." in got and got.size() == 3)
	var says: Dictionary = door.step(got.size() - 1)
	live(1.0)
	check("sent home at the door: %s" % says.says, not game.requests.is_invited(one) and one.living().job.get("deed", "") != "guest")


func _leave() -> void:
	var one := neighbor()
	one.living().band.home = "apt_2601"
	var before := opinion(one)
	var got := ask_until(one, game.requests.leave, RequestsTalk.LEAVES)
	check("asked nicely they may go: %s" % got, got != "" and one.mind.keep_out.bars(Building.place(HALL)))
	live(120.0, func() -> bool: return floor_now(one) != 24)
	check("they leave the floor (%d), and nobody minds" % floor_now(one), floor_now(one) != 24 and opinion(one) >= before)
	var yes := [0, 0]
	for i in 2:
		one = neighbor()
		one.living().band.home = "apt_2404" if i else "apt_2601"
		for n in 300:
			one.memory.erase("no_to")
			yes[i] += 1 if game.requests._agrees(one, "leave", Requests.LEAVES, Requests.AT_HOME if Threat.lives_here(one) else 1.0) else 0
	check("much less likely from their own floor (%d and %d of 300)" % yes, yes[0] > yes[1] * 3)


func _rough() -> void:
	var one := neighbor()
	one.place = Building.place(HALL)
	one.x = game.survivor.world_x + 40.0
	one.use(game)
	await wait(0.2)
	pick("Get lost. Now.")
	await wait(0.6)
	var talk := Conversation.current(game)
	check("rough words lead to the threats (%s)" % [talk._answers if talk else "nothing"], talk != null and one.is_threatened_now())
	if talk:
		talk.close()


func _convert() -> void:
	var it := game.converts.make(25)
	it.enter(Building.place(HALL), 700.0)
	game.mimic.home_known = 0.0
	var tree := game.requests.talk_of(it, it.talk())
	check("a convert can be asked the same", tree.nodes.has("requests_back"))
	var got: String = game.requests.home(it)[0].format(it.words())
	check("it names a wrong door: %s" % got, got.length() > 10)
	got = game.requests.invite(it)[0]
	check("invited it knows my door, and so does the monster: %s" % got, it.memory.knows_home and game.mimic.knows_home())
	check("it knocks there next", game.converts.floor_for(it) != game.building.floor_of(Building.place(Flats.HOME)) or it._door_to_try() == Flats.HOME)
	it.queue_free()
	game.converts.all.clear()


func _list() -> void:
	var one := neighbor()
	one.use(game)
	await wait(0.2)
	var talk := Conversation.current(game)
	check("it is all there: %s" % [talk._answers], "Come to my apartment. We can talk there." in talk._answers and "Could you stay off this floor for a while? Please." in talk._answers)
	pick("Which apartment do you stay in?")
	check("and still is after an answer (%s)" % " ".join(talk._says), "Get lost. Now." in talk._answers)
	Conversation.current(game).close()


func pick(words: String) -> void:
	var talk := Conversation.current(game)
	talk.pick(talk._answers.find(words))


func floor_now(one: Person) -> int:
	return game.building.floor_of(one.place)
