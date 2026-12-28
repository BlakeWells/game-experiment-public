class_name Evacuation
## When helicopters fly over the city, and what the voice on radios and intercoms says about it. The military pulls back: no team
## lands here by itself. One comes for a signal flare on the roof, or once the police reach the ship by radio, see Flight.
## On days without flights it takes longer. A game is balanced for LAST_DAY days.

## Every seventh day they look for people. On the first two days they still fly, but they are full.
const DAYS := [7, 14, 21, 28]
const FULL := [1, 2]
const EVERY := 7
const LAST_DAY := 28
## They fly by daylight.
const HOURS := Vector2(6.0, 20.0)
## A helicopter that lands on a roof across the city, for a whole day: from day and hour to day and hour. See CityStory.
const ELSEWHERE := [9, 10.0, 10, 11.0]


## They are up there and look for people.
static func is_on(day: int, hour: float) -> bool:
	return day in DAYS and hour >= HOURS.x and hour < HOURS.y


## The next day with flights, today included, or 0.
static func next_day(day: int, hour: float) -> int:
	for one: int in DAYS:
		if one > day or one == day and hour < HOURS.y:
			return one
	return 0


## Whether light from there gets out of the building: outside, behind the windows of a flat, and at the one of floor 26.
static func can_be_seen(place: String) -> bool:
	var short := Building.short(place)
	return short == "roof" or short == "balcony" or short.begins_with("escape") or short == Squad.WINDOW[0] or Building.is_apartment(short)


## The message is a recording. Which of these comes next goes by `which`, so whoever listens for a while hears all of it.
const RECORDED := [
	"This is a recorded message from the United States Navy. All units are pulling back to the harbor. No rescue teams are being sent into buildings.",
	"If you can reach your roof, light a signal flare there. A team lands one day later. Do not wait up there. Go back inside until you hear the helicopter.",
	"If you cannot reach your roof, stay inside. Lock your door. Keep quiet. Do not open to a voice.",
]


## The same in short, out of the intercoms, see RecordingEvent.
const INTERCOM := "This is a recorded message from the United States Navy. All units are pulling back. If you can reach your roof, light a signal flare there. A team lands one day later. Until then, stay inside."


## What the voice on the radio repeats, or "" when nobody sends any more.
static func says(day: int, hour: float, which := 0) -> String:
	if day > LAST_DAY:
		return ""
	if is_on(day, hour) and which % 2 == 1:
		return "This is USS Bataan. Search flights are over the city until 2000. If you have a signal flare, light it on your roof. We respond to every one we see."
	return RECORDED[which % RECORDED.size()]
