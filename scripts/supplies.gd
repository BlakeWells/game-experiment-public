class_name Supplies
extends RefCounted
## What the soldiers live on (`game.squad.supplies`). All of it lies in the helicopter and nothing comes back: twice a day
## Reyes brings a bag of it down to wherever the others have their checkpoint, stays there for an hour and climbs back up.
## There it lies in two boxes, see SupplyBox, out of which they fill up what they used, and out of which anybody else can
## take something as well. On the roof they take it right out of the helicopter. A helicopter from the ship is full again.
##
## Civilians who stay with them live on it too, see `_serve`. What her usual bag does not cover is asked for over the radio:
## whoever is at the camp counts the people and looks into the boxes (`wanted`), and she packs that much more for the next
## trip, or comes right away when somebody goes hungry or the medic has nothing left to dress a wound with (`is_urgent`).

enum Step {NONE, LOADS, DOWN, THERE, BACK}

## The spare things in the helicopter when it comes from the ship, and what she carries on a usual trip. Food and water are
## for the three of them and more than two weeks, see Person.A_DAY, so that there is something for others too.
const STOCK := {flashbangs = 6, magazines = 10, rations = 80, water = 130, bandages = 16, disinfectant = 4, blood_bags = 6, spark_plugs = 3, toolboxes = 2}
const TRIP := {flashbangs = 2, magazines = 3, rations = 3, water = 4}
## They get along without these: a floor stays dark, a gate stays shut.
const NO_REASON_TO_FLY := ["spark_plugs", "toolboxes"]
## What she brings on top of that when they ask for it.
const EXTRA := {rations = 6, water = 6, bandages = 4, disinfectant = 1, blood_bags = 2, spark_plugs = 1, toolboxes = 1}
const ITEMS := {flashbangs = "flashbang", magazines = "mp5_magazine", rations = "mre", water = "water", bandages = "bandage", disinfectant = "disinfectant", blood_bags = "blood_bag", spark_plugs = "spark_plug", toolboxes = "toolbox"}
const BOXES := {flashbangs = "SupplyAmmo", magazines = "SupplyAmmo", rations = "SupplyRations", water = "SupplyRations", bandages = "SupplyMedical", disinfectant = "SupplyMedical", blood_bags = "SupplyMedical", spark_plugs = "SupplyAmmo", toolboxes = "SupplyAmmo"}
## What the medic wants to have in the box on the table at any time.
const AT_HAND := {bandages = 3, disinfectant = 1, blood_bags = 1}
const NAMES := {flashbangs = ["flashbang", "flashbangs"], magazines = ["magazine", "magazines"], rations = ["ration", "rations"], water = ["bottle of water", "bottles of water"], bandages = ["bandage", "bandages"], disinfectant = ["bottle of disinfectant", "bottles of disinfectant"], blood_bags = ["blood bag", "blood bags"], spark_plugs = ["spark plug", "spark plugs"], toolboxes = ["toolbox", "toolboxes"]}
## Where they take it right out of the helicopter: a floor like the others.
const ROOF := 27
const NUMBERS := ["No", "One", "Two", "Three", "Four"]
## What she keeps in the box by the fire for whoever is up there.
const AT_FIRE := {rations = 4, water = 2}
## The hours at which she sets out, how much later she still does, and hours that she stays.
const RUNS := [8.0, 20.0]
const LATE := 2.5
const STAYS := 1.0
## Seconds to pack the bag and to unpack it, and hours before they leave for good in which she no longer goes.
const PACKS := 4.0
const UNPACKS := 5.0
const LAST_CALL := 2.0
## Where she stands down there, counted from the middle of the table.
const STANDS_AT := 46.0
## Where she stands before the door of the helicopter, so that her hands are in it.
const LOADS_AT := -38.0
## Below this somebody without a bite left goes up for it himself, when she cannot bring it.
const HUNGRY := 0.3
## They give nothing away to strangers once there is less than this left for so many days of their own.
const KEEPS_DAYS := 3.0
const COSTS := 0.05
## Below this share of their blood they need a bag of it.
const THIN := 0.7
## Below this somebody who stays with them asks for something, and how near the box they have to be for it.
const ASKS_BELOW := 0.6
const SERVES_WITHIN := 700.0
## Seconds between two looks at who needs what, and hours until they call her about it again, and until she comes in between again.
const LOOKS_EVERY := 3.0
const CALLS_AGAIN := 0.5
const RUSH_AGAIN := 3.0
## Hours that they are gone for a new load once something has run out. When there is less than LEAST left of their three
## days, they do without it.
const FETCHES_FOR := 6.0
const LEAST := 8.0

