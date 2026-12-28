class_name Folk
extends Soldier
## Somebody who lives in the building, or came into it: a person with a home, needs, a gun or none, and a mind of their own.
## Who they are is data, one entry under "people" in maps/factions.json or in a map (see DATA). None are in the game by
## themselves. What several of them do together is decided in Band, and what they perceive comes through Alife.
##
## They are Soldiers only in what a body can do: standing, walking, aiming, falling, lying there. Orders come from nobody.

## What an entry can say, and what counts when it does not.
const DATA := {
	id = "", name = "Somebody", faction = "survivors",
	## Clothes: those of a career (see Careers), or by slot in `wears`. There `looks` is a face of Wardrobe.LOOKS and a skin.
	## `body` is "old" (Wardrobe.BUILDS), or empty for an ordinary man or woman.
	career = "unemployed", woman = false, wears = {}, beard = 0, body = "",
	## Where they live, by its short name, and who they go about with: everybody with the same word.
	home = "", band = "",
	## "holds" stays at home and guards it, "roams" walks the halls, "loots" searches one flat after the other, "hunts" goes
	## after those that its faction hates, as far as it knows where they are. Or one of the ways of Living.WAYS, for people who
	## look for food, drink, board up doors, move, beg or rob.
	does = "holds",
	gun = "", rounds = 6, rations = 2, water = 2, light = true, vest = false,
	## Whether they can heal others, see Medics.
	medic = false,
	## From 0 to 1: how much it takes until they run, how well they shoot, how quietly they go, and how much they want to know.
	brave = 0.5, aim = 0.5, careful = 0.5, curious = 0.5,
	## From 0 to 1: how much noise they make without need, and how soon they turn on others. And how much they eat and drink,
	## compared to the survivor. Only for those who live in one of the ways of Living.
	loud = 0.6, temper = 0.3, eats = Person.A_DAY,
	## Whether they know how to pick a lock. Each lock takes one of the lockpicks they carry.
	picks = false,
	## Whether they care for light and power at all. The others leave that to somebody else.
	cares = true,
	## What they did before all this, in a few words.
	work = "",
	## From 1 to 5: how well they read tracks, see Stats.
	intelligence = 2,
	## The day they come, and what they know from the beginning (Mind.LESSONS).
	day = 1, knows = [], sleeps = [23.0, 6.5],
	## What they say, besides what they have seen and heard. Empty is fine.
	lines = [],
}
## By gun of Guns.ALL: its line in Bullets.GUNS, how many bullets leave at once, seconds between two pulls and for loading, and
## its sound. `carries`: they have it in their hands on the way too, and not in a holster.
const GUNS := {
	"p12": {name = "handgun", holds = 12, many = 1, every = 0.9, reloads = 3.4, sound = "p12_shot", item = "p12", rounds = "bullets_45", carries = false},
	"shotgun": {name = "shotgun", holds = 8, many = 8, every = 1.3, reloads = 5.0, sound = "shotgun_shot", item = "shotgun", rounds = "shells_12", carries = true},
}
## What it was called in older maps and saved games.
const OLD_GUNS := {"colt": "p12"}
## Without a vest a bullet does so many times more.
const BARE := 1.6
const FALLS_AT := 0.28
const PICTURES := {"idle": [0, 8, 4.0], "walk": [13, 16, 0.0], "run": [63, 7, 0.0], "crouch": [77, 3, 6.0], "sneak": [80, 8, 0.0], "raise": [129, 3, 6.0]}
const STRIDES := {"walk": 63.0, "run": 150.0, "sneak": 56.0}
const LOOK := "folk:"
## What a light that points at the ceiling leaves for the hall, and how far.
const OFF_CEILING := 0.5
const CEILING_REACHES := 240.0
const HEALS := 0.012
## So fast somebody stumbles back.
const STUMBLES := 62.0
const STABBED_AT := Vector3(0.6, 0.41, 3.6)
## With more health than this nobody holds their wound any more.
const WELL_AGAIN := 0.75
## With less blood than this, somebody whose health is used up dies of it.
const BLEEDS_TO_DEATH := 0.45
## Sanity that an hour of sleep gives back.
const SLEEP_CALMS := 0.05
## How often somebody who lies there alone does not get up again.
const BLEEDS_OUT := 0.5
## Whoever lay there already when they were shot goes on from this part of a fall.
const ROLLS_FROM := 0.75

## Hours that went by and are not counted yet, see Alife.TURNS.
var waits_for := 0.0
var data := {}
## Hours since the first day until they come. INF once they are dead.
var comes_at := 0.0
## The door through which somebody talks to them.
var at_door: Node2D
## Shown over them for a moment.
var says := ""
var _says_for := 0.0
## Hours until they say the same kind of thing again.
var _said := {}
var _kind := "walk"
var _sneaks := false
## Their arms while they have a gun in their hands.
var _arms: FolkArms
## Their arms in a fight with a knife, see KnifeArms.
## The door that they are shooting open, see DeedsOfBreach.
var breaching: DoorBreach
var _breach_look: BreachLook
var _knife_arms: KnifeArms
## The blade in their hand, or "", and whether it has been in somebody.
var in_hand := ""
var _is_bloody := false
## They flinch or fall because of a blade, or because somebody pushed them: a motion of KnifeArms, or "".
var _reels := ""
## How they pass the time where the soldiers look after them, one of WaitingPlaces.HOW, or "".
var waits_how := ""
## They have been stabbed and hold a hand on it until they are well again.
var _holds_wound := false
## A knife brought them down, and they bleed to death, or null.
var dying: BleedingOut
## Them while they fall and lie there wounded.
var _fall: ShotFall
## And with a flashlight in one of them.
var _torch: FolkTorch
var _shone_with := []
## How they give themselves up, and their handcuffs.
var yields: Surrender
## Over them while they sleep in a bed, see InBed.
var _blanket: Sprite2D

