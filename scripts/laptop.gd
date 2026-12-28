class_name Laptop
extends Interactable
## Somebody's laptop, open and still glowing. Without power it runs on its battery while somebody uses it. It can be taken along
## as an Item and used in the hands, see Hauling. For a computer that stays where it is, see DesktopPc.

## Passed on from the camera that somebody looks through, a few times a second.
signal watched(camera: WallCamera, seconds: float)

## Game hours the battery lasts, and hours to charge it.
const LASTS := 3.0
const CHARGES_IN := 2.0
const SHINES := 0.45

@export var owner_name := "Someone"
## Empty opens at once.
@export var password := ""
@export var hint := ""
## Each is "From|Subject|Text".
@export var mails: PackedStringArray = []
## Each is "Title|Text".
@export var files: PackedStringArray = []
## Ids of the programs that it has besides those of every computer, see Programs.
@export var installed: PackedStringArray = []
## Shows what the wall cameras see, in the places listed below. Only for maps that somebody made: in this building there is a program
## for them, see Cctv.
@export var cameras := false
@export var camera_places: PackedStringArray = []
## For one without a battery.
@export var needs_power := false

var battery := 1.0
## Stands where its cord reaches an outlet.
var plugged := true
## In the hands of the survivor, not in the room.
var in_hand := false
var glow := PixelLight.new()
var screen: LaptopScreen
var _lit := GlowDots.new()
var _game: Game
## What its screen remembers from a saved game.
var _kept := {}


func _init() -> void:
	grab = Vector2(16, 12)
	visibility_layer = PixelRenderer.ART
	glow.kind = PixelLight.Kind.GLOW
	glow.color = Color(0.55, 0.78, 0.8)
	glow.energy = SHINES
	glow.reach = 30.0
	glow.position = Vector2(0, -3)


func _ready() -> void:
	glow.needs_power = needs_power
	add_child(glow)
	_show_lit()
	add_child(_lit)
	glow.shine = glow.get_path_to(_lit)


## What the screen shows from further away.
func _show_lit() -> void:
	_lit.put([[Rect2(-9, -8, 18, 9), Color("5f8f92")], [Rect2(-9, -8, 18, 1), Color("86b4b3")], [Rect2(-6, -5, 7, 1), Color("b9d3cf")], [Rect2(-6, -3, 10, 1), Color("86b4b3")]])


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(screen) and screen.get_parent() == null:
		screen.free()


func prompt() -> String:
	return "Use the laptop"


func seen_as() -> String:
	return owner_name + "'s laptop"


func use(game: Game) -> void:
	_game = game
	if needs_power and not (game.level.power and plugged):
		game.say("Dead. It needs power." if plugged else "Dead. The cord doesn't reach an outlet from here.")
		return
	if battery <= 0.0:
		game.say("The battery is empty.")
		return
	if glow.current_energy() <= 0.02:
		game.say("The screen stays dark.")
		return
	if screen == null:
		screen = LaptopScreen.new()
		screen.setup(self, game)
		screen.from_save(_kept)
		screen.brightness_changed.connect(_set_brightness)
		_set_brightness()
		screen.shut_down.connect(game.computer.close)
	screen.opened()
	game.computer.open_other(screen, glow, game.clock)


func _set_brightness() -> void:
	glow.energy = SHINES * (Computer.DARK if screen.desktop.is_dark else 1.0)


func is_in_use() -> bool:
	return _game != null and _game.computer.visible and _game.computer._shown == screen


func _process(delta: float) -> void:
	if needs_power or _game == null:
		return
	var hours := delta / _game.clock.seconds_per_hour
	if _game.level.power and plugged:
		battery = minf(1.0, battery + hours / CHARGES_IN)
	elif is_in_use():
		battery = maxf(0.0, battery - hours / LASTS)
	glow.switched_on = battery > 0.0


func _draw() -> void:
	draw_rect(Rect2(-11, -10, 22, 13), Color("23272e"))
	draw_rect(Rect2(-11, -10, 22, 1), Color("4e555f"))
	draw_rect(Rect2(-9, -8, 18, 9), Color("10151b"))
	draw_rect(Rect2(-12, 3, 24, 2), Color("666f78"))
	draw_rect(Rect2(-12, 5, 24, 1), Color("2c3038"))
	draw_rect(Rect2(-3, 3, 6, 1), Color("3a4149"))


## The sensors and cameras of the survivor that it is connected to, see DesktopScreen.links.
func links() -> Dictionary:
	return screen.links if screen else links_in({_kept = _kept})


static func links_in(about: Dictionary) -> Dictionary:
	return about.get_or_add("_kept", {}).get_or_add("links", {tags = [], quiet = false})


func to_save() -> Dictionary:
	return {screen = screen.to_save() if screen else _kept}


func from_save(kept: Dictionary) -> void:
	_kept = kept.screen
	glow.switched_on = battery > 0.0
