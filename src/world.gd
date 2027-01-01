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
const ORE_SULPHUR := 5
const ORE_COPPER := 6
const ORE_WOLFRAM := 7

const ROCK_NAME := ["Sky", "Mantle rock", "Soil", "Limestone", "Granite", "Basalt", "Deep stone", "Tunnel"]
const DIG_TIME := [0.0, 0.0, 1.4, 2.6, 4.2, 6.0, 8.5, 0.0]
const PICK_TIER := [0, 99, 0, 0, 1, 2, 3, 0]
const DIG_FARE := [0, 0, 1, 1, 1, 2, 3, 1]  ## see Dwarf.FARE
const PICK_NAME := ["Stone pick", "Iron pick", "Steel pick", "Crystal pick"]
const ORE_NAME := ["", "Coal", "Iron ore", "Gold", "Crystal", "Sulphur", "Copper ore", "Wolfram ore"]
const ORE_KEY := ["", "coal", "iron_ore", "gold", "crystal", "sulphur", "copper_ore", "wolfram"]

const CAVE_H := 4
const CAVE_WALL := 8  ## only in the data texture: rock wall behind the open cave
const SEAL := 3  ## thickness of the crust below and beside everything
const KEEP_HALF := 3  ## level ground on each side of the keep, in cells

## Tunnel fittings (bit flags). A ladder lets dwarves move between its cell and the one above.
const LADDER := 1
const PLANK := 2
const LAMP := 4
const BEAM := 8  ## wooden floor on the upper edge of its cell
const LAMP_SPACING := 6
const LIGHT_RANGE := 8
const FIRE_RANGE := 6

## Offsets from a dig order to where the dwarf may stand; the last three reach upwards.
const DIG_SPOTS := [
	Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1),
	Vector2i(0, 2), Vector2i(-1, 1), Vector2i(1, 1)]
## The same for laying floor: also from the finished part next to it.
const BEAM_SPOTS := [
	Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 0),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(1, 1), Vector2i(0, 2), Vector2i(0, -1)]
const BEAM_TIME := 1.2

## Veins: large deposits that show only on the back wall of a dug tunnel. Index = ore kind.
const VEIN_ROCK := [[], [LIME, GRANITE], [LIME, GRANITE], [GRANITE, BASALT, DEEP], [BASALT, DEEP], [GRANITE, BASALT], [GRANITE], [GRANITE]]
const VEIN_COUNT := [0, 12, 12, 12, 8, 9, 7, 7]
const VEIN_TIER := [0, 0, 0, 1, 2, 1, 1, 1]  ## the first vein of a kind can be reached with this pick
const VEIN_GAP := 9
## The treasures of the granite: only in the layer itself, not in the hard blocks above it.
## They come first, so that the other veins leave room for them.
const LAYER_ORE := [ORE_COPPER, ORE_WOLFRAM]
const MINE_CELLS := 2  ## a mine must cover at least this many vein cells

## Blocks of harder rock inside each softer layer: rock around them, their own rock, how many,
## and what a rich core can hold. They bar the way to rooms and trap sites until the next pick.
const BLOCKS := [
	{"in": [SOIL, LIME], "rock": GRANITE, "count": 15, "cores": [ORE_IRON, ORE_GOLD, ORE_SULPHUR]},
	{"in": [GRANITE], "rock": BASALT, "count": 16, "cores": [ORE_GOLD, ORE_CRYSTAL]},
	{"in": [BASALT], "rock": DEEP, "count": 14, "cores": [ORE_CRYSTAL, ORE_GOLD]}]
const BLOCK_GAP := 2  ## soft rock between two blocks, so that there is always a way around
const CORE_CHANCE := 0.6

## Pockets in the rock. They show in the rock around them before anybody breaks through.
enum { WATER = 1, GAS, OLD_HALL }
const POCKET_SIGN := ["", "Damp rock: water behind it", "Smells of gas", "Old masonry: a hall behind it"]
const POCKET_TIP := ["", "It floods the tunnels below. Dig a drain first, or leave it alone.",
	"It blows up 3 seconds after a breakthrough and breaks even the hardest rock around it.\nThen smoke bars the tunnels there for a while.", "Nobody has been in there for ages."]
## How many of each kind (water, gas, hall) lie in each layer.
const POCKETS := [[[SOIL, LIME], [1, 1, 2]], [[GRANITE], [4, 4, 3]], [[BASALT], [4, 4, 3]], [[DEEP], [4, 4, 2]]]
const SIGN_REACH := 2  ## cells
const MOST_WALKS := 128  ## kept at once
const HALL_SIZE := Vector2i(7, 3)
const GAS_REACH := 3.6
const SMOKE_REACH := 10  ## cells its smoke creeps into the tunnels around the blast
const SMOKE_TIME := 30.0  ## longer than a dwarf is knocked out, so they can go on with their work, too
const WATER_FILL := 2.4  ## per cell of the pocket; one unit fills a cell
const WATER_STEP := 0.05
const FALL_FADE := 0.08  ## per step
const SEEP := 0.0004  ## lost per step and cell
const FILM := 0.08  ## a puddle spreads over dry ground only while it is deeper than this
const DEEP_WATER := 0.4  ## slows dwarves
const WET_FROM := 0.2  ## dwarves leave the cell and do not enter it
const DRY_FROM := 0.1  ## and come back when it has fallen to this
const LOOT := [{"gold": 25, "gears": 2}, {"beams": 24, "blocks": 12}, {"bolts": 24, "powder": 8}, {"food": 40, "gold": 10}, {}, {"meals": 20, "beer": 20}]  ## {} is a hermit

