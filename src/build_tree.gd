class_name BuildTree
extends Control
## Build menu as a tree: left what the mountain gives, right what is made of it.
## Lines show who supplies whom, and how many suppliers one consumer keeps busy.

const COL_W := 318.0
const ROW_H := 64.0
const BOX := Vector2(214, 54)
const TOP := 28.0
const HEAD := ["Raw goods", "First step", "Second step", "Third step", "Traps"]
const TRAPS := 4  ## column
## Place of each building: column and row.
const PLACE := {
	"quarry": Vector2(0, 0), "grove": Vector2(0, 1.7), "mine": Vector2(0, 4.05),
	"stonecutter": Vector2(1, 0), "sawmill": Vector2(1, 1.1), "pitch": Vector2(1, 2.2), "smelter": Vector2(1, 3.3), "copper_smelter": Vector2(1, 4.4), "powder": Vector2(1, 5.5),
	"workshop": Vector2(2, 1.15), "steelworks": Vector2(2, 2.9), "coppersmith": Vector2(2, 4.4),
	"forge": Vector2(3, 2.4),
	"rockfall": Vector2(4, 0), "roller": Vector2(4, 0.89), "trapdoor": Vector2(4, 1.78), "thrower": Vector2(4, 2.67),
	"spout": Vector2(4, 3.56), "steam": Vector2(4, 4.45), "blast": Vector2(4, 5.34), "prism": Vector2(4, 6.23)}

const INK := Color(0.30, 0.20, 0.13)
const GOOD := Color(0.24, 0.50, 0.16)
const SHORT := Color(0.78, 0.16, 0.10)

var main: Node
var boxes := {}  ## type -> Button
var links := []  ## each: from, to, good, need (0 for ammunition and price)
var hovered := ""
var t := 0.0
var drawn_t := -1.0
var drawn_hover := ""
var dots: Control  ## goods that travel along the lit lines
var lit_ways := []


## Units per second that one workplace turns out of its best recipe.
static func rate_out(type: String, good: String) -> float:
	var n := 0.0
	if type == "mine":
		n = Building.MINE_YIELD[World.ORE_KEY.find(good)] if World.ORE_KEY.has(good) else 0.0
	elif type == "forge":
		n = float(Building.BOLT_BATCH) if good == "bolts" else 0.0
	elif Building.GROWS.has(type):
		n = Building.GROWS[type].get(good, 0)
	elif Building.RECIPES.has(type):
		for r: Dictionary in Building.RECIPES[type]:
			n = maxf(n, r["out"].get(good, 0))
	return n / Building.WORK_TIME.get(type, 1.0)


static func rate_in(type: String, good: String) -> float:
	var n := 0.0
	if type == "forge":
		n = Building.BOLT_COST.get(good, 0)
	elif Building.RECIPES.has(type):
		for r: Dictionary in Building.RECIPES[type]:
			n = maxf(n, r["in"].get(good, 0))
	return n / Building.WORK_TIME.get(type, 1.0)


func setup(m: Node, hud: Hud) -> void:
	main = m
	dots = Control.new()
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dots.draw.connect(_draw_dots)
	add_child(dots)
	for type: String in PLACE:
		var b := hud.type_button(type)
		b.custom_minimum_size = BOX
		b.position = Vector2(PLACE[type].x * COL_W, TOP + PLACE[type].y * ROW_H)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.mouse_entered.connect(func(): hovered = type)
		b.mouse_exited.connect(func(): if hovered == type: hovered = "")
		add_child(b)
		boxes[type] = b
		b.set_deferred("size", BOX)  # the theme with the icon size is only known later
	for to: String in PLACE:
		for from: String in PLACE:
			for good: String in Hud.RES_ORDER:
				if from == to or rate_out(from, good) == 0.0:
					continue
				if rate_in(to, good) > 0.0:
					links.append({"from": from, "to": to, "good": good, "need": maxi(1, ceili(rate_in(to, good) / rate_out(from, good) - 0.25))})
				elif Building.AMMO.has(to) and Building.AMMO[to]["res"] == good:
					links.append({"from": from, "to": to, "good": good, "need": 0})
				elif to == "forge" and good == "steel":
					links.append({"from": from, "to": to, "good": good, "need": 0})
				elif PLACE[to].x == TRAPS and good in ["beams", "gears", "pipes", "steel"] and Building.TYPES[to]["cost"].has(good):
					links.append({"from": from, "to": to, "good": good, "need": 0, "price": true})
	custom_minimum_size = Vector2(TRAPS * COL_W + BOX.x + 34.0, TOP + rows() * ROW_H)


static func rows() -> float:
	var n := 0.0
	for type in PLACE:
		n = maxf(n, PLACE[type].y + 1.0)
	return maxf(n, PLACE["forge"].y + 3.1)  # picks hang below the forge


func _process(dt: float) -> void:
	if is_visible_in_tree():
		t += dt
		dots.queue_redraw()
		# the lines are costly meshes, so they are only built again when something may have changed
		if hovered != drawn_hover or t - drawn_t > 0.5:
			drawn_hover = hovered
			drawn_t = t
			queue_redraw()


