class_name Bed
extends Interactable
## Sleeping gives rest and costs hours. The sheets can be taken off and torn up.

## Hours that fill an empty body up again.
const HOURS := 7.0
## More rested than this, nobody falls asleep.
const AWAKE := 0.85

## Sheets that can still be taken off.
@export var sheets := 2
## How well one sleeps in it, from 0 to 1.
@export var quality := 0.7
## A sleeping bag, which can be rolled up again.
var portable := false
## What each missing sheet takes away from the comfort.
const WITHOUT := 0.18
## Known after the first sheet.
static var _knows := false


func _init() -> void:
	grab = Vector2(70, 34)


func _ready() -> void:
	_dress()


## How well one sleeps in it now.
func comfort() -> float:
	return quality if portable else maxf(0.2, quality - WITHOUT * (2 - sheets))


func prompt() -> String:
	return "Sleep (%s)" % Camp.words_for_bed(comfort())


func seen_as() -> String:
	return ("Sleeping bag, " if portable else "Bed, ") + Camp.words_for_bed(comfort())


## The blanket comes off first, then the sheet below it.
func _dress() -> void:
	var sprite := picture() if not portable else null
	var called := Hauling.picture_of(sprite).get_slice("_bare", 0) if sprite else ""
	if ResourceLoader.exists("res://art/%s_bare1.png" % called):
		sprite.texture = load("res://art/%s.png" % called if sheets >= 2 else "res://art/%s_bare%d.png" % [called, 2 - sheets])


## The furniture that this is the bed of, or null.
func picture() -> Sprite2D:
	for node in get_parent().get_children():
		var sprite := node as Sprite2D
		if sprite == null or sprite.texture == null or sprite.centered or not Rect2(sprite.position, sprite.texture.get_size()).grow(12.0).has_point(position):
			continue
		if InBed.MATTRESS.has(Hauling.picture_of(sprite).get_slice("_bare", 0)):
			return sprite
	return null


func second_prompt() -> String:
	if portable:
		return "Roll it up"
	return ("Take the blanket" if sheets > 1 else "Take the sheet") if sheets > 0 else super()


func second_use(game: Game) -> void:
	if portable:
		if game.inventory.take([Item.new(Camp.BAG)], 0):
			game.hauling.take_back(self)
			game.sounds.play("soft", game, global_position.x, 0.4)
		else:
			game.say("I need a free hand for that.")
	elif sheets <= 0:
		super(game)
	elif not game.inventory.take([Item.new("sheet")], 0):
		game.say("I need a free hand for that.")
	else:
		sheets -= 1
		_dress()
		game.sounds.play("soft", game, global_position.x, 0.4)
		game.be_heard(game.survivor.position, 0.12)
		var aired: bool = sheets == 0 and game.traces.airs(game.level.scene_file_path, position.x)
		if aired and game.last_slept.get("place", "") == game.level.scene_file_path:
			game.last_slept = {}
		if aired:
			game.say("Bare mattress. It doesn't smell of anybody now.")
		elif not _knows:
			_knows = true
			game.say("Torn up, that is three strips. Four knotted together would reach the next balcony down.")


func use(game: Game) -> void:
	if game.needs.levels.rest > AWAKE and game.needs.drowsy == 0.0:
		game.say("I couldn't sleep now.")
		return
	game.bag_screen.show_page(SleepPage.new(game, comfort()))
