class_name Appliance
extends Interactable
## Something at home that runs for a while: a stove, a radio, a washing machine. It goes on while nobody is there:
## the game calls `work` about once a second for every place that was entered, seen or not.

## Draws itself. Turn it off where the picture of the room already shows it.
@export var own_look := true
## A light that is on while it runs.
@export var light: NodePath

var on := false
## Stands where its cord reaches an outlet.
var plugged := true


func _init() -> void:
	visibility_layer = PixelRenderer.ART


func _ready() -> void:
	_shine()


## Override this. `place` is where it stands, and `seconds` have passed since the last time.
func work(_game: Game, _place: String, _seconds: float) -> void:
	pass


## How much of the survivor's own noise it covers in the same room.
func masks() -> float:
	return 0.0


func _has_power(game: Game) -> bool:
	var level := get_parent()
	while level and not level is Level:
		level = level.get_parent()
	return plugged and level != null and (level as Level).power and game.building.has_power((level as Level).scene_file_path)


## `what` is "" for what only others hear, because the survivor hears it in another way. Heard by the survivor, and by anything else in the building. `sudden` is anything but a steady hum.
func _sound(game: Game, place: String, what: String, loud: float, sudden := false) -> void:
	if what:
		game.sounds.play_from(place, what, game, position.x, loud)
	if not sudden:
		game.mimic.hums(place, position.x, loud)
	if game.level.scene_file_path == place and sudden:
		game.noise.emit(global_position, loud)
	else:
		game.mimic.hear(place, position.x, loud, sudden, Mimic.A_THING)


func _switch(to: bool) -> void:
	on = to
	_shine()
	queue_redraw()


func _shine() -> void:
	if light:
		(get_node(light) as PixelLight).switched_on = on


func from_save(_kept: Dictionary) -> void:
	queue_redraw()
