class_name Civilian
extends Folk
## Somebody who only wants to live another day. What they own are real things out of the building's own drawers: they carry
## them in `pack`, eat them, trade them and leave them behind. What they do with a day is up to Living, what can be
## done at all to Deeds. They talk to the survivor (CivilianTalk), but they go along with the survivor only as friends, see Favors.come.

const FOOD := ["noodles", "beans", "open_beans", "hot_beans", "hot_noodles", "mre"]
const BLADES := ["kitchen_knife", "shiv"]
## What they take besides food and water, and how many of it.
const USEFUL := {"slat": 2, "bandage": 1, "bottle": 2, "kitchen_knife": 1, "shiv": 1}
## The same for whoever is a medic, see Medics.
const FOR_MEDICS := {"bandage": 4, "disinfectant": 2, "medkit": 1, "trauma_kit": 1}
## The gun that anybody takes and knows how to hold, what goes into it, and how many rounds they pocket at most.
const PISTOL := "p12"
const FOR_PISTOL := ["bullets_45"]
const MOST_ROUNDS := 36
## What they do not look for but are glad to get in a trade, and how many. Some of them smoke.
const GLAD_OF := {"batteries": 2, "matches": 1, "lighter": 1, "painkillers": 1, "lockpick": 1, "disinfectant": 1}
const SMOKERS := 0.4
## A blade: how near, how often, and what it does to people.
const STABS_FROM := 68.0
const STABS_EVERY := 1.35
const STABS := 0.2
## They get this near while they lunge, and whoever is further away than that by then was faster.
const LUNGES_TO := 60.0
const LUNGES := 110.0
const MISSES_FROM := 84.0
## So far away lands what they throw down when they are told to.
const THROWN := 40.0
## How loud somebody cries out who is stabbed.
const CRIES := 0.9
## Seconds that they run after somebody with a blade, from the calmest to the most hot tempered, and until they put it away.
const CHASES := Vector2(1.5, 7.0)
const CALMS_DOWN := 2.5
## How often it comes to that at all: at most this, from the angriest and most hot tempered.
const RARELY := 0.3
## Without any argument: how often somebody with a blade goes for somebody they run into, for what that one carries. At most
## this, from the most hot tempered with an empty stomach, and asked again about the same person after so many hours.
const TEMPTED := 0.25
const TEMPTED_AGAIN := 3.0
const TEMPTED_WITHIN := 420.0
const KNIFE_WORK := ["draws", "stabs", "shoves", "stares", "pleads"]
## How often somebody who sees a knife come out is too shocked to run at once, from the most timid to the bravest.
const FREEZES := Vector2(0.9, 0.4)
const FREEZES_WITHIN := 170.0
## How often they stab again without letting go, by temper as well.
const AGAIN := Vector2(0.25, 0.85)
## How often somebody without a blade gets the other one off them, from the most timid to the bravest.
const SHOVES := Vector2(0.2, 0.8)
## What they give for a meal, best first.
const GIVES := ["lockpick", "batteries", "staff_card", "matches", "scrap_metal", "bandage", "cloth", "lighter", "cigarettes"]
const POSES := {"tap": [148, 7], "kick": [163, 6], "beat": [185, 2], "plead": [129, 2], "weep": [187, 3], "low": [77, 3], "gives_arm": [162, 1], "climb": [174, 4]}

## Hands in a drawer or a cupboard: they turn to it, and then the arms move.
const TURNS_TO := [111, 4]
const RUMMAGES := [119, 3]

## At rest they sit down after so many seconds, see Seats.
const SITS_AFTER := 1.5
## Whoever leans on a wall stands or sits there for so many hours.
const STANDS_FOR := 2.0
## Nobody waits longer than this until they are on their feet, whatever holds them.
const RISES_FOR := 1.0
## Below that much sanity they let the head hang when they sit.
const BROKEN := 0.25

## Ids of what they carry.
var pack: Array = []
## What their hands do while they work, one of POSES, of WorkArms.WORKS, DeskWork.MOTIONS or WallArms.MOTIONS_AT, "search", "hands_up", or "".
var pose := ""
var _work_arms: WorkArms
var _desk: DeskWork
## At a wall without their mind: how long the motion of WallArms in `pose` goes on already, and the blood on their forehead, see Brow.
var beats_for := 0.0
var brow := 0.0
var _wall_arms: WallArms
var _wait_look: WaitLook
## Seconds that they have been getting up for already because they want to walk, and since they last wanted to.
var _rises := 0.0
## What they sit on, see Seats.
var _seat := {}
var _wants_up := INF
## How much further than an arm's length away what they pull on with a strap is, for whoever stands behind the others.
var strap := 0.0
var _hands: HandsUp
## Seconds until they talk to themselves again.
## With no sanity left they talk to themselves so many times more often.
const SHAKEN_TALKS := 1.5
var _mumbles := 20.0
## From 0 to 1: it grows for as long as nobody talks to them, see Company. And the hour of the last talk.
var anxiety := Company.AT_FIRST
var talked_at := -INF
## The survivor threatens them right now, and with what in view.
var _is_threatened := false
var _shown := Threat.Weapon.NONE
## Whom they stab or shove right now, who has just stabbed them, whether that was the last time it took, and for how long
## they have had their knife out for nothing.
var _strikes: Object
var _holds: Folk
var _stabbed_by := ""
var _is_over := false
var _calm := 0.0
## Whom they are after for their food, and by id the hour when they last thought about it.
var _robs := ""
var _tempted := {}
var _looks_in := 1.0


func set_up(game: Game, about: Dictionary) -> void:
	super(game, about)
	pack = Array(about.get("pack", []))
	if not about.has("pack"):
		for i in int(data.rations):
			pack.append(["noodles", "beans"][i % 2])
		for i in int(data.water):
			pack.append("water")
	needs.levels.merge({"food": randf_range(0.55, 0.9), "water": randf_range(0.55, 0.9)}, true)
	counts()


## Meals and bottles, as those who only ask for numbers know them.
func counts() -> void:
	kit.rations = pack.filter(func(id: String) -> bool: return id in FOOD).size()
	kit.water = pack.count("water")


func gets(id: String) -> void:
	if not uses_found_guns() or not _takes_up(Item.new(id)):
		pack.append(id)
	counts()


func loses(id: String) -> bool:
	var had := id in pack
	pack.erase(id)
	counts()
	return had


