extends "res://dev/civilians.gd"
## Development only: the message board of the building. Residents write what they saw, heard or understood on a computer that
## they can reach, while floor 26 has power, and learn from what others wrote. Each part alone after `--`, or a folder for
## pictures.

const BOARD := ["wifi", "sees", "knows", "reach", "reads", "limit", "answers", "hours", "saves", "screen"]
const LAPTOP := 1667.0


func _ready() -> void:
	SaveGame.file = "user://board_test.save"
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
	for part: String in BOARD:
		if what == "" or what == part or part == "screen" and not what in BOARD:
			seed(11)
			game.resume(game.APARTMENT, 1200.0)
			_clear_all()
			alife.looted.clear()
			game.water_works = true
			game.clock.hour = 10.0
			game.board.from_save({})
			wifi(true)
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func wifi(on: bool) -> void:
	game.building.live[26] = on
	game.board.run()


func posts() -> Array:
	return game.board.posts


func saw(one: Civilian, what: String, place: String, who := "") -> void:
	one.mind.keep_for_others(what, Building.place(place), 700.0, who)


func at_home(called: String, more := {}) -> Civilian:
	var one := one_who("settles", HOME, 1500.0, more)
	one.called = called
	one.mind.been[Building.place(HOME)] = game.traces.now()
	return one


func _wifi() -> void:
	wifi(false)
	var one := at_home("Nora Weiss")
	saw(one, "it", "hallway")
	check("without power on floor 26 nobody writes", not do(one, "board") and posts().is_empty() and not game.board.is_online())
	wifi(true)
	check("with it they sit down at the laptop", do(one, "board") and posts().size() == 1)
	if posts():
		print("  ", posts()[0].title, " | ", posts()[0].text)
		check("and say where it was", posts()[0].what == "it" and "floor 25" in posts()[0].text)
	check("not once more for the same thing", one.mind.untold.is_empty() and Deeds.of("board").plan(one.living(), one).is_empty())
	saw(one, "it", "hallway")
	one.living().done_at.clear()
	one.living().job = Deeds.of("board").plan(one.living(), one)
	wifi(false)
	check("the power goes while they sit there: nothing is sent", Deeds.of("board").work(one.living(), one, one.living().job, 0.1) and posts().size() == 1 and one.mind.untold.size() == 1)


## Through their own eyes, from the monster to the message.
func _sees() -> void:
	var one := at_home("Nora Weiss", {brave = 0.6})
	alife.are_still = true
	one.enter(Building.place(HALL), 700.0)
	it_at(HALL, 600.0)
	one.facing = -1.0
	one.set_light(true)
	live(2.0)
	alife.are_still = false
	check("they saw it", one.mind.senses.has(Mind.IT))
	check("and remember to tell it", one.mind.untold.any(func(it: Dictionary) -> bool: return it.what == "it" and it.place == Building.place(HALL)))
	mimic.state = Mimic.State.AWAY
	alife.noise(Building.place(HALL), 1000.0, Alife.SHOT_LOUD, null, true)
	check("shots they heard", one.mind.untold.any(func(it: Dictionary) -> bool: return it.what == "shots"))
	one.mind.learn("light", 1.0)
	check("and what they understood", one.mind.untold.any(func(it: Dictionary) -> bool: return it.what == "learned:light"))
	game.board.visit(one)
	check("the most urgent first, two at once", posts().size() == 2 and posts()[0].what == "it" and one.mind.untold.size() >= 1)


