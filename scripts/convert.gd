class_name Convert
extends Person
## Somebody from the building whom the Father has made into one of its own. From outside there is nothing to see: they
## walk about on their floor and call for help. Whoever falls for it and comes close sees the face open, and it is on them at
## once. Whoever keeps away and stares is hunted too, and may get away. The survivor they also talk to: who goes along is led
## to the nearest closet. They kill at once, light stops them, and three bullets are enough. They charge faster than anybody runs, but only for a
## moment, and then have to catch their breath. When they go for somebody they scream, and others of their kind come.
##
## They have the same eyes, ears and memory as every other person, see Mind and Senses, and they know nobody but by those:
## not in which flat somebody is, nor where somebody went. See Converts for how many there are, and where.

enum Does {ROAMS, COMES, KNOCKS, OUTSIDE, BEGS, LEADS, STAYS, OPENS_UP, HUNTS, STUNNED, KILLS, DEAD, RISES, GOES, CALLS, PROWLS, BANGS, FETCHES, SHUTS, FALLS, WAITS, GOES_ALONG, FOLLOWS, LOOKS_IN, DRAGS, HIDES}

## Let in by the police it takes so many of them, one right after the other. The others have understood by then.
const TAKES_AMONG_THEM := 1
## Without a way there it asks again after so many seconds.
const LOOKS_AGAIN := 1.0
## Seconds that it keeps to the way out of a place where the survivor would see it crawl, and that it stays out of there afterwards.
const KEEPS_WAY := 10.0
const STAYS_OUT := 30.0
const ART := "res://art/clothes/%s.png"
const CLAWS := "res://art/clothes/%sclaws_%d.png"
const CLIPS := {"idle": [0, 8, 4.0], "walk": [13, 16, 0.0], "run": [63, 7, 0.0], "raise": [129, 3, 6.0], "rise": [77, 3, 0.0]}
const RUNS_AT := 202.0
const BLINKS := ["Not in my eyes, please!", "Can you point that somewhere else?", "That's really bright. Please turn it off."]
## How well it reads tracks, from 1 to 5, see Stats.
const INTELLIGENCE := 2
## How far it makes out somebody in the light, like anybody else, and in the dark, twice as far as anybody else and as the
## Mimic. And how near it comes to talk.
const NOTICES := Vector2(640.0, 480.0)
const TALKS_FROM := 62.0
## Whoever is further away than this after it spoke to them, or in another place for so many seconds, has run.
const RAN := 330.0
const RAN_FOR := 2.5
## Seconds until the face is open, and that a light stops it, and that it cannot be stopped again after that.
const OPENS := 1.5
const DAZED := 2.6
const FREE := 1.1
## Hours until it begs again after a gun was pointed at it.
const QUIET_AFTER_GUN := 1.0
const BEAM := 330.0
## So many bullets, and so many more after each kill, up to a limit. Next to that so many shells that hit it squarely: the first number
## for one that bears BEARS, the second for one that bears MOST_BEARS. Every so many bullets stop it for a moment.
const BEARS := 6
const GROWS := 4
const MOST_BEARS := 14
## How much faster one runs that comes out of a cocoon.
const HATCHED := 1.15
const SHELLS := Vector2(3.0, 8.0)
## One into its head counts as much as so many into the rest. The head is so much of it, from above.
const HEADSHOT := 3.0
const HEAD_PART := 0.17
const STAGGERS := 4.0
## A live wire takes as much as so many bullets.
const SHOCK := 3.0
## Each pellet of a shell stops it with this chance as well: four times out of five when all eight hit, one time out of three with two. It is thrown
## back then, this fast at first, and gets up again as after any other hit.
const PELLET_STAGGERS := 0.18
const REELS := 250.0
const REELS_FOR := 0.3
## What it does to the mind of somebody it only scares.
const SCARES := 0.12
## A charge: so much faster than it runs, for so many seconds, and after that it stands there and pants for so long, give or take a bit.
## Whoever keeps running gets away.
const CHARGE := 1.5
const CHARGES_FOR := 2.4
const PANTS := 2.5
const PANTS_VARY := 0.5
## How loud it screams, across floors. See Loudness.
const SCREAM_LOUD := 1.6
## A scream loses so much less on its way than other sounds: most of those one floor away hear it, and some two floors away.
const SCREAM_CARRIES := 4.0
const SCREAMS_AGAIN := 6.0
## It comes straight at them and does not dodge: they hit it so much better than anything else.
const THEY_AIM := 2.2
const REACHES := 26.0
## Seconds without a sight of anybody before it closes up again.
const FORGETS := 14.0
## It calls for help for so long, every so many seconds, this loud, and with nobody about at all once in a while.
const CALLS_FOR := 45.0
const CALLS_EVERY := 7.0
const CALL_LOUD := 1.3
## How loud a face tears open.
const TEARS_LOUD := 0.7
const CALLS_AGAIN := Vector2(50.0, 160.0)
## Whoever comes this near has fallen for it. That close the face opens at once, and it leaps at them.
const LEAPS_FROM := 170.0
const LEAPS_OPEN := 0.55
const LEAPS_FOR := 1.1
const LEAPS := 1.75
## Other people it runs down sooner than the survivor.
const AFTER_MEN := 1.25
## Where it lost somebody it runs on so far the way they must have gone. Whoever got farther than that, or hides well, is safe.
const RUNS_ON := Vector2(420.0, 1000.0)
## In the checkpoint, with officers around it, it waits so long. Without a sight of its escort it goes there by itself for so many seconds.
const ALONE_FOR := 60.0
## Whoever stands there and stares, or turns back, has seen through it. After so many seconds it does not pretend any longer.
const SEEN_THROUGH := 4.5
const COMES_NEARER := 8.0
## News of somebody is worth a call for so many seconds, and a flat a knock for so many hours. A door where it knows of nobody
## it tries now and then.
const HEARD_THEM := 60.0
const WORTH_KNOCKING := 1.0
## How often it knocks like somebody in a panic. People do as well, so it is no clue.
const PANICS := 0.4
const TRIES_DOOR := Vector2(3.0, 7.0)
## Seconds it waits for somebody who lags behind, and before the door.
const PATIENCE := 45.0
const WAITS_OUTSIDE := 30.0
## Seconds until it is somebody like any other and for how long of that it is still bent.
const RISES_FOR := 3.8
const BENT_FOR := 1.4
## On its back, with claws and knees drawn up.
const LIES_ON := "back"

var career := ""
var does := Does.ROAMS
var hits := 0.0
var _shaken := 0.0
## By a shell, until it has reeled back far enough: how fast, or 0.
var _reels := 0.0
var _by_shell := false
static var _luck := RandomNumberGenerator.new()
## Blood on it, see Blood, and what that does, see Guilt.
var stains: Array[Vector3] = []
var guilt: Guilt
## What one sees of it while it kills somebody, or null.
var kill: ConvertKill
## For the console: what is behind the face, without it doing anything about that.
var unmasked := false
## 0 is a face like any other, 4 is open.
var stage := 0
## Hours since the first day before which it does not ask again.
var asks_from := 0.0
var _refused := 0
## Whom it is after, the survivor when nobody else, and their name in its memory.
var _prey: Person
var _prey_id := "player"
## The one that it has in sight while it calls, how near they were, and for how long they have not come nearer.
var _bait := ""
var _bait_gap := INF
## Who has heard it already this time, and made up their mind.
var told := []
## Where it still wants to look for whom it lost, in the place it is in, or -1.
var _on_to := -1.0
var _looked_at := []
## Where it was a moment ago: whoever stands in between has been run into, however fast it is.
var _was_at := ["", 0.0]
var _wary := 0.0
var _call_in := 0.0
var _calls_from := 60.0
var _leaps := 0.0
var _charges := 0.0
var _pants := 0.0
var _screamed := -INF
var _opens_for := OPENS
## It watched the survivor go into a hiding place.
var _saw_in := false
## The flat it wants to knock at, and from when on it tries any.
var _room := ""
var _tries_from := -1.0
var _waits := -1.0
var _goal := []
var _way_on := []
var _way_for := []
var _lived := 0.0
var _no_way_until := 0.0
## The way by which it leaves the survivor alone, [from where, way], until when it does not look for another, where it was then, and
## until when it does not come back there.
var _way_out := []
var _way_out_until := 0.0
var _went_from := ""
var _back_from := 0.0
var _lost := 0.0
var _free := 0.0
var _met_here := false
var _lags := 0.0
var _to := []
var _voice: DoorVoice
var _blinks := 0.0
var _clip := "idle"
## Where the last bullet came from, or NAN.
var _hit_from := NAN
## What hit it a moment ago, for how it falls.
var blows := Blows.new()
var loose := LooseBody.new(self)
var _brood: Converts
## How it gets at people, and what it shares with the Mimic.
var own: ConvertHunt
var cell: ConvertInCell
## How it keeps the survivor around.
var lure: Lure
var _body := Sprite2D.new()
## By slot, see get_ready.
var _wears := {}
var _face := Sprite2D.new()
var _claws := Sprite2D.new()
var _hands: HandsUp
## The same as people have, so that nobody can tell it apart by that. See Folk.
var yields := Surrender.new(_body)


