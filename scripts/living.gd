class_name Living
extends RefCounted
## How a few people get by: what they do with a day when nothing is after them. A way of living is a line in WAYS, which says
## how much they put by and what they do at all; each of those is a Deed. The most useful one is done next. What they put by
## lies in a real drawer in their home, where anybody can find it, and they go out again whenever it is less than that. Sight, hearing, fear and fights stay with Band and Mind.
##
## To give somebody one of these ways of living, put its name under `does` in their entry (see Folk.DATA).

## `breaks_in`: false for those who never open a locked door. `stock`: with so many meals they are content, from the boldest to the most cautious, see `caution`. `rests`: seconds they stay in between, about. `robs`: lives off others, and `outlaw` is Outlaw. `prowls`: how often they walk the halls instead of a rest when they roam, and `floors` how far up and down. `stays`: boards the door after a fright, see Mind.is_afraid. `security` is NightGuard, `family_man` is VanceMan and `runaway` is Runaway, and `stays_put`: neither hunger nor fear drives them out of their home.
const WAYS := {
	"settles": {name = "Settles down", note = "Keeps some food at home, and boards up the door after a fright", stock = [1, 4], water = 2, rests = Vector2(45.0, 130.0), stays = true,
		deeds = ["search", "pick_up", "strip_body", "drink", "store", "fetch", "board_up", "scout", "move", "leave_word", "call_out", "beg", "plead", "ask_soldiers", "mourn", "bag_body", "swap", "visit", "bring", "look_around", "clear_way", "light", "let_light_in", "candle", "by_candle", "set_light", "take_light", "power", "engine", "gather_engine", "find_plug", "take_plug", "open_to_engine", "mains", "pick_door"]},
	"moves": {name = "Moves house", note = "Like that, but takes everything to another flat every day or two", stock = [1, 4], water = 2, rests = Vector2(45.0, 130.0), stays = true,
		deeds = ["search", "pick_up", "strip_body", "drink", "store", "fetch", "board_up", "scout", "move", "leave_word", "call_out", "beg", "plead", "ask_soldiers", "mourn", "bag_body", "swap", "visit", "bring", "look_around", "clear_way", "light", "let_light_in", "candle", "by_candle", "set_light", "take_light", "power", "engine", "gather_engine", "find_plug", "take_plug", "open_to_engine", "mains", "pick_door"]},
	"wanders": {name = "Wanders", note = "Another flat every night, never boarded up, and carries little", stock = [1, 2], water = 1, rests = Vector2(40.0, 110.0), stays = false,
		deeds = ["search", "pick_up", "strip_body", "drink", "scout", "move", "leave_word", "call_out", "beg", "plead", "ask_soldiers", "mourn", "bag_body", "swap", "visit", "bring", "look_around", "clear_way", "light", "let_light_in", "candle", "by_candle", "set_light", "take_light", "roam", "pick_door"]},
	"expands": {name = "Takes over flats", note = "Puts food by, then takes the next flat as well", stock = [1, 4], water = 2, rests = Vector2(45.0, 130.0), stays = true,
		deeds = ["search", "pick_up", "strip_body", "drink", "store", "fetch", "claim", "board_up", "scout", "move", "leave_word", "call_out", "ask_soldiers", "mourn", "bag_body", "swap", "visit", "bring", "look_around", "clear_way", "light", "let_light_in", "candle", "by_candle", "set_light", "take_light", "power", "engine", "gather_engine", "find_plug", "take_plug", "open_to_engine", "mains", "pick_door"]},
	"robs": {name = "Robs people", note = "Takes food from others, me included. Runs from soldiers", stock = [1, 4], water = 2, rests = Vector2(25.0, 85.0), stays = false, robs = true,
		deeds = ["rob", "search", "pick_up", "strip_body", "bag_body", "drink", "store", "fetch", "scout", "move", "leave_word", "look_around", "clear_way", "light", "let_light_in", "candle", "by_candle", "set_light", "take_light", "power", "engine", "gather_engine", "find_plug", "take_plug", "open_to_engine", "mains", "bring", "roam", "pick_door"]},
	"holds_up": {name = "Robber with a gun", note = "Holds people up, puts them in handcuffs and takes what they have, me included. Shoots soldiers and police, and everybody once faces can lie", stock = [2, 4], water = 2, rests = Vector2(10.0, 30.0), stays = false, robs = true, outlaw = true, prowls = 0.9, floors = 3,
		deeds = ["hold_up", "lead_away", "guard_girl", "ask_ransom", "fetch_ransom", "search", "pick_up", "strip_body", "drink", "store", "fetch", "scout", "move", "look_around", "clear_way", "light", "let_light_in", "roam", "pick_door"]},
	"begs": {name = "Begs", note = "Cannot get through a locked door, and asks others for food, me included", stock = [1, 2], water = 1, rests = Vector2(25.0, 85.0), stays = true, breaks_in = false,
		deeds = ["plead", "beg", "search", "pick_up", "strip_body", "drink", "store", "fetch", "board_up", "scout", "move", "leave_word", "call_out", "ask_soldiers", "mourn", "bag_body", "swap", "look_around", "clear_way", "light", "let_light_in", "candle", "by_candle", "set_light", "take_light", "visit", "bring"]},
	"hoards": {name = "Stays in", note = "Has a stockpile and does not go out for more. Once it is gone they live like the others", stock = [6, 10], water = 5, rests = Vector2(120.0, 400.0), stays = true, breaks_in = false,
		deeds = ["pick_up", "drink", "store", "fetch", "board_up", "scout", "move", "leave_word", "ask_soldiers", "mourn", "bag_body", "swap", "light", "let_light_in", "candle", "by_candle", "set_light", "take_light", "bring", "pick_door"]},
	"shelters": {name = "Shelters with the police", note = "Stays at the checkpoint and eats what the officers bring", stock = [5, 5], water = 2, rests = Vector2(90.0, 260.0), stays = false, shared = true, guest = true, indoors = true,
		deeds = ["drink", "store", "fetch", "ask_soldiers", "swap", "gear_for_police", "wash", "toilet"]},
	"volunteers": {name = "Scavenges for the police", note = "Lives at the checkpoint and goes out for food and water, for everybody there", stock = [14, 16], water = 14, rests = Vector2(90.0, 260.0), stays = false, shared = true, guest = true, breaks_in = false,
		deeds = ["search", "pick_up", "drink", "store", "fetch", "ask_soldiers", "swap", "bag_body", "gear_for_police", "wash", "toilet"]},
	"stands_guard": {name = "Night guard", note = "Stands at the scanner and outside the NYPD, walks floor 20, does jobs for the police, and goes out for food when he runs low", stock = [2, 3], water = 2, rests = Vector2(15.0, 45.0), stays = false, shared = true, security = true, stays_put = true,
		deeds = ["stand_watch", "guard_round", "check_in", "police_job", "bring_to_police", "search", "pick_up", "strip_body", "drink", "store", "fetch", "scout", "move", "bag_body", "light", "let_light_in"]},
	"heads_family": {name = "Head of the Vances", note = "Sends his guards after his daughters, repairs the intercom, calls for help, keeps the power on, and stays at home while his men get the food", stock = [7, 9], water = 5, rests = Vector2(20.0, 60.0), stays = false, stays_put = true, family_man = true, breaks_in = false,
		deeds = ["pay_ransom", "family_search", "family_mend", "family_call", "family_shut", "family_uv", "search", "pick_up", "drink", "store", "fetch", "ask_soldiers", "bag_body", "light", "let_light_in", "candle", "by_candle", "set_light", "take_light", "power", "engine", "gather_engine", "find_plug", "take_plug", "mains"]},
	"guards_family": {name = "Guard of the Vances", note = "Stands outside 2202 or beside the family, by turns, walks floor 22, looks for the daughters when he is sent, and goes out for food for all of them", stock = [3, 4], water = 3, rests = Vector2(4.0, 10.0), stays = false, stays_put = true, family_man = true, breaks_in = false,
		deeds = ["pay_ransom", "guard_search", "guard_near", "family_uv", "guard_family", "guard_halls", "search", "pick_up", "strip_body", "drink", "store", "fetch", "bag_body", "light", "let_light_in", "set_light", "take_light"]},
	"runs_off": {name = "Runs off", note = "Runs from door to door, loud, and asks for shelter, until floor 20", stock = [1, 2], water = 1, rests = Vector2(12.0, 30.0), stays = false, stays_put = true, guest = true, runaway = true, breaks_in = false, deeds = []},
	"patrols": {name = "Police patrol", note = "Searches the floors around the checkpoint and brings people there", stock = [14, 16], water = 14, rests = Vector2(25.0, 80.0), stays = false, shared = true, police = true, kicks = 6.0,
		deeds = ["escort", "take_tag", "ask_family", "check_family", "report", "tend", "collect", "assist", "signal", "open_roof", "hang_rope", "clear_stairs", "pick_door", "await", "move_up", "scout_route", "hang_note", "strip_body", "bag_body", "supply", "kit_up", "start_engine", "secure", "weld", "deposit", "drink", "fetch", "ask_help", "sound_off", "knock", "check_doors", "clear_post", "clear_radio_way", "force_store", "fetch_part", "fit_part", "repair_radio", "call_radio", "hold_post", "roam", "set_light", "take_light", "base_light", "let_light_in", "set_uv", "set_gear", "ask_gear", "pin_map", "mend_mains", "wash", "toilet"]},
	"guards": {name = "Police post", note = "Holds the checkpoint, sees to its light and its vents", stock = [14, 16], water = 14, rests = Vector2(30.0, 90.0), stays = false, shared = true, police = true, kicks = 14.0,
		deeds = ["escort", "take_tag", "ask_family", "check_family", "report", "tend", "collect", "guard_flight", "open_roof", "catch_up", "strip_body", "bag_body", "supply", "kit_up", "start_engine", "secure", "weld", "deposit", "drink", "fetch", "ask_help", "check_doors", "clear_post", "fit_part", "repair_radio", "call_radio", "hold_post", "watch_screens", "guard_stairs", "walk_floor", "set_light", "take_light", "base_light", "let_light_in", "set_uv", "set_gear", "ask_gear", "pin_map", "wash", "toilet"]},
}
const ROBBERS := "bandits"
const LEAVING := ["pack", "leave"]
## What those who stay indoors go out for: the way back, and what they have promised the survivor.
const FOR_GUESTS := ["go_home", "guest", "look_for", "gear_for_police", "wash", "toilet"] + CLEANS
## What everybody does at home, whatever their way of living, see DeedsOfCleaning. The last two are only for the base of the police.
const CLEANS := ["bin_trash", "tidy", "mop", "assign_cleaning", "clean_duty"]
## How often they kick in a door that is locked, at the most, and what they do not even try.
const KICKS_EVERY := 14.0
const TOO_HARD := 9
## Hours in one flat until those who move want another one, and a door that boards were taken from is left alone.
const STAYS := Vector2(26.0, 60.0)
const WANDERER_STAYS := Vector2(7.0, 16.0)
## Seconds to take boards down from their own door.
const UNBOARDS := 4.0
## Hours without food at home until somebody gives up on how they live.
const DESPERATE := 10.0
## Every day makes it worse, up to this many days after the first. See `desperation`.
const WORST_AFTER := 5.0
## Seconds to pick the lock of a front door, and how loud that is. Each lock takes one pick, which stays in it.
const PICKS_FOR := 14.0
const PICKS_LOUD := 0.12
## Hours in which nobody goes back to where somebody has just driven them off.
const DRIVEN_OFF := 3.0
const MOST_HOMES := 3
## How often somebody who knows when it sleeps waits for that before they go out for something that can wait.
const WAITS_FOR_IT := 0.6
const LOOKS_AT_DOOR := 1.3

