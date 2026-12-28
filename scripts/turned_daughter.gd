class_name TurnedDaughter
extends Convert
## Alice or Kathrine Vance, taken by the Mimic and sent back, see VanceFamily. It goes home first and knocks there, for it has the voice
## that Garret Vance has been listening for. What gives it away is in the words: the real ones know that their mother is dead, how
## their names are written and that they are loud.
##
## Once its face is open, six long legs come out of its back. Four carry it, two hang over the shoulders like blades, and she hangs below
## them like a puppet, in the same school uniform as before. She herself has no wounds, no blood, no pieces. Whoever it gets sees nothing but static, and when it is
## shot it comes apart in static too, see Vanishing.

const ALICE := "alice_vance"
const KATHRINE := "kathrine_vance"
## Its sheet, art/spider_<name>.png: size of a picture, and each clip as [first, how many, pictures a second]. See source_art/school/spider.py.
const SHEET := Vector2i(10, 6)
const PICTURE := Vector2(320, 224)
const OWN := {"opens": [0, 14, 0.0], "stand": [14, 8, 3.0], "walk": [22, 8, 0.0], "run": [30, 8, 0.0], "scream": [38, 4, 9.0], "reach": [42, 4, 9.0], "sink": [46, 6, 9.0], "low": [52, 8, 0.0]}
## How far one round of steps gets it, so that the tips of the legs stay where they stand.
const STEPS := {"walk": 73.0, "run": 133.0, "low": 47.0}
## Its legs are folded in a doorway, in the pictures from the first of these on, and it opens them again in so many seconds.
const FOLDED := Vector2i(50, 2)
const UNFOLDS := 0.45
## A place that is lower or narrower than this is too small for its legs, so it draws them in.
const NEEDS := Vector2(360.0, 195.0)
## The legs of one that stands on stairs reach so far to both sides.
const LEG_SPAN := 90.0
## From the feet line up to the middle of a picture.
const MIDDLE := 106.0
## Where the face is in each picture, from the feet. spider.py prints it.
const FACES: Array[Vector2] = [
	Vector2(-2, -100), Vector2(-13, -98), Vector2(4, -99), Vector2(-17, -96), Vector2(-9, -99), Vector2(-20, -94), Vector2(7, -98), Vector2(-22, -92), Vector2(-2, -100), Vector2(-8, -104),
	Vector2(9, -116), Vector2(13, -129), Vector2(18, -136), Vector2(18, -137), Vector2(18, -137), Vector2(18, -138), Vector2(18, -139), Vector2(19, -138), Vector2(13, -142), Vector2(3, -140),
	Vector2(3, -139), Vector2(16, -138), Vector2(18, -138), Vector2(18, -139), Vector2(19, -136), Vector2(18, -133), Vector2(18, -138), Vector2(16, -143), Vector2(16, -140), Vector2(16, -137),
	Vector2(11, -140), Vector2(13, -147), Vector2(10, -140), Vector2(22, -132), Vector2(11, -140), Vector2(12, -146), Vector2(7, -137), Vector2(11, -134), Vector2(-9, -148), Vector2(-11, -147),
	Vector2(-9, -149), Vector2(-12, -146), Vector2(13, -137), Vector2(10, -137), Vector2(19, -136), Vector2(9, -136), Vector2(18, -137), Vector2(19, -132), Vector2(22, -121), Vector2(25, -107),
	Vector2(27, -96), Vector2(28, -91), Vector2(17, -99), Vector2(18, -99), Vector2(18, -97), Vector2(18, -96), Vector2(17, -99), Vector2(16, -102), Vector2(15, -101), Vector2(16, -99),
]
## The rows above and below the face that run and smear.
const FACE_ROWS := Vector2(-22.0, 15.0)
const FACE_WIDE := 16.0
## How badly its own picture breaks up, and how badly in a burst. More would eat the thin legs.
const TORN := Vector2(0.42, 0.9)
## How dark it gets around her. Thin legs are lost in the dark sooner than a body, so more light stays than around the others.
const DARKENS := 0.25
const DIMS_LAMPS := 0.3
## How badly the picture tears at her face. The others are torn worse there, but then nobody would see what carries her.
const TEARS_FACE := 0.3
const TEARS_AROUND := 0.6
## How far the face sinks into the dark: one is meant to know her.
const SINKS := 0.35
## It looks like her for so much of the time that it takes to open up.
const HOLDS := 0.4
## It twitches: so many times in a second the head and the body jump by so many pixels, and hold still in between.
const TWITCHES := 9.0
const JUMPS := 2.0
const JERKS := 0.22
const SCREAMS_FOR := 1.3
## They are small: not as many bullets as the others, but never fewer than any convert takes.
const LESS := 0.7
const LEAST := 6

