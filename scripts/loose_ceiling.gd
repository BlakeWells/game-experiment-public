class_name LooseCeiling
extends Hazard
## A wet piece of ceiling that comes down when somebody walks under it without care.

const FALL := 520.0
## How far above the feet it hits a head.
const HEAD := 118.0

var _falling := -1.0
var _speed := 0.0

@onready var _sag: Sprite2D = $Sag
@onready var _hole: Sprite2D = $Hole
@onready var _slab: Sprite2D = $Slab
@onready var _rubble: Sprite2D = $Rubble


func prompt() -> String:
	return "Look up"


func use(game: Game) -> void:
	game.say("If I walk softly, it holds.")


func go_off(_game: Game) -> void:
	_sag.visible = false
	_hole.visible = true
	_slab.visible = true
	_falling = 0.0


func _process(delta: float) -> void:
	super(delta)
	if _falling < 0.0:
		return
	var game := get_tree().get_first_node_in_group("game") as Game
	_speed += FALL * delta
	var before := _slab.position.y
	_slab.position.y += _speed * delta
	var head := _rubble.position.y - HEAD
	if before < head and _slab.position.y >= head and absf(game.survivor.world_x - global_position.x) < 34.0:
		game.survivor.stumble()
		if game.inventory.outfit() and game.inventory.outfit().bullet_share("head") < 0.5:
			game.say("Right on the helmet.")
		else:
			game.body.hurt("head", "cut")
			game.say("My head.")
	if _slab.position.y >= _rubble.position.y:
		_slab.visible = false
		_rubble.visible = true
		_falling = -1.0
		game.noise.emit(_rubble.global_position, 0.9)
		game.sounds.play("wall_falls", game, global_position.x)


## Saved while it came down: then it is down.
func to_save() -> Dictionary:
	var kept := super()
	if _falling >= 0.0:
		kept.shown.Slab = false
		kept.shown.Rubble = true
	return kept
