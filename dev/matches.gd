extends "res://dev/company.gd"
## Development only: how fights between the thing and residents end, for the balance. After `--`: how many fights of each kind, and a part of a kind's name for only that.
## `dev/duels` does the same with the soldiers and `dev/police duels` with the officers.

const LONGEST := 90.0
const KINDS := {
	"one, bare hands": [{}],
	"one, a pistol": [{gun = "p12", rounds = 24}],
	"one, a shotgun": [{gun = "shotgun", rounds = 12}],
	"two, bare hands": [{}, {}],
	"two, pistols": [{gun = "p12", rounds = 24}, {gun = "p12", rounds = 24}],
	"three, one shotgun": [{gun = "shotgun", rounds = 12}, {}, {}],
}


func _ready() -> void:
	SaveGame.file = "user://matches_test.save"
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
	var asks := OS.get_cmdline_user_args()
	var fights := int(asks[0]) if asks else 10
	for kind: String in KINDS:
		if asks.size() > 1 and not asks[1] in kind:
			continue
		var dead := 0
		var hits := 0.0
		var flees := 0
		var wiped := 0
		var lasts := 0.0
		var shoot := 0
		for i in fights:
			seed(500 + i)
			await _fresh()
			var how := _match(KINDS[kind], i)
			dead += how.dead
			hits += how.took
			flees += int(how.flees)
			wiped += int(how.dead == KINDS[kind].size())
			lasts += how.lasts
			shoot += int(how.shoots)
		print("RESULT %-20s %d fights: somebody shoots in %d, it leaves hurt %d, kills all %d, %.2f of %d dead on average, it takes %.0f%% of what it bears, %.0f s" % [
			kind, fights, shoot, flees, wiped, dead / float(fights), KINDS[kind].size(), 100.0 * hits / fights, lasts / fights])
	get_tree().quit()


func _match(who: Array, turn: int) -> Dictionary:
	mimic.abilities = {}
	mimic.wounds = 0.0
	mimic.wounds_bears = mimic._toughness()
	mimic._beaten = false
	mimic.hurt_until = 0.0
	mimic._angry_at_men = 0.0
	game.clock.day = 3
	var all := []
	for i in who.size():
		var one := one_who("settles", HALL, 700.0 + 50.0 * i, who[i].merged({brave = 0.6}))
		one.facing = -1.0
		one.set_light(true)
		all.append(one)
	see_each_other(all)
	it_at(HALL, 700.0 - (420.0 if turn % 2 else 220.0), Mimic.State.ROAM)
	mimic.senses.be_told(all[0].id_of(), all[0].place, all[0].x)
	mimic.attack_men()
	var flees := [false]
	var shoots := [false]
	mimic.grab.stop()
	var lasts := live(LONGEST, func() -> bool:
		mimic.grab.run(STEP) # it does that with every drawn picture, and nobody dies of its grip without it
		shoots[0] = shoots[0] or all.any(func(one: Civilian) -> bool: return is_instance_valid(one) and one.does == Soldier.Does.SHOOTS)
		flees[0] = mimic.is_hurt() or mimic.state == Mimic.State.WITHDRAW
		return flees[0] or not all.any(func(one: Civilian) -> bool: return is_instance_valid(one) and one.is_out()) or all.all(func(one: Civilian) -> bool: return one.place != mimic.place and mimic.state == Mimic.State.ROAM), true)
	var dead := all.filter(func(one: Civilian) -> bool: return not is_instance_valid(one) or not one.is_out() or one.does in [Soldier.Does.DOWN, Soldier.Does.DEAD] or mimic.grab.is_deadly() and mimic.grab.has(one)).size()
	return {dead = dead, flees = flees[0], shoots = shoots[0], took = 1.0 if flees[0] else mimic.wounds / mimic.wounds_bears, lasts = lasts}