var way := "settles"
## So many meals are enough. It depends on who they are, and is set once.
var enough := 0:
	get:
		if enough == 0 and band.leader():
			var from: Array = WAYS[way].stock
			enough = (roundi(lerpf(from[0], from[1], caution())) + (0 if way != "expands" else 1)) * maxi(1, own().size() if way != "hoards" and not is_shared() else 1)
		return maxi(enough, goal_meals)
## So many their group wants them to have, see Groups.
var goal_meals := 0
## The home they had when it all began. They have lived there for years and know what is in every drawer of it.
var knows_home := ""
## What they are doing now, see Deed, or {}.
var job := {}
## Where they have put food by: {place: name of the drawer}, and how many meals and bottles lay there when they left.
var stores := {}
var counted := {}
## Homes whose door was whole when they last looked, and what was done to them by somebody they did not see: {what: {place, at}}.
var whole := {}
var wronged := {}
## Other flats that are theirs as well.
var also := []
## Flats that somebody left when they moved in with the others, and whose things are still there: [[room, id of whose], ...].
var to_bring := []
var since := 0.0
var moves_at := 0.0
## The flat they have looked at and want to move into, and whether they have to leave where they are, because it came there.
var next_home := ""
## Where they lived before, until whoever should know has been told.
var old_home := ""
var must_go := false
## They were sent away and may fetch their things first, see DeedsOfLeaving.Pack.
var packs := false
var kicked_at := -INF
var hungry_since := -1.0
## Things that are only done now and then: what, and the hour of the last time.
var done_at := {}
## Drawers they have been through: "place name".
var been_through := {}
## Whether and how they want to get out of here.
var escape: Escape
var game: Game
var band: Band
## They have looked at the generator, and its plug is gone.
var needs_plug := false
## They have looked at the switch of their hall, and it is broken.
var needs_scrap := false
## How they last saw the generator of their floor: "runs", "has plug", "no plug" or "wrecked". Empty before they looked.
## For officers it comes before everything but danger and hunger, see DeedsOfPolice.StartEngine.
var engine := ""
## They were out and want to sit down first.
var _is_tired := false
## A week at home before the game began: see _has_eaten_at_home.
var _ate := false
var _there := 0.0
var _picks := 0.0
var _unboards := 0.0


