class_name DesktopScreen
extends Control
## The Norrvale work computer: starting up, the sign-in screen, and then its Desktop.
## Drawn at 480 by 270 with the game's own pixel font.

signal shut_down
## Somebody made the screen darker or brighter.
signal brightness_changed

enum Page { STARTING, SIGN_IN, SIGNING_IN, DESKTOP }

const SIZE := Vector2i(480, 270)
const PASSWORD := "40117"
const LONGEST := 14
const LOCK_AFTER := 5
const LOCK_SECONDS := 15.0

const NAME := "D. Marsh"
const JOB := "Claims Assistant"
## What the box under the password says after each wrong try.
const WRONG := [
	"That password is not right.",
	"Still not right.",
	"Not that one either. Try the hint.",
	"One more try before this computer locks.",
]
const HINT := "Hint: the slip in your jacket."
const LINES := [
	"No network. Last connected %d days ago.",
	"You have missed %d shifts in a row.",
	"Reminder: the building is closed today.",
]
const NOTICE := ["You are working offline.", "Norrvale has not answered for %d days.", "Only what is on this computer opens."]
## In place of the first line of NOTICE.
const ON_WIFI := "Building wifi only. No internet."
## Each is "From|Subject|Text".
const MAILS := [
	"Norrvale HR|Attendance|You have missed 5 shifts in a row. Please call your team lead before 9, or fill in form 12.\n\nThis message was sent automatically.",
	"Norrvale Claims|New kind of claim|From today, claims with \"it looked like my husband\" go into the folder Other. Do not call these people back. Do not pick up when they call you.",
	"Building|Water|Fill bottles while there is still pressure on the upper floors. Nobody can say how long the pumps will run.",
]
## Each is "Title|Text".
const FILES := [
	"Claim 40-2281|Lost: one front door. Cause: the insured opened it. She says her sister knocked and gave the right answers. The sister lives abroad.\n\nDecision: open.",
	"Shopping|Coffee. Batteries. Something that keeps. Call Mum.",
]

const INK := Color("0b0c10")
const PANEL := Color("191c22")
## A row or a box on a panel.
const SHEET := Color("23272f")
const LINE := Color("3d434c")
const PALE := Color("e6e5df")
const DIM := Color("aab0b4")
const TEAL := Color("4f8a8c")
const BRIGHT := Color("8fc0bd")
const ORANGE := Color("d99a4e")
const RED := Color("d0755a")

const FIELD := Rect2(178, 158, 108, 15)
const SIGN_IN := Rect2(289, 158, 15, 15)
const HINT_LINK := Rect2(178, 192, 74, 11)
const OFF_BUTTON := Rect2(408, 251, 66, 13)

var game: Game
var clock: DayClock
var pointer := Vector2.ZERO
var page := Page.SIGN_IN
var typed := ""
var message := ""
var _wrong := 0
var _locked := 0.0
var _shake := 0.0
var _time := 0.0
var _font: FontFile = preload("res://art/pixel_font.fnt")
var desktop := Desktop.new(self)
## The numbers of the sensors and cameras it is connected to, and whether it stays silent about them. See Gadgets.
var links := {tags = [], quiet = false}
## Which of Programs it has.
var installed: Array = []


func _init() -> void:
	size = SIZE
	_install()


func _install() -> void:
	desktop.add(DeskReader.new("Mail", 0, func() -> Array: return as_mails(MAILS)))
	desktop.add(DeskReader.new("Files", 1, func() -> Array: return as_files(FILES)))
	_install_common()


## What every computer has.
func _install_common() -> void:
	desktop.add(DeskNews.new())
	desktop.add(DeskResidents.new())
	desktop.add(DeskLanding.new())
	desktop.add(DeskBoard.new())
	desktop.add(DeskNotes.new())
	desktop.add(DeskCalendar.new())
	desktop.add(DeskPatience.new())
	desktop.add(DeskSettings.new())
	desktop.add(DeskDevices.new())
	desktop.add(DeskDrive.new())


func has_program(id: String) -> bool:
	return id in installed


## Puts one of Programs on it, for good. Once it knows its game.
func install(id: String) -> void:
	if Programs.exists(id) and not has_program(id):
		installed.append(id)
		desktop.add(Programs.make(id, game))


static func as_mails(lines: Array) -> Array:
	return lines.map(func(one: String) -> Dictionary: return {by = one.get_slice("|", 0), title = one.get_slice("|", 1), text = one.get_slice("|", 2)})


static func as_files(lines: Array) -> Array:
	return lines.map(func(one: String) -> Dictionary: return {title = one.get_slice("|", 0), text = one.get_slice("|", 1)})


## Nobody looks at it any more.
func on_left() -> void:
	desktop.on_left()


func start_up() -> void:
	typed = ""
	message = ""
	desktop.close_all()
	_go(Page.STARTING)


func is_signed_in() -> bool:
	return page == Page.DESKTOP


func owner_words() -> String:
	return NAME


