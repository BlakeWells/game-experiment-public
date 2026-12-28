class_name Candle
extends PixelLight
## The light of a burning candle. It stands on the floor as a thing like any other (`Item` "candle" with `glows_until`), burns
## for LASTS hours in all, and can be blown out and lit again. The Mimic takes no notice of it: Brightness leaves candles out
## when it asks, and nothing of it is a light that hurts it.

signal went_dark

const LASTS := 24.0
const ID := "candle"
const STUB := "candle_stub"
## How bright it is beside it, and how far that goes. At REACHES / 1.45 to each side it is dark again, see Brightness.DIM.
const SHINES := 0.5
const REACHES := 280.0
const READS_TO := 90.0

var until := INF
var _waver := 0.0


func _init(burns_until := INF) -> void:
	kind = Kind.GLOW
	color = Color(1.0, 0.68, 0.32)
	reach = 80.0
	energy = 0.95
	halo = 1.0
	needs_power = false
	can_falter = false
	until = burns_until


func _process(delta: float) -> void:
	super(delta)
	_waver += delta
	if until <= Glowstick.now:
		until = INF # says so once
		energy = 0.001
		went_dark.emit()


## It breathes a little, slowly and never by much: flashing can cause seizures.
func _steady_energy() -> float:
	if until <= Glowstick.now:
		return 0.0
	return energy * (1.0 - 0.07 * restless * (0.5 + 0.5 * sin(_waver * 1.7 + _seed)))


func lights_up() -> Vector2:
	return Vector2(REACHES, SHINES / energy)


func reads_to() -> float:
	return READS_TO


# --- the thing itself ----------------------------------------------------------------------------------------------------

static func burns(item: Item) -> bool:
	return item != null and item.id == ID and item.glows_until > Glowstick.now


static func light(item: Item) -> void:
	item.glows_until = Glowstick.now + item.lasts
	Brightness.stir(true)


static func put_out(item: Item) -> void:
	item.lasts = clampf(item.glows_until - Glowstick.now, 0.1, LASTS)
	item.glows_until = -1.0
	Brightness.stir(true)


## All that stand in a place, each as [heap, which of its things]. `burning`: only those that burn, or only those that don't.
static func all_in(level: Level, burning: bool) -> Array:
	var found := []
	for node in level.get_children():
		var heap := node as Stash
		if heap == null or not heap.on_floor or heap.is_queued_for_deletion():
			continue
		for i in heap.items.size():
			var item: Item = heap.items[i]
			if item and item.id == ID and burns(item) == burning:
				found.append([heap, i])
	return found


static func time_words(item: Item) -> String:
	var left := item.glows_until - Glowstick.now if item.glows_until >= 0.0 else item.lasts
	return "It burns for about %d more hours." % roundi(left) if left >= 1.5 else "It is almost burnt down."