func setup(game: Game, brood: Converts, who: String) -> void:
	_game = game
	_brood = brood
	career = who
	faction = "father"
	mind = Mind.new(game, self)
	own = ConvertHunt.new(self, game)
	cell = ConvertInCell.new(self, game)
	lure = Lure.new(self, _game)
	guilt = Guilt.new(self, _game)
	mind.brave = 1.0
	mind.senses.far = Cast.of("convert", "sees")
	mind.senses.far_in_dark = Cast.of("convert", "sees_in_dark")
	mind.senses.ears *= Cast.of("convert", "hearing")
	called = name_of()
	reach = 80.0
	grab = Vector2(20, 62)
	grab_at = Vector2(0, 28) # from the head to the feet
	label_at = Vector2(0, -146)
	mark_at = Vector2(0, -92)
	for sprite: Sprite2D in [_body, _claws, _face]:
		sprite.visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
		sprite.hframes = Wardrobe.COLUMNS
		sprite.vframes = Wardrobe.ROWS if sprite == _body else Wardrobe.SHEET_ROWS
		sprite.position.y = -FEET
		sprite.add_to_group("alive")
		add_child(sprite)
	_body.draw.connect(_draw_stains)
	add_child(loose)
	loose.position.y = 0.0
	add_child(yields)
	visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
	visible = false


## The residents without a career that it can be, by a name such as "kit_marlow", which stands in `career` then. Not the
## old and the heavy ones: the open face does not fit them.
static func key_for(one: Dictionary) -> String:
	return "" if one.career or one.get("wears", "") == "" or Wardrobe.BUILDS.has(one.get("body", "")) or VanceFamily.is_one(one) else str(one.name).to_snake_case()


static func resident(who: String) -> Dictionary:
	for before: String in Residents.RENAMED: # in saved games
		if who == before.to_snake_case():
			who = str(Residents.RENAMED[before]).to_snake_case()
	for one: Dictionary in Residents.all():
		if who and key_for(one) == who:
			return one
	return {}


## Such a resident as Folk draws people.
func _dressed_as() -> Dictionary:
	return {career = "unemployed", woman = is_woman(), wears = Residents.wears_of(resident(career))}


func name_of() -> String:
	var one := resident(career)
	return one.name if one else "%s %s" % [Careers.first_name(career, is_woman()), Careers.surname(career)]


## What lies there when it dies.
func dead_picture() -> String:
	return ShotLook.key_of(looks(), LIES_ON, true)


## The same for all of them, as Folk draws people.
func looks() -> Dictionary:
	return _dressed_as() if resident(career) else {career = career, woman = is_woman(), wears = {}}


## Bullets that kill it.
func bears() -> int:
	if memory.get("hatched", false):
		return MOST_BEARS
	var first: int = Cast.of("convert", "bears")
	return maxi(first, mini(MOST_BEARS, first + int(memory.get("kills", 0)) * int(Cast.of("convert", "grows"))))


## It comes out of a Cocoon: as strong as one can get, and faster than the others.
func is_hatched() -> void:
	memory.hatched = true


func swift() -> float:
	return Cast.of("convert", "runs") * (HATCHED if memory.get("hatched", false) else 1.0)


## One of its lines, by what it is for: "knocks", "pleads", "calls" or "blinks".
func line(what: String) -> String:
	return BLINKS.pick_random() if what == "blinks" else Cast.of("convert", what).pick_random()


## How dark it gets around its real face, next to the Father itself, from 0 to 1.
func haunts() -> float:
	return Converts.HAUNTS


func is_woman() -> bool:
	var one := resident(career)
	return one.get("body", "") == "woman" if one else Residents.is_woman(career)


func is_out() -> bool:
	return place != "" and does != Does.DEAD


## In the place where the survivor is, whoever is watched for testing meanwhile.
func is_here() -> bool:
	return is_out() and _game.level != null and place == _game.level.scene_file_path


func is_awake() -> bool:
	return is_out() and does != Does.RISES


func id_of() -> String:
	return "convert:" + career


func is_open() -> bool:
	return does in [Does.OPENS_UP, Does.HUNTS, Does.STUNNED, Does.KILLS, Does.DRAGS] or does == Does.HIDES and stage == 4 # it rests as what it is


## Somebody has seen what it is.
func is_exposed() -> bool:
	return is_open() and is_here() or memory.get("known", false)


func start(what: Does) -> void:
	if does == Does.DEAD:
		return
	if what == Does.ROAMS:
		own.is_done()
	if what == Does.BEGS and not does in [Does.BEGS, Does.STAYS]:
		lure.begin()
	var rested := does == Does.HIDES and what != Does.HIDES
	does = what
	_for = 0.0
	if rested and not is_open():
		stage = 0
	if is_open(): # it bursts them
		if yields.cuffed:
			_game.sounds.play_from(place, "locked", _game, x, 0.8)
		yields.uncuff()
		yields.set_at_once(Surrender.Pose.STANDS)


# --- talking ---

func prompt() -> String:
	return "Talk" if is_here() and does in [Does.ROAMS, Does.GOES, Does.COMES, Does.CALLS, Does.BEGS, Does.STAYS, Does.OUTSIDE, Does.WAITS, Does.FOLLOWS, Does.LOOKS_IN] else ""


func seen_as() -> String:
	return Names.shown(self) if is_here() else ""


func use(game: Game) -> void:
	if SurrenderTalk.fits(game, self):
		SurrenderTalk.begin(game, self)
		return
	if does == Does.WAITS: # it does not give up its place for that
		super(game)
		return
	start(Does.BEGS)
	_met_here = true
	lure.talks_now()
	super(game)


## Nobody walks like that who was called: it stops in the middle of a step, turns, and takes too long. From further away it
## only says the same back.
func stops_short() -> bool:
	return true


func answers_in() -> float:
	return 1.3


func answer() -> String:
	return "Hey."


## Residents do as well. It is on its way to the survivor in any case, now it has a reason.
func comes_over() -> bool:
	if not does in [Does.ROAMS, Does.GOES, Does.COMES, Does.CALLS, Does.BEGS, Does.STAYS, Does.FOLLOWS, Does.LOOKS_IN] or not mind.senses.has("player"):
		return false
	memory.erase("asked")
	_met_here = true
	start(Does.BEGS)
	return true


func stand_still() -> void:
	_play("idle")


## It says the last of it while it goes ahead.
func walks_on() -> bool:
	return does == Does.LEADS


func talk() -> Dictionary:
	if does == Does.WAITS:
		return ConvertTalk.IN_LINE
	return LureTalk.leads(self) if memory.get("leads", false) else lure.tree()


func is_guest() -> bool:
	return prompt() == "Talk" and super()


func is_yelled_out() -> void:
	_game.speech.say(["All right, I'm going! Please stop yelling, it can hear you.", "Okay, I'll leave you alone. I'll come back when you're feeling better."].pick_random(), self)
	_leave_door()


func began_talk() -> bool:
	return lure.begins


