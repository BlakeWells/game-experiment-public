class_name Extras
extends RefCounted
## What is put into places at run time, before a saved game fills them in: keycards, medicine, masks, boards for doors
## that have none, and alarms. What is added belongs to the place, so it is kept like everything else in there.

## The few keycards that can be found: the place, and the drawer or heap in it. Two more are in the scenes themselves,
## and apartment 2602 takes the black card. Every other metal door has its card somewhere on its floor, because no pick and
## no kick helps there. All other doors have to be broken, picked or gone around.
const CARDS := {
	"apt_2504": ["hallway", "Dropped"], "apt_2404": ["apt_2408", "Dropped"], "apt_2508": ["hall_25_south", "Suitcase"], "apt_2606": ["apt_2603", "Stash4"],
	"apt_2601": ["machine_26", "Stash1"], "apt_2201": ["maintenance_22", "Stash3"], "apt_2202": ["laundry_22", "Stash4"], "apt_2203": ["storage_22_east", "Stash1"], "apt_2204": ["storage_22_north", "Stash3"],
	"apt_2304": ["maintenance_23", "Stash2"], "apt_2107": ["machine_21", "Stash1"], "apt_2005": ["mailroom_20", "Stash4"],
}
## Two people died before the game begins. The Mimic took them along, only what they carried still lies there in the blood. Games that
## were saved before that keep their bodies, and checks that need them ask for them.
static var old_game := false
static var for_checks := false
const TAKEN := {
	"hallway": "Dragged off. My neighbour from 2504, those are their things. They almost made it to their door.",
	"apt_2408": "Somebody lived here. Something came and took them. Only what they carried is left.",
}
## Who lived in 2508 did not make it back to their own door. Only the suitcase still stands there, beside the blood where she was
## dragged away: where, the middle of it, and what is in it. And why the card of 2606 lies next door.
const ELLEN := ["hall_25_south", 742.0, ["water", "painkillers"]]
const ELLENS_WORDS := "Arthur,
I went for your pills.
The door is steel now, so it
stays shut without the card.
The card is in my suitcase.
Don't open. Not even if
it sounds like me.
Ellen"
const FROM_2606 := "She pushed her card under our
door and said: I won't go home
to that window again. Whoever
needs the place can have it.
We put it with the bottles.
Nobody looks for a key there."



## How high the ceiling of a hall is.
const CEILING := 86.0
## Where the top of the workbench is.
const BENCH_AT := Vector2(42, 74)
const CAMP := [["CampBags1", "res://art/sandbags_low.png", 850.0], ["CampBags2", "res://art/sandbags_short.png", 1124.0]]
const CAMP_FLOOR := 303.0

## Masks, filters, thermometers and crowbars, one after another in the same way. No flares: see Loot.flare.
## The part for the radio of the police has only this one place, see PoliceRadio.
const MASKS := [["apt_2401", "Stash1", "bandana"], ["apt_2403", "Stash3", "sewn_mask"], ["apt_2404", "Stash4", "n95"], ["apt_2508", "Stash3", "n95"], ["apt_2507", "Stash2", "gas_mask"], ["apt_2507", "Stash2", "filter"], ["machine_room", "Stash1", "filter"], ["roof", "Stash2", "filter"], ["apt_2504", "Stash3", "thermometer"], ["machine_room", "Stash1", "thermometer"], ["apt_2404", "Stash2", "thermometer"],
	["apt_2504", "Stash5", "crowbar"], ["machine_room", "Stash2", "crowbar"],
	["machine_room", "Stash2", "spark_plug"], ["apt_2601", "Stash2", "spark_plug"], ["maintenance_23", "Stash3", "spark_plug"], ["maintenance_23", "Stash3", "rf_module"],
	["storage_24", "Stash3", "repair_kit"], ["machine_room", "Stash2", "repair_kit"], ["flat_hacker", "Stash5", "spotlight"], ["flat_hacker", "Stash5", "spotlight"],
	["apt_2502", "Stash2", "tripod_camera"], ["apt_2502", "Stash2", "motion_sensor"], ["storage_24", "Stash1", "motion_sensor"]]
