class_name Barter
extends RefCounted
## People who trade with each other (`game.alife.barter`), with the prices of Trading. When two stand together and have
## time, each looks at what the other one can spare. They trade when both of them have more of what they need afterwards.
## Whoever needs something badly and has nothing to give for it can still get it from somebody who thinks well of them:
## then it is paid with that, as it is for the survivor.
##
## Nobody knows from afar what another one carries. Whoever runs short goes and asks (the deed "swap"), and may ask in vain.

## Seconds from the first word until the things change hands.
const TAKES := 5.5
## Hours until the same two trade again, and until they look again after there was nothing.
const AGAIN := 8.0
const LOOKS_AGAIN := 0.5
## What somebody gets has to be worth so many times what they give, to a stranger and to somebody they like.
const GAIN := 1.12
const GAIN_FRIEND := 1.0
## Somebody without any food or water at all wants it so much more. What they have no use for is only good for trading.
const NONE_LEFT := 1.3
const NO_USE := 0.5
## Only what they can spare is up for a trade, so it is worth less to them than to whoever lacks it.
const SPARE := 0.75
## At this level or below somebody without food or water asks for it as a favor.
const BEGINS_TO_ASK := 0.7
const HURT := 0.7
## What soldiers can use, besides what Supplies counts.
const SOLDIERS_WANT := ["cigarettes", "batteries", "painkillers"]

## Trades that are being talked about: {one, other, deal, left}.
var going := []
var _next := {}
var _game: Game


func _init(game: Game) -> void:
	_game = game


# --- when -------------------------------------------------------------------------------------------------------------

## People of one band share anyway, robbers take, and nobody trades with somebody they cannot stand.
func may_trade(one: Soldier, other: Soldier) -> bool:
	if one == other or one is not Folk and other is not Folk or one.mind == null or other.mind == null or one.faction == other.faction and one.faction == "police":
		return false
	for pair: Array in [[one, other], [other, one]]:
		var who: Soldier = pair[0]
		if not who.is_fit_to_trade_with_others() or _game.alife.is_hostile(who, pair[1]) or who.mind.opinions.of(pair[1].id_of()) <= Opinions.DISLIKES:
			return false
	return not (one is Folk and other is Folk and _game.alife.band_of(one) == _game.alife.band_of(other))


func is_due(one: Soldier, other: Soldier) -> bool:
	return _game.traces.now() >= _next.get(_key(one, other), -INF)


static func _key(one: Soldier, other: Soldier) -> String:
	var ids := [one.id_of(), other.id_of()]
	ids.sort()
	return "%s %s" % ids


## Both stand there and have time. True when they begin to trade.
func meet(one: Soldier, other: Soldier) -> bool:
	if not is_due(one, other) or not may_trade(one, other) or is_at_it(one) or is_at_it(other):
		return false
	var found := deal(one, other)
	_next[_key(one, other)] = _game.traces.now() + (AGAIN if found else LOOKS_AGAIN)
	if found.is_empty():
		return false
	# Whoever gets the favor asks for it.
	var first := other if found.owes == "other" else one
	var second := one if first == other else other
	_game.alife.social.begin(first, second, TradeTalk.between(first, second, found.gives if first == one else found.gets, found.gets if first == one else found.gives, found.owes != ""))
	going.append({one = one, other = other, deal = found, left = TAKES})
	return true


func is_at_it(one: Soldier) -> bool:
	return going.any(func(it: Dictionary) -> bool: return one in [it.one, it.other])


## The same while nobody could see it.
func at_once(one: Soldier, other: Soldier) -> void:
	if not is_due(one, other) or not may_trade(one, other):
		return
	var found := deal(one, other)
	_next[_key(one, other)] = _game.traces.now() + (AGAIN if found else LOOKS_AGAIN)
	if found:
		_settle(one, other, found)


## Somebody asks at the door of a flat, and whoever lives there puts it down outside. True when they agree.
func through_door(one: Civilian, other: Civilian, wanted := []) -> bool:
	if not is_due(one, other) or not may_trade(one, other):
		return false
	for what: String in ["food", "water"]:
		other.living().takes_out(other, what, maxi(0, 3 - other.owns(what)))
	var found := deal(one, other, wanted)
	if found.is_empty(): # then at least something else
		found = deal(one, other)
	_next[_key(one, other)] = _game.traces.now() + (AGAIN if found else LOOKS_AGAIN)
	if found.is_empty() or not _settle(one, other, found):
		return false
	_game.speech.exchange(TradeTalk.between(one, other, found.gives, found.gets, found.owes != "") if found.owes != "other" else TradeTalk.between(other, one, found.gets, found.gives, true))
	return true


## Every frame. Whoever is disturbed keeps their things.
func run(delta: float) -> void:
	for it: Dictionary in going.duplicate():
		if not is_instance_valid(it.one) or not is_instance_valid(it.other) or it.one.place != it.other.place or absf(it.one.x - it.other.x) > Trading.APART or not may_trade(it.one, it.other):
			going.erase(it)
			continue
		it.left -= delta
		if it.left <= 0.0:
			going.erase(it)
			if _settle(it.one, it.other, it.deal):
				_show(it.one, it.other, it.deal)


func _show(one: Soldier, other: Soldier, what: Dictionary) -> void:
	for side: Array in [[one, other, what.gives], [other, one, what.gets]]:
		for code: String in side[2]:
			_game.alife.teams._toss(side[0], side[1], code.get_slice(":", 0), false)


