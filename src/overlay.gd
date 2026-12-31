extends Node2D
## World-space drawing on top of the terrain: keep, selection, hover, particles, popups.

const HIT_TIME := 0.95
const HIT_FALL := 150.0
const SPARK_FALL := 190.0
const SPARK_TAIL := Rect2(0.5, 0, 31, 24)  ## in its picture, 8 pixels for a unit of the world
const SPARK_HEAD := Rect2(36, 0, 24, 24)
const CHIP_COL := [Color.WHITE, Color(0.55, 0.53, 0.48), Color(0.58, 0.43, 0.28), Color(0.84, 0.76, 0.58), Color(0.66, 0.57, 0.57), Color(0.36, 0.4, 0.47), Color(0.3, 0.23, 0.35), Color.WHITE]

var main: Node
var world: World
var chips: Array = []
var pops: Array = []
var hits: Array = []  ## damage numbers, they fly off like the sparks of a sparkler
var sparks: Array = []
var side := 1.0  ## where the next number flies, left and right in turn
var t := 0.0
var texts: Node2D
var last_tick := Time.get_ticks_usec()
static var _spark: ImageTexture


func _ready() -> void:
	_make_spark()
	texts = Node2D.new()
	texts.z_index = 11
	texts.draw.connect(_draw_texts)
	add_child(texts)


## Sparks come by the hundred. Smooth lines and circles are a mesh each and cost more than all the rest
## of the picture, so tail and head are painted once, and all sparks together are drawn in one go.
static func _make_spark() -> void:
	if _spark:
		return
	var im := Image.create_empty(64, 24, false, Image.FORMAT_RGBA8)
	im.fill(Color(0.93, 0.36, 0.06, 0.0))
	for y in 24:
		var off := absf(y + 0.5 - 12.0) / 8.0  # from the middle, in units of the world
		for x in 32:
			var col := Color(0.93, 0.36, 0.06, clampf((0.95 - off) * 4.0 + 0.5, 0.0, 1.0))
			var core := clampf((0.6 - off) * 4.0 + 0.5, 0.0, 1.0) * clampf((x - 15.0) * 0.5, 0.0, 1.0)
			im.set_pixel(x, y, Color(col.lerp(Color(1.0, 0.8, 0.3), core), col.a))
		for x in 24:
			var far := Vector2(x + 0.5 - 12.0, y + 0.5 - 12.0).length() / 8.0
			im.set_pixel(x + 36, y, Color(1.0, 0.96, 0.75, clampf((1.2 - far) * 4.0 + 0.5, 0.0, 1.0)))
	_spark = ImageTexture.create_from_image(im)


func _process(dt: float) -> void:
	t += dt
	# words fade by the clock on the wall: a pause or a faster game changes nothing about reading
	var now := Time.get_ticks_usec()
	var real := minf((now - last_tick) / 1e6, 0.1)
	last_tick = now
	for c in chips:
		c["v"] = c["v"] + Vector2(0.0, 420.0 * dt)
		c["p"] = c["p"] + c["v"] * dt
		c["l"] = c["l"] - dt
	chips = chips.filter(func(c): return c.l > 0.0)
	for p in pops:
		p["p"] = p["p"] + Vector2(0.0, -22.0 * real * minf(1.4 / maxf(p["l"], 0.1), 1.0))
		p["l"] = p["l"] - real
	pops = pops.filter(func(p): return p.l > 0.0)
	var fast := maxf(dt, real)  # there may be many numbers: quicker in a faster game
	for p in hits + sparks:
		p["v"] = p["v"] + Vector2(0.0, p["g"] * fast)
		p["p"] = p["p"] + p["v"] * fast
		p["l"] = p["l"] - fast
	hits = hits.filter(func(p): return p.l > 0.0)
	sparks = sparks.filter(func(p): return p.l > 0.0)
	queue_redraw()
	texts.queue_redraw()


func add_chips(pos: Vector2, rock: int, n: int) -> void:
	for k in n:
		chips.append({"p": pos + Vector2(randf_range(-5, 5), randf_range(-5, 5)), "v": Vector2(randf_range(-70, 70), randf_range(-140, -20)), "l": randf_range(0.3, 0.7), "c": CHIP_COL[rock], "s": randf_range(1.0, 2.4)})


func add_pop(pos: Vector2, text: String, col: Color, secs := 1.4) -> void:
	pops.append({"p": pos, "t": text, "c": col, "l": secs})