func _init(of_game: Game, whose: Band, how: String) -> void:
	game = of_game
	band = whose
	escape = Escape.new(self)
	live_so(how)


func live_so(how: String) -> void:
	way = how
	enough = 0
	since = now()
	moves_at = next_move()
	next_home = ""
	must_go = false


## From 0, bold or careless, to 1, who stays in and puts by: most are near the middle. It decides how much is enough, how
## often they go out for no other reason than to see what is there, how long they stay in, and how long a fright lasts.
func caution() -> float:
	var first := band.leader()
	return caution_of(first.data) if first else 0.5


static func caution_of(about: Dictionary) -> float:
	return clampf(0.5 + (about.get("careful", 0.5) - 0.3) - (about.get("brave", 0.5) - 0.45) * 0.8, 0.0, 1.0)


## From 0 on the first day to 1: the longer it goes on, the more people do what they would not have done before. They kick in
## doors more often, beg sooner, shout sooner, and turn to robbing more easily.
func desperation() -> float:
	return clampf((game.clock.day - 1 + game.clock.hour / 24.0 - 0.3) / WORST_AFTER, 0.0, 1.0)


func next_move() -> float:
	var span := STAYS if way != "wanders" else WANDERER_STAYS
	return now() + randf_range(span.x, span.y)


func now() -> float:
	return game.traces.now()


## Everybody who goes along, as far as they own anything.
func own() -> Array:
	return band.members.filter(func(one: Folk) -> bool: return one is Civilian and one.is_out())


## In their flat, also upstairs or in a closet.
func is_at_home() -> bool:
	return band.home != "" and Building.home_of(Building.short(band.place())) == band.home


func home_path() -> String:
	return Building.place(band.home) if band.home else ""


## The room with the drawers they put things into. At the base of the police that is a room of its own, with the gun safe.
func store_path() -> String:
	return Police.storage() if band.home and band.home == Police.post() else home_path()


## Whether that is where they live, also upstairs or behind a door in there.
func is_in_home(path: String) -> bool:
	return band.home != "" and Building.home_of(Building.short(path)) == band.home


func content() -> bool:
	return meals() >= maxi(enough, escape.wants_meals()) and bottles() >= mini(WAYS[way].water, 1 if taps_run() else 9)


## Somebody who does not sit at home for long.
func prowls() -> bool:
	return WAYS[way].has("prowls")


func is_robbing() -> bool:
	return job.get("deed", "") == "rob"


func is_afraid() -> bool:
	return own().any(func(one: Civilian) -> bool: return one.mind.is_afraid())


func meals() -> int:
	return _carried(func(one: Civilian) -> int: return one.kit.rations) + stored(Civilian.FOOD)


func bottles() -> int:
	return _carried(func(one: Civilian) -> int: return one.kit.water) + stored(["water"])


func _carried(what: Callable) -> int:
	return own().reduce(func(sum: int, one: Civilian) -> int: return sum + what.call(one), 0)


## Where a whole group puts its things: every drawer there, those with something to eat first.
func drawers() -> Array:
	var path := store_path()
	if not uses_every_drawer():
		return [store()] if store() else []
	if path == "" or not game.is_loaded(path):
		return []
	var all := game.place_called(path).get_children().filter(func(node: Node) -> bool: return node is Stash and not node is Corpse and not node.on_floor and not node.is_queued_for_deletion())
	for drawer: Stash in all:
		drawer._fill()
	return all


## With the police, and with the survivor: everybody takes from everywhere.
func shares_drawers() -> bool:
	return WAYS[way].get("shared", false) or lives_with_player()


## They live in the flat that was theirs before all this.
func is_in_own_flat() -> bool:
	return knows_home != "" and band.home == knows_home


## Nobody has to look for their own things.
func uses_every_drawer() -> bool:
	return shares_drawers() or is_in_own_flat()


## The survivor has asked them to, see Favors.move_in.
func lives_with_player() -> bool:
	return band.home == Flats.HOME


func store() -> Stash:
	var path := store_path()
	if uses_every_drawer():
		var all := drawers()
		for wants: Callable in [func(item: Item) -> bool: return item != null and item.id in Civilian.FOOD, func(item: Item) -> bool: return item == null]:
			for drawer: Stash in all:
				if drawer.items.any(wants):
					return drawer
		return null
	if not stores.has(path) or not game.is_loaded(path):
		return null
	return game.place_called(path).get_node_or_null(stores[path]) as Stash


func stored(kinds: Array) -> int:
	return drawers().reduce(func(sum: int, drawer: Stash) -> int: return sum + drawer.items.filter(func(item: Item) -> bool: return item != null and item.id in kinds).size(), 0)


## Somebody asks for it at the door: what they could spare of what lies in their drawer comes out. The rest goes back later.
func takes_out(one: Civilian, what: String, many: int) -> void:
	var drawer := store()
	if drawer == null or one.place != store_path():
		return
	for i in drawer.items.size():
		var item: Item = drawer.items[i]
		if many > 0 and item and Trading.kind_of(item.id) == what:
			drawer.items[i] = null
			one.gets(item.code())
			many -= 1


## Somebody who stands there takes one of these out of a drawer.
func takes_from_drawer(id: String, one: Civilian) -> bool:
	if one.place != store_path():
		return false
	for drawer: Stash in drawers():
		for i in drawer.items.size():
			if drawer.items[i] and drawer.items[i].id == id:
				drawer.items[i] = null
				drawer.changed()
				return true
	return false


func is_mine(room: String) -> bool:
	return room != "" and (room == band.home or room in also)


## Before they lie down: whether something still burns that they put out first.
func puts_lights_out(one: Civilian) -> bool:
	if one != band.leader() or one.stands_tall():
		return false
	var out := Deeds.best(self, one, ["lights_out"])
	if out:
		_begin(out)
	return not out.is_empty()


