class_name TurnedSoldier
extends Convert
## One of the soldiers, dead, whom the Father has taken home and turned. It keeps his body, his uniform, his voice and his
## rifle, and goes from door to door as he did: come out, hands up, you will be cuffed. It never fires. Once somebody is
## out there with it, it drops the rifle, and the head bursts out of the mask. After whoever gets away it goes from door to
## door with that face. When it finds nobody it goes back for the rifle, closes up, and is a soldier again.
##
## What it knows it knows from its own eyes and ears, like every convert. Its comrades and residents are fooled like the
## survivor. A comrade who gets a good look at it knows that this man is dead. What gives it away is in TurnedTalk.

const LOOKS := ["james", "conner", "pilot"]
const OTHERS := {"james": "Wells", "conner": "Rynn", "pilot": "Rynn"}
## What each has in the hands, and lets fall.
const GUNS := {"james": "mp5", "conner": "mp5", "pilot": "p12"}
## Rounds in the gun of one that the console or a check made.
const LEFT := Vector2i(4, 11)
## Its sheet, art/turned_<look>.png: size of a picture, and each clip as [first, how many, pictures a second]. Without the
## rifle in its hands it has pictures of its own as a soldier, too. See source_art/turned.
const SHEET := Vector2i(12, 10)
const PICTURE := Vector2(208, 184)
const OWN := {
	"drop": [0, 4, 9.0], "turn": [4, 17, 0.0], "stand": [21, 9, 5.0], "stalk": [30, 8, 0.0], "run": [38, 13, 0.0], "bite": [51, 7, 14.0],
	"cower": [58, 12, 9.0], "die": [70, 12, 13.0], "down": [82, 2, 0.0], "crawl": [84, 7, 0.0],
	"bare": [91, 1, 1.0], "bare_walk": [92, 9, 0.0], "bare_knock": [101, 13, 8.0],
}
## From the feet line up to the middle of a picture.
const MIDDLE := 88.0
## How far one round of steps gets it.
const STEPS := {"stalk": 62.0, "run": 165.0, "crawl": 52.0, "bare_walk": 62.0}
## The rows of a picture with the head in it, for the glitch.
const HEAD := Vector2(8.0, 72.0)
## How much of the light around it goes, and how far its face sinks into the dark. One is meant to see this one: the lamp on
## the broken helmet burns once the head has burst, weak and uneven, and shines into the mouth.
const DARKENS := 0.8
const SINKS := 0.5
## The designer wants it difficult to look at: how badly its own picture breaks up all the time, up to 1.4.
const HURTS_EYES := 0.6
const LAMP := Vector2(30.0, -118.0)
const LAMP_LOW := Vector2(44.0, -62.0)
const LAMP_SHINES := 0.45
const HEAD_OF_SOLDIER := Vector2(2.0, 40.0)

## Seconds until the rifle is on the floor, and then until the thing stands there. The same when it leaps at somebody.
const DROPS := 0.55
const TURNS := 2.7
const DROPS_FAST := 0.25
const TURNS_FAST := 0.9
const BURSTS := 3.0
const SHUTS_IN := 3.2
const FALLS := 0.95
## Vest, helmet, and whatever else is in there now: so many bullets each of them takes, or so many shells that hit it squarely. It was
## drawn when he got up. Every so many bullets stop it for a moment.
const BULLETS := Vector2i(10, 14)
## Knocks, evenly. The real ones knock once.
const KNOCKS := 5
## How long it stands there before it speaks.
const THEN := 0.85
## Seconds from the handcuffs until it lets go of itself.
const AFTER_CUFFS := 1.6
## Seconds that it goes from door to door with its face open, that it beats at one, and for the way back to the rifle.
const PROWLS_FOR := 80.0
const BANGS_FOR := 3.6
const FETCHES_FOR := 60.0
const STALKS := 92.0
const BANG_LOUD := 1.1
## What the sight of it takes, at once and each second, next to what every open face takes.
const SHOCKS := 0.1
const HORROR := 0.01
## Within this distance a comrade with a light on it needs so many seconds to understand whom he sees.
const KNOWN_FROM := 330.0
const KNOWN_IN := 2.2

