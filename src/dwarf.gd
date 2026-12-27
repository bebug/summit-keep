class_name Dwarf
extends Node2D
## A worker. Digs and builds what the dispatcher hands out, or runs the building they are assigned to.

enum { IDLE, WALK, WORK, FALL }

const SPEED := 3.4  ## cells per second on flat ground
const CLIMB_FACTOR := 0.6
const WADE := 0.5  ## in deep water
const STEP_TIME := 1.0 / SPEED
const CLIMB_TIME := STEP_TIME / CLIMB_FACTOR
const CARRY := 8  ## units that fit into the basket, more with a better brewery, see carry() in main.gd
const BUILD_TIME := 0.35  ## seconds to put up one ladder or plank

const PATIENCE := 2.5  ## seconds a worker waits for a carrier before going themselves
const PICK_BONUS := 0.25  ## speed gained per pick tier
const PICK_PIC := ["pickaxe_0", "pickaxe", "pickaxe_2", "pickaxe_3"]
## The digger's helmet shows the pick from afar: leather, iron, blue steel, crystal.
const HELMET := [Color(0.72, 0.56, 0.42), Color(1.0, 1.0, 1.0), Color(0.55, 0.72, 1.15), Color(0.50, 1.15, 1.15)]
## Look of the professions, by workplace: tool, how it moves, tunic, and apron if there is one.
const JOBS := {
	"mine": {"name": "Miner", "tool": "pick", "move": "swing", "tunic": Color(0.80, 0.52, 0.22)},
	"quarry": {"name": "Quarryman", "tool": "hammer", "move": "swing", "tunic": Color(0.62, 0.60, 0.58)},
	"farm": {"name": "Farmer", "tool": "hoe", "move": "swing", "tunic": Color(0.42, 0.66, 0.86)},
	"grove": {"name": "Woodcutter", "tool": "axe", "move": "swing", "tunic": Color(0.40, 0.62, 0.30)},
	"sawmill": {"name": "Sawyer", "tool": "saw", "move": "stir", "tunic": Color(0.86, 0.62, 0.34), "apron": Color(0.62, 0.40, 0.24)},
	"stonecutter": {"name": "Stonecutter", "tool": "hammer", "move": "swing", "tunic": Color(0.72, 0.74, 0.80), "apron": Color(0.95, 0.93, 0.88)},
	"copper_smelter": {"name": "Copper smelter", "tool": "tongs", "move": "stir", "tunic": Color(0.24, 0.56, 0.46), "apron": Color(0.40, 0.26, 0.20)},
	"smelter": {"name": "Iron smelter", "tool": "tongs", "move": "stir", "tunic": Color(0.80, 0.36, 0.20), "apron": Color(0.36, 0.26, 0.24)},
	"steelworks": {"name": "Steelmaker", "tool": "tongs", "move": "stir", "tunic": Color(0.34, 0.42, 0.62), "apron": Color(0.30, 0.26, 0.30)},
	"coppersmith": {"name": "Coppersmith", "tool": "hammer", "move": "swing", "tunic": Color(0.30, 0.58, 0.52), "apron": Color(0.78, 0.46, 0.26)},
	"forge": {"name": "Smith", "tool": "hammer", "move": "swing", "tunic": Color(0.90, 0.88, 0.82), "apron": Color(0.48, 0.30, 0.20)},
	"workshop": {"name": "Mechanic", "tool": "wrench", "move": "stir", "tunic": Color(0.36, 0.50, 0.78), "apron": Color(0.80, 0.66, 0.36)},
	"thrower": {"name": "Gunner", "tool": "", "move": "stir", "tunic": Color(0.80, 0.24, 0.20)},
	"pitch": {"name": "Pitch cooker", "tool": "ladle", "move": "stir", "tunic": Color(0.34, 0.30, 0.36), "apron": Color(0.70, 0.42, 0.22)},
	"powder": {"name": "Powder maker", "tool": "ladle", "move": "stir", "tunic": Color(0.56, 0.36, 0.68), "apron": Color(0.92, 0.84, 0.42)},
	"kitchen": {"name": "Cook", "tool": "ladle", "move": "stir", "tunic": Color(0.92, 0.88, 0.80), "apron": Color(0.98, 0.96, 0.92)},
	"brewery": {"name": "Brewer", "tool": "ladle", "move": "stir", "tunic": Color(0.72, 0.50, 0.24), "apron": Color(0.46, 0.62, 0.40)},
}

