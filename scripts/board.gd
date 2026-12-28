class_name Board
extends RefCounted
## The message board of the building (`game.board`): what residents who are still alive write to each other on computers. It
## runs over the building's own wifi, and that only works while the floor with the router has power.
##
## Nobody writes what they do not know. What somebody saw, heard, found or understood themselves is put into `mind.untold` at
## that moment (see Mind.keep_for_others), and becomes a message once they sit at a computer, see DeedsOfBoard. Whoever reads it
## has been told, no more: they learn where it was then, and a lesson counts as hearsay (Findings.HEARSAY) and as one of the
## few new things that somebody takes in on one day (Findings.TAKES_IN). All words are in BoardTalk.

## Where the router is. A map without this floor has it on its highest one.
const ROUTER := 26
## What is worth telling, the most urgent first. "learned:..." is a lesson, see Mind.LESSONS.
const TELLS := ["face", "hive", "it", "death", "water", "learned", "shots", "soldiers", "way", "tracks", "body", "drips", "alive", "door"]
## Whoever has one of these to tell does not wait for a quiet hour.
const URGENT := ["face", "hive", "it", "death"]
## Hours in which somebody whom they saw is worth a word, and until they write of the same one again.
const SEEN := 8.0
## What is one event on a whole floor, not only in one hall.
const BY_FLOOR := ["tracks", "shots"]
const AGAIN_OF := 20.0
## Hours until something is too old to be written, and in which the same thing in the same place is one event.
const OLD := 24.0
const SAME := 3.0
## Hours in which they still know when they saw it for themselves, to answer somebody who did too.
const LATELY := 6.0
const AT_ONCE := 2
const ANSWERS := 0.6
const MOST := 120
const MOST_REPLIES := 6

## The oldest first: {n, by, called, room, at, what, who, place, x, was, title, text, replies}. `at` is when it was written,
## `was` when it happened, both in hours. A reply is {by, called, at, text}.
var posts: Array = []
## By id of a resident, and "player": by number of a message, how many words of it they have read (1 and its replies).
var read := {}
## The hour in which the wifi came or went. Below 0 it never did.
var changed_at := -1.0
## While hours pass at once: how many are still to come.
var behind := 0.0
var _was_online := false
var _next := 1
var _game: Game


func _init(game: Game) -> void:
	_game = game


func is_online() -> bool:
	var live := _game.building.live
	return live.get(router_floor(), false)


func router_floor() -> int:
	var live := _game.building.live
	return ROUTER if live.has(ROUTER) or live.is_empty() else int(live.keys().max())


func now() -> float:
	return _game.traces.now() - behind


## Every frame: remembers when the wifi came and went.
func run() -> void:
	if is_online() != _was_online:
		_was_online = not _was_online
		changed_at = now()


static func is_news(what: String) -> bool:
	return what.get_slice(":", 0) in TELLS


## Whether two places are the same as far as such news go.
func is_same_spot(what: String, one: String, other: String) -> bool:
	return one == other or what == "water" or what in BY_FLOOR and _game.building.floor_of(one) == _game.building.floor_of(other)


# --- reading it -------------------------------------------------------------------------------------------------------

func unread(id: String) -> Array:
	var had: Dictionary = read.get(id, {})
	return posts.filter(func(post: Dictionary) -> bool: return post.by != id and had.get(post.n, 0) == 0 or had.get(post.n, 1) < 1 + post.replies.size())


func has_read(id: String, post: Dictionary) -> void:
	read.get_or_add(id, {})[post.n] = 1 + post.replies.size()


## The survivor opens one. What others have understood they know from hearsay then, as if it had been said to them.
func player_reads(post: Dictionary) -> void:
	has_read("player", post)
	if post.what.begins_with("learned:"):
		_game.findings._be_told(post.what.trim_prefix("learned:"), post.called)
	elif post.what == "hive":
		_game.findings.hears_of_hive(post.place, post.called, post.was)


