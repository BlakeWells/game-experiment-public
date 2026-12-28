class_name VentPryWork
extends PryWork
## The bars that were welded over a grille: they come off like straps, one by one and loudly. See Vent.


func _begin() -> void:
	hint = "Hook a bar, pull down"


func _let_go(delta: float) -> void:
	super(delta)
	hint = "Hook a bar, pull down" if _next() >= 0 else ""


## The grille on the left, and the wall that the bars are welded to.
func _paint_behind() -> void:
	block(Rect2(6, 6, EDGE_X - 2, 90), Color("0b0d11"))
	for y in range(8, 96, 8):
		block(Rect2(6, y, EDGE_X - 4, 4), Color("59626b"))
		block(Rect2(6, y, EDGE_X - 4, 1), Color("7b848b"))
	block(Rect2(EDGE_X, 6, 6, 90), Color("6b737b")) # its frame
	block(Rect2(EDGE_X, 6, 1, 90), Color("8d979f"))
	block(Rect2(EDGE_X + 6, 6, 54, 90), Color("6f7476"))
