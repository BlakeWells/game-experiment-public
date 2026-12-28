extends Node
## Development only: whether a grille of the ventilation overlaps a door, or something else that hangs on or stands before the
## wall, in any place of the building, as the game makes it. Run it with --headless after any change to a door or to
## Building.VENTS.

## Half a door with its frame.
const DOOR := 38.0


func _ready() -> void:
	var bad := 0
	var seen := 0
	for file in DirAccess.get_files_at("res://scenes"):
		if not file.ends_with(".tscn") or file == "main.tscn":
			continue
		var packed: PackedScene = load("res://scenes/" + file)
		if packed == null or packed.get_state().get_node_count() == 0:
			continue
		var bare := packed.instantiate()
		var is_level := bare is Level
		bare.free()
		if not is_level:
			continue
		var place := Flats.make("res://scenes/" + file) # with the grilles that are not in the scene, such as those low in the halls
		for vent: Node in place.get_children():
			if not vent is Vent:
				continue
			var grille := vent.get_node_or_null(vent.grille) as Node2D
			seen += 1
			var at := _rect(grille) if grille else Rect2(vent.position - Vector2(30, 20), Vector2(60, 40))
			for other: Node in place.get_children():
				if other == vent or other == grille or not other is Node2D:
					continue
				var its := Rect2()
				if other is Vent:
					var second := other.get_node_or_null(other.grille) as Node2D
					its = _rect(second) if second else Rect2()
				elif other is RoomDoor:
					its = Rect2(other.position.x - DOOR, 90.0, DOOR * 2.0, 190.0)
				elif other is SideDoor:
					its = Rect2(other.position.x - 4.0, 90.0, 20.0, 190.0)
				elif other is Lift or other is Closet or other is LockedDoor:
					its = Rect2(other.position.x - DOOR, 90.0, DOOR * 2.0, 200.0)
				elif other is JunctionBox:
					its = Rect2(other.position - Vector2(24, 30), Vector2(48, 60))
				if its.has_area() and at.grow(-1.0).intersects(its):
					bad += 1
					print("WRONG %s: %s (%s) overlaps %s (%s)" % [file, vent.name, at, other.name, its])
		place.free()
	print("      %d grilles looked at" % seen)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _rect(node: Node2D) -> Rect2:
	if node is Sprite2D and node.texture:
		var rect: Rect2 = node.get_rect()
		return Rect2(node.position + rect.position * node.scale, rect.size * node.scale)
	return Rect2(node.position - Vector2(30, 20), Vector2(60, 40))
