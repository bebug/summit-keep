extends Node2D
## Game root: builds world, layers, camera, dwarves, HUD; handles mouse input.

const WaterS := preload("res://src/water_view.gd")
const OverlayS := preload("res://src/overlay.gd")
const FittingsS := preload("res://src/fittings.gd")
const BuildingsS := preload("res://src/buildings_view.gd")

const BASE_CAP := 60
const STORAGE_CAP := 60
const START_DWARVES := 7
const BEDS_PER_HOUSE := 3
const SWAP_EVERY := 10.0  ## seconds on the clock at the wall between two looks for good picks at workplaces
const SWAP_MOST := 3  ## workplaces that change their dwarf at once
const KEEP_FREE := 3  ## finished workplaces only take a dwarf by themselves while more than this are free
const DWARF_FOOD := 8
## Every stage of the keep adds this much.
const KEEP_CAP := 30
const KEEP_BEDS := 2
const SKY_ABOVE := 400.0  ## open sky above the top row, so that the boxes on screen never hide the keep
const FAR_SIGHT := 20  ## cells beyond the tunnels that can be seen to the left, to the right and below
const FUSE := 3.0
const SHAKE := 11.0  ## pixels the picture jumps when the earth shakes
const SHAKE_TIME := 0.9
const STILL := 0.04  ## speed of the game in the blink after a heavy blow
const STILL_PAUSE := 450  ## ms between two such blinks at least
const WIN_WAIT := 11.0  ## seconds to watch the fireworks before the menu comes
const STUN := 25.0
const AUTOSAVE_S := 120.0
const SAVED := ["res", "met", "fuses", "pick_queue", "keep_level", "clock", "plans", "goods_met", "tale", "tips"]

## What the scene starts with after a reload: {"load": data} or {"seed": number}, and the "place" of its saved games.
static var next_start := {}

var world := World.new()
var terrain: Sprite2D
var tmat: ShaderMaterial
var sky_mat: ShaderMaterial
var smite_elf: Elf  ## picked for lightning
var smite_t := 0  ## when, in milliseconds
var dust: Particles
var snow: SnowView
var storm: StormView
var fireworks := Fireworks.new()
var firs: Firs
var lit_mat: ShaderMaterial  ## lamp light on everything inside the mountain
var cam: Camera2D
var hud: Hud
var overlay: Node2D
var dwarves: Array = []
var res := {"stone": 20, "wood": 0, "coal": 0, "iron_ore": 0, "gold": 0, "crystal": 0, "sulphur": 0, "copper_ore": 0, "wolfram": 0, "food": 20, "meals": 0, "beer": 0, "pitch": 0, "powder": 0,
	"beams": 10, "blocks": 0, "iron": 0, "copper": 0, "steel": 0, "pipes": 0, "gears": 0, "boulders": 0, "bolts": 0}
## Goods that have been in store or that a building handles. The others are not shown yet.
var goods_met := {}
## The best pick of all dwarves. Setting it hands one to everybody.
var pick_tier: int:
	get:
		return dwarves.reduce(func(n: int, d: Dwarf): return maxi(n, d.tier), 0)
	set(v):
		for d: Dwarf in dwarves:
			d.tier = v
var mode := "dig"
var build_type := ""  ## empty while the build tree is open
var swap_t := SWAP_EVERY
var keep_later: Building  ## expansion that waits until the keep is repaired
var keep_level := 1  ## 1..Building.KEEP.size()
var raid: Raid
var menu: GameMenu
var pad: Pad
var tips := []  ## what the clan has been told once
var tale := []  ## boss of this wave once it is gone, and how many were beaten then, 0 if it got away
var pages := false  ## bosses speak to the player, but not in scripted games
var playing := false  ## false while the start menu is open
var autosave_t := 0.0
var place := 0  ## of the saved games of this mountain
var pan_dist := 0.0
var shake := 0.0  ## 1 right after a quake
var still_to := 0  ## ms, end of the blink in which the game almost stands. 0 if it runs
var still_next := 0
var last_tick := 0
var loot_view: LootView
var relieve_t := 0.0
var win_t := 0.0  ## until the menu tells that the mountain is won
var won := false
var fuses := []  ## gas that is about to blow up: number of the pocket, seconds left
var smokes := []  ## gas and smoke that bar the tunnels: p (middle), t (seconds left), cells, blown, pocket
var met := []  ## kinds of elves that came before
var news := ""  ## what happened to a boss, told again when the wave is over
var plans := []  ## traps from Building.PLANS that the clan can build
var pick_queue := []  ## tiers of the picks that are paid for and wait for a forge
var dwarf_layer: Node2D
var selected: Building
var sound: Sound
var dispatch_now := false
var dispatch_t := 0.0
var drag_from := Vector2i(-1, -1)
var drag_to := Vector2i(-1, -1)
var hover := Vector2i(-1, -1)
var panning := false
var mouse_at := Vector2.ZERO
var speed := 1.0
var last_speed := 1.0  ## to go on with after a pause
var args := {}
var frame := 0
var shot_done := false
var clock := 0.0

const DOUBLE_CLICK := 200  ## milliseconds
const SKY_PICTURES := {"stroke_tex": "strokes", "sky_tex": "sky", "cloud_tex": "clouds", "far_tex": "ridge_far", "mid_tex": "ridge_mid", "near_tex": "ridge_near"}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var t0 := Time.get_ticks_msec()
	var start := next_start
	next_start = {}
	var saved: Dictionary = start.get("load", {})
	if saved.is_empty():
		world.generate(int(args.get("seed", start.get("seed", randi() % 100000))))
	else:
		world.restore(saved["world"])
	print("world ready in %d ms: %s" % [Time.get_ticks_msec() - t0, world.stats()])

	sound = Sound.new()
	add_child(sound)
	sound.setup(self)
	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -10
	add_child(sky_layer)
	var sky := ColorRect.new()
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	for k: String in SKY_PICTURES:
		sky_mat.set_shader_parameter(k, load("res://art/sky/%s.png" % SKY_PICTURES[k]))
	sky.material = sky_mat
	sky_layer.add_child(sky)

	firs = Firs.new()
	add_child(firs)
	firs.setup(world)
	terrain = Sprite2D.new()
	terrain.texture = world.tex
	terrain.centered = false
	terrain.scale = Vector2(World.CELL, World.CELL)
	terrain.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tmat = ShaderMaterial.new()
	tmat.shader = load("res://shaders/terrain.gdshader")
	tmat.set_shader_parameter("grid", Vector2(World.W, World.H))
	tmat.set_shader_parameter("art", Art.terrain_array())
	terrain.material = tmat
	add_child(terrain)
	lit_mat = ShaderMaterial.new()
	lit_mat.shader = load("res://shaders/lit.gdshader")
	lit_mat.set_shader_parameter("grid", Vector2(World.W, World.H))
	for mat: ShaderMaterial in [tmat, lit_mat]:
		mat.set_shader_parameter("light_tex", world.light_tex)
		mat.set_shader_parameter("fire_tex", world.fire_tex)

	raid = Raid.new()
	raid.setup(self, world)
	_add_buildings_view(false)
	var fittings := FittingsS.new()
	fittings.world = world
	fittings.material = lit_mat
	add_child(fittings)

	add_child(raid)
	dwarf_layer = Node2D.new()
	dwarf_layer.name = "Dwarves"
	dwarf_layer.material = lit_mat
	add_child(dwarf_layer)
	if saved.is_empty():
		for n in START_DWARVES:
			_spawn_dwarf()
	else:
		_restore_colony(saved)
	var flood := WaterS.new()
	flood.setup(world, tmat)
	add_child(flood)
	_add_buildings_view(true)

	overlay = OverlayS.new()
	overlay.main = self
	overlay.world = world
	add_child(overlay)

	loot_view = LootView.new()
	add_child(loot_view)
	loot_view.setup(self)
	dust = Particles.new(self)
	add_child(dust)
	var smoke := SmokeView.new()
	smoke.main = self
	add_child(smoke)
	snow = SnowView.new()
	add_child(snow)
	snow.setup(self)
	storm = StormView.new()
	add_child(storm)
	storm.setup(self)
	fireworks.main = self
	add_child(fireworks)

	cam = Camera2D.new()
	cam.position = Vector2((world.peak_x - 6) * World.CELL, (world.floor_row[world.peak_x] + 10) * World.CELL)
	cam.zoom = Vector2.ONE * float(args.get("zoom", "2.0"))
	if args.has("cam"):
		var cp: PackedStringArray = args["cam"].split(",")
		cam.position = Vector2(float(cp[0]), float(cp[1])) * World.CELL
	if not saved.is_empty():
		cam.position = saved["cam"]
		cam.zoom = Vector2.ONE * saved["zoom"]
	add_child(cam)
	cam.make_current()

	var paper_layer := CanvasLayer.new()
	paper_layer.layer = 50
	add_child(paper_layer)
	var paper := ColorRect.new()
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/paper.gdshader")
	paper.material = pm
	paper_layer.add_child(paper)

	Keys.setup()
	Bounce.setup()
	View.setup()
	SaveGame.adopt()
	place = start.get("place", 0)
	get_tree().node_added.connect(_on_node)
	hud = Hud.new()
	add_child(hud)
	hud.setup(self)
	menu = GameMenu.new()
	add_child(menu)
	menu.setup(self, hud.theme)
	pad = Pad.new()
	add_child(pad)
	pad.setup(self)

	if args.has("auto"):
		_auto_plan()
	if args.has("speed"):
		set_speed(float(args["speed"]))
	else:
		set_speed(1.0)
	pages = args.is_empty()
	if args.is_empty() and start.is_empty():
		menu.show_start()
		if Intro.seen:
			intro_over()
		else:
			var intro := Intro.new()
			add_child(intro)
			intro.setup(self)
	else:
		playing = true
		Music.want(get_tree().root, "calm" if raid.calm() else "raid")


func _on_node(n: Node) -> void:
	Bounce.wire(n)


func intro_over() -> void:
	Bounce.come(menu.mid)
	Music.want(get_tree().root, "title")


func _add_buildings_view(ghost: bool) -> void:
	var v := BuildingsS.new()
	v.main = self
	v.world = world
	v.ghost = ghost
	if ghost:
		v.modulate.a = 0.7
	else:
		v.material = lit_mat
	add_child(v)


