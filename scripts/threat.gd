class_name Threat
extends RefCounted
## The survivor tells somebody to get off a floor or out of a place, with nothing but words or with a weapon in view, and
## what they make of it. With a weapon nearly everybody goes, unless they have one too. With words alone it is up to them, and
## whoever lives on that floor hardly ever does. The words are in CivilianTalk.THREAT, what follows is in KeepOut and
## DeedsOfLeaving.

enum Weapon {NONE, BLADE, GUN}

## What counts, the most frightening first, and what the survivor calls it.
const GUNS := {"shotgun": "shotgun", "mp5": "MP5", "p12": "pistol"}
const BLADES := {"fire_axe": "axe", "kitchen_knife": "knife", "shiv": "shiv"}

## From 0 to 1: how likely they go when all they get is words, and how much of that is left when they live on the floor.
const WORDS := 0.55
const AT_HOME := 0.12
## The same with a weapon in view and nothing of their own.
const AT_GUNPOINT := 0.97
const AT_GUNPOINT_HOME := 0.9
## And for whoever has a blade or a gun: against a blade, against a gun.
const ARMED := 0.25
const ARMED_AT_GUNPOINT := 0.5
## Against a gun of their own nothing impresses them more than this.
const HAS_GUN := 0.2
const LEAST := 0.02
## A uniform helps, and so does looking strong.
const UNIFORM := 0.25
const PER_STRENGTH := 0.05
## Hours that they stay away: after words, and after a weapon.
const STAYS_AWAY := Vector2(36.0, 96.0)
## Hours until they think about it again. Until then a no stays a no, unless a weapon comes out.
const MEANS_IT := 5.0
## How often whoever has a home there asks for a moment to pack.
const ASKS_TO_PACK := 0.6
## This brave and hot-tempered somebody with a weapon does not leave it at a no.
const DRAWS := 1.05
## How loud it is.
const LOUD := 0.5

## In the survivor's own flat: what it says there, how loud it is and how likely a guest goes, with nothing in the hands and
## with a weapon of their own. Hours that they keep away from there after it, and seconds between two yells.
const YELL := "Yell: get out"
const YELLS := ["Get out! Get out of my apartment!", "Out! This is my home! Out!", "Leave! Now! Get out of here!"]
const YELL_LOUD := 1.15
const GUEST := 0.97
const GUEST_ARMED := 0.6
const GUEST_STAYS_AWAY := 24.0
const YELLS_EVERY := 1.5


static var _yelled := -YELLS_EVERY


## The best thing that the survivor has to threaten with, or null.
static func best(game: Game) -> Item:
	for id: String in GUNS.keys() + BLADES.keys():
		for place: Array in game.inventory.places():
			for item: Item in place:
				if item and item.id == id:
					return item
	return null


static func word_for(item: Item) -> String:
	return "" if item == null else GUNS.get(item.id, BLADES.get(item.id, "weapon"))


static func kind_of(item: Item) -> Weapon:
	return Weapon.NONE if item == null else (Weapon.GUN if GUNS.has(item.id) else Weapon.BLADE)


## What is in view already, before anything is said: a gun in the hands.
static func in_view(game: Game) -> Weapon:
	return Weapon.GUN if game.pistol.gun() else Weapon.NONE


## Out with it. A gun is in the hands from then on, for everybody to see, the soldiers too.
static func show(game: Game) -> Weapon:
	var item := best(game)
	if kind_of(item) == Weapon.GUN and game.pistol.gun() != item:
		game.throwing.ready_up(item)
	elif kind_of(item) == Weapon.BLADE:
		game.sounds.play("pin_sets", game, game.survivor.world_x, 0.5)
	return kind_of(item)


## Whoever is in the survivor's flat right now and can be yelled at.
static func guests(game: Game) -> Array:
	return game.get_tree().get_nodes_in_group("interactables").filter(func(node: Node) -> bool: return node is Person and node.is_guest())


## At everybody in there, and the whole floor hears it.
static func yell(game: Game) -> void:
	if GameSpeed.seconds() - _yelled < YELLS_EVERY:
		return
	_yelled = GameSpeed.seconds()
	var talk := Conversation.current(game)
	if talk:
		talk.close()
	game.hail.drop()
	game.speech.say_mine((CopTalk.OUT_OF_MY_FLAT if CopTalk.is_on() else YELLS).pick_random())
	game.be_heard(game.survivor.position, YELL_LOUD, true)
	game.alife.noise(game.level.scene_file_path, game.survivor.world_x, YELL_LOUD, game.survivor)
	for one: Person in guests(game):
		one.is_yelled_out()


static func own_weapon(one: Civilian) -> Weapon:
	return Weapon.GUN if one.can_shoot() else (Weapon.BLADE if one.has_blade() else Weapon.NONE)


## Those who are with them count too.
static func their_weapon(one: Civilian) -> Weapon:
	var most := own_weapon(one)
	for other: Folk in one._game.alife.band_of(one).fit():
		if other is Civilian and other.place == one.place:
			most = maxi(most, own_weapon(other)) as Weapon
	return most


## Somebody whose home is on the floor where they stand.
static func lives_here(one: Civilian) -> bool:
	var life := one.living()
	return life != null and life.band.home != "" and one._game.building.floor_of(life.home_path()) == one._game.building.floor_of(one.place)


## From 0 to 1: how likely they do as they are told.
static func chance(one: Civilian, shown: Weapon) -> float:
	var theirs := their_weapon(one)
	var at_home := lives_here(one)
	if shown != Weapon.NONE and theirs == Weapon.NONE:
		return AT_GUNPOINT_HOME if at_home else AT_GUNPOINT
	var likely := WORDS
	if theirs != Weapon.NONE:
		likely = {Weapon.NONE: WORDS * 0.4, Weapon.BLADE: ARMED, Weapon.GUN: ARMED_AT_GUNPOINT}[shown]
	likely += (0.5 - one.mind.nerve()) * 0.6 + (0.3 - float(one.data.temper)) * 0.4 + (Stats.mine("strength") - 2) * PER_STRENGTH
	if one._game.looks_like_soldier():
		likely += UNIFORM
	likely = clampf(likely, LEAST, 0.9)
	if at_home:
		likely *= AT_HOME if shown == Weapon.NONE else 0.5
	return minf(likely, HAS_GUN) if theirs == Weapon.GUN else likely


static func stays_away(shown: Weapon) -> float:
	return STAYS_AWAY.x if shown == Weapon.NONE else STAYS_AWAY.y
