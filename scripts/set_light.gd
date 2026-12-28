class_name SetLight
extends Interactable
## A battery light where it stands or hangs. See SetLights.

## Its row in Hauling.stands.
var kept: Array = []
var lamp := SetLamp.new()
var _dark := Sprite2D.new()
var _lit := Sprite2D.new()


func _init() -> void:
	reach = 30.0
	_dark.visibility_layer = PixelRenderer.ART
	_lit.visibility_layer = PixelRenderer.ART | PixelRenderer.SCREEN
	for sprite: Sprite2D in [_dark, _lit]:
		sprite.centered = false
		add_child(sprite)
	add_child(lamp)


func stand(row: Array) -> void:
	kept = row
	var id: String = row[4].id
	_dark.texture = Gadgets.picture(id)
	_lit.texture = Gadgets.picture(id + "_lit")
	var wide := _dark.texture.get_size()
	position = Vector2(row[1], row[2]) + (wide / 2.0).floor()
	_dark.position = -(wide / 2.0).floor()
	_lit.position = _dark.position
	lamp.position = SetLights.ALL[id].at
	lamp.of(row[4])
	grab = wide / 2.0 + Vector2(4, 4)
	label_at = Vector2(0, -wide.y / 2.0 - 14.0)
	_lit.modulate.a = _shows()


func _shows() -> float:
	return minf(1.0, lamp.shown_energy() / lamp.energy)


func _process(_delta: float) -> void:
	_lit.modulate.a = _shows()


## Doors and drawers come first.
func distance_from(x: float) -> float:
	return super(x) + 7.0


func seen_as() -> String:
	var called: String = SetLights.ALL[kept[4].id].name
	var left := SetLights.charge_of(kept[4])
	return called.left(1).to_upper() + called.substr(1) + (", %d%%" % ceili(left * 100.0) if left > 0.0 else ", empty")


func prompt() -> String:
	if SetLights.charge_of(kept[4]) <= 0.0:
		return "Put in new batteries" if _has_batteries() else "Look at it"
	return "Switch it off" if kept[4].on else "Switch it on"


func second_prompt() -> String:
	return "Take it down"


func _has_batteries() -> bool:
	var game := get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null
	return game != null and game.inventory.has("batteries")


func use(game: Game) -> void:
	if SetLights.charge_of(kept[4]) > 0.0:
		game.set_lights.switch(kept)
	elif game.inventory.has("batteries"):
		game.set_lights.change_batteries(kept)
	else:
		game.say("The batteries are dead. I need new ones.")


func second_use(game: Game) -> void:
	game.set_lights.take_down(kept)