func _spawn_dwarf() -> void:
	var n := dwarves.size()
	var c := Vector2i(world.hall.position.x + 2 + (n % 5) * 2, world.hall.end.y - 1)
	while world.get_c(c.x, c.y) != World.TUNNEL:
		c.x -= 1
	_add_dwarf(c, n)


func _add_dwarf(c: Vector2i, look: int) -> Dwarf:
	var d := Dwarf.new()
	d.setup(world, self, c, look)
	d.use_parent_material = true
	dwarf_layer.add_child(d)
	dwarves.append(d)
	return d


func _restore_colony(d: Dictionary) -> void:
	var fresh := res
	for k: String in SAVED:
		set(k, d.get(k, get(k)))
	if d.get("pick_ordered", false):
		pick_queue = [d["pick_tier"] + 1]  # from the time when all dwarves shared one pick
	res.merge(fresh)  # goods that are newer than the saved game
	if not d.has("plans"):
		plans = Building.PLANS.keys()  # from the time when everybody knew every trap
	if d.has("raid"):
		raid.restore(d["raid"])
	for b in world.buildings:
		if Building.DEFENCE.has(b.type):
			raid.set_exit(b)
	if d["keep_progress"] >= 0.0:
		_start_keep_site(d.get("keep_type", "keep"))
		world.keep_site.progress = d["keep_progress"]
	if d.get("later_type", "") != "":
		_start_keep_site(d["later_type"])
		keep_later.progress = d["later_progress"]
	for s: Dictionary in d["dwarves"]:
		var o := _add_dwarf(s["cell"], s["look"])
		if s["home"] >= 0:
			o.set_home(world.buildings[s["home"]])
			o.home.worker = o
		o.pack = s["pack"]
		o.fare = s.get("fare", 1)
		o.meal_t = s.get("meal_t", o.meal_t)
		o.tier = s.get("tier", d.get("pick_tier", 0))
		o.dealt = s.get("dealt", o.home.dealt if o.home and o.home.type == "thrower" else 0.0)
	if d.has("raid") and not d["raid"].has("bosses"):
		raid.bosses_from(_depth_used())
	if not d["dwarves"].all(func(s: Dictionary): return s.has("dealt")):
		_find_crews.call_deferred()


## From the time when most weapons worked on their own: those that have done most get a crew first.
func _find_crews() -> void:
	var bare := world.buildings.filter(func(b: Building): return b.needs_worker() and b.type in Building.CREWED and b.worker == null)
	bare.sort_custom(func(a: Building, b: Building): return a.dealt > b.dealt)
	var n := 0
	for b: Building in bare:
		if _free_hands() > 0:
			assign_worker(b)
			n += int(b.worker != null)
	if not bare.is_empty():
		hud.flash("Weapons need a dwarf now. %d of %d without one got a crew.\nCrews dig and carry between the waves." % [n, bare.size()], 10.0)


## How deep the clan of an older saved game has got: by its picks and its buildings.
func _depth_used() -> int:
	var best := pick_tier
	for t: int in pick_queue:
		best = maxi(best, t)
	for b in world.buildings:
		best = maxi(best, maxi(Building.DEPTH.get(b.type, 0), b.pick))
		for t: int in b.picks:
			best = maxi(best, t)
	return mini(best, World.PICK_NAME.size() - 1)


func save_game(by_itself := false) -> bool:
	autosave_t = 0.0
	if place == 0:
		place = SaveGame.free_place()
	return place > 0 and SaveGame.write(self, SaveGame.auto(place) if by_itself else SaveGame.manual(place))


func load_game(path: String) -> bool:
	var d := SaveGame.read(path)
	if d.is_empty():
		return false
	var to := SaveGame.place_of(path)
	if to != place and not park():
		return false
	_restart({"load": d, "place": to})
	return true


## Saves this mountain before the player goes to another one. False if that fails.
func park() -> bool:
	return not playing or not args.is_empty() or save_game(true)


func new_mountain(to: int) -> void:
	_restart({"seed": randi() % 100000, "place": to})


func _restart(start: Dictionary) -> void:
	next_start = start
	Engine.time_scale = 1.0
	get_tree().reload_current_scene.call_deferred()


func save_and_quit() -> void:
	if save_game(true):
		if View.web():  # a page cannot close itself
			_restart({})
		else:
			get_tree().quit()
	else:
		menu.show_pause("Could not save the game")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and playing and args.is_empty():
		save_game(true)
	# nobody tells the game that its page is closed, so it saves whenever the player turns to something else
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and View.web() and playing and args.is_empty() and not menu.visible and raid.calm():
		save_game(true)


## Scripted designations for headless tests and screenshots.
func _auto_plan() -> void:
	var hx := world.hall.position.x
	var hy := world.hall.end.y - 1
	for x in range(hx - 30, hx):
		for y in range(hy - 2, hy + 1):
			world.set_mark(x, y, true)
	for y in range(hy + 1, hy + 26):
		world.set_mark(hx + 4, y, true)
		world.set_mark(hx + 5, y, true)
	for x in range(hx + 6, hx + 16):
		for y in range(hy + 22, hy + 26):
			world.set_mark(x, y, true)


func set_mode(m: String) -> void:
	mode = m
	smite_elf = null
	build_type = ""
	drag_from = Vector2i(-1, -1)
	if m != "dig":
		selected = null
	if hud:
		hud.show_mode(m)


func set_speed(s: float) -> void:
	speed = s
	if s > 0.0:
		last_speed = s
	Engine.time_scale = s
	still_to = 0
	if hud:
		hud.show_speed(s)


func count_built(type: String) -> int:
	var n := 0
	for b in world.buildings:
		if b.built and b.type == type:
			n += 1
	return n


func cap() -> int:
	var n := float(BASE_CAP + KEEP_CAP * (keep_level - 1))
	for b in world.buildings:
		if b.built and b.type == "storage":
			n += STORAGE_CAP * Num.grow(Building.ROOMIER, b.level)
	return int(n)


func best_level(type: String) -> int:
	var n := 1
	for b in world.buildings:
		if b.built and b.type == type:
			n = maxi(n, b.level)
	return n


## How many baskets of a young dwarf everybody can carry. Strong beer makes strong dwarves.
func carry() -> int:
	return Num.times(best_level("brewery"))


## Ammunition a dwarf brings to this trap at once.
func load_for(b: Building) -> int:
	return maxi(1, mini(b.basket(carry()), stock_limit(Building.AMMO[b.type]["res"]) / 2))


func beds() -> int:
	return START_DWARVES + BEDS_PER_HOUSE * count_built("house") + KEEP_BEDS * (keep_level - 1)


## What the next building of this kind costs, or what the last one did (less = 1). Sites count, too.
func price_of(type: String, less := 0) -> Dictionary:
	return Building.price(type, world.buildings.filter(func(b: Building): return b.type == type).size() - less)


func can_afford(cost: Dictionary) -> bool:
	for k in cost:
		if res[k] < cost[k]:
			return false
	return true


func _pay(cost: Dictionary) -> void:
	for k in cost:
		res[k] -= cost[k]


static func cost_text(cost: Dictionary) -> String:
	return Hud.cost_text(cost)


## The mouse points at the middle of the building's floor row.
func ghost_rect() -> Rect2i:
	if build_type == "floor":
		return Rect2i(hover, Vector2i.ONE)
	var size: Vector2i = Building.TYPES[build_type]["size"]
	return Rect2i(hover - Vector2i(size.x / 2, size.y - 1), size)


func build_error(r: Rect2i) -> String:
	if Building.DEPTH.get(build_type, 0) > depth():
		return "Nobody knows how to build this yet"
	if not knows(build_type):
		return "The plan is missing. Search the old halls"
	var err := world.place_error(r, build_type)
	if err == "" and Building.DEFENCE.has(build_type):
		err = raid.trap_error(build_type, r)
	if err == "" and not can_afford(price_of(build_type)):
		err = "Needs " + cost_text(price_of(build_type))
	return err


## The best pick the clan has the plans for. Every boss drops those for the next one.
func depth() -> int:
	return mini(raid.bosses, World.PICK_NAME.size() - 1)


## Who has the plans for this pick, or "" if the clan knows them.
func plans_with(tier: int) -> String:
	return Elf.KINDS[Raid.BOSSES[tier - 1]]["name"] if tier > depth() else ""


## False for a trap whose plan still lies in some old hall.
func knows(type: String) -> bool:
	return not Building.PLANS.has(type) or plans.has(type)


## The plan that hangs in this hall, or "". Every layer has halls enough for its own plans,
## the others make up for what was missed above.
func plan_in(k: int) -> String:
	var p: Dictionary = world.pockets[k]
	if p["kind"] != World.OLD_HALL or p["open"]:
		return ""
	for tier in range(p.get("tier", 0), -1, -1):
		var left := Building.PLANS.keys().filter(func(t: String): return Building.PLANS[t] == tier and not plans.has(t))
		if not left.is_empty():
			return left[hash([k, world.peak_x]) % left.size()]
	return ""


## The humans remember where a hall of the old clan lies. Halls in rock that the picks can dig come first.
func _hear_of_hall() -> bool:
	var best := -1
	for k in world.pockets.size():
		var p: Dictionary = world.pockets[k]
		if plan_in(k) == "":
			continue
		if p["known"] and p.get("tier", 0) <= pick_tier:
			return false  # there is one to go for already
		if not p["known"] and (best < 0 or p.get("tier", 0) < world.pockets[best].get("tier", 0)):
			best = k
	if best < 0 or world.pockets[best].get("tier", 0) > pick_tier:
		return false
	world.show_pocket(best)
	world.noticed.clear()  # the message about the hall matters more than what lies beside it
	return true


func try_build() -> bool:
	var r := ghost_rect()
	var err := build_error(r)
	if err != "":
		overlay.add_pop(Vector2(r.position) * World.CELL, err, Color(1.0, 0.55, 0.45))
		sound.ui("deny")
		return false
	_pay(price_of(build_type))
	var b := world.place(build_type, r)
	if Building.DEFENCE.has(build_type):
		raid.set_exit(b)
	sound.ui("place")
	return true


