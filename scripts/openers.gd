class_name Openers
extends RefCounted
## Why somebody interrupts the survivor, and what they begin with: residents, officers and soldiers, see Greetings. Nobody does
## it without a reason, and every reason is something that this person knows, needs or was told to do:
##
## - a warning (the Mimic, a convert, bad air, a death, the survivor's own blood) or a need that kills. That is urgent.
## - a need (food, water, a wound, a promise), a job, what the survivor asked them to look for, a question that is their duty,
##   something they overheard, news they have not told anybody yet (`mind.untold`), and meeting somebody for the first time.
##
## A reason is {what, key, kind, about, again}. Once it was said it is used up for `again` hours, for the survivor and not for the
## one who said it (`Greetings.told`), so nobody else comes with the same news. The first words already say what it is.
##
## A new one: a line in `all`, its first words in `calls` and the conversation in `_node`.

## Visible on the survivor from this health down.
const HURT := 0.75
## Hunger and thirst from which on they ask, and from which on it cannot wait.
const NEEDS := 0.6
const STARVES := 0.2
## Their own wounds from here down.
const WOUNDED := 0.6
## Hours: how old a warning may be, and other news.
const WARNS := 3.0
const NEWS := 24.0
## A death from an old saved game, of which nobody noted how it happened.
const NO_IDEA := {who = "", how = "near", cause = "", by = "", side = "", why = "", after = "", place = "", at = 0.0, called = ""}
## What they think of the survivor at least, to tell them news and to talk about others.
const TELLS_FROM := -5.0
## Of the things in `mind.untold` the most telling first. The urgent ones have their own reasons.
const UNTOLD := ["way", "shots", "tracks", "learned", "water", "soldiers", "body", "drips", "alive", "door"]
## What they have to get done before anything else.
const FIRST := ["papers", "danger", "wounded", "tag_ask"]
## For the console.
const WORDS := {
	"it": "that it is close", "face": "about a convert", "gas": "about bad air", "death": "that somebody died", "hurt": "that you are bleeding", "food": "that they have no food", "water": "that they have no water",
	"wound": "that they are hurt", "tag": "about a dog tag", "promise": "about your promise", "found": "what they found for you", "job": "about a job", "back": "that somebody is back with supplies", "overheard": "about what you said", "about": "about somebody", "news": "some news", "heard": "about a noise",
	"briefing": "what to do next", "anybody": "about other residents", "seen_it": "about sightings", "meet": "who they are",
}


# --- which one ----------------------------------------------------------------------------------------------------------

## The most important one that the survivor does not know yet, or {}.
static func choose(game: Game, one: Person, only_urgent := false) -> Dictionary:
	if one.mind == null or one.mind.madness or one is Convert or one.mind.opinions.of("player") <= Opinions.DISLIKES:
		return {}
	var now := game.traces.now()
	for why: Dictionary in all(game, one):
		if (why.kind == "urgent" or not only_urgent) and now >= game.alife.greetings.told.get(why.key, -INF):
			return why
	return {}


static func use_up(game: Game, why: Dictionary) -> void:
	if why:
		game.alife.greetings.told[why.key] = game.traces.now() + why.again


static func _reason(what: String, kind: String, key: String, about := {}, again := 48.0) -> Dictionary:
	return {what = what, kind = kind, key = what + ":" + key, about = about, again = again}


