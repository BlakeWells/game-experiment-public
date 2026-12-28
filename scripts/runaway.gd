class_name Runaway
extends Civilian
## Alice or Kathrine Vance: the first ones to run off, see VanceFamily. They are loud, they bump into everything, and they knock at
## every door, so whatever hunts by ear finds them soon. What they do next is up to RunawayLife, and what they know is kept here.
##
## They are children. Nobody robs, stabs or shoots them: a bullet that comes their way only makes them duck. Nobody searches them
## or puts them in handcuffs, they never lie on the floor before a gun, and when they are gone there is no body.

## Seconds between two times that they bump into something or shout on their way, and how loud that is.
const FUSS := Vector2(16.0, 34.0)
const FUSS_LOUD := 1.25
## How fast the time until the next one goes by while she kneels somewhere and tries to be quiet.
const CROUCHED := 0.7
const STEPS_LOUDER := 1.35
## Seconds to squeeze through the furniture on the stairs, by how much of it there is. Nobody else fits in there.
const SQUEEZES := {true: 22.0, false: 65.0}
const SQUEEZE_EVERY := 5.5
const SQUEEZE_LOUD := 1.0
## So long the way through is free for them once they were through, in game hours.
const THROUGH_FOR := 0.4
const NEAR_HEAP := 26.0
## How often they come along when their father finds them, and hours until they listen to him again.
const LISTENS_TO_HIM := 0.6
const STUBBORN_FOR := 5.0
const SCREAMS_EVERY := 4.0
const TIDY := ["bang", "wood_creaks", "drag"]

var _fuss_in := 8.0
var _squeezed := 0.0
var _through_until := -INF
var _screams_in := 0.0


## First picture and how many.
const SITS := [187, 2]
## Pictures in which her uniform is not drawn (they would show trousers), and what stands in for them: from, to, and the ones
## to take by turns. See source_art/school/blazer.py.
const STANDS_IN := [
	[29, 36, [0]], [46, 62, [0]], [70, 76, [0]], [80, 87, [78, 78, 79, 79]], [88, 106, [185]], [119, 128, [117, 118]],
	[129, 129, [0]], [130, 147, [185]], [148, 154, [150, 150, 152, 152]], [155, 161, [0]], [162, 173, [185, 186]], [174, 177, [78]], [180, 184, [0]]]


func _init() -> void:
	super()
	yields.stays_up = true


## Whoever has let her in or holds her keeps her there. No noise outside gets her out.
func stays_inside() -> bool:
	return run_of().stage in ["hides", "held"]


func is_hiding() -> bool:
	return kneels or _game.alife.band_of(self) != null and _game.alife.band_of(self).wants == Band.Wants.HIDE


func is_child() -> bool:
	return true


## Which of the two: a key in FamilyTalk.
func who() -> String:
	return id_of_data()


func id_of_data() -> String:
	return data.id


## What she is up to: `stage` is "home" before she ran, "goes" from door to door, "hides" with somebody, "walks_home", "back" or
## "police". See RunawayLife.
func run_of() -> Dictionary:
	return memory.get_or_add("run", {stage = "home"})


func line(from: Dictionary) -> String:
	var all: Variant = from[who()]
	return all.pick_random() if all is Array else all


func family() -> VanceFamily:
	return _game.alife.family


func opens_company_doors() -> bool:
	return true


func fits_through() -> bool:
	return true


# --- loud and clumsy ----------------------------------------------------------------------------------------------------------

func live(delta: float) -> void:
	super(delta)
	if not is_fit():
		return
	if is_in_fight():
		_screams_in -= delta
		if _screams_in <= 0.0:
			_screams_in = SCREAMS_EVERY
			say(FamilyTalk.SCREAMS.pick_random(), "", 0.0)
	elif is_hiding() and not is_talking(): # crouching is no help with her
		_fuss_in -= delta * CROUCHED
		if _fuss_in <= 0.0:
			_fuss_in = randf_range(FUSS.x, FUSS.y)
			living().be_loud(self, FUSS_LOUD * 0.8, TIDY.pick_random())
			say(line(FamilyTalk.HIDES), "", 0.0)
	elif does == Does.WALKS and not is_talking():
		_fuss_in -= delta
		if _fuss_in <= 0.0:
			_fuss_in = randf_range(FUSS.x, FUSS.y)
			_bumps()


## Into a table, a bin, a lamp.
func _bumps() -> void:
	living().be_loud(self, FUSS_LOUD, TIDY.pick_random())
	if _game.alife.partners.has(self) or run_of().stage in ["goes", "walks_home"]:
		say(line(FamilyTalk.ON_THE_WAY), "", 0.0)


func _step_loudness(speed: float) -> float:
	return super(speed) * STEPS_LOUDER


func go(to: float, speed: float, delta: float, _quietly := false) -> bool:
	return super(to, speed, delta, false)


func mumble() -> String:
	return line(FamilyTalk.STAYS)


func keeps_voice_down() -> bool:
	return false


# --- through the furniture on the stairs ---------------------------------------------------------------------------------------