static var _dressed := {}


## Theirs is in `data`, not in Cast.
func _get_ready() -> void:
	pass


func _init() -> void:
	yields = Surrender.new(_body)
	add_child(yields)
	full = {rounds = 0, magazines = 0, flashbangs = 0, rations = 2, water = 2, battery = 1.0}


func set_up(game: Game, about: Dictionary) -> void:
	data = DATA.merged(about, true)
	data.gun = OLD_GUNS.get(data.gun, data.gun)
	setup(game, game.squad, data.name, data.id)
	faction = data.faction
	full = {rounds = int(data.rounds) if data.gun else 0, magazines = 2 if data.gun else 0, flashbangs = 0, rations = int(data.rations), water = int(data.water), battery = 1.0}
	kit = full.duplicate()
	burst = 1
	if has_gun():
		burst_every = GUNS[data.gun].every
		reloads_for = GUNS[data.gun].reloads
	schedule = [[data.sleeps[0], data.sleeps[1], "sleep"]]
	mind = Mind.new(game, self)
	mind.brave = data.brave
	_body.hframes = Wardrobe.COLUMNS
	_body.vframes = Wardrobe.ROWS
	does = Does.ABOARD


func id_of() -> String:
	return data.id


func is_out() -> bool:
	return place != "" and super()


func has_gun() -> bool:
	return GUNS.has(data.gun)


## Their gun has a silencer on (`silenced` in their entry).
func is_silenced() -> bool:
	return has_gun() and data.get("silenced", false) and Guns.ALL[data.gun].has("silenced")


## The gun as an item, with so many rounds in it.
func gun_code(rounds: int) -> String:
	return "%s:%d%s" % [GUNS[data.gun].item, rounds, Item.SILENCED if is_silenced() else ""]


## What everybody hears of a shot of theirs, the survivor and the Mimic too. For the others see Bullets.fire.
func sound_shot() -> void:
	var loud := Squad.SHOT_LOUD
	if is_silenced():
		loud = Guns.SILENCED_LOUD
		_game.sounds.play_from(place, Guns.ALL[data.gun].silenced, _game, x, Guns.SILENCED_SOUNDS)
	else:
		_game.sounds.play_shot(place, GUNS[data.gun].sound, _game, x)
	_game.hint_from(place, x, loud)
	_game.mimic.hear_people(place, x, loud, id_of())


## In their hands, for all to see.
func shows_gun() -> bool:
	return _has_out(does) or draws_for_light() and has_gun() and gun_light_on and does in [Does.STANDS, Does.WALKS, Does.GUARDS]


## Whether they draw a pistol that they could leave in its holster, only for the light below its barrel.
func draws_for_light() -> bool:
	return data.get("gun_light", false)


func _has_out(what: Does) -> bool:
	return has_gun() and (what in [Does.AIMS, Does.SHOOTS, Does.RELOADS] or GUNS[data.gun].carries and what in [Does.STANDS, Does.WALKS, Does.GUARDS])


## How bright its light makes a spot in their place, from 0 to 1. A gun carried upwards lights the ceiling, and only what
## comes back from there falls on the hall.
func light_on(at: float) -> float:
	if not gun_light_on or (at - x) * facing <= 0.0:
		return 0.0
	if is_light_up():
		return OFF_CEILING if absf(at - x) < CEILING_REACHES else 0.0
	return 1.0 if absf(at - x) < Squad.LIGHT_REACHES * light_far() else 0.0


func is_light_up() -> bool:
	return shows_gun() and FolkArms.points_up(data.gun) and does in [Does.STANDS, Does.WALKS]


func can_shoot() -> bool:
	return has_gun() and not out_of_ammo()


## Shells that are on their way in count as well.
func out_of_ammo() -> bool:
	return super() and kit.get("loose", 0) <= 0


func fire() -> bool:
	if kit.rounds < burst and kit.get("loose", 0) > 0: # interrupted
		start(Does.RELOADS)
		return false
	if not super():
		return false
	if is_silenced():
		_blaze = Guns.SILENCED_GLOWS
	return true


## The next magazine.
func _loads() -> void:
	kit.magazines -= 1
	kit.rounds = GUNS[data.gun].holds


## One shell after the other. The first one opens the last box.
func _load_shell(delta: float) -> void:
	var before := floori((_for - delta - Pistol.FILL.out) / Pistol.FILL.each)
	if _for < Pistol.FILL.out or floori((_for - Pistol.FILL.out) / Pistol.FILL.each) == maxi(before, 0):
		return
	if kit.get("loose", 0) <= 0 and kit.magazines > 0:
		kit.magazines -= 1
		kit.loose = GUNS[data.gun].holds
	if kit.get("loose", 0) > 0:
		kit.loose -= 1
		kit.rounds += 1
		_game.sounds.play_from(place, Guns.ALL[data.gun].loads, _game, x, 0.45)
	if kit.rounds >= GUNS[data.gun].holds or kit.get("loose", 0) <= 0:
		_game.sounds.play_from(place, Guns.ALL[data.gun].cocks, _game, x, 0.6)
		start(Does.AIMS)


