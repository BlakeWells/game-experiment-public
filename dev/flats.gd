extends Node
## Development only: plays notes, safes, laptops, wall cameras and locked side doors with real key and mouse
## events. After `--`: the folder for pictures, and 1 for notes, safe and door only or 2 for the rest only.
var game: Game
var bad := 0
var heard := []


func check(what: String, ok: bool) -> void:
	print("ok    " if ok else "WRONG ", what)
	bad += 0 if ok else 1


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func until(what: Callable, seconds := 4.0) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		if what.call():
			return true
		await get_tree().process_frame
	return false


func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	await get_tree().process_frame


func press(k: Key) -> void:
	await key(k, true)
	await key(k, false)


func picture(file: String) -> void:
	if OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], file])


func is_ready() -> bool:
	return game.survivor.is_free()


func panel() -> Lockpick:
	for node in game.get_children():
		if node is Lockpick and not node.is_queued_for_deletion():
			return node
	return null


## Everything else in the hallway is out of reach, so only the thing under test answers the keys.
func add(node: Node2D, at: Vector2) -> void:
	node.position = at
	game.level.add_child(node)


func stand(x: float) -> void:
	await until(is_ready)
	game.survivor.place(x)
	game.survivor.space = game.level.space_around(x)
	await wait(0.15)


## Lifts the pin with W, slowly near its place, like a careful player.
func pick_pins(many: int) -> bool:
	var pick := panel()
	var goal := pick._lock.pins_set + many
	var down := false
	var end := Time.get_ticks_msec() + 14000
	while is_instance_valid(pick) and pick._lock.pins_set < goal and Time.get_ticks_msec() < end:
		var up: bool = not pick._dropped and pick._began and pick.tip() < pick._lock.sets_at[pick._lock.pins_set] - maxf(0.01, Lockpick.BY_KEYS * get_process_delta_time() * 0.9)
		if up != down:
			down = up
			await key(KEY_W, down)
		await get_tree().process_frame
	await key(KEY_W, false)
	return not is_instance_valid(pick) or pick._lock.pins_set >= goal


func type(words: String) -> void:
	for letter in words:
		var e := InputEventKey.new()
		e.keycode = letter.to_upper().unicode_at(0) as Key
		e.physical_keycode = e.keycode
		e.unicode = letter.unicode_at(0)
		e.pressed = true
		Input.parse_input_event(e)
		await get_tree().process_frame
		e = e.duplicate()
		e.pressed = false
		Input.parse_input_event(e)
		await get_tree().process_frame


func enter() -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_ENTER
	e.physical_keycode = KEY_ENTER
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame


func click(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	Input.parse_input_event(move)
	await get_tree().process_frame
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame


func close_up() -> CloseUp:
	for node in game.get_children():
		if node is CloseUp and not node.is_queued_for_deletion():
			return node
	return null


func _ready() -> void:
	seed(7)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.clock.running = false
	await wait(0.4)
	game._show(Mimic.HALLWAY)
	game.level.set_power(true)
	for thing: Interactable in get_tree().get_nodes_in_group("interactables"):
		if game.level.is_ancestor_of(thing):
			thing.reach = 0.0
	game.noise.connect(func(_at: Vector2, loud: float) -> void: heard.append(loud))
	game.inventory.hands.fill(null)
	if not "2" in OS.get_cmdline_user_args():
		await _notes()
		await _safe()
		await _side_door()
	if not "1" in OS.get_cmdline_user_args():
		await _laptop()
		await _cameras()
	print("WRONG in total: ", bad)
	get_tree().quit()


func _new_note(kind: Note.Kind, title: String, text: String, at: Vector2) -> Note:
	var note := Note.new()
	note.kind = kind
	note.title = title
	note.text = text
	add(note, at)
	return note


func _notes() -> void:
	var phone := game.inventory.find("phone")
	_new_note(Note.Kind.STICKY, "Sticky note", "Laptop: name of the cat + 1989", Vector2(1190, 210))
	await stand(1190.0)
	await press(KEY_E)
	await wait(0.2)
	check("E shows a note, and the game goes on", close_up() != null and not get_tree().paused)
	await picture("note_sticky")
	await press(KEY_ESCAPE)
	await wait(0.1)
	check("Esc puts it away", close_up() == null)
	var long := "Dear neighbour,\nthe water on this floor will be turned off on Tuesday. Please fill a few bottles, and do not leave the taps open when you go out.\n\nKind regards,\nthe caretaker\n\n" + "PS: The lift is not to be used. ".repeat(18)
	_new_note(Note.Kind.LETTER, "Letter about the water", long, Vector2(1240, 210))
	_new_note(Note.Kind.RECEIPT, "Receipt", "CORNER SHOP\nBatteries 4.20\nCandles 3.00\nCat food 1.80\n\nTOTAL 9.00\nThank you", Vector2(1290, 210))
	await stand(1290.0)
	await press(KEY_E)
	await wait(0.2)
	await picture("note_receipt")
	await key(KEY_D, true)
	await wait(0.2)
	await key(KEY_D, false)
	check("walking off puts it away", close_up() == null)
	await stand(1240.0)
	await press(KEY_E)
	await wait(0.2)
	var paper := close_up()
	await picture("note_letter")
	await click(paper.position + paper.extent * paper.scale / 2.0)
	check("a long letter has more than one side", paper._part == 1)
	await press(KEY_E)
	check("the phone keeps all three, newest first", phone.notes.map(func(n: Array) -> String: return n[0]) == ["Letter about the water", "Receipt", "Sticky note"])
	await wait(0.1)
	await press(KEY_E)
	await press(KEY_ESCAPE)
	check("reading again adds nothing", phone.notes.size() == 3)
	for i in 4:
		phone.notes.append(["Old note %d" % i, "Text", "North hall", 1])
	var page := PhonePage.new(phone)
	check("the phone has a page for them", page.click(page.buttons()["Notes"].get_center()) == false and page.app == "Notes" and page.buttons().has("more") and page.buttons().has(4) and not page.buttons().has(5))
	page.click(page.buttons()["more"].get_center())
	check("older ones are on the next", page.buttons().has(5) and page.buttons().has(6))
	page.click(page.buttons()["more"].get_center())
	page.click(page.buttons()[0].get_center())
	check("one opens, and has sides too", page.message == 0 and page._parts() > 1)
	page.click(page.buttons()["home"].get_center())
	check("and back", page.message == -1 and page.app == "Notes")
	await until(is_ready)
	await press(KEY_TAB)
	await wait(0.3)
	var bag := game.bag_screen
	await click(bag.on_screen(bag.buttons()["Phone"].get_center()))
	await wait(0.2)
	var shown: PhonePage = bag.page
	if shown is PhonePage:
		await picture("phone_home")
		await click(bag.on_screen(shown.buttons()["Notes"].get_center()))
		await picture("phone_notes")
		await click(bag.on_screen(shown.buttons()[0].get_center()))
		await picture("phone_note")
		check("the same with the mouse", shown.app == "Notes" and shown.message == 0)
	bag.close()
	for thing in get_tree().get_nodes_in_group("interactables"):
		if thing is Note:
			thing.queue_free()
	await get_tree().process_frame


func _safe() -> void:
	var safe := Safe.new()
	safe.code = "4071"
	safe.holds = ["lockpick", "bandage"]
	add(safe, Vector2(1190, 270))
	await stand(1190.0)
	check("closed: no search, no kick", safe.searchable() == null and safe.second_prompt() == "" and safe.prompt() == "Enter a number")
	await press(KEY_E)
	await wait(0.2)
	var pad := close_up()
	heard.clear()
	for sign_on_it in ["4", "0", "7"]:
		await click(pad.position + pad.box(sign_on_it).get_center() * pad.scale)
	check("keys click quietly", pad.typed == "407" and heard == [0.05, 0.05, 0.05])
	await picture("safe_pad")
	await press(KEY_2)
	check("wrong: a beep, and it stays shut", heard[-1] == 0.3 and not safe.is_open)
	await until(func() -> bool: return pad.typed == "")
	for k: Key in [KEY_4, KEY_0, KEY_7, KEY_1]:
		await press(k)
	check("the number keys open it, and draw nothing from the pockets", safe.is_open and not game.throwing.is_aiming())
	check("then it can be searched", await until(func() -> bool: return game.bag_screen.searched() != null) and safe.inside.items[0].id == "lockpick")
	game.bag_screen.close()
	await wait(0.2)
	await picture("safe_open")
	await press(KEY_E)
	await wait(0.1)
	check("E searches it again", game.bag_screen.searched() != null)
	game.bag_screen.close()
	safe.queue_free()
	await get_tree().process_frame


func _side_door() -> void:
	game.needs.levels.rest = 1.0
	var door := SideDoor.new()
	door.visibility_layer = PixelRenderer.ART
	door.mark_at = Vector2(6, 200)
	door.reach = 46.0
	door.locked = true
	door.pins = 2
	add(door, Vector2(1240, 0))
	await stand(1200.0)
	check("a locked side door", door.prompt() == "Try the door" and door.second_prompt() == "Kick")
	await press(KEY_E)
	await wait(0.4)
	check("stays shut", door.amount == 0.0 and "Locked" in game.thought.text)
	game.inventory.pockets[1] = Item.new("lockpick")
	await press(KEY_E)
	await until(func() -> bool: return panel() and panel()._began)
	check("the pick opens it", await pick_pins(2) and not door.locked)
	await until(is_ready)
	await stand(1200.0)
	await press(KEY_E)
	check("then it is a door like any other", await until(func() -> bool: return door.amount == 1.0) and door.second_prompt() == "")
	door.queue_free()
	door = SideDoor.new()
	door.visibility_layer = PixelRenderer.ART
	door.mark_at = Vector2(6, 200)
	door.reach = 60.0
	door.locked = true
	add(door, Vector2(1240, 0))
	heard.clear()
	for i in 3:
		await stand(1200.0)
		await press(KEY_R)
		await until(func() -> bool: return heard.count(1.0) > i, 1.5)
	check("three kicks break it", door.broken and door.is_open and heard.count(1.0) == 3)
	door.queue_free()
	await until(is_ready)


func at_screen(where: Vector2) -> Vector2:
	var picture_of := game.computer._picture
	return picture_of.position + where * picture_of.size.x / DesktopScreen.SIZE.x


func push(id: Variant) -> void:
	var screen: LaptopScreen = game.computer._shown
	await click(at_screen(screen.buttons()[id].get_center()))
	await wait(0.05)


func reader(screen: LaptopScreen) -> DeskReader:
	return screen.desktop.top() as DeskReader


func _laptop() -> void:
	var laptop := Laptop.new()
	laptop.owner_name = "Ines Okafor"
	laptop.password = "Miso1989"
	laptop.hint = "Who purrs, and since when"
	laptop.mails = ["Dad|The safe|It is your mother's birthday, day first: 1204.\nDo not write it down again.", "Building|Water|Turned off on Tuesday. " + "Please fill some bottles. ".repeat(30)]
	laptop.files = ["Diary|Day 3. They sound like people until they do not."]
	add(laptop, Vector2(1240, 240))
	await stand(1240.0)
	await wait(0.3)
	await picture("laptop_room")
	await press(KEY_E)
	await wait(0.1)
	var screen: LaptopScreen = game.computer._shown
	check("E opens it, with a password", game.computer.visible and screen == laptop.screen and not screen.unlocked)
	await type("wrong")
	await enter()
	check("a wrong one is told", screen.message == "That is not it." and not screen.unlocked)
	await push("hint")
	check("the hint shows", screen.message == laptop.hint)
	await picture("laptop_lock")
	await type("miso1989")
	await enter()
	check("the right one opens it, small letters too", screen.unlocked)
	await push("Mail")
	await wait(0.1)
	await picture("laptop_mails")
	await push(0)
	check("a mail opens", reader(screen).item == 0 and "1204" in " ".join(reader(screen).body()))
	await picture("laptop_mail")
	await push("back")
	await push(1)
	await push("down")
	check("long ones can be scrolled", reader(screen).most() > 0 and reader(screen).scroll > 0)
	await push("Files")
	await push(0)
	check("files too, and no cameras here", screen.app == "Files" and reader(screen).item == 0 and not screen.buttons().has("Cameras"))
	await key(KEY_ESCAPE, true)
	await wait(0.1)
	check("Esc leaves", not game.computer.visible)
	await stand(1240.0)
	await press(KEY_E)
	check("it stays unlocked", game.computer.visible and screen.unlocked)
	game.level.set_power(false)
	await wait(0.2)
	check("no power: it runs on", game.computer.visible)
	laptop.battery = 0.0005
	check("until the battery is empty", await until(func() -> bool: return not game.computer.visible, 5.0))
	game.level.set_power(true)
	await wait(0.3)
	check("power charges it", laptop.battery > 0.0 and laptop.glow.switched_on)
	laptop.queue_free()
	await get_tree().process_frame


func _cameras() -> void:
	var there := game.place_called(Mimic.APARTMENT)
	var cams: Array[WallCamera] = []
	for spot: Array in [["Living room", 700.0], ["Front door", 1450.0]]:
		var cam := WallCamera.new()
		cam.camera_name = spot[0]
		cam.position = Vector2(spot[1], 130)
		there.add_child(cam)
		cams.append(cam)
	game.level.get_node("Camera1").free()
	var here := WallCamera.new()
	here.camera_name = "North hall"
	add(here, Vector2(1200, 130))
	var laptop := Laptop.new()
	laptop.owner_name = "kestrel"
	laptop.cameras = true
	laptop.camera_places = [Mimic.APARTMENT, Mimic.HALLWAY]
	add(laptop, Vector2(1240, 240))
	var seen := []
	laptop.watched.connect(func(cam: WallCamera, seconds: float) -> void: seen.append([cam, seconds]))
	await stand(1240.0)
	await press(KEY_E)
	await wait(0.1)
	var screen: LaptopScreen = game.computer._shown
	check("no password: open at once, and nothing runs yet", screen.unlocked and screen.feed == null)
	await push("Cameras")
	await wait(1.1)
	check("three cameras in two places", screen.feed.cameras.size() == 3 and screen.feed.camera == cams[0])
	check("who watches is told (%d times)" % seen.size(), seen.size() in [4, 5, 6] and seen[0][0] == cams[0] and seen[0][1] == 0.25)
	await picture("cam_room")
	var calm := _average()
	game.mimic.state = Mimic.State.ROAM
	game.mimic.place = Mimic.APARTMENT
	game.mimic.x = 1450.0
	await push(">")
	await wait(0.4)
	await picture("cam_mimic")
	check("the next one", screen.feed.camera == cams[1])
	var brightness := []
	for i in 30:
		await wait(0.06)
		brightness.append(_average())
	check("the picture never flashes (%.3f to %.3f)" % [brightness.min(), brightness.max()], brightness.max() - brightness.min() < 0.05 and calm > 0.01)
	cams[1].break_it(game)
	seen.clear()
	await wait(0.6)
	await picture("cam_dead")
	check("torn down: no picture, and nobody watches through it", cams[1].broken and seen.is_empty())
	await push(">")
	await wait(0.4)
	await picture("cam_hall")
	check("the one out here too", screen.feed.camera == here)
	await push("Mail")
	await wait(0.1)
	check("away from the page nothing runs", screen.feed == null)
	await push("Cameras")
	await key(KEY_ESCAPE, true)
	await wait(0.1)
	check("nor after Esc", screen.feed == null)
	game.mimic.leave()
	heard.clear()
	here.break_it(game)
	check("one in this place can be heard falling", heard == [0.7])
	await stand(1160.0)
	game.survivor.facing = 1.0
	await wait(0.5)
	await picture("cam_fallen")


## How bright the camera picture is on average.
func _average() -> float:
	var img: Image = (game.computer._shown as LaptopScreen).feed.picture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.resize(256, 256, Image.INTERPOLATE_BILINEAR) # a power of two, so that halving it is a true average
	for i in 8:
		img.shrink_x2()
	return img.get_pixel(0, 0).get_luminance()
