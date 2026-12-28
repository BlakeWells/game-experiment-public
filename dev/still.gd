extends "res://dev/residents_saved.gd"
## Development only: whoever draws blood, looks at a sample or holds out an arm stays where they are. Afterwards everybody waits
## at the checkpoint, see Rescue. After `--`: a part to run only that, or a folder for pictures.

const BUSY := [Soldier.Does.DRAWS, Soldier.Does.TESTS]


func _parts() -> Array:
	return ["draws", "trail", "stays", "alone_rule", "craft"]


## Counts the steps in which somebody moved while they were at it, and says who it was.
func _watched(seconds: float) -> Dictionary:
	var got := {moved = 0, drew = 0, who = {}}
	var gone := 0.0
	while gone < seconds:
		var was := {}
		for who: Soldier in squad.everybody() + squad.rescue.people():
			was[who] = [who.x, who.place, _is_at_it(who), who.does]
		goes(STEP)
		gone += STEP
		for who: Soldier in was:
			if not _is_at_it(who):
				continue
			got.drew += 1
			if was[who][2] and (who.place != was[who][1] or absf(who.x - was[who][0]) > 0.01):
				got.moved += 1
				var key := "%s %s by %.1f in %s" % [who.look if not who is Civilian else "one", Soldier.Does.keys()[who.does], who.x - was[who][0], Squad.Task.keys()[squad.task]]
				got.who[key] = got.who.get(key, 0) + 1
	return got


func _is_at_it(who: Soldier) -> bool:
	return who.does in BUSY or who is Civilian and who.pose == "gives_arm"


func _brings(count: int) -> void:
	for i in count:
		var next := put("more_%d" % i, "survivors", CAMP, 820.0 + 50.0 * i, {name = "Sam Reed", room = "2403", does = "settles", home = "", pack = ["water"], sleeps = [23.0, 5.0], loud = 0.2, careful = 0.2, temper = 0.3, papers = true}) as Civilian
		squad.rescue._take_along(next, conner)


## Rynn is dead, and Wells has the kit or not.
func _alone(has_kit := true) -> void:
	squad.fallen.append({look = "james", called = "HM1 James Rynn"})
	squad.men.erase(james)
	james.does = Soldier.Does.DEAD
	james.enter(Squad.ROOF, 100.0)
	if has_kit:
		squad.test_kit.give_to(conner)
	else:
		squad.test_kit._lose({})
	squad.last_man.count(james)


func _draws() -> void:
	for how: String in ["both", "scouts", "alone", "no kit"]:
		for turn in 3:
			seed(turn * 7 + 1)
			_set_up()
			squad.rescue._take_along(one, conner)
			_brings(3)
			if how in ["alone", "no kit"]:
				_alone(how == "alone")
			if how != "both":
				squad.sweep._next_at = 0.0
			var got := _watched(150.0)
			print("      %s %d: %d steps at it, moved in %d %s" % [how, turn, got.drew, got.moved, got.who])
			check("nobody moves", got.drew > 0 and got.moved == 0)


## Tracks of the Mimic beside the one who has the needle: first the test.
func _trail() -> void:
	for turn in 4:
		seed(turn)
		_set_up()
		squad.rescue._take_along(one, conner)
		_alone()
		goes(60.0, func() -> bool: return conner.does in BUSY)
		var place := Building.place(CAMP)
		squad.leads.now = {place = place, x = conner.x + 500.0, kind = "prints", side = 1.0, at = game.traces.now(), who = "it"}
		var got := _watched(9.0)
		print("      %d steps at it, moved in %d %s" % [got.drew, got.moved, got.who])
		check("whoever has the needle follows no trail", got.drew > 20 and got.moved == 0 and not squad.leads.is_on())


