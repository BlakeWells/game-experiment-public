class_name Neighbour
extends Person
## What there is to talk to in the mimic while it comes along as a neighbour: see Mimic.ruse. It is offered like with
## anybody else. It hears "Hey" as well, stands, turns, and says the sentence that it has. It has no other.

var _mimic: Mimic


func _init(mimic: Mimic) -> void:
	_mimic = mimic
	reach = REACH
	grab = Vector2(20, 62)
	grab_at = Vector2(0, 28)
	label_at = Vector2(0, -146)
	mark_at = Vector2(0, -92)


func setup(game: Game) -> void:
	_game = game


## It has no place of its own.
func follow() -> void:
	place = _mimic.place
	x = _mimic.x
	global_position = Vector2(x, _game.survivor.ground() + FEET)


func is_out() -> bool:
	return _mimic.looks_human() and _mimic.ruse == "stroll"


func is_shown() -> bool:
	return is_out() and _mimic.is_here() and super()


func seen_as() -> String:
	return description() if is_shown() else ""


## The same words as for anybody else in those clothes.
func description() -> String:
	return Names.describe(_mimic)


## Its ears are better than anybody's.
func hears_call(from: String, from_x: float, loud: float) -> bool:
	return _game.building.carry(from, from_x, loud, place, x, 2.0)[0] > 0.12


func reacts_alone() -> bool:
	_mimic.is_greeted()
	return true


func use(_with: Game) -> void:
	pass


func is_yelled_out() -> void:
	reacts_alone()


func can_be_threatened() -> bool:
	return prompt() == "Talk"
