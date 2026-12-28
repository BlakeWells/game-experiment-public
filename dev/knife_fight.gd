extends "res://dev/civilians.gd"
## Development only: one resident goes for another with a knife. After `--`: a part to run only that, or "often" to count how
## such fights end.

const FIGHTS := ["cannot", "odds", "tempted", "stabs", "misses", "defends", "lets_go", "me", "bleeds", "yells", "bandage", "medic", "hours", "kept", "unseen", "often"]
const NAMES := ["angry", "other"]


func _ready() -> void:
	SaveGame.file = "user://knife_fight_test.save"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4711}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	get_window().unfocusable = true
	squad = game.squad
	mimic = game.mimic
	alife = game.alife
	await wait(0.4)
	game.clock.running = false
	for one: Node in [squad, game.flight, game.factions, mimic, alife]:
		one.set_process(false)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	for part: String in FIGHTS:
		if what == "" or what == part:
			seed(11)
			_clear_all()
			game.clock.hour = 10.0
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## Two who stand in front of each other in the hall.
func two(first := {}, second := {}, gap := 90.0) -> Array:
	_clear_all()
	game.clock.hour = 10.0
	var one := one_who("settles", HALL, 700.0, {pack = ["kitchen_knife"], brave = 0.7, temper = 0.8, light = true}.merged(first, true), "apt_2405")
	var other := one_who("settles", HALL, 700.0 + gap, {brave = 0.5}.merged(second, true), "apt_2403")
	one.facing = 1.0
	other.facing = -1.0
	for each: Civilian in [one, other]:
		each.needs.levels.health = 1.0
	one.mind.senses.be_told(other.id_of(), other.place, other.x, 1.0)
	other.mind.senses.be_told(one.id_of(), one.place, one.x, 1.0)
	return [one, other]


func is_down(who: Civilian) -> bool:
	return who.does in [Soldier.Does.DOWN, Soldier.Does.DEAD]


func _cannot() -> void:
	var both := two({pack = []})
	check("without a blade nobody attacks", not both[0].turn_on(both[1]) and not both[0].would_turn_on(both[1], 1.0))
	both = two()
	both[1].enter(Building.place("hall_24_north"), 300.0)
	check("nor somebody who is not there", not both[0].turn_on(both[1]))


func _odds() -> void:
	var times := func(one: Civilian, other: Civilian, anger: float) -> int: return range(1000).filter(func(_i: int) -> bool: return one.would_turn_on(other, anger)).size()
	var both := two()
	var hot: int = times.call(both[0], both[1], 1.0)
	var mild: int = times.call(both[0], both[1], 0.4)
	both = two({temper = 0.3})
	var calm: int = times.call(both[0], both[1], 1.0)
	check("the angrier and the hotter tempered, the more often (%d, %d, %d of 1000)" % [hot, mild, calm], hot > 180 and mild < 80 and calm < hot * 0.7 and calm > 0)
	check("and even the worst argument rarely ends like that", hot < 320)
	both[0].mind.opinions.remember("fed", both[1].id_of())
	check("never somebody they like", times.call(both[0], both[1], 1.0) == 0)


func _tempted() -> void:
	var times := func(one: Civilian, other: Civilian) -> int: return range(3000).filter(func(_i: int) -> bool: return one.would_rob(other)).size()
	var both := two({}, {pack = ["beans", "noodles"]})
	both[0].needs.levels.food = 0.2
	var hungry: int = times.call(both[0], both[1])
	both[0].needs.levels.food = 0.9
	var fed: int = times.call(both[0], both[1])
	check("hunger alone rarely makes somebody pull a knife (%d hungry, %d fed, of 3000)" % [hungry, fed], hungry > fed and fed > 0 and hungry < 800)
	var one: Civilian = both[0]
	var other: Civilian = both[1]
	other.needs.levels.health = 0.35
	other.mind.nerve()
	one.turn_on(other, true)
	one.in_hand = "kitchen_knife"
	one.stab(other)
	other.x = one.x + 56.0
	live(5.0)
	check("then they take the food", other.dying != null and other.a_meal() == "" and one.pack.size() == 2)


