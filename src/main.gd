extends Node2D
## Game root: builds world, layers, camera, dwarves, HUD; handles mouse input.

const OverlayS := preload("res://src/overlay.gd")
const FittingsS := preload("res://src/fittings.gd")
const BuildingsS := preload("res://src/buildings_view.gd")

const BASE_CAP := 60
const STORAGE_CAP := 60
const START_DWARVES := 5
const BEDS_PER_HOUSE := 2
const DWARF_FOOD := 8

var world := World.new()
var terrain: Sprite2D
var tmat: ShaderMaterial
var sky_mat: ShaderMaterial
var cam: Camera2D
var hud: Hud
var overlay: Node2D
var dwarves: Array = []
var res := {"stone": 20, "coal": 0, "iron_ore": 0, "iron": 0, "gold": 0, "crystal": 0, "food": 0}
var pick_tier := 0
var pick_speed := 1.0
var mode := "dig"
var build_type := "storage"
var pick_ordered := false  ## the next pick is paid for and waits for a forge
var dwarf_layer: Node2D
var selected: Building
var dispatch_now := false
var dispatch_t := 0.0
var drag_from := Vector2i(-1, -1)
var drag_to := Vector2i(-1, -1)
var hover := Vector2i(-1, -1)
var panning := false
var speed := 1.0
var args := {}
var frame := 0
var shot_done := false
var clock := 0.0

const SKY_PICTURES := {"sky_tex": "sky", "cloud_tex": "clouds", "far_tex": "ridge_far", "mid_tex": "ridge_mid", "near_tex": "ridge_near"}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var t0 := Time.get_ticks_msec()
	world.generate(int(args.get("seed", "7")))
	print("world generated in %d ms: %s" % [Time.get_ticks_msec() - t0, world.stats()])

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

	terrain = Sprite2D.new()
	terrain.texture = world.tex
	terrain.centered = false
	terrain.scale = Vector2(World.CELL, World.CELL)
	terrain.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tmat = ShaderMaterial.new()
	tmat.shader = load("res://shaders/terrain.gdshader")
	tmat.set_shader_parameter("grid", Vector2(World.W, World.H))
	tmat.set_shader_parameter("light_tex", world.light_tex)
	tmat.set_shader_parameter("art", Art.terrain_array())
	terrain.material = tmat
	add_child(terrain)

	_add_buildings_view(false)
	var fittings := FittingsS.new()
	fittings.world = world
	add_child(fittings)

	dwarf_layer = Node2D.new()
	dwarf_layer.name = "Dwarves"
	add_child(dwarf_layer)
	for n in START_DWARVES:
		_spawn_dwarf()
	_add_buildings_view(true)

	overlay = OverlayS.new()
	overlay.main = self
	overlay.world = world
	add_child(overlay)

	cam = Camera2D.new()
	cam.position = Vector2((world.peak_x - 6) * World.CELL, 22 * World.CELL)
	cam.zoom = Vector2.ONE * float(args.get("zoom", "2.0"))
	if args.has("cam"):
		var cp: PackedStringArray = args["cam"].split(",")
		cam.position = Vector2(float(cp[0]), float(cp[1])) * World.CELL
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

	hud = Hud.new()
	add_child(hud)
	hud.setup(self)

	if args.has("auto"):
		_auto_plan()
	if args.has("speed"):
		set_speed(float(args["speed"]))


func _add_buildings_view(ghost: bool) -> void:
	var v := BuildingsS.new()
	v.main = self
	v.world = world
	v.ghost = ghost
	if ghost:
		v.modulate.a = 0.7
	add_child(v)


func _spawn_dwarf() -> void:
	var n := dwarves.size()
	var c := Vector2i(world.hall.position.x + 2 + (n % 5) * 2, world.hall.end.y - 1)
	while world.get_c(c.x, c.y) != World.TUNNEL:
		c.x -= 1
	var d := Dwarf.new()
	d.setup(world, self, c, n)
	dwarf_layer.add_child(d)
	dwarves.append(d)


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
	drag_from = Vector2i(-1, -1)
	if m != "dig":
		selected = null
	if hud:
		hud.show_mode(m)


func set_speed(s: float) -> void:
	speed = s
	Engine.time_scale = s
	if hud:
		hud.show_speed(s)


func count_built(type: String) -> int:
	var n := 0
	for b in world.buildings:
		if b.built and b.type == type:
			n += 1
	return n


func cap() -> int:
	return BASE_CAP + STORAGE_CAP * count_built("storage")


func beds() -> int:
	return START_DWARVES + BEDS_PER_HOUSE * count_built("house")


func can_afford(cost: Dictionary) -> bool:
	for k in cost:
		if res[k] < cost[k]:
			return false
	return true


func _pay(cost: Dictionary) -> void:
	for k in cost:
		res[k] -= cost[k]


static func cost_text(cost: Dictionary) -> String:
	var parts := []
	for k in cost:
		parts.append("%d %s" % [cost[k], Hud.RES_LABEL[k].to_lower()])
	return ", ".join(parts)