## Like anybody else. It tries again later.
func gives_up_talk() -> void:
	super()
	lure.lets_go()


func can_be_threatened() -> bool:
	return prompt() == "Talk" and not self is TurnedSoldier


func threaten(game: Game) -> void:
	start(Does.BEGS)
	_met_here = true
	look_at_survivor()
	memory.saw_weapon = Threat.in_view(game) != Threat.Weapon.NONE
	Conversation.open(game, global_position, called, Dialogue.new(ConvertTalk.THREAT, self).step, self)
	memory.met = true


func sees_weapon() -> bool:
	return memory.get("saw_weapon", false)


func can_be_shown() -> bool:
	return Threat.best(_game) != null


func is_shown_weapon() -> void:
	Threat.show(_game)


func portrait() -> Array:
	return [_body.texture, Rect2(Vector2(CLIPS.idle[0], 0) * Vector2(Wardrobe.FRAME) + Vector2(34, 1), Vector2(40, 40))] if _body.texture else []


## They know the name and what that person did. Where that person lived they get wrong.
func words() -> Dictionary:
	return says_of_itself(career, called).merged({weapon = Threat.word_for(Threat.best(_game)), area = CivilianTalk.area(_game, place)}).merged(LureTalk.words(self))


static func says_of_itself(career: String, called: String) -> Dictionary:
	var right := ""
	var someone := resident(career)
	for one in Residents.all():
		if one.career == career or one == someone:
			right = one.room
	var rooms := Residents.names().keys().filter(func(room: String) -> bool: return room != right)
	rooms.sort()
	return {name = called.get_slice(" ", 0), whole = called, work = (someone.work if someone else Careers.ALL[career].name as String).to_lower(), wrong = rooms[hash(career) % rooms.size()] if rooms else "2510"}


func said_where() -> bool:
	return memory.get("heard", {}).has("Which apartment do you stay in?") or memory.get("heard", {}).has("Who are you?") or memory.get("heard", {}).has("Which flat did you say?")


func goes_along() -> void:
	memory.leads = true
	_to = _brood.closet_for(self)
	_lags = 0.0
	start(Does.LEADS)


func is_called_out() -> void:
	open_up()


## Now it knows a door, and so does everything of its kind. It comes and knocks when it is on that floor.
func is_invited() -> void:
	memory.knows_home = true
	asks_from = _game.traces.now() + randf_range(0.1, 0.4)
	_game.mimic.is_told_home()
	start(Does.STAYS)


func is_refused() -> String:
	_refused += 1
	if _refused > 1:
		open_up()
		return "opens"
	asks_from = _game.traces.now() + randf_range(1.0, 2.0)
	start(Does.STAYS)
	return ""


func _speaks_from_outside(voice: DoorVoice) -> void:
	var dialogue := Dialogue.new(_game.doings.talk_of(self, _game.hearsay.talk_of(self, ConvertTalk.DOOR)), self)
	Conversation.open(_game, voice.global_position, "At the door", dialogue.step, null, false)
	memory.met = true
	_for = 0.0


func waits_outside() -> void:
	memory.promised = true
	start(Does.OUTSIDE)


func is_sent_away() -> void:
	_leave_door()


func scratches() -> void:
	_game.sounds.play_from(place, "bang", _game, x, 0.9)
	_game.sounds.play_from(place, "squelch_0", _game, x, 0.8)
	_game.mimic.hear(place, x, 0.9, true)
	memory.known = true
	_leave_door()


func _leave_door() -> void:
	_refused = 0
	asks_from = _game.traces.now() + randf_range(3.0, 6.0)
	_goal = []
	start(Does.ROAMS)


# --- what they know ---

## The same eyes as everybody else: see Alife.
func _use_senses(delta: float) -> void:
	var senses := mind.senses
	var survivor := _game.survivor
	var there := {}
	if does == Does.RISES:
		return
	if _is_with_them():
		there["player"] = true
		var hides := survivor.is_hidden() or survivor.is_hiding() or _game.parasites.has(survivor)
		if hides and senses.since("player") < 0.7:
			_saw_in = true
		elif not hides:
			_saw_in = false
		if _is_lit_up() and not is_open() and _is_clear_to(survivor.world_x): # whoever shines at it stands where that light comes from
			senses.notice("player", place, survivor.world_x, "saw")
		_look_at("player", survivor, 0.0 if hides else _game.alife.clear_to(self, survivor), delta)
	for one: Soldier in _game.alife.everybody():
		if one.is_out() and one.place == place and not _game.parasites.has(one):
			there[one.id_of()] = true
			_look_at(one.id_of(), one, _game.alife.clear_to(self, one), delta)
	for id: String in senses.knows:
		if not there.has(id):
			senses.look(id, place, 0.0, 0.0, 0.0, 1.0, delta)


func _look_at(id: String, whom: Object, clear: float, delta: float) -> void:
	var at := Alife.x_of(whom)
	var keeps := 1.0 if clear > 0.0 or mind.senses.has(id) and absf(at - x) < mind.senses.far and mind.senses.is_open(at) and not (whom is Survivor and (whom.is_hidden() or whom.is_hiding())) else 0.0
	mind.senses.look(id, place, at, clear, keeps, 1.6 if mind.senses.sure(id) > 0.0 else 1.0, delta)


## A sound that reaches it. Somebody it is after or has just had to do with it recognises, all else is somebody.
func hear(where: String, at_x: float, loud: float, who: String) -> void:
	var got := mind.senses.hears(where, at_x, loud)
	if got.is_empty() or mind.senses.has(who):
		return
	var id := who if who == "player" and mind.senses.since("player") < HEARD_THEM or is_open() and who == _prey_id else Alife.SOMEBODY
	mind.senses.notice(id, where, at_x + randf_range(-0.12, 0.12) * absf(at_x - x) * float(where == place))


## Whoever it has in sight and nearest, but the survivor: or null.
func _in_sight() -> Soldier:
	var best: Soldier
	for one: Soldier in _game.alife.everybody():
		if one.is_awake() and one.is_out() and one.place == place and mind.senses.has(one.id_of()) and (best == null or absf(one.x - x) < absf(best.x - x)):
			best = one
	return best


func _sees_survivor() -> bool:
	return mind.senses.has("player")


## The survivor is right there, seen or heard just now.
func _is_aware(seconds := 1.5) -> bool:
	return _is_with_them() and (_sees_survivor() or mind.senses.since("player") < seconds)


## Steps in the dark, not far away.
func _hears_survivor_near() -> bool:
	return _is_aware(1.0) and absf(mind.senses.last_known("player").x - x) < RAN


# --- what they do ---

func live(delta: float) -> void:
	if not is_out():
		return
	_time += delta
	_lived += delta
	_for += delta
	_free = maxf(0.0, _free - delta)
	guilt.run()
	facing = yields.keeps_to(facing)
	yields.live(delta, is_shown())
	_use_senses(delta)
	own.run(delta)
	reach = 0.0 if is_open() or does == Does.LEADS else 80.0
	if is_open():
		_mind_light(delta)
	elif is_here() and _is_lit_up():
		_blinks += delta
		if _blinks > 0.7 and not memory.get("blinked", false):
			memory.blinked = true
			_game.speech.say(line("blinks"), self)
	if _game.dangers.works(self, delta):
		return
	if _game.alife.stops.keeps(self):
		_play("idle")
		return
	if _game.alife.arrests.works(self, delta):
		_play("idle")
		return
	if _game.alife.shouts.works(self, delta) or _game.alife.gunpoint.works(self, delta):
		return
	if cell.works(delta):
		return
	if own.wants_to_hide():
		own.is_done()
		start(Does.HIDES)
	match does:
		Does.ROAMS: _roam(delta)
		Does.COMES: _come_to_door(delta)
		Does.KNOCKS: _knock()
		Does.OUTSIDE: _wait_outside(delta)
		Does.BEGS: _beg(delta)
		Does.LEADS: _lead(delta)
		Does.STAYS: _stay(delta)
		Does.OPENS_UP: _open()
		Does.HUNTS: _hunt(delta)
		Does.STUNNED:
			_play("idle")
			if _reels:
				x = _game.alife.holding.up_to(self, _within(x + _reels * maxf(0.0, 1.0 - _for / REELS_FOR) * delta))
				_reels = 0.0 if _for >= REELS_FOR else _reels
			if _for > Cast.of("convert", "dazed"):
				_free = FREE
				start(Does.HUNTS)
		Does.KILLS: _kill()
		Does.RISES: _rise()
		Does.GOES: _go_to_floor(delta)
		Does.CALLS: _call_out(delta)
		Does.WAITS: _game.squad.test_line.lives(self, delta)
		Does.FOLLOWS: own.follow(delta)
		Does.LOOKS_IN: own.look_in(delta)
		Does.DRAGS: own.drag(delta)
		Does.HIDES: own.hide(delta)
		Does.GOES_ALONG: _go_along(delta)
		_: _live_on(delta)


