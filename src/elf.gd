class_name Elf
extends RefCounted
## One attacker on the path. `s` is the way walked from the foot of the mountain, in cells.

const KINDS := {
	"scout": {"name": "Scout", "hp": 20.0, "speed": 2.6, "power": 4.0, "loot": 1},
	"warrior": {"name": "Warrior", "hp": 50.0, "speed": 1.9, "power": 10.0, "loot": 3},
	"druid": {"name": "Druid", "hp": 35.0, "speed": 2.0, "power": 3.0, "loot": 4, "first": 5, "stage": 2,
		"hint": "Druids heal the elves around them"},
	"dancer": {"name": "Blade dancer", "hp": 30.0, "speed": 3.8, "power": 8.0, "loot": 4, "first": 6, "stage": 2, "leaps": true,
		"hint": "Blade dancers leap over rocks and trapdoors, but not while they stick in pitch"},
	"ironclad": {"name": "Ironclad", "hp": 90.0, "speed": 1.4, "power": 16.0, "loot": 7, "first": 7, "stage": 3, "armour": 0.5,
		"hint": "Ironclads shrug off bolts and rocks. Use powder, fire, steam or crystal"},
	"captain": {"name": "Captain", "hp": 260.0, "speed": 1.5, "power": 40.0, "loot": 24, "first": 10, "stage": 3, "armour": 0.7, "size": 1.3,
		"hint": "Captains are armoured and hit the gate hard. Keep powder and fire ready"},
	"bulwark": {"name": "Bulwark", "hp": 200.0, "speed": 1.2, "power": 45.0, "loot": 40, "boss": true, "shield": true, "size": 1.75,
		"hint": "Nothing gets through the Bulwark's shield. Strike from behind, while they climb a wall, or when they put it aside to fight at the gate.\nBurning pitch creeps under it"},
	"rider": {"name": "Eagle rider", "hp": 130.0, "speed": 1.9, "power": 50.0, "loot": 60, "boss": true, "wings": true, "size": 1.6,
		"hint": "The eagle flies above rocks, fire and trapdoors. Bolts, crystal, arrows and lightning reach it.\nNow and then it rests on the ground, and then everything does.\nFrom halfway up it swoops at the keep after every rest"},
	"witch": {"name": "Root witch", "hp": 170.0, "speed": 1.3, "power": 50.0, "loot": 80, "boss": true, "roots": true, "size": 1.5,
		"hint": "The root witch overgrows one trap after another. Dwarves have to chop them free.\nKeep some without work, and traps in several places"},
	"king": {"name": "Fallen king", "hp": 280.0, "speed": 1.1, "power": 60.0, "loot": 150, "armour": 0.8, "storm": 0.5, "boss": true, "hammer": true, "size": 2.4,
		"hint": "Where his hammer comes down the earth shakes. Dwarves close by run in fear, and others have to take over their weapons.\nHe crushes his own elves if they are in his way. He never turns back at the gate.\nBeaten once, he gets up again and runs at the keep, and every blow costs you a trap.\nLightning does him only half the harm"},
}
const PRICE := {"scout": 1.0, "warrior": 2.5, "druid": 2.0, "dancer": 2.0, "ironclad": 4.5, "captain": 14.0}  ## of the strength of a wave
const HAMMER_STEPS := [0.0, 0.14, 0.32, 0.54, 0.60, 0.82]  ## when each picture of the blow begins, as a share of it
const SIZE := 0.78  ## elves are drawn this much smaller than painted

var kind := "scout"
var s := 0.0
var hp := 20.0
var max_hp := 20.0
var pace := 1.0  ## no two are equally quick
var stride := 0.0  ## cells per second, see Raid._march()
var pack := -1  ## who belongs together, and the place in it, counted from the front
var place := 0
var siege := 0.0  ## seconds spent hacking at the gate
var back := 0.0  ## cells behind the gate, so that they do not all stand in one spot
var hurt := 0.0  ## flashes after a hit
var anim := 0.0
var pit := 0.0  ## seconds until they climb out of a trapdoor
var leap := 0.0  ## seconds left in the air
var strength := 1.0  ## factor on health, loot and the healing of druids
var untold := 0.0  ## damage not shown yet
var tell_t := 0.0
var high := 0.0  ## cells above the path
var resting := false  ## the eagle sits on the ground
var dive := 0.0  ## the eagle swoops at the keep: 0 to 1 on its way there, then to 2 on its way back
var turn_t := 0.0  ## seconds until the eagle lands or takes off, until the witch casts again or the king lifts his hammer
var cast := 0.0  ## seconds the witch still stands and lets roots grow, or the king swings his hammer
var fury := 0  ## the king: 1 on his knee after his first defeat, 2 up again
var down := 0.0  ## seconds on his knee
var rise := 0.0  ## seconds since he began to get up
var crit := false  ## the damage not shown yet holds a critical hit
var held := false  ## a guard of the keep stands in the way