var stock := STOCK.duplicate()
var step := Step.NONE
## What is in her bag.
var cargo := {}
## They are away to get a new load.
var fetching := false
## What the others carry from the last checkpoint to the next one.
var baggage := {}
## The last trip, as day * 2, and one more for the evening.
var _went := -1
var _until := 0.0
## What they have asked for over the radio for the next trip, and whether that cannot wait.
var order := {}
var rush := false
var _called_at := -INF
var _left_at := -INF
var _looks := 0.0
var _unpacked := false
var _to := []
var _game: Game
var _squad: Squad


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad


# --- what others ask ---------------------------------------------------------------------------------------------------

## She is on her way with something, or down there.
func is_out() -> bool:
	return step != Step.NONE


## With them, or nearly: nobody leaves her standing there.
func expects_her() -> bool:
	return step in [Step.LOADS, Step.DOWN, Step.THERE]


func hours_left() -> float:
	return maxf(0.0, _until - _game.traces.now()) if step == Step.THERE else 0.0


## "6 flashbangs, 10 magazines, 80 rations and 130 bottles of water".
func in_words(what: Dictionary, spelled := false) -> String:
	var parts := []
	for one: String in ITEMS:
		var many: int = what.get(one, 0)
		if many > 0:
			parts.append("%s %s" % [NUMBERS[many].to_lower() if spelled and many < NUMBERS.size() else str(many), NAMES[one][0 if many == 1 else 1]])
	if parts.size() < 2:
		return parts[0] if parts else "nothing"
	return ", ".join(parts.slice(0, -1)) + " and " + parts[-1]


func box(number: int, what: String) -> SupplyBox:
	var at := Checkpoint.of(number)
	return _game.place_called(at[0]).get_node_or_null(BOXES[what]) as SupplyBox if at else null


## How many of it lie at that checkpoint.
func lies(number: int, what: String) -> int:
	var there := box(number, what)
	return there.count_of(ITEMS[what]) if there else 0


static func _exists(what: String) -> bool:
	return Item.ALL.has(ITEMS[what])


## Everybody who is not one of them and lives on their rations: whoever stays with them until the helicopter flies.
func guests() -> Array:
	return _squad.rescue.people()


## Those of them down there who carry nothing to eat, or nothing to drink.
func _without(what: String) -> Array:
	return guests().filter(func(one: Folk) -> bool: return one.place != Squad.ROOF and one.kit.get(what, 0) <= 0)


# --- who needs what ----------------------------------------------------------------------------------------------------

## Every frame, whether Reyes is still there or not.
func live(delta: float) -> void:
	_looks -= delta
	if _looks > 0.0:
		return
	_looks = LOOKS_EVERY
	_serve()
	_call()


## Whoever has nothing left gets a ration and a bottle, one at a time: out of the boxes at the camp, or up at the fire.
func _serve() -> void:
	for one: Folk in guests():
		for what: String in ["rations", "water"]:
			if one.kit.get(what, 0) > 0 or one.needs.levels["food" if what == "rations" else "water"] > ASKS_BELOW or not _hand_out(what, one):
				continue
			if one is Civilian:
				one.gets(ITEMS[what])
			else:
				one.kit[what] = one.kit.get(what, 0) + 1
			for man in _squad.men:
				if man.place == one.place and man.has_hand_free() and man.mind.senses.has(one.id_of()):
					_squad._say(["\"One each. Make it last.\"", "\"Here. That one is yours.\""].pick_random(), man)
					break