## Full refund for a site, half for a finished building.
func demolish(b: Building) -> void:
	if b.worker:
		b.worker.set_home(null)
	if b == selected:
		selected = null
	var back := {}
	var price := price_of(b.type, 1)
	for k in price:
		back[k] = int(price[k] * (0.5 if b.built else 1.0))
	for n in range(1, b.level + b.ordered):
		var paid := Building.upgrade_cost(b.type, n)
		for k in paid:
			back[k] = back.get(k, 0) + int(paid[k] * (0.5 if n < b.level else 1.0))
	if Building.RECIPES.has(b.type):
		var used: Dictionary = Building.RECIPES[b.type][b.batch]["in"]
		for k in used:
			back[k] = back.get(k, 0) + used[k] * b.stock
	for k in b.out:
		back[k] = back.get(k, 0) + b.out[k]
	pick_queue.append_array(b.picks)
	if b.pick > 0:
		pick_queue.append(b.pick)
	if Building.AMMO.has(b.type):
		var kind: String = Building.AMMO[b.type]["res"]
		back[kind] = back.get(kind, 0) + b.ammo
	world.remove_building(b)
	sound.at("crumble", Vector2(b.work_spot()) * World.CELL)
	add_gain(back, Vector2(b.work_spot()) * World.CELL)


func can_upgrade(b: Building) -> bool:
	return b.can_upgrade() and can_afford(Building.upgrade_cost(b.type, b.level + b.ordered))


## Pays for the next level. A dwarf does the work, and the building goes on running meanwhile.
func upgrade(b: Building) -> bool:
	if not can_upgrade(b):
		return false
	_pay(Building.upgrade_cost(b.type, b.level + b.ordered))
	b.ordered += 1
	if b.works == null:
		b.start_works()
	return true


func order_levels(b: Building, most: int) -> void:
	for k in most:
		if not upgrade(b):
			if k == 0 and b.can_upgrade():
				overlay.add_pop(Vector2(b.rect.position) * World.CELL, "Needs " + cost_text(Building.upgrade_cost(b.type, b.level + b.ordered)), Color(1.0, 0.55, 0.45))
				sound.ui("deny")
			return


func flooded(b: Building) -> bool:
	return world.is_soaked(b.work_spot())


## True if the next batch can be made right now.
func site_ready(b: Building) -> bool:
	if not b.built:
		return true
	if flooded(b) or b.vines:
		return false
	if b.type == "forge":
		return b.stock > 0 or b.pick > 0 or not pick_queue.is_empty() or _wants_bolts(b)
	if Building.weight(b.out) >= b.out_cap():
		return false
	if Building.RECIPES.has(b.type):
		return b.stock > 0 and res[b.makes()] < cap()
	if Building.GROWS.has(b.type):
		return res[b.makes()] < cap()
	match b.type:
		"trapdoor":
			return b.slack()
		"mine":
			return res[World.ORE_KEY[b.kind]] < cap()
		"thrower":
			return b.ammo >= b.shot() and raid.target(b) != null
		"rockfall", "roller", "spout", "steam", "blast":
			return b.reload > 0.0 and b.ammo >= b.shot() and not raid.calm()  # loading
	return false


## True if the worker should stay at the workplace, even if they have to wait a moment.
func has_work(b: Building) -> bool:
	if flooded(b):
		return false
	if b.type in Building.CREWED:
		return not raid.quiet()
	if b.type == "forge":
		return site_ready(b)
	if res[b.makes()] >= cap():
		return false
	return not Building.RECIPES.has(b.type) or b.stock > 0 or b.supplier != null or next_recipe(b) >= 0


func _wants_bolts(b: Building) -> bool:
	return b.bolts_on and can_afford(Building.BOLT_COST) and res["bolts"] < stock_limit("bolts") and Building.weight(b.out) < b.out_cap()


## Called when the worker arrives.
func start_site(b: Building) -> bool:
	if not site_ready(b):
		return false
	if b.built and b.type == "forge" and b.stock == 0 and b.pick == 0:
		if not pick_queue.is_empty():
			b.pick = pick_queue.pop_front()
		else:
			b.stock = _batches(Building.BOLT_COST, b.times(), false)
			_pay_times(Building.BOLT_COST, b.stock)
	return true


## True if somebody should fetch input for this workplace.
func wants_goods(b: Building) -> bool:
	return Building.RECIPES.has(b.type) and b.stock <= _trip(b) and b.supplier == null and next_recipe(b) >= 0


## The recipe to work on: of those the player allows, the one whose product is scarcest. -1 for none.
## While input for another recipe waits, that is used up first.
func next_recipe(b: Building) -> int:
	var best := -1
	var least := 1.0
	for k in Building.RECIPES[b.type].size():
		var out: String = Building.RECIPES[b.type][k]["out"].keys()[0]
		var full: float = float(res[out]) / stock_limit(out)
		if (b.make < 0 or b.make == k) and full < least and _can_use(Building.RECIPES[b.type][k]["in"], _iron_for_steel(b, full)):
			best = k
			least = full
	return best if b.stock == 0 or best == b.batch else -1


func stock_limit(k: String) -> int:
	if not Building.STOCK.has(k):
		return cap()
	return mini(cap(), int(Building.STOCK[k] * Num.grow(Building.ROOMIER, best_level("storage"))))


## Batches of input a dwarf brings to this workplace at once.
func _trip(b: Building) -> int:
	return Building.TRIP * mini(carry(), b.times())


## How often these goods can be taken from the store, `most` at the utmost.
func _batches(goods: Dictionary, most: int, reserve := true, iron := 0) -> int:
	for k: String in goods:
		most = mini(most, (res[k] - (_kept(k) if reserve else 0) - (iron if k == "iron" else 0)) / goods[k])
	return maxi(most, 0)


func _pay_times(goods: Dictionary, n: int) -> void:
	for k: String in goods:
		res[k] -= goods[k] * n


## What workplaces leave in the store. In the snow every mushroom goes into the pot.
func _kept(k: String) -> int:
	return 0 if k == "food" and raid.snowing() else Building.RESERVE.get(k, 0)


func _can_use(goods: Dictionary, iron := 0) -> bool:
	return goods.keys().all(func(k: String): return res[k] - _kept(k) - (iron if k == "iron" else 0) >= goods[k])


## Iron that a workshop leaves for the steelworks, as long as steel is scarcer than its own product.
func _iron_for_steel(b: Building, full: float) -> int:
	if b.type != "workshop" or float(res["steel"]) / stock_limit("steel") >= full:
		return 0
	var goods: Dictionary = Building.RECIPES["steelworks"][0]["in"]
	if not goods.keys().all(func(k: String): return k == "iron" or res[k] >= goods[k]):
		return 0
	var most := 0
	for o in world.buildings:
		if o.type == "steelworks" and o.built and o.worker and not flooded(o) and not o.worker.freezing() and o.stock <= _trip(o):
			most = maxi(most, goods["iron"] * _trip(o))
	return most


## Input that has run out and keeps this workplace from working, or "".
func lacking(b: Building) -> String:
	if not b.built or b.worker == null or not Building.RECIPES.has(b.type) or b.stock > 0 or b.supplier or next_recipe(b) >= 0:
		return ""
	for r: Dictionary in ([Building.RECIPES[b.type][b.make]] if b.make >= 0 else Building.RECIPES[b.type]):
		var out: String = r["out"].keys()[0]
		if res[out] < stock_limit(out):
			for k: String in r["in"]:
				if res[k] < r["in"][k]:
					return k
	return ""


## Where a good comes from, for a workplace that waits for it.
func _source_tip(k: String) -> String:
	var kind := World.ORE_KEY.find(k)
	if kind > 0:
		if world.buildings.any(func(b: Building): return b.type == "mine" and b.kind == kind):
			return "The mine does not bring enough"
		var rocks: Array = World.VEIN_ROCK[kind].map(func(t: int): return World.ROCK_NAME[t].to_lower())
		return "No mine digs it. Look for a vein in the %s" % " or ".join(rocks)
	for type: String in Building.RECIPES:
		if Building.RECIPES[type].any(func(r: Dictionary): return r["out"].has(k)):
			return "It comes from: %s" % Building.TYPES[type]["name"].to_lower()
	return ""


func is_depot(c: Vector2i) -> bool:
	return depots().has(c)


## Where dwarves can drop goods: the hall and every storage.
func depots() -> Array[Vector2i]:
	var targets: Array[Vector2i] = [world.depot()]
	for b in world.buildings:
		if b.built and b.type == "storage":
			targets.append(b.work_spot())
	return targets


func nearest_depot(from: Vector2i) -> Vector2i:
	return Dispatcher.nearest_cell(world, from, depots())


## A dwarf stands at a storage and empties the basket.
func unload(d: Dwarf) -> void:
	if not d.pack.is_empty():
		sound.at("drop", d.position)
	add_gain(d.pack, d.position + Vector2(-20, -24))
	d.pack = {}


## Fills the basket for a trap or a workplace. False if there is nothing to bring.
func load_goods(d: Dwarf, b: Building) -> bool:
	if Building.AMMO.has(b.type):
		var kind: String = Building.AMMO[b.type]["res"]
		var n := mini(mini(load_for(b), b.ammo_room()), res[kind])
		if n > 0:
			res[kind] -= n
			d.put_in_pack({kind: n})
		return n > 0
	d.batches = 0
	var k := next_recipe(b)
	if k < 0:
		return false
	b.batch = k
	var goods: Dictionary = Building.RECIPES[b.type][k]["in"]
	var made: String = Building.RECIPES[b.type][k]["out"].keys()[0]
	d.batches = _batches(goods, _trip(b), true, _iron_for_steel(b, float(res[made]) / stock_limit(made)))
	_pay_times(goods, d.batches)
	for i: String in goods:
		d.put_in_pack({i: goods[i] * d.batches})
	return d.batches > 0


func cell_dug(c: Vector2i, pocket := -1) -> void:
	sound.at_cell("crumble", c)
	if pocket >= 0:
		break_pocket(pocket)
	if world.is_new_vein(c):
		var kind: int = world.vein[world.idx(c.x, c.y)]
		overlay.add_pop(Vector2(c) * World.CELL + Vector2(-20, -10), World.ORE_NAME[kind] + " vein found!", Color(1.0, 0.9, 0.6), 4.0)
		sound.at_cell("vein", c)


func break_pocket(k: int) -> void:
	var p: Dictionary = world.pockets[k]
	if p["open"]:
		return
	var plan := plan_in(k)
	world.open_pocket(k)
	var at := world.pocket_middle(k) * World.CELL + Vector2(-40, -20)
	sound.at({World.WATER: "flood", World.GAS: "gas", World.OLD_HALL: "chest"}[p["kind"]], at)
	match p["kind"]:
		World.WATER:
			overlay.add_pop(at, "Water breaks in!", Color(0.6, 0.85, 1.0), 4.0)
		World.GAS:
			overlay.add_pop(at, "Gas! Run!", Color(0.85, 1.0, 0.4), FUSE)
			fuses.append([k, FUSE])
			_spread_smoke(k, false)
			for d: Dwarf in dwarves:
				if Vector2(d.cellp).distance_to(world.pocket_middle(k)) < World.GAS_REACH + 2.5:
					d.flee(world.pocket_middle(k))
		World.OLD_HALL:
			_loot_hall(p, at, plan)


