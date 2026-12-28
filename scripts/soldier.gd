class_name Soldier
extends Person
## One of the soldiers who come with the helicopter. A person like the survivor: with the same needs, a day with
## guard duty, meals, a book and sleep, and everything he uses up. He goes on doing all that where nobody sees it.
## What both of them are up to together is decided in squad.gd.

enum Does {ABOARD, STANDS, WALKS, GUARDS, EATS, DRINKS, READS, SLEEPS, KNOCKS, LISTENS, AIMS, SHOOTS, RELOADS, THROWS, HELD, BOARDS, CLIMBS, LANDS, DEAD, DOWN, TESTS, WORKS, CARRIES, FALLS, FLINCHES, DRAWS}
## How he sees in the dark. See `_choose_light`.
enum Sees {EYES, NIGHT_VISION, GUN_LIGHT}

const MUZZLE := Vector2(46, -92)

## What he carries when he comes from the helicopter.
## What a medic has on him besides.
const MEDIC_CARRIES := {bandages = 2, disinfectant = 1}
const FULL := {rounds = 30, magazines = 6, flashbangs = 2, rations = 3, water = 3, battery = 1.0}
const BURST := 3
## Seconds between two bursts, for a new magazine, and hours that the goggles last.
const BURST_EVERY := 0.95
const RELOADS_FOR := 2.2
const GOGGLES_LAST := 5.0
## How bright they glow on what is around them, how far, and how much of a halo they have.
const GOGGLES_GLOW := Vector3(0.95, 5.0, 0.55)
const BATTERY_LOW := 0.15
## What an hour with a book is worth.
const BOOK := 0.14
## And what a pack of cigarettes as a present is worth.
const SMOKES := 0.15
## What stays with them of what Supplies counts, however well they think of somebody.
const KEEPS_BACK := {rations = 2, water = 2, magazines = 2, flashbangs = 1, bandages = 2, disinfectant = 1, blood_bags = 2}
## Seconds that a meal, a drink and one sitting with the book take.
const MEAL := 12.6
const SIP := 3.0
const CHAPTER := 70.0

## His sheet, art/soldier_<look>.png, and the same with the goggles down, <look>_night: size of a picture, columns and
## rows, and each clip as [first picture, how many, pictures a second].
const SHEET := Vector2i(12, 10)
const PICTURE := Vector2(128, 140)
const CLIPS := {
	"idle": [0, 2, 0.8], "walk": [2, 10, 0.0], "run": [12, 8, 0.0], "raise": [20, 6, 18.0], "aim": [26, 2, 0.9], "shoot": [28, 3, 12.0],
	"reload": [31, 16, 7.3], "throw": [47, 7, 10.0], "knock": [54, 8, 6.0], "listen": [62, 3, 1.5], "eat": [65, 12, 4.0], "read": [77, 12, 1.6],
	"sit": [89, 2, 0.8], "sleep": [91, 2, 0.5], "held": [93, 5, 5.0], "drink": [98, 10, 4.0], "board": [108, 1, 1.0], "test": [109, 8, 1.2], "draw": [54, 1, 1.0],
	"kneel": [117, 5, 16.0], "kneel_aim": [122, 2, 0.9], "kneel_shoot": [124, 3, 12.0], "kneel_reload": [127, 11, 5.0], "hit": [138, 7, 15.0], "die": [146, 10, 15.0],
	"drag": [175, 16, 0.0], "dragged": [159, 1, 1.0], "work": [191, 8, 5.0], "wounded": [199, 8, 3.0], "rope": [207, 1, 1.0],
	"radio_up": [216, 6, 12.0], "radio": [222, 8, 4.0], "ear_up": [230, 2, 9.0], "ear": [232, 8, 2.5], "radio_walk": [242, 10, 0.0], "ear_walk": [252, 10, 0.0],
	"radio_seat_up": [262, 5, 10.0], "radio_seat": [267, 8, 4.0], "ear_seat_up": [275, 3, 9.0], "ear_seat": [278, 8, 2.5],
	"down": [288, 2, 0.0], "crawl": [291, 11, 0.0],
}
## Pictures in which he looks to the left: he works on what is in front of him, and pulls somebody along backwards.
const LOOKS_BACK := ["work", "drag", "dragged"]
## How far one round of pulling gets him.
const DRAG_STEP := 34.0
## The same on all fours.
const CRAWL_STEP := 52.0
## Where the barrel ends, from the middle of the picture.
const BARREL := Vector2(45, -36)
const KNEELING_BARREL := Vector2(46, -10)
## Where the hand is that takes the blood, and seconds until the tube is full.
const NEEDLE_HAND := Vector2(41, -6)
const TUBE_FILLS := 6.0
## Seconds that he staggers when something hits him, and until he lies there.
const FLINCHES_FOR := 0.5
const FALLS_FOR := 0.95
## How well they read tracks: see Stats.
const INTELLIGENCE := 3
## A page is turned, then read for so many times as long.
const READS_ON := 5
## Seconds over the edge, and in through the window.
const GETS_OUT := 1.6
const GETS_IN := 1.3
## How far above the floor the window is.
## How loud each of them talks, see Voice.
const VOICES := {"james": 0.4, "conner": 0.7, "pilot": 0.5}
const SILL := 44.0
## How far towards the viewer somebody lies who is pulled along, so that his arm still reaches the hand that pulls.
const PULLED_NEARER := 13.0
## The part of his picture with his face.
const FACE_AT := Rect2(46, 2, 40, 40)

