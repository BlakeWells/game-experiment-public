class_name Corpse
extends Stash
## Somebody who did not get out. A mimic comes back here to eat, and may drag it off to where it sleeps. What they
## carried is still in their pockets.

const HORROR := 0.12
## Whoever lies on the floor lies nearer to the viewer than anybody walks, and is drawn over the boots. So people pass
## behind a body and never stand on it. The picture reaches this far above the line of the feet, enough to cover a boot,
## and ends below that line by at least and at most so much.
const COVERS := 21.0
const NEARER := Vector2(13.0, 23.0)
const LINES := ["Somebody lived here. Something has been eating here.", "The marks are fresh. It comes back to this.", "I should not be here when it does."]

const FRESH_LINES := ["My neighbour from 2504. They almost made it to their door.", "This happened today. The blood is not even dry.", "It will smell this. It smells everything."]

const CONVERT_LINES := ["That was somebody once. Then it only wore them.", "The face opened all the way back to the ears.", "It has claws. They were hands."]

const PUDDLE_LINES := ["That was one of them. Nothing in there has a shape any more.", "My eyes slip off it. I don't want to touch that."]

const SEARCHES := "Search the pockets"
const LOOKS := "Look at the body"

## So far above the floor they lie, on a sofa or a table. See Tumble.
var raised := 0.0
## One of its own, with the face still open.
var was_convert := false
## How far such a one has melted, from 0 to 1. See Melting.
var melts := 0.0
var _is_puddle := false
## Which soldier it was, such as "pilot", or "". See Fallen.
var who := ""
## How a convert tore them apart, one of KillMoves.KINDS, or "".
var killed_so := ""
const KILLED := {"guts": "Something pulled everything out of them", "mauls": "Their chest is dug open", "bites": "No head. It was bitten off", "halves": "Only the upper half. The legs are over there"}
const KILLED_LINES := {
	"guts": ["All of that was inside. All of it.", "It did not even eat. It only wanted to see."],
	"mauls": ["It went on long after they were dead.", "I can see the floor through the ribs."],
	"bites": ["The neck looks chewed. Nothing here has a mouth that big.", "I don't want to find the rest."],
	"halves": ["It pulled until they came apart. With its hands.", "There is so much blood. How can there be so much?"],
}
## Not eaten from yet.
@export var fresh := false
## Under a sheet.
var covered := false
## What it is wrapped in, one of BodyBag.KINDS, or "". Nothing comes out of a bag, and nobody sees who is in it. How far somebody got
## with that, from 0 to 1, with what they took for it, and whether something tore it open again. See Undertaking.
var bagged := ""
var wrapped := 0.0
var wraps_in := ""
var torn := ""
## What a dead soldier has on, as one thing to take off and wear, or null. See Fallen.
var outfit: Item
## Somebody took it: they lie there in their undershirt.
var stripped := false
## The Father was at it, and it is about to get up. See Turning. Now and then something in it moves.
var changes := false:
	set(now):
		if changes != now:
			changes = now
			set_process(now)
			if not now and is_inside_tree() and picture():
				picture().offset = Vector2.ZERO
const TWITCHES := Vector2(1.8, 5.5)
const TWITCH := 0.16
## Seconds to make sure that it stays down, with a knife and without, how loud that is, and what it does to whoever does it.
const ENDS_IT := Vector2(7.0, 14.0)
const ENDS_IT_LOUD := 0.5
const KNEELS_FROM := 34.0
var _to_twitch := 1.0
## Eaten further than this, there is nothing left of it that anybody could wear.
const TORN_BELOW := 0.7
## Seconds to get it off a dead man, how loud that is, and how often it is heard.
const UNDRESSES := 14.0
const UNDRESSES_LOUD := 0.35
const PIECES := 4
## How much of it is left to eat, from 1 to 0. See Hunger.
var left := 1.0
## From this node down to the line that it lies on.
const LOW := 13.0
## The picture of somebody who died while the game runs. See Carrion.
var shown: Sprite2D
var _next := 0
var _was_met := false
## How far from the middle the hands reach the pockets: from the head to the feet, wherever one stands beside it.
const ALONG := 62.0
## What does not fit in the pockets lies this far from the middle, past the feet or the head, where it hides no body.
const BESIDE := 86.0
const KEEPS_OFF := 20.0