## The first food they have, or "".
func a_meal() -> String:
	for id: String in pack:
		if id in FOOD:
			return id
	return ""


func has_blade() -> bool:
	return pack.any(func(id: String) -> bool: return id in BLADES)


## They know what is missing, or sit in the dark and would like to do something about it: then they pocket what they come by.
func could_use_plug() -> bool:
	var life := living()
	return life != null and (life.needs_plug or life.needs_scrap or data.get("cares", true) and life.home_path() != "" and not life.game.building.has_power(life.home_path()))


## Two pieces of scrap are for the switch of their hall, as long as they do not know that it works.
func _wants_part(id: String, more := 0) -> bool:
	if living().needs_scrap and not living().needs_plug:
		return id == JunctionBox.SCRAP and pack.count(id) + more < JunctionBox.MENDS[id]
	return Plugs.wants(self, id, living().engine == "wrecked", more, JunctionBox.MENDS.electric_scrap)


func wants_thing(id: String) -> bool:
	if id == PISTOL and wants_gun() or _fits(id):
		return true
	if id in Plugs.PARTS and could_use_plug():
		return _wants_part(id)
	if id in Toolbox.ITEMS:
		return Toolbox.uses(self) == 0
	if id == "flare":
		return living() != null and living().escape.plan in ["up", "flare"] and not id in pack
	if id == Ascent.CARD:
		return living() != null and living().escape.plan == "up" and mind.believes("card")
	if id == "lockpick":
		return data.picks and pack.count(id) < 3
	if Glowstick.COLORS.has(id): # who has a flashlight does without
		return not data.light and not pack.any(func(other: String) -> bool: return Glowstick.COLORS.has(other))
	if data.medic and FOR_MEDICS.has(id):
		return pack.count(id) < FOR_MEDICS[id]
	return USEFUL.has(id) and pack.count(id) < USEFUL[id] and (not id in BLADES or not has_blade())


func _use_up(what: String, id: String, by: float) -> bool:
	var used := a_meal() if what == "rations" else "water"
	if used == "" or not loses(used):
		return false
	if used == "water" and _refills():
		gets("bottle")
	else:
		_game.trash.holds(self, used)
	if used != "water" and is_out() and randf() < 0.5: # what is left of a meal lies about, and tells that somebody lives here
		_game.traces.add(place, x, "touch", 1.0, 0.0, id_of())
	_add(id, by)
	return true


## Whether they stop the blood by themselves as soon as they can.
func dresses_own_wounds() -> bool:
	return true


## An empty bottle is worth something as long as a tap runs, and two of them are enough.
func _refills() -> bool:
	return living() != null and living().taps_run() and pack.count("bottle") < USEFUL.bottle


## `eats` is how many meals and bottles they need in a day.
func pass_time(hours: float) -> void:
	if dying: # they cannot help themselves any more
		super(hours)
		return
	needs.wears = wears_of(data.eats, data.eats).merged(_game.alife.quartermaster.rations(self), true)
	if needs.is_bleeding() and not is_in_fight() and dresses_own_wounds() and loses("bandage"):
		needs.stop_bleeding()
	super(hours)
	_game.alife.company.pass_time(self, hours)
	_game.alife.madness.wears_on(self, hours)
	if needs.levels.food <= 0.0 or needs.levels.water <= 0.0: # super wasted them only as fast as everybody
		needs.levels.health = maxf(0.0, needs.levels.health - hours * HEALS)
		needs.bloodless += hours * HEALS
		if needs.levels.health <= Needs.LEAST_HEALTH + 0.001 and is_out(): # what hunger leaves, see Needs
			_game.alife.lose(self, null)


# --- being loud --------------------------------------------------------------------------------------------------------

## Whoever is not careful talks to themselves on the way.
func live(delta: float) -> void:
	if does == Does.WORKS and pose == "cuffs":
		yields.go(Surrender.Pose.HANDLES)
	elif yields.pose == Surrender.Pose.HANDLES:
		yields.go(Surrender.Pose.STANDS)
	var reeled := does == Does.FLINCHES
	super(delta)
	if _is_threatened and not is_talking():
		_is_threatened = false
		if living() and living()._has_to_leave(self) and not living().job.get("deed", "") in Living.LEAVING: # no answer is as good as a yes
			living().is_sent_away(true)
		_shown = Threat.Weapon.NONE
	if reeled and _stabbed_by and does == Does.STANDS:
		_hits_back()
	_wants_up += delta
	_fight_on(delta)
	_be_tempted(delta)
	if _is_over and does == Does.STANDS:
		_is_over = false
		_begin("stares")
	if _sneaks:
		return
	if does == Does.WALKS:
		_mumbles -= delta
	elif does in [Does.STANDS, Does.LISTENS, Does.GUARDS] and AtPost.is_on(self, _game):
		_mumbles -= delta / AtPost.QUIETER
	else:
		return
	if _mumbles > 0.0:
		return
	_mumbles = randf_range(18.0, 60.0) / lerpf(0.3, 1.6, data.loud) / (1.0 + SHAKEN_TALKS * Voice.panic(self))
	if not is_talking() and not is_in_fight():
		say(mumble(), "mumbles")


func keeps_voice_down() -> bool:
	return _sneaks or super()


## What lies with them when they are dead: the pistol, what is left for it, and everything else.
func belongings() -> Array:
	if not has_gun():
		return pack
	var gun: Dictionary = GUNS[data.gun]
	var all: Array = [gun_code(0)]
	var left := rounds_left()
	while left > 0:
		all.append("%s:%d" % [gun.rounds, mini(left, Item.STACKS[gun.rounds])])
		left -= Item.STACKS[gun.rounds]
	return all + pack


# --- a gun that they find ---------------------------------------------------------------------------------------------------------

## Officers have an armory, and children keep their hands off it.
func uses_found_guns() -> bool:
	return not is_child()


## Nobody who lives here now says no to a pistol.
func wants_gun() -> bool:
	return uses_found_guns() and not has_gun()


## Loose rounds, or a magazine: they press out what is in it.
func _fits(id: String) -> bool:
	return has_gun() and uses_found_guns() and (id == GUNS[data.gun].rounds or id == GUNS[data.gun].item + "_magazine") and kit.get("loose", 0) < MOST_ROUNDS


func rounds_left() -> int:
	return kit.rounds + kit.get("loose", 0)


