class_name Cobweb
extends Interactable
## One web of SmallLife that a hand can tear down. It stays away.

const TAKES := 1.8
## It hangs down in shreds for so many seconds before it is gone.
const FALLS := 0.7

var life: SmallLife
var web: SmallLife.Web


func _init() -> void:
	by_mouse_only = true
	reach = 46.0


func prompt() -> String:
	return "Tear it down"


func seen_as() -> String:
	return "A spiderweb. Whoever made it is home." if web.spider else "A spiderweb. Nobody has come through here for a while."


func use(game: Game) -> void:
	if not game.survivor.is_free():
		return
	game.sounds.play("cloth", game, global_position.x, 0.2)
	await game.stand_facing(clampf(global_position.x, game.level.walk_from, game.level.walk_to), TAKES * game.needs.slowness())
	if not is_inside_tree() or game.is_seized() or game.level != get_parent():
		return
	life.tear(web)
	away()


## Also when a saved game says that it was torn down.
func away() -> void:
	remove_from_group("interactables")
	reach = 0.0


func to_save() -> Dictionary:
	return {gone = web.torn > 0.0}


func from_save(kept: Dictionary) -> void:
	if kept.get("gone", false):
		web.torn = FALLS
		web.spider = false
		reach = 0.0
