class_name DangerousGround
extends Interactable
## A stretch of floor that hurts whoever steps on it: the survivor, people, converts, the Mimic. Extend it for each kind
## and say when it is dangerous and what it does. Who gets hurt, who knows of it and what they do about it is up to
## Dangers. It also works in places that nobody is looking at, so never ask the tree in here.

## Half its width.
@export var half := 58.0

## What it takes from the health of a person, how many bullets it is worth to the Mimic, and how loud it is. To a convert it
## is worth one bullet.
var bites := 0.2
var bullets := 2
var loud := 0.7
var sound := "plug_out"
## Whether it can be stopped by taking the power from this part of the building.
var needs_power := false
## A wooden plank lies across it: whoever walks over that is safe. The Mimic is too heavy, and then only splinters are left.
var planked := false
var splintered := false


## Whether it hurts right now. Never where a plank lies.
func is_dangerous(_game: Game) -> bool:
	return false


## Nothing is left of it that could ever hurt anybody again.
func is_gone() -> bool:
	return false


## Whether there is still something to stay out of.
func is_open() -> bool:
	return not planked and not is_gone()


func cover() -> void:
	planked = true
	splintered = false
	queue_redraw()


func break_plank() -> void:
	planked = false
	splintered = true
	queue_redraw()


func is_on_it(x: float) -> bool:
	return absf(x - position.x) < half


## Whether somebody who walks from one spot to another comes across it.
func is_between(from: float, to: float) -> bool:
	return minf(from, to) < position.x + half and maxf(from, to) > position.x - half


## By this name it is remembered.
func key() -> String:
	return "%s:%s" % [(get_parent() as Level).scene_file_path, name]
