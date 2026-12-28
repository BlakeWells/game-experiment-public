class_name Stops
extends RefCounted
## The police stop whoever they run into (`game.alife.stops`): on the ground, hands behind the back, handcuffs, and then the
## questions. Nobody can tell a person from what only looks like one, and they have been wrong before, so some of them shoot
## first. Never the survivor. What comes after that is up to what they hear: a cell, a place in the checkpoint, or the way home.
##
## Officers with nothing left to eat or to drink take it from whoever they stop, and some they leave there in handcuffs.
##
## Somebody with a gun in their hands they shoot at sight, and somebody who turns out to have one on them when they are searched.
## A knife in a pocket they take away. With a knife in the hand somebody is told to drop it, and is only shot when they go for
## somebody with it, see `_minds_blades`. Only one of their own, one in uniform, the night guard and whoever lives with them may carry one. The survivor gets to explain it.
##
## The criminal does the same for what people carry, me included (see Outlaw): a robber is in a scene with `only_robs`. He asks
## nothing and shoots nobody who lies there.
##
## The bodies are Surrender, the words StopTalk. Whom they know already they only talk to, see Custody.ask. A survivor from the
## police and one in uniform are not put on the ground.

enum Step {ORDERS, SHOOTS, CUFFS, ASKS, ROBS, DECIDES, FREES, SEARCHES}

## How likely they shoot somebody who gets down on the ground.
const KILLS := 0.18
## How likely somebody they robbed is left in handcuffs, the survivor too.
const LEAVES_CUFFED := 0.2
## As much as they take from one person.
const TAKES := 4
## Hours until the same person may be stopped again, and robbed again.
const AGAIN := 72.0
const ROBS_AGAIN := 24.0
## Hours in handcuffs until somebody has worked a hand out of them by themselves.
const WORKS_OUT := 3.0
## Seconds: hands up before they get down, over them with the handcuffs, until those click, at most for a step, and in a bag.
const HANDS_UP_FOR := 1.6
## How much better than in a fight they hit somebody who stands there with their hands up.
const CALMLY := 3.0
const CUFFING := 3.2
const CLICKS := 2.2
const LONGEST := {Step.ORDERS: 7.0, Step.SHOOTS: 7.0, Step.CUFFS: 12.0, Step.ASKS: 60.0, Step.ROBS: 14.0, Step.DECIDES: 25.0, Step.FREES: 12.0, Step.SEARCHES: 14.0}
const SEARCHING := 3.0
## The same for the two robbers, one with a gun in one hand, or both of them. Then the other one stands so far away on the other side, and does these.
const ALONE := 5.2
const TOGETHER := 3.9
const REACHES := 54.0
const COVERS_FROM := 62.0
const COVERS := ["covers", "looks_out"]
## So long somebody pleads who was found with a weapon.
const PLEADS_FOR := 1.8
## Hours until I have to explain what I carry again.
const LET_BE := 24.0
## How likely somebody drops a knife when they are told to, from the worst temper to the best, and seconds until they are told again.
const DROPS := Vector2(0.55, 0.95)
const WAITS_FOR_DROP := 2.0
## Where the officer stands, over them and while they talk.
const OVER := 36.0
const APART := 74.0
## From how far somebody helps a neighbour out of handcuffs, and seconds that takes.
const HELPS_FROM := 110.0
const HELPS_FOR := 5.0
const TICK := 1.0
## Hours until somebody who goes out for them wants to sit down again.
const HELPS_MOST := 36.0

## {id of the officer: {who, step, at, ...}}
var scenes := {}
## For the console and the checks.
## The same, for the checks to set.
var kills := KILLS
var leaves_cuffed := LEAVES_CUFFED
var counts := {stopped = 0, shot = 0, armed = 0, blades = 0, robbed = 0, left = 0}
## Whom they have seen with a gun: {id: true}. They tell each other over the radio.
var armed := {}
## Who has a knife in the hand and was told to drop it: {id: {at, told, drops}}, and who was shot at for that.
var blades := {}
var by_blade := {}
## When the survivor was put on the ground, and robbed. -INF before that.
var me_at := -INF
var me_robbed_at := -INF
var found_at := -INF
var _orders := ""
var _robs_me := false
var _answered := false
var _wait := 0.0
var _helped := {}
var _covered_at := -INF
var _game: Game


func _init(game: Game) -> void:
	_game = game


# --- what others ask -----------------------------------------------------------------------------------------------------------

func _now() -> float:
	return _game.traces.now()


## The officer or whoever is before them. Both stand still for it.
func holds(one: Object) -> bool:
	return not scenes.is_empty() and not _scene_of(one).is_empty()


func _scene_of(one: Object) -> Dictionary:
	var id := Alife.id_of(one)
	if scenes.has(id):
		return scenes[id]
	for by: String in scenes:
		if scenes[by].who == id:
			return scenes[by]
	return {}


func is_stopped(one: Object) -> bool:
	var scene := _scene_of(one)
	return not scene.is_empty() and scene.who == Alife.id_of(one)


## By somebody who is after nothing but their things.
func is_robbed(one: Object) -> bool:
	return is_stopped(one) and _scene_of(one).get("only_robs", false)


func has_me() -> bool:
	return is_stopped(_game.survivor)


