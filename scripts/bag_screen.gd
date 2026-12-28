class_name BagScreen
extends Control
## What the survivor wears, carries and needs, in small panels that hang beside the body and walk along.
## The game goes on: nothing is paused or covered up.
## Drag things with the mouse, double-click to send them where they belong, or right-click for more choices.
## Every thing takes its own amount of room, see Packing. R or the right button turns what is being dragged.
## A drawer, a wardrobe or a pocket that is searched hangs among them, above the floor. Then one click sends a thing across.

const VIEW := Vector2(640, 360)
## Hooks for one thing each: what is worn, the hands, the sling and the loops of a belt.
const CELL := 40.0
const GAP := 2.0
## A cell of pockets, bags, drawers and the floor.
const STEP := 20.0
const INK := Color("d8d4c8")
const DIM := Color("8b8d92")
const LINE := Color("4e555f")
const FILL := Color(0.055, 0.06, 0.075, 0.72)
## Free space around the survivor, and how wide the panels on either side of it are.
const BODY := 44.0
const SMALL := 4 * CELL + 3 * GAP
## The card for a closer look.
const CLOSER := Vector2(LARGE + 8.0, 150)
const LARGE := 228.0
const WORDS := SMALL
## How wide the carried things are, and a drawer or the floor beside them.
const CARRIED := 168.0
const BOX := Packing.WIDE * STEP
const APART := 14.0
## Between two rows of panels, with room for a title.
const LOWER := 16.0
## What is worn hangs in columns of so many.
const WORN_ROWS := 3
## From the first row to the end of the panel with the needs.
const HEIGHT := 3 * (CELL + GAP) + 6.0 + 6 * 13.0 + 6.0 + 13.0
## Seconds that things done by hand take on a clear mind.
## How often work with the hands is heard while it lasts.
const WORKS_EVERY := 1.5
const SECONDS := {"Eat": 1.4, "Drink": 1.0, "Take a sip": 1.2, "Take one": 1.2, "Use": 2.0, "Light it": 1.0, "Tear up": 2.0, "Make": 3.0}
## Out of a can, with a spoon.
const EATS_CAN := 3.6
## Seconds to get into a whole uniform, and how loud its buckles are.
const PUTS_ON := 9.0
## Another magazine into a gun that is not in the hands.
const CHANGES := 1.0
const PUTS_ON_LOUD := 0.3
## Seconds that the first look into anything that was shut takes. Longer with a troubled mind.
const SEARCH := 1.3
## Walking further than this from a drawer or a heap leaves it behind.
const ARM := 46.0
const GOOD := Color("7fa88a")
## Behind the panels. Darker than elsewhere, because small things have to be told apart on it.
const BACK := Color(0.045, 0.05, 0.065, 0.88)
## Behind a thing in a grid.
const PLATE := Color("2a303a")
const TITLES := {"jacket": "JACKET", "trousers": "LEGS", "top": "TOP"}
## No picture is drawn larger than this.
const LARGER := 1.3
const LEATHER := Color("6e4a33")
## Of the pockets in the wallet. A card sticks out of them.
const CARD := Vector2(CELL, 22)
const HERE := "here"
## The floor, while something else is searched.
const GROUND := "ground"
## The highest that the first row hangs, below the watch.
const HIGHEST := 56.0
## Where there is room, so much lower: then the lines about the place stay free, too.
const CLEAR := 10.0
const FONT := preload("res://art/pixel_font.fnt")

var inventory: Inventory
var survivor: Survivor
## How high each need is in the list of them.
const NEED := 13.0

var needs: Needs
## Development scenes set this to point without a mouse.
var pointer := Vector2(-1, -1)
var _here: Stash
var _ground: Stash
var _held_from: Array
var _held := -1
## It was turned since it was picked up.
var _turns := false
## The first row that is shown of a drawer and of the floor.
var _rows_from := {HERE: 0, GROUND: 0}
## The picture was moved to make room beside the body.
var _leans := false
## Where the button went down. Letting go close by is a click, also when the panels glide along meanwhile.
var _pressed_at := Vector2.ZERO
var wheel: ItemWheel
## Looked at up close.
var _inspected: Item
## Waiting for a second item to combine this one with.
var _joining: Item
## The wallet, while it is open. It hangs where the needs are otherwise.
var _wallet: Item
var _message := ""
## The phone, the watch or what can be made, open where the carried things are. Null when neither is.
var page: RefCounted
## Nothing can be put down, because there is nowhere to pick it up again.
var _only_carried := false
## The carried things hang on this side of the survivor: 1 is right.
var _side := 1.0
var _large_x := 0.0
var _small_x := 0.0
var _box_x := 0.0
var _opened_at := 0.0
## The place that the survivor was in then.
var _where: Level
var _scale := 1.0
## Of every picture so far, the part that is not empty.
static var _edges := {}
var _origin := Vector2.ZERO
## This screen in its own pixels, and where the first row starts.
var _size := VIEW
var _top := 62.0
## Something that is being done: what for, how long it takes and how long it has been going on.
var _doing := Callable()
var _loud := 0.0
var _clinks := ""
var _to_noise := 0.0
var _takes := 0.0
var _done := 0.0
var _searched := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Without a stash, things go to and from the floor.
func open(stash: Stash = null, only_carried := false) -> void:
	if visible:
		close()
	_only_carried = only_carried
	_here = Stash.new() if only_carried else (stash if stash else _floor())
	_ground = _floor() if stash and not stash.on_floor else null
	_here.lay_out()
	_rows_from = {HERE: 0, GROUND: 0}
	_forget()
	_opened_at = survivor.world_x
	_where = (get_parent() as Game).level
	visible = true
	_tidy()
	_side = 1.0 if _body(Vector2.ZERO).x <= _size.x / 2.0 + 1.0 else -1.0
	_hang(1.0)


func close() -> void:
	visible = false
	_forget()
	if _only_carried and is_instance_valid(_here):
		_here.free()
	else:
		for heap: Stash in [_here, _ground]:
			if is_instance_valid(heap) and not heap.is_queued_for_deletion():
				heap.changed() # an empty heap tidies itself away
	_here = null
	_ground = null
	_trading().finish()
	(get_parent() as Game).frisk.finish()


## Everything that is searched goes through here.
static func search(game: Game, what: Stash) -> void:
	var bag := game.bag_screen
	if what == null or bag.visible or not CloseUp.can_open(game):
		return
	bag.open(what)
	if bag._still_searching():
		game.sounds.play("soft", game, what.global_position.x, 0.3)
		game.be_heard(game.survivor.position, 0.1)


## What is being searched, or null.
func searched() -> Stash:
	return _here if visible and _ground else null


func _trading() -> Trading:
	return (get_parent() as Game).trading


## What lies there belongs to somebody who watches.
func _is_trade() -> bool:
	return _here != null and _trading().with != null and _here == _trading().wares


## In a trade somebody has a say in what goes from one side to the other.
func _may_move(from: Array, i: int, to: Array) -> bool:
	if not _is_trade() or is_same(from, _here.items) == is_same(to, _here.items) or from[i] == null:
		return true
	var why := _trading().refuses(from[i])
	if why:
		_message = why
	return why == ""


## Whether the first look into it is over.
func is_known() -> bool:
	return not _still_searching()


func _forget() -> void:
	_held = -1
	wheel = null
	page = null
	_inspected = null
	_joining = null
	_wallet = null
	_message = ""
	_doing = Callable()
	survivor.stop_eating()
	_searched = 0.0


## Does something after the time it takes. Closing the bag stops it.
## `loud` is heard at once and again every WORKS_EVERY seconds.
func _start(seconds: float, what: Callable, loud := 0.0, sound := "pin_sets") -> void:
	_takes = seconds * needs.slowness()
	_done = 0.0
	_doing = what
	_loud = loud
	_clinks = sound
	_to_noise = 0.0


func _begin_to_use(spot: Array) -> void:
	var item: Item = spot[0][spot[1]]
	_start(_seconds(item) + inventory.digs_for(spot[0]), _use_up.bind(spot), _eating_noise(item), "")
	if _is_canned(item):
		survivor.eat_can(_takes)


static func _is_canned(item: Item) -> bool:
	return item.verb() == "Eat" and Item.ALL[item.id].get("leaves", "") == "can"


## The designer: eating and drinking are low sounds. They stay in the room.
static func _eating_noise(item: Item) -> float:
	return {"Eat": 0.24, "Drink": 0.17, "Take a sip": 0.16}.get(item.verb(), 0.0)


static func _seconds(item: Item) -> float:
	return EATS_CAN if _is_canned(item) else SECONDS[item.verb()]


## Something is being dragged.
func is_holding() -> bool:
	return _held >= 0 or _joining != null


func is_busy() -> bool:
	return _doing.is_valid() or Handwork.is_going_on()