## False when one of them no longer has it.
func _settle(one: Soldier, other: Soldier, what: Dictionary) -> bool:
	for side: Array in [[one, what.gives], [other, what.gets]]:
		var has: Array = side[0].to_trade()
		for code: String in side[1]:
			if not code in has:
				return false
			has.erase(code)
	for side: Array in [[one, other, what.gives], [other, one, what.gets]]:
		for code: String in side[2]:
			var item := Item.new(code)
			side[0].parts_with(code, item.count)
			side[1].is_given(item)
	if what.owes == "":
		one.mind.opinions.remember("traded", other.id_of())
		other.mind.opinions.remember("traded", one.id_of())
		return true
	var giver := one if what.owes == "other" else other
	var getter := other if giver == one else one
	var present := _game.trading.present_for(getter, what.price, giver.id_of())
	giver.mind.opinions.spend(getter.id_of(), what.price)
	getter.mind.opinions.remember("gave", giver.id_of(), "me", "", "", NAN, present)
	return true


# --- what ----------------------------------------------------------------------------------------------------------------

## The best trade for both: {gives, gets, owes, price}, ids of what `one` gives and gets. `owes` is "one" or "other" for whom
## it is a favor. {} when there is nothing in it for both of them. With `wanted`, `one` came for something of those kinds.
func deal(one: Soldier, other: Soldier, wanted := []) -> Dictionary:
	var mine := _lots(one)
	var theirs := _lots(other)
	var best := {}
	var best_gain := 0.0
	var wants_more := [_gain_for(one, other), _gain_for(other, one)]
	for my_lot: Dictionary in _priced(mine, one, other):
		for lot: Dictionary in _priced(theirs, other, one):
			if my_lot.codes.size() + lot.codes.size() > 3 or my_lot.kinds.any(func(kind: String) -> bool: return kind in lot.kinds) or wanted and not lot.kinds.any(func(kind: String) -> bool: return kind in wanted):
				continue
			var i_win: float = lot.gained - my_lot.lost * wants_more[0]
			var they_win: float = my_lot.gained - lot.lost * wants_more[1]
			if i_win > 0.0 and they_win > 0.0 and i_win + they_win > best_gain:
				best_gain = i_win + they_win
				best = {gives = my_lot.codes, gets = lot.codes, owes = "", price = 0.0}
	if best.is_empty():
		best = _favor(one, other, theirs, "one")
	if best.is_empty():
		best = _favor(other, one, mine, "other")
	return best


func _gain_for(one: Soldier, other: Soldier) -> float:
	return GAIN_FRIEND if one.mind.opinions.of(other.id_of()) >= Opinions.LIKES else GAIN


## Something they cannot do without, from somebody who thinks enough of them.
func _favor(to: Soldier, from: Soldier, lots: Array, owes: String) -> Dictionary:
	var likes := from.mind.opinions.of(to.id_of())
	if likes <= 0.0:
		return {}
	for codes: Array in lots:
		if codes.size() > 1 or not Trading.kind_of(codes[0].get_slice(":", 0)) in runs_short_of(to):
			continue
		var price := worth(from, Item.new(codes[0]), -1) * Trading.markup_at(likes)
		if price <= likes:
			return {gives = [] if owes == "one" else codes, gets = codes if owes == "one" else [], owes = owes, price = price}
	return {}


## What they need now and have none of.
func runs_short_of(one: Soldier) -> Array:
	var all := []
	for kind: String in ["food", "water"]:
		if one.owns(kind) == 0 and one.needs.levels[kind] < BEGINS_TO_ASK:
			all.append(kind)
	if one.needs.levels.health < HURT and one.owns("bandage") == 0:
		all.append("bandage")
	return all


## Every different thing that somebody can spare, and every two of them.
func _lots(one: Soldier) -> Array:
	var codes: Array = one.to_trade().filter(func(code: String) -> bool: return _game.trading.is_goods(Item.new(code)))
	var kinds := {}
	for code: String in codes:
		kinds[code] = codes.count(code)
	var each := kinds.keys()
	var all := each.map(func(code: String) -> Array: return [code])
	for i in each.size():
		for k in range(i, each.size()):
			if i != k or kinds[each[i]] > 1:
				all.append([each[i], each[k]])
	return all


## What each lot is worth to whoever loses it and to whoever gets it.
func _priced(lots: Array, from: Soldier, to: Soldier) -> Array:
	return lots.map(func(codes: Array) -> Dictionary:
		var lost := 0.0
		var gained := 0.0
		var many := {}
		var has_use := false
		for code: String in codes:
			var item := Item.new(code)
			var kind := Trading.kind_of(item.id)
			var before: int = many.get(kind, 0)
			has_use = has_use or to.has_use_for(item.id, before)
			lost += worth(from, item, -1 - before) * SPARE
			gained += worth(to, item, before)
			many[kind] = before + 1
		return {codes = codes, kinds = many.keys(), lost = lost, gained = gained if has_use else 0.0})


## Worth to them of one more, or of the last one with `more` at -1.
func worth(one: Soldier, item: Item, more: int) -> float:
	var kind := Trading.kind_of(item.id)
	var has := one.owns(kind) + more
	var by := Trading.base_worth(item) * Trading.need_of(one, kind) * Trading.share_at(has)
	if kind in ["food", "water"]:
		return by * (NONE_LEFT if has <= 0 else 1.0)
	return by if one.has_use_for(item.id, more) else by * NO_USE
