class_name Fallen
extends RefCounted
## What is left of one of the soldiers: a body like any other, which the thing can eat and carry off, with the gun and the
## gear that he had on him. Nobody takes his place.

const PICTURE := "res://art/dead_%s.png"
## The pilot has a pistol, the others an MP5 with what they did not shoot, and a pistol besides.
const SIDEARM := "p12"
const GUN := {"james": "mp5", "conner": "mp5"}
## With it this close, it was no bullet.
const CLAWED := 160.0
## What each of them wears, and how much of it is still good after bullets, and after claws.
const OUTFITS := {"james": "navy_olive", "conner": "navy_grey", "pilot": "navy_flight"}
const STRIPPED := "res://art/dead_%s_bare.png"
## What he has on below it.
const BARE := {top = "tee_white"}
const SHOT_LEAVES := Vector2(0.85, 0.95)
const CLAWS_LEAVE := Vector2(0.6, 0.75)
const ROUNDS := Vector2i(4, 9)


## Who one of them is for everything that is made of pieces, as in Folk.data.
static func about_of(look: String, is_bare := false) -> Dictionary:
	var wears := BARE if is_bare else {top = OUTFITS[Soldier.wears(look)]}
	return {career = "unemployed", woman = Soldier.wears(look) == "pilot", wears = wears, beard = 0, body = ""}


## `by` is who did it, if anybody. With `falls` somebody sees it, and he falls down from however he is right now.
static func leave(game: Game, man: Soldier, by: Object = null, falls := false) -> Corpse:
	var level := game.place_called(man.place)
	var x := clampf(man.x, level.walk_from + 40.0, level.walk_to - 40.0)
	var body := (_tumbles(game, man, by) if falls else game.carrion.leave(man.place, x, PICTURE % Soldier.wears(man.look), "fallen:" + man.look)).body
	body.set_meta("soldier", man.called)
	var mimic := game.mimic
	var torn := mimic.place == man.place and absf(mimic.x - man.x) < CLAWED
	game.bullets.scars.died(man.place, x, signf(x - mimic.x) if torn else -man.facing, torn, not falls)
	var has := []
	if game.squad.test_kit.died(man): # the only one they have
		has.append(TestKit.ITEM)
	if man == game.squad.pilot:
		has += game.squad.supplies.lose_cargo()
	var gun: String = GUN.get(Soldier.wears(man.look), "")
	if gun:
		has.append("%s:%d" % [gun, man.kit.get("rounds", 0)])
		if man.kit.get("magazines", 0) > 0: # the others are in bad shape
			has.append("%s:%d" % [Guns.ALL[gun].magazine, Guns.ALL[gun].holds])
	has.append(Handsets.ITEMS[Handsets.ARMY])
	has += [SIDEARM, "bandage" if man.look != "conner" else "book:Dust on the Pecos"]
	if man.kit.get("flashbangs", 0) > 0:
		has.append("flashbang")
	if man.kit.get("rations", 0) > 0:
		has.append("mre")
	if man.kit.get("spark_plugs", 0) > 0:
		has.append("spark_plug")
	if man.kit.get(WorkLights.THEIRS, 0.0) > 0.0:
		has.append("%s:%.2f" % [WorkLights.THEIRS, man.kit[WorkLights.THEIRS]])
	has += Toolbox.of_kit(man.kit)
	if man.look == "james": # he was the medic
		has.append("disinfectant")
	has.append("%s:%d" % [Guns.ALL[SIDEARM].magazine, randi_range(ROUNDS.x, ROUNDS.y)])
	has += man.things()
	body.carry(has)
	dress(body, man.look, torn)
	game.alife.teams.died(man, body)
	return body


static func _tumbles(game: Game, man: Soldier, by: Object) -> Carrion.Remains:
	var side := man.facing if man.facing else 1.0
	Blood.stain(man.stains, 2)
	Blood.splash(game, Vector2(man.x, game.survivor.ground() + Folk.FEET), -side, 2)
	var blows := man.blows.felt(game, side)
	if blows.is_empty() and by is Mimic:
		blows.append([signf(man.x - by.x) * side * Tumble.CLAWS.x, Tumble.CLAWS.y])
	var gun: String = GUN.get(Soldier.wears(man.look), "") if not man.did_just_now() in [Soldier.Does.DOWN, Soldier.Does.SLEEPS] else ""
	return Tumble.begin(game, man, {about = about_of(man.look), id = "fallen:" + man.look, blows = blows, blood = 3 + 3 * man.stains.size(), headless = game.parasites.is_crushing(man), gun = gun})


## The uniform on a body that was just left there.
static func dress(body: Corpse, look: String, torn: bool) -> void:
	var good := CLAWS_LEAVE if torn else SHOT_LEAVES
	body.who = look
	body.outfit = Item.new(OUTFITS[Soldier.wears(look)])
	body.outfit.whole = randf_range(good.x, good.y)
	body.outfit.charge = randf_range(0.5, 0.95)
	body.outfit.air = randf_range(0.6, 1.0)


## Which of them a body is, by its id in Carrion, or "".
static func look_of(id: String) -> String:
	var look := id.trim_prefix("fallen:")
	return look if id.begins_with("fallen:") and OUTFITS.has(Soldier.wears(look)) else ""


static func show_stripped(game: Game, body: Corpse) -> void:
	for one in game.carrion.all():
		if one.body == body and look_of(one.id):
			var fell := one.look.begins_with(Folk.LOOK)
			one.look = ShotLook.key_of(about_of(look_of(one.id), true), ShotLook.read(one.look).pose) if fell else STRIPPED % Soldier.wears(look_of(one.id))
			var picture := one.picture as Sprite2D
			if picture:
				picture.texture = Folk.lying(one.look) if fell else load(one.look)
				body.lie_down(picture)
