class_name Fumbling
extends RefCounted
## Somebody who can barely stay awake lets things slip out of their fingers while they walk about. They see it happen, and
## it lies where they are.

## From this little rest on.
const BELOW := 0.15
## Seconds on foot until the next one, at the limit and with nothing left.
const EVERY := Vector2(95.0, 40.0)
## Never these: without them somebody could be stuck.
const KEPT := ["phone", "wallet", "keycard", "master_key", "staff_card", "key_card", "roof_card", "nypd_keycard", "card_breaker", "id_card", "military_id", "passcode", "escape_key"]
const WORDS := ["It slipped out of my hand.", "My fingers are asleep.", "I dropped something."]
## How loud it is, as a share of what it is when thrown.
const FALLS := 0.45

var _until := -1.0


func update(game: Game, delta: float) -> void:
	var rest: float = game.needs.levels.rest
	if rest >= BELOW:
		_until = -1.0
		return
	if absf(game.survivor.velocity) < 6.0 or not game.survivor.is_free():
		return
	if _until < 0.0:
		_until = lerpf(EVERY.y, EVERY.x, rest / BELOW) * randf_range(0.7, 1.3)
	_until -= delta
	if _until < 0.0:
		let_slip(game)


## Out of a hand first, otherwise out of a pocket. False when there is nothing that could.
func let_slip(game: Game) -> bool:
	for place: Array in [game.inventory.hands, game.inventory.pockets]:
		var spots := range(place.size()).filter(func(i: int) -> bool: return place[i] != null and not place[i].id in KEPT and not (place[i] as Item).takes_both_hands())
		if spots.is_empty():
			continue
		var i: int = spots.pick_random()
		var item: Item = place[i]
		place[i] = null
		Stash.drop(game.level, item, game.survivor.world_x)
		var loud := item.loud() * FALLS
		game.sounds.play("soft", game, game.survivor.world_x, 0.5)
		game.noise.emit(game.survivor.position, loud)
		game.say(WORDS.pick_random())
		return true
	return false
