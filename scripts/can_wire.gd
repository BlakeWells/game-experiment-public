class_name CanWire
extends Tripwire
## A wire with cans that somebody hung up, see CanWires. For the survivor it is like those that were there from the start: once known
## they step over it, but not at a run.

## Its row in Hauling.stands.
var kept: Array = []


static func of(row: Array) -> CanWire:
	var made := CanWire.new()
	made.kept = row
	made.name = "Tripwire"
	made.notice = "A wire. With cans on it."
	made.half = 6.0
	made.reach = 34.0
	made.label_at = Vector2(0, -24)
	made.mark_at = Vector2(0, 8)
	var wide := Gadgets.picture(CanWires.ITEM).get_size()
	made.position = Vector2(row[1] + floorf(wide.x / 2.0), row[2] + 11.0)
	for one: Array in [["Up", Gadgets.picture(CanWires.ITEM), Vector2(0, 14)], ["Down", load("res://art/tripwire_down.png"), Vector2(4, 30)]]:
		var sprite := Sprite2D.new()
		sprite.name = one[0]
		sprite.texture = one[1]
		sprite.position = one[2]
		sprite.visibility_layer = PixelRenderer.ART
		made.add_child(sprite)
	made.noticed = row[4].known
	made.spent = not row[4].up
	return made


func _ready() -> void:
	_show()


func _process(delta: float) -> void:
	if spent == kept[4].up: # somebody else walked into it, or hung it up again
		spent = not kept[4].up
		_show()
	noticed = noticed or kept[4].known
	super(delta)
	kept[4].known = noticed


func _show() -> void:
	_up.visible = kept[4].up
	_down.visible = not kept[4].up


func is_known() -> bool:
	return noticed or spent


func seen_as() -> String:
	return notice if kept[4].up else "Cans on a wire, on the floor"


func prompt() -> String:
	return "Take it down" if kept[4].up else "Hang it up again"


func second_prompt() -> String:
	return "" if kept[4].up else "Take it"


func use(game: Game) -> void:
	if kept[4].up:
		game.can_wires.take_down(kept)
	else:
		game.can_wires.hang_again(kept)


func second_use(game: Game) -> void:
	if not kept[4].up:
		game.can_wires.take_down(kept)


func go_off(game: Game) -> void:
	super(game)
	kept[4].up = false
	kept[4].known = true
	game.alife.noise(game.level.scene_file_path, global_position.x, LOUD, game.survivor, false, "cans")


## It is kept in Hauling.stands.
func to_save() -> Dictionary:
	return {}


func from_save(_kept: Dictionary) -> void:
	pass
