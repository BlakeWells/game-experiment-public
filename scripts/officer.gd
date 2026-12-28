class_name Officer
extends Civilian
## One of the police (see Police). They live like everybody else, on real things out of real drawers, but they have a gun and
## orders: look after the floor, and bring in whoever they find. They believe people who ask for help. That is what kills them.

## What lies on top when their pockets are gone through, so that scrap never takes its place.
const FIRST := [Ascent.CARD, PoliceRadio.PART]
## What they pick up besides food and water, and how many of it one of them carries.
const KEEPS := {"flare": 1, "spark_plug": 1, "repaired_plug": 1, "makeshift_plug": 1, "broken_plug": 1, "scrap_metal": 4, "lockpick": 1, "electric_scrap": 4, "medkit": 1, "bandage": 1, PoliceRadio.PART: 1}
## How likely one of them goes to a voice that calls for help. Even once they have seen a face open, most of the time.
const BELIEVES := 0.96
const STILL_BELIEVES := 0.7
## Seconds in which nobody shoots after the person they saved has opened its face in their own checkpoint. Who has seen that
## before is quicker.
const FROZEN := Vector2(0.9, 3.2)
const FROZEN_BEFORE := 0.5
## Who knows that faces lie, and that light hurts it, looks into everybody's eyes with a lamp first. How often that is enough,
## and how often they still go to a voice in the dark.
const SEES_IN_LIGHT := 0.93
const STILL_GOES := 0.35
const STILL_LOOKS := 0.15
## Below the arm of whoever carries a long gun. It comes out when that one is empty.
const SIDEARM := "p12"
## Below so much health they use a first aid kit, once nothing is about, and what it gives back. More than Needs.HEALS_AWAKE
## takes sleep, for them as well.
const TREATS_BELOW := 0.6
const MEDKIT := 0.4
## How much of it they have to know so that it does not corner them, how near a wall is a corner, and from how far they cover
## the door they left by.
const KNOWS_ENOUGH := 0.7
const CORNERED := 190.0
const COVERS_FROM := 330.0
## From how far those who know enough look into somebody's eyes. Whatever opens its face there has some way to run.
const EYES_FROM := 240.0
const FLASHBANGS := 2
## How near it comes until they throw one, and seconds until the same officer throws the next.
const THROWS_AT := 260.0
const THROWS_AGAIN := 7.0
## What knowing everything about it is worth in a fight, and in a night when nobody watches.
const AIMS_BETTER := 1.35
const FOUND_LESS := 0.15
## How much less often one of them dies at night when something got in, because somebody sat there with a gun.
const ON_GUARD := 0.7
## What a flare is worth to them, on top of what they think anyway.
const GRATEFUL := 45.0
## What makes an enemy of somebody from the police, see Opinions.KINDS.
const TURNS_ON_US := ["shot", "killed", "held_up", "cornered", "pulled_knife"]


## The gun that is not in their hands: {gun, rounds, magazines, loose}, or {}.
var side := {}
var _on_back: Sprite2D
var _frozen := 0.0
var _flash := {}
var _came_by := []
var _next_flash := 0.0


## Whoever only has a pistol draws it for the light below its barrel.
func draws_for_light() -> bool:
	return true


func set_up(game: Game, about: Dictionary) -> void:
	super(game, about)
	full.flashbangs = FLASHBANGS
	kit.flashbangs = FLASHBANGS
	WorkArms.look_of(data, key_of(data)) # takes a tenth of a second, so not in the middle of the game
	pack.append("medkit")
	if has_gun():
		full.magazines = Armory.SPARE.get(data.gun, 1)
		kit.magazines = 0
		kit.loose = 0
		if GUNS[data.gun].carries:
			side = {gun = SIDEARM, rounds = GUNS[SIDEARM].holds, magazines = 0, loose = 0}
		game.alife.armory.fill(self)


# --- the second gun --------------------------------------------------------------------------------------------------------

func _has_more(gun: Dictionary) -> bool:
	return not gun.is_empty() and gun.rounds + gun.loose + gun.magazines > 0


func out_of_ammo() -> bool:
	return super() and not _has_more(side)


func _is_empty() -> bool:
	return has_gun() and kit.rounds < burst and kit.magazines <= 0 and kit.get("loose", 0) <= 0