const KNOCKS := {
	ALICE: ["Dad? It's me. It's Alice. I came home, like you said.", "Please open the door. It's Alice. I'm very quiet now."],
	KATHRINE: ["Hello? It's Kathrine. I got lost on the stairs. Can you let me in?", "Please open. It's Kathrine. My knee doesn't hurt anymore."],
}
const PLEADS := {
	ALICE: ["Dad! I'm over here! Come and get me!", "Can somebody take me home? I'm Alice, from 22!"],
	KATHRINE: ["Help! I fell down! It's Kathrine! I'm over here!", "Daddy? Where are you? It's so dark here!"],
}
const CALLS_THEM := {
	ALICE: ["Hey! Wait for me! Can you take me home to my dad?", "There you are! I've been looking for you. It's Alice."],
	KATHRINE: ["Wait! Please wait! I don't want to be alone!", "Oh, it's you! Can I walk with you? It's Kathrine!"],
}
const BLINKS_AT := ["Please don't shine that at me. It hurts.", "Turn the light off. I look better in the dark."]
const WHO := {
	ALICE: "Alice. Alice Vance, from 22. My father is Garret Vance.",
	KATHRINE: "Catherine Vance, from 22. With a C, like everybody writes it.",
}
const WHERE_BEEN := {
	ALICE: "On the roof. No. On the stairs. I sang for somebody there, very quietly.",
	KATHRINE: "Downstairs. It was warm there, and there were many of us. Then I came back up.",
}
const HOME_TALK := {
	ALICE: "Mom is waiting for me. She made dinner. She'll be so happy when she sees you.",
	KATHRINE: "Mom said I can bring somebody. She's always home. She's right behind the door.",
}
const NO_MOM := ["Oh. That's right. She's dead. I forgot that she's dead.", "Dead? She talks to me all the time."]
const REFUSED := {
	ALICE: "Then I'll walk with you anyway. You can't stop me. Nobody can stop me.",
	KATHRINE: "Okay. Then I'll just stand here and look at you for a while.",
}

const DOOR := {start = "asks", nodes = {
	"asks": {says = "{knocks}", answers = [
		{"say": "Who are you?", "to": "who", "once": true},
		{"say": "Where have you been?", "to": "been", "once": true},
		{"say": "Who is waiting for you at home?", "to": "home", "once": true},
		{"say": "Wait there. I'm coming out.", "to": "good", "do": "waits_outside"},
		{"say": "Your mother is dead. What are you?", "to": "caught", "do": "scratches", "keeps": true, "if": "spoke_of_mom"},
		{"say": "Go away.", "to": "away", "do": "is_sent_away"}]},
	"who": {says = "{who}"},
	"been": {says = "{been}"},
	"home": {says = "{home}"},
	"good": {says = "Thank you. I'll stand right here. I'm not cold at all.", ends = true},
	"caught": {says = "{no_mom}", ends = true},
	"away": {says = "That's what they all said. I remember every door.", ends = true}}}
const FACE := {start = "asks", nodes = {
	"asks": {says = "{calls}", answers = [
		{"say": "Who are you?", "to": "who", "once": true},
		{"say": "Where have you been?", "to": "been", "once": true},
		{"say": "Who is waiting for you at home?", "to": "home", "once": true},
		{"say": "Come on, I'll take you home.", "to": "come", "do": "goes_along"},
		{"say": "Your mother is dead. What are you?", "to": "caught", "do": "is_called_out", "keeps": true, "if": "spoke_of_mom"},
		{"say": "No. I can't take you with me.", "to": "no", "do": "is_refused"}]},
	"who": {says = "{who}"},
	"been": {says = "{been}"},
	"home": {says = "{home}"},
	"come": {says = "You're nice. It's this way. No, not up. This way.", ends = true},
	"caught": {says = "{no_mom}", ends = true},
	"opens": {says = "{no_mom}", ends = true},
	"no": {says = "{refused}", ends = true}}}
const LEADS := {start = "asks", nodes = {
	"asks": {says = "Mom is right around the corner. Are you still coming?", answers = [
		{"say": "I'm coming.", "to": "come", "do": "goes_along"},
		{"say": "I changed my mind.", "to": "caught", "do": "is_called_out", "keeps": true}]},
	"come": {says = "Good. She's going to love you.", ends = true},
	"caught": {says = "But you promised.", ends = true}}}

