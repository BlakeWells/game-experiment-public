class_name Speech
extends Control
## Everything that is said aloud, by anybody but the survivor's own head. `game.speech` works out what of it reaches the
## survivor: distance, corners, stairs and doors swallow words, and from far away only a murmur is left. What was heard
## shows in small boxes at the top, the newest above the older ones, in the colour of whoever spoke. A thin line goes from it
## to a speaker in sight. Of all others only the side shows from which it came. Voices from further off get no box, only a
## small line below, one for each direction, see `is_far`.
##
## How loud a line is follows from the line and from whoever says it, see Voice, and it is a real noise: others hear it, and
## the mimic. `loud` only has to be passed for whispering (LOW) or for shouting without a "!" (SHOUT).
##
## `say(line, person)` for somebody who stands somewhere, `say_from(line, place, x, ...)` for a voice without a body, such as
## an intercom or a knock at the door, `exchange([[person, line], ...])` for several people one after the other, and
## `note(...)` for what is shown elsewhere and only belongs into the list on the phone (see HeardPage).
##
## Nothing here may give away more than ears do: a voice through a door or a radio never gets a name or the colour of a
## person, because other things talk there too.

## What a line is from: {who, name, words, color, source, how, place, x, side, floor, seen, left, day, hour, at, lasts}
class Heard:
	extends RefCounted
	## A Person, or the mimic while it looks like one.
	var person: Node2D
	var name := ""
	var words := ""
	var color := INK
	## "behind the door", "intercom", "floor below"...
	var source := ""
	## Where it comes from in the place where the survivor heard it.
	var place := ""
	var x := 0.0
	## 0 for the same floor, 1 for above, -1 for below.
	var floor_off := 0
	## Out of another place or a device: then the door, the stairs or the device it comes out of is known.
	var is_way := false
	## Said by the survivor: nothing has to point there.
	var is_mine := false
	## From far away or out of another place: a small line instead of a box.
	var is_far := false
	var left := 1.0
	## How loud whoever speaks is, one of Loudness.Kind. 0 when there is nothing to show.
	var kind := 0
	var day := 1
	var hour := 0.0
	var room := ""
	## In real seconds, and for how many of them it is fresh.
	var at := 0.0
	var lasts := 3.0
	## Until when there was time to read it, after all that was said before it.
	var read_by := 0.0
	var top := 0.0
	var tall := 0.0
	var ink := 0.0

	func to_save() -> Array:
		return [name, words, color.to_html(false), source, day, hour, room]

	static func from(kept: Array) -> Heard:
		var one := Heard.new()
		one.name = kept[0]
		one.words = kept[1]
		one.color = Color(kept[2])
		one.source = kept[3]
		one.day = int(kept[4])
		one.hour = float(kept[5])
		one.room = kept[6]
		one.at = -INF
		return one


enum How {VOICE, DOOR, RADIO}

const INK := BagScreen.INK
const DIM := BagScreen.DIM
## How loud people talk and shout. A corridor carries talking about 540 pixels until words get lost.
const LOW := 0.55
const TALK := 0.9
const SHOUT := 1.7
## What has to be left of it for every word, for some of them, and for a murmur.
const UNDERSTOOD := 0.3
const SOME := 0.14
const MURMUR := 0.08
const MURMURS_EVERY := 9.0
const THROUGH_DOOR := 0.5
const SHOWER := 0.5
const AT_DOOR := 110.0

## How wide the boxes are: as much as fits between the lines at the left edge and the watch.
const WIDE := Vector2(196.0, 250.0)
const BESIDE := 210.0
const ROW := 11.0
const TOP := 8.0
const GAP := 2.0
## All of them together take at most this share of the height. A box stays whole until there was time to read it: so many
## seconds and more for each letter, but never longer than the last number.
const TALLEST := 0.4
const READS := 3.0
const READS_LETTER := 0.07
const READS_MOST := 30.0
const MOST := 8
## The key that opens the list, and how long the words of a short line fade at its end.
const KEY := KEY_L
const FADES_OUT := 26.0
const HANDLE := Vector2(26, 11)
## Read ones below the newest, for how many seconds, how old anything may be, and seconds of silence until all of it goes away.
const OLDER := 1
const LINGERS := 8.0
const OLDEST := 240.0
const STAYS := 9.0
## The survivor knows what they said themselves: seconds for that, and more for each letter.
const MINE := 1.5
const MINE_LETTER := 0.04
## What is left of a voice at most when it counts as further off, and how many small lines there are.
const FAR := 0.6
const MOST_FAR := 2
## So many lines are kept for the phone.
const KEEPS := 240
## Seconds an exchange waits after a line, and for each letter.
const BREATH := 0.9
const LETTER := 0.045
const HEAD := 74.0
## The corner with the watch, which a line goes around: how far right of the boxes it begins, and where it ends.
const UNTIL_CORNER := 50.0
const BELOW_CORNER := 62.0

