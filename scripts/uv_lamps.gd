class_name UvLamps
extends RefCounted
## The three violet lights of the police (`game.uv_lamps`). They do to the Mimic what a violet glowstick does (see Glowsticks), where
## they stand and for as long as the generator of that floor runs. What it makes of them: ItsLamps. Converts do not mind them, and
## that is why it sends those to fold them up or to break them.
##
## They lie folded at STARTS when the game begins. Nobody thinks them worth anything before they know the lesson "uv", see LightLore.
## From then on officers fetch those that one of them has seen, and carry them to where they think it comes from, an hour of work for each: see
## DeedsOfLamps. Whoever carries one has a "uv_stand" with them, in the pack or in the bag, and it is not in `lights` then.

const ITEM := "uv_stand"
const MANY := 3
## Game hours to set one up.
const TAKES := 1.0
## So near to it, to each side, it burns.
const BURNS_TO := 340.0
## How likely anything finds people at home behind burning lamps, while nobody watches.
const FINDS := 0.15
## Where they lie until somebody needs them.
const STORE := "checkpoint_20"
const STORED_AT := [1500.0, 1556.0, 1612.0]
## Where they lie on the first day: the flat of the gamer, who built their own violet corner. See Flats.GAMERS.
const STARTS := [[Flats.GAMERS, 1010.0], [Flats.GAMERS, 1208.0], [Flats.GAMERS, 1500.0]]
## From how near an officer takes notice of one.
const NOTICES := 420.0
## Lights closer together than this do one and the same job.
const SAME := 200.0
## How much better another spot has to be before anybody carries one over there.
const WORTH_MOVING := 0.3
## How much it counts that they are afraid of a place, that it was near there, and for how many hours they think of that.
const FEARED := 0.6
const WAS_THERE := 0.7
const RECENT := 48.0
## Where one makes sense on their floor: the room, the spot, how much it matters by itself, and what they call it.
const SPOTS := {
	"door": ["hall_20_north", 866.0, 1.0, "in front of the base door"],
	"stairs": ["hall_20_south", 850.0, 0.9, "at the stairs"],
	"inside": ["checkpoint_20", 200.0, 0.7, "behind the base door"],
	"engine": ["machine_20", 480.0, 0.55, "at the generator"],
	"vent": ["checkpoint_20", 1540.0, 0.5, "under the vent beside the armory"],
	"lifts": ["hall_20_north", 420.0, 0.35, "at the elevator"],
	"west": ["hall_20_west", 640.0, 0.25, "in the west hall"],
	"east": ["hall_20_east", 640.0, 0.25, "in the east hall"],
}


class Light:
	extends RefCounted
	var of: UvLamps
	var place := ""
	var x := 0.0
	## From 0, folded up, to 1.
	var done := 0.0
	## The survivor has put it there, so there it stays.
	var pinned := false
	## "" for those of the police, else the flat to which it belongs. The police leave those alone.
	var flat := ""
	## An officer has seen it.
	var known := true
	## How often one of the converts has folded it up.
	var undone := 0
	var node: UvStand

	func is_up() -> bool:
		return done >= 1.0

	func is_fed() -> bool:
		return is_up() and UvLamp.fed.get(of._game.building.floor_of(place), false)


var lights: Array[Light] = []
## The survivor does it all.
var by_me := false
## What the survivor has suggested, the newest first. See SPOTS.
var asked := []
var _dealt := false
var _game: Game


func _init(game: Game) -> void:
	_game = game


## Call once in every frame.
func update() -> void:
	for number: int in Building.GENERATORS:
		UvLamp.fed[number] = _game.building.is_engine_on(number)
	if not _dealt:
		_dealt = true
		for i in STARTS.size():
			var door := Flats.door_of(STARTS[i][0])
			put(Building.place(door if door else STORE), STARTS[i][1] if door else STORED_AT[i]).known = door == ""
		_game.alife.family.deals_lights(self)
	for one in lights:
		_show(one)
		if not one.known:
			one.known = _game.alife.alive().any(func(who: Folk) -> bool: return who is Officer and who.place == one.place and who.is_awake() and absf(who.x - one.x) < NOTICES)


func _show(one: Light) -> void:
	if not _game.is_loaded(one.place):
		return
	var level := _game.place_called(one.place)
	if not is_instance_valid(one.node) or one.node.get_parent() != level:
		one.node = UvStand.new()
		one.node.stand(one, level)
	one.node.show_state()


# --- what they do ---------------------------------------------------------------------------------------------------------

## Those that are set up in a place, burning or not.
func of(place: String) -> Array:
	return lights.filter(func(one: Light) -> bool: return one.place == place and one.is_up())


func burn_in(place: String) -> bool:
	return of(place).any(func(one: Light) -> bool: return one.is_fed())


## How much of a violet light there is on somebody at `x`, from 0 to 1.
func at(place: String, x: float) -> float:
	var lit := 0.0
	for one: Light in lights:
		if one.place == place and one.is_fed():
			lit = maxf(lit, smoothstep(BURNS_TO, BURNS_TO * 0.4, absf(one.x - x)))
	return lit