## How well a dwarf has eaten. Work that needs better fare than this goes at half speed.
const FARE := ["hungry", "had raw mushrooms", "had a warm meal", "had a warm meal and beer"]
const MEAL_TIME := 200.0
const GRACE := 60.0  ## still content this long after the next meal is due
const EARLY := 120.0
const POOR := 0.5
const MERRY := 1.15
const HUNGRY_STEP := 0.75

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
var tier := 0  ## our own pick
var pick_from: Building  ## forge where a new pick waits for us
var pick_new := 0
var fetching_pick := false
var batches := 0  ## input for a workplace in the basket
var collecting: Building  ## workplace whose goods we carry away
var strolling := false  ## off duty
var rest_t := 1.0
var mug := false
var patience := 0.0
var idle_t := 0.0
var supply: Building  ## trap or workplace we fetch goods for
var fare := 1
var meal_t := MEAL_TIME * randf_range(0.3, 1.0)  ## seconds until the next meal
var escape_t := 0.0
var errand := ""  ## "flee" from gas or water, or "eat"
var stunned := 0.0  ## seconds until they get up again
var delivering := false  ## they are in the basket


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
	if stunned > 0.0 and state != FALL:
		stunned -= dt
		rotation = -1.35 * facing * clampf(stunned * 2.0, 0.0, 1.0)
		queue_redraw()
		if world.supported(cellp):
			return
	anim += dt
	meal_t -= dt
	if meal_t < -GRACE:
		fare = 0
	# the ground may have been dug away under our feet
	if (state == IDLE or state == WORK) and not world.supported(cellp):
		_release()
		world.pit_ladder(cellp + Vector2i.DOWN)
		state = FALL
	if world.is_soaked(cellp):
		escape_t -= dt
		if escape_t <= 0.0 and state != FALL and not (state == WALK and world.dry_way(cellp, path)):
			escape_t = 0.5
			_leave_water()
	match state:
		IDLE:
			if pick_from:
				_fetch_pick()
			elif _wants_meal() and pack.is_empty():
				_go_eating()
			elif at_post():
				rest_t = 1.0
				think -= dt
				if think <= 0.0:
					think = 0.2
					_tend_home()
			else:
				idle_t += dt
				rest_t -= dt
				if not pack.is_empty():
					if idle_t > 0.35:
						idle_t = 0.0
						_haul()
				elif rest_t <= 0.0:
					_stroll()
		WALK:
			_walk(dt)
		WORK:
			_work(dt)
		FALL:
			_fall(dt)
	if state != IDLE:
		idle_t = 0.0
		if not strolling:
			rest_t = 1.0
			mug = false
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
	strolling = false
	errand = ""
	fetching_pick = false
	if collecting and collecting.porter == self:
		collecting.porter = null
	collecting = null
	if supply and supply.supplier == self:
		supply.supplier = null
	supply = null


func _job_valid() -> bool:
	if hauling or errand != "":
		return true
	if strolling:
		return not at_post() and pick_from == null
	if fetching_pick:
		return pick_from != null and world.buildings.has(pick_from)
	if collecting:
		return world.buildings.has(collecting)
	if delivering:
		return world.buildings.has(supply)
	if site:
		return world.has_site(site)
	return job >= 0 and world.marked.has(job)


func is_free() -> bool:
	return errand == "" and stunned <= 0.0 and not _wants_meal() and not at_post() and supply == null and collecting == null and pick_from == null


func can_take() -> bool:
	return (state == IDLE or strolling) and not _wants_meal() and errand == "" and stunned <= 0.0