const COLORS := {"james": Color("b3c07c"), "conner": Color("7fb0dc"), "private_1": Color("9cc4c9"), "private_2": Color("8fa3d6"), "pilot": Color("e0ab62")}
const PEOPLE := [Color("d99a8b"), Color("8fc7b8"), Color("c9a3d6"), Color("d6c27a"), Color("9fb4e6"), Color("d79fbf")]
## Voices without a face, in the order in which they are heard.
const VOICES := [Color("c9b896"), Color("a4b8c8"), Color("bcaac6")]
const RADIO := Color("8fd0a0")
const DOOR := Color("c9b896")

## Oldest first.
var history: Array[Heard] = []
## The last line that was heard, as it was understood, for whoever wants to check it.
var last := ""
var _game: Game
var _now := 0.0
var _shown: Array[Heard] = []
## The small lines, oldest first, never two from the same direction.
var _far: Array[Heard] = []
var _strangers := {}
var _murmured := {}
var _exchanges := []
var _small_talk := SmallTalk.new()
## All that was said lately, when it is open.
var list := SaidList.new()
## The player wants to see none of it. Only the handle is left.
var is_off := false
var _wide := WIDE.x
## The handle below the boxes, and how many lines had no space.
var _handle := Rect2()
var _hidden := 0
var _took_click := false


func setup(game: Game) -> void:
	_game = game
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## The names of sets that only pass on what somebody says elsewhere.
const REPEATS := ["Radio", "Desk radio", "Police radio", "Military radio", "Pocket radio"]


# --- saying something -----------------------------------------------------------------------------------------------

## Somebody says it where they stand. Quotation marks around it may stay.
func say(line: String, person: Person, loud := TALK) -> void:
	if person == null or not person.is_out():
		return
	var how := speak_up(line, person, loud)
	_hear(line, person.place, person.x, maxf(Voice.REACH[how], loud if loud > SHOUT else 0.0), How.VOICE, "", person, "", how)


## Only the noise of it, for words that show elsewhere. Returns how loud it was.
func speak_up(line: String, person: Person, loud := TALK) -> Loudness.Kind:
	var how := Voice.kind(line, person, loud)
	_game.alife.noise(person.place, person.x, Voice.NOISE[how], person, false, "voice")
	_game.records.heard_from(person, line, how)
	_game.alife.overhears.places(person, line, how)
	var in_its_face: bool = person.place == _game.mimic.place and person is Soldier and person.is_in_fight() # there words tell it nothing new
	if person._is_heard_by_mimic() and not in_its_face:
		_game.mimic.hear_people(person.place, person.x, Voice.NOISE[how], person.id_of())
	return how


## A voice without somebody to look at. `called` is what the survivor would call it, not who it is.
func say_from(line: String, place: String, x: float, loud := TALK, how := How.VOICE, called := "") -> void:
	if not called in REPEATS: # a line of somebody else, out of a set
		_game.records.heard_from(null, line, Loudness.Kind.NORMAL, place, x, called if called else ["A voice", "At the door", "Intercom"][how])
	if how == How.RADIO and called: # the intercom has a line of its own, and no static
		_game.sounds.air(how_long(line), place, _game, x)
	_hear(line, place, x, loud, how, called, null)


## Something that looks like a person says it. In sight it shows as any stranger would, `alias` only picks the colour.
func say_as(line: String, body: Node2D, alias: String, loud := TALK) -> void:
	var how := Voice.kind(line, null, loud)
	_game.alife.noise(body.place, body.x, Voice.NOISE[how], null, false, "voice")
	_game.records.heard_from(body, line, how)
	_hear(line, body.place, body.x, Voice.REACH[how], How.VOICE, "", body, alias, how)


## Several people one after the other: [[person, line], ...]. It breaks off when one of them has something else to do.
func exchange(lines: Array, loud := TALK) -> void:
	if lines and not lines.any(func(one: Array) -> bool: return is_in_exchange(one[0])):
		_exchanges.append({lines = lines.duplicate(), wait = 0.0, loud = loud, people = lines.map(func(one: Array) -> Person: return one[0])})


## They stop talking about whatever it was.
func breaks_off(person: Person) -> void:
	_exchanges = _exchanges.filter(func(one: Dictionary) -> bool: return not person in one.people)


func is_in_exchange(person: Person) -> bool:
	return _exchanges.any(func(one: Dictionary) -> bool: return person in one.people) or _game.alife != null and _game.alife.important.is_speaking(person)


