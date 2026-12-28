class_name Guns
extends RefCounted
## The guns that the survivor can carry: what fits into them, how they shoot and are loaded, and how they are held. Pistol
## does the shooting and GunHands the holding, for each of them the same way.
##
## A new one needs a line in ALL, its picture (see `picture`), and in Item.ALL itself, its magazine and its rounds.

enum Job {HOLDS, SWAPS, FILLS}

const SILENCER := "silencer"
const SILENCER_PICTURE := preload("res://art/silencer.png")
## How far it reaches beyond the barrel, and where its picture begins there.
const SILENCER_LONG := 12.0
const SILENCER_FROM := Vector2(-1, -2)
## A silenced shot is heard in the same place and in the next, like a thing that falls, and nobody takes it for a gun.
const SILENCED_LOUD := 0.6
## How loud its sound is played.
const SILENCED_SOUNDS := 0.6
## A silencer keeps nearly all of the fire inside.
const SILENCED_GLOWS := 0.12

## Where the magazines are kept.
const POCKET := Vector2(-3, 30)

## again: seconds between two shots. keeps_on: it goes on as long as the button is down.
## spread: how far off the first shot can be and a steady one, in radians. unsteadies: seconds of a steady hand that one
## shot takes, or -1 for all of it. climbs: how much every shot in a row lifts the barrel, in radians, and at most.
## swap: seconds from the beginning until the magazine is out, the hand at the pocket, the other one in, the slide or bolt
## pulled (only when the gun was empty), and the end with and without that.
## cycle: a gun that has to be pumped after each shot, `after` seconds later. In seconds from the beginning of that, the pump
## is back, stays there, and is in front again. `pulled` is how far. Such a gun has no magazine, and shells go in one by one.
## silenced: a gun that takes a silencer, and its sound with one on, see `silence`.
## pellets: how many leave with one shot, see `cone` in Bullets.GUNS.
## Spots on the gun are counted from the grip along the barrel, all others from the near shoulder. While aiming, the grip is
## `reaches` ahead of a spot `raised` below the shoulder, which goes by `clears` out of the face for each radian upward.
const ALL := {
	"p12": {
		help = "Pistol", magazine = "p12_magazine", bullets = "bullets_45", bullet = "p12", holds = 12,
		again = 0.5, keeps_on = false, spread = Vector2(0.07, 0.012), unsteadies = -1.0, climbs = Vector2.ZERO,
		swap = {out = 0.26, pocket = 0.62, goes_in = 1.1, slides = 1.5, done = 1.8, done_early = 1.32},
		shot = "p12_shot", silenced = "p12_silenced", out = "p12_out", goes_in = "p12_in", slides = "p12_slide",
		picture = preload("res://art/p12.png"), pictures = 4, grip = Pistol.GRIP, muzzle = Pistol.MUZZLE, lamp = Vector2(20, 9),
		shut = 0, halfway = 1, back = 2, bare = 0, alone = 3, joint = Vector2(2, 9), case_from = Vector2(14.0, 2.0),
		reaches = 35.5, raised = -5.0, clears = Vector2.ZERO,
		ready = [Vector2(19, 21), 0.62], running = [Vector2(16, 13), -0.55], low = [Vector2(24, 13), 0.12], turns = [Vector2(10, 14), 0.7],
		works = [Vector2(19, 10), -0.42], fills = [Vector2(17, 16), 0.3], kept = [Vector2(2, 30), 1.4],
		supports = Vector2(4, 2), well = Vector2(-1, 9), comes_out = Vector2(0, 7), slide = Vector2(-3, -6), pulled = 5.0,
		kick = Vector2(-155.0, -45.0), kicks_turn = -11.5, settles = 14.5, kicks_body = 0.02,
	},
	"mp5": {
		help = "MP5", magazine = "mp5_magazine", bullets = "bullets_9mm", bullet = "mp5", holds = 30,
		again = 0.08, keeps_on = true, spread = Vector2(0.085, 0.014), unsteadies = 0.15, climbs = Vector2(0.018, 0.2),
		swap = {out = 0.3, pocket = 0.75, goes_in = 1.3, slides = 1.86, done = 2.2, done_early = 1.6},
		shot = "mp5_shot", out = "mp5_out", goes_in = "mp5_in", slides = "mp5_bolt",
		picture = preload("res://art/mp5.png"), pictures = 3, grip = Vector2(19, 17), muzzle = Vector2(60, 7),
		shut = 0, halfway = 0, back = 0, bare = 1, alone = 2, joint = Vector2(5, 9), case_from = Vector2(28.0, 0.0),
		reaches = 16.0, raised = 5.0, clears = Vector2(12, 8),
		ready = [Vector2(11, 15), 0.6], running = [Vector2(8, 22), -0.75], low = [Vector2(13, 10), 0.2], turns = [Vector2(6, 16), 0.9],
		works = [Vector2(13, 11), -0.3], fills = [Vector2(12, 13), 0.1], kept = [Vector2(0, 24), 1.3],
		supports = Vector2(21, -2), well = Vector2(14, 6), comes_out = Vector2(3, 10), slide = Vector2(22, -10), pulled = 7.0,
		kick = Vector2(-80.0, -5.0), kicks_turn = -1.6,
	},
	"shotgun": {
		help = "Shotgun", magazine = "", bullets = "shells_12", bullet = "shotgun", holds = 8, pellets = 8,
		again = 0.8, keeps_on = false, spread = Vector2(0.06, 0.012), unsteadies = -1.0, climbs = Vector2.ZERO,
		cycle = {after = 0.3, back = 0.12, stays = 0.3, done = 0.44},
		shot = "shotgun_shot", out = "", goes_in = "", slides = "shotgun_pump", cocks = "shotgun_cock", loads = "shotgun_shell",
		picture = preload("res://art/shotgun.png"), pictures = 4, grip = Vector2(6, 15), muzzle = Vector2(66, 5), lamp = Vector2(54, 8),
		shut = 0, halfway = 1, back = 2, bare = 0, alone = 3, joint = Vector2(3, 1), case_from = Vector2(44.0, 1.0), case_ink = Color("a83c33"),
		reaches = 12.0, raised = 8.0, clears = Vector2(12, 8),
		ready = [Vector2(9, 16), 0.55], running = [Vector2(6, 24), -0.7], low = [Vector2(10, 13), 0.15], turns = [Vector2(5, 18), 0.9],
		works = [Vector2(12, 13), -0.2], fills = [Vector2(11, 12), -0.2], kept = [Vector2(0, 24), 1.3],
		supports = Vector2(29, -5), well = Vector2(15, -2), comes_out = Vector2(0, 7), slide = Vector2(29, -5), pulled = 9.0,
		kick = Vector2(-190.0, -30.0), kicks_turn = -9.0,
	},
}