func _stabs() -> void:
	var both := two()
	var one: Civilian = both[0]
	var other: Civilian = both[1]
	check("an attack begins", one.turn_on(other) and one.living().band.wants == Band.Wants.FIGHT)
	live(0.2)
	check("first the knife comes out", one.in_hand == "kitchen_knife" and one.pose == "draws" and other.needs.levels.health == 1.0)
	for i in 12: # some are faster
		live(3.0, func() -> bool: return other.needs.levels.health < 1.0)
		if other.needs.levels.health < 1.0:
			break
		both = two()
		one = both[0]
		other = both[1]
		one.turn_on(other)
	check("then it goes in, at arm's length (%d)" % absf(one.x - other.x), other.needs.levels.health < 0.75 and other._reels == "is_stabbed" and absf(absf(one.x - other.x) - Civilian.LUNGES_TO) < 14.0 and one._is_bloody)
	check("they remember that", other.mind.opinions.of(one.id_of()) <= -60.0)
	both = two()
	one = both[0]
	other = both[1]
	var lay := floor_knives() # those of the tries before
	other.needs.levels.health = 0.5
	one.in_hand = "kitchen_knife"
	one.turn_on(other)
	one.stab(other)
	other.x = one.x + 56.0
	live(1.0, func() -> bool: return other.does == Soldier.Does.FALLS)
	check("badly hurt they go down slowly", other._reels == "goes_down" and other.is_out())
	live(1.5)
	check("not at once", other.does == Soldier.Does.FALLS)
	live(1.0)
	check("and it is over", is_down(other))
	live(3.0)
	check("the knife falls beside them", not one.has_blade() and one.in_hand == "" and floor_knives() == lay + 1)
	live(8.0)
	check("and life goes on", one.living().band.wants != Band.Wants.FIGHT and one.is_fit())
	live(12.0)
	check("and nobody stays beside whoever they stabbed", one.place != other.place or absf(one.x - other.x) > 400.0)


func floor_knives() -> int:
	return game.place_called(Building.place(HALL)).get_children().filter(func(n: Node) -> bool: return n is Stash and not n is Corpse and n.items.any(func(item: Item) -> bool: return item != null and item.id == "kitchen_knife")).size()


func _misses() -> void:
	var both := two({}, {}, 56.0)
	both[0].in_hand = "kitchen_knife"
	both[0].stab(both[1])
	both[1].x += 120.0
	for i in 60:
		both[0].live(1.0 / 60.0)
	check("whoever is gone by then is not hit", both[1].needs.levels.health == 1.0 and both[0].does == Soldier.Does.STANDS)


func _defends() -> void:
	var fought := 0
	var shoved := 0
	for i in 12:
		var both := two({}, {pack = ["shiv"], brave = 0.9})
		both[0].turn_on(both[1])
		live(8.0, func() -> bool: return both[1].in_hand != "" or is_down(both[1]))
		fought += int(both[1].in_hand != "")
		both = two({temper = 0.1}, {brave = 1.0})
		both[0].turn_on(both[1])
		live(6.0, func() -> bool: return both[0]._reels == "is_shoved" or is_down(both[1]))
		shoved += int(both[0]._reels == "is_shoved")
	check("brave people with a blade fight back (%d of 12)" % fought, fought >= 6)
	check("others push them away (%d of 12)" % shoved, shoved >= 1)


func _lets_go() -> void:
	var both := two({temper = 0.0}, {brave = 0.1}, 260.0)
	both[0].turn_on(both[1])
	both[1].living().band._run_from(both[0])
	live(12.0, func() -> bool: return both[0].living().band._spares != "")
	check("whoever runs is let go", both[0].living().band._spares == both[1].id_of() and both[0].living().band.wants != Band.Wants.FIGHT)
	live(4.0)
	check("and the knife goes away again", both[0].in_hand == "" and both[0].has_blade())


func _me() -> void:
	await go(HALL, 780.0)
	var both := two()
	both[1].enter(Building.place("hall_24_north"), 300.0)
	var before: float = game.needs.levels.health
	both[0].in_hand = "kitchen_knife"
	both[0].x = game.survivor.world_x - 55.0
	both[0].stab(game.survivor)
	for i in 50:
		both[0].live(1.0 / 60.0)
	check("the same knife hurts me", game.needs.levels.health < before)


## Somebody who was just stabbed, and lies there.
func fallen(second := {}) -> Civilian:
	var other: Civilian = two({}, second)[1]
	other.needs.levels.health = 0.3
	other.be_stabbed(700.0, Civilian.STABS, alife.person(NAMES[0]))
	live(3.0, func() -> bool: return other.does == Soldier.Does.DOWN)
	return other


func _bleeds() -> void:
	var other := fallen({pack = ["bandage"]})
	check("who loses lies there and bleeds", other.does == Soldier.Does.DOWN and other.dying != null and other.needs.is_bleeding())
	var blood: float = other.needs.levels.blood
	live(120.0)
	check("nobody gets up again by themselves", other.does == Soldier.Does.DOWN)
	other.dying.hours = 0.0
	for i in 57:
		other.pass_time(0.1)
	check("after 5.7 hours they still live, with little blood (%.2f, then %.2f)" % [blood, other.needs.levels.blood], other.is_out() and other.needs.levels.blood < 0.4 and other.needs.levels.blood < blood - 0.2)
	for i in 4:
		if other.is_out():
			other.pass_time(0.1)
	check("after 6 hours they are dead", other.does == Soldier.Does.DEAD)