## A pistol or rounds for it do not go into the bag. False for everything else.
func _takes_up(item: Item) -> bool:
	if wants_gun() and item.id == PISTOL:
		data.gun = PISTOL
		data.silenced = item.silenced
		burst_every = GUNS[PISTOL].every
		reloads_for = GUNS[PISTOL].reloads
		kit.rounds = item.rounds
		kit.magazines = 0
		kit.loose = kit.get("loose", 0)
		return true
	if not has_gun() or not item.id in [GUNS[data.gun].rounds, GUNS[data.gun].item + "_magazine"]:
		return false
	kit.loose = kit.get("loose", 0) + (item.count if item.id == GUNS[data.gun].rounds else item.rounds)
	return true


## Round by round out of a pocket: they have no more than they have.
func _loads() -> void:
	if not uses_found_guns():
		super()
		return
	var takes := mini(GUNS[data.gun].holds - kit.rounds, kit.get("loose", 0))
	kit.rounds += takes
	kit.loose -= takes


## The order in which they take things: the gun before what goes into it.
static func guns_first(items: Array) -> Array:
	var order := range(items.size())
	return order.filter(func(i: int) -> bool: return items[i] != null and items[i].id == PISTOL) + order.filter(func(i: int) -> bool: return items[i] == null or items[i].id != PISTOL)


## As it goes into their bag, with what is in it if that matters.
static func as_taken(item: Item) -> String:
	return item.code() if Guns.holds(item.id) or item.id in FOR_PISTOL else Toolbox.as_kept(item)


## Out of these they take what they have a use for. Food and water stay.
func takes_what_helps(items: Array) -> void:
	for i: int in guns_first(items):
		if items[i] and wants_thing(items[i].id):
			gets(as_taken(items[i]))
			items[i] = null


func mumble() -> String:
	if memory.has("helps_police") and mind.sure_of(Mind.IT) < 0.15 and randf() < 0.6:
		return StopTalk.helper()
	return CivilianTalk.mumbles(self)


func kick_words() -> String:
	return ["Sorry. I'm sorry. I have to.", "Come on. Open!", "If somebody is in there, step back!"].pick_random()


func find_words() -> String:
	return ["Food. Oh, thank God.", "This will do. This will do.", "Still good. Still good!"].pick_random()


func _is_over_somebody() -> bool:
	return does == Does.WORKS and pose == "cuffs"


## Whoever sits gets up first. Nobody waits for that who has to run, or whom nobody sees.
func walk_to(to: float, speed: float, delta: float) -> bool:
	if _wait_look and _wait_look.is_down() and visible and is_shown() and speed != RUNS and absf(to - x) > 1.0:
		_rises = delta if _wants_up > 0.2 else _rises + delta
		_wants_up = 0.0
		if _rises < RISES_FOR:
			if does != Does.STANDS:
				start(Does.STANDS)
			return false
	return super(to, speed, delta)


func sits_down() -> bool:
	return not _game.squad.rescue.has(self) # those have their own ways, see WaitLook


## How they sit or wait now, one of WaitLook.MOTIONS or "": the way of their place with the soldiers, or where they settled down at
## rest. Without room to lie down they doze where they sit.
func waiting_motion() -> String:
	if yields.is_on() or in_hand or _hands and _hands.visible or _wants_up < 0.2:
		return ""
	if _game.medics.sits_for(self) >= 0.0:
		return "tended" if does == Does.STANDS else ""
	if kneels or low() > 0.0:
		return ""
	if does == Does.WORKS and pose == "weep":
		return "sad_floor"
	if AtPost.is_on(self, _game):
		return _post_motion()
	if not _game.squad.rescue.has(self):
		return _rest_motion()
	if waits_how == "":
		return ""
	if does == Does.SLEEPS:
		return "" if waits_how in WaitingThings.LIES else "dozes_" + waits_how
	return waits_how if does in [Does.STANDS, Does.LISTENS] else ""


## At home, with the police or in a cell. Whoever sits stays there while somebody talks to them, unless they want that one out.
func _rest_motion() -> String:
	var life := living()
	var is_down := _wait_look != null and _wait_look.is_on()
	if life == null or not sits_down() or life.band.wants != Band.Wants.REST or life.band.is_warning():
		return ""
	if not (does == Does.STANDS and (_for > SITS_AFTER or is_down) or is_down and does == Does.LISTENS) or is_held_up() or not is_down and (is_talking() or is_chatting()):
		return ""
	if not is_down:
		_seat = _game.alife.seats.under(id_of(), place, x)
	var how: String = _seat.get("how", "floor")
	if how == "leans" and _seat.tall and hash("%s %d" % [id_of(), int(_game.clock.hour / STANDS_FOR) + _game.clock.day * 24]) % 3 == 0: # not always down there
		how = "props"
	return "sad_" + how if life._is_starving(self) or needs.levels.sanity < BROKEN else how


## On guard they stay on their feet. Whoever needs their hands for a light has them full.
func _post_motion() -> String:
	var is_at_it := _wait_look != null and _wait_look.is_on()
	if not sits_down() or gun_light_on or is_held_up() or is_talking() or is_chatting() or not (does == Does.STANDS and (_for > SITS_AFTER or is_at_it) or is_at_it and does == Does.LISTENS):
		return ""
	return AtPost.stance(self, _game)


## All of them is drawn by WaitLook, as long as they wait and while they get up.
func _show_waiting(is_else: bool, delta: float) -> bool:
	var motion := "" if is_else else waiting_motion()
	if _wait_look == null:
		if motion == "":
			return false
		_wait_look = WaitLook.new(_body, hash(id_of()))
		add_child(_wait_look)
	if not _wait_look.is_on() and motion.trim_prefix("sad_") in ["seat", "leans", "props"]:
		_wait_look.high = _seat.get("high", WaitLook.CRATE)
		if _seat.get("side", 0.0) != 0.0:
			facing = _seat.side
	var side := _wait_look.keeps_to(facing)
	_wait_look.go(motion)
	_wait_look.live(delta, is_shown() and not is_else, does == Does.WALKS)
	if not is_else and motion.begins_with("dozes_"): # not lying, and before the arms look where the body is
		_body.rotation = 0.0
		_body.position = Vector2(0, -FEET)
	if is_else or does == Does.SLEEPS and motion == "" or not _wait_look.show_on(FolkArms.look_of(data, key_of(data)), data, key_of(data), side, 0.0, stains):
		_wait_look.put_away()
		return false
	_body.texture = FolkArms.look_of(data, key_of(data)).ahead
	_body.frame = DollArms.NOTHING
	if _torch and _torch.visible and does == Does.STANDS and motion.trim_prefix("sad_") in ["seat", "floor", "leans"]: # it burns beside them
		_torch.lie(facing if facing else 1.0, _body.visibility_layer)
		_lamp.position = _torch.glass()
	elif _torch:
		_torch.visible = false
	return true


