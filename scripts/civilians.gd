class_name Civilians
extends RefCounted
## Which of the residents are still alive when a game begins, and who lies dead somewhere. One on every
## floor, and all of them on floor ALL_ON, drawn from the seed like the flats. They come from the list of residents (texts/residents.txt): whoever has a line
## `wears` there, and those with a career whom nobody plays. How they live is drawn as well, see Living.WAYS. How many, how
## much they eat and how loud they are can be changed on the page People of the map maker: see Cast, "civilian".

## THE DESIGNER'S STRESS TEST (27 Dec): everybody the building has is alive when a game begins, and nobody lies dead. Set it to false
## and the numbers in Cast, "civilian" (one on every floor, all on ALL_ON, a body on every other floor) count again.
const EVERYBODY := true
const ID := "resident_"
## The floor on which nobody has died yet.
const ALL_ON := 26
## How likely each way of living is, as parts of the whole.
## Nobody begins as a robber but ROBBER. Whoever has nothing left may still become one, see Living.turn_to_robbing.
const WAYS := {"settles": 0.4, "moves": 0.15, "wanders": 0.17, "expands": 0.1, "begs": 0.1, "hoards": 0.08}
## The career that is a robber when nobody plays it, in every game: the partner of the criminal, see Outlaw.
const ROBBER := "hacker"
## How many of those who go out for food know how to pick a lock, and how many picks they have.
## How many of the bold and of the careful have a candle.
const CANDLES := Vector2(0.35, 0.85)
## How many have a battery light to set up at home, and how many of the most careful an alarm for behind their door.
const SET_LIGHTS := 0.4
const WARNERS := 0.35
const CAN_WIRES := 0.6
## And how many of those who see to the power have a light on a stand to work by.
const WORK_LIGHTS := 0.15
const PICKS := 0.35
## How many of them care whether there is light and power. The others wait for somebody else to do it.
const CARES := 0.6
const PICKS_LEFT := Vector2i(1, 3)
## Somebody on this floor has a card, a key or a tool on them that helps further: see Loot.pockets.
const HAS_SOMETHING := 23
## Its neighbour lies dead in the hall.
const NEXT_DOOR := "apt_2504"
## Where the other body lies. Whoever moves later may still take it.
const HAS_BODY := "apt_2408"
## How often somebody lies in their own flat and not in a hall.
const DIED_AT_HOME := 0.5
## Whoever is a medic by at least this chance (texts/residents.txt) does it for a living, and has more left for it.
const MEDIC_BY_TRADE := 0.7


## For checks of how it is without the stress test.
static var only_some := false


static func everybody() -> bool:
	return Cast.of("civilian", "everybody") and not only_some


## Everybody whom this game brings, as entries for Alife.add. A saved game has kept its own. Only games that were dealt have
## some: a map of its own brings its people itself.
static func for_this_game(_game: Game) -> Array:
	var kept := SaveGame.pending
	if not kept:
		return roll()
	var all: Array = kept.get("alife", {}).get("civilians", []).duplicate(true)
	for one: Dictionary in all: # their id stays, everything that others know of them hangs on it
		if Residents.RENAMED.has(one.name):
			one.name = Residents.RENAMED[one.name]
			one.work = Residents.called(one.name).work
	return all


## Whether nobody may live in a flat, neither from the beginning nor later: the survivor's own, the one with what is needed first, and the one whose neighbour lies in the hall of floor 25.
static func stays_empty(room: String) -> bool:
	return room == Flats.HOME or room in [NEXT_DOOR, Loot.next_door()] and GameMap.has_extras()


static func roll() -> Array:
	if Flats.seed_now == 0 or GameMap.is_own():
		return []
	var all := []
	var dice := RandomNumberGenerator.new()
	for number: int in Building.HALLS:
		dice.seed = hash([Flats.seed_now, "alive", number])
		for one: Dictionary in _could_be(number, true): # the Vances are always there, next to everybody else
			all.append(_entry(one, dice))
		if everybody() or number == ALL_ON and Cast.of("civilian", "all_on_top"):
			for one: Dictionary in _could_be(number):
				var with := all.filter(func(other: Dictionary) -> bool: return other.home == one.home)
				var about := _entry(one, dice)
				if with: # they live together, in one way
					about.merge({does = with[0].does, faction = with[0].faction, sleeps = with[0].sleeps.duplicate(), band = one.home}, true)
					with[0].band = one.home
					if not Living.WAYS[about.does].get("breaks_in", true):
						about.erase("picks")
				all.append(about)
			continue
		for i in int(Cast.of("civilian", "most")):
			if i >= int(Cast.of("civilian", "least")) and dice.randf() >= Cast.of("civilian", "chance"):
				continue
			var who := _could_be(number).filter(func(one: Dictionary) -> bool: return not all.any(func(other: Dictionary) -> bool: return other.name == one.name or other.home == one.home))
			var guard := who.filter(func(one: Dictionary) -> bool: return one.career in [NightGuard.CAREER, ROBBER])
			if guard: # they always are
				who = guard
			if who:
				all.append(_entry(who[dice.randi_range(0, who.size() - 1)], dice))
	for one: Dictionary in all: # the first one there is
		if GameMap.has_extras() and one.home in Building.ROOMS and Building.ROOMS[one.home][1] in Building.HALLS[HAS_SOMETHING]:
			one.pack.append_array(Loot.pockets().filter(func(id: String) -> bool: return not ":" in id))
			break
	return all