var cell := PackedByteArray()
var pockets := []  ## each: kind, cells, known, open, loot, tier of the pick that digs the rock around it
var near_pocket := PackedByteArray()  ## number of the pocket + 1, for its cells and those around it
var noticed: Array[int] = []  ## pockets seen for the first time, for the game to tell
var water := {}  ## cell index -> filling, more than 1 is under pressure
var water_t := 0.0
var soaked := {}  ## cells the dwarves avoid because of water or smoke
var smoke := {}  ## those with smoke
var falls := {}  ## cell index -> strength of the water falling through, for the picture only
var cores := []  ## while generating: middle and kinds of the blocks that may hold a vein
var ore := PackedByteArray()
var vein := PackedByteArray()  ## ore kind of the deposit in this cell
var mark := PackedByteArray()  ## dig order; on a tunnel cell: order for a wooden floor
var seen := PackedByteArray()
var fit := PackedByteArray()
var fit_version := 0
var lamps: Array[Vector2i] = []
var light_img: Image
var light_tex: ImageTexture
var light_dirty := false
var fire_img: Image  ## light of fires in workplaces, comes and goes
var fire_tex: ImageTexture
var fires: Array[Vector2i] = []
var fires_stale := false
var buildings: Array[Building] = []
var keep_site: Building  ## expansion of the keep in progress, worked on from the hall
var occupied := {}  ## cell -> Building
var floor_row := PackedInt32Array()
var top_row := PackedInt32Array()
var outline: Array[Vector2i] = []  ## only while generating, see _shape
var peak_x := 182
var cave_x0 := 114
var cave_x1 := 138
var keep_cell := Vector2i.ZERO
var hall := Rect2i(176, 17, 12, 3)  ## under the summit, see peak_x
var dug := Rect2i()  ## around all tunnels, limits the view
var img: Image
var tex: ImageTexture
var astar := TunnelPath.new()
var way_version := 0  ## goes up whenever a step becomes possible or impossible
var walks := {}  ## cell -> Walk
var links := {}  ## cell index -> tunnel cells beside it, kept for the walks
var walks_of := -1  ## the version they belong to
var marked := {}
var claimed := {}
var backdrop := {}  ## open cell in front of the cave wall -> darkness 0..1
var dirty := false


## Where goods are dropped off in the hall.
func depot() -> Vector2i:
	return Vector2i(hall.position.x + hall.size.x / 2, hall.end.y - 1)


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