func fire() -> bool:
	if _is_empty() and _has_more(side):
		draws_other()
		say(PoliceTalk.EMPTY.pick_random(), "", 0.0)
		start(Does.AIMS)
		return false
	return super()


## The one in their hands goes away, and the other one comes out.
func draws_other() -> void:
	var had := {gun = data.gun, rounds = kit.rounds, magazines = kit.magazines, loose = kit.get("loose", 0)}
	_takes(side)
	side = had


func _takes(gun: Dictionary) -> void:
	data.gun = gun.gun
	kit.rounds = gun.rounds
	kit.magazines = gun.magazines
	kit.loose = gun.loose
	full.rounds = GUNS[data.gun].holds
	full.magazines = Armory.SPARE.get(data.gun, 1)
	burst_every = GUNS[data.gun].every
	reloads_for = GUNS[data.gun].reloads
	_since_shot = 0.0
	if _arms:
		_arms.queue_free()
		_arms = null


## Back to the long gun as soon as there is something in it again.
func takes_better_gun() -> void:
	if side and GUNS[side.gun].carries and _has_more(side):
		draws_other()


# --- wounds ----------------------------------------------------------------------------------------------------------------

func pass_time(hours: float) -> void:
	if not dying and is_out() and (needs.is_bleeding() or needs.levels.health < TREATS_BELOW) and is_awake() and not is_in_fight() and not mind.senses.has(Mind.IT) and _gets_kit():
		dresses()
	super(hours)


## Out of their own pack, else out of that of somebody beside them, else out of a drawer at home.
func _gets_kit() -> bool:
	if loses("medkit"):
		return true
	for one: Folk in _game.alife.band_of(self).fit():
		if one is Officer and one.place == place and one.loses("medkit"):
			return true
	return living() is Duty and (living() as Duty).takes_from_drawer("medkit", self)


func dresses() -> void:
	needs.stop_bleeding()
	needs.levels.health = maxf(needs.levels.health, minf(needs.levels.health + MEDKIT, Needs.HEALS_AWAKE))
	_game.sounds.play_from(place, "cloth", _game, x, 0.3)
	say(PoliceTalk.TREATS.pick_random(), "", 0.0)


## How much of what there is to know about it they know, from 0 to 1.
func insight() -> float:
	return mind.insight()


## They know enough about it to live by it: nobody goes alone, nobody is left behind, and no gun is half empty.
func is_schooled() -> bool:
	return insight() >= KNOWS_ENOUGH


## Quiet, with the gun on the way in. The others crouch somewhere and listen.
func covers_door() -> bool:
	if not is_schooled() or not can_shoot() or fills_up():
		return is_schooled() and does == Does.RELOADS
	var room := Building.short(place)
	var door: float = Building.ROOMS[room][3] if Building.ROOMS.has(room) else -1.0
	if door >= 0.0 and absf(door - x) > 1.0:
		facing = signf(door - x)
	kneels = false
	if does != Does.AIMS:
		start(Does.AIMS)
	return true


func looks_into_eyes() -> bool:
	return mind.knows_that("faces") and mind.knows_that("light")


func uses_found_guns() -> bool:
	return false


func wants_thing(id: String) -> bool:
	if id == PoliceRadio.PART and not _game.alife.police_radio.needs_part():
		return false
	return id == Ascent.CARD and not id in pack or id in Toolbox.ITEMS and Toolbox.uses(self) == 0 or KEEPS.has(id) and pack.count(id) < KEEPS[id]


func belongings() -> Array:
	var flashes := []
	flashes.resize(int(kit.flashbangs))
	flashes.fill("flashbang")
	return _his_gun() + [Handsets.ITEMS[Handsets.POLICE]] + pack.filter(func(id: String) -> bool: return id in FIRST) + flashes + pack.filter(func(id: String) -> bool: return not id in FIRST)


## What is taken from a body: the long gun holds what was in it, a pistol lies beside its bullets.
func _his_gun() -> Array:
	var all := []
	for has: Dictionary in Armory.guns_of(self):
		var gun: Dictionary = GUNS[has.gun]
		var over: int = has.magazines * gun.holds + has.loose + (0 if gun.carries else has.rounds)
		all.append("%s:%d" % [gun.item, has.rounds] if gun.carries else gun.item)
		if over > 0:
			all.append("%s:%d" % [gun.rounds, mini(over, Item.STACKS[gun.rounds])])
	return all


