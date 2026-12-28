extends "res://dev/residents_saved.gd"
## Development only: residents at rest in a real room, see Seats. Without anything it checks where they sit and how they
## get up. Pictures frame by frame need a window and --fixed-fps 30. After `--`: the folder, the room, how many people, how many
## frames, every how many of them is kept, "leaves" if they walk off half way, and film.

const LOOKS := [{career = "maintenance"}, {career = "nurse", woman = true}, {career = "office"}, {career = "office", body = "old"}, {career = "courier"}]


func _parts() -> Array:
	return ["film"] if "film" in OS.get_cmdline_user_args() else ["places", "lives"]


func _people(room: String, many: int) -> Array[Civilian]:
	var place := Building.place(room)
	for other: Folk in game.alife.people.duplicate():
		if other.place == place:
			other.leave()
	var all: Array[Civilian] = []
	for i in many:
		var who := put("film_%d" % i, "survivors", room, 120.0 + 90.0 * i, {name = "Nr %d" % i, room = "2404", does = "settles", home = room, sleeps = [23.0, 5.0], loud = 0.0, careful = 0.2, temper = 0.3, papers = true}.merged(LOOKS[i % LOOKS.size()])) as Civilian
		all.append(who)
		game.alife.band_of(who).home = room
		game.alife.band_of(who).want(Band.Wants.REST)
	game.clock.hour = 14.0
	return all


func _places() -> void:
	_set_up()
	var people := _people("apt_2404", 5)
	var hows := {}
	var close := []
	var far := []
	for room: String in Building.ROOMS:
		if not Building.is_apartment(room):
			continue
		var place := Building.place(room)
		var level := game.place_called(place)
		var xs := []
		for i in people.size():
			var near := clampf(game.building.width(place) * 0.42 + i * 60.0, 60.0, game.building.width(place) - 60.0)
			var spot := game.alife.seats.of(people[i].id_of(), place, near)
			if i < 2: # hardly anywhere live more
				hows[spot.how] = hows.get(spot.how, 0) + 1
			if spot != game.alife.seats.of(people[i].id_of(), place, near + 90.0):
				far.append("%s: moves on" % room)
			if spot.x < level.walk_from or spot.x > level.walk_to or Walking.shut_between(game, place, near, spot.x):
				far.append("%s: %s at %d" % [room, spot.how, spot.x])
			if spot.how != "floor" and xs.any(func(x: float) -> bool: return absf(x - spot.x) < Seats.BESIDE):
				close.append("%s: %s at %d of %s" % [room, spot.how, spot.x, xs])
			xs.append(spot.x)
	check("everybody can get to their seat and keeps it %s" % [far], far.is_empty())
	check("nobody sits on anybody %s" % [close], close.is_empty())
	check("of two in each flat most have something below them or behind them: %s" % [hows], hows.get("floor", 0) < 0.6 * (hows.get("seat", 0) + hows.get("leans", 0)))


## Down, up again before the first step, and at once when they have to run.
func _lives() -> void:
	_set_up()
	var who := _people("apt_2404", 1)[0]
	var band := game.alife.band_of(who)
	game.resume(who.place, 600.0)
	var spot := game.alife.seats.of(who.id_of(), who.place, band.spot_at_home(who))
	for i in 1500:
		_step(who, band)
	check("they walk to a %s and sit on it" % spot.how, absf(who.x - spot.x) < 4.0 and who._wait_look != null and who._wait_look.is_down() and who._wait_look.visible)
	who.mind.senses.notice("player", who.place, who.x + 60.0)
	var from := who.x
	var slid := false
	for i in 20:
		who.go(from + 200.0, Person.WALKS, 1.0 / 30.0)
		who.live(1.0 / 30.0)
		who.show_himself(1.0 / 30.0)
		slid = slid or who.x != from and who._wait_look.is_down()
	for i in 20:
		who.go(from + 200.0, Person.WALKS, 1.0 / 30.0)
		who.live(1.0 / 30.0)
		who.show_himself(1.0 / 30.0)
	check("they get up before they walk", not slid and who.x > from + 5.0 and not who._wait_look.is_on())
	who.start(Soldier.Does.STANDS)
	for i in 1500:
		_step(who, band)
	from = who.x
	who.go(from + 200.0, Person.RUNS, 1.0 / 30.0)
	check("running does not wait for that", who.x > from)
	who.start(Soldier.Does.STANDS)
	for i in 1500:
		_step(who, band)
	who.needs.levels.food = 0.05
	who.kit.rations = 0
	for i in 60:
		_step(who, band)
	check("starving they let the head hang", who._wait_look.is_down() and who._wait_look._kind.begins_with("sad_"))
	(game.alife.seats.of(who.id_of(), who.place, 0.0).node as Sprite2D).visible = false
	var other := game.alife.seats.of(who.id_of(), who.place, band.spot_at_home(who))
	check("without that furniture they look for another spot", other.x != spot.x)


func _step(who: Civilian, band: Band) -> void:
	band._think = 9.0
	band.wants = Band.Wants.REST
	band._rest(who, 1.0 / 30.0)
	who.live(1.0 / 30.0)
	who.show_himself(1.0 / 30.0)


func _film() -> void:
	var args := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false # needs --fixed-fps, and goes once there are GPU particles
	var room := args[1]
	var place := Building.place(room)
	_set_up()
	var all := _people(room, int(args[2]))
	var middle: float = game.alife.seats.of(all[0].id_of(), place, game.alife.band_of(all[0]).spot_at_home(all[0])).x
	game.resume(place, middle)
	game.level.set_power(true)
	game.survivor.modulate.a = 0.0
	var frames := int(args[3])
	for i in frames:
		RenderingServer.render_loop_enabled = i % int(args[4]) == 0
		for who in all:
			var band := game.alife.band_of(who)
			band._think = 9.0
			band._for = 0.0
			band.wants = Band.Wants.REST
			if "leaves" in args and i > frames / 2:
				who.go(who.x + 300.0 * who.facing, Person.WALKS, 1.0 / 30.0)
			else:
				band._rest(who, 1.0 / 30.0)
			who.live(1.0 / 30.0)
			who.show_himself(1.0 / 30.0)
		await get_tree().process_frame
		if i % int(args[4]) == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/film_%04d.png" % [args[0], i])
	print("      ", all.map(func(who: Civilian) -> String: return "%d %s %s" % [who.x, who._seat.get("how", ""), Soldier.Does.keys()[who.does]]))
