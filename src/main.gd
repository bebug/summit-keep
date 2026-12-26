extends Node2D
## Game root: builds world, layers, camera, dwarves, HUD; handles mouse input.

const OverlayS := preload("res://src/overlay.gd")

var world := World.new()
var terrain: Sprite2D
var tmat: ShaderMaterial
var sky_mat: ShaderMaterial
var cam: Camera2D
var hud: Hud
var overlay: Node2D
var dwarves: Array = []
var res := {"stone": 0, "coal": 0, "iron_ore": 0, "gold": 0, "crystal": 0}
var pick_tier := 0
var pick_speed := 1.0
var mode := "dig"
var drag_from := Vector2i(-1, -1)
var drag_to := Vector2i(-1, -1)
var hover := Vector2i(-1, -1)
var panning := false
var speed := 1.0
var args := {}
var frame := 0
var shot_done := false
var clock := 0.0


func _ready() -> void:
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
	terrain.material = tmat
	add_child(terrain)

	var dw := Node2D.new()
	dw.name = "Dwarves"
	add_child(dw)
	for n in 5:
		var d := Dwarf.new()
		var c := Vector2i(world.hall.position.x + 2 + n * 2, world.hall.end.y - 1)
		while world.get_c(c.x, c.y) != World.TUNNEL:
			c.x -= 1
		d.setup(world, self, c, n)
		dw.add_child(d)
		dwarves.append(d)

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
	if hud:
		hud.show_mode(m)


func set_speed(s: float) -> void:
	speed = s
	Engine.time_scale = s
	if hud:
		hud.show_speed(s)


func add_gain(gain: Dictionary, pos: Vector2) -> void:
	var dy := 0.0
	for k in gain:
		res[k] = res.get(k, 0) + gain[k]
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
	for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
		for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
			world.set_mark(x, y, mode == "dig")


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
			if mb.pressed:
				drag_from = mouse_cell()
				drag_to = drag_from
			elif drag_from.x >= 0:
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
			KEY_SPACE:
				set_speed(1.0 if speed == 0.0 else 0.0)
			KEY_1:
				set_speed(1.0)
			KEY_2:
				set_speed(2.0)
			KEY_3:
				set_speed(4.0)


func _cell_info(c: Vector2i) -> String:
	if not world.inb(c.x, c.y):
		return ""
	var i := world.idx(c.x, c.y)
	var t := world.cell[i]
	var s: String = World.ROCK_NAME[t]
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
	var st := "Dwarves %d/%d busy   Orders %d   %s" % [busy, dwarves.size(), world.marked.size(), World.PICK_NAME[pick_tier]]
	if frame % 6 == 0:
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