func mumble() -> String:
	return PoliceTalk.mumbles(self)


func kick_words() -> String:
	return PoliceTalk.KICKS.pick_random()


func find_words() -> String:
	return PoliceTalk.FINDS.pick_random()


## On duty they stand.
func sits_down() -> bool:
	return false


## What they make of a voice that begs for help, whoever that is.
func judges(by: Object, _where: String) -> String:
	if by is Person and mind.knows_face(by.id_of()):
		return "stays"
	if is_schooled(): # hardly ever, and then a look from afar and with all of them
		return "wary" if randf() < STILL_LOOKS else "stays"
	if looks_into_eyes():
		return "falls" if randf() < STILL_GOES else "wary"
	return "falls" if randf() < (STILL_BELIEVES if mind.knows_that("faces") else BELIEVES) else "wary"


## Whether the way there ends so near to that voice that nobody could look first.
func walks_into(where: String, at_x: float) -> bool:
	if not is_schooled() or place == where:
		return false
	var way := Walking.find(_game, place, x, where, at_x, _game.alife.band_of(self).keys())
	return not way.is_empty() and absf(way[-1][2] - at_x) < EYES_FROM


## Somebody whom they know better by now.
func sees_through(one: Object) -> bool:
	return one is Convert and (one.is_open() or mind.knows_face(one.id_of()))


func turns_away() -> String:
	var band := _game.alife.band_of(self)
	if is_in_fight() or band and band.wants == Band.Wants.HIDE:
		return PoliceTalk.BUSY.pick_random()
	return PoliceTalk.HAD_ENOUGH.pick_random() if mind.opinions.of("player") <= Opinions.DISLIKES - 10.0 else ""


func answer() -> String:
	return (PoliceTalk.by_rank(self, PoliceTalk.YES, PoliceTalk.BOSS_YES) if is_player_police() and trusts_colleague() else PoliceTalk.ANSWERS).pick_random()


# --- the survivor -------------------------------------------------------------------------------------------------------

func talk() -> Dictionary:
	var tree := PoliceTalk.FACE.duplicate()
	tree.nodes = PoliceTalk.FACE.nodes.merged(HoldingTalk.NODES).merged(StopTalk.NODES)
	return _game.alife.quartermaster.talk_of(self, tree)


func words() -> Dictionary:
	return super().merged(PoliceTalk.words(self), true).merged({my_name = Careers.short_name(), found = _game.alife.stops.found_word()})


# --- they want to know who I am, see Holding ---

func wants_papers() -> bool:
	return _game.alife.holding.wants_my_papers()


func means_business() -> bool:
	return asks_about_gun() or finds_weapon() or wants_papers() or orders_me_down() or robs_me() or questions_me() or wants_me_in()


# --- on the ground, see Stops ---

func orders_me_down() -> bool:
	return _game.alife.stops.orders_me_down(self)


func robs_me() -> bool:
	return _game.alife.stops.robs_me(self)


func questions_me() -> bool:
	return _game.alife.stops.questions_me(self) and wants_papers()


## A gun in my hands, see GunOrders.
func asks_about_gun() -> bool:
	return _game.alife.gun_orders.asks(self)


func talks_out_of_gun() -> void:
	_game.alife.gun_orders.lets_it_be()


## Something in my pockets, while I kneel before them.
func finds_weapon() -> bool:
	return _game.alife.stops.finds_weapon(self)


func talks_out_of_find() -> void:
	_game.alife.stops.lets_it_be(self)


func gives_up_find() -> void:
	_game.alife.stops.takes_find(self)


func wants_me_in() -> bool:
	return _game.alife.holding.waits_for_me(self)


func takes_me_in() -> void:
	_game.alife.holding.goes_in(self)


func leaves_me_out() -> void:
	_game.alife.holding.does_not_go_in(self)


func gets_me_down() -> void:
	_game.alife.stops.takes_me_down(self)


func leaves_me_standing() -> void:
	_game.alife.stops.does_not_get_down(self)


func is_told_vents() -> void:
	if _game.findings.knows_that("holes"):
		mind.learn("holes", 0.5)


func has_my_id() -> bool:
	return IdentityCheck.has_card(_game)


func has_other_id() -> bool:
	return _game.inventory.has("other_id")