## Now and then: whether so many hours have passed since they last did it.
func is_due(what: String, hours: float) -> bool:
	return now() - done_at.get(what, -INF) >= hours


func has_searched(drawer: String) -> void:
	been_through[drawer] = now()


func has_searched_all(path: String) -> void:
	band.has_searched(path)


func did(what: String) -> void:
	done_at[what] = now()


# --- the world around them ----------------------------------------------------------------------------------------------

func taps_run() -> bool:
	return game.water_works


## A tap may give something there: they have not found it dry yet.
func may_draw(path: String) -> bool:
	return game.water_works or game.blackout.happened and is_due("dry " + Building.home_of(Building.short(path)), 72.0)


## The front door's boards from inside, or null.
func boards(room: String) -> Barricade:
	return game.place_called(Building.place(room)).get_node_or_null("ToHallway/Barricade") as Barricade if room and Flats.exists(Building.place(room)) else null


func is_boarded() -> bool:
	if band.home == "" or not game.is_loaded(home_path()):
		return false
	var up := boards(band.home)
	return up != null and up.is_up()


func is_shut_in() -> bool:
	return is_at_home() and is_boarded()


## Doors with a card reader and doors that part of the story hangs on stay shut to them, and so does whatever holds too well.
func may_kick(room: String) -> bool:
	return breaks_in() and now() - kicked_at > WAYS[way].get("kicks", KICKS_EVERY * lerpf(1.0, 0.45, desperation())) and not Extras.CARDS.has(room) and not Building.is_metal(room) and not Building.is_fortified(room) and Building.is_apartment(room) \
		and game.building.doors.get(Building.place(room), 99) <= TOO_HARD and not game.building.is_shut_in(Building.place(room)) and not band._is_theirs(Building.place(room))


## Those who live under the roof of the police: officers, and whom they have taken in. Nobody joins, leaves or argues there. The night
## guard is on duty as well.
func is_shared() -> bool:
	return WAYS[way].get("shared", false)


## Taken in by the police. It is their place: a guest sends nobody away and picks no fight there.
func is_guest() -> bool:
	return WAYS[way].get("guest", false)


## Those who do not go out by themselves, unless they starve.
func is_indoors() -> bool:
	return WAYS[way].get("indoors", false)


func breaks_in() -> bool:
	return WAYS[way].get("breaks_in", true)


## The first of them who knows how to pick a lock and still has something to do it with, or null.
func picker() -> Civilian:
	for one: Civilian in own():
		if one.is_fit() and one.data.picks and "lockpick" in one.pack:
			return one
	return null


## The lock of a front door, if a pick helps with it. Steel doors and those with a story stay shut, and boards behind the door
## they only notice afterwards.
func lock_of(room: String) -> LockedDoor:
	if not has_key(room) and (Building.is_metal(room) or not Building.is_apartment(room)) or Extras.CARDS.has(room) or not Building.ROOMS.has(room) or game.building.is_shut_in(Building.place(room)) or band._is_theirs(Building.place(room)):
		return null
	for node: Node in game.place_called(Building.place(Building.ROOMS[room][1])).get_children():
		if node is LockedDoor and node.leads_to == Building.place(room) and node.locked and node.pins > 0 and not node.is_bolted():
			return node
	return null


## Whoever cares about the power has a key to the machine room of the floor where they live.
func has_key(room: String) -> bool:
	return home_path() != "" and Sweep.engine_at(game.building.floor_of(home_path())).front() == room and own().any(func(one: Civilian) -> bool: return one.data.get("cares", true))


func may_pick(room: String) -> bool:
	if way == "volunteers":
		return keys_from() != null and keys_from()._has_way_in(room)
	return _has_way_in(room) or may_force(room)


## With a key or a pick, and not with force.
func _has_way_in(room: String) -> bool:
	return (has_key(room) or breaks_in() and picker() != null) and lock_of(room) != null


## With tools that are good for that: any door that is only locked, steel ones and those with a card reader too, but not that of the survivor,
## and not the one that holds the police for hours, see PoliceRadio.PRIES.
func may_force(room: String) -> bool:
	var first := band.leader() as Civilian
	return breaks_in() and first != null and Building.ROOMS.has(room) and room != PoliceRadio.LIES_IN and not band._is_theirs(Building.place(room)) and not game.building.is_shut_in(Building.place(room)) and Toolbox.beside(first) != null


## Whether it will be tools, since nothing quieter is left.
func _forces(room: String) -> bool:
	return Building.ROOMS.has(room) and not _has_way_in(room) and may_force(room)


func _force_open(room: String) -> void:
	if Toolbox.spend(Toolbox.beside(band.leader())):
		Toolbox.open_door(game, room)
		be_loud(band.leader(), Toolbox.FORCES_LOUD, "locked")


## Whoever goes out for the police gets the keys of their floor from them.
func keys_from() -> Duty:
	for other: Band in game.alife.bands:
		if other.living is Duty and other.home == band.home and other.is_alive():
			return other.living
	return null


## The lock is open, for everybody from now on, and the pick stays in it.
func pick_open(room: String) -> void:
	if way == "volunteers":
		keys_from().pick_open(room)
		return
	if _forces(room):
		_force_open(room)
		return
	var door := lock_of(room)
	var who := picker()
	if door and (who or has_key(room)):
		if not has_key(room):
			who.loses("lockpick")
		door.locked = false
		game.sounds.play_from(Building.place(Building.ROOMS[room][1]), "pin_sets", game, Building.ROOMS[room][2], 0.5)


## Whether there is a way, as far as the door at least.
func can_go(one: Civilian, a_job: Dictionary, deed: Deed) -> bool:
	if deed.goes_anywhere: # it has looked for a way itself
		return true
	if one.mind.keep_out.bars(a_job.place, deed.dares):
		return false
	if band.is_way_to(a_job.place, a_job.x):
		return true
	var room := Building.home_of(Building.short(a_job.place))
	if not Building.ROOMS.has(room) or room == band.home or not (deed.gets_in and may_pick(room)) and (deed.at_locked(self, one, room) == Deed.Entry.LEAVES or not may_kick(room)):
		return false
	return band._can_reach(Building.place(Building.ROOMS[room][1]), Building.ROOMS[room][2], deed.dares)


## Everybody around hears that, and the monster too.
func be_loud(one: Civilian, loud: float, sound := "") -> void:
	if sound:
		game.sounds.play_from(one.place, sound, game, one.x, clampf(loud, 0.2, 0.9))
	game.hint_from(one.place, one.x, loud)
	game.alife.noise(one.place, one.x, loud, one)
	game.mimic.hear_people(one.place, one.x, loud, one.id_of())