func _yells() -> void:
	var other := fallen()
	var far := one_who("settles", "hall_24_east", 400.0, {}, "apt_2401")
	far.needs.levels.health = 1.0
	var heard := 0
	var said := {}
	for i in 60:
		far.x = 400.0
		far.place = Building.place("hall_24_east")
		live(1.0)
		said[other.says] = true
		heard = maxi(heard, int(far.mind.senses.knows.size() > 0))
	check("they yell in pain, again and again (%s)" % ", ".join(said.keys()), said.keys().any(func(line: String) -> bool: return line in BleedingOut.YELLS) and said.size() > 2)
	check("which is heard in the next hall", heard > 0)
	other.dying.hours = BleedingOut.LASTS * 0.8
	other.says = ""
	live(90.0, func() -> bool: return other.says != "")
	check("later they only whimper (%s)" % other.says, other.says in BleedingOut.WHIMPERS)


func _bandage() -> void:
	await go(HALL, 700.0)
	while game.inventory.has("bandage"):
		game.inventory.use_up("bandage")
	var other := fallen()
	other.pass_time(5.5)
	check("without a bandage I cannot help (%s)" % other.prompt(), other.prompt() == "They need a bandage")
	other.use(game)
	await wait(0.5)
	check("and nothing happens", other.dying != null and other.needs.is_bleeding())
	game.inventory.take([Item.new("bandage")], 0)
	var before: float = other.mind.opinions.of("player")
	check("with one I can (%s)" % other.prompt(), other.prompt() == "Bandage them")
	other.use(game)
	await wait(8.0)
	check("it takes the bandage and stops the bleeding", other.dying == null and not other.needs.is_bleeding() and not game.inventory.has("bandage"))
	check("they think the world of me (%d, then %d)" % [before, other.mind.opinions.of("player")], other.mind.opinions.of("player") >= before + 80.0 and other.mind.opinions.of("player") > Opinions.TRUSTS)
	check("slowly they get up", other._reels == "gets_up")
	live(6.0)
	check("and are on their feet", other.is_fit() and other.is_out())
	for i in 20:
		other.pass_time(0.5)
	check("ten hours later they still live", other.is_out())


func _medic() -> void:
	var other := fallen()
	other.dying.be_saved(alife.person(NAMES[0]))
	live(5.0)
	check("others can save them as well", other.is_fit())
	var both := two()
	both[1].living().band.members.erase(both[1])
	both[0].living().band.members.append(both[1])
	both[1].be_stabbed(700.0, 0.6, null)
	both[0].gets("bandage")
	live(12.0)
	check("a friend with a bandage uses it", both[1].is_fit() and not "bandage" in both[0].pack)


func _hours() -> void:
	var other := fallen()
	other.living().skip(0.5, 12.0)
	check("while I sleep they stay where they are", other.does == Soldier.Does.DOWN and other.place == Building.place(HALL) and other.dying.hours >= 0.5)
	for i in 12:
		if other.is_out():
			other.living().skip(0.5, 12.0)
	check("and die", not other.is_out())


func _kept() -> void:
	var other := fallen()
	other.pass_time(2.0)
	var kept := other.to_save()
	other.dying = null
	other.from_save(kept)
	check("a saved game knows how long they have left", other.does == Soldier.Does.DOWN and other.dying != null and absf(other.dying.hours - 2.0) < 0.1)


func _unseen() -> void:
	var dead := 0
	for i in 40:
		var both := two({}, {brave = 0.1})
		both[0].living().band.shoot_it_out(both[1].living().band)
		dead += int(both.any(func(one: Civilian) -> bool: return one.dying != null and one.does == Soldier.Does.DOWN))
	check("where nobody sees it somebody may be left bleeding too (%d of 40)" % dead, dead > 4 and dead < 30)


func _often() -> void:
	var ends := {down = 0, dead = 0, attacker_down = 0, away = 0}
	var took := 0.0
	const MANY := 60
	for i in MANY:
		var both := two({temper = randf_range(0.3, 1.0), brave = randf_range(0.45, 0.9), pack = ["kitchen_knife"]},
			{brave = randf_range(0.2, 0.8), pack = ["kitchen_knife"] if randf() < 0.3 else []})
		both[0].turn_on(both[1])
		took += live(30.0, func() -> bool: return is_down(both[0]) or is_down(both[1]) or both[0].living().band.wants != Band.Wants.FIGHT)
		if is_down(both[1]):
			ends.down += 1
			both[1].pass_time(BleedingOut.LASTS)
			ends.dead += int(both[1].does == Soldier.Does.DEAD)
		elif is_down(both[0]):
			ends.attacker_down += 1
		else:
			ends.away += 1
	print("of %d attacks: %s, %.1f seconds each" % [MANY, ends, took / MANY])
	check("some die and some get away", ends.down > MANY * 0.15 and ends.away > MANY * 0.1)