## What only some of them do.
func _live_on(_delta: float) -> void:
	pass


## It was dead until now. The face is the last thing that closes.
func _rise() -> void:
	_play("rise" if _for < BENT_FOR else "idle")
	stage = clampi(4 - int((_for - BENT_FOR) / (RISES_FOR - BENT_FOR) * 5.0), 0, 4)
	if is_here() and not memory.get("seen_rising", false):
		memory.seen_rising = true
		memory.known = true
		_game.needs.take({"sanity": -0.12})
		_game.say("They were dead. They were dead, and they got up.")
	if _for >= RISES_FOR:
		stage = 0
		_goal = []
		start(Does.ROAMS)


## By the doors and the stairs, like anybody else, or through the vents where nobody sees that.
func _go_to_floor(delta: float) -> void:
	if _meets_survivor() or own.finds():
		return
	if _in_sight() and _game.traces.now() >= asks_from:
		_begin_calling()
		return
	var number := _brood.floor_for(self)
	if _game.building.floor_of(place) == number and not own.is_crawling() and (own.guards == null or place == own.guards.place):
		_goal = []
		start(Does.ROAMS)
		return
	if _lived < _no_way_until:
		_play("idle")
		return
	var hall := own.guards.place if own.guards else Building.place(Building.HALLS[number][0])
	var spot := own.guards.x if own.guards else _game.building.width(hall) / 2.0
	if _leaves(delta):
		return
	if not is_here() and _lived < _back_from and _went_from == _game.level.scene_file_path and own.goes_first_to(hall, spot) == _went_from:
		_no_way_until = _lived + LOOKS_AGAIN # it would only stand in that door again
		_play("idle")
		return
	if own._walk(hall, spot, ConvertHunt.CATCHES_UP if own.is_called_to() else WALKS * 0.8, delta, not is_here()):
		return
	_no_way_until = _lived + LOOKS_AGAIN
	if is_here() and own.gets_to(hall, spot): # through a grille, but not while somebody is there to see it
		var out := _nearest_way_out()
		if out:
			_way_out = [place, out]
			_way_out_until = _lived + KEEPS_WAY
			if _leaves(delta):
				_no_way_until = 0.0
	elif not _brood.takes_other_floor(self):
		_no_way_until = _lived + LOOKS_AGAIN * 20.0


## On its way out of where the survivor is, to crawl into a grille somewhere else. To look for a way through the whole building
## takes long, so that is not done again in every frame.
func _leaves(delta: float) -> bool:
	if _way_out.is_empty():
		return false
	var from: String = _way_out[0]
	if place != from:
		_went_from = from
		_back_from = _lived + STAYS_OUT
		_way_out = []
		return false
	var way: Array = _way_out[1]
	if not is_here() or _lived >= _way_out_until or _game.building.is_barred(place, x, way[1]) or not own._walk(way[0], way[2], WALKS * 0.8, delta):
		_way_out = []
		return false
	return true


## Neither a vent nor a hole in the ceiling.
func _is_walk(way: Array) -> bool:
	return not way.is_empty() and way[3] in [Building.Way.DOOR, Building.Way.CORNER, Building.Way.STAIRS, Building.Way.INSIDE]


func _nearest_way_out() -> Array:
	var best := []
	for way: Array in _game.building.ways(place):
		if _is_walk(way) and not _game.building.is_barred(place, x, way[1]) and (best.is_empty() or absf(way[1] - x) < absf(best[1] - x)):
			best = way
	return best


## It cannot get past something, and makes do with where it is.
func stays_here() -> void:
	if does == Does.GOES:
		memory.floor = _game.building.floor_of(place)
	if does in [Does.GOES, Does.ROAMS, Does.FOLLOWS]:
		own.is_done()
		_goal = []
		start(Does.ROAMS)


func _roam(delta: float) -> void:
	_brood.moves_on(self)
	if _game.building.floor_of(place) != _brood.floor_for(self) or own.guards and place != own.guards.place:
		_way_on = []
		start(Does.GOES)
		return
	if own.is_crawling(): # it uses the vents to get somewhere, and has no business in there
		start(Does.GOES)
		return
	if _meets_survivor() or own.takes_up() or own.finds():
		return
	_calls_from -= delta
	if _game.traces.now() >= asks_from:
		var one := _in_sight()
		if one and _game.squad.test_line.takes_in(self, one):
			return
		_room = _heard_in()
		if one == null and _room:
			own.goes_to(_room)
			return
		if one and not own.leaves_be(one) or not own.has_enough() and (mind.senses.since(Alife.SOMEBODY) < HEARD_THEM or _calls_from <= 0.0):
			_begin_calling()
			return
		_room = _door_to_try()
		if _room:
			own.goes_to(_room)
			return
	var suspect := own.room_to_try()
	if suspect:
		own.goes_to(suspect)
		return
	if _goal.is_empty() or go(_goal[0], _goal[1], WALKS * 0.8, delta):
		_play("idle")
		if _goal.is_empty() or _for > _goal[2]:
			_goal = _brood.somewhere(self)
			_for = 0.0
	else:
		_for = 0.0


func _come_to_door(delta: float) -> void:
	if _sees_survivor():
		start(Does.BEGS)
	elif own.finds():
		return
	elif _in_sight():
		_begin_calling()
	elif _room == "":
		_leave_door()
	elif place == Building.place(Building.ROOMS[_room][1]) and absf(x - Building.ROOMS[_room][2]) < 4.0:
		start(Does.KNOCKS)
	elif not own._walk(Building.place(Building.ROOMS[_room][1]), Building.ROOMS[_room][2], WALKS, delta, true):
		_leave_door()


## The flat on its floor in which it has just heard somebody, or "". Who that is it cannot tell.
func _heard_in() -> String:
	var known := mind.senses.last_known(Alife.SOMEBODY)
	if known.is_empty() or mind.senses.since(Alife.SOMEBODY) > HEARD_THEM:
		return ""
	var room := Building.home_of(Building.short(known.place))
	if room != Building.short(known.place) or not _is_flat_here(room) or own.has_enough() and not _game.is_locked(room):
		return ""
	mind.senses.lose(Alife.SOMEBODY)
	return room


## A flat on its floor in which it saw, heard or tracked the survivor. Now and then it tries one where it knows of nobody.
func _door_to_try() -> String:
	var known := mind.senses.last_known("player")
	var now := _game.traces.now()
	if memory.get("knows_home", false) and _is_flat_here(Flats.HOME):
		memory.erase("knows_home") # once, after that like any other door
		return Flats.HOME
	if known and now - known.at < WORTH_KNOCKING:
		var room := Building.home_of(Building.short(known.place))
		if room == Building.short(known.place) and _is_flat_here(room):
			return room
	if _tries_from < 0.0:
		_tries_from = now + randf_range(TRIES_DOOR.x, TRIES_DOOR.y) * 0.5
	if now < _tries_from:
		return ""
	_tries_from = now + randf_range(TRIES_DOOR.x, TRIES_DOOR.y)
	var rooms := Building.ROOMS.keys().filter(_is_flat_here)
	return rooms.pick_random() if rooms else ""


func _is_flat_here(room: String) -> bool:
	return Building.is_apartment(room) and Building.ROOMS.has(room) and GameMap.has(room) and _game.building.floor_of(Building.place(room)) == (own.errand_on if own.errand_on else _brood.floor_for(self))


