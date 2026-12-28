extends "res://dev/impacts.gd"
## Development only: the screams of the Mimic and of converts, near and from other floors. Without anything: the checks. "film" and
## one of the scenes in `says`: that scene. Record it with --write-movie <file.avi> --fixed-fps 30.

const GONE := ["mimic_hurt", "mimic_hunts", "screech"]


func _init() -> void:
	says = {"convert": "A convert screams", "sees": "The Father has seen you", "hurt": "The Father, shot", "one": "From the next floor", "two": "From two floors away", "five": "From five floors away"}


func _checks() -> void:
	_empty()
	game.survivor.place(PLACE)
	_near()
	_floors()
	_throat()
	_who()


func _playing() -> Array:
	return game.sounds._voices.filter(func(one: AudioStreamPlayer) -> bool: return one.playing).map(func(one: AudioStreamPlayer) -> Array:
		return [one.stream.resource_path.get_file().get_basename(), one.bus.get_slice(" ", 0), one.volume_linear])


func _screams(what: String, where: String) -> Array:
	_hush()
	game.sounds._its_last = ["", -INF]
	game.heard.all.clear()
	game.sounds.play_shot(where, what, game, 400.0, 1.0)
	return _playing()


func _near() -> void:
	for what: String in Sounds.SCREAMS:
		var got := _screams(what, Mimic.HALLWAY)
		check("%s in this hall is its own: %s" % [what, got], got.size() == 1 and got[0][0] == what and got[0][1] == "Clear")


func _floors() -> void:
	var last := INF
	for floor_number: int in [24, 23, 22, 21, 20]:
		var there := Building.place(Building.HALLS[floor_number][0])
		var its := _screams("screech", there)
		var words: String = game.heard.all[-1].words if game.heard.all else ""
		var theirs := _screams("convert_screams", there)
		var other: String = game.heard.all[-1].words if game.heard.all else ""
		if floor_number == 24:
			check("one floor away it is dull, but still its own: %s" % [its], its[0][0] == "screech" and its[0][1] == "Dull")
			continue
		check("%d floors away: %s" % [25 - floor_number, its], its.size() == 1 and its[0][0] == "far_scream" and its[0][1] == "Clear" and its[0][2] < last)
		check("  the same for a convert, also in words: %s, %s" % [words, other], theirs[0][0] == "far_scream" and is_equal_approx(theirs[0][2], its[0][2] * 1.0) and words == other and words == "A distant scream")
		last = its[0][2]


func _throat() -> void:
	_screams("mimic_hurt", Mimic.HALLWAY)
	game.sounds.play_from(Mimic.HALLWAY, "mimic_hunts", game, 400.0)
	check("the Mimic does not scream over itself", _playing().size() == 1)
	game.sounds.play_from(Mimic.HALLWAY, "screech", game, 400.0)
	check("only with all it has", _playing().size() == 2)
	game.sounds.play_from(Mimic.HALLWAY, "convert_screams", game, 400.0)
	check("a convert has a throat of its own", _playing().size() == 3)
	game.sounds._now += Sounds.THROAT_RESTS + 0.1
	game.sounds.play_from(Mimic.HALLWAY, "mimic_hurt", game, 400.0)
	check("and later it screams again", _playing().size() == 4)


## A real convert, opened by a real scream.
func _who() -> void:
	_hush()
	makes(PLACE + 200.0)
	it.screams()
	check("a convert that has found somebody: %s" % [_playing()], _playing().any(func(one: Array) -> bool: return one[0] == "convert_screams"))
	_hush()
	it.does = Convert.Does.HUNTS
	it.be_dazed()
	check("and one that is stunned: %s" % [_playing()], _playing().size() == 1 and _playing()[0][0] == "convert_hurt")
	for file: String in ["convert.gd", "turned_soldier.gd", "shot_fall.gd"]:
		var text := FileAccess.get_file_as_string("res://scripts/" + file)
		check("%s has no scream of the Mimic" % file, not GONE.any(func(what: String) -> bool: return "\"%s\"" % what in text))


# --- the film ----------------------------------------------------------------------------------------------------------------

func _film_convert() -> void:
	var one := _target(Mimic.HALLWAY, PLACE + 170.0)
	await wait(0.6)
	one.screams()
	await wait(2.6)


func _stands() -> Mimic:
	var m := game.mimic
	m.arrive()
	m.turned = 1.0
	m.place = Mimic.HALLWAY
	m.x = PLACE + 200.0
	m.facing = -1.0
	_keep(m)
	return m


func _film_sees() -> void:
	var m := _stands()
	await wait(0.6)
	m.screech.cry()
	await wait(4.0)


func _film_hurt() -> void:
	var m := _stands()
	await _armed("p12:12", m.x)
	for i in 3:
		m._cries_in = 0.0
		m.wounds = 5.0
		await _shoots(m, 1, 0.05, 2.2)


func _film_one() -> void:
	await _from_floor(24)


func _film_two() -> void:
	await _from_floor(23)


func _film_five() -> void:
	await _from_floor(20)


func _from_floor(floor_number: int) -> void:
	await wait(0.6)
	game.sounds.play_shot(Building.place(Building.HALLS[floor_number][0]), "screech", game, 400.0, 1.0)
	await wait(3.2)
