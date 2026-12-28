class_name Safe
extends Interactable
## A small safe with a keypad. Only its number opens it: no pick, kick or axe. Open, it can be searched.

const PICTURE := preload("res://art/safe.png")
const CLICK := 0.05
const BEEP := 0.3

@export var code := "0000"
## Item ids from item.gd.
@export var holds: PackedStringArray = []

var is_open := false
var inside := Stash.new()


func _init() -> void:
	grab = Vector2(21, 19)
	visibility_layer = PixelRenderer.ART


func _ready() -> void:
	inside.what = "safe"
	inside.holds = holds
	inside.reach = 0.0
	add_child(inside)


func prompt() -> String:
	return "Search the safe" if is_open else "Enter a number"


func seen_as() -> String:
	return "Open safe" if is_open else "Safe"


func searchable() -> Stash:
	return inside if is_open else null


func second_prompt() -> String:
	return ""


func use(game: Game) -> void:
	if is_open:
		BagScreen.search(game, inside)
	elif CloseUp.can_open(game):
		Keypad.new(self).show_for(game, global_position)


func to_save() -> Dictionary:
	inside.holds = holds
	return {inside = inside.to_save()}


func from_save(kept: Dictionary) -> void:
	inside.from_save(kept.inside)


func unlock() -> void:
	is_open = true
	queue_redraw()


func _draw() -> void:
	var corner := -(PICTURE.get_size() / 2.0).floor()
	draw_texture(PICTURE, corner)
	if is_open: # the dark inside, and the door swung to the left
		draw_rect(Rect2(corner + Vector2(3, 4), Vector2(20, 28)), Color("0b0c0f"))
		draw_rect(Rect2(corner + Vector2(3, 18), Vector2(20, 1)), Color("3a4149"))
		draw_rect(Rect2(corner + Vector2(-6, 2), Vector2(8, 33)), Color("6f7880"))
		draw_rect(Rect2(corner + Vector2(-6, 2), Vector2(1, 33)), Color("a2abb1"))
		draw_rect(Rect2(corner + Vector2(1, 2), Vector2(1, 33)), Color("3a4149"))


class Keypad extends CloseUp:
	const KEYS := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "C", "0"]
	const TELLS := 0.7

	var typed := ""
	var _safe: Safe
	## Seconds that the answer still shows.
	var _tells := 0.0
	var _pressed := ""
	var _down := 0.0

	func _init(safe: Safe) -> void:
		_safe = safe
		extent = Vector2(82, 118)

	func box(sign_on_it: String) -> Rect2:
		var i := KEYS.find(sign_on_it)
		return Rect2(10 + i % 3 * 21, 36 + i / 3 * 19, 19, 17)

	func clicked(at: Vector2) -> void:
		for sign_on_it: String in KEYS:
			if box(sign_on_it).has_point(at):
				press(sign_on_it)

	func key(code: Key) -> bool:
		if code >= KEY_0 and code <= KEY_9:
			press(str(code - KEY_0))
		elif code >= KEY_KP_0 and code <= KEY_KP_9:
			press(str(code - KEY_KP_0))
		elif code == KEY_BACKSPACE or code == KEY_C:
			press("C")
		else:
			return false
		return true

	func press(sign_on_it: String) -> void:
		if _tells > 0.0 or _safe.is_open:
			return
		_pressed = sign_on_it
		_down = 0.12
		_sound(CLICK)
		if sign_on_it == "C":
			typed = ""
			return
		typed += sign_on_it
		if typed.length() < 4:
			return
		_tells = TELLS
		if typed == _safe.code:
			_safe.unlock()
			game.sounds.play("safe_opens", game, spot.x)
		else:
			_sound(BEEP)

	func _sound(loudness: float) -> void:
		game.noise_meter.add(loudness)
		game.noise.emit(spot, loudness)
		game.sounds.play("pin_slips" if loudness == BEEP else "switch", game, spot.x, 0.7)

	func _process(delta: float) -> void:
		super(delta)
		_down = maxf(0.0, _down - delta)
		if _tells <= 0.0 or _leaving:
			return
		_tells -= delta
		if _tells <= 0.0:
			typed = ""
			if _safe.is_open:
				close()
				BagScreen.search(game, _safe.inside)

	func _draw() -> void:
		draw_rect(Rect2(Vector2(2, 2), extent), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(Vector2.ZERO, extent), Color("23272e"))
		draw_rect(Rect2(Vector2.ONE, extent - Vector2(2, 2)), Color("4e555f"))
		draw_rect(Rect2(Vector2.ONE, Vector2(extent.x - 2.0, 1)), Color("8d949b"))
		draw_rect(Rect2(10, 9, 61, 20), Color("10151b"))
		var color := Color("8fc0bd")
		if _tells > 0.0:
			color = Color("86ab8c") if _safe.is_open else Color("c4694f")
		for i in 4:
			_write(Vector2(18 + i * 13, 23), typed[i] if i < typed.length() else "-", color if i < typed.length() else color.darkened(0.45))
		for sign_on_it: String in KEYS:
			var at := box(sign_on_it)
			var is_down := _down > 0.0 and _pressed == sign_on_it
			draw_rect(at, Color("191c22"))
			draw_rect(Rect2(at.position + Vector2(0, 1 if is_down else 0), at.size - Vector2(0, 2)), Color("8d949b") if at.has_point(pointer) else Color("7b848c"))
			_write(at.position + Vector2(7, 12 if is_down else 11), sign_on_it, Color("191c22"))