## Nobody writes what they were only told, or do not know.
func _knows() -> void:
	var one := at_home("Nora Weiss")
	var other := at_home("Leon Castell")
	saw(one, "it", "hallway")
	one.mind.senses.be_told(Mind.IT, Building.place("hallway"), 700.0)
	one.mind.learn("holes", 1.0)
	one.mind.talk_with(other.mind)
	check("told in person, they know it", other.mind.knows_that("holes") and other.mind.senses.last_known(Mind.IT).how == "told")
	check("but have nothing of their own to write", other.mind.untold.is_empty())
	var robber := one_who("robs", HOME, 1500.0)
	saw(robber, "it", "hallway")
	game.board.visit(robber)
	check("robbers write nothing", posts().is_empty())
	one.mind.untold.clear()
	one.mind.senses.notice(other.id_of(), Building.place("hallway"), 700.0, "saw")
	check("whom they saw alive is worth a word, once (%s)" % [game.board.to_tell(one).map(func(it: Dictionary) -> String: return it.what)], game.board.to_tell(one).size() == 1)
	game.board.visit(one)
	check("and only once", posts().size() == 1 and posts()[0].what == "alive" and game.board.to_tell(one).is_empty())
	var words := []
	for what: String in Board.TELLS + ["hello"]:
		for i in 6:
			if what not in ["learned", "way"]:
				words.append(" ".join(BoardTalk.message(game.board, one, {what = what, who = "test_1" if what in ["face", "death"] else "", place = Building.place("hallway"), x = 1.0, at = game.traces.now() - i * 9.0})))
	for lesson: String in Mind.LESSONS:
		check("words for " + lesson, BoardTalk.LESSONS.has(lesson))
	check("no gaps in the words", not words.any(func(line: String) -> bool: return "{" in line or "%" in line))
	for i in range(0, words.size(), 7):
		print("  ", words[i])


func _reach() -> void:
	var life := at_home("Nora Weiss").living()
	var one := life.band.leader() as Civilian
	saw(one, "it", "hallway")
	var plan := Deeds.of("board").plan(life, one)
	check("their own laptop", plan.get("place", "") == Building.place(HOME) and game.place_called(plan.place).get_node(plan.what) is Laptop)
	var laptop := game.place_called(Building.place(HOME)).get_node(plan.what) as Laptop
	laptop.password = "bear"
	check("a password does not stop who lives there", not Deeds.of("board").plan(life, one).is_empty())
	life.band.home = "apt_2401"
	check("but everybody else", Deeds.of("board").plan(life, one).is_empty())
	life.band.home = HOME
	laptop.password = ""
	game.building.live[24] = false
	laptop.battery = 0.5
	do(one, "board")
	check("without power it runs on its battery", laptop.battery < 0.5 and posts().size() == 1)
	laptop.battery = 0.0
	saw(one, "body", "hallway")
	life.done_at.clear()
	check("an empty one is of no use", Deeds.of("board").plan(life, one).is_empty())
	laptop.battery = 1.0


func _reads() -> void:
	var one := at_home("Nora Weiss")
	var other := at_home("Leon Castell")
	saw(one, "it", "hallway")
	game.clock.hour = 9.0
	one.mind.untold[0].at = game.traces.now()
	game.clock.hour = 10.0
	game.board.visit(one)
	check("others have something to read", game.board.unread(other.id_of()).size() == 1 and game.board.unread(one.id_of()).is_empty())
	game.board.visit(other)
	var known := other.mind.senses.last_known(Mind.IT)
	check("they know where it was, and that this is an hour old", known.get("place", "") == Building.place("hallway") and known.how == "told" and absf(game.traces.now() - known.at - 1.0) < 0.01)
	check("and are grateful", other.mind.opinions.of(one.id_of()) > 0.0)
	check("they do not write it themselves", other.mind.untold.is_empty() and posts().size() == 1)
	var third := at_home("Priya Castell")
	third.mind.opinions.remember("robbed", one.id_of())
	game.board.visit(third)
	check("nobody believes who robbed them", third.mind.senses.last_known(Mind.IT).is_empty())


func _limit() -> void:
	var one := at_home("Nora Weiss")
	var other := at_home("Leon Castell")
	for lesson: String in ["light", "holes", "noise"]:
		one.mind.learn(lesson, 1.0)
		game.board.visit(one)
	check("three lessons are up", posts().size() == 3)
	game.board.visit(other)
	var knows := Mind.LESSONS.keys().filter(other.mind.knows_that)
	check("two new facts a day (%s)" % ", ".join(knows), knows.size() == Findings.TAKES_IN)
	check("as hearsay", knows.all(func(lesson: String) -> bool: return is_equal_approx(other.mind.lessons[lesson], Findings.HEARSAY)))
	game.clock.day += 1
	game.board.visit(other)
	check("the third one the next day", Mind.LESSONS.keys().filter(other.mind.knows_that).size() == 3)
	game.findings.from_save({})
	game.board.player_reads(posts()[0])
	check("the survivor knows it from hearsay", game.findings.knows_that("light") and game.findings.how.light.how == "told" and game.findings.how.light.by == "Nora Weiss")


