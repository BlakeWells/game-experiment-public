class_name Impacts
extends Node
## Bodies that are hit (`game.sounds.impacts`): bullets, blades, claws. They sound like the place they happen in, and the further
## away that is, the duller they get and the more of them is echo.
##
## Nobody plays anything here directly. `game.sounds.play_from` hands over whatever is in KINDS, after it has worked out how loud
## it still is and from which side it comes. For a bullet, `hits` says which of them it is.

const KINDS := ["flesh_hit", "flesh_breaks", "it_is_hit", "vest_hit", "blade_in"]
## Each sounds on a line of its own with its own echo, so that one on the left and one on the right do not pull each other over.
const LINES := 6
const LINE := "Impact %d"
## What a place does to it: `size` and `damp` of the echo, how much of it there is, and after how many milliseconds it comes back.
const ECHOES := {
	"hall": {size = 0.72, damp = 0.35, wet = 0.3, after = 28.0},
	"stairs": {size = 0.92, damp = 0.15, wet = 0.42, after = 40.0},
	"site": {size = 0.85, damp = 0.25, wet = 0.32, after = 45.0},
	"duct": {size = 0.45, damp = 0.05, wet = 0.5, after = 6.0},
	"room": {size = 0.32, damp = 0.7, wet = 0.16, after = 10.0},
	"open": {size = 0.1, damp = 0.9, wet = 0.04, after = 20.0},
}
## How much more of the echo there is at the far end of a place, and through a wall, and how much of the sound itself is left there.
const FAR_ECHO := 0.25
const WALL_ECHO := 0.15
const FAR_LEFT := 0.55
## The highest that gets through from right here and from far off in the same place.
const CLEAR := Vector2(20000.0, 1800.0)
const NO_BOOM := 0.12
## Higher and lower by chance, so that a burst is not the same thing over and over.
const PITCH := Vector2(0.9, 1.1)
## Pellets of one shot are one sound: seconds until the same is heard again from about the same spot.
const AGAIN := 0.06
const SAME_SPOT := 60.0

var _voices: Array[AudioStreamPlayer] = []
## How dull each line is without anything in the ears.
var _cuts: Array[float] = []
var _next := 0
var _now := 0.0
var _last := {}


func _ready() -> void:
	for i in LINES:
		var bus := AudioServer.get_bus_index(LINE % i)
		if bus < 0:
			bus = AudioServer.bus_count
			AudioServer.add_bus()
			AudioServer.set_bus_name(bus, LINE % i)
			var echo := AudioEffectReverb.new()
			echo.hipass = NO_BOOM
			AudioServer.add_bus_effect(bus, echo)
			AudioServer.add_bus_effect(bus, AudioEffectPanner.new())
			AudioServer.add_bus_effect(bus, AudioEffectLowPassFilter.new())
		var voice := AudioStreamPlayer.new()
		voice.bus = LINE % i
		add_child(voice)
		_voices.append(voice)
		_cuts.append(CLEAR.x)


func _process(delta: float) -> void:
	_now += delta


static func takes(what: String) -> bool:
	return what in KINDS


## What a bullet of that gun sounds like in `who`. Ask before it does anything to them.
static func hits(who: Object, gun: Dictionary) -> String:
	if who is Mimic:
		return "it_is_hit"
	if who is Convert:
		return "flesh_breaks" if gun.has("cone") or who.hits + who.worth_of(gun) >= who.bears() else "flesh_hit"
	if who is Folk:
		if who.data.vest:
			return "vest_hit"
		return "flesh_breaks" if gun.has("cone") or who.needs.levels.health - gun.hurts * Folk.BARE < Folk.FALLS_AT else "flesh_hit"
	return "vest_hit" if who is Soldier else ""


## `away`: pixels to the side it comes from. `through`: it comes from another place, `where`.
func play(what: String, stream: AudioStream, game: Game, where: String, away: float, volume: float, through: bool, hears_to: float) -> void:
	var spot := [what, where, roundi(away / SAME_SPOT)]
	if _now - _last.get(spot, -INF) < AGAIN:
		return
	_last[spot] = _now
	var i := _next
	_next = (_next + 1) % LINES
	var far := 1.0 if through else clampf(absf(away) / Sounds.FAR, 0.0, 1.0)
	var place: Dictionary = ECHOES[kind_of(where, game)]
	var bus := AudioServer.get_bus_index(LINE % i)
	var echo := AudioServer.get_bus_effect(bus, 0) as AudioEffectReverb
	echo.room_size = place.size
	echo.damping = place.damp
	echo.predelay_msec = place.after
	echo.wet = minf(1.0, place.wet + (WALL_ECHO if through else FAR_ECHO * far * place.wet / ECHOES.hall.wet))
	echo.dry = lerpf(1.0, FAR_LEFT, far)
	(AudioServer.get_bus_effect(bus, 1) as AudioEffectPanner).pan = clampf(away / Sounds.ASIDE, -0.75, 0.75)
	_cuts[i] = Sounds.DULL if through else CLEAR.x * pow(CLEAR.y / CLEAR.x, far)
	_dull(i, hears_to)
	var voice := _voices[i]
	voice.stream = stream
	voice.volume_linear = clampf(volume, 0.0, 1.0)
	voice.pitch_scale = randf_range(PITCH.x, PITCH.y)
	voice.play()


## Ears that ring hear less of it.
func mind_ears(hears_to: float) -> void:
	for i in LINES:
		_dull(i, hears_to)


func _dull(i: int, hears_to: float) -> void:
	(AudioServer.get_bus_effect(AudioServer.get_bus_index(LINE % i), 2) as AudioEffectLowPassFilter).cutoff_hz = minf(_cuts[i], hears_to)


## The line of ECHOES for a place.
static func kind_of(where: String, game: Game) -> String:
	var short := Building.short(where)
	if Building.is_duct(where):
		return "duct"
	if short == "roof" or short.begins_with("escape") or short.begins_with("balcony") or game.is_loaded(where) and game.place_called(where).outdoors:
		return "open"
	if short.begins_with("stairs") or short == "roof_access":
		return "stairs"
	if Building.is_site(short):
		return "site"
	return "hall" if game.building.is_hall(where) else "room"