## Who lies dead somewhere: [entry, place, share of its width]. Nobody or one on every floor, in a hall or in a flat. They have
## on them what they had, and nothing that anybody needs.
static func dead(alive: Array) -> Array:
	if Flats.seed_now == 0 or GameMap.is_own() or everybody():
		return []
	var all := []
	var dice := RandomNumberGenerator.new()
	for number: int in Building.HALLS:
		dice.seed = hash([Flats.seed_now, "dead", number])
		if dice.randf() >= Cast.of("civilian", "bodies"):
			continue
		var who := []
		for from: int in [number] + Building.HALLS.keys().filter(func(other: int) -> bool: return other != number): # rather somebody from there
			who = _could_be(from).filter(func(one: Dictionary) -> bool: return not (alive + all.map(func(other: Array) -> Dictionary: return other[0])).any(func(other: Dictionary) -> bool: return other.name == one.name))
			if who:
				break
		if who.is_empty():
			continue
		var one: Dictionary = who[dice.randi_range(0, who.size() - 1)]
		var home: String = one.home
		var is_theirs: bool = Building.ROOMS[home][1] in Building.HALLS[number] and Flats.exists(Building.place(home))
		var halls: Array = Building.HALLS[number]
		var where: String = home if is_theirs and dice.randf() < DIED_AT_HOME else halls[dice.randi_range(0, halls.size() - 1)]
		all.append([_entry(one, dice), Building.place(where), dice.randf_range(0.2, 0.8)])
	return all


## Call once when a game begins. After that Carrion keeps them, also in a save.
static func lay_dead(game: Game) -> void:
	for one: Array in dead(of(game.alife.people)):
		var level := game.place_called(one[1])
		var x := clampf(game.building.width(one[1]) * one[2], level.walk_from + 60.0, level.walk_to - 60.0)
		var body := game.carrion.leave(one[1], x, Folk.key_of(one[0]), "folk:" + one[0].id).body
		game.alife.fill_pockets_of(one[0], one[0].pack, body)
		game.bullets.scars.died(one[1], x, 1.0 if one[2] > 0.5 else -1.0, true)


## Residents with a flat of their own on that floor.
static func _could_be(number: int, family := false) -> Array:
	var found := []
	for one: Dictionary in Residents.all():
		if VanceFamily.is_one(one) != family:
			continue
		var home := home_of(one)
		if home == "" or stays_empty(home) or home == HAS_BODY and GameMap.has_extras() and Extras.has_bodies() or not (one.career or one.get("wears", "")) or one.career == Careers.chosen or Building.ROOMS[home][1] not in Building.HALLS[number]:
			continue
		if one.get("with_all", "") and not everybody():
			continue
		var about := one.duplicate()
		about.home = home
		found.append(about)
	return found


static func home_of(one: Dictionary) -> String:
	for room: String in Building.ROOMS:
		if Building.ROOMS[room][0] == one.room:
			return room
	return ""


