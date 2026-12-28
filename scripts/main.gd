class_name Game
extends Control
## Runs the game: reads the keys, moves the player between places and draws the picture.

## Something made a sound in the room. Loudness goes from 0 to 1. For anyone who listens.
signal noise(at: Vector2, loudness: float)
## The survivor lit a flare. Whoever looks for people can listen to this.
signal flare_lit(place: String, x: float)

## How much a burning flare draws a mimic, as if it were a noise.
const FLARE_SEEN := 0.6
const HELP := "A / D  walk     Shift  sprint     Ctrl or C  crouch     E  use     R  search     X or mouse wheel  next thing     1-4  take from a pocket, hold left mouse to throw     Tab  inventory     B  body     P  phone     V  orders for whoever is with me     Q  yell so that somebody comes, very loud     right mouse on somebody and Q  yell at them to stop, with a gun to get down, on the ground to run home     middle mouse on a person, a door, a cabinet or the floor  ORDERS, wheel picks, let go to say it     mouse  look that way, point and click, talk     right mouse  look closely or far, with a button at the lower left to clean marks away     Y  hold breath     F  flashlight, aim with the mouse     G  pocket radio     O  look at my radio, tune it, talk on it     N  night goggles     quick right click  carry things, take furniture apart, all choices at a person     Alt + right click  everything a thing allows     H  hide this"
## Before all that, while a gun is held ready.
const GUN_HELP := "%s:  right mouse  aim     left mouse  shoot     R  reload     |     "
## For development: comes up on the second press of H.
const TEST_HELP := "for testing, or by the Console button:   J  power     T  hold to pass time     U  twice as fast     Alt and 1-4  morning, noon, evening, night     Alt 5  next day     Alt 6  get hurt     Alt 7  lose your mind     Alt 8  call the mimic or send it away     Alt 9  what it hears     Alt 0  watch the mimic and the soldiers     Space  stop the clock     Z  camera distance     K  someone at the hallway door     F11  full screen"
const FADE := 0.22
## How loud it is to run through a door.
const SHOVES := 0.8
## So near that running out of breath has something to do with it.
const NEAR_ENOUGH := 400.0
## How loud it is to be out of breath.
const GASPS := 0.25
## Half the room the survivor takes up, for the line of the label.
const BESIDE := 27.0
## Seconds between the beeps of an alarm. How long it rings is in Item.RINGS.
const BEEP_EVERY := 1.0
const BODY_EDGE := 18.0
## A right click shorter than this, in milliseconds, is not a look.
const QUICK := 260
## So long after something was used up, in milliseconds, E does not yet go on to the next thing.
const MOVES_ON := 450
## What gets a mimic off, best first, with what is done to it. It is gone afterwards. Light and fire never do: they stun.
const ESCAPES := [
	["bottle", "Smash the bottle"], ["slat", "Jam the board in its mouth"], ["disinfectant", "Spray its eyes"],
	["shiv", "Stab it"], ["kitchen_knife", "Use the knife"], ["whisky", "Smash the bottle"],
]
## How loud steps are: sneaking, walking and at a full sprint, and what shoes make of it.
## Pixels between two sneaking steps, as in its pictures.
const SNEAK_STEP := 22.0
const STEPS_HEARD := Vector3(0.08, 0.25, 1.0)
## Socks. What shoes make of it is in Item.WEARS.
const SOCKS := 0.6
## How far into a room the day reaches from a window that nothing covers.
const DAYLIGHT := 300.0
const APARTMENT := "res://scenes/office_apartment.tscn"
## The mouse this far beside the survivor makes them look there, and how far the view reaches out towards it.
const LOOKS_BACK := 16.0
const FAR_LOOK := 420.0
## With a gun only this share of it, so that whoever shoots stays in the picture.
const GUN_LOOK := 0.3
const BALCONY := "res://scenes/balcony.tscn"

var level: Level
var flashlight := Flashlight.new()
var glowsticks := Glowsticks.new(self)
var brightness := Brightness.new(self)
var uv_lamps := UvLamps.new(self)
var worn_badge := WornBadge.new()
var held_light: HeldLight
var inventory := Inventory.new()
var needs := Needs.new()
var body := needs.body
## One day the pressure in the building will be gone.
var water_works := true
## Where flares were lit and when, in hours since the first day.
var signals_seen := {}
## Who has power, and the night on which the water ends.
var blackout := Blackout.new()
var mains := MainPower.new()
var plug_wear := PlugWear.new()
## Development scenes turn this off to play a script instead.
var keys_work := true
var aim := Vector2(10000, 260)
var _places := {}
## The places as a saved game left them.
var kept_places := {}
## Whether this game is saved: on quitting and at each new day. Development scenes are not.
var saves := false
var _saved_on := 0
var _dying := false
var _was_shot := false
var knows_breath := false
var menu := Menu.new()
var _crouch_locked := false
## Said once for every broken leg.
var _told_leg := false
var _travelling := false
var _at_corner := false
var _target: Interactable
## Picked by hand among the things in reach. Forgotten once it is out of reach.
var _chosen: Interactable
## The mouse only went over it. Then talking to whoever is near comes first.
var _chosen_in_passing := false
## What was used last. When nothing is left there, E goes on to the next thing.
var finished: Interactable
## What the mouse is still on although E went on from there.
var passed: Interactable
var _finished_at := 0
## Where the line of the label comes down: beside the survivor or at the thing itself.
var _bend_side := 1.0
var _bend := 0.0
var _text_scale := 1.0
var _tests_shown := false
var _rings := NoiseRings.new()
var _last_time := -1.0
var _plant_push := {}
var _closet: Closet
## Set while leaning on the railing.
var _looking := false
## On the balcony without leaning on the railing.
var _upright := true
## The apartment whose balcony was last stepped onto.
var balcony_of := "office_apartment"
## While on the rope between two balconies, and at which end of it.
var climb: Climb
var is_at_lower_end := false
var smoking := Smoking.new()
var vision := Vision.new()
var attention := Attention.new()
var foreground := Foreground.new()
var cursor := Cursor.new()
var throwing := Throwing.new()
var pistol := Pistol.new()
var breach := MyBreach.new(self)
var sight := Sight.new()
var noise_meter := NoiseMeter.new()
var sounds := Sounds.new()
var place_label := PlaceName.new()
var building := Building.new(self)
var mimic := Mimic.new()
var squad := Squad.new()
var bullets := Bullets.new()
var converts := Converts.new()
var parasites := Parasites.new()
var flight := Flight.new()
var spectator := Spectator.new()
var bloody_soles := BloodySoles.new()
var console := TestConsole.new()
var speed := GameSpeed.new()
## What happened, for testing. Only the console may read it.
var event_log := EventLog.new()
var records := Records.new()
var factions := Factions.new()
var room_calls := RoomCalls.new()
## Who has seen the monster tells the others, over the radio or the intercom.
var sightings := Sightings.new(self)
var alife := Alife.new()
## What the survivor has found out about the monster, and telling others.
var findings := Findings.new(self)
var board := Board.new(self)
var medics: Medics
var dangers := Dangers.new()
var carrion := Carrion.new(self)
var left_notes := LeftNotes.new(self)
var pamphlets := Pamphlets.new(self)
var _mimic_view := MimicView.new()
var soldier_view := SoldierView.new()
var traces := Traces.new(self)
var wiping := Wiping.new()
var hauling := Hauling.new()
var actions := Actions.new()
var undertaking := Undertaking.new()
var alarms := Alarms.new(self)
var gadgets := Gadgets.new(self)
var set_lights := SetLights.new(self)
var work_lights := WorkLights.new(self)
var can_wires := CanWires.new(self)
var trash := Trash.new(self)
var toxic_air := ToxicAir.new()
var fumbling := Fumbling.new()
var receiver := Receiver.new()
var handsets := Handsets.new(self)
var goggles := NightGoggles.new()
## Under a shower: no flashlight, and the water is all there is to hear.
var washing := false
var power_bar := PowerBar.new()
var phone_alert := PhoneAlert.new()
var whisper := Whisper.new()
## What others say, and what of it the survivor hears.
var speech := Speech.new()
var minimap := Minimap.new()
var orders_menu := OrdersMenu.new(self)
var roll_call := RollCall.new()
var radio_button := RadioButton.new()
var fps := FpsCounter.new()
var way_arrows := WayArrows.new()
var heard := HeardSounds.new()
## Calling somebody before talking to them.
var hail := Hail.new(self)
var yelling := Yelling.new(self)
var hearsay := Hearsay.new(self)
var doings := Doings.new(self)
var requests := Requests.new(self)
## Saying sorry, lies, promises, favors, and living together.
var favors := Favors.new(self)
## Whoever sees the survivor again says so.
var welcomes := Welcomes.new(self)
## Giving things to people and getting things from them.
var trading := Trading.new(self)
var frisk := Frisk.new(self)
## Where the survivor crouches out of sight, or null.
var cover: Cover
var _to_step := 0.0
var looks_closely := false
var _pressed_button := false
var _right_at := Vector2.ZERO
var _right_since := 0
## The last lines the survivor thought aloud. Something else may have listened.
var said: Array = []
var climate := Climate.new()
## Books that did their good already.
var titles_read: Array = []
## Who has told the survivor their name, see Names.
var known_names := {}
## Places the survivor has been to, for the map.
var visited := {}
## Rooms whose door turned out to be locked, for the minimap.
var tried := {}
var _watch_in := 0.0
## Near enough to see what it is doing.
const SEES_HABIT := 360.0
## How much of the survivor's noise is covered right now by things that run in the room.
var covered := 0.0
var _to_work := 0.0
var _watch_glow := PixelLight.new()
var _watch_glows := 0.0
## Under the mouse, near or far.
var hovered: Interactable
## The mouse on things: what is there and all that can be done with it.
var pointing := Pointing.new()
## Seconds since the mouse moved. A mouse left lying does not point at anything.
var _mouse_rests := INF
## Where the mouse is in the window, from its own events, so that tests can point without moving the real one.
var _mouse := Vector2.ZERO
var _has_mouse := false
## Clicked from afar: the survivor walks there and uses it.
var _goal: Interactable
var _held_up := 0.0
## How close the camera is, how close it should be, and to what.
var _zoom := 1.0
var _zoom_to := 1.0
var _zoom_at := Vector2.ZERO

@onready var clock: DayClock = $DayClock
@onready var story: CityStory = $CityStory
@onready var passage: Passage = $Passage
@onready var screen: PixelRenderer = $Screen
@onready var help: Label = $Help
@onready var label: ThingLabel = $Prompt
@onready var thought: Label = $Thought
@onready var computer: Computer = $Computer
@onready var bag_screen: BagScreen = $BagScreen
@onready var body_screen: BodyScreen = $BodyScreen
@onready var breath_bar: BreathBar = $BreathBar
var grip_bar := GripBar.new()
@onready var watch_face: WatchFace = $WatchFace
@onready var status: StatusIcons = $StatusIcons
@onready var fade: ColorRect = $Fade
@onready var world: Node2D = $World
@onready var survivor: Survivor = $World/Survivor


