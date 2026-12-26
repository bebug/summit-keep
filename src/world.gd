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
const ROOF := 6

var cell := PackedByteArray()
var ore := PackedByteArray()
var mark := PackedByteArray()
var seen := PackedByteArray()
var floor_row := PackedInt32Array()
var top_row := PackedInt32Array()
var peak_x := 182
var keep_cell := Vector2i.ZERO
var hall := Rect2i()
var img: Image
var tex: ImageTexture
var astar := AStarGrid2D.new()
var marked := {}
var claimed := {}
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
	cell.fill(AIR)
	ore.fill(0)
	mark.fill(0)
	seen.fill(0)
	floor_row.resize(W)
	top_row.resize(W)
	for x in W:
		var f := _profile(x)
		if x > 3 and x < peak_x - 4 and not _near_wall(x) and (x < CAVE_X0 - 2 or x > CAVE_X1 + 2):
			f += int(round(n_bump.get_noise_1d(x * 2.0) * 1.3))
		floor_row[x] = f
		top_row[x] = f
		if x >= CAVE_X0 and x <= CAVE_X1:
			top_row[x] = f - CAVE_H - ROOF + int(round(n_bump.get_noise_1d(x * 3.0 + 50.0)))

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
			if t == DEEP and n_cry.get_noise_2d(x, y) > 0.62:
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
		if dist[i] <= 2:
			cell[i] = MANTLE
			ore[i] = 0
			seen[i] = 1
		elif dist[i] <= 5 + int(n_strata.get_noise_1d((i % W) * 4.0) * 1.5) and i / W < 90:
			cell[i] = SOIL
			ore[i] = 0

	# keep hall under the summit
	hall = Rect2i(peak_x - 6, 17, 12, 3)
	for y in range(hall.position.y, hall.end.y):
		for x in range(hall.position.x, hall.end.x):
			if cell[idx(x, y)] != MANTLE:
				cell[idx(x, y)] = TUNNEL
				ore[idx(x, y)] = 0
	keep_cell = Vector2i(peak_x, floor_row[peak_x] - 1)
	for y in range(hall.position.y - 1, hall.end.y + 1):
		for x in range(hall.position.x - 1, hall.end.x + 1):
			_reveal(x, y, 3)

	_build_astar()
	_build_image()


func _build_astar() -> void:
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


func _px(x: int, y: int) -> void:
	var i := idx(x, y)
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
	return c >= SOIL and c <= DEEP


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


## Tunnel cell next to the given cell from which a dwarf can dig it, or (-1,-1).
func job_spot(x: int, y: int) -> Vector2i:
	for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if get_c(x + d.x, y + d.y) == TUNNEL:
			return Vector2i(x + d.x, y + d.y)
	return Vector2i(-1, -1)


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
	astar.set_point_solid(Vector2i(x, y), false)
	_px(x, y)
	_reveal(x, y, 2)
	return gain


func flush() -> void:
	if dirty:
		tex.update(img)
		dirty = false


func stats() -> Dictionary:
	var s := {}
	for i in W * H:
		var k: String = ROCK_NAME[cell[i]]
		s[k] = s.get(k, 0) + 1
		if ore[i] > 0:
			s[ORE_NAME[ore[i]]] = s.get(ORE_NAME[ore[i]], 0) + 1
	return s