## Everything that was shut has to be looked through once.
func _still_searching() -> bool:
	return _here and not _here.on_floor and not _only_carried and not _here.has_meta("seen") and _searched < SEARCH * needs.slowness()


## The panels with carried things and what lies beside them, each {title, place, called, shape, from, many, frame}.
## `shape` is empty for hooks, then `many` of them follow from number `from` on.
func panels() -> Array:
	if page: # it lies on top of the rest
		return []
	var all := []
	var left := floorf(_large_x)
	_hooks(all, "HANDS", inventory.hands, Inventory.HANDS, 0, 2)
	_grid(all, "POCKETS", inventory.pockets, Inventory.POCKETS, Packing.POCKETS)
	if inventory.pockets.size() > Inventory.LOOPS:
		_hooks(all, "BELT", inventory.pockets, Inventory.POCKETS, Inventory.LOOPS, inventory.pockets.size() - Inventory.LOOPS)
	for item: Item in inventory.pouched():
		_grid(all, TITLES[item.slot()] if not item.has_plates() else "VEST", item.inside, Inventory.POUCH, Packing.shape_of(item.id))
	var at := Vector2(left, _top)
	var deep := 0.0
	for panel: Dictionary in all:
		if at.x > left and at.x + panel.frame.size.x > left + CARRIED:
			at = Vector2(left, at.y + deep + LOWER)
			deep = 0.0
		panel.frame.position = at
		at.x += panel.frame.size.x + 6.0
		deep = maxf(deep, panel.frame.size.y)
	var bag := inventory.wearing("bag")
	if bag and inventory.in_bag():
		_grid(all, "POUCHES" if inventory.outfit() else bag.title().to_upper(), inventory.in_bag(), Inventory.BAG, Packing.shape_of(bag.id, Stats.bag_room()))
		all[-1].frame.position = Vector2(left, at.y + deep + LOWER)
	if _only_carried or not _here:
		return all
	var corner := Vector2(floorf(_box_x), _top)
	for one: Array in [[_here, HERE], [_ground, GROUND]]:
		if is_instance_valid(one[0]):
			var heap: Stash = one[0]
			_grid(all, "THE POCKETS" if heap is Corpse else heap.what.to_upper(), heap.items, one[1], Packing.box(heap.items.size() / Packing.WIDE))
			var most := Packing.MOST_ROWS if one[1] == HERE else clampi(int((_size.y - corner.y - 24.0) / STEP), 2, Packing.MOST_ROWS)
			var rows: int = heap.items.size() / Packing.WIDE
			_rows_from[one[1]] = clampi(_rows_from[one[1]], 0, maxi(0, rows - most))
			all[-1].frame = Rect2(corner, Vector2(BOX, mini(rows, most) * STEP))
			all[-1].hidden = _rows_from[one[1]]
			all[-1].rows = rows
			corner.y = all[-1].frame.end.y + LOWER + 4.0
	return all


func _hooks(all: Array, title: String, place: Array, called: String, from: int, many: int) -> void:
	all.append({title = title, place = place, called = called, shape = {}, from = from, many = many, hidden = 0, frame = Rect2(0, 0, many * (CELL + GAP) - GAP, CELL)})


func _grid(all: Array, title: String, place: Array, called: String, shape: Dictionary) -> void:
	all.append({title = title, place = place, called = called, shape = shape, from = 0, many = 0, hidden = 0, frame = Rect2(Vector2.ZERO, Vector2(shape.wide, Packing.rows_of(shape)) * STEP)})


## The spots on screen: list, number in it, place name and rectangle. A thing is one spot, however many cells it takes,
## and every free cell is one.
func spots() -> Array:
	_tidy()
	var all := []
	var left := floorf(_small_x)
	for i in Item.SLOTS.size():
		all.append([inventory.worn, i, Inventory.WORN, _cell(left, i / WORN_ROWS, i % WORN_ROWS)])
	all.append([inventory.pockets, Inventory.SLING, Inventory.POCKETS, _cell(left, Item.SLOTS.size() / WORN_ROWS, Item.SLOTS.size() % WORN_ROWS)])
	if page:
		return all
	if is_wallet_open():
		for i in _wallet.inside.size():
			all.append([_wallet.inside, i, Inventory.WALLET, Rect2(Vector2(left, _wallet_top()) + Vector2(i % 4, i / 4) * (CARD + Vector2(GAP, GAP)), CARD)])
	for panel: Dictionary in panels():
		if panel.shape:
			_spots_of_grid(all, panel)
		else:
			for i: int in panel.many:
				all.append([panel.place, panel.from + i, panel.called, Rect2(panel.frame.position + Vector2(i * (CELL + GAP), 0), Vector2(CELL, CELL))])
	return all


func _spots_of_grid(all: Array, panel: Dictionary) -> void:
	var place: Array = panel.place
	var shape: Dictionary = panel.shape
	var wide: int = shape.wide
	var corner: Vector2 = panel.frame.position - Vector2(0, panel.hidden * STEP)
	var taken := {}
	var known := _found(place) if panel.called == HERE else place.size()
	for i in place.size():
		if place[i] == null or i >= Packing.places(shape):
			continue
		if known <= 0: # things in a drawer turn up one by one
			break
		known -= 1
		var area := Packing.covers(place[i], shape, i)
		for y in range(area.position.y, area.end.y):
			for x in range(area.position.x, area.end.x):
				taken[y * wide + x] = true
		var seen := Rect2(corner + Vector2(area.position) * STEP, Vector2(area.size) * STEP).intersection(panel.frame)
		if seen.has_area():
			all.append([place, i, panel.called, seen])
	for block: Rect2i in shape.blocks:
		for y in range(maxi(block.position.y, panel.hidden), mini(block.end.y, panel.hidden + int(panel.frame.size.y / STEP))):
			for x in range(block.position.x, block.end.x):
				if not taken.has(y * wide + x):
					all.append([place, y * wide + x, panel.called, Rect2(corner + Vector2(x, y) * STEP, Vector2(STEP, STEP))])


## Whatever other code laid across something else gets its own place, and what has no room falls to the floor.
func _tidy() -> void:
	for heap: Stash in [_here, _ground]:
		if is_instance_valid(heap):
			Packing.lay_out(heap.items, heap.rows())
	for item: Item in inventory.settle():
		Stash.drop((get_parent() as Game).level, item, survivor.world_x)


func is_wallet_open() -> bool:
	return _wallet != null and not page and _wallet == inventory.wallet()


func _wallet_top() -> float:
	return _top + WORN_ROWS * (CELL + GAP) + 15.0


func open_wallet() -> void:
	_wallet = null if is_wallet_open() else inventory.wallet()
	_rustle()


## Things in a drawer turn up one by one: so many of them did.
func _found(place: Array) -> int:
	var many := place.size() - place.count(null)
	return floori(many * _searched / (SEARCH * needs.slowness())) if _still_searching() else many


## From the first row to the end of the longest side.
func _tall() -> float:
	return panels().reduce(func(most: float, panel: Dictionary) -> float: return maxf(most, panel.frame.end.y - _top + 8.0), HEIGHT)


## All that hangs on the side of the carried things.
func _group() -> float:
	return LARGE if page else CARRIED + (0.0 if _only_carried else APART + BOX)


## Whether a list is something in the room and not carried.
func _lies(place: Array) -> bool:
	return is_same(place, _here.items) or _ground != null and is_same(place, _ground.items)


func _cell(left: float, column: int, row: int) -> Rect2:
	return Rect2(left + column * (CELL + GAP), _top + row * (CELL + GAP), CELL, CELL)


## A point of the survivor's body, measured from the middle, on this screen.
func _body(from_middle: Vector2) -> Vector2:
	_measure()
	return ((get_parent() as Game).screen.to_screen(survivor.position + from_middle) - _origin) / _scale


func _measure() -> void:
	var window := get_viewport_rect().size
	_scale = zoom_for(window)
	_size = (window / _scale).floor()
	_origin = Vector2.ZERO


## Whole numbers only, so letters stay sharp. On large screens one step smaller than the room.
static func zoom_for(window: Vector2) -> float:
	var whole := floorf(minf(window.x / VIEW.x, window.y / VIEW.y))
	return maxf(1.0, whole - 1.0 if whole >= 4.0 else whole)


