extends "res://dev/social.gd"
## Development only: what the survivor finds out about the monster, and what it does to tell others. See Findings.
## After `--`: a part to run only that, or a folder for pictures.

const TEACHES := ["watches", "conversion", "camera", "light", "hears", "tells", "limits", "doubts", "soldiers", "converts", "where", "words", "acts", "grip", "keeps"]
var of: Findings


func _ready() -> void:
	SaveGame.file = "user://findings_test.save"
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
	of = game.findings
	await wait(0.4)
	game.clock.running = false
	for one: Node in [game, squad, game.flight, game.factions, mimic, alife, game.converts]:
		one.set_process(false)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	for part: String in TEACHES:
		if what == "" or what == part:
			await _fresh()
			_forget()
			await call("_" + part)
	if what and not what in TEACHES:
		await _fresh()
		_forget()
		await _photos(what)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _forget() -> void:
	of.from_save({})
	game.converts.from_save({})
	game.survivor.facing = 1.0
	game.sight.open = Vector2.ONE


## The survivor stands there and watches.
func watch(seconds: float) -> void:
	for i in int(seconds / Findings.EVERY):
		game.sight.open = Vector2.ONE
		of.run(Findings.EVERY)


## Everything of it, seen in person.
func know_all() -> void:
	for what: String in Mind.LESSONS:
		of._learn(what, 1.0, "saw")
	of.sleeps_at = Vector2(9.5, 11.5)


func convert_here(x: float, does := Convert.Does.ROAMS) -> Convert:
	var one := game.converts.make()
	one.enter(Building.place(HALL), x)
	one.does = does
	return one


## Opens the talk and chooses the answers that begin like that. Returns what they said last.
func talk(one: Person, answers: Array) -> String:
	var dialogue := Dialogue.new(of.talk_of(one, one.talk()), one)
	var got := dialogue.step(-1)
	for wanted: String in answers:
		var which: int = got.answers.find_custom(func(line: String) -> bool: return line.begins_with(wanted))
		if which < 0:
			return "NO ANSWER " + wanted
		got = dialogue.step(which)
	return got.get("says", "")


const OPENS := "There's something"


func _watches() -> void:
	game.flashlight.on = false
	it_at(HALL, 760.0)
	mimic.turned = 1.0
	watch(20.0)
	mimic.hunger.level = 0.6
	of.from_save({})
	watch(20.0)
	check("only standing there teaches nothing %s" % of.sure, of.sure.is_empty() and of.it.x == 760.0)
	mimic.state = Mimic.State.SLEEP
	watch(4.0)
	check("a short look is not enough, but it is a start (%.2f)" % of.sure.get("sleeps", 0.0), not of.knows_that("sleeps") and of.sure.sleeps > 0.1)
	check("the phone has it as a suspicion", FindingsPage.all(game).any(func(row: Array) -> bool: return row[2] == "Not sure yet"))
	watch(10.0)
	check("after watching it for a while they know, with the hours", of.knows_that("sleeps") and of.sleeps_at == mimic.rests() and of.how.sleeps.how == "saw")
	mimic.state = Mimic.State.LISTEN
	mimic._hole = {x = 760.0}
	watch(6.0)
	mimic._hole = {}
	check("seen in a hole", of.knows_that("holes"))
	game.sight.open = Vector2.ONE
	mimic.x = 1500.0
	mimic.state = Mimic.State.SLEEP
	of.sure.clear()
	watch(10.0)
	check("nothing from far away in the dark", of.sure.is_empty())
	mimic.x = 760.0
	mimic.state = Mimic.State.LISTEN
	for i in 2:
		of.was_loud(Building.place(HALL), 1.0)
		of._saw_it = false
		watch(0.25)
	check("twice loud, twice it came", of.knows_that("noise"))
	of.picked_up("apt_2504")
	watch(0.5)
	check("picking up elsewhere explains nothing here", not of.knows_that("calls"))
	of.picked_up(Building.place(HALL))
	watch(0.5)
	check("who picked up and sees it come knows that it calls", of.knows_that("calls"))
	mimic.state = Mimic.State.AWAY