## Whether they want to live somewhere else by now. Only those who move or wander do that without a reason.
func wants_out() -> bool:
	return has_to_go() or way in ["moves", "wanders"] and now() >= moves_at and not escape.travels()


## Whether they let the player know where they live from now on.
func tells_player() -> bool:
	return LeftNotes.knows_player(band.leader()) and band.faction() != ROBBERS


func has_to_go() -> bool:
	return must_go and not stays_put() or band.home == ""


func stays_put() -> bool:
	return WAYS[way].get("stays_put", false)


## They live here no longer, and leave no note about it. What is still in the drawers stays there.
func lose_home() -> void:
	stores.erase(home_path())
	counted.erase(home_path())
	band.home = ""
	old_home = ""
	next_home = ""
	must_go = false
	packs = false


## Somebody told them to stay away, and they do: what they have there is lost, unless they may pack it.
func is_sent_away(may_pack := false) -> void:
	var first := band.leader()
	also = also.filter(func(room: String) -> bool: return not first.mind.keep_out.bars(Building.place(room)))
	if band.home and first.mind.keep_out.bars(home_path()):
		packs = may_pack
		if not may_pack:
			lose_home()
	choose()


# --- what next -----------------------------------------------------------------------------------------------------------

func is_busy() -> bool:
	return not job.is_empty() and band._for < Deeds.of(job.deed).lasts


## What they may do, see WAYS.
func deeds() -> Array:
	return WAYS[way].deeds


## Called by Band when nothing else matters more.
func choose() -> void:
	var first := band.leader() as Civilian
	if first and game.alife.partners.holds(first):
		return
	stop()
	if first == null:
		return
	DeedsOfEngine.listens(self, first)
	_has_eaten_at_home(first)
	if first.yields.cuffed: # their hands are good for nothing, see Stops
		_rest(0.2)
		return
	if game.alife.madness.takes_over(self, first):
		return
	_think_over(first)
	_mind_store(first)
	game.alife.groups.think(self, first)
	escape.think(first)
	share_out()
	_mind_door(first)
	_mind_culprit(first)
	if band.home and (old_home == "" or not tells_player()):
		old_home = band.home
	if must_go and first.mind.fears(home_path()) < DeedsOfHome.Scout.TOO_SCARED and not first.mind.hive.is_neighbor(): # it was long ago
		must_go = false
	if _has_to_leave(first):
		var out := Deeds.best(self, first, LEAVING)
		if out:
			_begin(out)
			return
	if game.favors.is_watching(first): # that does not wait until morning
		var post := Deeds.best(self, first, ["watch"])
		if post:
			_begin(post)
			return
	var seeks := has_to_go() and (next_home != "" or is_due("scout", DeedsOfHome.Scout.EVERY)) # before they can sleep
	if not seeks and Person.is_in(first.schedule[0], game.clock.hour) and (band.home == "" or is_at_home() or not _is_starving(first)):
		_rest(0.3)
		return
	var stays_in := _is_told_to_stay_in(first)
	var next := Deeds.best(self, first, _deeds())
	if first.mind.knows_that("sleeps") and first.mind.sleeps_at != Vector2.ZERO and next and next.worth < 1.0 and Deeds.of(next.deed).goes_out and not is_in_home(next.place):
		if first.mind.thinks_it_sleeps(): # now or never
			_is_tired = false
		elif randf() < WAITS_FOR_IT:
			next = {}
	if stays_in and next and not is_in_home(next.place) and next.deed != "go_home":
		next = {}
	if is_indoors() and next and not is_in_home(next.place) and next.deed not in FOR_GUESTS and not _is_starving(first):
		next = {}
	if _is_tired and next and next.worth < 1.0 and Deeds.of(next.deed).goes_out and not is_in_home(next.place):
		next = {}
	var catches_breath := _is_tired and is_shared() # they sit down, and then go on with it
	_is_tired = false
	if next and (not is_shut_in() or not Deeds.of(next.deed).goes_out or next.worth >= 1.0 or not (is_afraid() or escape.boards_in())): # until the fright is over only what is urgent counts
		_begin(next)
		return
	if "roam" in deeds() and not stays_in and not catches_breath and randf() < WAYS[way].get("prowls", 0.6):
		var halls := band._halls_around(WAYS[way].get("floors", 1))
		if prowls(): # out of those they can get to
			halls = halls.filter(func(hall: String) -> bool: return band._can_reach(hall, band._middle(hall)))
		var to := first.mind.stalest(halls)
		if to and band._can_reach(to, band._middle(to)):
			band.want(Band.Wants.ROAM, [to, band._middle(to)])
			return
	_rest(1.0 if not is_shut_in() or not (is_afraid() or escape.boards_in()) else 3.0)


## One of them is a medic and knows of somebody who is hurt: they leave what they are at and go there.
func goes_to_the_hurt() -> bool:
	var first := band.leader() as Civilian
	if first == null or not first.is_awake() or job.get("deed", "") in ["tend"] + LEAVING or is_shared() or game.medics.medic_in(band) == null:
		return false
	var next := Deeds.of("tend").plan(self, first)
	if next.is_empty() or not can_go(first, next, Deeds.of("tend")):
		return false
	stop()
	next.deed = "tend"
	_begin(next)
	return true


func _begin(next: Dictionary) -> void:
	job = next
	band.want(Band.Wants.DO, [job.place, job.x])
	band._for = 0.0 # each has its own time, also right after another
	_there = 0.0


## They may not be here, or still have to get their things out. That does not wait until morning.
func _has_to_leave(one: Civilian) -> bool:
	return packs or one.mind.keep_out.bars(one.place)


## Everybody goes home when the soldiers tell them to, and writes to the neighbours. The night guard does not board himself in: somebody has to stand outside.
func _deeds() -> Array:
	var first := band.leader() as VanceMan
	var others: Array = first.leaves_to_his_men() if first else []
	return deeds().filter(func(id: String) -> bool: return Deeds.ALL.has(id) and not id in others) + ["go_home", "guest", "watch", "look_for"] + CLEANS + (["take_own"] if is_in_own_flat() else []) + game.alife.groups.adds(band).filter(func(id: String) -> bool: return not id in deeds() and not id in others) + escape.deeds() + ([] if WAYS[way].get("police", false) else ["warn"] if WAYS[way].get("security", false) or WAYS[way].get("family_man", false) else ["warn", "board"])