## The clips of the living one.
var _clips := Soldier.CLIPS
var has_gun := true
var gun: Item
## Where the rifle lies: [place, x], or [].
var gun_at := []
## Seconds from the first knock until it speaks, 0 before it has knocked.
var _knocked := 0.0
var _knock_in := 0.0
## Seconds until the handcuffs have done their work, or below 0.
var _cuffed := -1.0
var _prowls := 0.0
## The door it is on its way to, and those it has been at.
var _door := ""
var _been := []
var _drops_for := DROPS
## How long each of the others has looked at it.
var _looked := {}
var _of_soldier := true
var _glitch: ShaderMaterial
var _lamp := PixelLight.new()


## Only in his uniform. Somebody who took it off him has seen to that.
static func can_become(one: Carrion.Remains) -> bool:
	return one.id.begins_with("fallen:") and one.id.get_slice(":", 1) in LOOKS and not one.body.stripped


## The gun that the dead man still had, with what was left in it. Without one it comes with empty hands.
func take_gun(body: Corpse) -> void:
	has_gun = false
	for i in body.items.size():
		if body.items[i] and body.items[i].id == GUNS[career]:
			gun = body.items[i]
			has_gun = true
			body.items[i] = null
			return


func setup(game: Game, brood: Converts, who: String) -> void:
	look = who
	gun = Item.new(GUNS[who])
	gun.rounds = randi_range(LEFT.x, LEFT.y)
	_clips = Pilot.HERS if who == "pilot" else Soldier.CLIPS
	super(game, brood, who)
	_face.visible = false
	_claws.visible = false
	visibility_layer = PixelRenderer.ART # light falls on them as on the soldiers, and not only on the wall behind
	_body.visibility_layer = PixelRenderer.ART
	_lamp.kind = PixelLight.Kind.GLOW
	_lamp.color = Color(1.0, 0.93, 0.8)
	_lamp.reach = 46.0
	_lamp.halo = 0.35
	_lamp.energy = 0.0
	_lamp.switched_on = false
	_lamp.needs_power = false
	_lamp.can_falter = false
	add_child(_lamp)


# --- who it was -----------------------------------------------------------------------------------------------------------

func is_woman() -> bool:
	return false


func name_of() -> String:
	return Cast.called(career)


## A resident is a pilot, too.
func id_of() -> String:
	return "convert:lieutenant" if career == "pilot" else super()


func dead_picture() -> String:
	return "res://art/dead_turned_%s.png" % career


func bears() -> int:
	if memory.get("hatched", false):
		return BULLETS.y
	if not memory.has("bears"):
		memory.bears = randi_range(BULLETS.x, BULLETS.y)
	return memory.bears


func haunts() -> float:
	return lerpf(0.35, DARKENS, smoothstep(0.2, 0.9, _how_open()))


func line(what: String) -> String:
	return {"knocks": TurnedTalk.KNOCKS, "pleads": TurnedTalk.PLEADS, "calls": TurnedTalk.CALLS, "blinks": TurnedTalk.BLINKS}[what].pick_random()


## The label must not tell it from the real one.
func seen_as() -> String:
	return Names.shown(self) if is_here() else ""


func first_name() -> String:
	return ""


func answer() -> String:
	return "Go ahead, I'm listening."


func talk() -> Dictionary:
	return lure.tree()


func face() -> Texture2D:
	return load("res://art/faces/%s.png" % career)


func portrait() -> Array:
	return [Soldier.frames(career), Soldier.FACE_AT]


## The name is right, and the branch is the other one's.
func words() -> Dictionary:
	var right: String = SoldierTalk.SERVICE[surname()]
	return {hails = SoldierTalk.hails(surname(), "Marines" if right == "Navy" else "Navy"), surname = surname(), right = "Navy" if right == "Navy" else "a Marine",
		other = OTHERS[career], hour = VoiceCall.hour_words(_game.clock.hour)}.merged(LureTalk.words(self))


func _speaks_from_outside(voice: DoorVoice) -> void:
	Conversation.open(_game, voice.global_position, "At the door", Dialogue.new(_game.doings.talk_of(self, _game.hearsay.talk_of(self, TurnedTalk.DOOR)), self).step, null, false)
	_for = 0.0


# --- what it does ---------------------------------------------------------------------------------------------------------

func is_open() -> bool:
	return super() or does in [Does.PROWLS, Does.BANGS, Does.FETCHES, Does.SHUTS, Does.FALLS]


func live(delta: float) -> void:
	super(delta)
	if not is_out():
		return
	_mind_comrades(delta)
	if is_here() and is_open() and not does in [Does.SHUTS, Does.FALLS] and not _game.watching_someone() and _game.sight.visible_at(x) > 0.5 and _is_clear_to(_game.survivor.world_x):
		_game.needs.take({"sanity": -HORROR * delta})