## Cleaning things, gloves and quiet shoes.
const TIDY := [
	["office_apartment", "KitchenCabinets", "hand_broom"], ["storage_24", "Stash3", "broom"], ["storage_24", "Stash4", "cleaner"], ["machine_room", "Stash1", "tool_belt"], ["apt_2506", "Stash1", "broom"],
	["storage_24", "Stash4", "work_gloves"], ["apt_2506", "Stash2", "work_gloves"], ["apt_2404", "Stash4", "latex_gloves"], ["apt_2502", "Stash1", "cleaner"], ["apt_2501_closet", "InCloset1", "felt_shoes"],
	["office_apartment", "KitchenCabinets", "glow_green"], ["office_apartment", "KitchenCabinets", "penlight"], ["machine_room", "Stash1", "heavy_torch"], ["storage_24", "Stash3", "glow_orange"], ["apt_2506", "Stash1", "hand_torch"],
	["office_apartment", "KitchenCabinets", "puck_light"], ["storage_24", "Stash3", "lantern"], ["storage_24", "Stash4", "warning_lamp"], ["machine_room", "Stash2", "work_light"], ["apt_2506", "Stash2", "can_wire"], ["flat_gamer", "Stash2", "led_strip_blue"],
]
## What a bathroom cabinet can have, and how many have anything at all. Never more than one thing.
const BATHROOM := ["sleeping_pills", "beta_blockers", "painkillers", "painkillers", "bandage", "disinfectant"]
const BATHROOMS_WITH := 0.5
## Somebody kept a real medicine cabinet.
const MEDICINE := ["bandage", "disinfectant"]


## Call for every place that was just made, before SaveGame.restore_place.
static func add_to(level: Level, path: String) -> void:
	var here := Building.short(path)
	SmallLife.add_to(level, path)
	Trash.add_bin(level, here)
	if GameMap.has_extras():
		_furnish(level, path, here)
	else:
		Loot.lay(level, here)
		if Flats.file_of(here) == Flats.HOME:
			_fill_jacket(level, here == Flats.HOME)
	for riser: Array in Building.RISERS:
		if riser[0] == here and not Building.is_duct(here) and not level.has_node("CeilingHatch"):
			add_hatch(level, riser[1])
	level.haze = maxf(level.haze, ToxicAir.HAZE * ToxicAir.at(path))
	if Building.is_apartment(here):
		_make_boards(level, level.get_node_or_null("ToHallway") as RoomDoor)
	for node in level.get_children() if path.contains("hall") else []: # and from the hall, to shut something in
		if node is RoomDoor and not node is Vent and Building.is_apartment(Building.short(node.leads_to)) and Building.ROOMS[Building.short(node.leads_to)][1] == here:
			_make_boards(level, node, true)
	if Alarms.has_one(here):
		var panel := AlarmPanel.new()
		panel.name = "AlarmPanel"
		panel.room = here
		panel.position = Vector2(Building.ROOMS[here][3] - 52.0, 214.0)
		level.add_child(panel)
		panel.owner = level
	if here == Flats.HOME: # last, because the cabinets in bathrooms are filled anew
		for one: Array in Careers.stores():
			hide(level, one[0], one[1])


## What the story of this building puts where. A map of its own has none of it.
static func _furnish(level: Level, path: String, here: String) -> void:
	if here == "hall_25_south": # before the cards, for one is in it
		_leave_suitcase(level)
	if TAKEN.has(here):
		_take_body(level, TAKEN[here])
	for room: String in CARDS:
		if CARDS[room][0] == here:
			hide(level, card_in(room), "keycard:" + room)
			var lived := Residents.of(Building.ROOMS[room][0])
			if CARDS[room][1] == "Dropped" and lived and Residents.has_id(lived[0]):
				hide(level, card_in(room), "other_id:" + lived[0].name)
	for one: Array in MASKS + TIDY:
		if one[0] == Flats.file_of(here):
			hide(level, one[1], one[2])
	if Flats.file_of(here) == "office_apartment": # a tidy person: nothing on the floor that crunches or rolls
		for node in level.get_children():
			if node is Litter:
				level.remove_child(node)
				node.free()
	_under_sinks(level)
	RoomRadios.add_to(level, here)
	GasCloud.add_to(level, here)
	Loot.lay(level, here)
	FlareClue.add_to(level, here)
	Pistol.lay(level, path)
	for node in level.get_children():
		var stash := node as Stash
		if stash == null or stash.on_floor or not "cabinet" in stash.what:
			continue
		if "medicine" in stash.what:
			var special := Array(stash.holds).filter(func(id: String) -> bool: return not id in MEDICINE)
			stash.holds = PackedStringArray(special + [BATHROOM.slice(0, 4).pick_random()])
		elif Camp.is_bathroom(level, stash.position.x):
			stash.holds = PackedStringArray([BATHROOM.pick_random()] if randf() < BATHROOMS_WITH else [])
	for one: Array in Loot.needed() + Loot.flare() + Loot.sidearm(): # none of that may go with what was in a bathroom before
		if one[0] == here and not level.get_children().any(func(node: Node) -> bool: return node is Stash and one[2] in node.holds):
			hide(level, one[1], one[2])
	if Flats.file_of(here) == "office_apartment":
		_fill_jacket(level, here == Flats.HOME)
	var intercom := RoomCalls.intercom_in(level)
	if intercom and Building.ROOMS.has(here):
		intercom.broken = RoomCalls.is_broken_in(here)
	if Flats.file_of(here) == "apt_2504":
		_lay_scrap(level)
	if here == "hall_25_south":
		_pin(level, "Letter", ELLEN[1] - 62.0, "Left beside a suitcase", ELLENS_WORDS)
	if here == "apt_2603" and level.has_node("Stash4"):
		_pin(level, "Card", (level.get_node("Stash4") as Node2D).position.x, "Beside the bar", FROM_2606, 214.0)
	ThinWalls.add_to(level, here)
	if here == "hall_26_north":
		_build_camp(level)
	if Checkpoint.floor_at(Building.place(here)):
		Checkpoint.add_to(level, Checkpoint.floor_at(Building.place(here)))
	if here == Police.post():
		RadioDesk.add_to(level)
	if here == "roof":
		RoofCamp.build(level)
	if here in MapLinks.LADDER:
		_hang_ladder(level, here == MapLinks.LADDER[1])


