class_name Inventory
extends RefCounted
## What the survivor wears and carries. Every place an item can be is a list and a number in it,
## so moving something is always `move(from, index, to, index)`. Pockets, pouches and bags are grids: the number is the
## cell of its upper left corner, see Packing. Use `take` for whatever is found, it looks for room.

signal clothes_changed

const POCKETS := "pockets"
const HANDS := "hands"
const BAG := "bag"
const WORN := "worn"
const WALLET := "wallet"
const POUCH := "pouch"
## Four pockets of two cells each. A gun with a strap hangs behind them in the same list, and after that comes what
## hangs from a belt, so all of it is just as quick.
const OWN_POCKETS := 4
const SLING := 8
const LOOPS := 9
## Where a glowstick hangs, the one thing that goes on over a whole outfit as well.
const CLIP := 10
const DIGS := 0.9

## One entry for each of Item.SLOTS.
var worn: Array = []
var hands: Array = [null, null]
## Something big is in both hands.
var hands_full := false
## The cells of the four pockets, the sling and the loops of a belt.
var pockets: Array = []:
	set(list):
		pockets = list
		var room := LOOPS + (int(Item.ALL[_belt.id].loops) if _belt else 0)
		if pockets.size() < room:
			pockets.resize(room)
var _belt: Item


func _init(clothes: Array = []) -> void:
	worn.resize(Item.SLOTS.size())
	pockets.resize(LOOPS)
	for id: String in clothes:
		var item := Item.new(id)
		worn[Item.SLOTS.find(item.slot())] = item
	fasten()


## Call when what is worn was changed by hand: a belt brings its loops, and takes along what hangs there when it comes off.
func fasten() -> void:
	var belt: Item = worn[Item.SLOTS.find("belt")]
	if belt == _belt:
		return
	if _belt:
		_belt.inside = pockets.slice(LOOPS)
	pockets.resize(LOOPS)
	if belt:
		pockets.append_array(belt.inside)
		belt.inside = []
		pockets.resize(LOOPS + int(Item.ALL[belt.id].loops))
	_belt = belt


## Seconds until something is out of the bag. Pockets, belts and the pouches of a uniform are at hand.
func digs_for(place: Array) -> float:
	if outfit():
		return 0.0
	return DIGS if is_same(place, in_bag()) or in_bag().any(func(item: Item) -> bool: return item != null and item.id == WALLET and is_same(place, item.inside)) else 0.0


## Every list that something carried can be in: the hands, the pockets, the pouches of what is worn, the bag and what is
## in a wallet in one of those.
func places() -> Array:
	return _with_wallets(_open_places())


func _open_places() -> Array:
	return [hands, pockets] + pouches() + [in_bag()]


## The lists of everything worn that has room in it, but for the bag. All of it is as quick as a pocket.
func pouches() -> Array:
	return pouched().map(func(item: Item) -> Array: return item.inside)


## The clothes with room in them, the vest or jacket first.
func pouched() -> Array:
	if outfit(): # its pouches are the bag
		return []
	var all := []
	for slot: String in ["jacket", "trousers", "top"]:
		var item: Item = worn[Item.SLOTS.find(slot)]
		if item and Packing.ROOM.has(item.id):
			var room := Packing.places(Packing.shape_of(item.id))
			if item.inside.size() < room:
				item.inside.resize(room)
			all.append(item)
	return all


## How the cells of a list lie, see Packing. Empty for hooks: the hands, what is worn, the wallet, and whatever nobody
## has looked into yet.
func shape_of(place: Array) -> Dictionary:
	if is_same(place, pockets):
		return Packing.POCKETS
	if is_same(place, hands) or is_same(place, worn):
		return {}
	for item: Item in pouched():
		if is_same(place, item.inside):
			return Packing.shape_of(item.id)
	var bag := wearing("bag")
	if bag and is_same(place, bag.inside):
		return Packing.shape_of(bag.id, Stats.bag_room())
	return Packing.box(place.size() / Packing.WIDE) if Packing.is_grid(place) else {}


## The part of a list that is a grid. Sling and loops are hooks.
func _is_hook(place: Array, i: int) -> bool:
	return is_same(place, pockets) and i >= SLING


## Everything carried that lies across something else gets a place of its own: other code writes wherever there is a
## null. Returns what has no room.
func settle() -> Array:
	var over := []
	var loops := pockets.slice(SLING)
	pockets.resize(SLING)
	for i in SLING:
		if pockets[i] and Item.ALL[pockets[i].id].has("straps"):
			over.append(pockets[i])
			pockets[i] = null
	over += Packing.settle(pockets, Packing.POCKETS)
	pockets.append_array(loops)
	for item: Item in pouched():
		over += Packing.settle(item.inside, Packing.shape_of(item.id))
	var bag := wearing("bag")
	if bag:
		over += Packing.settle(in_bag(), Packing.shape_of(bag.id, Stats.bag_room()))
	return over.filter(func(item: Item) -> bool: return not take([item], 0, true))


