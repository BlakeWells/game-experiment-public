class_name BlownAway
extends Node2D
## A shell from near by finishes off a convert: a cloud of blood flies the same way as the body, lands on the wall and the floor
## and runs down there, and where the body slides on it leaves a smear. The two big pictures behind that are from Scars.blown.
## See Tumble, which makes one of these.

## Drops in the cloud, and how fast they fly. A few come back at whoever fired.
const DROPS := 120
const FAST := Vector2(620.0, -90.0)
const BACK := 14
const FROM := 78.0
## The body leaves this many more in the air.
const TRAIL := 70.0
const TRAILS_FOR := 0.5
## A smear every so many pixels, while it is faster than this.
const SMEARS := 3.0
const SLIDES := 25.0
const LONGEST := 4.0

## Its own, so that blood changes nothing about how a fight goes on.
static var _dice := RandomNumberGenerator.new()

var _gore: KillGore
var _marks: GoreMarks
var _level: Level
var _body: Tumble
var _way := 1.0
var _much := 1.0
var _for := 0.0
var _owes := 0.0
var _smeared := NAN


## `blast` is that of Blows, `body` falls already.
static func begin(game: Game, level: Level, body: Tumble, blast: float) -> void:
	var it := BlownAway.new()
	it._level = level
	it._body = body
	it._way = signf(blast)
	it._much = absf(blast)
	it.position = body.position
	it._marks = game.bullets.scars.new_gore(level.scene_file_path)[0]
	it._gore = KillGore.new(level, it._marks, _dice)
	it._gore.soaked = game.bullets.scars.soaked
	it.add_child(it._gore)
	level.add_child(it)
	it._gore.settle()
	it._gore.spray(Vector2(0.0, -FROM), FAST * Vector2(it._way, 1.0) * lerpf(0.6, 1.0, it._much), int(DROPS * it._much), 0.42)
	it._gore.spray(Vector2(0.0, -FROM), Vector2(-it._way * 190.0, -60.0), BACK, 0.8)


func _init() -> void:
	visibility_layer = PixelRenderer.ART
	add_to_group("alive")


func _process(delta: float) -> void:
	_for += delta
	if is_instance_valid(_body) and not _body.is_queued_for_deletion():
		_follow(delta)
	_gore.live(delta)
	if _for > LONGEST or _gore.drops.is_empty() and not is_instance_valid(_body):
		_gore.stays()
		queue_free()


func _follow(delta: float) -> void:
	var hips := _body.hips()
	if _for < TRAILS_FOR and not _body.has_landed():
		_owes += TRAIL * _much * delta / TRAILS_FOR
		var many := int(_owes)
		_owes -= many
		_gore.spray(hips - position + Vector2(0.0, -10.0), Vector2(_way * 140.0, -40.0), many, 1.2)
	elif _body.has_landed():
		if is_nan(_smeared):
			_smeared = hips.x
			_gore.ring(hips.x - position.x, 26, 130.0)
		if absf(hips.x - _smeared) < SMEARS or absf(_body.goes()) < SLIDES:
			return
		var from := minf(hips.x, _smeared)
		var specks: Array = _marks.of[GoreMarks.SPECKS]
		for i in 4 if specks.size() < GoreMarks.MOST_SPECKS else 0: # rows of it, with gaps
			if _dice.randf() < 0.8:
				specks.append([roundf(from) - _dice.randi() % 3, roundf(position.y + 4.0 + i * 1.7 + _dice.randf()), roundf(absf(hips.x - _smeared)) + _dice.randi_range(1, 6), 1 + int(i == 1), _dice.randi_range(1, 2)])
		_smeared = hips.x
		_marks.changed()


## Left behind in the middle of it: what flies has come down.
func _exit_tree() -> void:
	if not is_queued_for_deletion():
		_gore.stays()
		queue_free.call_deferred()
