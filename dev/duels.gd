extends "res://dev/soldiers.gd"
## Development only: how fights between the thing and the two soldiers end, for the balance. Give a folder, a number to
## start the dice with, how many fights, and how much health the soldiers begin with (1). By turns it is noon and night, in halls and on the stairs.
## TEAM=conner or TEAM=james in the environment: that one with the two privates who come along after a loss, in place of
## the first two. GRIEF=1 as well: that one saw the other one die, see Trauma.

const HALLS := ["hall_26_north", "hall_24_south", "stairs_25", "hall_24_south"]
const LONGEST := 100.0

var _lost := 0


func _ready() -> void:
	SaveGame.file = "user://duels_test.save"
	var args := OS.get_cmdline_user_args()
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0 # a lamp that dims for a moment would stay dim, as no frame passes in here
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	await wait(0.4)
	game.clock.running = false
	for one: Node in [squad, game.flight, game.factions, mimic]:
		one.set_process(false)
	if OS.has_environment("TEAM"):
		squad._musters(4)
		squad._all = squad._all.filter(func(man: Soldier) -> bool: return man.look == OS.get_environment("TEAM") or man.look.begins_with("private_"))
		squad.men = squad._all.duplicate()
	seed(int(args[1]) if args.size() > 1 else 1)
	var ends := {"monster": 0, "soldiers": 0, "nobody": 0, "men lost": 0}
	for turn in (int(args[2]) if args.size() > 2 else 8):
		var how: String = await _fight(HALLS[turn % 4], 12.0 if turn % 8 < 4 else 23.0)
		ends[how] += 1
		ends["men lost"] += _lost
	print("RESULT ", ends)
	get_tree().quit()


func _fight(hall: String, hour: float) -> String:
	mimic.abilities = {}
	mimic.wounds = 0.0
	mimic.wounds_bears = mimic._toughness()
	mimic._beaten = false
	mimic._broke_off = false
	mimic.hurt_until = 0.0
	mimic._angry_at_men = 0.0
	mimic._with_men = 0.0
	back_to_life()
	squad.last_man.from_save({})
	squad.leaves_for_good = false
	open_stairs()
	mimic.settle()
	at(8, hour)
	for man in squad.men:
		man.needs.levels.health = float(OS.get_cmdline_user_args()[3]) if OS.get_cmdline_user_args().size() > 3 else 1.0
		man.mind.trauma.all.clear()
		if OS.has_environment("GRIEF") and not man.look.begins_with("private_"):
			man.mind.trauma.loses("james" if man.look == "conner" else "conner", "saw", Building.place("hall_26_north"))
		man.needs.levels.sanity = 0.9
	squad._rest_until = 0.0
	mimic.place = Building.place("hall_24_east")
	run(0.1)
	run(40.0, func() -> bool: return squad.task == Squad.Task.SEARCH)
	for i in squad.men.size():
		squad.men[-1 - i].enter(Building.place(hall), 760.0 + i * 60.0)
	mimic.place = Building.place(hall)
	mimic.x = 300.0
	mimic.state = Mimic.State.ROAM
	mimic.hear(mimic.place, 760.0, 1.0)
	var men := squad.men.duplicate()
	var gone := 0.0
	var how := "nobody"
	while gone < LONGEST:
		gone += run(0.05)
		if mimic.is_hurt() or mimic.state == Mimic.State.WITHDRAW:
			how = "soldiers"
			break
		if men.all(func(man: Soldier) -> bool: return _is_down(man)) or squad.task == Squad.Task.AWAY:
			how = "monster"
			break
	_lost = men.filter(_is_down).size()
	print("   %s %d h: %s after %d s, it has %d of %d left, men %s, sanity %s, %s" % [hall, hour, how, gone, mimic.bears_now().x, mimic.bears_now().y, men.map(func(man: Soldier) -> String: return "down" if _is_down(man) else "%d%%" % (man.needs.levels.health * 100.0)), men.map(func(man: Soldier) -> int: return roundi(man.needs.levels.sanity * 100.0)), Squad.Task.keys()[squad.task]])
	await get_tree().process_frame
	return how


func _is_down(man: Soldier) -> bool:
	return man.does in [Soldier.Does.DOWN, Soldier.Does.DEAD]
