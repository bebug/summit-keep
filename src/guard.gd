class_name Guard
extends RefCounted
## A human of the keep with a sword, who goes to meet elves near the gate. The archers on
## the battlements are painted like them. `s` is the place on the elf path, in cells.

const HP := 60.0
const HIT := 8.75
const HIT_TIME := 0.8
const SPEED := 2.4
const HEAL := 2.0  ## per second inside the keep
const SIZE := 0.8
const AIM := [-0.70, -0.45, -0.20, 0.05, 0.30]  ## angles of the bow in the pictures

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


func draw(on: CanvasItem, pos: Vector2) -> void:
	var frame := int(anim * 11.0) % 8 if walking else 13
	if fighting:
		frame = 8 + mini(int(clampf(hit_t / HIT_TIME, 0.0, 1.0) * 6.0), 5)
	on.draw_set_transform_matrix(Transform2D(0.0, Vector2(SIZE * facing, SIZE), 0.0, pos + Vector2(0, 0.0 if walking else sin(anim * 2.0) * 0.15)))
	Art.put_folk(on, "human/guard", frame, Color.WHITE.lerp(Color(1.0, 0.45, 0.4), clampf(hurt * 4.0, 0.0, 1.0)))
	on.draw_set_transform(Vector2.ZERO)
	if hp < HP:
		on.draw_rect(Rect2(pos + Vector2(-7, -28), Vector2(14, 2.6)), Color(0.16, 0.10, 0.12))
		on.draw_rect(Rect2(pos + Vector2(-6.5, -27.5), Vector2(13.0 * maxf(hp, 0.0) / HP, 1.6)), Color(0.45, 0.8, 0.35))


## An archer, aiming along `aim` (angle, 0 = right). Legs are hidden behind the battlements.
static func draw_archer(on: CanvasItem, pos: Vector2, aim: float, time: float) -> void:
	var left := cos(aim) < 0.0
	# held higher than aimed, or the battlements would hide the bow
	var ang := (wrapf(PI - aim, -PI, PI) if left else aim) * 0.3 - 0.2
	var frame := 0
	for k in AIM.size():
		if absf(AIM[k] - ang) < absf(AIM[frame] - ang):
			frame = k
	on.draw_set_transform_matrix(Transform2D(0.0, Vector2(-SIZE if left else SIZE, SIZE), 0.0, pos + Vector2(0, sin(time * 2.0) * 0.2)))
	Art.put_folk(on, "human/archer", frame)
	on.draw_set_transform(Vector2.ZERO)