func _ready() -> void:
	add_to_group("game")
	_mouse = get_local_mouse_position()
	process_priority = 10 # draw after the survivor has moved, never one frame behind
	remove_child(world)
	saves = get_tree().current_scene == self
	if saves:
		SaveGame.begin()
	GameMap.begin(SaveGame.pending)
	Careers.begin(SaveGame.pending.get("career", {}) if SaveGame.pending else Careers.next)
	Extras.old_game = SaveGame.pending and not SaveGame.pending.get("no_bodies", false)
	building.join_all()
	Careers.dress(inventory)
	survivor.wear(inventory)
	inventory.clothes_changed.connect(survivor.wear.bind(inventory))
	bag_screen.inventory = inventory
	bag_screen.survivor = survivor
	bag_screen.needs = needs
	body_screen.game = self
	add_child(foreground)
	move_child(foreground, screen.get_index() + 1)
	add_child(attention)
	move_child(attention, label.get_index())
	add_child(_rings)
	move_child(_rings, label.get_index())
	_rings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	noise.connect(_rings.add)
	noise.connect(be_heard.bind(true))
	add_child(_mimic_view)
	move_child(_mimic_view, label.get_index())
	_mimic_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mimic_view.visible = false
	add_child(soldier_view)
	move_child(soldier_view, label.get_index())
	soldier_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	soldier_view.visible = false
	add_child(throwing)
	add_child(sounds)
	move_child(throwing, label.get_index())
	throwing.setup(self)
	add_child(pistol)
	move_child(pistol, label.get_index())
	pistol.setup(self)
	held_light = HeldLight.new(self)
	for display: Control in [noise_meter, place_label, power_bar]:
		add_child(display)
		move_child(display, label.get_index())
		display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(phone_alert)
	move_child(phone_alert, label.get_index())
	phone_alert.setup(self)
	story.setup(clock)
	story.war.sounded.connect(func(what: String, loud: float) -> void: sounds.play_outside(what, self, loud))
	mains.setup(self)
	add_child(mains)
	blackout.setup(self)
	add_child(blackout)
	plug_wear.setup(self)
	add_child(plug_wear)
	screen.story = story
	smoking.setup(survivor)
	smoking.dragged.connect(needs.relax.bind(0.03))
	world.add_child(smoking)
	world.add_child(vision)
	_watch_glow.kind = PixelLight.Kind.GLOW
	_watch_glow.color = Color(0.55, 0.8, 0.72)
	_watch_glow.reach = 30.0
	_watch_glow.needs_power = false
	_watch_glow.can_falter = false
	_watch_glow.switched_on = false
	world.add_child(_watch_glow)
	world.add_child(wiping)
	world.move_child(wiping, 0)
	wiping.setup(self)
	add_child(whisper)
	move_child(whisper, label.get_index())
	speech.setup(self)
	add_child(speech)
	move_child(speech, label.get_index())
	minimap.setup(self)
	add_child(minimap)
	move_child(minimap, speech.get_index())
	roll_call.setup(self)
	add_child(roll_call)
	move_child(roll_call, minimap.get_index())
	add_child(orders_menu)
	radio_button.setup(self)
	add_child(radio_button)
	move_child(radio_button, speech.get_index())
	way_arrows.setup(self)
	add_child(way_arrows)
	move_child(way_arrows, minimap.get_index())
	heard.setup(self)
	add_child(heard)
	move_child(heard, speech.get_index())
	world.add_child(PhoneLight.new())
	hauling.setup(self)
	undertaking.setup(self)
	add_child(undertaking)
	actions.setup(self)
	add_child(actions)
	move_child(actions, label.get_index() + 1)
	world.add_child(hauling)
	mimic.setup(self)
	mimic.caught.connect(_seized)
	mimic.killed.connect(_die)
	world.add_child(mimic)
	flight.setup(self)
	add_child(flight)
	bullets.setup(self)
	world.add_child(bullets)
	squad.setup(self)
	world.add_child(squad.escort.cuffs)
	world.add_child(worn_badge)
	for man: Soldier in squad.everybody() + squad.guests.all:
		world.add_child(man)
		world.move_child(man, survivor.get_index()) # the survivor walks past in front of everybody
	add_child(squad)
	converts.setup(self)
	add_child(converts)
	parasites.setup(self)
	breath_bar.add_sibling(grip_bar)
	add_child(parasites)
	factions.setup(self)
	add_child(factions)
	room_calls.setup(self)
	add_child(room_calls)
	dangers.setup(self)
	toxic_air.setup(self)
	alife.setup(self)
	medics = Medics.new(self)
	add_child(alife)
	bloody_soles.setup(self)
	add_child(bloody_soles)
	event_log.setup(self)
	add_child(event_log)
	records.setup(self)
	add_child(records)
	add_child(dangers)
	spectator.setup(self)
	add_child(spectator)
	screen.setup(world)
	get_viewport().size_changed.connect(_fit_screen)
	_fit_screen()
	_write_help()
	thought.modulate.a = 0.0
	if SaveGame.pending:
		SaveGame.apply(self, SaveGame.pending)
		SaveGame.pending = {}
		if Menu.shown:
			fade.color.a = 1.0
			create_tween().tween_property(fade, "color:a", 0.0, 0.8)
	else:
		blackout.light_home()
		_enter_home()
		Civilians.lay_dead(self)
		if saves:
			mimic.be_somebody()
			converts.begin()
			parasites.begin()
		if GameMap.now:
			clock.day = int(GameMap.rule("day"))
			clock.hour = float(GameMap.rule("hour"))
		alife.briefing.begin()
		if Menu.shown:
			save.call_deferred()
	if GameMap.trying: # from the map maker, to the spot that was looked at
		var spot: float = GameMap.trying.x
		_enter_trial.call_deferred(Building.place(GameMap.trying.place), spot)
	if not GameMap.has_father():
		mimic.state = Mimic.State.AWAY
		mimic.gone_until = INF
	_saved_on = clock.day
	add_child(menu)
	menu.setup(self)
	add_child(speed)
	console.setup(self)
	add_child(console)
	fps.setup(self)
	add_child(fps) # last, so over everything
	if saves:
		Settings.open()
		Settings.use(self)
		if not Menu.shown:
			Menu.shown = true
			menu.open(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()


## Not while something holds on or has won: whoever quits then is back at the last save.
func save(to := SaveGame.file) -> bool:
	return saves and level != null and not is_at_start() and not _dying and not is_seized() and SaveGame.write(self, to)


## The menu from the start of the program is still open.
func is_at_start() -> bool:
	return menu.at_start


## The line with the keys at the bottom, for development.
func show_help(on: bool) -> void:
	help.visible = on
	_write_help()


## The first time the breath runs out with the mimic about, the survivor says what went wrong.
func _mind_breath() -> void:
	if not knows_breath and survivor.winded and mimic.gap() < NEAR_ENOUGH:
		knows_breath = true
		say("Too early. It has to be close.")


## Each new day, awake or asleep, but not in the middle of being hunted.
func _mind_saving() -> void:
	if clock.day != _saved_on and not _travelling and mimic.state != Mimic.State.HUNT and (not saves or save()):
		_saved_on = clock.day


## Set for a moment by CameraPicture, while everybody in a filmed place takes on their pose.
var filmed := ""


## The place on the screen: where the survivor is, or somebody who is watched for testing.
func shown_place() -> String:
	return filmed if filmed else spectator.place()


func watching_someone() -> bool:
	return spectator.is_on()


func _process(delta: float) -> void:
	if spectator.is_on():
		spectator.run(delta)
		pamphlets.pass_by(delta)
		return
	if keys_work:
		_read_keys(delta)
	throwing.update(delta)
	pistol.update(delta)
	breach.update(delta)
	hail.update(delta)
	yelling.update(delta)
	orders_menu.update(delta)
	trading.update()
	frisk.update()
	mimic.neighbour.follow()
	if _helps_with_gun != _gun_in_hand():
		_write_help()
	_note_habit(delta)
	survivor.space = Vector2(-INF, INF) if _at_corner else level.space_around(survivor.world_x) # no stopping on the way round
	needs.bright = Brightness.OWN_LIGHT if flashlight.on else brightness.at(level.scene_file_path, survivor.world_x)
	needs.dread = 2.2 if survivor.is_hiding() else (1.6 if needs.is_in_dark() else (1.0 if glowsticks.mine() and not _is_lit() else 0.6))
	needs.sees_it = alife.its_sight.is_in_view
	findings.run(delta)
	favors.run(delta)
	welcomes.run(delta)
	board.run()
	pamphlets.run(delta)
	if mimic.gap() < 300.0 and not needs.sees_it: # seeing it is worse, and counted in ItsSight
		needs.dread = 3.0
	if not _at_corner and level.left_to and survivor.world_x < level.walk_from:
		_turn_corner(level.left_to, "FromRight")
	elif not _at_corner and level.right_to and survivor.world_x > level.walk_to:
		_turn_corner(level.right_to, "FromLeft")
	_make_steps(delta)
	traces.follow(delta)
	if absf(survivor.velocity) > 6.0 and survivor.state in [Survivor.State.RUN, Survivor.State.SNEAK]:
		Stats.practise(self, "sprint" if survivor.state == Survivor.State.RUN else "sneak", delta)
	_groan(delta)
	_mind_appliances(delta)
	_mind_watch_glow(delta)
	needs.vitals.measure(survivor, inventory.wearing("watch") != null, needs.levels.sanity < Needs.SLOW_BELOW, delta)
	needs.follow(clock)
	_mind_saving()
	needs.soothing = 0.0 # whatever calms says so again in the next frame
	_mind_alarms(delta)
	alarms.update(delta)
	gadgets.update(delta)
	set_lights.update(delta)
	toxic_air.update(self, delta)
	_mind_pills(delta)
	needs.act_on(survivor)
	fumbling.update(self, delta)
	if Blood.keep_up(survivor.stains, needs):
		survivor.queue_redraw()
	squad.escort.cuffs.slow(survivor)
	_look_closely(delta)
	wiping.update(delta)
	_mind_closet()
	_mind_breath()
	_come_closer(delta)
	if level.scene_file_path == BALCONY and not _looking and not _travelling and not _dying and not get_children().any(func(node: Node) -> bool: return node is Lockpick):
		lean() # after working on the lock
	if story.take_answer():
		say("Someone is answering." if clock.day < 2 else "That isn't the same window.")
	if keys_work:
		_drain_batteries(delta)
		receiver.update(self, delta)
		handsets.update(delta)
	goggles.update(self, delta)
	screen.see_in_the_dark(goggles.strength)
	held_light.update(delta)
	flashlight.update(survivor, unsteady_aim(), delta, held_light.glass())
	flashlight.from_gun = pistol.hands.has_lamp() and light_source() == pistol.gun()
	if flashlight.from_gun:
		flashlight.follow_gun(survivor, pistol.hands.glass(), pistol.hands.barrel_turn())
	pistol.hands.shine(flashlight.on and flashlight.from_gun, flashlight.strength)
	if is_instance_valid(FallenLight.mine_now):
		FallenLight.mine_now.goes_on()
	uv_lamps.update()
	glowsticks.update()
	worn_badge.update(self)
	_brush_plants(delta)
	for node: CanvasItem in get_tree().get_nodes_in_group("night_shine"):
		node.modulate.a = clock.night() # these only stand out once it gets dark
	sight.update(self, delta)
	screen.update(clock, level, survivor, flashlight, delta)
	screen.limit_view(sight.edges())
	if Careers.grows(clock.day):
		survivor.wear(inventory)
	foreground.show_near(screen, level, _looking or survivor.is_hiding(), attention.amount, delta)
	_show_prompt()
	sounds.update(self, delta)
	cursor.show_as(_cursor_look(), int(maxf(1.0, BagScreen.zoom_for(size))))
	breath_bar.show_breath(survivor, screen.to_screen(survivor.position + Vector2(0, -78)), _text_scale)
	grip_bar.show_grip(parasites, screen.to_screen(survivor.position + Vector2(0, -104)), BagScreen.zoom_for(size) + 1.0)
	_rings.show_rings(screen, BagScreen.zoom_for(size), delta)
	if _mimic_view.visible:
		_mimic_view.show_view(self)
	if soldier_view.visible:
		soldier_view.show_view(self)
	watch_face.show_time(clock, inventory.wearing("watch"), not computer.visible, Vector2(size.x, 0), _text_scale)
	_show_corner(delta)
	status.show_status(needs, _is_looking_after_things() or computer.visible, Vector2(size.x, size.y - (_help_height() if help.visible else 0.0)), BagScreen.zoom_for(size), delta)


func _read_keys(delta: float) -> void:
	var busy := _travelling or computer.visible or _looking or OrderScreen.current(self) != null
	survivor.direction = 0.0 if busy else _held(KEY_D, KEY_RIGHT) - _held(KEY_A, KEY_LEFT)
	survivor.wants_to_hold = _held(KEY_Y) > 0.0 and not computer.visible
	if _is_looking_after_things(): # busy with their things: walking only
		survivor.sprinting = false
		aim = survivor.position + Vector2(survivor.look_side() * 300.0, 10)
	looks_closely = not busy and not pistol.is_ready() and not actions.visible and not _held(KEY_ALT) and not _is_looking_after_things() and not _is_close_up() and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if computer.visible or _is_looking_after_things():
		hovered = null
		pointing.forget()
		_mouse_rests = INF # where it was left in the bag means nothing in the room
		_goal = null
		survivor.looks_to = 0.0
		return
	survivor.sprinting = _held(KEY_SHIFT) > 0.0 and not looks_closely and not hauling.is_hauling()
	if survivor.can_run:
		_told_leg = false
	elif survivor.sprinting and survivor.direction != 0.0 and not _told_leg:
		_told_leg = true
		say("I can't run on this leg.")
	survivor.crouching = _crouch_locked or _held(KEY_CTRL) > 0.0 or _is_under_something()
	if not looks_closely or not attention.is_on_button(_mouse): # the eyes stay where they were meanwhile
		aim = screen.to_room(_mouse) if not orders_menu.is_open() else aim # the mouse is in the list then
	_mouse_rests += delta
	if busy or _mouse_rests > 3.0 and not looks_closely or survivor.is_hiding() or hauling.is_hauling() or Handwork.is_going_on():
		pointing.forget()
	else:
		pointing.update(self, aim, delta)
	if _is_close_up():
		pointing.forget()
		_mouse_rests = INF
	hovered = pointing.thing if pointing.is_on_something() else (null if busy or _mouse_rests > 3.0 else _thing_at(aim))
	if hovered and not looks_closely and can_reach(hovered):
		_chosen_in_passing = _chosen_in_passing or _chosen != hovered
		_chosen = hovered
	if hovered != passed:
		passed = null
	if _mouse_rests < 3.0 and hovered != finished and passed == null: # coming back to it starts anew
		finished = null
	_look_to_mouse(busy)
	if looks_closely and not attention.holds and survivor.direction == 0.0 and not wiping.can_wipe() and survivor.velocity == 0.0:
		survivor.direction = _turn_to_mouse()
	if throwing.is_aiming(): # on both feet, and facing where it goes
		survivor.direction = throwing.turn_to()
		survivor.crouching = false
	elif pistol.wants_to_aim():
		survivor.sprinting = false
		if pistol.is_old():
			survivor.direction = 0.0
			survivor.crouching = false
	elif pistol.is_busy(): # the hands are at the magazine
		survivor.sprinting = false
	if throwing.is_aiming() or pistol.wants_to_aim() or orders_menu.is_open():
		hovered = null
		pointing.forget()
		_goal = null
	_go_to_goal(delta)
	if Settings.developer_keys:
		clock.advance(maxf(_held(KEY_T), 1.0 if console.fast else 0.0) * delta * TestConsole.FAST)


func _input(event: InputEvent) -> void:
	alife.greetings.is_back()
	if event is InputEventMouseMotion:
		_mouse = event.position
		_has_mouse = true
		_mouse_rests = 0.0
		orders_menu.points_at(_mouse)
	var click := event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_MIDDLE and orders_menu.button(click.pressed):
		get_viewport().set_input_as_handled()
		return
	if click and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
		orders_menu.close()
	if click and orders_menu.is_open() and click.button_index != MOUSE_BUTTON_RIGHT:
		if click.pressed:
			match click.button_index:
				MOUSE_BUTTON_LEFT: orders_menu.click()
				MOUSE_BUTTON_WHEEL_UP: orders_menu.step(-1)
				MOUSE_BUTTON_WHEEL_DOWN: orders_menu.step(1)
		get_viewport().set_input_as_handled()
		return
	if click and click.button_index == MOUSE_BUTTON_LEFT and (_pressed_button and not click.pressed or click.pressed and looks_closely and keys_work and attention.press(click.position)):
		_pressed_button = click.pressed # letting go belongs to it, too
		get_viewport().set_input_as_handled()
		return
	if click and not click.pressed and click.button_index == MOUSE_BUTTON_LEFT and not throwing.release():
		_click_there()
	if click and not click.pressed and click.button_index == MOUSE_BUTTON_RIGHT and Time.get_ticks_msec() - _right_since < QUICK and click.position.distance_to(_right_at) < 12.0:
		_right_click()
	if click and click.pressed and actions.visible and click.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		actions.click()
		_right_since = 0
		get_viewport().set_input_as_handled()
		return
	if click and click.pressed and not _is_looking_after_things() and not computer.visible and hauling.placing.press(click.button_index):
		get_viewport().set_input_as_handled()
		return
	if click and click.pressed and not _is_looking_after_things() and not computer.visible:
		if click.button_index == MOUSE_BUTTON_LEFT and keys_work and watch_face.is_at(click.position) and not pistol.wants_to_aim():
			if not _travelling and not _looking:
				bag_screen.open()
				bag_screen._open_watch(inventory.wearing("watch"))
			get_viewport().set_input_as_handled()
		elif click.button_index == MOUSE_BUTTON_LEFT and keys_work:
			_mouse_rests = 0.0
			if pistol.wants_to_aim():
				pistol.shoot()
			elif attention.amount > 0.0 or not throwing.press():
				_click_there()
		elif click.button_index == MOUSE_BUTTON_RIGHT and (click.alt_pressed or _held(KEY_ALT) > 0.0):
			_right_since = 0
			if not is_busy_elsewhere() and not is_seized() and not survivor.is_hiding() and not hauling.is_hauling():
				actions.open_at(screen.to_room(click.position))
		elif click.button_index == MOUSE_BUTTON_RIGHT:
			throwing.stop()
			_right_at = click.position
			_right_since = 0 if pistol.is_ready() else Time.get_ticks_msec()
		elif click.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_scroll(1)
		elif click.button_index == MOUSE_BUTTON_WHEEL_UP:
			_scroll(-1)


## The wheel goes through what the mouse is on, and without a mouse through what is in reach.
func _scroll(step: int) -> void:
	_mouse_rests = 0.0 if pointing.is_on_something() else _mouse_rests
	if not pointing.is_on_something():
		_choose_next(step)
	else:
		pointing.scroll(step)


func _click_there() -> void:
	if pointing.rows and not _travelling and not _looking and not survivor.is_hiding():
		_goal = null
		pointing.do_it()
	else:
		_click(_thing_at(aim))


## A quick one: picks up what the mouse is on, takes it apart, or puts down what is in the hands.
func _right_click() -> void:
	if is_busy_elsewhere() or is_seized() or survivor.is_hiding() or _closet:
		return
	if hauling.is_hauling():
		hauling.put_down()
		return
	if pointing.person: # everything there, from talking to what is behind them
		actions.open_at(aim)
		return
	var fitting := hauling.fitting_at(aim)
	var small := _thing_at(aim) as Litter
	if small and not small.is_flat(): # what is flat is evidence, and is only cleared away on purpose
		_click(small)
		return
	if fitting == null:
		return
	if fitting.distance_from(survivor.world_x) < fitting.reach:
		fitting.use(self)
	else:
		_goal = fitting


## Where the eyes and the shoulder really point: after a few drinks not quite where they should.
func unsteady_aim() -> Vector2:
	return aim + needs.drink.sway()


## Beside and below the watch.
func _show_corner(delta: float) -> void:
	var zoom := _text_scale
	var beside := WatchFace.FACE.x + 20.0 if watch_face.visible else 12.0
	place_label.show_place(level, climate.words(self), not computer.visible, Vector2(size.x - beside * zoom, 8.0 * zoom), zoom, delta)
	noise_meter.show_noise(GASPS if survivor.winded else 0.0, not computer.visible, Vector2(size.x - 14.0 * zoom, (46.0 + power_bar.tall()) * zoom), zoom, delta)
	power_bar.show_power(self, Vector2(size.x - 14.0 * zoom, 44.0 * zoom), zoom)


## How well the survivor could be seen by somebody looking, from 0 to 1.
func exposure() -> float:
	if survivor.is_hidden():
		return 0.0
	if flashlight.on and flashlight.kind.shows >= 1.0:
		return 1.0
	var x := survivor.world_x
	var space := sight.walls_around(level, x)
	var lit := maxf(glowsticks.at(level.scene_file_path, x), flashlight.kind.shows if flashlight.on else 0.0)
	for light: PixelLight in get_tree().get_nodes_in_group("pixel_lights"):
		var at := light.global_position.x
		if light.kind == PixelLight.Kind.DOOR_GAP or light is PhoneLight or not level.is_ancestor_of(light) or at < space.x or at > space.y:
			continue
		var shine := light.lights_up()
		lit = maxf(lit, light.current_energy() * shine.y * smoothstep(shine.x, shine.x * 0.35, absf(at - x)))
	if bag_screen.visible and bag_screen.page is PhonePage:
		lit = maxf(lit, 0.35)
	var day := 1.0 - clock.night()
	if level.outdoors:
		lit = maxf(lit, maxf(day, 0.2))
	for window: WindowLight in get_tree().get_nodes_in_group("window_lights"):
		if level.is_ancestor_of(window):
			lit = maxf(lit, day * window.open * smoothstep(DAYLIGHT, 60.0, window.away_from(x)))
	return clampf(lit, 0.0, 1.0) * (Cover.SHADE if cover and cover.hides() else (0.6 if survivor.crouching else 1.0))


## At the railing or at a window.
func is_looking_out() -> bool:
	return _looking


## A sound that others can hear, without rings. `noise` comes through here as well.
func be_heard(at: Vector2, loudness: float, sudden := false) -> void:
	var plain := loudness - covered if at == survivor.position else loudness
	if plain > 0.0:
		mimic.hear(level.scene_file_path, at.x, plain, sudden, "player" if absf(at.x - survivor.world_x) < Mimic.LURE_AWAY else Mimic.A_THING) # steps and hands, or a thing further off
		squad.senses.hear_survivor(level.scene_file_path, at.x, plain)
		converts.hear(level.scene_file_path, at.x, plain, "player" if absf(at.x - survivor.world_x) < Mimic.LURE_AWAY else Alife.SOMEBODY)
	if at == survivor.position:
		noise_meter.add(loudness)


## What comes out of a radio that the survivor carries, without headphones. It gives them away wherever they hide, so it is
## better off then.
func be_heard_by_radio(loudness: float) -> void:
	if loudness > covered:
		squad.senses.hear_survivor(level.scene_file_path, survivor.position.x, loudness - covered)
	radio_sounds(survivor.world_x, loudness)
	noise_meter.add(loudness)


## For the Mimic and converts anything that comes out of a radio here is as loud as somebody who walks: they hear it in the same
## place and through one door. What is hardly there they don't hear.
const RADIO_SOUNDS := 0.45
const RADIO_LEAST := 0.25


func radio_sounds(at_x: float, loudness: float) -> void:
	var is_mine := absf(at_x - survivor.world_x) < Mimic.LURE_AWAY
	var plain := RADIO_SOUNDS - (covered if is_mine else 0.0)
	if loudness < RADIO_LEAST or plain <= 0.0:
		return
	mimic.hear(level.scene_file_path, at_x, plain, false, "player" if is_mine else Mimic.A_THING)
	converts.hear(level.scene_file_path, at_x, plain, "player" if is_mine else Alife.SOMEBODY)


## Something the survivor hears in the picture. What is outside of it gets a mark at the edge from HeardSounds.
func hint_sound(at: Vector2, loudness: float) -> void:
	var left := screen.to_room(Vector2(0, 0)).x + 10.0
	var right := screen.to_room(Vector2(size.x, 0)).x - 10.0
	var past := maxf(left - at.x, at.x - right)
	if past <= 0.0: # everything else has a mark at the edge, see HeardSounds
		show_sound(at, loudness)


## A sound from anywhere in the building, as far as it can be heard here.
func hint_from(where: String, at_x: float, loudness: float) -> void:
	var here := level.scene_file_path
	if where == here:
		hint_sound(Vector2(at_x, 300), loudness)
		return
	var got := building.carry(where, at_x, loudness, here, survivor.world_x)
	if got[0] > 0.1:
		hint_sound(Vector2(got[1], 290), got[0])


## Places are built once and then kept, also while nobody is there.
func place_called(path: String) -> Level:
	if not _places.has(path):
		var place := Flats.make(path)
		_places[path] = place
		Extras.add_to(place, path)
		if path == Mimic.LOG_IN:
			mimic.write_log(place)
		SaveGame.restore_place(place, kept_places.get(path, {}))
		ItsTrap.put_up_all(place, path, mimic)
		Den.fit_out(place, path, mimic)
		hauling.fit_out(place, path)
		actions.fit_out(place, path)
		bullets.scars.fit_out(place, path)
		left_notes.fit_out(place, path)
		pamphlets.fit_out(place, path)
		trash.fit_out(place, path)
		var box := place.get_node_or_null("JunctionBox") as JunctionBox
		if box:
			building.plugs[path] = box.plug
			box.changed.connect(_on_plug.bind(path))
		var generator := place.get_node_or_null("Generator") as Generator
		if generator:
			generator.running_changed.connect(_on_generator.bind(place.floor_number))
		for node in place.get_children():
			if node is WallCamera:
				node.watched.connect(mimic.be_watched)
			elif node is WeakWall:
				node.opened.connect(func() -> void: building.open_wall(path, node.position.x, node.twin_place, (place_called(node.twin_place).get_node(node.twin_name) as Node2D).position.x))
		if building.knows(path):
			place_called(building.section_of(path)) # it knows about the plug
			place.power = building.has_power(path)
	return _places[path]


func is_loaded(path: String) -> bool:
	return _places.has(path)


func _on_plug(on: bool, path: String) -> void:
	building.plugs[path] = on
	_mind_power()
	if on and building.section_of(level.scene_file_path) == path: # a box somewhere else says nothing about the lamps in here
		light_changed(true)


func _on_generator(on: bool, floor_number: int) -> void:
	mains.engine_changed(floor_number, on)
	blackout.feed(floor_number, on)
	_mind_power()


## Whether there is pressure in the pipes. Without it taps still give what is left in them, see Blackout.left_in.
func has_water() -> bool:
	return water_works


## Every place that was made follows its box, its cabinet and its generator, also one that nobody is in and the one of somebody who
## is watched (see Spectator). What comes on or goes out in the picture is heard.
func _mind_power() -> void:
	if level == null: # nobody has entered yet
		return
	var seen := level.scene_file_path if level.is_inside_tree() else spectator.place()
	for path: String in _places.keys():
		var place: Level = _places[path]
		if not building.knows(path) or place.power == building.has_power(path):
			continue
		place.set_power(building.has_power(path))
		if path == seen:
			_mind_door_gaps(place)
			sounds.play_from(path, "power_comes" if place.power else "power_goes", self, spectator._x() if spectator.is_on() else survivor.world_x, 0.6)


## Light under a front door is that of the lamps behind it.
func _mind_door_gaps(place := level) -> void:
	for gap in place.get_children():
		if not gap is PixelLight or gap.kind != PixelLight.Kind.DOOR_GAP:
			continue
		for door in place.get_children():
			if door is RoomDoor and absf(door.position.x - gap.position.x) < 60.0 and door.leads_to:
				gap.switched_on = _shines_out(door.leads_to)


## Any lamp left on in there shows. Rooms nobody has been in yet are dark, unless they have power of their own.
func _shines_out(path: String) -> bool:
	if not building.has_power(path) or not (is_loaded(path) or kept_places.has(path) or Building.short(path) in Building.OWN_POWER):
		return false
	return place_called(path).get_children().any(func(light: Node) -> bool:
		return light is PixelLight and light.kind != PixelLight.Kind.DOOR_GAP and light.reach > 60.0 and light.needs_power and light.switched_on)


## A light went on or off in this place. The mimic may see it.
func light_changed(on: bool) -> void:
	if on and level.power:
		mimic.see_light(level.scene_file_path, survivor.world_x)


## The mimic broke a door that had a lock on it, or turned that from inside. Seen or not, it stays open.
func unlock_broken(room: String) -> void:
	var home: Array = Building.ROOMS[Building.short(room)]
	var door := place_called(Building.place(home[1])).get_node_or_null("To" + home[0]) as LockedDoor
	if door:
		door.locked = false


func is_between_places() -> bool:
	return _travelling or _looking


## Hands free and both feet in the room.
func can_throw() -> bool:
	return not survivor.is_bound() and not is_busy_elsewhere() and not survivor.is_hiding() and not is_seized() and _closet == null and not hauling.is_hauling()


func is_busy_elsewhere() -> bool:
	return _travelling or _looking or computer.visible or _is_looking_after_things()


func _is_under_something() -> bool:
	return level.low or get_tree().get_nodes_in_group("side_doors").any(func(door: SideDoor) -> bool: return door is LowGap and door.is_over(survivor.world_x))


func _make_steps(delta: float) -> void:
	var fast := absf(survivor.velocity)
	if fast < 6.0 or survivor.is_acting():
		_to_step = 8.0
		return
	_to_step -= fast * delta
	if _to_step > 0.0:
		return
	var part := clampf((fast - survivor.speed) / (survivor.sprint_speed - survivor.speed), 0.0, 1.0)
	var sneaks := survivor.crouching
	_to_step = SNEAK_STEP if sneaks else lerpf(32.0, 63.0, part)
	sounds.play("sneak" if sneaks else "step", self, survivor.world_x, 0.22 if sneaks else lerpf(0.34, 0.85, part))
	be_heard(survivor.position, (STEPS_HEARD.x if sneaks else lerpf(STEPS_HEARD.y, STEPS_HEARD.z, minf(part * 1.6, 1.0))) * Careers.much("steps") * (inventory.leaves("steps") if inventory.wearing("shoes") else SOCKS))


## Rings on the screen only. What others can hear goes through `noise`.
func show_sound(at: Vector2, loudness: float) -> void:
	_rings.add(at, loudness)


func _escape() -> Array:
	if survivor.is_bound() or inventory.plates() or mimic.grab.is_deadly() or mimic.grab.is_on() and not Grab.CAN_BREAK_FREE:
		return []
	for way: Array in ESCAPES:
		if inventory.at_hand(way[0]):
			return way
	return []


func is_seized() -> bool:
	return mimic.state == Mimic.State.GRAB or parasites.has_survivor()


## In somebody's grip, or not on their feet again yet.
func is_held_fast() -> bool:
	return is_seized() or mimic.grab.has(survivor) or mimic.lash.has(survivor) or converts.is_drawing(survivor) or survivor.is_held


func _seized() -> void:
	seized_by(mimic.x)


## Something has hold of the survivor from there: whatever they had open is shut.
func seized_by(from_x: float) -> void:
	bag_screen.close()
	body_screen.close()
	computer.visible = false
	if _closet:
		_closet.cover(false)
		_closet.open()
		_closet = null
	_goal = null
	_looking = false
	FallenLight.mine(self)
	survivor.seize(from_x)


## Blood that is gone at once when it gets through to the skin.
const BITE_SPILLS := 0.06


## E, while something holds on. Without anything at hand there is no way out.
func _fight() -> void:
	var way := _escape()
	if way.is_empty():
		return
	inventory.lose(way[0])
	var arm := "left_arm" if randf() < 0.5 else "right_arm"
	if not armoured():
		body.hurt(arm, "deep" if randf() < 0.6 else "cut")
		needs.spill(BITE_SPILLS)
	var part: String = ["torso", "right_leg", "left_leg"].pick_random()
	if part != "torso" or not armoured():
		body.hurt(part, "cut" if randf() < 0.6 else "sprain")
	needs.take({"sanity": -0.16, "rest": -0.1})
	survivor.winded = true
	_drop_something()
	mimic.fight_off()
	_fit_screen() # the label goes back to its own size
	survivor.let_go()
	noise.emit(survivor.position, 0.9)
	say("Run.")


## What being grabbed in plates costs.
const PLATES_COST := {"sanity": -0.1}


## The plates on the survivor's chest took the grab, once: whoever had hold of them has only torn cloth in the hands. The one who
## grabbed goes on by itself.
func vest_holds() -> void:
	var worn := inventory.plates()
	inventory.break_plates()
	needs.take(PLATES_COST)
	sounds.play("cloth", self, survivor.world_x, 1.0)
	sounds.play("knock_metal", self, survivor.world_x, 0.9)
	sounds.play("crunch_1", self, survivor.world_x, 0.6)
	survivor.let_go()
	noise.emit(survivor.position, 0.9)
	event_log.note("mimic", "%s saves the player from a grab and breaks" % ("The uniform's armor" if worn.is_outfit() else "The vest"), level.scene_file_path)
	say("It only got the vest. Run.")


## In a soldier's uniform one is taken for a soldier, by whoever does not know the soldiers.
func looks_like_soldier() -> bool:
	return inventory.outfit() != null


## Whether a blow to the body or the arms ends in what is worn there. Better things stop more of them.
func armoured() -> bool:
	var held := inventory.worn.any(func(item: Item) -> bool: return item != null and randf() > item.lets_through())
	if held:
		inventory.wear_out(0.04)
	return held


## Something falls out of a pocket in the struggle, never the phone or a card.
func _drop_something() -> void:
	var full := range(inventory.pockets.size()).filter(func(i: int) -> bool: return inventory.pockets[i] != null and not inventory.pockets[i].id in ["phone", "wallet", "keycard", "master_key"])
	if full.is_empty():
		return
	var i: int = full.pick_random()
	Stash.drop(level, inventory.pockets[i], survivor.world_x)
	inventory.pockets[i] = null


## Seconds from the last bullet until it gets dark.
const FALLEN_FOR := 1.3
## What a night in its arms costs, and how low that can bring somebody.
const DEATH_TAKES := {"health": 0.4, "blood": 0.2, "food": 0.25, "water": 0.25, "rest": 0.2, "sanity": 0.35}
const DEATH_LEAVES := 0.12
## Whoever brought them home saw to the bleeding.
const DEATH_LEAVES_BLOOD := 0.5


## Hit by a burst. When nothing is left, it ends like a night with the thing: at home, hours later.
func be_shot(takes: float, from_x := INF, wound := "shot") -> void:
	if _dying or is_seized():
		return
	var part: String = ["torso", "left_arm", "right_arm", "left_leg", "right_leg"].pick_random()
	var share := 1.0
	for item: Item in inventory.worn:
		share = minf(share, item.bullet_share(part) if item else 1.0)
	var stopped := share < 0.45
	inventory.wear_out(0.05)
	needs.levels.health = maxf(0.0, needs.levels.health - takes * share)
	if not stopped:
		needs.spill(takes * share * Needs.SPILLS)
	body.hurt(part, "sprain" if stopped else wound)
	needs.take({"sanity": -0.08})
	if wound == "shot": # a blade has sounded already
		sounds.play("vest_hit" if stopped else "flesh_hit", self, survivor.world_x, 0.9)
	if from_x != INF:
		event_log.was_hit_from(survivor, from_x)
	if from_x == INF:
		from_x = survivor.world_x + survivor.facing
	if needs.levels.health > 0.0:
		survivor.be_struck(from_x)
	else:
		_was_shot = true
		FallenLight.mine(self)
		survivor.collapse(from_x)
		_die()


## Hours later the survivor wakes up at home, worse off, and without knowing why. The game as it was last saved goes
## on the list in the menu first, for whoever would rather have that back.
func _die() -> void:
	if _dying:
		return
	event_log.died(survivor)
	_travelling = true
	_dying = true
	flashlight.on = flashlight.on and is_instance_valid(FallenLight.mine_now) # that one shines on until it is dark
	if building.knows(level.scene_file_path): # whoever comes back there finds it
		bullets.scars.died(level.scene_file_path, survivor.world_x, -survivor.facing, not _was_shot)
	if _was_shot: # down first, and then dark
		await get_tree().create_timer(FALLEN_FOR).timeout
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.7)
	await tween.finished
	flashlight.on = false
	survivor.let_go()
	await get_tree().create_timer(1.6).timeout
	if saves:
		SaveGame.shelve()
	_drop_something()
	var hours := randf_range(8.0, 12.0)
	clock.advance(hours)
	_enter_home()
	_fit_screen()
	for id: String in DEATH_TAKES:
		needs.levels[id] = minf(needs.levels[id], maxf(DEATH_LEAVES, needs.levels[id] - DEATH_TAKES[id]))
	needs.levels.blood = maxf(needs.levels.blood, DEATH_LEAVES_BLOOD)
	needs.drowsy = 0.0
	body.hurt("torso", "cut")
	body.hurt(["left_arm", "right_arm", "left_leg", "right_leg"].pick_random(), "cut" if randf() < 0.5 else "sprain")
	mimic.pass_hours(hours)
	_dying = false
	save()
	tween = create_tween()
	tween.tween_property(fade, "color:a", 0.0, 1.2)
	await tween.finished
	_travelling = false
	say(("%s. They shot me. Who carried me home?" if _was_shot else "%s. It had me. How did I get home?") % WatchPage.clock_words(clock.hour))
	_was_shot = false


