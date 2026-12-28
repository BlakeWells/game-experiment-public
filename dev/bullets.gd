extends "res://dev/soldiers.gd"
## Development only: bullets that fly, and what they leave. After `--`: "rate" for how many go home from how far, or a
## folder for pictures, or nothing for the checks.

const HALL := "hall_26_north"
var bullets: Bullets


func _ready() -> void:
	SaveGame.file = "user://bullets_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	bullets = game.bullets
	await wait(0.4)
	seed(4)
	game.clock.running = false
	for one: Node in [squad, game.flight, game.factions, mimic]:
		one.set_process(false)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	if what == "rate":
		_rate()
	elif what:
		await _show_it(what)
	else:
		_people()
		_things()
		_blood()
		_keeps()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func stand(x: float, it_at: float) -> Soldier:
	back_to_life()
	at(7, 12.0)
	squad._go(Squad.Task.SEARCH)
	for i in 2:
		squad.men[i].enter(Building.place(HALL), x if i == 0 else 60.0)
		squad.men[i].start(Soldier.Does.AIMS)
	squad.men[0].facing = signf(it_at - x)
	mimic.settle()
	mimic.place = Building.place(HALL)
	mimic.x = it_at
	mimic.state = Mimic.State.ROAM
	bullets.clear()
	return squad.men[0]


func fly(seconds := 1.0) -> void:
	for i in int(seconds / STEP):
		bullets.update(STEP)


func _rate() -> void:
	for gap: float in [60.0, 120.0, 200.0, 320.0, 480.0, 640.0]:
		for lit: bool in [false, true]:
			var man := stand(1650.0 - gap, 1650.0)
			var hits := [0]
			var count := func(what: Object, _p: String, _a: Vector2, _b: Object) -> void: hits[0] += 1 if what == mimic else 0
			bullets.landed.connect(count)
			for i in 100:
				mimic.x = 1650.0
				mimic.wounds = 0.0
				mimic.state = Mimic.State.ROAM
				bullets.fire_at(man, man.place, squad.muzzle_of(man), mimic, "mp5", 3, Squad.LIT_HELPS if lit else 1.0)
				bullets.flying.map(func(one: Dictionary) -> void: one.waits = 0.0)
				fly(0.3)
			bullets.landed.disconnect(count)
			var before := lerpf(0.46, 0.17, gap / 640.0) + (0.08 if lit else 0.0)
			print("      %4d px %s: %.2f, before %.2f" % [gap, "lit " if lit else "dark", hits[0] / 300.0, before])


func _people() -> void:
	var man := stand(500.0, 800.0)
	check("a steady line ends in the mimic", bullets.first_in_line(man, man.place, squad.muzzle_of(man), Vector2(1, 0)) == mimic)
	check("but not behind him", not bullets.first_in_line(man, man.place, squad.muzzle_of(man), Vector2(-1, 0)) is Mimic)
	var before := mimic.wounds
	bullets.fire(man, man.place, squad.muzzle_of(man), Vector2(800, 220), "mp5", 3, 1.0, true)
	check("nothing happens before they get there", mimic.wounds == before and bullets.flying.size() == 3)
	fly()
	check("then three bullets are in it", mimic.wounds > before + 2.0 and bullets.flying.is_empty())
	var other := squad.men[1]
	other.enter(man.place, 560.0)
	other.kneels = true
	check("over the head of the one who kneels in front", bullets.first_in_line(man, man.place, squad.muzzle_of(man), Vector2(1, 0)) == mimic)
	other.enter(man.place, 700.0)
	other.kneels = false
	check("and past one of theirs far off in the line", bullets.first_in_line(man, man.place, squad.muzzle_of(man), Vector2(1, 0)) == mimic)
	var health: float = other.needs.levels.health
	bullets.fire(man, man.place, squad.muzzle_of(man), Vector2(700, 220), "mp5", 1, 1.0, true)
	fly()
	check("who is not hurt by it", other.needs.levels.health == health and other in squad.men)
	for gap: float in [3.0, 15.0, 38.0]: # nearer than the end of the barrel, on either side, and past him in the middle of a burst. Two of three: a hit may push it further away behind him
		for side: float in [1.0, -1.0]:
			man = stand(500.0, 500.0 + side * gap)
			before = mimic.wounds
			bullets.fire_at(man, man.place, squad.muzzle_of(man), mimic, "mp5", 3)
			bullets.update(STEP)
			mimic.x = 500.0 - side * gap
			fly()
			check("on top of him, %d px %s, nothing misses it" % [gap, "right" if side > 0.0 else "left"], mimic.wounds > before + 2.8)
	mimic.state = Mimic.State.AWAY


