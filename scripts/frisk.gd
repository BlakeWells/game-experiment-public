class_name Frisk
extends RefCounted
## Going through the pockets of somebody who has their hands up or lies on the ground (`game.frisk`), see Gunpoint and Shouts. What they carry lies beside my
## own things in BagScreen, like in a drawer. They hold still for as long as I look, and hate me for it afterwards. Something
## that only wears a face offers the same, or a missing line would give it away. Nothing is in its pockets, and it does not
## like to be touched.

## Further away than this it is over.
const APART := 90.0
const SPOTS := 8

## Whom I search, or null.
var with: Person
var wares: Stash
## Theirs, as they had it when I began: [{item, code}].
var _theirs := []
var _game: Game


func _init(game: Game) -> void:
	_game = game


func can_search(one: Person) -> bool:
	return with == null and one.is_shown() and (_game.alife.gunpoint.has_hands_up(one) or _game.alife.shouts.has_down(one)) and not one.is_talking()


func begin(one: Person) -> void:
	if not can_search(one) or not CloseUp.can_open(_game) or _game.bag_screen.visible:
		return
	if one is Convert:
		_game.say("Their pockets are empty. And their skin is so cold.")
		one.open_up()
		return
	with = one
	_theirs.clear()
	wares = Stash.new()
	wares.what = "%s's pockets" % one.called if Names.knows(one) else "Their pockets"
	wares.reach = 0.0
	wares.visible = false
	wares._filled = true
	wares.set_meta("seen", true)
	_game.bag_screen.add_child(wares)
	for code: String in (one as Civilian).pack.slice(0, SPOTS):
		var item := Item.new(code)
		wares.items[_theirs.size()] = item
		_theirs.append({item = item, code = code})
	_follow()
	_game.sounds.play_from(one.place, "cloth", _game, one.x, 0.3)
	one.say(CopTalk.theirs(CivilianTalk.FRISKED.pick_random(), one, one._game), "", 0.0)
	_game.bag_screen.open(wares)
	if not _game.bag_screen.visible:
		_forget()


## Every frame: whoever has to go, goes.
func update() -> void:
	if with == null:
		return
	if not is_instance_valid(with) or not with.is_shown() or not with.is_fit() or with.is_in_fight() or with.distance_from(_game.survivor.world_x) > APART:
		_game.bag_screen.close()
		return
	_follow()


func _follow() -> void:
	wares.global_position = Vector2(with.x, _game.survivor.position.y)


## BagScreen has closed. What is not in there any more is mine, and what I put in is theirs.
func finish() -> void:
	if with == null:
		return
	var one := with as Civilian
	if is_instance_valid(one):
		var took := false
		for was: Dictionary in _theirs:
			var left: Item = was.item if was.item in wares.items else null
			if left == null or left.code() != Item.new(was.code).code():
				one.loses(was.code)
				took = true
				if left:
					one.gets(left.code())
		for item: Item in wares.items:
			if item and not _theirs.any(func(was: Dictionary) -> bool: return was.item == item):
				one.is_given(item)
		_game.alife.gunpoint.is_searched(one, took)
	_forget()


func _forget() -> void:
	with = null
	_theirs.clear()
	wares.queue_free()
	wares = null