## The survivor's own words, outside of a conversation.
func say_mine(words: String) -> void:
	_game.records.heard_from(_game.survivor, words)
	var one := _new("You", words, INK, "")
	one.is_mine = true
	one.place = _game.level.scene_file_path
	one.x = _game.survivor.world_x
	last = words
	_keep(one)
	_show(one)


## What I heard them say last, when that was no longer ago than so many seconds, or "".
func last_of(person: Person, seconds: float) -> String:
	for i in range(history.size() - 1, -1, -1):
		var one: Heard = history[i]
		if _now - one.at > seconds:
			break
		if one.person == person:
			return one.words
	return ""


## Only for the list on the phone.
func note(called: String, words: String, color := INK, source := "") -> void:
	var one := _new(called, words, color, source)
	_keep(one)


static func plain(line: String) -> String:
	return line.substr(1, line.length() - 2) if line.length() > 1 and line.begins_with("\"") and line.ends_with("\"") else line


static func color_of(person: Person) -> Color:
	if _is_soldier(person) and COLORS.has(person.look): # also one that only looks like him
		return COLORS[person.look]
	return tint(person.called)


static func tint(called: String) -> Color:
	return PEOPLE[absi(hash(called)) % PEOPLE.size()]


## Who calls out is heard further away.
static func loud_of(line: String) -> float:
	return SHOUT if "!" in line else TALK


static func how_long(words: String) -> float:
	return BREATH + 1.2 + words.length() * LETTER


# --- hearing it -----------------------------------------------------------------------------------------------------

## What is left of a sound at the survivor's ears, and where in this place it comes from.
func reaches(place: String, x: float, loud: float) -> Array:
	var here := _game.level.scene_file_path
	if not place == here and not (_game.building.knows(place) and _game.building.knows(here)):
		return [0.0, x]
	var got := _game.building.carry(place, x, loud, here, _game.survivor.world_x)
	var left: float = got[0]
	for door: SideDoor in Senses.doors_between(_game, here, got[1], _game.survivor.world_x):
		left *= THROUGH_DOOR
	return [left - _game.covered * 0.5 - (SHOWER if _game.washing else 0.0), got[1]]


func _hear(line: String, place: String, x: float, loud: float, how: How, called: String, person: Node2D, alias := "", kind := 0) -> void:
	if _game.watching_someone() or _game.level == null or _game.fade.color.a > 0.95:
		return
	var here := _game.level.scene_file_path
	if how == How.VOICE and _is_at_door(place, x): # whoever it is, they speak up, and they are only a voice
		how = How.DOOR
		loud = SHOUT
	var got := reaches(place, x, loud)
	if got[0] < MURMUR:
		return
	var words := plain(line)
	if got[0] < UNDERSTOOD:
		var share := inverse_lerp(SOME, UNDERSTOOD, got[0])
		words = with_gaps(words, share) if share > 0.0 else cry(words)
	if words == "":
		if _now - _murmured.get(place, -INF) < MURMURS_EVERY:
			return
		_murmured[place] = _now
		words = "..."
	var seen := person != null and place == here and is_seen(person)
	var one := _new("", words, INK, "")
	one.person = person
	one.place = here
	one.x = got[1]
	one.left = got[0]
	one.is_way = place != here or how != How.VOICE
	one.floor_off = signi(_game.building.floor_of(place) - _game.building.floor_of(here)) if place != here else 0
	one.source = _source(place, how, got[0], seen)
	one.is_far = how == How.VOICE and (place != here or not seen and got[0] <= FAR)
	one.kind = Loudness.Kind.LOUD if how == How.DOOR else kind # one voice at a door is like the other
	if how == How.RADIO:
		one.name = called if called else "Intercom"
		one.color = RADIO
	elif how == How.DOOR:
		one.name = called if called else "At the door"
		one.color = DOOR
	elif called:
		one.name = called
		one.color = _color_of_stranger(called)
	elif place == here and (seen or knows(person)) and got[0] >= UNDERSTOOD:
		one.name = person.called if knows(person) else Names.describe(person)
		one.color = tint(alias) if alias else color_of(person)
	else:
		one.color = _color_of_stranger(person)
		one.name = "A voice" if one.color == VOICES[0] else "Another voice"
	last = words
	if how == How.VOICE and place == here and got[0] >= UNDERSTOOD and person is Person:
		FollowUp.heard(_game, person, words)
	_keep(one)
	_show(one)


## Right outside the front door of the apartment that the survivor is in.
func _is_at_door(place: String, x: float) -> bool:
	var room: Array = Building.ROOMS.get(Building.short(_game.level.scene_file_path), [])
	return room != [] and place == Building.place(room[1]) and absf(x - float(room[2])) < AT_DOOR


func _new(called: String, words: String, color: Color, source: String) -> Heard:
	var one := Heard.new()
	one.name = called
	one.words = words
	one.color = color
	one.source = source
	one.day = _game.clock.day
	one.hour = _game.clock.hour
	one.room = _game.level.place_name if _game.level else ""
	one.at = _now
	one.lasts = how_long(words)
	one.top = -20.0
	return one


