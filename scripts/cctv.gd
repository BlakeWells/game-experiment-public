class_name Cctv
extends RefCounted
## The cameras of the building, by floor. A network is a few floors whose cameras one program shows (DeskCameras.of_net), and the
## program is on the computers of the rooms from which these floors are guarded: security_26 for 26 and 25, cctv_20 for the
## police. A camera only sends something while the place where it hangs has power and nothing tore it down.

## Which floors each one shows, the uppermost first. "cctv_" and any other floor is a network of that floor alone, for maps
## that somebody made.
const NETS := {
	"cctv_26": {title = "Cams 25-26", floors = [26, 25]},
	"cctv_20": {title = "Cams 20", floors = [20]},
}
## Rooms with cameras of their own, besides the halls.
const ROOMS := {26: ["machine_26"], 20: ["checkpoint_20", "checkpoint_20_up", "cells_20", "stairs_20"]}


static func floors_of(id: String) -> Array:
	return NETS[id].floors if NETS.has(id) else [id.trim_prefix("cctv_").to_int()]


static func title_of(id: String) -> String:
	return NETS[id].title if NETS.has(id) else "Cams %d" % floors_of(id)[0]


## Every place that has cameras of this network.
static func places_of(id: String) -> Array:
	var all := []
	for number: int in floors_of(id):
		all.append_array(Building.HALLS.get(number, []) + ROOMS.get(number, []))
	return all.filter(func(name: String) -> bool: return Building.WIDTHS.has(name) and Flats.exists(Building.place(name))).map(Building.place)


## Tripods run on their own battery.
static func is_live(game: Game, camera: WallCamera) -> bool:
	return not camera.broken and (camera is TripodCamera or game.building.has_power(camera.level().scene_file_path))


# --- people who watch the screens --------------------------------------------------------------------------------------------

## So much of a hall is in one picture, to each side of the camera. See CameraPicture.
const TO_EACH_SIDE := CameraPicture.SIZE.x / CameraPicture.SMALLER / 2.0
## How light it has to be, from 0 to 1, for anybody to be more than a shadow.
const SHOWS_FROM := 0.25


## Every camera of a network whose place exists by now. It loads the others.
static func cameras_of(game: Game, id: String) -> Array:
	var all := []
	for place: String in places_of(id):
		all.append_array(game.place_called(place).get_children().filter(func(node: Node) -> bool: return node is WallCamera and not node is TripodCamera))
	return all


## What is in the picture of that camera from -> to.
static func reach_of(camera: WallCamera) -> Vector2:
	var level := camera.level()
	if camera is TripodCamera: # it looks to one side only
		var x := camera.place_in_level().x
		var side: float = camera.side()
		var to := x + side * minf(TO_EACH_SIDE * 2.0, absf(Gadgets.wall_from(level, x, side) - x))
		return Vector2(minf(x, to), maxf(x, to))
	var from := clampf(camera.place_in_level().x - TO_EACH_SIDE, 0.0, maxf(0.0, level.width - TO_EACH_SIDE * 2.0))
	return Vector2(from, from + TO_EACH_SIDE * 2.0)


static func shows(game: Game, camera: WallCamera, place: String, x: float) -> bool:
	var sees := reach_of(camera)
	return is_live(game, camera) and camera.level().scene_file_path == place and x > sees.x and x < sees.y and game.alife.light_at(place, x) >= SHOWS_FROM


## Everybody who can be made out in that picture now.
static func seen_by(game: Game, camera: WallCamera) -> Array:
	if not is_live(game, camera):
		return []
	var all: Array = game.alife.alive() + game.squad.everybody().filter(func(man: Soldier) -> bool: return man.is_out()) + game.converts.alive()
	if game.mimic.state != Mimic.State.AWAY:
		all.append(game.mimic)
	if not game.survivor.is_hidden() and not game.is_between_places():
		all.append(game.survivor)
	return all.filter(func(one: Object) -> bool: return shows(game, camera, game.alife.place_of(one), game.alife.x_of(one)))