## Those who have one and are not carrying it are sent for it once.
func may_get_my_id() -> bool:
	return Careers.has_papers() and not has_my_id() and _game.alife.holding.grace < 0.0


func sees_my_id() -> String:
	return "id_wanted" if not _game.alife.holding.is_shown_id(self) else ""


func sees_no_id() -> void:
	_game.alife.holding.is_refused(self)


func waits_for_my_id() -> void:
	_game.alife.holding.gives_time()


func has_flare_for_us() -> bool:
	return _game.inventory.has("flare")


## Whether furniture still blocks the stairs up from their floor.
func is_cut_off() -> bool:
	return living() is Duty and (living() as Duty).is_cut_off()


## Whether they know about the violet lights: they have them somewhere on their floor.
func has_violet_lamps() -> bool:
	return living() is Duty and not _game.uv_lamps.lights.is_empty()


func knows_violet_lamps() -> bool:
	return has_violet_lamps() and mind.knows_that("uv")


## One of them may say where the lights go.
func may_place_lights() -> bool:
	return is_player_police() and has_violet_lamps()


func about_lights() -> Dictionary:
	return PoliceTalk.lights(self)


## The vest looks a little different in every drawn picture, so what goes on for long shows one and the same vest instead.
func work_motion() -> String:
	return "knocks" if does == Soldier.Does.WORKS and pose == "beat" else super()


func swings_arms() -> bool:
	return true


## Whether they are at the furniture on the stairs.
func is_clearing() -> bool:
	return living() is Duty and living().job.get("deed", "") == "clear_post" and does == Soldier.Does.WORKS


func is_moving_up() -> bool:
	return _game.alife.ascent.has_begun() and not _game.alife.ascent.has_joined


func has_part_for_us() -> bool:
	return _part() != ""


func _part() -> String:
	for id: String in Plugs.PARTS:
		if _game.inventory.has(id):
			return id
	for id: String in Toolbox.ITEMS:
		if _game.inventory.has(id):
			return id
	return ""


## On the chair in front of the radio.
func is_at_radio() -> bool:
	return desk_motion() != ""


func is_soldering() -> bool:
	return is_at_radio() and _game.alife.police_radio.stage == PoliceRadio.Stage.FITTED


## Not to somebody whom they dislike, or who can hardly keep their eyes open.
func may_lend_radio() -> bool:
	return is_soldering() and _game.needs.levels.rest >= RadioDesk.TOO_TIRED and mind.opinions.of("player") > Opinions.DISLIKES


## The survivor sits down there as soon as the talk is over, see RadioDesk.
func lends_radio() -> Dictionary:
	_game.alife.police_radio.is_lent = true
	return {says = RadioTalk.LENDS, ends = true, answers = []}


func has_radio_part_for_us() -> bool:
	return _game.alife.police_radio.wants_part() and _game.inventory.has(PoliceRadio.PART)


func take_radio_part() -> String:
	if not _game.alife.police_radio.take_part(self):
		return ""
	_game.alife.quartermaster.was_brought(PoliceRadio.PART)
	return "radio_part"


## The best thing that anybody could bring them. The checkpoint has one gun more than it has officers.
func take_flare() -> String:
	if not has_flare_for_us():
		return ""
	_game.inventory.use_up("flare")
	gets("flare")
	_game.alife.social.did(_game.survivor, "brought", self)
	for one: Folk in _game.alife.alive():
		if one is Officer: # they tell each other at once
			one.mind.opinions.remember("brought", "player", "me", "", "flare %s %.2f" % [one.id_of(), _game.traces.now()], GRATEFUL)
	_game.needs.take({"sanity": 0.08})
	if _game.alife.custody.gave_gun:
		return "flare_again"
	_game.alife.custody.gave_gun = true
	for id: String in Police.THANKS:
		hand_over(id)
	return "flare_gun"


func take_part() -> Variant:
	var runs_it := _game.alife.quartermaster
	if runs_it.open == "plug" and runs_it.is_head(self) and runs_it.has_goods(): # she asked for it
		return runs_it.hand_over(self)
	var id := _part()
	if id == "":
		return ""
	if id in Toolbox.ITEMS:
		var item := _game.inventory.find(id)
		_game.inventory.remove(item)
		gets(Toolbox.as_kept(item))
	else:
		_game.inventory.use_up(id)
		gets(id)
	_game.alife.social.did(_game.survivor, "brought", self)
	return "part"


