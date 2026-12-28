extends "res://dev/belongings.gd"
## Development only: radios in most rooms, the intercom that only talks, calls from room to room, and the Mimic that learns to
## call and comes to whoever picks up. After `--` a folder for pictures or `-`, and one part: `radios panel people learns
## visit voice often`.

const STEP := 0.1


func picture(called: String) -> void:
	if folder():
		await wait(0.6)
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder(), called])


func folder() -> String:
	var given := OS.get_cmdline_user_args()
	return given[0] if given and given[0] != "-" else ""


func part(called: String) -> bool:
	var given := OS.get_cmdline_user_args()
	return given.size() < 2 or called in given.slice(1)


func _ready() -> void:
	seed(7)
	SaveGame.file = "user://calls_test.save"
	SaveGame.forget(SaveGame.file)
	PixelLight.restless = 0.0
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.keys_work = false
	await wait(0.4)
	game.help.visible = false
	for one: String in ["radios", "panel", "people", "learns", "visit", "voice", "often"]:
		if part(one):
			await call("_" + one)
	print("%d WRONG in total: %d" % [bad, bad])
	get_tree().quit()


## The Mimic and the calls live on for so many seconds, or until something is true.
func live(seconds: float, done := Callable()) -> bool:
	var left := seconds
	while left > 0.0:
		game.mimic._process(STEP)
		game.room_calls._process(STEP)
		left -= STEP
		if done and done.call():
			return true
	return not done


## In its nest, awake, with nothing on its mind.
func put_it(where: String, x: float) -> void:
	var m := game.mimic
	m.set_process(false)
	game.room_calls.set_process(false)
	m.settle()
	m.calls.visit.is_on = false
	m.place = where
	m.x = x
	m.state = Mimic.State.LISTEN
	m._wait = 4.0
	m.sure = 0.0
	m.roused = 0.0
	m.calm = 0.0
	m.hunger.level = 0.2
	m._forget()
	game.clock.day = 2
	game.clock.hour = 20.0


func _radios() -> void:
	var rooms := Building.ROOMS.keys().filter(func(room: String) -> bool: return not room in RoomRadios.NEVER and not room.begins_with("machine_"))
	var with_one := []
	var bare := []
	for room: String in rooms:
		var place := game.place_called(Building.place(room))
		var radio := place.get_node_or_null("Radio") as Radio
		if radio:
			with_one.append(room)
			if not place.has_node("RadioSet") or not Rect2((place.get_node("RadioSet") as Sprite2D).position, Vector2(32, 27)).has_point(radio.position):
				bare.append(room + " (nothing to see)")
		elif RoomRadios.has_one(room):
			bare.append(room)
	print("      %d of %d rooms: %s" % [with_one.size(), rooms.size(), ", ".join(with_one)])
	check("most rooms have a radio, not all", with_one.size() > rooms.size() * 0.6 and with_one.size() < rooms.size())
	check("only the fullest have no place for it %s" % [bare], bare.size() <= 6)
	if folder():
		for room: String in ["apt_2501", "vending_22", "apt_2602", "apt_2107"]: # on a table, and on the floor
			await go(room, 300.0)
			game.survivor.place((game.level.get_node("Radio") as Node2D).position.x - 60.0)
			game.level.set_power(true)
			await picture("radio_" + room)
	await go("office_apartment", 900.0)
	var one := game.level.get_node("Radio") as Radio
	game.survivor.place(one.position.x - 30.0)
	var m := game.mimic
	put_it(Building.place("hall_24_south"), 300.0)
	one.work(game, Mimic.APARTMENT, 1.0)
	check("it is quiet with nothing near", not one.on)
	await picture("radio_home")
	m.place = Mimic.HALLWAY
	m.x = 400.0
	one.work(game, Mimic.APARTMENT, 1.0)
	check("off, it stays off with it near the door", not one.on and not one.haunted and Radio.that_wakes(game) == null)
	one._switch(true)
	one.work(game, Mimic.APARTMENT, 1.0)
	check("on, its dial turns red", one.on and one.haunted)
	await picture("radio_haunted")
	var intercom := RoomCalls.intercom_in(game.level)
	intercom.broken = false
	intercom.work(game, Mimic.APARTMENT, 1.0)
	check("the intercom says nothing about it", intercom.call_now == null and intercom.prompt() == "Call a room")
	check("it wakes a sleeper", Radio.that_wakes(game) == one)
	one.use(game)
	check("turned off it cannot, and that is held against us", not one.on and Radio.that_wakes(game) == null and Radio.silenced_here(game))
	one.silenced_at = -INF
	game.inventory.hands = [null, null]
	game.hauling.pick_up(fitting("radio"))
	check("it can be carried", game.hauling.carried == "radio" and first(Radio) == null)
	game.hauling.let_fall()
	check("and put down elsewhere", first(Radio) != null)
	m.leave()


