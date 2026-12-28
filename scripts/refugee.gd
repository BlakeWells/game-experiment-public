class_name Refugee
extends Soldier
## Somebody who got out with the soldiers' help, and now sits on the roof under one of their blankets. Dressed like the
## survivor, out of the same wardrobe, and with a picture of their own for sitting on the ground.

const WEARS := {
	"old": [{"trousers": "slacks", "shoes": "felt_shoes", "top": "shirt", "jacket": "coat", "face": "rag_mask"}, false, 3],
	"nurse": [{"trousers": "scrub_trousers", "shoes": "sneakers", "top": "scrubs", "jacket": "cardigan", "face": "face_mask"}, true, 0],
	"worker": [{"trousers": "cargo", "shoes": "boots", "top": "tee_red", "jacket": "hi_vis", "face": "gas_mask"}, false, 0],
	"girl": [{"trousers": "jeans", "shoes": "sneakers", "top": "red_hoodie", "face": "rag_mask"}, true, 0],
}
const SITS := "res://art/refugee_%s.png"
const BREATHES := 2.5

var _walks: Texture2D


func _init() -> void:
	full = {rounds = 0, magazines = 0, flashbangs = 0, rations = 1, water = 1, battery = 0.0}


func talk() -> Dictionary:
	return RefugeeTalk.of(look)


func use(game: Game) -> void:
	if not _squad.is_cleared():
		game.speech.say("I'm not supposed to talk to anybody they haven't checked. Sorry.", self)
		return
	super.look_at_survivor()
	var dialogue := Dialogue.new(talk(), self)
	Conversation.open(game, global_position, called, dialogue.step, self)
	memory.met = true


func prompt() -> String:
	return "Talk" if is_shown() else ""


func is_yelled_out() -> void:
	_game.speech.say("I go when they go. I'm not walking out there alone.", self)


func _is_heard_by_mimic() -> bool:
	return place != Squad.ROOF


func have_day(delta: float) -> void:
	if is_talking():
		return
	var spot := _squad.guests.spot_of(self)
	if absf(x - spot) > 2.0:
		walk_to(spot, WALKS, delta)
	else:
		start(Does.READS)
		facing = signf(RoofCamp.FIRE_AT - x)


func live(delta: float) -> void:
	_time += delta
	_for += delta
	reach = REACH
	if does == Does.LANDS and _for >= GETS_IN:
		start(Does.STANDS)


func _show_walk(_speed: float) -> void:
	start(Does.WALKS)


func show_himself(_delta: float) -> void:
	visible = is_shown() and passing == null
	_light.switched_on = false
	if not visible:
		return
	position = Vector2(floorf(x), _game.survivor.ground() + FEET - roundf(_game.place_called(place).height_at(x)))
	_body.flip_h = facing < 0.0
	_body.position = Vector2(0, -FEET)
	if does == Does.READS:
		_body.texture = load(SITS % look)
		_body.hframes = 8
		_body.vframes = 1
		_body.frame = int(_time * BREATHES) % 8
		return
	if _walks == null:
		var one: Array = WEARS[look]
		_walks = Wardrobe.compose(one[0], one[1], false, false, one[2])
	_body.texture = _walks
	_body.hframes = Wardrobe.COLUMNS
	_body.vframes = Wardrobe.ROWS
	var clip: Array = Wardrobe.CLIPS["walk" if does == Does.WALKS else ("climb" if does in [Does.CLIMBS, Does.LANDS] else "idle")]
	_body.frame = clip[0] + (int(_way / 64.0 * clip[1]) if does == Does.WALKS else int(_time * BREATHES)) % (clip[1] as int)
	if low() > 0.0:
		_body.frame = Folk.low_picture(low(), _way)


func face() -> Texture2D:
	return load("res://art/faces/refugee_%s.png" % look)


func portrait() -> Array:
	return []