func walk_to(to: float, speed: float, delta: float) -> bool:
	var heap := _heap_before(to)
	if heap == null:
		return super(to, speed, delta)
	if absf(heap.position.x - x) > NEAR_HEAP + 2.0:
		super(heap.position.x - signf(to - x) * NEAR_HEAP, speed, delta)
		return false
	_squeezes(heap, delta)
	return false


func _heap_before(to: float) -> StairHeap:
	if _game.traces.now() < _through_until or not _game.is_loaded(place):
		return null
	for node: SideDoor in _game.place_called(place).side_doors():
		if node is StairHeap and node.is_blocking() and (node.position.x - x) * (node.position.x - to) < 0.0:
			return node
	return null


func _squeezes(heap: StairHeap, delta: float) -> void:
	facing = signf(heap.position.x - x)
	if does != Does.WORKS:
		start(Does.WORKS)
		pose = "low"
	if fmod(_squeezed, SQUEEZE_EVERY) < delta:
		living().be_loud(self, SQUEEZE_LOUD, "drag")
		if _squeezed > 0.0:
			say(line(FamilyTalk.SQUEEZES), "", 0.0)
	_squeezed += delta
	if _squeezed < SQUEEZES[heap.is_small]:
		return
	_squeezed = 0.0
	_through_until = _game.traces.now() + THROUGH_FOR
	pose = ""
	start(Does.STANDS)
	say(line(FamilyTalk.THROUGH), "", 0.0)


# --- nothing gruesome -------------------------------------------------------------------------------------------------------------

func show_himself(delta: float) -> void:
	super(delta)
	var dozes := does == Does.SLEEPS and not (_blanket and _blanket.visible) # without a bed she falls asleep where she sits
	if visible and (_sits() or dozes) and low() <= 0.0:
		_puts_down()
		_body.rotation = 0.0
		_body.position = Vector2(0, -FEET)
		_body.frame = SITS[0] + int(_time * 0.8) % SITS[1]
	elif visible and _body.texture == dressed(data): # not one without arms, whose pictures have numbers of their own
		_body.frame = drawn(_body.frame)


## The ways to sit that are put together out of pieces have no skirt. She sits as she is drawn, with her knees up.
func waiting_motion() -> String:
	return ""


func desk_motion() -> String:
	return ""


func _sits() -> bool:
	if yields.is_on() or in_hand or _hands and _hands.visible or is_talking() or is_chatting() or is_held_up() or does != Does.STANDS or _for < SITS_AFTER:
		return false
	if _game.squad.rescue.has(self):
		return not waits_how in ["", "props"]
	return living() != null and living().band.wants == Band.Wants.REST and not living().band.is_warning()


static func drawn(frame: int) -> int:
	for span: Array in STANDS_IN:
		if frame >= span[0] and frame <= span[1]:
			return span[2][(frame - span[0]) % span[2].size()]
	return frame


func be_shot(from_x: float, _hurts: float, _by: Object) -> void:
	_ducks(from_x)


func be_stabbed(from_x: float, _hurts: float, _by: Object) -> void:
	_ducks(from_x)


func _ducks(_from_x: float) -> void:
	kneels = true
	mind.be_scared(place, 0.4)
	say(FamilyTalk.DUCKS.pick_random(), "", 0.0)
	var band := _game.alife.band_of(self)
	if not _game.alife.partners.has(self) and band.wants != Band.Wants.HIDE:
		band.want(Band.Wants.HIDE)
		band._until = 12.0


func bring_down(_seconds := 90.0) -> void:
	_ducks(x)


func _go_down() -> void:
	needs.levels.health = maxf(needs.levels.health, FALLS_AT + 0.05)


# --- home again --------------------------------------------------------------------------------------------------------------------

## Her father stands before her, or somebody whom he has sent. Garret only knows that she is found once he sees her himself.
func meets_searcher(him: VanceMan) -> void:
	var about := run_of()
	if not about.stage in ["goes", "hides"] or _game.traces.now() < about.get("stubborn_until", -INF) or is_in_fight() or him.is_talking() or is_talking():
		return
	var girl := VanceFamily.first_name(who())
	var finds: String = ((FamilyTalk.FINDS_HER if him.is_father() else FamilyTalk.GUARD_FINDS_HER).pick_random() as String).format({girl = girl})
	if about.get("denied", 0) < 4 and randf() > LISTENS_TO_HIM:
		about.stubborn_until = _game.traces.now() + STUBBORN_FOR
		_game.speech.exchange([[him, finds], [self, line(FamilyTalk.WONT_COME if him.is_father() else FamilyTalk.WONT_COME_WITH_GUARD)]])
		return
	_game.speech.exchange([[him, finds], [self, line(FamilyTalk.COMES_ALONG if him.is_father() else FamilyTalk.COMES_WITH_GUARD)]])
	if him.is_father():
		family().is_found(who())
	else:
		him.memory.erase("sent_for")
		him.memory.brings_home = true
		him.memory.found = who()
	about.stage = "walks_home"
	him.living().stop()
	living().stop()
	living().choose()


# --- somebody holds her -----------------------------------------------------------------------------------------------------------