## What differs from one to the other: see Pilot.
## Game hours between two looks at how bright it is around them.
const LOOKS_AT_LIGHT := 0.01
var _looked_at_light := -INF
var clips: Dictionary = CLIPS
var full: Dictionary = FULL
var burst := BURST
var burst_every := BURST_EVERY
var reloads_for := RELOADS_FOR
var goggles_last := GOGGLES_LAST
var barrel := BARREL
var sip := SIP
var face_at := FACE_AT
var does := Does.ABOARD
var sees := Sees.EYES
var gun_light_on := false
## In front of the other one in a fight: then he shoots from one knee.
var kneels := false
## Out cold for so many seconds: then he gets up by himself.
var comes_to := 0.0
var _since_shot := INF
## Whom he drags along the floor behind him, step by step.
var carries: Soldier
## Somebody dead in a bag, whom they pull along. See Undertaking.
var tows: Carrion.Remains
## Dragged by the other one.
var is_carried := false
var _nearer := 0.0
## Blood on him, see Blood.
var stains: Array[Vector3] = []
## The radio, see SquadRadio: "radio" while he talks into it, "ear" while he listens, for how many more seconds, how many
## pictures his arm has come up, and which of the two it is up for.
var _on_air := ""
var _air_left := 0.0
var _air_up := 0.0
var _air_shown := ""
var _listens_on := 0.0
## What he does after the last picture of falling.
var _then := Callable()
var _clip := "idle"
var _lifts := true
var _blaze := 0.0
var _squad: Squad
var _body := Sprite2D.new()
var _light := PixelLight.new()
## The green light of his goggles, art/soldier_<look>_goggles.png, laid over the pictures in which they are down.
var _goggles := Sprite2D.new()
## The lamp on his helmet, and where the two beams end further down the hall.
var _lamp := PixelLight.new()
var _beam := PixelLight.new()

func setup(game: Game, squad: Squad, name_of: String, id: String) -> void:
	_game = game
	_squad = squad
	called = name_of
	faction = "military"
	look = id
	_get_ready()
	kit = full.duplicate()
	WorkLights.issue(self)
	needs.levels = {"health": 1.0, "blood": 1.0, "food": 0.8, "water": 0.8, "rest": 0.8, "sanity": 0.9}
	reach = REACH
	grab = Vector2(20, 62)
	grab_at = Vector2(0, 28) # from the head to the feet
	label_at = Vector2(0, -146)
	mark_at = Vector2(0, -92)
	_body.visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
	add_child(_body)
	_body.add_to_group("alive") # only seen where the survivor can see
	_body.draw.connect(_draw_fire)
	_goggles.visibility_layer = PixelRenderer.ART | PixelRenderer.SCREEN
	_goggles.self_modulate.a = PixelRenderer.SOLID
	_goggles.visible = false
	_body.add_child(_goggles)
	_light.kind = PixelLight.Kind.GLOW
	_light.reach = 62.0
	_light.energy = 0.0
	_light.needs_power = false
	_light.can_falter = false
	add_child(_light)
	for one: PixelLight in [_lamp, _beam]:
		one.kind = PixelLight.Kind.GLOW
		one.energy = 0.0
		one.needs_power = false
		one.can_falter = false
		one.color = Color(1.0, 0.95, 0.85)
		add_child(one)
	_lamp.reach = 9.0
	_lamp.halo = 0.4
	_beam.reach = 95.0
	_beam.halo = 0.3
	visible = false


## Whose pictures and values he has: the privates are dressed like Wells and fight like him.
static func wears(id: String) -> String:
	return "conner" if id.begins_with("private_") else id


## By look: the picture of the glow, and what goggles_at found.
static var _glows := {}


static func frames(id: String) -> Texture2D:
	return load("res://art/soldier_%s.png" % id)


func is_out() -> bool:
	return not does in [Does.ABOARD, Does.DEAD]


## What the map says about him, see Cast.
func _get_ready() -> void:
	full = full.duplicate()
	for what: String in ["rounds", "magazines", "rations", "water"] + ([] if look == "pilot" else ["flashbangs"]):
		full[what] = int(Cast.of(look, what))
	if Medics.is_medic(self):
		full.merge(MEDIC_CARRIES)
	burst = int(Cast.of(look, "burst"))
	burst_every = Cast.of(look, "burst_every")
	reloads_for = Cast.of(look, "reloads_for")
	pace = Cast.of(look, "pace")
	if look != "pilot":
		goggles_last = Cast.of(look, "goggles")
	tough = Cast.of(look, "health")


func is_awake() -> bool:
	return is_out() and not does in [Does.SLEEPS, Does.DOWN, Does.FALLS]


## What they were doing up to this moment, for how they fall if that was the last they did.
func did_just_now() -> Does:
	return _did[0] if does == Does.FLINCHES and _game.bullets.now - _did[1] < 0.03 else does


## Hit by something: blood, and half a step back. `from_x` is where it came from.
func be_struck(from_x: float, much := 1) -> void:
	Blood.stain(stains, much)
	_game.bullets.scars.bleed(place, x, signf(x - from_x))
	_game.traces.others.bled(self)
	if is_shown():
		Blood.splash(_game, Vector2(x, _game.survivor.ground() + FEET), signf(x - from_x), much)
	if does != Does.FLINCHES:
		_did = [does, _game.bullets.now]
	if is_awake() and not does in [Does.HELD, Does.CLIMBS, Does.LANDS, Does.CARRIES]:
		start(Does.FLINCHES)


## Falls where he stands, quickly. `then` is called once he lies there.
func fall(then: Callable) -> void:
	_then = then
	start(Does.FALLS)


## For good. What lies there after that is a Corpse: see Fallen.
func die() -> void:
	needs.levels.health = 0.0
	start(Does.DEAD)
	gun_light_on = false
	visible = false


## Nothing to choose while they have somebody in their hands.
func is_known() -> bool:
	return super() and (_squad == null or _squad.task != Squad.Task.DETAIN)


## Nobody talks to them while they shoot at whoever comes, or while they hold somebody.
func prompt() -> String:
	return super() if _squad.outlaw == "" and _squad.task != Squad.Task.DETAIN else ""


## In a fight whoever flees needs the doors more than a word with him.
func is_open_to_talk() -> bool:
	return super() and is_awake() and not is_in_danger() and not does in [Does.AIMS, Does.SHOOTS, Does.RELOADS, Does.HELD, Does.FALLS, Does.FLINCHES] or prompt() == "Talk" and _squad.task == Squad.Task.CHECK


