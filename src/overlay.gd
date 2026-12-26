extends Node2D
## World-space drawing on top of the terrain: keep, selection, hover, particles, popups.

const INK := Color(0.11, 0.08, 0.07)
const CHIP_COL := [Color.WHITE, Color(0.55, 0.53, 0.48), Color(0.58, 0.43, 0.28), Color(0.84, 0.76, 0.58), Color(0.66, 0.57, 0.57), Color(0.36, 0.4, 0.47), Color(0.3, 0.23, 0.35), Color.WHITE]

var main: Node
var world: World
var chips: Array = []
var pops: Array = []
var t := 0.0


func _process(dt: float) -> void:
	t += dt
	for c in chips:
		c["v"] = c["v"] + Vector2(0.0, 420.0 * dt)
		c["p"] = c["p"] + c["v"] * dt
		c["l"] = c["l"] - dt
	chips = chips.filter(func(c): return c.l > 0.0)
	for p in pops:
		p["p"] = p["p"] + Vector2(0.0, -22.0 * dt)
		p["l"] = p["l"] - dt
	pops = pops.filter(func(p): return p.l > 0.0)
	queue_redraw()


func add_chips(pos: Vector2, rock: int, n: int) -> void:
	for k in n:
		chips.append({"p": pos + Vector2(randf_range(-5, 5), randf_range(-5, 5)), "v": Vector2(randf_range(-70, 70), randf_range(-140, -20)), "l": randf_range(0.3, 0.7), "c": CHIP_COL[rock], "s": randf_range(1.0, 2.4)})


func add_pop(pos: Vector2, text: String, col: Color) -> void:
	pops.append({"p": pos, "t": text, "c": col, "l": 1.4})


func _wob(a: Vector2, b: Vector2, col: Color, w: float, seed_: float) -> void:
	var m := (a + b) * 0.5 + (b - a).orthogonal().normalized() * sin(seed_ * 12.9898) * 0.8
	draw_polyline(PackedVector2Array([a, m, b]), col, w, true)