## The mouse points at the middle of the building's floor row.
func ghost_rect() -> Rect2i:
	var size: Vector2i = Building.TYPES[build_type]["size"]
	return Rect2i(hover - Vector2i(size.x / 2, size.y - 1), size)


func build_error(r: Rect2i) -> String:
	var err := world.place_error(r)
	if err == "" and not can_afford(Building.TYPES[build_type]["cost"]):
		err = "Needs " + cost_text(Building.TYPES[build_type]["cost"])
	return err


func try_build() -> bool:
	var r := ghost_rect()
	var err := build_error(r)
	if err != "":
		overlay.add_pop(Vector2(r.position) * World.CELL, err, Color(1.0, 0.55, 0.45))
		return false
	_pay(Building.TYPES[build_type]["cost"])
	world.place(build_type, r)
	return true


## Full refund for a site, half for a finished building.
func demolish(b: Building) -> void:
	if b.worker:
		b.worker.set_home(null)
	if b == selected:
		selected = null
	var back := {}
	for k in Building.TYPES[b.type]["cost"]:
		back[k] = int(Building.TYPES[b.type]["cost"][k] * (0.5 if b.built else 1.0))
	if b.loaded:
		back.merge(Building.SMELT_IN)
	world.remove_building(b)
	add_gain(back, Vector2(b.work_spot()) * World.CELL)


## True if a dwarf has something to do at this building.
func site_ready(b: Building) -> bool:
	if not b.built:
		return true
	match b.type:
		"smelter":
			return b.loaded or (can_afford(Building.SMELT_IN) and res["iron"] < cap())
		"farm":
			return res["food"] < cap()
		"forge":
			if not pick_ordered:
				return false
			for o in world.buildings:
				if o != b and o.type == "forge" and o.built and o.progress > 0.0:
					return false
			return true
	return false


## Called when the worker arrives. Loads the furnace.
func start_site(b: Building) -> bool:
	if not site_ready(b):
		return false
	if b.built and b.type == "smelter" and not b.loaded:
		_pay(Building.SMELT_IN)
		b.loaded = true
	return true


func finish_site(b: Building) -> void:
	var pos := Vector2(b.work_spot()) * World.CELL + Vector2(-8, -24)
	b.progress = 0.0
	if not b.built:
		b.built = true
		overlay.add_pop(pos, b.title() + (": assign a dwarf" if b.needs_worker() else " finished"), Color(1.0, 0.9, 0.6))
		return
	match b.type:
		"smelter":
			b.loaded = false
			add_gain({"iron": 1}, pos)
		"farm":
			add_gain({"food": Building.HARVEST}, pos)
		"forge":
			pick_ordered = false
			pick_tier += 1
			pick_speed += 0.25
			overlay.add_pop(pos, World.PICK_NAME[pick_tier] + " ready", Color(1.0, 0.9, 0.6))


func assign_worker(b: Building) -> void:
	if not b.needs_worker() or b.worker:
		return
	var d := Dispatcher.nearest_free(world, dwarves, b.work_spot())
	if d == null:
		overlay.add_pop(Vector2(b.rect.position) * World.CELL, "No free dwarf", Color(1.0, 0.55, 0.45))
		return
	b.worker = d
	d.set_home(b)


func release_worker(b: Building) -> void:
	if b.worker:
		b.worker.set_home(null)
		b.worker = null


func order_pick() -> void:
	if can_order_pick():
		_pay(Building.PICK_COST[pick_tier])
		pick_ordered = true


func can_order_pick() -> bool:
	return pick_tier < Building.PICK_COST.size() and not pick_ordered and count_built("forge") > 0 and can_afford(Building.PICK_COST[pick_tier])


func _update_colony(dt: float) -> void:
	dispatch_t -= dt
	if dispatch_now or dispatch_t <= 0.0:
		dispatch_now = false
		dispatch_t = 0.3
		Dispatcher.run(world, pick_tier, dwarves)
	if dwarves.size() < beds() and res["food"] >= DWARF_FOOD:
		res["food"] -= DWARF_FOOD
		_spawn_dwarf()
		overlay.add_pop(dwarves[-1].position + Vector2(-30, -20), dwarves[-1].dname + " moves in", Color(1.0, 0.9, 0.6))


func add_gain(gain: Dictionary, pos: Vector2) -> void:
	var dy := 0.0
	var limit := cap()
	for k in gain:
		if res[k] + gain[k] > limit:
			res[k] = maxi(res[k], limit)
			overlay.add_pop(pos + Vector2(0, dy), Hud.RES_LABEL[k] + " storage full", Color(1.0, 0.55, 0.45))
			dy -= 12.0
			continue
		res[k] += gain[k]
		if k != "stone":
			overlay.add_pop(pos + Vector2(0, dy), "+%d %s" % [gain[k], Hud.RES_LABEL[k]], Hud.RES_COL[k].lightened(0.3))
			dy -= 12.0


func spawn_chips(pos: Vector2, rock: int, n: int) -> void:
	overlay.add_chips(pos, rock, n)