func _loot_hall(p: Dictionary, at: Vector2, plan: String) -> void:
	var loot: Dictionary = World.LOOT[p["loot"]]
	var found := ""
	if plan != "":
		plans.append(plan)
		found = "\nOn the wall hangs a plan: %s" % Building.TYPES[plan]["name"].to_lower()
		overlay.add_pop(at + Vector2(0, -16), "Plan found: " + Building.TYPES[plan]["name"], Color(1.0, 0.8, 0.4), 6.0)
	if loot.is_empty():
		# somebody has lived here all alone, with a good pick
		var c: Vector2i = p["cells"][-4]
		var d := _add_dwarf(c, dwarves.size())
		d.tier = mini(maxi(p.get("tier", 1), 1), depth())
		hud.flash("%s has lived alone in this old hall\nand joins the clan with a %s%s" % [d.dname, World.PICK_NAME[d.tier].to_lower(), found], 8.0)
		overlay.add_pop(at, d.dname + " joins the clan", Color(1.0, 0.9, 0.6), 4.0)
		return
	for good in loot:
		res[good] += loot[good]  # even if the storages are full
	hud.flash("The old hall still held %s%s" % [cost_text(loot), found], 8.0)
	overlay.add_pop(at, "Old hall: " + cost_text(loot), Color(1.0, 0.9, 0.6), 4.0)


## From the breakthrough on nobody goes in there any more, and nobody from far away takes over the work.
func _spread_smoke(k: int, blown: bool) -> void:
	smokes = smokes.filter(func(s: Dictionary): return s["pocket"] != k or s["blown"])
	var s: Dictionary = {"pocket": k, "p": world.pocket_middle(k), "t": World.SMOKE_TIME + (0.0 if blown else FUSE), "cells": world.smoke_cells(k), "blown": blown}
	smokes.append(s)
	_bar_smoke()
	for d: Dwarf in dwarves:
		if d.job >= 0 and d.state == Dwarf.WALK and not world.dry_way(d.cellp, d.path):
			d.call_off()
		if d.waits_for and d.waits_for["pocket"] == k:
			d.waits_for = s


func _bar_smoke() -> void:
	var all := {}
	for s: Dictionary in smokes:
		all.merge(s["cells"])
	world.set_smoke(all)


func _run_smoke(dt: float) -> void:
	if smokes.is_empty():
		return
	for s: Dictionary in smokes:
		s["t"] -= dt
	var left := smokes.filter(func(s: Dictionary): return s["t"] > 0.0)
	if left.size() < smokes.size():
		smokes = left
		_bar_smoke()
		dispatch_now = true


## Gas or smoke close to this cell, or nothing.
func smoke_near(c: Vector2i) -> Dictionary:
	for s: Dictionary in smokes:
		if s["cells"].has(world.idx(c.x, c.y)) or s["p"].distance_to(c) < World.GAS_REACH + 2.5:
			return s
	return {}


func _run_fuses(dt: float) -> void:
	for f in fuses.duplicate():
		f[1] -= dt
		if f[1] <= 0.0:
			fuses.erase(f)
			_gas_blast(f[0])


func _gas_blast(k: int) -> void:
	var mid := world.pocket_middle(k)
	raid.booms.append({"p": mid + Vector2(0.5, 1.0), "t": 0.0})
	sound.at_cell("boom", mid)
	for c in world.blast_cells(k):
		var other := world.pocket_at(c)
		if world.is_solid(world.get_c(c.x, c.y)):
			spawn_chips(Vector2(c) * World.CELL, world.get_c(c.x, c.y), 3)
			world.dig(c.x, c.y)
			cell_dug(c, other)
	_spread_smoke(k, true)
	for b in world.buildings:
		if b.built and mid.distance_to(Vector2(b.rect.position) + Vector2(b.rect.size - Vector2i.ONE) * 0.5) < World.GAS_REACH + 1.0:
			release_worker(b)
			b.built = false
			b.progress = 0.0
			overlay.add_pop(Vector2(b.rect.position) * World.CELL, b.title() + " is damaged", Color(1.0, 0.55, 0.45), 3.0)
	for d: Dwarf in dwarves:
		if Vector2(d.cellp).distance_to(mid) < World.GAS_REACH + 1.0:
			d.stun(STUN)
			overlay.add_pop(d.position + Vector2(-30, -24), d.dname + " is knocked out", Color(1.0, 0.55, 0.45), 3.0)
			sound.at("bonk", d.position)


func _tell_pockets() -> void:
	for k in world.noticed:
		var kind: int = world.pockets[k]["kind"]
		overlay.add_pop(world.pocket_middle(k) * World.CELL + Vector2(-60, -30), World.POCKET_SIGN[kind], Color(1.0, 0.9, 0.6), 5.0)
		hud.flash("%s. The dwarves stop here.\n%s" % [World.POCKET_SIGN[kind], World.POCKET_TIP[kind]], 6.0)
	world.noticed.clear()


## Goods stay at the workplace until somebody carries them away.
func finish_site(b: Building, _who: Dwarf) -> void:
	var pos := Vector2(b.work_spot()) * World.CELL + Vector2(-8, -24)
	b.progress = 0.0
	if b == world.keep_site:
		world.keep_site = keep_later
		keep_later = null
		if b.type == "repair":
			raid.keep_hp = minf(raid.keep_hp + Building.REPAIR_HP * raid.might(), raid.max_hp())
			sound.ui("done")
			return
		if b.type == "reinforce":
			var share := raid.keep_hp / raid.max_hp()
			raid.rank += 1
			raid.keep_hp = share * raid.max_hp()
			overlay.add_pop(pos, "Walls reinforced", Color(1.0, 0.9, 0.6), 4.0)
			sound.ui("level")
			return
		keep_level += 1
		for x: float in [-2.6, 2.6]:
			dust.dust(raid._keep_foot() + Vector2(x, 0), 1.6, signf(x))
		overlay.add_sparks((raid._keep_foot() - Vector2(0, 3)) * World.CELL, 40)
		impact(raid._keep_foot(), 0.45, 0)
		raid.keep_hp += Raid.KEEP_HP_STAGE
		overlay.add_pop(pos, Building.KEEP[keep_level - 1]["name"] + " finished", Color(1.0, 0.9, 0.6), 4.0)
		hud.flash("%s finished\n%s" % [Building.KEEP[keep_level - 1]["name"], Building.KEEP[keep_level - 1]["draws"]], 8.0)
		sound.ui("level", 1.4)
		if keep_level == Building.KEEP.size():
			raid.call_last_assault()
			hud.flash("%s finished\n%s It comes with wave %d." % [Building.KEEP[keep_level - 1]["name"], Building.KEEP[keep_level - 1]["draws"], raid.king_wave()], 8.0)
		return
	if b.type == "roots":
		b.target.vines = null
		overlay.add_pop(pos, b.target.title() + " is free again", Color(1.0, 0.9, 0.6))
		sound.at("chop", pos)
		return
	if b.type == "upgrade":
		var up := b.target
		up.level += 1
		up.ordered -= 1
		up.shone = Time.get_ticks_msec()
		overlay.add_sparks(Vector2(up.rect.get_center()) * World.CELL, 14)
		up.works = null
		if up.ordered > 0:
			up.start_works()
		overlay.add_pop(pos, up.title(), Color(1.0, 0.9, 0.6), 2.5)
		sound.at("level", pos)
		return
	if not b.built:
		b.built = true
		_land(b)
		if b.type == "trapdoor":
			b.ammo = 1
		if b.needs_worker() and _free_hands() > (0 if b.type in Building.CREWED else KEEP_FREE):  # crews only leave their other work for a wave
			assign_worker(b)
		overlay.add_pop(pos, b.title() + (": assign a dwarf" if b.needs_worker() and b.worker == null else " finished"), Color(1.0, 0.9, 0.6))
		sound.at("done", pos)
		return
	if Building.RECIPES.has(b.type):
		var n := mini(b.stock, b.times())
		b.stock -= n
		b.put_out(Building.RECIPES[b.type][b.batch]["out"], n)
	elif Building.GROWS.has(b.type):
		b.put_out(Building.GROWS[b.type], b.times())
	match b.type:
		"trapdoor":
			b.ammo = 1
		"mine":
			b.put_out({World.ORE_KEY[b.kind]: Building.MINE_YIELD[b.kind]}, b.times())
		"thrower":
			raid.shoot(b)
		"forge":
			if b.pick > 0:
				b.picks.append(b.pick)
				b.pick = 0
			elif b.stock > 0:
				b.put_out({"bolts": Building.BOLT_BATCH}, b.stock)
				b.stock = 0


func _free_hands() -> int:
	return dwarves.filter(func(d: Dwarf): return d.home == null).size()


func assign_worker(b: Building) -> void:
	if not b.needs_worker() or b.worker:
		return
	var d := Dispatcher.nearest_free(world, dwarves, b.work_spot(), Dispatcher.WEAPON if b.type in Building.CREWED else Dispatcher.WORKPLACE)
	if d == null:
		overlay.add_pop(Vector2(b.rect.position) * World.CELL, "No free dwarf", Color(1.0, 0.55, 0.45))
		sound.ui("deny")
		return
	b.worker = d
	d.set_home(b)


func release_worker(b: Building) -> void:
	if b.worker:
		b.worker.set_home(null)
		b.worker = null