func _panel() -> void:
	await go("office_apartment", 1500.0)
	game.mimic.leave()
	game.room_calls.set_process(true)
	var intercom := RoomCalls.intercom_in(game.level)
	intercom.broken = false
	game.survivor.place(intercom.position.x - 20.0)
	intercom.use(game)
	var panel := CallPanel.current(game)
	check("its keys come up", panel != null)
	await picture("panel")
	for key: String in ["9", "9", "9", "9"]:
		panel.press(key)
	check("no room has that number: " + panel.told, panel._call == null)
	var target := "apt_2504"
	RoomCalls.intercom_in(game.place_called(Building.place(target))).broken = true
	for key in "2504":
		panel.press(key)
	check("a broken one does not ring: " + panel.told, panel._call == null)
	RoomCalls.intercom_in(game.place_called(Building.place(target))).broken = false
	for key in "2504":
		panel.press(key)
	check("a whole one does", panel._call != null and game.room_calls.going.size() == 1)
	await wait(0.6)
	await picture("panel_calls")
	check("nobody picks up: ", await until(func() -> bool: return panel._call == null, 20.0) and panel.told == "Nobody picks up.")
	panel.press("NAVY")
	check("without soldiers nobody is on their line", panel.told == "Nobody on that line.")
	for key in "2504":
		panel.press(key)
	panel.close()
	check("walking off hangs up", game.room_calls.going.is_empty())


func _resident(room: String) -> Civilian:
	var one := game.alife.add({id = "calls_" + room, called = "Test Person", faction = "residents", place = Building.place(room), x = 700.0, brave = 0.9, home = room}) as Folk
	return one as Civilian


func _people() -> void:
	await go("office_apartment", 1500.0)
	put_it(Building.place("laundry_23"), 300.0)
	game.mimic.leave()
	var intercom := RoomCalls.intercom_in(game.level)
	intercom.broken = false
	game.survivor.place(intercom.position.x - 20.0)
	var folk := game.alife.add({id = "tester", called = "Test Person", faction = "residents", place = Building.place("apt_2502"), x = 700.0})
	folk.set_process(false)
	folk.place = Building.place("apt_2502")
	folk.does = Soldier.Does.GUARDS
	print("      %s" % Soldier.Does.keys()[folk.does])
	check("somebody in there can pick up", RoomCalls.can_talk(folk))
	await get_tree().process_frame
	intercom.use(game)
	var call: RoomCalls.Call
	for i in 20: # they do not always
		CallPanel.current(game).call_room("apt_2502")
		call = game.room_calls.going[0]
		if call.who:
			break
	check("they want to", call.who == folk)
	call.picks_in = 0.0
	game.room_calls._process(0.1)
	await wait(0.2)
	var talk := Conversation.current(game)
	check("and they are on the line", talk != null and talk._who == "Room 2502")
	await picture("resident")
	for i in 5:
		talk = Conversation.current(game)
		print("      %s" % " ".join(talk._says))
		var which: int = 0
		print("    > %s" % talk._answers[which])
		talk.pick(which)
	print("      %s" % " ".join(talk._says))
	check("they know now which room to call", folk.memory.get("knows_room", "") == "office_apartment" and folk.mind.opinions.of("player") > 0.0)
	talk.close()
	await wait(0.2)
	var theirs := game.room_calls.start(folk, folk.place, Mimic.APARTMENT)
	game.room_calls._process(0.1)
	check("they can call too", theirs != null and intercom.call_now != null and not intercom.call_now.is_false and intercom.prompt() == "Answer")
	await picture("rings")
	intercom.use(game)
	await wait(0.2)
	check("one can answer", Conversation.current(game) != null and "2502" in " ".join(Conversation.current(game)._says))
	Conversation.current(game).close()
	await wait(0.1)
	folk.mind.learn("calls", 1.0)
	check("whoever knows about it does not pick up", game.room_calls._who_picks_up(theirs) != folk)
	game.alife.remove(folk)