## How full its battery is, or below 0 if it has none.
func battery() -> float:
	return -1.0


## The ways out of the desktop: what they are called here, by name.
func ways_out() -> Dictionary:
	return {"out": "Sign out", "off": "Shut down"}


func leave(how: String) -> void:
	desktop.close_all()
	if how == "off":
		shut_down.emit()
	else:
		_go(Page.SIGN_IN)


## The building's own wifi reaches this computer. There is no way out of the building any more, see Board.
func is_online() -> bool:
	return game != null and game.board.is_online()


func network_words() -> String:
	return "Building wifi, no internet" if is_online() else "Offline for %d days" % days_offline()


## The network went down five days before the game begins.
func days_offline() -> int:
	return 5 + clock.day


## What Settings says about this computer: what, and its value.
func about() -> Array:
	return [["Signed in", NAME], ["Company", "Norrvale Mutual"], ["Network", network_words()], ["Updates", "%d waiting" % (3 + days_offline())]]


func time_words() -> String:
	return "%02d:%02d" % [int(clock.hour), int(fmod(clock.hour, 1.0) * 60.0)]


func _process(delta: float) -> void:
	_time += delta
	_shake = maxf(0.0, _shake - delta)
	if _locked > 0.0:
		_locked = maxf(0.0, _locked - delta)
		if _locked == 0.0:
			_wrong = 0
			message = ""
	if page == Page.STARTING and _time > 2.6:
		_go(Page.SIGN_IN)
	elif page == Page.SIGNING_IN and _time > 2.2:
		_go(Page.DESKTOP)
		desktop.tell([ON_WIFI if is_online() else NOTICE[0], NOTICE[1] % days_offline(), NOTICE[2]])
	if is_signed_in():
		desktop.process(delta)
	queue_redraw()


func key(event: InputEventKey) -> void:
	match page:
		Page.SIGN_IN:
			if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
				_try_password()
			elif event.keycode == KEY_BACKSPACE:
				typed = typed.left(-1)
			elif event.unicode >= 33 and event.unicode < 127 and typed.length() < LONGEST and _locked <= 0.0:
				typed += char(event.unicode)
		Page.DESKTOP: desktop.key(event)


func click() -> void:
	if page == Page.SIGN_IN:
		if SIGN_IN.has_point(pointer):
			_try_password()
		elif HINT_LINK.has_point(pointer) and _locked <= 0.0:
			message = HINT
		elif OFF_BUTTON.has_point(pointer):
			shut_down.emit()
	elif is_signed_in():
		desktop.click()


func release() -> void:
	desktop.release()


func wheel(step: int) -> void:
	if is_signed_in():
		desktop.wheel(step)


## Everything that can be clicked right now, and where.
func buttons() -> Dictionary:
	if is_signed_in():
		return desktop.buttons()
	return {"go": SIGN_IN, "hint": HINT_LINK, "off": OFF_BUTTON} if page == Page.SIGN_IN else {}


func _try_password() -> void:
	if _locked > 0.0:
		return
	if typed == "":
		message = "Type your password first."
	elif typed == PASSWORD:
		_wrong = 0
		message = ""
		_go(Page.SIGNING_IN)
	else:
		_wrong += 1
		_shake = 0.35
		if _wrong >= LOCK_AFTER:
			_locked = LOCK_SECONDS
		else:
			message = WRONG[_wrong - 1]
	typed = ""


func _go(to: Page) -> void:
	page = to
	_time = 0.0


func _draw() -> void:
	if clock == null:
		return
	if page == Page.STARTING:
		draw_rect(Rect2(Vector2.ZERO, size), INK)
		if _time > 0.4:
			_logo(Vector2(240, 111), 2)
			_middle("NORRVALE", 240, 135, PALE, 2)
			_middle("Mutual Insurance", 240, 155, DIM)
			draw_rect(Rect2(200, 179, 80, 3), PANEL)
			draw_rect(Rect2(200, 179, roundf(80.0 * clampf((_time - 0.6) / 1.7, 0.0, 1.0)), 3), TEAL)
		return
	desktop.draw_paper(Rect2(Vector2.ZERO, size))
	if page == Page.DESKTOP:
		desktop.draw()
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.06, 0.3))
		if page == Page.SIGN_IN:
			_draw_sign_in()
		else:
			_portrait(Vector2(240, 117))
			_middle(NAME, 240, 145, PALE)
			_middle("Signing in" + ".".repeat(int(_time * 3.0) % 4), 240, 163, DIM)
	_draw_dark()
	_draw_pointer()


## A screen that was turned down.
func _draw_dark() -> void:
	if desktop.is_dark:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45))