## One can only read one line after the other. What the survivor said does not have to be read.
func _show(one: Heard) -> void:
	if one.is_far:
		_show_far(one)
		return
	var from := _now
	for other in _shown:
		if not other.is_mine:
			from = maxf(from, other.read_by)
	one.read_by = minf(from + READS + one.words.length() * READS_LETTER, _now + READS_MOST)
	if one.is_mine:
		one.read_by = _now + MINE + one.words.length() * MINE_LETTER
	_shown.append(one)


## The next words from the same direction take the place of the last ones. A murmur takes nobody's place.
func _show_far(one: Heard) -> void:
	one.read_by = _now + READS + one.words.length() * READS_LETTER
	for other in _far:
		if side_of(other) == side_of(one) and other.source == one.source:
			if one.words == "..." and is_unread(other):
				return
			one.top = other.top
			one.ink = other.ink
			_far[_far.find(other)] = one
			return
	_far.append(one)
	if _far.size() > MOST_FAR:
		_far.pop_front()


func _keep(one: Heard) -> void:
	history.append(one)
	_game.findings.hears(one.words, one.name)
	if history.size() > KEEPS:
		history.pop_front()


static func _is_soldier(person: Node2D) -> bool:
	return person is Soldier and not person is Folk or person is TurnedSoldier


## Whoever told their name. Their voice is known as well.
func knows(person: Node2D) -> bool:
	return person is Person and Names.knows(person)


## In view, with some light on them or close enough.
func is_seen(person: Node2D) -> bool:
	if not person.is_shown() or _game.sight.visible_at(person.x) < 0.5:
		return false
	var at := _game.screen.to_screen(Vector2(person.x, 200.0)).x
	return at > 0.0 and at < _game.size.x and (absf(person.x - _game.survivor.world_x) < 120.0 or _game.goggles.strength > 0.5 or _game.is_lit_at(Vector2(person.x, 190.0)))


## Two voices in the dark can be told apart, and nothing more. After a while without a word it starts again.
func _color_of_stranger(who: Variant) -> Color:
	for other: Variant in _strangers.keys():
		if _now - _strangers[other][1] > OLDEST:
			_strangers.erase(other)
	if not _strangers.has(who):
		var used := _strangers.values().map(func(it: Array) -> int: return it[0])
		var free := range(VOICES.size()).filter(func(i: int) -> bool: return not i in used)
		_strangers[who] = [free[0] if free else _strangers.size() % VOICES.size(), _now]
	_strangers[who][1] = _now
	return VOICES[_strangers[who][0]]


func _source(place: String, how: How, left: float, seen: bool) -> String:
	var here := _game.level.scene_file_path
	if how != How.VOICE: # the name says it
		return ""
	if place != here:
		var off := _game.building.floor_of(place) - _game.building.floor_of(here)
		if off != 0:
			return "from above" if off > 0 else "from below"
		return "round the corner" if _game.building.is_hall(place) and _game.building.is_hall(here) else "through a door"
	return "" if seen else ("in the dark" if left > FAR else "further off")


## One word that somebody calls out first, "Contact!", gets through when nothing else does.
static func cry(line: String) -> String:
	var first := line.get_slice(" ", 0)
	return first + " ..." if first.ends_with("!") and " " in line else ""


## The words that are lost on the way are always the same ones for the same line.
static func with_gaps(line: String, share: float) -> String:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(line)
	var got := PackedStringArray()
	var any := false
	var called := cry(line) != ""
	for word in line.split(" ", false):
		if dice.randf() < share or called and got.is_empty():
			got.append(word)
			any = true
		elif got.is_empty() or got[-1] != "...":
			got.append("...")
	return " ".join(got) if any else ""


# --- every frame ----------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_now += delta
	_go_on(delta)
	_small_talk.update(_game, delta)
	_shown = _shown.filter(func(one: Heard) -> bool: return _now - one.at < OLDEST and not (_is_over(one) and one.ink <= 0.0))
	_far = _far.filter(func(one: Heard) -> bool: return is_unread(one) or one.ink > 0.0 and visible)
	while _shown.size() > MOST:
		_shown.pop_front()
	visible = not (_game.watching_someone() or _game.computer.visible or _game.is_at_start() or history.is_empty())
	if not visible:
		list.is_open = false
		return
	var room := (_game.size / BagScreen.zoom_for(_game.size)).floor()
	_wide = floorf(maxf(1.0, clampf(room.x - BESIDE * 2.0, minf(WIDE.x, room.x - 16.0), WIDE.y)))
	if list.is_open:
		if _game._is_looking_after_things():
			list.is_open = false
		else:
			list.lay_out(room, history)
	if list.is_open != (get_index() > _game.label.get_index()): # the open list lies on top of the label, the boxes below it
		get_parent().move_child(self, _game.label.get_index())
	_lay_out(room, delta)
	queue_redraw()


