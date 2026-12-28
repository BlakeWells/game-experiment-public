class_name CardWork
extends Handwork
## A card reader with the breaker plugged into it. Turn its dial until the bars are full and leave it there: that is one
## number of the card. The box beeps for each, and the hall can hear that. Letting go of it all loses what was found.

const NUMBERS := 4
const DIAL := Vector2(98, 72)
const DIAL_SIZE := 15.0
## Turns of the dial from one end of the band to the other.
const TURNS := 2.0
## How near the right spot counts, and from how far away the bars rise.
const CLOSE := 0.045
const FELT := 0.3
## Seconds on the right spot for one number.
const HOLDS := 0.9
## Of a full charge.
const COSTS := 0.05
const HEARD := 0.12
const BARS := 7
const SCREEN := Color("10201c")
const LIT := Color("7fc98a")
const UNLIT := Color("24463a")
const RED := Color("d8543c")

## The breaker itself, whose batteries this takes.
var box: Item
var found := 0
## Where the dial stands on the band, and where the number is, both from 0 to 1.
var tuned := 0.0
var _right := 0.0
var _held := 0.0
var _digits := []


func _begin() -> void:
	for i in NUMBERS:
		_digits.append(randi_range(0, 9))
	_seek()
	hint = "Turn the dial"
	sound("pin_sets", 0.4, 0.03)


## The next number is never where the dial stands already.
func _seek() -> void:
	_held = 0.0
	_right = fposmod(tuned + randf_range(0.3, 0.7), 1.0)


## 1 is right on it.
func signal_now() -> float:
	return clampf(1.0 - (absf(tuned - _right) - CLOSE) / FELT, 0.0, 1.0)


func _work(delta: float) -> void:
	if grips and hand.distance_to(DIAL) < DIAL_SIZE * 2.2:
		_turn(went_round(DIAL, delta) / TURNS)
	_listen(delta)


func _slowly(delta: float) -> void:
	_turn(clampf(_right - tuned, -delta * 0.16, delta * 0.16))
	_listen(delta * 0.6)


func _turn(much: float) -> void:
	var before := tuned
	tuned = clampf(tuned + much, 0.0, 1.0)
	if floori(before * 24.0) != floori(tuned * 24.0):
		sound("pin_sets", 0.12, 0.0)


func _listen(delta: float) -> void:
	if absf(tuned - _right) > CLOSE:
		_held = maxf(0.0, _held - delta)
		hint = "Turn the dial" if signal_now() < 0.6 else "A little more"
		return
	hint = "Leave it there"
	_held += delta / Careers.much("hands")
	if _held < HOLDS:
		return
	found += 1
	box.charge = maxf(0.0, box.charge - COSTS)
	sound("beep", 0.35, HEARD)
	game.noise_meter.add(HEARD)
	if found >= NUMBERS:
		finish()
	elif box.charge <= 0.0:
		game.say(CardBreaker.DEAD)
		stop()
	else:
		_seek()


func _paint() -> void:
	# The reader on the wall, with its lamp, and the ribbon into its slot.
	block(Rect2(8, 14, 34, 62), Color("14161a"))
	block(Rect2(9, 15, 32, 60), Color("3a4048"))
	block(Rect2(9, 15, 32, 1), Color("5b626c"))
	block(Rect2(14, 21, 22, 12), Color("23282e"))
	block(Rect2(22, 25, 6, 4), LIT if found >= NUMBERS else RED)
	block(Rect2(14, 56, 22, 3), Color("0b0c0f"))
	for i in 3:
		stroke(Vector2(20 + i * 3, 57), Vector2(20 + i * 3, 84), [Color("b0563c"), Color("c9a24a"), Color("6f8fa3")][i])
		stroke(Vector2(20 + i * 3, 84), Vector2(62, 84 + i * 3 - 3), [Color("b0563c"), Color("c9a24a"), Color("6f8fa3")][i])
	# The box.
	block(Rect2(60, 8, 74, 88), Color("14161a"))
	block(Rect2(61, 9, 72, 86), Color("4b4f43"))
	block(Rect2(61, 9, 72, 1), Color("6d7260"))
	block(Rect2(65, 14, 64, 36), SCREEN)
	for i in NUMBERS:
		var there := i < found
		var spinning := str(int(_time * 9.0 + i * 3) % 10) if i == found else "-"
		draw_string(BagScreen.FONT, Vector2(71 + i * 14, 26), str(_digits[i]) if there else spinning, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(LIT if there else LIT.darkened(0.45), 1.0))
	var full := roundi(signal_now() * BARS)
	for i in BARS:
		block(Rect2(69 + i * 8, 46 - 2 - i * 2, 6, 2 + i * 2), LIT if i < full else UNLIT)
	block(Rect2(65, 50, roundf(64.0 * clampf(_held / HOLDS, 0.0, 1.0)), 1), LIT)
	# The dial.
	for y in range(-int(DIAL_SIZE), int(DIAL_SIZE) + 1):
		var wide := roundf(sqrt(DIAL_SIZE * DIAL_SIZE - y * y))
		block(Rect2(DIAL.x - wide, DIAL.y + y, wide * 2.0, 1), Color("23262b") if absi(y) < DIAL_SIZE - 1 else Color("5b626c"))
	var way := Vector2.UP.rotated(tuned * TURNS * TAU)
	stroke(DIAL + way * 5.0, DIAL + way * (DIAL_SIZE - 3.0), Color("d8d2c0"), 2.0)
	block(Rect2(118, 88, roundf(12.0 * box.charge), 3), LIT if box.charge > 0.25 else RED)