func _draw_sign_in() -> void:
	_logo(Vector2(13, 13), 1)
	_text("Norrvale", Vector2(24, 9), DIM)
	_middle(time_words(), 240, 36, PALE, 4)

	_portrait(Vector2(240, 111))
	_middle(NAME, 240, 136, PALE)
	_middle(JOB, 240, 146, DIM)
	_draw_field(_locked > 0.0)
	for i in 4: # arrow
		draw_rect(Rect2(SIGN_IN.position + Vector2(7 + mini(i, 3), 4 + i), Vector2(1, 7 - i * 2)), PALE)
	draw_rect(Rect2(SIGN_IN.position + Vector2(4, 7), Vector2(4, 1)), PALE)

	if _locked > 0.0:
		_middle("Too many tries. Wait %d seconds." % ceili(_locked), 240, 178, ORANGE)
	elif message != "":
		_middle(message, 240, 178, BRIGHT if message == HINT else ORANGE)
	_text("Password hint", HINT_LINK.position + Vector2(0, 1), PALE if HINT_LINK.has_point(pointer) else BRIGHT)

	var line: String = LINES[int(Time.get_ticks_msec() / 6000.0) % LINES.size()]
	if "%d" in line:
		line = line % (days_offline() - (0 if "Last" in line else 1))
	draw_rect(Rect2(6, 251, 396, 13), Color(INK, 0.7))
	draw_rect(Rect2(6, 251, 2, 13), ORANGE)
	_text(line, Vector2(13, 254), DIM)
	_button(OFF_BUTTON, "Shut down", LINE)


## Where the password goes, with a dot for every letter, and the button beside it.
func _draw_field(locked := false) -> void:
	var nudge := Vector2(roundf(sin(_shake * 18.0) * 2.0), 0) if _shake > 0.0 else Vector2.ZERO
	var field := Rect2(FIELD.position + nudge, FIELD.size)
	draw_rect(field, INK)
	draw_rect(Rect2(field.position + Vector2(0, field.size.y - 1), Vector2(field.size.x, 1)), RED if _shake > 0.0 else TEAL)
	if locked:
		_text("Locked", field.position + Vector2(5, 4), LINE)
	elif typed == "":
		_text("Password", field.position + Vector2(8, 4), LINE)
	for i in typed.length():
		draw_rect(Rect2(field.position + Vector2(6 + i * 7, 6), Vector2(3, 3)), PALE)
	if not locked and fmod(_time, 1.0) >= 0.5:
		draw_rect(Rect2(field.position + Vector2(5 + typed.length() * 7, 3), Vector2(1, 9)), PALE)
	_button(SIGN_IN, "", TEAL)


func _button(area: Rect2, words: String, color: Color) -> void:
	draw_rect(area, color.lightened(0.18) if area.has_point(pointer) else color)
	draw_rect(Rect2(area.position + Vector2(0, area.size.y - 1), Vector2(area.size.x, 1)), color.darkened(0.35))
	_middle(words, area.get_center().x, area.position.y + 3, PALE)


## Two hills in a square: the company mark.
func _logo(at: Vector2, zoom: int) -> void:
	draw_rect(Rect2(at - Vector2(6, 6) * zoom, Vector2(12, 12) * zoom), TEAL)
	for i in 5:
		draw_rect(Rect2(at + Vector2(-5 + i, 4 - i) * zoom, Vector2(9 - i * 2, 1) * zoom), PALE)
	for i in 3:
		draw_rect(Rect2(at + Vector2(1 + i, 4 - i) * zoom, Vector2(5 - i * 2, 1) * zoom), BRIGHT)


## The photo on the account, the same as on the ID.
func _portrait(at: Vector2) -> void:
	draw_rect(Rect2(at - Vector2(17, 22), Vector2(34, 42)), TEAL)
	draw_texture(IdCard.photo() if Careers.chosen == Careers.DEFAULT else Wardrobe.photo(Careers.DEFAULT, false, {}), at - Vector2(16, 21))


func _draw_pointer() -> void:
	for i in 11:
		var wide := i + 1 if i < 8 else 11 - i
		draw_rect(Rect2(pointer + Vector2(-1, i - 1), Vector2(wide + 2, 1)), INK)
	for i in 9:
		draw_rect(Rect2(pointer + Vector2(0, i), Vector2(i + 1 if i < 7 else 9 - i, 1)), PALE)


func _text(words: String, at: Vector2, color: Color, zoom := 1) -> void:
	draw_set_transform(at.round(), 0.0, Vector2.ONE * zoom)
	draw_string(_font, Vector2(0, 7), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)
	draw_set_transform(Vector2.ZERO)


func _middle(words: String, x: float, y: float, color: Color, zoom := 1) -> void:
	var wide := _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x * zoom
	_text(words, Vector2(x - wide / 2.0, y), color, zoom)


# --- saved games --------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {signed_in = is_signed_in(), read = desktop.read.duplicate(), links = links.duplicate(true), installed = installed.duplicate(), desktop = desktop.to_save()}


func from_save(kept: Dictionary) -> void:
	page = Page.DESKTOP if kept.get("signed_in", false) else Page.SIGN_IN
	desktop.read = kept.get("read", {})
	links = kept.get("links", links)
	for id: String in kept.get("installed", []):
		install(id)
	desktop.from_save(kept.get("desktop", {}))
