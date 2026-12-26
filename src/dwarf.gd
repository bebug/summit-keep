class_name Dwarf
extends Node2D
## A worker. Digs and builds what the dispatcher hands out, or runs the building they are assigned to.

enum { IDLE, WALK, WORK, FALL }

const SPEED := 3.4  ## cells per second on flat ground
const CLIMB_FACTOR := 0.6
const STEP_TIME := 1.0 / SPEED
const CLIMB_TIME := STEP_TIME / CLIMB_FACTOR
const CARRY := 8  ## units that fit into the basket
const BUILD_TIME := 0.35  ## seconds to put up one ladder or plank

const NAMES := ["Grimma", "Torvik", "Baela", "Hodd", "Runa", "Kesk", "Ulla", "Brann", "Sigga", "Dorn"]

var world: World
var game: Node
var cellp := Vector2i.ZERO
var state := IDLE
var path: Array[Vector2i] = []
var job := -1
var site: Building  ## where we are building or working right now
var home: Building  ## workplace the player assigned us to
var work_t := 0.0
var work_need := 1.0
var anim := 0.0
var facing := 1
var dig_dir := Vector2i(1, 0)
var think := 0.0
var tunic := Color(0.55, 0.22, 0.18)
var beard := Color(0.85, 0.55, 0.25)
var dname := ""
var jit := 0.0
var step_ready := false
var build_t := 0.0
var climbing := false
var look := 0  ## decides name and colours
var pack := {}  ## goods in the basket
var hauling := false  ## on the way to a storage
var bringing := 0  ## batches of input for our workplace in the basket
var idle_t := 0.0
var supply: Building  ## trap we fetch ammunition for
var delivering := false  ## the ammunition is in the basket


func setup(w: World, g: Node, c: Vector2i, n: int) -> void:
	world = w
	game = g
	look = n
	cellp = c
	position = _cell_pos(c)
	dname = NAMES[n % NAMES.size()]
	jit = (n % 5 - 2) * 2.2
	position = _cell_pos(c)
	var tunics := [Color(0.88, 0.32, 0.24), Color(0.30, 0.56, 0.86), Color(0.45, 0.70, 0.32), Color(0.72, 0.46, 0.80), Color(0.95, 0.72, 0.28)]
	var beards := [Color(1.0, 0.66, 0.30), Color(0.62, 0.42, 0.28), Color(1.0, 0.98, 0.94), Color(0.92, 0.38, 0.18), Color(0.38, 0.30, 0.30)]
	tunic = tunics[n % tunics.size()]
	beard = beards[(n * 3 + 1) % beards.size()]
	anim = randf() * 10.0
	facing = 1 if n % 2 == 0 else -1


func _cell_pos(c: Vector2i) -> Vector2:
	return Vector2((c.x + 0.5) * World.CELL + jit, (c.y + 1.0) * World.CELL - 1.0)


func _process(dt: float) -> void:
	anim += dt
	# the ground may have been dug away under our feet
	if (state == IDLE or state == WORK) and not world.supported(cellp):
		_release()
		world.pit_ladder(cellp + Vector2i.DOWN)
		state = FALL
	match state:
		IDLE:
			if at_post():
				think -= dt
				if think <= 0.0:
					think = 0.2
					_tend_home()
			else:
				idle_t += dt
				if idle_t > 0.35 and not pack.is_empty():
					idle_t = 0.0
					_haul()
		WALK:
			_walk(dt)
		WORK:
			_work(dt)
		FALL:
			_fall(dt)
	if state != IDLE:
		idle_t = 0.0
	climbing = state == FALL or (state == WALK and not path.is_empty() and path[0].x == cellp.x)
	queue_redraw()


func _release() -> void:
	if job >= 0 and world.claimed.get(job) == self:
		world.claimed.erase(job)
	job = -1
	if site and site.builder == self:
		site.builder = null
	site = null
	hauling = false
	delivering = false
	if supply and supply.supplier == self:
		supply.supplier = null
	supply = null


func _job_valid() -> bool:
	if hauling:
		return true
	if delivering:
		return world.buildings.has(supply)
	if site:
		return world.buildings.has(site) or site == world.keep_site
	return job >= 0 and world.marked.has(job)


## Takes a dig order (cell index) or a construction site.
func take(task: Variant) -> void:
	if task is Building and task.built and Building.AMMO.has(task.type):
		_haul()
		if hauling:
			_supply(task)
	elif task is Building:
		if _go(task.work_spot()):
			site = task
			site.builder = self
	elif _go(world.job_spot(task % World.W, task / World.W)):
		job = task
		world.claimed[job] = self