func _knock() -> void:
	_play("raise")
	if _for < 0.4 or is_instance_valid(_voice):
		return
	DoorVoice.knock(_game, _room, 0.5, 3, randf() < PANICS)
	if _game.level.scene_file_path == Building.place(_room) and not _game.is_between_places() and _game.survivor.is_free():
		_voice = DoorVoice.at_door(_game, VoiceCall.new(false, _speaks_from_outside), WAITS_OUTSIDE)
	_game.speech.say(line("knocks"), self)
	_brood.call_for_help(self, Squad.KNOCK_LOUD)
	start(Does.OUTSIDE)


func _wait_outside(_delta: float) -> void:
	_play("idle")
	if _sees_survivor(): # they came out
		if is_instance_valid(_voice):
			_voice.queue_free()
		start(Does.BEGS)
	elif own.finds():
		return
	elif _in_sight():
		_begin_calling()
	elif _for > WAITS_OUTSIDE * (1.6 if memory.get("promised", false) else 1.0) and Conversation.current(_game) == null:
		memory.erase("promised")
		_leave_door()


## Up to them, and it does not let them out of its sight.
func _beg(delta: float) -> void:
	var man := _in_sight()
	if man and absf(man.x - x) < LEAPS_FROM and not is_talking() and goes_along_with(man):
		return
	if man and absf(man.x - x) < LEAPS_FROM and not is_talking() and not own.leaves_be(man):
		open_up(man)
		return
	lure.run(delta)


## Ahead of them, and back when they stay behind.
func _lead(delta: float) -> void:
	if _to.is_empty():
		open_up()
		return
	var near := _is_aware() and absf(_game.survivor.world_x - x) < 240.0
	_lags = 0.0 if near else _lags + delta
	if _saw_in or _lags > PATIENCE * 0.4 or _is_aware() and absf(_game.survivor.world_x - x) > RAN * 1.6:
		open_up()
		return
	if not near and _lags > 0.8:
		_play("idle")
		look_at_survivor()
		if _lags > 5.0 and _lags - delta <= 5.0 and is_here():
			_game.speech.say(["Please come, we don't have much time.", "It's this way. Come on.", "Why did you stop? It isn't far."].pick_random(), self)
		return
	if go(_to[0], _to[1], WALKS * 1.05, delta):
		_play("idle")
		if is_here():
			look_at_survivor()
			if _for > 1000.0 or _is_aware() and absf(_game.survivor.world_x - x) < 120.0:
				_game.speech.say("She's in here. Go on in.", self)
				open_up()


## It has made out the survivor, and goes up to them.
func _meets_survivor() -> bool:
	if own.is_crawling(): # nobody human is in there, so it does not pretend
		if _sees_survivor():
			open_up()
			return true
		return false
	if own.guards or not lure.may(): # whoever keeps watch leads nobody away from there
		return false
	_met_here = false
	start(Does.BEGS)
	return true


## They said no. It stands there and looks after them.
func _stay(delta: float) -> void:
	_play("idle")
	if _is_aware():
		look_at_survivor()
	if _for > Lure.RETURNS and not lure.outwitted and not memory.get("knows_home", false) and _refused == 1 and lure.talks < Lure.TALKS and _sees_survivor():
		start(Does.BEGS)
		_met_here = true
	elif _for > 20.0:
		if lure.outwitted:
			_goal = []
			start(Does.ROAMS)
		else:
			_refused = 0
			lure.lets_go()
	elif _is_aware() and absf(_game.survivor.velocity) > 150.0 and absf(_game.survivor.world_x - x) < RAN:
		open_up()
	if not _is_with_them() and delta > 0.0:
		_for += delta


# --- calling for help ---

func _begin_calling() -> void:
	_call_in = 0.0
	_bait = ""
	_bait_gap = INF
	_wary = 0.0
	told.clear()
	_way_on = []
	start(Does.CALLS)


## It stands there and calls. Whoever comes to help is taken. Whoever only stares, or turns back, has understood.
func _call_out(delta: float) -> void:
	_play("idle")
	if _sees_survivor() and _for > 1.0 and absf(_game.survivor.world_x - x) < RAN:
		_met_here = false
		start(Does.BEGS)
		return
	_call_in -= delta
	if _call_in <= 0.0:
		_call_in = CALLS_EVERY * randf_range(0.8, 1.3)
		_game.speech.say(line("pleads"), self, Speech.SHOUT)
		_brood.call_for_help(self, CALL_LOUD)
	var one := _in_sight()
	if one == null:
		var heard := mind.senses.last_known(Alife.SOMEBODY)
		if heard and heard.place == place and absf(heard.x - x) > 10.0:
			facing = signf(heard.x - x)
		if _bait and _bait_gap < NOTICES.x: # they turned round and left
			_wary += delta
			var who := _game.alife.who_is(_bait) as Person
			if _wary > SEEN_THROUGH * 0.5 and who:
				open_up(who)
				return
		if _for > CALLS_FOR:
			_calls_from = randf_range(CALLS_AGAIN.x, CALLS_AGAIN.y)
			mind.senses.lose(Alife.SOMEBODY)
			_goal = []
			start(Does.ROAMS)
		return
	if _game.squad.test_line.takes_in(self, one):
		return
	_for = minf(_for, CALLS_FOR * 0.6)
	facing = signf(one.x - x) if one.x != x else facing
	var gap := absf(one.x - x)
	if _plays_along(one): # it has time for those, and lets them come
		if gap < LEAPS_FROM:
			goes_along_with(one)
		return
	if one.id_of() != _bait:
		_bait = one.id_of()
		_bait_gap = gap
		_wary = 0.0
	if gap < LEAPS_FROM:
		open_up(one)
		return
	if gap < _bait_gap - COMES_NEARER:
		_bait_gap = gap
		_wary = maxf(0.0, _wary - 1.0)
	else:
		_wary += delta * (2.0 if gap > _bait_gap + 40.0 else 1.0)
	if _wary > SEEN_THROUGH:
		open_up(one)


# --- with the police ---

## They come to help, and they take whoever they find to where the others are. It would be a waste to open its face before that.
func _plays_along(one: Soldier) -> bool:
	return one is Officer and _game.alife.custody.may_take(self, one as Officer) and _game.alife.ascent.home() != ""


func goes_along_with(one: Soldier) -> bool:
	if not _plays_along(one) or is_open() or does == Does.GOES_ALONG:
		return false
	if _game.alife.stops.may_stop(self, one as Officer): # on the ground first, like everybody
		_game.alife.stops.begins(self, one as Officer)
		return true
	if _game.alife.custody.looks_into_eyes(self, one as Officer): # and that was it
		return true
	_game.alife.custody.take(self, one as Officer)
	var asked := _game.alife.holding.asks_for_id(self, one as Officer) # with the same luck and the same words as anybody
	if asked and not _game.alife.holding.has_papers(self):
		_game.alife.custody.hold(self)
		_game.speech.exchange(asked)
	elif _game.alife.holding.looks_first(one as Officer):
		_game.alife.custody.hold(self, true)
		_game.speech.exchange(asked + [[one, HoldingTalk.CELL_FIRST.pick_random()], [self, PoliceTalk.IT_COMES.pick_random()]])
	else:
		_game.speech.exchange(asked + [[one, PoliceTalk.at_home(_game, PoliceTalk.TAKES.pick_random())], [self, PoliceTalk.IT_COMES.pick_random()]])
	_way_on = []
	_waits = -1.0
	_lags = 0.0
	start(Does.GOES_ALONG)
	return true


## Behind them like anybody else, down the stairs, through the door, and into the middle of them.
func _go_along(delta: float) -> void:
	var custody := _game.alife.custody
	var by := custody.escort_of(self)
	var post := Building.place(_game.alife.ascent.home())
	if custody.is_held(self) and _game.alife.holding.can_hold():
		if place == Holding.cells() and by and _game.alife.holding.walks_in(self, by, delta):
			return
	elif place == post:
		_stand_among_them(delta)
		return
	_lags = _lags + delta if by == null and not _game.alife.arrests.is_sent(self) else 0.0
	if _lags > ALONE_FOR or _game.alife.ascent.home() == "":
		_way_on = []
		start(Does.ROAMS)
		return
	var to := custody.follows(self, by, delta) if by else [post, _game.building.width(post) * 0.5, WALKS]
	if to.is_empty():
		_play("idle")
		facing = signf(by.x - x) if by.x != x else facing
	else:
		_walk_far(to[0], to[1], to[2], delta)


