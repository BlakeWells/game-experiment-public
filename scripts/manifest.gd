class_name Manifest
extends RefCounted
## The building's list of residents, as the army has it on a tablet. Whoever names a room and a name that belong together
## is believed, true or not. The names stand on mail, laptops and notes in the apartments. Everybody is in Residents.

## The survivor's own door, whoever they are.
static var HOME: String:
	get: return Building.ROOMS.get("office_apartment", ["2503"])[0]
## What the survivor goes by on it.
static var ME: String:
	get: return Careers.surname()
## Room: names that count for it. The first one is on the list. An empty one stands empty.
static var RESIDENTS: Dictionary:
	get: return Residents.names()
## How somebody says it. Those with a career say their initial as well.
const SAYS := {"Manager": "I am the manager.", "Lindqvist": "Vera Lindqvist."}


static func rooms() -> Array:
	return RESIDENTS.keys()


static func line_of(room: String) -> int:
	return maxi(0, RESIDENTS.keys().find(room))


static func on_list(room: String) -> String:
	var names: Array = RESIDENTS.get(room, [])
	return names[0] if names else "-"


static func fits(room: String, called: String) -> bool:
	return called in RESIDENTS.get(room, [])


static func spoken(called: String) -> String:
	for career: String in Careers.ALL:
		if Careers.surname(career) == called:
			return Careers.short_name(career, Residents.is_woman(career)) + "."
	return SAYS.get(called, called + ".")
