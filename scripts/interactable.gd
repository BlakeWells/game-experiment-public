class_name Interactable
extends Node2D
## Something the player can use with E. Extend this and override `prompt` and `use`.

## How close the survivor has to stand.
@export var reach := 34.0
## Where the text may appear at the lowest, measured from this node.
@export var label_at := Vector2(0, -20)
## The spot that the line from the label points at, measured from this node.
@export var mark_at := Vector2.ZERO
## Half the size of the area that the mouse finds it in. Its middle is `grab_at` away from that spot.
@export var grab := Vector2(24, 26)
@export var grab_at := Vector2.ZERO
## The keys reach it through something else that stands there; only the mouse can point at it directly.
@export var by_mouse_only := false
## Something to search here with R.
@export var stash: NodePath


func _enter_tree() -> void:
	add_to_group("interactables")


func prompt() -> String:
	return "Look"


## Whether the survivor can use it: they have to know about it first.
func is_known() -> bool:
	return true


## The note it gets when somebody looks closely, or "" for none.
func seen_as() -> String:
	return prompt()


func on_noticed() -> void:
	pass


## `game` is the main scene, for changing place or saying something.
func use(_game: Game) -> void:
	pass


## How far away this counts as, for choosing between things close together.
func distance_from(x: float) -> float:
	return absf(global_position.x - x)


## What R does here, or "" for nothing.
func second_prompt() -> String:
	return "Search " + searchable().what if searchable() else ""


func second_use(game: Game) -> void:
	BagScreen.search(game, searchable())


## Something to get through right now, above all a door. Next to it E is for this and not for talking, see Game.comes_first.
func is_way_through() -> bool:
	return false


## Whether E has nothing new to say or give any more. What can be switched, repeated or talked to never has.
func is_done() -> bool:
	return false


func is_second_done() -> bool:
	return searchable() != null and searchable().is_emptied()


## E has done its part, and what R does moves up to it.
func leads_with_second() -> bool:
	return is_done() and second_prompt() != "" and not is_second_done()


## Nothing is left to do here: E goes on to whatever else is near.
func is_exhausted() -> bool:
	return is_done() and (second_prompt() == "" or is_second_done())


## The stash that can be searched right now, or null.
func searchable() -> Stash:
	return get_node(stash) as Stash if stash else null