func _answers() -> void:
	var one := at_home("Nora Weiss")
	var other := at_home("Leon Castell")
	saw(one, "it", "hallway")
	saw(other, "it", "hallway")
	game.board.visit(one)
	game.board.visit(other)
	check("the same thing twice is an answer", posts().size() == 1 and posts()[0].replies.size() == 1)
	game.board.from_save({})
	game.board.visit(at_home("Priya Castell"))
	check("whoever has nothing to tell says hello once", posts().size() == 1 and posts()[0].what == "hello")
	game.board.visit(at_home("Ida Kern"))
	check("and is answered", posts().size() == 1 and posts()[0].replies.size() == 1)
	for post: Dictionary in posts():
		print("  ", post.text, " / ", post.replies.map(func(it: Dictionary) -> String: return it.text))


func _hours() -> void:
	var one := at_home("Nora Weiss")
	saw(one, "it", "hallway")
	game.clock.advance(5.0)
	alife.pass_hours(5.0)
	check("it goes on while the survivor sleeps", posts().size() >= 1)
	if posts():
		check("with the hour in which it was written (%s)" % BoardTalk.clock(posts()[0].at), posts()[0].at < game.traces.now() - 0.4 and game.board.behind == 0.0)


func _saves() -> void:
	var one := at_home("Nora Weiss")
	saw(one, "it", "hallway")
	game.board.visit(one)
	saw(one, "body", "hallway")
	var kept := game.board.to_save()
	var mind := one.mind.to_save()
	game.board.from_save({})
	one.mind.from_save({})
	game.board.from_save(bytes_to_var(var_to_bytes(kept)))
	one.mind.from_save(bytes_to_var(var_to_bytes(mind)))
	check("a save keeps it all", posts().size() == 1 and game.board.unread(one.id_of()).is_empty() and one.mind.untold.size() == 1 and SaveGame.collect(game).has("board"))


func _screen() -> void:
	var folder := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	var screen := game.computer._desk
	var app := screen.desktop.called("Board") as DeskBoard
	var laptop := game.place_called(Building.place(HOME)).get_node("Laptop1") as Laptop
	game.resume(Building.place(HOME), LAPTOP)
	await wait(0.3)
	wifi(false)
	laptop.use(game)
	screen = game.computer._shown
	app = screen.desktop.called("Board") as DeskBoard
	screen.desktop.start(app)
	check("offline it says why", app.status().begins_with("Offline") and app.entries().is_empty() and "Offline" in screen.network_words())
	await wait(0.2)
	await _picture(folder, "board_offline")
	wifi(true)
	var people := ["Nora Weiss", "Leon Castell", "Priya Castell", "Ida Kern"].map(func(called: String) -> Civilian: return at_home(called))
	for i in people.size():
		saw(people[i], ["it", "shots", "body", "tracks"][i], ["hallway", "hall_24_north", "hallway", "hall_24_north"][i])
		game.board.visit(people[i])
		game.clock.hour += 0.4
	people[1].mind.learn("noise", 1.0)
	saw(people[2], "it", "hallway")
	game.board.visit(people[1])
	game.board.visit(people[2])
	check("the icon counts what is new", app.badge() == posts().size())
	await wait(0.2)
	await _picture(folder, "board_list")
	var before := app.badge()
	app.press(app.entries().find(posts()[0]))
	check("one is read", app.badge() == before - 1 and app.item >= 0)
	var open: int = app.entries()[app.item].n
	game.board._write(people[3], {what = "hello", who = "", place = Building.place(HOME), x = 1.0, at = game.traces.now() + 0.1})
	await wait(0.2)
	check("a new message does not change which one is open", app.entries()[app.item].n == open)
	await _picture(folder, "board_message")
	app.press("back")
	screen.desktop.close(app)
	await wait(0.2)
	await _picture(folder, "board_icon")
	game.computer.close()


func _picture(folder: String, called: String) -> void:
	if folder.begins_with("/"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(folder + "/" + called + ".png")
