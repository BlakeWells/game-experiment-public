extends "res://dev/belongings.gd"
## Development only: blood on furniture and doors. With a folder after `--` it takes pictures of each of SEEN without and with it.

## The place, where somebody dies, how, and how high above the floor they lie.
const SEEN := {
	"sofa": ["apt_2601", 1345.0, true, 0.0], "fridge": ["flat_family", 445.0, false, 0.0], "bed": ["flat_family", 1590.0, true, 58.0],
	"mirror": ["flat_family", 2165.0, false, 0.0], "door": ["hall_24_north", 1425.0, false, 0.0], "chair": ["flat_guard", 800.0, true, 0.0],
}
var soaked: Soaked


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
	soaked = game.bullets.scars.soaked
	soaked._dice.seed = 5
	game.bullets.scars._dice.seed = 5
	var only := OS.get_cmdline_user_args().slice(1)
	if "cost" in only:
		await _cost()
	for called: String in SEEN:
		if only.is_empty() or called in only:
			await _dies(called)
	if only.is_empty():
		_from_the_map_maker()
		_carried()
		_pushed()
		_wiped()
		_saved()
		await _cost()
	print("%d WRONG in total: %d" % [bad, bad])
	get_tree().quit()


func _coats() -> Array:
	return game.level.get_children().filter(func(node: Node) -> bool: return node is Sprite2D and Soaked.coat_of(node)).map(func(node: Sprite2D) -> Soaked.Coat: return Soaked.coat_of(node))


func _dies(called: String) -> void:
	var one: Array = SEEN[called]
	game._show(Building.place(one[0]))
	game.survivor.place(one[1] - 130.0)
	game.clock.hour = 22.0
	for light: PixelLight in game.level.find_children("*", "PixelLight", true, false):
		light.powered = true
		light.switched_on = true
	game.thought.self_modulate.a = 0.0
	var scars := game.bullets.scars
	scars.died(Building.place(one[0]), one[1], 1.0, one[2], false)
	scars.pool(Building.place(one[0]), one[1], 1.0, one[3])
	for i in 60: # as from a kill by a convert
		soaked.hit_by(game.level, Vector2(one[1] + randfn(0.0, 40.0), game.level.floor_top - randf_range(5.0, 90.0)).round(), Vector2(randi_range(1, 3), 1), 1 + i % 2, false, 20.0 if i % 9 == 0 else 0.0)
	check("%s: %d things have blood on them" % [called, _coats().size()], not _coats().is_empty())
	if OS.get_cmdline_user_args().is_empty():
		return
	await wait(5.0)
	await picture(called + "_after")
	if called == "door":
		var pass_by := DoorPass.new()
		pass_by._begin(game, game.level, _near("door", one[1]), "")
		pass_by.set_process(false)
		pass_by._open = 0.6
		pass_by._leaf.queue_redraw()
		await picture("door_open")
		pass_by.free()
	for coat: Soaked.Coat in _coats():
		coat.visible = false
	await picture(called + "_before")
	for coat: Soaked.Coat in _coats():
		coat.visible = true


func _thing(id: String) -> Sprite2D:
	for node: Node in game.level.get_children():
		if node is Sprite2D and Hauling.picture_of(node) == id and node.visible and not node.is_queued_for_deletion():
			return node
	return null


func _decal(level: Level, id: String, at: Vector2) -> Sprite2D:
	var decal := Sprite2D.new()
	decal.texture = load("res://art/%s.png" % id)
	decal.centered = false
	decal.visibility_layer = PixelRenderer.ART
	decal.position = at
	level.add_child(decal)
	return decal


func _from_the_map_maker() -> void:
	game._show(Building.place("flat_students"))
	var tv := _thing("tv_stand")
	var spray := _decal(game.level, "blood_spray", tv.position + Vector2(-60, -10))
	soaked.fit_out(game.level)
	check("blood laid over a thing goes into it", Soaked.coat_of(tv) != null)
	check("and behind it", spray.get_index() < tv.get_index())
	var many := Soaked.coat_of(tv).stains.size()
	soaked.fit_out(game.level)
	check("only once", Soaked.coat_of(tv).stains.size() == many)
	var rug := _thing("rug_bands")
	_decal(game.level, "blood_pool_small", rug.position + Vector2(10, 4))
	soaked.fit_out(game.level)
	check("a pool goes into the rug", Soaked.coat_of(rug) != null)
	check("and not into the sofa beside it", Soaked.coat_of(_thing("pallet_sofa")) == null)


