class_name Lock
extends RefCounted
## The lock of a door or gate: what Lockpick works on. It remembers which pins are set.

var pins := 0
## How far up each pin sets, from 0 to 1.
var sets_at := PackedFloat32Array()
var pins_set := 0
## The perception it takes to feel these pins, see Stats.
var needs := 1
## In the room.
var spot := Vector2.ZERO
var on_open: Callable
## What the survivor thinks when the last pin is set.
var done := "That's it."
var _hinted := false


func to_save() -> Array:
	return [Array(sets_at), pins_set, _hinted]


## Left alone when the lock has another number of pins by now.
func from_save(kept: Array) -> void:
	if kept and kept[0].size() == pins:
		sets_at = PackedFloat32Array(kept[0])
		pins_set = kept[1]
		_hinted = kept[2]


func _init(count: int, at: Vector2, opens: Callable, can_be_kicked := false) -> void:
	pins = count
	needs = Stats.for_lock(count, can_be_kicked)
	spot = at
	on_open = opens
	for i in pins:
		sets_at.append(randf_range(0.36, 0.86))


func can_pick(game: Game) -> bool:
	return pins > 0 and game.inventory.has("lockpick") and Stats.mine("perception") >= needs


## There is a pick, but the pins are too fine for this survivor.
func is_too_fine(game: Game) -> bool:
	return pins > 0 and game.inventory.has("lockpick") and not can_pick(game)


## What E does at something locked with this.
func prompt(try_it: String) -> String:
	var game := Engine.get_main_loop().get_first_node_in_group("game") as Game
	if game and can_pick(game):
		return "Pick the lock"
	return Toolbox.PROMPT if Toolbox.mine(game) else try_it


## Picks it, or forces it with tools, or says `line`, the first time with a hint.
func attempt(game: Game, line: String) -> void:
	if can_pick(game):
		Lockpick.start(game, self)
		return
	if Toolbox.mine(game):
		ToolWork.start(game, spot, func() -> void:
			on_open.call()
			game.say(done))
		return
	if is_too_fine(game):
		game.say("%s I can't feel the pins. That takes perception %d." % [line, needs])
		return
	game.be_heard(game.survivor.position, 0.1)
	game.sounds.play("locked", game, spot.x, 0.6)
	game.say(line if _hinted or pins == 0 else line + " Something thin could open it.")
	_hinted = true