func _hand_out(what: String, to: Folk) -> bool:
	if to.place == Squad.ROOF:
		return _take_from_fire(ITEMS[what]) or _take_from_craft(what)
	var number := Checkpoint.floor_at(to.place)
	var there := box(number, what) if number else null
	return there != null and absf(there.position.x - to.x) < SERVES_WITHIN and _take_from_box(number, what)


func _take_from_fire(id: String) -> bool:
	var there := _game.place_called(Squad.ROOF).get_node_or_null("Rations") as Stash
	var at := there.items.find_custom(func(item: Item) -> bool: return item != null and item.id == id) if there else -1
	if at < 0:
		return false
	there.items[at] = null
	return true


## What is missing at the camp beyond what she brings anyway: a ration and a bottle for everybody who has none, the survivor
## included while they wait for their blood test, and what the medic needs for the wounded.
func wanted() -> Dictionary:
	var number := _squad.rests_on()
	var down := guests().filter(func(one: Folk) -> bool: return one.place != Squad.ROOF)
	var more := {}
	for what: String in ["rations", "water"]:
		var without := _without(what).size() + int(_squad.screening.is_waited_for())
		more[what] = without - lies(number, what)
	var hurt := (down + _squad.men).filter(func(one: Soldier) -> bool: return one.is_out() and one.needs.levels.health < Medics.HEALS_TO - Medics.SCRATCH).size()
	var pale := (down + _squad.men).filter(func(one: Soldier) -> bool: return one.is_out() and one.needs.levels.get("blood", 1.0) < THIN).size()
	for what: String in AT_HAND:
		more[what] = AT_HAND[what] - lies(number, what) + {bandages = hurt, blood_bags = pale}.get(what, 0)
	more.spark_plugs = _squad.sweep.plugs_needed() - lies(number, "spark_plugs")
	more.toolboxes = int(_squad.men.any(func(man: Soldier) -> bool: return Toolbox.uses(man) == 0)) - lies(number, "toolboxes")
	var list := {}
	for what: String in more:
		if more[what] > 0 and _exists(what):
			list[what] = mini(more[what], EXTRA[what])
	return list


## The first thing of which there is nothing left, neither in the helicopter nor in a box or a pocket, or "".
func out_of() -> String:
	for what: String in ITEMS:
		if _exists(what) and not what in NO_REASON_TO_FLY and stock[what] + cargo.get(what, 0) + baggage.get(what, 0) + lies(_squad.rests_on(), what) <= 0 \
			and _squad.men.all(func(man: Soldier) -> bool: return man.kit.get(what, 0) <= 0):
			return what
	return ""


## Somebody down there goes hungry or thirsty with nothing left for them, or is hurt and there is no bandage.
func is_urgent() -> bool:
	if _squad.sweep.waits_for_plug and stock.spark_plugs > 0 or _squad.breach.needs_tools and stock.toolboxes > 0:
		return true
	var number := _squad.rests_on()
	for one: Folk in guests():
		if one.place != Squad.ROOF and (one.needs.levels.food < HUNGRY and one.kit.rations <= 0 and lies(number, "rations") <= 0 and stock.rations > 0 or one.needs.levels.water < HUNGRY and one.kit.water <= 0 and lies(number, "water") <= 0 and stock.water > 0):
			return true
	var medic: Soldier = _squad.called("james")
	if medic == null:
		medic = _squad.rescue.nurse()
	return medic != null and stock.bandages > 0 and not has_one("bandage", medic) and (_squad.men + guests()).any(func(one: Soldier) -> bool: return one.place == medic.place and one.needs.levels.health < Medics.HEALS_TO - Medics.SCRATCH)