## Who has a good pick shall dig. At workplaces where the pick does not matter, a dwarf with a worse one
## takes over. Mines and quarries go faster with a good pick, and weapons are for those with stars.
func _free_good_picks() -> void:
	var spare := dwarves.filter(func(d: Dwarf): return d.home == null and d.pick_from == null and d.stunned <= 0.0 and d.afraid <= 0.0)
	if spare.is_empty():
		return
	var least: int = spare.reduce(func(n: int, d: Dwarf): return mini(n, d.tier), 99)
	var places := world.buildings.filter(func(b: Building): return b.worker != null and b.worker.tier > least and b.worker.pick_from == null and not b.type in ["mine", "quarry"] and not b.type in Building.CREWED)
	places.shuffle()  # so that one nobody gets to does not hold up the others
	places.sort_custom(func(a: Building, b: Building): return a.worker.tier > b.worker.tier)
	for b: Building in places.slice(0, SWAP_MOST):
		var old := b.worker
		var fit := spare.filter(func(d: Dwarf): return d.tier < old.tier and d.stars() <= old.stars())
		var d := Dispatcher.nearest_free(world, fit, b.work_spot())
		if d == null:
			continue
		release_worker(b)
		b.worker = d
		d.set_home(b)
		spare.erase(d)
		overlay.add_pop(Vector2(b.rect.position) * World.CELL, "%s takes over from %s" % [d.dname, old.dname], Color(1.0, 0.9, 0.6))


## The finished keep can be reinforced again and again.
func reinforce_cost() -> Dictionary:
	var out := {}
	for k: String in Building.TYPES["reinforce"]["cost"]:
		out[k] = ceili(Building.TYPES["reinforce"]["cost"][k] * Num.grow(Building.DEARER, raid.rank + 1))
	return out


func can_reinforce() -> bool:
	return keep_level == Building.KEEP.size() and keep_work() == null and can_afford(reinforce_cost())


func reinforce() -> void:
	if can_reinforce():
		_pay(reinforce_cost())
		_start_keep_site("reinforce")


func can_order_keep() -> bool:
	return keep_level < Building.KEEP.size() and keep_work() == null and raid.beaten() >= Building.KEEP[keep_level]["wave"] and can_afford(Building.KEEP[keep_level]["cost"])


func order_keep() -> void:
	if can_order_keep():
		_pay(Building.KEEP[keep_level]["cost"])
		_start_keep_site()


## The larger the keep and the stronger its walls, the more.
func repair_cost() -> Dictionary:
	var out := {}
	for k: String in Building.REPAIR_COST[keep_level - 1]:
		out[k] = ceili(Building.REPAIR_COST[keep_level - 1][k] * raid.might())
	return out


func can_repair() -> bool:
	return raid.keep_hp < raid.max_hp() and not repairing() and can_afford(repair_cost())


func order_repair() -> void:
	if can_repair():
		_pay(repair_cost())
		_start_keep_site("repair")


## The same by key or stick, wherever the player looks. So it tells what comes of it.
func call_repair() -> void:
	if can_repair():
		order_repair()
		sound.ui("click")
		hud.flash("The keep will be repaired", 2.5)
	elif raid.keep_hp >= raid.max_hp():
		hud.flash("The keep is whole", 2.0)
	elif repairing():
		hud.flash("Dwarves are already repairing the keep", 2.5)
	else:
		sound.ui("deny")
		hud.flash("Repairs need " + cost_text(repair_cost()), 3.0)


func wave_started() -> void:
	if playing and args.is_empty():
		save_game(true)
	var text := "The elves are coming! Wave %d: %s" % [raid.wave, Raid.wave_name(raid.theme, raid.queue)]
	for kind: String in Elf.KINDS:
		if raid.queue.has(kind) and not met.has(kind) and Elf.KINDS[kind].has("hint"):
			text += "\n" + Elf.KINDS[kind]["hint"]
		if raid.queue.has(kind) and not met.has(kind):
			met.append(kind)
	hud.flash(text)
	sound.ui("horn_elves")
	Music.want(get_tree().root, "raid")
	for kind: String in BossTalk.WORDS:
		if pages and raid.queue.has(kind):
			menu.show_boss(kind, "Wave %d: the %s" % [raid.wave, Elf.KINDS[kind]["name"]], BossTalk.comes(kind, raid.bosses >= Raid.BOSSES.size(), raid.boss_back), Elf.KINDS[kind]["hint"] + (".\nThis time nobody throws them out at the gate. Beat them, or the keep falls" if raid.boss_back and kind != "king" else ""), "Let them come!")


func wave_over(gold: int) -> void:
	if mode == "smite":
		set_mode("dig")
	if gold > 0:
		var had: int = res["gold"]
		add_gain({"gold": gold}, Vector2(world.depot()) * World.CELL)
		loot_view.pay(res["gold"] - had)
	var text := "Wave %d is over, loot: %s gold\nNext: %s" % [raid.wave, Num.short(gold), Raid.wave_name(raid.next_theme, raid.next_wave)]
	if raid.snowing():
		text += "\nSnow is falling! Nobody works without a warm meal\nuntil wave %d is beaten. Cooks do not mind the cold." % (raid.wave + 1)
	elif Raid.snows_at(raid.wave + 2):
		text += "\nIt is getting cold. Snow comes after wave %d.\nStore warm meals from a kitchen." % (raid.wave + 1)
	if raid.storm_near():
		text += "\nA thunderstorm draws near and comes with wave %d. Lightning strikes elves,\nbut rain will run in through the openings of the traps. A drain helps." % (raid.wave + 1)
	if _hear_of_hall():
		text += "\nThe guards tell of an old hall in the rock.\nA scroll marks it on the map."
	if news != "" and not (pages and not tale.is_empty()):
		text = news + "\n" + text
	news = ""
	hud.flash(text, 12.0 if text.count("\n") > 3 else 8.0)
	sound.ui("wave_over")
	Music.want(get_tree().root, "calm")
	if pages and not tale.is_empty():
		_tell_tale()
	tale = []


## The last words of the boss, and what the clan has won.
func _tell_tale() -> void:
	var kind: String = tale[0]
	var called: String = Elf.KINDS[kind]["name"]
	if tale[1] == 0:
		var facts := "The %s comes back with wave %d, and then stays at the gate until one of you falls." % [called, raid.boss_due]
		if raid.bosses < Raid.BOSSES.size():
			facts += "\nThe plans for the %s are still to be won." % World.PICK_NAME[raid.bosses + 1].to_lower()
		menu.show_boss(kind, "The %s got away" % called, BossTalk.WORDS[kind]["away"], facts, "Next time!")
	elif tale[1] > Raid.BOSSES.size():
		menu.show_boss(kind, "The %s is beaten again!" % called, BossTalk.WORDS[kind]["falls"], "", "Back to work!", null, true)
	else:
		var tier: int = tale[1]
		var facts := "New: %s\nOrder it in the build menu, a forge makes it. It digs harder rock and digs faster." % World.PICK_NAME[tier]
		var fresh := _fresh_buildings(tier)
		if not fresh.is_empty():
			facts += "\nNew to build: %s." % ", ".join(fresh)
		menu.show_boss(kind, "The %s is beaten!" % called, BossTalk.WORDS[kind]["falls"], facts, "Dig deeper!", Hud.pick_head(tier), true)


func _fresh_buildings(depth_: int) -> Array:
	return Building.DEPTH.keys().filter(func(t: String): return Building.DEPTH[t] == depth_).map(func(t: String): return Building.TYPES[t]["name"].to_lower())


## The plans for the next pick lie where the boss fell.
func boss_beaten(e: Elf) -> void:
	tale = [e.kind, raid.bosses]
	news = "The %s is beaten!" % Elf.KINDS[e.kind]["name"]
	if raid.bosses <= Raid.BOSSES.size():
		var fresh := _fresh_buildings(raid.bosses)
		var pick: String = World.PICK_NAME[raid.bosses].to_lower()
		news += "\nPlans for the %s lay in the dust. Order it at the forge and dig deeper." % pick
		if not fresh.is_empty():
			news += "\nNew to build: %s" % ", ".join(fresh)
		overlay.add_pop(raid.spot(e) * World.CELL + Vector2(-50, -70), "Plans for the " + pick, Color(1.0, 0.8, 0.4), 6.0)
		sound.ui("level", 1.4)
	hud.flash(news, 10.0)


## Second visit: no guard can throw them out.
func boss_stays(e: Elf) -> void:
	hud.flash("The %s is at the gate and will not leave!\nBeat them before the keep falls. Lightning reaches them there." % Elf.KINDS[e.kind]["name"], 8.0)
	sound.ui("horn_elves")


func boss_away(e: Elf) -> void:
	tale = [e.kind, 0]
	news = "The %s got away%s and comes back with wave %d.\nNext time they stay until they are beaten, or the keep falls." % [Elf.KINDS[e.kind]["name"], " with the plans" if raid.bosses < Raid.BOSSES.size() else "", raid.boss_due]
	hud.flash(news, 8.0)


func king_kneels() -> void:
	sound.ui("thunder_far")
	hud.flash("The %s is on his knees!\nThe sky turns on his own elves." % Elf.KINDS["king"]["name"], 6.0)


func king_rises(e: Elf) -> void:
	storm.strike((raid.spot(e) - Vector2(0, 2.4)) * World.CELL)
	sound.at_cell("thunder", raid.spot(e), 1.3)
	hud.flash("He gets up once more and storms the keep, alone and wounded!\nWith every blow of his hammer lightning destroys a trap.", 7.0)


## Lightning has struck it. Nothing is left, not even the ammunition.
func trap_lost(b: Building) -> void:
	var at := Vector2(b.rect.position) * World.CELL
	release_worker(b)
	if b == selected:
		selected = null
	world.remove_building(b)
	for c in b.rect.size.x * b.rect.size.y:
		spawn_chips(at + Vector2(c % b.rect.size.x + 0.5, c / b.rect.size.x + 0.5) * World.CELL, World.LIME, 5)
	overlay.add_pop(at + Vector2(-20, -16), b.title() + " destroyed", Color(1.0, 0.55, 0.45), 4.0)
	hud.flash("Lightning has destroyed a trap: %s" % b.title(), 4.0)


func king_beaten() -> void:
	win_t = WIN_WAIT
	news = "The %s is beaten!" % Elf.KINDS["king"]["name"]
	hud.flash(news, 8.0)


## The hammer of the king comes down here, in cells.
func quake(p: Vector2) -> void:
	shake = 1.0
	sound.at_cell("hammer", p, 1.2)
	var ran := 0
	for d: Dwarf in dwarves:
		if Vector2(d.cellp).distance_to(p) < Raid.QUAKE_REACH:
			d.scare(p, Raid.QUAKE_REACH, Raid.FEAR_TIME)
			if d.afraid > 0.0:
				ran += 1
				overlay.add_pop(d.position + Vector2(-4, -30), "!", Color(1.0, 0.85, 0.3), 1.4)
	if ran > 0:
		hud.flash("The earth shakes! %s in fear" % ("A dwarf runs" if ran == 1 else "%d dwarves run" % ran), 4.0)
	var far := int(Raid.QUAKE_REACH) + 3
	for y in range(int(p.y) - far, int(p.y) + far):  # dust falls from the ceilings
		for x in range(int(p.x) - far, int(p.x) + far):
			if world.get_c(x, y) == World.TUNNEL and world.is_solid(world.get_c(x, y - 1)) and randf() < 0.3:
				spawn_chips(Vector2(x + 0.5, y + 0.2) * World.CELL, world.get_c(x, y - 1), 2)
	_relieve_crews()