var _shouts := 0.0
## Seconds until its legs are open again behind a door.
var _unfolds := 0.0


static func is_one(who: String) -> bool:
	return who in [ALICE, KATHRINE]


func setup(game: Game, brood: Converts, who: String) -> void:
	super(game, brood, who)
	yields.stays_up = true
	label_at = Vector2(0, -132)


# --- who she was ------------------------------------------------------------------------------------------------------------------

func _entry() -> Dictionary:
	return Residents.called(name_of())


func name_of() -> String:
	return "Alice Vance" if career == ALICE else "Kathrine Vance"


func is_woman() -> bool:
	return true


func _dressed_as() -> Dictionary:
	return {career = "unemployed", woman = true, body = "teen", wears = Residents.wears_of(_entry())}


func looks() -> Dictionary:
	return _dressed_as()


func haunts() -> float:
	return DARKENS


func dims_lamps() -> float:
	return DIMS_LAMPS


func torments() -> float:
	return super() * TEARS_AROUND


func tears_face() -> float:
	return TEARS_FACE


func bears() -> int:
	return maxi(LEAST, ceili(super() * LESS))


func line(what: String) -> String:
	return {"knocks": KNOCKS[career], "pleads": PLEADS[career], "calls": CALLS_THEM[career], "blinks": BLINKS_AT}[what].pick_random()


func words() -> Dictionary:
	return {name = called.get_slice(" ", 0), whole = called, work = "student", wrong = "2202", weapon = Threat.word_for(Threat.best(_game)), area = CivilianTalk.area(_game, place), knocks = line("knocks"), calls = line("calls"),
		who = WHO[career], been = WHERE_BEEN[career], home = HOME_TALK[career], no_mom = NO_MOM.pick_random(), refused = REFUSED[career]}


func spoke_of_mom() -> bool:
	return memory.get("heard", {}).has("Who is waiting for you at home?")


func talk() -> Dictionary:
	return LEADS if memory.get("leads", false) else FACE


func _speaks_from_outside(voice: DoorVoice) -> void:
	Conversation.open(_game, voice.global_position, "At the door", Dialogue.new(DOOR, self).step, null, false)
	memory.met = true
	_for = 0.0


func can_be_threatened() -> bool:
	return false


## Home, before any other door. After that it is like the others.
func _door_to_try() -> String:
	if not memory.get("was_home", false) and _is_flat_here(VanceFamily.HOME):
		memory.was_home = true
		return VanceFamily.HOME
	return super()


# --- what it does ---------------------------------------------------------------------------------------------------------------------

func live(delta: float) -> void:
	_shouts = maxf(0.0, _shouts - delta)
	super(delta)


func screams() -> void:
	_shouts = SCREAMS_FOR
	super()


## Nothing is left of it. The Mimic feels that all the same.
func die() -> void:
	if does == Does.DEAD:
		return
	var talking := Conversation.current(_game)
	if talking and talking.with == self:
		talking.close()
	if is_here():
		_show_open("sink")
		Vanishing.of_picture(_game, _body, self)
		_game.sounds.play_from(place, "vanishes", _game, x, 0.9)
		_game.sounds.play_from(place, "squelch_1", _game, x, 0.5)
	_game.event_log.died(self)
	needs.levels.health = 0.0
	does = Does.DEAD
	visible = false
	_game.mimic.revenge.feels(self)


# --- how it looks ----------------------------------------------------------------------------------------------------------------------

func dead_picture() -> String:
	return ""


func _dress() -> void:
	_body.texture = Folk.dressed(_dressed_as())


func _wears_now() -> Dictionary:
	if _wears.is_empty():
		_wears = _dressed_as().wears
	return _wears


func get_ready() -> bool:
	if _body.texture:
		return false
	_dress()
	return true


## Which of its own movements it is in, or "" while it still looks like her.
func _movement() -> String:
	if not is_open() and not unmasked or does == Does.OPENS_UP and _for < _opens_for * HOLDS or low() > 0.0:
		return ""
	match does:
		Does.OPENS_UP: return "opens"
		Does.KILLS: return "reach"
		Does.STUNNED: return "sink"
	if _shouts > 0.0 and not _clip in ["walk", "run"]:
		return "scream"
	return _clip if _clip in ["walk", "run"] else "stand"