## A number that flies off in a bow. The larger the share of the health, the larger it is.
func add_damage(pos: Vector2, n: float, share := 0.0, crit := false) -> void:
	if hits.size() >= 50:
		return
	var weight := sqrt(clampf(share * 2.0, 0.0, 1.0))
	var words := Num.short(n) + ("!" if crit else "")
	var size := 10 + 2 * int(weight * 3.5) + (4 if crit else 0)
	var hit := {"p": pos, "t": words, "l": HIT_TIME, "s": size, "c": Color(1.0, 0.42, 0.16) if crit else Color(1.0, 0.86, 0.45).lerp(Color(1.0, 0.98, 0.86), weight),
		"w": ThemeDB.fallback_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size * 4).x * 0.25}
	hits.append(hit)
	if Bounce.calm:
		hit["v"] = Vector2(0.0, -24.0)
		hit["g"] = 0.0
		return
	side = -side
	hit["v"] = Vector2(side * randf_range(45.0, 120.0), randf_range(-120.0, -55.0))
	hit["g"] = HIT_FALL
	add_sparks(pos, (16 if crit else 5) + int(weight * 12.0), 110.0 + 60.0 * weight)


func add_sparks(pos: Vector2, n: int, fast := 130.0) -> void:
	if Bounce.calm:
		return
	for k in n:
		if sparks.size() < 200:
			sparks.append({"p": pos, "v": Vector2.from_angle(randf_range(-PI, 0.0)) * randf_range(50.0, fast), "g": SPARK_FALL, "l": randf_range(0.3, 0.65)})


func _draw_keep() -> void:
	var at := Vector2((world.peak_x + 0.5) * World.CELL, world.floor_row[world.peak_x] * World.CELL)
	# flag on the main tower, cut into strips that wave
	var level: int = main.keep_level
	var pole := at + Vector2(-4, -92 if level < 3 else -124)
	draw_line(pole, pole + Vector2(0, -52), Color(0.3, 0.2, 0.16), 2.4, true)
	var tex := Art.tex("flag")
	var r: Rect2 = Art.AREA["flag"]
	var n := 16
	for k in n:
		var u := float(k) / n
		var part := Vector2(r.size.x / n + 0.15, r.size.y)
		var wave := sin(t * 4.0 - u * 5.0) * 3.2 * u
		var tint := Color.WHITE * (1.0 + 0.16 * cos(t * 4.0 - u * 5.0) * minf(u * 3.0, 1.0))
		draw_texture_rect_region(tex, Rect2(pole + Vector2(0, -40) + r.position + Vector2(u * r.size.x, wave), part),
			Rect2(u * tex.get_width(), 0, tex.get_width() / float(n), tex.get_height()), Color(tint, 1.0))
	var pic := "keep" if level == 1 else "keep_%d" % level
	Art.put(self, pic, at)
	# the archers stand behind the battlements: draw that strip again in front of them
	main.raid.draw_archers(self)
	var ktex := Art.tex(pic)
	var kr: Rect2 = Art.AREA[pic]
	var top := -104.0 if level < 3 else -100.5
	var px := ktex.get_size() / kr.size
	var strips: Array[Rect2] = [Rect2(kr.position.x, -92.0, kr.size.x, 7.5)]
	for k in 5:  # not what stands behind the gaps
		strips.append(Rect2(-36.8 + k * 14.22, top, 8.6, -92.0 - top))
	for strip in strips:
		draw_texture_rect_region(ktex, Rect2(at + strip.position, strip.size), Rect2((strip.position - kr.position) * px, strip.size * px))
	for w: Vector2 in [Vector2(-24, -51), Vector2(8, -51), Vector2(-8, -71), Vector2(31, -41)]:
		Art.put_glow(self, at + w, 15.0, Color(1.0, 0.75, 0.35, 0.22 + 0.06 * sin(t * 2.3 + w.x)))
	main.raid.draw_front(self)
	main.raid.draw_guards(self)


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
		var col := Color(1.0, 0.8, 0.3) if main.mode != "cancel" else Color(0.9, 0.3, 0.25)
		draw_rect(r, Color(col, 0.18))
		draw_rect(r, col, false, 2.0)
		if main.mode == "build":
			var cells := world.floor_cells(a, b)
			for c in cells:
				Art.put(self, "beam", Vector2(c) * cs, Color(0.7, 1.0, 0.7, 0.85) if cells.size() <= main.res["beams"] else Color(1.0, 0.5, 0.45, 0.85))
	elif main.mode == "smite":
		_draw_aim()
	elif main.mode != "build" or main.build_type in ["", "floor"]:
		var h: Vector2i = main.hover
		if world.inb(h.x, h.y):
			draw_rect(Rect2(Vector2(h) * cs, Vector2(cs, cs)), Color(1, 1, 1, 0.55), false, 1.5)
	for c in chips:
		draw_rect(Rect2(c.p, Vector2(c.s, c.s)), c.c)


