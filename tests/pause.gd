extends SceneTree
# digs rooms along the path, puts one trap of each kind there, and takes pictures
var m; var n := 0; var out; var got = []
func _initialize():
	out = OS.get_cmdline_user_args()[0]
	load("res://src/main.gd").next_start = {"seed": 7}
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func shot(f): await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(out + f)
func room(kind, avoid):
	var w = m.world
	for y in range(8, 110):
		for x in range(10, w.peak_x - 6):
			var r = Rect2i(x, y, 2, 2)
			if avoid.any(func(q): return q.grow(2).intersects(r)): continue
			var fine := true
			for yy in range(y, y + 2):
				for xx in range(x, x + 2):
					if not w.is_solid(w.get_c(xx, yy)) or w.get_c(xx, yy) == World.MANTLE: fine = false
			if fine and m.raid.trap_error(kind, r) == "": return r
	return null

var t0 := 0; var pr; var e; var pops0; var log := []
func ck(what, ok): print("ok " if ok else "FAIL ", what)
func _process(_d) -> bool:
	n += 1
	var w = m.world
	if n == 3:
		m.menu.visible = false; m.hud.visible = false
		var r = room("prism", [])
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x): w.dig(x, y)
		pr = w.place("prism", r); m.raid.set_exit(pr); pr.built = true; pr.ammo = pr.ammo_cap()
		e = Elf.new("captain"); e.hp = 1e6; e.pace = 0.02; e.s = pr.exit_s - 5.0; e.held = false; m.raid.elves.append(e)
		m.cam.zoom = Vector2.ONE * 7.0; m.cam.position = (m.raid.at(pr.exit_s - 2.5) + Vector2(0, 0)) * 16.0
	if n > 3: e.hp = 1e6; m.cam.position = (m.raid.at(pr.exit_s - 2.5)) * 16.0
	if n == 50: shot("beam.png")
	if n == 60:
		ck("beam on, heard", pr.beam_at != null and m.sound.goal["beam"] > 0.0)
		m.set_speed(0.0); t0 = Time.get_ticks_msec(); m.overlay.pops.clear()
		m.overlay.add_pop(Vector2.ZERO, "Needs rock", Color.RED); m.overlay.add_damage(Vector2.ZERO, 5)
	if n > 60 and not log.has("p") and m.overlay.pops.is_empty():
		log.append("p"); var s = (Time.get_ticks_msec() - t0) / 1000.0
		ck("paused: words gone after %.2f s" % s, absf(s - 1.4) < 0.15); ck("numbers gone", m.overlay.hits.is_empty())
		ck("paused: beam silent", m.sound.goal["beam"] == 0.0 and not m.sound.loops["beam"].playing)
		m.set_speed(4.0); t0 = Time.get_ticks_msec(); m.overlay.add_pop(Vector2.ZERO, "Needs rock", Color.RED)
	elif log.has("p") and not log.has("f") and not m.overlay.pops.any(func(p): return p.t == "Needs rock"):
		log.append("f"); var s = (Time.get_ticks_msec() - t0) / 1000.0
		ck("four times the speed: words gone after %.2f s" % s, absf(s - 1.4) < 0.15); return true
	return n > 3000
