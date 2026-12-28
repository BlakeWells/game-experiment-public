extends "res://dev/grab_movie.gd"
## Development only: a film of the tentacle. Run with --write-movie <file.avi> --fixed-fps 30, and after `--` one of
## "me", "away", "low", "cop", "soldier" and "runs". With "clear" as well there is light, and nothing hides the Mimic.

var _stays_low := false
var _runs := false


func _ready() -> void:
	process_priority = 100
	var what := OS.get_cmdline_user_args()
	is_clear = "clear" in what
	get_tree().create_timer(60.0).timeout.connect(get_tree().quit)
	await begin()
	var m := game.mimic
	game.inventory.worn[Item.SLOTS.find("shoulder")] = Item.new("flashlight")
	m.abilities["lash"] = 1
	m._charge_rests = 60.0
	m._glare_rests = 60.0
	m.screech._rests = 60.0
	if "me" in what or "low" in what or "away" in what:
		set_up(X - 20.0, X + 210.0, -1.0)
		game.survivor.facing = 1.0
		m.lash.rests = 60.0
		m.state = Mimic.State.OFF
		await wait(0.6)
		print("begins at frame %d" % Engine.get_process_frames())
		await wait(0.4)
		m.lash.begin(game.survivor.world_x)
		if "low" in what:
			await wait(0.2)
			_stays_low = true
			await wait(1.9)
		else:
			if "away" in what:
				await until(func() -> bool: return m.lash.fall == Lash.Fall.FLIES, 3.0)
				await until(func() -> bool: return m.lash.fall == Lash.Fall.NONE, 4.0)
				_runs = true
				await wait(3.2)
			else:
				await wait(6.6)
	else:
		var one: Soldier
		if "cop" in what:
			one = somebody("Ortiz", X, {career = "police", wears = {top = "swat"}, gun = "mp5", vest = true})
		elif "soldier" in what:
			one = game.squad.called("james")
			one.does = Soldier.Does.STANDS
			one.enter(Mimic.HALLWAY, X)
		else:
			one = somebody("Ruth", X, {woman = true, wears = {top = "shirt", trousers = "slacks", shoes = "boots"}})
		one.start(Soldier.Does.STANDS)
		one.facing = -1.0 if "runs" in what else 1.0
		await wait(0.2)
		if one is Folk: # they hide on their knees as soon as they are afraid, and it would miss them
			one.kneels = false
			one.does = Soldier.Does.STANDS
			one._body.frame = 0
		alife.process_mode = Node.PROCESS_MODE_DISABLED # so that they do not see it coming
		set_up(X - 130.0, X + 140.0, -1.0)
		game.survivor.facing = 1.0
		m._grace = 60.0
		m.state = Mimic.State.OFF
		await wait(0.6)
		print("begins at frame %d" % Engine.get_process_frames())
		await wait(0.3)
		m._angry_at_men = 30.0
		m.lash.begin(one.x)
		await until(func() -> bool: return m.lash.has(one), 3.0)
		alife.process_mode = Node.PROCESS_MODE_INHERIT
		await until(func() -> bool: return m.lash.fall != Lash.Fall.HELD, 3.0)
		await wait(0.25)
		game.survivor.facing = -1.0
		await until(func() -> bool:
			m._ran_over = true # only this one
			if not one is Folk and one.does != Soldier.Does.HELD: # his team is not in the building, and only a team that is lives
				one.live(get_process_delta_time())
			m._charge_rests = 60.0
			return false, 5.6)
	print("ends at frame %d" % Engine.get_process_frames())
	get_tree().quit()


func _process(delta: float) -> void:
	super(delta)
	if _stays_low:
		game.survivor.crouching = true
	if _runs:
		game.survivor.direction = -1.0
		game.survivor.sprinting = true