func _click(thing: Interactable) -> void:
	_goal = null
	_held_up = 0.0
	if thing == null or _travelling or _looking or survivor.is_hiding():
		return
	if can_reach(thing):
		_choose(thing)
		_use_chosen()
	else:
		_goal = thing
		if not hauling.is_hauling():
			hail.takes(thing)


## The survivor is on the way to this, or the mouse is on it.
func wants(thing: Interactable) -> bool:
	return thing in [_goal, _chosen, hovered]


## Walks to what was clicked. Any step by hand, or a closed door in the way, ends it.
func _go_to_goal(delta: float) -> void:
	if not is_instance_valid(_goal) or not _goal.is_inside_tree() or not _goal.is_known() or survivor.direction != 0.0 or survivor.is_acting() or survivor.is_hiding():
		_goal = null
		return
	if can_reach(_goal) and absf(_goal.global_position.x - survivor.world_x) < maxf(_goal.reach * 0.7, 8.0): # not distance_from, which only ranks things
		if survivor.velocity < 20.0 and survivor.is_free():
			var thing := _goal
			_goal = null
			_choose(thing)
			_use_chosen()
		return
	survivor.direction = signf(_goal.global_position.x - survivor.world_x)
	_held_up = _held_up + delta if survivor.velocity < 5.0 else 0.0
	if _held_up > 1.0:
		_goal = null