## Whether somebody can make her come along: outside of 2202 and of the flat of whoever took her in, with none of those beside her who
## would do something about it.
func can_be_led_away() -> bool:
	if not is_fit() or not run_of().stage in ["goes", "walks_home"] or place == Building.place(VanceFamily.HOME) or _game.alife.partners.has(self) or _game.alife.custody.has(self) or _game.squad.rescue.has(self):
		return false
	return not _game.alife.alive().any(func(one: Folk) -> bool: return one.place == place and one.is_fit() and (one is Officer or one is VanceMan))


## They lead her to `room`, their flat ("apt_2106"), and she stays there. Nobody hurts her.
func is_led_away(by: Folk, room: String) -> void:
	var about := run_of()
	about.merge({stage = "held", holder = by.id_of(), room = room, saw_holder = _game.traces.now()}, true)
	_game.event_log.note("daughter", "%s has to go along with %s" % [called, by.called], place)
	say(line(FamilyTalk.IS_TAKEN_ALONG), "", 0.0)
	var band := _game.alife.band_of(self)
	band.home = room
	living().stop()
	band.want(Band.Wants.REST)
	living().choose()


func holder() -> Folk:
	return _game.alife.person(run_of().get("holder", ""))


func is_in_that_room() -> bool:
	return Building.home_of(Building.short(place)) == run_of().get("room", "-")


## Home, by herself.
func goes_free(why: String) -> void:
	var about := run_of()
	if about.stage != "held":
		return
	about.stage = "walks_home"
	about.erase("holder")
	_game.event_log.note("daughter", "%s is free: %s" % [called, why], place)
	say(line(FamilyTalk.IS_FREE), "", 0.0)
	_game.alife.band_of(self).home = ""
	living().stop()


# --- back home ----------------------------------------------------------------------------------------------------------------------

func is_home_again() -> void:
	var about := run_of()
	about.stage = "back"
	about.was_out = true
	var band := _game.alife.band_of(self)
	band.home = VanceFamily.HOME
	band._settled = VanceFamily.HOME
	if band.living.way != "runs_off":
		band.living.live_so("runs_off")
	band.want(Band.Wants.REST, [Building.place(VanceFamily.HOME), 0.0])


func is_back_home() -> bool:
	return run_of().stage in ["home", "back"]


func has_run() -> bool:
	return run_of().stage != "home"


# --- talking ----------------------------------------------------------------------------------------------------------------------------

func can_be_threatened() -> bool:
	return false


func talk() -> Dictionary:
	return FamilyTalk.GIRL


func answer_through(door: Node2D) -> void:
	at_door = door
	Conversation.open(_game, door.global_position, "At the door", Dialogue.new(FamilyTalk.DOOR, self).step, null, false)


func words() -> Dictionary:
	var about := run_of()
	var asked: int = about.get("denied", 0) + about.get("accepted", 0)
	var all := super()
	if not _game.squad.rescue.has(self):
		all.hello = line(FamilyTalk.HELLO)
	return all.merged({
		who = line(FamilyTalk.WHO), why = line(FamilyTalk.WHY), loud = line(FamilyTalk.LOUD), fed = line(FamilyTalk.FED), human = line(FamilyTalk.HUMAN), knocks = line(FamilyTalk.KNOCKS),
		accepted = line(FamilyTalk.IS_ACCEPTED), denied = line(FamilyTalk.IS_DENIED), comes = line(FamilyTalk.COMES), comes_not = line(FamilyTalk.COMES_NOT), at_home = line(FamilyTalk.HOME), stays_in = line(FamilyTalk.STAYS_IN),
		doors = FamilyTalk.DOORS.not_yet if asked == 0 else FamilyTalk.DOORS.some if about.get("accepted", 0) else FamilyTalk.DOORS.none % asked if asked > 1 else FamilyTalk.DOORS.one,
	}, true)


func comes_with_me() -> bool:
	return _game.alife.partners.has(self)


## With an officer she goes at once. Others she follows once enough doors stayed shut, or if she likes them.
func comes_home_with_me() -> String:
	var about := run_of()
	if not _game.alife.holding.is_colleague() and about.get("denied", 0) < 2 and mind.opinions.of("player") < Opinions.LIKES and not about.get("stage", "") == "hides" and _game.traces.now() < about.get("asked_by_me", -INF) + 1.0:
		return "comes_not"
	if not about.has("asked_by_me") and not _game.alife.holding.is_colleague() and about.get("denied", 0) < 2 and mind.opinions.of("player") < Opinions.LIKES:
		about.asked_by_me = _game.traces.now()
		return "comes_not"
	about.stage = "goes"
	_game.alife.partners.add(self)
	return "comes"


func is_left_alone() -> void:
	_game.alife.partners.drop(self)


func loses_partner() -> void:
	say(line(FamilyTalk.LOSES_ME), "", 0.0)


## The survivor opens their door for her.
func is_taken_in() -> void:
	memory.let_in = true
	mind.opinions.remember("took_in", "player")


func is_denied_here() -> void:
	memory.sent_away = true
	mind.opinions.remember("refused", "player")