## They go by what is in their own bags and in the lockers they can get to.
static func is_desperate(by: Officer) -> bool:
	var life := by.living() as Duty
	return life != null and (life.meals() == 0 and by.needs.levels.food < Person.EATS_BELOW or life.bottles() == 0 and by.needs.levels.water < Person.EATS_BELOW)


## Everybody once, and those they know only when they are hungry.
func may_stop(one: Person, by: Officer) -> bool:
	if one is TurnedSoldier or one is Folk and (one.is_licensed() or one.is_child()) or one is TurnedDaughter or holds(one) or holds(by) or by.is_in_fight() or by.mind.senses.has(Mind.IT):
		return false
	if _now() - one.memory.get("stopped", -INF) > AGAIN:
		return true
	return one is Civilian and is_desperate(by) and _now() - one.memory.get("was_robbed", -INF) > ROBS_AGAIN and one.kit.rations + one.kit.water > 0


## Those two do not chat before one of them has stopped the other.
func comes_first(one: Person, other: Person) -> bool:
	for pair: Array in [[one, other], [other, one]]:
		if pair[0] is Officer and _game.alife.custody.may_take(pair[1], pair[0]) and may_stop(pair[1], pair[0]):
			return true
	return false


# --- somebody who lives here --------------------------------------------------------------------------------------------------------

func begins(one: Person, by: Civilian) -> void:
	if by is Officer:
		counts.stopped += 1
		one.memory.stopped = _now()
	if one is Civilian and one.living():
		one.living().stop()
	_game.alife.social.interrupt(one)
	_game.alife.social.interrupt(by)
	scenes[by.id_of()] = {who = one.id_of(), step = Step.ORDERS, at = 0.0, kills = by is Officer and _will_shoot(one, by), robs = by is Outlaw or is_desperate(by), only_robs = by is Outlaw}
	by.facing = signf(one.x - by.x) if one.x != by.x else by.facing
	by.start(Soldier.Does.AIMS if by.has_gun() else Soldier.Does.STANDS)
	by.say(_talk(by).ORDERS.pick_random(), "", 0.0)
	one.stand_still()
	one.yields.go(Surrender.Pose.HANDS_UP)


## Not somebody who was good to them.
func _will_shoot(one: Person, by: Officer) -> bool:
	return by.can_shoot() and by.mind.opinions.of(one.id_of()) < Opinions.LIKES and randf() < kills


## A step of whoever takes part. False for everybody else.
func works(one: Folk, delta: float) -> bool:
	if one is Outlaw and one.pose in COVERS and not _is_at_it(one.partner()):
		one.pose = ""
		one.start(Soldier.Does.STANDS)
	if scenes.is_empty():
		return false
	var scene := _scene_of(one)
	if not scene.is_empty():
		if scene.who == one.id_of():
			_stays(one)
		else:
			_goes_on(one as Civilian, scene, delta)
		return true
	if one is Outlaw and _is_at_it(one.partner_here()):
		_covers(one, one.partner_here(), delta)
		return true
	if one is Officer: # whoever is with them covers the hall
		for by: String in scenes:
			var first := _game.alife.person(by)
			if first and first.place == one.place and _game.alife.band_of(first) == _game.alife.band_of(one):
				var at := _at(scenes[by])
				one.facing = signf(at - one.x) if at != one.x else one.facing
				if one.does != Soldier.Does.AIMS and one.does != Soldier.Does.RELOADS:
					one.start(Soldier.Does.AIMS if one.has_gun() else Soldier.Does.STANDS)
				return true
	return false


func _is_at_it(one: Outlaw) -> bool:
	return one != null and scenes.has(one.id_of())


## The other robber stands on the far side of whoever kneels there, with the pistol on them, and looks down the hall now and then.
## Without room there he stands behind his partner.
func _covers(one: Outlaw, by: Outlaw, delta: float) -> void:
	var scene: Dictionary = scenes[by.id_of()]
	var at := _at(scene)
	var level := _game.place_called(one.place)
	var side := signf(at - by.x) if at != by.x else 1.0
	if not scene.has("covers_at"):
		var there := at + side * COVERS_FROM
		scene.covers_at = there if there > level.walk_from and there < level.walk_to and Walking.shut_between(_game, one.place, by.x, there) == null else by.x - side * COVERS_FROM
	if absf(one.x - scene.covers_at) > 6.0 and scene.get("covers_for", 0.0) < 5.0:
		scene.covers_for = scene.get("covers_for", 0.0) + delta
		one.go(scene.covers_at, Person.HURRIES, delta)
		return
	var to_them := signf(at - one.x) if at != one.x else one.facing
	scene.watched = scene.get("watched", 0.0) + delta
	if scene.step == Step.ORDERS:
		one.facing = to_them
		one.start(Soldier.Does.AIMS if one.has_gun() else Soldier.Does.STANDS)
		return
	var aims: float = WorkArms.lasts_for(COVERS[0])
	var looks := fmod(scene.watched, aims + WorkArms.lasts_for(COVERS[1])) > aims
	one.pose = COVERS[int(looks)]
	one.facing = -to_them if looks else to_them
	one.start(Soldier.Does.WORKS)
	if scene.step == Step.ROBS and not scene.has("talked") and scene.at > 0.8:
		scene.talked = true
		var said: Array = OutlawTalk.COVERS.pick_random()
		_game.speech.exchange([[one, said[0]], [by, said[1]]])


