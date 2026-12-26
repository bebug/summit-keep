class_name Elf
extends RefCounted
## One attacker on the path. `s` is the way walked from the foot of the mountain, in cells.

const KINDS := {
	"scout": {"name": "Scout", "hp": 20.0, "speed": 2.6, "power": 4.0, "loot": 1, "tint": Color(0.55, 0.78, 0.42)},
	"warrior": {"name": "Warrior", "hp": 50.0, "speed": 1.9, "power": 10.0, "loot": 3, "tint": Color(0.92, 0.90, 0.82)},
	"druid": {"name": "Druid", "hp": 35.0, "speed": 2.0, "power": 3.0, "loot": 4, "tint": Color(0.40, 0.66, 0.44), "first": 5,
		"hint": "Druids heal the elves around them"},
	"dancer": {"name": "Blade dancer", "hp": 30.0, "speed": 3.8, "power": 8.0, "loot": 4, "tint": Color(0.86, 0.36, 0.46), "first": 6, "leaps": true,
		"hint": "Blade dancers leap over rocks and trapdoors"},
	"ironclad": {"name": "Ironclad", "hp": 90.0, "speed": 1.4, "power": 16.0, "loot": 7, "tint": Color(0.60, 0.62, 0.78), "first": 7, "armour": 0.5,
		"hint": "Ironclads shrug off bolts and rocks. Use powder, fire or crystal"},
}
const SHOULDER := Vector2(0, -16.6)
const HIP := Vector2(0, -9)
const SIZE := 0.78  ## elves are drawn this much smaller than painted

var kind := "scout"
var s := 0.0
var hp := 20.0
var max_hp := 20.0
var pace := 1.0
var siege := 0.0  ## seconds spent hacking at the gate
var hurt := 0.0  ## flashes after a hit
var anim := 0.0
var pit := 0.0  ## seconds until they climb out of a trapdoor
var leap := 0.0  ## seconds left in the air
var held := false  ## a guard of the keep stands in the way


func _init(k: String, strength := 1.0) -> void:
	kind = k
	max_hp = KINDS[k]["hp"] * strength
	hp = max_hp
	pace = randf_range(0.92, 1.08)
	anim = randf() * 10.0


func _part(on: CanvasItem, at: Transform2D, name: String, pivot := Vector2.ZERO, ang := 0.0, tint := Color.WHITE) -> void:
	on.draw_set_transform_matrix(at * Transform2D(ang, pivot) * Transform2D(0.0, -pivot))
	Art.put_elf_part(on, name, tint)


func draw(on: CanvasItem, pos: Vector2, climbing: bool) -> void:
	var tint: Color = KINDS[kind]["tint"]
	var flash := Color.WHITE.lerp(Color(1.0, 0.45, 0.4), clampf(hurt * 4.0, 0.0, 1.0))
	var hit := siege > 0.0 or held
	var stride := 0.0 if hit else sin(anim * 9.0) * 0.6
	var at := Transform2D(0.0, Vector2(SIZE, SIZE), 0.0, pos)
	var up := at.translated_local(Vector2(0, -absf(sin(anim * 9.0))))
	_part(on, at, "leg", HIP, stride, Color(0.8, 0.8, 0.85))
	_part(on, at, "leg", HIP, -stride)
	if climbing:
		_part(on, up, "arm", SHOULDER, -1.2 + sin(anim * 9.0) * 0.4, tint)
	_part(on, up, "body", Vector2.ZERO, 0.0, tint * flash)
	_part(on, up, "head", Vector2.ZERO, 0.0, flash)
	match kind:
		"warrior": _part(on, up, "helmet")
		"druid": _part(on, up, "hood")
		"dancer": _part(on, up, "band")
		"ironclad": _part(on, up, "visor")
	var arm := 0.35 - stride * 0.2
	if climbing:
		arm = -1.2 - sin(anim * 9.0) * 0.4
	elif hit:
		arm = 0.2 + 0.9 * absf(sin(anim * 6.0))
	if not climbing:
		var weapon := "staff" if kind == "druid" else ("blade" if kind == "dancer" else "spear")
		_part(on, up, weapon, SHOULDER, arm)
		if kind == "dancer":
			_part(on, up, weapon, SHOULDER, arm - 1.9)
	_part(on, up, "arm", SHOULDER, arm, tint)
	if kind in ["warrior", "ironclad"] and not climbing:
		_part(on, up, "shield" if kind == "warrior" else "tower")
	on.draw_set_transform(Vector2.ZERO)
	if kind == "druid":
		Art.put_glow(on, pos + Vector2(5, -21), 15.0 + 3.0 * sin(anim * 4.0), Color(0.5, 1.0, 0.5, 0.4))
	if hp < max_hp:
		on.draw_rect(Rect2(pos + Vector2(-7, -29), Vector2(14, 2.6)), Color(0.16, 0.10, 0.12))
		on.draw_rect(Rect2(pos + Vector2(-6.5, -28.5), Vector2(13.0 * maxf(hp, 0.0) / max_hp, 1.6)), Color(0.9, 0.32, 0.25))