## At a check they stay at a distance and wait for an answer from there.
func talks_from() -> float:
	return maxf(reach, super()) if reach > REACH else super()


func lines() -> Array:
	return _squad.lines_for(self)


func use(game: Game) -> void:
	if does == Does.SLEEPS:
		game.say("Asleep. Better to leave him.")
	elif not _squad.is_cleared() and not is_in_danger():
		_squad.check_at(self)
	else:
		super(game)


func talk() -> Dictionary:
	return _game.alife.teams.talk_of(self, SoldierTalk.of(look))


## The tag of a comrade, and ammunition from me. See Teamwork.
func has_tag_for_me() -> bool:
	return _game.alife.teams.carried(faction) != null


func give_tag() -> String:
	return _game.alife.teams.give_back(self)


func accept_tag() -> String:
	return _game.alife.teams.accept(self)


func needs_ammo() -> bool:
	return _game.alife.teams.wants_ammo(self)


func take_ammo() -> String:
	return _game.alife.teams.take_ammo(self)


# --- being called ---

func first_name() -> String:
	return "" # that would be too familiar


func hears_call(from: String, from_x: float, loud: float) -> bool:
	return not _squad.senses.hears(self, from, from_x, loud).is_empty()


## While they check somebody they do the talking.
func is_past_calling() -> bool:
	return not is_awake() or _squad.task in [Squad.Task.CHECK, Squad.Task.DETAIN] or _squad.screening.uses(self)


## Not in a fight, on the run, or with a wounded man to bring in.
func turns_away() -> String:
	var busy := is_in_danger() or carries != null or is_carried or _squad.task == Squad.Task.RESCUE or _squad.casualty.keeps_waiting()
	return SoldierTalk.BUSY[wears(look)].pick_random() if busy or does in [Does.SHOOTS, Does.RELOADS, Does.HELD, Does.FLINCHES] else ""


func is_guest() -> bool:
	return super() and is_awake()


## They go when they are done.
func is_yelled_out() -> void:
	look_at_survivor()
	_game.speech.say(["Not until this room is clear.", "Keep your voice down. It hears you.", "We leave when we're done."].pick_random(), self)


func answer() -> String:
	return ["Yeah?", "Go ahead."].pick_random() if _squad.is_cleared() else ["Who's there?", "Stay there. Who are you?"].pick_random()


func stand_still() -> void:
	if does == Does.WALKS:
		start(Does.STANDS)


func walks_on() -> bool:
	return is_past_calling() or turns_away() != "" or self is Folk and not is_talking() and _game.alife.elbow_room.has(self)


## The big picture of the face. There is one for each person, whatever their mood is.
func face() -> Texture2D:
	var path := "res://art/faces/%s.png" % wears(look)
	return load(path) if ResourceLoader.exists(path) else null


func portrait() -> Array:
	return [_body.texture, Rect2(face_at.position + Vector2(posmod(clips.idle[0], SHEET.x), 0) * PICTURE, face_at.size)] if _body.texture else []


func words() -> Dictionary:
	return {name = _squad.cleared.get("name", ""), room = _squad.cleared.get("room", ""), way_out = _squad.way_out(self), needle_at = _squad.needle_at(self), line = _squad.test_line.in_words(), found = _squad.whom_they_found(), errand = _squad.volunteer.reminder(), stock = _squad.supplies.in_words(_squad.supplies.stock), rests_at = "floor %d" % _squad.rests_on(), dead = _squad.last_man.lost.get("name", ""), hours = _squad.last_man.hours_in_words(), vance = _game.alife.important.tells(Important.ARMY)}


func is_in_fight() -> bool:
	return is_in_danger()


func is_in_danger() -> bool:
	if _squad.vanguard.has(self):
		return _squad.vanguard.is_fighting()
	return _squad.task in [Squad.Task.HOSTILE, Squad.Task.CONTACT, Squad.Task.FALL_BACK, Squad.Task.HOLD, Squad.Task.BOARD]


## They want blood, and he can be asked for the test. See Screening.
func wants_blood() -> bool:
	return _squad.screening.wants_blood()


func has_result() -> bool:
	return _squad.screening.has_result_for(self)


## Somebody took the kit from the body of whoever had it.
func has_test_kit() -> bool:
	return _squad.test_kit.is_lost() and _game.inventory.has(TestKit.ITEM)


func take_test_kit() -> String:
	_squad.test_kit.give_to(self)
	_game.factions.all.military.feel(0.2)
	return "kit_back"


## Somebody else has the box, or was there first.
func waits_in_line() -> bool:
	return _squad.test_line.has(TestLine.PLAYER) and not _squad.test_line.may_give(TestLine.PLAYER)


func can_skip_line() -> bool:
	return waits_in_line() and _squad.test_line.can_ask_to_skip()


func skip_line() -> String:
	return "skips_line" if _squad.test_line.skips() else "no_skipping"


func knows_false_one() -> bool:
	return _squad.test_line.false_one_known() != null


func warn_of_false_one() -> String:
	_squad.test_line.warn()
	return "danger"


func waits_for_result() -> bool:
	return _squad.screening.stage == Screening.Stage.WAITS and not has_result()


func saw_wound() -> bool:
	return _squad.screening.infected


func draw_blood() -> String:
	return _squad.screening.draw_by(self)


func read_result() -> String:
	var says := _squad.screening.read_by(self)
	return "fly_clean" if says == "clean" and needs_me_to_fly() else says


func put_on_cuffs() -> String:
	return _squad.escort.begin()


func no_cuffs() -> bool:
	return _squad.screening.stage == Screening.Stage.CLEAN and _squad.task != Squad.Task.ESCORT and not needs_me_to_fly()


func is_military() -> bool:
	return Careers.is_military()


func can_supply() -> bool:
	return (Careers.is_valued() or _squad.volunteer.is_trusted()) and not _squad.has_supplied