## Runs at this moment, which nobody misses who sees it.
func is_running() -> bool:
	return does == Does.WALKS and _kind == "run"


## Up and with free hands.
func is_fit() -> bool:
	return is_awake() and not does in [Does.HELD, Does.FALLS, Does.DOWN]


func is_in_fight() -> bool:
	var band := _game.alife.band_of(self)
	return band != null and band.wants in [Band.Wants.FIGHT, Band.Wants.FLEE]


## They do not kneel in a corner when something is about, see VanceMan.
func stands_tall() -> bool:
	return false


## Whether no noise gets them out of where they are, see Runaway.
func stays_inside() -> bool:
	return false


func is_child() -> bool:
	return false


## Has papers for the gun, and nobody sees a danger in them because of it: the night guard and those who guard the Vances.
func is_licensed() -> bool:
	return false


func is_busy() -> bool:
	return does in [Does.HELD, Does.FALLS, Does.DOWN, Does.FLINCHES, Does.RELOADS]


# --- what the soldiers have orders for ---------------------------------------------------------------------------------

## Whoever wears the survivor's clothes gets below a fallen ceiling like the survivor.
static func low_picture(down: float, way: float) -> int:
	if down < 1.0:
		return PICTURES.crouch[0] + int(down * 3.0)
	return PICTURES.sneak[0] + posmod(int(way / STRIDES.sneak * PICTURES.sneak[1]), PICTURES.sneak[1])


func _is_heard_by_mimic() -> bool:
	return true


func _step_loudness(speed: float) -> float:
	if _sneaks:
		return 0.1
	return super(speed) * lerpf(1.1, 0.7, data.careful)


func _show_walk(speed: float) -> void:
	start(Does.WALKS)
	_kind = "run" if speed == RUNS else ("sneak" if _sneaks else "walk")


## Nobody walks on their knees, and with the hands on the back it is slower.
func walk_to(to: float, speed: float, delta: float) -> bool:
	if yields.is_down():
		return false
	return super(to, speed * (Surrender.PACE if yields.cuffed else 1.0), delta)


func _nearer_for() -> float:
	return roundf(Corpse.NEARER.x * yields.how_low())


## One step towards a spot in the place where they are. With `quietly` they keep low and take longer.
func go(to: float, speed: float, delta: float, quietly := false) -> bool:
	if yields.is_down():
		return false
	_sneaks = quietly and speed != RUNS
	if absf(to - x) > 1.5:
		Walking.open_ahead(_game, place, x, signf(to - x))
	return walk_to(to, speed * (0.6 if _sneaks else 1.0), delta)


func pass_time(hours: float) -> void:
	if dying:
		dying.pass_time(hours)
		return
	mind.trauma.pass_time(hours)
	needs.dread = 0.5
	_minds_the_dark()
	needs.asleep = does == Does.SLEEPS
	if needs.asleep and is_out():
		_game.traces.sleeps(place, x, id_of())
	needs.pass_time(hours)
	if does == Does.SLEEPS:
		_add("rest", (SLEEP * mind.trauma.sleeps_well() + 1.0 / Needs.ALL.rest.lasts) * hours)
		_add("sanity", SLEEP_CALMS * hours * mind.trauma.sleeps_well())
	needs.recover(HEALS * hours * (4.0 if does == Does.SLEEPS else 1.0))
	if is_out() and needs.levels.blood < BLEEDS_TO_DEATH and needs.levels.health <= Needs.LEAST_HEALTH:
		_game.alife.lose(self, null)


func live(delta: float) -> void:
	if does == Does.DEAD:
		return
	_time += delta
	_for += delta
	_since_shot += delta
	_says_for = maxf(0.0, _says_for - delta)
	_blaze = move_toward(_blaze, 0.0, delta * 1.6)
	facing = yields.keeps_to(facing)
	yields.live(delta, is_shown())
	match does:
		Does.RELOADS:
			if Guns.ALL[data.gun].has("cycle"):
				_load_shell(delta)
			elif _for >= reloads_for:
				_loads()
				start(Does.AIMS)
		Does.EATS:
			if _for >= MEAL:
				eat()
				start(Does.STANDS)
		Does.DRINKS:
			if _for >= SIP:
				drink()
				start(Does.STANDS)
		Does.FLINCHES:
			_stumble(delta)
			if _for >= (FLINCHES_FOR if _reels == "" else KnifeArms.lasts(_reels)):
				_reels = ""
				start(Does.STANDS)
		Does.FALLS:
			if _for >= (FALLS_FOR if _reels == "" else KnifeArms.LIES) and _then.is_valid():
				var then := _then
				_then = Callable()
				_reels = ""
				then.call()
		Does.DOWN when dying:
			dying.live(delta)
		Does.DOWN:
			comes_to -= delta
			if comes_to <= 0.0 and not _is_looked_after() and randf() < BLEEDS_OUT:
				_game.alife.lose(self, null)
			elif comes_to <= 0.0:
				needs.levels.health = maxf(needs.levels.health, FALLS_AT + 0.05)
				start(Does.STANDS)


func _is_looked_after() -> bool:
	return _game.alife.band_of(self).fit().any(func(one: Folk) -> bool: return one.place == place)


## Whether they shine a light in front of them.
func set_light(on: bool) -> void:
	gun_light_on = on and data.light and is_awake()


## See Person.mask.
func mask() -> String:
	var wears := _wears()
	return "gas_mask" if wears.has("armed") and not memory.get("mask_gone", false) else wears.get("face", "") # the one of a uniform is as good