func _learns() -> void:
	await go("office_apartment", 1500.0)
	var m := game.mimic
	put_it(Building.place("laundry_23"), 300.0)
	m.abilities.clear()
	m.calls.heard = 0
	for one: Folk in game.alife.alive(): # so that nobody picks up
		one.mind.learn("calls", 1.0)
	for i in ItsCalls.HEARS:
		check("it does not know how yet (%d)" % i, not m.calls.knows_how()) if i in [0, ItsCalls.HEARS - 1] else null
		m.calls.hears_line(m.place, 400.0)
	check("having heard enough of them it does", m.calls.knows_how())
	m.calls.only = RoomCalls.rooms().filter(func(room: String) -> bool: # not those without power or an intercom that works
		return Building.is_apartment(room) and Building.place(room) != m.nest and game.room_calls.can_ring(Building.place(room))).slice(0, 3)
	m.calls.next_at = 0.0
	m.state = Mimic.State.LISTEN
	check("it goes to one near its nest", live(5.0, func() -> bool: return m.state == Mimic.State.CALL))
	check("and calls from there", live(90.0, func() -> bool: return m.calls.is_calling() and not game.room_calls.going.is_empty()))
	var tried := {}
	live(120.0, func() -> bool:
		for call: RoomCalls.Call in game.room_calls.going:
			tried[Building.short(call.to)] = true
		return m.state != Mimic.State.CALL)
	print("      it tried %s, then %s" % [", ".join(tried.keys()), Mimic.State.keys()[m.state]])
	check("one room after the other, and then it stops", tried.size() >= 2 and m.state != Mimic.State.CALL and game.room_calls.going.is_empty())
	check("nobody picked up, so it goes nowhere", not m.calls.visit.is_on)
	var had := game.building.live.duplicate()
	for on: int in had:
		game.building.live[on] = false
	game._mind_power()
	m.place = m.nest
	check("without power on any floor it cannot", not m.calls.begin())
	game.building.live = had
	game._mind_power()


## It calls, the survivor picks up, and it comes. `hides` in a closet or not.
func _gets_visit(again: bool) -> Dictionary:
	var m := game.mimic
	await go("office_apartment", 1500.0)
	put_it(Mimic.HALLWAY, 900.0)
	var intercom := RoomCalls.intercom_in(game.level)
	intercom.broken = false
	intercom.volume = 2
	game.survivor.place(intercom.position.x - 20.0)
	m.abilities["calls"] = 1
	m.calls._at = [Mimic.HALLWAY, 900.0]
	m.calls._began = true
	m.state = Mimic.State.CALL
	var call := game.room_calls.start(m, m.place, Mimic.APARTMENT)
	game.room_calls._process(0.1)
	check("its light is red", call != null and intercom.call_now != null and intercom.call_now.is_false)
	if not again:
		await picture("it_calls")
	await get_tree().process_frame
	intercom.use(game)
	await wait(0.2)
	var talk := Conversation.current(game)
	if not again:
		await picture("it_talks")
		print("      %s\n    > %s" % [" ".join(talk._says), talk._answers[0]])
		talk.pick(0)
		print("      %s" % " ".join(talk._says))
	talk.close()
	check("it knows the room", m.calls.visit.is_on and m.calls.visit.room == Mimic.APARTMENT and m.calls.visit.with_closets == again)
	# Into the closet, where it does not see them.
	var closet := game.level.get_children().filter(func(node: Node) -> bool: return node is Closet and not node.bare)[0] as Closet
	var inside := closet.leads_to
	var closet_at := closet.position.x
	game._enter(inside, "Inside")
	game.survivor.place(150.0)
	await wait(0.3)
	m.sure = 0.0
	m.roused = 0.0
	var seen := {spots = 0, opened = false, phases = [], door = false, left_by = "", caught = false, time = 0.0}
	var catches := func() -> void: seen.caught = true
	m.caught.connect(catches)
	live(400.0, func() -> bool:
		seen.time += STEP
		if m.state == Mimic.State.OPEN and absf(m.x - closet_at) < 40.0:
			seen.opened = true
		if m.state == Mimic.State.BANG:
			seen.door = true
		var phase := m.calls.visit.phase
		if not phase in seen.phases:
			seen.phases.append(phase)
			if phase == "search":
				seen.spots = m.calls.visit.spots.size()
		if Building.is_duct(m.place):
			seen.left_by = "vent"
		return seen.caught or m.place == inside or seen.left_by != "" or not m.calls.visit.is_on)
	m.caught.disconnect(catches)
	seen.place = m.place
	seen.inside = inside
	print("      %s" % [seen])
	return seen