func _init() -> void:
	super()
	what = "the pockets"
	reach = ALONG
	grab = Vector2(64, 16)


## Whoever lies on the floor is no part of its shine: nothing mirrors through the body.
func _ready() -> void:
	super()
	reach = maxf(reach, ALONG) # maps have their own
	visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
	var body := picture()
	if body:
		body.visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
	lie_down(body)
	set_process(changes)


func _process(delta: float) -> void:
	_to_twitch -= delta
	var body := picture()
	if body == null:
		return
	if _to_twitch <= 0.0:
		_to_twitch = randf_range(TWITCHES.x, TWITCHES.y)
		body.offset = Vector2([-1.0, 1.0].pick_random(), -1.0)
	elif body.offset != Vector2.ZERO and _to_twitch < TWITCHES.x - TWITCH:
		body.offset = Vector2.ZERO


## The picture that belongs to it, or null: called the same, or whichever body is drawn there.
func picture() -> Sprite2D:
	if is_instance_valid(shown):
		return shown
	var body := get_parent().get_node_or_null(str(name).replace("Corpse", "Body")) as Sprite2D
	if body or get_parent().get("feet_y") == null:
		return body
	for node in get_parent().get_children():
		var other := node as Sprite2D
		if other and other.texture and Hauling.picture_of(other).get_slice("_", 0) in ["corpse", "dead"] and Hauling.picture_of(other) != "dead_plant":
			if (other.get_transform() * other.get_rect()).grow(4.0).has_point(position):
				return other
	return null


## How the floor is tilted there, for whoever lies on it.
static func slope_at(level: Level, x: float) -> float:
	return atan2(level.height_at(x - 20.0) - level.height_at(x + 20.0), 40.0)


## Puts it and its picture on the line where bodies lie, in front of everybody who walks. In ducts there is no room for that.
func lie_down(body: Sprite2D) -> void:
	var level := get_parent() as Level
	if level == null or level.low:
		return
	var tall := (body.get_transform() * body.get_rect()).size.y if body else 0.0
	var low := minf(level.feet_y + clampf(tall - COVERS, NEARER.x, NEARER.y), level.floor_bottom - 3.0) - level.height_at(position.x)
	if raised > 0.0:
		low = level.feet_y - raised
	if body and level.is_on_stairs(position.x): # along the steps, and not in the air above them
		var half := Vector2.ZERO if body.centered else body.texture.get_size() / 2.0
		var middle := body.position.x + half.x
		body.rotation = slope_at(level, position.x)
		body.position = Vector2(middle, low - body.texture.get_height() / 2.0 * cos(body.rotation)) - half.rotated(body.rotation)
		body.z_index = 1
	elif body:
		body.position.y += low - (body.get_transform() * body.get_rect()).end.y
		body.z_index = 1
	position.y = low - 14.0
	z_index = 1 # the sheet over it


func prompt() -> String:
	if bagged:
		return "Drag it along"
	if _searches_first():
		return SEARCHES if not _is_puddle else "Reach into the puddle"
	if _is_puddle:
		return "Look at the puddle"
	return "Make sure it stays down" if changes else ("Look at the sheet" if covered else LOOKS)


## The main use of a body is what it carries. Looking comes first only once nothing is in there, or with a sheet over it.
func _searches_first() -> bool:
	return not changes and not covered and not is_emptied()


# --- in a bag ---------------------------------------------------------------------------------------------------------------

## Bones give off nothing, and what is about to get up has to be stopped first.
func can_be_bagged() -> bool:
	return bagged == "" and not changes and left > 0.0 and not _is_puddle


## A part of the work, from anybody. True once it is shut.
func wrap(part: float, kind: String) -> bool:
	if bagged:
		return true
	if wrapped == 0.0 or wraps_in == "":
		wraps_in = kind
	torn = ""
	wrapped = minf(1.0, wrapped + part)
	if wrapped >= 1.0:
		bagged = wraps_in
		wraps_in = ""
		wrapped = 0.0
		covered = false # the sheet goes in with them
	show_bag()
	return bagged != ""


## Claws go through that in a moment. What is left of the body lies open again.
func tear() -> void:
	if bagged == "" and wrapped == 0.0:
		return
	torn = bagged if bagged else wraps_in
	bagged = ""
	wraps_in = ""
	wrapped = 0.0
	show_bag()