func can_supply_own() -> bool:
	return can_supply() and is_military()


func can_supply_other() -> bool:
	return can_supply() and not is_military()


func give_supplies() -> String:
	return _squad.supply()


func is_wounded() -> bool:
	return does == Does.DOWN and comes_to <= 0.0


func walks_with_me() -> bool:
	return _squad.sweep.is_with_you()


func was_told_to_stay() -> bool:
	return _squad.sweep.stays


func stay_here() -> void:
	_squad.sweep.stays = true


func come_along() -> void:
	_squad.sweep.stays = false


## An evacuation has begun because one of them died, see LastMan.
func evacuates() -> bool:
	return _squad.last_man.is_on()


func looks_for_vance() -> bool:
	return _game.alife.important.is_there()


func mourns() -> bool:
	return _squad.last_man.mourns()


func is_the_last() -> bool:
	return _squad.men.size() == 1


func is_below() -> bool:
	return place != Squad.ROOF


func can_fly_too() -> bool:
	return Careers.can_fly()


func needs_me_to_fly() -> bool:
	return _squad.needs_pilot()


## Without Reyes there is nobody else. The blood test stays.
func offer_to_fly() -> String:
	return "fly_clean" if _squad.screening.is_clean() else "fly_test"


# Errands, see Volunteer.

func can_volunteer() -> bool:
	return _squad.volunteer.can_offer()


func volunteer() -> String:
	return _squad.volunteer.offer(self)


func has_errand() -> bool:
	return _squad.volunteer.open != "" and not _squad.volunteer.has_goods()


func has_goods() -> bool:
	return _squad.volunteer.has_goods()


func bring_goods() -> String:
	return _squad.volunteer.hand_over(self)


# --- trading, see Trading and Supplies ---

func is_fit_to_trade() -> bool:
	return is_out() and is_awake() and not is_in_fight() and not is_in_danger() and not does in [Does.AIMS, Does.SHOOTS, Does.RELOADS, Does.HELD, Does.FALLS, Does.FLINCHES, Does.DOWN] and not _game.alife.is_hostile(self, _game.survivor)


## The same for a trade between two of them, see Barter.
func is_fit_to_trade_with_others() -> bool:
	return is_out() and is_awake() and not is_in_fight() and not _game.squad.rescue.uses(self)


## Whether they would use it themselves, and not only trade it on, with so many `more` than they have now.
func has_use_for(id: String, _more := 0) -> bool:
	return id in Barter.SOLDIERS_WANT or Supplies.ITEMS.find_key(id) != null or id == _magazine().get_slice(":", 0)


## Whether what they use is counted by Supplies: it lies in the boxes beside them, in the helicopter, or in a pocket.
func _shares_supplies() -> bool:
	return self in _game.squad.everybody() and self is not Refugee


## The id of a full magazine for their gun, or "".
func _magazine() -> String:
	var fits: Array = Teamwork.FITS.get(Teamwork.gun_of(self), [])
	return "%s:%d" % [fits[0], Item.STACKS.get(fits[0], Guns.holds(fits[0]))] if fits else ""


func _counted() -> Dictionary:
	return {rations = "mre", water = "water", magazines = _magazine(), flashbangs = "flashbang"}


func to_trade() -> Array:
	var all := super()
	if _shares_supplies():
		var supplies := _game.squad.supplies
		for what: String in KEEPS_BACK:
			var id: String = Supplies.ITEMS[what]
			if Item.ALL.has(id):
				for i in mini(2, supplies.within_reach(what, self) - KEEPS_BACK[what]):
					all.append("%s:%d" % [id, Guns.holds(id)] if Guns.holds(id) else id)
		return all
	var has := _counted()
	for what: String in has:
		for i in mini(2, kit.get(what, 0) - 1): # nobody gives away the last one
			if has[what]:
				all.append(has[what])
	return all


func parts_with(code: String, many := 1) -> void:
	var id := code.get_slice(":", 0)
	if code in things():
		super(code, many)
	elif _shares_supplies():
		_game.squad.supplies.pays(id, self)
	else:
		var what: Variant = _counted().find_key(code)
		if what != null:
			kit[what] = maxi(0, kit.get(what, 0) - 1)


func is_given(item: Item) -> String:
	if item.id == "cigarettes" and faction == "military":
		return _smokes_them()
	if _shares_supplies() and Supplies.ITEMS.find_key(item.id) != null and (not Guns.holds(item.id) or item.rounds > 0):
		_game.squad.supplies.gets(item.id, self)
		return ""
	if not _shares_supplies():
		if Trading.kind_of(item.id) == "food" or item.id == "water":
			var what := "water" if item.id == "water" else "rations"
			kit[what] = kit.get(what, 0) + 1
			return ""
		if item.id == _magazine().get_slice(":", 0) and (item.rounds > 0 or not Guns.holds(item.id)):
			kit.magazines = kit.get("magazines", 0) + 1
			return ""
		if item.id == "flashbang":
			kit.flashbangs = kit.get("flashbangs", 0) + 1
			return ""
	return super(item)


## What lies in the boxes is for everybody, so it does not make another one worth less to him.
func owns(kind: String) -> int:
	var what: Variant = {"food": "rations", "water": "water", "flashbang": "flashbangs", _magazine().get_slice(":", 0): "magazines"}.get(kind)
	return super(kind) + (mini(2, kit.get(what, 0)) if what else 0)


## The whole pack. It calms him, and a bad name is no reason to refuse it. Returns what he says about it, see SoldierTalk.
func _smokes_them() -> String:
	_add("sanity", SMOKES)
	var again: bool = memory.get("smokes", 0) > 0
	memory.smokes = memory.get("smokes", 0) + 1
	if _game.alife.social.name_with("military") <= Social.COLD:
		return "smokes_cold"
	if not again:
		return "smokes"
	return "smokes_alone" if is_the_last() and self is not Pilot else "smokes_again"


