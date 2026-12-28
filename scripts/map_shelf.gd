class_name MapShelf
extends VBoxContainer
## All maps, and what one can do with a whole one.

var editor: MapEditor


func _init(whose: MapEditor) -> void:
	editor = whose
	add_theme_constant_override("separation", 5)


func fill() -> void:
	MapLook.empty(self)
	add_child(MapLook.flow([
		MapLook.button("Change the building of the game", editor.new_original, "All floors, halls and flats as they are, ready to be changed. The game itself stays as it is."),
		MapLook.button("New building", editor.ask_own, "Your own floors, halls and flats."),
		MapLook.button("Bring in a map", editor.bring_map, "A .map.json file. You can also drop it onto the window."),
		MapLook.button("Open the folder", editor.open_folder, "Where your maps are kept."),
	]))
	var used := GameMap.used_id()
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 5)
	rows.add_child(_row({id = "", name = "The usual building", base = "original", changed = 0.0, places = 0}, used))
	for one: Dictionary in GameMap.shelf():
		rows.add_child(_row(one, used))
	add_child(MapLook.scroll(rows))
	add_child(MapLook.label("Everything you change is saved at once. A game that is already played on a map goes on with the changes.", MapLook.DIM, true))


func _row(one: Dictionary, used: String) -> Control:
	var box := PanelContainer.new()
	var inside := VBoxContainer.new()
	box.add_child(inside)
	var is_used: bool = one.id == used
	inside.add_child(MapLook.row([MapLook.wide(MapLook.label(MapLook.plain(one.name), MapLook.INK)), MapLook.label("New games are played here" if is_used else "", MapLook.GOOD)]))
	if one.id == "":
		inside.add_child(MapLook.flow([MapLook.button("Use for new games", editor.use_map.bind(""))] if not is_used else [MapLook.label("As it comes with the game.", MapLook.DIM)]))
		return box
	var zone: int = Time.get_time_zone_from_system().bias * 60
	inside.add_child(MapLook.label("%s, %d %s, changed %s" % ["Building of the game" if one.base == "original" else "Own building", one.places, "place" if one.places == 1 else "places", Time.get_datetime_string_from_unix_time(int(one.changed) + zone, true).left(16)], MapLook.DIM))
	inside.add_child(MapLook.flow([
		MapLook.button("Change", editor.open_map.bind(one.id)),
		MapLook.button("Play", editor.play_map.bind(one.id), "A new game on this map. The game you play now stays under Load game."),
	] + ([] if is_used else [MapLook.button("Use for new games", editor.use_map.bind(one.id))]) + [
		MapLook.button("Copy", editor.copy_map.bind(one.id)),
		MapLook.button("Save as a file", editor.export_map.bind(one.id), "To keep it somewhere else or give it to somebody."),
		MapLook.button("Delete", func() -> void: editor.asks.confirm("Delete %s?" % MapLook.plain(one.name), "It cannot be undone. Games played on it keep their own copy.", "Delete it", editor.delete_map.bind(one.id))),
	]))
	return box