## Lets the panels follow the survivor, who stays free between them: the picture moves aside for that, also at the end of
## a room.
func _hang(share: float) -> void:
	var x := _body(Vector2.ZERO).x
	var body := _body(Vector2(BODY, 0)).x - x
	var now := x + _leaning() # without that
	if absf(now - _size.x / 2.0) > 45.0:
		_side = 1.0 if now < _size.x / 2.0 else -1.0
	var group := _group()
	var from := (SMALL if _side > 0.0 else group) + body + 6.0
	var to := _size.x - (group if _side > 0.0 else SMALL) - body - 6.0
	var stands := clampf(now, from, to) if from <= to else (from + to) / 2.0
	_lean(now - stands, share)
	var large := stands + body if _side > 0.0 else stands - body - (group if page else CARRIED)
	var small := stands - body - SMALL if _side > 0.0 else stands + body
	var lowest := maxf(HIGHEST, _size.y - _tall() - 10.0)
	_top = floorf(clampf(_body(Vector2(0, 68)).y - _tall() + 24.0, minf(HIGHEST + CLEAR, lowest), lowest))
	_large_x = lerpf(_large_x, large, share)
	_small_x = lerpf(_small_x, small, share)
	_box_x = _large_x + CARRIED + APART if _side > 0.0 else _large_x - APART - BOX
	if page:
		# In the hand, so on the side of the panel that is next to the survivor.
		var left := _large_x < _body(Vector2.ZERO).x
		page.frame.position = Vector2(floorf(_large_x) + (LARGE - page.frame.size.x if left else 0.0), _top - 8.0)


## How far the picture was moved to the side, on this screen. To the right is more than 0.
func _leaning() -> float:
	var screen := (get_parent() as Game).screen
	return screen.beside * screen.size.x / screen.view_size().x / _scale if _leans else 0.0


func _lean(by: float, share: float) -> void:
	var screen := (get_parent() as Game).screen
	var there := by * _scale * screen.view_size().x / screen.size.x
	_leans = true
	screen.beside = lerpf(screen.beside, there, minf(share, 0.3))
	screen.beyond = Vector2(maxf(0.0, -screen.beside), maxf(0.0, screen.beside))


## Back to where it was, once nothing hangs there any more.
func _lean_back(delta: float) -> void:
	var screen := (get_parent() as Game).screen
	if not is_nan(screen.watched): # somebody else moves it now
		_leans = false
		return
	screen.beside = move_toward(lerpf(screen.beside, 0.0, 1.0 - exp(-delta * 12.0)), 0.0, delta * 4.0)
	screen.beyond = Vector2(maxf(0.0, -screen.beside), maxf(0.0, screen.beside))
	_leans = screen.beside != 0.0


## The small buttons under the needs.
func buttons() -> Dictionary:
	var at := Vector2(floorf(_small_x) - 4.0, _top + HEIGHT - 13.0)
	var all := {"Body": Rect2(at + Vector2(36, 0), Vector2(28, 13)), "Craft": Rect2(at + Vector2(66, 0), Vector2(32, 13))}
	if inventory.has("phone"):
		all["Phone"] = Rect2(at, Vector2(34, 13))
	if _ground and not page and is_known() and not _is_trade():
		all["Take all"] = Rect2(floorf(_box_x) + BOX - 46.0, _top - 14.0, 48, 12)
	return all


func _press(id: String) -> void:
	if id == "Take all":
		_take_all()
		return
	if id == "Phone":
		if page is PhonePage:
			page = null
		else:
			_open_phone(_carried("phone"))
		return
	if id == "Craft":
		page = null if page is CraftPage else CraftPage.new(self)
		_hang(0.0)
		return
	var body: Object = get_parent().get("body_screen")
	if body:
		close()
		body.call("open")
	else:
		_message = "I feel all right."


## The first of its kind that the survivor has with them.
func _carried(id: String) -> Item:
	for place: Array in inventory.places():
		for item: Item in place:
			if item and item.id == id:
				return item
	return null


func _open_phone(phone: Item) -> void:
	page = PhonePage.new(phone)
	page.map_floor = MapPage.you_are(get_parent() as Game)[0]
	_hang(0.0)


func _open_watch(watch: Item) -> void:
	if watch.alarm_at < 0.0: # handy for a quick distraction: ten minutes from now
		watch.alarm_at = fposmod(ceilf(((get_parent() as Game).clock.hour) * 12.0) + 1.0, 288.0) / 12.0
	page = WatchPage.new(watch)
	_hang(0.0)


## Opens the bag with something else lying on top, such as the choice of how long to sleep.
func show_page(what: RefCounted) -> void:
	open(null, true)
	page = what
	_hang(0.0)


## Where a spot is on the real screen, for clicking it.
func on_screen(at: Vector2) -> Vector2:
	return _origin + at * _scale


func _process(delta: float) -> void:
	if not visible:
		if _leans:
			_lean_back(delta)
		return
	if not is_instance_valid(_here) or _here.is_queued_for_deletion():
		close()
		return
	if not _only_carried:
		if not _here.on_floor and (_where != (get_parent() as Game).level or absf(survivor.world_x - _opened_at) > ARM):
			close() # it is left behind, whatever the hands were doing in it
			return
		_mind_floor()
	_hang(1.0 - exp(-delta * 12.0))
	_searched += delta
	if _here and not _here.on_floor and not _only_carried and not _here.has_meta("seen") and not _still_searching():
		_here.set_meta("seen", true)
		if _here is Corpse and _here.is_emptied():
			_message = "Nothing in the pockets."
	work(delta)
	pointer = (get_local_mouse_position() - _origin) / _scale
	queue_redraw()


## The floor is only what lies within reach right now. Walking on leaves it where it is, also in the middle of dragging
## something or choosing what to do with it.
func _mind_floor() -> void:
	if not _here.on_floor and not is_instance_valid(_ground): # somebody took the last thing
		_ground = _floor()
	var heap := _here if _here.on_floor else _ground
	var is_beside := not heap.is_queued_for_deletion() and heap.get_parent() == (get_parent() as Game).level and absf(heap.position.x - survivor.world_x) <= maxf(ARM, heap.reach)
	if is_beside and (not heap.is_bare() or not Stash.is_near(heap.get_parent(), survivor.world_x)):
		return
	_let_go_of(heap.items)
	if not heap.is_queued_for_deletion():
		heap.changed()
	if _here == heap:
		_here = _floor()
	else:
		_ground = _floor()


## Nothing goes on with what lies in there.
func _let_go_of(place: Array) -> void:
	if _held >= 0 and is_same(_held_from, place):
		_held = -1
	if wheel and place.has(wheel.item):
		wheel = null
	if _joining and place.has(_joining):
		_joining = null
	if _inspected and place.has(_inspected):
		_inspected = null
	if _doing.is_valid() and _doing.get_bound_arguments().any(func(one: Variant) -> bool: return one is Item and place.has(one) or one is Array and one and is_same(one[0], place)):
		_doing = Callable()
		survivor.stop_eating()


## Whatever is being done goes on.
func work(delta: float) -> void:
	if _doing.is_valid():
		_done += delta
		_to_noise -= delta
		if _loud > 0.0 and _to_noise <= 0.0:
			_to_noise = WORKS_EVERY
			var game := get_parent() as Game
			game.be_heard(survivor.position, _loud)
			if _clinks:
				game.sounds.play(_clinks if _loud > Item.WORKED_SOFT else "soft", game, survivor.world_x, _loud)
		if _done >= _takes:
			var what := _doing
			_doing = Callable()
			what.call()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and _held >= 0 and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_R:
		_turns = not _turns
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventMouseButton:
		return
	var click := event as InputEventMouseButton
	pointer = (click.position - _origin) / _scale
	var spot := _spot_at(pointer)
	get_viewport().set_input_as_handled()
	if click.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and not wheel:
		_scroll(1 if click.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1, click.pressed)
		return
	if _held >= 0 and _held_from[_held] == null: # somebody took it meanwhile
		_held = -1
	if click.button_index == MOUSE_BUTTON_RIGHT and _held >= 0:
		_turns = _turns != click.pressed
		return
	if is_busy():
		return
	if wheel:
		_choose(click)
		return
	if _inspected:
		if click.pressed:
			_inspected = null
		return
	if _joining:
		if click.pressed:
			_join(spot[0][spot[1]] if spot and click.button_index == MOUSE_BUTTON_LEFT else null)
		return
	if click.pressed and click.button_index == MOUSE_BUTTON_LEFT and _held < 0:
		for id: String in buttons():
			if buttons()[id].has_point(pointer):
				_press(id)
				return
	if page and _held < 0 and page.frame.grow(6).has_point(pointer):
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT and page.click(pointer):
			page = null
		return
	if click.pressed:
		_message = ""
	if click.button_index == MOUSE_BUTTON_LEFT and click.double_click and not (_ground and spot and spot[2] != Inventory.WORN):
		_held = -1
		if spot:
			_send(spot)
	elif click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
		_held = -1
		if spot and spot[0][spot[1]]:
			_held_from = spot[0]
			_held = spot[1]
			_turns = false
			_pressed_at = pointer
		elif not spot and _ground and not _is_on_panels():
			close()
			return
	elif click.button_index == MOUSE_BUTTON_LEFT and _held >= 0:
		if pointer.distance_to(_pressed_at) < 4.0:
			if _ground and _lies(_held_from):
				_take_out(_held_from, _held)
			elif Item.RINGS.has(_held_from[_held].id) and not _held_from[_held].is_outfit():
				_open_watch(_held_from[_held])
			elif _held_from[_held].id == "phone" and not _lies(_held_from):
				_open_phone(_held_from[_held])
			elif _held_from[_held].id == Item.LAPTOP and is_same(_held_from, inventory.hands):
				_use_laptop(_held_from[_held])
			elif _held_from[_held] == inventory.wallet():
				open_wallet()
			elif _ground and not is_same(_held_from, inventory.worn):
				_put_in(_held_from, _held)
		else:
			spot = _aimed_at(_held_from[_held])
			if spot:
				_drop(_held_from, _held, spot)
		_held = -1
		_turns = false
		_redraw_here()
	elif click.button_index == MOUSE_BUTTON_RIGHT and click.pressed and spot and spot[0][spot[1]] and _held < 0:
		wheel = ItemWheel.new(spot[0][spot[1]], _choices(spot), pointer, Rect2(Vector2.ZERO, _size))


