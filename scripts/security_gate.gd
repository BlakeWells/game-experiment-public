class_name SecurityGate
extends Gate
## One of the two gates beside the stairs of floor 23. There are several ways past: the master key of the night guards, a
## staff card or a keycard breaker while its hall has power, a lockpick and patience, or none of it, through the ducts, a balcony or the fire
## escape. Nothing gets through while it is locked.

const KEY := "master_key"
const CARD := "staff_card"
const LINE := "A security gate. There is a keyhole, and a reader for cards."
const DEAD := "The reader is dark. No power."
const LAMP := [Color("6e2a20"), Color("d8543c"), Color("7fc98a")]


func _init() -> void:
	super()
	pins = 5


func _ready() -> void:
	super()
	lock.done = "It gives. Now anything can walk through here."


func what() -> String:
	return "Security gate"


func _has_power() -> bool:
	var level := get_parent() as Level
	return level != null and level.power


func _means(game: Game) -> String:
	if game and game.inventory.has(KEY):
		return KEY
	if game and game.inventory.has(CARD):
		return CARD
	return CardBreaker.ITEM if CardBreaker.can(game) and _has_power() else ""


func prompt() -> String:
	if not locked:
		return super()
	match _means(get_tree().get_first_node_in_group("game") as Game):
		KEY: return "Unlock it"
		CARD: return "Hold the card to the reader"
		CardBreaker.ITEM: return CardBreaker.PROMPT
	return super()


func use(game: Game) -> void:
	if not locked:
		super(game)
		return
	match _means(game):
		KEY:
			_give_way(game, "locked", 0.2)
		CARD when _has_power():
			_give_way(game, "beep", 0.35)
		CardBreaker.ITEM:
			CardBreaker.start(game, Vector2(global_position.x + 20.0, global_position.y + 205.0), _give_way.bind(game, "beep", 0.35))
		CARD when not lock.can_pick(game):
			game.say(DEAD)
		_:
			lock.attempt(game, LINE)


func _give_way(game: Game, sound: String, loud: float) -> void:
	locked = false
	is_open = true
	game.sounds.play(sound, game, middle(), 0.6)
	game.noise.emit(Vector2(middle(), 220.0), loud)
	queue_redraw()


func _process(delta: float) -> void:
	super(delta)
	if Engine.get_process_frames() % 30 == 0: # the lamp of the reader
		queue_redraw()


## Beside the lock: a reader with one lamp.
func _draw() -> void:
	super()
	var at := Vector2(16, 198)
	draw_rect(Rect2(at, Vector2(9, 15)), SHADE)
	draw_rect(Rect2(at + Vector2(1, 1), Vector2(7, 13)), Color("23282e"))
	draw_rect(Rect2(at + Vector2(2, 8), Vector2(5, 1)), BAR)
	draw_rect(Rect2(at + Vector2(3, 3), Vector2(3, 2)), LAMP[2] if not locked and _has_power() else LAMP[1 if _has_power() else 0])