## After something grew or shrank where it is, such as a pistol with a silencer: it moves to where it fits. False when
## there is no room, and then it stays where it was.
func refit(item: Item) -> bool:
	for place: Array in _open_places():
		var i := place.find(item)
		if i < 0:
			continue
		if fits(item, place, i):
			return true
		place[i] = null
		if take([item], 0, true):
			return true
		place[i] = item
		return false
	return true


static func _with_wallets(of: Array) -> Array:
	for i in of.size():
		for item: Item in of[i]:
			if item and item.id == WALLET:
				of.append(item.inside)
	return of


## The wallet that is carried, or null.
func wallet() -> Item:
	return find(WALLET)


func _is_in_wallet(place: Array) -> bool:
	return _in_wallets().any(func(inside: Array) -> bool: return is_same(inside, place))


func _in_wallets() -> Array:
	return places().slice(_open_places().size())


## All cards that are carried loose go into the wallet. Without one the first of them makes room for a new one.
func gather_cards() -> void:
	var mine := wallet()
	if mine == null:
		mine = Item.new(WALLET)
		var first := _first_card()
		if first:
			mine.inside[0] = first[0][first[1]]
			first[0][first[1]] = mine
		elif not take([mine], 0):
			return
	var next := _first_card()
	while next and take_card(next[0], next[1]):
		next = _first_card()


func _first_card() -> Array:
	for place: Array in _open_places():
		for i in place.size():
			if place[i] and place[i].id in Item.CARDS:
				return [place, i]
	return []


## Into the wallet. False when it is no card, or there is no wallet with room.
func take_card(from: Array, i: int) -> bool:
	if from[i] == null or not from[i].id in Item.CARDS:
		return false
	for inside: Array in _in_wallets():
		var free := inside.find(null)
		if free >= 0 and not is_same(inside, from) and move(from, i, inside, free):
			return true
	return false


## With a whole outfit on that is what is worn everywhere: its boots, its mask, its lamp.
func wearing(slot: String) -> Item:
	var all := outfit() if slot != "clip" else null
	return all if all else worn[Item.SLOTS.find(slot)]


## The one thing that covers the whole body, or null.
func outfit() -> Item:
	var top: Item = worn[0]
	return top if top and top.is_outfit() else null


## What is worn and has whole plates in it, or null.
func plates() -> Item:
	for item: Item in worn:
		if item and item.has_plates() and not item.is_broken:
			return item
	return null


func break_plates() -> void:
	var item := plates()
	if item:
		item.is_broken = true
		clothes_changed.emit()


## Into a whole outfit that lies in `from`. Everything else comes off first, and what was in the bag moves over as far as
## there is room. Returns what is left over, for the floor.
func change_into(from: Array, i: int) -> Array:
	var all: Item = from[i]
	from[i] = null
	var clipped: Item = worn[CLIP]
	var off := worn.filter(func(item: Item) -> bool: return item != null and item != clipped)
	var was := in_bag()
	worn.fill(null)
	worn[0] = all
	worn[CLIP] = clipped
	fasten()
	var room := in_bag()
	for k in was.size():
		if was[k] and not is_same(was, room):
			_put_away(was, k, room)
	for item: Item in off: # and what was in the pouches, as far as it goes
		if item.slot() != "bag" and item.slot() != "belt":
			for k in item.inside.size():
				if item.inside[k]:
					_put_away(item.inside, k, room)
	var left := off.filter(func(item: Item) -> bool: return item.size() != Item.Size.SMALL or not _put_away([item], 0, pockets))
	clothes_changed.emit()
	return left


## The places in the bag, or an empty list without a bag.
func in_bag() -> Array:
	var bag := wearing("bag")
	if bag == null:
		return []
	var room := Packing.places(Packing.shape_of(bag.id, Stats.bag_room())) # strong people pack more into it
	if bag.inside.size() < room:
		bag.inside.resize(room)
	return bag.inside


func list(place: String) -> Array:
	match place:
		WORN: return worn
		HANDS: return hands
		POCKETS: return pockets
		WALLET: return wallet().inside if wallet() else []
	return in_bag()