## The same for what only looks like a person.
func keeps(one: Convert) -> bool:
	if not is_stopped(one):
		return false
	_stays(one)
	return true


func _stays(one: Person) -> void:
	one.stand_still()
	if one is Folk:
		one.kneels = false
		if one.does != Soldier.Does.STANDS:
			one.start(Soldier.Does.STANDS)


## Where the words of whoever does it stand.
static func _talk(by: Civilian) -> Variant:
	return OutlawTalk if by is Outlaw else StopTalk


func _who(scene: Dictionary) -> Object:
	return _game.alife.who_is(scene.who)


func _at(scene: Dictionary) -> float:
	var who := _who(scene)
	return Alife.x_of(who) if who else 0.0


func _is_me(scene: Dictionary) -> bool:
	return scene.who == Holding.ME


func _next(scene: Dictionary, step: Step) -> void:
	scene.step = step
	scene.at = 0.0
	scene.erase("said")
	scene.erase("over")


## Up to somebody who lies there, and down on one knee beside them. True once they are at it.
func _bends_over(by: Civilian, scene: Dictionary, delta: float, pose := "cuffs", away := OVER) -> bool:
	var at := _at(scene)
	var side := signf(by.x - at) if by.x != at else 1.0
	if (absf(by.x - at) > away + 4.0 or away > OVER and absf(by.x - at) < away - 6.0) and not scene.get("over", false):
		by.go(at + side * away, Person.WALKS, delta)
		scene.at = minf(scene.at, 0.1) if absf(absf(by.x - at) - away) > 5.0 and scene.get("walked", 0.0) < 8.0 else 0.0
		scene.walked = scene.get("walked", 0.0) + delta
		by.facing = -side
		return false
	if not scene.get("over", false):
		scene.over = true
		scene.at = 0.0
	by.facing = -side
	if by.does != Soldier.Does.WORKS or by.pose != pose:
		by.pose = pose
		by.start(Soldier.Does.WORKS)
	return true


func _gets_up(by: Civilian) -> void:
	if by.does == Soldier.Does.WORKS:
		by.pose = ""
		by.start(Soldier.Does.STANDS)


func _steps_back(by: Civilian, scene: Dictionary, delta: float) -> bool:
	_gets_up(by)
	var at := _at(scene)
	var side := signf(by.x - at) if by.x != at else 1.0
	if absf(by.x - at) < APART - 6.0 and scene.at < 3.0:
		by.go(clampf(at + side * APART, 40.0, _game.building.width(by.place) - 40.0), Person.WALKS, delta)
		return false
	by.facing = -side
	if by.does != Soldier.Does.STANDS:
		by.start(Soldier.Does.STANDS)
	return true


func _goes_on(by: Civilian, scene: Dictionary, delta: float) -> void:
	scene.at += delta
	var who := _who(scene)
	if who == null or scene.at > LONGEST[scene.step] and not _is_me(scene):
		_breaks_off(by.id_of())
		return
	match scene.step:
		Step.ORDERS: _orders_down(by, who, scene)
		Step.SHOOTS: _shoots(by, who as Person, scene)
		Step.CUFFS:
			if _bends_over(by, scene, delta):
				if not scene.has("said"):
					scene.said = true
					by.say(_talk(by).CUFFS.pick_random(), "", 0.0)
				if scene.at > CLICKS and not who.yields.cuffed:
					_cuffs(who)
				if scene.at > CUFFING:
					_gets_up(by)
					if scene.has("order"):
						_ends_order(by, who, scene)
						return
					if _finds_weapon(by, who, scene):
						return
					who.yields.go(Surrender.Pose.KNEELS)
					_next(scene, Step.ROBS if scene.get("only_robs", false) else Step.ASKS)
		Step.ASKS:
			if _steps_back(by, scene, delta):
				if _is_me(scene):
					_asks_me(by, scene)
				else:
					_asks(by, who as Person, scene)
		Step.ROBS:
			var helped: bool = by is Outlaw and by.partner_here() != null
			if _bends_over(by, scene, delta, "cuffs" if not by is Outlaw else "robs_both" if helped else "robs_alone", OVER if not by is Outlaw else REACHES):
				if not scene.has("said"):
					scene.said = true
					by.say(_talk(by).ROBS.pick_random(), "", 0.0)
				if scene.at > (SEARCHING if not by is Outlaw else TOGETHER if helped else ALONE):
					_takes_food(by, who, scene)
		Step.DECIDES:
			if _steps_back(by, scene, delta) and scene.at > 0.6 and not _game.speech.is_in_exchange(by):
				_ends_talk(by, who as Person, scene)
		Step.FREES:
			if _bends_over(by, scene, delta) and scene.at > CLICKS:
				_takes_off(who)
				if scene.has("order"):
					_ends_order(by, who, scene)
					return
				who.yields.go(Surrender.Pose.STANDS)
				_gets_up(by)
				_is_over(by, who, scene)
		Step.SEARCHES:
			if _bends_over(by, scene, delta) and scene.at > Arrests.SEARCHES_FOR:
				_ends_order(by, who, scene)


