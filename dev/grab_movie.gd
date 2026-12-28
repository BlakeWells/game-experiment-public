extends "res://dev/grab.gd"
## Development only: a film of the grab. Run with --write-movie <file.avi> --fixed-fps 30, and after `--` one of
## "man", "woman", "free", "dies" and "bed". With "clear" as well there is light, and nothing hides the Mimic.

var is_clear := false


func _ready() -> void:
	process_priority = 100
	var what := OS.get_cmdline_user_args()
	is_clear = "clear" in what
	await begin()
	print("begins at frame %d" % Engine.get_process_frames())
	if "man" in what:
		await _dies(somebody("Dale", X, {wears = {top = "hoodie", trousers = "jeans", shoes = "sneakers"}}))
	if "woman" in what:
		await _dies(somebody("Ruth", X, {woman = true, wears = {top = "shirt", trousers = "slacks", shoes = "boots"}}))
	if "bed" in what: # at home, in the survivor's own bed
		game.travel(Mimic.APARTMENT, "StartHere")
		await wait(1.2)
		var bed: Bed = InBed.beds(game, Mimic.APARTMENT)[0]
		var one := somebody("Vic", X)
		one.enter(Mimic.APARTMENT, bed.position.x)
		meets(one, 150.0)
		game.mimic.place = Mimic.APARTMENT
		game.survivor.place(bed.position.x - 120.0)
		game.mimic._charge_rests = 60.0
		game.mimic._grace = 60.0
		game.mimic.screech._rests = 60.0
		game.mimic.x = one.x + 30.0
		one.start(Soldier.Does.SLEEPS) # nobody sleeps on while it comes in here, so this is right before
		alife.seize(one, true)
		await until(func() -> bool: return one.does == Soldier.Does.DEAD, 6.0)
		await wait(0.6)
	if "free" in what or "dies" in what:
		game.inventory.pockets.fill(null)
		game.inventory.hands.fill(null)
		if "free" in what:
			game.inventory.pockets[1] = Item.new("bottle")
		set_up(X, X + 48.0, -1.0)
		game.mimic._glare_rests = 60.0
		game.mimic._grab()
		if "free" in what:
			await wait(1.5)
			await press(KEY_E)
			await wait(1.0)
		else:
			await wait(3.4)
	get_tree().quit()


func _process(_delta: float) -> void:
	if not is_clear or game == null or game.mimic == null:
		return
	PixelLight.haunted_x = INF
	game.mimic._murk = 0.0
	game.screen.obscure(Vector2.ZERO, 0.0, 0.0)
	game.screen.disturb(0.0)
	(game.mimic.material as ShaderMaterial).set_shader_parameter("amount", 0.15)


func _dies(one: Folk) -> void:
	var m := game.mimic
	meets(one, 120.0)
	one.data.brave = 1.0
	m._grace = 60.0 # only this one
	m._charge_rests = 60.0
	m.screech._rests = 60.0
	m.state = Mimic.State.PURSUE
	await until(func() -> bool:
		one.facing = 1.0
		if not m.grab.is_on() and m.state != Mimic.State.PURSUE:
			m.state = Mimic.State.PURSUE
		return one.does == Soldier.Does.DEAD, 8.0)
	await wait(0.8)
