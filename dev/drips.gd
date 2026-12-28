extends "res://dev/belongings.gd"
## Development only: blood that comes through the ceiling below a body. With a folder after `--` it takes pictures of 2503 while
## somebody lies dead in 2603, and with `film` after that it only plays, for --write-movie.

var seeping: Seeping
var scars: Scars


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.keys_work = false
	await wait(0.4)
	game.clock.running = false
	for one: Node in [game.squad, game.flight, game.factions, game.mimic, game.alife]:
		one.set_process(false)
	for floor_number: int in game.building.live:
		game.building.live[floor_number] = true
	for hall: String in game.building.plugs:
		game.building.plugs[hall] = true
	scars = game.bullets.scars
	seeping = scars.seeping
	var args := OS.get_cmdline_user_args()
	if "film" in args:
		await _film()
	elif args:
		await _pictures()
	else:
		_where()
		await _goes_on()
		await _day_old()
		await _no_blood()
		await _on_furniture()
		await _saved()
		await _cost()
		print("%d WRONG in total" % bad)
	get_tree().quit()


## Hours go by.
func later(hours: float) -> void:
	game.clock.hour += hours
	while game.clock.hour >= 24.0:
		game.clock.hour -= 24.0
		game.clock.day += 1
	await wait(0.1)


func dies(room: String, x: float, blood := true) -> Carrion.Remains:
	var body := game.carrion.leave(Building.place(room), x, "res://art/dead_james.png")
	if blood:
		scars.died(Building.place(room), x, 1.0)
	return body


func over() -> void:
	for one in game.carrion.all().duplicate():
		if one.made:
			for node: Node in [one.picture, one.body]:
				if node:
					node.get_parent().remove_child(node)
					node.queue_free()
	seeping.from_save([])


func _where() -> void:
	for one: Array in [["apt_2603", "office_apartment"], ["hall_26_north", "hallway"], ["hallway", "hall_24_north"], ["hall_24_west", "hall_23_west"], ["apt_2601_up", "apt_2601"], ["hall_20_north", ""], ["stairs_24", ""], ["roof", ""], ["apt_2603_closet", ""]]:
		var to := seeping.below(Building.place(one[0]), 500.0)
		check("below %s is %s" % [one[0], one[1] if one[1] else "nothing"], (Building.short(to[0]) if to else "") == one[1])
	var homes := 0
	for short: String in Building.ROOMS:
		if seeping.below(Building.place(short), 300.0):
			homes += 1
	print("      %d of %d rooms have one below" % [homes, Building.ROOMS.size()])


func _goes_on() -> void:
	var body := dies("apt_2603", 900.0)
	await wait(0.2)
	var here := Building.place("office_apartment")
	check("nothing yet right after", seeping.in_place(here).is_empty())
	await later(0.8)
	var all := seeping.in_place(here)
	check("it comes through within the hour", all.size() == 1 and seeping.is_dripping(all[0]))
	if all.is_empty():
		return
	var one: Dictionary = all[0]
	game._show(here)
	game.survivor.place(one.x - 60.0)
	await wait(0.1)
	check("one sees it right away", seeping._shown.get(here, []).size() == 1)
	await wait(6.0)
	check("it drips on the floor or on something", one.floor >= 0.0 or not Seeping.lands_on(game.level, one.x)[0] == null)
	var was := seeping.stain(one)
	await later(2.0)
	check("the stain grows", seeping.stain(one) > was)
	game.alife._signs.clear()
	check("people can find it", game.alife.signs_in(here).any(func(sign: Dictionary) -> bool: return sign.kind == "drips"))
	game.carrion.put(body, Building.place("apt_2603"), 900.0 + 12.0)
	await later(0.1)
	check("a shove changes nothing", seeping.is_dripping(one))
	game.carrion.put(body, Building.place("hall_26_north"), 900.0)
	await later(0.1)
	check("it stops once the body is moved", not seeping.is_dripping(one) and seeping.every(one) == 0.0)
	await later(5.0)
	check("the stain is dry then, and still there", seeping.dry(one) == 1.0 and seeping.in_place(here).size() == 1)
	over()


func _day_old() -> void:
	dies("hall_26_north", 700.0)
	await later(1.0)
	var one: Dictionary = seeping.all[0]
	await later(22.0)
	check("after 23 hours it still drips, but slower", seeping.is_dripping(one) and seeping.every(one) > 4.0)
	await later(1.5)
	check("not after a day", not seeping.is_dripping(one))
	over()
	var bagged := dies("apt_2603", 900.0)
	await later(1.0)
	bagged.body.bagged = "grey"
	await later(0.1)
	check("a bag stops it", not seeping.is_dripping(seeping.all[0]))
	over()


func _no_blood() -> void:
	dies("apt_2603", 900.0, false)
	await later(2.0)
	check("nothing comes from somebody who did not bleed", seeping.all.is_empty())
	over()
	scars.pool(Building.place("apt_2603"), 900.0)
	await later(5.0)
	check("nor from blood alone", seeping.in_place(Building.place("office_apartment")).is_empty())
	await later(6.0)
	check("which is forgotten after a while", seeping.all.is_empty())


