class_name DeskApp
extends RefCounted
## One program of a computer, in a window of its own. The Desktop owns it, the DesktopScreen does the drawing.

const TITLE := 15.0

var title := ""
## Its id in Programs, or "" for what every computer has.
var program := ""
## Which one in art/desk_icons.png.
var icon := 0
## The window without its title bar.
var extent := Vector2(312, 186)
var at := Vector2(100, 18)
var is_small := false
var desktop: Desktop
var screen: DesktopScreen


func setup(for_desktop: Desktop) -> DeskApp:
	desktop = for_desktop
	screen = desktop.screen
	return self


func window() -> Rect2:
	return Rect2(at, extent + Vector2(0, TITLE))


## Everything below the title bar.
func area() -> Rect2:
	return Rect2(at + Vector2(0, TITLE), extent)


## How many new things wait in it, for a number on its icon.
func badge() -> int:
	return 0


func opened() -> void:
	pass


func closed() -> void:
	pass


## What can be clicked in it, and where.
func buttons() -> Dictionary:
	return {}


func press(_id: Variant) -> void:
	pass


## True when it did something with the key.
func key(_event: InputEventKey) -> bool:
	return false


func wheel(_step: int) -> void:
	pass


## `in_front` is only true while somebody looks at it.
func process(_delta: float, _in_front: bool) -> void:
	pass


func draw() -> void:
	pass


func to_save() -> Variant:
	return null


func from_save(_kept: Variant) -> void:
	pass