## Who can say what is missing: somebody who is at the camp right now, the medic first.
func _who_calls() -> Soldier:
	var at := Checkpoint.of(_squad.rests_on())
	for man in _squad.men:
		if at and man.place == at[0] and man.has_hand_free():
			return man
	return null


func _call() -> void:
	if is_out() or not _may_go() or _game.traces.now() < _called_at + CALLS_AGAIN or _squad.radio.is_on() or Conversation.current(_game) or not _squad.pilot.has_hand_free():
		return
	var list := wanted()
	var now := is_urgent() and not list.is_empty()
	if not (now and not rush) and not list.keys().any(func(what: String) -> bool: return list[what] > order.get(what, 0) and stock[what] > order.get(what, 0)):
		return
	var man := _who_calls()
	if man == null:
		return
	_called_at = _game.traces.now()
	if _squad.radio.hears(_squad.pilot, man): # else he asks, gets no answer, and tries again later
		order = list
		rush = now
	_squad.radio.talk(_call_words(man, list))


## "Valkyrie-Two, Rynn. Three people to feed down here. ...", and what she says to that.
func _call_words(man: Soldier, list: Dictionary) -> Array:
	var gets := {}
	for what: String in list:
		gets[what] = mini(list[what], stock[what])
	var people := guests().filter(func(one: Folk) -> bool: return one.place != Squad.ROOF).size() + int(_squad.screening.is_going_on())
	var why := "We're running low."
	if list.get("rations", 0) + list.get("water", 0) > 0 and people > 0:
		why = "%s to feed down here." % ("One more person" if people == 1 else "%s more people" % (NUMBERS[people] if people < NUMBERS.size() else str(people)))
	elif list.get("bandages", 0) > AT_HAND.bandages:
		why = "We have wounded."
	elif list.has("toolboxes"):
		why = "We're out of tools."
	elif list.has("spark_plugs"):
		why = "Found the next generator. It has no plug."
	var answer := "Copy. I'll bring it with the next run."
	if rush:
		answer = "Copy. Coming down with it now."
	if gets.is_empty() or gets.values().max() <= 0:
		answer = "Negative. We're out of that."
	elif gets != list:
		answer = "Copy. All I have left is %s." % in_words(gets, true)
	return [[man.look, "Valkyrie-Two, %s. %s Bring %s." % [man.surname(), why, in_words(list, true)]], ["pilot", answer]]


# --- taking ------------------------------------------------------------------------------------------------------------

## Whatever he has used up, as far as there is something to replace it: out of the helicopter on the roof, else out of the
## boxes of the checkpoint where he is. Batteries they have enough of.
func top_up(man: Soldier, number := 0) -> void:
	if man.full.has("battery"):
		man.kit.battery = man.full.battery
	if number == 0:
		number = ROOF if man.place == Squad.ROOF else Checkpoint.floor_at(man.place)
	if number == 0:
		return
	if number == ROOF or man.kit.has(WorkLights.THEIRS): # else he left his somewhere, and there is no other one down here
		WorkLights.issue(man)
	if Toolbox.uses(man) == 0 and man != _squad.pilot and (_take_from_craft("toolboxes") if number == ROOF else _take_from_box(number, "toolboxes")):
		man.kit[Toolbox.BOX] = Toolbox.USES
		_squad.breach.has_new_tools(man)
	for what: String in ITEMS:
		if man == _squad.pilot and what in ["flashbangs", "magazines"]: # hers is another gun
			continue
		while man.kit.get(what, 0) < man.full.get(what, 0) and (number == ROOF or lies(number, what) > _keeps_for_guests(what, man)) and (_take_from_craft(what) if number == ROOF else _take_from_box(number, what)):
			man.kit[what] = man.kit.get(what, 0) + 1