## All that is true for them right now, the most important first.
static func all(game: Game, one: Person) -> Array:
	var found := _warnings(game, one)
	var id := one.id_of()
	if game.alife.briefing.is_open and CopTalk.is_boss(one) and one.is_player_police(): # on the first morning, before anything else
		if game.alife.briefing.is_ready():
			return [_reason("briefing", "urgent", "start", {}, 24.0)]
		return found
	var likes := one.mind.opinions.of("player")
	var is_resident := one is Civilian and one is not Officer
	if is_resident:
		found.append_array(_needs(game, one))
	if one is Officer and one.is_player_police() and game.alife.quartermaster.is_head(one) and game.alife.quartermaster.back:
		found.append(_reason("back", "job", game.alife.quartermaster.back.who, game.alife.quartermaster.back, 24.0))
	if one is Officer and game.alife.quartermaster.is_head(one) and game.alife.quartermaster.open == "" and game.alife.quartermaster.next():
		found.append(_reason("job", "job", game.alife.quartermaster.next(), {errand = game.alife.quartermaster.next(), floor = game.alife.quartermaster._floor_to_scout()}, 24.0))
	if not one.memory.met and one is Folk and not (one is Officer and one.is_player_police()) and not game.favors.is_roommate(one) and not game.alife.partners.has(one):
		found.append(_reason("meet", "meet", id))
	if likes >= TELLS_FROM:
		var heard := game.alife.overhears.to_bring_up(one)
		if heard:
			found.append(_reason("overheard", "news", "%s %s" % [heard.id, heard.about], heard, 12.0))
		found.append_array(_news(game, one))
	if not is_resident: # one of them asks for all of them
		if one is not Officer:
			found.append(_reason("seen_it", "duty", "army", {}, 20.0))
		if one is not Officer or not one.is_player_police():
			found.append(_reason("anybody", "duty", "police" if one is Officer else "army", {}, 40.0))
	return found


static func _warnings(game: Game, one: Person) -> Array:
	var now := game.traces.now()
	var found := []
	if one is Civilian and one.lies_to_me():
		return found
	var it := one.mind.senses.last_known(Mind.IT)
	if it and it.how != "told" and now - it.at < WARNS and one.mind.sure_of(Mind.IT) > 0.1:
		found.append(_reason("it", "urgent", str(game.building.floor_of(it.place)), it, WARNS))
	for key: String in one.mind.found:
		if key.begins_with("face:") and now - one.mind.found[key] < NEWS:
			found.append(_reason("face", "urgent", key.trim_prefix("face:"), {who = key.trim_prefix("face:")}))
	found.append_array(_deaths(game, one, true))
	for place: String in one.mind.keep_out.gas:
		var gas: Array = one.mind.keep_out.gas[place]
		if now - gas[1] < KeepOut.GAS_KEEPS and place != one.place and game.building.floor_of(place) == game.building.floor_of(one.place):
			found.append(_reason("gas", "urgent", place, {place = place, level = gas[0]}, 24.0))
	if game.needs.levels.health < HURT or game.body.is_bleeding():
		found.append(_reason("hurt", "urgent", "player", {}, 8.0))
	return found


## Who died, once from each of them. The dead of their own side are up to TagDuty: whoever had to leave one behind asks for the tag,
## and says it with that.
static func _deaths(game: Game, one: Person, urgent: bool) -> Array:
	var found := []
	var duty := game.alife.teams.duty
	var tags := game.alife.teams.tags
	var kind := "urgent" if urgent else "news"
	if one is Soldier and tags:
		var lost := duty.asks_for(one)
		if urgent and one is Folk and lost and game.alife.teams.is_on_terms(one):
			found.append(_reason("tag", "urgent", lost, {who = lost}))
		var id := duty.news_of(one)
		if id and (game.traces.now() - tags[id].at < WARNS) == urgent:
			found.append(_reason("death", kind, id, {what = "death", who = id, place = tags[id].place, at = tags[id].at, comrade = true}))
	for death: Dictionary in one.mind.untold:
		if death.what != "death" or death.who == "player" or game.alife.seen_dying.has(death.who) or (game.traces.now() - death.at < WARNS) != urgent or game.traces.now() - death.at > NEWS or tags.has(death.who) and one is Soldier and tags[death.who].side == one.faction:
			continue
		var key := _key_of(death)
		if duty.may_tell(one, key):
			found.append(_reason("death", kind, key, death))
	return found


## Nobody knows who it was? Then the hour tells one from the other.
static func _key_of(death: Dictionary) -> String:
	return death.who if death.who else "%.1f" % death.at