## Somebody else takes over the weapons whose crew has run away.
func _relieve_crews() -> void:
	var brave := dwarves.filter(func(d: Dwarf): return d.afraid <= 0.0 and d.stunned <= 0.0 and d.pick_from == null)
	for b: Building in world.buildings:
		if b.type in Building.CREWED and b.worker and b.worker.afraid > 0.0:
			var d := Dispatcher.nearest_free(world, brave, b.work_spot(), Dispatcher.HURRY)
			if d == null:
				return
			b.worker.home = null  # and keeps running
			b.worker = d
			d.set_home(b)
			overlay.add_pop(Vector2(b.rect.position) * World.CELL + Vector2(-20, -14), d.dname + " takes over", Color(1.0, 0.9, 0.6), 3.0)


## A heavy blow, in cells: the picture jumps, and the game holds its breath for a blink.
func impact(p: Vector2, force: float, ms: int) -> void:
	if not view_rect().grow(3.0 * World.CELL).has_point(p * World.CELL):
		return
	shake = maxf(shake, force)
	var now := Time.get_ticks_msec()
	if ms == 0 or Bounce.calm or speed == 0.0 or now < still_next or DisplayServer.get_name() == "headless":
		return
	still_to = now + ms
	still_next = still_to + STILL_PAUSE
	Engine.time_scale = STILL


## Dust along the foot of a building that has just been finished.
func _land(b: Building) -> void:
	b.landed = Time.get_ticks_msec()
	for x in [b.rect.position.x + 0.3, b.rect.end.x - 0.3]:
		dust.dust(Vector2(x, b.rect.end.y), 0.6, -1.0 if x < b.rect.get_center().x else 1.0, 0.12)


func _run_quake(dt: float, rdt: float) -> void:
	shake = maxf(shake - rdt / SHAKE_TIME, 0.0)
	cam.offset = Vector2(sin(clock * 61.0), cos(clock * 47.0)) * (0.0 if Bounce.calm else SHAKE) * shake * shake / cam.zoom.x
	fireworks.run(rdt)
	if won and win_t > WIN_WAIT - 5.0 and win_t < WIN_WAIT - 2.0 and not Bounce.calm:  # up to the keep
		cam.position = cam.position.lerp(Vector2(world.peak_x + 0.5, world.floor_row[world.peak_x] - 8.0) * World.CELL, 1.0 - exp(-2.5 * rdt))
	win_t = maxf(win_t - rdt, 0.0)
	if won and win_t == 0.0 and not menu.visible:
		mountain_won()
	relieve_t -= dt
	if relieve_t <= 0.0:
		relieve_t = 1.0
		_relieve_crews()


func storm_begins() -> void:
	sound.ui("thunder_far")
	hud.flash("The storm is here!" + ("\nRain runs in through the openings of the traps." if world.buildings.any(func(b: Building): return b.built and b.exit_s >= 0.0) else ""), 6.0)


## With the king gone, there is a moment to see him fall, and the fireworks.
func mountain_won() -> void:
	if not won:
		fireworks.begin()
	if win_t > 0.0:
		won = true
		return
	won = false
	sound.ui("victory")
	Music.want(get_tree().root, "victory")
	menu.show_win()


func keep_lost() -> void:
	playing = false
	sound.ui("defeat")
	Music.want(get_tree().root, "defeat")
	menu.show_defeat()


## The first harm to the keep stops the game and tells how the player can help: once per mountain.
func keep_hurt() -> void:
	if pages and not tips.has("lightning"):
		tips.append("lightning")
		sound.ui("thunder_far")
		menu.show_lightning(raid.smite_price(), res["gold"])


## From the tip straight to the gate, ready to strike.
func aim_at_gate() -> void:
	cam.position = Vector2(world.peak_x + 0.5, world.floor_row[world.peak_x]) * World.CELL
	_keep_view_inside()
	if mode != "smite":
		aim_smite()


func _lock_smite(e: Elf) -> void:
	smite_elf = e
	smite_t = Time.get_ticks_msec()
	hud.show_mode(mode)


## Runs by the clock on the wall, so neither the pause nor a faster game changes it.
func smite_ring() -> float:
	return Raid.smite_ring((Time.get_ticks_msec() - smite_t) / 1000.0)


## The player as the god of thunder: aims lightning at elves until they stop or the wave is over.
func aim_smite() -> void:
	if raid.calm():
		hud.flash("The sky is patient: lightning strikes only while elves attack")
		sound.ui("deny")
		return
	set_mode("dig" if mode == "smite" else "smite")


## The first click picks the elf, the second one strikes. The better its moment, the harder.
func _smite_click() -> void:
	var first := smite_elf == null
	if not first and Time.get_ticks_msec() - smite_t < DOUBLE_CLICK:
		return  # a double click shall not waste the stroke
	var e := raid.smite_target(mouse_place()) if first else smite_elf
	var err := raid.smite_error(e)
	if err == "" and first:
		_lock_smite(e)
		sound.ui("mark")
		return
	if err == "":
		var factor := Raid.smite_factor(smite_ring())
		if factor > 1.0:
			overlay.add_pop(raid.spot(e) * World.CELL + Vector2(-60, -96), "Perfect! x2" if factor == 2.0 else "Good! x1.5", Color(1.0, 0.85, 0.3) if factor == 2.0 else Color(0.75, 0.92, 1.0))
		_lock_smite(null)
		raid.smite(e, factor)
	else:
		_lock_smite(null)
		overlay.add_pop(mouse_place() * World.CELL + Vector2(-40, -10), err, Color(1.0, 0.55, 0.45))
		sound.ui("deny")


## Horn in calm times, a look at the elves during a wave.
func horn_or_look() -> void:
	if raid.calm():
		raid.sound_horn()
	elif not raid.elves.is_empty():
		var first: Elf = raid.elves.reduce(func(a: Elf, b: Elf): return b if b.s > a.s else a)
		var at := raid.spot(first) * World.CELL
		cam.position = at
		_keep_view_inside()
		if not view_rect().has_point(at):
			hud.flash("The elves are still too far away to be seen from here")


## One repair and one expansion can be ordered at the same time. The repair comes first, and the expansion
## goes on afterwards where it stopped.
func _start_keep_site(type := "keep") -> void:
	var b := Building.new(type, Rect2i(world.depot(), Vector2i.ONE))
	if world.keep_site == null:
		world.keep_site = b
	elif type == "repair":
		keep_later = world.keep_site
		world.keep_site = b
	else:
		keep_later = b


func repairing() -> bool:
	return world.keep_site != null and world.keep_site.type == "repair"


## The expansion or reinforcement that has been ordered, also while it waits for a repair. Or null.
func keep_work() -> Building:
	return keep_later if repairing() else world.keep_site


## Picks of this kind that are ordered, in the making, or lie ready until their dwarf has fetched them.
func picks_coming(tier: int) -> int:
	return _all_picks_coming().count(tier)


func _all_picks_coming() -> Array:
	var coming := pick_queue.duplicate()
	for b in world.buildings:
		coming.append_array(b.picks)
		coming.append(b.pick)  # 0 if there is none
	return coming


## Dwarves whose pick is worse than this and for whom none is on the way.
func picks_missing(tier: int) -> int:
	var n := dwarves.filter(func(d: Dwarf): return d.tier < tier and not (d.pick_from and d.pick_new >= tier)).size()
	var coming := _all_picks_coming()
	for d: Dwarf in dwarves:
		if d.pick_from:
			coming.erase(d.pick_new)
	return n - coming.filter(func(t: int): return t >= tier).size()


## Every order is one pick for one dwarf. The next better kind needs somebody who has the one before.
func order_pick(tier: int) -> void:
	if can_order_pick(tier):
		_pay(Building.PICK_COST[tier])
		pick_queue.append(tier)
		sound.ui("place")


func can_order_pick(tier: int) -> bool:
	return tier <= depth() and pick_tier >= tier - 1 and count_built("forge") > 0 and picks_missing(tier) > 0 and can_afford(Building.PICK_COST[tier])


## Tells dwarves about finished picks: diggers first, then miners, then everybody else.
func _hand_out_picks() -> void:
	for b in world.buildings:
		for tier: int in b.picks:
			if b.picks.count(tier) <= dwarves.filter(func(d: Dwarf): return d.pick_from == b and d.pick_new == tier).size():
				continue
			var best: Dwarf = null
			var least := 999
			for d: Dwarf in dwarves:
				var rank := d.tier * 10 + (0 if d.home == null else (1 if d.home.type in ["mine", "quarry"] or d.home.type in Building.CREWED else 2))
				if d.tier < tier and d.pick_from == null and rank < least:
					best = d
					least = rank
			if best:
				best.pick_from = b
				best.pick_new = tier


func got_pick(d: Dwarf) -> void:
	overlay.add_pop(d.position + Vector2(-30, -24), "%s has a %s" % [d.dname, World.PICK_NAME[d.tier].to_lower()], Color(1.0, 0.9, 0.6))
	sound.at("done", d.position)


## Nobody moves in while the food hardly lasts for those who live here.
func newcomer_food() -> int:
	return DWARF_FOOD + dwarves.size() / 2


func has_food() -> bool:
	return res["meals"] > 0 or (res["food"] > 0 and not raid.snowing())  # in the snow the cooks need the food


## The dwarf stands at a storage and takes the best there is.
func feed(d: Dwarf) -> void:
	if res["meals"] > 0:
		res["meals"] -= 1
		d.fare = 2
		if res["beer"] > 0:
			res["beer"] -= 1
			d.fare = 3
	elif res["food"] > 0 and not raid.snowing():
		res["food"] -= 1
		d.fare = 1
	else:
		return
	sound.at("cheers" if d.fare == 3 else "munch", d.position)
	d.meal_t = Dwarf.MEAL_TIME * randf_range(0.9, 1.1)


