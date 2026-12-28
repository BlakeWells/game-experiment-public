class_name CheckTable
extends Interactable
## The soldiers' table with the medical case. When the box that looks at blood stands on it one can look, and see what one
## likes to see. With none of them left somebody can take that box along.

var is_there := false
var number := 25


func _init() -> void:
	reach = 34.0
	grab = Vector2(44, 30)
	label_at = Vector2(0, -40)


func is_known() -> bool:
	return is_there


func _kit() -> TestKit:
	var game := get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null
	return game.squad.test_kit if game else null


func prompt() -> String:
	var kit := _kit()
	if kit and kit.can_be_taken(number):
		return "Take the blood test kit"
	return "Look at the box" if kit and kit.is_on_table(number) else "Look at the table"


func seen_as() -> String:
	var kit := _kit()
	return "A box that looks at blood" if kit and kit.is_on_table(number) else "The medic's table"


func use(game: Game) -> void:
	var kit := game.squad.test_kit
	if kit.can_be_taken(number):
		kit.take_from_table()
		game.say("The last kit they had. Somebody has to know how to use it.")
		return
	if not kit.is_on_table(number):
		game.say("Needles, tubes, tape. The box that looks at blood is not here.")
		return
	var test := game.squad.screening
	match test.stage:
		Screening.Stage.WAITS when test.is_ready() and not kit.is_running(): game.say("The light went red. That can mean anything." if test._is_positive() else "The light is green. That has to be good.")
		Screening.Stage.WAITS when test.left() > 0.0:
			if test.infected and test.left() < Screening.TAKES / 2.0:
				game.say("My name on a strip of tape. The blood under it looks darker than it should.")
			else:
				game.say("My name on a strip of tape, and a light that crawls. %d hours or so." % maxi(1, ceili(test.left())))
		_ when kit.is_busy(): game.say("Somebody else's name on a strip of tape, and a light that crawls.")
		Screening.Stage.CLEAN: game.say("Green. I am still a person. It says so here.")
		_: game.say("Needles, tubes, tape. And a box with a dark window.")