## It was the detective who wanted that, see Arrests.
func _ends_order(by: Civilian, who: Object, scene: Dictionary) -> void:
	scenes.erase(by.id_of())
	_gets_up(by)
	_game.alife.arrests.is_done(by, who, scene)


# --- step by step ---------------------------------------------------------------------------------------------------------------------

func _orders_down(by: Civilian, who: Object, scene: Dictionary) -> void:
	if scene.at < HANDS_UP_FOR:
		return
	if not scene.has("said"):
		scene.said = true
		if scene.get("kills", false):
			_next(scene, Step.SHOOTS)
			return
		who.yields.go(Surrender.Pose.LIES)
		if who is Person:
			_game.speech.say(StopTalk.YIELDS.pick_random(), who)
	if who.yields.is_there() and scene.at > HANDS_UP_FOR + 1.0:
		_next(scene, Step.CUFFS)


## Hands up, and still. He pulls the trigger all the same.
func _shoots(by: Officer, who: Person, scene: Dictionary) -> void:
	if not by.does in [Soldier.Does.AIMS, Soldier.Does.SHOOTS, Soldier.Does.RELOADS]:
		by.start(Soldier.Does.AIMS)
	if scene.get("armed", false) and scene.at < PLEADS_FOR:
		return
	if by.does in [Soldier.Does.AIMS, Soldier.Does.SHOOTS] and by.is_ready() and by.fire():
		scene.fired = true
		scene.woman = who is Civilian and who.data.woman
		_game.alife.shoots_for(who, "hid_gun" if scene.get("armed", false) else "nerves", by)
		_game.alife.band_of(by)._shoot(by, who, CALMLY)
	if by.out_of_ammo():
		_breaks_off(by.id_of())


## Hands in their pockets. A blade changes hands, and whoever has a gun there is asked nothing any more. The survivor is.
func _finds_weapon(by: Civilian, who: Object, scene: Dictionary) -> bool:
	if who is Survivor:
		var item := Threat.best(_game)
		if item and not is_let_be():
			scene.found = item
		return false
	if by is Outlaw: # he takes it with everything else
		return false
	var one := who as Civilian
	if one == null:
		return false
	if one.has_blade():
		_takes_blades(one, by)
		if not one.has_gun() or not by.can_shoot():
			_game.speech.exchange([[by, StopTalk.FINDS_BLADE.pick_random()], [one, StopTalk.GIVES_BLADE.pick_random()]])
	if not one.has_gun() or not by.can_shoot():
		return false
	scene.armed = true
	_game.speech.exchange([[by, StopTalk.FINDS_GUN.pick_random()], [one, StopTalk.PLEADS.pick_random()]])
	_next(scene, Step.SHOOTS)
	return true


func _takes_blades(one: Civilian, by: Civilian) -> void:
	counts.blades += 1
	for blade: String in Civilian.BLADES:
		while one.loses(blade):
			by.gets(blade)


func _was_shot(by: Officer, scene: Dictionary) -> void:
	var had_weapon: bool = scene.get("armed", false)
	counts.shot += 1
	counts.armed += int(had_weapon)
	var lines := [[by, StopTalk.SHOT_ARMED.pick_random() if had_weapon else (StopTalk.SHOT_THEM_WOMAN if scene.get("woman", false) else StopTalk.SHOT_THEM).pick_random()]]
	for other: Folk in _game.alife.band_of(by).fit():
		if other != by and other is Officer and other.place == by.place and lines.size() < 2 and not had_weapon:
			lines.append([other, StopTalk.SAW_IT.pick_random()])
	_game.speech.exchange(lines)
	by.memory.shot_somebody = _now()


func _asks(by: Officer, who: Person, scene: Dictionary) -> void:
	if not scene.has("said"):
		scene.said = true
		var asks: Array = StopTalk.QUESTIONS.duplicate()
		asks.shuffle()
		var lines := []
		for i in 2:
			lines.append([by, asks[i][0]])
			lines.append([who, asks[i][1].pick_random()])
		var papers := _game.alife.holding.asks_for_id(who, by)
		scene.held = papers != [] and not _game.alife.holding.has_papers(who)
		_game.speech.exchange(lines + papers)
		scene.at = 0.0
		return
	if scene.at < 1.0 or _game.speech.is_in_exchange(by):
		return
	by.mind.talk_with(who.mind)
	if _game.alife.custody.looks_into_eyes(who, by): # that was no person
		_breaks_off(by.id_of())
	elif scene.robs:
		_next(scene, Step.ROBS)
	else:
		_decides(by, who, scene)


## What is to become of them: into a cell, to the others, or home.
func _decides(by: Officer, who: Person, scene: Dictionary) -> void:
	_next(scene, Step.DECIDES)
	var custody := _game.alife.custody
	if scene.get("held", false) and _game.alife.holding.can_hold():
		scene.how = "cell"
	elif custody.is_full():
		scene.how = "full"
		_game.speech.exchange([[by, StopTalk.FULL.pick_random()], [who, StopTalk.FULL_ANSWERS.pick_random()], [by, StopTalk.FULL_ADVICE.pick_random()]])
	else:
		scene.how = "asked"
		by.say(StopTalk.LETS_GO.pick_random(), "", 0.0)