func _visit() -> void:
	var m := game.mimic
	m.calls.answered = 0
	var first_time: Dictionary = await _gets_visit(false)
	check("it searches the whole room", first_time.phases == ["come", "search", "leave"] and first_time.spots >= 6)
	check("but not the closet", not first_time.opened and first_time.place != first_time.inside and not first_time.caught)
	check("and leaves through the vent", first_time.left_by == "vent")
	live(120.0)
	check("then it is somewhere else (%s)" % Building.short(m.place), m.place != Mimic.APARTMENT and not m.calls.visit.is_on)
	var kept := m.calls.to_save()
	m.calls.answered = 0
	m.calls.from_save(kept)
	check("that is saved", m.calls.answered == 1)
	var second: Dictionary = await _gets_visit(true)
	check("the second time it opens the closet", second.opened)
	check("and comes in after them", second.place == second.inside or second.caught)
	# Somebody under a table is found the first time already.
	m.calls.answered = 0
	m.leave()
	await go("office_apartment", 1100.0)
	put_it(Mimic.HALLWAY, 300.0)
	var table: Sprite2D
	for node in game.level.get_children():
		if node is Sprite2D and Cover.words_for(Hauling.picture_of(node)) != "":
			table = node
			break
	game.survivor.place(Hauling.box_of(table).get_center().x)
	await wait(0.2)
	Cover.begin(game, table)
	await wait(1.5)
	print("      hides at %s: %s %s" % [Hauling.picture_of(table), game.cover, game.cover and game.cover.hides()])
	m.calls.picked_up(Mimic.APARTMENT, 1500.0, "player")
	var found := live(300.0, func() -> bool: return m.state == Mimic.State.GRAB or not m.calls.visit.is_on) and m.state == Mimic.State.GRAB
	print("      %s, %s, %.0f px off, hides %s" % [Mimic.State.keys()[m.state], m.calls.visit.phase, m.gap(), game.cover != null])
	check("behind a sofa or under a table it looks", found)
	m.leave()


## Its voice on the line, as one of the soldiers and as itself.
func _voice() -> void:
	await go("office_apartment", 1500.0)
	var m := game.mimic
	put_it(Building.place("laundry_23"), 300.0)
	var intercom := RoomCalls.intercom_in(game.level)
	var before := game.factions.false_voices
	m.calls.knows_navy = true
	for i in 12:
		if game.factions.false_voices > before:
			break
		m.calls.visit.is_on = false
		CallTalk.new(game, m, "laundry_23", true).open(intercom)
		await wait(0.1)
		print("      %s" % " ".join(Conversation.current(game)._says))
		Conversation.current(game).close()
		await wait(0.1)
	check("having heard the soldiers it claims to be one, with a wrong hour", game.factions.false_voices > before)
	m.calls.knows_navy = false
	CallTalk.new(game, m, "laundry_23", false).open(intercom)
	await wait(0.1)
	var talk := Conversation.current(game)
	check("no name shows, only the room (%s)" % talk._who, talk._who == "Room 2305" or talk._who.begins_with("Room"))
	check("it does not know the room yet", not m.calls.visit.is_on)
	talk.pick(4)
	check("whoever tells it gets a visit", m.calls.visit.is_on)
	talk.close()


## How often the survivor's own room rings, by whom, in many days of calls.
func _often() -> void:
	var m := game.mimic
	put_it(Building.place("laundry_23"), 300.0)
	for known: float in [0.0, 1.0]:
		m.home_known = known
		var hits := 0
		var hour := 0.0
		m.calls.called = {}
		while hour < 24.0 * 200.0:
			hour += randf_range(ItsCalls.EVERY.x, ItsCalls.EVERY.y)
			for room: String in m.calls.called.keys():
				m.calls.called[room] -= 0.0
			var rooms := m.calls.pick_rooms()
			if fposmod(hour, 24.0) > 7.0 and fposmod(hour, 24.0) < 19.0: # it sleeps
				continue
			hits += int("office_apartment" in rooms)
		print("      home known %.0f: it calls there %.2f times a day" % [known, hits / 200.0])
		check("not all the time and not never", hits / 200.0 > 0.1 and hits / 200.0 < 2.5)