func comes_over() -> bool:
	return not yields.is_down() and _game.alife.greetings.comes_to_me(self)


## Whoever is robbing somebody has all the time for them.
func turns_away() -> String:
	return "" if is_robbing_me() else super()


# --- looks -------------------------------------------------------------------------------------------------------------

func show_himself(delta: float) -> void:
	super(delta)
	var life := living()
	if not yields.is_on():
		_raise_hands(delta)
	elif _hands:
		_hands.visible = false
	if yields.is_on():
		return
	if _torch and _hands and _hands.is_on():
		_torch.visible = false
	if does == Does.SLEEPS and visible and waits_how in WaitingThings.LIES and _game.squad.rescue.has(self):
		_lie_in_bed(WaitingThings.bed(waits_how, position, facing if facing else 1.0))


## In front of a gun, and while the soldiers have a look at them.
func _raise_hands(delta: float) -> void:
	var gunpoint := _game.alife.gunpoint
	var up := low() <= 0.0 and (does == Does.WORKS and pose == "hands_up" or does == Does.STANDS and (_is_threatened and is_held_up() or gunpoint.has_hands_up(self)))
	if _hands == null:
		if not up:
			return
		_hands = HandsUp.new()
		add_child(_hands)
	_hands.move(up, gunpoint.way_of(self) == Gunpoint.Way.BEGS, delta)
	_hands.visible = _hands.visible and visible and ArmedLook.has(_body.frame) and (_arms == null or not _arms.visible) and does in [Does.WORKS, Does.STANDS, Does.WALKS]
	if _hands.visible:
		var look := FolkArms.look_of(data, key_of(data))
		_body.texture = look.ahead
		_hands.lay_on(_body, look, FolkArms.build_of(data), facing if facing else 1.0, _time)


## The motion of WorkArms for what they are at, or "".
func work_motion() -> String:
	return pose if does == Does.WORKS and WorkArms.WORKS.has(pose) else ""


## Whether both arms swing by code on the way, on a body that stays the same in every step.
func swings_arms() -> bool:
	return false


## The motion of DeskWork for what they are at, or "". Spoken to they stay seated and let their hands rest.
func desk_motion() -> String:
	if not DeskWork.MOTIONS.has(pose):
		return ""
	if _desk and _desk.is_on() and does in [Does.WORKS, Does.STANDS, Does.LISTENS] and (is_talking() or is_chatting()):
		return "rests"
	return pose if does == Does.WORKS else ""


## All of them is drawn by DeskWork, on a chair or on the way up.
func _show_desk(is_else: bool, delta: float) -> bool:
	var motion := "" if is_else else desk_motion()
	if _desk == null:
		if motion == "":
			return false
		_desk = DeskWork.new(_body)
		add_child(_desk)
	facing = _desk.keeps_to(facing)
	_desk.go(motion)
	_desk.live(delta, is_shown() and not is_else)
	var look := FolkArms.look_of(data, key_of(data))
	if is_else or not _desk.show_on(look, data, key_of(data), facing, 0.0, stains):
		_desk.put_away()
		return false
	_body.texture = look.ahead
	_body.frame = DollArms.NOTHING
	if _torch:
		_torch.visible = false
	return true


## Somebody talks to them: at a wall they let it be and turn round.
func stand_still() -> void:
	super()
	if does == Does.WORKS and WallArms.MOTIONS_AT.has(pose):
		start(Does.STANDS)


## Up against a wall, see WallArms. `beats_for` says how far they are.
func _show_wall(is_else: bool, delta: float) -> bool:
	if is_else or does != Does.WORKS or not WallArms.MOTIONS_AT.has(pose):
		if _wall_arms:
			_wall_arms.put_away()
		return false
	if _wall_arms == null:
		_wall_arms = WallArms.new(_body)
		add_child(_wall_arms)
	_wall_arms.beat(_body, WallArms.look_of(data, key_of(data)), facing if facing else 1.0, pose, beats_for, delta)
	if _torch:
		_torch.visible = false
	return true


func _draw_blood() -> void:
	super()
	if brow <= 0.0 or _body.texture == null:
		return
	if _wall_arms and _wall_arms.visible:
		Brow.paint(_body, _wall_arms.brow, brow)
	elif _body.vframes == Wardrobe.ROWS and ArmedLook.has(_body.frame):
		Brow.paint(_body, Vector2i(ArmedLook.spot_in(_body.frame, Brow.UPRIGHT)) + Wardrobe.FRAME / 2, brow)


func clip_spot() -> Vector2:
	if _wait_look and _wait_look.visible:
		return _wait_look.chest()
	return _desk.chest() if _desk and _desk.visible else super()


func _show_work(is_else: bool, delta: float) -> void:
	is_else = _show_desk(is_else, delta) or is_else
	is_else = _show_wall(is_else, delta) or is_else
	is_else = _show_waiting(is_else and does != Does.SLEEPS and _game.medics.sits_for(self) < 0.0, delta) or is_else
	var motion := "" if is_else else work_motion()
	var swings := not is_else and motion == "" and does == Does.WALKS and swings_arms() and not _holds_wound and in_hand == "" and ArmedLook.has(_body.frame) and not (_torch and _torch.visible)
	var pulls := not is_else and tows != null and does == Does.WALKS and ArmedLook.has(_body.frame)
	if motion == "" and not swings and not pulls:
		if _work_arms:
			_work_arms.put_away()
		return
	if _work_arms == null:
		_work_arms = WorkArms.new(_body)
		add_child(_work_arms)
	var side := facing if facing else 1.0
	if motion:
		_work_arms.silenced = is_silenced()
		_work_arms.work(_body, WorkArms.look_of(data, key_of(data)), side, motion, _for, strap)
	elif pulls:
		_work_arms.tow(_body, FolkArms.look_of(data, key_of(data)), FolkArms.build_of(data), side, _way / STRIDES[_kind], tows.body.bagged if tows.body.bagged else "plastic", _game.undertaking.end_of(tows, x), delta)
	else:
		_work_arms.swing(_body, FolkArms.look_of(data, key_of(data)), FolkArms.build_of(data), side, _way / STRIDES[_kind], _kind == "run", delta)