## `hardy` is a factor on the health alone.
func _init(k: String, strong := 1.0, hardy := 1.0) -> void:
	kind = k
	strength = strong
	max_hp = KINDS[k]["hp"] * strength * hardy
	hp = max_hp
	pace = randf_range(0.92, 1.08)
	anim = randf() * 10.0
	if KINDS[k].has("wings"):
		high = Raid.FLY_HIGH
		turn_t = Raid.FLY_TIME
	elif KINDS[k].has("hammer"):
		turn_t = Raid.HAMMER_FIRST


## Out of reach of everything on the path.
func aloft() -> bool:
	return high > 0.8


## "a Bulwark", "an Eagle rider"
static func a(k: String) -> String:
	var name_: String = KINDS[k]["name"]
	return ("an " if name_[0] in "AEIOU" else "a ") + name_


func draw(on: CanvasItem, pos: Vector2, climbing: bool, down_wall := false) -> void:
	var flash := Color.WHITE.lerp(Color(1.0, 0.45, 0.4), clampf(hurt * 4.0, 0.0, 1.0))
	var size: float = SIZE * KINDS[kind].get("size", 1.0)
	var boss: bool = KINDS[kind].has("boss")
	var pace_of_steps := 0.6 if boss else 1.0  # long legs
	var frame := int(anim * 11.5 * pace_of_steps) % 8
	if KINDS[kind].has("wings"):
		if held or siege > 0.0 or (dive > 0.85 and dive < 1.12):
			frame = 8 + int(anim * 7.0) % 6
		else:
			frame = int(anim * 9.0) % 8 if high > 0.15 else 14 + int(anim * 5.0) % 4
	elif fury == 1:
		frame = (22 if rise < Raid.KNEE_RISE * 0.5 else 23) if rise > 0.0 else 18 if down < 0.35 else 19 if down < 0.8 else 20 + int(down * 1.2) % 2
	elif KINDS[kind].has("hammer") and cast > 0.0:
		frame = 8 + HAMMER_STEPS.bsearch(1.0 - cast / Raid.HAMMER_TIME, false) - 1
	elif climbing:
		frame = 14 + int(anim * 7.0 * pace_of_steps) % 4
	elif siege > 0.0 or held or cast > 0.0:
		frame = 8 + int(anim * 11.5 * pace_of_steps) % 6
	if rise > 0.0 and fury == 1:
		Art.put_glow(on, pos + Vector2(0, -28), 70.0 * rise / Raid.KNEE_RISE, Color(0.7, 0.85, 1.0, 0.6))
	if fury == 2 and frame < 8:
		frame = 24 + int(anim * 10.0) % 8  # he runs
	on.draw_set_transform_matrix(Transform2D(0.0, Vector2(-size if dive >= 1.12 or (climbing and down_wall) else size, size), 0.0, pos))
	Art.put_folk(on, "elf/" + kind, frame, flash)
	on.draw_set_transform(Vector2.ZERO)
	if kind == "druid":
		Art.put_glow(on, pos + Vector2(6.4, -20.5), 15.0 + 3.0 * sin(anim * 4.0), Color(0.5, 1.0, 0.5, 0.4))
	if cast > 0.0 and KINDS[kind].has("roots"):
		Art.put_glow(on, pos + Vector2(8.5, -34), 26.0 + 4.0 * sin(anim * 9.0), Color(0.85, 0.4, 1.0, 0.7))
	if boss:
		pos.y -= 36.0 * (size - SIZE)
		on.draw_rect(Rect2(pos + Vector2(-18, -31), Vector2(36, 5.6)), Color(0.90, 0.68, 0.26))
		on.draw_rect(Rect2(pos + Vector2(-17, -30), Vector2(34, 3.6)), Color(0.16, 0.10, 0.12))
		on.draw_rect(Rect2(pos + Vector2(-17, -30), Vector2(34.0 * maxf(hp, 0.0) / max_hp, 3.6)), Color(0.9, 0.32, 0.25))
	elif hp < max_hp:
		pos.y -= 36.0 * (size - SIZE)
		on.draw_rect(Rect2(pos + Vector2(-7, -29), Vector2(14, 2.6)), Color(0.16, 0.10, 0.12))
		on.draw_rect(Rect2(pos + Vector2(-6.5, -28.5), Vector2(13.0 * maxf(hp, 0.0) / max_hp, 1.6)), Color(0.9, 0.32, 0.25))