## Where and in how many seconds this dwarf can start something new.
func free_cell() -> Vector2i:
	return path[-1] if state == WALK and not path.is_empty() else cellp


func free_in() -> float:
	if state == IDLE or state == FALL:
		return 0.0
	var left := 0.0
	if site:
		left = site.work_need() - site.progress
	elif job >= 0:
		left = world.order_time(job) / game.pick_speed - (work_t if state == WORK else 0.0)
	if state == WALK:
		left += path.size() * CLIMB_TIME
	return maxf(left, 0.0)


## Assigns the dwarf to a building for good; null sends them back to digging.
func set_home(b: Building) -> void:
	home = b
	bringing = 0
	_release()
	if state == WORK:
		state = IDLE


## True while the workplace needs us. Bolt throwers only do when elves are near.
func at_post() -> bool:
	return home != null and not (home.type == "thrower" and game.raid.quiet())


## An assigned dwarf walks to their building and works whenever there is something to do.
func _tend_home() -> void:
	var there := cellp == home.work_spot()
	if bringing > 0:
		if there:
			home.stock += bringing
			bringing = 0
			pack.clear()
	elif not pack.is_empty() and (load_size() >= home.trip() or has_foreign_goods() or not game.site_ready(home)):
		_haul()
		return
	elif game.wants_goods(home):
		_haul()
		return
	if cellp != home.work_spot():
		if _go(home.work_spot()):
			site = home
	elif game.site_ready(home):
		site = home
		_start_work()


func load_size() -> int:
	var n := 0
	for k in pack:
		n += pack[k] * Building.WEIGHT.get(k, 1)
	return n


## Goods from an earlier job, which would only be carried around at the workplace.
func has_foreign_goods() -> bool:
	return pack.keys().any(func(k: String): return k != home.makes())


func put_in_pack(gain: Dictionary) -> void:
	for k in gain:
		pack[k] = pack.get(k, 0) + gain[k]


func _supply(b: Building) -> void:
	supply = b
	b.supplier = self


## Carries the basket to the nearest storage.
func _haul() -> void:
	var spot: Vector2i = game.nearest_depot(cellp)
	if spot.x >= 0 and _go(spot):
		hauling = true


func _go(spot: Vector2i) -> bool:
	var p := world.astar.get_id_path(cellp, spot)
	if p.is_empty() and cellp != spot:
		return false
	path.clear()
	for k in range(1, p.size()):
		path.append(p[k])
	step_ready = false
	build_t = 0.0
	state = WALK
	return true


func _fall(dt: float) -> void:
	var target := _cell_pos(cellp + Vector2i.DOWN)
	position = position.move_toward(target, 6.0 * World.CELL * dt)
	if position.is_equal_approx(target):
		cellp += Vector2i.DOWN
		state = IDLE
		think = 0.0


func _walk(dt: float) -> void:
	if not _job_valid():
		# order cancelled: finish the current step, never stop between two cells
		_release()
		if path.is_empty():
			state = IDLE
			return
		path.resize(1)
	if path.is_empty():
		_start_work()
		return
	if build_t > 0.0:
		build_t -= dt
		return
	if not step_ready:
		step_ready = true
		if world.prepare_step(cellp, path[0]):
			build_t = BUILD_TIME
			return
	var target := _cell_pos(path[0])
	if path[0].x == cellp.x:
		target.x -= jit  # climb in the middle of the ladder
	var to := target - position
	var step := SPEED * World.CELL * dt
	if absf(to.y) > 0.5:
		step *= CLIMB_FACTOR
	if to.x != 0.0:
		facing = 1 if to.x > 0.0 else -1
	if to.length() <= step:
		position = target
		cellp = path.pop_front()
		step_ready = false
	else:
		position += to.normalized() * step


func _start_work() -> void:
	if delivering:
		for k in pack:
			supply.ammo += pack[k]
		pack = {}
		_release()
		state = IDLE
		think = 0.0
		game.dispatch_now = true
		return
	if hauling:
		var trap := supply
		_release()
		game.unload(self)
		state = IDLE
		if trap and world.buildings.has(trap) and game.load_ammo(self, trap) and _go(trap.work_spot()):
			_supply(trap)
			delivering = true
			return
		think = 0.0
		game.dispatch_now = true
		return
	if site:
		if not game.start_site(site):
			_release()
			state = IDLE
			return
		if not pack.is_empty() and game.is_depot(cellp):
			game.unload(self)
		dig_dir = Vector2i(facing, 0)
		state = WORK
		return
	var x: int = job % World.W
	var y: int = job / World.W
	dig_dir = Vector2i(x, y) - cellp
	if dig_dir.x != 0:
		facing = dig_dir.x
	work_t = 0.0
	work_need = world.order_time(job) / game.pick_speed
	state = WORK