func lose_mask() -> void:
	memory.mask_gone = true
	put_on_mask("")


func put_on_mask(id: String) -> void:
	var wears := _wears().duplicate()
	if id:
		wears.face = id
	else:
		wears.erase("face")
	data.wears = wears


func _wears() -> Dictionary:
	var wears: Dictionary = data.wears if data.get("wears", {}) else Wardrobe.worn_by(data.career if Careers.ALL.has(data.career) else "unemployed", "", {})
	return Wardrobe.OUTFITS.get(wears.get("top", ""), wears)


# --- being hurt ---------------------------------------------------------------------------------------------------------

## A bullet, from whoever fired it.
func be_shot(from_x: float, hurts: float, by: Object) -> void:
	if not is_out() or _game.parasites.crushes(self):
		return
	var takes := hurts * (1.0 if data.vest else BARE)
	needs.levels.health -= takes
	needs.wound(takes)
	be_struck(from_x)
	_game.alife.was_hurt(self, by)
	if needs.levels.health <= 0.0 or does == Does.DOWN:
		_game.alife.lose(self, by)
	elif needs.levels.health < FALLS_AT and is_awake():
		bring_down()


## A blade, from whoever stands right in front of them. Nobody drops dead of that: they go down, and bleed to death there.
func be_stabbed(from_x: float, hurts: float, by: Object) -> void:
	if not is_out() or _game.parasites.crushes(self) or does in [Does.DOWN, Does.FALLS]:
		return
	facing = signf(from_x - x) if from_x != x else facing
	var takes := hurts * (1.0 if data.vest else BARE)
	needs.levels.health -= takes
	needs.wound(takes)
	if stains.size() < Blood.MOST: # where the hand is pressed on it
		stains.append(STABBED_AT)
	be_struck(from_x)
	if does == Does.FLINCHES:
		_reels = "is_stabbed"
		_for = 0.0
	_holds_wound = true
	_game.alife.was_hurt(self, by)
	if needs.levels.health < FALLS_AT:
		_go_down()
		bring_down()
		dying = BleedingOut.new(self, _game)


func is_limping() -> bool:
	return _holds_wound or super()


func _go_down() -> void:
	kneels = false
	_reels = "goes_down"


## Where nobody saw the fight: they already lie there.
func lie_bleeding(x_there: float) -> void:
	x = x_there
	needs.levels.health = minf(needs.levels.health, FALLS_AT)
	stains.append(STABBED_AT)
	_holds_wound = true
	dying = BleedingOut.new(self, _game)
	start(Does.DOWN)
	_game.bullets.scars.pool(place, x)


## Slowly, from the floor. Whoever gets up is no longer dying.
func get_up() -> void:
	start(Does.FLINCHES)
	_reels = "gets_up"
	_for = 0.0


func start(what: Does) -> void:
	super(what)
	if does in [Does.FALLS, Does.DOWN] and yields.is_down(): # rolled over from there
		if does == Does.FALLS and _reels == "":
			_for = FALLS_FOR * ROLLS_FROM
		yields.set_at_once(Surrender.Pose.STANDS)
	if _reels != "goes_down": # a bullet in the middle of it
		_reels = ""
	if dying and not does in [Does.DOWN, Does.FALLS]:
		dying = null


## Pushed away, a few steps back.
func be_shoved(from_x: float) -> void:
	if not is_fit():
		return
	facing = signf(from_x - x) if from_x != x else facing
	start(Does.FLINCHES)
	_reels = "is_shoved"
	_for = 0.0


func _stumble(delta: float) -> void:
	var when: Vector2 = KnifeArms.STUMBLES.get(_reels, Vector2.ZERO)
	if _for > when.x and _for < when.y and room_behind() > 8.0:
		x -= facing * STUMBLES * delta


## They lie there and cannot do anything until somebody helps, or until they get up by themselves.
func bring_down(seconds := 90.0) -> void:
	if does in [Does.DOWN, Does.FALLS, Does.DEAD]:
		return
	comes_to = seconds
	kneels = false
	needs.levels.health = clampf(needs.levels.health, Needs.LEAST_HEALTH, FALLS_AT)
	fall(func() -> void: start(Does.DOWN))


# --- talking -----------------------------------------------------------------------------------------------------------

func say(line: String, kind := "", every := 0.1) -> void:
	var now := _game.traces.now()
	if kind and now - _said.get(kind, -INF) < every:
		return
	_said[kind] = now
	says = line
	_says_for = 4.0
	_game.speech.say(line, self, Speech.loud_of(line) if kind != "hides" else Speech.LOW)


func voice() -> float:
	return data.loud


func keeps_voice_down() -> bool:
	var band := _game.alife.band_of(self)
	return band != null and band.wants == Band.Wants.HIDE


func prompt() -> String:
	if dying and is_shown() and does == Does.DOWN:
		return dying.prompt()
	return "Talk" if is_shown() and is_fit() and does != Does.SLEEPS and not _game.alife.is_hostile(self, _game.survivor) else ""


func seen_as() -> String:
	if not is_shown():
		return ""
	return Names.shown(self)


func use(game: Game) -> void:
	if dying:
		dying.be_helped()
		return
	if SurrenderTalk.fits(game, self):
		SurrenderTalk.begin(game, self)
		return
	look_at_survivor()
	var dialogue: Dialogue
	if means_business():
		dialogue = Dialogue.new(talk(), self)
	else:
		var tree := game.trading.talk_of(self, game.findings.talk_of(self, _game.alife.teams.talk_of(self, _game.alife.quartermaster.tells(self, talk()))))
		dialogue = Dialogue.new(FollowUp.begins(game, self, tree), self)
	if Conversation.open(game, global_position, called, dialogue.step, self):
		memory.met = true
		memory.said += 1
		_game.alife.tells_survivor(self)