## Not enough time so far for all of its words.
func is_unread(one: Heard) -> bool:
	return _now < one.read_by


## Read, and nothing more to do with it: the survivor's own words, all but the last ones, and those only for a while.
func _is_over(one: Heard) -> bool:
	if one.is_mine:
		return not is_unread(one)
	var newer := _shown.size() - 1 - _shown.find(one)
	return newer > 0 and _now > one.read_by + (LINGERS if newer <= OLDER else 0.0)


## From the newest down, as long as there is space. Whatever was read is a single line. The small lines come below.
func _lay_out(room: Vector2, delta: float) -> void:
	var still := _now - maxf(_shown[-1].at + _shown[-1].lasts, _shown[-1].read_by) if _shown else INF
	if _shown and Conversation.current(_game) and not is_talking_now(_shown[-1]) and not is_unread(_shown[-1]): # that box is enough
		still = maxf(still, STAYS)
	var most := maxf(room.y * TALLEST, 90.0)
	var y := TOP
	var full := false
	_hidden = 0
	for i in range(_shown.size() - 1, -1, -1):
		var one := _shown[i]
		var newest := i == _shown.size() - 1
		var tall := _tall(one, newest)
		full = full or not newest and (_game._is_looking_after_things() or y + tall > TOP + most) # the bag needs the space
		if full:
			one.ink = 0.0
			_hidden += int(is_unread(one))
			continue
		var wanted := (1.0 if newest else (0.9 if is_unread(one) else 0.62 - 0.17 * mini(_shown.size() - 2 - i, 2))) if still < STAYS and not _is_over(one) else 0.0
		one.ink = move_toward(one.ink, wanted, delta * (5.0 if one.ink < wanted and still < 0.0 else 1.5))
		one.top = _near(one.top, y, delta)
		one.tall = tall if one.tall == 0.0 else _near(one.tall, tall, delta)
		if is_talking_now(one) and one.person and not one.is_way and is_seen(one.person): # only while they talk
			one.x = one.person.x
		y += one.tall + GAP
	if still >= STAYS and _shown.all(func(one: Heard) -> bool: return one.ink <= 0.0):
		y = TOP
	for one in _far:
		one.tall = _lines_of(one).size() * ROW + 2.0
		if y > TOP and _game._is_looking_after_things():
			one.ink = 0.0
			continue
		one.ink = move_toward(one.ink, 0.8 if is_unread(one) else 0.0, delta * 1.5)
		one.top = y if one.top < 0.0 else _near(one.top, y, delta)
		y += one.tall + GAP
	if _is_away():
		y = TOP
	_handle = Rect2(floorf((room.x - HANDLE.x) / 2.0), roundf(y), HANDLE.x, HANDLE.y)


static func _near(from: float, to: float, delta: float) -> float:
	var next := lerpf(from, to, 1.0 - exp(-delta * 14.0))
	return to if absf(next - to) < 0.6 else next


# --- opening the list -------------------------------------------------------------------------------------------------

func _to_room(at: Vector2) -> Vector2:
	return at / BagScreen.zoom_for(_game.size)


## Whether the mouse is on something here that takes a click.
func is_at(at: Vector2) -> bool:
	if not visible or _game._is_looking_after_things():
		return false
	at = _to_room(at)
	if list.is_open:
		return list.frame.has_point(at)
	return _handle.grow(3.0).has_point(at) or not _is_away() and (_shown + _far).any(func(one: Heard) -> bool: return one.ink > 0.2 and _box_of(one).has_point(at))


func _left() -> float:
	return floorf((_game.size.x / BagScreen.zoom_for(_game.size) - _wide) / 2.0)


## A small line is only as wide as its words.
func _box_of(one: Heard) -> Rect2:
	var wide := _wide
	if one.is_far:
		wide = 0.0
		for line in _lines_of(one):
			wide = maxf(wide, _width_of(line) + 9.0)
	return Rect2(_left(), roundf(one.top), wide, roundf(one.tall))


## L: what was said, then nothing at all, then the boxes again.
func _press_key() -> void:
	if is_off:
		is_off = false
	elif list.is_open:
		open_list(false)
		is_off = true
	else:
		open_list()


## Whether only the handle is shown: for good, or as long as the talk box is put away.
func _is_away() -> bool:
	var talk := Conversation.current(_game)
	return is_off or talk != null and talk.is_away


func open_list(on := true) -> void:
	if list.is_open != on and (not on or visible and not _game._is_looking_after_things()):
		list.toggle(history)