## Where the lightning would strike, and whom.
func _draw_aim() -> void:
	var raid: Raid = main.raid
	var p: Vector2 = main.mouse_place()
	var locked: bool = main.smite_elf != null
	var e: Elf = main.smite_elf if locked else raid.smite_target(p)
	var col := Color(0.65, 0.88, 1.0) if e and main.res["gold"] >= raid.smite_price() else Color(1.0, 0.45, 0.35)
	var mid: Vector2 = (raid.spot(e) - Vector2(0, 0.8) if e else p) * World.CELL
	var r := Raid.SMITE_REACH * World.CELL
	Art.put_glow(self, mid, r * 1.5, Color(col, 0.35 + 0.1 * sin(t * 6.0)))
	if locked:
		var ring: float = main.smite_ring()
		var factor := Raid.smite_factor(ring)
		if factor > 1.0:
			col = Color(1.0, 0.82, 0.25) if factor == 2.0 else Color(1.0, 0.97, 0.75)
		draw_arc(mid, r, 0.0, TAU, 48, Color(col, 0.25), 1.0, true)
		draw_arc(mid, 11.0, 0.0, TAU, 24, Color.WHITE, 1.8, true)
		draw_arc(mid, lerpf(11.0, r, ring), 0.0, TAU, 48, col, 2.4, true)
		return
	draw_arc(mid, r, 0.0, TAU, 48, Color(col, 0.9), 1.6, true)
	for k in 4:
		var d := Vector2.from_angle(k * PI / 2.0 + t * 0.6)
		draw_line(mid + d * r * 0.8, mid + d * r * 1.15, col, 2.2, true)
	if e:
		draw_arc(mid, 11.0, 0.0, TAU, 24, Color.WHITE, 1.4, true)


## Bars and numbers, in front of everything else in the mountain.
func _draw_texts() -> void:
	if world == null:
		return
	var at := Vector2((world.peak_x + 0.5) * World.CELL, world.floor_row[world.peak_x] * World.CELL)
	var hp: float = main.raid.keep_hp / main.raid.max_hp()
	if hp < 1.0:
		texts.draw_rect(Rect2(at + Vector2(-34, 18), Vector2(60, 5)), Color(0.16, 0.10, 0.12))
		texts.draw_rect(Rect2(at + Vector2(-33, 19), Vector2(58 * hp, 3)), Color(0.9, 0.32, 0.25))
	if world.keep_site:
		var f := world.keep_site.progress / world.keep_site.work_need()
		texts.draw_rect(Rect2(at + Vector2(-34, 12), Vector2(60, 5)), Color(0.16, 0.10, 0.12))
		texts.draw_rect(Rect2(at + Vector2(-33, 13), Vector2(58 * clampf(f, 0.0, 1.0), 3)), Color(1.0, 0.78, 0.3))
	for p in sparks:
		var a := clampf(p.l * 4.0, 0.0, 1.0)
		var v: Vector2 = p.v
		texts.draw_set_transform(p.p, v.angle())
		texts.draw_texture_rect_region(_spark, Rect2(v.length() * -0.06, -1.5, v.length() * 0.06, 3.0), SPARK_TAIL, Color(1, 1, 1, a))
		texts.draw_texture_rect_region(_spark, Rect2(-1.5, -1.5, 3.0, 3.0), SPARK_HEAD, Color(1, 1, 1, a))
	texts.draw_set_transform(Vector2.ZERO)
	for p in hits:
		var a := clampf(p.l * 2.5, 0.0, 1.0)
		var young: float = clampf((HIT_TIME - p.l) / 0.16, 0.0, 1.0)
		var grow := 1.0 if Bounce.calm else 0.5 + 0.5 * young + 0.45 * sin(young * PI)  # bursts out
		Art.put_text(texts, p.p + Vector2(-p.w, p.s * 0.7) * 0.5 * grow, p.t, Color(p.c, a), p.s, grow)
	for p in pops:
		var a := clampf(p.l, 0.0, 1.0)
		Art.put_text(texts, p.p, p.t, Color(p.c, a), 12)