## Somebody reads all that is new to them. What is too much for one day they leave for the next.
func reads(one: Civilian) -> void:
	for post: Dictionary in unread(one.id_of()):
		if post.by == one.id_of() or _takes_in(one, post):
			has_read(one.id_of(), post)


## False when their head is full.
func _takes_in(one: Civilian, post: Dictionary) -> bool:
	var mind := one.mind
	if mind.opinions.of(post.by) <= Opinions.DISLIKES:
		return true
	var news := false
	if post.what == "it":
		var known := mind.senses.last_known(Mind.IT)
		if not mind.senses.has(Mind.IT) and (known.is_empty() or post.was > known.at + 0.02):
			mind.senses.notice(Mind.IT, post.place, post.x, "told")
			mind.senses.knows[Mind.IT].at = post.was # it is as old as it was
			news = true
	elif post.what == "death":
		mind.deaths.hears(post.get("death", {}))
	elif post.what == "hive":
		news = mind.hive.is_told(post.place, post.x, post.was, post.by)
	elif post.what == "face" and not mind.knows_face(post.who):
		mind.found["face:" + post.who] = _game.traces.now()
		news = true
	elif post.what.begins_with("learned:"):
		var lesson: String = post.what.trim_prefix("learned:")
		if not mind.knows_that(lesson):
			if not _game.findings._has_room(one):
				return false
			mind.lessons[lesson] = Findings.HEARSAY
			_game.findings._count(one)
			news = true
	elif post.what.begins_with("way:") and _game.alife.person(post.by):
		var way: String = post.what.trim_prefix("way:")
		news = mind.hears_of(way, Escape.trust(_game.alife.person(post.by), one, way), "told", post.by, Police.post() if way == "police" else "")
	if news:
		mind.opinions.remember("taught" if post.what.begins_with("learned:") else "warned", post.by, "me", "", "board %d %s" % [post.n, one.id_of()])
	return true


# --- writing on it ------------------------------------------------------------------------------------------------------

## What somebody has to tell that is not too old, the most urgent first. Robbers keep to themselves.
func to_tell(one: Civilian) -> Array:
	if one.is_robber():
		return []
	one.mind.untold = one.mind.untold.filter(func(it: Dictionary) -> bool: return now() - it.at < OLD)
	var all := one.mind.untold + _people(one)
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var first := TELLS.find(a.what.get_slice(":", 0))
		var second := TELLS.find(b.what.get_slice(":", 0))
		return first < second or first == second and a.at > b.at)
	return all


## Soldiers and people who are alive, whom they saw themselves. Those they live with are no news.
func _people(one: Civilian) -> Array:
	var all := []
	var told: Dictionary = one.memory.get("wrote_of", {})
	for known: Dictionary in one.mind.news():
		if known.how != "saw" or now() - known.at > SEEN or _game.alife.is_one_of_theirs(one, known.who):
			continue
		var who := _game.alife.who_is(known.who)
		var what := "soldiers" if who is Soldier and not who is Folk else "alive" if who is Civilian or who is Survivor else ""
		var name_of: String = known.who if what == "alive" else what
		if what and now() - told.get(name_of, -INF) > AGAIN_OF and not all.any(func(it: Dictionary) -> bool: return it.what == what):
			all.append({what = what, who = known.who if what == "alive" else "", place = known.place, x = known.x, at = known.at})
	return all


func is_urgent(one: Civilian) -> bool:
	return to_tell(one).any(func(it: Dictionary) -> bool: return it.what in URGENT)


## They have never written anything here.
func is_new_here(one: Civilian) -> bool:
	return not one.is_robber() and not one.memory.get("on_board", false)