func _work(dt: float) -> void:
	if not _job_valid():
		_release()
		state = IDLE
		return
	if site:
		site.progress += dt
		if not site.built and fmod(anim, 0.42) < dt:
			game.spawn_chips(position + Vector2(facing * 8.0, -8.0), World.MANTLE, 2)
		if site.progress >= site.work_need():
			game.finish_site(site, self)
			_release()
			state = IDLE
			think = 0.0
			game.dispatch_now = true
		return
	work_t += dt
	var x: int = job % World.W
	var y: int = job / World.W
	if fmod(anim, 0.42) < dt:
		game.spawn_chips(Vector2((x + 0.5) * World.CELL, (y + 0.5) * World.CELL), world.cell[job], 3)
	if work_t >= work_need:
		var t := world.cell[job]
		if t == World.TUNNEL:
			world.lay_floor(job)
		else:
			put_in_pack(world.dig(x, y))
			game.cell_dug(Vector2i(x, y))
			game.spawn_chips(Vector2((x + 0.5) * World.CELL, (y + 0.5) * World.CELL), t, 10)
		job = -1
		state = IDLE
		if load_size() >= CARRY:
			_haul()
		think = 0.0
		game.dispatch_now = true


const SHOULDER := Vector2(0, -8.6)
const HIP := -4.2


## Draws one painted part, turned by `ang` around `pivot`. Pictures face right.
func _part(name: String, at: Vector2, pivot := Vector2.ZERO, ang := 0.0, tint := Color.WHITE) -> void:
	var flip := Transform2D(0.0, Vector2(facing, 1), 0.0, at)
	draw_set_transform_matrix(flip * Transform2D(ang, pivot) * Transform2D(0.0, -pivot))
	Art.put_dwarf_part(self, name, tint)


func _arm(at: Vector2, ang: float, tool: String) -> void:
	if tool != "":
		_part(tool, at, SHOULDER, ang)
	_part("sleeve", at, SHOULDER, ang, tunic)
	_part("hand", at, SHOULDER, ang)


func tool_is_hammer() -> bool:
	if site:
		return not (site.built and site.type in ["mine", "grove"])
	return job >= 0 and world.cell[job] == World.TUNNEL


func _draw() -> void:
	var walking := state == WALK
	var stride := sin(anim * 12.0) * 0.55 if walking else 0.0
	var by := Vector2(0, -absf(sin(anim * 12.0)) * 1.1 if walking else sin(anim * 2.0) * 0.25)
	Art.put_glow(self, Vector2(0, 0), 8.0, Color(0.05, 0.02, 0.08, 0.45))
	_part("leg_back", Vector2.ZERO, Vector2(-1.9, HIP), stride)
	_part("leg_front", Vector2.ZERO, Vector2(1.7, HIP), -stride)
	if climbing:
		_arm(by, -1.25 + sin(anim * 9.0) * 0.35, "")
	if not pack.is_empty():
		var most: String = pack.keys()[0]
		for k: String in pack:
			if pack[k] > pack[most]:
				most = k
		_part("load", by, Vector2.ZERO, 0.0, Hud.RES_COL[most].lightened(0.25))
		_part("basket", by)
	_part("tunic", by, Vector2.ZERO, 0.0, tunic)
	_part("belt", by)
	_part("head", by)
	_part("beard", by, Vector2(1.5, -10), sin(anim * 2.6) * 0.04, beard)
	if climbing:
		_arm(by, -1.25 - sin(anim * 9.0) * 0.35, "")
	elif state == WORK and site and site.built and site.type in ["farm", "thrower"]:
		_arm(by, 0.2 + sin(anim * 5.0) * 0.25, "")  # tending the mushrooms by hand
	elif state == WORK:
		var aim := clampf(dig_dir.y, -1, 1) * 0.6
		_arm(by, aim - 1.1 + 1.7 * absf(sin(anim * 6.5)), "hammer" if tool_is_hammer() else "pickaxe")
	else:
		_arm(by, 0.75 - stride * 0.3, "pickaxe")
	draw_set_transform(Vector2.ZERO)
	Art.put_glow(self, Vector2(3.6 * facing, -14.6) + by, 9.0, Color(1.0, 0.86, 0.45, 0.35))


func to_save() -> Dictionary:
	return {"cell": cellp, "look": look, "pack": pack.duplicate(), "bringing": bringing, "home": world.buildings.find(home)}