func talk() -> Dictionary:
	return FolkTalk.FACE


## They want one thing, and nobody trades or gossips before that is done.
func means_business() -> bool:
	return false


func first_name() -> String:
	return spoken_name() if Names.knows(self) else ""


func hears_call(from: String, from_x: float, loud: float) -> bool:
	return not mind.senses.hears(from, from_x, loud).is_empty()


func is_past_calling() -> bool:
	return not is_fit()


## Whoever is on the run, in hiding or in a fight, and whoever has had enough of the survivor.
func turns_away() -> String:
	var band := _game.alife.band_of(self)
	if is_in_fight() or band and band.wants == Band.Wants.HIDE:
		return FolkTalk.BUSY.pick_random()
	return FolkTalk.HAD_ENOUGH.pick_random() if mind.opinions.of("player") <= Opinions.DISLIKES - 10.0 else ""


func is_chatting() -> bool:
	return _game.alife.social.holds(self) or _game.alife.greetings.holds(self)


func walks_on() -> bool:
	return _game.alife.greetings.walks(self) or super()


## Whether the survivor can ask to come in. Only at a home, and only somebody they have talked to before.
func is_guest() -> bool:
	return super() and is_fit()


func can_be_let_in() -> bool:
	return false


func let_in() -> String:
	return "stays_shut"


func answer() -> String:
	return ["Yeah?", "What is it?"].pick_random() if memory.met else ["Who's that?", "Yes? Who are you?"].pick_random()


## Somebody calls them from behind a closed door. They cannot see who that is.
func answer_through(door: Node2D) -> void:
	at_door = door
	var dialogue := Dialogue.new(_game.doings.talk_of(self, _game.hearsay.talk_of(self, FolkTalk.DOOR)), self)
	if Conversation.open(_game, door.global_position, "At the door", dialogue.step, null, false):
		_game.alife.tells_survivor(self)


func words() -> Dictionary:
	var group: Faction = _game.factions.all.get(faction)
	var written: Array = data.lines
	var known := lines().slice(written.size())
	var learned := Mind.LESSONS.keys().filter(func(what: String) -> bool: return mind.knows_that(what))
	var near: Dictionary = mind.senses.last_known(Mind.IT)
	var hello := "You again. Good. That means you're alive." if memory.met else "Easy. I don't want any trouble."
	if written:
		hello = written[memory.said % written.size()]
	return {
		hello = hello,
		who = "%s.%s" % [called, " I'm with %s." % group.called if group and group.called else ""],
		again = "It's me, %s. Is that you in there?" % called,
		news = _tells(known) if known else "I haven't seen anything. I'd like to keep it that way.",
		advice = Mind.LESSONS[learned[0]] if learned else "I don't make noise, and I don't open doors for voices.",
		near = "I don't know. I haven't heard it." if near.is_empty() else FolkTalk.told(_game, near, place),
	}


## The last they noticed of it, and where it sleeps.
func _tells(known: Array) -> String:
	var hive := FolkTalk.told(_game, mind.hive.known.merged({who = FolkTalk.HIVE}), place) if mind.hive.knows() else ""
	return known[0] if hive == "" or known[0] == hive else known[0] + " " + hive


## What was written for them, and then what they really know.
func lines() -> Array:
	var all: Array = data.lines.duplicate()
	var how := {"saw": "I saw", "heard": "I heard", "found": "I found traces of", "told": "Somebody told me about"}
	for one: Dictionary in mind.news():
		if one.who == Mind.IT and one.sure > 0.1:
			var hours: float = _game.traces.now() - one.at
			all.append("%s that thing on floor %d, %s." % [how.get(one.how, "I heard"), _game.building.called_floor(one.place), "just now" if hours < 0.3 else ("today" if hours < 10.0 else "yesterday")])
			break
	if mind.hive.knows():
		all.append(FolkTalk.told(_game, mind.hive.known.merged({who = FolkTalk.HIVE}), place))
	for what: String in Mind.LESSONS:
		if mind.knows_that(what):
			all.append(Mind.LESSONS[what])
	if all.is_empty():
		all.append("I haven't seen anything. I'd like to keep it that way.")
	return all


func portrait() -> Array:
	return [_body.texture, Rect2(Vector2(34, 1), Vector2(40, 40))] if _body.texture else []


# --- drawing -----------------------------------------------------------------------------------------------------------

## Everybody dressed alike shares one sheet.
static func dressed(about: Dictionary) -> Texture2D:
	var key := key_of(about)
	if not _dressed.has(key):
		var body: String = about.get("body", "") if Wardrobe.BUILDS.has(about.get("body", "")) or about.get("body", "") in Wardrobe.HER_BUILDS else ""
		if about.get("wears", {}):
			_dressed[key] = Wardrobe.compose(about.wears, about.woman, false, false, int(about.get("beard", 0)), body)
		else:
			_dressed[key] = Wardrobe.person(about.career if Careers.ALL.has(about.career) else "unemployed", about.woman, "", {}, body)
	return _dressed[key]


static func key_of(about: Dictionary) -> String:
	return LOOK + JSON.stringify([about.career, about.woman, about.get("wears", {}), about.get("beard", 0), about.get("body", "")])