func _live_on(delta: float) -> void:
	match does:
		Does.PROWLS: _prowl(delta)
		Does.BANGS: _bang(delta)
		Does.FETCHES: _fetch(delta)
		Does.SHUTS: _shut()
		Does.FALLS:
			if _for >= FALLS:
				super.die()


## They all heard on the radio that he is dead. From afar he is a comrade all the same, and up close it takes a moment.
func _mind_comrades(delta: float) -> void:
	for man: Soldier in _game.squad.everybody():
		var id := man.id_of()
		if is_open() or not man.is_out() or not man.is_awake() or man.place != place or absf(man.x - x) > KNOWN_FROM or not man.mind.senses.has(id_of()) or man.mind.knows_face(id_of()):
			_looked.erase(id)
			continue
		_looked[id] = _looked.get(id, 0.0) + delta
		if _looked[id] >= KNOWN_IN:
			man.mind.remember_face(id_of())
			_game.speech.say("%s? No. %s is dead. That's not %s! Light it up!" % [surname(), surname(), "her" if career == "pilot" else "him"], man, Speech.SHOUT)


## At the door it does what they do, and nearly gets it right.
func _knock() -> void:
	if _for < 0.4 + _knocked:
		return
	if _knocked == 0.0:
		_knocked = DoorVoice.knock(_game, _room, 0.5, KNOCKS, randf() < PANICS) + THEN
		_brood.call_for_help(self, Squad.KNOCK_LOUD)
		return
	_knocked = 0.0
	if _game.level.scene_file_path == Building.place(_room) and not _game.is_between_places() and _game.survivor.is_free():
		_voice = DoorVoice.at_door(_game, VoiceCall.new(false, _speaks_from_outside), WAITS_OUTSIDE)
	var says := "%s. Time is %s. %s" % [words().hails, words().hour, line("knocks")]
	if _game.level.scene_file_path == Building.place(_room):
		DoorVoice.speak(_game, _room, says)
	else:
		_game.speech.say(says, self)
	start(Does.OUTSIDE)


## Up to them, with orders.
func _beg(delta: float) -> void:
	if _cuffed >= 0.0:
		_cuffed -= delta
		if _cuffed < 0.0:
			open_up()
		return
	super(delta)


func puts_on_cuffs() -> void:
	_game.squad.escort.cuffs.put_on()
	_cuffed = AFTER_CUFFS
	_for = 0.0


func is_called_out() -> void:
	open_up()


## At the door it was told that it is not him. It does not go away quietly.
func scratches() -> void:
	open_up()


func open_up(at: Person = null) -> void:
	if is_open() or does == Does.DEAD:
		return
	_cuffed = -1.0
	super(at)
	_drops_for = 0.0 if not has_gun else (DROPS_FAST if _leaps > 0.0 else DROPS)
	_opens_for = _drops_for + (TURNS_FAST if _leaps > 0.0 else TURNS * Cast.of("convert", "opens") / OPENS)
	if is_here():
		_game.needs.take({"sanity": -SHOCKS})


func _open() -> void:
	if _for >= _drops_for * 0.8:
		_drop_gun()
	if _for < _drops_for:
		return
	var was := stage
	stage = clampi(1 + int((_for - _drops_for) / (_opens_for - _drops_for) * 4.0), 1, 4)
	if stage != was:
		_game.sounds.play_from(place, ["tears_2", "squelch_0", "bones", "squelch_1"][stage - 1], _game, x, 0.9)
	if _for >= _opens_for:
		screams()
		_prowls = PROWLS_FOR
		_been.clear()
		start(Does.HUNTS)


func _drop_gun() -> void:
	if not has_gun:
		return
	has_gun = false
	gun_at = [place, _within(x + facing * 34.0)]
	Stash.drop(_game.place_called(place), gun, gun_at[1])
	_game.sounds.play_from(place, "scrap", _game, gun_at[1], 0.9)
	_game.hint_from(place, gun_at[1], 0.6)
	_game.alife.noise(place, gun_at[1], 0.6, self)


## [where it lies in, which spot], or [] when somebody took it.
func _find_gun() -> Array:
	if gun_at.is_empty():
		return []
	for node in _game.place_called(gun_at[0]).get_children():
		var heap := node as Stash
		if heap and heap.on_floor and not heap.is_queued_for_deletion() and absf(heap.position.x - gun_at[1]) < 60.0:
			for i in heap.items.size():
				if heap.items[i] and heap.items[i].id == GUNS[career]:
					return [heap, i]
	return []