func _stand_among_them(delta: float) -> void:
	if yields.cuffed:
		yields.uncuff()
	var one := _in_sight()
	var middle := _game.building.width(place) * 0.5
	if _waits < 0.0:
		_waits = randf_range(Custody.WAITS.x, Custody.WAITS.y)
	if one and absf(one.x - x) > LEAPS_FROM * 0.6:
		walk_to(_within(one.x - signf(one.x - x) * LEAPS_FROM * 0.5), WALKS * 0.8, delta)
	elif one == null and absf(middle - x) > 20.0:
		walk_to(middle, WALKS * 0.8, delta)
	else:
		_play("idle")
	_waits -= delta
	if _waits <= 0.0 and (one or _waits < -40.0):
		_game.alife.custody.has_come_in(self)
		if one:
			memory.among_them = TAKES_AMONG_THEM
			open_up(one)
		else:
			start(Does.ROAMS)


## On foot to any floor, by the doors that people use.
func _walk_far(to: String, to_x: float, speed: float, delta: float) -> void:
	if place == to:
		walk_to(_within(to_x), speed, delta)
		return
	if _way_for != [place, to] or _way_on.is_empty() and _lived >= _no_way_until:
		_way_for = [place, to]
		var list := Walking.find(_game, place, x, to, to_x, _game.alife.following.opens(self), {}, self)
		_way_on = list[0] if list else []
		if list.is_empty():
			_game.alife.following.cannot_get_there(self)
		_no_way_until = _lived + LOOKS_AGAIN
	if _way_on.is_empty():
		_play("idle")
	elif walk_to(_within(_way_on[1]), speed, delta):
		if _way_on[3] == Building.Way.DOOR:
			_game.sounds.play_from(place, _game.building.door_sound(place, _way_on[0]), _game, x, 0.4)
		_game.place_called(_way_on[0])
		enter(_way_on[0], _way_on[2])
		_way_on = []


# --- the face opens ---

func open_up(at: Person = null) -> void:
	if is_open() or does == Does.DEAD:
		return
	yields.uncuff() # nothing holds those arms
	yields.go(Surrender.Pose.STANDS)
	_prey = at
	_prey_id = at.id_of() if at else "player"
	_leaps = LEAPS_FOR if at and absf(at.x - x) < LEAPS_FROM * 1.2 else 0.0
	_opens_for = Cast.of("convert", "opens") * (LEAPS_OPEN / OPENS if _leaps > 0.0 else 1.0)
	var talking := Conversation.current(_game)
	if talking and talking.with == self:
		talking.close()
	if is_instance_valid(_voice):
		_voice.queue_free()
	memory.erase("leads")
	start(Does.OPENS_UP)
	_was_at = ["", 0.0]
	_lost = 0.0
	_turn_to_prey()
	_game.sounds.play_from(place, "tears_%d" % randi_range(0, 2), _game, x, 1.0)
	_game.alife.noise(place, x, TEARS_LOUD, self, false, "tears")
	_game.squad.senses.hear_face(place, x, id_of(), TEARS_LOUD)
	if is_here():
		memory.known = true
		_game.needs.take({"sanity": -0.08})


## Somebody comes to where it rests. Its face is open already.
func leaves_rest(at: Person = null) -> void:
	_prey = at
	_prey_id = at.id_of() if at else "player"
	_was_at = ["", 0.0]
	_lost = 0.0
	start(Does.HUNTS)
	_turn_to_prey()
	screams()
	if is_here():
		memory.known = true


func _open() -> void:
	_play("idle")
	var was := stage
	stage = clampi(1 + int(_for / _opens_for * 4.0), 1, 4)
	if stage != was and stage > 1:
		_game.sounds.play_from(place, ["squelch_0", "bones", "squelch_1"][stage - 2], _game, x, 0.8)
	if _for >= _opens_for:
		screams()
		start(Does.HUNTS)


## It has somebody, and everybody shall know: heard across floors. The Father comes to see, and so do others of its kind.
func screams() -> void:
	if _lived - _screamed < SCREAMS_AGAIN:
		return
	_screamed = _lived
	var loud: float = Cast.of("convert", "screams")
	_game.sounds.play_shot(place, "convert_screams", _game, x, minf(loud, 1.0) * 0.9)
	_game.hint_from(place, x, loud)
	_game.mimic.hear(place, x, loud, true)
	_game.alife.noise(place, x, loud, self, false, "yells", SCREAM_CARRIES)
	_game.squad.hear_it(place, x, loud, SCREAM_CARRIES)
	_brood.rally(self, loud)


func _turn_to_prey() -> void:
	var known := mind.senses.last_known(_prey_id)
	if known and known.place == place and absf(known.x - x) > 2.0:
		facing = signf(known.x - x)


func _hunt(delta: float) -> void:
	stage = 4
	var senses := mind.senses
	var sees := senses.has(_prey_id)
	_lost = 0.0 if sees else _lost + delta
	_leaps = maxf(0.0, _leaps - delta)
	if _for <= delta * 1.5: # it has just begun
		_charges = Cast.of("convert", "charges_for")
		_pants = 0.0
	if _pants > 0.0:
		_pants -= delta
		_play("idle")
		_turn_to_prey()
		if _pants <= 0.0:
			_charges = Cast.of("convert", "charges_for")
			_was_at = ["", 0.0]
		return
	_charges -= delta
	if not sees:
		var other := _in_sight()
		if other: # this one will do
			_prey = other
			_prey_id = other.id_of()
			return
		if _prey and _sees_survivor():
			_prey = null
			_prey_id = "player"
			return
	var known := senses.last_known(_prey_id)
	if known.is_empty() or _lost > Cast.of("convert", "forgets") or _prey and not _prey.is_out():
		_close()
		return
	if _touches_prey():
		_take()
		return
	if _charges <= 0.0 and Cast.of("convert", "pants") > 0.0:
		_pants = Cast.of("convert", "pants") + randf_range(-PANTS_VARY, PANTS_VARY)
		_game.sounds.play_from(place, "mimic_breath", _game, x, 0.6)
		return
	if place == known.place and absf(known.x - x) < 8.0 and not sees:
		if _prey_id == "player" and senses.track(_prey_id): # the floor says where they went
			return
		if _prey and _looked_at != [known.place, known.at, known.n]: # nobody here: on into the room, the way they must have gone
			_looked_at = [known.place, known.at, known.n]
			var wide := _game.building.width(place)
			var side := facing if x > 200.0 and x < wide - 200.0 else signf(wide / 2.0 - x)
			_on_to = _within(x + side * randf_range(RUNS_ON.x, RUNS_ON.y))
	if _on_to >= 0.0 and not sees and place == known.place:
		if walk_to(_on_to, RUNS_AT * swift() * Cast.of("convert", "charges"), delta):
			_on_to = -1.0
		return
	_on_to = -1.0
	if place == known.place and absf(known.x - x) < 8.0 and not sees or _looked_at == [known.place, known.at, known.n] and not sees:
		_play("idle") # it looks about
		if fmod(_lost, 1.2) < delta:
			facing = -facing
		return
	if not go(known.place, known.x, RUNS_AT * swift() * (LEAPS if _leaps > 0.0 else Cast.of("convert", "charges")) * (AFTER_MEN if _prey else 1.0), delta) and _way_on.is_empty() and place != known.place: # no way in
		_play("idle")


## The Father sent it although it has had its kill that day: a blow, and then it is gone, and everybody has heard where.
func _scare() -> void:
	_game.survivor.be_struck(x)
	_game.needs.take({"sanity": -SCARES})
	_game.sounds.play_from(place, "tears_1", _game, x, 1.0)
	stage = 0
	_prey_id = "player"
	mind.senses.lose("player")
	own.is_done()
	start(Does.HIDES)