## Takes a dig order (cell index), a construction site, or an errand: ["in" or "out", workplace].
func take(task: Variant) -> void:
	if task is Array:
		if task[0] == "in":
			_bring_to(task[1])
		elif load_size() >= CARRY:
			_haul()
		elif _go(task[1].work_spot()):
			collecting = task[1]
			collecting.porter = self
		return
	if task is Building and task.built and Building.AMMO.has(task.type):
		_bring_to(task)
	elif task is Building:
		if _go(task.work_spot()):
			site = task
			site.builder = self
	elif _go(world.job_spot(task % World.W, task / World.W)):
		job = task
		world.claimed[job] = self


## Where and in how many seconds this dwarf can start something new.
func free_cell() -> Vector2i:
	return path[-1] if state == WALK and not strolling and not path.is_empty() else cellp


func free_in() -> float:
	if state == IDLE or state == FALL or strolling:
		return 0.0
	var left := 0.0
	if site:
		left = site.work_need() - site.progress
	elif job >= 0:
		left = world.order_time(job) / dig_speed() - (work_t if state == WORK else 0.0)
	if state == WALK:
		left += path.size() * CLIMB_TIME
	return maxf(left, 0.0)


## Assigns the dwarf to a building for good; null sends them back to digging.
func set_home(b: Building) -> void:
	home = b
	patience = 0.0
	_release()
	if state == WORK:
		state = IDLE


func dig_speed() -> float:
	return 1.0 + PICK_BONUS * tier


## True while the workplace has something to do. Otherwise we help the others.
func at_post() -> bool:
	return home != null and game.has_work(home)


## An assigned dwarf works at their building. Others bring the input and carry the goods away;
## if nobody comes for a while, they do it themselves.
func _tend_home() -> void:
	if not pack.is_empty():
		_haul()
	elif cellp != home.work_spot():
		if _go(home.work_spot()):
			site = home
	elif home.works and home.works.builder == null and not game.flooded(home):
		site = home.works
		site.builder = self
		_start_work()
	elif game.site_ready(home):
		patience = 0.0
		site = home
		_start_work()
	else:
		patience += 0.2
		if patience < PATIENCE:
			return
		patience = 0.0
		if Building.weight(home.out) >= home.out_cap():
			if home.porter == null:
				_take_goods(home)
		elif game.wants_goods(home):
			_bring_to(home)


## Off duty: walks somewhere and has a drink.
func _stroll() -> void:
	rest_t = randf_range(2.0, 6.0)
	mug = false
	var spots: Array[Vector2i] = [world.depot() + Vector2i(randi_range(-4, 4), 0)]
	for b in world.buildings:
		if b.built and b.type in ["house", "storage", "farm"]:
			spots.append(b.work_spot() + Vector2i(randi_range(-1, 1), 0))
	var to: Vector2i = spots.pick_random()
	if world.get_c(to.x, to.y) == World.TUNNEL and world.supported(to) and _go(to):
		strolling = true


## Drops everything and runs to the nearest safe place.
func flee(danger: Vector2) -> void:
	if state == FALL or stunned > 0.0:
		return
	_release()
	var spot := Dispatcher.nearest_where(world, cellp, func(c: Vector2i): return danger.distance_to(c) > World.GAS_REACH + 2.5 and world.supported(c))
	if spot.x >= 0 and _go(spot):
		errand = "flee"
	elif state == WORK:
		state = IDLE


## Drops everything and gets out of the water, if possible to firm ground some steps away from it.
func _leave_water() -> void:
	_release()
	var away := func(c: Vector2i) -> bool:
		if not world.is_solid(world.get_c(c.x, c.y + 1)) and not world.has_fit(c + Vector2i.DOWN, World.BEAM):
			return false
		for y in range(-1, 2):
			for x in range(-2, 3):
				if world.is_soaked(c + Vector2i(x, y)):
					return false
		return true
	var spot := Dispatcher.nearest_where(world, cellp, away)
	if spot.x < 0:
		spot = Dispatcher.nearest_where(world, cellp, func(c: Vector2i): return not world.is_soaked(c) and world.supported(c))
	if spot.x >= 0 and _go(spot):
		errand = "flee"
	elif state == WORK:
		state = IDLE