## Lost them, or done with them: on to the next door, for as long as it holds out.
func _close() -> void:
	stage = 4
	_prey = null
	_prey_id = "player"
	_goal = []
	_way_on = []
	_door = ""
	mind.senses.lose(Alife.SOMEBODY)
	start(Does.PROWLS if _prowls > 0.0 and not _game._dying else Does.FETCHES)


func _kill() -> void:
	if _for > 0.55:
		_prowls = 0.0
	super()


## Whoever it finds on the way it is after at once.
func _finds_somebody() -> bool:
	if _sees_survivor():
		_prey = null
		_prey_id = "player"
	else:
		var man := _in_sight()
		if man == null:
			return false
		_prey = man
		_prey_id = man.id_of()
	_lost = 0.0
	_was_at = ["", 0.0]
	screams()
	start(Does.HUNTS)
	return true


func _prowl(delta: float) -> void:
	_prowls -= delta
	if _finds_somebody():
		return
	if _prowls <= 0.0:
		start(Does.FETCHES)
		return
	if _door == "":
		_door = _next_door()
		if _door == "":
			start(Does.FETCHES)
			return
	var to: Array = Building.ROOMS[_door]
	if go(Building.place(to[1]), to[2], STALKS, delta):
		_been.append(_door)
		if place == Building.place(to[1]) and absf(x - float(to[2])) < 30.0:
			_knock_in = 0.0
			start(Does.BANGS)
		else:
			_door = ""


## First where it knows of somebody, then the nearest that it has not been at.
func _next_door() -> String:
	var known := mind.senses.last_known("player")
	var best := ""
	var least := INF
	for room: String in Building.ROOMS:
		if room in _been or not _is_flat_here(room):
			continue
		var to: Array = Building.ROOMS[room]
		var far := absf(float(to[2]) - x) + (0.0 if Building.place(to[1]) == place else 3000.0)
		if known and Building.home_of(Building.short(known.place)) == room:
			far = -1.0
		if far < least:
			least = far
			best = room
	return best


## It does not get through doors. Whoever is behind one hears that it tries, and where it is.
func _bang(delta: float) -> void:
	_prowls -= delta
	if _finds_somebody():
		return
	_knock_in -= delta
	if _knock_in <= 0.0:
		_knock_in = randf_range(0.7, 1.3)
		DoorVoice.knock(_game, _door, BANG_LOUD, 1)
		_game.alife.noise(place, x, 0.8, self, false, "knock")
		if randf() < 0.3:
			_game.speech.say_from(TurnedTalk.LOST.pick_random(), place, x)
	if _for > BANGS_FOR:
		_door = ""
		start(Does.PROWLS)


func _fetch(delta: float) -> void:
	if _finds_somebody():
		return
	if gun_at.is_empty() or _for > FETCHES_FOR or go(gun_at[0], gun_at[1], STALKS, delta):
		start(Does.SHUTS)
		_game.sounds.play_from(place, "bones", _game, x, 0.7)


## The same backwards. If the rifle is still there, it bends down for it at the end.
func _shut() -> void:
	stage = clampi(4 - int(_for / SHUTS_IN * 4.0), 0, 4)
	if _for < SHUTS_IN:
		return
	stage = 0
	var lies := _find_gun()
	if lies and (lies[0] as Stash).get_parent() == _game.place_called(place) and absf(gun_at[1] - x) < 60.0:
		gun = lies[0].items[lies[1]]
		lies[0].items[lies[1]] = null
		(lies[0] as Stash).changed()
		has_gun = true
		gun_at = []
		_game.sounds.play_from(place, "locked", _game, x, 0.5)
	super._close()


## Hours went by in which nobody looked.
func pull_together() -> void:
	if does == Does.FALLS:
		return
	var lies := _find_gun()
	if lies:
		gun = lies[0].items[lies[1]]
		lies[0].items[lies[1]] = null
		(lies[0] as Stash).changed()
		has_gun = true
	gun_at = []
	stage = 0
	_prey = null
	_prey_id = "player"
	_prowls = 0.0
	_cuffed = -1.0
	_knocked = 0.0


# --- light and bullets ----------------------------------------------------------------------------------------------------