## What is at a point of the room, if the survivor can make it out from here.
func _thing_at(at: Vector2) -> Interactable:
	var best: Interactable = null
	var least := 1.0
	for thing: Interactable in get_tree().get_nodes_in_group("interactables"):
		var spot := thing.global_position + thing.mark_at
		var off := ((at - spot - thing.grab_at) / thing.grab).abs()
		var far := maxf(off.x, off.y)
		if far < least and thing.reach > 0.0 and not thing is Fitting and thing.is_known() and thing.prompt() != "" and (absf(spot.x - survivor.world_x) < 60.0 or is_lit_at(spot)):
			best = thing
			least = far
	return best if best else hauling.fitting_at(at)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key := (event as InputEventKey).physical_keycode
	if orders_menu.press_key(key):
		return
	if spectator.is_on() and (key == KEY_ESCAPE or key != KEY_0 and not (event as InputEventKey).alt_pressed):
		spectator.press(key)
		return
	if is_seized():
		if parasites.has_survivor() and key in [KEY_E, KEY_Q]:
			parasites.wriggle(key)
		elif key == KEY_E:
			_fight()
		elif key == KEY_ESCAPE:
			menu.open()
		return
	if body_screen.visible:
		if key in [KEY_TAB, KEY_I, KEY_B, KEY_ESCAPE, KEY_E, KEY_R]:
			body_screen.close()
		return
	if bag_screen.visible:
		if key in [KEY_TAB, KEY_I, KEY_ESCAPE, KEY_E, KEY_R]:
			bag_screen.close()
		return
	if (event as InputEventKey).alt_pressed or _held(KEY_ALT) > 0.0:
		if Settings.developer_keys:
			_test(key)
		return
	if actions.press(key) or hauling.placing.press_key(key):
		return
	if climb and key in [KEY_TAB, KEY_I, KEY_R, KEY_X] or _use_rope(key):
		return
	if key in [KEY_SPACE, KEY_J, KEY_K, KEY_Z, KEY_H, KEY_U] and not Settings.developer_keys:
		return
	match key:
		KEY_ESCAPE: menu.open()
		KEY_TAB, KEY_I: open_bag()
		KEY_B: open_body()
		KEY_R when _looking:
			_light_up()
		KEY_R when pistol.press_reload():
			pass
		KEY_R:
			_target = _selected()
			if _target and _target.second_prompt() != "" and not _travelling and _hands_free_for(_target):
				_target.second_use(self)
				note_used(_target)
		KEY_E: use_nearest()
		KEY_X, KEY_DOWN: _scroll(1)
		KEY_UP: _scroll(-1)
		KEY_F: _switch_flashlight()
		KEY_F5:
			if GameMap.trying and not event.is_echo():
				MapEditor.come_back(get_tree())
		KEY_G: receiver.switch(self)
		KEY_O: handsets.press()
		KEY_N: goggles.switch(self)
		KEY_C: _crouch_locked = not _crouch_locked
		KEY_SHIFT: _crouch_locked = false
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7:
			if can_throw():
				throwing.choose_pocket(key - KEY_1)
		KEY_P: open_phone()
		KEY_M: minimap.switch()
		KEY_V: alife.orders.open()
		KEY_Q: yelling.yell()
		KEY_SPACE, KEY_J, KEY_K, KEY_Z, KEY_H, KEY_U: console.run_key(key)
		KEY_F11:
			Settings.switch_full_screen(self)


## For development: Alt and a number. See TestConsole.
func _test(key: Key) -> void:
	console.run_key(key)


## Uses whatever the prompt is showing.
func use_nearest() -> void:
	if _closet:
		if survivor.come_out():
			_closet.open()
		return
	if climb:
		climb.grab_hold()
		return
	if _looking:
		stop_looking()
		return
	if Time.get_ticks_msec() - _finished_at < MOVES_ON and is_instance_valid(finished) and finished.is_exhausted() and next_after(finished): # still meant for the last one
		return
	if _acts_on_pointed():
		pointing.do_it()
		return
	_use_chosen(true)


## With `by_key` it does what E stands for on the label, which can be what R does. A picked line is done as it is.
func _use_chosen(by_key := false) -> void:
	_target = _selected()
	if _target is Person and not _travelling and _hands_free_for(_target) and hail.takes(_target):
		_chosen_in_passing = true
	elif _target and survivor.is_turning(): # done as soon as the survivor has turned
		_use_after_turn(_target, by_key)
	elif _target and not _travelling:
		if _hands_free_for(_target):
			traces.touch(level.scene_file_path, survivor.world_x)
			_use(_target, by_key)


func _use(thing: Interactable, by_key: bool) -> void:
	if by_key and thing.leads_with_second():
		thing.second_use(self)
	else:
		thing.use(self)
	note_used(thing)
	if is_instance_valid(_chosen) and _chosen != thing and _chosen.is_exhausted(): # E has gone on to this one
		_chosen = thing
	_chosen_in_passing = true


func note_used(thing: Interactable) -> void:
	finished = thing
	_finished_at = Time.get_ticks_msec()


## The nearest other thing with something left to do, or null. Whatever E is busy with already stays that.
func next_after(thing: Interactable) -> Interactable:
	var near := _in_reach()
	if is_instance_valid(finished) and finished in near:
		near.push_front(finished)
	for one in near:
		if one != thing and not one.is_exhausted() and one.prompt() != "":
			return one
	return null