func _choose(click: InputEventMouseButton) -> void:
	var chosen := wheel.over(pointer)
	if not click.pressed and (click.button_index != MOUSE_BUTTON_RIGHT or not wheel.has_moved(pointer) or chosen < 0):
		return
	var what: Callable = wheel.choices[chosen][1] if chosen >= 0 and (not click.pressed or click.button_index == MOUSE_BUTTON_LEFT) else Callable()
	wheel = null
	if what.is_valid():
		what.call()


func _is_on_panels() -> bool:
	return Rect2(_small_x, _top, SMALL, HEIGHT).grow(16.0).has_point(pointer) or Rect2(minf(_large_x, _box_x), _top, _group(), _tall()).grow(16.0).has_point(pointer)


func _scroll(rows: int, is_pressed: bool) -> void:
	if not is_pressed:
		return
	for panel: Dictionary in panels():
		if _rows_from.has(panel.called) and panel.frame.grow(6.0).has_point(pointer):
			_rows_from[panel.called] += rows


## How it lies if it is let go now.
func _held_cells(item: Item) -> Vector2i:
	var size := item.cells()
	return Vector2i(size.y, size.x) if _turns else size


## Where something that is dragged would go: a hook, whatever it is held over, or the cells below it that are closest and
## free. The same kind of list as in `spots`, with all cells that it would take, and with false at the end when it can't.
func _aimed_at(item: Item) -> Array:
	var over := _spot_at(pointer)
	if over and (not _shape_at(over) or over[0][over[1]] and over[0][over[1]] != item):
		return over + [_would_go(item, over)]
	for panel: Dictionary in panels():
		if not panel.shape or not panel.frame.grow(4.0).has_point(pointer):
			continue
		var size := _held_cells(item)
		var wide: int = panel.shape.wide
		var corner: Vector2 = panel.frame.position - Vector2(0, panel.hidden * STEP)
		var exact := (pointer - corner) / STEP - Vector2(size) / 2.0
		var cell := Vector2i(((pointer - corner) / STEP).floor())
		var best := []
		for is_turned: bool in [false, true]:
			var lies := Vector2i(size.y, size.x) if is_turned else size
			for y in range(maxi(0, cell.y - lies.y + 1), cell.y + 1):
				for x in range(maxi(0, cell.x - lies.x + 1), cell.x + 1):
					var area := Rect2i(x, y, lies.x, lies.y)
					var k := y * wide + x
					if k < panel.place.size() and Packing.is_free(panel.place, panel.shape, area, [item]) and _suits(item, panel.place, k):
						var off := Vector2(x, y).distance_to(exact)
						if not best or off < best[0]:
							best = [off, k, area, is_turned]
			if best:
				break
		if best:
			return [panel.place, best[1], panel.called, Rect2(corner + Vector2(best[2].position) * STEP, Vector2(best[2].size) * STEP).intersection(panel.frame), true, _turns != best[3]]
		var at := Vector2i(exact.round()).clamp(Vector2i.ZERO, (Vector2i(wide, Packing.rows_of(panel.shape)) - size).max(Vector2i.ZERO))
		return [panel.place, at.y * wide + at.x, panel.called, Rect2(corner + Vector2(at) * STEP, Vector2(size) * STEP).intersection(panel.frame), false]
	return []


func _shape_at(spot: Array) -> bool:
	return not inventory.shape_of(spot[0]).is_empty() and not inventory._is_hook(spot[0], spot[1])


## Whether this kind of thing may lie there at all, however much room there is.
func _suits(item: Item, place: Array, k: int) -> bool:
	return inventory.fits(item, place, k)


## Onto a hook or onto another thing: they change places, or become one.
func _would_go(item: Item, spot: Array) -> bool:
	var there: Item = spot[0][spot[1]]
	if there == null or there == item:
		return inventory.fits(item, spot[0], spot[1])
	if there.id == item.id and Item.STACKS.has(item.id) or there == inventory.wallet() and item.id in Item.CARDS:
		return true
	if item.id == Guns.SILENCER and Guns.takes_silencer(there) and not there.silenced:
		return true
	if MagazineWork.gun_of(there) and item.id in [Guns.ALL[MagazineWork.gun_of(there)].bullets, Guns.ALL[MagazineWork.gun_of(there)].magazine]:
		return true
	return inventory.fits(item, spot[0], spot[1], [there])


## Onto another place. Trades with whatever is there already.
func _drop(from: Array, i: int, spot: Array) -> void:
	var item: Item = from[i]
	var was := item.turned
	if spot.size() > 5 and spot[5]:
		item.turned = not item.turned
	if is_same(from, spot[0]) and i == spot[1]:
		return
	if _is_trade() and (is_same(from, _here.items) or is_same(spot[0], _here.items)) and not is_same(from, spot[0]):
		if is_same(spot[0], _here.items):
			_put_in(from, i)
			return
		if spot[0][spot[1]]: # one thing at a time, so that it is clear what each of them costs
			_take_out(from, i)
			return
		if not _may_move(from, i, spot[0]):
			return
	if item.is_outfit() and is_same(spot[0], inventory.worn) and not is_same(from, inventory.worn):
		_wear([from, i])
		return
	if spot[0][spot[1]] and spot[0][spot[1]] == inventory.wallet() and item.id in Item.CARDS: # onto it is into it
		_into_wallet(from, i)
		return
	if spot[0][spot[1]] and from[i] in inventory.carried() and spot[0][spot[1]] in inventory.carried() and _load_onto(item, spot[0][spot[1]]):
		return
	var many := item.count
	if inventory.move(from, i, spot[0], spot[1]) or item.count != many:
		_rustle()
	else:
		item.turned = was
		_message = "It doesn't fit there."


func _into_wallet(from: Array, i: int) -> void:
	if inventory.take_card(from, i):
		_rustle()
		_message = "It is in the wallet."
	else:
		_message = "The wallet is full."
	_redraw_here()


func _out_of_wallet(from: Array, i: int) -> void:
	if inventory.take(from, i, true):
		_rustle()
	else:
		_message = "No room for it."


func _rustle() -> void:
	var game := get_parent() as Game
	game.sounds.play("soft", game, survivor.world_x, 0.25)


## With a click, out of a drawer or off the floor. Clothes go straight on when nothing is worn there yet.
func _take_out(from: Array, i: int) -> bool:
	if not _may_move(from, i, inventory.pockets):
		return false
	var item: Item = from[i]
	var slot := Item.SLOTS.find(item.slot())
	if not (slot >= 0 and inventory.worn[slot] == null and inventory.move(from, i, inventory.worn, slot)) and not inventory.take(from, i):
		_message = "No room for that."
		return false
	if item in inventory.list(Inventory.WALLET):
		_message = "It is in the wallet."
	_rustle()
	return true


## The other way, with others of its kind first.
func _put_in(from: Array, i: int) -> void:
	if not _may_move(from, i, _here.items):
		return
	if not _is_trade() and Item.STACKS.has(from[i].id):
		for k in _here.items.size():
			if from[i] and _here.items[k] and _here.items[k].id == from[i].id:
				inventory.move(from, i, _here.items, k)
	if from[i] == null or _lay_in(_here, from, i):
		_rustle()
	else:
		_message = "There is no room for that."


## Into a drawer or onto the floor, where there is always room. So there is for what somebody is offered.
func _lay_in(heap: Stash, from: Array, i: int) -> bool:
	var free := inventory.room_for(from[i], heap.items)
	while free < 0 and (heap.on_floor or _is_trade() and heap == _here):
		heap.items.resize(heap.items.size() + Packing.WIDE)
		free = inventory.room_for(from[i], heap.items)
	return free >= 0 and inventory.move(from, i, heap.items, free)


## An empty drawer is shut again.
func _take_all() -> void:
	for i in _here.items.size():
		if _here.items[i] != null and not _take_out(_here.items, i):
			return
	close()