static func _needs(game: Game, one: Civilian) -> Array:
	var found := []
	var id := one.id_of()
	var levels := one.needs.levels
	if one.kit.water == 0 and levels.water < NEEDS:
		found.append(_reason("water", "urgent" if levels.water < STARVES else "need", id, {}, 20.0))
	if one.a_meal() == "" and one.living().meals() == 0 and levels.food < NEEDS:
		found.append(_reason("food", "urgent" if levels.food < STARVES else "need", id, {}, 20.0))
	if levels.health < WOUNDED and not one.kit.get("bandage", 0):
		found.append(_reason("wound", "urgent" if one.needs.is_bleeding() else "need", id, {}, 20.0))
	if game.favors.is_looking(one) and game.favors.share_of(one):
		found.append(_reason("found", "need", id, {}, 6.0))
	if game.favors.has_promise(one):
		found.append(_reason("promise", "need", id, {}, 12.0))
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.kind == "urgent" and b.kind != "urgent")
	return found


static func _news(game: Game, one: Person) -> Array:
	var now := game.traces.now()
	var found := _deaths(game, one, false)
	for what: String in UNTOLD:
		for it: Dictionary in one.mind.untold:
			if it.what.get_slice(":", 0) == what and now - it.at < NEWS and it.who != "player" and not (one is Officer and it.what == "way:police"):
				var key: String = it.what + (it.who if it.who else "" if ":" in it.what or what == "water" else str(game.building.floor_of(it.place)))
				found.append(_reason("news", "news", key, it))
	if one is Civilian and not one.lies_to_me():
		var about := _somebody(one._game, one)
		if about and not (one is Officer and about[0] is Officer and one.is_player_police()): # the detective knows them
			found.append(_reason("about", "news", about[0].id_of(), {who = about[0], entry = about[1]}))
	var sound := _sound(game, one)
	if sound:
		found.append(_reason("heard", "news", "%s %d" % [sound.what, game.building.floor_of(sound.place)], sound, 6.0))
	return found


## The newest sound that they still wonder about, or {}. Not one that the survivor just made before their eyes.
static func _sound(game: Game, one: Person) -> Dictionary:
	var now := game.traces.now()
	var best := {}
	for it: Dictionary in one.mind.heard:
		if now - it.at < 2.0 and Hearsay.WORTH.get(it.what, 1.0) >= 2.5 and not (it.mine and now - it.at < Hearsay.THAT_WAS_YOU) and (best.is_empty() or it.at > best.at):
			best = it
	return best


## Somebody of whom they have reason to think well or badly, as far as they know it themselves: [who, entry], or [].
static func _somebody(game: Game, one: Person) -> Array:
	if one is Civilian and one.lies_to_me():
		return []
	for who: String in one.mind.opinions.everybody():
		var other := game.alife.who_is(who) as Person if who != "player" else null
		if other == null or other is Convert or absf(one.mind.opinions.of(who)) < Opinions.LIKES or not one.mind.opinions.has_any(who):
			continue
		for reason: Array in one.mind.opinions.reasons(who):
			if reason[0].how == "me" and not reason[0].what in ["chat", "deep", "company", "neighbor", "kind"] and reason[1] * one.mind.opinions.of(who) > 0.0:
				return [other, reason[0]]
	return []


# --- what they say ------------------------------------------------------------------------------------------------------

static func _name(one: Person, id: String) -> String:
	return BoardTalk.name_of(one._game, id, one as Civilian)


static func _where(one: Person, place: String) -> String:
	return BoardTalk.where(one._game, place)