## Whether `item` may be put in that spot at all, as it is or turned. `but` is what makes room for it there.
func fits(item: Item, target: Array, index: int, but: Array = []) -> bool:
	if item == null:
		return true
	if hands_full and is_same(target, hands):
		return false
	if is_same(target, hands):
		var beside: Item = hands[1 - index]
		return beside == null or beside == item or not (beside.takes_both_hands() or item.takes_both_hands())
	if item.takes_both_hands() and _is_mine(target):
		return false
	if is_same(target, worn):
		if outfit() and outfit() != item and index != CLIP or item.is_outfit(): # that takes a while: see change_into
			return item == worn[index]
		return item.slot() == Item.SLOTS[index]
	if _is_in_wallet(target):
		return item.id in Item.CARDS
	if is_same(target, item.inside):
		return false
	if is_same(target, pockets) and index >= LOOPS:
		return item.size() != Item.Size.BAG and item.slot() != "belt" and not Item.ALL[item.id].has("straps")
	if is_same(target, pockets) and index == SLING:
		return Item.ALL[item.id].has("straps")
	if item.size() == Item.Size.BAG and _is_mine(target):
		return false
	var shape := shape_of(target)
	return shape.is_empty() or Packing.fits_at(item, target, shape, index, but) > 0


## Whether a list is one of those that go along with the survivor.
func _is_mine(place: Array) -> bool:
	return _open_places().any(func(mine: Array) -> bool: return is_same(mine, place))


## Moves an item, swapping it with whatever is already there. It is turned if it only fits that way. False if one of them
## does not fit.
func move(from: Array, i: int, to: Array, k: int) -> bool:
	var item: Item = from[i]
	var other: Item = to[k]
	if item and other and item != other and item.id == other.id and Item.STACKS.has(item.id):
		var fitting := mini(item.count, Item.STACKS[item.id] - other.count)
		other.count += fitting
		item.count -= fitting
		if item.count == 0:
			from[i] = null
		return item.count == 0
	if item == null or not fits(item, to, k, [other]):
		return false
	if other and other != item: # both have to fit once they have changed places
		var turns := [item.turned, other.turned]
		from[i] = null
		to[k] = null
		_lay(item, to, k)
		if fits(other, from, i):
			_lay(other, from, i)
		elif not (shape_of(from) and _put_away([other], 0, from)):
			to[k] = other
			from[i] = item
			item.turned = turns[0]
			other.turned = turns[1]
			return false
	else:
		from[i] = null
		_lay(item, to, k)
	if is_same(from, worn) or is_same(to, worn):
		fasten()
		if not (is_same(from, worn) and i == CLIP or is_same(to, worn) and k == CLIP): # that is no part of the picture
			clothes_changed.emit()
	return true


func _lay(item: Item, to: Array, k: int) -> void:
	var shape := shape_of(to)
	if shape.is_empty() or _is_hook(to, k):
		item.turned = false
		to[k] = item
	else:
		Packing.put(item, to, [k, maxi(1, Packing.fits_at(item, to, shape, k))])


## Where there is room for it in this list, as a number, or -1.
func room_for(item: Item, place: Array) -> int:
	var shape := shape_of(place)
	if shape and not (is_same(place, pockets) and Item.ALL[item.id].has("straps")):
		if not (item.size() == Item.Size.BAG or item.takes_both_hands()) or not _is_mine(place):
			if not is_same(item.inside, place):
				var where := Packing.find_room(item, place, shape)
				if where:
					return where[0]
		if not is_same(place, pockets):
			return -1
	for k in range(SLING if is_same(place, pockets) else 0, place.size()):
		if place[k] == null and fits(item, place, k):
			return k
	return -1


func _put_away(from: Array, i: int, place: Array) -> bool:
	var k := room_for(from[i], place)
	return k >= 0 and move(from, i, place, k)


## Whether it can be grabbed in a second: in a hand, a pocket or a pouch, not in the bag.
func at_hand(id: String) -> bool:
	return _with_wallets([hands, pockets] + pouches()).any(func(place: Array) -> bool:
		return place.any(func(item: Item) -> bool: return item != null and item.id == id))


## Lets go of the first one at hand for good.
func lose(id: String) -> void:
	for place: Array in _with_wallets([hands, pockets] + pouches()):
		for i in place.size():
			if place[i] and place[i].id == id:
				_one_less(place, i)
				return


func _one_less(place: Array, i: int) -> void:
	if place[i].count > 1:
		place[i].count -= 1
	else:
		place[i] = null


## Everything in the hands, the pockets, the bag and the wallet.
func carried() -> Array:
	return places().reduce(func(all: Array, place: Array) -> Array: return all + place, []).filter(func(item: Item) -> bool: return item != null)


## Whether it is carried anywhere.
func has(id: String) -> bool:
	for place: Array in places():
		if place.any(func(item: Item) -> bool: return item != null and item.id == id):
			return true
	return false


## Whether it can lock and unlock the front door of an apartment from outside. The black card is that of 2602.
func has_card(room: String) -> bool:
	if room == "apt_2602" and has("key_card"):
		return true
	for place: Array in places():
		if place.any(func(item: Item) -> bool: return item != null and item.id == "keycard" and item.room == room):
			return true
	return false


## The first carried item with this id, worn or not. Null when there is none.
func find(id: String) -> Item:
	for place: Array in [worn] + places():
		for item: Item in place:
			if item and item.id == id:
				return item
	return null