# --- trading. Whoever runs the base trades out of its storage, see Quartermaster ---

func _has_storage() -> bool:
	return _game.alife.quartermaster.is_head(self) and _game.alife.quartermaster.is_at_storage(self)


func to_trade() -> Array:
	return super().filter(func(code: String) -> bool: return not code.get_slice(":", 0) in Quartermaster.NOT_FOR_SALE) + (_game.alife.quartermaster.for_sale(self) if _has_storage() and _game.trading.with == self else []) # residents get theirs as guests


func parts_with(code: String, many := 1) -> void:
	if code in pack or not _has_storage() or not _game.alife.quartermaster.take_out(code):
		super(code, many)


func is_given(item: Item) -> String:
	return "" if _has_storage() and not Item.STACKS.has(item.id) and _game.alife.quartermaster.put_in(item) else super(item)


func owns(kind: String) -> int:
	return super(kind) + (_game.alife.quartermaster.count(kind) if _has_storage() else 0)


func is_with_somebody() -> bool:
	return _game.alife.custody.led(_game.alife.band_of(self)).any(func(one: Person) -> bool: return one.is_out())


## I say that whoever walks behind them is none of us. They have heard that before, about people who were only scared.
func is_warned() -> String:
	var one: Person = _game.alife.custody.led(_game.alife.band_of(self)).pick_random()
	if one == null:
		return "warned_gone"
	var likes := mind.opinions.of("player")
	var believes := 0.08 + (0.5 if likes >= Opinions.LIKES else 0.0) + (0.25 if mind.knows_that("faces") else 0.0) + (0.15 if _game.looks_like_soldier() or is_player_police() else 0.0)
	if one is Convert and randf() < believes:
		_game.alife.custody.is_doubted(one, self)
		return "warned_believes"
	mind.opinions.remember("slight", "player")
	return "warned_laughs"


## One of their own, a detective, see Holding.
func is_player_police() -> bool:
	return _game.alife.holding.is_colleague()


## The Lieutenant stands above the detective: takes no orders and does not walk behind.
func is_my_superior() -> bool:
	return is_player_police() and CopTalk.is_boss(self)


## A survivor from the police is one of them, whatever other people have done to them and whatever they think of residents. That
## ends only when that one attacks them, or kills somebody before their eyes.
func trusts_colleague() -> bool:
	return Careers.chosen == "police" and TURNS_ON_US.reduce(func(sum: float, what: String) -> float: return sum + mind.opinions.sum_of("player", what), 0.0) > Faction.HOSTILE * 100.0


# --- walking beside one of their own ---------------------------------------------------------------------------------------

## Each of the troopers is asked alone, and comes with a detective. Not while they bring somebody in, and not away from the soldiers.
func may_come() -> bool:
	return is_player_police() and not is_my_superior() and not comes_with_me() and not _game.squad.rescue.has(self) and mind.opinions.of("player") > Opinions.DISLIKES


func comes_with_me() -> bool:
	return _game.alife.partners.has(self)


func comes_along() -> String:
	if is_with_somebody():
		return "comes_later"
	if living() is Duty and (living() as Duty).job.get("deed", "") == "start_engine":
		living().stop()
	_game.alife.partners.add(self)
	return "comes"


func goes_back() -> void:
	_game.alife.partners.drop(self)


## They could not keep up.
func loses_partner() -> void:
	say(PoliceTalk.LOST_ME.pick_random(), "", 0.0)


# --- one of those they saved -----------------------------------------------------------------------------------------------

func freezes() -> void:
	_frozen = randf_range(FROZEN.x, FROZEN.y) * (FROZEN_BEFORE if mind.knows_that("faces") else 1.0)


## A UV light that they carry somewhere hangs on their back.
func show_himself(delta: float) -> void:
	super(delta)
	var has := UvLamps.ITEM in pack and does in [Does.STANDS, Does.WALKS, Does.LISTENS, Does.AIMS, Does.SHOOTS, Does.RELOADS]
	if _on_back == null and has:
		_on_back = Sprite2D.new()
		_on_back.texture = preload("res://art/clothes/icon_uv_stand.png")
		_on_back.visibility_layer = PixelRenderer.ART
		add_child(_on_back)
		move_child(_on_back, 0) # behind the body
	if _on_back:
		var side := facing if facing else 1.0
		_on_back.visible = has
		_on_back.position = clip_spot() + Vector2(-side * 19.0, 6.0)
		_on_back.rotation = side * 0.14