## Their first words, from where they stand. `from_afar`: they do not come over for it, so it has to be enough.
static func calls(one: Person, why: Dictionary, from_afar := false) -> Array:
	var about: Dictionary = why.about
	var in_uniform := one is Officer or one is not Folk
	match why.what:
		"it":
			var where := _where(one, about.place)
			var saw: String = {"saw": "I saw it", "found": "It left tracks"}.get(about.how, "I heard it")
			if in_uniform:
				return ["It was %s. %s. Stay clear!" % [where, saw]]
			return ["Don't go there! That thing is %s!" % where, "It's %s! %s! Stay away!" % [where, saw]] if from_afar else ["Stop. That thing was %s. %s." % [where, saw], "Wait. Don't walk into it. It was %s." % where]
		"face":
			var who := _name(one, about.who)
			return ["Listen! There's somebody walking around who isn't human!", "One of the people up here isn't one! " + ("I saw the face open!" if FollowUp.how_known(one, about.who) == "saw" else "Don't trust anybody!")] if who == BoardTalk.SOMEBODY else ["Listen! %s isn't human any more!" % who, "If you see %s, run! That's not a person!" % who]
		"gas":
			return ["Don't breathe in there! Bad air, %s!" % _where(one, about.place), "Careful! The air is bad %s. It's the bodies." % _where(one, about.place)]
		"death":
			return ["Hold up. There's something you need to know.", "Wait. I have bad news."] if in_uniform else ["Hey. Wait. I have to tell you something.", "Wait. Please. Something happened."] # who it was comes with the talk, and is said only once
		"tag":
			return ["Hey. You got a minute? I need to ask you something.", "You move around a lot. I need a favor."]
		"hurt":
			if _can_dress(one):
				return ["Hey. You're hurt. I can look at that.", "Wait. That's your blood. Let me see the wound."]
			return ["You're bleeding. Hold up.", "Hey. Whose blood is that?"] if in_uniform else ["Hey. You're bleeding.", "Wait. Is that your blood?"]
		"food":
			return ["Hey. Please. Do you have anything to eat?", "Wait. I have no food left. Can you help me?"]
		"water":
			return ["Hey. Please. Do you have any water?", "Wait. I have nothing left to drink."]
		"wound":
			return ["Hey. I'm hurt. Do you have a bandage?", "Please. I'm bleeding here. Can you help me?"] if one.needs.is_bleeding() else ["Hey. I'm hurt. Do you have a bandage?"]
		"promise":
			return ["Hey. About the %s you promised." % one._game.favors.promised(one), "There you are. You said you'd bring me something."]
		"found":
			return ["Hey. I found what you asked for.", "Wait. I have something for you."]
		"job":
			return QuartermasterTalk.TO_DETECTIVE[about.errand].map(func(words: String) -> String: return words.format({floor = about.floor})) if one is Officer and one.is_player_police() else ["You. I have work, if you want it.", "Hold up. I could use your help with something."]
		"back":
			return [QuartermasterTalk.BACK % about.name]
		"overheard":
			return ["Hold up. About what you said before." if in_uniform else "Hey. I heard what you said before.", "Wait. I heard you talking to %s." % about.name]
		"about":
			var name: String = about.who.spoken_name()
			return ["Hey. You should know something about %s." % name, "Wait. Have you met %s?" % name]
		"heard":
			return ["Hold up. Did you hear that %s?" % _short(about.what), "You. Question about a noise."] if in_uniform else ["Wait. Did you hear that %s?" % _short(about.what), "Hey. That %s. Did you hear it too?" % _short(about.what)]
		"news":
			return _news_calls(one, about)
		"briefing":
			return BriefingTalk.CALLS
		"anybody":
			return ["Hold up. We're looking for other residents.", "Quick question. Who else lives on your floor?"]
		"seen_it":
			return ["Hold up. Did you see it anywhere?", "Quick question. Any sign of it where you came from?"]
		"meet":
			return PoliceTalk.MEETS if one is Officer else CivilianTalk.MEETS
	return CivilianTalk.ASKS_THEM


## What they say when the survivor has not answered them for a long time.
static func leaves(one: Person) -> Array:
	if one is Officer:
		return ["We'll talk later.", "Later, then. I have work to do.", "I'll come back when you're listening."]
	if one is Soldier and one is not Folk or one is TurnedSoldier:
		return ["We'll talk later.", "Later, then. I have work to do."]
	return ["Okay. We'll talk later.", "You're not listening. Another time, then.", "All right. I'll leave you alone."]


## A resident who could treat the survivor right here.
static func _can_dress(one: Person) -> bool:
	return Medics.is_resident(one) and one._game.medics.can_treat_survivor(one)


static func _short(sound: String) -> String:
	return {"screech": "scream", "shots": "shooting", "tears": "tearing", "weld": "metal", "yells": "yelling", "knock": "knocking", "cans": "rattling"}.get(sound, "bang")