## Puts new batteries in. The old ones are thrown away.
func change_batteries(light: Item) -> bool:
	for place: Array in places():
		for i in place.size():
			if place[i] and place[i].id == "batteries":
				place[i] = null
				light.charge = 1.0
				return true
	return false


## One use less of something that wears out. After the last one it is gone.
func wear_down(id: String) -> void:
	for place: Array in places():
		for i in place.size():
			if place[i] and place[i].id == id:
				place[i].sips -= 1
				if place[i].sips <= 0:
					place[i] = null
				return


## The spark plug that would be used now: one in the hands, or else a real one before a makeshift one. Null without any.
func spark_plug() -> Item:
	for item: Item in hands:
		if Plugs.fits(item):
			return item
	var real := find("spark_plug")
	if real == null:
		real = find("repaired_plug")
	return real if real else find("makeshift_plug")


## Takes exactly this one away, wherever it is carried.
func remove(item: Item) -> void:
	for place: Array in places():
		var i := place.find(item)
		if i >= 0:
			place[i] = null
			return


## Something else in the place of this one, or nothing.
func replace(item: Item, other: Item) -> void:
	for place: Array in places():
		var i := place.find(item)
		if i >= 0:
			place[i] = other
			return


## Uses one up. What it leaves behind, such as an empty bottle, stays in its place.
func use_up(id: String) -> void:
	for place: Array in places():
		for i in place.size():
			if place[i] and place[i].id == id:
				if place[i].count > 1:
					place[i].count -= 1
				elif place[i].sips > 1:
					place[i].sips -= 1
				elif not Item.ALL[id].get("keeps", false):
					place[i] = Item.new(Item.ALL[id].leaves) if Item.ALL[id].has("leaves") else null
				return


## Turns the first carried item with one id into another, such as an empty bottle into a full one.
func swap(id: String, into: String) -> void:
	for place: Array in places():
		for i in place.size():
			if place[i] and place[i].id == id:
				place[i] = Item.new(into)
				return


func count(id: String) -> int:
	var many := 0
	for place: Array in places():
		for item: Item in place:
			if item and item.id == id:
				many += item.count
	return many


## Every one of a kind becomes something else, such as empty bottles at a tap.
func fill_all(id: String, into: String, most := 1 << 20) -> void:
	while has(id) and most > 0:
		most -= 1
		var before := count(id)
		swap(id, into)
		if count(id) == before:
			return


## Finds the handiest free spot for something picked up: the wallet for cards, then pockets, pouches, the bag and a hand.
func take(from: Array, i: int, loose := false) -> bool:
	if not loose and take_card(from, i):
		return true
	var all := [pockets] + pouches() + [in_bag(), hands]
	if from[i] and Item.STACKS.has(from[i].id): # with others of its kind first
		for target: Array in all:
			for k in target.size():
				if from[i] and target[k] and target[k] != from[i] and target[k].id == from[i].id and move(from, i, target, k):
					return true
	if from[i] == null:
		return false
	return all.any(func(target: Array) -> bool: return not is_same(target, from) and _put_away(from, i, target))


## What the number keys mean: the four pockets, the loops of a belt and what hangs from the sling.
func quick() -> Array:
	var all := []
	for i in OWN_POCKETS:
		all.append(pockets[i] if pockets[i] else pockets[i + OWN_POCKETS])
	return all + pockets.slice(LOOPS) + ([pockets[SLING]] if pockets[SLING] else [])


## What is carried for screws, the fast one first, or "".
func driver() -> String:
	return "power_driver" if has("power_driver") else ("screwdriver" if has("screwdriver") else "")



## How much of the usual is left behind with what is worn: "print" for the soles, "touch" for hands on doors and
## furniture and "steps" for the feet. 1 is somebody in socks and a T-shirt.
func leaves(kind: String) -> float:
	var share := 1.0
	for item: Item in worn:
		if item:
			share *= float(Item.WEARS.get(item.id, {}).get(kind, 1.0))
	return share


## The share of a blow or a bullet that a whole outfit takes costs it some of itself.
func wear_out(by: float) -> void:
	if outfit():
		outfit().whole = maxf(0.2, outfit().whole - by)


## How warm it keeps, all together, in a room of so many degrees. A soldier's things can be opened where it is warm.
func warmth(room := 0.0) -> float:
	var all := 0.0
	if outfit():
		var most: float = lerpf(Needs.RIGHT_CLOTHES, Item.WEARS[outfit().id].warm, outfit().whole)
		return lerpf(most, Needs.RIGHT_CLOTHES, smoothstep(0.0, Needs.RIGHT_ROOM, room))
	for item: Item in worn:
		if item:
			all += float(Item.WEARS.get(item.id, {}).get("warm", 0.0))
	return all