## What can be done with the item in this spot.
func _choices(spot: Array) -> Array:
	var item: Item = spot[0][spot[1]]
	var all := [["Inspect", func() -> void: _inspected = item]]
	if _is_trade() and spot[2] == HERE:
		return all + [["Take it" if _trading().is_theirs(item) else "Take it back", _take_out.bind(spot[0], spot[1])]]
	if item == inventory.wallet():
		all.append(["Close" if is_wallet_open() else "Open", open_wallet])
	if spot[2] == Inventory.WALLET:
		all.append(["Take out", _out_of_wallet.bind(spot[0], spot[1])])
	elif item.id in Item.CARDS and not spot[2] in [HERE, GROUND, Inventory.WORN] and inventory.wallet():
		all.append(["Into the wallet", _into_wallet.bind(spot[0], spot[1])])
	if item.verb() != "":
		all.append([item.verb(), _begin_to_use.bind(spot)])
	if item.id == "book":
		all.append(["Read", func() -> void:
			close()
			Books.read(get_parent(), item.room if item.room else "A book", survivor.position)])
	if not spot[2] in [HERE, GROUND] and spot[2] != Inventory.WORN and not _only_carried:
		all.append(["Place it", func() -> void:
			close()
			(get_parent() as Game).hauling.placing.begin_with(item)])
	if item.id == "water" and not spot[2] in [HERE, GROUND]:
		all.append(["Wash with it", func() -> void:
			close()
			(get_parent() as Game).actions.rinse()])
	if Item.ALL[item.id].has("opens"):
		all.append(["Open", open_can.bind(item)])
	if Item.ALL[item.id].has("tears") and spot[2] != Inventory.WORN:
		all.append(["Tear up", _start.bind(SECONDS["Tear up"], _tear_up.bind(spot))])
	if Glowstick.COLORS.has(item.id) and not spot[2] in [HERE, GROUND]:
		if item.glows_until < 0.0:
			all.append(["Crack it", crack.bind(item)])
		if spot[2] != Inventory.WORN:
			all.append(["Clip it on" if item.glows_until >= 0.0 else "Crack and clip on", _clip_on.bind(spot)])
	if item.id == Candle.ID and not spot[2] in [HERE, GROUND] and not _only_carried and Smoking.FIRE.any(inventory.has):
		all.append(["Light it and put it down", _stand_candle.bind(spot)])
	if Flashlight.is_held(item.id) and not spot[2] in [HERE, GROUND, Inventory.WORN] and not _only_carried:
		all.append(["Switch it off" if _is_shining(item) else "Switch it on", func() -> void: (get_parent() as Game).shine_with(item)])
	if item.charge >= 0.0 and inventory.has("batteries"):
		all.append(["Change batteries", change_batteries.bind(item)])
	if item.silenced and not spot[2] in [HERE, GROUND]:
		all.append(["Silencer off", _silencer_off.bind(item)])
	elif item.id == Guns.SILENCER and not spot[2] in [HERE, GROUND]:
		for gun: Item in inventory.carried():
			if Guns.takes_silencer(gun) and not gun.silenced:
				all.append(["Onto the pistol", _silencer_on.bind(item, gun)])
				break
	if MagazineWork.gun_of(item) and not spot[2] in [HERE, GROUND]:
		if MagazineWork.can_load(item, inventory):
			all.append(["Load it by hand", load_by_hand.bind(item)])
		if Guns.is_gun(item) and not item.bare:
			all.append(["Magazine out", _magazine_out.bind(item)])
		elif not Guns.is_gun(item) and inventory.has(MagazineWork.gun_of(item)):
			all.append(["Into the gun", _magazine_in.bind(item, inventory.find(MagazineWork.gun_of(item)))])
	if Item.RINGS.has(item.id):
		all.append(["Set the alarm", _open_watch.bind(item)])
	if item.id == "receiver" and not spot[2] in [HERE, GROUND]:
		all.append(["Switch it off" if item.runs else "Switch it on", func() -> void: _message = (get_parent() as Game).receiver.turn(get_parent(), item)])
		if item.quiet:
			all.append(["Unplug", _plug_in.bind(item)])
		elif inventory.has("headphones"):
			all.append(["Plug in", _plug_in.bind(item)])
	if item.id == Handsets.POCKET and not spot[2] in [HERE, GROUND]:
		all.append(["Tune it", func() -> void:
			close()
			(get_parent() as Game).handsets.talk_on(item)])
	if Handsets.channel_of_item(item.id) and not spot[2] in [HERE, GROUND]:
		var game := get_parent() as Game
		all.append(["Talk on it, tune it", func() -> void:
			close()
			game.handsets.talk_on(item)])
		all.append(["Switch it off" if item.runs else "Switch it on", func() -> void: _message = game.handsets.turn(item)])
		if item.quiet:
			all.append(["Unplug", _plug_in.bind(item)])
		elif inventory.has("headphones"):
			all.append(["Plug in", _plug_in.bind(item)])
	if item.id == "goggles" and not spot[2] in [HERE, GROUND]:
		all.append(["Switch them off" if item.runs else "Switch them on", func() -> void: _message = (get_parent() as Game).goggles.turn(get_parent(), item)])
	if item.id == "sleeping_bag" and not spot[2] in [HERE, GROUND] and not _only_carried:
		all.append(["Roll it out", func() -> void:
			close()
			(get_parent() as Game).hauling.placing.begin(item.id)])
	if item.id == "blood_bag" and not spot[2] in [HERE, GROUND] and TransfusionWork.is_needed(get_parent()):
		all.append(["Give myself blood", func() -> void:
			close()
			TransfusionWork.begin(get_parent())])
	if item.id == "phone" and not spot[2] in [HERE, GROUND]:
		all.append(["Use phone", _open_phone.bind(item)])
	if item.id == Item.LAPTOP and not spot[2] in [HERE, GROUND] and not _only_carried:
		all.append(["Use", _use_laptop.bind(item)])
	if item.id == "cigarettes" and not spot[2] in [HERE, GROUND]:
		all.append(["Light one", _light_one])
	if spot[2] == Inventory.WORN:
		all.append(["Take off", _take.bind(spot)])
	elif item.slot() != "" and (item.slot() != "clip" or item.id == "police_badge") and (item.is_outfit() or not inventory.outfit()):
		all.append(["Wear", _wear.bind(spot)])
	if spot[2] in [HERE, GROUND]:
		all.append(["Take", _take.bind(spot)])
	else:
		if _ground and is_known():
			all.append(["Offer" if _is_trade() else "Put in", _put_in.bind(spot[0], spot[1])])
		all.append(["Combine", func() -> void: _joining = item])
		if item.count > 1 and Item.MAKES.any(func(recipe: Array) -> bool: return recipe[0] == item.id and recipe[1] == item.id):
			all.append(["Knot two", func() -> void:
				_joining = item
				_join(item, true)])
		if not _only_carried:
			all.append(["Put down", _put_down.bind(spot)])
			if spot[2] != Inventory.WORN:
				var digs := inventory.digs_for(spot[0])
				all.append(["Hold ready" if Guns.is_gun(item) else "Throw", _start.bind(digs, _throw.bind(item)) if digs > 0.0 else _throw.bind(item)])
	return all


## It opens in the hands. In the bag it stays shut.
func _use_laptop(item: Item) -> void:
	if not item in inventory.hands:
		_message = "I need it in my hands for that."
		return
	close()
	(get_parent() as Game).hauling.use_laptop(item)


func _use_up(spot: Array) -> void:
	var item: Item = spot[0][spot[1]]
	var kind: Dictionary = Item.ALL[item.id]
	var gives: Dictionary = kind.gives.duplicate()
	if item.hot_until >= 0.0 and item.hot_until < (get_parent() as Game).traces.now(): # gone cold, it only fills
		gives.erase("sanity")
	if gives.has("food"):
		gives.food *= Careers.much("meal")
	needs.take(gives)
	if item.sips > 1:
		item.sips -= 1
		return
	spot[0][spot[1]] = Item.new(kind.leaves) if kind.has("leaves") else null
	_redraw_here()
	if item.id == "flare":
		(get_parent() as Game).light_flare()


## The first of the two becomes the new thing, and the second is gone.
func _make(one: Item, other: Item, into: String) -> void:
	for spot: Array in spots():
		var here: Item = spot[0][spot[1]]
		if here and (here == one or here == other):
			inventory._one_less(spot[0], spot[1])
			if here == one and other == one and spot[0][spot[1]]:
				inventory._one_less(spot[0], spot[1])
	var made := [Item.new(into)]
	if not inventory.take(made, 0):
		Stash.drop((get_parent() as Game).level, made[0], survivor.world_x)
	_redraw_here()
	_message = "%s. Done." % Item.ALL[into].name