func mouse_cell() -> Vector2i:
	var p := get_global_mouse_position() / World.CELL
	return Vector2i(floori(p.x), floori(p.y))


func _apply_rect() -> void:
	var a := drag_from
	var b := drag_to
	if mode == "cancel":
		_cancel_buildings(a, b)
	for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
		for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
			world.set_mark(x, y, mode == "dig")


## Dragging cancels sites only. A finished building needs a direct click.
func _cancel_buildings(a: Vector2i, b: Vector2i) -> void:
	var r := Rect2i(a, Vector2i.ZERO).expand(b)
	r.size += Vector2i.ONE
	for o in world.buildings.duplicate():
		if o.rect.intersects(r) and (a == b or not o.built):
			demolish(o)


func _zoom_at(f: float, screen_pos: Vector2) -> void:
	var vp := get_viewport_rect().size
	var before := cam.position + (screen_pos - vp * 0.5) / cam.zoom.x
	var z := clampf(cam.zoom.x * f, 0.35, 5.0)
	cam.zoom = Vector2(z, z)
	cam.position = before - (screen_pos - vp * 0.5) / z


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_at(1.12, mb.position)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom_at(1.0 / 1.12, mb.position)
		elif mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			panning = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and mode == "build":
				hover = mouse_cell()
				try_build()
			elif mb.pressed:
				drag_from = mouse_cell()
				drag_to = drag_from
			elif drag_from.x >= 0:
				if mode == "dig" and drag_from == drag_to:
					selected = world.occupied.get(drag_from)
				_apply_rect()
				drag_from = Vector2i(-1, -1)
	elif e is InputEventMouseMotion:
		var mm := e as InputEventMouseMotion
		if panning:
			cam.position -= mm.relative / cam.zoom.x
		if drag_from.x >= 0:
			drag_to = mouse_cell()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_E:
				set_mode("dig")
			KEY_X:
				set_mode("cancel")
			KEY_B:
				set_mode("build")
			KEY_ESCAPE:
				selected = null
				set_mode("dig")
			KEY_SPACE:
				set_speed(1.0 if speed == 0.0 else 0.0)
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
	if b.needs_worker() and b.worker == null:
		return b.title() + "\nStands still: click it and assign a dwarf"
	match b.type:
		"storage":
			s = "Limit per resource: %d" % cap()
		"house":
			s = "Dwarves %d, beds %d.  Next dwarf: %d food" % [dwarves.size(), beds(), DWARF_FOOD]
		"farm":
			s = "Next harvest: %d %%" % int(100.0 * b.progress / b.work_need())
		"smelter":
			s = "Smelting" if b.loaded else ("Starting" if site_ready(b) else "Needs " + cost_text(Building.SMELT_IN))
		"forge":
			s = "Working on: " + World.PICK_NAME[pick_tier + 1] if pick_ordered else "Order a pick in the build menu"
	return b.title() + "\n" + s


func _cell_info(c: Vector2i) -> String:
	if not world.inb(c.x, c.y):
		return ""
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
		var need: int = World.PICK_TIER[t]
		var ok := "" if need <= pick_tier else "  (you lack it)"
		return s + "\nDig %.1f s  -  needs %s%s" % [World.DIG_TIME[t] / pick_speed, World.PICK_NAME[need], ok]
	return s


func _process(dt: float) -> void:
	frame += 1
	clock += dt
	var rdt := dt / maxf(Engine.time_scale, 0.0001) if Engine.time_scale > 0.0 else 1.0 / 60.0
	var pan := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		pan.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		pan.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		pan.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		pan.y += 1
	cam.position += pan * 900.0 * rdt / cam.zoom.x
	var wsize := Vector2(World.W, World.H) * World.CELL
	cam.position = cam.position.clamp(Vector2.ZERO, wsize)
	hover = mouse_cell()
	_update_colony(dt)
	world.flush()
	tmat.set_shader_parameter("px_per_cell", World.CELL * cam.zoom.x)
	var vp := get_viewport_rect().size
	sky_mat.set_shader_parameter("cam", cam.position)
	sky_mat.set_shader_parameter("zoom", cam.zoom.x)
	sky_mat.set_shader_parameter("screen", vp)
	var busy := 0
	for d in dwarves:
		if d.state != Dwarf.IDLE:
			busy += 1
	if frame % 6 == 0:
		var too_hard := 0
		for i in world.marked:
			if World.PICK_TIER[world.cell[i]] > pick_tier:
				too_hard += 1
		var st := "Dwarves %d/%d busy   Orders %d   %s" % [busy, dwarves.size(), world.marked.size(), World.PICK_NAME[pick_tier]]
		if too_hard > 0:
			st += "\n%d orders need a better pick" % too_hard
		hud.refresh(res, st, _cell_info(hover))
	if args.has("shot") and not shot_done and frame >= int(args.get("frames", "60")):
		shot_done = true
		_take_shot(args["shot"])


func _take_shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.save_png(path)
	print("shot saved %s  res=%s  marked=%d" % [path, res, world.marked.size()])
	get_tree().quit()
