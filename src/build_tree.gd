class_name BuildTree
extends Control
## Build menu in three parts: living, production, traps. Production is a tree: left what the mountain
## gives, right what is made of it. Lines show who supplies whom, and how many suppliers one consumer
## keeps busy. Taller than the screen, so it sits in a scroll box.

const COL_W := 496.0
const ROW_H := 104.0
const BOX := Vector2(330, 88)
const WIDTH := COL_W * 3.0 + 330.0 + 6.0
const PICK := Vector2(330, 48)  ## picks hang below the forge
const PICK_STEP := 52.0
const EDGE := 6.0  ## room for the frames around lit boxes
const TITLE := 50.0  ## height of the heading of a part
const SHELF := 98.0  ## step between rows of boxes that no lines join
const LIVING := 0.0
const PRODUCTION := LIVING + TITLE + SHELF * 2.0 + 18.0
const TOP := PRODUCTION + TITLE + 32.0  ## first row of the tree
const PARTS := ["Living", "Production", "Traps"]
const HINT := {"Living": "Beds, food and room for goods", "Production": "At the lower right of each box: what it makes. Numbers at the lines: suppliers for one workplace", "Traps": "At the lower right of each box: its ammunition"}
const HEAD := ["Raw goods", "First step", "Second step", "Third step"]
## Place of each building in the tree: column and row.
const PLACE := {
	"quarry": Vector2(0, 0), "grove": Vector2(0, 1.5), "mine": Vector2(0, 3.5),
	"stonecutter": Vector2(1, 0), "sawmill": Vector2(1, 1), "pitch": Vector2(1, 2), "smelter": Vector2(1, 3), "copper_smelter": Vector2(1, 4), "powder": Vector2(1, 5),
	"workshop": Vector2(2, 1.25), "steelworks": Vector2(2, 2.75), "coppersmith": Vector2(2, 4),
	"forge": Vector2(3, 1.75)}
const TRAP_ROW := ["rockfall", "thrower", "roller", "trapdoor", "spout", "steam", "blast", "prism"]
const MAKES := {"quarry": "stone", "grove": "wood", "stonecutter": "blocks", "sawmill": "beams", "pitch": "pitch", "smelter": "iron", "copper_smelter": "copper", "powder": "powder",
	"workshop": "gears", "steelworks": "steel", "coppersmith": "pipes", "forge": "bolts", "farm": "food", "kitchen": "meals", "brewery": "beer"}

const INK := Color(0.30, 0.20, 0.13)
const GOOD := Color(0.24, 0.50, 0.16)
const SHORT := Color(0.78, 0.16, 0.10)

var main: Node
var boxes := {}  ## type -> Button
var links := []  ## each: from, to, good, need (0 for ammunition and price)
var depth := -1  ## what lies deeper is not shown, see Building.DEPTH
var traps_y := 0.0  ## top of the part with the traps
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
		_add_box(type, hud.type_button(type), Vector2(PLACE[type].x * COL_W, TOP + PLACE[type].y * ROW_H))
	for k in TRAP_ROW.size():
		_add_box(TRAP_ROW[k], hud.type_button(TRAP_ROW[k]), Vector2(k % 4 * COL_W, 0))
	for to: String in PLACE.keys() + TRAP_ROW:
		for from: String in PLACE:
			for good: String in Hud.RES_ORDER:
				if from == to or rate_out(from, good) == 0.0:
					continue
				if rate_in(to, good) > 0.0:
					links.append({"from": from, "to": to, "good": good, "need": maxi(1, ceili(rate_in(to, good) / rate_out(from, good) - 0.25))})
				elif to == "forge" and good == "steel":
					links.append({"from": from, "to": to, "good": good, "need": 0})
				elif TRAP_ROW.has(to) and (Building.AMMO.has(to) and Building.AMMO[to]["res"] == good or Building.TYPES[to]["cost"].has(good)):
					links.append({"from": from, "to": to, "good": good, "need": 0, "trap": true})
	arrange(0)


func part_y(part: String) -> float:
	return {"Living": LIVING, "Production": PRODUCTION, "Traps": traps_y}[part]


## Shows only what the clan can know of. The part with the traps moves up below the tree.
func arrange(to: int) -> void:
	if to == depth:
		return
	depth = to
	var rows := 0.0
	for type: String in PLACE:
		boxes[type].visible = _shown(type)
		if _shown(type):
			rows = maxf(rows, PLACE[type].y + 1.0)
	traps_y = TOP + ROW_H * rows + 14.0
	var n := 0
	for type: String in TRAP_ROW:
		boxes[type].visible = _shown(type)
		if _shown(type):
			boxes[type].position = Vector2(EDGE + n % 4 * COL_W, traps_y + TITLE + n / 4 * SHELF)
			n += 1
	custom_minimum_size = Vector2(WIDTH, traps_y + TITLE + SHELF * ceilf(n / 4.0))
	queue_redraw()


func _shown(type: String) -> bool:
	return Building.DEPTH.get(type, 0) <= depth


## Puts a building outside the chains into the first part.
func add_living(type: String, b: PriceButton, column: int, row: int, wide := BOX.x) -> void:
	_add_box(type, b, Vector2(column * COL_W, LIVING + TITLE + row * SHELF), wide)