## Somebody sits at a computer: they read, answer somebody, and write what they have to tell.
func visit(one: Civilian) -> void:
	if not is_online():
		return
	var mine: Dictionary = one.mind.senses.last_known(Mind.IT) # before others tell them
	var knew := one.mind.lessons.keys().filter(one.mind.knows_that)
	var new := unread(one.id_of())
	reads(one)
	new = new.filter(func(post: Dictionary) -> bool: return read.get(one.id_of(), {}).has(post.n)) # without what was too much for today
	if one.is_robber():
		return
	var wrote := 0
	for it: Dictionary in to_tell(one):
		if wrote >= AT_ONCE:
			break
		one.mind.untold.erase(it)
		if it.what in ["soldiers", "alive"]:
			one.memory.get_or_add("wrote_of", {})[it.who if it.who else it.what] = now()
		var same := _same(it)
		if same:
			if same.by != one.id_of() and not it.what.begins_with("learned:"):
				reply(one, same, BoardTalk.confirms(self, it))
				wrote += 1
			continue
		_write(one, it)
		wrote += 1
	if wrote == 0 and is_new_here(one) and new.is_empty():
		_write(one, {what = "hello", who = "", place = one.place, x = one.x, at = now()})
	elif wrote < AT_ONCE and (is_new_here(one) or randf() < ANSWERS):
		new = new.filter(func(post: Dictionary) -> bool: return post.by != one.id_of() and now() - post.at < OLD and post.replies.size() < MOST_REPLIES and not post.replies.any(func(other: Dictionary) -> bool: return other.by == one.id_of()))
		if new:
			reply(one, new.back(), BoardTalk.answers(self, one, new.back(), mine if mine and now() - mine.at < LATELY and mine.how != "told" else {}, knew))
	one.memory.on_board = true


## The message about the same event, whoever wrote it, or {}. A lesson is only written down once.
func _same(it: Dictionary) -> Dictionary:
	for i in range(posts.size() - 1, -1, -1):
		var post: Dictionary = posts[i]
		if post.what == it.what and (it.what.begins_with("learned:") or it.what.begins_with("way:") or it.what == "water" or post.who == it.who and (it.what in ["face", "alive"] and now() - post.at < AGAIN_OF or is_same_spot(it.what, post.place, it.place) and absf(post.was - it.at) < SAME)):
			return post
	return {}


func _write(one: Civilian, it: Dictionary) -> void:
	var words := BoardTalk.message(self, one, it)
	if it.what == "alive" and BoardTalk.name_of(_game, it.who, one) == BoardTalk.SOMEBODY: # nobody can tell who that was
		it.who = ""
	posts.append({n = _next, by = one.id_of(), called = one.called, room = BoardTalk.room_of(one), at = now(), what = it.what, who = it.who, place = it.place, x = it.x, was = it.at, title = words[0], text = words[1], replies = [], death = it.get("death", {})})
	_next += 1
	has_read(one.id_of(), posts.back())
	while posts.size() > MOST:
		var gone: Dictionary = posts.pop_front()
		for id: String in read:
			read[id].erase(gone.n)


func reply(one: Civilian, post: Dictionary, text: String) -> void:
	if text == "":
		return
	post.replies.append({by = one.id_of(), called = one.called, at = now(), text = text})
	has_read(one.id_of(), post)


## The one with the newest words first.
func newest() -> Array:
	var all := posts.duplicate()
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return last_words(a) > last_words(b) or last_words(a) == last_words(b) and a.n > b.n)
	return all


static func last_words(post: Dictionary) -> float:
	return post.replies.back().at if post.replies else post.at


# --- keeping it ---------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {posts = posts.duplicate(true), read = read.duplicate(true), changed_at = changed_at, was_online = _was_online, next = _next}


func from_save(kept: Dictionary) -> void:
	posts = kept.get("posts", []).duplicate(true)
	read = kept.get("read", {}).duplicate(true)
	changed_at = kept.get("changed_at", -1.0)
	_was_online = kept.get("was_online", false)
	_next = kept.get("next", 1)
