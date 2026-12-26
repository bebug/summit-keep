class_name World
extends RefCounted
## Cell grid of the mountain: rock types, ores, designations, fog, pathfinding.

const W := 240
const H := 140
const CELL := 16

const AIR := 0
const MANTLE := 1
const SOIL := 2
const LIME := 3
const GRANITE := 4
const BASALT := 5
const DEEP := 6
const TUNNEL := 7

const ORE_COAL := 1
const ORE_IRON := 2
const ORE_GOLD := 3
const ORE_CRYSTAL := 4

const ROCK_NAME := ["Sky", "Mantle rock", "Soil", "Limestone", "Granite", "Basalt", "Deep stone", "Tunnel"]
const DIG_TIME := [0.0, 0.0, 1.4, 2.6, 4.2, 6.0, 8.5, 0.0]
const PICK_TIER := [0, 99, 0, 0, 1, 2, 3, 0]
const PICK_NAME := ["Stone pick", "Iron pick", "Steel pick", "Crystal pick"]
const ORE_NAME := ["", "Coal", "Iron ore", "Gold", "Crystal"]
const ORE_KEY := ["", "coal", "iron_ore", "gold", "crystal"]

## Walking surface of the elves, x = column, value = first solid row under the path.
const PROFILE := [
	Vector2i(0, 128), Vector2i(22, 122), Vector2i(40, 110), Vector2i(54, 107),
	Vector2i(54, 95), Vector2i(72, 91), Vector2i(90, 80), Vector2i(102, 78),
	Vector2i(102, 64), Vector2i(116, 60), Vector2i(136, 50), Vector2i(146, 48),
	Vector2i(146, 37), Vector2i(164, 27), Vector2i(176, 15), Vector2i(182, 12),
	Vector2i(188, 13), Vector2i(194, 26), Vector2i(204, 46), Vector2i(220, 60),
	Vector2i(240, 66)]
const CAVE_X0 := 114
const CAVE_X1 := 138
const CAVE_H := 4
const CAVE_WALL := 8  ## only in the data texture: rock wall behind the open cave
const KEEP_HALF := 3  ## level ground on each side of the keep, in cells

## Tunnel fittings (bit flags). A ladder lets dwarves move between its cell and the one above.
const LADDER := 1
const PLANK := 2
const LAMP := 4
const LAMP_SPACING := 6
const LIGHT_RANGE := 8

## Offsets from a dig order to where the dwarf may stand; the last three reach upwards.
const DIG_SPOTS := [
	Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1),
	Vector2i(0, 2), Vector2i(-1, 1), Vector2i(1, 1)]

var cell := PackedByteArray()
var ore := PackedByteArray()
var mark := PackedByteArray()
var seen := PackedByteArray()
var fit := PackedByteArray()
var fit_version := 0
var lamps: Array[Vector2i] = []
var light_img: Image
var light_tex: ImageTexture
var light_dirty := false
var buildings: Array[Building] = []
var occupied := {}  ## cell -> Building
var floor_row := PackedInt32Array()
var top_row := PackedInt32Array()
var peak_x := 182
var keep_cell := Vector2i.ZERO
var hall := Rect2i()
var img: Image
var tex: ImageTexture
var astar := TunnelPath.new()
var marked := {}
var claimed := {}
var backdrop := {}  ## open cell in front of the cave wall -> darkness 0..1
var dirty := false


func idx(x: int, y: int) -> int:
	return y * W + x