static func has_bodies() -> bool:
	return old_game or for_checks


static func card_in(room: String) -> String:
	return "Corpse" if has_bodies() and CARDS[room][1] == "Dropped" else CARDS[room][1]


## What somebody carried stays where they lay.
static func _take_body(level: Level, words: String) -> void:
	var body := level.get_node_or_null("Corpse") as Corpse
	if has_bodies() or body == null:
		return
	var at := body.position.x
	var things := Stash.heap_at(level, at, 0.0)
	things.name = "Dropped"
	things.holds = body.holds
	things.owner = level
	for called: String in ["Body", "Corpse"]:
		var node := level.get_node_or_null(called)
		if node:
			level.remove_child(node)
			node.free()
	var look := LookAt.new()
	look.name = "TakenAway"
	look.lines = PackedStringArray([words])
	look.position = Vector2(at - 78.0, 300.0)
	look.grab = Vector2(36, 16)
	look.label_at = Vector2(0, -40)
	look.reach = 30.0
	level.add_child(look)
	look.owner = level


static func add_hatch(level: Level, x: float) -> void:
	var hatch := CeilingHatch.new()
	hatch.name = "CeilingHatch"
	hatch.position = Vector2(x, CEILING)
	level.add_child(hatch)
	hatch.owner = level


static func _leave_suitcase(level: Level) -> void:
	var picture := Sprite2D.new()
	picture.name = "SuitcasePicture"
	picture.texture = load("res://art/suitcase.png")
	picture.centered = false
	picture.position = Vector2(ELLEN[1] - 16.0, 304.0 - picture.texture.get_height())
	picture.visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
	var suitcase := Stash.new()
	suitcase.name = "Suitcase"
	suitcase.what = "suitcase"
	suitcase.holds = PackedStringArray(ELLEN[2])
	suitcase.position = Vector2(ELLEN[1], 270.0)
	suitcase.grab = Vector2(17, 38)
	suitcase.label_at = Vector2(0, -50)
	for node: Node in [picture, suitcase]:
		level.add_child(node)
		node.owner = level


## A piece of paper.
static func _pin(level: Level, called: String, x: float, title: String, words: String, y := 0.0) -> void:
	var note := Note.new()
	note.name = called
	note.kind = Note.Kind.LETTER
	note.title = title
	note.text = words
	note.pinned = y > 0.0
	note.position = Vector2(x, y if y > 0.0 else 312.0)
	level.add_child(note)
	note.owner = level


## On the workbench next door: what the intercom at home needs.
static func _lay_scrap(level: Level) -> void:
	var bench := level.get_node_or_null("Workbench1") as Sprite2D
	if bench == null:
		return
	var scrap := Sprite2D.new()
	scrap.name = "BenchScrap"
	scrap.texture = Item.new("electric_scrap").floor_picture()
	scrap.centered = false
	scrap.position = bench.position + Vector2(BENCH_AT.x, BENCH_AT.y - scrap.texture.get_height())
	scrap.visibility_layer = bench.visibility_layer
	scrap.set_meta("loose", Item.new("electric_scrap"))
	level.add_child(scrap)
	level.move_child(scrap, bench.get_index() + 1)