func _conversion() -> void:
	var one := convert_here(700.0)
	watch(2.0)
	check("a closed face tells nothing", of.cases.is_empty())
	one.does = Convert.Does.RISES
	watch(0.5)
	check("who sees one get up knows that and whom", of.knows_that("turns") and of.cases[one.id_of()].rose and of.cases[one.id_of()].how == "saw")
	check("an open face is a case too", not of.knows_that("faces"))
	one.does = Convert.Does.HUNTS
	watch(0.5)
	check("and teaches what they are", of.knows_that("faces"))


func _camera() -> void:
	var one := convert_here(700.0, Convert.Does.RISES)
	game.survivor.world_x = 5.0
	one.enter(Building.place("hall_24_west"), 700.0)
	of.on_camera(one.place, 0.0, 600.0, 0.25)
	check("not in the picture", of.cases.is_empty())
	of.on_camera(one.place, 500.0, 900.0, 0.25)
	check("seen on a camera, that counts", of.knows_that("turns") and of.cases[one.id_of()].how == "camera" and of.how.turns.how == "camera")
	var picture := CameraPicture.new()
	add_child(picture)
	var laptop := Laptop.new()
	laptop.cameras = true
	laptop.camera_places = PackedStringArray([Building.place("hall_24_west")])
	picture.setup(game, laptop)
	game.building.live[24] = true # without power a camera sends nothing
	for hall in game.building.plugs:
		game.building.plugs[hall] = true
	of.from_save({})
	for i in 60:
		if picture.camera == null or picture.is_looking_for_them():
			picture.look(0.3)
	picture.look(0.3)
	one.x = picture._flat.corner.x + CameraPicture.SIZE.x / 2.0
	of.from_save({})
	picture.look(0.3)
	check("also through a real camera of the building", picture.camera != null and of.knows_that("turns"))
	picture.queue_free()
	laptop.free()


## Light, then the sun, then UV light, each only after several times. People write it down at home, and others read that.
func _light() -> void:
	var one := one_who("settles", HALL, 640.0)
	var lore := LightLore.new()
	one.mind.lessons.clear()
	one.mind.learn("uv", 0.0)
	check("told at once, like everything else", not one.mind.knows_that("uv"))
	LightLore.writes_down(game, one, "uv")
	var row: Dictionary = game.left_notes.all[-1]
	check("they write it down: %s" % row.text.replace("\n", " "), row.tells == ["learned:uv"] and one.called in row.text)
	var note := Note.new()
	note.tells = PackedStringArray(row.tells)
	note.set_meta("left", row)
	of.reads(Array(note.tells), row.text.get_slice("\n\n", 2))
	check("whoever reads it knows it from them", of.knows_that("uv") and of.how.uv.by == one.called and of.how.uv.how == "told")
	var other := one_who("settles", HALL, 700.0)
	other.mind.lessons.clear()
	other.living().escape._has_read(other, note)
	check("a resident who reads it too", other.mind.knows_that("uv"))
	check("nobody understands more of it by that alone", is_zero_approx(other.mind.insight()))
	check("everybody has words for it", ["sun", "uv"].all(func(key: String) -> bool: return FindingsTalk.TITLES.has(key) and FindingsTalk.HELPS.has(key) and FindingsTalk.THOUGHTS.has(key) and FindingsTalk.SAYS.has(key) and FindingsTalk.REPLIES.has(key) and FindingsTalk.SOLDIER_REPLIES.has(key) and CopTalk.FINDINGS.has(key) and BoardTalk.LESSONS.has(key)))
	note.free()


func _hears() -> void:
	game.speech.note("Ellen", "You know what I found out? " + Mind.LESSONS.light)
	check("what people say is hearsay", of.how.light.how == "told" and of.how.light.by == "Ellen" and of.sure.light == Findings.HEARSAY)
	game.speech.note("You", Mind.LESSONS.holes)
	check("nobody learns from themselves", not of.knows_that("holes"))
	game.speech.note("HM1 James Rynn", SoldierTalk.JAMES.nodes.thing.says)
	check("Rynn explains what they are", of.knows_that("faces"))
	var one := one_who("settles", HALL, 640.0)
	check("they say that it is hearsay", FindingsTalk.says(of, "light").begins_with("They say"))
	of.tell(one, "light")
	check("and it is worth less to others", one.mind.knows_that("light") and one.mind.lessons.light == Findings.HEARSAY)
	of._learn("light", 1.0, "saw")
	check("until they see it for themselves", of.sure.light == 1.0 and of.how.light.how == "saw")


