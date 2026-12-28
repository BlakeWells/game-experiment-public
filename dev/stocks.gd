extends "res://dev/npcs.gd"
## Development only: the page Factions of the test console. Everything that a faction has is counted once, wherever it lies, what
## they use and find shows in the curves, clicks work, a saved game keeps it, counting changes nothing, and nobody in the game
## reads it. After `--`: a folder for pictures. Run it with `--fixed-fps 60`: nothing is drawn except for the pictures.

const READERS := ["records.gd", "stocks.gd", "faction_page.gd"]
var stocks: Stocks


func _ready() -> void:
	SaveGame.file = "user://stocks_test.save"
	Settings.developer_keys = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	_nobody_reads_it()
	await _begin()
	_before_they_land()
	await _come_all()
	get_tree().paused = true
	_soldiers()
	_residents()
	_officers()
	_changes_nothing()
	_curves()
	await _page()
	await _is_kept()
	print("WRONG in total: %d" % bad)
	get_tree().paused = false
	get_tree().quit()


func _begin() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	await wait(0.5)
	c = game.console
	stocks = game.records.stocks


func picture(file: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await get_tree().process_frame
	await super(file)
	RenderingServer.render_loop_enabled = false


func _nobody_reads_it() -> void:
	var reads := []
	for file in DirAccess.get_files_at("res://scripts"):
		if file.ends_with(".gd") and not file in READERS and ".stocks" in FileAccess.get_file_as_string("res://scripts/" + file):
			reads.append(file)
	check("nobody in the game reads the stocks %s" % [reads], reads.is_empty())


func _before_they_land() -> void:
	check("soldiers who are not there have nothing", stocks.of("military").is_empty())
	stocks.curves.clear()
	game.records.take_point()
	check("and their curve has a gap", stocks.curves.military.food[-1] == Stocks.NONE)


func _soldiers() -> void:
	var supplies := game.squad.supplies
	var before := stocks.totals("military")
	var carried: int = game.squad.everybody().reduce(func(sum: int, man: Soldier) -> int: return sum + man.kit.rations, 0)
	check("the helicopter and pockets are counted: %s" % before, before.food >= supplies.stock.rations + carried)
	supplies.stock.rations -= 2
	supplies.cargo = {rations = 2}
	check("what goes into her bag is still theirs", stocks.totals("military").food == before.food)
	supplies.cargo = {}
	supplies.stock.rations += 2
	supplies.stock.magazines -= 1
	check("a magazine is 30 rounds", stocks.totals("military").rounds == before.rounds - 30)
	supplies.stock.magazines += 1
	game.squad.men[0].kit.rounds -= 3
	check("a burst is 3 rounds less", stocks.totals("military").rounds == before.rounds - 3)
	game.squad.men[0].kit.rounds += 3
	var box := supplies.box(game.squad.rests_on(), "rations")
	check("there is a box at the camp", box != null)
	if box:
		box.put_one("mre")
		check("what lies in it counts", stocks.of("military").mre.get("camp", 0) == supplies.lies(game.squad.rests_on(), "rations") and stocks.totals("military").food == before.food + 1)
		box.take_one("mre")


func _residents() -> void:
	var one := game.alife.person("test_civilian") as Civilian
	var before := stocks.totals("survivors")
	one.pack.append("beans")
	check("a can in a pocket is one meal, and not two", stocks.totals("survivors").food == before.food + 1)
	one.pack.erase("beans")
	var home := game.place_called(one.living().home_path())
	var drawer: Stash = home.get_children().filter(func(node: Node) -> bool: return node is Stash and not node is Corpse and not node.on_floor)[0]
	before = stocks.totals("survivors")
	drawer.items[drawer.items.find(null)] = Item.new("bullets_45:7")
	check("seven bullets in a drawer at home are seven", stocks.totals("survivors").rounds == before.rounds + 7)
	var shut := Stash.new()
	shut.holds = PackedStringArray(["beans", "shells_12:4", "makeshift_plug", "p12:5", "p12_magazine:12"])
	var shut_has := {}
	Stocks._add_stash(shut_has, shut, "at home")
	shut._fill()
	var open_has := {}
	Stocks._add_stash(open_has, shut, "at home")
	check("a drawer has the same in it before and after somebody opens it: %s" % open_has, shut_has == open_has and open_has.bullets_45["at home"] == 17)
	shut.free()
	var place := one.place
	one.place = ""
	check("whoever is gone has nothing", stocks.people("survivors").find(one) < 0 and stocks.totals("survivors").rounds == 0)
	one.place = place
	var days := stocks.days("survivors", "food", 10)
	check("ten meals last %.1f days" % days, days > 0.0 and days < 100.0)


func _officers() -> void:
	var one := game.alife.add(Police.roster()[0]) if Police.roster() else null
	if one == null:
		check("there is an officer", false)
		return
	game.alife._comes(one)
	var all := stocks.of("police")
	check("an officer has a gun and rounds: %s" % all, stocks.totals("police").rounds > 0 and stocks.totals("police").gear > 0)
	if game.alife.get("armory"):
		check("and the gun safe is counted", all.shells_12.get("gun safe", 0) == game.alife.get("armory").left.shotgun)


func _changes_nothing() -> void:
	seed(5)
	var next := randi()
	seed(5)
	var saved := JSON.stringify(game.alife.to_save())
	for faction: String in Stocks.FACTIONS:
		stocks.of(faction)
	check("counting draws no random number", randi() == next)
	check("and moves nothing", JSON.stringify(game.alife.to_save()) == saved)
	var begins := Time.get_ticks_usec()
	for i in 10:
		for faction: String in Stocks.FACTIONS:
			stocks.totals(faction)
	print("one count of everybody: %.2f ms" % ((Time.get_ticks_usec() - begins) / 10000.0))


## A made up day and a half, only so that there is a curve to look at.
func _curves() -> void:
	var records := game.records
	records.times.clear()
	records.curves.clear()
	stocks.curves.clear()
	var supplies := game.squad.supplies
	var full := supplies.stock.duplicate()
	var now := records.now()
	for i in 361:
		if i % 45 == 44:
			supplies.stock.rations -= 2
			supplies.stock.water -= 3
			supplies.stock.magazines -= 1
			game.alife.person("test_civilian").pack.append(["beans", "water"].pick_random())
		records.take_point()
		records.times[-1] = now - 36.0 + i * 0.1
	check("what they used is in the curve", stocks.changes("military", "food", -INF) == [0, 16])
	check("and only that of the last hours when asked", stocks.changes("military", "food", now - 3.0) == [0, 2])
	check("what a resident found is too", stocks.changes("survivors", "food", -INF)[0] + stocks.changes("survivors", "water", -INF)[0] == 8)
	supplies.stock = full
	while records.times.size() < Records.POINTS:
		records.take_point()
	records.take_point()
	check("a long game keeps one value for each point", stocks.curves.values().all(func(all: Dictionary) -> bool: return all.values().all(func(one: PackedInt32Array) -> bool: return one.size() == records.times.size())))


func _page() -> void:
	var at := TestConsole.AT + Vector2(0, TestConsole.TOP)
	c.open()
	await hit(c.tab(TestConsole.TOPICS.find(TestConsole.FACTIONS)))
	var page := c._factions
	check("the tabs fit", c.tab(TestConsole.TOPICS.size() - 1).end.x <= c.box().end.x)
	check("the page is open and fits on the screen", c._drawn_page() == page and c.box().end.y * c.scale.y <= game.size.y)
	await picture("factions_all")
	await _point(page.plot(3, 1, at).get_center())
	await picture("factions_all_mouse")
	check("the mouse on a curve shows that hour", not is_nan(page._aims))
	for i in Stocks.FACTIONS.size():
		page.faction = ""
		await hit(page.row(i, at))
		check("a click on a row shows the %s" % Stocks.FACTIONS[i], page.faction == Stocks.FACTIONS[i])
		await _point(Vector2(4, 4))
		await picture("factions_" + page.faction)
		page.roll(3)
		page.roll(-3)
	await hit(page.range_choice(0, at))
	check("the curves show the last 6 hours", page.hours == 6.0)
	await hit(page.choice(0, at))
	check("and everybody again", page.faction == "")
	await hit(c.tab(TestConsole.TOPICS.find("Log")))
	check("the Log still opens", c._drawn_page() == c._log)
	c.close()


func _point(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at * BagScreen.zoom_for(game.size)
	Input.parse_input_event(e)
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = false


func _is_kept() -> void:
	var kept: Dictionary = game.records.to_save()
	var had := stocks.curves.duplicate(true)
	print("in a saved game: %d bytes" % var_to_bytes(kept.stocks).size())
	stocks.curves = {}
	game.records.from_save(bytes_to_var(var_to_bytes(kept)))
	check("a saved game keeps the curves", stocks.curves == had)
	kept.erase("stocks")
	game.records.from_save(kept)
	game.records.take_point()
	check("an older saved game has a gap", stocks.curves.military.food.size() == game.records.times.size() and stocks.curves.military.food[0] == Stocks.NONE)
	await get_tree().process_frame