## The soldiers have sent them home, or the survivor has talked them into it. Hunger is worse than that.
func _is_told_to_stay_in(one: Civilian) -> bool:
	return band.home != "" and (game.squad.rescue.must_stay_in(one) or game.requests.is_told_inside(one)) and not _is_starving(one)


func _rest(longer: float) -> void:
	band.want(Band.Wants.REST, [home_path(), 0.0] if band.home else [])
	band._for = 0.0
	var span: Vector2 = WAYS[way].rests
	band._until = randf_range(span.x, span.y) * longer * lerpf(0.4, 1.3, caution())


func stop() -> void:
	if job.is_empty():
		return
	var first := band.leader() as Civilian
	if first:
		Deeds.of(job.deed).stop(self, first, job)
	job = {}


## It has been a week. Residents have a meal left in their own drawers, not more: that is why they go out at all.
func _has_eaten_at_home(one: Civilian) -> void:
	if _ate:
		return
	_ate = true
	if home_path() == "" or not str(one.data.id).begins_with(Civilians.ID):
		return
	if way in ["hoards", "heads_family"]:
		_has_a_stockpile()
		_knows_it_all()
		return
	if not game.is_loaded(home_path()):
		return
	var left := 1
	for drawer in game.place_called(home_path()).get_children():
		if not drawer is Stash or drawer is Corpse:
			continue
		drawer._fill()
		for i in drawer.items.size():
			if drawer.items[i] and drawer.items[i].id in Civilian.FOOD:
				left -= 1
				if left < 0:
					drawer.items[i] = null
		drawer.changed()
	_knows_it_all()


## They have lived there for years. Nobody goes through their own cupboards to see what is in them, and they notice when
## something is gone. What hangs or lies there to read they have read.
func _knows_it_all() -> void:
	knows_home = band.home
	for one: Civilian in own():
		for room: String in Building.storeys(band.home):
			one.mind.been[Building.place(room)] = now()
			escape.knows_notes(one, Building.place(room))
	count()


## They began to put things by long before anybody else did: it is really there, in their biggest drawer.
func _has_a_stockpile() -> void:
	var path := home_path()
	var things := []
	for i in enough:
		things.append(["noodles", "beans"][i % 2])
		if i % 2 == 1:
			things.append("water")
	var best: Stash = null
	for node in game.place_called(path).get_children():
		if node is Stash and not node is Corpse and not node.on_floor:
			node._fill()
			if best == null or node.items.count(null) > best.items.count(null):
				best = node
	if best == null:
		return
	stores[path] = str(best.name)
	for i in best.items.size():
		if best.items[i] == null and things:
			best.items[i] = Item.new(things.pop_front())
	best.changed()
	count()


## Those who live together share: whoever is short of something gets it from whoever has it on them, if they are right there.
func share_out() -> void:
	var all := own()
	if all.size() < 2:
		return
	for one: Civilian in all:
		for need: Array in [["food", "rations"], ["water", "water"]]:
			if one.kit[need[1]] > 0 or one.needs.levels[need[0]] > 0.6:
				continue
			for other: Civilian in all:
				if other == one or other.place != one.place or other.kit[need[1]] < (1 if other.needs.levels[need[0]] > 0.6 else 2):
					continue
				var what: String = other.a_meal() if need[0] == "food" else "water"
				other.loses(what)
				one.gets(what)
				break


func _is_starving(one: Civilian) -> bool:
	return one.needs.levels.food < 0.2 and one.kit.rations == 0 or one.needs.levels.water < 0.2 and one.kit.water == 0


## Nobody lives on in the same way when it does not feed them.
func _think_over(one: Civilian) -> void:
	if stays_put():
		return
	if meals() > 0 and not (way == "hoards" and bottles() == 0 and one.needs.levels.water < 0.25):
		hungry_since = -1.0
		return
	if hungry_since < 0.0:
		hungry_since = now()
	if now() - hungry_since < DESPERATE * lerpf(1.0, 0.5, desperation()) or WAYS[way].get("robs", false) or now() - since < DESPERATE:
		return
	hungry_since = now()
	if one.mind.nerve() > lerpf(0.6, 0.4, desperation()) and one.data.temper > lerpf(0.6, 0.4, desperation()) and way != "begs":
		turn_to_robbing()
	elif not way in ["wanders", "begs"]:
		one.say("There is nothing left here. I have to go.", "leaves", 1.0)
		take_down_at_once()
		live_so("wanders")
		band.home = ""


## Nobody likes what they do now, but they stay who they were: the faction ROBBERS is only for those who always lived like that.
func turn_to_robbing() -> void:
	for one: Civilian in own():
		if one != band.leader() and one.data.temper < 0.5:
			one.say("I won't do that. Not to people. I'm going.", "", 0.0)
			game.alife.company.leave(one)
	live_so("robs")
	for one: Folk in band.members:
		one.data.does = "robs"


## They count what they put by. When something is missing they know that somebody was there, and who if they saw it.
func _mind_store(one: Civilian) -> void:
	var path := home_path()
	if path == "" or one.place != path or shares_drawers() or not store():
		return
	var lies := stored(Civilian.FOOD + ["water"])
	if counted.has(path) and lies < counted[path]:
		if one.mind.senses.has("player") and game.shown_place() == path:
			one.look_at_survivor()
			one.say("Hey! That is all I have! Put it back!", "robbed", 0.0)
			game.alife.social.did(game.survivor, "stole", one)
		else:
			one.say("Somebody was here. Somebody was in here and took it.", "robbed", 0.0)
			one.mind.be_scared(path, 0.45)
			moves_at = minf(moves_at, now() + 2.0)
			wronged.stole = {place = path, at = now()}
			one.mind.tracks.be_wary()
	counted[path] = lies


## They know whether their door still held when they left.
func _mind_door(one: Civilian) -> void:
	var path := home_path()
	if path == "" or one.place != path or not game.building.doors.has(path):
		return
	var holds: bool = game.building.doors[path] > 0
	if whole.get(path, false) and not holds:
		wronged.broke_in = {place = path, at = now()}
		one.mind.tracks.be_wary()
	whole[path] = holds


## Whoever's fresh traces they find where it happened did it. After a while there are none any more, and they never know.
func _mind_culprit(one: Civilian) -> void:
	for what: String in wronged.keys():
		var it: Dictionary = wronged[what]
		var since: float = it.at - Stats.RECENT
		var tracks := one.mind.tracks
		var who := tracks.who_was_in(it.place, since)
		if who == "" and what == "broke_in" and band.home:
			who = tracks.who_was_in(Building.place(Building.ROOMS[band.home][1]), since, Building.ROOMS[band.home][2])
		if who:
			tracks.blame(who, what)
		if who or now() - it.at > Stats.RECENT:
			wronged.erase(what)


