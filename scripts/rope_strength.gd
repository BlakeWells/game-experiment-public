class_name RopeStrength
## What every rope in the building asks of the survivor's arms, by the designer's numbers: strength 4 to get up, 3 to get down
## unhurt. With 2 the way down ends in an injury, with 1 there is no trying. A crowbar is no help here. It holds for the
## knotted sheets (Climb), the soldiers' ropes (ArmyRope, Lift), the hook (HighVent) and short ropes in the tin (Vent, Shaft,
## DuctRiser). Not for the steel ladder of the fire escape, and not for whoever is pulled up.
##
## Nobody may depend on a rope to get out of a place: `dev/rope_strength.tscn` looks for a way without one from every end.

const UP := 4
const DOWN := 3
const HURTS := 2


static func can(down: bool) -> bool:
	return Stats.mine("strength") >= (HURTS if down else UP)


static func is_hurt(down: bool) -> bool:
	return down and Stats.mine("strength") == HURTS


## Behind the words of a prompt: what is missing, or what it will cost.
static func note(down: bool) -> String:
	if not can(down):
		return " (needs strength %d)" % (DOWN if down else UP)
	return " (I'll get hurt)" if is_hurt(down) else ""


## False when it is refused, and then it is said why.
static func tries(game: Game, down: bool) -> bool:
	if can(down):
		return true
	if down:
		game.say("I couldn't even hold on. Going down a rope takes strength %d." % DOWN)
	else:
		game.say("My arms won't pull me up there. Going up a rope takes strength %d." % UP)
	return false


## At the lower end, after the way down.
static func land(game: Game) -> void:
	if not is_hurt(true):
		return
	if randf() < 0.5:
		game.body.hurt("left_arm" if randf() < 0.5 else "right_arm", "burn")
		game.say("I couldn't hold it. The rope burned my hand.")
	else:
		game.body.hurt("left_leg" if randf() < 0.5 else "right_leg", "sprain")
		game.say("I let go too soon. My ankle.")