## They leave as much in the box as others there need who have none. Only somebody who has none himself takes that too.
func _keeps_for_guests(what: String, man: Soldier) -> int:
	return _without(what).size() if what in ["rations", "water"] and man.kit.get(what, 0) > 0 else 0


func _take_from_craft(what: String) -> bool:
	if stock[what] <= 0:
		return false
	stock[what] -= 1
	return true


func _take_from_box(number: int, what: String) -> bool:
	var there := box(number, what)
	return there != null and there.take_one(ITEMS[what])


## One thing for somebody else: out of the boxes beside him, the helicopter, or his own pocket. False when there is none.
func pays(id: String, by: Soldier) -> bool:
	var what: Variant = ITEMS.find_key(id)
	if what == null: # nothing they count
		return true
	if by.place == Squad.ROOF and _take_from_craft(what):
		return true
	var number := Checkpoint.floor_at(by.place)
	if number and _take_from_box(number, what):
		return true
	if by.kit.get(what, 0) > 0:
		by.kit[what] -= 1
		return true
	return false


## Whether there is enough of it left to give some away, all of it together.
func can_spare(what: String) -> bool:
	var needs_a_day := Person.A_DAY if what == "rations" else Person.SOLDIERS_DRINK
	return stock[what] + cargo.get(what, 0) + baggage.get(what, 0) + lies(_squad.rests_on(), what) > needs_a_day * KEEPS_DAYS * _squad.men.size()


## A ration and a bottle for a resident who is short of them. False when they have what they need, or there is none for them.
func feeds(one: Civilian, by: Soldier) -> bool:
	var given := false
	for what: String in ["rations", "water"]:
		if one.kit.get(what, 0) == 0 and can_spare(what) and pays(ITEMS[what], by):
			one.gets(ITEMS[what])
			_game.alife.social.did(by, "fed" if what == "rations" else "watered", one)
			given = true
	return given


## Out of the box where they rest, or the helicopter, while hours go by at once.
func takes_any(what: String) -> bool:
	return _take_from_box(_squad.rests_on(), what) or _take_from_craft(what)


## Whether `pays` would work, without taking anything.
func has_one(id: String, by: Soldier) -> bool:
	var what: Variant = ITEMS.find_key(id)
	if what == null:
		return true
	var number := Checkpoint.floor_at(by.place)
	return by.place == Squad.ROOF and stock[what] > 0 or number > 0 and lies(number, what) > 0 or by.kit.get(what, 0) > 0


## How many of it `pays` could take.
func within_reach(what: String, by: Soldier) -> int:
	var number := Checkpoint.floor_at(by.place)
	return int(by.kit.get(what, 0)) + (int(stock[what]) if by.place == Squad.ROOF else 0) + (lies(number, what) if number else 0)


## Somebody brought them that. Into the box beside him, or for the helicopter.
func gets(id: String, by: Soldier) -> void:
	var what: Variant = ITEMS.find_key(id)
	if what == null:
		return
	var there := box(Checkpoint.floor_at(by.place), what) if Checkpoint.floor_at(by.place) else null
	if there == null or not there.put_one(id):
		stock[what] += 1


## Somebody has nothing left to eat or to drink, and nobody brings it.
func must_fetch() -> bool:
	if _squad.pilot.can_fly():
		return false
	return _squad.men.any(func(man: Soldier) -> bool: return man.is_awake() and (man.needs.levels.food < HUNGRY and man.kit.rations <= 0 and stock.rations > 0 or man.needs.levels.water < HUNGRY and man.kit.water <= 0 and stock.water > 0))


# --- the helicopter ----------------------------------------------------------------------------------------------------

## A full load from the ship.
func restock() -> void:
	stock = STOCK.duplicate()
	cargo = {}
	baggage = {}
	order = {}
	rush = false
	fetching = false
	step = Step.NONE
	_went = _slot(_game.clock.day, _game.clock.hour) # they have everything with them now
	fill_fire_box()