## What the gun turns around while it is aimed, from the shoulder.
static func turns_around(kind: Dictionary, angle: float) -> Vector2:
	return Vector2(0, kind.raised) + kind.clears * maxf(0.0, -angle)


## Where the hand that is not at the grip should be, how fast it goes there, and whether it carries a magazine or a shell.
## `at` and `turn` are those of the gun, `time` is how long that job takes already, `cycle` that of the pump. With `racks` the
## slide has to be pulled at the end.
static func other_hand(kind: Dictionary, job: Job, time: float, racks: bool, cycle: float, at: Vector2, turn: float) -> Array:
	var on := func(spot: Vector2) -> Vector2: return at + spot.rotated(turn)
	if job == Job.SWAPS:
		var t: Dictionary = kind.swap
		if time < t.out:
			return [on.call(kind.well), 24.0, false]
		if time < t.pocket:
			return [on.call(kind.well + kind.comes_out).lerp(POCKET, smoothstep(t.out + 0.08, t.pocket - 0.06, time)), 24.0, true]
		if time < t.goes_in:
			return [on.call(kind.well + Vector2(0, 1)) if time > t.goes_in - 0.12 else
				POCKET.lerp(on.call(kind.well + kind.comes_out - Vector2.ONE), smoothstep(t.pocket + 0.05, t.goes_in - 0.12, time)), 24.0, true]
		if racks and time > t.goes_in + 0.1 and time < t.slides + 0.16:
			var pulls: float = smoothstep(t.slides - 0.1, t.slides, time) * kind.pulled * float(time < t.slides + 0.09)
			return [on.call(kind.slide - Vector2(pulls, 0)), 34.0, false]
	elif job == Job.FILLS and time > Pistol.FILL.out:
		var part := fposmod(time - Pistol.FILL.out, Pistol.FILL.each) / Pistol.FILL.each
		return [POCKET.lerp(on.call(kind.well), smoothstep(0.35, 0.85, part) if part < 0.93 else 1.0), 24.0, kind.has("cycle") and part > 0.3 and part < 0.92]
	if kind.has("cycle"):
		return [on.call(kind.supports - Vector2(pumped(kind, cycle) * kind.pulled, 0)), 45.0, false]
	return [on.call(kind.supports), 24.0, false]