## Knocked out by a blast.
func stun(secs: float) -> void:
	_release()
	stunned = secs
	if state == WALK and not path.is_empty():
		cellp = path[0]
		position = _cell_pos(cellp)
	path.clear()
	if state != FALL:
		state = IDLE


## Crews of bolt throwers eat early, because they stay at their post during a wave.
func _wants_meal() -> bool:
	if meal_t > EARLY or not game.has_food():
		return false
	if home and home.type == "thrower":
		return not at_post()
	return meal_t <= 0.0


func _go_eating() -> void:
	var spot: Vector2i = game.nearest_depot(cellp)
	if spot.x >= 0 and _go(spot):
		errand = "eat"
	else:
		meal_t = 5.0


## Speed at work that needs the given fare.
func effort(need: int) -> float:
	if fare < need or fare == 0:
		return POOR
	return MERRY if fare == 3 else 1.0


func _fetch_pick() -> void:
	if not world.buildings.has(pick_from) or not pick_from.picks.has(pick_new) or not _go(pick_from.work_spot()):
		pick_from = null
		return
	fetching_pick = true


## Walks to a storage first, then with the goods to the workplace or trap.
func _bring_to(b: Building) -> void:
	_haul()
	if hauling:
		_supply(b)


## Fills the basket at a workplace and carries it to a storage.
func _take_goods(b: Building) -> void:
	for k: String in b.out.keys():
		var n := mini(b.out[k], maxi(CARRY * game.carry() - load_size(), 0) / Building.WEIGHT.get(k, 1))
		if n > 0:
			put_in_pack({k: n})
			b.out[k] -= n
			if b.out[k] == 0:
				b.out.erase(k)
	_haul()


func load_size() -> int:
	return Building.weight(pack)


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
	if (p.is_empty() and cellp != spot) or not world.dry_way(cellp, p):
		return false
	# called off between two cells while strolling: go back first unless the way leads on
	var next := path[0] if state == WALK and not path.is_empty() else cellp
	path.clear()
	for k in range(1, p.size()):
		path.append(p[k])
	strolling = false
	if next != cellp and (path.is_empty() or path[0] != next):
		path.push_front(cellp)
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
	if not step_ready and not world.may_step(cellp, path[0]):
		# water has come in: go round it, or give up
		if strolling or not _go(path[-1]):
			path.clear()
			_release()
			state = IDLE
			return
	if not step_ready:
		step_ready = true
		if path[0] != cellp and world.prepare_step(cellp, path[0]):
			build_t = BUILD_TIME
			return
	var target := _cell_pos(path[0])
	if path[0].x == cellp.x:
		target.x -= jit  # climb in the middle of the ladder
	var to := target - position
	var step := SPEED * World.CELL * dt
	if absf(to.y) > 0.5:
		step *= CLIMB_FACTOR
	if world.depth(cellp) > World.DEEP_WATER:
		step *= WADE
	if fare == 0:
		step *= HUNGRY_STEP
	elif fare == 3:
		step *= MERRY
	if to.x != 0.0:
		facing = 1 if to.x > 0.0 else -1
	if to.length() <= step:
		position = target
		cellp = path.pop_front()
		step_ready = false
	else:
		position += to.normalized() * step


func _start_work() -> void:
	if errand != "":
		var hungry := errand == "eat"
		_release()
		state = IDLE
		if hungry:
			game.feed(self)
			mug = fare == 3
			game.dispatch_now = true
		return
	if strolling:
		_release()
		state = IDLE
		mug = randf() < 0.6
		return
	if fetching_pick:
		if pick_from.picks.has(pick_new):
			pick_from.picks.erase(pick_new)
			tier = pick_new
			game.got_pick(self)
		pick_from = null
		_release()
		state = IDLE
		game.dispatch_now = true
		return
	if collecting:
		var from := collecting
		_release()
		state = IDLE
		_take_goods(from)
		return
	if delivering:
		var b := supply
		if Building.AMMO.has(b.type):
			for k in pack:
				b.ammo += pack[k]
		else:
			b.stock += batches
		pack = {}
		_release()
		state = IDLE
		if self != b.worker and b.porter == null and not b.out.is_empty():
			_take_goods(b)  # no way back with an empty basket
			return
		think = 0.0
		game.dispatch_now = true
		return
	if hauling:
		var trap := supply
		_release()
		game.unload(self)
		state = IDLE
		if trap and world.buildings.has(trap) and game.load_goods(self, trap) and _go(trap.work_spot()):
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
	work_need = world.order_time(job) / dig_speed()
	state = WORK