func _work_picture() -> int:
	if work_motion() or DeskWork.MOTIONS.has(pose) or WallArms.MOTIONS_AT.has(pose): # the body and the arms are of WorkArms, DeskWork or WallArms
		return PICTURES.idle[0]
	if pose in ["hands_up", "cuffs"]: # the arms are HandsUp
		return PICTURES.idle[0] + int(_time * PICTURES.idle[2]) % 8
	if pose == "search":
		var turned := int(_for * 10.0)
		return TURNS_TO[0] + turned if turned < TURNS_TO[1] else RUMMAGES[0] + int(pingpong(_for * 3.0, RUMMAGES[1] - 0.01))
	if not POSES.has(pose):
		return super()
	var clip: Array = POSES[pose]
	if pose in ["kick", "beat", "tap"]:
		return clip[0] + int(_time * (7.0 if pose == "kick" else 5.0)) % clip[1]
	return clip[0] + mini(int(_for * 6.0), clip[1] - 1)


# --- a blade -----------------------------------------------------------------------------------------------------------

## Whether an argument with somebody has gone so far that they pull a knife. `anger` goes from 0 to 1. All the odds of that
## are here; ask it once for each argument.
func would_turn_on(other: Folk, anger: float) -> bool:
	return _would_dare(other) and randf() < RARELY * anger * anger * lerpf(0.1, 1.0, data.temper)


## The same for nothing but what the other one has on them, see TEMPTED.
func would_rob(other: Folk) -> bool:
	return _would_dare(other) and randf() < TEMPTED * data.temper * (1.15 - needs.levels.food)


func _would_dare(other: Folk) -> bool:
	if not _can_turn_on(other) or mind.opinions.of(other.id_of()) >= Opinions.LIKES or mind.nerve() < 0.3:
		return false
	var theirs := _game.alife.band_of(other).fit().filter(func(one: Folk) -> bool: return one.place == place).size()
	var ours := _game.alife.band_of(self).fit().filter(func(one: Folk) -> bool: return one.place == place).size()
	return not other.can_shoot() and theirs <= ours


## They see somebody they do not like, and nobody else is around. Twice a second is enough for that.
func _be_tempted(delta: float) -> void:
	_looks_in -= delta
	if _looks_in > 0.0:
		return
	_looks_in = 0.5
	if not has_blade() or not is_fit() or is_busy() or is_in_fight() or is_talking() or is_chatting() or can_shoot() or _game.squad.rescue.has(self) or mind.senses.has("player"):
		return
	var seen := _game.alife.everybody().filter(func(one: Soldier) -> bool: return one != self and one.is_out() and one.place == place and mind.senses.has(one.id_of()) and (not one is Folk or _game.alife.band_of(one) != _game.alife.band_of(self)))
	if seen.size() != 1 or not seen[0] is Civilian or absf(seen[0].x - x) > TEMPTED_WITHIN or seen[0].is_talking():
		return
	var id: String = seen[0].id_of()
	if _game.traces.now() - _tempted.get(id, -INF) < TEMPTED_AGAIN:
		return
	_tempted[id] = _game.traces.now()
	if would_rob(seen[0]):
		turn_on(seen[0], true)


func _can_turn_on(other: Folk) -> bool:
	return other != null and has_blade() and is_fit() and other.is_fit() and other.place == place and _game.alife.band_of(other) != _game.alife.band_of(self)


## They go for somebody with a knife, right now. False when they cannot.
func turn_on(other: Folk, for_food := false) -> bool:
	if not _can_turn_on(other):
		return false
	mind.opinions.remember("enraged", other.id_of())
	mind.senses.be_told(other.id_of(), other.place, other.x, 1.0)
	_game.alife.band_of(self).turns_on(other)
	_robs = other.id_of() if for_food else ""
	say((["Your bag! Give it to me!", "I need that more than you!", "The food! Now!"] if for_food else ["I warned you!", "I said it's mine!", "You had your chance!"]).pick_random(), "", 0.0)
	return true


func blade() -> String:
	for id: String in pack:
		if id in BLADES:
			return id
	return ""


## True once they have it in their hand. Whoever sees that knows what is coming.
func has_drawn(foe: Object = null) -> bool:
	if in_hand:
		return not (does == Does.WORKS and pose == "draws")
	in_hand = blade()
	_is_bloody = false
	_begin("draws")
	_game.sounds.play_from(place, "cloth", _game, x, 0.4)
	if foe is Folk and _game.alife.social.sees(foe, self) and foe.mind.opinions.of(id_of()) > Opinions.HATES:
		_game.alife.social.did(self, "pulled_knife", foe)
		if foe is Civilian:
			foe.freeze(self)
	return false


## The hands go up. Only somebody without a blade, and not everybody.
func freeze(before: Folk) -> void:
	if has_blade() or can_shoot() or not is_fit() or is_busy() or does == Does.SLEEPS or absf(before.x - x) > FREEZES_WITHIN or randf() > lerpf(FREEZES.x, FREEZES.y, mind.nerve()):
		return
	facing = signf(before.x - x) if before.x != x else facing
	say(["Easy! Easy!", "Okay! Okay, take it!", "Wait. Wait!"].pick_random(), "", 0.0)
	_begin("pleads")


func _begin(what: String) -> void:
	start(Does.WORKS)
	pose = what
	_for = 0.0


## At somebody within reach. It takes a moment until it hits, and they may be gone by then.
func stab(foe: Object) -> void:
	_since_shot = 0.0
	_strikes = foe
	_begin("stabs")


func is_busy() -> bool:
	return super() or does == Does.WORKS and pose in KNIFE_WORK


