class_name Litter
extends Interactable
## One piece of rubbish on the floor. Picking it up clears it away for good, there is nothing to gain from it. What is
## hollow clatters when somebody walks into it, and those pieces catch a little light when the survivor comes near.
## A step or two flattens it. Then it is silent, and shows that somebody came through until it is cleared away: others
## read that from the mark it leaves in Traces. Everybody else steps on it as well, see Trash, which also keeps what they drop.

## What each piece is called, by its picture art/litter_<id>.png, how loud it is underfoot, what is left of it
## (litter_<id>_flat.png), and how many steps that takes. After the first of two it is litter_<id>_dent.png.
const CLATTERS := ["can", "bottle"]
const KINDS := {
	"cup": ["paper cup", 0.12, "flattened cup", 1], "box": ["empty box", 0.1, "crushed box", 2],
	"can": ["empty can", 0.45, "flattened can", 2], "paper": ["ball of paper", 0.06, "trodden paper", 1],
	"bottle": ["plastic bottle", 0.3, "flattened bottle", 2], "peel": ["banana peel", 0.0, "squashed peel", 1],
	"news": ["old newspaper", 0.05, "torn newspaper", 1], "takeout": ["takeaway box", 0.08, "crushed takeaway box", 1],
	"bag": ["plastic bag", 0.14, "trodden bag", 1], "rag": ["dirty rag", 0.0, "trodden rag", 1],
	"sock": ["single sock", 0.0, "trodden sock", 1], "wood": ["bit of wood", 0.25, "splintered wood", 2],
}
const CALMS := 0.012
## Louder than this has a glint, from this close on.
const GLINTS_FROM := 0.12
const GLINTS_AT := 190.0
## How far a foot is from it when it is touched.
const UNDERFOOT := 9.0
const ROLLS := 12.0
## The foot has to be this far away again before the next step counts, further than it rolls.
const STEPS_OFF := 26.0
## A foot at a sprint comes down as hard as this many.
const SPRINTS := 2

@export var kind := "paper"

## How often somebody stepped on it.
var steps := 0
## The mark in Traces that tells others about it, by its number, and what it says: when, and which way they went.
var mark := 0
var trodden_at := 0.0
var trodden_side := 0.0
## What Trash keeps of it, for a piece that somebody dropped. Empty for one that lay there from the start.
var row := {}
var _touched := false
var _picture: Texture2D
var _glint: GlowDots


func _init() -> void:
	reach = 46.0
	label_at = Vector2(0, -26)


func _ready() -> void:
	_show()


## Its picture for as flat as it is now.
func _show() -> void:
	_picture = load("res://art/litter_%s%s.png" % [kind, "_flat" if is_flat() else ("_dent" if steps > 0 else "")])
	grab = _picture.get_size() / 2.0 + Vector2(4, 5)
	grab_at = Vector2(0, -_picture.get_height() / 2.0)
	if _glint:
		_glint.queue_free()
		_glint = null
	if KINDS[kind][1] > GLINTS_FROM and not is_flat():
		_glint = GlowDots.new()
		var wide := _picture.get_width()
		_glint.put([[Rect2(-floorf(wide / 2.0) + 1.0, -_picture.get_height() + (1.0 if kind == "wood" else 0.0), wide - 7.0, 1), Color("9fb0b6")]])
		_glint.modulate.a = 0.0
		add_child(_glint)
	queue_redraw()


func is_flat() -> bool:
	return steps >= KINDS[kind][3]


func called() -> String:
	return KINDS[kind][2 if is_flat() else 0]


func prompt() -> String:
	return ("Look at the " if is_flat() else "Pick up the ") + called()


func second_prompt() -> String:
	return "Clear away the " + called() if is_flat() else ""


func second_use(game: Game) -> void:
	_clear(game)