func be_dazed() -> void:
	if does in [Does.HUNTS, Does.OPENS_UP]:
		_drop_gun()
	super()


func be_shot(from_x: float, bullets := 1.0) -> void:
	if does != Does.FALLS:
		Blood.stain(stains, 1)
		super(from_x, bullets)
		if does == Does.STUNNED:
			_drop_gun()


## The face comes out even then.
func die() -> void:
	if does in [Does.FALLS, Does.DEAD]:
		return
	_drop_gun()
	var talking := Conversation.current(_game)
	if talking and talking.with == self:
		talking.close()
	stage = 4
	if is_shown() and Tumble.is_on():
		_game.sounds.play_from(place, "convert_hurt", _game, x, 0.8)
		super()
		return
	start(Does.FALLS)
	_game.mimic.revenge.feels(self)
	_game.sounds.play_from(place, "convert_hurt", _game, x, 0.8)


# --- how it looks ---------------------------------------------------------------------------------------------------------

## From 0, a soldier, to 1.
func _how_open() -> float:
	match does:
		Does.OPENS_UP: return clampf((_for - _drops_for) / (_opens_for - _drops_for), 0.0, 1.0)
		Does.SHUTS: return clampf(1.0 - _for / SHUTS_IN, 0.0, 1.0)
		Does.RISES: return stage / 4.0
	return 1.0 if is_open() or unmasked else 0.0


## While it turns the picture of it breaks up in so many slow bursts, and in between one sees how far it is.
func _torn() -> float:
	var open := _how_open()
	if does in [Does.OPENS_UP, Does.SHUTS]:
		return 0.6 + 0.8 * pow(sin(PI * open * BURSTS), 2.0)
	return (HURTS_EYES + 0.3 * sin(_time * 1.4)) if open > 0.0 else 0.0


## How much the picture around it tears, from 0 to 1. It swells and sinks every few seconds, so that one catches a glimpse.
func torments() -> float:
	return 0.0 if does == Does.FALLS else smoothstep(0.0, 0.6, _how_open()) * (0.65 + 0.35 * sin(_time * 1.8)) * (Distortion.WITH_A_BODY if loose.is_lugging() else 1.0)


func _show_walk(speed: float) -> void:
	_play("run" if speed >= RUNS_AT * swift() else ("stalk" if is_open() else "walk"))


## Which clip and which picture of it: [is it one of the soldier's own, number].
func _picture() -> Array:
	var open := _how_open()
	var is_low := low() > 0.0 and not does in [Does.FALLS, Does.OPENS_UP, Does.SHUTS]
	if does == Does.FALLS:
		return [false, OWN.die[0] + mini(int(_for * OWN.die[2]), OWN.die[1] - 1)]
	if does == Does.OPENS_UP and _for < _drops_for:
		return [false, OWN.drop[0] + mini(int(_for / _drops_for * OWN.drop[1]), OWN.drop[1] - 1)]
	if open > 0.0 and open < 1.0:
		return [false, OWN.turn[0] + mini(int(open * OWN.turn[1]), OWN.turn[1] - 1)]
	if open >= 1.0:
		if is_low:
			return [false, OWN.down[0] + int(low() * OWN.down[1]) if low() < 1.0 else _step_of("crawl")]
		if does == Does.STUNNED:
			return [false, _held("cower")]
		if does == Does.KILLS:
			return [false, _held("bite")]
		if does == Does.BANGS:
			return [false, OWN.bite[0] + clampi(int((1.0 - clampf(_knock_in / 0.7, 0.0, 1.0)) * 4.0), 0, 3)]
		if _clip in ["run", "stalk"]:
			return [false, _step_of(_clip)]
		return [false, OWN.stand[0] + int(_time * OWN.stand[2]) % (OWN.stand[1] as int)]
	if is_low:
		return [true, _clips.down[0] + int(low() * _clips.down[1]) if low() < 1.0 else _clips.crawl[0] + posmod(int(_way / Soldier.CRAWL_STEP * _clips.crawl[1]), _clips.crawl[1])]
	if not has_gun or does == Does.KNOCKS and not _clips.has("knock"):
		if does == Does.KNOCKS:
			return [false, _held("bare_knock")]
		return [false, _step_of("bare_walk") if _clip in ["walk", "run"] else OWN.bare[0]]
	if does == Does.KNOCKS:
		return [true, _clips.knock[0] + int(_for * _clips.knock[2]) % (_clips.knock[1] as int)]
	if _clip == "walk":
		return [true, _clips.walk[0] + posmod(int(_way / 80.0 * _clips.walk[1]), _clips.walk[1])]
	if does == Does.BEGS and not is_talking() and _cuffed < 0.0: # the rifle comes up, and that is all it ever does with it
		var up := int(_time * _clips.raise[2])
		return [true, _clips.raise[0] + up if up < _clips.raise[1] else _clips.aim[0] + int(_time * _clips.aim[2]) % (_clips.aim[1] as int)]
	return [true, _clips.idle[0] + int(_time * _clips.idle[2]) % (_clips.idle[1] as int)]


