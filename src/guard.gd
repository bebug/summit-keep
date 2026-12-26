class_name Guard
extends RefCounted
## A human of the keep with a sword, who goes to meet elves near the gate. The archers on
## the battlements use the same painted parts. `s` is the place on the elf path, in cells.

const HP := 60.0
const HIT := 3.5
const HIT_TIME := 0.8
const SPEED := 2.4
const HEAL := 2.0  ## per second inside the keep
const SHOULDER := Vector2(0, -16.4)
const HIP := Vector2(0, -8.5)
const SIZE := 0.8
const COAT := Color(0.86, 0.30, 0.24)

var s := 0.0
var hp := HP
var resting := false  ## wounded, stays inside until healed
var foe: Elf
var fighting := false
var walking := false
var facing := -1
var hit_t := 0.0
var hurt := 0.0
var anim := randf() * 10.0


static func _part(on: CanvasItem, at: Transform2D, name: String, pivot := Vector2.ZERO, ang := 0.0, tint := Color.WHITE) -> void:
	on.draw_set_transform_matrix(at * Transform2D(ang, pivot) * Transform2D(0.0, -pivot))
	Art.put_human_part(on, name, tint)


func draw(on: CanvasItem, pos: Vector2) -> void:
	var stride := sin(anim * 9.0) * 0.55 if walking else 0.0
	var at := Transform2D(0.0, Vector2(SIZE * facing, SIZE), 0.0, pos)
	var up := at.translated_local(Vector2(0, -absf(stride) if walking else sin(anim * 2.0) * 0.25))
	var flash := Color.WHITE.lerp(Color(1.0, 0.45, 0.4), clampf(hurt * 4.0, 0.0, 1.0))
	_part(on, at, "leg", HIP, stride, Color(0.8, 0.8, 0.85))
	_part(on, at, "leg", HIP, -stride)
	_part(on, up, "body", Vector2.ZERO, 0.0, COAT * flash)
	_part(on, up, "head", Vector2.ZERO, 0.0, flash)
	var arm := 0.5 - stride * 0.3
	if fighting:
		arm = -0.9 + 1.5 * clampf(hit_t / HIT_TIME, 0.0, 1.0)
	_part(on, up, "sword", SHOULDER, arm)
	_part(on, up, "arm", SHOULDER, arm, COAT)
	on.draw_set_transform(Vector2.ZERO)
	if hp < HP:
		on.draw_rect(Rect2(pos + Vector2(-7, -28), Vector2(14, 2.6)), Color(0.16, 0.10, 0.12))
		on.draw_rect(Rect2(pos + Vector2(-6.5, -27.5), Vector2(13.0 * maxf(hp, 0.0) / HP, 1.6)), Color(0.45, 0.8, 0.35))


## An archer, aiming along `aim` (angle, 0 = right). Legs are hidden behind the battlements.
static func draw_archer(on: CanvasItem, pos: Vector2, aim: float, time: float) -> void:
	var left := cos(aim) < 0.0
	var at := Transform2D(0.0, Vector2(-SIZE if left else SIZE, SIZE), 0.0, pos + Vector2(0, sin(time * 2.0) * 0.2))
	# held higher than aimed, or the battlements would hide the bow
	var ang := (PI - aim if left else aim) * 0.3 - 0.2
	_part(on, at, "body", Vector2.ZERO, 0.0, COAT)
	_part(on, at, "head")
	_part(on, at, "arm", SHOULDER, ang, COAT)
	_part(on, at, "bow", SHOULDER, ang)
	on.draw_set_transform(Vector2.ZERO)