func show_bag() -> void:
	var body := picture()
	if body:
		body.visible = bagged == ""
	queue_redraw()


## What they had on them. Whatever is too much for the pockets lies beside them.
func carry(ids: Array) -> void:
	items.fill(null)
	_filled = true
	for i in ids.size():
		if i < items.size():
			items[i] = Item.new(ids[i])
		else:
			lay_beside(Item.new(ids[i]))
	changed()


## On the floor next to them, on the side where there is room before the wall or a closed door.
func lay_beside(item: Item) -> void:
	var level := get_parent() as Level
	var space := level.space_around(position.x) if level.is_inside_tree() else Vector2(level.walk_from, level.walk_to)
	var side := 1.0 if position.x + BESIDE < minf(space.y, level.walk_to) - KEEPS_OFF else -1.0
	Stash.drop(level, item, clampf(position.x + side * BESIDE, level.walk_from + KEEPS_OFF, level.walk_to - KEEPS_OFF))


## The one that lay in the hall when the game began. Others are strangers.
func is_neighbour() -> bool:
	return not has_meta("stranger")


## Nothing left to eat, to cover or to wear.
func become_puddle() -> void:
	_is_puddle = true
	melts = 1.0
	left = 0.0
	covered = false
	if outfit:
		outfit = null
	tear() # it leaks out of any bag
	changed()
	queue_redraw()


func is_puddle() -> bool:
	return _is_puddle


func seen_as() -> String:
	if bagged:
		return "Somebody, in %s" % BodyBag.KINDS[bagged].name
	if _is_puddle:
		return "A black puddle. It still twitches"
	if melts > 0.12:
		return "It is melting" if melts > 0.25 else "It sinks into itself"
	if changes:
		return "Dead. But something in it moves"
	if killed_so and left > 0.4:
		return KILLED[killed_so]
	if left <= 0.0:
		return "Bones and cloth, nothing else"
	if was_convert:
		return "It looked like one of us" if left > 0.4 else "What is left of it"
	if stripped and left > TORN_BELOW:
		return "A soldier in his underwear" if who != "pilot" else "The pilot in her underwear"
	if has_outfit():
		return "A dead soldier, in full uniform" if who != "pilot" else "The pilot, still in uniform"
	return ("My neighbour, in a pool of blood" if fresh and is_neighbour() else "Nothing has touched them yet") if left > 0.95 else ("Gnawed on, not only once" if left > 0.4 else "More bone than anything else")


func use(game: Game) -> void:
	if bagged:
		game.undertaking.take_hold(self)
	elif changes:
		await _end_it(game)
	elif _searches_first():
		_search(game)
	else:
		_look(game)


## The first time it hurts to see, whatever one does there.
func _meet(game: Game) -> void:
	if not _was_met:
		_was_met = true
		game.needs.take({"sanity": -HORROR})


func _search(game: Game) -> void:
	_meet(game)
	BagScreen.search(game, self)


func _look(game: Game) -> void:
	if covered:
		game.say("Whoever you were. Sleep.")
		return
	_meet(game)
	_next += 1
	if _is_puddle:
		game.say(PUDDLE_LINES[(_next - 1) % PUDDLE_LINES.size()])
	elif killed_so and left > 0.4:
		game.say(KILLED_LINES[killed_so][(_next - 1) % 2])
	elif was_convert and left > 0.0:
		game.say(CONVERT_LINES[(_next - 1) % CONVERT_LINES.size()])
	elif fresh and left > 0.7:
		var lines := FRESH_LINES if is_neighbour() else FRESH_LINES.slice(1)
		game.say(lines[(_next - 1) % lines.size()])
	elif left <= 0.0:
		game.say("There is nothing left of them. It will be looking for the next.")
	elif left < 0.4 and _next % 2 == 1:
		game.say("Not much left. One more meal, then it will be hungry.")

	else:
		game.say(LINES[(_next - 1) % LINES.size()])