## For whoever made that picture already, or makes it right now.
static func keep_lying(key: String, picture: Texture2D) -> void:
	_dressed[key + " lies"] = picture


static func forget_lying(key: String) -> void:
	_dressed.erase(key + " lies")


## The picture of somebody lying there, from the name that Carrion keeps.
static func lying(key: String) -> Texture2D:
	var name := key + " lies"
	if not _dressed.has(name):
		var one := ShotLook.read(key)
		_dressed[name] = Tumble.picture_of(one.about, one.pose, one.convert) if Ragdoll.is_name(one.pose) else ShotLook.lying(one.about, one.pose, one.convert) if not KillFigure.LEFT.has(one.pose) else KillFigure.left_of(one.about, one.pose).picture
	return _dressed[name]


func muzzle() -> Vector2:
	var turned := facing if facing else 1.0
	var end := FolkArms.muzzle_of(data.gun, FolkArms.build_of(data), is_silenced())
	return Vector2(x + turned * end.x, _game.bullets.feet_at(place, x) - FEET + end.y)


func walk_pictures() -> Vector2i:
	return Vector2i(PICTURES.walk[0], PICTURES.walk[1])


## They can hold nothing any more.
func has_lost_grip() -> bool:
	return does in [Does.HELD, Does.FALLS, Does.DOWN, Does.DEAD] or _game.mimic.grab.has(self) or _game.mimic.lash.has(self) or _game.converts.is_drawing(self)


## What shines in their hand falls down, if they are seen with it. See FallenLight.
func drop_light() -> void:
	var was := _shone_with
	_shone_with = []
	if was and is_shown():
		FallenLight.slips.callv([_game, self] + was)


## The light in their hand now, for `drop_light`: what it is, where, its turn and its side.
func _mind_grip() -> void:
	_shone_with = []
	if not gun_light_on:
		return
	if _torch and _torch.visible and _torch.is_held():
		_shone_with = [_torch.id, position + _torch.position + _torch._light.position * Vector2(_torch.scale.x, 1.0), _torch._points, _torch.scale.x]
	elif _arms and _arms.visible and _arms.lamp and _arms.lamp.is_on:
		_shone_with = [data.gun, position + _arms.position + _arms.near * Vector2(_arms.scale.x, 1.0), _arms.near_turn, _arms.scale.x]


func show_himself(delta: float) -> void:
	if _shone_with and has_lost_grip():
		drop_light()
	Blood.keep_up(stains, needs)
	visible = is_shown() and not _game.mimic.grab.is_drawing(self) and not _game.mimic.lash.is_drawing(self) and not _game.converts.is_drawing(self) and not _game.parasites.is_drawing(self) and passing == null and DeedsOfWashing.stall_of(self) == ""
	if is_instance_valid(_fall) and not visible:
		_fall.queue_free()
		_fall = null
	var shines := (0.9 if _game.squad.is_dark(place) else 0.35) if visible and gun_light_on else 0.0
	_light.energy = move_toward(_light.energy, shines * 0.55 + _blaze * 0.22, delta * 1.8)
	_beam.energy = move_toward(_beam.energy, shines * 0.4, delta)
	_lamp.energy = 0.0
	if _arms and _arms.lamp and shows_gun() and (_arms.visible or breaching): # its light is on the gun
		_arms.lamp.is_on = shines > 0.0
		_light.energy = _blaze * 0.22 + (shines * 0.16 if is_light_up() else 0.0)
		_beam.energy = 0.0
	for one: PixelLight in [_light, _beam, _lamp]:
		one.switched_on = one.energy > 0.01
	if not visible:
		return
	_body.texture = dressed(data)
	if _body.vframes == 1: # it showed a fight
		_body.vframes = Wardrobe.ROWS
		_body.hframes = Wardrobe.COLUMNS
	position = Vector2(floorf(x), _game.survivor.ground() + FEET - roundf(_game.place_called(place).height_at(x)))
	_light.position = Vector2(facing * 90.0, -80.0)
	_beam.position = Vector2(facing * 215.0, -70.0)
	var lies := does in [Does.DOWN, Does.SLEEPS]
	var armed := shows_gun()
	var frame: int = PICTURES.idle[0] + int(_time * PICTURES.idle[2]) % 8
	match does:
		Does.WALKS:
			var clip: Array = PICTURES[_kind]
			frame = clip[0] + posmod(int(_way / STRIDES[_kind] * clip[1]), clip[1])
		Does.AIMS, Does.SHOOTS:
			pass
		Does.EATS, Does.DRINKS:
			frame = _meal_picture()
		Does.HELD:
			frame = PICTURES.raise[0] + mini(int(_for * 6.0), 2)
		Does.WORKS:
			frame = _work_picture()
		Does.THROWS:
			frame = Wardrobe.CLIPS.throw[0] + mini(int(_for * 14.0), Wardrobe.CLIPS.throw[1] - 1)
	var treated := _game.medics.sits_for(self) if does == Does.STANDS else -1.0
	if treated >= 0.0:
		frame = PICTURES.crouch[0] + int(treated / Medics.SITS_DOWN * 3.0) if treated < Medics.SITS_DOWN else Wardrobe.CLIPS.sit[0] + int(_time * 0.8) % 2
	elif kneels and does in [Does.STANDS, Does.LISTENS]:
		frame = PICTURES.crouch[0] + mini(int(_for * 6.0), 2)
	var down := low()
	if down > 0.0 and not lies and does != Does.FALLS:
		frame = low_picture(down, _way)
		armed = false
	var falls := clampf(_for / FALLS_FOR, 0.0, 1.0) if does == Does.FALLS else 0.0
	_body.frame = frame
	_body.flip_h = facing < 0.0
	# Down backwards, away from what hit them.
	_body.rotation = -facing * (PI / 2.0 if lies else falls * falls * PI / 2.0)
	_body.position = Vector2(0, lerpf(-FEET, -14.0, 1.0 if lies else falls * falls))
	_show_fall()
	come_nearer(delta)
	if _give_up(does in [Does.STANDS, Does.WALKS, Does.LISTENS, Does.WORKS] and ArmedLook.has(frame) and down <= 0.0 and treated < 0.0):
		armed = false
		lies = true # nothing else for the hands
	_lie_in_bed(InBed.of(_game, place, x, self) if does == Does.SLEEPS else {})
	_show_breach(delta)
	_hold_gun(armed and ArmedLook.has(frame) and breaching == null, delta)
	_show_knife_fight(armed or lies and dying == null or down > 0.0 or treated >= 0.0, delta)
	_hold_torch(gun_light_on and in_hand == "" and not _holds_wound and _knife_motion().is_empty() and not armed and not lies and does in [Does.STANDS, Does.WALKS, Does.LISTENS] and treated < 0.0 and ArmedLook.has(frame), delta)
	if _torch and _torch.visible:
		_lamp.position = _torch.glass()
		_lamp.energy = shines * 0.7
		_lamp.switched_on = true
	_show_work(armed or lies or down > 0.0 or treated >= 0.0, delta)
	_mind_grip()
	_body.queue_redraw()