## It has hold of them: they are within its arms, and not in a closet that it did not see them go into.
func _touches_prey() -> bool:
	if _prey:
		var before: float = _was_at[1] if _was_at[0] == place else x
		_was_at = [place, x]
		return _prey.place == place and _prey.x > minf(before, x) - REACHES and _prey.x < maxf(before, x) + REACHES and _is_clear_to(_prey.x)
	var survivor := _game.survivor
	return _is_with_them() and absf(survivor.world_x - x) < REACHES + 4.0 and _is_clear_to(survivor.world_x) and (_saw_in or not survivor.is_hidden() and not survivor.is_hiding())


func _take() -> void:
	if _prey == null:
		if _game.is_seized() or _game._dying:
			return
		if own.only_scares():
			_scare()
			return
		if _game.inventory.plates():
			start(Does.KILLS)
			_game.seized_by(x)
			_game.sounds.play_from(place, "tears_1", _game, x, 1.0)
			return
		own.has_had_one()
		var shows := ConvertKill.can(_game, self, _game.survivor)
		start(Does.KILLS)
		_game.seized_by(x)
		if shows:
			kill = _brood.show_kill(self, _game.survivor)
		else:
			_game.sounds.play_from(place, "tears_1", _game, x, 1.0)
		return
	if int(memory.get("among_them", 0)) <= 1 and ConvertKill.can(_game, self, _prey): # one after the other has to go faster
		kill = _brood.show_kill(self, _prey)
		_prey.start(Soldier.Does.HELD)
		start(Does.KILLS)
		return
	finishes_off(_prey)
	_goes_on()


## They are dead.
func finishes_off(dead: Object) -> void:
	if dead is Survivor:
		_game.needs.take({"sanity": -0.2})
		_game.event_log.hurt(_game.survivor, "convert", self)
		guilt.has_killed()
		return
	if dead is Folk:
		_game.alife.lose(dead, self)
	elif dead is Soldier:
		_game.squad._lose(dead, self)
	own.has_killed(dead)
	_prey = null


## Called once they lie there, see ConvertKill.
func is_done_killing() -> void:
	kill = null
	if _game._dying:
		does = Does.HUNTS
		_close()
		_goal = []
	else:
		_goes_on()


func _goes_on() -> void:
	if memory.has("among_them"): # they let it in, and it takes the next one before they understand
		memory.among_them = int(memory.among_them) - 1
		var next := _in_sight() if memory.among_them > 0 else null
		if next:
			_prey = next
			_prey_id = next.id_of()
			_leaps = LEAPS_FOR
			return
		memory.erase("among_them")
	_close()
	if not cell.holds():
		own.takes_up() # home with them


func _kill() -> void:
	_play("idle")
	if kill and kill.who is Survivor and kill.is_deadly() and not _game._dying and kill.now > KillMoves.FATAL[kill.kind] + ConvertKill.DARK_AFTER:
		_game._die()
	if kill == null and _prey == null and _game.inventory.plates():
		if _for > Mimic.PLATES_HOLD:
			start(Does.STUNNED)
			_game.vest_holds()
		return
	if kill == null and _for > 0.55:
		does = Does.HUNTS
		_game.survivor.let_go()
		_game.needs.take({"sanity": -0.2})
		_game.event_log.hurt(_game.survivor, "convert", self)
		_game._die()
		_close()
		_goal = []


## The face goes shut again, as if nothing had been.
func _close() -> void:
	stage = 0
	_goal = []
	_prey = null
	_prey_id = "player"
	_calls_from = randf_range(CALLS_AGAIN.x, CALLS_AGAIN.y)
	mind.senses.lose(Alife.SOMEBODY)
	asks_from = _game.traces.now() + (randf_range(0.3, 1.0) if _lost > 0.0 or memory.get("asked", false) == false else randf_range(4.0, 8.0))
	memory.erase("asked")
	start(Does.ROAMS)


# --- light and bullets ---

func _is_lit_up() -> bool:
	var survivor := _game.survivor
	return is_here() and _game.flashlight.on and not survivor.is_hiding() and absf(survivor.world_x - x) < BEAM * _game.flashlight.far() and (x - survivor.world_x) * _game.flashlight.side(survivor) > 0.0


## Of all lights only a beam in its open face bothers it. Violet ones do nothing to it, unlike to the Mimic.
func _mind_light(_delta: float) -> void:
	if does == Does.HUNTS and _free <= 0.0 and (_is_lit_up() or _game.squad.lights(place, x) and _prey == null):
		be_dazed()


func be_dazed() -> void:
	if does in [Does.HUNTS, Does.OPENS_UP]:
		stage = 4
		start(Does.STUNNED)
		_game.sounds.play_from(place, "convert_hurt", _game, x, 0.7)


func be_struck() -> void:
	if does == Does.KILLS and kill and not kill.is_deadly(): # it lets go of them
		start(Does.STUNNED)
	elif is_open():
		be_dazed()
	else:
		open_up(_in_sight() if not _sees_survivor() else null)


## By something that nobody aimed at it. In company it shows what it is.
func be_shocked() -> void:
	hits += SHOCK
	if hits >= bears():
		die()
	elif is_open():
		start(Does.STUNNED)
	elif _in_sight() or _sees_survivor():
		open_up(_in_sight() if not _sees_survivor() else null)


func use_hands() -> void:
	_play("idle")


func rest_hands() -> void:
	_play("idle")


## By a bullet of that gun, before be_shot.
func be_pushed(from_x: float, gun: Dictionary) -> void:
	blows.add(_game, x, from_x, gun)
	_by_shell = gun.has("cone")
	loose.jerk(from_x, 2.6 if gun.has("cone") else 1.0)


func be_shot(from_x: float, bullets := 1.0) -> void:
	if not is_out():
		return
	hits += bullets
	_hit_from = from_x
	if hits >= bears():
		die()
		return
	mind.senses.notice(Alife.SOMEBODY, place, from_x) # the flash
	if does == Does.HIDES and is_open():
		leaves_rest(_in_sight() if not _sees_survivor() else null)
	elif is_open():
		if _staggers(bullets):
			if _by_shell:
				_reels = signf(x - from_x) * REELS
			else:
				x = _game.alife.holding.up_to(self, _within(x + signf(x - from_x) * 14.0))
			start(Does.STUNNED)
	else:
		open_up(_in_sight() if not _sees_survivor() else null)


## Whether that one stops it for a moment. While it kills somebody every one does, or nobody could be saved.
func _staggers(bullets: float) -> bool:
	_shaken += bullets
	var is_blown: bool = _by_shell and _luck.randf() < Cast.of("convert", "pellet_staggers")
	if _shaken < STAGGERS and not is_blown and not (does == Does.KILLS and kill and not kill.is_deadly()):
		return false
	_shaken = 0.0
	return true


## What one bullet of that gun does to it, next to one of a rifle.
func worth_of(of_gun: Dictionary) -> float:
	if not of_gun.has("pellets"):
		return 1.0
	return bears() / remap(clampf(bears(), BEARS, MOST_BEARS), BEARS, MOST_BEARS, SHELLS.x, SHELLS.y) / of_gun.pellets


func die() -> void:
	_game.event_log.died(self)
	needs.levels.health = 0.0
	stage = 4
	_brood.has_died(self)
	does = Does.DEAD
	visible = false


func _within(at: float) -> float:
	var level := _game.place_called(place)
	return clampf(at, level.walk_from, level.walk_to)


# --- getting about ---

## In the ventilation it is on its belly all the time.
func low() -> float:
	return 1.0 if Building.is_duct(place) else super()


## Neither a shut door nor steel between them.
func _is_clear_to(at_x: float) -> bool:
	return Walking.shut_between(_game, place, x, at_x) == null and Senses.doors_between(_game, place, x, at_x).is_empty()


func _is_with_them() -> bool:
	return place == _game.level.scene_file_path and not _game.is_between_places()