static func _news_calls(one: Person, it: Dictionary) -> Array:
	match it.what.get_slice(":", 0):
		"way": return ["Hey. I know a way out of here. Maybe.", "Listen. There may be a way out."]
		"learned": return ["Hey. I found out something about that thing.", "Wait. I know something about it now."]
		"shots": return ["Hey. Somebody was shooting. Did you hear?", "Wait. There were shots."]
		"soldiers": return ["Hey. There are soldiers in the building.", "Did you know? I saw soldiers."]
		"tracks": return ["Careful. I found tracks %s." % _where(one, it.place)]
		"body": return ["Hey. There's a body %s." % _where(one, it.place)]
		"drips": return ["Hey. There's blood coming through the ceiling %s." % _where(one, it.place)]
		"water": return ["Hey. The water is gone. Did you notice?"]
		"alive": return ["Hey. There's somebody else alive.", "Wait. We aren't the only ones up here."]
	return ["Careful. There's a broken door %s." % _where(one, it.place)]


## The tree of a conversation that begins with it.
static func begins(game: Game, one: Person, tree: Dictionary) -> Dictionary:
	var why := game.alife.greetings.why_of(one)
	if why.is_empty():
		why = game.alife.greetings.unsaid(one)
	if why.is_empty() or tree.is_empty() or one is Civilian and one.is_robbing_me():
		return tree
	var back := Dialogue.new(tree, one)._start()
	if tree.nodes[back].get("ends", false) or tree.nodes[back].get("answers", []).size() < 3 or back in FIRST: # that comes first
		game.alife.greetings.never_said(one, why, true) # and this another time
		return tree
	var node := _node(game, one, why)
	if node.is_empty():
		return tree
	node.hub = back # everything else follows on whatever they say to that
	var own: Array = Topic.to_that(node.answers)
	node.answers = own + tree.nodes[back].answers.filter(func(answer: Dictionary) -> bool: return not own.any(func(mine: Dictionary) -> bool: return mine.say == answer.say))
	var nodes: Dictionary = tree.nodes.duplicate()
	nodes.opener = node
	return tree.merged({start = "opener", nodes = nodes}, true)


## An answer, and what they say to it.
static func _to(words: String, says: Variant, what := Callable()) -> Dictionary:
	return {say = words, do = func() -> Dictionary:
		if what.is_valid():
			what.call()
		return {says = says}}


static func _bye(words: String, says: Variant, what := Callable()) -> Dictionary:
	return {say = words, do = func() -> Dictionary:
		if what.is_valid():
			what.call()
		return {says = says, ends = true, answers = []}}


static func _likes(one: Person, what: String) -> Callable:
	return func() -> void: one.mind.opinions.remember(what, "player")