func _tear_up(spot: Array) -> void:
	var strips: Variant = Item.ALL[(spot[0][spot[1]] as Item).id].tears
	spot[0][spot[1]] = Item.new("cloth")
	for i in (strips if strips is int else 1) - 1: # what does not fit falls to the floor
		if not inventory.take([Item.new("cloth")], 0):
			Stash.drop((get_parent() as Game).level, Item.new("cloth"), survivor.world_x)
	_redraw_here()


func _take(spot: Array) -> void:
	if not inventory.take(spot[0], spot[1]):
		_message = "No room for it."
	_redraw_here()


## It snaps, and from now on it glows, whatever happens.
## It stands before the survivor from then on. Taking it up again blows it out.
func _stand_candle(spot: Array) -> void:
	var game := get_parent() as Game
	var item: Item = spot[0][spot[1]]
	spot[0][spot[1]] = null
	Candle.light(item)
	Stash.drop(game.level, item, game.survivor.world_x + game.survivor.body_side() * 26.0)
	game.sounds.play("switch", game, game.survivor.world_x, 0.2)
	close()


func crack(stick: Item) -> void:
	(get_parent() as Game).glowsticks.crack(stick)
	_redraw_here()


func _clip_on(spot: Array) -> void:
	var stick: Item = spot[0][spot[1]]
	if stick.glows_until < 0.0:
		crack(stick)
	if inventory.move(spot[0], spot[1], inventory.worn, Inventory.CLIP):
		_rustle()


func _is_shining(light: Item) -> bool:
	var game := get_parent() as Game
	return game.flashlight.on and game.light_at_hand() == light


func _wear(spot: Array) -> void:
	if (spot[0][spot[1]] as Item).is_outfit():
		_start(PUTS_ON, _change_into.bind(spot), PUTS_ON_LOUD, "soft")
		_message = "Buckles, straps, boots. This takes a moment."
		return
	inventory.move(spot[0], spot[1], inventory.worn, Item.SLOTS.find((spot[0][spot[1]] as Item).slot()))
	_redraw_here()


## A whole outfit. What was worn before lies on the floor afterwards.
func _change_into(spot: Array) -> void:
	var left := inventory.change_into(spot[0], spot[1])
	for item: Item in left:
		if not (_ground and _lay_in(_ground, [item], 0)):
			Stash.drop((get_parent() as Game).level, item, survivor.world_x)
	_message = "It fits. My own things are on the floor." if left else "It fits."
	_redraw_here()


func change_batteries(light: Item) -> void:
	_by_hand(BatteryWork.new(), func() -> void:
		if inventory.change_batteries(light):
			_tell("New batteries. The old ones are no use any more."))


## Something to do with one's own hands, over the bag. It is stopped by closing that.
func _by_hand(work: Handwork, done: Callable) -> void:
	work.screen = self if visible else null
	work.on_done = done
	if not Handwork.start(get_parent(), work):
		work.free()


func load_by_hand(item: Item) -> void:
	(get_parent() as Game).pistol.load_by_hand(item, self)


## A silencer onto a gun, rounds onto a magazine or a gun, or a magazine onto its gun. False when these two don't belong together.
func _load_onto(what: Item, onto: Item) -> bool:
	if what.id == Guns.SILENCER and Guns.is_gun(onto):
		if not Guns.takes_silencer(onto):
			_message = "It doesn't fit that barrel."
		elif onto.silenced:
			_message = "There is one on it already."
		else:
			_silencer_on(what, onto)
		return true
	var gun := MagazineWork.gun_of(onto)
	if gun == "":
		return false
	if what.id == Guns.ALL[gun].bullets:
		if onto.bare:
			_message = "There is no magazine in it."
		elif Guns.in_magazine(onto) >= Guns.ALL[gun].holds:
			_message = "It is full."
		else:
			load_by_hand(onto)
		return true
	if what.id == Guns.ALL[gun].magazine and Guns.is_gun(onto):
		_magazine_in(what, onto)
		return true
	return false


func _silencer_on(silencer: Item, gun: Item) -> void:
	_start(CHANGES, func() -> void:
		if silencer in inventory.carried() and gun in inventory.carried():
			gun.silenced = true
			if _has_room_for(gun):
				inventory.replace(silencer, null)
				_clack("pin_sets")
			else:
				gun.silenced = false
				_message = "It is too long for there with that on.")


func _silencer_off(gun: Item) -> void:
	_start(CHANGES, func() -> void:
		gun.silenced = false
		_has_room_for(gun)
		var off := [Item.new(Guns.SILENCER)]
		if not inventory.take(off, 0):
			Stash.drop((get_parent() as Game).level, off[0], survivor.world_x)
		_clack("pin_sets"))


## It is longer with a silencer. An inventory in which every thing has its size puts it where it fits.
func _has_room_for(gun: Item) -> bool:
	return not inventory.has_method("refit") or inventory.call("refit", gun)


func _magazine_in(magazine: Item, gun: Item) -> void:
	_start(CHANGES, func() -> void:
		if magazine in inventory.carried() and gun in inventory.carried():
			inventory.replace(magazine, Guns.change(gun, magazine))
			_clack(Guns.ALL[gun.id].goes_in))


func _magazine_out(gun: Item) -> void:
	_start(CHANGES * 0.5, func() -> void:
		var out := [Guns.take_out(gun)]
		if out[0] and not inventory.take(out, 0):
			Stash.drop((get_parent() as Game).level, out[0], survivor.world_x)
		_clack(Guns.ALL[gun.id].out))


func _clack(sound: String) -> void:
	var game := get_parent() as Game
	game.sounds.play(sound, game, survivor.world_x, 0.6)
	game.be_heard(survivor.position, Pistol.LOADS_LOUD)
	_redraw_here()


func open_can(can: Item) -> void:
	if not inventory.has("can_opener"):
		_tell("I need a can opener.")
		return
	_by_hand(CanWork.new(), func() -> void:
		for place: Array in inventory.places() + ([_here.items] if is_instance_valid(_here) else []) + ([_ground.items] if is_instance_valid(_ground) else []):
			var i := place.find(can)
			if i >= 0:
				place[i] = Item.new(Item.ALL[can.id].opens)
				inventory.wear_down("can_opener")
				_tell("Open." if inventory.has("can_opener") else "Open. That was the end of the can opener.")
				_redraw_here()
				return)


## Eats, drinks or uses something carried, without the bag being open.
func use_carried(place: Array, i: int) -> void:
	var game := get_parent() as Game
	var item: Item = place[i]
	if item == null or not survivor.is_free():
		return
	var seconds := (_seconds(item) + inventory.digs_for(place)) * needs.slowness()
	var loud := _eating_noise(item)
	if loud > 0.0:
		game.be_heard(survivor.position, loud)
	if _is_canned(item):
		await game.eat_can(seconds)
	else:
		await game.stand_facing(survivor.world_x, seconds)
	if place[i] == item and not game.is_seized():
		_use_up([place, i])


## In the bag when it is open, otherwise as a thought.
func _tell(words: String) -> void:
	if visible:
		_message = words
	else:
		(get_parent() as Game).say(words)


func _redraw_here() -> void:
	for heap: Stash in [_here, _ground]:
		if is_instance_valid(heap):
			heap.redraw()


func _light_one() -> void:
	var trouble := (get_parent() as Game).smoke_from_bag()
	if trouble == "":
		close()
	else:
		_message = trouble


## Headphones into the pocket radio, or out of it again.
func _plug_in(radio: Item) -> void:
	if radio.quiet:
		if not inventory.take([Item.new("headphones")], 0):
			_message = "No room for the headphones."
			return
	else:
		inventory.use_up("headphones")
	radio.quiet = not radio.quiet
	_message = "Only I can hear it now." if radio.quiet else "Everyone can hear it now."


## Tries two things together, in either order.
func _join(other: Item, with_itself := false) -> void:
	var one := _joining
	_joining = null
	if _is_trade() and _here.items.has(other):
		_message = "That isn't mine."
		return
	if other == null or other == one and not with_itself:
		return
	for pair: Array in [[one, other], [other, one]]:
		if _load_onto(pair[0], pair[1]):
			return
		if pair[0].charge >= 0.0 and pair[1].id == "batteries":
			change_batteries(pair[0])
			return
		if (pair[0].id == "receiver" or Handsets.channel_of_item(pair[0].id)) and pair[1].id == "headphones" and not pair[0].quiet:
			_plug_in(pair[0])
			return
		if pair[0].id == "cigarettes" and pair[1].id in Smoking.FIRE:
			_light_one()
			return
	for pair: Array in [[one, other], [other, one]]:
		for recipe: Array in Item.MAKES:
			if pair[0].id == recipe[0] and pair[1].id == recipe[1]:
				_start(SECONDS["Make"], _make.bind(pair[0], pair[1], recipe[2]), Item.work_noise([recipe[0], recipe[1]]))
				return
	_message = "Those two don't go together."