func _things() -> void:
	var man := stand(500.0, 1700.0)
	mimic.state = Mimic.State.AWAY
	var here: Dictionary = bullets.scars.in_place(man.place)
	var holes: int = here.hole.size() + here.crack.size()
	for i in 40:
		bullets.fire(man, man.place, squad.muzzle_of(man), Vector2(1100, 200), "mp5", 3)
	fly(4.0)
	print("      %d holes, %d cracks, %d brass" % [here.hole.size(), here.crack.size(), here.brass.size()])
	check("those that miss end up in the wall", here.hole.size() + here.crack.size() > holes + 5)
	check("brass lies around", here.brass.size() > 5)
	check("somebody can tell when that was", absf(bullets.scars.fight_in(man.place) - game.traces.now()) < 0.1)
	var level := game.place_called(man.place)
	var lamp := level.get_node("Lamp2Light") as PixelLight
	bullets.scars.hit_ceiling(man.place, Vector2(lamp.position.x + 5.0, level.ceiling))
	lamp.switched_on = true
	check("a lamp that was hit never burns again", lamp.broken and lamp.current_energy() == 0.0)
	man.enter(Building.place("office_apartment"), 0.0)
	var room := game.place_called(man.place)
	var door: SideDoor
	for node in room.get_children():
		if node is SideDoor and door == null and not node is Gate and node.sturdy > 0:
			door = node
	door.is_open = false
	door.amount = 0.0
	man.x = door.middle() - 200.0
	man.facing = 1.0
	check("a shut door stops them", bullets.first_in_line(man, man.place, squad.muzzle_of(man), Vector2(1, 0)) == door)
	for i in door.sturdy * Bullets.DOOR_TAKES:
		bullets.fire(man, man.place, squad.muzzle_of(man), Vector2(door.middle() + 50.0, 210), "mp5", 1, 1.0, true)
	fly()
	check("until it falls apart", door.broken)


func _blood() -> void:
	var man := stand(500.0, 800.0)
	var scars := bullets.scars
	scars.all.clear()
	scars._pictures.clear()
	var here: Array = scars.in_place(man.place).blood
	for i in 40:
		mimic.wounds = 0.0
		mimic.state = Mimic.State.ROAM
		bullets.fire(man, man.place, squad.muzzle_of(man), Vector2(mimic.x, 220), "mp5", 3, 1.0, true)
		fly()
	print("      %d stains from 120 bullets in it" % here.size())
	check("shots leave blood, but not one for each", here.size() > 0 and here.size() < Scars.MOST.blood and here.all(func(one: Array) -> bool: return one[6]))
	mimic.state = Mimic.State.AWAY
	mimic.place = ""
	var before := here.size()
	Fallen.leave(game, squad.men[1])
	check("a death leaves a pool and more on the wall", here.size() == before + 2 and here[-1][3] == "pool" and here[-2][3] == "shot")
	for i in 400:
		scars.bleed(man.place, 100.0 + i * 3.6, 1.0)
	check("never more than %d in one place, and the death stays" % Scars.MOST.blood, here.size() == Scars.MOST.blood and here.any(func(one: Array) -> bool: return one[3] == "pool"))
	var on_roof := Building.place("roof")
	scars.died(on_roof, 700.0, 1.0)
	check("outside only on the floor", scars.in_place(on_roof).blood.map(func(one: Array) -> String: return one[3]) == ["pool"])
	var was := here.duplicate(true)
	scars.from_save(bytes_to_var(var_to_bytes(scars.to_save())))
	check("it is saved", scars.in_place(man.place).blood.size() == was.size() and scars.in_place(man.place).blood[-1][3] == was[-1][3])
	print("      %d bytes in the save for a full place" % var_to_bytes(was).size())
	scars.from_save({man.place: {hole = [], crack = [], brass = [], lamps = []}})
	scars.bleed(man.place, 300.0, 1.0)
	check("saves from before that still work", scars.in_place(man.place).has("blood"))
	scars.in_place(man.place).lamps.append("Lamp2Light")


func _keeps() -> void:
	var kept: Dictionary = bullets.scars.to_save()
	var lamps: int = kept[Building.place(HALL)].lamps.size()
	bullets.scars.from_save(kept)
	check("it is all still there after loading", lamps >= 1 and bullets.scars.in_place(Building.place(HALL)).hole.size() == kept[Building.place(HALL)].hole.size())


func _show_it(to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	stand(1290.0, 850.0)
	bullets.scars.died(Building.place(HALL), 1120.0, -1.0)
	bullets.scars.died(Building.place(HALL), 1330.0, 1.0, true)
	for i in 12:
		bullets.scars.bleed(Building.place(HALL), 1000.0 + i * 8.0, -1.0)
		bullets.scars.bleed(Building.place(HALL), 1420.0 + i * 8.0, -1.0, true)
	game._enter(Building.place(HALL), "FromLeft")
	game.survivor.place(1400.0)
	game.survivor.facing = -1.0
	game.building.live[26] = true
	game.level.set_power(true)
	squad.set_process(true)
	mimic.set_process(false)
	squad.men[1].enter(Building.place(HALL), 1240.0)
	squad._go(Squad.Task.CONTACT)
	mimic._angry_at_men = 60.0
	for i in 14:
		mimic.x = 850.0
		mimic.wounds = 0.0
		mimic._show()
		await wait(0.33)
		if i in [3, 13]:
			get_viewport().get_texture().get_image().save_png("%s/%d.png" % [to, i])