func _add_box(type: String, b: PriceButton, at: Vector2, wide := BOX.x) -> void:
	b.card = true
	b.expand_icon = true  # tall pictures must not stretch the box
	b.custom_minimum_size = Vector2(wide, BOX.y)
	b.position = at + Vector2(EDGE, 0)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_constant_override("icon_max_width", 84)
	b.add_theme_constant_override("h_separation", 10)
	if Building.AMMO.has(type):
		b.badge = Hud.icon(Building.AMMO[type]["res"])
	elif MAKES.has(type):
		b.badge = Hud.icon(MAKES[type])
	b.mouse_entered.connect(func(): hovered = type)
	b.mouse_exited.connect(func(): if hovered == type: hovered = "")
	add_child(b)
	boxes[type] = b
	b.set_deferred("size", Vector2(wide, BOX.y))  # the theme with the icon size is only known later


func _process(dt: float) -> void:
	if is_visible_in_tree():
		t += dt
		dots.queue_redraw()
		# the lines are costly meshes, so they are only built again when something may have changed
		if hovered != drawn_hover or t - drawn_t > 0.5:
			drawn_hover = hovered
			drawn_t = t
			queue_redraw()


static func _frame() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false  # boxes one cannot afford are half transparent
	sb.border_color = Color("d9822b")
	sb.set_border_width_all(7)
	sb.set_corner_radius_all(9)
	return sb


func _draw_dots() -> void:
	for pts: PackedVector2Array in lit_ways:
		for i in 3:
			var u := fmod(t * 0.45 + i / 3.0, 1.0) * (pts.size() - 1.01)
			Art.put_dot(dots, pts[int(u)].lerp(pts[int(u) + 1], fmod(u, 1.0)), 4.6, INK)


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
			taken.append(Vector2(top, top + BOX.y + (3.0 * PICK_STEP + 4.0 if type == "forge" else 0.0)))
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
		stops.append(Vector2(EDGE + c * COL_W - 14.0, y))
		stops.append(Vector2(EDGE + c * COL_W + BOX.x + 24.0, y))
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
	for part: String in PARTS:
		var y := part_y(part)
		if y > 0.0:
			draw_line(Vector2(EDGE, y - 8), Vector2(WIDTH, y - 8), Color(INK, 0.35), 2.0)
		draw_string(font, Vector2(EDGE, y + 32), part, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, INK)
		var past := font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 22.0
		draw_string(font, Vector2(EDGE + past, y + 31), HINT[part], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(INK, 0.75))
	for k in HEAD.size():
		draw_string(font, Vector2(EDGE + k * COL_W, TOP - 12), HEAD[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(INK, 0.9))
	var known := links.filter(func(l: Dictionary): return _shown(l["from"]) and _shown(l["to"]))
	# frames around everything that belongs to the box under the mouse
	if hovered != "":
		var kin := {hovered: true}
		for l: Dictionary in known:
			if hovered in [l["from"], l["to"]]:
				kin[l["from"]] = true
				kin[l["to"]] = true
		for type: String in kin:
			if kin.size() > 1:
				draw_style_box(_frame(), Rect2(boxes[type].position, boxes[type].size).grow(5.0))
	lit_ways.clear()
	var slot := {}  # links already drawn into a box
	var count := {}
	var shown := known.filter(func(l: Dictionary): return not l.has("trap"))  # frames are enough for traps
	for l: Dictionary in shown:
		count[l["to"]] = count.get(l["to"], 0) + 1
	for l: Dictionary in shown:
		var lit: bool = hovered in [l["from"], l["to"]]
		var a: Control = boxes[l["from"]]
		var b: Control = boxes[l["to"]]
		var n: int = slot.get(l["to"], 0)
		slot[l["to"]] = n + 1
		var p := a.position + Vector2(BOX.x, BOX.y * 0.5)
		var q := b.position + Vector2(0, BOX.y * 0.5 + (n - (count[l["to"]] - 1) * 0.5) * 27.0)
		var faint := 0.18 if hovered != "" and not lit else 0.75
		var col: Color = Color(Hud.RES_COL[l["good"]].darkened(0.15), faint + (0.25 if lit else 0.0))
		# goods travel along the line from supplier to consumer
		var end := q + Vector2(-74.0 if l["need"] > 0 else -38.0, 0)
		var pts := _route(p, end, int(PLACE[l["from"]].x), int(PLACE[l["to"]].x), Hud.RES_ORDER.find(l["good"]))
		draw_polyline(pts, Color(INK, col.a * 0.6), 6.5 if lit else 4.6, true)
		draw_polyline(pts, col, 4.6 if lit else 3.0, true)
		if lit:
			lit_ways.append(pts)
		var ink := INK
		if l["need"] > 0 and main.count_built(l["to"]) > 0:
			ink = GOOD if _supply(l["good"]) >= _use(l["good"]) * 0.95 else SHORT
		ink.a = clampf(faint + 0.25, 0.0, 1.0)
		draw_texture_rect(Hud.icon(l["good"]), Rect2(q + Vector2(-34, -13), Vector2(26, 26)), false, Color(1, 1, 1, ink.a))
		if l["need"] > 0:
			draw_string(font, q + Vector2(-68, 7), "%d x" % l["need"], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, ink)