## Clothes go on, anything found is taken, and anything carried is put down.
func _send(spot: Array) -> void:
	var item: Item = spot[0][spot[1]]
	if item == null:
		return
	var slot := Item.SLOTS.find(item.slot())
	if spot[2] == Inventory.WALLET:
		_out_of_wallet(spot[0], spot[1])
	elif spot[2] == Inventory.WORN:
		if not inventory.take(spot[0], spot[1]):
			_put_down(spot)
	elif item.is_outfit():
		_wear(spot)
		return
	elif slot >= 0:
		if not inventory.move(spot[0], spot[1], inventory.worn, slot) and not inventory.take(spot[0], spot[1]):
			_put_down(spot)
	elif spot[2] in [HERE, GROUND]:
		inventory.take(spot[0], spot[1])
	else:
		_put_down(spot)
	_redraw_here()


## Held ready: the rest happens with the mouse in the room.
func _throw(item: Item) -> void:
	close()
	(get_parent() as Game).throwing.ready_up(item)


func _put_down(spot: Array) -> void:
	var heap := _ground if _ground else _here
	if not _only_carried and _lay_in(heap, spot[0], spot[1]):
		_redraw_here()


func _spot_at(at: Vector2) -> Array:
	for spot: Array in spots():
		if (spot[3] as Rect2).has_point(at):
			return spot
	return []


## The heap beside the survivor, or a new empty one.
func _floor() -> Stash:
	var heap := Stash.heap_at((get_parent() as Game).level, survivor.world_x)
	heap.lay_out()
	return heap


func _draw() -> void:
	draw_set_transform(_origin, 0.0, Vector2.ONE * _scale)
	var large := floorf(_large_x)
	var small := floorf(_small_x)
	var held: Item = _held_from[_held] if _held >= 0 else null
	var there := spots()
	var beside := panels()
	# Every panel is tied to the part of the body, or the thing in the room, that it belongs to.
	var worn := Rect2(small, _top, SMALL, WORN_ROWS * CELL + (WORN_ROWS - 1) * GAP)
	_tie(worn, Vector2(-3 * _side, -24))
	for panel: Dictionary in beside:
		var belongs := Vector2.INF
		match panel.called:
			Inventory.HANDS: belongs = Vector2(6 * _side, 2)
			HERE: belongs = Vector2(_here.global_position.x, clampf(_here.global_position.y, 200.0, 318.0)) - survivor.position if not _here.on_floor else Vector2.INF
		_tie(panel.frame, belongs)
	_panel(worn, "WEARING")
	for panel: Dictionary in beside:
		_panel(panel.frame, panel.title)
		if panel.shape:
			_draw_grid(panel, held)
	if _is_trade():
		for panel: Dictionary in beside:
			if panel.called == HERE:
				_write_standing(panel.frame)
	if is_wallet_open():
		var leather := Rect2(small, _wallet_top(), SMALL, 3 * (CARD.y + GAP) - GAP)
		draw_rect(leather.grow_individual(4, 12, 4, 4), LEATHER.darkened(0.55))
		draw_rect(leather.grow_individual(4, 12, 4, 4), LEATHER, false, 1.0)
		_write(leather.position + Vector2(0, -2), "WALLET", INK)
	else:
		_draw_needs(Vector2(small, _top + WORN_ROWS * (CELL + GAP) + 6))
	var over := []
	for spot: Array in there:
		if (spot[3] as Rect2).has_point(pointer):
			over = spot
			break
	for spot: Array in there:
		var item: Item = spot[0][spot[1]]
		var frame: Rect2 = spot[3]
		var in_grid: bool = not spot[2] in [Inventory.WORN, Inventory.HANDS, Inventory.WALLET] and not inventory._is_hook(spot[0], spot[1])
		var is_over: bool = over and over[3] == frame and not held
		if in_grid:
			if item and item != held:
				draw_rect(frame.grow(-0.5), Color(PLATE, 0.95 if is_over else 0.75))
				draw_rect(frame.grow(-0.5), Color(INK, 0.55) if is_over else Color(LINE, 0.9), false, 1.0)
				_picture(item, frame)
				if _is_trade() and spot[2] != GROUND:
					_write_worth(item, frame)
			elif is_over:
				draw_rect(frame, Color(1, 1, 1, 0.08))
			continue
		var allowed := held != null and inventory.fits(held, spot[0], spot[1])
		draw_rect(frame, Color(1, 1, 1, 0.1 if is_over else 0.03))
		draw_rect(frame, GOOD if allowed else Color(LINE, 0.7), false, 1.0)
		if item and not item == held and spot[2] == Inventory.WALLET:
			_draw_in_wallet(item, frame)
			if _is_trade():
				_write_worth(item, frame)
		elif item and not item == held:
			_picture(item, frame)
			if _is_trade() and spot[2] != Inventory.WORN:
				_write_worth(item, frame)
		elif spot[2] == Inventory.WORN:
			if inventory.outfit(): # it covers that too
				draw_rect(frame.grow(-1), Color(LINE, 0.28))
			_write(frame.position + Vector2(3, 24), Item.SLOTS[spot[1]].replace("shoulder", "light"), LINE)
		elif spot[2] == Inventory.POCKETS:
			_write(frame.position + Vector2(3, 24), "sling" if spot[1] == Inventory.SLING else "loop", LINE)
	if held:
		var aimed := _aimed_at(held)
		if aimed:
			var goes: bool = aimed[4]
			draw_rect(aimed[3], Color(GOOD if goes else PhonePage.BAD, 0.3))
			draw_rect((aimed[3] as Rect2).grow(-0.5), GOOD if goes else PhonePage.BAD, false, 1.0)
	var shown: Item = held if held else (over[0][over[1]] if over else null)
	var words := Vector2(large, _top + _tall() + 8.0)
	if not page and not _only_carried: # below the floor, where nothing else hangs
		words = Vector2(floorf(_box_x), beside[-1].frame.end.y + 18.0)
	if _joining:
		_say(words, "Combine %s with what?" % _joining.title().to_lower(), INK)
	elif _message != "":
		_say(words, _message, INK)
	elif shown:
		_say(words, "%s.  %s" % [shown.title(), shown.note()], INK)
	elif _is_trade():
		_say(words, _trading().summary(), INK)
	if not page and not _only_carried and _still_searching():
		var under := Vector2(floorf(_box_x), _top - 3.0)
		draw_rect(Rect2(under, Vector2(BOX, 2)), Color(LINE, 0.7))
		draw_rect(Rect2(under, Vector2(roundf(BOX * _searched / (SEARCH * needs.slowness())), 2)), INK)
	if is_busy():
		var above := (_body(Vector2(0, -80)) - Vector2(20, 0)).floor()
		draw_rect(Rect2(above, Vector2(40, 3)), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(above, Vector2(roundf(40.0 * _done / _takes), 3)), INK)
	for id: String in buttons():
		var box: Rect2 = buttons()[id]
		draw_rect(box, FILL)
		draw_rect(box, INK if box.has_point(pointer) else LINE, false, 1.0)
		_write(box.position + Vector2(ceilf((box.size.x - FONT.get_string_size(id, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x) / 2.0), 10), id, INK)
	if page:
		page.draw(self, get_parent() as Game)
	if held:
		var size := Vector2(_held_cells(held)) * STEP
		_picture(held, Rect2(pointer - size / 2.0, size), held.turned != _turns)
		if held.cells().x != held.cells().y:
			_write(pointer + Vector2(size.x / 2.0 + 4.0, 4.0), "R turns it", DIM)
	if _joining:
		var size := Vector2(_joining.cells()) * STEP
		_picture(_joining, Rect2(pointer - size / 2.0, size), _joining.turned)
	if wheel:
		wheel.draw(self, pointer)
	if _inspected:
		_draw_closer(_inspected)


## What they think of me now, and what they will: above what they have, on the right.
func _write_standing(heap: Rect2) -> void:
	var now := roundi(_trading().standing_now())
	var then := roundi(_trading().standing_after())
	var words := str(now) if now == then else "%d > %d" % [now, then]
	_write(Vector2(heap.end.x - Words.width(words), heap.position.y - 4.0), words, INK if now == then else (GOOD if then > now else PhonePage.BAD))


## What changes when it goes to the other side.
func _write_worth(item: Item, frame: Rect2) -> void:
	var words := _trading().tag_of(item)
	if words:
		draw_rect(Rect2(frame.position + Vector2.ONE, Vector2(Words.width(words) + 3.0, 11)), Color(FILL, 0.85))
		_write(frame.position + Vector2(2, 10), words, GOOD if words.begins_with("+") else PhonePage.BAD)


## A dark backing with a name.
func _panel(frame: Rect2, title: String) -> void:
	draw_rect(frame.grow_individual(4, 15, 4, 4), BACK)
	_write(frame.position + Vector2(0, -4), title, DIM)


## A thin line to where a panel belongs, below all panels. Without `belongs` there is none.
func _tie(frame: Rect2, belongs: Vector2) -> void:
	if belongs == Vector2.INF:
		return
	var from := _body(belongs).floor()
	var right := from.x < frame.position.x
	var edge := Vector2(frame.position.x - 4.0 if right else frame.end.x + 4.0, clampf(from.y, frame.position.y, frame.end.y))
	if from.x > frame.position.x and from.x < frame.end.x:
		return
	var line := Color(INK, 0.4)
	var turn := floorf(lerpf(from.x, edge.x, 0.6))
	draw_rect(Rect2(minf(from.x, turn), from.y, absf(turn - from.x) + 1.0, 1), line)
	draw_rect(Rect2(turn, minf(from.y, edge.y), 1, absf(edge.y - from.y) + 1.0), line)
	draw_rect(Rect2(minf(turn, edge.x), edge.y, absf(edge.x - turn), 1), line)
	draw_rect(Rect2(from - Vector2.ONE, Vector2(3, 3)), Color(INK, 0.8))


func _draw_needs(at: Vector2) -> void:
	# Wider while there is something to say, towards the survivor.
	var wide := WORDS if Needs.ALL.keys().any(func(id: String) -> bool: return needs.words(id) != "") else SMALL
	if _side < 0.0:
		at.x -= wide - SMALL
	draw_rect(Rect2(at, Vector2(wide, Needs.ALL.size() * NEED)).grow_individual(4, 4, 4, 0), FILL)
	for id: String in Needs.ALL:
		var level: float = needs.levels[id]
		var words := needs.words(id)
		StatusIcons.draw_level(self, id, at, 1.0, 1.0)
		if words != "":
			_write(at + Vector2(17, 7), words, Color("d08a72") if needs.stage(id) == 3 else INK)
		StatusIcons.draw_bar(self, id, at + Vector2(17, 9 if words != "" else 5), wide - 17.0, level)
		at.y += NEED


func _say(at: Vector2, words: String, color: Color) -> void:
	var most := BOX if not page and not _only_carried else _size.x - 12.0
	var size := FONT.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, most, 10)
	at.x = clampf(at.x, 6.0, maxf(6.0, _size.x - size.x - 6.0))
	draw_rect(Rect2(at + Vector2(-4, -11), Vector2(maxf(size.x, most if size.y > 15.0 else 0.0) + 8.0, size.y + 4.0)), Color(BACK, 0.92))
	draw_multiline_string(FONT, at, words, HORIZONTAL_ALIGNMENT_LEFT, most, 10, -1, color)