## Draws the outline of a new mountain: `outline` is the walking surface of the elves, x = column,
## y = first solid row under the path. Two points in one column make a wall to climb.
## Up to two lower peaks stand in the way of the elves, and up to two behind the keep.
func _shape(seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 17 + 3
	peak_x = rng.randi_range(152, 204)
	var peak_y := rng.randi_range(12, 16)
	var foot := Vector2i(0, rng.randi_range(122, 128))
	var shoulder := Vector2i(peak_x - 18, peak_y + 15)
	outline = [foot]
	var legs := 5
	var fronts := rng.randi_range(0, 2)
	var peak_legs := [1, 2, 3]
	peak_legs.remove_at(rng.randi_range(0, 2))
	if fronts == 1:
		peak_legs = [peak_legs[rng.randi_range(0, 1)]]
	elif fronts == 0:
		peak_legs = []
	# a leg with a peak is long, but gains little height in the end
	var wide_of := range(legs).map(func(k: int): return 1.45 if peak_legs.has(k + 1) else 1.0)
	var high_of := range(legs).map(func(k: int): return rng.randf_range(0.3, 0.6) if peak_legs.has(k + 1) else rng.randf_range(0.8, 1.2))
	var add := func(a: float, b: float) -> float: return a + b
	var u := Vector2.ZERO
	for k in range(1, legs + 1):
		u += Vector2(wide_of[k - 1] / wide_of.reduce(add), high_of[k - 1] / high_of.reduce(add))
		var to := Vector2i(roundi(lerpf(foot.x, shoulder.x, u.x)), roundi(lerpf(foot.y, shoulder.y, u.y)))
		if peak_legs.has(k):
			var top := Vector2i(to.x - rng.randi_range(14, 19), maxi(to.y - rng.randi_range(13, 24), peak_y + 14))
			_climb(top, rng)
			outline.append(top + Vector2i(3, 0))
			_drop_to(to, rng)
		else:
			_climb(to, rng)
	outline.append_array([Vector2i(peak_x - 6, peak_y + 3), Vector2i(peak_x, peak_y), Vector2i(peak_x + 6, peak_y + 1), Vector2i(peak_x + 12, peak_y + 14)])
	_place_cave(rng)
	# nobody walks behind the keep, so the peaks there may be steep
	var x := peak_x + 12
	var backs := 0 if W - x < 34 else (rng.randi_range(0, 1) if W - x < 58 else rng.randi_range(1, 2))
	for k in backs:
		var wide := (W - x) / (backs - k)
		var dip := Vector2i(x + wide * rng.randi_range(28, 36) / 100, peak_y + rng.randi_range(30, 48) + k * 8)
		var top := Vector2i(x + wide * rng.randi_range(62, 72) / 100, maxi(dip.y - rng.randi_range(16, 28), peak_y + 9 + k * 6))
		outline.append(dip)
		outline.append(Vector2i((dip.x * 2 + top.x) / 3, dip.y - (dip.y - top.y) / 5))
		outline.append(top)
		outline.append(top + Vector2i(3, 0))
		x += wide
	outline.append(Vector2i(W, mini(outline[-1].y + (W - outline[-1].x) * rng.randi_range(8, 16) / 10 + 3, 100)))


## The cave needs a stretch of the way that climbs gently and has no wall close by.
func _place_cave(rng: RandomNumberGenerator) -> void:
	for wide in range(rng.randi_range(17, 24), 9, -1):
		var spots := []
		for x0 in range(30, peak_x - 34 - wide):
			var fine := true
			for x in range(x0 - 4, x0 + wide + 7):
				var step := _profile(x) - _profile(x + 1)
				if step < 0 or step > 1 or _near_wall(x):
					fine = false
					break
			if fine and _profile(x0) - _profile(x0 + wide) >= wide / 5:
				spots.append(x0)
		if not spots.is_empty():
			cave_x0 = spots[rng.randi_range(0, spots.size() - 1)]
			cave_x1 = cave_x0 + wide
			return
	cave_x0 = -9
	cave_x1 = -10  # no room for one


## A slope, a ledge, a wall if there is much to climb, and the rest of the slope.
func _climb(to: Vector2i, rng: RandomNumberGenerator) -> void:
	var from: Vector2i = outline[-1]
	var way := Vector2(to - from)
	if -way.y > maxf(way.x, 26.0):  # too much for one wall
		_climb(from + Vector2i((way * Vector2(0.5, rng.randf_range(0.4, 0.6))).round()), rng)
		_climb(to, rng)
		return
	var wall := clampf(-way.y - way.x * rng.randf_range(0.30, 0.5), 0.0, 15.0)
	if wall < 7.0:
		wall = 0.0
	var rest := -way.y - wall
	var a := Vector2i(from.x + roundi(way.x * rng.randf_range(0.34, 0.46)), from.y - roundi(rest * 0.6))
	var b := Vector2i(from.x + roundi(way.x * rng.randf_range(0.70, 0.80)), a.y - roundi(rest * 0.08))
	outline.append(a)
	outline.append(b)
	if wall > 0.0:
		outline.append(b - Vector2i(0, roundi(wall)))
	outline.append(to)


## Down the back of a peak, with a wall where it is steep.
func _drop_to(to: Vector2i, rng: RandomNumberGenerator) -> void:
	var from: Vector2i = outline[-1]
	var fall := to.y - from.y
	if fall > 9 and rng.randf() < 0.6:
		var x := from.x + maxi((to.x - from.x) / 2, 2)
		var part := mini(fall / 2, 7)
		outline.append(Vector2i(x, from.y + (fall - part) / 2))
		outline.append(Vector2i(x, from.y + (fall - part) / 2 + part))
	outline.append(to)


func _profile(x: int) -> int:
	for k in range(outline.size() - 1):
		var a := outline[k]
		var b := outline[k + 1]
		if b.x > a.x and x >= a.x and x < b.x:
			return int(round(lerpf(a.y, b.y, float(x - a.x) / float(b.x - a.x))))
	return outline[-1].y


func _near_wall(x: int) -> bool:
	for k in range(outline.size() - 1):
		if outline[k].x == outline[k + 1].x and absi(outline[k].x - x) < 3:
			return true
	return false


func in_cave(x: int, y: int) -> bool:
	return x >= cave_x0 and x <= cave_x1 and y >= floor_row[x] - CAVE_H and y < floor_row[x]


func generate(seed_: int) -> void:
	_shape(seed_)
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
	vein.resize(W * H)
	mark.resize(W * H)
	seen.resize(W * H)
	fit.resize(W * H)
	cell.fill(AIR)
	ore.fill(0)
	vein.fill(0)
	mark.fill(0)
	seen.fill(0)
	fit.fill(0)
	floor_row.resize(W)
	top_row.resize(W)
	for x in W:
		var f := _profile(x)
		if x > 3 and x < peak_x - 4 and not _near_wall(x) and (x < cave_x0 - 2 or x > cave_x1 + 2):
			f += int(round(n_bump.get_noise_1d(x * 2.0) * 1.3))
		floor_row[x] = f
		top_row[x] = f
		if x >= cave_x0 and x <= cave_x1:
			# thin lip at the entrance, thickest past the middle
			var u := float(x - cave_x0) / (cave_x1 - cave_x0)
			var roof := 3.0 + 5.0 * sin(PI * 0.75 * u)
			top_row[x] = f - CAVE_H - int(round(roof + n_bump.get_noise_1d(x * 3.0 + 50.0)))

	_level_summit()
	hall.position = Vector2i(peak_x - hall.size.x / 2, floor_row[peak_x] + 5)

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
		var over_cave: bool = i % W >= cave_x0 and i % W <= cave_x1 and i / W < floor_row[i % W]
		if dist[i] <= 2 or over_cave:
			cell[i] = MANTLE
			ore[i] = 0
			seen[i] = 1
		elif dist[i] <= 5 + int(n_strata.get_noise_1d((i % W) * 4.0) * 1.5) and i / W < 90:
			cell[i] = SOIL
			ore[i] = 0
	_seal()

	_place_blocks(seed_)
	_build_backdrop()

	# keep hall under the summit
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
	_place_veins(seed_)
	near_pocket.resize(W * H)
	_ensure_veins(seed_)
	_place_pockets(seed_)
	keep_cell = Vector2i(peak_x, floor_row[peak_x] - 1)
	for y in range(hall.position.y - 1, hall.end.y + 1):
		for x in range(hall.position.x - 1, hall.end.x + 1):
			_reveal(x, y, 3)

	_build_astar()
	_build_image()
	for x in [hall.position.x + 3, hall.end.x - 3]:
		_add_lamp(Vector2i(x, hall.position.y + 1))


## Cells that can be reached from the hall by digging with the given pick, nearest first.
func _diggable(tier: int) -> Array[Vector2i]:
	var start := hall.position + hall.size / 2
	var visited := {start: true}
	var queue: Array[Vector2i] = [start]
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if inb(n.x, n.y) and not visited.has(n) and PICK_TIER[cell[idx(n.x, n.y)]] <= tier and cell[idx(n.x, n.y)] != AIR:
				visited[n] = true
				queue.append(n)
	return queue


func _place_blocks(seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 91 + 11
	var ragged := FastNoiseLite.new()
	ragged.seed = seed_ + 41
	ragged.frequency = 0.22
	var near := {}  # cells of blocks and the gap around them
	for kind: Dictionary in BLOCKS:
		var room: Array[Vector2i] = []
		for i in W * H:
			if kind["in"].has(int(cell[i])):
				room.append(Vector2i(i % W, i / W))
		var left: int = kind["count"]
		for k in 600:
			if left == 0 or room.is_empty():
				break
			var c: Vector2i = room[rng.randi_range(0, room.size() - 1)]
			var half := Vector2(rng.randf_range(3.0, 5.6), rng.randf_range(2.2, 3.9))
			var part: Array[Vector2i] = []
			for y in range(c.y - 5, c.y + 6):
				for x in range(c.x - 7, c.x + 8):
					var u := (Vector2(x - c.x, y - c.y) / half).length() + ragged.get_noise_2d(x, y) * 0.5
					if u < 1.0 and kind["in"].has(get_c(x, y)):
						part.append(Vector2i(x, y))
			if part.size() < 14 or part.any(func(p: Vector2i): return near.has(p) or hall.grow(3).has_point(p)):
				continue
			left -= 1
			for p in part:
				cell[idx(p.x, p.y)] = kind["rock"]
				ore[idx(p.x, p.y)] = 0
				for y in range(p.y - BLOCK_GAP, p.y + BLOCK_GAP + 1):
					for x in range(p.x - BLOCK_GAP, p.x + BLOCK_GAP + 1):
						near[Vector2i(x, y)] = true
			if rng.randf() < CORE_CHANCE:
				cores.append([c, kind["cores"][rng.randi_range(0, kind["cores"].size() - 1)]])


## Scatters veins through the mountain. The first of each kind is not far from the hall.
func _place_veins(seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 57 + 5
	var centres: Array[Vector2i] = []
	for core: Array in cores:
		if _vein_fits(core[0], core[1], centres):
			_add_vein(core[0], core[1], rng, centres)
	for kind: int in LAYER_ORE + [ORE_COAL, ORE_IRON, ORE_GOLD, ORE_CRYSTAL, ORE_SULPHUR]:
		_scatter(kind, rng, centres)


func _scatter(kind: int, rng: RandomNumberGenerator, centres: Array[Vector2i]) -> void:
	var near := _diggable(VEIN_TIER[kind]).filter(func(c: Vector2i): return _vein_fits(c, kind, centres))
	if not near.is_empty():
		_add_vein(near[rng.randi_range(0, near.size() / 6)], kind, rng, centres)
	var tries := 0
	var left: int = VEIN_COUNT[kind] - 1
	while left > 0 and tries < 4000:
		tries += 1
		var c := Vector2i(rng.randi_range(6, W - 7), rng.randi_range(20, H - 6))
		if _vein_fits(c, kind, centres):
			_add_vein(c, kind, rng, centres)
			left -= 1


## Coal and iron must be there for the first pick: without them the clan cannot get ready for the first
## boss, who has the plans for the next one. The hard blocks may have taken all the room for them.
func _ensure_veins(seed_: int) -> void:
	for kind: int in [ORE_COAL, ORE_IRON]:
		var reach := _diggable(VEIN_TIER[kind])
		if reach.any(func(c: Vector2i): return _vein_open(c, kind)):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_ * 31 + kind
		for gap: int in [6, 3, 0]:
			var near := reach.filter(func(c: Vector2i): return _core_fits(c, kind, gap))
			if not near.is_empty():
				var none: Array[Vector2i] = []
				_add_vein(near[rng.randi_range(0, near.size() / 6)], kind, rng, none)
				break


## True if a mine with its corner here would stand on a vein that the first pick for it can uncover.
func _vein_open(c: Vector2i, kind: int) -> bool:
	var n := 0
	for y in range(c.y, c.y + 2):
		for x in range(c.x, c.x + 3):
			if PICK_TIER[get_c(x, y)] > VEIN_TIER[kind]:
				return false
			n += int(vein[idx(x, y)] == kind)
	return n >= MINE_CELLS


## Room for the core of a vein in rock for the first pick, on solid ground, `gap` cells from other veins.
func _core_fits(c: Vector2i, kind: int, gap: int) -> bool:
	if hall.grow(4).has_point(c):
		return false
	for y in range(c.y, c.y + 3):
		for x in range(c.x - 1, c.x + 2):
			var t := get_c(x, y)
			if not is_solid(t) or near_pocket[idx(x, y)] > 0:
				return false
			if y < c.y + 2 and (not VEIN_ROCK[kind].has(t) or PICK_TIER[t] > VEIN_TIER[kind]):
				return false
	for y in range(c.y - gap, c.y + 2 + gap):
		for x in range(c.x - 1 - gap, c.x + 2 + gap):
			if inb(x, y) and vein[idx(x, y)] > 0:
				return false
	return true


func _vein_fits(c: Vector2i, kind: int, centres: Array[Vector2i]) -> bool:
	if hall.grow(4).has_point(c):
		return false
	# room for a mine, with a floor below it
	for y in range(c.y - 1, c.y + 3):
		for x in range(c.x - 2, c.x + 3):
			if not VEIN_ROCK[kind].has(get_c(x, y)) or vein[idx(x, y)] > 0:
				return false
	if LAYER_ORE.has(kind) and not _in_layer(c, VEIN_ROCK[kind][0]):
		return false
	return not centres.any(func(o: Vector2i): return Vector2(o - c).length() < VEIN_GAP)


## True inside the layer of this rock, false in a mere block of it.
func _in_layer(c: Vector2i, rock: int) -> bool:
	var n := 0
	for y in range(c.y - 6, c.y + 7):
		for x in range(c.x - 8, c.x + 9):
			n += 1 if get_c(x, y) == rock else 0
	return n > 150  # of 221; the largest block has about 70


## A solid core of 3 x 2 cells with a ragged rim, and a few loose lumps around it as a hint.
func _add_vein(c: Vector2i, kind: int, rng: RandomNumberGenerator, centres: Array[Vector2i]) -> void:
	centres.append(c)
	for y in range(-1, 3):
		for x in range(-3, 4):
			var i := idx(c.x + x, c.y + y)
			if absi(x) > 1 or y < 0 or y > 1:
				if rng.randf() > 0.38 or not VEIN_ROCK[kind].has(cell[i]) or vein[i] > 0:
					continue
			vein[i] = kind
	for k in 5:
		var a := rng.randf() * TAU
		var p := c + Vector2i((Vector2.from_angle(a) * rng.randf_range(3.5, 5.0)).round())
		if inb(p.x, p.y) and VEIN_ROCK[kind].has(get_c(p.x, p.y)) and ore[idx(p.x, p.y)] == 0:
			ore[idx(p.x, p.y)] = kind


func _place_pockets(seed_: int) -> void:
	near_pocket.resize(W * H)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 73 + 29
	for layer: Array in POCKETS:
		var room: Array[Vector2i] = []
		for i in W * H:
			if layer[0].has(int(cell[i])):
				room.append(Vector2i(i % W, i / W))
		for kind: int in [OLD_HALL, WATER, GAS]:
			var left: int = layer[1][kind - 1]
			for k in 500:
				if left == 0 or room.is_empty():
					break
				var part := _pocket_shape(kind, room[rng.randi_range(0, room.size() - 1)], rng)
				if part.all(_pocket_fits):
					left -= 1
					for p in part:
						ore[idx(p.x, p.y)] = 0
					pockets.append({"kind": kind, "cells": part, "known": false, "open": false, "loot": rng.randi_range(0, LOOT.size() - 1), "tier": PICK_TIER[layer[0][-1]]})
					_sign_pocket(pockets.size() - 1)


func _pocket_shape(kind: int, c: Vector2i, rng: RandomNumberGenerator) -> Array[Vector2i]:
	var part: Array[Vector2i] = []
	var half := HALL_SIZE / 2 if kind == OLD_HALL else Vector2i(rng.randi_range(1, 2), 1)
	for y in range(-half.y, half.y + 1):
		for x in range(-half.x, half.x + 1):
			if kind == OLD_HALL or absi(x) < 2 or y == 0:
				part.append(c + Vector2i(x, y))
	return part


func _pocket_fits(c: Vector2i) -> bool:
	if hall.grow(7).has_point(c):
		return false
	for y in range(c.y - 2, c.y + 3):
		for x in range(c.x - 2, c.x + 3):
			var t := get_c(x, y)
			if t < SOIL or t > DEEP or near_pocket[idx(x, y)] > 0:
				return false
	return vein[idx(c.x, c.y)] == 0


## Marks the rock around a closed pocket, or clears the marks of an open one.
func _sign_pocket(k: int) -> void:
	for c: Vector2i in pockets[k]["cells"]:
		for y in range(c.y - SIGN_REACH, c.y + SIGN_REACH + 1):
			for x in range(c.x - SIGN_REACH, c.x + SIGN_REACH + 1):
				if inb(x, y) and near_pocket[idx(x, y)] in [0, k + 1]:
					near_pocket[idx(x, y)] = 0 if pockets[k]["open"] else k + 1
					if img:
						_px(x, y)


## Kind of the pocket that shows in this cell, 0 for none.
func pocket_sign(i: int) -> int:
	return pockets[near_pocket[i] - 1]["kind"] if near_pocket[i] > 0 and is_solid(cell[i]) and cell[i] != MANTLE else 0


## Number of the closed pocket that this cell is part of, or -1.
func pocket_at(c: Vector2i) -> int:
	if not inb(c.x, c.y) or near_pocket[idx(c.x, c.y)] == 0:
		return -1
	var k := near_pocket[idx(c.x, c.y)] - 1
	return k if pockets[k]["cells"].has(c) else -1


## Dwarves stop at a pocket they did not know: its orders and those right around it are called off.
func _notice(k: int) -> void:
	pockets[k]["known"] = true
	noticed.append(k)
	for c: Vector2i in pockets[k]["cells"]:
		for y in range(c.y - 1, c.y + 2):
			for x in range(c.x - 1, c.x + 2):
				if is_solid(get_c(x, y)):
					set_mark(x, y, false)


## Shows a hall that nobody has seen yet through the rock.
func show_pocket(k: int) -> void:
	pockets[k]["known"] = true
	var mid := Vector2i(pocket_middle(k).round())
	_reveal(mid.x, mid.y, 6)


func open_pocket(k: int) -> void:
	pockets[k]["known"] = true
	pockets[k]["open"] = true
	_sign_pocket(k)
	for c: Vector2i in pockets[k]["cells"]:
		if get_c(c.x, c.y) != TUNNEL:
			_open(c)
		if pockets[k]["kind"] == WATER:
			water[idx(c.x, c.y)] = WATER_FILL


## Cells around a gas pocket that break. The rock that carries a building holds.
func blast_cells(k: int) -> Array[Vector2i]:
	var mid := pocket_middle(k)
	var out: Array[Vector2i] = []
	for y in range(floori(mid.y - GAS_REACH), ceili(mid.y + GAS_REACH) + 1):
		for x in range(floori(mid.x - GAS_REACH), ceili(mid.x + GAS_REACH) + 1):
			var c := Vector2i(x, y)
			if Vector2(c).distance_to(mid) <= GAS_REACH and get_c(x, y) >= SOIL and get_c(x, y) <= DEEP and not occupied.has(c + Vector2i.UP) and not hall.grow(1).has_point(c):
				out.append(c)
	return out


func pocket_middle(k: int) -> Vector2:
	var sum := Vector2.ZERO
	for c: Vector2i in pockets[k]["cells"]:
		sum += Vector2(c)
	return sum / pockets[k]["cells"].size()


func depth(c: Vector2i) -> float:
	return water.get(idx(c.x, c.y), 0.0)


## Water falls to the ground at once, spreads to both sides, is pressed upwards, and slowly seeps away.
func flow(dt: float) -> void:
	if water.is_empty() and falls.is_empty():
		return
	water_t = minf(water_t + dt, WATER_STEP * 6.0)
	while water_t >= WATER_STEP:
		water_t -= WATER_STEP
		for i: int in falls.keys():
			falls[i] -= FALL_FADE
			if falls[i] <= 0.0:
				falls.erase(i)
		var order := water.keys()
		order.sort()
		order.reverse()
		for i: int in order:
			var v: float = water[i] - SEEP
			if _room(i + W):
				water.erase(i)
				v = _drop(i, v)
			for side in [-1, 1]:
				var j: int = i + side
				if v > (0.02 if water.has(j) or _room(j + W) else FILM) and cell[j] == TUNNEL:
					var n: float = (v - water.get(j, 0.0)) * 0.3
					if n > 0.0:
						v -= n
						n = _drop(j, n)
						if n > 0.0:
							water[j] = water.get(j, 0.0) + n
			if v > 1.0 and cell[i - W] == TUNNEL:
				var n: float = (v - 1.0 - water.get(i - W, 0.0)) * 0.5
				if n > 0.0:
					water[i - W] = water.get(i - W, 0.0) + n
					v -= n
			if v < 0.004:
				water.erase(i)
			else:
				water[i] = v
		_soak()


func _soak() -> void:
	for i: int in water:
		if water[i] > WET_FROM and not soaked.has(i):
			soaked[i] = true
			way_version += 1
	for i: int in soaked.keys():
		if water.get(i, 0.0) < DRY_FROM and not smoke.has(i):
			soaked.erase(i)
			way_version += 1


## Tunnel cells around a gas pocket that its smoke fills, with their distance from the blast. The hall stays clear.
func smoke_cells(k: int) -> Dictionary:
	var out := {}
	var queue := PackedInt32Array()
	var mid := pocket_middle(k)
	for y in range(floori(mid.y - GAS_REACH), ceili(mid.y + GAS_REACH) + 1):
		for x in range(floori(mid.x - GAS_REACH), ceili(mid.x + GAS_REACH) + 1):
			if get_c(x, y) == TUNNEL and Vector2(x, y).distance_to(mid) <= GAS_REACH and not hall.has_point(Vector2i(x, y)):
				out[idx(x, y)] = 0
				queue.append(idx(x, y))
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		for j in _links(i):
			if out[i] < SMOKE_REACH and not out.has(j) and not hall.has_point(Vector2i(j % W, j / W)):
				out[j] = out[i] + 1
				queue.append(j)
	return out


## Nobody walks into these cells any more. Who is in there gets out.
func set_smoke(cells: Dictionary) -> void:
	smoke = cells
	for i: int in cells:
		soaked[i] = true
	for i: int in soaked.keys():
		if not cells.has(i) and water.get(i, 0.0) < DRY_FROM:
			soaked.erase(i)
	way_version += 1


func is_soaked(c: Vector2i) -> bool:
	return soaked.has(idx(c.x, c.y))


## True if a dwarf may walk from a cell to the one beside it. Out of the water is fine, into it is not.
func may_step(from: Vector2i, to: Vector2i) -> bool:
	return get_c(to.x, to.y) == TUNNEL and (soaked.is_empty() or not is_soaked(to) or is_soaked(from))


## The walk through all tunnels that can be reached from a cell, nearest first: when each cell is reached.
class Walk:
	var rank := PackedInt32Array()  ## of every cell of the world, -1 if there is no way
	var time := PackedFloat64Array()  ## seconds, by rank


## The tunnel cells beside this one: left, right, below, above.
func _links(i: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP]:
		var c := Vector2i(i % W, i / W) + step
		if get_c(c.x, c.y) == TUNNEL:
			out.append(idx(c.x, c.y))
	return out


## Walks are costly in a large mountain and asked for all the time, so they are kept until a way changes.
func walk(from: Vector2i) -> Walk:
	if walks_of != way_version or walks.size() >= MOST_WALKS:
		walks.clear()
		walks_of = way_version
	if walks.has(from):
		return walks[from]
	var out := Walk.new()
	walks[from] = out
	var rank := PackedInt32Array()
	rank.resize(W * H)
	rank.fill(-1)
	var time := PackedFloat64Array([0.0])
	var start := idx(from.x, from.y)
	var queue := PackedInt32Array([start])
	rank[start] = 0
	var wet := not soaked.is_empty()
	var head := 0
	while head < queue.size():
		var i := queue[head]
		var t := time[head]
		head += 1
		if not links.has(i):
			links[i] = _links(i)
		for j: int in links[i]:
			if rank[j] < 0 and not (wet and soaked.has(j) and not soaked.has(i)):
				rank[j] = queue.size()
				queue.append(j)
				time.append(t + (Dwarf.CLIMB_TIME if absi(j - i) == W else Dwarf.STEP_TIME))
	out.rank = rank
	out.time = time
	return out


## True if this way leads out of the water at most, and never into it.
func dry_way(from: Vector2i, way: Array[Vector2i]) -> bool:
	if soaked.is_empty():
		return true
	for c in way:
		if not may_step(from, c):
			return false
		from = c
	return not is_soaked(from)


func _room(i: int) -> bool:
	return i < W * H and cell[i] == TUNNEL and water.get(i, 0.0) < 1.0


## Lets water fall from this cell and fills the shaft from the ground up.
## Returns what finds no room below.
func _drop(from: int, amount: float) -> float:
	var low := from
	while _room(low + W):
		low += W
	if low == from:
		return amount
	# a single step is no fall, the surface just bends down there
	if low - from > W and amount > 0.004:
		var strength := clampf(amount * 6.0, 0.35, 1.0)
		for i in range(from + W, low + 1, W):
			falls[i] = maxf(falls.get(i, 0.0), strength)
	while low > from and amount > 0.0:
		var n := minf(amount, 1.0 - water.get(low, 0.0))
		water[low] = water.get(low, 0.0) + n
		amount -= n
		low -= W
	return amount


## Rain comes in through an opening beside this cell. Nothing more comes once the water stands as high.
## Without an amount it only runs, for the picture.
func rain_in(c: Vector2i, amount: float) -> void:
	var i := idx(c.x, c.y)
	if cell[i] != TUNNEL or water.get(i, 0.0) >= 0.9:
		return
	var low := i
	while _room(low + W):
		falls[low] = maxf(falls.get(low, 0.0), 0.5)
		low += W
	falls[low] = maxf(falls.get(low, 0.0), 0.5)
	if amount > 0.0:
		water[low] = water.get(low, 0.0) + amount


## Uncovered deposit inside the rectangle: ore kind and cells.
func vein_in(r: Rect2i) -> Dictionary:
	var out := {"kind": 0, "cells": 0}
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if get_c(x, y) == TUNNEL and vein[idx(x, y)] > 0:
				out["kind"] = vein[idx(x, y)]
				out["cells"] += 1
	return out


## True if this freshly dug cell is the first visible one of its vein.
func is_new_vein(c: Vector2i) -> bool:
	return vein[idx(c.x, c.y)] > 0 and vein_in(Rect2i(c - Vector2i(6, 4), Vector2i(13, 9)))["cells"] == 1


## Adds loose ore until `want` cells can be reached from the hall with the given pick.
func _ensure_ore(tier: int, rock: int, kind: int, want: int, seed_: int) -> void:
	var free: Array[Vector2i] = []
	var have := 0
	for c in _diggable(tier):
		var i := idx(c.x, c.y)
		if ore[i] == kind:
			have += 1
		elif cell[i] == rock and ore[i] == 0:
			free.append(c)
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
	if cave_x1 < 0:
		return
	var end := cave_x1 + 1
	while end < W - 1 and floor_row[end] > floor_row[cave_x1] - CAVE_H:
		end += 1
	for x in range(cave_x0, end):
		var top := floor_row[x] - CAVE_H
		var dark := clampf(minf(x - cave_x0, cave_x1 - x) / 6.0, 0.0, 1.0)
		if x > cave_x1:
			var u := float(x - cave_x1) / (end - cave_x1)
			top = int(round(lerpf(top_row[cave_x1], maxi(floor_row[end], top_row[cave_x1] - 2), u)))
			dark = 0.0
		for y in range(top, floor_row[x]):
			if cell[idx(x, y)] == AIR:
				backdrop[Vector2i(x, y)] = dark


## Crust below the mountain and at the sides of the map, as hard as the one outside.
func _seal() -> void:
	for x in W:
		# the wobble keeps it from looking like a ruler
		var low := H - SEAL - (1 if hash([x / 3, peak_x]) % 2 == 0 else 0) - (1 if hash([x / 7, peak_x]) % 3 == 0 else 0)
		for y in H:
			var i := idx(x, y)
			var side := mini(x, W - 1 - x) + (1 if hash([y / 4, peak_x]) % 2 == 0 else 0)
			if (y >= low or side < SEAL) and cell[i] >= MANTLE and cell[i] <= DEEP:
				cell[i] = MANTLE
				ore[i] = 0
				mark[i] = 0
				seen[i] = 1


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
	way_version += 1
	links.clear()
	astar.world_ref = weakref(self)
	astar.region = Rect2i(0, 0, W, H)
	astar.cell_size = Vector2(1, 1)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar.update()
	for y in H:
		for x in W:
			if cell[idx(x, y)] != TUNNEL:
				astar.set_point_solid(Vector2i(x, y), true)


func _measure_dug() -> void:
	dug = hall
	for i in W * H:
		if cell[i] == TUNNEL:
			dug = dug.merge(Rect2i(i % W, i / W, 1, 1))


func _build_image() -> void:
	_measure_dug()
	img = Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			_px(x, y)
	tex = ImageTexture.create_from_image(img)
	light_img = Image.create(W, H, false, Image.FORMAT_R8)
	light_tex = ImageTexture.create_from_image(light_img)
	fire_img = Image.create(W, H, false, Image.FORMAT_R8)
	fire_tex = ImageTexture.create_from_image(fire_img)


func _px(x: int, y: int) -> void:
	var i := idx(x, y)
	if backdrop.has(Vector2i(x, y)):
		img.set_pixel(x, y, Color8(CAVE_WALL, int(backdrop[Vector2i(x, y)] * 255.0), 0, 255))
		return
	img.set_pixel(x, y, Color8(cell[i], vein[i] if cell[i] == TUNNEL else ore[i], mark[i] | pocket_sign(i) << 1, 255 if seen[i] else 0))
	dirty = true


func _reveal(cx: int, cy: int, r: int) -> void:
	for y in range(cy - r, cy + r + 1):
		for x in range(cx - r, cx + r + 1):
			if inb(x, y) and (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r + 1:
				var i := idx(x, y)
				if not seen[i]:
					seen[i] = 1
					if near_pocket[i] > 0 and not pockets[near_pocket[i] - 1]["known"]:
						_notice(near_pocket[i] - 1)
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
	if cell[i] == TUNNEL:
		fit_version += 1  # a planned floor is drawn with the fittings
	_px(x, y)


## Seconds of work with the stone pick.
func order_time(i: int) -> float:
	return BEAM_TIME if cell[i] == TUNNEL else DIG_TIME[cell[i]]


## Floors grow from the rock outwards, so an order waits until its neighbour can carry it.
func order_open(i: int) -> bool:
	return cell[i] != TUNNEL or _carries(i % W - 1, i / W, false) or _carries(i % W + 1, i / W, false)


func _carries(x: int, y: int, planned: bool) -> bool:
	if has_fit(Vector2i(x, y), BEAM):
		return true
	return is_solid(get_c(x, y)) or (planned and inb(x, y) and cell[idx(x, y)] == TUNNEL and mark[idx(x, y)] > 0)


## Cells of the dragged rectangle that can get a wooden floor. Every piece must reach
## rock or an existing floor on at least one side.
func floor_cells(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
		var run: Array[Vector2i] = []
		var held := false
		for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 2):
			var c := Vector2i(x, y)
			if x <= maxi(a.x, b.x) and _floor_free(c):
				if run.is_empty():
					held = _carries(x - 1, y, true)
				run.append(c)
			elif not run.is_empty():
				if held or _carries(x, y, true):
					out.append_array(run)
				run = []
	return out


func _floor_free(c: Vector2i) -> bool:
	if get_c(c.x, c.y) != TUNNEL or get_c(c.x, c.y - 1) != TUNNEL or has_fit(c, BEAM) or mark[idx(c.x, c.y)]:
		return false
	# a floor may rest on the roof of a building, but not run through it
	return not occupied.has(c) or occupied[c].rect.position.y == c.y


## Ordered, unfinished floor pieces in the dragged rectangle.
func planned_floors(a: Vector2i, b: Vector2i) -> int:
	var n := 0
	for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
		for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
			if get_c(x, y) == TUNNEL and mark[idx(x, y)]:
				n += 1
	return n


func order_floor(cells: Array[Vector2i]) -> void:
	for c in cells:
		mark[idx(c.x, c.y)] = 1
		marked[idx(c.x, c.y)] = true
	fit_version += 1


func lay_floor(i: int) -> void:
	var c := Vector2i(i % W, i / W)
	set_mark(c.x, c.y, false)
	claimed.erase(i)
	add_fit(c, BEAM)
	fit[i - W] &= ~PLANK


## Returns false if there is no floor here or something stands on it.
func remove_floor(c: Vector2i) -> bool:
	if not has_fit(c, BEAM):
		return false
	var on: Building = occupied.get(c + Vector2i.UP)
	if on and on.rect.end.y == c.y:
		return false
	fit[idx(c.x, c.y)] &= ~BEAM
	fit_version += 1
	return true


## Tunnel cell from which a dwarf can dig the given cell, or (-1,-1).
## Prefers cells with footing, so that few ladders are needed.
func job_spot(x: int, y: int) -> Vector2i:
	var fallback := Vector2i(-1, -1)
	for d: Vector2i in (BEAM_SPOTS if get_c(x, y) == TUNNEL else DIG_SPOTS):
		var s := Vector2i(x, y) + d
		if get_c(s.x, s.y) != TUNNEL or is_soaked(s):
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


## True if a dwarf can stand in this cell: rock, a floor, a ladder or a plank carries it.
func supported(c: Vector2i) -> bool:
	var below := c + Vector2i.DOWN
	return is_solid(get_c(below.x, below.y)) or has_fit(below, LADDER | BEAM) or has_fit(c, LADDER | PLANK)


func add_fit(c: Vector2i, flag: int) -> void:
	if get_c(c.x, c.y) != TUNNEL or has_fit(c, flag):
		return
	fit[idx(c.x, c.y)] |= flag
	fit_version += 1


## Why a building cannot stand here, or "" if it can.
func place_error(r: Rect2i, type := "") -> String:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if get_c(x, y) != TUNNEL:
				return "Needs a dug chamber of %d x %d cells" % [r.size.x, r.size.y]
			if occupied.has(Vector2i(x, y)):
				return "Another building is in the way"
			if y > r.position.y and (has_fit(Vector2i(x, y), BEAM) or mark[idx(x, y)]):
				return "A wooden floor is in the way"
	for x in range(r.position.x, r.end.x):
		if not is_solid(get_c(x, r.end.y)) and not has_fit(Vector2i(x, r.end.y), BEAM):
			return "Needs a floor of rock or wood"
	if type == "quarry" and range(r.position.x, r.end.x).any(func(x: int): return get_c(x, r.end.y) < LIME or get_c(x, r.end.y) > DEEP):
		return "Needs solid rock below"
	if type == "mine" and vein_in(r)["cells"] < MINE_CELLS:
		return "Needs an uncovered vein"
	return ""


## Starts a construction site. Scaffolding inside the chamber is cleared away,
## but a ladder that leads up through the roof stays: the building goes behind it.
func place(type: String, r: Rect2i) -> Building:
	var b := Building.new(type, r)
	b.kind = vein_in(r)["kind"] if type == "mine" else 0
	buildings.append(b)
	for x in range(r.position.x, r.end.x):
		var top := Vector2i(x, r.position.y)
		var shaft := has_fit(top, LADDER) and has_fit(top + Vector2i.UP, LADDER)
		for y in range(r.position.y, r.end.y):
			occupied[Vector2i(x, y)] = b
			fit[idx(x, y)] &= ~(PLANK if shaft else LADDER | PLANK)
	for x in range(r.position.x, r.end.x):
		set_mark(x, r.end.y, false)
	fit_version += 1
	return b


## True if a dwarf may still work on this: a building, the keep, or an upgrade.
func has_site(b: Building) -> bool:
	return buildings.has(b) or b == keep_site or (b.target != null and b in [b.target.works, b.target.vines] and buildings.has(b.target))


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
	if _flood_light(light_img, from, LIGHT_RANGE):
		light_dirty = true


## Cells of the workplaces with a burning fire.
func set_fires(now: Array[Vector2i]) -> void:
	if now == fires and not fires_stale:
		return
	fires = now
	fires_stale = false
	fire_img.fill(Color.BLACK)
	for c in fires:
		_flood_light(fire_img, c, FIRE_RANGE)
	fire_tex.update(fire_img)


## Returns whether anything got brighter.
func _flood_light(on: Image, from: Vector2i, reach: int) -> bool:
	var changed := false
	var dist := {from: 0}
	var queue: Array[Vector2i] = [from]
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		var v := 1.0 - Vector2(c - from).length() / reach
		if v <= 0.0:
			continue
		if v > on.get_pixel(c.x, c.y).r:
			on.set_pixel(c.x, c.y, Color(v, 0, 0))
			changed = true
		if get_c(c.x, c.y) != TUNNEL or dist[c] >= reach:
			continue
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if inb(n.x, n.y) and not dist.has(n):
				dist[n] = dist[c] + 1
				queue.append(n)
	return changed


func _light_dug_cell(c: Vector2i) -> void:
	fires_stale = true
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
	_open(Vector2i(x, y))
	return gain


func _open(c: Vector2i) -> void:
	var i := idx(c.x, c.y)
	cell[i] = TUNNEL
	way_version += 1
	for j in [i, i - 1, i + 1, i - W, i + W]:
		links.erase(j)
	dug = dug.merge(Rect2i(c, Vector2i.ONE))
	ore[i] = 0
	mark[i] = 0
	marked.erase(i)
	claimed.erase(i)
	astar.set_point_solid(c, false)
	if has_fit(c + Vector2i.UP, LADDER):
		add_fit(c, LADDER)
	_light_dug_cell(c)
	_px(c.x, c.y)
	_reveal(c.x, c.y, 2)


func flush() -> void:
	if dirty:
		tex.update(img)
		dirty = false
	if light_dirty:
		light_tex.update(light_img)
		light_dirty = false


const SAVED := ["cell", "ore", "vein", "mark", "seen", "fit", "floor_row", "top_row", "peak_x", "cave_x0", "cave_x1", "hall"]


func to_save() -> Dictionary:
	var d := {"lamps": lamps.duplicate(), "buildings": buildings.map(func(b: Building): return b.to_save()),
		"pockets": pockets.duplicate(true), "water": water.duplicate()}
	for k: String in SAVED:
		d[k] = get(k)
	return d


## Counterpart to generate(): builds the world from a saved game.
func restore(d: Dictionary) -> void:
	for k: String in SAVED:
		set(k, d.get(k, get(k)))
	_seal()
	if not vein.has(ORE_SULPHUR):  # saved before there was any
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(floor_row)
		var centres: Array[Vector2i] = []
		_scatter(ORE_SULPHUR, rng, centres)
	for kind: int in LAYER_ORE:
		if not vein.has(kind) and not ore.has(kind):
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(floor_row) + kind
			var centres: Array[Vector2i] = []
			_scatter(kind, rng, centres)
	keep_cell = Vector2i(peak_x, floor_row[peak_x] - 1)
	near_pocket.resize(W * H)
	pockets = d.get("pockets", [])
	water = d.get("water", {})
	_soak()
	for k in pockets.size():
		if not pockets[k]["open"]:
			_sign_pocket(k)
	_ensure_veins(hash(floor_row))
	_build_backdrop()
	_build_astar()
	_build_image()
	for i in W * H:
		if mark[i]:
			marked[i] = true
	for c: Vector2i in d["lamps"]:
		lamps.append(c)
		_spread_light(c)
	for s: Dictionary in d["buildings"]:
		var b := Building.from_save(s)
		buildings.append(b)
		for y in range(b.rect.position.y, b.rect.end.y):
			for x in range(b.rect.position.x, b.rect.end.x):
				occupied[Vector2i(x, y)] = b
	fit_version += 1


func stats() -> Dictionary:
	var s := {}
	for i in W * H:
		var k: String = ROCK_NAME[cell[i]]
		s[k] = s.get(k, 0) + 1
		if ore[i] > 0:
			s[ORE_NAME[ore[i]]] = s.get(ORE_NAME[ore[i]], 0) + 1
	return s