func _work(dt: float) -> void:
	if not _job_valid():
		_release()
		state = IDLE
		return
	if site:
		site.progress += dt * effort(Building.FARE.get(site.type, 1) if site.built else 1) * (dig_speed() if site.built and site.type in ["mine", "quarry"] else 1.0)
		if not site.built and _strikes(dt):
			game.spawn_chips(position + Vector2(facing * 8.0, -8.0), World.MANTLE, 2)
		if site.progress >= site.work_need():
			game.finish_site(site, self)
			_release()
			state = IDLE
			think = 0.0
			game.dispatch_now = true
		return
	work_t += dt * effort(World.DIG_FARE[world.cell[job]])
	var x: int = job % World.W
	var y: int = job / World.W
	if _strikes(dt):
		game.spawn_chips(Vector2((x + 0.5) * World.CELL, (y + 0.5) * World.CELL), world.cell[job], 3)
	if work_t >= work_need:
		var t := world.cell[job]
		if t == World.TUNNEL:
			world.lay_floor(job)
		else:
			var pocket := world.pocket_at(Vector2i(x, y))
			put_in_pack(world.dig(x, y))
			game.cell_dug(Vector2i(x, y), pocket)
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
	_part("sleeve", at, SHOULDER, ang, JOBS[home.type]["tunic"] if home else tunic)
	_part("hand", at, SHOULDER, ang)


func tool_is_hammer() -> bool:
	if site:
		return not (site.built and site.type == "mine")
	return job >= 0 and world.cell[job] == World.TUNNEL


## Tool in the hand. At work it is the one for the task, otherwise the one of the profession.
func _tool() -> String:
	var name: String = JOBS[home.type]["tool"] if home else "pick"
	if state == WORK and not (site and site == home and site.built):
		name = "hammer" if tool_is_hammer() else "pick"
	return PICK_PIC[tier] if name == "pick" else name


# --- style sample: whole painted bodies, one picture per step

const SWING := 0.84  ## seconds for one blow
const SWING_AT := [0.0, 0.14, 0.28, 0.40, 0.52, 0.58, 0.66, 0.80]  ## when each picture starts, the fifth hits


func _is_sample() -> bool:
	return Art.style != "" and (home == null or home.type == "forge")


## True at the moment the tool hits.
func _strikes(dt: float) -> bool:
	return fposmod(anim - SWING * SWING_AT[5], SWING) < dt if _is_sample() else fmod(anim, 0.42) < dt


