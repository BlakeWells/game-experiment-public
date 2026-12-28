extends "res://dev/hunted.gd"
## Development only: the flashlight in the mimic's face: it stops for a moment, less every time, and never lets go
## of somebody because of it. After `--`: the folder for pictures.


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.keys_work = false
	game.help.visible = false
	seed(4)
	await wait(0.5)
	game.travel(Mimic.HALLWAY, "OutsideMyDoor")
	await wait(1.0)
	game.level.set_power(false)
	var light := Item.new("flashlight")
	light.charge = 1.0
	game.inventory.worn[Item.SLOTS.find("shoulder")] = light
	await _stunned()
	await _keeps_away()
	await _held()
	print("WRONG in total: ", bad)
	get_tree().quit()


## Points the light at this height above the floor, on the side of the mimic.
func aim(high: float) -> void:
	game.aim = Vector2(game.mimic.x, game.level.floor_top - high)


## The mimic hunts from this far, with the light on it. Returns the seconds it stood still.
func flash(far: float, high: float) -> float:
	var m := game.mimic
	game.flashlight.on = false
	set_up(700.0, 700.0 + far, -1.0)
	game.survivor.facing = 1.0
	m._glare_rests = 0.0
	m.state = Mimic.State.HUNT
	m.heard_x = 700.0
	m.heard_in = m.place
	m.sure = 1.0
	m._sensed_ago = 0.0
	m.roused = 1.5
	aim(high)
	await wait(0.25)
	game.flashlight.on = true
	var stood := 0.0
	var left := 2.6
	while left > 0.0 and not game.is_seized():
		await get_tree().process_frame
		aim(high)
		var d := get_process_delta_time()
		left -= d
		if m.state == Mimic.State.HURT:
			stood += d
			if stood > 0.3 and stood - d <= 0.3:
				await picture("dazzled")
		elif stood > 0.0:
			break
	return stood


func _stunned() -> void:
	var m := game.mimic
	m.learned = {}
	var low := await flash(240.0, 10.0)
	check("a beam at its feet does not stop it (%.1f s)" % low, low == 0.0 and not m.learned.has("flashlight"))
	var times := []
	for i in 6:
		times.append(snappedf(await flash(230.0, 130.0), 0.1))
	check("in its face it stops for a second or two, and less every time: %s" % [times], times[0] > 1.4 and times[0] < 2.2 and times[1] < times[0] and times[2] < times[1] and times[5] == 0.0)
	check("and it knows where the light came from", absf(m.heard_x - 700.0) < 5.0)


## It has learned what the beam is.
func _keeps_away() -> void:
	var m := game.mimic
	set_up(700.0, 900.0, -1.0)
	game.survivor.facing = 1.0
	m.learned = {"flashlight": 4.0}
	m.state = Mimic.State.STALK
	m.heard_x = 700.0
	m.heard_in = m.place
	m.sure = 1.0
	m._sensed_ago = 0.0
	m.roused = 1.5
	m._dare = 0.0
	m.screech._unseen[Screech.SURVIVOR] = 0.0 # it has done that already, see dev/screech
	m._in_light = -60.0 # how long it bears the lamps of the hall is for dev/floors
	aim(130.0)
	game.flashlight.on = true
	await until(func() -> bool: return m.gap() > Mimic.BEAM, 5.0)
	await wait(1.5)
	check("having learned, it waits outside of the beam (%d pixels away, %s)" % [m.gap(), Mimic.State.keys()[m.state]], m.gap() > Mimic.BEAM and m.gap() < 360.0 and m.state == Mimic.State.STALK)
	await picture("dazzled_waits")
	var was := m.gap()
	game.flashlight.on = false
	check("and comes when the light goes out", await until(func() -> bool: return m.gap() < was - 60.0 or game.is_seized(), 5.0))


func _held() -> void:
	var m := game.mimic
	m.learned = {}
	game.inventory.pockets.fill(null)
	game.inventory.hands.fill(null)
	set_up(700.0, 742.0, -1.0)
	m._glare_rests = 0.0
	m._grab()
	await wait(0.2)
	check("something has hold of the survivor", game.is_seized())
	aim(130.0)
	game.flashlight.on = true
	await wait(0.8)
	check("light does not make it let go", game.is_seized())
	check("and the flashlight is no way out", game._escape().is_empty())
	var kept := game.inventory.pockets.duplicate()
	game.inventory.pockets[0] = Item.new("lighter")
	game.inventory.pockets[1] = Item.new("matches")
	check("nor are a lighter and matches", game.inventory.at_hand("lighter") and game.inventory.at_hand("matches") and game._escape().is_empty())
	for i in kept.size():
		game.inventory.pockets[i] = kept[i]