func _tells() -> void:
	var one := one_who("settles", HALL, 640.0)
	var beside := one_who("settles", HALL, 700.0, {}, "apt_2408")
	check("with nothing to tell nothing changes", talk(one, [OPENS]).begins_with("NO ANSWER"))
	of._learn("light", 1.0, "saw")
	var before := opinion(one)
	var said := talk(one, [OPENS, "Light hurts it"])
	check("they answer to that: %s" % said, said in FindingsTalk.REPLIES.light)
	check("they know it, and like the survivor better (%.0f)" % (opinion(one) - before), one.mind.lessons.light == 1.0 and opinion(one) - before > 10.0)
	check("whoever stands beside them has heard it", beside.mind.knows_that("light") and beside.mind.lessons.light < 1.0)
	check("nobody is told twice", talk(one, [OPENS]).begins_with("NO ANSWER"))
	check("the other one knew already: %s" % talk(beside, [OPENS, "Light hurts it"]), beside.mind.opinions.reasons("player").all(func(why: Array) -> bool: return why[0].what != "taught" or why[0].how != "me"))
	check("the phone says who was told", FindingsPage.all(game)[0][1].contains(Names.shown(one)))
	check("their opinion says why", one.mind.opinions.why(one.mind.opinions.reasons("player")[0][0]) == "Told me how to survive that thing")


func _limits() -> void:
	know_all()
	var one := one_who("settles", HALL, 640.0)
	of.tell(one, "light")
	of.tell(one, "holes")
	check("two new things a day are enough", of.tell(one, "noise") == "findings_full" and not one.mind.knows_that("noise") and of.is_news_for(one, "noise"))
	game.clock.day += 1
	check("the next day they listen again", of.tell(one, "noise") == "findings_noise" and one.mind.knows_that("noise"))
	var three := 3.0 / (Mind.LESSONS.size() - Mind.EXTRA.size())
	check("insight grows (%.2f)" % one.mind.insight(), absf(one.mind.insight() - three) < 0.01)
	for what: String in Mind.LESSONS:
		one.mind.lessons[what] = 1.0
	check("everything is 1", one.mind.insight() == 1.0)


func _doubts() -> void:
	know_all()
	var one := one_who("settles", HALL, 640.0)
	one.mind.opinions.remember("robbed", "player")
	check("whoever dislikes the survivor does not believe it", of.tell(one, "light") == "findings_doubts" and not one.mind.knows_that("light") and not of.is_news_for(one, "light"))
	game.clock.advance(Findings.DOUBTS_FOR + 0.1)
	check("but may listen later", of.is_news_for(one, "light"))


func _soldiers() -> void:
	know_all()
	var man := soldier(640.0)
	squad.cleared = {"ok": true}
	for other: Soldier in squad.everybody():
		other.mind.lessons = {"light": 1.0}
	var far: Soldier = squad.men[1]
	far.enter(Building.place("hall_24_west"), 300.0)
	far.does = Soldier.Does.STANDS
	var group := game.factions.of("military")
	check("they knew about light", of.tell(man, "light") == "findings_knew" and alife.social.reports.is_empty())
	of.tell(man, "holes")
	check("one report", alife.social.reports.size() == 1 and man.mind.knows_that("holes") and not far.mind.knows_that("holes"))
	game.clock.advance(10.0 / game.clock.seconds_per_hour)
	of._pass_on()
	alife.social._pass_on()
	check("the other one hears it on the radio", far.mind.lessons.get("holes", 0.0) == Findings.HEARSAY)
	var name := group.standing
	check("the group thinks better of the survivor (%+.0f)" % (name * 100.0), name > 0.05)
	far.mind.lessons.erase("holes")
	of._took.clear()
	of.tell(far, "holes")
	check("but only once for each thing", far.mind.knows_that("holes") and alife.social.reports.is_empty())
	of.tell(man, "noise")
	check("two a day for all of them together", of.tell(far, "alone") == "findings_full" or of.tell(man, "alone") == "findings_full")
	check("the talk works with a real tree: %s" % talk(man, [OPENS]), talk(man, [OPENS]) in FindingsTalk.SOLDIER_ASKS)
	away(far)
	away(man)