static func _entry(one: Dictionary, dice: RandomNumberGenerator) -> Dictionary:
	var way := _draw(dice) if one.career != "gamer" else "hoards"
	if one.career == ROBBER:
		way = Outlaw.WAY
	var about := {
		id = ID + (one.career if one.career else str(one.name).to_snake_case()), name = one.name, faction = "survivors" if way != Outlaw.WAY else Living.ROBBERS, does = way,
		career = one.career if one.career else "unemployed", woman = Residents.is_woman(one.career) if one.career else one.get("body", "") in ["woman"] + Wardrobe.HER_BUILDS,
		home = one.home, room = one.room, work = one.work, eats = Cast.of("civilian", "eats"),
		loud = clampf(dice.randfn(Cast.of("civilian", "loud"), 0.18), 0.1, 1.0), careful = clampf(dice.randfn(0.3, 0.18), 0.0, 0.95),
		brave = clampf(dice.randfn(0.45, 0.2), 0.1, 0.95), curious = dice.randf_range(0.3, 0.9), aim = 0.3, temper = dice.randf_range(0.8, 1.0) if way == Outlaw.WAY else dice.randf_range(0.0, 0.85),
		pack = [], sleeps = [22.0 + dice.randf_range(-1.0, 2.0), 6.0 + dice.randf_range(-0.5, 2.5)], light = dice.randf() < 0.7, lines = Array(str(one.get("says", "")).split("|", false)),
	}
	if one.get("body", "") not in ["", "man", "woman"]: # see Wardrobe for the bodies there are
		about.body = one.body
	if one.get("wears", ""):
		about.wears = Residents.wears_of(one)
	if about.sleeps[0] >= 24.0:
		about.sleeps[0] -= 24.0
	if dice.randf() < 0.5:
		about.pack.append("water")
	if dice.randf() < 0.45:
		about.pack.append("noodles")
	about.pack.append(Civilian.GIVES[dice.randi_range(1, Civilian.GIVES.size() - 1)])
	if way == Outlaw.WAY:
		about.pack.append("kitchen_knife")
	if Living.WAYS[way].get("breaks_in", true) and dice.randf() < PICKS:
		about.picks = true
		for i in dice.randi_range(PICKS_LEFT.x, PICKS_LEFT.y):
			about.pack.append("lockpick")
	elif way == "begs":
		about.pack = about.pack.filter(func(id: String) -> bool: return not id in Civilian.FOOD)
	about.cares = float(posmod(hash([Flats.seed_now, about.id, "cares"]), 1000)) / 1000.0 < CARES
	var glow := RandomNumberGenerator.new() # of its own, so that nobody else changes by it
	glow.seed = hash([Flats.seed_now, about.id, "glow"])
	if not about.light and glow.randf() < Glowsticks.OWNS:
		about.pack.append(Glowsticks.COMMON[glow.randi_range(0, Glowsticks.COMMON.size() - 1)])
	if not way in [Outlaw.WAY, "wanders"] and glow.randf() < lerpf(CANDLES.x, CANDLES.y, about.get("careful", 0.5)):
		about.pack.append(Candle.ID)
	if not way in [Outlaw.WAY, "wanders", "begs"]: # these come last, so that everything above stays what it was
		if glow.randf() < SET_LIGHTS:
			about.pack.append(["puck_light", "lantern", "led_strip_blue", "led_strip_pink", "led_strip_green"][glow.randi_range(0, 4)])
			if glow.randf() < 0.5:
				about.pack.append("batteries")
		if glow.randf() < WARNERS * about.get("careful", 0.5):
			about.pack.append(SetLights.WARNER)
		elif glow.randf() < CAN_WIRES * about.get("careful", 0.5):
			about.pack.append(CanWires.ITEM)
		if about.get("cares", true) and glow.randf() < WORK_LIGHTS:
			about.pack.append("work_light")
	if one.career == NightGuard.CAREER:
		about.merge(NightGuard.ENTRY.duplicate(true), true)
	if way == Outlaw.WAY:
		Outlaw.joins(about)
	if VanceFamily.is_one(one):
		VanceFamily.complete(about, one)
	if about.does != Outlaw.WAY and one.get("medic", ""):
		_may_be_medic(about, one.medic)
	return about


## Some of those whose work or story fits can dress wounds, others in every game. They have a few things for it left.
static func _may_be_medic(about: Dictionary, written: String) -> void:
	var dice := RandomNumberGenerator.new() # of its own, so that nobody else changes by it
	dice.seed = hash([Flats.seed_now, about.id, "medic"])
	var chance := float(written.get_slice("|", 0))
	if dice.randf() >= chance:
		return
	about.medic = true
	about.medic_begins = written.get_slice("|", 1).strip_edges()
	about.medic_learned = written.get_slice("|", 2).strip_edges()
	var is_job := chance >= MEDIC_BY_TRADE
	about.pack.append("bandage")
	if is_job:
		about.pack.append("bandage")
	if is_job or dice.randf() < 0.4:
		about.pack.append("disinfectant")


static func _draw(dice: RandomNumberGenerator) -> String:
	var at := dice.randf()
	for way: String in WAYS:
		at -= WAYS[way]
		if at < 0.0:
			return way
	return "settles"


## Their entries, as they are by now, for the save.
static func of(people: Array[Folk]) -> Array:
	return people.filter(func(one: Folk) -> bool: return str(one.data.id).begins_with(ID)).map(func(one: Folk) -> Dictionary: return one.data.duplicate(true))


## Whether somebody with that career walks about alive, so that nothing else can look like them.
static func is_alive_as(game: Game, career: String) -> bool:
	var ids := [career] + Residents.RENAMED.keys().filter(func(before: String) -> bool: return str(Residents.RENAMED[before]).to_snake_case() == career).map(func(before: String) -> String: return before.to_snake_case())
	return ids.any(func(id: String) -> bool: return game.alife.person(ID + id) != null and game.alife.person(ID + id).is_out())
