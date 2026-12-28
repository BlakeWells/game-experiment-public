class_name Stash
extends Interactable
## A place that holds things: a drawer, a box, or a heap on the floor.
## Give another interactable its `stash` to let R search it, or place this by itself for E.

const SPOTS := 8
## Heaps with no more than this are picked up at once.
const FEW := 2
## How high in the picture things lie on the floor.
const FLOOR := 322.0
## How far left of its middle the first thing in a heap begins.
const FIRST := 12.0

## Rows of cells by words in the name of a thing, the first that is found counts. Everything else has four.
const ROWS := {"medicine": 2, "key cabinet": 2, "safe": 3, "nightstand": 3, "drawer": 3, "pocket": 3, "parcel": 3, "basket": 3, "mattress": 3, "cushion": 3,
	"suitcase": 3, "wardrobe": 6, "clothes": 6, "locker": 6, "rack": 6, "cabinet": 6, "cupboard": 6, "shel": 6, "bookcase": 6, "fridge": 5, "crate": 5, "dresser": 5, "cooler": 5}

@export var what := "box"
## Item ids from item.gd.
@export var holds: PackedStringArray = []
## Heaps on the floor show what is in them, and disappear when empty.
@export var on_floor := false

var items: Array = []
var _filled := false


## The heap closest to `x`, or a new empty one there.
static func heap_at(level: Level, x: float, within := 40.0) -> Stash:
	var best: Stash = null
	for node in level.get_children(): # the place may not be on screen
		var heap := node as Stash
		if heap == null or not heap.is_in_group("heaps"):
			continue
		var off := absf(heap.position.x - x)
		if off < within and not heap.is_queued_for_deletion() and (best == null or off < absf(best.position.x - x)):
			best = heap
	if best:
		return best
	var heap := Stash.new()
	heap.on_floor = true
	heap.what = "floor"
	heap.reach = 26.0
	heap.position = Vector2(x, FLOOR - level.height_at(x))
	heap.visibility_layer = PixelRenderer.ART
	heap.add_to_group("heaps")
	level.add_child(heap)
	return heap


## Whether something lies on the floor there, where heap_at would find it.
static func is_near(level: Level, x: float, within := 40.0) -> bool:
	return level.get_children().any(func(node: Node) -> bool: return node is Stash and node.is_in_group("heaps") and not node.is_queued_for_deletion() and absf(node.position.x - x) < within and not node.is_bare())


## Something that came down at `x`. It joins what lies there already, `within` so much.
static func drop(level: Level, item: Item, x: float, within := 18.0) -> void:
	var heap := heap_at(level, x, within)
	if not heap.add(item):
		heap = heap_at(level, x + 20.0, 1.0)
		heap.add(item, true)
	heap.redraw()


func _init() -> void:
	items.resize(SPOTS)


func _ready() -> void:
	_fill()
	redraw()


## Its first contents come in when the place is entered for the first time.
func _fill() -> void:
	if _filled:
		return
	_filled = true
	for id in holds:
		add(Item.new(id), true) # something may have been dropped here already


func to_save() -> Dictionary:
	_fill()
	return {items = SaveGame.items_of(items), seen = has_meta("seen")}


func from_save(kept: Dictionary) -> void:
	_filled = true
	items = SaveGame.items_from(kept.items, maxi(SPOTS, kept.items.size()))
	if kept.get("seen", false):
		set_meta("seen", true)


func is_bare() -> bool:
	return items.count(null) == items.size()


## Looked through to the end, with nothing left in it.
func is_emptied() -> bool:
	return not on_floor and has_meta("seen") and items.count(null) == items.size()


func is_done() -> bool:
	return is_emptied()


func prompt() -> String:
	if on_floor:
		var things := items.filter(func(item: Item) -> bool: return item != null)
		var names := things.map(func(item: Item) -> String: return item.title().to_lower())
		return "Take %s" % " and ".join(names) if things.size() <= FEW else "Look through the heap"
	return "Search"


## Its name, because "Search" says little from afar.
func seen_as() -> String:
	return "Things on the floor" if on_floor else what.left(1).to_upper() + what.substr(1)


func use(game: Game) -> void:
	if on_floor and items.size() - items.count(null) <= FEW:
		var fitted := true
		for i in items.size():
			fitted = fitted and (items[i] == null or game.inventory.take(items, i))
		changed()
		if fitted:
			return
	BagScreen.search(game, self)


func has_one(id: String) -> bool:
	_fill()
	return items.any(func(item: Item) -> bool: return item != null and item.id == id)


## Somebody takes one of these out. False when there is none.
func takes(id: String) -> bool:
	_fill()
	var at := items.find_custom(func(item: Item) -> bool: return item != null and item.id == id)
	if at < 0:
		return false
	items[at] = null
	changed()
	return true


## Somebody puts one in. False when there is no room.
func puts(id: String) -> bool:
	_fill()
	if not add(Item.new(id)):
		return false
	changed()
	return true


## How many rows of cells it has once somebody looks into it, see Packing.
func rows() -> int:
	if on_floor:
		return 4
	var called := what.to_lower()
	for words: String in ROWS:
		if words in called:
			return ROWS[words]
	return 4


## Nobody cares how things lie until somebody looks. From then on they keep their places.
func lay_out() -> void:
	_fill()
	Packing.lay_out(items, rows())


## Lays something in, wherever there is room. False when there is none. With `always` there is, on top of the rest.
func add(item: Item, always := false) -> bool:
	if not Packing.is_grid(items):
		var free := items.find(null)
		if free >= 0:
			items[free] = item
			return true
		if not always:
			return false
	elif always or items.size() - items.count(null) < SPOTS:
		var where := Packing.find_room(item, items, Packing.box(items.size() / Packing.WIDE))
		if where:
			Packing.put(item, items, where)
			return true
	if always:
		var last := items.size()
		items.resize(maxi(last + Packing.WIDE, Packing.WIDE * 2))
		items[last] = item
		Packing.lay_out(items, rows())
	return always


## Call when the player is done moving things: an empty heap disappears.
func changed() -> void:
	redraw()
	if on_floor and items.count(null) == items.size():
		remove_from_group("heaps")
		queue_free()


## Shows the things in a heap as they lie there.
func redraw() -> void:
	Glowsticks.burn_down(items)
	if not on_floor:
		return
	Brightness.stir(true)
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var x := -FIRST
	var many := 0
	for item: Item in items:
		if item == null:
			continue
		if many > 0 and many % SPOTS == 0: # the next ones on top of these
			x = -FIRST + 5.0
		many += 1
		if item.glows_until >= 0.0:
			var glow: PixelLight = Candle.new(item.glows_until) if item.id == Candle.ID else Glowstick.new(item.id, item.glows_until)
			glow.position = Vector2(x + 6.0, -4.0) if glow is Glowstick else Vector2(x + 4.0, -15.0)
			glow.went_dark.connect(redraw, CONNECT_DEFERRED)
			add_child(glow)
		var picture := Sprite2D.new()
		picture.texture = item.floor_picture()
		picture.centered = false
		picture.position = Vector2(x, -picture.texture.get_height() - (many - 1) / SPOTS * 4)
		picture.visibility_layer = PixelRenderer.ART | (PixelRenderer.SCREEN if item.glows_until >= 0.0 else 0)
		add_child(picture)
		x += picture.texture.get_width() + 3.0