## Two men, and Wells goes out: everybody else stays.
func _stays() -> void:
	_set_up()
	squad.rescue._take_along(one, conner)
	_brings(3)
	goes(20.0)
	var out := func(who: String) -> int:
		var away := 0
		for next: Folk in squad.rescue.people():
			away += int(next.place != Building.place(CAMP))
		print("      %s: Wells in %s, %d of %d not in the camp" % [who, Building.short(conner.place), away, squad.rescue.people().size()])
		return away
	squad.sweep._next_at = 0.0
	check("Wells goes to work", goes(400.0, func() -> bool: return conner.place != Building.place(CAMP)))
	goes(60.0)
	check("and they stay in the camp", out.call("work") == 0)
	check("because he said so", squad.rescue._has_told)
	_set_up()
	squad.rescue._take_along(one, conner)
	_brings(3)
	goes(200.0, func() -> bool: return sampled())
	goes(5.0)
	var hall := Building.place("hall_26_west")
	check("he may go after its tracks", squad.leads.go_to(hall, 600.0, "prints", "it") or squad.leads.is_on())
	goes(200.0, func() -> bool: return conner.place == hall)
	check("alone", conner.place == hall and out.call("trail") == 0)
	# found in another hall of the floor
	_set_up("hall_26_west", 500.0)
	james.enter(Building.place(CAMP), 700.0)
	squad.sweep.solo = true
	squad.task = Squad.Task.SEARCH
	squad._doors_left = 1
	squad.rescue._goes_with(one, conner)
	check("whoever is found walks to the camp by themselves", goes(120.0, func() -> bool: return one.place == Building.place(CAMP)))


## Only one is left, and he has people with him.
func _alone_rule() -> void:
	_set_up()
	squad.rescue._take_along(one, conner)
	_brings(3)
	_alone()
	squad.sweep._next_at = 0.0
	print("      ", squad.objectives.all())
	check("he scouts nothing and knocks nowhere", squad.objectives.all().all(func(job: Dictionary) -> bool: return job.what == "power"))
	check("and follows no trail", not squad.leads.go_to(Building.place("hall_26_west"), 600.0, "prints", "it"))
	goes(240.0)
	check("he stays with them", conner.place == Building.place(CAMP) or squad.rescue.walks_up(conner))
	squad.rescue.with.clear()
	check("without them he goes on", squad.objectives.all().any(func(job: Dictionary) -> bool: return job.what != "power"))
	_set_up("hall_26_west", 500.0)
	_alone()
	squad._go(Squad.Task.SEARCH)
	squad._doors_left = 3
	squad.rescue._goes_with(one, conner)
	check("on his way from door to door he brings them to the camp", goes(200.0, func() -> bool: return conner.place == Building.place(CAMP) and one.place == Building.place(CAMP)) and squad._doors_left == 0)


func _craft() -> void:
	_set_up()
	squad.rescue._take_along(one, conner)
	check("not clean, not up", squad.rescue.waits(one) and not squad.rescue.may_go_up(one))
	for man: Soldier in [james, conner]:
		man.enter(Squad.ROOF, squad.door_x() - 300.0)
	squad._go(Squad.Task.POST)
	goes(60.0)
	check("while they are on the roof they wait below", one.place == Building.place(CAMP))
	var cop := put("test_cop", "police", CAMP, 500.0, {name = "Officer Test", does = "patrols", home = "", pack = []})
	cop.enter(Squad.ROOF, squad.door_x() - 200.0)
	squad.rescue.takes_officer(cop as Officer)
	squad._go(Squad.Task.BOARD)
	var called := cop.called
	goes(3.0)
	check("police do not get in without a test", not called in squad.rescue.flown)
	check("they get a strip at the door", goes(30.0, func() -> bool: return called in squad.rescue.flown))
	var late := put("late", "survivors", CAMP, 500.0, {name = "Ann Late", room = "2403", does = "settles", home = "", pack = [], papers = true}) as Civilian
	late.memory.was_held = true
	late.enter(Squad.ROOF, squad.door_x())
	for i in int(8.0 / STEP):
		squad.rescue.proves(late, STEP)
	check("whoever it held is found out there", squad.rescue.is_infected(late) and not squad.rescue.may_go_up(late))