func _ends_talk(by: Civilian, who: Person, scene: Dictionary) -> void:
	if scene.how == "cell": # those stay on until the door is shut
		who.yields.go(Surrender.Pose.STANDS)
		scenes.erase(by.id_of())
		_game.alife.custody.takes_to_cell(who, by)
	elif scene.how == "left":
		who.yields.go(Surrender.Pose.STANDS)
		_leaves(by, who)
	else:
		_next(scene, Step.FREES)


## The handcuffs are off.
func _is_over(by: Civilian, who: Object, scene: Dictionary) -> void:
	scenes.erase(by.id_of())
	if who is Survivor:
		return
	match scene.get("how", ""):
		"full":
			_game.alife.custody.said_no[who.id_of()] = _now()
		"asked":
			_game.alife.custody.ask(who, by)
		_:
			_game.speech.exchange([[who, StopTalk.FREE.pick_random()]])


# --- nothing left to eat -------------------------------------------------------------------------------------------------------------

func _takes_food(by: Civilian, who: Object, scene: Dictionary) -> void:
	var took := robs(by, who)
	var leaves := not who is Convert and randf() < leaves_cuffed
	_gets_up(by)
	if by is Outlaw and who is Convert: # nothing in there, and it does not like to be touched
		who.open_up(by)
		return
	var says: Array = StopTalk.LEAVES_CUFFED if leaves else StopTalk.TOOK_ALL
	if by is Outlaw:
		says = OutlawTalk.TOOK_NOTHING if took == 0 and not leaves else (OutlawTalk.LEAVES_CUFFED if leaves else OutlawTalk.TOOK_ALL)
	if who is Survivor:
		if by is Officer:
			me_robbed_at = _now()
		by.say(says.pick_random(), "", 0.0)
		if leaves:
			who.yields.go(Surrender.Pose.STANDS)
			_leaves(by, who)
		else:
			_next(scene, Step.FREES)
		return
	_next(scene, Step.DECIDES)
	scene.how = "left" if leaves else "go"
	_game.speech.exchange([[who, (_talk(by).GIVES if took else _talk(by).HAS_NOTHING).pick_random()], [by, says.pick_random()]] + ([[who, StopTalk.LEFT_CUFFED.pick_random()]] if leaves else []))


## Food and water, whatever is on top. Returns how many things.
func robs(by: Civilian, who: Object) -> int:
	if by is Outlaw:
		return by.takes_from(who) if not who is Convert else 0
	var took := 0
	if who is Survivor:
		for item: Item in _game.inventory.carried():
			if took < TAKES and (item.id in Civilian.FOOD or item.id == "water"):
				_game.inventory.remove(item)
				by.gets(item.id)
				took += 1
	elif who is Civilian:
		for id: String in who.pack.duplicate():
			if took < TAKES and (id in Civilian.FOOD or id == "water") and who.loses(id):
				by.gets(id)
				took += 1
		who.memory.was_robbed = _now()
	counts.robbed += 1
	_game.alife.social.did(by, "robbed", who)
	_game.event_log.note("police", "%s robbed %s: %d things to eat and drink" % [by.called, _name_of(who), took], by.place)
	return took


static func _name_of(who: Object) -> String:
	return "you" if who is Survivor else who.called


func _leaves(by: Civilian, who: Object) -> void:
	counts.left += int(by is Officer)
	scenes.erase(by.id_of())
	_game.event_log.note("police" if by is Officer else "robbed", "%s left %s in handcuffs" % [by.called, _name_of(who)], by.place)
	if who is Person:
		who.memory.was_cuffed = _now()


func _cuffs(who: Object) -> void:
	who.yields.cuff()
	if who is Person:
		who.memory.erase("cuffed_by")
	if who is Survivor:
		_game.squad.escort.cuffs.put_on(true, true)
	else:
		_game.sounds.play_from(who.place, "locked", _game, who.x, 0.4)


func _takes_off(who: Object) -> void:
	who.yields.uncuff()
	if who is Survivor:
		_game.squad.escort.cuffs.take_off()
	else:
		who.memory.was_cuffed = _now()
		_game.sounds.play_from(who.place, "pin_sets", _game, who.x, 0.4)


## Something else happens. Nobody is left lying there in handcuffs for that.
func _breaks_off(id: String) -> void:
	var scene: Dictionary = scenes[id]
	scenes.erase(id)
	var by := _game.alife.person(id) as Civilian
	if by:
		_gets_up(by)
	var who := _who(scene)
	if who == null or who is Person and not who.is_out():
		return
	if scene.has("order"):
		_game.alife.arrests.breaks_off(who, scene)
		return
	if who.yields.cuffed:
		_takes_off(who)
	who.yields.go(Surrender.Pose.STANDS)
	if scene.get("fired", false) and by and who is Civilian: # they run, and tell everybody
		by.say(StopTalk.MISSED.pick_random(), "", 0.0)
		_game.alife.band_of(who)._run_from(by)


# --- where nobody could see it ----------------------------------------------------------------------------------------------------------