func can_treat_me() -> bool:
	return _game.medics.can_treat_survivor(self)


## The survivor is a nurse and has something to dress his wound with.
func can_dress() -> bool:
	return self in _game.squad.men and _game.medics.can_begin_on(self)


func dress() -> String:
	_game.medics.begin_on(self)
	return "dressed"


## No favours for whoever has a bad name with the soldiers.
func treat_me() -> String:
	if self in _game.squad.men and _game.alife.social.name_with("military") <= Social.COLD:
		return "no_favors"
	_game.medics.asked(self)
	return "treats"


func give_food() -> String:
	var named := _game.alife.social.name_with("military")
	if named <= Social.COLD:
		return "no_favors"
	if memory.get("gave_on", 0) == _game.clock.day and memory.get("gave_times", 1) >= (3 if named >= Social.WARM else 2) + int(_squad.screening.is_going_on()): # whoever waits with them eats with them
		return "gave"
	var stores: Supplies = _game.squad.supplies if _shares_supplies() else null
	if kit.rations < 1 or kit.water < 1 or stores and not (stores.can_spare("rations") and stores.can_spare("water")):
		return "none"
	var meal := Item.new("mre")
	if not _game.inventory.take([meal], 0):
		return "no_hands"
	if not _game.inventory.take([Item.new("water")], 0):
		_game.inventory.remove(meal)
		return "no_hands"
	kit.rations -= 1
	kit.water -= 1
	memory.gave_times = memory.get("gave_times", 1) + 1 if memory.get("gave_on", 0) == _game.clock.day else 1
	memory.gave_on = _game.clock.day
	return "gives"


func has_time() -> bool:
	return does in [Does.STANDS, Does.GUARDS, Does.WALKS]


## Nothing in his hands that he needs, and nobody to talk to right here.
func has_hand_free() -> bool:
	return is_out() and does in [Does.STANDS, Does.GUARDS, Does.WALKS, Does.READS] and carries == null and not is_in_fight() and not is_talking()


## "radio" to talk into it, "ear" to listen. Only a pose on top of what he does: it holds nothing up.
func use_radio(how: String, seconds: float) -> void:
	_on_air = how
	_air_left = seconds
	_listens_on = 0.0


## Once he is done talking he waits for an answer.
func listen_after(seconds: float) -> void:
	_listens_on = seconds


func _mind_radio(delta: float) -> void:
	_air_left -= delta
	if _air_left <= 0.0:
		_on_air = ""
		if _listens_on > 0.0:
			use_radio("ear", _listens_on)
	if not has_hand_free() or does == Does.WALKS and not clips.has("radio_walk"): # both hands on the gun at once
		_air_up = 0.0
		return
	if _air_shown != _on_air and _air_up > 0.0: # down first, a little faster
		_air_up = maxf(0.0, _air_up - delta * 14.0)
		return
	if _on_air != "":
		if _air_up <= 0.0:
			_air_shown = _on_air
		var up: Array = clips[_air_shown + "_up"]
		_air_up = minf(_air_up + delta * up[2], up[1])


## Over whatever picture he has: on his feet, walking or on a crate.
func _show_radio() -> void:
	if _air_up <= 0.0 or not has_hand_free():
		return
	var seat := "_seat" if does == Does.READS else ""
	var up: Array = clips[_air_shown + seat + "_up"]
	var share: float = _air_up / clips[_air_shown + "_up"][1]
	if _clip in ["walk", "run"]:
		if _clip == "walk" and clips.has(_air_shown + "_walk") and share > 0.5:
			var steps: Array = clips[_air_shown + "_walk"]
			_body.frame = steps[0] + _body.frame - clips.walk[0]
		return
	var held: Array = clips[_air_shown + seat]
	if share < 1.0:
		_body.frame = up[0] + mini(int(share * up[1]), up[1] - 1)
	else:
		_body.frame = held[0] + posmod(int(_time * held[2]), held[1])


## The pictures for work with the hands. See Pilot.
func work_clip() -> String:
	return "work"


func use_hands() -> void:
	start(Does.WORKS)


func rest_hands() -> void:
	if does in [Does.WORKS, Does.WALKS]:
		start(Does.STANDS)


## Seconds after which he no longer looks as if he walked.
const STUCK_AFTER := 0.25
var _stuck_for := 0.0
var _was_at := INF


## Awake until then, whatever hour it is. See `wake`.
var _up_until := -INF
## What hit them a moment ago, for how they fall.
var blows := Blows.new()
## [what they did when it hit them, when that was in seconds of Bullets.now]
var _did := [Does.STANDS, -INF]


func start(what: Does) -> void:
	if what == Does.SLEEPS and _game.traces.now() < _up_until:
		what = Does.STANDS
	if does == Does.FALLS and not what in [Does.DEAD, Does.DOWN, Does.ABOARD]:
		return
	if _calms > 0.0 and what in CALM:
		what = Does.STANDS
	if does != what and does != Does.DEAD:
		if what == Does.RELOADS and look != "pilot" and is_out():
			_game.sounds.play_shot(place, "mp5_reload", _game, x, 0.5)
		does = what
		_for = 0.0
		_time = 0.0


## Something woke them: they get up and do not lie down again for so many game hours.
func wake(hours: float) -> void:
	_up_until = _game.traces.now() + hours
	if does == Does.SLEEPS:
		start(Does.STANDS)


## Away from what he looks at, one step after the other, with the gun still up.
func back_off(delta: float, speed := WALKS * 0.7) -> void:
	start(Does.WALKS)
	_play("walk")
	var step := clampf(room_behind(), 0.0, _crawl.get_on(_game, place, x, x - facing * 200.0, speed, delta))
	x -= facing * step
	_way -= step


## Everything that they bring from the ship.
func resupply() -> void:
	kit = full.duplicate()
	WorkLights.issue(self)


## Whatever he used up, as far as the boxes beside him have it. See Supplies.
func eat_up() -> void:
	_squad.supplies.top_up(self)