func inb(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < W and y < H


func get_c(x: int, y: int) -> int:
	if not inb(x, y):
		return MANTLE
	return cell[idx(x, y)]


func is_solid(t: int) -> bool:
	return t >= MANTLE and t <= DEEP


func _profile(x: int) -> int:
	for k in range(PROFILE.size() - 1):
		var a: Vector2i = PROFILE[k]
		var b: Vector2i = PROFILE[k + 1]
		if b.x > a.x and x >= a.x and x < b.x:
			return int(round(lerpf(a.y, b.y, float(x - a.x) / float(b.x - a.x))))
	return PROFILE[PROFILE.size() - 1].y


func _near_wall(x: int) -> bool:
	for k in range(PROFILE.size() - 1):
		if PROFILE[k].x == PROFILE[k + 1].x and absi(PROFILE[k].x - x) < 3:
			return true
	return false


func in_cave(x: int, y: int) -> bool:
	return x >= CAVE_X0 and x <= CAVE_X1 and y >= floor_row[x] - CAVE_H and y < floor_row[x]


func generate(seed_: int) -> void:
	var n_bump := FastNoiseLite.new()
	n_bump.seed = seed_
	n_bump.frequency = 0.08
	var n_strata := FastNoiseLite.new()
	n_strata.seed = seed_ + 3
	n_strata.frequency = 0.03
	var n_coal := FastNoiseLite.new()
	n_coal.seed = seed_ + 7
	n_coal.frequency = 0.12
	var n_iron := FastNoiseLite.new()
	n_iron.seed = seed_ + 13
	n_iron.frequency = 0.1
	var n_gold := FastNoiseLite.new()
	n_gold.seed = seed_ + 21
	n_gold.frequency = 0.03
	n_gold.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var n_cry := FastNoiseLite.new()
	n_cry.seed = seed_ + 31
	n_cry.frequency = 0.14

	cell.resize(W * H)
	ore.resize(W * H)
	mark.resize(W * H)
	seen.resize(W * H)
	fit.resize(W * H)
	cell.fill(AIR)
	ore.fill(0)
	mark.fill(0)
	seen.fill(0)
	fit.fill(0)
	floor_row.resize(W)
	top_row.resize(W)
	for x in W:
		var f := _profile(x)
		if x > 3 and x < peak_x - 4 and not _near_wall(x) and (x < CAVE_X0 - 2 or x > CAVE_X1 + 2):
			f += int(round(n_bump.get_noise_1d(x * 2.0) * 1.3))
		floor_row[x] = f
		top_row[x] = f
		if x >= CAVE_X0 and x <= CAVE_X1:
			# thin lip at the entrance, thickest past the middle
			var u := float(x - CAVE_X0) / (CAVE_X1 - CAVE_X0)
			var roof := 3.0 + 5.0 * sin(PI * 0.75 * u)
			top_row[x] = f - CAVE_H - int(round(roof + n_bump.get_noise_1d(x * 3.0 + 50.0)))

	_level_summit()

	for y in H:
		for x in W:
			if y < top_row[x] or in_cave(x, y):
				continue
			var i := idx(x, y)
			var sv := float(y) + n_strata.get_noise_2d(x, y * 0.6) * 12.0
			var t := LIME
			if sv > 112.0:
				t = DEEP
			elif sv > 88.0:
				t = BASALT
			elif sv > 54.0:
				t = GRANITE
			cell[i] = t
			var o := 0
			if (t == LIME or t == GRANITE) and n_coal.get_noise_2d(x, y) > 0.45:
				o = ORE_COAL
			if (t == GRANITE or t == BASALT) and n_iron.get_noise_2d(x + 300, y) > 0.5:
				o = ORE_IRON
			if (t == BASALT or t == DEEP) and n_gold.get_noise_2d(x, y * 1.5) > 0.86:
				o = ORE_GOLD
			if (t == DEEP or t == BASALT) and n_cry.get_noise_2d(x, y) > 0.62:
				o = ORE_CRYSTAL
			ore[i] = o

	# distance (8-neighbour steps) from open air: mantle <= 2, soil band beyond it
	var dist := PackedInt32Array()
	dist.resize(W * H)
	dist.fill(9999)
	var queue := PackedInt32Array()
	for i in W * H:
		if cell[i] == AIR:
			dist[i] = 0
			queue.append(i)
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		var x := i % W
		var y := i / W
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var xx := x + dx
				var yy := y + dy
				if inb(xx, yy):
					var j := idx(xx, yy)
					if dist[j] > dist[i] + 1:
						dist[j] = dist[i] + 1
						queue.append(j)
	for i in W * H:
		if not is_solid(cell[i]):
			continue
		var over_cave: bool = i % W >= CAVE_X0 and i % W <= CAVE_X1 and i / W < floor_row[i % W]
		if dist[i] <= 2 or over_cave:
			cell[i] = MANTLE
			ore[i] = 0
			seen[i] = 1
		elif dist[i] <= 5 + int(n_strata.get_noise_1d((i % W) * 4.0) * 1.5) and i / W < 90:
			cell[i] = SOIL
			ore[i] = 0

	_build_backdrop()

	# keep hall under the summit
	hall = Rect2i(peak_x - 6, 17, 12, 3)
	for y in range(hall.position.y, hall.end.y):
		for x in range(hall.position.x, hall.end.x):
			if cell[idx(x, y)] != MANTLE:
				cell[idx(x, y)] = TUNNEL
				ore[idx(x, y)] = 0
	# every pick must be affordable with the rock the previous pick can dig
	_ensure_ore(0, LIME, ORE_COAL, 12, seed_)
	_ensure_ore(0, LIME, ORE_IRON, 12, seed_)
	_ensure_ore(1, GRANITE, ORE_COAL, 25, seed_)
	_ensure_ore(1, GRANITE, ORE_IRON, 25, seed_)
	_ensure_ore(2, BASALT, ORE_CRYSTAL, 8, seed_)
	keep_cell = Vector2i(peak_x, floor_row[peak_x] - 1)
	for y in range(hall.position.y - 1, hall.end.y + 1):
		for x in range(hall.position.x - 1, hall.end.x + 1):
			_reveal(x, y, 3)

	_build_astar()
	_build_image()
	for x in [hall.position.x + 3, hall.end.x - 3]:
		_add_lamp(Vector2i(x, hall.position.y + 1))


## Adds small veins until `want` ore cells can be reached from the hall with the given pick.
func _ensure_ore(tier: int, rock: int, kind: int, want: int, seed_: int) -> void:
	var start := hall.position + hall.size / 2
	var visited := {start: true}
	var queue: Array[Vector2i] = [start]
	var free: Array[Vector2i] = []
	var have := 0
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		var i := idx(c.x, c.y)
		if ore[i] == kind:
			have += 1
		elif cell[i] == rock and ore[i] == 0:
			free.append(c)
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if inb(n.x, n.y) and not visited.has(n) and PICK_TIER[cell[idx(n.x, n.y)]] <= tier and cell[idx(n.x, n.y)] != AIR:
				visited[n] = true
				queue.append(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 31 + kind * 7 + tier
	while have < want and not free.is_empty():
		var c: Vector2i = free[rng.randi_range(0, free.size() - 1)]
		for d in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
			var n: Vector2i = c + d
			if have < want and free.has(n):
				ore[idx(n.x, n.y)] = kind
				free.erase(n)
				have += 1


## Rock wall behind the cave and behind the gap up to the next climbing wall.
## It ties the cave roof to the mountain; the path in front stays open.
func _build_backdrop() -> void:
	var end := CAVE_X1 + 1
	while end < W - 1 and floor_row[end] > floor_row[CAVE_X1] - CAVE_H:
		end += 1
	for x in range(CAVE_X0, end):
		var top := floor_row[x] - CAVE_H
		var dark := clampf(minf(x - CAVE_X0, CAVE_X1 - x) / 6.0, 0.0, 1.0)
		if x > CAVE_X1:
			var u := float(x - CAVE_X1) / (end - CAVE_X1)
			top = int(round(lerpf(top_row[CAVE_X1], floor_row[end], u)))
			dark = 0.0
		for y in range(top, floor_row[x]):
			if cell[idx(x, y)] == AIR:
				backdrop[Vector2i(x, y)] = dark


## Flat ground under the keep; the shoulders drop at most one cell per column.
func _level_summit() -> void:
	var row := floor_row[peak_x]
	for x in range(peak_x - KEEP_HALF, peak_x + KEEP_HALF + 1):
		floor_row[x] = row
		top_row[x] = row
	for side in [-1, 1]:
		var x: int = peak_x + side * (KEEP_HALF + 1)
		while x >= 0 and x < W and floor_row[x] > floor_row[x - side] + 1:
			floor_row[x] = floor_row[x - side] + 1
			top_row[x] = floor_row[x]
			x += side


func _build_astar() -> void:
	astar.world_ref = weakref(self)
	astar.region = Rect2i(0, 0, W, H)
	astar.cell_size = Vector2(1, 1)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar.update()
	for y in H:
		for x in W:
			if cell[idx(x, y)] != TUNNEL:
				astar.set_point_solid(Vector2i(x, y), true)


func _build_image() -> void:
	img = Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			_px(x, y)
	tex = ImageTexture.create_from_image(img)
	light_img = Image.create(W, H, false, Image.FORMAT_R8)
	light_tex = ImageTexture.create_from_image(light_img)


func _px(x: int, y: int) -> void:
	var i := idx(x, y)
	if backdrop.has(Vector2i(x, y)):
		img.set_pixel(x, y, Color8(CAVE_WALL, int(backdrop[Vector2i(x, y)] * 255.0), 0, 255))
		return
	img.set_pixel(x, y, Color8(cell[i], ore[i], mark[i], 255 if seen[i] else 0))
	dirty = true


func _reveal(cx: int, cy: int, r: int) -> void:
	for y in range(cy - r, cy + r + 1):
		for x in range(cx - r, cx + r + 1):
			if inb(x, y) and (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r + 1:
				var i := idx(x, y)
				if not seen[i]:
					seen[i] = 1
					if img:
						_px(x, y)


func can_mark(x: int, y: int) -> bool:
	var c := get_c(x, y)
	# the floor under a building stays
	return c >= SOIL and c <= DEEP and not occupied.has(Vector2i(x, y - 1))


func set_mark(x: int, y: int, on: bool) -> void:
	if not inb(x, y):
		return
	var i := idx(x, y)
	if on and can_mark(x, y):
		mark[i] = 1
		marked[i] = true
	elif not on and mark[i]:
		mark[i] = 0
		marked.erase(i)
	else:
		return
	_px(x, y)


## Tunnel cell from which a dwarf can dig the given cell, or (-1,-1).
## Prefers cells with footing, so that few ladders are needed.
func job_spot(x: int, y: int) -> Vector2i:
	var fallback := Vector2i(-1, -1)
	for d: Vector2i in DIG_SPOTS:
		var s := Vector2i(x, y) + d
		if get_c(s.x, s.y) != TUNNEL:
			continue
		# reaching up needs a free cell between dwarf and rock
		if (d.y == 2 or (d.y == 1 and d.x != 0)) and get_c(s.x, s.y - 1) != TUNNEL:
			continue
		if supported(s):
			return s
		if fallback.x < 0:
			fallback = s
	return fallback


func has_fit(c: Vector2i, flag: int) -> bool:
	return inb(c.x, c.y) and (fit[idx(c.x, c.y)] & flag) != 0


## True if a dwarf can stand in this cell: rock, a ladder or a plank carries it.
func supported(c: Vector2i) -> bool:
	var below := c + Vector2i.DOWN
	return is_solid(get_c(below.x, below.y)) or has_fit(below, LADDER) or has_fit(c, LADDER | PLANK)


func add_fit(c: Vector2i, flag: int) -> void:
	if get_c(c.x, c.y) != TUNNEL or has_fit(c, flag):
		return
	fit[idx(c.x, c.y)] |= flag
	fit_version += 1


## Why a building cannot stand here, or "" if it can.
func place_error(r: Rect2i) -> String:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if get_c(x, y) != TUNNEL:
				return "Needs a dug chamber of %d x %d cells" % [r.size.x, r.size.y]
			if occupied.has(Vector2i(x, y)):
				return "Another building is in the way"
	for x in range(r.position.x, r.end.x):
		if not is_solid(get_c(x, r.end.y)):
			return "Needs solid floor"
		if has_fit(Vector2i(x, r.position.y), LADDER) and has_fit(Vector2i(x, r.position.y - 1), LADDER):
			return "Would block a ladder"
	return ""


## Starts a construction site. Scaffolding inside the chamber is cleared away.
func place(type: String, r: Rect2i) -> Building:
	var b := Building.new(type, r)
	buildings.append(b)
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			occupied[Vector2i(x, y)] = b
			fit[idx(x, y)] &= ~(LADDER | PLANK)
	for x in range(r.position.x, r.end.x):
		set_mark(x, r.end.y, false)
	fit_version += 1
	return b


func remove_building(b: Building) -> void:
	buildings.erase(b)
	for c in occupied.keys():
		if occupied[c] == b:
			occupied.erase(c)


## True if a ladder or plank is missing for the step between two neighbouring cells.
func step_needs_fit(from: Vector2i, to: Vector2i) -> bool:
	if from.x == to.x:
		return not has_fit(from if from.y > to.y else to, LADDER)
	return not supported(to)


## Builds what the step needs. Returns true if something had to be built.
func prepare_step(from: Vector2i, to: Vector2i) -> bool:
	if not step_needs_fit(from, to):
		return false
	if from.x == to.x:
		add_fit(from if from.y > to.y else to, LADDER)
	else:
		add_fit(to, PLANK)
	return true


## A dwarf steps down into a fresh pit: leave a ladder unless one is close by.
func pit_ladder(c: Vector2i) -> void:
	if occupied.has(c):
		return
	for side in [-1, 1]:
		for k in range(1, 6):
			var n := Vector2i(c.x + side * k, c.y)
			if has_fit(n, LADDER) or has_fit(n + Vector2i.UP, LADDER):
				return
			if get_c(n.x, n.y) != TUNNEL:
				break
	add_fit(c, LADDER)


func _add_lamp(c: Vector2i) -> void:
	add_fit(c, LAMP)
	lamps.append(c)
	_spread_light(c)


## Light flows through tunnels only and stops at the first rock cell.
## Digging never removes light, so keeping the maximum is enough.
func _spread_light(from: Vector2i) -> void:
	var dist := {from: 0}
	var queue: Array[Vector2i] = [from]
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		var v := 1.0 - Vector2(c - from).length() / LIGHT_RANGE
		if v <= 0.0:
			continue
		if v > light_img.get_pixel(c.x, c.y).r:
			light_img.set_pixel(c.x, c.y, Color(v, 0, 0))
			light_dirty = true
		if get_c(c.x, c.y) != TUNNEL or dist[c] >= LIGHT_RANGE:
			continue
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if inb(n.x, n.y) and not dist.has(n):
				dist[n] = dist[c] + 1
				queue.append(n)


func _light_dug_cell(c: Vector2i) -> void:
	var lit := false
	for l in lamps:
		var d := Vector2(l - c).length()
		if d <= LIGHT_RANGE:
			_spread_light(l)
		if d < LAMP_SPACING:
			lit = true
	if not lit:
		_add_lamp(c)


## Turns the cell into tunnel and returns the yield.
func dig(x: int, y: int) -> Dictionary:
	var i := idx(x, y)
	var t := cell[i]
	var gain := {}
	if t >= LIME and t <= DEEP:
		gain["stone"] = 1
	if ore[i] > 0:
		gain[ORE_KEY[ore[i]]] = 1 if ore[i] >= ORE_GOLD else 2
	cell[i] = TUNNEL
	ore[i] = 0
	mark[i] = 0
	marked.erase(i)
	claimed.erase(i)
	var c := Vector2i(x, y)
	astar.set_point_solid(c, false)
	if has_fit(c + Vector2i.UP, LADDER):
		add_fit(c, LADDER)
	_light_dug_cell(c)
	_px(x, y)
	_reveal(x, y, 2)
	return gain


func flush() -> void:
	if dirty:
		tex.update(img)
		dirty = false
	if light_dirty:
		light_tex.update(light_img)
		light_dirty = false


func stats() -> Dictionary:
	var s := {}
	for i in W * H:
		var k: String = ROCK_NAME[cell[i]]
		s[k] = s.get(k, 0) + 1
		if ore[i] > 0:
			s[ORE_NAME[ore[i]]] = s.get(ORE_NAME[ore[i]], 0) + 1
	return s