## True when they come along, into the checkpoint or into a cell.
func unseen(who: Civilian, by: Officer) -> bool:
	var custody := _game.alife.custody
	if not may_stop(who, by):
		return custody.ask(who, by)
	counts.stopped += 1
	who.memory.stopped = _now()
	if who.has_blade():
		_takes_blades(who, by)
	var has_weapon := by.can_shoot() and who.has_gun()
	if has_weapon or _will_shoot(who, by):
		counts.armed += int(has_weapon)
		by.kit.rounds = maxi(0, by.kit.rounds - 1)
		counts.shot += 1
		_game.alife.shoots_for(who, "hid_gun" if has_weapon else "nerves", by)
		_game.event_log.hurt(who, "shot", by)
		_game.alife.lose(who, by)
		return false
	by.mind.talk_with(who.mind)
	who.memory.was_cuffed = _now()
	if is_desperate(by):
		robs(by, who)
		if randf() < leaves_cuffed:
			who.yields.cuff()
			_leaves(by, who)
		return false
	return custody.ask(who, by)


## The same for somebody who only robs.
func unseen_robbery(who: Civilian, by: Outlaw) -> void:
	by.takes_from(who)
	if randf() < leaves_cuffed:
		who.yields.cuff()
		_leaves(by, who)


# --- the survivor --------------------------------------------------------------------------------------------------------------------------

## Those in uniform show who they are on their feet, and nobody orders their own detective around.
func wants_me_down() -> bool:
	return not _game.alife.holding.is_colleague() and not _game.looks_like_soldier() and Careers.chosen != "soldier" and _now() - me_at > AGAIN


func orders_me_down(by: Officer) -> bool:
	return _orders == by.id_of() and not _robs_me


func robs_me(by: Civilian) -> bool:
	return _orders == by.id_of() and _robs_me


## While they kneel before one of them, in handcuffs.
func questions_me(by: Officer) -> bool:
	return has_me() and scenes.has(by.id_of()) and scenes[by.id_of()].step == Step.ASKS


func tells_me(by: Civilian, robs := false) -> void:
	_orders = by.id_of()
	_robs_me = robs
	by.use(_game)


## I said no, or nothing. Nobody forces me down: they remember it, and ask for an ID while I stand.
func does_not_get_down(by: Officer) -> void:
	_orders = ""
	if _robs_me:
		me_robbed_at = _now()
	else:
		me_at = _now()
	by.mind.opinions.remember("slight", "player")


## He has what he wanted, or not, and says nothing more about it.
func lets_me_be(by: Civilian) -> void:
	if _orders == by.id_of():
		_orders = ""


## I get down. That happens only when I have said so.
func takes_me_down(by: Civilian) -> void:
	_orders = ""
	if has_me() or holds(by):
		return
	counts.stopped += int(by is Officer)
	if not _robs_me:
		me_at = _now()
	scenes[by.id_of()] = {who = Holding.ME, step = Step.ORDERS, at = HANDS_UP_FOR, robs = by is Outlaw or is_desperate(by), only_robs = _robs_me}
	_answered = false


func finds_weapon(by: Officer) -> bool:
	return has_me() and scenes.has(by.id_of()) and scenes[by.id_of()].step == Step.ASKS and scenes[by.id_of()].get("found") != null


func found_word() -> String:
	for by: String in scenes:
		if scenes[by].get("found") != null:
			return Threat.word_for(scenes[by].found)
	return ""


## I have talked my way out of it.
func lets_it_be(by: Officer = null) -> void:
	found_at = _now()
	if by and scenes.has(by.id_of()):
		scenes[by.id_of()].erase("found")


func takes_find(by: Officer) -> void:
	if scenes.has(by.id_of()) and scenes[by.id_of()].get("found") != null:
		var item: Item = scenes[by.id_of()].found
		_game.inventory.remove(item)
		by.gets(item.code())
		by.mind.opinions.remember("gave", "player")
	lets_it_be(by)


func is_let_be() -> bool:
	return _now() - found_at < LET_BE


func _asks_me(by: Officer, scene: Dictionary) -> void:
	if Conversation.current(_game) != null:
		scene.said = true
		return
	if not scene.has("said"):
		if scene.at > 0.8:
			by.use(_game)
			if Conversation.current(_game) != null or scene.at > 6.0:
				scene.said = true
		return
	var holding := _game.alife.holding
	if scene.get("found") == null and (holding.knows_me or holding.is_colleague() or holding.grace > _now()):
		if scene.robs and not holding.is_colleague():
			_next(scene, Step.ROBS)
		else:
			by.say(StopTalk.LETS_GO.pick_random(), "", 0.0)
			_next(scene, Step.FREES)
		return
	scenes.erase(by.id_of()) # no answer, or the wrong one
	holding.takes_me(by)


## Somebody who has nothing left sees that I am still well fed.
func _minds_me() -> void:
	if has_me() or _game.looks_like_soldier() or Careers.chosen == "soldier" or not _game.survivor.is_free() or _game._dying or Conversation.current(_game) != null \
			or _game.alife.holding.has(_game.survivor) or _now() - me_robbed_at < ROBS_AGAIN or _game.alife.holding.wants_my_papers() or _game.is_between_places():
		return
	for one: Folk in _game.alife.alive():
		if one is Officer and not _game.alife.holding.is_colleague() and one.is_shown() and one.is_fit() and one.is_awake() and not one.is_in_fight() and not one.is_talking() and not holds(one) and not one.comes_with_me() and one.mind.senses.has("player") \
				and absf(one.x - _game.survivor.world_x) < Holding.TALKS_FROM * 1.6 and one.mind.opinions.of("player") < Opinions.LIKES and is_desperate(one):
			tells_me(one, true)
			return