func _show_walk(speed: float) -> void:
	start(Does.WALKS)
	if carries or tows and not self is Folk:
		start(Does.CARRIES)
		return
	if not _crawls():
		_play("run" if speed == RUNS else "walk")


func _step_loudness(speed: float) -> float:
	var learned := 0.7 if mind and mind.knows_that("noise") else 1.0 # it comes to where the noise is
	return 0.2 if speed != RUNS and sees == Sees.NIGHT_VISION else super(speed) * learned


func voice() -> float:
	return Cast.of(look, "loud") if Cast.has(look, "loud") else super()


func keeps_voice_down() -> bool:
	return _squad.goes_quietly(self)


func _is_heard_by_mimic() -> bool:
	return _squad.is_heard()


## How bright it is where they are, see Needs.dark_for. It is enough to look now and then.
func _minds_the_dark() -> void:
	if absf(_game.traces.now() - _looked_at_light) < LOOKS_AT_LIGHT:
		return
	_looked_at_light = _game.traces.now()
	needs.bright = _game.brightness.around(self) if is_out() else 1.0


## The clock moved on. Works in any step, also while the survivor sleeps.
func pass_time(hours: float) -> void:
	if mind:
		mind.trauma.pass_time(hours)
	needs.dread = 0.6
	_minds_the_dark()
	needs.asleep = does == Does.SLEEPS
	if needs.asleep and is_out():
		_game.traces.sleeps(place, x, id_of())
	needs.pass_time(hours)
	match does:
		Does.SLEEPS: _add("rest", (SLEEP * (mind.trauma.sleeps_well() if mind else 1.0) + 1.0 / Needs.ALL.rest.lasts) * hours)
		Does.READS: _add("sanity", BOOK * hours)
	if sees == Sees.NIGHT_VISION:
		kit.battery = maxf(0.0, kit.battery - hours / maxf(0.01, goggles_last))


## One burst, if there is a round left. The next call waits until the gun is ready again.
func fire() -> bool:
	if kit.rounds < burst:
		if kit.magazines > 0:
			start(Does.RELOADS)
		return false
	kit.rounds -= burst
	start(Does.SHOOTS)
	_for = 0.0
	_since_shot = 0.0
	_blaze = 1.0
	return true


func is_ready() -> bool:
	match does:
		Does.RELOADS, Does.FLINCHES, Does.FALLS, Does.DOWN: return false
	return _since_shot >= burst_every


func out_of_ammo() -> bool:
	return kit.rounds < burst and kit.magazines <= 0


func live(delta: float) -> void:
	if does == Does.DEAD:
		return
	_time += delta
	_for += delta
	_since_shot += delta
	_blaze = move_toward(_blaze, 0.0, delta * 1.6)
	reach = 190.0 if _squad.task == Squad.Task.CHECK else REACH # they keep their distance, and one can answer from there
	match does:
		Does.RELOADS:
			if _for >= reloads_for:
				kit.magazines -= 1
				kit.rounds = full.rounds
				start(Does.AIMS)
		Does.EATS:
			if _for >= MEAL:
				eat()
				start(Does.STANDS)
		Does.DRINKS:
			if _for >= sip:
				drink()
				start(Does.STANDS)
		Does.READS:
			if _for >= CHAPTER:
				start(Does.STANDS)
		Does.FLINCHES:
			if _for >= FLINCHES_FOR:
				start(Does.AIMS)
		Does.FALLS:
			if _for >= FALLS_FOR and _then.is_valid():
				var then := _then
				_then = Callable()
				then.call()
		Does.DOWN:
			if comes_to > 0.0:
				comes_to -= delta
				if comes_to <= 0.0:
					start(Does.AIMS)
		Does.LANDS:
			if _for >= GETS_IN:
				start(Does.STANDS)
	_choose_light()
	_mind_radio(delta)


## The lights on the gun and the helmet: light weakens the thing, so they burn whenever he is out below, also beside a lamp.
## Goggles only while he goes quietly, which nothing sees, and as long as they have power. See Squad.goes_quietly.
func _choose_light() -> void:
	var dark := _squad.is_dark(place)
	if is_awake() and _squad.is_wary(): # light weakens it, so all of it goes on, whatever else burns there
		sees = Sees.GUN_LIGHT
	elif not is_out() or does in [Does.SLEEPS, Does.TESTS, Does.DRAWS, Does.DOWN]:
		sees = Sees.EYES
	elif not dark:
		sees = Sees.GUN_LIGHT if _squad.wants_light(self) else Sees.EYES
	elif does in [Does.EATS, Does.READS]:
		sees = Sees.GUN_LIGHT if place == Squad.ROOF else Sees.NIGHT_VISION
	elif not _squad.goes_quietly(self) or kit.battery <= BATTERY_LOW:
		sees = Sees.GUN_LIGHT
	else:
		sees = Sees.NIGHT_VISION
	gun_light_on = sees == Sees.GUN_LIGHT
	_game.glowsticks.mind(self, gun_light_on and dark and place != Squad.ROOF) # then they are seen anyway, and see each other


## Where a glowstick hangs from them.
func clip_spot() -> Vector2:
	return Vector2(facing * 9.0, -98.0 + (62.0 if _crawls() else 26.0 if is_on_knee() else 0.0)) if not does in [Does.DOWN, Does.FALLS, Does.SLEEPS] else Vector2(0, -10)


func _play(clip: String) -> void:
	if not clips.has(clip): # not everybody has every movement
		clip = "sit" if clip == "read" else "idle"
	if clip != _clip:
		_lifts = not _clip in ["shoot", "reload", "hit", "kneel_shoot", "kneel_reload", "kneel_aim"]
		_clip = clip
		_time = 0.0


func show_now() -> void:
	show_himself(0.0)


func walk_pictures() -> Vector2i:
	return Vector2i(clips.walk[0], clips.walk[1])


