extends "res://dev/flats.gd"
## Development only: people whom nobody sees live ten times a second (see Alife._share_out). No time gets lost by that, whoever
## is in the picture lives on every frame, and their turns are spread over the frames. Run with --headless --fixed-fps 60.


func _ready() -> void:
	SaveGame.file = "user://test_far.save"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 1} # a real game, with everybody who lives there
	game = load("res://scenes/main.tscn").instantiate()
	game.saves = false
	game.mimic.comes = false
	add_child(game)
	await wait(1.0)
	var alife := game.alife
	var here := game.shown_place()
	var near: Folk = alife.alive()[0]
	var frames := 0
	var passed := 0.0
	var sums := {}
	var turns := {}
	var at_once := 0
	for i in 120:
		near.enter(here, 400.0)
		await get_tree().process_frame
		frames += 1
		passed += get_process_delta_time()
		var due := 0
		for band: Band in alife.bands:
			var by: float = alife._goes_by.get(band, 0.0)
			sums[band] = sums.get(band, 0.0) + by
			turns[band] = turns.get(band, 0) + int(by > 0.0)
			due += int(by > 0.0)
		at_once = maxi(at_once, due)
	var hers := alife.band_of(near)
	var far := alife.bands.filter(func(band: Band) -> bool: return not band.members.any(func(one: Folk) -> bool: return one.place == here))
	check("%d of %d groups are out of sight" % [far.size(), alife.bands.size()], far.size() > 10)
	check("who is in the picture lives on every frame", turns[hers] == frames)
	check("the others ten times a second", far.all(func(band: Band) -> bool: return absf(turns[band] / passed - 10.0) < 1.5))
	check("no time gets lost", sums.values().all(func(sum: float) -> bool: return absf(sum - passed) < 0.12))
	check("not all on the same frame (%d at most)" % at_once, at_once < alife.bands.size() / 2)
	print("WRONG in total: ", bad)
	get_tree().quit()
