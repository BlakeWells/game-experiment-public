extends "res://dev/dark.gd"
## Development only: the mimic gives no light, and static comes over the picture shortly before it is in view.
## Give a folder for pictures.
var m: Mimic


func _ready() -> void:
	SaveGame.file = "user://veil_test.save"
	Menu.shown = true
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await wait(0.6)
	game.help.visible = false
	m = game.mimic
	m.settle()
	game._show(Building.place("hall_24_west"))
	game.survivor.place(500.0)
	await wait(0.8)
	check("nothing gives light on it", m.find_children("*", "PixelLight", true, false).is_empty())
	check("no static without it", _noise() == 0.0)
	await _stands(1300.0)
	check("nor far away (%.2f)" % _noise(), _noise() < 0.05)
	await _stands(890.0)
	var near := _noise()
	check("it comes before the mimic does (%.2f)" % near, near > 0.4)
	await picture("veil_near")
	await _stands(620.0)
	check("and is fainter while it stands there (%.2f)" % _noise(), _noise() < near and _noise() > 0.2)
	await picture("veil_seen")
	Settings.calm = true
	Settings.use(game)
	await _stands(620.0)
	check("half of it with less flicker and glitch (%.2f)" % _noise(), _noise() < 0.35)
	Settings.calm = false
	Settings.use(game)
	m.state = Mimic.State.AWAY
	await wait(3.0)
	check("gone with it", _noise() == 0.0)
	game._show(Mimic.HALLWAY)
	for at: float in [890.0, 640.0]:
		await _stands(at)
		await picture("veil_lit_%d" % at)
	game._show(Building.place("hall_24_west"))
	game.inventory.worn[Item.SLOTS.find("shoulder")] = Item.new("flashlight")
	game.flashlight.on = true
	await _stands(600.0)
	await picture("veil_beam")
	print("WRONG in total: %d" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


func _noise() -> float:
	return (game.screen.material as ShaderMaterial).get_shader_parameter("noise")


## Holds it somewhere for as long as the picture needs to follow.
func _stands(at: float) -> void:
	m.place = game.level.scene_file_path
	for i in 60:
		m.state = Mimic.State.ROAM
		m.x = at
		m.facing = -1.0
		game.survivor.place(500.0)
		await wait(0.04)
	print("      in the picture at %.2f" % game.screen.in_picture(Vector2(at, 0.0)).x)