# --- every frame ------------------------------------------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	for id: String in scenes.keys():
		var scene: Dictionary = scenes[id]
		var by := _game.alife.person(id) as Civilian
		var who := _who(scene)
		var band := _game.alife.band_of(by) if by else null
		if scene.get("fired", false) and by and (who == null or who is Person and not who.is_out()):
			scenes.erase(id)
			_was_shot(by as Officer, scene)
		elif by == null or band == null or not by.is_fit() or by.is_in_fight() or band.wants in [Band.Wants.FIGHT, Band.Wants.FLEE, Band.Wants.HIDE] or who == null or who is Person and (not who.is_out() or who is Folk and who.is_in_fight() and scene.step != Step.SHOOTS) \
				or who is Convert and who.is_open() or _game.alife.place_of(who) != by.place or who is Survivor and _game._dying:
			_breaks_off(id)
	if _orders and Conversation.current(_game) == null: # I said nothing to that
		var by := _game.alife.person(_orders)
		_orders = ""
		if by is Outlaw and not has_me():
			by.is_refused()
		elif by is Officer and not has_me():
			does_not_get_down(by)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = TICK
	_minds_me()
	_minds_guns()
	_minds_blades()
	_minds_the_cuffed()
	_minds_the_helpers()
	_covers_guests()


# --- guns ---------------------------------------------------------------------------------------------------------------------------------

## Whether they shoot that one at sight.
func is_armed(one: Object) -> bool:
	return one is Civilian and not armed.is_empty() and armed.has(one.id_of()) and not _may_carry(one)


## Whoever lives with them, soldiers and their own, and whoever walks with a survivor from the police.
func _may_carry(one: Civilian) -> bool:
	return one is Officer or one is Folk and (one.is_licensed() or one.is_child()) or Custody._is_here(one) or _game.alife.custody.has(one) or _game.alife.holding.has(one) or _game.squad.rescue.has(one) or _game.alife.partners.has(one) and _game.alife.holding.is_colleague()


## Only a gun that is in their hands, before the eyes of one of them. With the monster near nobody cares who else is armed.
func _minds_guns() -> void:
	for by: Folk in _game.alife.alive():
		if not by is Officer or not by.is_fit() or not by.is_awake() or not by.can_shoot() or by.mind.senses.has(Mind.IT) or by.is_in_fight():
			continue
		for one: Folk in _game.alife.alive():
			if one is Civilian and one.place == by.place and one.is_out() and one.shows_gun() and by.mind.senses.has(one.id_of()) and not armed.has(one.id_of()) and not _may_carry(one) and not is_stopped(one):
				armed[one.id_of()] = true
				_game.alife.shoots_for(one, "gun", by)
				_game.alife.social.interrupt(by)
				_game.alife.band_of(by)._think = 0.0


## A knife that is out. They are told to drop it, twice, and most do. Nobody is shot for holding it, only for going at somebody
## with it after they were told.
func _minds_blades() -> void:
	for id: String in blades.keys():
		var had := _game.alife.person(id) as Civilian
		if had == null or not had.is_out() or not had.in_hand:
			blades.erase(id)
			if by_blade.erase(id):
				armed.erase(id)
	for one: Folk in _game.alife.alive():
		if not one is Civilian or not one.is_fit() or not one.in_hand or one is Outlaw or armed.has(one.id_of()) or _may_carry(one) or is_stopped(one):
			continue
		var by := _sees_blade(one)
		if by == null:
			continue
		var id: String = one.id_of()
		if not blades.has(id):
			blades[id] = {at = 0.0, told = 1, drops = randf() < lerpf(DROPS.x, DROPS.y, 1.0 - one.data.temper)}
			_tells_to_drop(by, one, StopTalk.DROP_BLADE)
			continue
		var it: Dictionary = blades[id]
		it.at += TICK
		if it.drops:
			_drops_blade(one, by)
		elif one.pose == "stabs" or it.at >= WAITS_FOR_DROP * 2.0 and one.is_in_fight(): # at somebody, and they were told
			armed[id] = true
			by_blade[id] = true
			_game.alife.shoots_for(one, "knife", by)
			by.say(StopTalk.FIRES_AT_BLADE.pick_random(), "", 0.0)
			_game.alife.social.interrupt(by)
			_game.alife.band_of(by)._think = 0.0
		elif it.at >= WAITS_FOR_DROP and it.told < 2:
			it.told = 2
			one.say(StopTalk.KEEPS_BLADE.pick_random(), "", 0.0)
			_tells_to_drop(by, one, StopTalk.DROP_BLADE_AGAIN)


func _sees_blade(one: Civilian) -> Officer:
	for by: Folk in _game.alife.alive():
		if by is Officer and by != one and by.place == one.place and by.is_fit() and by.is_awake() and by.can_shoot() and not holds(by) and not by.is_in_fight() and not by.mind.senses.has(Mind.IT) and by.mind.senses.has(one.id_of()):
			return by
	return null