## After they took something out or put it in themselves.
func count() -> void:
	counted[store_path()] = stored(Civilian.FOOD + ["water"])


# --- going there and doing it ------------------------------------------------------------------------------------------------

func work(one: Civilian, delta: float) -> void:
	var first := band.leader()
	if job.is_empty():
		one.start(Soldier.Does.STANDS)
		return
	var deed := Deeds.of(job.deed)
	if one != first:
		if one.place == job.place and job.get("there", false) and deed.help(self, one, job, delta):
			return
		if one.place == first.place and absf(one.x - first.x) < Band.BESIDE * (1 + band.fit().find(one)):
			one.start(Soldier.Does.STANDS)
		elif is_shared(): # trained to stay together
			band.travel(one, first.place, first.x, Person.WALKS, delta)
		else:
			var to := with_leader(one)
			if one.place != to[0] or absf(one.x - to[1]) > 2.0:
				band.travel(one, to[0], to[1], Person.HURRIES if one.place == to[0] and absf(one.x - to[1]) > 200.0 else deed.speed, delta, one.data.careful > 0.6 or one.mind.knows_that("noise"))
			else:
				one.start(Soldier.Does.STANDS)
		return
	if deed.waits(self, one, job):
		if one.does != Soldier.Does.STANDS:
			one.start(Soldier.Does.STANDS)
		return
	if one.place != job.place:
		var room := Building.home_of(Building.short(job.place))
		if Building.ROOMS.has(room) and not room in band.keys() and game.is_locked(room):
			_to_the_door(one, room, deed, delta)
			return
	if one.place != job.place or not job.get("there", false):
		if not band.travel(one, job.place, job.x, Person.RUNS if job.get("runs", false) else job.get("pace", deed.speed), delta, not job.has("pace") and (one.data.careful > 0.6 or one.mind.knows_that("noise"))):
			return
		if one.place != job.place or game.dangers.costs(one, one.place, one.x, job.x) > 0.0:
			_give_up()
			return
		job.there = true
		one.start(Soldier.Does.STANDS)
	if AtPost.eats(one, job):
		return
	if deed.by_light and game.work_lights.goes_on(one, delta):
		return
	var is_through: bool = job.get("through", false)
	if not is_through:
		if deed.wants_light(job) and one.does == Soldier.Does.WORKS and game.work_lights.lights(one, delta):
			return
		is_through = deed.work(self, one, job, delta)
		if is_through and job:
			job.through = true
	if is_through and not (deed.by_light and game.work_lights.packs_up(one, delta)):
		_is_tired = deed.tires
		stop()
		choose()


## Where somebody goes who goes along: beside whoever leads as long as they see or hear them, else where all of them agreed to go.
func with_leader(one: Civilian) -> Array:
	var first := band.leader()
	var behind := Band.BESIDE * maxi(1, band.fit().find(one))
	if one is Officer: # over the radio
		return [first.place, first.x]
	var known := one.mind.senses.last_known(first.id_of())
	if one.mind.senses.has(first.id_of()) or one.place == first.place and absf(one.x - first.x) < 200.0:
		return [first.place, clampf(first.x + behind * (signf(one.x - first.x) if one.x != first.x else 1.0), 40.0, game.building.width(first.place) - 40.0)]
	if known and known.place == one.place and absf(known.x - one.x) > 30.0 and one.place != job.place:
		return [known.place, known.x]
	return [job.place, clampf(job.x - behind, 40.0, game.building.width(job.place) - 40.0)]


func _to_the_door(one: Civilian, room: String, deed: Deed, delta: float) -> void:
	var hall := Building.place(Building.ROOMS[room][1])
	var at: float = Building.ROOMS[room][2]
	if one.place != hall or absf(one.x - at) > 6.0:
		if band.travel(one, hall, at, deed.speed, delta) and one.place != hall:
			_give_up()
		return
	_there += delta
	if _there < LOOKS_AT_DOOR: # the handle first
		one.start(Soldier.Does.LISTENS)
		return
	if deed.gets_in and not job.get("kicks", false) and may_pick(room):
		_picks_lock(one, room, delta)
		return
	if deed.at_locked(self, one, room) == Deed.Entry.LEAVES or not may_kick(room) and not job.get("kicks", false) or not job.get("kicks", false) and deed is DeedsOfFood.Search and band.hears_somebody_behind(room):
		_give_up()
		return
	job.kicks = true
	one.pose = "kick"
	if one.does != Soldier.Does.WORKS:
		one.say(one.kick_words(), "kicks", 0.2)
		one.start(Soldier.Does.WORKS)
	band._for = 0.0
	if band.kick(one, room, delta):
		kicked_at = now()
		one.pose = ""


## Quietly, with both hands and an ear at the door.
func _picks_lock(one: Civilian, room: String, delta: float) -> void:
	if not job.get("picks", false):
		job.picks = true
		_picks = 0.0
		one.say((FORCING if _forces(room) else picking_words()).pick_random(), "picks", 0.3)
	one.pose = "pries" if _forces(room) else "tap"
	if one.does != Soldier.Does.WORKS:
		one.start(Soldier.Does.WORKS)
	band._for = 0.0
	_picks += delta
	if fmod(_picks, 2.0) < delta:
		be_loud(one, Toolbox.FORCES_LOUD if _forces(room) else PICKS_LOUD, "locked" if _forces(room) else "pin_sets")
	if _picks >= (Toolbox.FORCES_FOR if _forces(room) else picks_for()):
		pick_open(room)
		one.pose = ""
		one.start(Soldier.Does.STANDS)


const FORCING := ["Give me the toolbox. This one gives.", "No key. Then the hard way.", "One moment. I have tools for that."]


func picks_for() -> float:
	return Duty.UNLOCKS_FOR if has_key(Building.short(job.get("place", ""))) else PICKS_FOR


func picking_words() -> Array:
	if has_key(Building.short(job.get("place", ""))):
		return ["I still have the key for this.", "One of these fits. This one."]
	return ["Come on. Click for me.", "Slowly. Four pins. Slowly.", "Nobody home. I hope."]


func _give_up() -> void:
	_is_tired = true
	band._looked[job.place] = now()
	stop()
	choose()


## I kick at their boards.
func is_kicked_at() -> void:
	var one := band.leader()
	if one == null or not one.is_awake():
		return
	one.mind.opinions.remember("kicked", "player")
	one.say(["Go away! There is nothing in here!", "Stop that! It hears you! It hears you!", "I have a knife! I swear I have a knife!"].pick_random(), "kicked at", 0.0)
	be_loud(one, 0.7)