## Whether E belongs to the line the mouse has picked, and not simply to the nearest thing.
func _acts_on_pointed() -> bool:
	var one := pointing.row()
	return one and not _travelling and (looks_closely or pointing.talks_first or pointing.moved_on or pointing.picked > 0 and one.thing and can_reach(one.thing) or (one.thing == null or one.second) and pointing.is_near())


## With something big in both hands only doors and switches work.
func _hands_free_for(thing: Interactable) -> bool:
	if survivor.yields.is_down():
		return false
	if not squad.escort.cuffs.allows(thing):
		return false
	if hauling.allows(thing):
		return true
	say("My hands are full.")
	return false


func _use_after_turn(thing: Interactable, by_key := false) -> void:
	var tries := Time.get_ticks_msec() + 700
	while survivor.is_turning() and Time.get_ticks_msec() < tries:
		await get_tree().process_frame
	if is_instance_valid(thing) and not survivor.is_turning() and not _travelling and not is_seized() and _selected() == thing and _hands_free_for(thing):
		_use(thing, by_key)


func _light_up() -> void:
	if smoking.is_lit():
		smoking.put_out()
	elif _can_smoke():
		_upright = false
		smoking.light_up()


func _can_smoke() -> bool:
	return inventory.has("cigarettes") and Smoking.FIRE.any(inventory.has)


## Lights a cigarette picked in the inventory. Gives the reason when that is not possible.
func smoke_from_bag() -> String:
	if not Smoking.FIRE.any(inventory.has):
		return "Nothing to light it with."
	if not _looking:
		return "Not in here. Out on the balcony."
	if smoking.is_lit():
		return "One is lit already."
	smoking.light_up()
	return ""


func _help_height() -> float:
	return 40.0 if _tests_shown else 23.0


## The player's keys, then nothing, then the testing keys as well, and round again.
func _next_help() -> void:
	if help.visible:
		help.visible = false
		_tests_shown = not _tests_shown
	else:
		help.visible = true
	_write_help()


## The gun that the help line is about.
var _helps_with_gun := ""


func _gun_in_hand() -> String:
	return Guns.ALL[pistol.gun().id].help if pistol.gun() else ""


func _write_help() -> void:
	_helps_with_gun = _gun_in_hand()
	help.text = (GUN_HELP % _helps_with_gun if _helps_with_gun else "") + HELP + ("\n" + TEST_HELP if _tests_shown else "")
	help.size = Vector2.ZERO
	_fit_screen()


## The inventory or the body screen is open. The game goes on, but the hands are busy.
func _is_looking_after_things() -> bool:
	return bag_screen.visible or body_screen.visible


## Something small is shown beside the survivor, and the mouse belongs to it.
func _is_close_up() -> bool:
	return get_children().any(func(node: Node) -> bool: return node is CloseUp or node is Lockpick or node is Handwork)


func _cursor_look() -> Cursor.Look:
	if computer.visible:
		return Cursor.Look.NONE
	if Handwork.is_going_on():
		return Cursor.Look.GRIP if Handwork.current.grips else Cursor.Look.HAND
	if _is_looking_after_things():
		return Cursor.Look.GRIP if bag_screen.is_holding() else Cursor.Look.HAND
	if _is_close_up() or speech.is_at(_mouse) and _mouse_rests < Cursor.LEAVES:
		return Cursor.Look.HAND
	if attention.amount > 0.0:
		return Cursor.Look.GAZE
	if hovered:
		return Cursor.Look.NEAR if can_reach(hovered) else Cursor.Look.FAR
	return Cursor.Look.IDLE if _mouse_rests < Cursor.LEAVES else Cursor.Look.NONE


## Concentrating: slower steps, the camera a little closer, and the room falls away around the gaze.
func _look_closely(delta: float) -> void:
	var can := looks_closely and not _travelling and not _looking and not _is_looking_after_things() and not computer.visible and not survivor.is_hiding()
	attention.look(self, can, delta)
	# What the eyes rest on is what E and R are about, also after letting go.
	if can and attention.focused and attention.focused in _in_reach():
		_choose(attention.focused)
	var aims := pistol.wants_to_aim() and pistol.opens == null and not _travelling and not _looking and not is_seized()
	screen.reach_out((screen.reached if attention.holds else _far_look()) if can else (_far_look() * GUN_LOOK if aims else mimic.lash.looks_at_it()), delta)
	if can:
		survivor.pace *= 0.6
	if hauling.is_hauling():
		survivor.pace *= Undertaking.SLOWER if undertaking.tows else Hauling.SLOWER
	survivor.pace *= parasites.webs.slows(survivor, level.scene_file_path, survivor.world_x)
	if not _looking and not _travelling:
		_zoom_to = (1.12 if mimic.grab.is_on() else 1.35) if is_seized() else (lerpf(1.12, 1.0, minf(absf(_far_look()) / 80.0, 1.0)) if can else 1.0)
		if can or is_seized():
			_zoom_at = mimic.grab.middle() if mimic.grab.is_on() else survivor.position
	screen.concentrate(attention.amount, Attention.eyes_of(survivor), attention.gaze, Attention.radius_now())


## The head follows the mouse, whatever the legs do, and with it all that can be seen. In a talk it stays with the other one.
func _look_to_mouse(busy: bool) -> void:
	var talk := Conversation.current(self)
	var off := aim.x - survivor.world_x
	if talk and talk.with:
		survivor.looks_to = signf(talk.with.x - survivor.world_x)
	elif busy or not _has_mouse or _is_close_up() or Handwork.is_going_on():
		survivor.looks_to = 0.0
	elif absf(off) > LOOKS_BACK and not attention.holds and not actions.visible: # with the mouse on the body it stays as it is
		survivor.looks_to = signf(off)


## Looking closely while standing still, the whole body turns to where the eyes are.
func _turn_to_mouse() -> float:
	var off := aim.x - survivor.world_x
	return signf(off) if absf(off) > LOOKS_BACK and signf(off) != survivor.body_side() else 0.0


## How far the view moves towards the mouse: nothing in the middle, most at the edge of the window.
func _far_look() -> float:
	if attention.is_on_button(_mouse):
		return screen.reached
	var off := _mouse.x / maxf(size.x, 1.0) * 2.0 - 1.0
	return signf(off) * clampf((absf(off) - 0.35) / 0.55, 0.0, 1.0) * FAR_LOOK * Stats.sees_far()


## Whatever runs at home goes on in every place that was entered.
func _mind_appliances(delta: float) -> void:
	_to_work += delta
	if _to_work < 1.0:
		return
	covered = 0.0
	for path: String in _places:
		for node: Node in (_places[path] as Level).get_children():
			if node is Appliance:
				node.work(self, path, _to_work)
				if _places[path] == level:
					covered = maxf(covered, node.masks())
			elif node is SlitWindow and node.is_open:
				climate.push(path, SlitWindow.COOLS)
	climate.update(self, _places.keys())
	_to_work = 0.0


## The watch glows for a moment. Just enough to see the floor, and enough to be seen.
func light_watch() -> void:
	_watch_glow.switched_on = true
	_watch_glows = 5.0
	if mimic.gap() < 320.0:
		mimic.see_light(level.scene_file_path, survivor.world_x)


func _mind_watch_glow(delta: float) -> void:
	_watch_glows -= delta
	_watch_glow.position = survivor.position + Vector2(survivor.body_side() * 10.0, 2)
	_watch_glow.energy = 0.5 * clampf(_watch_glows * 1.5, 0.0, 1.0)
	_watch_glow.switched_on = _watch_glows > 0.0 and inventory.wearing("watch") != null


## A stretch of time goes by behind closed eyes, or over a book.
func pass_quietly(hours: float) -> void:
	_travelling = true
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.7)
	await tween.finished
	clock.advance(hours) # needs follow the clock
	tween = create_tween()
	tween.tween_interval(0.4)
	tween.tween_property(fade, "color:a", 0.0, 0.8)
	await tween.finished
	_travelling = false


## Hard, loud work for some hours. Everybody else lives through them too, and something may come to look. Gives how long it was.
func work_for(hours: float) -> float:
	_travelling = true
	var comes := Camp.visit(self, hours)
	var worked := minf(minf(hours, comes), blackout.comes_in() + 0.001)
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.7)
	await tween.finished
	clock.advance(worked)
	medics.pass_hours()
	needs.pass_time(worked)
	converts.pass_hours(worked)
	parasites.pass_hours(worked)
	alife.pass_hours(worked)
	mimic.pass_hours(worked)
	for one: Soldier in alife.everybody():
		if one.mind:
			one.mind.work.went_on("player", level.scene_file_path, survivor.world_x, worked)
	if comes <= worked:
		mimic.come_near(level.scene_file_path, survivor.world_x)
	tween = create_tween()
	tween.tween_interval(0.4)
	tween.tween_property(fade, "color:a", 0.0, 0.8)
	await tween.finished
	_travelling = false
	if comes <= worked:
		say("Something heard that. It is coming.")
	return worked


## The mimic tries to say something.
func hear_words(place: String, at_x: float) -> void:
	if said.is_empty():
		return
	var from := at_x
	if place != level.scene_file_path:
		from = building.carry(place, at_x, 1.0, level.scene_file_path, survivor.world_x)[1]
	whisper.speak(self, said.pick_random(), from)
	sounds.play_from(place, "mimic_click", self, at_x, 0.5)


## Whether some light falls on a point of the room.
func is_lit_at(at: Vector2) -> bool:
	if flashlight.on:
		var away := at - flashlight.at
		if away.length() < 40.0 or (away.length() < 330.0 * flashlight.far() and away.normalized().dot(flashlight.direction()) > 0.86):
			return true
	for light: PixelLight in get_tree().get_nodes_in_group("pixel_lights"):
		if light.kind == PixelLight.Kind.BEAM: # only what it points at
			var away := at - light.global_position
			if light.current_energy() > 0.0 and away.length() < light.reach * 0.7 and away.normalized().dot(light.points) > 0.96:
				return true
			continue
		var reach := light.reads_to()
		if light.kind != PixelLight.Kind.DOOR_GAP and light.current_energy() > 0.0 and (absf(light.global_position.x - at.x) if light.kind == PixelLight.Kind.LAMP else light.global_position.distance_to(at)) < reach:
			return true
	return _is_daylit(at.x)


## By day it is bright anywhere outside, and in front of every window that nothing covers.
func _is_daylit(x: float) -> bool:
	if clock.night() > 0.5:
		return false
	return level.outdoors or get_tree().get_nodes_in_group("window_lights").any(func(window: WindowLight) -> bool:
		return window.open > 0.5 and window.away_from(x) < DAYLIGHT)


## Steps into a closet. The doors follow the survivor in `_mind_closet`.
func hide_in(closet: Closet) -> void:
	if survivor.hide_at(closet.global_position.x):
		sounds.play("soft" if closet.bare else "door", self, survivor.world_x, 0.35)
		_closet = closet
		_closet.open()
		flashlight.on = false


## Steps out through the glass door. The two places dissolve into each other.
func go_out(door: BalconyDoor) -> void:
	if not survivor.is_free():
		return
	_travelling = true
	balcony_of = Building.short(level.scene_file_path)
	door.is_open = true
	_upright = true
	survivor.act([{clip = "to_back", time = 0.4, x = door.global_position.x}, {clip = "away", time = 0.35, back = 10.0, hold = true}])
	await get_tree().create_timer(0.62).timeout
	await _dissolve_to(BALCONY, "WayIn")
	lean()
	_travelling = false


func go_in() -> void:
	var door := balcony_door()
	_travelling = true
	_looking = false
	smoking.step_back()
	await get_tree().create_timer(0.35).timeout
	door.slide_open()
	await _dissolve_to(Building.place(balcony_of), "BalconyDoor")
	smoking.leave()
	_zoom_to = 1.0
	_zoom = 1.0
	_fit_screen()
	door.is_open = false
	survivor.act([{clip = "toward", time = 0.4, back = 0.0}, {clip = "turn", time = 0.2, backwards = true}], 8.0)
	_travelling = false


## The door between the balcony and the apartment it belongs to.
func balcony_door() -> BalconyDoor:
	return place_called(Building.place(balcony_of)).get_node("BalconyDoor")


## All balconies share one picture. What differs: the floor, whether a lamp is on inside, and the ropes.
func _dress_balcony(at: Level) -> void:
	var inside := place_called(Building.place(balcony_of))
	var door := inside.get_node("BalconyDoor") as BalconyDoor
	at.floor_number = inside.floor_number
	at.place_name = "Balcony " + Building.ROOMS[balcony_of][0]
	(at.get_node("FromInside") as PixelLight).switched_on = building.has_power(Building.place(balcony_of)) and inside.get_children().any(func(light: Node) -> bool:
		return light is PixelLight and light.kind == PixelLight.Kind.LAMP and light.switched_on and absf(light.position.x - door.position.x) < 420.0)
	var rope := at.get_node_or_null("SheetRope") as SheetRope
	if rope == null:
		rope = SheetRope.new()
		rope.name = "SheetRope"
		at.add_child(rope)
	rope.tied = building.ropes.has(balcony_of)
	rope.from_above = building.ropes.has(_balcony_above())
	pamphlets.dress_balcony(at)


func _balcony_above() -> String:
	var above: Variant = Building.BELOW.find_key(balcony_of)
	return above if above else ""


## What can be done on a balcony besides smoking: pairs of a key and what it does.
func _balcony_lines() -> Array:
	var lines := [["E", balcony_door().prompt_outside()], ["C", "Lean on the railing" if _upright else "Stand up"]]
	if smoking.is_lit() or _can_smoke():
		lines.append(["R", "Put it out" if smoking.is_lit() else "Smoke"])
	if pamphlets.on_balcony(balcony_of):
		lines.append(["V", "Read the leaflet"])
	if building.ropes.has(balcony_of):
		lines.append(["S", "Climb down" + RopeStrength.note(true)])
		lines.append(["X", "Untie the rope"])
	elif inventory.has("sheet_rope"):
		lines.append(["S", "Tie the rope"])
	if building.ropes.has(_balcony_above()):
		lines.append(["W", "Climb up" + RopeStrength.note(false)])
	return lines