func _tells_to_drop(by: Officer, one: Civilian, words: Array) -> void:
	_game.alife.social.interrupt(by)
	by.facing = signf(one.x - by.x) if one.x != by.x else by.facing
	by.start(Soldier.Does.AIMS)
	by.say(words.pick_random(), "", 0.0)


## It lies on the floor, the hands go up, and then it is a stop like any other.
func _drops_blade(one: Civilian, by: Officer) -> void:
	blades.erase(one.id_of())
	one.drops_blade()
	_game.alife.band_of(one).want(Band.Wants.REST)
	one.say(StopTalk.DROPS_BLADE.pick_random(), "", 0.0)
	if not holds(by):
		begins(one, by)
		scenes[by.id_of()].kills = false # they did what they were told


## They get out of them by themselves after a while, or somebody helps who comes by.
func _minds_the_cuffed() -> void:
	for one: Folk in _game.alife.alive():
		if not one is Civilian or not one.yields.cuffed or holds(one) or _game.alife.arrests.has(one) or _game.alife.custody.has(one) or _game.alife.holding.has(one):
			continue
		if _now() - one.memory.get("was_cuffed", -INF) > WORKS_OUT:
			gets_free(one, null)
			continue
		var helper: Folk = null
		for other: Folk in _game.alife.alive():
			if other is Civilian and not other is Officer and other != one and other.place == one.place and absf(other.x - one.x) < HELPS_FROM and other.is_fit() and other.is_awake() and not other.yields.cuffed and not other.is_in_fight() and not one.is_in_fight() and not _game.alife.is_hostile(other, one) and other.mind.senses.has(one.id_of()):
				helper = other
		_helped[one.id_of()] = _helped.get(one.id_of(), 0.0) + TICK if helper else 0.0
		if helper and _helped[one.id_of()] >= HELPS_FOR:
			gets_free(one, helper)


## By themselves, by a neighbour, or by the survivor.
func gets_free(one: Civilian, by: Object) -> void:
	_helped.erase(one.id_of())
	_takes_off(one)
	if by == null:
		one.say(StopTalk.CUFFS_OFF.pick_random(), "", 0.0)
		return
	_game.alife.social.did(by, "rescued", one)
	var says: Variant = OutlawTalk if _game.alife.person(one.memory.get("cuffed_by", "")) is Outlaw else StopTalk
	if by is Person:
		_game.speech.exchange([[by, says.HELPS_OUT.pick_random()], [one, says.IS_HELPED.pick_random()]])
	else:
		one.say(says.IS_HELPED.pick_random(), "", 0.0)


func is_freed_by_me(one: Person) -> void:
	if one.yields.cuffed and one is Civilian:
		one.look_at_survivor()
		gets_free(one, _game.survivor)


# --- those who go out for them ------------------------------------------------------------------------------------------------------------

## They say where they are off to, and when they are back. After a fright, or after a day and a half, somebody else has to go.
func _minds_the_helpers() -> void:
	for one: Civilian in _game.alife.custody.guests():
		if not one.memory.has("helps_police") or one.living() == null:
			continue
		var is_home := one.place == one.living().home_path()
		var is_out: bool = one.memory.get("is_out_for_them", false)
		if one.living().way != "volunteers":
			one.memory.erase("helps_police")
		elif is_home and is_out:
			one.memory.is_out_for_them = false
			one.say(StopTalk.COMES_BACK.pick_random(), "", 0.0)
		elif not is_home and not is_out:
			one.memory.is_out_for_them = true
			one.say(StopTalk.GOES_OUT.pick_random(), "", 0.0)
		elif is_home and one.is_awake() and one.living().job.is_empty() and (one.mind.is_afraid() or _now() - one.memory.helps_police > HELPS_MOST):
			one.memory.erase("helps_police")
			one.memory.asked_help = _now()
			one.living().live_so("shelters")
			one.say(StopTalk.HAS_ENOUGH.pick_random(), "", 0.0)


## Whoever they took in is behind them when something gets into the checkpoint.
func _covers_guests() -> void:
	if _now() - _covered_at < 0.5:
		return
	for one: Folk in _game.alife.alive():
		if one is Officer and one.is_fit() and one.is_in_fight() and has_guests_here(one):
			_covered_at = _now()
			one.say(StopTalk.BEHIND_US.pick_random(), "", 0.0)
			return


## Somebody they answer for is in the same room.
func has_guests_here(one: Officer) -> bool:
	return _game.alife.ascent.home() != "" and one.place == Building.place(_game.alife.ascent.home()) and _game.alife.custody.guests().any(func(who: Civilian) -> bool: return who.place == one.place)


# --- keeping it --------------------------------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {counts = counts.duplicate(), armed = _by_gun(), found_at = found_at, me_at = me_at, me_robbed_at = me_robbed_at}


func from_save(kept: Dictionary) -> void:
	scenes.clear()
	blades.clear()
	by_blade.clear()
	_orders = ""
	counts = counts.merged(kept.get("counts", {}), true)
	armed = kept.get("armed", {}).duplicate()
	found_at = kept.get("found_at", -INF)
	me_at = kept.get("me_at", -INF)
	me_robbed_at = kept.get("me_robbed_at", -INF)


## Without those whom it was only about a knife with.
func _by_gun() -> Dictionary:
	var all := armed.duplicate()
	for id: String in by_blade:
		all.erase(id)
	return all