## Every frame: what their hands are at in a fight.
func _fight_on(delta: float) -> void:
	if in_hand and not is_in_fight():
		_calm += delta
		if _calm > CALMS_DOWN:
			in_hand = ""
	else:
		_calm = 0.0
	if does != Does.WORKS:
		_strikes = null
		return
	if not pose in KNIFE_WORK:
		return
	if pose == "stabs" and is_instance_valid(_strikes) and _strikes:
		_lunge(delta)
	elif pose == "stabs" and is_instance_valid(_holds) and _holds and _for >= KnifeArms.COMES_OUT:
		if _holds.does == Does.FLINCHES and _holds.place == place and randf() < lerpf(AGAIN.x, AGAIN.y, data.temper): # the other hand has not let go
			_strikes = _holds
			_holds._for = KnifeArms.HELD_AT
			_for = KnifeArms.AGAIN_FROM
		_holds = null
	elif pose == "shoves" and _for >= KnifeArms.PUSHES and is_instance_valid(_strikes) and _strikes is Folk:
		if _strikes.place == place and absf(_strikes.x - x) < MISSES_FROM:
			_strikes.be_shoved(x)
			_game.sounds.play_from(place, "soft", _game, x, 0.7)
		_strikes = null
	elif pose == "stares" and in_hand and _for >= KnifeArms.LETS_GO:
		_let_go()
	if _for >= KnifeArms.lasts(pose):
		pose = ""
		start(Does.STANDS)


func _lunge(delta: float) -> void:
	var foe: Object = _strikes
	var at := Alife.x_of(foe)
	var here := _game.alife.place_of(foe) == place
	if here and at != x:
		facing = signf(at - x)
		var level := _game.place_called(place)
		var to := clampf(at - facing * LUNGES_TO, level.walk_from, level.walk_to)
		x = move_toward(x, to, LUNGES * delta)
	if _for < KnifeArms.GOES_IN:
		return
	_strikes = null
	if not here or absf(at - x) > MISSES_FROM:
		return
	_is_bloody = true
	_game.sounds.play_from(place, "blade_in", _game, at, 0.8)
	if foe is Survivor:
		_game.be_shot(STABS * 0.6, x, "deep" if randf() < 0.3 else "cut")
	elif foe is Folk:
		foe.be_stabbed(x, STABS, self)
		_holds = foe
		if foe is Civilian and foe.is_out():
			foe.cries_out()
		if foe.does in [Does.FALLS, Does.DEAD]:
			_is_over = true
	elif foe is Soldier:
		_game.squad.hit_by_others(foe, STABS, x)


## Everybody on the floor hears that, and it does too.
func cries_out() -> void:
	say(["No! No!", "Help! Somebody!", "Get off me!"].pick_random() if does == Does.FLINCHES else ["Why...", "Please..."].pick_random(), "", 0.0)
	living().be_loud(self, CRIES if does == Does.FLINCHES else CRIES * 0.4)


## Once the worst is over some of those without a blade push the other one away before they run.
func _hits_back() -> void:
	var foe := _game.alife.who_is(_stabbed_by)
	_stabbed_by = ""
	if does != Does.STANDS or not foe is Folk or not foe.is_fit() or foe.place != place or absf(foe.x - x) > MISSES_FROM + 10.0 or has_blade() or randf() > lerpf(SHOVES.x, SHOVES.y, mind.nerve()):
		return
	facing = signf(foe.x - x) if foe.x != x else facing
	_strikes = foe
	_begin("shoves")


## A knife is good for one time. It falls beside whoever lies there, for anybody to find.
func _let_go() -> void:
	loses(in_hand)
	Stash.drop(_game.place_called(place), Item.new(in_hand), x + facing * 14.0)
	in_hand = ""
	var other := _game.alife.who_is(_robs) as Civilian if _robs else null
	_robs = ""
	if other and other.place == place:
		while other.a_meal(): # what it was all about
			var meal := other.a_meal()
			other.loses(meal)
			gets(meal)


## All of them, a few steps away. What was in a gun goes with it.
func throws_weapons() -> void:
	var all := pack.filter(func(id: String) -> bool: return id in BLADES)
	if has_gun():
		all.append(gun_code(kit.rounds))
		data.gun = ""
	in_hand = ""
	pose = ""
	for id: String in all:
		loses(id)
		Stash.drop(_game.place_called(place), Item.new(id), x + facing * THROWN)
	if all:
		_game.sounds.play_from(place, "bang_metal", _game, x, 0.15)


## Told to, by somebody with a gun.
func drops_blade() -> void:
	var had := in_hand
	in_hand = ""
	pose = ""
	_strikes = null
	_robs = ""
	loses(had)
	Stash.drop(_game.place_called(place), Item.new(had), x + facing * 14.0)
	_game.sounds.play_from(place, "bang_metal", _game, x, 0.15)
	start(Does.STANDS)


func be_stabbed(from_x: float, hurts: float, by: Object) -> void:
	super(from_x, hurts, by)
	pose = ""
	_stabbed_by = Alife.id_of(by)


func _knife_motion() -> Array:
	if does == Does.WORKS and pose in KNIFE_WORK:
		return [pose, _for]
	if in_hand and does == Does.STANDS:
		return ["guards", _time]
	return super()


# --- the survivor -----------------------------------------------------------------------------------------------------

func talk() -> Dictionary:
	return CivilianTalk.tree(self)


func words() -> Dictionary:
	var all := super().merged(CivilianTalk.words(self), true)
	var lost := _game.alife.family.sought_by_me()
	all.merge({lost_girl = VanceFamily.first_name(lost) if lost else "", saw_her = _game.alife.family.tells_of(self, lost) if lost else ""})
	if _game.squad.rescue.has(self):
		all.hello = "I'm with the soldiers now. They fly me out, if my blood is clean." if not _game.squad.rescue.with[id_of()].clean else "I'm clean. They're flying me out."
	return all


# --- told to go away, see Threat ---

## Garret has told me about a daughter who is still out there.
func am_i_after_her() -> bool:
	return _game.alife.family.sought_by_me() != ""


func can_be_threatened() -> bool:
	return prompt() == "Talk" and living() != null and not _game.squad.rescue.has(self)


## Whoever hates the survivor for it gets no nicer.
func threaten(game: Game) -> void:
	look_at_survivor()
	_shown = Threat.in_view(game)
	var dialogue := Dialogue.new(CivilianTalk.THREAT, self)
	if not Conversation.open(game, global_position, called, dialogue.step, self):
		return
	_is_threatened = true
	memory.met = true
	if sees_weapon():
		_takes_offence("held_up")


func is_threatened_now() -> bool:
	return _is_threatened


func sees_weapon() -> bool:
	return _shown != Threat.Weapon.NONE


## With a weapon before them and none of their own the hands go up, until the talk is over.
func is_held_up() -> bool:
	return sees_weapon() and Threat.their_weapon(self) == Threat.Weapon.NONE


func can_be_shown() -> bool:
	return not sees_weapon() and Threat.best(_game) != null


