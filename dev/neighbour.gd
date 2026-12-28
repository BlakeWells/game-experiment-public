extends "res://dev/hunger.gd"
## Development only: the neighbour outside 2504, the gate that keeps it from them, the trail it leaves when it does not,
## and the ropes that tell it about the shafts. After `--`: a seed.


func _ready() -> void:
	seed(int((OS.get_cmdline_user_args() + PackedStringArray(["3"]))[0]))
	Extras.for_checks = true
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	await wait(0.5)
	game.set_process(false)
	m = game.mimic
	m.set_process(false)
	s = game.survivor
	t = game.traces
	game._show(Mimic.APARTMENT)
	s.place(800.0)
	_neighbour()
	_ropes()
	print("WRONG in total: ", bad)
	get_tree().quit()


func begin(open: bool) -> Carrion.Remains:
	fresh()
	var gate := game.place_called(Mimic.HALLWAY).get_node("Gate") as SideDoor
	gate.locked = not open
	gate.is_open = open
	gate.amount = 1.0 if open else 0.0
	game.building.live[25] = false
	game._mind_power()
	for one in game.carrion.all():
		one.body.left = 1.0 if one.id == "hallway:Corpse" else 0.0
	m.hunger.level = 0.5
	m.blood_day = 0
	m.mood.now = Vector2(0.0, -0.5) # careful, so it takes its food home
	game.clock.day = 2
	game.clock.hour = 20.0
	m._next_walk()
	return game.carrion.called("hallway:Corpse")


func _neighbour() -> void:
	var one := begin(false)
	one.body._fill() # as when somebody walks in
	var card := func() -> bool: return one.body.items.any(func(item: Item) -> bool: return item != null and item.id == "keycard" and item.room == "apt_2504")
	check("they have the card of 2504 on them", card.call())
	check("fresh blood lies there", one.is_fresh() and game.place_called(Mimic.HALLWAY).has_node("BloodPool"))
	var up := live_by_clock(20.0, func() -> bool: return game.building.floor_of(m.place) == 25)
	check("within a day it comes up to that floor (%.1f hours)" % up, up >= 0.0)
	live_by_clock(4.0, func() -> bool: return m.state == Mimic.State.DRAG)
	check("behind the locked gate it cannot get at them", one.place == Mimic.HALLWAY and not one.moved)
	one = begin(true)
	var got := live_by_clock(24.0, func() -> bool: return m.state == Mimic.State.DRAG and one.moved)
	check("with the gate open it takes them (%.1f hours)" % got, got >= 0.0)
	var home := live_by_clock(4.0, func() -> bool: return one.place == m.nest and m.state != Mimic.State.DRAG) # it may have moved by then
	check("down to its nest (%.1f hours)" % home, home >= 0.0)
	var marks: Array = t.strange_in(Mimic.HALLWAY).filter(func(mark: Dictionary) -> bool: return mark.kind == "smear")
	check("with a trail of blood from there (%d marks)" % marks.size(), marks.size() > 3)
	check("which is wet at first", marks.all(func(mark: Dictionary) -> bool: return t.wet(mark) > 0.0))
	for mark: Dictionary in marks:
		mark.at -= Traces.DRIES
	check("and dry hours later", marks.all(func(mark: Dictionary) -> bool: return t.wet(mark) <= 0.0))
	check("the card is still in their pocket", card.call())


## Where a rope hangs it looks up the shaft after a sound. Without one it cannot.
func _ropes() -> void:
	var drop: Array = Building.DROPS[0]
	var low := Building.place(drop[0])
	game.building.vents_sealed[drop[0]] = true # only the shaft is left
	for rope: bool in [false, true]:
		fresh()
		game.building.shafts.clear()
		m.vents_noted.clear()
		m.learned.clear()
		if rope:
			game.building.shafts[drop[0]] = true
		m.place = low
		var shaft: Array = game.building.vents_from(low).filter(func(vent: Array) -> bool: return vent[1] == "drop")[0]
		m.x = shaft[3] + 60.0
		m._notice_vents()
		check("a rope tells it about vents" if rope else "a bare shaft does not", (m.learned.get("vents", 0.0) > 0.0) == rope)
		m.heard_x = shaft[3]
		var went: bool = m._looks_into_vent() and m._goal_in == shaft[2]
		if rope:
			check("after a sound there it wants to look up the shaft", went)
			check("and gets up there", live_by_clock(1.0, func() -> bool: return m.place == shaft[2]) >= 0.0)
		else:
			check("without a rope it cannot get up there", not went)
	game.building.shafts.clear()
	game.building.vents_sealed.clear()
	var mask := Item.new("welding_mask")
	var bag := game.inventory
	check("the welding mask does not fit in a pocket", not bag.fits(mask, bag.pockets, 0))
	check("the welder takes both hands", Item.ALL.welder.get("both_hands", false))