func walk_to(to: float, speed: float, delta: float) -> bool:
	if yields.is_down():
		return false
	var at := _game.alife.holding.up_to(self, to)
	return super(at, speed * (Surrender.PACE if yields.cuffed else 1.0), delta) and at == to


## Towards a spot anywhere on its floor. True once there. To another floor it only goes after somebody, and with a body: see
## ConvertHunt.
func go(to: String, to_x: float, speed: float, delta: float) -> bool:
	if place == to:
		if _game.building.is_barred(place, x, to_x):
			_way_on = []
			return true
		Walking.open_ahead(_game, place, x, signf(to_x - x))
		return walk_to(_game.place_called(place).to_stand(to_x), speed, delta)
	var asked := [place, to]
	if _way_for == asked and _way_on.is_empty() and _lived < _no_way_until:
		return not is_open()
	if _way_for != asked or _way_on.is_empty():
		_way_for = asked
		_way_on = _game.building.route(place, x, to, to_x, false, -1 if does == Does.HUNTS else _game.building.floor_of(place))
		if _way_on and _way_on[3] == Building.Way.DOOR and _is_shut(_way_on[0]):
			_way_on = []
	if _way_on.is_empty() or not _way_on[3] in [Building.Way.DOOR, Building.Way.CORNER] + ([Building.Way.STAIRS] if does == Does.HUNTS else []):
		_way_on = []
		_no_way_until = _lived + LOOKS_AGAIN
		return not is_open()
	if walk_to(_within(_way_on[1]), speed, delta):
		if _way_on[3] == Building.Way.DOOR:
			_game.sounds.play_from(place, _game.building.door_sound(place, _way_on[0]), _game, x, 0.4)
		enter(_way_on[0], _way_on[2])
		_way_on = []
	return false


## Locked, boarded or blocked. Whoever lived here has no key any more.
func _is_shut(to: String) -> bool:
	for path: String in [place, to]:
		if _game.building.doors.has(path) and _game.is_locked(Building.short(path)):
			return true
	return false


func _is_heard_by_mimic() -> bool:
	return false


func _show_walk(speed: float) -> void:
	_play("run" if speed >= RUNS_AT * swift() else "walk")


func _play(clip: String) -> void:
	if clip != _clip:
		_clip = clip
		_time = 0.0


## How much the picture around it tears, from 0 to 1. It swells and sinks every few seconds, so that one catches a glimpse.
func torments() -> float:
	if kill and kill.is_drawing(self):
		return maxf(0.45, 0.6 * minf(kill.torn(), 1.0))
	return Distortion.AROUND + 0.22 * sin(_for * 1.8) if is_open() else 0.0


## How badly the picture tears at its open face, and how much of a lamp near it goes out, see Distortion.
func tears_face() -> float:
	return Distortion.AT_FACE


func dims_lamps() -> float:
	return Distortion.LAMPS.x


## The middle of its face, in the room.
func face_at() -> Vector2:
	if kill and kill.is_drawing(self):
		return kill.face_at()
	if loose.visible:
		return loose.figure.face_now()
	return Vector2(x + facing * 9.0, position.y - (28.0 if low() > 0.0 else 106.0))


## How much the picture of it glitches: a lot while the face comes open, and never little afterwards.


func _torn() -> float:
	if does == Does.OPENS_UP:
		return 1.3 * minf(1.0, _for / 0.5)
	return 0.85 + 0.25 * sin(_for * 1.3) if is_open() else 0.0


func _dress() -> void:
	_body.texture = Folk.dressed(_dressed_as()) if resident(career) else Wardrobe.person(career, is_woman(), "")


## Their clothes are put on bit by bit while nobody sees them, so the picture does not stop when they come into view. True
## while there was something left to do.
func get_ready() -> bool:
	if _body.texture:
		return false
	if not Wardrobe.prepare(_wears_now(), is_woman()):
		_dress()
	return true


func _wears_now() -> Dictionary:
	if _wears.is_empty():
		_wears = _dressed_as().wears if resident(career) else Wardrobe.worn_by(career)
	return _wears


func show_now() -> void:
	show_themselves()


func show_themselves() -> void:
	visible = is_shown() and passing == null and not (kill and kill.is_drawing(self))
	if not visible:
		return
	if _body.texture == null:
		_dress()
	position = Vector2(floorf(x), _game.survivor.ground() + FEET - roundf(_game.place_called(place).height_at(x)))
	z_index = 1 if is_open() and low() <= 0.0 else 0
	var clip: Array = CLIPS[_clip]
	var i := int(_time * clip[2]) % (clip[1] as int)
	match _clip:
		"walk": i = int(_way / 63.0 * clip[1]) % (clip[1] as int)
		"run": i = int(_way / 150.0 * clip[1]) % (clip[1] as int)
		"raise": i = mini(int(_time * clip[2]), clip[1] - 1)
		"rise": i = clampi(2 - int(_for / BENT_FOR * 3.0), 0, 2)
	var of := "w_" if is_woman() else ""
	var open := 4 if unmasked else stage
	_face.texture = load(ART % Wardrobe.open_face(is_woman(), open, _wears_now())) if open > 0 else null
	_claws.texture = load(CLAWS % [of, 1 if open < 3 else 2]) if open > 1 else null
	for sprite: Sprite2D in [_body, _claws, _face]:
		sprite.visible = true
		sprite.frame = Folk.low_picture(low(), _way) if low() > 0.0 and does != Does.DEAD else clip[0] + i
		sprite.flip_h = facing < 0.0
	if yields.is_on():
		_give_up()
	else:
		yields.put_away()
		_raise_hands()
	if loose.is_wanted():
		loose.move(get_process_delta_time())
		for sprite: Sprite2D in [_body, _claws, _face]:
			sprite.visible = false
	elif loose.visible:
		loose.put_away()
	Guise.disturb([_body, _claws, _face], _torn())
	if does == Does.STUNNED: # it holds itself upright, barely
		_face.position.x = roundf(sin(_for * 9.0))
	else:
		_face.position.x = 0.0


## Down on the floor or in handcuffs, like anybody else. A face that is about to come open does not show down there.
func _give_up() -> void:
	if _hands:
		_hands.visible = false
	var about := Folk.DATA.merged(looks(), true)
	var look := FolkArms.look_of(about, Folk.key_of(about))
	if not yields.show_on(look, about, Folk.key_of(about), facing, 0.0, _time, ArmedLook.has(_body.frame) and low() <= 0.0, stains):
		_dress()
		return
	_body.texture = look.ahead
	if yields.is_drawn_down():
		_body.frame = Surrender.NOTHING
	_face.visible = not yields.is_drawn_down()
	_claws.visible = false
	var near := roundf(Corpse.NEARER.x * yields.how_low())
	position.y += near
	z_index = 1 if near > 0.0 else z_index


## In front of a gun, like anybody else.
func _raise_hands() -> void:
	var gunpoint := _game.alife.gunpoint
	var up := gunpoint.has_hands_up(self)
	if _hands == null:
		if not up:
			return
		_hands = HandsUp.new()
		add_child(_hands)
	_hands.move(up and low() <= 0.0, gunpoint.way_of(self) == Gunpoint.Way.BEGS, get_process_delta_time())
	_hands.visible = _hands.visible and stage == 0 and ArmedLook.has(_body.frame)
	if _hands.visible:
		var about := _dressed_as() if resident(career) else {career = career, woman = is_woman(), wears = {}}
		var look := FolkArms.look_of(about, Folk.key_of(about))
		_body.texture = look.ahead
		_hands.lay_on(_body, look, "", facing if facing else 1.0, _time)
	else:
		_dress()


func _draw_stains() -> void:
	if stains and _body.texture and not yields.is_drawn_down():
		Blood.paint(_body, _body.texture, Blood.cell_of(_body), stains, _body.flip_h)


func to_save() -> Dictionary:
	var kept := super()
	kept.merge({guilt = guilt.to_save(), stains = stains.map(func(one: Vector3) -> Array: return [one.x, one.y, one.z]), yields = yields.to_save(), career = career, hits = hits, asks_from = asks_from, mind = mind.to_save(), soldier = self is TurnedSoldier, own = own.to_save()})
	return kept