func _is_on_balcony() -> bool:
	return _looking and climb == null and not _travelling


func _use_rope(key: Key) -> bool:
	if not _is_on_balcony() or bag_screen.visible:
		return false
	match key:
		KEY_C, KEY_CTRL:
			_upright = not _upright
			lean()
		KEY_V when not pamphlets.on_balcony(balcony_of).is_empty():
			if not _is_close_up():
				pamphlets.read_on_balcony()
		KEY_S, KEY_DOWN:
			if building.ropes.has(balcony_of):
				_start_climb(1.0)
			elif inventory.has("sheet_rope"):
				_tie_rope()
		KEY_W, KEY_UP:
			if building.ropes.has(_balcony_above()):
				_start_climb(-1.0)
		KEY_X:
			if building.ropes.has(balcony_of):
				if inventory.take([Item.new("sheet_rope")], 0):
					building.ropes.erase(balcony_of)
					_dress_balcony(level)
					sounds.play("soft", self, survivor.world_x, 0.4)
				else:
					say("My hands and pockets are full.")
		_:
			return false
	return true


func _tie_rope() -> void:
	if not Building.BELOW.has(balcony_of):
		say("The balcony below is boarded up." if level.floor_number > 24 else ("Steel spikes, all along the ledge of 20. A rope would only put me on them." if level.floor_number == 21 else "There is no railing left on the floor below."))
		return
	inventory.use_up("sheet_rope")
	building.ropes[balcony_of] = true
	_dress_balcony(level)
	sounds.play("soft", self, survivor.world_x, 0.5)
	say("It holds. I think it holds.")


func _start_climb(way: float) -> void:
	if not RopeStrength.tries(self, way > 0.0):
		return
	if smoking.is_lit():
		smoking.put_out()
	smoking.step_back()
	is_at_lower_end = way < 0.0
	_zoom_to = 1.0
	climb = Climb.start(self, way)


## Halfway along the rope the view goes on to the next balcony.
func climb_past(below: bool) -> void:
	await passage.keep()
	is_at_lower_end = below
	balcony_of = Building.BELOW[balcony_of] if below else _balcony_above()
	_dress_balcony(level)
	passage.fade_away()


func end_climb() -> void:
	climb = null
	survivor.let_go()
	survivor.place((level.get_node("WayIn") as Node2D).position.x)
	lean()


## No hold left, and nothing below.
func fall() -> void:
	climb = null
	_looking = false
	sounds.play("soft", self, survivor.world_x, 0.9)
	event_log.hurt(survivor, "fell")
	_die()


## At a balcony door that is locked: with the picks, or through the glass.
func _open_from_outside() -> void:
	var door := balcony_door()
	if not door.locked:
		go_in()
		return
	if not inventory.has("lockpick"):
		_travelling = true
		if not _upright:
			smoking.step_back()
			await get_tree().create_timer(0.5).timeout
		_upright = true
		survivor.facing = -1.0
		await get_tree().create_timer(0.15).timeout
		door.shatter()
		noise.emit(survivor.position, 0.95)
		sounds.play("glass", self, survivor.world_x, 1.0)
		alarms.forced.call_deferred(balcony_of) # after what is said about the glass
		if randf() < 0.4:
			body.hurt("right_arm", "cut")
		_travelling = false
		lean()
		say("Everyone heard that.")
		return
	_looking = false
	smoking.step_back()
	survivor.let_go()
	await get_tree().process_frame
	survivor.facing = -1.0
	Lockpick.start(self, door.lock_outside(Vector2(242, 232)))


func _dissolve_to(path: String, arrive_at: String) -> void:
	label.visible = false
	await passage.keep()
	_enter(path, arrive_at)
	passage.fade_away()


## On the balcony the survivor only leans on the railing; there is nothing to walk to or search.
## The camera comes a little closer.
func lean() -> void:
	_looking = true
	survivor.facing = 1.0
	_zoom_to = 1.4
	_zoom_at = survivor.position + Vector2(42.0, 40.0)
	if _upright:
		smoking.stand()
	else:
		smoking.lean()


## Turns to something on the wall for a while, such as a sink. Continue after it with await.
func stand_facing(x: float, seconds: float) -> void:
	_travelling = true
	survivor.act([{clip = "to_back", time = 0.35, x = x, back = 4.0, hold = true}])
	await get_tree().create_timer(seconds).timeout
	survivor.act([{clip = "to_back", time = 0.35, backwards = true, back = 0.0}], 4.0)
	_travelling = false


## On a chair at a desk, see DeskWork, for so many seconds. The survivor stays there until `survivor.get_up`.
func sit_down(x: float, motion: String, seconds: float) -> void:
	_travelling = true
	await get_tree().create_timer(survivor.sit_down(x, motion) + seconds).timeout
	_travelling = false


## Down on the knees beside somebody who lies there, with the hands busy for some seconds.
func kneel_beside(x: float, from: float, seconds: float) -> void:
	_travelling = true
	var side := signf(x - survivor.world_x) if absf(x - survivor.world_x) > 4.0 else survivor.facing
	var space := level.space_around(survivor.world_x)
	if x - side * from < space.x or x - side * from > space.y:
		side = -side
	var spot := clampf(x - side * from, space.x, space.y)
	var far := absf(spot - survivor.world_x)
	if far > 3.0:
		survivor.facing = signf(spot - survivor.world_x)
	survivor.act([{clip = "walk", time = 0.05 + far / 110.0, x = spot, rounds = 0.1 + far / 90.0}, {clip = "crouch", time = 0.3, pictures = [0, 1, 2], turns = side}, {clip = "crouch", time = seconds, pictures = [2]}, {clip = "crouch", time = 0.3, pictures = [2, 1, 0]}])
	await get_tree().create_timer(0.35 + far / 110.0).timeout
	sounds.play("cloth", self, survivor.world_x, 0.5)
	await get_tree().create_timer(seconds).timeout
	_travelling = false


## The same with a can and a spoon, seen from the side.
func eat_can(seconds: float) -> void:
	_travelling = true
	survivor.eat_can(seconds)
	await get_tree().create_timer(seconds).timeout
	survivor.stop_eating()
	_travelling = false


## The screen goes dark, the hours pass, and it is later. With an alarm of its own the end is heard next door.
## The spot where the survivor slept last, for whoever can smell it: place, x, hour (since the first day).
var last_slept := {}
var _to_groan := 6.0
## A noise ends the sleep: it is heard before the eyes are open.
var is_waking := false


func open_bag() -> void:
	if survivor.is_bound():
		say("Not with my hands like this.")
	elif not survivor.is_hiding() and not _travelling:
		bag_screen.open(null, _looking)


func open_body() -> void:
	if not survivor.is_hiding() and not _travelling and not _looking:
		body_screen.open()


func open_phone() -> void:
	if survivor.is_hiding() or _travelling or not inventory.has("phone"):
		return
	bag_screen.open(null, _looking)
	if bag_screen.visible:
		bag_screen._open_phone(inventory.find("phone"))


## Moving hurts, and that can be heard.
func _groan(delta: float) -> void:
	var pain := body.pain()
	if pain < 0.35 or absf(survivor.velocity) < 6.0 or survivor.holding_breath:
		return
	_to_groan -= delta * pain * (2.0 if survivor.state == Survivor.State.RUN else (0.5 if survivor.crouching else 1.0))
	if _to_groan <= 0.0:
		_to_groan = randf_range(4.0, 9.0)
		sounds.play("groan" if sounds.has_sound("groan") else "breath_out", self, survivor.world_x, 0.4 + 0.5 * pain)
		be_heard(survivor.position, 0.2 + 0.5 * pain)


## A sleeping pill does not ask whether there is a bed.
func _mind_pills(delta: float) -> void:
	if needs.drowsy <= 0.0 or _travelling:
		return
	var before := needs.drowsy
	needs.drowsy = maxf(0.01, needs.drowsy - delta)
	if before > 15.0 and needs.drowsy <= 15.0:
		say("I can't keep my eyes open. A bed. Now.")
	if needs.drowsy <= 0.01 and survivor.is_free() and not is_seized() and not _looking and mimic.state != Mimic.State.HUNT:
		bag_screen.close()
		body_screen.close()
		sleep(6.0, false, 0.2)


func sleep(hours: float, alarm := false, quality := 0.7) -> void:
	_travelling = true
	needs.drowsy = 0.0
	var planned := [hours, alarm]
	var worth := Camp.rest(self, minf(1.0, quality + favors.rests_better()))
	var comes := Camp.visit(self, hours)
	var radio := Radio.that_wakes(self) if comes < hours else null
	if comes < hours:
		hours = comes
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 1.2)
	await tween.finished
	# An alarm within hearing ends the night early.
	var woken: Item = null
	for found: Array in _watches():
		var until := fposmod(found[0].alarm_at - clock.hour, 24.0)
		if found[0].alarm_on and until < hours:
			hours = until
			woken = found[0]
			alarm = false
	for left: Array in _watches_elsewhere(): # over before anyone wakes up
		var watch: Item = left[0]
		if watch.alarm_on and fposmod(watch.alarm_at - clock.hour, 24.0) < hours:
			watch.alarm_on = false
	var ring := room_calls.next_that_wakes(hours)
	if ring:
		hours = ring.after
		comes = INF
		woken = null
		alarm = false
	var turn := squad.test_line.calls_in() if inventory.has("phone") else -1.0
	var called := turn > 0.0 and turn < hours
	if called: # the phone says that they wait for a blood sample
		hours = turn + 0.01
		ring = {}
		comes = INF
		woken = null
		alarm = false
	var struck := blackout.comes_in() < hours
	if struck: # nobody sleeps through that
		hours = blackout.comes_in() + 0.001
		ring = {}
		comes = INF
		woken = null
		alarm = false
		blackout.holds = true
	var flare_watch := factions.event("flare_watch") as FlareWatchEvent
	var looks := flare_watch.comes_in() < hours # something looks where the flare burned
	if looks:
		hours = flare_watch.comes_in()
		ring = {}
		comes = INF
		struck = false
		blackout.holds = false
		called = false
		woken = null
		alarm = false
	clock.advance(hours)
	last_slept = {place = Mimic.APARTMENT if level.scene_file_path == BALCONY else level.scene_file_path, x = survivor.world_x, hour = traces.now()}
	traces.sleeps(last_slept.place, last_slept.x)
	medics.pass_hours()
	needs.asleep = true
	needs.pass_time(hours)
	needs.asleep = false
	needs.take({"rest": hours / Bed.HOURS * worth})
	converts.pass_hours(hours)
	parasites.pass_hours(hours)
	alife.pass_hours(hours)
	toxic_air.sleep(self, hours)
	if mimic.has_method("pass_hours"):
		mimic.call("pass_hours", hours)
	var went_dark := mimic.sabotage.pass_hours(hours)
	went_dark = mimic.generators.pass_hours(hours) or went_dark
	if ring:
		is_waking = true
		if not room_calls.ring_for_sleeper(ring): # whoever wanted to call cannot any more
			is_waking = false
			await sleep(planned[0] - hours, planned[1], quality)
			return
	if comes <= hours: # half awake before it is at the door
		mimic.come_near(level.scene_file_path, survivor.world_x)
		if radio:
			radio.warn()
	elif looks:
		flare_watch.arrives()
	elif woken:
		_ring(woken)
	elif alarm:
		sounds.play("beep", self, survivor.world_x, 0.4)
		noise.emit(survivor.position, SleepPage.LOUD)
	tween = create_tween()
	tween.tween_interval(0.3 if struck else 0.8)
	if struck:
		tween.tween_callback(blackout.begin)
	tween.tween_property(fade, "color:a", 0.0, 0.5 if struck else 1.6)
	await tween.finished
	_travelling = false
	is_waking = false
	if struck:
		return
	if comes <= hours:
		say("The radio. I didn't turn that on." if radio else "Something woke me. It is out there.")
	elif looks:
		say("Something woke me. It came to look at the flare.")
	elif ring:
		say("The intercom. Somebody is calling.")
	elif went_dark:
		say("The power is gone. Something got at the main electrical room while I slept.")
	elif called:
		say("My phone. It should be my turn for the blood test.")
	elif woken or alarm:
		say("The alarm.")
	else:
		say("%s. I slept %d hours." % [WatchPage.clock_words(clock.hour), roundi(hours)] if hours > 1.5 else "I barely slept.")


## What the mimic was seen doing goes into the notes of the phone, with the time.
func _note_habit(delta: float) -> void:
	_watch_in -= delta
	if _watch_in > 0.0:
		return
	_watch_in = 1.0
	var phone := inventory.find("phone")
	if phone == null or mimic.place != level.scene_file_path or absf(mimic.x - survivor.world_x) > SEES_HABIT:
		return
	var doing := mimic.seen_doing()
	if doing == "":
		return
	var title := "It was " + doing
	var hour := WatchPage.clock_words(clock.hour)
	for note: Array in phone.notes: # one for every habit, with all the times it was seen
		if note[0] == title:
			var last: String = note[1].get_slice("\n", note[1].count("\n"))
			if not last.begins_with("Day %d" % clock.day) or absi(last.right(5).left(2).to_int() - int(clock.hour)) > 1:
				note[1] += "\nDay %d, %s, %s" % [clock.day, level.place_name, hour]
			return
	phone.notes.push_front([title, "Seen:\nDay %d, %s, %s" % [clock.day, level.place_name, hour], level.place_name, clock.day])
	if doing == "eating":
		say("It is eating. As long as I keep away, it leaves me alone.")
	elif mimic.habit() != "":
		say("I should write down when it does that.")
	elif doing.begins_with("restless"):
		say("It can't keep still. It is hungry.")