## The nearest one that burns between two spots, or null.
func between(place: String, from: float, to: float) -> Light:
	var nearest: Light = null
	for one: Light in of(place):
		if one.is_fed() and one.x > minf(from, to) - BURNS_TO and one.x < maxf(from, to) + BURNS_TO and (nearest == null or absf(one.x - from) < absf(nearest.x - from)):
			nearest = one
	return nearest


## Whether the way into that room is lit by one, in there or in front of its door.
func shields(room: String) -> bool:
	return burn_in(Building.place(room)) or Building.ROOMS.has(room) and at(Building.place(Building.ROOMS[room][1]), Building.ROOMS[room][2]) > 0.5


# --- where they stand -----------------------------------------------------------------------------------------------------

func put(place: String, x: float) -> Light:
	var one := Light.new()
	one.of = self
	one.place = place
	one.x = x
	lights.append(one)
	_show(one)
	return one


func lift(one: Light) -> void:
	lights.erase(one)
	if is_instance_valid(one.node):
		one.node.be_gone()


## Hours of work on one of them. True once it stands.
func go_on(one: Light, hours: float) -> bool:
	one.done = minf(one.done + hours / TAKES, 1.0)
	if one.done > 0.999:
		one.done = 1.0
	_show(one)
	return one.is_up()


## One of the converts folds it up again. Its owners have to do the work once more.
func undo(one: Light) -> void:
	one.done = 0.0
	one.pinned = false
	one.undone += 1
	_show(one)


## Only parts are left of it, and everybody around has heard that.
func shatter(one: Light, by: Object) -> void:
	lift(one)
	Stash.drop(_game.place_called(one.place), Item.new("electric_scrap"), one.x)
	_game.sounds.play_from(one.place, "glass", _game, one.x, 1.0)
	_game.hint_from(one.place, one.x, 1.0)
	_game.alife.noise(one.place, one.x, 1.0, by, false, "bang")


## The one that does the job of a spot, set up or in the works.
func light_at(spot: String) -> Light:
	for one in lights:
		if one.place == Building.place(SPOTS[spot][0]) and absf(one.x - SPOTS[spot][1]) < SAME and (one.done > 0.0 or one.pinned) and one.flat == "":
			return one
	return null


## How much a light at that spot matters to one of them: by itself, by what they are afraid of and where they know it was.
func worth(spot: String, one: Civilian) -> float:
	var place := Building.place(SPOTS[spot][0])
	var much: float = SPOTS[spot][2] + FEARED * one.mind.fears(place)
	var known := one.mind.senses.last_known(Mind.IT)
	if known and known.place == place and _game.traces.now() - known.at < RECENT and absf(known.x - SPOTS[spot][1]) < 700.0:
		much += WAS_THERE
	if spot == "vent" and one.mind.knows_that("holes"):
		much += WAS_THERE
	return much + (10.0 - asked.find(spot) if spot in asked else 0.0)


## Where they want them, the best first, as many as there are left for them to place.
func wanted(one: Civilian) -> Array:
	var free := lights.filter(func(it: Light) -> bool: return not it.pinned and it.flat == "").size() + carried()
	var all := SPOTS.keys().filter(func(spot: String) -> bool: return light_at(spot) == null or not light_at(spot).pinned)
	var much := {}
	for spot: String in all:
		much[spot] = worth(spot, one)
	all.sort_custom(func(a: String, b: String) -> bool: return much[a] > much[b])
	return all.slice(0, free)


## Lights that somebody of theirs has on them.
func carried() -> int:
	return _game.alife.alive().filter(func(one: Folk) -> bool: return one is Officer and ITEM in one.pack).size()


## Where the next one goes, or "".
func free_spot(one: Civilian) -> String:
	for spot: String in wanted(one):
		if light_at(spot) == null:
			return spot
	return ""


## The one to fetch for that spot: a folded one, or else one that stands where it matters less. Null when it is not worth it.
func spare(one: Civilian, moves: bool) -> Light:
	var spot := free_spot(one)
	if spot == "":
		return null
	var folded := lights.filter(func(it: Light) -> bool: return it.done <= 0.0 and not it.pinned and it.known and it.flat == "")
	if folded:
		return folded[0]
	if not moves and not spot in asked:
		return null
	var keeps := wanted(one).map(func(at: String) -> Light: return light_at(at))
	var least: Light = null
	var much := worth(spot, one) - WORTH_MOVING
	for it in lights:
		if it.pinned or it.flat or it in keeps:
			continue
		var here := 0.0
		for at: String in SPOTS:
			if light_at(at) == it:
				here = maxf(here, worth(at, one))
		if here < much:
			much = here
			least = it
	return least


## One that somebody began with and left.
func unfinished() -> Light:
	for one in lights:
		if one.done > 0.0 and not one.is_up() and not one.pinned and one.flat == "":
			return one
	return null


# --- the survivor ---------------------------------------------------------------------------------------------------------

func _are_there_officers() -> bool:
	return _game.alife.alive().any(func(one: Folk) -> bool: return one is Officer)