static func is_gun(item: Item) -> bool:
	return item != null and ALL.has(item.id)


## How far the pump is pulled back so many seconds after that began, from 0 to 1.
static func pumped(kind: Dictionary, time: float) -> float:
	if not kind.has("cycle") or time < 0.0 or time > kind.cycle.done:
		return 0.0
	return smoothstep(0.0, kind.cycle.back, time) * (1.0 - smoothstep(kind.cycle.stays, kind.cycle.done, time))


## The picture with the pump there.
static func pump_picture(kind: Dictionary, time: float) -> int:
	var far := pumped(kind, time)
	return kind.back if far > 0.75 else kind.halfway if far > 0.25 else kind.shut


## How many rounds go into this gun or magazine, 0 for everything else.
static func holds(id: String) -> int:
	for gun: String in ALL:
		if id in [gun, ALL[gun].magazine]:
			return ALL[gun].holds
	return 0


## The most that can be in it: with a full magazine and one in the barrel already it is one more.
static func most(id: String) -> int:
	return holds(id) + int(ALL.has(id) and ALL[id].magazine != "")


## Of what is in a gun, one round is in the barrel and stays there when the magazine comes out. For a magazine everything is.
static func in_magazine(item: Item) -> int:
	return maxi(0, item.rounds - 1) if ALL.has(item.id) and ALL[item.id].magazine else item.rounds


static func takes_silencer(item: Item) -> bool:
	return is_gun(item) and ALL[item.id].has("silenced")


## Where the barrel ends on its picture.
static func muzzle(kind: Dictionary, silenced: bool) -> Vector2:
	return kind.muzzle + Vector2(SILENCER_LONG if silenced else 0.0, 0.0)


## The silencer as it sits on the barrel, turned around the grip like the gun.
static func silencer_on(kind: Dictionary, material: Material) -> Sprite2D:
	var tube := Sprite2D.new()
	tube.texture = SILENCER_PICTURE
	tube.centered = false
	tube.material = material
	tube.offset = kind.muzzle + SILENCER_FROM - kind.grip
	tube.visible = false
	return tube


## Puts this magazine into the gun, and gives back the one that was in there, or null.
static func change(gun: Item, magazine: Item) -> Item:
	var old := take_out(gun)
	gun.rounds += magazine.rounds
	gun.bare = false
	return old


## The magazine of the gun, with what is in it. Null when there is none.
static func take_out(gun: Item) -> Item:
	if gun.bare or ALL[gun.id].magazine == "":
		return null
	var old := Item.new("%s:%d" % [ALL[gun.id].magazine, in_magazine(gun)])
	gun.rounds -= old.rounds
	gun.bare = true
	return old