## Every watch and alarm clock in the room: the item, where it is and how loud it would be there.
func _watches() -> Array:
	var found := []
	for place: Array in [inventory.worn] + inventory.places():
		var loud := 0.8 if is_same(place, inventory.worn) or is_same(place, inventory.hands) else 0.5
		for item: Item in place:
			if item and Item.RINGS.has(item.id):
				found.append([item, survivor.position + Vector2(survivor.body_side() * 8.0, 4), loud * Item.RINGS[item.id][1]])
	for thing: Interactable in get_tree().get_nodes_in_group("interactables"):
		if thing is Stash:
			for item: Item in (thing as Stash).items:
				if item and Item.RINGS.has(item.id):
					found.append([item, thing.global_position - Vector2(0, 4), (1.0 if (thing as Stash).on_floor else 0.5) * Item.RINGS[item.id][1]])
	return found


## Those left behind in other places: the item, the place, where it is there and how loud. The mimic hears them.
## What _watches_elsewhere found last: all drawers of the building are too many for every frame.
var _left_watches := []
var _looks_for_watches := 0.0


func _watches_elsewhere() -> Array:
	var found := []
	for path: String in _places:
		if _places[path] == level:
			continue
		for thing: Stash in (_places[path] as Level).stashes():
			for item: Item in thing.items:
				if item and Item.RINGS.has(item.id):
					found.append([item, path, thing.position.x, (1.0 if thing.on_floor else 0.5) * Item.RINGS[item.id][1]])
	return found


## Puts something carried on the floor right here. True when it lies there.
func set_down(what: Item) -> bool:
	for place: Array in [inventory.worn] + inventory.places():
		var i := place.find(what)
		if i >= 0:
			place[i] = null
			Stash.drop(level, what, survivor.world_x)
			sounds.play("soft", self, survivor.world_x, 0.3)
			be_heard(survivor.position, 0.1)
			return true
	return false


func _ring(watch: Item) -> void:
	watch.alarm_on = false # once is enough
	watch.ringing = Item.RINGS[watch.id][0]


func _mind_alarms(delta: float) -> void:
	var now := clock.day * 24.0 + clock.hour
	var passed := now - _last_time
	for found: Array in _watches():
		if _run_alarm(found[0], passed, delta):
			sounds.play(Item.RINGS[found[0].id][2], self, found[1].x, 0.8)
			noise.emit(found[1], found[2])
	_looks_for_watches -= delta
	if _looks_for_watches <= 0.0 or passed > 0.1:
		_looks_for_watches = 0.25
		_left_watches = _watches_elsewhere()
	for left: Array in _left_watches:
		if left[1] != level.scene_file_path and _run_alarm(left[0], passed, delta):
			sounds.play_from(left[1], Item.RINGS[left[0].id][2], self, left[2], left[3])
			mimic.hear(left[1], left[2], left[3], true)
	_last_time = now


## True at every beep.
func _run_alarm(watch: Item, passed: float, delta: float) -> bool:
	if watch.ringing > 0.0:
		var before := ceilf(watch.ringing / BEEP_EVERY)
		watch.ringing = maxf(0.0, watch.ringing - delta)
		return ceilf(watch.ringing / BEEP_EVERY) < before
	if watch.alarm_on and passed > 0.0 and passed < 1.0 and fposmod(clock.hour - watch.alarm_at, 24.0) < passed:
		_ring(watch)
	return false


func stop_looking() -> void:
	if not _travelling:
		_open_from_outside()


## The picture itself is made larger, so it stays sharp and nothing in it has to change.
func _come_closer(delta: float) -> void:
	var zoom := lerpf(_zoom, _zoom_to, 1.0 - exp(-delta * 2.4))
	if absf(zoom - _zoom_to) < 0.0005:
		zoom = _zoom_to
	if zoom != _zoom:
		_zoom = zoom
		_fit_screen()


## Whether the survivor stands in some kind of light.
func _is_lit() -> bool:
	if flashlight.on:
		return true
	for light: PixelLight in get_tree().get_nodes_in_group("pixel_lights"):
		if light.kind == PixelLight.Kind.LAMP and light.current_energy() > 0.0 and absf(light.global_position.x - survivor.world_x) < light.reach * 0.7:
			return true
	return _is_daylit(survivor.world_x)


## What shines when the light is on: the one on the gun in the hands, or else a flashlight in a hand or on the shoulder. Null without power.
func light_source() -> Item:
	if is_instance_valid(FallenLight.mine_now):
		return FallenLight.burning(self)
	for one: Item in [pistol.gun() if pistol.hands.has_lamp() else null, light_at_hand()]:
		if one and one.charge > 0.0:
			return one
	return null


func _switch_flashlight() -> void:
	if washing or is_instance_valid(FallenLight.mine_now):
		return
	if not flashlight.on and light_source() == null:
		var other := _light_in_pocket()
		if other:
			shine_with(other)
		elif pistol.hands.has_lamp() or light_at_hand():
			say("Dead. It needs new batteries.")
		else:
			say("It has to be on my shoulder first." if inventory.has("flashlight") else "I don't have a flashlight.")
		return
	flashlight.on = not flashlight.on and not survivor.is_hiding()
	if flashlight.on:
		flashlight.be(light_source().id)
		held_light.update(0.0)
	if flashlight.on and _looking:
		story.saw_flash()
	if flashlight.on:
		mimic.see_light(level.scene_file_path, survivor.world_x)


## The flashlight that F is about: one in a hand comes before the one on the shoulder.
func light_at_hand() -> Item:
	for item: Item in ([] if inventory.hands_full else inventory.hands):
		if item and Flashlight.is_held(item.id) and (item.charge > 0.0 or inventory.wearing("shoulder") == null):
			return item
	return inventory.wearing("shoulder")


## The first one for the hand that works and is put away, the strongest last because it is heavy.
func _light_in_pocket() -> Item:
	for item: Item in inventory.carried():
		if item and Flashlight.is_held(item.id) and item.charge > 0.0:
			return item
	return null


## Takes it into a free hand and switches it on, or off again.
func shine_with(light: Item) -> void:
	if flashlight.on and light_at_hand() == light:
		_switch_flashlight()
		return
	if light.charge <= 0.0:
		say("Dead. It needs new batteries.")
		return
	if not light in inventory.hands:
		var free := inventory.hands.find(null)
		if free < 0 or inventory.hands_full:
			say("My hands are full.")
			return
		for place: Array in inventory.places():
			if light in place and not inventory.move(place, place.find(light), inventory.hands, free):
				say("My hands are full.")
				return
	elif inventory.hands[1] == light: # with one in each hand it is this one
		inventory.hands.reverse()
	flashlight.on = false
	_switch_flashlight()


func _drain_batteries(delta: float) -> void:
	if not flashlight.on:
		return
	var light := light_source()
	if light == null: # the gun with the light is away again
		flashlight.on = false
		return
	flashlight.be(light.id)
	var before := light.charge
	light.charge = maxf(before - delta / (flashlight.kind.lasts * Item.ALL[light.id].get("burns", 1.0)), 0.0)
	if light.charge == 0.0 and light_source() == null:
		flashlight.on = false
		say("The flashlight is dead.")
	elif before >= Flashlight.LOW and light.charge < Flashlight.LOW:
		say("The batteries are almost empty.")


func _mind_closet() -> void:
	if _closet == null:
		return
	if survivor.is_hidden():
		_closet.cover(true)
		_closet.shut(true)
	elif not survivor.is_hiding():
		_closet.cover(false)
		_closet.shut()
		_closet = null


## Shows a line of the survivor's own thoughts for a few seconds.
func say(line: String) -> void:
	if not line in said:
		said.append(line)
		if said.size() > 12:
			said.pop_front()
	thought.text = line
	thought.size = Vector2.ZERO
	_place_thought()
	var tween := thought.create_tween()
	thought.set_meta("line", line)
	tween.tween_property(thought, "modulate:a", 1.0, 0.15)
	tween.tween_interval(1.5 + line.length() * 0.05)
	tween.tween_callback(func() -> void:
		if thought.get_meta("line") == line:
			thought.modulate.a = 0.0)


## Steps into the elevator, and out of it on the other floor.
func ride(from: Lift, to: String) -> void:
	if not survivor.is_free():
		return
	_travelling = true
	survivor.act([{clip = "to_back", time = 0.4, x = from.global_position.x}, {clip = "away", time = 0.4, back = 12.0, hold = true}])
	await get_tree().create_timer(0.75).timeout
	from.shut()
	await get_tree().create_timer(1.0).timeout
	sounds.play("lift_runs", self, survivor.world_x, 0.8)
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.5)
	await tween.finished
	await get_tree().create_timer(2.6).timeout
	_enter(to, "FromLift")
	building.lift_at = (level.get_node("LookLift") as Lift)._here()
	(level.get_node("LookLift") as Lift).arrive()
	sounds.play("lift_bell", self, survivor.world_x, 0.9)
	noise.emit(survivor.position, 0.55)
	survivor.act([{clip = "toward", time = 0.45, back = 0.0}, {clip = "turn", time = 0.2, backwards = true}], 12.0)
	tween = create_tween()
	tween.tween_property(fade, "color:a", 0.0, 0.5)
	await tween.finished
	_travelling = false


## Fades out, moves the survivor to another place and fades back in.
## Whether the front door of an apartment keeps out whatever only tries the handle.
func is_locked(room: String) -> bool:
	if not building.doors.has(Building.place(room)): # a hall
		return false
	if building.is_shut_in(Building.place(room)):
		return true
	if building.doors[Building.place(room)] <= 0: # the lock is gone, but boards may hold
		var boarded := place_called(Building.place(room)).get_node_or_null("ToHallway/Barricade") as Barricade
		return boarded != null and boarded.is_up()
	if building.bolted.has(room):
		return true
	for node: Node in place_called(Building.place(Building.ROOMS[room][1])).get_children():
		if node is LockedDoor and node.leads_to == Building.place(room) and node.locked:
			return true
	for node: Node in place_called(Building.place(room)).get_children():
		if node is WedgedDoor and not node.cleared:
			return true
		if node is RoomDoor and node.barricade() and node.barricade().is_up():
			return true
	return actions.blocks_door(place_called(Building.place(room)))


func travel(path: String, arrive_at: String, by_door := true) -> void:
	var takes := FADE
	if by_door and survivor.state == Survivor.State.RUN:
		shove(survivor.world_x)
		takes = FADE * 0.45
	elif by_door:
		be_heard(survivor.position, 0.3)
		sounds.play(building.door_sound(level.scene_file_path, path), self, survivor.world_x, 0.6)
	_travelling = true
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, takes)
	tween.tween_callback(_enter.bind(path, arrive_at))
	tween.tween_interval(0.08)
	tween.tween_property(fade, "color:a", 0.0, takes)
	tween.tween_callback(func() -> void: _travelling = false)


## It falls beside the feet and burns there. Red light like that is seen through every gap, by everybody.
func light_flare() -> void:
	burn_flare(level.scene_file_path, survivor.world_x + survivor.body_side() * 22.0, "player")
	say("Everybody can see that now.")


## Somebody lights one, and everybody who looks that way knows that there are people.
func burn_flare(here: String, x: float, by: String) -> void:
	var flare := BurningFlare.new()
	var there := place_called(here)
	flare.position = Vector2(x, Stash.FLOOR - there.height_at(x))
	there.add_child(flare)
	if by == "player":
		sounds.play("sizzle", self, x, 0.4)
	else:
		sounds.play_from(here, "sizzle", self, x, 0.4)
	signals_seen[here] = traces.now()
	mimic.hear(here, x, FLARE_SEEN, true, by)
	factions.flare_by = by
	Escape.flare_burns(self, here, by)
	flare_lit.emit(here, x)


## Shoulder first through a door, for everyone to hear.
func shove(at_x: float) -> void:
	noise_meter.add(SHOVES)
	be_heard(Vector2(at_x, survivor.position.y), SHOVES)
	sounds.play("bang", self, at_x, 0.55)


## To the other storey of an apartment, while the survivor is still on the steps.
func climb_stairs(path: String, arrive_at: String, after: float) -> void:
	_travelling = true
	await get_tree().create_timer(after).timeout
	if is_seized():
		_travelling = false
		return
	travel(path, arrive_at, false)


## After `travel`: landing on both feet, and not softly.
func fall_into(loudness: float) -> void:
	while _travelling:
		await get_tree().process_frame
	noise_meter.add(loudness)
	noise.emit(survivor.position, loudness)
	sounds.play("bang", self, survivor.world_x, 0.6)
	if randf() < 0.25:
		body.hurt("left_leg" if randf() < 0.5 else "right_leg", "sprain")
		say("My ankle.")


## Walks on round the end of a hall into the next one.
func _turn_corner(path: String, arrive_at: String) -> void:
	_at_corner = true
	label.visible = false
	await passage.keep()
	_show(path)
	survivor.move_to((level.get_node(arrive_at) as Node2D).position.x)
	_make_room()
	passage.fade_away()
	_at_corner = false


## Nobody arrives right in its arms: if it happens to stand there, it is a few steps further on.
func _make_room() -> void:
	if mimic.is_here() and mimic.gap() < 150.0 and mimic.state != Mimic.State.HUNT:
		var side := 1.0 if level.width - survivor.world_x > survivor.world_x else -1.0
		mimic.x = clampf(survivor.world_x + side * 240.0, 40.0, level.width - 40.0)


## Places stay as the player left them: they are set aside, not deleted.
func _enter(path: String, arrive_at: String) -> void:
	var from := level.scene_file_path if level else ""
	_show(path)
	if path == BALCONY:
		_dress_balcony(level)
	for node in level.get_children(): # from inside, every lock just turns
		if node is LockedDoor and node.leads_to == from:
			node.locked = false
	survivor.place(_arrival(from, arrive_at))
	if level.low:
		survivor.crouch_at_once()
	_make_room()