func _update_colony(dt: float) -> void:
	dispatch_t -= dt
	if dispatch_now or dispatch_t <= 0.0:
		dispatch_now = false
		dispatch_t = 0.3
		_hand_out_picks()
		Dispatcher.run(world, self, dwarves, res)
	swap_t -= dt / maxf(Engine.time_scale, 1.0)
	if swap_t <= 0.0:
		swap_t = SWAP_EVERY
		_free_good_picks()
	if dwarves.size() < beds() and not raid.snowing() and res["food"] >= newcomer_food():
		res["food"] -= DWARF_FOOD
		_spawn_dwarf()
		overlay.add_pop(dwarves[-1].position + Vector2(-30, -20), dwarves[-1].dname + " moves in", Color(1.0, 0.9, 0.6))
		sound.at("hello", dwarves[-1].position)


func add_gain(gain: Dictionary, pos: Vector2) -> void:
	var dy := 0.0
	var limit := cap()
	for k in gain:
		var fits := clampi(limit - res[k], 0, gain[k])
		res[k] += fits
		if fits < gain[k]:
			overlay.add_pop(pos + Vector2(0, dy), Hud.RES_LABEL[k] + " storage full", Color(1.0, 0.55, 0.45))
			dy -= 12.0
		if fits > 0:
			overlay.add_pop(pos + Vector2(0, dy), "+%s %s" % [Num.short(fits), Hud.RES_LABEL[k]], Hud.RES_COL[k].lightened(0.3))
			dy -= 12.0


## `share` is the part of the whole health that it took.
func show_damage(pos: Vector2, n: float, share := 0.0, crit := false) -> void:
	overlay.add_damage(pos, n, share, crit)


## A dwarf has done damage at a weapon and may earn a star for it.
func learn(d: Dwarf, damage: float) -> void:
	var had := d.stars()
	d.dealt += damage
	if d.stars() > had:
		overlay.add_pop(d.position + Vector2(-30, -30), "%s has earned %s" % [d.dname, _stars_text(d.stars())], Color(1.0, 0.85, 0.35), 4.0)
		overlay.add_sparks(d.position + Vector2(6, -16), 14)
		sound.at("level", d.position)


static func _stars_text(n: int) -> String:
	return "%d star%s" % [n, "" if n == 1 else "s"]


func spawn_chips(pos: Vector2, rock: int, n: int) -> void:
	overlay.add_chips(pos, rock, n)


## Under the mouse, in cells.
func mouse_place() -> Vector2:
	return get_canvas_transform().affine_inverse() * mouse_at / World.CELL


func mouse_cell() -> Vector2i:
	return Vector2i(mouse_place().floor())


func _apply_rect() -> void:
	var a := drag_from
	var b := drag_to
	if mode == "cancel":
		_cancel_buildings(a, b)
		var beams := world.planned_floors(a, b)
		if a == b and world.remove_floor(a):
			beams += 1
		if beams > 0:
			add_gain({"beams": beams}, Vector2(a) * World.CELL)
	var orders := world.marked.size()
	for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
		for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
			# only a click on a single cell breaks through to a pocket that is known
			var k := world.pocket_at(Vector2i(x, y))
			if mode != "dig" or a == b or k < 0 or not world.pockets[k]["known"]:
				world.set_mark(x, y, mode == "dig")
	if world.marked.size() != orders:
		sound.ui("mark" if mode == "dig" else "unmark")


## Dragging cancels sites only. A finished building needs a direct click.
func _cancel_buildings(a: Vector2i, b: Vector2i) -> void:
	var r := Rect2i(a, Vector2i.ZERO).expand(b)
	r.size += Vector2i.ONE
	for o in world.buildings.duplicate():
		if o.rect.intersects(r) and (a == b or not o.built):
			demolish(o)


## The player wants several of a thing: Shift, or a shoulder of the controller.
func many() -> bool:
	return Input.is_key_pressed(KEY_SHIFT) or pad.more


## A click in build mode builds and returns to digging; Shift keeps building.
## A click on rock or sky just leaves the build menu.
func _build_click() -> void:
	hover = mouse_cell()
	if build_type == "floor":
		drag_from = hover
		drag_to = hover
	elif build_type == "" or world.get_c(hover.x, hover.y) != World.TUNNEL:
		set_mode("dig")
	elif try_build():
		if many():
			hud.show_mode(mode)  # the next one may cost more
		else:
			set_mode("dig")


func _lay_floor() -> void:
	var cells := world.floor_cells(drag_from, drag_to)
	var cost := {"beams": cells.size()}
	if not can_afford(cost):
		overlay.add_pop(Vector2(drag_from) * World.CELL, "Needs " + cost_text(cost), Color(1.0, 0.55, 0.45))
		sound.ui("deny")
		return
	_pay(cost)
	world.order_floor(cells)
	if not cells.is_empty():
		sound.ui("place")
	if cells.is_empty() and (drag_from != drag_to or world.get_c(drag_from.x, drag_from.y) == World.TUNNEL):
		overlay.add_pop(Vector2(drag_from) * World.CELL, "A floor needs rock or floor beside it", Color(1.0, 0.55, 0.45))
	elif not many():
		set_mode("dig")


## What can be seen at all: the tunnels with a strip around them, and the sky above.
## It widens as the colony digs and never leaves the mountain.
func view_area() -> Rect2:
	var all := Rect2(0, -SKY_ABOVE, World.W * World.CELL, World.H * World.CELL + SKY_ABOVE)
	if args.has("cam"):
		return all
	var near := world.dug.grow(FAR_SIGHT)
	var top := -SKY_ABOVE
	return all.intersection(Rect2(near.position.x * World.CELL, top, near.size.x * World.CELL, near.end.y * World.CELL - top))


## The screen never shows more than the view area, neither in width nor in height.
func _min_zoom() -> float:
	var r := get_viewport_rect().size / view_area().size
	return maxf(r.x, r.y)


## What the screen shows of the world.
func view_rect() -> Rect2:
	var size := get_viewport_rect().size / cam.zoom.x
	return Rect2(cam.position - size * 0.5, size)


func _keep_view_inside() -> void:
	cam.zoom = Vector2.ONE * maxf(cam.zoom.x, _min_zoom())
	var area := view_area()
	var half := get_viewport_rect().size * 0.5 / cam.zoom.x
	cam.position = cam.position.clamp(area.position + half, area.end - half)


func _zoom_at(f: float, screen_pos: Vector2) -> void:
	var vp := get_viewport_rect().size
	var before := cam.position + (screen_pos - vp * 0.5) / cam.zoom.x
	var z := clampf(cam.zoom.x * f, _min_zoom(), 5.0)
	cam.zoom = Vector2(z, z)
	cam.position = before - (screen_pos - vp * 0.5) / z


func _input(e: InputEvent) -> void:
	if e is InputEventMouse:
		mouse_at = e.position


## The wheel belongs to a menu while one is open, and to any board under the mouse.
func _wheel_taken() -> bool:
	return menu.visible or hud.build_row.visible or get_viewport().gui_get_hovered_control() != null


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and _wheel_taken():
			return  # scroll boxes let the wheel through once they are at their end
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_at(1.12, mb.position)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom_at(1.0 / 1.12, mb.position)
		elif mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			panning = mb.pressed
			if mb.pressed:
				pan_dist = 0.0
			elif mb.button_index == MOUSE_BUTTON_RIGHT and pan_dist < 6.0:
				selected = null
				set_mode("dig")
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and mode == "smite":
				_smite_click()
			elif mb.pressed and mode == "build":
				_build_click()
			elif mb.pressed:
				drag_from = mouse_cell()
				drag_to = drag_from
			elif drag_from.x >= 0:
				if mode == "dig" and drag_from == drag_to:
					selected = world.occupied.get(drag_from)
				if mode == "build":
					_lay_floor()
				else:
					_apply_rect()
				drag_from = Vector2i(-1, -1)
	elif e is InputEventMouseMotion:
		var mm := e as InputEventMouseMotion
		if panning:
			cam.position -= mm.relative / cam.zoom.x
			pan_dist += mm.relative.length()
		if drag_from.x >= 0:
			drag_to = mouse_cell()
			if mode == "build":
				drag_to.y = drag_from.y  # floors are level
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_F11 or (e.keycode == KEY_ENTER and e.alt_pressed):
			View.toggle()
			if menu.visible and menu.again.is_valid():
				menu.again.call()  # its button tells
			return
		if menu.visible:
			if playing and (e.keycode == KEY_ESCAPE or (menu.ready_at > 0 and e.keycode in [KEY_ENTER, KEY_SPACE])):
				menu.close()
			return
		match e.keycode:
			KEY_E:
				set_mode("dig")
			KEY_X:
				set_mode("cancel")
			KEY_B:
				set_mode("dig" if mode == "build" and build_type == "" else "build")
			KEY_L:
				aim_smite()
			KEY_R:
				call_repair()
			KEY_ESCAPE:
				if mode == "dig" and selected == null:
					menu.show_pause()
				selected = null
				set_mode("dig")
			KEY_U:
				if selected:
					order_levels(selected, 10 if e.shift_pressed else 1)
			KEY_M:
				Sound.set_muted(not Sound.muted)
				hud.flash("Sound off" if Sound.muted else "Sound on")
			KEY_F5:
				sound.ui("save")
				hud.flash("Game saved" if save_game() else "Could not save the game")
			KEY_SPACE:
				set_speed(last_speed if speed == 0.0 else 0.0)
			KEY_1:
				set_speed(1.0)
			KEY_2:
				set_speed(2.0)
			KEY_3:
				set_speed(4.0)