func _converts() -> void:
	know_all()
	var it := convert_here(660.0)
	var one := one_who("settles", HALL, 640.0)
	check("nobody sees through it", not alife.is_hostile(one, it))
	of.cases[it.id_of()] = {how = "saw", rose = true, called = "", woman = false, floor = 24, day = 4}
	check("told of exactly that one", of.tell(one, "case:" + it.id_of()) == "findings_case" and one.mind.knows_face(it.id_of()) and alife.is_hostile(one, it))
	check("a convert offers the same answer as a human", of.talk_of(it, it.talk()).nodes.has("findings"))
	check("it only says that this is good to know", of.tell(it, "light") == "findings_light" and it.does != Convert.Does.OPENS_UP)
	of.tell(it, "case:" + it.id_of())
	check("tell it that it is dead, and it opens", it.is_open())


func _where() -> void:
	var one := one_who("settles", HALL, 640.0)
	of.it = {place = Building.place("hall_24_west"), x = 300.0, at = game.traces.now() - 0.1}
	check("they believe where it was", of.tell(one, "it") == "findings_it" and one.mind.senses.last_known(Mind.IT).place == Building.place("hall_24_west") and absf(one.mind.senses.last_known(Mind.IT).at - of.it.at) < 0.001)
	check("and know how old that is", of.tell(one, "it") == "findings_knew")


func _words() -> void:
	know_all()
	of.cases = {"a": {how = "saw", rose = true, called = "", woman = true, floor = 24, day = 4}, "b": {how = "saw", rose = true, called = "HM1 James Rynn", woman = false, floor = 24, day = 4}}
	of.it = {place = Building.place(HALL), x = 1.0, at = game.traces.now()}
	var wide := 0.0
	var long := ""
	var hearsay := of.how.duplicate(true)
	for round in 2:
		for key: String in ["it", "case:a", "case:b"] + Mind.LESSONS.keys():
			var line := "6  " + FindingsTalk.says(of, key)
			if Words.width(line) > wide:
				wide = Words.width(line)
				long = line
		for what: String in hearsay:
			of.how[what].how = "told"
	check("the longest answer fits (%d of %d): %s" % [wide, Conversation.WIDEST - 26.0, long], wide <= Conversation.WIDEST - 26.0)
	check("every lesson has all its words", Mind.LESSONS.keys().all(func(what: String) -> bool: return [FindingsTalk.THOUGHTS, FindingsTalk.TITLES, FindingsTalk.HELPS, FindingsTalk.SAYS, FindingsTalk.REPLIES, FindingsTalk.SOLDIER_REPLIES].all(func(all: Dictionary) -> bool: return all.has(what))))
	check("no answer leads nowhere", _is_whole(of.talk_of(one_who("settles", HALL, 640.0), CivilianTalk.FACE)) and _is_whole(of.talk_of(soldier(700.0), SoldierTalk.JAMES)) and _is_whole(of.talk_of(squad.pilot, SoldierTalk.PILOT)))


func _is_whole(tree: Dictionary) -> bool:
	return tree.nodes.has("findings") and tree.nodes.values().all(func(node: Dictionary) -> bool: return node.get("answers", []).all(func(answer: Dictionary) -> bool: return answer.get("to", "") == "" or tree.nodes.has(answer.to)))