## Whether their arms, or all of them, are drawn by Surrender now.
func _give_up(upright: bool) -> bool:
	if not yields.is_on() or does in [Does.DOWN, Does.FALLS, Does.SLEEPS]:
		yields.put_away()
		return false
	var look := FolkArms.look_of(data, key_of(data))
	facing = yields.keeps_to(facing)
	if not yields.show_on(look, data, key_of(data), facing, 0.0, _time, upright, stains):
		return false
	_body.texture = look.ahead
	if yields.is_drawn_down():
		_body.frame = Surrender.NOTHING
	return true


## What their arms do at work, over the body that belongs to it. `is_else`: they have no hands for that. See Civilian.
func _show_work(_is_else: bool, _delta: float) -> void:
	pass


## Wounded they fall and lie as in ShotLook, on the same spot. A knife has its own motions, and so does whoever fell without blood.
func _show_fall() -> void:
	var falls := does in [Does.FALLS, Does.DOWN] and _reels == "" and dying == null and not stains.is_empty()
	_body.visible = not falls
	if not falls:
		if is_instance_valid(_fall):
			_fall.queue_free()
			_fall = null
		return
	var level := _game.place_called(place) # not always where the survivor is, see Spectator
	if not is_instance_valid(_fall) or _fall.get_parent() != level:
		if is_instance_valid(_fall):
			_fall.queue_free()
		_fall = ShotFall.new()
		_fall.wounded(level, ShotLook.of(data), x, facing if facing else 1.0)
	if does == Does.FALLS:
		_fall.show_at(_for / FALLS_FOR * ShotFall.WOUNDED[-1][0])
	else:
		_fall.breathe(_time)


## All of them, while they shoot a door open.
func _show_breach(delta: float) -> void:
	if breaching == null:
		if _breach_look:
			if _arms: # the gun does not jump, and its light stays on
				_arms.visible = true
				_arms.take_over(_breach_look)
			_breach_look.queue_free()
			_breach_look = null
		return
	if _breach_look == null:
		_breach_look = BreachLook.new(_body)
		add_child(_breach_look)
		if _arms:
			_breach_look.lamp.shine_like(_arms.lamp)
	if _torch:
		_torch.visible = false
	var key := key_of(data)
	var look := FolkArms.look_of(data, key)
	_breach_look.lamp.is_on = gun_light_on
	_body.texture = look.ahead
	_body.frame = DollArms.NOTHING
	_breach_look.show_on(look, data, key, facing if facing else 1.0, 0.0, breaching.time, breaching.shots, stains, delta)


func _hold_gun(holds: bool, delta: float) -> void:
	if not holds:
		if _arms:
			_arms.visible = false
		return
	if _arms == null:
		_arms = FolkArms.new(data.gun)
		add_child(_arms)
	var look := FolkArms.look_of(data, key_of(data))
	_body.texture = look.ahead
	var pose := FolkArms.Pose.CARRIES
	if does == Does.RELOADS:
		pose = FolkArms.Pose.LOADS
	elif does in [Does.AIMS, Does.SHOOTS]:
		pose = FolkArms.Pose.AIMS
	elif _body.frame >= PICTURES.crouch[0]:
		pose = FolkArms.Pose.LOW
	elif _body.frame >= PICTURES.run[0]:
		pose = FolkArms.Pose.RUNS
	if _arms.silencer:
		_arms.silencer.visible = is_silenced()
	_arms.hold(_body, look, FolkArms.build_of(data), facing if facing else 1.0, pose, _for, reloads_for, _since_shot, _way / STRIDES[_kind] if does == Does.WALKS else 0.0, delta)


## What they do in a fight with a knife: a motion of KnifeArms and since when, or [].
func _knife_motion() -> Array:
	if _reels and does in [Does.FLINCHES, Does.FALLS]:
		return [_reels, _for]
	if dying and does == Does.DOWN:
		return dying.motion()
	return []


