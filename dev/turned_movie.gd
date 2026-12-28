extends "res://dev/converts.gd"
## Development only: a film of a turned soldier: he comes up, puts the handcuffs on, drops the rifle and turns, and hunts.
## Run with --write-movie <file.avi> --fixed-fps 30, and after `--` a folder for pictures and james or conner.


func _ready() -> void:
	seed(5)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	game.help.visible = false
	game.keys_work = false
	game.clock.running = false
	game.clock.day = 6
	game.clock.hour = 22.0
	await wait(0.4)
	game.mimic.state = Mimic.State.AWAY
	game.mimic.gone_until = INF
	var args := OS.get_cmdline_user_args()
	await go("hallway", 508.0)
	light_hall(true)
	game.survivor.facing = 1.0
	game.inventory.in_bag()[0] = Item.new("flashlight")
	var it := game.converts.make_soldier(args[1] if args.size() > 1 else "james", game.level.scene_file_path, 860.0)
	one = it
	it.facing = -1.0
	it.asks_from = 0.0
	await until(func() -> bool: return it.does == Convert.Does.BEGS, 5.0)
	await wait(0.9)
	await picture("0_comes")
	await until(func() -> bool: return Conversation.current(game) != null, 14.0)
	await wait(2.2)
	await picture("1_orders")
	answer("Fine. Put the handcuffs on")
	await wait(0.8)
	Conversation.current(game).close()
	await until(func() -> bool: return it.does == Convert.Does.OPENS_UP, 6.0)
	for i in 9:
		await picture("2_turns_%02d" % i)
		await wait(0.24)
	for i in 74:
		game.survivor.sprinting = true
		game.survivor.direction = -1.0
		if i == 40:
			await picture("3_runs")
		await get_tree().process_frame
	game.survivor.direction = 0.0
	game.survivor.facing = 1.0
	game.flashlight.on = true
	await until(func() -> bool: return it.does == Convert.Does.STUNNED, 2.0)
	await wait(0.7)
	await picture("4_light")
	await wait(1.2)
	get_tree().quit()