func live(delta: float) -> void:
	super(delta)
	_frozen = maxf(0.0, _frozen - delta)
	_next_flash = maxf(0.0, _next_flash - delta)
	if _flash:
		_flash.time += delta
		if _flash.time > 0.5 and does == Does.THROWS:
			start(Does.AIMS)
		if _flash.time > 0.4 + Squad.FLIES:
			_game.squad.burst(_flash.place, _flash.to)
			_flash = {}


## With nothing about: what is missing goes back into the gun. True while they are at that.
func fills_up() -> bool:
	if does == Does.RELOADS:
		return true
	if not is_schooled() or not has_gun() or kit.rounds >= GUNS[data.gun].holds or kit.magazines <= 0 and kit.get("loose", 0) <= 0 or not does in [Does.STANDS, Does.AIMS, Does.LISTENS]:
		return false
	start(Does.RELOADS)
	return true


func is_ready() -> bool:
	return _frozen <= 0.0 and _flash.is_empty() and super()


# --- not with the back to the wall --------------------------------------------------------------------------------------------

## Whoever knows enough about it does not let it corner them: out by the door or the corner behind them, some steps on, and
## the gun on the way it has to come. They do not go back in after it. True while they are at that.
func gives_ground(delta: float) -> bool:
	if not is_schooled() or does in [Does.HELD, Does.FLINCHES, Does.THROWS]:
		return false
	var known := mind.senses.last_known(Mind.IT)
	if known.is_empty():
		return false
	if place != known.place:
		if _came_by.is_empty() or _came_by[0] != place:
			return false
		var stand: float = clampf(_came_by[1] + COVERS_FROM * (1.0 if _came_by[1] < _game.building.width(place) / 2.0 else -1.0), 60.0, _game.building.width(place) - 60.0)
		if absf(stand - x) > 12.0:
			go(stand, Person.RUNS, delta)
		elif does == Does.RELOADS:
			return true
		else:
			facing = signf(_came_by[1] - x)
			if not does in [Does.AIMS, Does.SHOOTS]:
				start(Does.AIMS)
		return true
	var gap: float = absf(known.x - x)
	var side := signf(x - known.x) if x != known.x else -facing
	if gap > CORNERED or (_game.building.width(place) - x if side > 0.0 else x) > CORNERED:
		return false
	var out := []
	for way: Array in _game.building.ways(place):
		var hall: bool = way[3] in [Building.Way.CORNER, Building.Way.STAIRS] and not _game.building._is_chained(way, place) and not Building.is_outside(way[0]) or way[3] == Building.Way.DOOR and _game.building.is_hall(way[0])
		if hall and (way[1] - known.x) * side > 0.0 and absf(way[1] - x) < CORNERED and (out.is_empty() or absf(way[1] - x) < absf(out[1] - x)):
			out = way
	if out.is_empty():
		return false
	if go(out[1], Person.RUNS, delta):
		_game.place_called(out[0])
		_came_by = [out[0], out[2]]
		enter(out[0], out[2])
	return true


# --- flashbangs ----------------------------------------------------------------------------------------------------------------

## One of them at a time, when it comes near. True while they are at it.
func throws_flash(foe: Object) -> bool:
	if _flash:
		return true
	if not foe is Mimic or kit.flashbangs <= 0 or _next_flash > 0.0 or _frozen > 0.0 or foe.is_stunned() or not mind.senses.has(Mind.IT) or absf(foe.x - x) > THROWS_AT:
		return false
	for one: Folk in _game.alife.band_of(self).members:
		if one is Officer and one._flash:
			return false
	kit.flashbangs -= 1
	facing = signf(foe.x - x) if foe.x != x else facing
	_flash = {place = place, to = foe.x, time = 0.0}
	_next_flash = THROWS_AGAIN
	start(Does.THROWS)
	return true


# --- keeping it ------------------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return super().merged({gun = data.gun, side = side.duplicate()})


func from_save(kept: Dictionary) -> void:
	super(kept)
	side = kept.get("side", side).duplicate()
	if kept.get("gun", data.gun) != data.gun:
		_takes({gun = kept.gun, rounds = kit.rounds, magazines = kit.magazines, loose = kit.get("loose", 0)})