func is_shown_weapon() -> void:
	_shown = Threat.show(_game)
	_takes_offence("held_up")


func is_told_off_floor() -> String:
	return _is_told(true)


func is_told_out() -> String:
	return _is_told(false)


## Returns how they take it, one of the nodes of CivilianTalk.THREAT.
func _is_told(whole_floor: bool) -> String:
	_game.be_heard(_game.survivor.position, Threat.LOUD)
	_game.alife.noise(place, _game.survivor.world_x, Threat.LOUD, _game.survivor)
	if not sees_weapon():
		_takes_offence("threatened")
	var now := _game.traces.now()
	var refused: Dictionary = memory.get("said_no", {})
	memory.said_no_twice = not refused.is_empty() and refused.shown >= _shown and now - refused.at < Threat.MEANS_IT
	if memory.said_no_twice or randf() >= Threat.chance(self, _shown):
		if not memory.said_no_twice:
			memory.said_no = {at = now, shown = _shown}
		return _refuses()
	if not _keeps_away(whole_floor, Threat.stays_away(_shown)):
		return "no_way"
	memory.erase("said_no")
	var loses_home := living().band.home != "" and mind.keep_out.bars(living().home_path())
	if loses_home:
		_game.alife.social.did(_game.survivor, "driven_out", self)
		if randf() < Threat.ASKS_TO_PACK and not living().is_robbing():
			return "asks_to_pack"
	living().is_sent_away()
	return "goes"


## In somebody else's home nobody argues for long. Whoever came with a weapon may.
func is_yelled_out() -> void:
	var life := living()
	if life == null or _game.squad.rescue.has(self):
		say("I'm with the soldiers. Ask them.", "", 0.0)
		return
	look_at_survivor()
	var now := _game.traces.now()
	var stays: bool = now - memory.get("stays_at", -INF) < Threat.MEANS_IT or randf() >= (Threat.GUEST if Threat.their_weapon(self) == Threat.Weapon.NONE else Threat.GUEST_ARMED)
	if stays:
		memory.stays_at = memory.get("stays_at", now) if now - memory.get("stays_at", -INF) < Threat.MEANS_IT else now
		say(CopTalk.theirs(CivilianTalk.STAYS_IN.pick_random(), self, _game), "", 0.0)
		return
	mind.opinions.remember("slight", "player")
	mind.keep_out.stay_out_of(place, "player", Threat.GUEST_STAYS_AWAY)
	say(CopTalk.theirs(CivilianTalk.YELLED_OUT.pick_random(), self, _game), "", 0.0)
	life.is_sent_away()


func _refuses() -> String:
	if not sees_weapon() or is_held_up() or living().is_guest():
		return "stays"
	if mind.nerve() + data.temper < Threat.DRAWS:
		return "stays_armed"
	mind.opinions.remember("cornered", "player")
	return "fights"


## From now on, and so does everybody with them. False when there is no way out.
func _keeps_away(whole_floor: bool, hours: float) -> bool:
	var before := mind.keep_out.to_save()
	_stay_away(self, whole_floor, hours)
	if DeedsOfLeaving.Leave.way_out(living(), self).is_empty():
		mind.keep_out.from_save(before)
		return false
	for other: Folk in living().band.fit(): # they go together
		if other != self and other.place == place:
			_stay_away(other, whole_floor, hours)
	return true


## They were only asked, and said yes: see Requests. False when they cannot get away from here.
func goes_away(whole_floor: bool, hours: float, may_take_things: bool) -> bool:
	if not _keeps_away(whole_floor, hours):
		return false
	living().is_sent_away(may_take_things)
	return true


func _stay_away(who: Folk, whole_floor: bool, hours: float) -> void:
	if whole_floor:
		who.mind.keep_out.stay_off_floor(_game.building.floor_of(place), "player", hours)
	else:
		who.mind.keep_out.stay_out_of(place, "player", hours)


## Once for each time they are threatened, however long it goes on.
func _takes_offence(what: String) -> void:
	if memory.get("took", "") != what or _game.traces.now() - memory.get("took_at", -INF) > 0.5:
		memory.took = what
		memory.took_at = _game.traces.now()
		_game.alife.social.did(_game.survivor, what, self)


func may_pack() -> void:
	mind.opinions.remember("let_pack", "player")
	living().is_sent_away(true)


func may_not_pack() -> void:
	living().is_sent_away()


func is_robber() -> bool:
	return living() != null and Living.WAYS[living().way].get("robs", false)


func living() -> Living:
	var band := _game.alife.band_of(self)
	return band.living if band else null


func is_robbing_me() -> bool:
	return living() != null and living().job.get("deed", "") == "rob" and living().job.get("who", "") == "player"


## What the survivor could hand over, or "".
func _their_food() -> String:
	for id: String in ["noodles", "open_beans", "beans", "hot_noodles", "hot_beans", "mre", "burnt_food"]:
		if _game.inventory.has(id):
			return id
	return ""


func player_has_food() -> bool:
	return _their_food() != ""


func player_has_water() -> bool:
	return _game.inventory.has("water")


func has_to_give() -> bool:
	return thing_to_give() != ""


func can_spare() -> bool:
	return kit.rations >= 2 and not is_robber() and has_not_shared()


func thing_to_give() -> String:
	for id: String in GIVES:
		if id in pack and not (id == "lockpick" and data.picks):
			return id
	return ""


# --- a guest of the survivor, see Requests and DeedsOfPeople.Guest ---

func can_come_in() -> bool:
	return not _game.is_locked(Flats.HOME)


func is_let_in() -> void:
	memory.let_in = true


func is_turned_away() -> void:
	memory.erase("invited")
	mind.opinions.remember("stood_up", "player")


func likes_me() -> bool:
	return mind.opinions.of("player") >= Opinions.LIKES


## They are a medic, and I need one.
func may_look_at_me() -> bool:
	return Medics.is_medic(self) and _game.medics.is_survivor_hurt(self)


func looks_at_me() -> String:
	return _game.medics.answer_of(self)


func is_no_friend() -> bool:
	return not likes_me()


## They walked along with the survivor and could not keep up, see Partners.
func loses_partner() -> void:
	say(OrdersTalk.LOST_ME.pick_random(), "", 0.0)


func can_ask_after() -> bool:
	return _game.alife.social.can_ask(self)


func ask_after() -> void:
	var kind := _game.alife.social.ask_after(self)
	var thinks := _game.alife.thoughts.answer(self) if kind != "insult" else ""
	memory.answer = thinks if thinks else SocialTalk.asked(_game, self, kind)