func _held(clip: String) -> int:
	return OWN[clip][0] + mini(int(_for * OWN[clip][2]), OWN[clip][1] - 1)


func _step_of(clip: String) -> int:
	return OWN[clip][0] + posmod(int(_way / STEPS[clip] * OWN[clip][1]), OWN[clip][1])


## Their pictures are drawn as a whole.
func get_ready() -> bool:
	return false


func show_themselves() -> void:
	visible = is_shown() and passing == null
	if not visible:
		return
	position = Vector2(floorf(x), _game.survivor.ground() + FEET - roundf(_game.place_called(place).height_at(x)))
	z_index = 1 if is_open() and low() <= 0.0 else 0
	var shows := _picture()
	_of_soldier = shows[0]
	_body.texture = Soldier.frames(career) if _of_soldier else load("res://art/turned_%s.png" % career)
	_body.hframes = Soldier.SHEET.x if _of_soldier else SHEET.x
	_body.vframes = int(_body.texture.get_height() / (Soldier.PICTURE.y if _of_soldier else PICTURE.y))
	_body.frame = shows[1]
	_body.position = Vector2(0, -FEET if _of_soldier else -MIDDLE)
	_body.flip_h = facing < 0.0
	_disturb(_torn())
	_shine()
	_body.queue_redraw()
	_body.visible = not loose.is_lugging()
	if not _body.visible: # everything else it does is drawn as a whole
		loose.move(get_process_delta_time())
		_lamp.position = loose.figure.face_now() - global_position
	elif loose.visible:
		loose.put_away()


## Swells and sinks once in two seconds, never faster. Reyes has no helmet, and no lamp.
func _shine() -> void:
	var wanted := 0.0 if does == Does.FALLS or career == "pilot" else LAMP_SHINES * smoothstep(0.25, 0.7, _how_open()) * (0.75 + 0.25 * sin(_time * PI))
	_lamp.energy = move_toward(_lamp.energy, wanted, get_process_delta_time() * 0.8)
	_lamp.switched_on = _lamp.energy > 0.01
	var is_down := low() > 0.0 or does == Does.STUNNED
	_lamp.position = (LAMP_LOW if is_down else LAMP) * Vector2(facing, 1.0)


func _disturb(amount: float) -> void:
	if amount <= 0.0:
		_body.material = null
		return
	if _glitch == null:
		_glitch = ShaderMaterial.new()
		_glitch.shader = preload("res://shaders/mimic.gdshader")
	_glitch.set_shader_parameter("grid", Vector2(_body.hframes, _body.vframes))
	_glitch.set_shader_parameter("head", HEAD_OF_SOLDIER if _of_soldier else HEAD)
	_glitch.set_shader_parameter("sinks", SINKS)
	_glitch.set_shader_parameter("amount", amount * PixelLight.restless)
	_body.material = _glitch


## He died in that uniform.
func _draw_stains() -> void:
	if stains and _body.texture and _of_soldier:
		Blood.paint(_body, _body.texture, Rect2i(Vector2i(_body.frame % _body.hframes, _body.frame / _body.hframes) * Vector2i(Soldier.PICTURE), Vector2i(Soldier.PICTURE)), stains, _body.flip_h)


func to_save() -> Dictionary:
	return super().merged({has_gun = has_gun, gun = SaveGame.items_of([gun]), gun_at = gun_at.duplicate()})


func from_save(kept: Dictionary) -> void:
	super(kept)
	has_gun = kept.get("has_gun", true)
	var had: Item = SaveGame.items_from(kept.get("gun", []), 1)[0]
	if had:
		gun = had
	gun_at = kept.get("gun_at", [])


func walk_pictures() -> Vector2i:
	return Vector2i(_clips.walk[0], _clips.walk[1]) if _of_soldier else Vector2i.ZERO