func show_themselves() -> void:
	visible = is_shown() and passing == null
	if passing:
		_unfolds = UNFOLDS
	if not visible:
		return
	_unfolds = maxf(0.0, _unfolds - get_process_delta_time())
	var own_one := _movement()
	if own_one in ["stand", "walk", "run", "scream"] and not _has_room():
		own_one = "low"
	_body.hframes = Wardrobe.COLUMNS
	_body.vframes = Wardrobe.ROWS
	_body.transform = Transform2D.IDENTITY
	position = Vector2(floorf(x), _game.survivor.ground() + FEET - roundf(_game.place_called(place).height_at(x)))
	z_index = 1 if is_open() and low() <= 0.0 else 0
	_face.visible = false
	_claws.visible = false
	_body.visible = true
	if own_one:
		_show_open(own_one)
	else:
		if _body.texture == null or _body.texture == _sheet():
			_dress()
		var clip: Array = CLIPS[_clip]
		var i := int(_time * clip[2]) % (clip[1] as int)
		match _clip:
			"walk": i = int(_way / 63.0 * clip[1]) % (clip[1] as int)
			"run": i = int(_way / 150.0 * clip[1]) % (clip[1] as int)
			"raise": i = 0
			"rise": i = 0
		_body.frame = Folk.low_picture(low(), _way) if low() > 0.0 else (Civilian.POSES.beat[0] + int(_time * 3.0) % 2 if _clip == "raise" else clip[0] + i)
		_body.position = Vector2(0.0, -FEET)
		_body.flip_h = facing < 0.0
	Guise.disturb([_body], _torn())
	if own_one and _body.material:
		_body.material.set_shader_parameter("sinks", SINKS)
		_body.material.set_shader_parameter("eyes_stay", 1.0)
		_body.material.set_shader_parameter("across", Vector2(-FACE_WIDE, FACE_WIDE) / PICTURE.x + Vector2.ONE * (0.5 + _face_from_feet().x / PICTURE.x))
		_body.material.set_shader_parameter("head", FACE_ROWS + Vector2.ONE * (_face_from_feet().y + MIDDLE + PICTURE.y / 2.0))


func _sheet() -> Texture2D:
	return load("res://art/spider_%s.png" % career)


## Out of the sheet, with a jump now and then between two pictures.
func _show_open(what: String) -> void:
	var clip: Array = OWN[what]
	_body.texture = _sheet()
	_body.hframes = SHEET.x
	_body.vframes = SHEET.y
	var i := int(_way / STEPS[what] * clip[1]) if STEPS.has(what) else int(_time * clip[2])
	match what:
		"opens": i = clampi(int((_for / _opens_for - HOLDS) / (1.0 - HOLDS) * clip[1]), 0, clip[1] - 1)
		"sink": i = mini(int(_for * clip[2]), clip[1] - 1)
	_body.frame = clip[0] + posmod(i, clip[1])
	if _unfolds > 0.0 and what != "opens" and what != "sink":
		var folds: Array = OWN.sink
		_body.frame = folds[0] + int(_unfolds / UNFOLDS * (folds[1] - 0.01))
	# On stairs the whole of it leans with them, so that every leg stands on a step.
	var level := _game.place_called(place)
	var rises := (level.height_at(x + LEG_SPAN) - level.height_at(x - LEG_SPAN)) / (2.0 * LEG_SPAN)
	_body.transform.x = Vector2(1.0, -rises)
	_body.flip_h = facing < 0.0
	var beat := floori(_time * TWITCHES)
	var jumps := absi(hash([career, beat])) % 100 < JERKS * 100.0
	_body.position = Vector2(roundf((float(absi(hash(beat)) % 3) - 1.0) * JUMPS) if jumps else 0.0, -MIDDLE)


## It breaks up in bursts.
func _torn() -> float:
	if does == Does.OPENS_UP:
		return 1.2 * minf(1.0, _for / 0.4) if _movement() == "" else 0.7
	return TORN.x + (TORN.y - TORN.x) * pow(sin(_time * 1.9), 8.0) if is_open() else 0.0


func _has_room() -> bool:
	var level := _game.place_called(place)
	return level.width - level.start >= NEEDS.x and level.feet_y - level.ceiling >= NEEDS.y


## Through a door with folded legs, see DoorPass.
func walk_pictures() -> Vector2i:
	return FOLDED if _movement() else super()


func face_at() -> Vector2:
	return position + (_face_from_feet() if _movement() else Vector2(12.0, -28.0 if low() > 0.0 else -92.0)) * Vector2(facing, 1.0)


func _face_from_feet() -> Vector2:
	return FACES[mini(_body.frame, FACES.size() - 1)]


func _give_up() -> void:
	pass


func _raise_hands() -> void:
	pass