## Flattened, it tells the same as a footprint does.
func seen_as() -> String:
	var name_of := called().left(1).to_upper() + called().substr(1)
	var game := get_tree().get_first_node_in_group("game") as Game
	return name_of + ". Stepped on, " + game.wiping.tells(trodden_at, position.x, trodden_side) if is_flat() and game else name_of


## Doors and furniture come first.
func distance_from(x: float) -> float:
	return super(x) + 7.0


## What is flat is evidence: E only looks at it, and R clears it away.
func use(game: Game) -> void:
	if is_flat():
		game.say(seen_as() + ".")
	else:
		_clear(game)


## Clearing up calms the mind a little.
func _clear(game: Game) -> void:
	game.needs.take({"sanity": CALMS})
	game.sounds.play("soft", game, global_position.x, 0.2)
	game.be_heard(game.survivor.position, 0.05)
	vanish(game, game.level.scene_file_path)


## It is simply gone, whoever took it, and there is one thing less to walk into, or to find.
func vanish(game: Game, place: String) -> void:
	if mark > 0:
		game.traces.forget(place, mark)
	game.trash.lets_go(place, row)
	remove_from_group("interactables")
	if get_parent(): # at once, so that nobody else bends down for it
		get_parent().remove_child(self)
	queue_free()


## Sneaking feet feel their way around it, and nobody kicks away what they are about to pick up.
func _process(_delta: float) -> void:
	var game := get_tree().get_first_node_in_group("game") as Game
	if game == null or is_flat():
		return
	var survivor := game.survivor
	var gap := absf(survivor.world_x - global_position.x)
	var close := gap < UNDERFOOT and not survivor.is_acting()
	if _glint:
		_glint.modulate.a = 0.5 * clampf((GLINTS_AT - gap) / 90.0, 0.0, 1.0)
	var hits := close and not _touched and not game.wants(self) and not survivor.crouching and absf(survivor.velocity) > 6.0
	_touched = close or _touched and gap < STEPS_OFF
	var loud: float = KINDS[kind][1] * (1.4 if survivor.sprinting else 1.0)
	if not hits:
		return
	step_on(game, game.level.scene_file_path, signf(survivor.velocity) * survivor.facing, SPRINTS if survivor.sprinting else 1)
	if loud > 0.0:
		game.sounds.play("cans" if kind in CLATTERS else "soft", game, global_position.x, loud)
		game.be_heard(survivor.position, loud)
		if loud > 0.2:
			game.show_sound(global_position, loud)
			if not is_flat():
				rolls(survivor.facing)


## A foot comes down on it, as hard as so many. `who` as in Traces, "" for somebody whose steps nobody can follow.
func step_on(game: Game, place: String, side: float, hard := 1, who := "player") -> void:
	steps += hard
	if is_flat():
		trodden_at = game.traces.now()
		trodden_side = side
		if who and game.building.knows(place):
			game.traces.add(place, position.x, "litter", 1.0, trodden_side, who)
			mark = game.traces.count
		if kind in CLATTERS or kind == "wood":
			game.sounds.play_from(place, "crunch", game, position.x, 0.3)
	_show()
	row.merge(to_save(), true)


## Kicked a bit further that way.
func rolls(side: float) -> void:
	position.x += side * ROLLS
	row.merge(to_save(), true)


func to_save() -> Dictionary:
	return {at = position.x, steps = steps, mark = mark, trodden_at = trodden_at, trodden_side = trodden_side}


func from_save(kept: Dictionary) -> void:
	position.x = kept.get("at", position.x)
	steps = kept.get("steps", 0)
	mark = kept.get("mark", 0)
	trodden_at = kept.get("trodden_at", 0.0)
	trodden_side = kept.get("trodden_side", 0.0)


func _draw() -> void:
	var wide := float(_picture.get_width())
	draw_rect(Rect2(-floorf(wide / 2.0) - 1.0, -1, wide + 2.0, 2), Color(0, 0, 0, 0.4))
	draw_texture(_picture, Vector2(-floorf(_picture.get_width() / 2.0), -_picture.get_height()))
