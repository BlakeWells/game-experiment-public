class_name Papers
## The detective asks to see somebody's ID. It has their picture, name and apartment on it, and can be compared with what they said,
## with their face, and with the list of residents on the tablet (Register). What only looks like a resident is asked in the same
## way and has the papers of whoever it was: what gives it away is what it says itself, such as another apartment.

const ASKS := "Can I see your ID?"
const POLICE := "I need to see your ID."
const SHOWS := ["Here. That's me.", "Here. It's an old picture.", "Sure. Here it is.", "Here. Name, picture, apartment. All there."]
const NONE := ["I don't have it on me.", "I don't have one any more. I'm sorry.", "It's gone. I didn't think I'd need it again."]
const REFUSES := ["No. Not to you.", "I'm not showing you anything.", "You had your chance to be polite. No."]


static func talk_of(game: Game, one: Person, tree: Dictionary) -> Dictionary:
	if not CopTalk.is_on() or not Requests.can_ask(one) or tree.is_empty():
		return tree
	return Topic.new(tree, "papers", "All right.", [{say = ASKS, police = POLICE, topic = "Ask", once = Dialogue.NOW, do = func() -> Dictionary: return asks(game, one)}], true).tree


## A node for Dialogue.
static func asks(game: Game, one: Person) -> Dictionary:
	if one.mind and one.mind.opinions.of("player") <= Opinions.DISLIKES:
		return {says = REFUSES.pick_random(), answers_of = "papers_back"}
	if not game.alife.holding.has_papers(one) or Residents.called(one.called).is_empty():
		return {says = NONE.pick_random(), answers_of = "papers_back"}
	Names.learn(game, one.called)
	return {says = SHOWS.pick_random(), holds_up = one.called, answers_of = "papers_back"}