## The card hangs where the carried things are, so the survivor and the room stay in view.
func _draw_closer(item: Item) -> void:
	draw_closer(self, item, Vector2(floorf(_large_x) - 4.0, _top - 15.0), get_parent() as Game)


## Something held up close, on any screen.
static func draw_closer(on: CanvasItem, item: Item, at_corner: Vector2, game: Game) -> void:
	var card := Rect2(at_corner, CLOSER)
	on.draw_rect(card, Color("0e0f13"))
	on.draw_rect(card, LINE, false, 1.0)
	if item.id == "other_id": # now it is read
		Names.learn(game, item.room)
	if item.id in ["id_card", "other_id", "military_id"]:
		IdCard.draw_on(on, card.position + Vector2((card.size.x - IdCard.SIZE.x * 2.0) / 2.0, 6), 2.0, 1.0, Residents.called(item.room) if item.id == "other_id" else {}, item.id == "military_id")
		_write_on(on, card.position + Vector2(8, 142), item.note(), DIM)
		_write_on(on, card.position + Vector2(card.size.x - 72.0, 142), "Click to close.", LINE)
		return
	var icon := item.icon()
	var large := icon.get_size() * 2.0
	on.draw_texture_rect(icon, Rect2((card.position + Vector2(48, 75) - large / 2.0).floor(), large), false)
	var at := card.position + Vector2(98, 20)
	_write_on(on, at, item.title(), INK)
	at.y += 18.0
	var lines := item.details()
	if item.id == "watch":
		var clock := game.clock
		lines.append("It says %02d:%02d." % [int(clock.hour), int(fmod(clock.hour, 1.0) * 60.0)])
	for line in lines:
		on.draw_multiline_string(FONT, at, line, HORIZONTAL_ALIGNMENT_LEFT, 130, 10, -1, DIM)
		at.y += FONT.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, 130, 10).y + 5.0
	if item.charge >= 0.0:
		on.draw_rect(Rect2(at.x, at.y - 6.0, 120, 8), LINE, false, 1.0)
		on.draw_rect(Rect2(at.x + 2.0, at.y - 4.0, roundf(116.0 * item.charge), 4), GOOD if item.charge > 0.2 else Color("b0563f"))
	_write_on(on, card.position + Vector2(98, 142), "Click to close.", LINE)


## The cells and the pieces they belong to, and a bar beside a list that goes on above or below.
func _draw_grid(panel: Dictionary, held: Item) -> void:
	var corner: Vector2 = panel.frame.position
	var takes: bool = held != null and inventory.room_for(held, panel.place) >= 0
	for block: Rect2i in panel.shape.blocks:
		var area := Rect2(corner + Vector2(block.position.x, block.position.y - panel.hidden) * STEP, Vector2(block.size) * STEP).intersection(panel.frame)
		draw_rect(area, Color(1, 1, 1, 0.03))
		for x in range(1, int(area.size.x / STEP)):
			draw_rect(Rect2(area.position.x + x * STEP - 0.5, area.position.y, 1, area.size.y), Color(LINE, 0.28))
		for y in range(1, int(area.size.y / STEP)):
			draw_rect(Rect2(area.position.x, area.position.y + y * STEP - 0.5, area.size.x, 1), Color(LINE, 0.28))
		draw_rect(area.grow(-0.5), Color(GOOD, 0.7) if takes else Color(LINE, 0.8), false, 1.0)
	if panel.has("rows") and panel.rows * STEP > panel.frame.size.y:
		var share: float = panel.frame.size.y / (panel.rows * STEP)
		draw_rect(Rect2(panel.frame.end.x + 1.0, corner.y, 2, panel.frame.size.y), Color(LINE, 0.6))
		draw_rect(Rect2(panel.frame.end.x + 1.0, corner.y + panel.hidden * STEP * share, 2, panel.frame.size.y * share), DIM)


## As large as its cells allow, without the empty edges of the picture.
func _picture(item: Item, box: Rect2, is_turned := item.turned) -> void:
	var icon := item.icon()
	if not _edges.has(icon):
		_edges[icon] = Rect2(icon.get_image().get_used_rect())
	var used: Rect2 = _edges[icon]
	var room := box.size - Vector2(4, 4)
	if is_turned:
		room = Vector2(room.y, room.x)
	var size := used.size * minf(LARGER, minf(room.x / used.size.x, room.y / used.size.y))
	var middle := box.get_center()
	draw_set_transform(_origin + middle * _scale, -PI / 2.0 if is_turned else 0.0, Vector2.ONE * _scale)
	draw_texture_rect_region(icon, Rect2(-size / 2.0, size), used)
	draw_set_transform(_origin, 0.0, Vector2.ONE * _scale)
	var many := item.inside.size() - item.inside.count(null) if item.id == "wallet" else item.count
	var words := str(many) if many > 1 else ""
	var ink := INK
	if MagazineWork.gun_of(item): # so that a full magazine can be told from an empty one
		words = "-" if item.bare else str(item.rounds)
		ink = INK if item.rounds > 0 else DIM
	if words:
		var at := box.end - Vector2(Words.width(words) + 2.0, 2.0)
		_write(at + Vector2.ONE, words, Color(0, 0, 0, 0.8))
		_write(at, words, ink)


## Only its upper part: the rest is behind the leather.
func _draw_in_wallet(item: Item, frame: Rect2) -> void:
	var icon := item.icon()
	var wide := icon.get_size()
	var seen := Vector2(wide.x, minf(wide.y, frame.size.y - 5.0))
	draw_texture_rect_region(icon, Rect2(Vector2(floorf(frame.get_center().x - wide.x / 2.0), frame.end.y - 4.0 - seen.y), seen), Rect2(Vector2.ZERO, seen))
	draw_rect(Rect2(frame.position.x + 1.0, frame.end.y - 4.0, frame.size.x - 2.0, 3), LEATHER)
	draw_rect(Rect2(frame.position.x + 1.0, frame.end.y - 4.0, frame.size.x - 2.0, 1), LEATHER.lightened(0.25))


static func _write_on(on: CanvasItem, at: Vector2, words: String, color: Color) -> void:
	on.draw_string(FONT, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)


func _write(at: Vector2, words: String, color: Color) -> void:
	draw_string(FONT, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)