## Where a new game begins, and where the survivor comes to after something had them.
func _enter_home() -> void:
	var at := Careers.begins_at()
	if at and (level == null or alife.alive().any(func(one: Folk) -> bool: return one is Officer)): # as long as there is somebody to pick them up
		resume(at[0], at[1])
	else:
		_enter(APARTMENT, "StartHere")


## Where somebody comes in: at the mark, or in front of the door that leads back to where they came from.
func _arrival(from: String, mark: String) -> float:
	var spot := level.get_node_or_null(mark) as Node2D
	if spot:
		return spot.position.x
	for node in level.get_children():
		if node is RoomDoor and node.leads_to == from:
			return node.position.x
	push_error("No way in called %s in %s" % [mark, level.scene_file_path])
	return level.width / 2.0


## Carries on in a place at an exact spot.
func resume(path: String, x: float) -> void:
	_show(path)
	survivor.place(x)
	if path == BALCONY:
		_dress_balcony(level)
		lean()


func _enter_trial(path: String, x: float) -> void:
	if path == APARTMENT and is_nan(x):
		return
	var short := Building.short(path)
	var middle: float = Building.ROOMS[short][3] if Building.ROOMS.has(short) else building.width(path) / 2.0
	say.call_deferred("F5 goes back to the map maker.")
	resume(path, clampf(x, 30.0, building.width(path) - 30.0) if not is_nan(x) else middle)


## For testing. To the door of a room or the middle of any other place, or to a spot. False when the survivor cannot be moved right now.
func teleport(path: String, x := NAN) -> bool:
	if is_seized() or climb or _travelling or _looking or survivor.is_hiding():
		return false
	if spectator.is_on():
		spectator.stop()
	var short := Building.short(path)
	resume(path, Building.ROOMS[short][3] if Building.ROOMS.has(short) else building.width(path) / 2.0)
	if not is_nan(x):
		survivor.place(clampf(x, level.walk_from, level.walk_to))
	return true


func _show(path: String) -> void:
	if level:
		world.remove_child(level)
	level = place_called(path)
	visited[Building.short(path)] = true
	world.add_child(level)
	survivor.footing = level
	world.move_child(level, 0) # behind the survivor
	world.move_child(wiping, 1)
	_mind_power()
	_mind_door_gaps()
	for next: String in [level.left_to, level.right_to]:
		if next and not is_loaded(next) and GameMap.data(Building.short(next)).is_empty() and ResourceLoader.exists(next):
			ResourceLoader.load_threaded_request(next)
	screen.use_level(level)
	mimic._dress_doors()


## Whether E would use it right now.
func can_reach(thing: Interactable) -> bool:
	return thing in _in_reach()


## Everything in reach, nearest first.
func _in_reach() -> Array[Interactable]:
	var found: Array[Interactable] = []
	if survivor.is_hiding() or survivor.is_acting() or _looking:
		return found
	var far := {}
	for thing: Interactable in get_tree().get_nodes_in_group("interactables"):
		var distance := thing.distance_from(survivor.world_x)
		if thing.by_mouse_only and not thing in [hovered, _goal, _chosen, attention.focused]:
			continue
		if distance < thing.reach and thing.is_known():
			# Things ahead win over things behind.
			var gap := thing.global_position.x - survivor.world_x
			far[thing] = distance + (12.0 if gap * survivor.look_side() < -6.0 else 0.0)
			if thing.is_exhausted():
				far[thing] += 500.0
			if thing is Litter:
				far[thing] += 40.0 # never instead of a door or a cupboard
			var door := thing as SideDoor
			if door and door.is_blocking() and absf(door.middle() - survivor.world_x) < SideDoor.CLEARANCE + 6.0 and gap * survivor.body_side() > 0.0:
				far[thing] -= 40.0 # it is in the way
			found.append(thing)
	found.sort_custom(func(a: Interactable, b: Interactable) -> bool: return far[a] < far[b])
	return found


func _choose(thing: Interactable) -> void:
	_chosen = thing
	_chosen_in_passing = false


## Whoever is within reach and has time for a word, the nearest first. Nobody while it hunts: then the doors matter more.
func someone_to_talk_to() -> Person:
	if squad.escort.cuffs.is_on: # whoever leads them is always beside them, and E is for the way up
		return null
	if survivor.is_hiding() or survivor.is_acting() or _looking or hauling.is_hauling() or mimic.is_here() and mimic.state in [Mimic.State.HUNT, Mimic.State.PURSUE]:
		return null
	var best: Person = null
	for one in Pointing.people(self):
		var far := one.distance_from(survivor.world_x)
		if one.is_open_to_talk() and far < minf(one.reach, one.talks_from()) and (best == null or far < best.distance_from(survivor.world_x)):
			best = one
	return best


## The nearest door or other way through within reach, or null.
func way_at_hand() -> Interactable:
	for thing in _in_reach():
		if thing.is_way_through():
			return thing
	return null


## What E is for with somebody beside the survivor: the door they stand at, else a word. Null with nobody there.
func comes_first() -> Interactable:
	var someone := someone_to_talk_to()
	var door := way_at_hand() if someone and not someone.has_given_up() else null
	return door if door else someone


## What E and R are about: the thing picked by hand while it is in reach, else a door or whoever one can talk to, see
## comes_first, else the nearest. Whoever is too far away for a word has to be picked.
func _selected() -> Interactable:
	var things := _in_reach()
	if is_instance_valid(_chosen) and _chosen in things and _chosen_in_passing:
		var first := comes_first()
		var one := _chosen as Person
		if one and one.prompt() == "Talk" and hovered != one and not Pointing.grab_of(one).has_point(aim): # neither meant nor close any more
			if first and not first is Person or not one.is_open_to_talk() or one.distance_from(survivor.world_x) >= one.talks_from():
				_chosen = null
				return _selected()
		elif first and hovered != _chosen and one == null:
			return first
		if _chosen.is_exhausted() and (hovered != _chosen or passed == _chosen) and next_after(_chosen):
			return next_after(_chosen)
	if is_instance_valid(_chosen) and _chosen in things:
		return _chosen
	if not survivor.is_acting():
		_chosen = null
	var other := comes_first()
	if other:
		return other
	for thing in things:
		var one := thing as Person
		if one == null or not one.is_open_to_talk() or one.distance_from(survivor.world_x) < one.talks_from():
			return thing
	return null


func _choose_next(step: int) -> void:
	_mouse_rests = INF # the keys win over a mouse that points at something
	hovered = null
	var things := _in_reach()
	if things.size() > 1 and not _travelling:
		_choose(things[posmod(things.find(_selected()) + step, things.size())])


func _show_prompt() -> void:
	var before := _target
	var points := pointing.is_on_something() and not looks_closely
	_target = null if _travelling or computer.visible or _is_looking_after_things() or attention.amount > 0.0 or throwing.is_aiming() or pistol.is_busy() else (hovered if hovered else _selected())
	if is_seized():
		var way := [] if parasites.has_survivor() else _escape() # those have a bar of their own
		label.clear = true
		if way and way[1]:
			label.scale = Vector2.ONE * BagScreen.zoom_for(size) * 2.0
			label.rest_at([["E", way[1]]], screen.to_screen(survivor.position + Vector2(-44, 92)))
		else:
			label.visible = false
	elif _looking and not _travelling:
		label.rest_at(climb.labels() if climb else _balcony_lines(), Vector2(8.0 * label.scale.x, size.y * 0.4)) # below the console button and the sounds
	elif survivor.is_hidden():
		label.rest_at([["E", "Step out"], ["Y", "Hold breath"]], screen.to_screen(survivor.position + Vector2(62, -40)))
	elif Handwork.is_going_on():
		label.visible = false
	elif undertaking.is_wrapping():
		label.clear = false
		label.rest_at([["A", "Leave it for now. %d minutes to go" % Undertaking.minutes(undertaking._wraps)]], screen.to_screen(survivor.position + Vector2(40, -52)))
	elif hauling.placing.is_going_on():
		label.clear = false
		label.rest_at(hauling.placing.words(), screen.to_screen(survivor.position + Vector2(40, -52)))
	elif points and attention.amount == 0.0 and not throwing.is_aiming() and not pistol.is_busy() and not _travelling:
		_point_at_row()
	elif _target:
		_point_at(_target, _target != before)
	elif hauling.is_hauling() and not is_busy_elsewhere():
		label.clear = false
		label.rest_at([["mouse", hauling.words()]], screen.to_screen(survivor.position + Vector2(40, -52)))
	else:
		label.visible = false


## The same label for whatever the mouse is on: one line of all that can be done, and a dot for each.
func _point_at_row() -> void:
	var one := pointing.row()
	var place := pointing.box
	var mark := aim.clamp(place.position + Vector2(3, 3), (place.end - Vector2(3, 3)).max(place.position + Vector2(3, 3)))
	if one and one.thing and is_instance_valid(one.thing):
		mark = one.thing.global_position + one.thing.mark_at
	var near := one and (pointing.is_near() if one.thing == null else is_instance_valid(one.thing) and can_reach(one.thing))
	var lines := [["E" if near else "", one.words]] if one else [["", pointing.title]]
	if one and one.thing and not one.second and one.thing.second_prompt() != "" and can_reach(one.thing):
		lines.append(["R", one.thing.second_prompt()])
	label.index = pointing.picked
	label.count = maxi(pointing.rows.size(), 1)
	label.clear = true
	if one and is_instance_valid(one.thing) and one.thing is Person:
		label.hang_over(lines, screen.to_screen((one.thing as Person).above_head()))
		return
	var side := 1.0 if mark.x >= survivor.world_x else -1.0
	var bend := mark.x
	if absf(mark.x - survivor.world_x) < BESIDE: # never over the body
		bend = survivor.world_x + side * BESIDE
	_bend = bend
	_bend_side = side
	label.point(lines, screen.to_screen(mark), screen.to_screen(Vector2(bend, minf(mark.y - 16.0, survivor.chest().y - 46.0) if absf(mark.x - survivor.world_x) < 80.0 else mark.y - 20.0)), side > 0.0)


## The label hangs above the survivor's head, and its line comes down beside them, never across.
func _point_at(thing: Interactable, is_new: bool) -> void:
	var near := can_reach(thing)
	var lines := [["E", thing.second_prompt() if thing.leads_with_second() else thing.prompt()]] if near else [["", thing.seen_as()]]
	if near and thing.second_prompt() != "" and not thing.leads_with_second():
		lines.append(["R", thing.second_prompt()])
	var behind := hauling.fitting_at(aim) if thing == hovered and near else null
	if hauling.is_hauling():
		lines.append(["mouse", hauling.words()])
	elif behind and behind != thing:
		lines.append(["mouse", behind.prompt()])
	var mark := thing.global_position + thing.mark_at
	var gap := mark.x - survivor.world_x
	if absf(gap) > BESIDE or is_new:
		_bend_side = signf(gap) if absf(gap) > 2.0 else survivor.look_side()
	var to := mark.x if absf(gap) > BESIDE else survivor.world_x + _bend_side * BESIDE
	if absf(gap) < BODY_EDGE: # right behind the survivor: stop beside the body
		mark.x = survivor.world_x + _bend_side * BODY_EDGE
	_bend = to if is_new else lerpf(_bend, to, 0.35)
	var things := _in_reach()
	label.index = things.find(thing)
	label.count = things.size() if near else 1
	label.clear = thing == hovered
	if thing is Person:
		label.hang_over(lines, screen.to_screen((thing as Person).above_head()))
		return
	var bottom := minf(mark.y - 16.0, survivor.chest().y - 46.0) if near else mark.y - 20.0
	label.point(lines, screen.to_screen(mark), screen.to_screen(Vector2(_bend, bottom)), _bend_side > 0.0)


func _place_thought() -> void:
	var window := get_viewport_rect().size
	thought.position = Vector2((window.x - thought.get_minimum_size().x * thought.scale.x) / 2.0, window.y * 0.84).round()


## Plants lean away while somebody walks past, then settle.
func _brush_plants(delta: float) -> void:
	for plant: Sprite2D in get_tree().get_nodes_in_group("plants"):
		var gap := survivor.world_x - (plant.position.x + plant.texture.get_width() / 2.0)
		var target := survivor.velocity * survivor.facing / 15.0 * clampf(1.0 - absf(gap) / 34.0, 0.0, 1.0)
		_plant_push[plant] = lerpf(_plant_push.get(plant, 0.0), target, 1.0 - exp(-delta * 5.0))
		(plant.material as ShaderMaterial).set_shader_parameter("push", _plant_push[plant])


func _held(a: Key, b := KEY_NONE) -> float:
	if console.is_typing():
		return 0.0
	return 1.0 if Input.is_physical_key_pressed(a) or (b != KEY_NONE and Input.is_physical_key_pressed(b)) else 0.0


func _fit_screen() -> void:
	var window := get_viewport_rect().size
	var view := Vector2(screen.view_size())
	var scale_by := minf(window.x / view.x, window.y / view.y)
	var whole := view * scale_by
	var corner := ((window - whole) / 2.0).floor()
	screen.size = whole * _zoom
	# What the camera goes towards also moves towards the middle, but never past the picture's edge.
	var at := screen.in_picture(_zoom_at)
	var share := clampf((_zoom - 1.0) / 0.4, 0.0, 1.0)
	screen.position = (corner + whole * at.lerp(Vector2(0.5, 0.52), share) - screen.size * at).clamp(corner + whole - screen.size, corner)
	(screen.material as ShaderMaterial).set_shader_parameter("scale_by", scale_by * _zoom)
	help.position = Vector2(12, window.y - _help_height() - 6.0)
	_text_scale = maxf(1.0, floorf(scale_by))
	label.scale = Vector2.ONE * maxf(1.0, BagScreen.zoom_for(window) - 1.0)
	thought.scale = Vector2.ONE * _text_scale
	_place_thought()
	fade.size = window