func _building_info(b: Building) -> String:
	if not b.built:
		return "%s  (under construction)\n%d %% done" % [b.title(), int(100.0 * b.progress / b.work_need())]
	var s := "Ready"
	if world.smoke.has(world.idx(b.work_spot().x, b.work_spot().y)):
		return b.title() + "\nFull of smoke. It clears soon"
	if flooded(b):
		return b.title() + "\nFlooded. Dig a drain, or wait until the water seeps away"
	if b.vines:
		return b.title() + "\nOvergrown by the root witch. A dwarf has to chop it free"
	if b.needs_worker() and b.worker == null:
		return b.title() + "\nStands still: %s it and assign a dwarf" % Keys.say("{click}")
	if Building.RECIPES.has(b.type):
		return b.title() + "\n" + _craft_info(b) + _fare_info(b)
	match b.type:
		"storage":
			s = "Limit per resource: %s" % Num.short(cap())
		"house":
			s = "Dwarves %d, beds %d.  Next dwarf: %d food in store" % [dwarves.size(), beds(), newcomer_food()]
		"farm", "grove", "quarry":
			s = "Next harvest: %d %%" % int(100.0 * b.progress / b.work_need())
		"trapdoor":
			s = ("Ready" if b.ammo > 0 else ("Waits for a dwarf to wind it up" if b.refill else "Not wound up")) + _damage_info(b)
		"rockfall", "thrower", "roller", "spout", "steam", "blast", "prism":
			s = "%s: %s/%s" % [Hud.RES_LABEL[Building.AMMO[b.type]["res"]], Num.short(b.ammo), Num.short(b.ammo_cap())]
			if b.ammo < b.shot():
				s += "  -  out of ammunition"
			elif b.type in Building.CREWED and not raid.quiet() and not raid.manned(b):
				s += "  -  nobody at the weapon"
			s += _damage_info(b)
		"mine":
			s = "Mines %s, %s at a time" % [Hud.RES_LABEL[World.ORE_KEY[b.kind]].to_lower(), Num.short(Building.MINE_YIELD[b.kind] * b.times())]
		"forge":
			if b.pick > 0:
				s = "Working on: " + World.PICK_NAME[b.pick]
				if not pick_queue.is_empty():
					s += "  -  %d more ordered" % pick_queue.size()
			elif b.stock > 0:
				s = "Making bolts"
			elif b.bolts_on:
				s = "Enough bolts in store" if res["bolts"] >= stock_limit("bolts") else "Bolts need " + cost_text(Building.BOLT_COST)
			else:
				s = Keys.say("Order a pick, or {click} it and switch on bolts")
	return b.title() + "\n" + s + _fare_info(b)


func _damage_info(b: Building) -> String:
	return "\nDamage: %s in all, %s in %s wave" % [Num.short(b.dealt), Num.short(b.dealt_wave), "the last" if raid.calm() else "this"]


func _fare_info(b: Building) -> String:
	var need: int = Building.FARE.get(b.type, 1)
	if b.worker and b.type != "kitchen" and b.worker.cold():
		return "\nStands still: %s is cold and needs a warm meal" % b.worker.dname
	if b.worker == null or b.worker.fare >= need:
		return ""
	return "\nHalf speed: %s %s" % [b.worker.dname, "needs a warm meal" if need == 2 and b.worker.fare == 1 else "is hungry"]


func _dwarf_info(d: Dwarf) -> String:
	var s := "%s, %s\n%s %s" % [d.dname, Dwarf.JOBS[d.home.type]["name"].to_lower() if d.home else "digger with a " + World.PICK_NAME[d.tier].to_lower(), d.dname, Dwarf.FARE[d.fare] if d.fare > 0 else "is hungry"]
	if carry() > 1:
		s += "\nCarries up to %s" % Num.short(Dwarf.CARRY * carry())
	if d.dealt >= 1.0:
		var n := d.stars()
		s += "\n%s%s damage done at weapons%s" % ["%s: %d %% critical hits. " % [_stars_text(n), roundi(n * Dwarf.LUCK * 100.0)] if n > 0 else "", Num.short(d.dealt), ", next star at " + Num.short(Dwarf.STARS[n]) if n < Dwarf.STARS.size() else ""]
	if d.freezing():
		s += "\nToo cold to work, needs a warm meal"
	return s + ("\nKnocked out" if d.stunned > 0.0 else "")


func _craft_info(b: Building) -> String:
	if b.stock > 0:
		return "Making " + Hud.RES_LABEL[b.makes()].to_lower()
	if next_recipe(b) >= 0:
		return "Fetching goods"
	for r: Dictionary in ([Building.RECIPES[b.type][b.make]] if b.make >= 0 else Building.RECIPES[b.type]):
		var out: String = r["out"].keys()[0]
		if res[out] < stock_limit(out):
			var s := "Needs " + cost_text(r["in"])
			for k in r["in"]:
				if _kept(k) > 0:
					s += "  (%d %s stay in store)" % [_kept(k), Hud.RES_LABEL[k].to_lower()]
			var gone := lacking(b)
			if gone != "":
				s += "\nNo %s! %s" % [Hud.RES_LABEL[gone].to_lower(), _source_tip(gone)]
			elif _iron_for_steel(b, float(res[out]) / stock_limit(out)) > 0:
				s += "\nLeaves the iron to the steelworks"
			return s
	return "Enough in store"


func _cell_info(c: Vector2i) -> String:
	var e := raid.elf_at(c)
	if e:
		return "%s, %s of %s health\n%s" % [Elf.KINDS[e.kind]["name"], Num.short(ceilf(e.hp)), Num.short(ceilf(e.max_hp)), Elf.KINDS[e.kind].get("hint", "")]
	if not world.inb(c.x, c.y):
		return ""
	for d: Dwarf in dwarves:
		if d.cellp == c and (d.home == null or not world.occupied.has(c)):
			return _dwarf_info(d)
	if world.occupied.has(c):
		return _building_info(world.occupied[c])
	var i := world.idx(c.x, c.y)
	var t := world.cell[i]
	var s: String = "Cave path" if world.backdrop.has(c) else World.ROCK_NAME[t]
	if t == World.MANTLE:
		return s + "\nThe outer crust. Cannot be dug."
	if world.is_solid(t):
		if not world.seen[i]:
			return s + "  (unexplored)\nDig %.1f s  -  needs %s" % [World.DIG_TIME[t], World.PICK_NAME[World.PICK_TIER[t]]]
		if world.ore[i] > 0:
			s += " with " + World.ORE_NAME[world.ore[i]]
		var sign := world.pocket_sign(i)
		if sign > 0:
			return "%s, %s\n%s" % [World.POCKET_SIGN[sign], s.to_lower(), Keys.say("{Clickon} this cell to break through") if world.pocket_at(c) >= 0 else World.POCKET_TIP[sign]]
		var need: int = World.PICK_TIER[t]
		var ok := "" if need <= pick_tier else ("  (nobody has it)" if need <= depth() else "\nThe %s has the plans for it. Beat it in a great assault" % plans_with(need))
		return s + "\nDig %.1f s  -  needs %s%s" % [World.DIG_TIME[t] / (1.0 + Dwarf.PICK_BONUS * pick_tier), World.PICK_NAME[need], ok]
	if t == World.TUNNEL and world.vein[i] > 0:
		return "%s vein\nBuild a mine on it, it never runs out" % World.ORE_NAME[world.vein[i]]
	if world.depth(c) > 0.05:
		return "Water\nIt flows down and slowly seeps away. Dwarves wait until it is gone"
	if world.has_fit(c, World.BEAM):
		return "Wooden floor"
	return s


func _process(dt: float) -> void:
	frame += 1
	clock += dt
	var rdt := dt / maxf(Engine.time_scale, 0.0001) if Engine.time_scale > 0.0 else 1.0 / 60.0
	var now := Time.get_ticks_msec()
	if still_to > 0:  # the speed may have changed within this frame
		rdt = minf((now - last_tick) / 1000.0, 0.1)
	last_tick = now
	if still_to > 0 and now >= still_to:
		still_to = 0
		Engine.time_scale = speed
	var pan := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		pan.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		pan.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		pan.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		pan.y += 1
	if not menu.visible:
		cam.position += pan * 900.0 * rdt / cam.zoom.x
	_keep_view_inside()
	hover = mouse_cell()
	if smite_elf and raid.smite_error(smite_elf) != "":
		_lock_smite(null)  # fallen or gone under the rock
	_update_colony(dt)
	world.flow(dt)
	_run_quake(dt, rdt)
	_run_smoke(dt)
	_run_fuses(dt)
	_tell_pockets()
	# a wave starts with a save of its own, so a lost one can be tried again
	if playing and args.is_empty() and not menu.visible and raid.calm():
		autosave_t += rdt
		if autosave_t > AUTOSAVE_S:
			save_game(true)
	world.flush()
	tmat.set_shader_parameter("px_per_cell", World.CELL * cam.zoom.x)
	var vp := get_viewport_rect().size
	sky_mat.set_shader_parameter("cam", cam.position + cam.offset)
	tmat.set_shader_parameter("cam", (cam.position + cam.offset) / World.CELL)
	sky_mat.set_shader_parameter("zoom", cam.zoom.x)
	sky_mat.set_shader_parameter("screen", vp)
	var busy := 0
	for d in dwarves:
		if d.state != Dwarf.IDLE and not d.strolling:
			busy += 1
	if frame % 6 == 0:
		var too_hard := 0
		for i in world.marked:
			if World.PICK_TIER[world.cell[i]] > pick_tier:
				too_hard += 1
		var st := "Dwarves %d/%d busy   Orders %d   Best: %s" % [busy, dwarves.size(), world.marked.size(), World.PICK_NAME[pick_tier]]
		if too_hard > 0:
			st += "\n%d orders need a better pick" % too_hard
		var hungry := dwarves.filter(func(d: Dwarf): return d.fare == 0).size()
		var freezing := dwarves.filter(func(d: Dwarf): return d.freezing()).size()
		if freezing > 0:
			st += "\nSnow: %d dwarves wait for a warm meal" % freezing
		elif raid.snowing():
			st += "\nSnow: everybody has had a warm meal"
		elif hungry > 0:
			st += "\n%d dwarves are hungry" % hungry
		_meet_goods()
		hud.refresh(res, st, _cell_info(hover), too_hard > 0 or freezing > 0 or hungry > 0)
	if args.has("shot") and not shot_done and frame >= int(args.get("frames", "60")):
		shot_done = true
		_take_shot(args["shot"])


func _meet_goods() -> void:
	for k: String in res:
		if res[k] > 0:
			goods_met[k] = true
	for b in world.buildings:
		for r: Dictionary in Building.RECIPES.get(b.type, []):
			goods_met.merge(r["in"])
			goods_met.merge(r["out"])
		goods_met.merge(Building.GROWS.get(b.type, {}))
		if Building.AMMO.has(b.type):
			goods_met[Building.AMMO[b.type]["res"]] = true
		if b.type == "mine":
			goods_met[World.ORE_KEY[b.kind]] = true
		elif b.type == "forge":
			goods_met.merge(Building.BOLT_COST)


func _take_shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.save_png(path)
	print("shot saved %s  res=%s  marked=%d" % [path, res, world.marked.size()])
	get_tree().quit()
