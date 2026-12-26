class_name Dispatcher
extends RefCounted
## Hands out dig orders and construction sites. Every task goes to the dwarf who can be
## there first, by walking distance. Building sites and empty traps come before digging. A busy
## dwarf who will finish soon next to a task keeps it reserved, so nobody crosses the mountain
## for it. The crews of bolt throwers help out while no elves are near.

const SITE_BONUS := 1000.0  ## construction comes before digging


static func run(world: World, pick_tier: int, dwarves: Array, res: Dictionary) -> void:
	var free := dwarves.filter(func(d: Dwarf): return not d.at_post() and d.supply == null)
	if not free.any(func(d: Dwarf): return d.state == Dwarf.IDLE):
		return
	var tasks := {}  # spot -> Array of order index (int) or Building
	var sites := 0
	for b in world.buildings:
		if not b.built and b.builder == null:
			tasks.get_or_add(b.work_spot(), []).append(b)
			sites += 1
	for b in world.buildings:
		# only full baskets, a trip for a single stone wastes the way
		if b.refill and Building.AMMO.has(b.type) and b.ammo_room() >= b.basket() and b.supplier == null and res[Building.AMMO[b.type]["res"]] >= b.basket():
			tasks.get_or_add(b.work_spot(), []).append(b)
			sites += 1
		elif b.refill and b.slack() and b.builder == null:
			tasks.get_or_add(b.work_spot(), []).append(b)
			sites += 1
	var keep: Building = world.keep_site
	if keep and keep.builder == null:
		tasks.get_or_add(keep.work_spot(), []).append(keep)
		sites += 1
	for i: int in world.marked:
		if world.claimed.has(i) or World.PICK_TIER[world.cell[i]] > pick_tier or not world.order_open(i):
			continue
		var s := world.job_spot(i % World.W, i / World.W)
		if s.x >= 0:
			tasks.get_or_add(s, []).append(i)
	if tasks.is_empty():
		return
	var offers := []  # [arrival time, dwarf, task]
	for d: Dwarf in free:
		_collect(world, d, tasks, free.size(), sites, offers)
	offers.sort_custom(func(a, b): return a[0] < b[0])
	var done := {}
	for o in offers:
		if done.has(o[1]) or done.has(o[2]):
			continue
		done[o[1]] = true
		done[o[2]] = true
		if o[1].state == Dwarf.IDLE:
			o[1].take(o[2])


## Breadth-first walk through the tunnels until enough tasks for a fair choice are found.
static func _collect(world: World, d: Dwarf, tasks: Dictionary, want: int, sites: int, offers: Array) -> void:
	var start := d.free_cell()
	var delay := d.free_in()
	var time := {start: 0.0}
	var queue: Array[Vector2i] = [start]
	var head := 0
	while head < queue.size() and (want > 0 or sites > 0):
		var c := queue[head]
		head += 1
		for task in tasks.get(c, []):
			var eta: float = delay + time[c]
			if task is Building:
				eta -= SITE_BONUS
				sites -= 1
			else:
				want -= 1
			offers.append([eta, d, task])
		for dir in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP]:
			var n: Vector2i = c + dir
			if not time.has(n) and world.get_c(n.x, n.y) == World.TUNNEL:
				time[n] = time[c] + (Dwarf.STEP_TIME if dir.y == 0 else Dwarf.CLIMB_TIME)
				queue.append(n)


## The target cell with the shortest way through the tunnels, or (-1,-1).
static func nearest_cell(world: World, from: Vector2i, targets: Array[Vector2i]) -> Vector2i:
	var seen := {from: true}
	var queue: Array[Vector2i] = [from]
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		if targets.has(c):
			return c
		for dir in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP]:
			var n: Vector2i = c + dir
			if not seen.has(n) and world.get_c(n.x, n.y) == World.TUNNEL:
				seen[n] = true
				queue.append(n)
	return Vector2i(-1, -1)


## The dwarf without a workplace who is closest to the cell, or null.
static func nearest_free(world: World, dwarves: Array, cell: Vector2i) -> Dwarf:
	var at := {}
	for d: Dwarf in dwarves:
		if d.home == null:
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
			if not seen.has(n) and world.get_c(n.x, n.y) == World.TUNNEL:
				seen[n] = true
				queue.append(n)
	return null
