class_name Keys
extends RefCounted
## Names of the keys in the texts of the game. Texts are written with {names}; what stands there
## depends on what the player holds: mouse and keyboard, or a controller with the symbols of an Xbox.

const A := "\uE000"
const B := "\uE001"
const X := "\uE002"
const Y := "\uE003"
const LB := "\uE004"
const RB := "\uE005"
const LT := "\uE006"
const RT := "\uE007"
const LS := "\uE008"
const RS := "\uE009"
const CROSS := "\uE00A"
const VIEW := "\uE00B"
const MENU := "\uE00C"
const PUSH := "\uE00D"  ## right stick pressed
const PUSH_L := "\uE00E"  ## left stick pressed
## name -> [mouse and keyboard, controller]
const WORDS := {
	"dig": ["[E]", B], "build": ["[B]", Y], "cancel": ["[X]", X], "smite": ["[L]", LB], "menu": ["[Esc]", MENU], "level": ["[U]", ""], "repair": ["[R]", PUSH_L],
	"pause": ["[Space]", VIEW], "speed1": ["[1]", PUSH], "speed2": ["[2]", PUSH], "speed4": ["[3]", PUSH], "save": ["[F5]", ""],
	"Click": ["Click", "Press " + A], "click": ["click", "press " + A + " on"], "Clickon": ["Click", "Press " + A + " on"], "again": ["Click again", "Press " + A + " again"], "drag": ["Drag it", "Hold " + A + " and drag it"],
	"more": ["Hold Shift", "Hold " + RB], "stop": ["Right mouse button or Esc", B], "mute": ["M switches the sound off and on during the game", CROSS + " left and right change the volume"],
}
## What the page with the controls shows: [mouse and keyboard, controller, what it does]
const LIST := [
	["Mouse", LS, "Move the pointer"],
	["", CROSS, "One cell further, in menus to the next button"],
	["Left mouse button", A, "Choose; hold and drag to mark an area"],
	["Right mouse button or E", B, "Back to digging"],
	["B", Y, "Open the build tree"],
	["X", X, "Cancel orders and tear down buildings"],
	["Hold Shift", RB, "Build several, or order ten levels at once"],
	["L", LB, "Lightning, while elves attack"],
	["R", PUSH_L, "Repair the keep"],
	["", LB + " " + RB, "Living, Production or Traps in the build tree"],
	["Mouse wheel", LT + " " + RT, "Zoom"],
	["Drag with the right button, or W A S D", RS, "Move the view"],
	["Space", VIEW, "Pause and go on"],
	["1, 2, 3", PUSH, "Speed of the game"],
	["U", "", "Next level of the chosen building"],
	["F5", "", "Save"],
	["F11", "", "Full screen or window"],
	["M", "", "Sound off and on"],
	["Esc", MENU, "Menu"],
]

static var pad := false  ## the player holds a controller
static var bound := []  ## [weak reference, property, text with names], written again when the player changes hands


## All fonts of the game fall back to the symbols.
static func setup() -> void:
	var font := ThemeDB.fallback_font
	var signs: Font = load("res://art/ui/keys.ttf")
	if not font.fallbacks.has(signs):
		font.fallbacks = font.fallbacks + [signs]


static func say(text: String) -> String:
	if not "{" in text:
		return text
	for k: String in WORDS:
		text = text.replace("{" + k + "}", WORDS[k][int(pad)])
	return text.strip_edges(false, true)


## Writes a text that follows the device in use.
static func bind(on: Object, property: String, text: String) -> void:
	bound = bound.filter(func(b: Array): return b[0].get_ref() != null and not (b[0].get_ref() == on and b[1] == property))
	bound.append([weakref(on), property, text])
	on.set(property, say(text))


static func hold(controller: bool) -> void:
	pad = controller
	for b: Array in bound:
		if b[0].get_ref() != null:
			b[0].get_ref().set(b[1], say(b[2]))