func _carried() -> void:
	game._show(Building.place("apt_2601"))
	var fitting := fitting("pouf")
	soaked.drop(game.level, fitting.sprite, fitting.sprite.position + Vector2(8, 6), Vector2(3, 3), 1)
	var had := Soaked.coat_of(fitting.sprite).stains.size()
	game.survivor.place(fitting.position.x)
	game.hauling.pick_up(fitting)
	check("its blood is in the hands too", soaked.in_hands and Soaked.coat_of(game.hauling._picture).stains.size() == had)
	game.survivor.place(1560.0)
	game.hauling.put_down()
	if game.hauling.carried:
		game.hauling.let_fall()
	var stands: Sprite2D = game.level.get_children().filter(func(node: Node) -> bool: return node is Sprite2D and node.has_meta("stands"))[-1]
	check("and stands where it was put", Soaked.coat_of(stands) != null and Soaked.coat_of(stands).stains.size() == had and soaked.in_hands.is_empty())
	fitting = self.fitting("pouf")
	game.hauling.pick_up(fitting)
	check("again", soaked.in_hands[0].size() == had)
	game.hauling.let_fall()


func _pushed() -> void:
	var sprite := _thing("console")
	soaked.drop(game.level, sprite, sprite.position + Vector2(8, 30), Vector2(3, 3), 1)
	var at := Soaked.coat_of(sprite).global_position.x - sprite.global_position.x
	sprite.position.x += 20.0
	soaked._show(game.level, sprite)
	check("pushed along with a thing", at == 0.0 and Soaked.coat_of(sprite).stains.size() > 0)
	sprite.position.x -= 20.0


func _wiped() -> void:
	for id: String in ["console", "sofa_corner"]:
		var sprite := _thing(id)
		var stain: Array = Soaked.coat_of(sprite).stains[-1]
		var mark := soaked.mark_at(game.level, sprite.position + Soaked.Coat.box_of(stain).get_center())
		check("%s: the blood can be looked at" % id, mark.get("sprite") == sprite)
		check("%s: and it is the same mark next time" % id, is_same(mark, soaked.mark_at(game.level, sprite.position + Soaked.Coat.box_of(stain).get_center())))
		check("%s: bare hands don't do it" % id, not soaked.wipe(game.level, mark, false) and Soaked.coat_of(sprite).stains.size() > 0)
		soaked.wipe(game.level, mark, true)
		check("%s: a cloth does" % id, Soaked.coat_of(sprite).stains.is_empty())
		check("%s: what cloth soaked up stays, faded" % id, Soaked.coat_of(sprite).faded.is_empty() == (id == "console"))
	game._show(Building.place("flat_family"))
	var fridge := _thing("fridge")
	var wiping := game.wiping
	game.attention.cleans = true
	wiping.target = soaked.mark_at(game.level, fridge.position + Soaked.Coat.box_of(Soaked.coat_of(fridge).stains[-1]).get_center())
	wiping.target_is = "soaked"
	check("words for it: " + wiping.words(), wiping.words() != "")
	wiping.has_read = 1.0
	check("and once it was read: " + wiping.words(), wiping.words() != "")
	wiping._finish(false)
	check("bare hands: " + game.thought.text if "text" in game.thought else "bare hands", Soaked.coat_of(fridge).stains.size() > 0)
	wiping.target = soaked.mark_at(game.level, fridge.position + Soaked.Coat.box_of(Soaked.coat_of(fridge).stains[-1]).get_center())
	wiping.target_is = "soaked"
	wiping._finish(true)
	check("gone with a cloth", Soaked.coat_of(fridge).stains.is_empty())
	game.attention.cleans = false


func _saved() -> void:
	var scars := game.bullets.scars
	var kept: Dictionary = bytes_to_var(var_to_bytes(scars.to_save()))
	var had := var_to_str(soaked.all)
	soaked.all = {}
	scars.from_save(kept)
	check("the same after a saved game", var_to_str(soaked.all) == had and not scars.all.has("soaked"))


func _cost() -> void:
	game._show(Building.place("flat_family"))
	for node: Node in game.level.get_children():
		if Soaked.can_have_it(node):
			for i in 150:
				soaked.drop(game.level, node, node.position + Vector2(randf() * node.texture.get_width(), randf() * node.texture.get_height()).round(), Vector2(2, 2), 1)
	var start := Time.get_ticks_usec()
	for i in 200:
		soaked.hit_by(game.level, Vector2(445, 200), Vector2(2, 2), 1, false)
	print("a drop: %.0f us" % ((Time.get_ticks_usec() - start) / 200.0))
	await wait(1.0)
	var times := {}
	for on: bool in [true, false, true, false]:
		for coat: Soaked.Coat in _coats():
			coat.visible = on
		await get_tree().process_frame
		start = Time.get_ticks_usec()
		for i in 60:
			await get_tree().process_frame
		times.get_or_add(on, []).append((Time.get_ticks_usec() - start) / 60000.0)
	print("%d things full of blood, ms a frame with it %s, without %s" % [_coats().size(), times[true], times[false]])


func _near(id: String, x: float) -> Sprite2D:
	for node: Node in game.level.get_children():
		if node is Sprite2D and Hauling.picture_of(node) == id and absf(node.position.x + 29.0 - x) < 60.0:
			return node
	return null