# --- trading ---

## Out of the bag: everything but the last meal, the last bottle, what they work on, and a robber's blade.
func to_trade() -> Array:
	var all := pack.duplicate()
	all.erase(a_meal())
	all.erase("water")
	return all.filter(func(code: String) -> bool:
		var id := code.get_slice(":", 0)
		return not (id in Plugs.PARTS and living() and (living().needs_plug or living().needs_scrap)) and not (id in BLADES and is_robber()))


func is_fit_to_trade_with_others() -> bool:
	return super() and not is_robber()


func has_use_for(id: String, more := 0) -> bool:
	if id in FOOD or id == "water" or id in Trading.CURES and needs.levels.health < Barter.HURT:
		return true
	if id in Plugs.PARTS and could_use_plug():
		return _wants_part(id, more)
	if id in Toolbox.ITEMS:
		return Toolbox.uses(self) == 0 and more == 0
	if id == "cigarettes":
		return is_smoker() and pack.count(id) + more < 2
	if data.medic and FOR_MEDICS.has(id):
		return pack.count(id) + more < FOR_MEDICS[id]
	if GLAD_OF.has(id):
		return pack.count(id) + more < GLAD_OF[id]
	return USEFUL.has(id) and (owns_blades() if id in BLADES else pack.count(id)) + more < USEFUL[id]


func is_smoker() -> bool:
	return absi(hash(id_of() + "smokes")) % 100 < SMOKERS * 100.0


func owns_blades() -> int:
	return pack.filter(func(id: String) -> bool: return id in BLADES).size()


func parts_with(code: String, many := 1) -> void:
	if not loses(code):
		return
	var had := Item.new(code)
	if many < had.count:
		gets("%s:%d" % [had.id, had.count - many])


func is_given(item: Item) -> String:
	var code := item.code()
	gets("beans" if item.id == "burnt_food" else item.id if code == Item.new(item.id).code() else code) # plain, as they count what they have
	return ""


func owns(kind: String) -> int:
	return pack.filter(func(code: String) -> bool: return Trading.kind_of(code.get_slice(":", 0)) == kind).size()


## Rude, and they will remember it.
func be_slighted() -> void:
	mind.opinions.remember("slight", "player")


func can_be_let_in() -> bool:
	return memory.met and living() != null and place == living().home_path() and _game.is_locked(living().band.home)


## Through the door they only have a voice to go by. Whoever knows that faces lie needs to be sure.
func let_in() -> String:
	var likes := mind.opinions.of("player")
	if _game.favors.is_hosting(self) and _game.alife.social.open_for_player(self, at_door):
		return "opens"
	if likes >= Opinions.LIKES and likes < Opinions.TRUSTS and mind.knows_that("faces"):
		return "wary"
	return "opens" if likes >= Opinions.LIKES and _game.alife.social.open_for_player(self, at_door) else "stays_shut"


## Whether they tell the survivor something that is not true about where it is. Not everybody does that, even in anger.
func lies_to_me() -> bool:
	return mind.opinions.of("player") <= -10.0 and data.temper > 0.35


## The survivor gives them something to eat.
func take_food() -> String:
	var id := _their_food()
	if id == "":
		return ""
	_game.inventory.use_up(id)
	gets("beans" if id == "burnt_food" else id)
	_game.alife.social.did(_game.survivor, "fed", self)
	_game.favors.was_given(self, "food")
	_game.needs.take({"sanity": 0.04})
	if is_robbing_me():
		living().job.paid = true
		return "paid"
	var back := thing_to_give()
	if back:
		loses(back)
		hand_over(back)
		return "thanks_with"
	return "thanks"


func take_water() -> String:
	if not player_has_water():
		return ""
	_game.inventory.use_up("water")
	gets("water")
	_game.alife.social.did(_game.survivor, "watered", self)
	_game.favors.was_given(self, "water")
	return "thanks"


func player_has_bandage() -> bool:
	return _game.inventory.has("bandage")


## They put it on themselves, see `run`.
func take_bandage() -> String:
	if not player_has_bandage():
		return ""
	_game.inventory.use_up("bandage")
	gets("bandage")
	_game.alife.social.did(_game.survivor, "treated", self)
	_game.favors.was_given(self, "bandage")
	return "thanks"


func share_food() -> String:
	var likes := mind.opinions.of("player")
	if not can_spare() or likes < 0.0 or likes < Opinions.LIKES and randf() > 0.35:
		return "no_food"
	var id := a_meal()
	loses(id)
	memory.shared_on = _game.clock.day
	hand_over(id)
	return "shares"


## Once, and every day for those whom they like.
func has_not_shared() -> bool:
	return memory.get("shared_on", 0) != _game.clock.day and (likes_me() or not memory.has("shared_on"))


## Through the door, without seeing each other.
func feed_through_door() -> void:
	take_food()
	memory.was_fed = true


## They only wanted to talk to somebody, and I did.
func hear_out() -> void:
	memory.was_heard = true
	mind.opinions.remember("kind", "player")
	_game.alife.company.talked(self, _game.survivor, "kind")


func send_away() -> void:
	memory.sent_away = true
	memory.was_heard = true
	mind.opinions.remember("refused", "player")


## What good words do to somebody who has lost their mind.
func calm_down() -> void:
	_game.alife.madness.calms(self)


func refuse_them() -> void:
	if is_robbing_me():
		living().job.refused = true


## Into the pockets, or on the floor in front of them.
func hand_over(id: String) -> void:
	memory.gave = Item.new(id).title().to_lower()
	if not _game.inventory.take([Item.new(id)], 0):
		Stash.drop(_game.place_called(place), Item.new(id), x + facing * 24.0)


# --- keeping them -----------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return super().merged({gun = data.gun, pack = pack.duplicate(), anxiety = anxiety, talked_at = maxf(talked_at, -999.0), brow = brow})


func from_save(kept: Dictionary) -> void:
	super(kept)
	pack = kept.get("pack", pack).duplicate()
	if uses_found_guns():
		data.gun = kept.get("gun", data.gun)
	if has_gun():
		burst_every = GUNS[data.gun].every
		reloads_for = GUNS[data.gun].reloads
	anxiety = kept.get("anxiety", anxiety)
	talked_at = kept.get("talked_at", talked_at)
	brow = kept.get("brow", 0.0)
	counts()