## They let one of their own do it. Once nobody is left, they are anybody's.
func may_touch(one: Light) -> bool:
	if one.flat:
		return not _game.alife.family.is_somebody_home()
	return _game.alife.holding.is_colleague() or not _are_there_officers()


## Into the bag or the hands.
func take(one: Light) -> void:
	var hand: Array[Item] = [Item.new(ITEM)]
	if one.is_up():
		_game.sounds.play("screw", _game, one.x, 0.25)
		await _game.stand_facing(_game.survivor.world_x, 2.4 * _game.needs.slowness())
		if _game.is_seized() or not one in lights:
			return
	if not _game.inventory.take(hand, 0):
		_game.say("No room for it.")
		return
	lift(one)
	_game.sounds.play("soft", _game, one.x, 0.25)
	_game.be_heard(_game.survivor.position, 0.05)


## Out of the bag, at the spot that Placing has found. Then the work begins.
func set_down(item: Item, x: float) -> void:
	if not _game.gadgets._let_go_of(item):
		return
	var one := put(_game.level.scene_file_path, x)
	one.pinned = true
	work_on(one)


func work_on(one: Light) -> void:
	one.pinned = true
	_game.sounds.play("screw", _game, one.x, 0.25)
	var worked: float = await _game.work_for((1.0 - one.done) * TAKES)
	if not one in lights:
		return
	if not go_on(one, worked):
		_game.say("It isn't finished.")
	elif one.is_fed():
		_game.say("It stands, and it burns.")
	else:
		_game.say("It stands. It only needs the generator of this floor.")


## Where they should put one. The newest counts most.
func suggest(spot: String) -> void:
	asked.erase(spot)
	asked.push_front(spot)
	asked.resize(mini(asked.size(), MANY))
	if by_me or lights.all(func(one: Light) -> bool: return one.pinned or one.flat != ""): # they need one to do it with
		give_back()


## Whether it stands right there, up or not, or null.
func near(place: String, x: float) -> Light:
	for one in lights:
		if one.place == place and absf(one.x - x) < 6.0:
			return one
	return null


## Where one would go that is to stand where I am: never halfway in a wall.
func spot_here() -> float:
	var room := _game.level.space_around(_game.survivor.world_x)
	return roundf(clampf(_game.survivor.world_x, room.x + Deed.ARM, maxf(room.x + Deed.ARM, room.y - Deed.ARM)))


## Why none can stand or burn where I am, in the words of an officer, or "".
func trouble_here() -> String:
	var level := _game.level
	var x := spot_here()
	if level.low:
		return OrdersTalk.UV_LOW
	if level.outdoors:
		return OrdersTalk.UV_OUTSIDE
	if level.is_on_stairs(x):
		return OrdersTalk.UV_STAIRS
	if of(level.scene_file_path).any(func(one: Light) -> bool: return absf(one.x - x) < Deed.ARM):
		return OrdersTalk.UV_THERE
	var number := _game.building.floor_of(level.scene_file_path)
	if not Building.GENERATORS.has(number):
		return OrdersTalk.UV_NO_ENGINE
	if not _game.building.is_engine_on(number):
		return OrdersTalk.UV_ENGINE_OFF
	return OrdersTalk.UV_NONE if not lights.any(func(one: Light) -> bool: return one.known and one.flat == "") and carried() == 0 else ""


## One that nobody has begun to set up, or null.
func folded() -> Light:
	for one in lights:
		if one.done <= 0.0 and one.known and one.flat == "": # not what belongs to the Vances
			return one
	return null


## Those of which one has to move when `whom` are to put one up. None while there is one to spare.
func to_choose(whom: Array) -> Array:
	var has := whom.any(func(one: Folk) -> bool: return one is Officer and ITEM in one.pack)
	return [] if has or folded() else lights.filter(func(one: Light) -> bool: return one.known and one.flat == "")


## "at the stairs", or the room.
func where(one: Light) -> String:
	for spot: String in SPOTS:
		if light_at(spot) == one:
			return SPOTS[spot][3]
	return TeamworkTalk.spot(_game, one.place)


## They place them again, those as well that stand where I put them.
func give_back() -> void:
	by_me = false
	for one in lights:
		one.pinned = false


func words() -> String:
	return "%d of %d UV lights up%s%s" % [lights.filter(func(one: Light) -> bool: return one.is_up()).size(), lights.size() + carried(), ", placed by the player" if by_me else "", ", asked for: " + ", ".join(asked) if asked else ""]


func to_save() -> Dictionary:
	return {lights = lights.map(func(one: Light) -> Array: return [one.place, one.x, one.done, one.pinned, one.known, one.undone, one.flat]), by_me = by_me, asked = asked.duplicate()}


## A save from before they were carried about has none yet, and gets them in the storage.
func from_save(kept: Dictionary) -> void:
	for one: Light in lights.duplicate():
		lift(one)
	_dealt = kept.has("lights")
	for row: Array in kept.get("lights", []):
		var one := put(row[0], row[1])
		one.done = row[2]
		one.pinned = row[3]
		one.known = row[4]
		one.undone = row[5]
		one.flat = row[6]
	by_me = kept.get("by_me", false)
	asked = kept.get("asked", []).duplicate()
