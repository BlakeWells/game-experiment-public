class_name StairGate
extends Gate
## What keeps everyone from the flight up at the left end of a place: a chain with a padlock, or the gate of the fire
## escape. Once it is off, it is off for everyone, whatever walks there.

## What the building calls it: "chained" for the stairs up to floor 26, "escape_shut" for the fire escape.
@export var clears := "chained"
## "chain" or "gate".
@export var look := "chain"
## The item that opens it, or "".
@export var key := ""

const LINK := Color("8a9298")
const LINES := {
	"chain": "A chain and a good padlock. Somebody up there did not want visitors.",
	"gate": "A steel gate, and a lock without a gap for a pick. There is a dab of red paint on it.",
}
const OPENED := {"chain": "Now anything can go up there.", "gate": "It's open. Anything can climb up there now."}


func _init() -> void:
	super()
	pins = 5
	doorway_top = 176.0


func _ready() -> void:
	super()
	lock.done = OPENED[look]


func _process(delta: float) -> void:
	super(delta)
	var game := get_tree().get_first_node_in_group("game") as Game
	if game and locked and not game.building.get(clears): # undone in an older game
		locked = false
		is_open = true
	if game and not locked and game.building.get(clears):
		game.building.set(clears, false)
		is_open = true
		game.say(OPENED[look])
		queue_redraw()


## Light goes up the stairs whatever hangs there.
func light_wall() -> Vector4:
	var wall := super()
	wall.w = 1.0
	return wall


func is_known() -> bool:
	return locked


func prompt() -> String:
	if not locked:
		return ""
	return "Unlock it" if _has_key() else super()


func second_prompt() -> String:
	return "Kick" if locked else ""


func _lock_at() -> Vector2:
	return Vector2(1, 264) if look == "chain" else super()


func try_it() -> String:
	return "Try the chain" if look == "chain" else "Try the gate"


func use(game: Game) -> void:
	if not locked:
		return
	if _has_key():
		locked = false
		game.sounds.play("pin_sets", game, middle())
		game.be_heard(game.survivor.position, 0.15)
	else:
		lock.attempt(game, LINES[look])


func _has_key() -> bool:
	var game := get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null
	return key != "" and game != null and game.inventory.has(key)


func _draw() -> void:
	if look == "gate":
		super()
	elif locked: # across the foot of the flight, from rail to rail
		var shift := _kick.shaken
		for line: Array in [[Vector2(-6, 236), Vector2(14, 282)], [Vector2(-4, 246), Vector2(12, 312)], [Vector2(-6, 270), Vector2(14, 262)]]:
			for i in 12:
				var at: Vector2 = (line[0] as Vector2).lerp(line[1], i / 11.0) + Vector2(shift, sin(i / 11.0 * PI) * 5.0)
				draw_rect(Rect2(at.floor(), Vector2(3, 2) if i % 2 else Vector2(2, 3)), LINK if i % 2 else SHADE)
		_draw_lock(_lock_at() + Vector2(shift, 0))