## What they do when nothing is wrong. Nobody goes from one of these to the other and back many times in a row.
const CALM := [Does.WALKS, Does.STANDS, Does.GUARDS, Does.LISTENS, Does.READS, Does.CLIMBS]
## So many changes in a row, of which he forgets some every second, and how long he stands there then.
const FLIPS := 10.0
const FORGETS_FLIPS := 3.0
const HOLDS_FOR := 4.0
var _flips := 0.0
var _calms := 0.0
var _did_last := Does.ABOARD
var _faced := 0.0


## Two of their plans can pull at one man in turn. Then he lets go of both and stands still for a moment.
func _mind_flips(delta: float) -> void:
	_calms = maxf(0.0, _calms - delta)
	_flips = maxf(0.0, _flips - delta * FORGETS_FLIPS)
	if does in CALM and _did_last in CALM and (does != _did_last or facing != _faced):
		_flips += 1.0
	_did_last = does
	_faced = facing
	if _flips < FLIPS:
		return
	_flips = 0.0
	_squad.drops_plans(self)
	start(Does.STANDS)
	_calms = HOLDS_FOR
	stays = HOLDS_FOR


## Whoever is on his way and does not get on stands there. Nobody runs on the spot.
func _mind_stuck(delta: float) -> void:
	_stuck_for = _stuck_for + delta if does == Does.WALKS and absf(x - _was_at) < 0.01 else 0.0
	_was_at = x
	if _stuck_for > STUCK_AFTER and _clip in ["walk", "run"]:
		_play("idle")


func show_himself(delta: float) -> void:
	_mind_stuck(delta)
	if not self is Folk and is_out():
		_mind_flips(delta)
	Blood.keep_up(stains, needs)
	visible = is_shown() and passing == null and not _game.mimic.lash.is_drawing(self) and not _game.parasites.is_drawing(self) and not (is_carried and _is_on_rope(_squad._partner(self)))
	# Swells and fades, so that no light of theirs ever flashes.
	var wanted := 0.0
	if visible:
		wanted = (0.6 if _squad.is_dark(place) else 0.12) if gun_light_on else (GOGGLES_GLOW.x if _goggles.visible else 0.0)
	_light.energy = move_toward(_light.energy, wanted + _blaze * 0.22, delta * 1.8)
	_light.switched_on = _light.energy > 0.01
	var shines := (1.0 if _squad.is_dark(place) else 0.25) if visible and gun_light_on else 0.0
	_lamp.energy = move_toward(_lamp.energy, shines * 0.7, delta * 1.8)
	_beam.energy = move_toward(_beam.energy, shines * 0.28, delta * 1.0)
	_lamp.switched_on = _lamp.energy > 0.01
	_beam.switched_on = _beam.energy > 0.01
	if not visible:
		return
	_body.texture = _picture_of()
	_body.hframes = SHEET.x
	_body.vframes = int(_body.texture.get_height() / PICTURE.y)
	_lamp.position = Vector2(facing * 12.0, -128.0 + (66.0 if _crawls() else 26.0 if is_on_knee() else 0.0))
	_beam.position = Vector2(facing * 230.0, -70.0)
	match does:
		_ when _crawls(): _play("crawl")
		Does.STANDS, Does.GUARDS: _play("idle")
		Does.LISTENS: _play("listen")
		Does.EATS: _play("eat")
		Does.DRINKS: _play("drink")
		Does.READS: _play("read")
		Does.SLEEPS: _play("sleep")
		Does.KNOCKS: _play("knock")
		Does.AIMS: _play("kneel_aim" if is_on_knee() else "aim")
		Does.SHOOTS: _play(("kneel_" if is_on_knee() else "") + ("shoot" if _for < 0.4 else "aim"))
		Does.RELOADS: _play("kneel_reload" if is_on_knee() else "reload")
		Does.WORKS: _play(work_clip())
		Does.DOWN: _play("dragged" if is_carried else "wounded")
		Does.FLINCHES: _play("hit")
		Does.FALLS: _play("die")
		Does.CARRIES: _play("drag")
		Does.THROWS: _play("throw")
		Does.HELD: _play("held")
		Does.TESTS: _play("test")
		Does.DRAWS: _play("draw")
		Does.BOARDS: _play("board")
		Does.CLIMBS, Does.LANDS: _play("rope" if clips.has("rope") and not carries else "board")
	position = Vector2(floorf(x), _game.survivor.ground() + FEET - roundf(_game.place_called(place).height_at(x)))
	_body.frame = _picture()
	_show_radio()
	_body.flip_h = (facing < 0.0) != (_clip in LOOKS_BACK)
	# Over the edge or through the window: he comes out of it, or goes into it, softly.
	var gone := 0.0
	if does == Does.CLIMBS:
		gone = smoothstep(0.3, 1.0, _for / GETS_OUT)
	elif does == Does.LANDS:
		gone = 1.0 - smoothstep(0.0, 0.8, _for / GETS_IN)
	modulate.a = 1.0 - gone
	_body.position = Vector2(0, -FEET - roundf(gone * SILL))
	come_nearer(delta)
	_show_goggles()
	_body.queue_redraw()


## Green light at the glass and on the mask. It is only there to be looked at: nothing notices it, see _choose_light.
func _show_goggles() -> void:
	var spot := goggles_at(wears(look), _body.frame) if sees == Sees.NIGHT_VISION else Vector2.INF
	_goggles.visible = spot != Vector2.INF
	if _goggles.visible:
		_goggles.texture = frames(wears(look) + "_goggles")
		_goggles.hframes = _body.hframes
		_goggles.vframes = _body.vframes
		_goggles.frame = _body.frame
		_goggles.flip_h = _body.flip_h
		_light.position = _body.position + Vector2(-spot.x if _body.flip_h else spot.x, spot.y)
	elif sees != Sees.NIGHT_VISION:
		_light.position = Vector2(facing * 96.0, -84.0)
	_light.color = Color(0.3, 1.0, 0.42) if sees == Sees.NIGHT_VISION else Color(1.0, 0.95, 0.85)
	_light.reach = GOGGLES_GLOW.y if sees == Sees.NIGHT_VISION else 62.0
	_light.halo = GOGGLES_GLOW.z if sees == Sees.NIGHT_VISION else 1.0