func _draw_sample() -> void:
	var smith := home != null
	var action := "stand"
	var k := int(anim * 3.0) % 4
	var lean := 0.0
	if climbing:
		action = "climb"
		k = int(anim * 7.0) % 4
	elif state == WALK:
		action = "walk"
		k = int(anim * 13.0) % 8
	elif state == WORK:
		action = "swing"
		var u := fposmod(anim, SWING) / SWING
		k = SWING_AT.rfind_custom(func(v: float): return v <= u)
		lean = clampf(dig_dir.y, -1, 1) * 0.3
	var mark: Dictionary = Art.marks["actions"][action][k]
	var size := Vector2(Art.marks["size"][0], Art.marks["size"][1])
	var foot := Vector2(Art.marks["foot"][0], Art.marks["foot"][1])
	var at := Transform2D(0.0, Vector2(facing, 1) * 0.86, 0.0, Vector2.ZERO) * Transform2D(lean, Vector2(0, -5)) * Transform2D(0.0, Vector2(0, 5))
	var sheet := Art.trial_tex("dwarf_apron" if smith and Art.style == "cast" else "dwarf")
	var row: Array = Art.TRIAL_ROW[action]
	var cell := Vector2(sheet.get_width() / 8.0, sheet.get_height() / 15.0)
	var layer := func(n: int, tint: Color) -> void:
		draw_set_transform_matrix(at)
		draw_texture_rect_region(sheet, Rect2(-foot, size), Rect2(Vector2(row[1] + k, row[0] + n) * cell, cell), tint)
	Art.put_glow(self, Vector2(0, 0), 8.0, Color(0.05, 0.02, 0.08, 0.45))
	if not pack.is_empty():
		var most: String = pack.keys()[0]
		_part("load", Vector2(-1, 0), Vector2.ZERO, 0.0, Hud.RES_COL[most].lightened(0.25))
		_part("basket", Vector2(-1, 0))
	layer.call(0, Color.WHITE)
	layer.call(1, JOBS["forge"]["tunic"] if smith else tunic)
	layer.call(2, beard)
	if smith and Art.style == "cast":
		layer.call(3, JOBS["forge"]["apron"])
	var h: Array = mark["hat"]
	draw_set_transform_matrix(at * Transform2D(h[2], Vector2(h[0], h[1])))
	draw_texture_rect(Art.trial_tex("hat_forge" if smith else "hat_digger"), Rect2(-7, -11.2, 16, 12), false, Color.WHITE if smith else HELMET[tier])
	if mark["tool"] != null:
		var name := _tool()
		draw_set_transform_matrix(at * Transform2D(mark["tool"][2], Vector2(mark["tool"][0], mark["tool"][1])))
		draw_texture_rect(Art.trial_tex(name), Rect2(-10, -16, 20, 20), false)
		layer.call(4, Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	if not smith:
		Art.put_glow(self, Vector2((h[0] + 4.0) * facing, h[1] - 6.0) * 0.86, 9.0, Color(1.0, 0.86, 0.45, 0.35))
	if fare == 0:
		Art.put(self, "hungry", Vector2(2, -21))


func _draw() -> void:
	if _is_sample():
		_draw_sample()
		return
	var look_of: Dictionary = JOBS[home.type] if home else {}
	var cloth: Color = look_of.get("tunic", tunic)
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
	_part("tunic", by, Vector2.ZERO, 0.0, cloth)
	if look_of.has("apron"):
		_part("apron", by, Vector2.ZERO, 0.0, look_of["apron"])
	_part("belt", by)
	_part("head", by)
	if home:
		_part("hat_" + home.type, by)
	else:
		_part("hat_digger", by, Vector2.ZERO, 0.0, HELMET[tier])
	_part("beard", by, Vector2(1.5, -10), sin(anim * 2.6) * 0.04, beard)
	if climbing:
		_arm(by, -1.25 - sin(anim * 9.0) * 0.35, "")
	elif state == WORK and site and site == home and look_of["move"] == "stir":
		_arm(by, 0.2 + sin(anim * 5.0) * 0.25, _tool())
	elif state == WORK:
		var aim := clampf(dig_dir.y, -1, 1) * 0.6
		_arm(by, aim - 1.1 + 1.7 * absf(sin(anim * 6.5)), _tool())
	elif mug and state == IDLE:
		_arm(by, -0.15 - 0.75 * maxf(sin(anim * 1.4), 0.0), "mug")
	else:
		_arm(by, 0.75 - stride * 0.3, _tool())
	draw_set_transform(Vector2.ZERO)
	if home == null or home.type == "mine":
		Art.put_glow(self, Vector2(3.6 * facing, -14.6) + by, 9.0, Color(1.0, 0.86, 0.45, 0.35))


	if fare == 0:
		Art.put(self, "hungry", Vector2(2, -21))


func to_save() -> Dictionary:
	return {"fare": fare, "meal_t": meal_t, "cell": cellp, "look": look, "pack": pack.duplicate(), "tier": tier, "home": world.buildings.find(home)}
