class_name CardDoor
extends LockedDoor
## A door of steel with a card reader. `card` opens it as often as one likes, and a keycard breaker does as well, once. One with
## pins has a keyhole besides. With `shuts_itself` it falls shut behind everybody and asks again the next time: those are in
## Building.CARD_DOORS. The reader has a battery, so it also works in the dark.

const LAMP_AT := Vector2(50, 12)

@export var card := "nypd_keycard"
@export var shuts_itself := false

var _lamp := GlowDots.new()
var _green := 0.0


func _init() -> void:
	super()
	pins = 0
	sturdy = 0
	metal = true


func _ready() -> void:
	super()
	lock.on_open = func() -> void: # a pick, or tools: whatever kept it shut is gone
		locked = false
		if shuts_itself:
			_played().building.forced[Building.short(leads_to)] = true
	_lamp.position = LAMP_AT
	add_child(_lamp)


## Something broke it in, so nothing holds it any more.
func _is_forced() -> bool:
	var game := _played()
	return game != null and game.building.forced.has(Building.short(leads_to))


func _is_open() -> bool:
	return not locked or _is_forced()


func _has_card() -> bool:
	var game := _played()
	return game != null and game.inventory.has(card)


func prompt() -> String:
	if _is_open():
		return where
	if _has_card():
		return "Hold the card to the reader"
	return CardBreaker.PROMPT if CardBreaker.can(_played()) else lock.prompt("Try the door")


func use(game: Game) -> void:
	if _is_open():
		game.travel(leads_to, arrive_at)
		return
	game.tried[Building.short(leads_to)] = true
	if _has_card():
		_opens(game)
	elif CardBreaker.can(game):
		CardBreaker.start(game, lock.spot, _opens.bind(game))
	else:
		lock.attempt(game, locked_line)


func _opens(game: Game) -> void:
	_green = 1.5
	game.sounds.play("beep", game, global_position.x, 0.5)
	game.be_heard(game.survivor.position, 0.1)
	if shuts_itself:
		game.travel(leads_to, arrive_at)
	else:
		locked = false


func second_prompt() -> String:
	return "" if not _is_open() else super()


func _process(delta: float) -> void:
	super(delta)
	_green = maxf(0.0, _green - delta)
	_lamp.put([[Rect2(0, 0, 2, 2), Color("7fc98a") if _green > 0.0 or _is_open() else Color("d8543c")]])
