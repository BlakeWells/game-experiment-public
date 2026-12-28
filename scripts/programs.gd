class_name Programs
extends RefCounted
## Programs that only some computers have, and that a USB stick carries from one to another (see DeskDrive). Mail, News and the
## others are on every computer and are not in here. A computer names its own by id in `installed`; `DesktopScreen.install`
## puts one more on it. For a new one: its lines in ALL, and what `make` returns. Those of the cameras come from Cctv.

const NETSCAN := "netscan"
const CAMERAS := "cctv_"
## Gigabytes on one stick. Two programs fit, the cameras of two networks do not.
const STICK := 8
## The icon is its place in art/desk_icons.png.
const ALL := {
	NETSCAN: {title = "NETSCAN", icon = 14, size = 3},
}
const OF_CAMERAS := {icon = 2, size = 5}


static func exists(id: String) -> bool:
	return ALL.has(id) or id.begins_with(CAMERAS)


static func title_of(id: String) -> String:
	return ALL[id].title if ALL.has(id) else Cctv.title_of(id)


static func icon_of(id: String) -> int:
	return ALL.get(id, OF_CAMERAS).icon


static func size_of(id: String) -> int:
	return ALL.get(id, OF_CAMERAS).size


## What is taken on a stick with these on it.
static func filled(ids: Array) -> int:
	return ids.reduce(func(all: int, id: String) -> int: return all + size_of(id), 0)


static func make(id: String, game: Game) -> DeskApp:
	var app: DeskApp = DeskScan.new() if id == NETSCAN else DeskCameras.of_net(id, game)
	app.program = id
	return app