## The sandbags of the soldiers. Like their lamps they are only there while the soldiers are: see ArmyRope.
static func _build_camp(level: Level) -> void:
	var rope := level.get_node_or_null("WindowRope") as ArmyRope
	if rope == null:
		return
	for wall: Array in CAMP:
		var bags := Sprite2D.new()
		bags.name = wall[0]
		bags.texture = load(wall[1])
		bags.centered = false
		bags.position = Vector2(wall[2], CAMP_FLOOR - bags.texture.get_height())
		bags.visibility_layer = PixelRenderer.ART
		bags.visible = false
		level.add_child(bags)
		level.move_child(bags, rope.get_index())
		rope.lamps.append(NodePath("../" + wall[0]))


## The fire escape ended at floor 26: this is how one gets over the edge of the construction site.
static func _hang_ladder(level: Level, above: bool) -> void:
	var ways := Building.STAIRS.filter(func(flight: Array) -> bool: return flight[0] == MapLinks.LADDER[0] and flight[2] == MapLinks.LADDER[1])
	if ways.is_empty():
		return
	var way: Array = ways[0]
	var ladder := RoofLadder.new()
	ladder.name = "RoofLadder"
	ladder.above = above
	ladder.leads_to = Building.place(MapLinks.LADDER[0 if above else 1])
	ladder.arrive_at = "FromLadder"
	ladder.position = Vector2(way[3] if above else way[1], 262.0 if above else 292.0)
	ladder.mark_at = Vector2(0, -8) if above else Vector2(0, -70)
	ladder.label_at = Vector2(0, -50) if above else Vector2(0, -150)
	level.add_child(ladder)
	var before := level.get_node_or_null("ClimbIn" if not above else "RoofRope")
	if before:
		level.move_child(ladder, before.get_index())
	var foot := Marker2D.new()
	foot.name = "FromLadder"
	foot.position = Vector2(ladder.position.x, 316)
	level.add_child(foot)


static func _fill_jacket(level: Level, mine: bool) -> void:
	var hook := level.get_node_or_null("LookJacket") as Hook
	if hook == null:
		return
	var pockets := Stash.new()
	pockets.name = "JacketPockets"
	pockets.what = "jacket pockets"
	pockets.holds = PackedStringArray(["id_card", "passcode"] if mine and Careers.has_papers_at_home() else ["passcode"])
	pockets.position = hook.position
	pockets.grab = Vector2.ZERO # the jacket itself is what one points at
	pockets.reach = 0.0
	level.add_child(pockets)
	pockets.owner = level
	hook.stash = NodePath("../JacketPockets")


## Every way out of an apartment can be blocked from inside.
static func _make_boards(level: Level, door: RoomDoor, outside := false) -> void:
	if door == null or door.barricade():
		return
	var boards := Barricade.new()
	boards.name = "Barricade"
	boards.outside = outside
	boards.position = Vector2(0, 17)
	door.add_child(boards)
	boards.owner = level


## Every bathroom is worth a look: where no cabinet stands there is one below the sink.
static func _under_sinks(level: Level) -> void:
	for node in level.get_children():
		var tap := node as Faucet
		if tap == null or not Camp.is_bathroom(level, tap.position.x):
			continue
		var span := Camp._chamber(level, tap.position.x)
		if level.get_children().any(func(other: Node) -> bool: return other is Stash and "cabinet" in other.what and other.position.x > span.x and other.position.x < span.y):
			continue
		var stash := Stash.new()
		stash.name = "UnderSink"
		stash.what = "cabinet under the sink"
		stash.position = Vector2(tap.position.x, 278.0)
		stash.grab = Vector2(26, 16)
		stash.reach = 20.0
		stash.label_at = Vector2(0, -22)
		level.add_child(stash)
		stash.owner = level


static func hide(level: Level, where: String, id: String) -> void:
	var stash := level.get_node_or_null(where) as Stash
	if stash and stash.holds.size() < Stash.SPOTS:
		stash.holds = stash.holds + PackedStringArray([id])
	elif stash or level.has_node(where): # a full one: the next that has room
		for node in level.get_children():
			if node is Stash and not node is Corpse and node.holds.size() < Stash.SPOTS:
				node.holds = node.holds + PackedStringArray([id])
				return


## A game that was saved before there were cards: they are added to the places that were entered already.
static func add_late(game: Game) -> void:
	for room: String in CARDS:
		var path := Building.place(CARDS[room][0])
		if not game.kept_places.has(path):
			continue
		var stash := game.place_called(path).get_node_or_null(card_in(room)) as Stash
		if stash and null in stash.items:
			stash.items[stash.items.find(null)] = Item.new("keycard:" + room)
	if not game.inventory.take([Item.new("keycard:office_apartment")], 0):
		Stash.drop(game.place_called(Game.APARTMENT), Item.new("keycard:office_apartment"), 1560.0)
