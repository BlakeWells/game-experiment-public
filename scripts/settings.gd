class_name Settings
extends RefCounted
## What the player chose in the menu. It is kept beside the saved game and has nothing to do with it.

## Dark rooms stay dark and lit ones do not wash out.
const BRIGHTNESS := Vector2(0.8, 1.3)

static var file := "user://settings.cfg"
## Of the game only, from 0 to 1.
static var volume := 1.0
static var brightness := 1.0
static var full_screen := false
## Halves how much lamps falter and how badly a mimic comes apart, for epilepsy and headaches.
static var calm := false
## The plan of the floor in the corner.
static var minimap := true
## Pictures per second in the corner, see FpsCounter.
static var fps := true
static var developer_keys := true


static func open() -> void:
	var kept := ConfigFile.new()
	if kept.load(file) != OK:
		full_screen = is_full()
		return
	volume = clampf(float(kept.get_value("sound", "volume", volume)), 0.0, 1.0)
	brightness = clampf(float(kept.get_value("picture", "brightness", brightness)), BRIGHTNESS.x, BRIGHTNESS.y)
	calm = bool(kept.get_value("picture", "calm", calm))
	minimap = bool(kept.get_value("picture", "minimap", minimap))
	fps = bool(kept.get_value("picture", "fps", fps))
	developer_keys = bool(kept.get_value("keys", "developer", developer_keys))
	full_screen = bool(kept.get_value("picture", "full_screen", is_full()))


static func keep() -> void:
	var kept := ConfigFile.new()
	kept.set_value("sound", "volume", volume)
	kept.set_value("picture", "brightness", brightness)
	kept.set_value("picture", "calm", calm)
	kept.set_value("picture", "minimap", minimap)
	kept.set_value("picture", "fps", fps)
	kept.set_value("picture", "full_screen", full_screen)
	kept.set_value("keys", "developer", developer_keys)
	kept.save(file)


## Makes the game sound and look like it.
static func use(game: Game) -> void:
	AudioServer.set_bus_volume_linear(0, volume)
	AudioServer.set_bus_mute(0, volume <= 0.0)
	(game.screen.material as ShaderMaterial).set_shader_parameter("brightness", brightness)
	PixelLight.restless = 0.5 if calm else 1.0
	game.show_help(developer_keys)
	if full_screen != is_full():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full_screen else DisplayServer.WINDOW_MODE_WINDOWED)


static func is_full() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]


static func switch_full_screen(game: Game) -> void:
	full_screen = not is_full()
	if game.saves:
		keep()
	use(game)