func _input(event: InputEvent) -> void:
	if _game == null or not _game.keys_work or not visible:
		return
	if event is InputEventMouseMotion:
		list.drag(_to_room(event.position))
	var click := event as InputEventMouseButton
	if click == null:
		return
	if not click.pressed: # the one that began here must not do anything in the room
		if click.button_index == MOUSE_BUTTON_LEFT and _took_click:
			_took_click = false
			list.let_go()
			get_viewport().set_input_as_handled()
		return
	if _game.actions.visible or _game.pistol.wants_to_aim() or not is_at(click.position):
		return
	match click.button_index:
		MOUSE_BUTTON_LEFT:
			_took_click = true
			if is_off:
				is_off = false
			elif not list.is_open:
				open_list()
			elif list.press(_to_room(click.position)):
				open_list(false)
		MOUSE_BUTTON_WHEEL_DOWN when list.is_open: list.scroll(1.0)
		MOUSE_BUTTON_WHEEL_UP when list.is_open: list.scroll(-1.0)
		_: return
	get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if _game == null or not key.pressed or key.alt_pressed or not visible:
		return
	if key.physical_keycode == KEY and not key.echo:
		_press_key()
	elif not list.is_open:
		return
	elif key.physical_keycode == KEY_ESCAPE:
		open_list(false)
	elif key.physical_keycode in [KEY_DOWN, KEY_PAGEDOWN]:
		list.scroll(1.0 if key.physical_keycode == KEY_DOWN else 4.0)
	elif key.physical_keycode in [KEY_UP, KEY_PAGEUP]:
		list.scroll(-1.0 if key.physical_keycode == KEY_UP else -4.0)
	else:
		return
	get_viewport().set_input_as_handled()


func is_talking_now(one: Heard) -> bool:
	return _now - one.at < one.lasts


func _go_on(delta: float) -> void:
	for one: Dictionary in _exchanges.duplicate():
		one.wait -= delta
		if one.wait > 0.0:
			continue
		if one.lines.is_empty() or not _can_go_on(one):
			_exchanges.erase(one)
			continue
		var next: Array = one.lines.pop_front()
		_game.records.meant_for = one.people.map(func(it: Person) -> String: return it.id_of())
		if next[0] is Folk:
			next[0].say(next[1])
		else:
			say(next[1], next[0], one.loud)
		_game.records.meant_for = []
		one.wait = BREATH + (next[1] as String).length() * LETTER


func _can_go_on(one: Dictionary) -> bool:
	return one.people.all(func(it: Variant) -> bool: # untyped, because somebody may be gone for good by now
		return is_instance_valid(it) and it.is_out() and it.place == one.people[0].place and not it.is_talking() and (it is not Soldier or it.is_awake() and not it.is_in_fight()))


# --- drawing --------------------------------------------------------------------------------------------------------

static func age_words(seconds: float) -> String:
	return "now" if seconds < 3.0 else ("%ds" % int(seconds) if seconds < 60.0 else "%dm" % int(seconds / 60.0))


func _lines_of(one: Heard) -> PackedStringArray:
	return Words.wrap(_far_source(one) + one.words, _wide - 12.0)


## "further off" needs no words: that is what the small line and its arrow mean.
func _far_source(one: Heard) -> String:
	return one.source + ": " if one.is_far and one.source != "further off" else ""


func _tall(one: Heard, newest: bool) -> float:
	return 15.0 + _lines_of(one).size() * ROW if newest or is_unread(one) else 14.0


func _draw() -> void:
	var zoom := BagScreen.zoom_for(_game.size)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * zoom)
	var room := (_game.size / zoom).floor()
	if list.is_open:
		list.draw(self, history, _now)
		return
	if _is_away():
		_draw_handle()
		return
	var foot := 0.0
	for one in _shown + _far:
		if one.ink > 0.0:
			foot = maxf(foot, one.top + one.tall)
	var pointed := []
	for i in range(_shown.size() - 1, -1, -1): # each of them only from the last thing they said
		var one := _shown[i]
		if is_talking_now(one) and not one.is_mine and not one.name in pointed and one.place == _game.level.scene_file_path:
			pointed.append(one.name)
			_draw_way(one, i == _shown.size() - 1, room, foot, zoom)
	for one in _far:
		if is_talking_now(one) and one.ink > 0.0 and one.place == _game.level.scene_file_path:
			_draw_way(one, false, room, foot, zoom)
	for i in _shown.size():
		if _shown[i].ink > 0.0:
			_draw_box(_shown[i], i == _shown.size() - 1)
	for one in _far:
		if one.ink > 0.0:
			_draw_far(one)
	_draw_handle()