func _draw_dots() -> void:
	for pts: PackedVector2Array in lit_ways:
		for i in 3:
			var u := fmod(t * 0.45 + i / 3.0, 1.0) * (pts.size() - 1.01)
			Art.put_dot(dots, pts[int(u)].lerp(pts[int(u) + 1], fmod(u, 1.0)), 3.6, INK)


## Goods per second that running workplaces make and use.
func _supply(good: String) -> float:
	var n := 0.0
	for b: Building in main.world.buildings:
		if b.built and b.worker and (b.type != "mine" or World.ORE_KEY[b.kind] == good):
			n += rate_out(b.type, good) * b.times()
	return n


func _use(good: String) -> float:
	var n := 0.0
	for b: Building in main.world.buildings:
		if b.built and b.worker:
			n += rate_in(b.type, good) * b.times()
	return n


## Free height near `y` to pass the boxes of a column.
func _gap(column: int, y: float) -> float:
	var best := y
	var least := INF
	var taken := []
	for type: String in PLACE:
		if PLACE[type].x == column:
			var top: float = TOP + PLACE[type].y * ROW_H
			taken.append(Vector2(top, top + BOX.y + (3.0 * 46.0 + 5.0 if type == "forge" else 0.0)))
	for a: Vector2 in taken:
		for to: float in [a.y + 9.0, a.x - 9.0]:
			if absf(to - y) < least and to > TOP and not taken.any(func(b: Vector2): return to > b.x - 4.0 and to < b.y + 4.0):
				least = absf(to - y)
				best = to
	return best


## Way of a line that never runs behind a box in between.
func _route(p: Vector2, q: Vector2, from: int, to: int, n: int) -> PackedVector2Array:
	var stops := [p]
	for c in range(from + 1, to):
		var y := _gap(c, lerpf(p.y, q.y, float(c - from) / (to - from))) + (n % 3 - 1) * 4.0
		stops.append(Vector2(c * COL_W - 14.0, y))
		stops.append(Vector2(c * COL_W + BOX.x + 44.0, y))
	stops.append(q)
	var out := PackedVector2Array()
	for k in range(0, stops.size() - 1, 2):
		var a: Vector2 = stops[k]
		var b: Vector2 = stops[k + 1]
		var reach := maxf((b.x - a.x) * 0.5, 8.0)
		for i in 17:
			out.append(a.bezier_interpolate(a + Vector2(reach, 0), b - Vector2(reach, 0), b, i / 16.0))
	return out


func _draw() -> void:
	var font := get_theme_font("font", "Label")
	for k in HEAD.size():
		draw_string(font, Vector2(k * COL_W + 4, 18), HEAD[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)
	lit_ways.clear()
	var slot := {}  # links already drawn into a box
	var count := {}
	# beams that a trap costs only show while the mouse is on it
	var shown := links.filter(func(l: Dictionary): return not (l.has("price") and l["good"] == "beams") or hovered in [l["from"], l["to"]])
	for l: Dictionary in shown:
		count[l["to"]] = count.get(l["to"], 0) + 1
	for l: Dictionary in shown:
		var lit: bool = hovered in [l["from"], l["to"]]
		var a: Control = boxes[l["from"]]
		var b: Control = boxes[l["to"]]
		var n: int = slot.get(l["to"], 0)
		slot[l["to"]] = n + 1
		var p := a.position + Vector2(BOX.x, BOX.y * 0.5)
		var q := b.position + Vector2(0, BOX.y * 0.5 + (n - (count[l["to"]] - 1) * 0.5) * 21.0)
		var faint := 0.22 if hovered != "" and not lit else 0.75
		var col: Color = Color(Hud.RES_COL[l["good"]].darkened(0.15), faint + (0.25 if lit else 0.0))
		# goods travel along the line from supplier to consumer
		var end := q + Vector2(-60.0 if l["need"] > 0 else -30.0, 0)
		var pts := _route(p, end, int(PLACE[l["from"]].x), int(PLACE[l["to"]].x), Hud.RES_ORDER.find(l["good"]))
		draw_polyline(pts, Color(INK, col.a * 0.6), 5.0 if lit else 3.6, true)
		draw_polyline(pts, col, 3.4 if lit else 2.2, true)
		if lit:
			lit_ways.append(pts)
		var ink := INK
		if l["need"] > 0 and main.count_built(l["to"]) > 0:
			ink = GOOD if _supply(l["good"]) >= _use(l["good"]) * 0.95 else SHORT
		ink.a = clampf(faint + 0.25, 0.0, 1.0)
		draw_texture_rect(Hud.icon(l["good"]), Rect2(q + Vector2(-26, -10), Vector2(20, 20)), false, Color(1, 1, 1, ink.a))
		if l["need"] > 0:
			draw_string(font, q + Vector2(-56, 6), "%d x" % l["need"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