static func _node(game: Game, one: Person, why: Dictionary) -> Dictionary:
	var is_soldier := one is not Civilian
	var in_uniform := is_soldier or one is Officer
	var about: Dictionary = why.about
	var good := _likes(one, "chat")
	var rude := _likes(one, "slight")
	match why.what:
		"it":
			return {says = ("%s Whatever you had planned there, don't." if in_uniform else "%s I'm telling everybody I meet.") % FolkTalk.told(game, about, one.place), answers = [
				_to("Thank you. I'll keep away.", "Do that. And keep your light off people's doors.", good),
				_to("I know. I saw it.", "And you still walk around? You're braver than me.", good),
				_to("Maybe you're wrong.", "I hope so. I really do."),
			]}
		"face":
			var saw := FollowUp.how_known(one, about.who) == "saw"
			return {says = BoardTalk.TEXTS.face.map(func(line: String) -> String: return line.format({who = _name(one, about.who)})) if saw else ["They say %s isn't human any more. I didn't see it, but I believe it." % _name(one, about.who)], answers = [ # the rest of it stands in FollowUp
				_to("How do I tell those things from people?", "You don't. Not until it's too late. That's the problem.", good),
			]}
		"gas":
			return {says = "It's %s. %s" % [_where(one, about.place), "One breath and your legs go. Not without a real mask." if about.level > 2 else "It comes from the bodies. It gets worse every day."], answers = [
				_to("Thank you. I'll go around.", "Do that. And don't sleep near it.", good),
				_to("Does a mask help against the gas?", "A cloth does, where it's thin. Where it's thick you need a real one.", good),
				_to("I have to get through that gas.", "Then hold your breath and don't stop. I wouldn't."),
			]}
		"death":
			game.alife.teams.duty.told(one, _key_of(about))
			var has_tag: bool = about.has("comrade") and TeamworkTalk.has_it(one, game.alife.teams.tags[about.who])
			var known := one.mind.deaths.of(about.who)
			return {says = TeamworkTalk.tells(game.alife.teams, one, about.who) if about.has("comrade") else (DeathTalk.tells(game, one, known, false) if known else _untold(game, one, about)), answers = DeathTalk.answers(game, one, known if known else NO_IDEA, has_tag)}
		"hurt":
			if in_uniform:
				return {says = ["That's fresh blood. Did it touch you?", "You're losing blood. What did that?"], answers = [
					_to("No. I cut myself.", "Then wrap it. It follows the smell.", good),
					_to("Yes. It had hold of me.", "All right. Get it closed, then get your blood tested. In that order." if is_soldier else "And you're still walking. Get it closed. Then keep away from people for a while.", good),
					_bye("It's nothing.", "It isn't. Wrap it up before you drip through my hall."),
				]}
			if _can_dress(one):
				var learned: String = one.data.get("medic_learned", "I had to learn it.")
				return {says = ["That wound won't close by itself. I know how to do it. Do you want me to?", "Somebody has to close that wound. I can do it, if you sit down."], answers = [
					_bye("Yes. Please.", "Good. Sit down and hold still.", func() -> void: one.looks_at_me()),
					_to("Where did you learn to treat wounds?", learned, good),
					_bye("No. I'm fine.", "You're not. But all right. You know where to ask."),
				]}
			return {says = ["You're leaving drops all over the floor. You know that it smells that?", "That looks bad. Did that thing do it?"], answers = [
				_to("Where do I find bandages?", "Bathrooms. Behind the mirrors, or below the sink. That's where I'd look.", good),
				_to("It got me, yes.", "And you got away? How do you get away from that?", good),
				_bye("I'm fine.", "You don't look fine. But all right."),
			]}
		"heard":
			var told := HearsayTalk.told(game, one, about)
			return {says = ("%s Was that you?" if in_uniform else "%s You heard it too, didn't you?") % told, answers = [
				_to("That was me.", "Then do it quieter. Everything in here has ears." if in_uniform else "You? Oh. Good. I mean, don't. But good.", func() -> void: about.mine = true),
				_to("I heard it too.", "Copy. Then it's real. Stay off that floor." if in_uniform else "So I'm not going crazy. That's something.", good),
				_to("No. I heard nothing.", "All right. If you do, tell us." if in_uniform else "No? Maybe it's only me, then."),
			]}
		"about":
			var who: Person = about.who
			var name := who.spoken_name()
			var is_bad := one.mind.opinions.of(who.id_of()) < 0.0
			var seen := one.mind.senses.last_known(who.id_of())
			return {says = ("Watch out for %s. %s." if is_bad else "If you meet %s, that one is all right. %s.") % [name, one.mind.opinions.why(about.entry)], answers = [
				_to("Thanks for telling me.", "We have to tell each other these things. Nobody else will.", good),
				_to("Where is %s now?" % name, "Last I know, on floor %d." % game.building.called_floor(seen.place) if seen else "I don't know. I haven't seen %s for a while." % name).merged({police = "Where can I find %s right now?" % name}),
				_to("I heard something else." if is_bad else "I'm not so sure.", "Then you were lucky." if is_bad else "I only know what I know."),
			]}
		"overheard":
			return game.alife.overhears.opener(one, about)
		"news":
			return {says = _untold(game, one, about), answers = [
				_to("Good to know. Thank you.", "We have to tell each other these things. Nobody else will.", good),
				_to("How do you know that?", "I was there. I wish I wasn't." if about.what == "body" else "I keep my eyes open. That's all I do all day.", good),
				_to("I knew that already.", "Then tell people next time. Some of us live by that."),
			]}
		"food":
			return {says = ["I have nothing left to eat. Do you have anything? I'm not proud any more.", "Do you have something to eat? Anything. I'd owe you."], answers = [
				{say = "Here. Eat something.", do = "take_food", to = "thanks", "if" = "player_has_food"},
				{say = "Where have you looked for food?", to = "looked"},
				FollowUpTalk.yes(game, one, "food"),
				{say = "No. I can't help you.", police = "I can't help you right now.", do = func() -> Dictionary: return {says = "No. All right. I understand."}},
				_bye("That's your problem.", "Right. Yes. It is.", rude),
			]}
		"water":
			return {says = ["I have nothing left to drink. Do you? A mouthful is enough.", "The tap is dry at my place. Do you have any water?"], answers = [
				{say = "Here is some water.", do = "take_water", to = "thanks", "if" = "player_has_water"},
				_to("Try the toilet tank. It's clean.", "The tank. God. No, you're right. I'll try it.", good),
				FollowUpTalk.yes(game, one, "water"),
				{say = "No. I can't help you.", police = "I can't help you right now.", do = func() -> Dictionary: return {says = "No. All right. Then I keep looking."}},
				_bye("That's your problem.", "Right. Yes. It is.", rude),
			]}
		"wound":
			return {says = ["It won't close by itself. Do you have a bandage? Anything?", "I cut it on something. It's getting worse. Can you help me?"], answers = [
				FollowUpTalk.gives(one, "bandage"),
				_to("Look in the bathrooms. Behind the mirrors.", "The mirrors. All right. If I get that far.", good),
				_to("Tie something around it, tight.", "Tight. Yes. I'll use my shirt.", good),
				FollowUpTalk.yes(game, one, "bandage"),
				_bye("No. I can't help you.", "No. All right. Go, then.", rude),
			]}
		"job":
			return game.alife.quartermaster.offer(one)
		"briefing":
			return game.alife.briefing.begins(one)
		"back":
			return game.alife.quartermaster.tells_who_is_back(one, about)
		"meet":
			if CopTalk.is_on() and not in_uniform:
				return CopTalk.meeting(one, good, rude)
			if in_uniform:
				return {says = PoliceTalk.MEETS_FOR, answers = [
					_to("Twenty-five.", "Twenty-five. All right. Keep your door shut at night.", good),
					_to("Why do you want to know?", "Because we carry out whoever doesn't answer. I'd like to know where to knock."),
					_bye("None of your business.", "Right now everybody in here is my business. Go on.", rude),
				]}
			return {says = ["I haven't seen you before. Which floor are you from?", "You live here? I know most of the faces. Not yours."], answers = [
				_to("Twenty-five.", "Up there? Is it quiet?", good),
				_to("Why do you want to know?", "Because I want to know who walks past my door at night."),
				_bye("None of your business.", "Fine. Then don't knock at mine.", rude),
			]}
		"anybody":
			return {says = ["Anybody still alive on your floor?", "Have you seen other residents? We need to know who's left."], answers = [
				_to("One or two.", "Good. Tell them to stay inside and answer when we knock.", good),
				_to("Nobody.", "All right. We check it anyway."),
				_to("I don't open doors to find out.", "Smart. Keep it that way.", good),
			]}
		"seen_it":
			return {says = ["Any contact since we last talked? Sounds, tracks, anything.", "Did you see it on your way here?"], answers = [
				_to("No. It's been quiet.", "Quiet means we don't know where it is. Stay sharp.", good),
				_to("I heard something in the walls.", "Vents. Stay away from the grilles and keep your light on them.", good),
				_to("I don't want to talk about it.", "Understood. If it's close, you tell us. Always."),
			]}
	return {} # they say it themselves, see CivilianTalk.words


## Their news in the words they would also write on the board.
static func _untold(game: Game, one: Person, it: Dictionary) -> String:
	return BoardTalk.message(game.board, one as Civilian, it)[1]
