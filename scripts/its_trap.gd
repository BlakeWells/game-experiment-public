class_name ItsTrap
extends Hazard
## What the Father leaves for people: slime that sticks to the shoes, a wire of sinew with bones on it, and spikes. Slime
## gets on the shoes of everybody who walks through it, however well they saw it. Only who goes over it on hands and
## knees stays clean. See Mimic.traps for where they are.

const WORDS := {"ooze": "Something black. It moves a little.", "wire": "A wire. That is not wire.", "spikes": "Bones. Pointing up."}
const HALVES := {"ooze": 34.0, "wire": 10.0, "spikes": 24.0}
## Steps that leave black prints, how much slime slows down, and seconds until it sticks again.
const PRINTS := 26
const STICKS_AGAIN := 4.0
## Loud enough for the next hall, and a scream for two.
const WIRE_LOUD := 0.8
const SCREAM_LOUD := 1.0
const CROUCHES := [0, 1, 2]
## Seconds that nobody walks with a leg in the spikes.
const STUCK := 2.4

var trap: Array
var _rests := 0.0


static func put_up(level: Level, about: Array) -> void:
	var one := ItsTrap.new()
	one.trap = about
	one.name = about[4]
	one.notice = WORDS[about[0]]
	one.half = HALVES[about[0]]
	one.position = Vector2(about[2], 318.0 - level.height_at(about[2]))
	one.grab = Vector2(one.half + 4.0, 12.0)
	one.label_at = Vector2(0, -44)
	one.reach = 64.0
	level.add_child(one)


## Those that are in this place, whenever it is built.
static func put_up_all(level: Level, path: String, mimic: Mimic) -> void:
	for about: Array in mimic.traps:
		if about[1] == path and not level.has_node(NodePath(str(about[4]))):
			put_up(level, about)


func _ready() -> void:
	var picture := Sprite2D.new()
	picture.texture = load("res://art/its_%s.png" % trap[0])
	picture.position = Vector2(0, 2.0 - picture.texture.get_height() / 2.0 if trap[0] != "ooze" else -2.0).round()
	picture.visibility_layer = PixelRenderer.ART
	visibility_layer = PixelRenderer.ART
	add_child(picture)


func prompt() -> String:
	return {"ooze": "Look at it", "wire": "Take it down", "spikes": "Break them off"}[trap[0]]


func use(game: Game) -> void:
	if trap[0] == "ooze":
		game.say("I won't touch that. Low and slow, and it stays off me.")
		return
	_gone(game)
	if trap[0] == "spikes":
		game.noise.emit(global_position, 0.3)
	game.say("Quietly. There." if trap[0] == "wire" else "They come off like teeth.")


func _process(delta: float) -> void:
	if trap[0] != "ooze":
		super(delta)
		return
	_rests -= delta
	var game := get_tree().get_first_node_in_group("game") as Game
	if game == null or _rests > 0.0 or game.level != get_parent() or game.survivor.crouching or absf(game.survivor.velocity) < 6.0 or absf(game.survivor.world_x - global_position.x) > half:
		return
	_rests = STICKS_AGAIN
	noticed = true
	game.traces.step_in("ooze", PRINTS)
	game.survivor.stumble()
	game.sounds.play("squelch" if game.sounds.has_sound("squelch") else "soft", game, global_position.x, 0.8)
	game.be_heard(game.survivor.position, 0.3)
	game.needs.take({"sanity": -0.015})
	game.say("It is on my shoes. It will come off with every step.")


func rattles() -> bool:
	return trap[0] == "wire"


func go_off(game: Game) -> void:
	var leg := "left_leg" if game.survivor.facing > 0.0 else "right_leg"
	if trap[0] == "wire":
		game.survivor.stumble()
		game.sounds.play("bones" if game.sounds.has_sound("bones") else "cans", game, global_position.x)
		game.noise_meter.add(WIRE_LOUD)
		game.noise.emit(global_position, WIRE_LOUD)
		game.needs.take({"sanity": -0.04})
		game.say("Bones on a string. It put this here. For me.")
	else:
		game.survivor.act([{clip = "crouch", time = 0.2, pictures = CROUCHES}, {clip = "crouch", time = STUCK, pictures = CROUCHES.slice(-1)}])
		game.body.hurt(leg, "deep")
		game.body.hurt(leg, "fracture")
		game.sounds.play("scream" if game.sounds.has_sound("scream") else "groan", game, global_position.x)
		game.noise_meter.add(SCREAM_LOUD)
		game.noise.emit(global_position, SCREAM_LOUD)
		game.needs.take({"health": -0.1, "sanity": -0.08})
		game.say("My leg! Right through. It needs a splint.")
	_gone(game)


func _gone(game: Game) -> void:
	spent = true
	game.mimic.trap_went_off(trap)
	queue_free()