## Where in there something stands that catches the drops.
func _spot(level: Level, soft: bool) -> float:
	for x in range(int(level.walk_from) + 40, int(level.walk_to) - 40, 8):
		var on: Sprite2D = Seeping.lands_on(level, x)[0]
		if on and (Soaked.made_of(Hauling.picture_of(on)) == Soaked.Made.CLOTH) == soft:
			return x
	return -1.0


func _on_furniture() -> void:
	var here := Building.place("office_apartment")
	game._show(here)
	var x := _spot(game.level, true)
	dies("apt_2603", x * game.building.width(Building.place("apt_2603")) / game.building.width(here))
	await later(3.0)
	await wait(5.0)
	var one: Dictionary = seeping.all[0]
	var on: Sprite2D = Seeping.lands_on(game.level, one.x)[0]
	check("%s soaks it up" % (Hauling.picture_of(on) if on else "nothing"), on != null and Soaked.coat_of(on) != null and one.floor < 0.0)
	check("in one pool", on != null and Soaked.coat_of(on).stains.filter(func(stain: Array) -> bool: return stain[0] == "pool").size() == 1)


func _saved() -> void:
	var kept: Dictionary = JSON.parse_string(JSON.stringify(scars.to_save()))
	var many := seeping.all.size()
	scars.from_save(kept)
	await wait(0.2)
	check("it is saved", many == 1 and seeping.all.size() == 1 and seeping.is_dripping(seeping.all[0]))
	over()


func _cost() -> void:
	for i in 12:
		dies("hall_%d_%s" % [26 if i < 6 else 24, "west" if i % 2 else "north"], 300.0 + 160.0 * i)
	await later(1.0)
	var began := Time.get_ticks_usec()
	for i in 1000:
		seeping.update()
	print("      %.4f ms a frame with %d of them" % [(Time.get_ticks_usec() - began) / 1e6, seeping.all.size()])
	began = Time.get_ticks_usec()
	for i in 100:
		seeping._looked = -INF
		seeping.update()
	print("      %.4f ms for a look at the bodies" % ((Time.get_ticks_usec() - began) / 1e5))
	over()


func _light() -> void:
	for light: PixelLight in game.level.find_children("*", "PixelLight", true, false):
		light.powered = true
		light.switched_on = true
	game.thought.self_modulate.a = 0.0


func _below_at(room: String, x: float) -> void:
	var there := seeping.below(Building.place(room), 100.0)[0] as String
	dies(room, x * game.building.width(Building.place(room)) / game.building.width(there))
	game._show(there)
	game.clock.hour = 20.0
	_light()


func _pictures() -> void:
	game._show(Building.place("office_apartment"))
	var soft := _spot(game.level, true)
	print("lands on cloth at ", soft)
	for one: Array in [["floor", "apt_2603", 1000.0, [0.8, 3.0, 9.0]], ["sofa", "apt_2603", soft + 30.0, [4.0]], ["hall", "hall_26_north", 620.0, [5.0]]]:
		_below_at(one[1], one[2])
		game.survivor.place(one[2] - 90.0)
		var gone := 0.0
		for hours: float in one[3]:
			await later(hours - gone)
			gone = hours
			await wait(3.5)
			await picture("%s_%d" % [one[0], hours])
		over()


var _words := Label.new()


func _title(words: String) -> void:
	_words.text = words


func _film() -> void:
	var over_all := CanvasLayer.new()
	over_all.layer = 100
	add_child(over_all)
	over_all.add_child(_words)
	_words.position = Vector2(460, 184)
	_words.add_theme_font_size_override("font_size", 30)
	_words.add_theme_color_override("font_outline_color", Color.BLACK)
	_words.add_theme_constant_override("outline_size", 12)
	var here := Building.place("office_apartment")
	var ratio := game.building.width(Building.place("apt_2603")) / game.building.width(here)
	const SPOT := 980.0
	game._show(here)
	_light()
	game._show(Building.place("apt_2603"))
	_light()
	game.clock.hour = 20.0
	game.survivor.place(SPOT * ratio - 80.0)
	_title("2603: somebody dies")
	var body := dies("apt_2603", SPOT * ratio)
	await wait(3.5)
	await later(0.65)
	game._show(here)
	_light()
	game.survivor.place(SPOT - 75.0)
	_title("2503, right below: half an hour later")
	await wait(8.0)
	await later(4.0)
	_title("4 hours later")
	await wait(7.0)
	game.carrion.put(body, Building.place("hall_26_north"), 600.0)
	await later(0.1)
	_title("The body is moved: it stops")
	await wait(4.0)
	await later(4.5)
	_title("Dry, and it stays")
	await wait(3.5)
	over()
	_below_at("apt_2603", 1255.0)
	game.survivor.place(1190.0)
	await later(4.0)
	_title("Whatever stands there soaks it up")
	await wait(5.0)
	over()
	_below_at("hall_26_north", 620.0)
	game.survivor.place(560.0)
	await later(3.0)
	_title("It works for halls too")
	await wait(7.0)