## Three small lines and the key. Faint, until something had no space or the mouse is on it.
func _draw_handle() -> void:
	if _game._is_looking_after_things():
		return
	var ink := 0.9 if _hidden > 0 or _handle.grow(3.0).has_point(_to_room(_game._mouse)) else 0.4
	if _is_away() and _shown and is_talking_now(_shown[-1]) and not _shown[-1].is_mine: # somebody speaks
		ink = 0.9
	draw_rect(_handle, Color(BagScreen.FILL, 0.6 * ink))
	for i in 3:
		draw_rect(Rect2(_handle.position + Vector2(4, 3 + i * 2), Vector2(9, 1)), Color(INK, ink))
	BagScreen._write_on(self, _handle.position + Vector2(17, 9), OS.get_keycode_string(KEY), Color(INK, ink))
	if _hidden > 0:
		BagScreen._write_on(self, _handle.position + Vector2(HANDLE.x + 4.0, 9), "%d more" % _hidden, Color(INK, ink))


## Words that got lost on the way are three faint dots, so that they do not look like a line that was cut.
func write_words(at: Vector2, line: String, color: Color) -> void:
	var space := Words.width("a a") - Words.width("aa")
	for word in line.split(" ", false):
		if word == "...":
			for i in 3:
				draw_rect(Rect2(at + Vector2(1 + i * 4, -4), Vector2(2, 2)), Color(DIM, color.a * 0.8))
			at.x += 13.0 + space
		else:
			BagScreen._write_on(self, at, word, color)
			at.x += Words.width(word) + space


## How wide `write_words` gets.
func _width_of(line: String) -> float:
	var space := Words.width("a a") - Words.width("aa")
	var wide := -space
	for word in line.split(" ", false):
		wide += space + (13.0 if word == "..." else Words.width(word))
	return wide


## Only the words, in faint ink, and an arrow. Never cut either.
func _draw_far(one: Heard) -> void:
	var box := _box_of(one)
	draw_rect(box, Color(BagScreen.FILL, 0.5 * one.ink))
	var color := Color(one.color, one.ink)
	var from := _far_source(one).strip_edges()
	var at := box.position + Vector2(4, 9)
	var lines := _lines_of(one)
	for i in lines.size():
		var line := lines[i]
		var x := at.x
		if i == 0 and from and line.begins_with(from):
			BagScreen._write_on(self, at, from, Color(DIM, one.ink))
			line = line.substr(from.length())
			x += _width_of(from + " a") - _width_of("a")
		write_words(Vector2(x, at.y), line, color)
		at.y += ROW
	_draw_arrow(one, box, color)


## On the side it came from.
func _draw_arrow(one: Heard, box: Rect2, color: Color) -> void:
	var side := side_of(one)
	if side == 0.0:
		return
	var tip := Vector2(box.end.x + 6.0 if side > 0.0 else box.position.x - 7.0, box.position.y + 7.0)
	for i in 4:
		draw_rect(Rect2(tip + Vector2(-i * side, -i), Vector2(1, i * 2 + 1)), color)


## The beginning of a line that was read already. It fades away towards its end instead of stopping.
func _write_short(at: Vector2, words: String, wide: float, color: Color) -> void:
	var is_whole := Words.width(words) <= wide
	var x := 0.0
	for letter in words:
		var next := Words.width(letter)
		if x + next > wide:
			return
		var share := 1.0 if is_whole else clampf((wide - x - next) / FADES_OUT, 0.0, 1.0)
		BagScreen._write_on(self, at + Vector2(x, 0), letter, Color(color, color.a * share))
		x += next


## A box: who, from where, how long ago, and below that the words. One that was read is a single line.
func _draw_box(one: Heard, newest: bool) -> void:
	var box := _box_of(one)
	var whole := newest or is_unread(one)
	var ink := one.ink
	var color := Color(one.color, ink)
	draw_rect(box, Color(BagScreen.FILL, (0.74 if whole else 0.5) * ink))
	draw_rect(Rect2(box.position, Vector2(2, box.size.y)), color)
	var age := age_words(_now - one.at)
	var aged := Words.width(age)
	BagScreen._write_on(self, Vector2(box.end.x - aged - 5.0, box.position.y + 10.0), age, Color(DIM, ink))
	var at := box.position + Vector2(7, 10)
	BagScreen._write_on(self, at, one.name, color if whole else Color(one.color, ink * 0.8))
	at.x += Words.width(one.name) + 6.0
	if whole:
		if one.kind > 0:
			at.x += Voice.draw_sign(self, at, one.kind, ink) + 6.0
		BagScreen._write_on(self, at, one.source, Color(DIM, ink))
		var y := box.position.y + 11.0 + ROW
		for line in _lines_of(one):
			if y > box.end.y + 1.0: # it is still growing
				break
			write_words(Vector2(box.position.x + 7.0, y), line, color.lerp(Color(INK, ink), 0.35))
			y += ROW
	else:
		_write_short(at, one.words, box.end.x - aged - 12.0 - at.x, Color(INK, ink * 0.8))
	if not (newest and _is_pointed_at(one)): # also long after
		_draw_arrow(one, box, color)


