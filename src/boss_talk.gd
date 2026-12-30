class_name BossTalk
## What the bosses have to say to the player, before and after their wave.

const WORDS := {
	"bulwark": {
		"comes": "So this is the famous mole I have heard so little about.\nThrow your pebbles, digger. My shield needs a polish anyway.\nWhen I am done, your keep will make a fine footstool.",
		"back": "Still here, little mole? Good. I hate unfinished business.\nNo hiding behind your guards this time. I leave when your gate is firewood.",
		"falls": "Impossible... beaten by something that does not even reach my belt.\nTake the plans, then. You would need a ladder to read them.",
		"away": "Is that all? I have had worse from hail.\nKeep the door warm for me, little mole."},
	"rider": {
		"comes": "Look up, worm! No, higher. Even higher.\nThat is where your betters live.\nMy eagle has not had breakfast, and he adores beards.",
		"back": "Did you miss us, worm? He is hungry again.\nThis time we do not fly home before the plate is empty.",
		"falls": "My eagle must have eaten something bad. A dwarf, most likely.\nKeep the plans. From down in your hole you will never see the sky they were drawn under.",
		"away": "Your aim is as short as your legs.\nWe shall be back when he is hungry again."},
	"witch": {
		"comes": "I can hear your little hammers, tap, tap, tap. My roots hear them, too.\nThey have already found your cellars, dear.\nBy tonight you will all be excellent compost.",
		"back": "I told you not to look, dear. Now the roots know your name.\nI have brought a chair. I am staying for the winter.",
		"falls": "You burn, you hack, you dig... and you call me the monster?\nTake the plans and dig deeper. Do dig deeper. Something down there is waiting for you.",
		"away": "Sleep well tonight. And if the floor tickles,\ndo not look."},
	"king": {
		"comes": "You broke my shield. You plucked my eagle. You burnt my garden.\nI wore a crown when your mountain was a molehill, and I will wear one when it is gravel.\nKneel now, and I will only take everything.",
		"falls": "I have fallen before, dwarf. It was a much longer way.\nEnjoy your golden roof. Somebody always comes for the gold.",
		"away": ""},
}
## Once all of them were beaten they come back, twice as tough.
const AGAIN := {
	"bulwark": "Surprised? I had the dent hammered out.\nThis time I brought a bigger shield and a worse temper.",
	"rider": "He remembers you, worm. He has been sharpening his beak ever since.\nI told him he may start with the toes.",
	"witch": "Cut a root, dear, and two grow back.\nDid nobody teach you gardening?",
}


static func comes(kind: String, again: bool, back := false) -> String:
	if back and WORDS[kind].has("back"):
		return WORDS[kind]["back"]
	return AGAIN[kind] if again and AGAIN.has(kind) else WORDS[kind]["comes"]
