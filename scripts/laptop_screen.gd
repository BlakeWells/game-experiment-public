class_name LaptopScreen
extends DesktopScreen
## What a laptop shows: a password if it has one, then its Desktop with mail, files and, for some, the cameras of the
## building.

var laptop: Laptop
var unlocked := false
## The program in front. Setting it opens that one.
var app: String:
	get:
		return desktop.top().title if desktop.top() else ""
	set(title):
		desktop.start(desktop.called(title))
var feed: CameraPicture:
	get:
		var cameras := desktop.top() as DeskCameras
		if cameras == null:
			cameras = desktop.called("Cameras") as DeskCameras
		return cameras.feed if cameras else null


func setup(of: Laptop, for_game: Game) -> void:
	laptop = of
	game = for_game
	desktop.paper = absi(laptop.owner_name.hash()) % Desktop.PAPERS.size()
	desktop.add(DeskReader.new("Mail", 0, func() -> Array: return as_mails(Array(laptop.mails))))
	desktop.add(DeskReader.new("Files", 1, func() -> Array: return as_files(Array(laptop.files))))
	if laptop.cameras:
		desktop.add(DeskCameras.new(laptop, game))
	_install_common()
	for id in laptop.installed:
		install(id)


## Only once it is known whose it is.
func _install() -> void:
	pass


func opened() -> void:
	typed = ""
	message = ""
	if laptop.password == "":
		unlocked = true


func is_signed_in() -> bool:
	return unlocked


func owner_words() -> String:
	return laptop.owner_name


func battery() -> float:
	return -1.0 if laptop.needs_power else laptop.battery


func ways_out() -> Dictionary:
	return {"out": "Lock", "off": "Close it"} if laptop.password else {"off": "Close it"}


func leave(how: String) -> void:
	if how == "off":
		shut_down.emit()
	else:
		desktop.close_all()
		unlocked = false


func about() -> Array:
	return [["Belongs to", laptop.owner_name], ["Battery", "None" if laptop.needs_power else "%d%%" % ceili(laptop.battery * 100.0)], ["Network", network_words()]]


func _process(delta: float) -> void:
	_time += delta
	_shake = maxf(0.0, _shake - delta)
	if unlocked:
		desktop.process(delta)
	queue_redraw()


func buttons() -> Dictionary:
	if unlocked:
		return desktop.buttons()
	return {"go": SIGN_IN, "hint": HINT_LINK} if laptop.hint != "" else {"go": SIGN_IN}


func click() -> void:
	if unlocked:
		desktop.click()
	elif SIGN_IN.has_point(pointer):
		_try_password()
	elif laptop.hint != "" and HINT_LINK.has_point(pointer):
		message = laptop.hint


func key(event: InputEventKey) -> void:
	if unlocked:
		desktop.key(event)
	elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
		_try_password()
	elif event.keycode == KEY_BACKSPACE:
		typed = typed.left(-1)
	elif event.unicode >= 33 and event.unicode < 127 and typed.length() < LONGEST:
		typed += char(event.unicode)


func _try_password() -> void:
	if typed.to_lower() == laptop.password.to_lower():
		unlocked = true
		message = ""
	elif typed == "":
		message = "Type the password first."
	else:
		message = "That is not it."
		_shake = 0.35
	typed = ""


func _draw() -> void:
	if clock == null or laptop == null:
		return
	desktop.draw_paper(Rect2(Vector2.ZERO, size))
	if unlocked:
		desktop.draw()
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.06, 0.3))
		_draw_lock()
	_draw_dark()
	_draw_pointer()


func _draw_lock() -> void:
	_middle(time_words(), 240, 36, PALE, 4)
	_middle(laptop.owner_name, 240, 128, PALE, 2)
	_draw_field()
	_middle(">", SIGN_IN.get_center().x, SIGN_IN.position.y + 4.0, PALE)
	if message != "":
		_middle(message, 240, 178, BRIGHT if message == laptop.hint else ORANGE)
	if laptop.hint != "":
		_text("Password hint", HINT_LINK.position + Vector2(0, 1), PALE if HINT_LINK.has_point(pointer) else BRIGHT)


func to_save() -> Dictionary:
	return {unlocked = unlocked, read = desktop.read.duplicate(), links = links.duplicate(true), installed = installed.duplicate(), desktop = desktop.to_save()}


func from_save(kept: Dictionary) -> void:
	unlocked = kept.get("unlocked", false)
	desktop.read = kept.get("read", {})
	links = kept.get("links", links)
	for id: String in kept.get("installed", []):
		install(id)
	desktop.from_save(kept.get("desktop", {}))
