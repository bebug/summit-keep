extends SceneTree
var m; var a
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize():
	a = OS.get_cmdline_user_args(); seed(3); load("res://src/main.gd").next_start = {"load": SaveGame.read(a[0])}
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); play()
func play():
	for i in 4: await process_frame
	m.menu.visible = false; m.set_process(false); m.raid.set_process(false); for d in m.dwarves: d.set_process(false)
	var r = m.raid; var w = m.world; var crewed = w.buildings.filter(func(b): return b.type in Building.CREWED and b.built)
	ck("old save: all %d weapons have a crew" % crewed.size(), crewed.all(func(b): return b.worker != null and b.worker.home == b))
	ck("trapdoor and crystal beam need nobody", not Building.CREWED.has("trapdoor") and not Building.CREWED.has("prism") and w.buildings.filter(func(b): return b.type in ["trapdoor", "prism"]).all(func(b): return not b.needs_worker()))
	ck("dwarf data for every weapon", Building.CREWED.all(func(t): return Dwarf.JOBS.has(t) and Building.WORK_TIME.has(t) and Building.new(t, Rect2i(0, 0, 2, 2)).needs_worker() == false))
	var ro = crewed.filter(func(b): return b.type == "roller")[0]; var d = ro.worker
	r.elves.clear(); r.queue = []; r.timer = 100.0; ck("between the waves they are free", not m.has_work(ro) and not d.at_post()); r.timer = 10.0; ck("before a wave at the post", m.has_work(ro))
	d.fare = 2; d.meal_t = 500.0; d._release(); d.path.clear(); d.pack = {}; d.state = Dwarf.IDLE; d.cellp = ro.work_spot(); d.position = d._cell_pos(d.cellp); ck("manned", r.manned(ro))
	r.queue = ["scout"]; r.spawn_t = 9999.0; r.wave = 13; var e = Elf.new("warrior", 1e5); e.s = ro.exit_s - 4.0; r.elves.append(e); ro.ammo = ro.ammo_cap(); ro.reload = 0.0
	ro.worker = null; r._process(0.01); ck("no crew, no boulder", r.rocks.is_empty()); ro.worker = d; d.afraid = 3.0; r._process(0.01); ck("in fear neither", r.rocks.is_empty()); d.afraid = 0.0
	r._process(0.01); ck("with a crew it rolls", r.rocks.size() == 1); var re = ro.reload; r._process(1.0); ck("loads", is_equal_approx(ro.reload, re - 1.0)); d.fare = 0; re = ro.reload; r._load(ro, 1.0); ck("hungry: half as fast", is_equal_approx(ro.reload, re - 0.5)); d.fare = 2
	ck("works while it loads", m.site_ready(ro)); r.rocks.clear()
	# stars
	ck("stars", [0.0, 499.0, 500.0, 4000.0, 19999.0, 20000.0, 1e9].map(func(x): d.dealt = x; return d.stars()) == [0, 0, 1, 2, 2, 3, 3])
	d.dealt = 499.0; r._burn(e, 10.0, "", ro); ck("learns by damage: %.0f, one star" % d.dealt, d.stars() == 1 and m.overlay.pops.any(func(p): return "1 star" in p.t))
	for st in 4:
		d.dealt = [0.0, 500.0, 4000.0, 20000.0][st]; var n := 0; var hp = 0.0
		for i in 20000: n += int(r._luck(ro))
		ck("%d stars: %.1f %% critical" % [st, n / 200.0], absf(n / 200.0 - st * 5.0) < 0.8)
	var hits := {}; for i in 400: var h = e.hp; r._hit(e, 10.0, "", ro); hits[snappedf(h - e.hp, 0.5)] = true
	ck("a critical hit does twice the damage: %s" % [hits.keys()], hits.size() == 2 and is_equal_approx(hits.keys().max(), hits.keys().min() * 2.0))
	hits = {}; for i in 100: var h = e.hp; r._hit(e, 10.0, "fall", w.buildings.filter(func(b): return b.type == "trapdoor")[0]); hits[snappedf(h - e.hp, 0.5)] = true
	ck("never at a trapdoor", hits.size() == 1)
	e.crit = true; e.untold = 30.0; e.tell_t = 0.0; m.overlay.hits.clear(); r._tell_damage(e, 0.1); ck("number shows it: " + m.overlay.hits[0].t, m.overlay.hits[0].t == "30!" and not e.crit)
	# who goes where
	var free = m.dwarves.filter(func(x): return x.home == null); while free.size() < 4: m.release_worker(m.world.buildings.filter(func(b): return b.worker != null and b != ro)[0]); free = m.dwarves.filter(func(x): return x.home == null)
	for x in free: x.dealt = 0.0; x.tier = 1
	free[0].dealt = 5000.0; free[1].tier = 0; free[2].dealt = 600.0
	ck("workplace: stars last, low pick first", Dispatcher.nearest_free(w, m.dwarves, ro.work_spot()) == free[1])
	ck("weapon: most stars first", Dispatcher.nearest_free(w, m.dwarves, ro.work_spot(), Dispatcher.WEAPON) == free[0])
	for x in free: if x != free[0] and x != free[2]: x.set_home(ro)
	ck("then the one with fewer stars", Dispatcher.nearest_free(w, m.dwarves, ro.work_spot()) == free[2]); for x in free: x.set_home(null)
	# relief
	m._relieve_crews(); d.afraid = 5.0; m._relieve_crews(); ck("somebody takes over", ro.worker != d and ro.worker.home == ro and d.home == null); d.afraid = 0.0
	# saved
	d.dealt = 4321.0; var k = m.dwarves.find(d); SaveGame.write(m, "user://t_crew.dat"); var s = SaveGame.read("user://t_crew.dat"); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://t_crew.dat"))
	load("res://src/main.gd").next_start = {"load": s}; var m2 = load("res://scenes/main.tscn").instantiate(); root.add_child(m2); ck("saved", m2.dwarves[k].dealt == 4321.0 and m2.dwarves[k].stars() == 2); m2.free()
	print(m._dwarf_info(d)); m.selected = ro; m.hud._refresh_work_panel(); print(m.hud.work_label.text); print(m._building_info(ro))
	if a.size() > 1:
		for x in crewed.size(): if crewed[x].worker: crewed[x].worker.dealt = [600, 5000, 30000][x % 3]; crewed[x].worker.cellp = crewed[x].work_spot(); crewed[x].worker.position = crewed[x].worker._cell_pos(crewed[x].worker.cellp)
		m.cam.zoom = Vector2.ONE * 4.0; m.cam.position = Vector2(ro.rect.get_center()) * 16.0; m.overlay.hits.clear(); m.overlay.pops.clear(); m.overlay.sparks.clear(); m.show_damage(m.cam.position + Vector2(-40, -40), 340.0, 0.4, true); m.show_damage(m.cam.position + Vector2(-40, -40), 34.0, 0.1)
		m.tmat.set_shader_parameter("px_per_cell", 64.0); m.set_process(true); m.set_speed(0.0)
		for i in 8: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(a[1] + "crew.png")
	quit()
