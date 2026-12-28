extends "res://dev/hunted.gd"
## Development only: a ringing intercom is loud, shows, wakes people who sleep near it, and ends the survivor's sleep, whoever
## calls. After `--`: a folder for pictures.
var home: Intercom


func _ready() -> void:
	seed(5)
	SaveGame.file = "user://rings_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.keys_work = false
	game.help.visible = false
	await wait(0.5)
	game.clock.running = false
	for one: Node in [game.squad, game.mimic, game.alife, game.converts]:
		one.set_process(false)
	home = RoomCalls.intercom_in(game.level)
	home.broken = false
	game.building.camp = true
	game.level.set_power(true)
	await _loud()
	await _people()
	await _soldiers_call()
	await _wakes_me()
	print("WRONG in total: ", bad)
	get_tree().quit()


func _put(called: String, room: String, x: float) -> Folk:
	var one := game.alife.add({id = called, called = called, faction = "residents", place = Building.place(room), x = x})
	one.set_process(false)
	one.enter(Building.place(room), x)
	one.does = Soldier.Does.SLEEPS
	return one


func _loud() -> void:
	var here := game.level.scene_file_path
	game.survivor.place(home.position.x - 20.0)
	await wait(0.3)
	game.heard.all.clear()
	Intercom.ring_out(game, here, home.position.x, 2)
	var one: HeardSounds.Sound = game.heard.all[-1] if game.heard.all else null
	check("it has a line, also right beside me", one != null and one.words == "An intercom rings" and one.x == home.position.x)
	check("which does not say who calls", one != null and one.where == "")
	await wait(0.4)
	await picture("ring_line")
	var told := [0.0]
	game.heard.all.clear()
	Intercom.ring_out(game, here, home.position.x, 2, true)
	check("one by the Mimic looks the same", game.heard.all.size() == 1 and game.heard.all[-1].words == "An intercom rings")
	check("louder than before (%.2f, was 0.50)" % Intercom.RINGS[2], Intercom.RINGS[2] > 0.7 and told[0] == 0.0)
	var m := game.mimic
	m.state = Mimic.State.ROAM
	m.place = Building.place(Building.ROOMS.office_apartment[1])
	m.x = float(Building.ROOMS.office_apartment[2]) + 100.0
	m.sounds.clear()
	Intercom.ring_out(game, here, home.position.x, 2)
	check("the Mimic outside hears it", not m.sounds.is_empty())
	m.state = Mimic.State.AWAY


func _people() -> void:
	var near := _put("near", "office_apartment", home.position.x - 200.0)
	var far := _put("far", "hall_24_south", 500.0)
	Intercom.ring_out(game, game.level.scene_file_path, home.position.x, 2)
	check("who sleeps near it wakes up", near.does == Soldier.Does.STANDS)
	check("who sleeps on another floor does not", far.does == Soldier.Does.SLEEPS)
	near.start(Soldier.Does.SLEEPS)
	check("they stay up for a while", near.does != Soldier.Does.SLEEPS)
	game.clock.advance(RoomCalls.UP_FOR + 0.01)
	near.start(Soldier.Does.SLEEPS)
	check("and lie down again later", near.does == Soldier.Does.SLEEPS)
	home.volume = 1
	near.x = home.position.x - 200.0
	Intercom.ring_out(game, game.level.scene_file_path, home.position.x, 1)
	check("turned low it lets them sleep", near.does == Soldier.Does.SLEEPS)
	home.volume = 2
	near.enter(Building.place("hall_24_south"), 700.0)


func _army() -> SealedDoorEvent:
	return game.factions.event("sealed_door")


## The soldiers sit in the camp with the power on.
func _camp(on: bool) -> void:
	_army().is_running = on
	game.squad.task = Squad.Task.CAMP if on else Squad.Task.AWAY
	game.squad._generator().running = on


func _soldiers_call() -> void:
	_camp(true)
	if not _army().is_listening():
		check("the soldiers can call", false)
		return
	game.heard.all.clear()
	var before := game.speech.history.size()
	check("the soldiers call", _army().call_now())
	await wait(0.5)
	check("it rings first", game.heard.all.any(func(it: HeardSounds.Sound) -> bool: return it.words == "An intercom rings") and not _spoke(before))
	check("and then they speak", await until(func() -> bool: return _spoke(before), 5.0))
	await wait(0.5)
	await picture("ring_words")
	check("it can still be answered", home.call_now != null)
	home.stop_ringing()


func _spoke(from: int) -> bool:
	return game.speech.history.slice(from).any(func(it: Speech.Heard) -> bool: return it.name == "Intercom")


func _slept(hours: float) -> float:
	game.survivor.place(home.position.x - 150.0)
	home.stop_ringing()
	var began := game.traces.now()
	await game.sleep(hours)
	return game.traces.now() - began


func _wakes_me() -> void:
	var calls := game.room_calls
	_army()._next_call = game.traces.now() + 1.0
	game.heard.all.clear()
	var slept := await _slept(6.0)
	check("a call of the soldiers ends my sleep (%.2f h)" % slept, absf(slept - 1.0) < 0.1 and game.thought.text == "The intercom. Somebody is calling.")
	check("with the ring in the list, and it still waits", home.call_now != null and game.heard.all.any(func(it: HeardSounds.Sound) -> bool: return it.words == "An intercom rings"))
	await picture("ring_wakes")
	_army()._next_call = game.traces.now() + 1.0
	slept = await _slept(5.0)
	check("they let me sleep the second time (%.2f h)" % slept, slept > 4.9)
	calls._army_woke_at = -INF
	home.volume = 0
	slept = await _slept(3.0)
	check("turned off, nothing wakes me (%.2f h)" % slept, slept > 2.9)
	home.volume = 2
	_camp(false)
	var next := {after = 1.0, by = _army()}
	check("nobody rings who has gone", not calls.ring_for_sleeper(next) and calls.next_that_wakes(5.0).is_empty())
	calls._no_wake_until = -INF
	game.mimic.state = Mimic.State.ROAM
	game.mimic.calls.learn()
	game.mimic.calls.next_at = game.traces.now() + 0.5
	var chosen := 0
	for i in 60:
		if calls.next_that_wakes(6.0).get("by") == game.mimic:
			chosen += 1
	print("      the Mimic picks my room in ", chosen, " of 60 nights in which it calls")
	check("the Mimic can wake me, not every time", chosen > 0 and chosen < 60)
	game.mimic.set_process(true)
	var rang := calls.ring_for_sleeper({after = 0.5, by = game.mimic})
	check("and then it stands at an intercom", rang)
	if rang:
		check("its ring comes through", await until(func() -> bool: return home.call_now != null, 3.0))
	home.stop_ringing()
	game.mimic.state = Mimic.State.AWAY
	game.mimic.set_process(false)