## -1 for the left, 1 for the right, 0 for right here.
func side_of(one: Heard) -> float:
	if one.is_mine or one.place != _game.level.scene_file_path:
		return 0.0
	var gap := one.x - _game.survivor.world_x
	return signf(gap) if absf(gap) > 24.0 else 0.0


## A line goes to the very spot: an arrow beside it would only confuse.
func _is_pointed_at(one: Heard) -> bool:
	if not is_talking_now(one) or not one.is_way and not (one.person and is_seen(one.person)):
		return false
	var at := _game.screen.to_screen(Vector2(one.x, 0)).x
	return at > 20.0 and at < _game.size.x - 20.0


## To somebody in sight, or to the door or device it comes out of. Everything else only sounds from one side.
func _draw_way(one: Heard, newest: bool, room: Vector2, foot: float, zoom: float) -> void:
	var color := Color(one.color, one.ink * 0.75)
	var seen := one.person != null and not one.is_way and is_seen(one.person)
	var at := (_game.screen.to_screen(Vector2(one.x, _game.survivor.position.y - (HEAD if seen else 34.0))) / zoom).floor()
	var inside := at.x > 6.0 and at.x < room.x - 6.0
	if inside and (seen or one.is_way):
		if newest:
			draw_line_to(self, Rect2(_left(), roundf(one.top), _wide, foot - roundf(one.top)), at, color)
		else:
			mark(self, at, color)
	if not seen:
		_draw_waves(one, at if inside and one.is_way else Vector2(4.0 if side_of(one) < 0.0 else room.x - 5.0, at.y), inside and one.is_way, color)


## Down from the box to a spot, first to the side when the spot is not below it.
static func draw_line_to(on: CanvasItem, box: Rect2, at: Vector2, color: Color) -> void:
	var from := box.end.y + 2.0
	if at.x < box.position.x + 2.0 or at.x > box.end.x - 2.0:
		from = box.position.y + 7.0
		var edge := box.end.x + 12.0 if at.x > box.end.x else box.position.x - 12.0
		if at.x > box.end.x + UNTIL_CORNER: # below the name of the place and the watch
			for y in range(int(from), int(BELOW_CORNER)):
				if posmod(int(at.y) - y, 6) < 3:
					on.draw_rect(Rect2(edge, y, 1, 1), color)
			from = BELOW_CORNER
		for x in range(int(minf(edge, at.x)), int(maxf(edge, at.x)) + 1):
			if posmod(x - int(at.x), 6) < 3:
				on.draw_rect(Rect2(x, from, 1, 1), color)
	for y in range(int(from), int(at.y) - 5):
		if posmod(int(at.y) - y, 6) < 3:
			on.draw_rect(Rect2(at.x, y, 1, 1), color)
	mark(on, at, color)


## A small arrow that points down at somebody.
static func mark(on: CanvasItem, at: Vector2, color: Color) -> void:
	for i in 3:
		on.draw_rect(Rect2(at + Vector2(-2 + i, -4 + i), Vector2(5 - i * 2, 1)), color)


## Bars like a sound that comes in: more of them the louder it is. A corner up or down when it is on another floor.
func _draw_waves(one: Heard, at: Vector2, both: bool, color: Color) -> void:
	var many := 1 + int(one.left > 0.25) + int(one.left > 0.55)
	var side := side_of(one)
	var beat := fmod(_now - one.at, 1.2) / 1.2
	for way: float in ([-1.0, 1.0] if both else [side if side != 0.0 else 1.0]):
		for i in many:
			var tall := 5.0 + i * 4.0
			var x := at.x + (way * (5.0 + i * 4.0) if both else -way * (many - 1 - i) * 4.0)
			var glow := 0.6 + 0.4 * sin((beat - i * 0.2) * TAU) # softly, never a flash
			draw_rect(Rect2(floorf(x), floorf(at.y - tall / 2.0), 2, tall), Color(color, color.a * glow))
	if one.floor_off != 0:
		var y := at.y - one.floor_off * 14.0
		var x := at.x if both else at.x - side * 4.0
		for i in 3:
			draw_rect(Rect2(floorf(x) - i, floorf(y) + i * one.floor_off, i * 2 + 1, 1), color)


# --- keeping it -----------------------------------------------------------------------------------------------------

func to_save() -> Array:
	return history.map(func(one: Heard) -> Array: return one.to_save())


func from_save(kept: Array) -> void:
	history.clear()
	list.is_open = false
	for one: Array in kept:
		history.append(Heard.from(one))
	_shown.clear()
	_far.clear()
