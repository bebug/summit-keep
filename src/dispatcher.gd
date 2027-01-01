class_name Dispatcher
extends RefCounted
## Hands out dig orders and construction sites. Every task goes to the dwarf who can be
## there first, by walking distance. Building sites and empty traps come before digging. A busy
## dwarf who will finish soon next to a task keeps it reserved, so nobody crosses the mountain
## for it. Dwarves whose workplace has nothing to do help out. Free dwarves also carry goods
## between storages and workplaces; while there is something to dig, at most half of them do.

const SITE_BONUS := 1000.0  ## construction comes before digging
const ERRAND_BONUS := 600.0  ## so do goods that a workplace is waiting for
const NEARBY := 10.0  ## seconds of way. Who waits for smoke to clear takes nothing farther away
const ERRAND_LOAD := 4  ## smaller piles are left to grow


static func run(world: World, game: Node, dwarves: Array, res: Dictionary) -> void:
	var warming := world.buildings.any(func(b: Building): return b.type == "kitchen" and (b.builder == null if not b.built else b.porter == null and not b.out.is_empty()))
	var free := dwarves.filter(func(d: Dwarf): return d.is_free() and (warming or not d.cold()))
	if not free.any(func(d: Dwarf): return d.can_take()):
		return
	var tasks := {}  # spot -> Array of order index (int) or Building
	var sites := 0
	for b in world.buildings:
		if not b.built and b.builder == null:
			tasks.get_or_add(b.work_spot(), []).append(b)
			sites += 1
		elif b.vines and b.vines.builder == null and not game.flooded(b):
			tasks.get_or_add(b.work_spot(), []).append(b.vines)
			sites += 1
		elif b.built and b.works and b.works.builder == null and not game.flooded(b):
			tasks.get_or_add(b.work_spot(), []).append(b.works)
			sites += 1
	for b in world.buildings:
		# only full baskets, a trip for a single stone wastes the way
		if b.refill and Building.AMMO.has(b.type) and b.supplier == null and b.ammo_room() >= game.load_for(b) and res[Building.AMMO[b.type]["res"]] >= game.load_for(b):
			tasks.get_or_add(b.work_spot(), []).append(b)
			sites += 1
		elif b.refill and b.slack() and b.builder == null:
			tasks.get_or_add(b.work_spot(), []).append(b)
			sites += 1
	var errands := 0
	for b in world.buildings:
		if not b.built:
			continue
		if b.worker and game.wants_goods(b):
			tasks.get_or_add(b.work_spot(), []).append(["in", b, ERRAND_BONUS if b.stock == 0 else 0.0])
			errands += 1
		var pile := Building.weight(b.out)
		if pile > 0 and b.porter == null and (pile >= ERRAND_LOAD * mini(game.carry(), b.times()) or b.worker == null or not game.site_ready(b) or (b.type == "kitchen" and game.raid.snowing())):
			tasks.get_or_add(b.work_spot(), []).append(["out", b, ERRAND_BONUS if pile >= b.out_cap() * 0.6 else 0.0])
			errands += 1
	sites += errands
	var keep: Building = world.keep_site
	if keep and keep.builder == null:
		tasks.get_or_add(keep.work_spot(), []).append(keep)
		sites += 1
	var best_pick := 0
	for d: Dwarf in free:
		best_pick = maxi(best_pick, d.tier)
	var digging := false
	for i: int in world.marked:
		if world.claimed.has(i) or World.PICK_TIER[world.cell[i]] > best_pick or not world.order_open(i):
			continue
		var s := world.job_spot(i % World.W, i / World.W)
		if s.x >= 0:
			tasks.get_or_add(s, []).append(i)
			digging = true
	if tasks.is_empty():
		return
	var offers := []  # [arrival time, dwarf, task]
	for d: Dwarf in free:
		_collect(world, d, tasks, free.size(), sites, offers)
	offers.sort_custom(func(a, b): return a[0] < b[0])
	var done := {}
	var carriers := dwarves.filter(func(d: Dwarf): return d.supply != null or d.collecting != null).size()
	var most := ceili((free.size() + carriers) * 0.5) if digging else dwarves.size()
	for o in offers:
		if done.has(o[1]) or done.has(o[2]):
			continue
		if o[2] is Array:
			if carriers >= most:
				continue
			carriers += 1
		done[o[1]] = true
		done[o[2]] = true
		if o[1].can_take():
			o[1].take(o[2])


## Goes through the tasks from the nearest on until there are enough for a fair choice.
static func _collect(world: World, d: Dwarf, tasks: Dictionary, want: int, sites: int, offers: Array) -> void:
	var delay := d.free_in()
	var walk := world.walk(d.free_cell())
	var ranks := PackedInt32Array()
	var spots := {}  # rank -> spot
	for spot: Vector2i in tasks:
		var r := walk.rank[world.idx(spot.x, spot.y)] if world.inb(spot.x, spot.y) else -1
		if r >= 0:
			ranks.append(r)
			spots[r] = spot
	ranks.sort()
	for r in ranks:
		if want <= 0 and sites <= 0 or d.waits() and walk.time[r] > NEARBY:
			return
		for task in tasks[spots[r]]:
			if d.cold() and not Dwarf.warms(task):
				continue
			var eta: float = delay + walk.time[r]
			if task is Building:
				eta -= SITE_BONUS
				sites -= 1
			elif task is Array:
				eta -= task[2]
				sites -= 1
			elif World.PICK_TIER[world.cell[task]] > d.tier:
				continue
			else:
				want -= 1
			offers.append([eta, d, task])


## The target cell with the shortest way through the tunnels, or (-1,-1).
static func nearest_cell(world: World, from: Vector2i, targets: Array[Vector2i]) -> Vector2i:
	return nearest_where(world, from, targets.has)


static func nearest_where(world: World, from: Vector2i, fits: Callable) -> Vector2i:
	var seen := {from: true}
	var queue: Array[Vector2i] = [from]
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		if fits.call(c):
			return c
		for dir in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP]:
			var n: Vector2i = c + dir
			if not seen.has(n) and world.may_step(c, n):
				seen[n] = true
				queue.append(n)
	return Vector2i(-1, -1)


## Who should be sent somewhere first. Workplaces get dwarves without stars, and good picks stay with the
## diggers. Weapons get those with the most stars. In a hurry only the way counts.
enum { WORKPLACE, WEAPON, HURRY }


static func _rank(d: Dwarf, to: int) -> int:
	return 0 if to == HURRY else d.tier + d.stars() * (10 if to == WORKPLACE else -10)


## Of the dwarves without a workplace who come first, the one closest to the cell, or null.
static func nearest_free(world: World, dwarves: Array, cell: Vector2i, to := WORKPLACE) -> Dwarf:
	var at := {}
	var least := 99
	for d: Dwarf in dwarves:
		if d.home == null:
			least = mini(least, _rank(d, to))
	for d: Dwarf in dwarves:
		if d.home == null and _rank(d, to) == least:
			at[d.cellp] = d
	var seen := {cell: true}
	var queue: Array[Vector2i] = [cell]
	var head := 0
	while head < queue.size() and not at.is_empty():
		var c := queue[head]
		head += 1
		if at.has(c):
			return at[c]
		for dir in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP]:
			var n: Vector2i = c + dir
			if not seen.has(n) and world.may_step(n, c):
				seen[n] = true
				queue.append(n)
	return null