## Down on the knees, and through the neck. Whoever is disturbed begins again.
func _end_it(game: Game) -> void:
	if not game.survivor.is_free():
		return
	var sharp := Civilian.BLADES.any(func(id: String) -> bool: return game.inventory.has(id))
	var takes := (ENDS_IT.x if sharp else ENDS_IT.y) * game.needs.slowness()
	for i in 2:
		game.sounds.play("squelch_%d" % i, game, global_position.x, 0.7)
		game.be_heard(game.survivor.position, ENDS_IT_LOUD)
		await game.kneel_beside(global_position.x, KNEELS_FROM, takes / 2.0)
		if not is_instance_valid(self) or not is_inside_tree() or game.is_seized() or not changes:
			return
	for one in game.carrion.all():
		if one.body == self:
			game.converts.turning.stop(one.id)
	game.needs.take({"sanity": -HORROR * 0.5})
	game.say("It was about to get up. Now it won't.")


func is_done() -> bool:
	return not bagged and not changes and not _searches_first() and (_next > 0 or is_emptied())


func has_outfit() -> bool:
	return outfit != null and not covered and bagged == "" and left > TORN_BELOW


## Vest, boots, trousers, helmet: one after the other. Whoever is disturbed begins again.
func undress(game: Game) -> void:
	if not has_outfit() or not game.survivor.is_free():
		return
	if game.inventory.hands_full or not null in game.inventory.hands:
		game.say("I need a free hand to carry that.")
		return
	for i in PIECES:
		game.sounds.play("soft", game, global_position.x, 0.6)
		game.be_heard(game.survivor.position, UNDRESSES_LOUD)
		await game.stand_facing(global_position.x, UNDRESSES / PIECES * game.needs.slowness())
		if not is_instance_valid(self) or not is_inside_tree() or game.is_seized() or not has_outfit():
			return
	var one := [take_outfit(game)]
	if not game.inventory.take(one, 0):
		Stash.drop(game.level, one[0], game.survivor.world_x)
	game.needs.take({"sanity": -HORROR * 0.5})
	game.say("Sorry. You don't need it any more.")


## Off the body, for whoever takes it. The picture changes with it.
func take_outfit(game: Game) -> Item:
	var one := outfit
	one.whole *= clampf(left, 0.0, 1.0)
	outfit = null
	stripped = true
	Fallen.show_stripped(game, self)
	return one


func to_save() -> Dictionary:
	return super().merged({bagged = bagged, wrapped = wrapped, wraps_in = wraps_in, torn = torn, outfit = SaveGame.items_of([outfit]), stripped = stripped})


func from_save(kept: Dictionary) -> void:
	super(kept)
	stripped = kept.get("stripped", false)
	bagged = kept.get("bagged", "")
	wrapped = kept.get("wrapped", 0.0)
	wraps_in = kept.get("wraps_in", "")
	torn = kept.get("torn", "")
	show_bag()
	outfit = SaveGame.items_from(kept.get("outfit", []), 1)[0]


func is_second_done() -> bool:
	return _next > 0 if _searches_first() and not bagged else is_emptied()


func second_prompt() -> String:
	if bagged:
		return "Open the bag"
	return LOOKS if _searches_first() else SEARCHES


func second_use(game: Game) -> void:
	if bagged:
		await game.undertaking.open(self)
	elif _searches_first():
		_look(game)
	else:
		_search(game)


## The sheet follows the body below it. Its middle is this node.
func _draw() -> void:
	var level := get_parent() as Level
	if level and (bagged or wrapped > 0.0 or torn):
		var slope := slope_at(level, position.x) if level.is_on_stairs(position.x) else 0.0
		var body := picture()
		if bagged or wrapped > 0.0:
			BodyBag.lay(self, bagged if bagged else wraps_in, Vector2(0, LOW), slope, 1.0 if bagged else wrapped, left, body != null and body.flip_h)
		else:
			BodyBag.scraps(self, torn, Vector2(0, LOW), slope)
	if not covered or bagged:
		return
	const TOPS := [6, 11, 14, 12, 15, 18, 19, 18, 15, 13, 12, 11, 10, 10, 9, 9, 10, 9, 7]
	for i in TOPS.size():
		var tall: int = TOPS[i]
		var x := -68.0 + i * 7.0
		draw_rect(Rect2(x, 13 - tall - 4, 7, tall + 4), Color("b9bcb8"))
		draw_rect(Rect2(x, 13 - tall - 4, 7, 1), Color("d2d4cf"))
		if i % 3 == 1:
			draw_rect(Rect2(x + 3, 13 - tall, 1, tall - 2), Color("9b9f9c"))
	draw_rect(Rect2(-24, -4, 9, 6), Color("6b2a28"))