func _show_knife_fight(is_else: bool, delta: float) -> void:
	if _holds_wound and needs.levels.health > WELL_AGAIN:
		_holds_wound = false
	var motion := _knife_motion()
	var walks := does == Does.WALKS and (in_hand != "" or _holds_wound) and ArmedLook.has(_body.frame)
	if is_else or motion.is_empty() and not walks:
		if _knife_arms:
			_knife_arms.put_away()
		return
	if _knife_arms == null:
		_knife_arms = KnifeArms.new(_body)
		add_child(_knife_arms)
	var side := facing if facing else 1.0
	if motion:
		_knife_arms.play(_body, KnifeLook.of(data, key_of(data)), side, motion[0], motion[1], in_hand if not motion[0] in ["is_stabbed", "goes_down", "lies", "yells", "gets_up"] else "", _is_bloody, delta)
	else:
		_knife_arms.walk(_body, FolkArms.look_of(data, key_of(data)), FolkArms.build_of(data), side, _way, STRIDES[_kind], in_hand == "", in_hand, _is_bloody, delta)


## Only while they shine and have nothing else to do with their hands.
func _hold_torch(holds: bool, delta: float) -> void:
	if not holds:
		if _torch:
			_torch.visible = false
		return
	if _torch == null:
		_torch = FolkTorch.new(FolkTorch.of(self))
		add_child(_torch)
	var look := FolkArms.look_of(data, key_of(data))
	_body.texture = look.ahead
	_torch.hold(_body, look, FolkArms.build_of(data), facing if facing else 1.0, delta)


## For pictures that are not in ArmedLook, like sitting: a body with its own arms again. A flashlight that burns lies beside them.
func _puts_down() -> void:
	_body.texture = dressed(data)
	if _arms:
		_arms.visible = false
	if _torch and _torch.visible:
		_torch.lie(facing if facing else 1.0, _body.visibility_layer)
		_lamp.position = _torch.glass()


## How far their flashlight reaches, compared to the light on a gun.
func light_far() -> float:
	return 1.0 if shows_gun() else Flashlight.KINDS[FolkTorch.of(self)].reach / Flashlight.REACH


func clip_spot() -> Vector2:
	if yields.is_drawn_down():
		return yields.chest()
	var spot := ArmedLook.spot_in(_body.frame, LampSpots.AT[ArmedLook.FROM]) if ArmedLook.has(_body.frame) else Vector2(LampSpots.AT[mini(_body.frame, LampSpots.AT.size() - 1)] - Wardrobe.FRAME / 2)
	return _body.transform * ((spot + Vector2(6, 6)) * Vector2(-1.0 if _body.flip_h else 1.0, 1.0))


func _lie_in_bed(bed: Dictionary) -> void:
	var blanket: Texture2D = bed.get("blanket")
	if blanket and _blanket == null:
		_blanket = Sprite2D.new()
		_blanket.centered = false
		_blanket.visibility_layer = PixelRenderer.ART
		add_child(_blanket)
		_blanket.add_to_group("alive")
	if _blanket:
		_blanket.visible = blanket != null
		_blanket.texture = blanket
	if bed.is_empty():
		return
	_body.rotation = -bed.facing * PI / 2.0
	_body.flip_h = bed.facing < 0.0
	_body.position = bed.at - position
	if blanket:
		_blanket.flip_h = bed.flip
		_blanket.position = bed.corner - position


## A spoon and a can, or a bottle at the mouth.
func _meal_picture() -> int:
	if does == Does.EATS:
		return Wardrobe.CLIPS["eat_can"][0] + Survivor.SPOONS[int(fposmod(_for / Survivor.SPOONFUL, 1.0) * Survivor.SPOONS.size())]
	return PICTURES.raise[0] + mini(int(_for * PICTURES.raise[2]), 2)


## Bent down over something. Override it for more.
func _work_picture() -> int:
	return PICTURES.crouch[0] + mini(int(_for * 6.0), 2)


func _draw_fire() -> void:
	_draw_blood()
	if _blaze > 0.0 and does in [Does.AIMS, Does.SHOOTS]:
		var end := FolkArms.muzzle_of(data.gun, FolkArms.build_of(data), is_silenced())
		_body.draw_rect(Rect2(facing * end.x - 3.0, end.y - 1.0, 6, 3), Color(1.0, 0.82, 0.5, _blaze * 0.8))


# --- keeping them ------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return super().merged({yields = yields.to_save(), holds_wound = _holds_wound, bleeds_out = dying.hours if dying else -1.0, id = data.id, does = does, comes_at = comes_at, comes_to = comes_to, mind = mind.to_save()})


func from_save(kept: Dictionary) -> void:
	super(kept)
	comes_at = kept.get("comes_at", comes_at)
	comes_to = kept.get("comes_to", 0.0)
	_holds_wound = kept.get("holds_wound", false)
	yields.from_save(kept.get("yields", {}))
	mind.from_save(kept.get("mind", {}))
	for id: String in kept.get("grudges", {}): # from games before there were opinions
		mind.opinions.remember("chat" if kept.grudges[id] > 0.0 else "robbed", id, "me", "", "", kept.grudges[id] * 100.0)
	match int(kept.get("does", Does.ABOARD)):
		Does.DEAD: does = Does.DEAD
		Does.DOWN, Does.FALLS:
			does = Does.DOWN
			dying = BleedingOut.new(self, _game, kept.bleeds_out) if kept.get("bleeds_out", -1.0) >= 0.0 else null
