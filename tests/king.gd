extends SceneTree
var m; var n := 0; var e; var thr; var gunner; var near := []; var pals := []; var hp0; var phase := 0; var hitp := Vector2.ZERO; var t0 := 0; var took := false; var away := false; var maxshake := 0.0
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize():
	seed(3); load("res://src/main.gd").next_start = {"load": SaveGame.read(OS.get_cmdline_user_args()[0])}
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func _process(_d) -> bool:
	n += 1; var r = m.raid; var w = m.world
	if n == 3:
		m.menu.visible = false; r.elves.clear(); r.queue = []; m.keep_level = 4; r.call_last_assault()
		ck("king in the last wave, once, not at its end: " + Raid.crowd_text(r.next_wave), r.next_wave.count("king") == 1 and r.next_wave.find("king") < r.next_wave.size() * 0.6 and r.next_wave.find("king") > 5)
		ck("name: " + Raid.wave_name(r.next_theme, r.next_wave), Raid.wave_name(r.next_theme, r.next_wave) == "Last assault with a Fallen king")
		m.hud._refresh_defence(); ck("tooltip tells", m.hud.wave_label.tooltip_text.contains("hammer"))
		# saved from before the king
		var d = r.save() if r.has_method("save") else r.to_save(); d["next_wave"] = ["scout"]; var g0 = r.guards.duplicate(); r.restore(d); r.guards = g0; r._process(0.001)
		ck("old save gets him", r.next_wave.has("king"))
		thr = w.buildings.filter(func(b): return b.type == "thrower" and b.built)
		print("throwers ", thr.map(func(b): return [b.exit_s, b.worker != null]), " free ", m.dwarves.filter(func(x): return x.home == null).size(), " of ", m.dwarves.size())
		if true:
			var c = w.buildings.filter(func(b): return b.built and b.type in ["rockfall", "roller"] and not w.is_soaked(b.work_spot()))[0]; c.type = "thrower"; c.vines = null; thr = [c]; r.set_exit(c)
		thr = thr[0]; r.start_wave(); r.queue = ["scout"]; r.spawn_t = 9999.0
		if thr.worker == null: m.assign_worker(thr)
		var ws = w.buildings.filter(func(b): return b.worker and not b.type in Building.CREWED); ws.sort_custom(func(a, b): return Vector2(a.worker.cellp).distance_to(Vector2(thr.work_spot())) > Vector2(b.worker.cellp).distance_to(Vector2(thr.work_spot()))); print("freed ", ws[0].worker.dname, " at ", ws[0].worker.cellp); m.release_worker(ws[0])
		gunner = thr.worker; m.res["gold"] = 0
	if n == 4:
		gunner._release(); gunner.path.clear(); gunner.cellp = thr.work_spot(); gunner.position = gunner._cell_pos(gunner.cellp); gunner.state = 0
		var s = thr.exit_s - 2.0
		while r.on_wall(s) or r.on_wall(s + 2.2) or r.on_wall(s + 1.0): s -= 0.25
		e = Elf.new("king"); e.s = s; e.turn_t = 0.5; e.hp = 1e6; e.max_hp = 1e6; r.elves.append(e)
		for k in [1.6, 2.6]: var o = Elf.new("captain", 50.0); o.s = s + k; o.pace = 0.0; r.elves.append(o); pals.append(o)
		var f = Elf.new("warrior", 50.0); f.s = s - 5.0; f.pace = 0.0; r.elves.append(f); pals.append(f)
		hp0 = r.keep_hp; print("way to the gunner ", snappedf(Vector2(gunner.cellp).distance_to(r.at(s + 2.2)), 0.1))
	if n in [5, 6, 8, 20, 40]: print("thrower trace ", n, " ", gunner.cellp, gunner.position, " st ", gunner.state, " home ", gunner.home.type if gunner.home else "", " site ", gunner.site, " path ", gunner.path.size(), " err ", gunner.errand, " wet ", w.is_soaked(gunner.cellp), " king ", snappedf(e.s, 0.1), " others ", pals.map(func(o): return [snappedf(o.s, 0.1), o.hp, o.pit]))
	if n > 4 and phase == 0:
		if e.cast > 0.0 and t0 == 0: t0 = n; ck("stops for the blow", true)
		maxshake = maxf(maxshake, m.shake)
		if m.shake > 0.9 and phase == 0:
			hitp = r.at(e.s + 2.2); phase = 1; near = m.dwarves.filter(func(x): return x.afraid > 0.0); print("afraid ", near.size(), " after ", n - t0, " frames")
			print("afraid who: ", near.map(func(x): return [x.dname, x.state, x.errand, x.cellp, x.path.size(), x.home.type if x.home else ""])," gunner ", gunner.dname, gunner.cellp, " state ", gunner.state, " err ", gunner.errand, " meal ", gunner.meal_t, " dist ", Vector2(gunner.cellp).distance_to(r.at(e.s + 2.2)), " all ", m.dwarves.map(func(x): return snappedf(Vector2(x.cellp).distance_to(r.at(e.s + 2.2)), 1)))
			ck("gunner flees at once", gunner.afraid > 0.0 and gunner.state == 1 and gunner.errand == "flee")
			print("afraid pals ", pals.map(func(o): return [snappedf(o.s, 0.1), o.hp, o.pit, r.spot(o).distance_to(r.at(e.s+2.2))]), " king ", e.s); ck("captains in the way crushed, warrior behind not", pals[0].hp <= 0.0 and pals[1].hp <= 0.0 and pals[2].hp > 0.0)
			t0 = n
	if phase == 1:
		e.turn_t = 99.0; e.s = minf(e.s, r.length - 20)
		if thr.worker and thr.worker != gunner: took = true
		if not near.is_empty() and near.all(func(x): return Vector2(x.cellp).distance_to(hitp) > 13.9 and x.afraid > 0.0): away = true
		if n == t0 + 60: ck("somebody else has the thrower: %s for %s" % [thr.worker.dname if thr.worker else "-", gunner.dname], took and gunner.home == null)
		if n == t0 + 60 * 13: ck("picture is still again", m.shake == 0.0 and m.cam.offset.length() < 0.01)
		if n == t0 + 60 * 13: print("where afraid ", near.map(func(x): return [x.dname, x.cellp, Vector2(x.cellp).distance_to(hitp), x.state]))
		if n == t0 + 60 * 13: ck("they got away", away); print("new one at ", thr.worker.cellp, " post ", thr.work_spot())
		if n == t0 + 60 * 17:
			ck("fear is over, upright", near.all(func(x): return x.afraid <= 0.0 and absf(x.rotation) < 0.01)); phase = 2; t0 = n; pals[2].hp = 0.0; r.keep_hp = 5000.0; hp0 = 5000.0; e.s = r.length; e.turn_t = 99.0
	if phase == 2:
		if n == t0 + 60 * 12: ck("does not leave at the gate, keep %d -> %d" % [hp0, r.keep_hp], r.elves.has(e) and r.keep_hp < hp0); e.turn_t = 0.0
		if n == t0 + 60 * 12 + 20:
			ck("strikes at the gate, too", e.cast > 0.0); SaveGame.write(m, "user://t_k.dat"); var d = SaveGame.read("user://t_k.dat"); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://t_k.dat"))
			var a = d.raid.elves.filter(func(x): return x[0] == "king"); ck("saved with his blow", a.size() == 1 and a[0][9] > 0.0)
			e.fury = 2
			for x in r.elves: x.hp = 0.0
			r.queue = []
		if n == t0 + 60 * 12 + 25 + 20: ck("fireworks", m.fireworks.left > 0.0 and not m.menu.visible); m.win_t = 0.05
		if n == t0 + 60 * 12 + 25 + 40: ck("beaten, mountain won", r.last_stand == 2 and m.menu.visible); return true
	if n > 4000: print("FAIL time"); return true
	return false
