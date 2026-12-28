class_name Gate
extends SideDoor
## A gate of steel bars across a hallway, seen from its edge. It stops the survivor, but not light, looks
## or sound. Its lock can be picked, or shot off for good; kicking it only makes noise.

const BAR := Color("6f7880")
const BRIGHT := Color("a2abb1")
const SHADE := Color("3a4149")
const SPARKS := Color("ffd9a0")
## How much of the lock one bullet takes, by kind of gun, see Bullets.GUNS: three of the pistol, five of the MP5, and one shell of
## the shotgun from near by, as long as six of its eight pellets hit.
const LOCK_LOSES := {"p12": 0.34, "mp5": 0.21, "shotgun": 0.17}
const LOCK_SIZE := Vector2(8, 12)

## What bullets have taken from the lock, up to 1.
var _shot_up := 0.0


func _init() -> void:
	locked = true
	pins = 2
	sturdy = 0
	grab = Vector2(16, 90)
	doorway_top = 96.0
	mark_at = Vector2(6, 226)
	label_at = Vector2(6, 150)
	reach = 46.0
	visibility_layer = PixelRenderer.ART


func _ready() -> void:
	super()
	lock.done = "That's it. The stairs are open now. In both directions."


func hides() -> bool:
	return false


## Once somebody has picked it, a shut gate only holds a mimic up, and everyone hears it.
func stops_mimics() -> bool:
	return locked


## Whether bullets open it. A lock that not even a pick gets into takes no harm.
func can_be_shot() -> bool:
	return locked and not is_open and pins > 0


## The lock while it is shut, from the picture of the place.
func lock_box() -> Rect2:
	return Rect2(position + _lock_at(), LOCK_SIZE)


func _lock_at() -> Vector2:
	return Vector2(4, 220)


## A bullet went into the lock. The last one leaves it hanging there, and nobody can lock this again.
func be_shot(gun: String, place: String, game: Game) -> void:
	if not can_be_shot():
		return
	var at := lock_box().get_center()
	_shot_up += LOCK_LOSES.get(gun, LOCK_LOSES.p12)
	game.bullets.scars.puff(place, at, 0.0, SPARKS, 3)
	queue_redraw()
	if _shot_up < 1.0:
		game.sounds.play_from(place, "bang_metal", game, at.x, 0.45)
		return
	break_open()
	game.sounds.play_from(place, "door_breaks", game, at.x, 0.8)
	game.say("The lock is gone. So is the quiet.")


func light_wall() -> Vector4:
	var wall := super()
	wall.w = 0.9
	return wall


func try_it() -> String:
	return "Try the gate"


func _draw() -> void:
	var tall := floor_top - doorway_top
	# The frame against the back wall and under the ceiling stays.
	draw_rect(Rect2(-2, doorway_top - 5, 16, 5), SHADE)
	draw_rect(Rect2(-2, doorway_top - 5, 16, 1), BAR)
	draw_rect(Rect2(-2, doorway_top, 3, tall), SHADE)
	draw_rect(Rect2(-2, doorway_top, 1, tall), BAR)
	var shift := _kick.shaken
	if amount < 0.12:
		# Bars one behind the other: each nearer one stands lower on the floor.
		for i in 5:
			var x := 1.0 + i * 2.5 + shift
			_bar(roundf(x), doorway_top + i * 2.0, tall + i * 4.5, 1.0 if i < 3 else 2.0)
		for y: float in [doorway_top + 26, 214.0, floor_top - 22]:
			for i in 12:
				draw_rect(Rect2(1.0 + i + shift, y + floorf(i / 3.0), 1, 3), BAR if i % 3 else BRIGHT)
		_draw_lock(_lock_at() + Vector2(shift, 0))
		return
	var w := roundf(PANEL * sin(amount * PI / 2.0))
	var drop := roundf(24.0 * (1.0 - amount))
	for i in 8:
		var part := i / 7.0
		_bar(-roundf(w * part), doorway_top + 2.0, tall - 2.0 + roundf(drop * part), 2.0)
	for y: float in [doorway_top + 26, 214.0, floor_top - 22]:
		draw_rect(Rect2(-w, y, w, 3), BAR)
		draw_rect(Rect2(-w, y, w, 1), BRIGHT)
	_draw_lock(Vector2(-w, 220))


func _bar(x: float, top: float, tall: float, wide: float) -> void:
	draw_rect(Rect2(x, top, wide, tall), BAR)
	draw_rect(Rect2(x, top, 1, tall), BRIGHT if wide > 1.0 else BAR.lerp(SHADE, 0.35))


func _draw_lock(at: Vector2) -> void:
	if broken: # only what the bullets left of it
		draw_rect(Rect2(at, Vector2(8, 5)), SHADE)
		draw_rect(Rect2(at + Vector2(1, 1), Vector2(3, 3)), Color("8d7a4c"))
		draw_rect(Rect2(at + Vector2(4, 1), Vector2(3, 5)), Color("0b0c0f"))
		draw_rect(Rect2(at + Vector2(1, 6), Vector2(2, 3)), Color("6d5f38"))
		return
	draw_rect(Rect2(at, Vector2(8, 12)), SHADE)
	draw_rect(Rect2(at + Vector2(1, 1), Vector2(6, 10)), Color("8d7a4c"))
	draw_rect(Rect2(at + Vector2(1, 1), Vector2(6, 1)), Color("c4ad72"))
	draw_rect(Rect2(at + Vector2(3, 4), Vector2(2, 2)), Color("0b0c0f"))
	draw_rect(Rect2(at + Vector2(3, 6), Vector2(1, 2)), Color("0b0c0f"))
	if _shot_up > 0.0:
		draw_rect(Rect2(at + Vector2(5, 2), Vector2(2, 2)), Color("0b0c0f"))
	if _shot_up > 0.5:
		draw_rect(Rect2(at + Vector2(1, 8), Vector2(2, 2)), Color("0b0c0f"))


func what() -> String:
	return "Gate"