## They move: what lies in the boxes of that checkpoint comes along.
func pack_up(number: int) -> void:
	for what: String in ITEMS:
		while _take_from_box(number, what):
			baggage[what] = baggage.get(what, 0) + 1


## And into the boxes of the new one with it.
func set_out(number: int) -> void:
	for what: String in baggage:
		var there := box(number, what)
		while there and baggage[what] > 0 and there.put_one(ITEMS[what]):
			baggage[what] -= 1
	for man in _squad.men:
		top_up(man, number)


## They are on the roof with it.
func bring_back() -> void:
	for what: String in baggage:
		stock[what] += baggage[what]
	baggage = {}


func fill_fire_box() -> void:
	var there := _game.place_called(Squad.ROOF).get_node_or_null("Rations") as Stash
	if there == null:
		return
	for what: String in AT_FIRE:
		while there.items.count(null) > 0 and there.items.filter(func(item: Item) -> bool: return item != null and item.id == ITEMS[what]).size() < AT_FIRE[what] and _take_from_craft(what):
			there.items[there.items.find(null)] = Item.new(ITEMS[what])


# --- her trips ---------------------------------------------------------------------------------------------------------

## The last one that was due by then.
static func _slot(day: int, hour: float) -> int:
	return day * 2 + (1 if hour >= RUNS[1] else (0 if hour >= RUNS[0] else -1))


func _is_due() -> bool:
	var hour := _game.clock.hour
	if rush and _game.traces.now() > _left_at + RUSH_AGAIN and not _squad.radio.is_on():
		return true
	return _slot(_game.clock.day, hour) > _went and RUNS.any(func(from: float) -> bool: return hour >= from and hour < from + LATE)


## They live down there, and nothing is about.
func _may_go() -> bool:
	return _game.building.camp and not _squad.men.is_empty() and _squad.task in [Squad.Task.SEARCH, Squad.Task.CAMP, Squad.Task.CHECKPOINT] and not _squad._packs and _squad._lamps_left == 0 and _squad.outlaw == "" \
		and not _squad.is_wary() and _squad.craft_guard.is_quiet() and not _squad.craft_guard.can_repair() and not _squad._leaves_within(LAST_CALL) \
		and _squad.pilot.place == Squad.ROOF and _squad.pilot.can_fly() and not _squad.screening.uses(_squad.pilot)


## For testing: she sets out right now.
func send_now() -> bool:
	if is_out() or not _may_go():
		return false
	_sets_out()
	return is_out()


## They run, or somebody has to be brought up: her place is at the helicopter then.
func _has_to_turn_back() -> bool:
	return _squad.men.is_empty() or _squad.outlaw != "" or _squad._packs or not _squad.task in [Squad.Task.SEARCH, Squad.Task.CAMP, Squad.Task.CHECKPOINT, Squad.Task.CHECK, Squad.Task.CONTACT] or _squad._is_time_to_go(LAST_CALL - 0.5)


## Every frame, for the pilot. True while she is busy with it.
func run(delta: float) -> bool:
	var pilot := _squad.pilot
	if step == Step.NONE:
		if pilot.place != Squad.ROOF and pilot.place: # she got up again down there
			step = Step.BACK
		elif not _is_due() or not _may_go():
			return false
		else:
			_went = _slot(_game.clock.day, _game.clock.hour)
			_sets_out()
			if step == Step.NONE:
				return false
	if pilot.does == Soldier.Does.CLIMBS and step != Step.LOADS: # nobody turns round on the rope
		pass
	elif pilot.does in [Soldier.Does.RELOADS, Soldier.Does.FLINCHES, Soldier.Does.HELD, Soldier.Does.LANDS]:
		return true
	if step != Step.BACK and _has_to_turn_back():
		step = Step.BACK
	match step:
		Step.LOADS: _load(pilot, delta)
		Step.DOWN: _go_down(pilot, delta)
		Step.THERE: _stay(pilot, delta)
		Step.BACK: _go_back(pilot, delta)
	return true


