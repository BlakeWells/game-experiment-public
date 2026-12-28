extends "res://dev/knife_fight.gd"
## Development only: films of a knife fight in the hall. Run with --write-movie <file.avi> --fixed-fps 30. After `--`: which.

const SCENES := {
	"kills": [{wears = {trousers = "jeans", shoes = "sneakers", top = "old_hoodie"}, temper = 1.0}, {wears = {trousers = "slacks", shoes = "sneakers", top = "shirt_plain"}, woman = true, brave = 0.0}],
	"shoves": [{wears = {trousers = "jeans", shoes = "boots", top = "work_shirt"}, temper = 0.0}, {wears = {trousers = "scrub_trousers", shoes = "sneakers", top = "scrubs"}, brave = 1.0}],
	"fights": [{wears = {trousers = "slacks", shoes = "felt_shoes", top = "shirt_plain", jacket = "cardigan"}, body = "old"}, {wears = {trousers = "jeans", shoes = "sneakers", top = "red_hoodie"}, pack = ["shiv"], brave = 1.0}],
}


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.keys_work = false
	squad = game.squad
	mimic = game.mimic
	alife = game.alife
	await wait(0.4)
	game.clock.running = false
	squad.set_process(false)
	mimic.set_process(false)
	var which: String = OS.get_cmdline_user_args()[0]
	seed(int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 4)
	PixelLight.restless = 0.0
	await go(HALL, 520.0)
	game.level.set_power(true)
	var both := two(SCENES[which][0], SCENES[which][1], 110.0)
	var by: float = Building.ROOMS.apt_2408[2] - 950.0
	for one: Civilian in both:
		one.x += by
		one.set_light(false)
	game.spectator.goggles = Spectator.Goggles.OFF
	game.spectator.shows = false
	game.spectator.follow(both[0])
	game.spectator.modulate.a = 0.0
	alife.set_process(false)
	for one: Civilian in both:
		one.show_himself(0.1)
	for i in 40:
		await get_tree().process_frame
	alife.set_process(true)
	both[0].turn_on(both[1])
	var was := ""
	for i in 30 * 9:
		await get_tree().process_frame
		var now := "%s %s | %s %s" % [Soldier.Does.keys()[both[0].does], both[0].pose, Soldier.Does.keys()[both[1].does], both[1]._reels if both[1]._reels else both[1].pose]
		if now != was:
			print("%.2f %s" % [i / 30.0, now])
			was = now
	if OS.get_cmdline_user_args().size() > 2:
		await _saves(both[1])
	get_tree().quit()


## With a third word: I come by with a bandage.
func _saves(who: Civilian) -> void:
	for i in 30 * 12:
		if who.does == Soldier.Does.DOWN:
			break
		await get_tree().process_frame
	game.survivor.place(who.x + 170.0)
	game.survivor.facing = -1.0
	game.inventory.take([Item.new("bandage")], 0)
	game.spectator.stop()
	await wait(7.0)
	print("I help: ", who.prompt())
	who.use(game)
	await wait(12.0)
	print("then: ", Soldier.Does.keys()[who.does], " ", who.mind.opinions.of("player"))
