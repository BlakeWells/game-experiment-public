class_name Loose
extends Interactable
## A small thing on a table or a shelf that fits a pocket: it can be taken, and stood on any other table again.
## Lamps and vases are too big for that and are carried in both hands: see Hauling.

## What stands on each piece of furniture from the start, by its picture: what it is, where, and its own picture.
## "item:" is something for the pockets, everything else is in Hauling.CARRY. Made by loose.py, together with the pictures.
const ON := {
	"nightstand": [["lamp_night", 13, 0, "lamp_night"], ["item:mug", 36, 34, "loose/nightstand_2"]],
	"nightstand_lux": [["lamp_globe", 9, 2, "lamp_globe"]],
	"desk": [["item:book", 8, 26, "loose/desk_1"], ["item:mug", 98, 30, "loose/desk_2"]],
	"desk_lux": [["lamp_desk", 12, 8, "lamp_desk"], ["item:book", 108, 21, "loose/desk_lux_2"]],
	"desk_student": [["item:book", 15, 0, "loose/desk_student_1"], ["item:book", 35, 0, "loose/desk_student_2"], ["item:photo", 11, 27, "loose/desk_student_3"]],
	"coffee_table": [["item:mug", 42, 8, "loose/coffee_table_1"]],
	"dining": [["item:mug", 60, 16, "loose/dining_1"], ["item:bowl", 40, 20, "loose/dining_2"]],
	"table_lux": [["item:book", 15, 2, "loose/table_lux_1"], ["item:photo", 59, 3, "loose/table_lux_2"]],
	"console": [["vase", 8, 1, "vase"], ["item:book", 60, 50, "loose/console_2"]],
	"child_desk": [["lamp_child", 38, 6, "lamp_child"], ["item:photo", 4, 9, "loose/child_desk_2"]],
	"radio_desk": [["lamp_radio", 54, 3, "lamp_radio"]],
	"kitchen": [["item:bowl", 96, 97, "loose/kitchen_1"], ["item:jug", 113, 86, "loose/kitchen_2"]],
}
const TITLES := ["The Long Corridor", "Tides of Autumn", "A Field Guide to Moths", "Bread at Home", "The Last Tram", "Letters to a Stranger", "Knots and Ropes", "Winter Light", "The Quiet Floor", "Rivers of the North", "How Radios Work", "Small Gardens", "The Glass Orchard", "Songs for Two Voices",
	"Reading Tracks", "Light on Your Feet", "Balance in Ten Weeks", "Strong at Home", "The Carrier's Back", "Lifting Without Pain", "Locks and Latches", "The Patient Eye"]

var sprite: Sprite2D
var item: Item


## Always the same book in the same spot.
static func title_for(place: String, called: String) -> String:
	return TITLES[absi((place + called).hash()) % TITLES.size()]


func prompt() -> String:
	return "Take the " + item.called()


func seen_as() -> String:
	return item.title()


func use(game: Game) -> void:
	var one: Array[Item] = [item]
	if not game.inventory.take(one, 0):
		game.say("No room for it.")
		return
	game.sounds.play("soft", game, global_position.x, 0.25)
	game.hauling.lift(self)