func _sets_out() -> void:
	_left_at = _game.traces.now()
	fill_fire_box()
	if ITEMS.keys().all(func(what: String) -> bool: return stock[what] <= 0):
		_squad._shout("\"Valkyrie-Two to ground team. Stores are empty. Use what you have.\"", _squad.pilot, "all")
		return
	step = Step.LOADS
	_squad.pilot.start(Soldier.Does.STANDS)


func _load(pilot: Pilot, delta: float) -> void:
	if pilot.does != Soldier.Does.WORKS:
		if pilot.walk_to(_squad.door_x() + LOADS_AT, Soldier.WALKS, delta):
			pilot.start(Soldier.Does.WORKS)
			pilot.facing = 1.0
		return
	if pilot._for < PACKS:
		return
	_pack()
	pilot.start(Soldier.Does.STANDS)
	step = Step.DOWN
	_squad._shout("\"Valkyrie-Two to ground team. Coming down with supplies. Hold your fire.\"", pilot, "all")


func _pack() -> void:
	cargo = {}
	for what: String in ITEMS:
		cargo[what] = mini(TRIP.get(what, 0) + order.get(what, 0), stock[what])
		stock[what] -= cargo[what]
	order = {}
	rush = false


func _go_down(pilot: Pilot, delta: float) -> void:
	if _squad.task == Squad.Task.CONTACT: # not into that
		if not pilot.does in [Soldier.Does.CLIMBS, Soldier.Does.AIMS, Soldier.Does.SHOOTS]:
			pilot.start(Soldier.Does.AIMS)
		if pilot.does != Soldier.Does.CLIMBS:
			return
	var number := _squad.rests_on()
	var at := Checkpoint.of(number)
	if not _squad._travel(pilot, at[0], Checkpoint.table_x(number) + STANDS_AT, Soldier.HURRIES, delta):
		return
	if pilot.place != at[0]: # no way there
		step = Step.BACK
		return
	_to = [number, at[0]]
	_until = _game.traces.now() + STAYS
	_unpacked = false
	step = Step.THERE


func _stay(pilot: Pilot, delta: float) -> void:
	if _squad.task == Squad.Task.CONTACT or _squad.is_wary():
		if not pilot.does in [Soldier.Does.AIMS, Soldier.Does.SHOOTS]:
			pilot.start(Soldier.Does.AIMS)
			pilot.facing = _squad._hears_at
		return
	if not _unpacked:
		if pilot.does != Soldier.Does.WORKS:
			pilot.start(Soldier.Does.WORKS)
			pilot.facing = -1.0 # the table
		elif pilot._for >= UNPACKS:
			var brings := cargo.duplicate()
			unpack(_to[0])
			for what: String in cargo:
				brings[what] -= cargo[what]
			pilot.start(Soldier.Does.STANDS)
			_squad._say("\"%s. Make it last.\"" % _capital(in_words(brings, true)), pilot)
		return
	if _game.traces.now() >= _until:
		_squad._say("\"That's my hour. I'm going back up. %s\"" % ("Next run is tonight at twenty hundred." if _game.clock.hour >= RUNS[0] and _game.clock.hour < RUNS[1] else "Next run is in the morning, zero eight hundred."), pilot)
		step = Step.BACK
		return
	if pilot.does in [Soldier.Does.EATS, Soldier.Does.DRINKS]:
		return
	if pilot.needs.levels.water < Person.EATS_BELOW and pilot.kit.water > 0:
		pilot.start(Soldier.Does.DRINKS)
	elif pilot.needs.levels.food < Person.EATS_BELOW and pilot.kit.rations > 0:
		pilot.start(Soldier.Does.EATS)
	elif pilot._on_air == "" or pilot.does == Soldier.Does.WALKS:
		var beside := _squad.free_spot(pilot, Checkpoint.table_x(_to[0]) + STANDS_AT)
		if pilot.does == Soldier.Does.READS and absf(pilot.x - beside) < Squad.ROOM or pilot.walk_to(beside, Soldier.WALKS, delta):
			pilot.start(Soldier.Does.READS)