## Boards stand between them and the hall: down first. True as long as that takes. The monster does not wait for it.
func has_to_unboard(one: Folk, to: String, delta: float) -> bool:
	if one.place != home_path() or to == home_path() or Building.home_of(Building.short(to)) == band.home or not is_boarded():
		return false
	var door: float = Building.ROOMS[band.home][3]
	if absf(one.x - door) > 14.0:
		one.go(door, Person.HURRIES if band.wants == Band.Wants.FLEE else Person.WALKS, delta)
		return true
	if one is Civilian:
		one.pose = "beat"
	one.start(Soldier.Does.WORKS)
	_unboards += delta
	if fmod(_unboards, 0.8) < delta and one is Civilian:
		be_loud(one, 0.6, "hammer")
	if _unboards < UNBOARDS:
		return true
	_unboards = 0.0
	take_down_at_once()
	return false


func take_down_at_once() -> void:
	var up := boards(band.home)
	if up and up.is_up():
		up._fall(0 if up.makeshift else Barricade.NEEDS)


# --- somebody calls for help -----------------------------------------------------------------------------------------------

## What they make of a voice that begs for help: "falls" for it and goes there, "wary" goes to look but keeps away, or "stays".
static func judges(one: Folk, place: String) -> String:
	var doubts: float = 0.22 + 0.3 * one.data.careful + (0.55 if one.mind.knows_that("faces") else 0.0) + (0.2 if one.mind.knows_that("turns") else 0.0) + 0.3 * one.mind.fears(place) - 0.2 * one.data.curious
	if randf() >= doubts:
		return "falls"
	return "wary" if randf() < 0.3 + 0.5 * one.data.curious else "stays"


# --- hours at once -----------------------------------------------------------------------------------------------------------

## A part of an hour, unseen. The same deeds, without the way there.
func skip(hours: float, hour: float) -> void:
	var first := band.leader() as Civilian
	if first == null:
		return
	if game.alife.partners.has(first):
		game.alife.partners.skip(first, hours)
		return
	stop()
	var asleep := Person.is_in(first.schedule[0], hour)
	if game.squad.rescue.has(first):
		_waits_with_soldiers(first, hours)
		return
	if game.alife.holding.has(first):
		first.pass_time(hours)
		first.have_meals()
		return
	if first.mind.madness:
		game.alife.madness.skip(self, first, hours)
		return
	_has_eaten_at_home(first)
	_think_over(first)
	escape.think(first)
	if band.home == "":
		band._look_for_home()
	var to := home_path() if band.home else first.place
	var at := INF
	var did_what := ""
	var leaves := _has_to_leave(first)
	if first.is_fit() and (leaves or not asleep and randf() < 0.8):
		var next := Deeds.best(self, first, LEAVING if leaves else _deeds())
		if next and not leaves and _is_told_to_stay_in(first) and not is_in_home(next.place):
			next = {}
		if next and (not is_boarded() or not Deeds.of(next.deed).goes_out or next.worth >= 1.0 or not (is_afraid() or escape.boards_in())):
			if not is_in_home(next.place) and is_boarded():
				take_down_at_once()
			var room := Building.home_of(Building.short(next.place))
			if Building.ROOMS.has(room) and room != band.home and game.is_locked(room):
				if Deeds.of(next.deed).gets_in and may_pick(room):
					pick_open(room)
				else:
					band.break_in(room)
					kicked_at = now()
			job = next
			Deeds.of(next.deed).at_once(self, first, next)
			to = next.place
			at = next.x
			did_what = next.deed
			job = {}
	share_out()
	for one: Civilian in own():
		if one.dying: # they stay where they are
			one.pass_time(hours)
			continue
		if not one.is_shown():
			var spot := [to, clampf(at + Band.BESIDE * band.members.find(one), 60.0, game.building.width(to) - 60.0) if at < INF else one.x]
			if at == INF and band.home and to == home_path():
				spot = band.rests_at(one)
			game.place_called(spot[0])
			one.enter(spot[0], spot[1])
		if one.does == Soldier.Does.DOWN:
			one.needs.levels.health = maxf(one.needs.levels.health, 0.35)
		one.does = Soldier.Does.SLEEPS if asleep else Soldier.Does.STANDS
		one.mind.been[to] = now()
		if one == first:
			escape.reads_unseen(one, to)
		one.pass_time(hours)
		one.have_meals()
		game.records.lived(one, hours, "" if asleep else did_what, asleep)
	band.want(Band.Wants.REST)


## The soldiers look after them.
func _waits_with_soldiers(one: Civilian, hours: float) -> void:
	one.pass_time(hours)
	one.have_meals()
	if not one.is_shown():
		game.squad.rescue.settle(one)


## How much harder it is for anything to find them.
func hidden() -> float:
	if band.leader() and game.squad.rescue.has(band.leader()):
		return 0.1
	return 0.35 if is_shut_in() else 1.0


# --- keeping it ---------------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {way = way, enough = enough, goal_meals = goal_meals, knows_home = knows_home, stores = stores.duplicate(), counted = counted.duplicate(), whole = whole.duplicate(), wronged = wronged.duplicate(true), also = also.duplicate(), since = since, moves_at = moves_at, kicked_at = maxf(kicked_at, -999.0), hungry_since = hungry_since,
		ate = _ate, done_at = done_at.duplicate(), been_through = been_through.duplicate(), needs_plug = needs_plug, needs_scrap = needs_scrap, engine = engine, next_home = next_home, old_home = old_home, must_go = must_go, escape = escape.to_save(), to_bring = to_bring.duplicate(true), packs = packs}


func from_save(kept: Dictionary) -> void:
	way = kept.get("way", way) if WAYS.has(kept.get("way", way)) else way
	for what: String in ["enough", "goal_meals", "knows_home", "stores", "counted", "whole", "wronged", "also", "since", "moves_at", "kicked_at", "hungry_since", "done_at", "been_through", "needs_plug", "needs_scrap", "engine", "next_home", "old_home", "must_go", "to_bring", "packs"]:
		if kept.has(what):
			set(what, kept[what].duplicate() if kept[what] is Dictionary or kept[what] is Array else kept[what])
	escape.from_save(kept.get("escape", {}))
	_ate = kept.get("ate", true)
	job = {}


func words() -> String:
	return "%s, %d of %d meals, %d bottles%s%s" % [way, meals(), enough, bottles(), ", boarded up" if is_boarded() else "", ", " + Deeds.of(job.deed).words + " in " + Building.short(job.place) if job else ""]