func _acts() -> void:
	var one := one_who("settles", HALL, 640.0, {careful = 0.3, curious = 0.5})
	var falls := func() -> int:
		seed(3)
		return range(400).filter(func(_i: int) -> bool: return Living.judges(one, one.place) == "falls").size()
	var before: int = falls.call()
	one.mind.lessons.turns = 1.0
	var after: int = falls.call()
	check("who knows that the dead get up falls for a plea less often (%d, then %d of 400)" % [before, after], after < before - 40)
	it_at(HALL, 1100.0)
	mimic.turned = 1.0
	one.mind.senses.knows.clear()
	alife.noise(mimic.place, mimic.x, 1.0, mimic)
	check("a screech is only a noise", not one.mind.senses.knows.has(Mind.IT))
	one.mind.lessons.screech = 1.0
	alife.noise(mimic.place, mimic.x, 1.0, mimic)
	check("who was told knows what screeches there", one.mind.senses.last_known(Mind.IT).get("place", "") == mimic.place)
	one.mind.lessons.sleeps = 1.0
	one.mind.sleeps_at = Vector2(9.5, 11.5)
	game.clock.hour = 10.0
	check("they know when it sleeps", one.mind.thinks_it_sleeps())
	game.clock.hour = 13.0
	check("and when not", not one.mind.thinks_it_sleeps())
	var life := one.living()
	life._ate = true
	life.band.home = HOME
	for drawer in game.place_called(Building.place(HOME)).get_children():
		life.been_through["%s %s" % [HOME, drawer.name]] = game.traces.now()
	var out := func() -> int:
		seed(5)
		var times := 0
		for i in 60:
			life.stop()
			life._is_tired = false
			life.choose()
			times += int(not life.job.is_empty() and Deeds.of(life.job.deed).goes_out and life.job.place != life.home_path())
		return times
	var late: int = out.call()
	game.clock.hour = 10.0
	var early: int = out.call()
	check("they go out more while it sleeps (%d of 60, else %d)" % [early, late], early > late)


## How many live when it has got hold of them.
func _grip() -> void:
	var lived := []
	for knows: float in [0.0, 1.0]:
		seed(9)
		var count := 0
		for i in 60:
			_clear_all()
			var one := one_who("settles", HALL, 640.0)
			for what: String in Mind.LESSONS:
				one.mind.lessons[what] = knows
			it_at(HALL, 640.0, Mimic.State.PURSUE)
			one.start(Soldier.Does.HELD)
			one._for = 99.0
			alife._held = one
			alife._mind_grip()
			count += int(one.does != Soldier.Does.DEAD)
		lived.append(count)
	check("who knows everything gets away more often: %d of 60, else %d" % [lived[1], lived[0]], lived[1] > lived[0] + 6)


func _keeps() -> void:
	know_all()
	var one := one_who("settles", HALL, 640.0)
	of.tell(one, "sleeps")
	of.cases = {"a": {how = "saw", rose = true, called = "", woman = true, floor = 24, day = 4}}
	var kept: Dictionary = bytes_to_var(var_to_bytes(of.to_save()))
	var mind: Dictionary = bytes_to_var(var_to_bytes(one.mind.to_save()))
	of.from_save({})
	of.from_save(kept)
	check("all of it is kept", of.knows_that("light") and of.cases.has("a") and not of.is_news_for(one, "sleeps") and of.sleeps_at.x == 9.5 and of.taught.sleeps == [Names.shown(one)])
	one.mind.sleeps_at = Vector2.ZERO
	one.mind.from_save(mind)
	check("also with them", one.mind.sleeps_at.x == 9.5 and one.mind.knows_that("sleeps"))
	of.from_save({})
	check("an older game knows nothing", of.sure.is_empty() and FindingsPage.all(game).is_empty())


func _photos(to: String) -> void:
	game.set_process(true)
	know_all()
	of.sure.erase("guns")
	of.sure.fed = 0.3
	of.how.holes = {how = "told", by = "HM1 James Rynn", day = 4, where = ""}
	var it := convert_here(1200.0)
	of.cases[it.id_of()] = {how = "camera", rose = true, called = "", woman = it.is_woman(), floor = 24, day = 4}
	of.it = {place = Building.place("hall_24_west"), x = 300.0, at = game.traces.now()}
	var one := one_who("settles", HALL, 660.0, {temper = 0.1})
	one.set_light(true)
	one.use(game)
	await wait(1.5)
	await _take(to, "tell_first")
	var talking := Conversation.current(game)
	talking.pick(1)
	await wait(1.5)
	await _take(to, "tell_list")
	talking.pick(2)
	await wait(1.5)
	await _take(to, "tell_reply")
	talking.close()
	game.bag_screen.open()
	await wait(0.3)
	game.bag_screen._open_phone(game.inventory.find("phone"))
	game.bag_screen.page.app = "Info"
	game.bag_screen.page.tab = "Facts"
	await wait(0.4)
	await _take(to, "phone_list")
	game.bag_screen.page.message = 1
	await wait(0.4)
	await _take(to, "phone_one")