## Where they glow in that picture, from its middle, or INF when they are up in it.
static func goggles_at(id: String, picture: int) -> Vector2:
	if not _glows.has(id):
		_glows[id] = {image = frames(id + "_goggles").get_image()}
	if not _glows[id].has(picture):
		var from := Vector2i(picture % SHEET.x, picture / SHEET.x) * Vector2i(PICTURE)
		var used: Rect2i = _glows[id].image.get_region(Rect2i(from, Vector2i(PICTURE))).get_used_rect()
		_glows[id][picture] = Vector2(used.get_center()) - PICTURE / 2.0 if used.has_area() else Vector2.INF
	return _glows[id][picture]


## Down on the floor he lies where bodies lie: in front of everybody who walks, see Corpse.NEARER.
func come_nearer(delta: float) -> void:
	var wanted := _nearer_for()
	if does in [Does.DOWN, Does.FALLS, Does.DEAD]:
		wanted = PULLED_NEARER if is_carried else Corpse.NEARER.x
	_nearer = move_toward(_nearer, wanted, delta * Corpse.NEARER.x / FALLS_FOR)
	position.y += roundf(_nearer)
	z_index = 2 if _is_over_somebody() else (1 if wanted > 0.0 else 0) # nobody bends over somebody from behind the wall
	# Light falls on him and not through him onto the legs of whoever stands behind him.
	visibility_layer = PixelRenderer.ART | (PixelRenderer.OCCLUDER if wanted > 0.0 else 0)


## Override it for whoever lies there without being hurt.
func _nearer_for() -> float:
	return 0.0


## Down on one knee beside somebody who lies there, and so in front of them.
func _is_over_somebody() -> bool:
	return false


static func _is_on_rope(man: Soldier) -> bool:
	return man != null and man.does in [Does.CLIMBS, Does.LANDS]


func _picture_of() -> Texture2D:
	return frames(wears(look) + "_night" if sees == Sees.NIGHT_VISION else wears(look))


## Below a fallen ceiling he shoots from one knee and does everything else on all fours.
func is_on_knee() -> bool:
	return kneels or clips.has("kneel_aim") and does in [Does.AIMS, Does.SHOOTS, Does.RELOADS] and low() > 0.0


func _crawls() -> bool:
	return low() > 0.0 and not is_on_knee() and not does in [Does.ABOARD, Does.DOWN, Does.FALLS, Does.FLINCHES, Does.HELD, Does.DEAD, Does.SLEEPS, Does.CLIMBS, Does.LANDS]


func _picture() -> int:
	var clip: Array = clips[_clip]
	var i := int(_time * clip[2])
	match _clip:
		"walk": return clip[0] + posmod(int(_way / 80.0 * clip[1]), clip[1])
		"drag": return clip[0] + posmod(int(_way / DRAG_STEP * clip[1]), clip[1])
		"crawl":
			if low() < 1.0:
				return clips.down[0] + int(low() * clips.down[1])
			return clip[0] + posmod(int(_way / CRAWL_STEP * clip[1]), clip[1])
		"run": return clip[0] + posmod(int(_way / 150.0 * clip[1]), clip[1])
		"aim":
			if _lifts: # the gun comes up first
				var up := int(_time * clips.raise[2])
				if up < clips.raise[1]:
					return clips.raise[0] + up
		"kneel_aim":
			if _lifts: # down on one knee first
				var down := int(_time * clips.kneel[2])
				if down < clips.kneel[1]:
					return clips.kneel[0] + down
		"throw", "reload", "shoot", "kneel_shoot", "kneel_reload", "hit", "die": return clip[0] + mini(i, clip[1] - 1)
		"read":
			i = i % (clip[1] * READS_ON as int)
			return clip[0] + (i if i < clip[1] else 0)
	return clip[0] + i % (clip[1] as int)


func _draw_blood() -> void:
	if stains and _body.texture:
		Blood.paint(_body, _body.texture, Blood.cell_of(_body), stains, _body.flip_h)


## The blood on him, and the end of a burst, as one soft light that fades.
func _draw_fire() -> void:
	_draw_blood()
	if does == Does.DRAWS:
		_draw_needle()
	if _blaze > 0.0 and does in [Does.AIMS, Does.SHOOTS]:
		var end := KNEELING_BARREL if is_on_knee() else barrel
		_body.draw_rect(Rect2(facing * end.x - 3.0, end.y - 1.0, 6, 3), Color(1.0, 0.82, 0.5, _blaze * 0.8))


## The syringe in his hand. It fills while the arm is held out.
func _draw_needle() -> void:
	var side := facing if facing else 1.0
	var full := roundf(8.0 * clampf(_time / TUBE_FILLS, 0.0, 1.0))
	var parts := [[-3.0, 1.0, 4.0, 1.0, Color(0.75, 0.78, 0.8)], [1.0, 0.0, 8.0, 3.0, Color(0.78, 0.84, 0.86)], [9.0 - full, 0.0, full, 3.0, Color(0.55, 0.05, 0.06)], [9.0, 1.0, 5.0, 1.0, Color(0.9, 0.92, 0.95)]]
	for part: Array in parts:
		var from: float = NEEDLE_HAND.x + part[0]
		_body.draw_rect(Rect2(from if side > 0.0 else -from - part[2], NEEDLE_HAND.y + part[1], part[2], part[3]), part[4])


func from_save(kept: Dictionary) -> void:
	super(kept)
	does = Does.ABOARD
	start(Does.STANDS if kept.get("out", false) and place != "" else Does.ABOARD)
	carries = null
	is_carried = false
	kneels = false
	stains.assign(kept.get("stains", []))


func to_save() -> Dictionary:
	return super().merged({stains = stains.duplicate()})