func _draw_keep() -> void:
	var cx := (world.peak_x + 0.5) * World.CELL
	var gy := world.floor_row[world.peak_x] * World.CELL + 6.0
	var w := 70.0
	var h := 96.0
	# main tower
	var body := PackedVector2Array([Vector2(cx - w * 0.5, gy), Vector2(cx + w * 0.5, gy), Vector2(cx + w * 0.44, gy - h), Vector2(cx - w * 0.44, gy - h)])
	draw_colored_polygon(body, Color(0.7, 0.66, 0.6))
	# stone courses
	for r in 9:
		var y := gy - 8.0 - r * 10.5
		var ww := w * (0.5 - 0.06 * (gy - y) / h)
		_wob(Vector2(cx - ww, y), Vector2(cx + ww, y), Color(0.35, 0.3, 0.28, 0.6), 1.0, r)
		for k in 4:
			var x := cx - ww + (k + 0.5 + 0.5 * (r % 2)) * ww * 0.5
			if x < cx + ww - 3:
				draw_line(Vector2(x, y), Vector2(x, y - 10.5), Color(0.35, 0.3, 0.28, 0.5), 1.0)
	# shade side
	draw_colored_polygon(PackedVector2Array([Vector2(cx + w * 0.18, gy), Vector2(cx + w * 0.5, gy), Vector2(cx + w * 0.44, gy - h), Vector2(cx + w * 0.16, gy - h)]), Color(0.2, 0.15, 0.2, 0.25))
	var bl := body
	bl.append(body[0])
	draw_polyline(bl, INK, 2.0, true)
	# battlements
	for k in 5:
		var x0 := cx - w * 0.5 + k * w * 0.235
		var cr := PackedVector2Array([Vector2(x0, gy - h), Vector2(x0 + w * 0.15, gy - h), Vector2(x0 + w * 0.15, gy - h - 12), Vector2(x0, gy - h - 12), Vector2(x0, gy - h)])
		draw_colored_polygon(cr, Color(0.72, 0.68, 0.62))
		draw_polyline(cr, INK, 1.6, true)
	draw_line(Vector2(cx - w * 0.5, gy - h), Vector2(cx + w * 0.5, gy - h), INK, 2.0)
	# door
	var door := PackedVector2Array()
	for k in 11:
		var a := PI + PI * k / 10.0
		door.append(Vector2(cx, gy - 22) + Vector2(cos(a) * 10, sin(a) * 10))
	door.append(Vector2(cx + 10, gy))
	door.append(Vector2(cx - 10, gy))
	draw_colored_polygon(door, Color(0.42, 0.25, 0.13))
	door.append(door[0])
	draw_polyline(door, INK, 1.6, true)
	draw_line(Vector2(cx, gy - 32), Vector2(cx, gy), Color(0.25, 0.14, 0.07), 1.0)
	# windows
	for wp in [Vector2(cx - 15, gy - 60), Vector2(cx + 14, gy - 60), Vector2(cx, gy - 80)]:
		var gl := 0.75 + 0.25 * sin(t * 2.3 + wp.x)
		draw_rect(Rect2(wp - Vector2(3.5, 6), Vector2(7, 12)), Color(1.0, 0.8, 0.4) * gl)
		draw_rect(Rect2(wp - Vector2(3.5, 6), Vector2(7, 12)), INK, false, 1.4)
	# flag
	var pole := Vector2(cx, gy - h - 12)
	draw_line(pole, pole + Vector2(0, -46), INK, 2.0)
	var fl := PackedVector2Array()
	for k in 7:
		var u := k / 6.0
		fl.append(pole + Vector2(u * 34, -44 + sin(t * 4.0 - u * 4.0) * 3.0 * u))
	for k in range(6, -1, -1):
		var u := k / 6.0
		fl.append(pole + Vector2(u * 34, -26 + sin(t * 4.0 - u * 4.0) * 3.0 * u - u * 3))
	draw_colored_polygon(fl, Color(0.72, 0.18, 0.16))
	fl.append(fl[0])
	draw_polyline(fl, INK, 1.4, true)
	# emblem: a small hammer
	var em := pole + Vector2(15, -35)
	draw_line(em + Vector2(0, -4), em + Vector2(0, 5), Color(1, 0.85, 0.4), 2.0)
	draw_line(em + Vector2(-4, -4), em + Vector2(4, -4), Color(1, 0.85, 0.4), 3.0)


func _draw() -> void:
	if world == null:
		return
	_draw_keep()
	var cs := float(World.CELL)
	# selection rectangle
	if main.drag_from.x >= 0:
		var a: Vector2i = main.drag_from
		var b: Vector2i = main.drag_to
		var r := Rect2(Vector2(mini(a.x, b.x), mini(a.y, b.y)) * cs, Vector2(absi(a.x - b.x) + 1, absi(a.y - b.y) + 1) * cs)
		var col := Color(1.0, 0.8, 0.3) if main.mode == "dig" else Color(0.9, 0.3, 0.25)
		draw_rect(r, Color(col, 0.18))
		draw_rect(r, col, false, 2.0)
	else:
		var h: Vector2i = main.hover
		if world.inb(h.x, h.y):
			draw_rect(Rect2(Vector2(h) * cs, Vector2(cs, cs)), Color(1, 1, 1, 0.55), false, 1.5)
	for c in chips:
		draw_rect(Rect2(c.p, Vector2(c.s, c.s)), c.c)
	var font := ThemeDB.fallback_font
	for p in pops:
		var a := clampf(p.l, 0.0, 1.0)
		draw_string_outline(font, p.p, p.t, HORIZONTAL_ALIGNMENT_CENTER, -1, 12, 4, Color(0.1, 0.07, 0.05, a))
		draw_string(font, p.p, p.t, HORIZONTAL_ALIGNMENT_CENTER, -1, 12, Color(p.c, a))