static func _capital(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)


## Into the two boxes. What does not fit stays in her bag.
func unpack(number: int) -> void:
	_unpacked = true
	var there_is := box(number, "spark_plugs")
	while there_is and there_is.items.count(null) < cargo.get("spark_plugs", 0) + cargo.get("toolboxes", 0): # it is full: ammunition goes back up for that
		var spare := "magazines" if there_is.count_of(ITEMS.magazines) > there_is.count_of(ITEMS.flashbangs) else "flashbangs"
		if not there_is.take_one(ITEMS[spare]):
			break
		cargo[spare] += 1
	var first := cargo.keys()
	first.reverse() # plugs before ammunition
	for what: String in first:
		var there := box(number, what)
		while there and cargo[what] > 0 and there.put_one(ITEMS[what]):
			cargo[what] -= 1
	for man in _squad.men:
		if Checkpoint.floor_at(man.place) == number:
			top_up(man, number)


func _go_back(pilot: Pilot, delta: float) -> void:
	var hurries := _has_to_turn_back()
	if not _squad._travel(pilot, Squad.ROOF, _squad.door_x() + Pilot.BEAT.y, Soldier.RUNS if hurries else Soldier.HURRIES, delta):
		return
	if pilot.place != Squad.ROOF: # cut off: she waits where the others are
		pilot.start(Soldier.Does.AIMS)
		return
	comes_home()
	if _squad.task == Squad.Task.CAMP and not _squad.is_cleared(): # the rope in the shaft was for her
		_squad.hangs_shaft_rope(false)


## She is on the roof again, with whatever is still in the bag.
func comes_home() -> void:
	for what: String in cargo:
		stock[what] += cargo[what]
	cargo = {}
	step = Step.NONE


## What a dead pilot still had in her bag, as items.
func lose_cargo() -> Array:
	var had := []
	for what: String in cargo:
		for i in cargo[what]:
			had.append(SupplyBox.id_of(ITEMS[what]))
	cargo = {}
	step = Step.NONE
	return had


## Hours went by at once: she did what was due in them.
func skip(from_day: int, from_hour: float, hours: float) -> void:
	if step in [Step.DOWN, Step.THERE] and not _unpacked and cargo:
		unpack(_squad.rests_on())
	if step != Step.NONE:
		comes_home()
		if not _squad.pilot.is_down():
			_squad.pilot.enter(Squad.ROOF, _squad.door_x() + Pilot.BEAT.y)
	_serve()
	for i in RUNS.size():
		var at: float = RUNS[i]
		var in_hours := at - from_hour
		if in_hours <= 0.0:
			continue
		if in_hours > hours or from_day * 2 + i <= _went:
			continue
		_went = from_day * 2 + i
		if _game.building.camp and not _squad.men.is_empty() and _squad.pilot.can_fly():
			fill_fire_box()
			order = wanted() # they called her about it
			_pack()
			unpack(_squad.rests_on())
			comes_home()


func to_save() -> Dictionary:
	var left := stock.duplicate()
	for what: String in cargo: # she is on the roof again after loading
		left[what] += cargo[what]
	for what: String in baggage:
		left[what] += baggage[what]
	return {stock = left, went = _went, order = order.duplicate(), rush = rush, fetching = fetching}


func from_save(kept: Dictionary) -> void:
	stock = STOCK.merged(kept.get("stock", {}), true)
	_went = kept.get("went", _slot(_game.clock.day, _game.clock.hour))
	order = kept.get("order", {}).duplicate()
	rush = kept.get("rush", false)
	fetching = kept.get("fetching", false)
	_called_at = -INF
	_left_at = -INF
	cargo = {}
	baggage = {}
	step = Step.NONE
