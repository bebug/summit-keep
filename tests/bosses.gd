extends SceneTree
var m
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize(): seed(5); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func trap(t, s): var b := Building.new(t, Rect2i(1, 1, 2, 2)); b.built = true; b.exit_s = s; b.exit = m.raid.at(s); b.ammo = 50; return b
func vis(): return m.hud.tree.boxes.keys().filter(func(k): return m.hud.tree.boxes[k].visible)
func beat(k): var r = m.raid; r.wave = r.boss_due; var e = Elf.new(k); e.s = 30.0; e.hp = 0.0; r.elves = [e] as Array[Elf]; r._run_wave(0.01); return e
func _process(_d):
	var r = m.raid; var w = m.world; m.set_process(false); r.set_process(false)
	var hidden = Building.DEPTH.keys()
	# menu and picks
	m.set_mode("build"); m.build_type = ""; m.hud.show_mode("build"); m.hud._refresh_build_row()
	ck("deep buildings hidden", hidden.all(func(k): return not vis().has(k)) and vis().has("forge") and vis().has("trapdoor"))
	ck("picks: only the next, locked", m.hud.pick_btns[0].visible and m.hud.pick_btns[0].disabled and not m.hud.pick_btns[1].visible)
	m.build_type = "steelworks"; ck("cannot be placed: " + m.build_error(Rect2i(1, 1, 3, 2)), m.build_error(Rect2i(1, 1, 3, 2)).begins_with("Nobody"))
	m.build_type = ""
	for g in m.res: m.res[g] = 60
	var h = w.hall; var f = w.place("forge", Rect2i(h.position.x, h.end.y - 2, 3, 2)); f.built = true
	ck("no iron pick without plans", not m.can_order_pick(1))
	var y0 = m.hud.tree.traps_y
	# at least two waves between any two bosses, the king included
	var now0 = r.to_save()
	for t in [["witch just beaten", 20, 20, 25, false, 23], ["long ago", 22, 17, 27, false, 23], ["called in her wave, she got away", 20, 20, 23, true, 26], ["she comes first", 21, 15, 22, false, 25]]:
		r.elves.clear(); r.queue = []; r.last_stand = 0; r.bosses = 3; r.wave = t[1]; r.last_boss = t[2]; r.boss_due = t[3]; r.boss_back = t[4]; r.next_for = 0; r._plan_wave(); r.timer = 77.0; r.call_last_assault(); m.keep_level = 4
		var came = []; var seen = r.king_wave()
		while r.last_stand == 1 and r.wave < 40:
			r._plan_wave(); r.start_wave(); var who = r.queue.filter(func(k): return k == "king" or Raid.BOSSES.has(k))
			if who: came.append([r.wave, who[0]])
			r.queue = []
			if who and who[0] == "king": r.last_stand = 2
			elif who: r._boss_falls(Elf.new(who[0]))
		ck("%s: %s" % [t[0], came], seen == t[5] and came[-1] == [t[5], "king"] and range(1, came.size()).all(func(k): return came[k][0] - came[k - 1][0] >= 3) and t[5] - t[2] >= 3 and r.boss_due - t[5] >= 3 and (r.wave == t[1] + 1 or r.timer == 77.0))
	r.drops.clear(); m.keep_level = 1; r.restore(now0); r.elves.clear(); r.queue = []
	# who gets away comes back
	r.wave = 10; var g = Elf.new("bulwark"); g.s = r.length; g.siege = 99.0; r.elves = [g] as Array[Elf]; r._run_wave(0.01)
	ck("got away: again in wave 13", r.bosses == 0 and r.boss_due == 13 and r.boss_of(12) == "" and r.boss_of(13) == "bulwark" and r._choose_theme(13) == "assault" and r.drops.is_empty())
	ck("great assaults wait as well", range(11, 26).filter(func(k): return k == r.assault_after(k - 1)) == [13, 18, 23] and r.assault_after(10) == 13 and r.assault_after(13) == 18)
	beat("bulwark"); m.hud._refresh_build_row()
	ck("iron pick, rider in wave 18", m.depth() == 1 and m.can_order_pick(1) and not m.can_order_pick(2) and r.boss_due == 18 and r.next_boss() == "rider" and r.drops.size() == 1)
	ck("granite buildings shown, the rest not", vis().has("steelworks") and vis().has("steam") and not vis().has("blast") and not vis().has("powder") and m.hud.tree.traps_y > y0)
	print(m.hud.flash_text)
	for d in m.dwarves: d.tier = 1
	beat("rider"); m.hud._refresh_build_row(); ck("steel pick, witch in wave 23", m.can_order_pick(2) and r.boss_due == 23 and hidden.all(func(k): return vis().has(k)))
	for d in m.dwarves: d.tier = 2
	ck("crystal not yet", not m.can_order_pick(3)); beat("witch"); ck("crystal pick", m.can_order_pick(3) and m.depth() == 3)
	m.hud._refresh_build_row(); m.hud._refresh_defence(); beat("bulwark"); ck("goes on without plans", m.depth() == 3 and r.drops.size() == 3 and r.next_boss() == "rider")
	m.hud._refresh_build_row(); m.hud._refresh_defence()
	# rider
	r.elves.clear(); r.queue = ["scout"]; r.wave = 10
	var flat = 40.0
	while r.on_wall(flat) or not r._under_sky(flat) or absf(r.at(flat + 1.7).y - r.at(flat - 1.7).y) > 1.0: flat += 0.25
	var e = Elf.new("rider"); e.s = flat; r.elves.append(e); var full = e.hp; r._fly(e, 0.01)
	ck("in the air", e.aloft() and r.spot(e).y < r.at(flat).y - 2.0)
	ck("traps on the path wait", not r._elf_below(trap("roller", flat + 5.0), 9.0) and not r._elf_below(trap("spout", flat + 3.0), 6.0))
	r._run_trapdoor(trap("trapdoor", flat)); r.pools.append({"from": flat + 3, "to": flat - 3, "t": 5.0, "fire": true, "by": null}); r._run_pitch(0.5); r._blow_up(trap("blast", flat)); var st = trap("steam", flat); r._run_steam(st, 0.1); st.reload = 10.5; r._run_steam(st, 0.1)
	r.rocks.append({"s": flat + 1.0, "from": flat + 3.0, "v": 9.0, "wait": 0.0, "hits": [], "size": 2.1, "spin": 0.0, "big": true, "power": 1.0, "by": null}); for k in 9: r._move_rocks(0.05)
	ck("nothing from the path hits", e.hp == full and e.pit == 0.0); r.pools.clear(); r.rocks.clear()
	ck("bolts and lightning do", r.target(trap("thrower", flat + 2.0)) == e and r.smite_error(e) == "" and r._hit(e, 5.0, "", trap("thrower", flat)) and e.hp == full - 5.0)
	e.turn_t = 0.0; r._fly(e, 0.1); ck("does not land far from all traps", not r.trap_near(r.at(flat)) and not e.resting)
	var close = trap("blast", flat); close.exit = r.at(flat); m.world.buildings.append(close); r._fly(e, 0.1); m.world.buildings.erase(close); for k in 20: r._fly(e, 0.05)
	ck("lands", e.resting and e.high == 0.0); r._blow_up(trap("blast", flat)); ck("then a blast hits", e.hp < full - 5.0)
	var at0 = e.s; r._run_wave(0.1); ck("rests on the spot", e.s == at0); e.turn_t = 0.0; for k in 20: r._fly(e, 0.05)
	ck("takes off", e.aloft() and not e.resting); e.s = r.length; for k in 40: r._fly(e, 0.05)
	ck("comes down at the gate", not e.aloft())
	e.s = flat; e.high = 2.0; e.turn_t = 3.0; e.resting = true
	# witch
	r.elves.erase(e); w.buildings.clear()
	var a = trap("rockfall", flat + 6.0); var b = trap("thrower", flat + 10.0); var c = trap("roller", flat + 40.0); a.rect = Rect2i(h.position.x + 3, h.end.y - 2, 2, 2); b.rect = a.rect; c.rect = a.rect
	w.buildings.append_array([a, b, c]); var q = Elf.new("witch"); q.s = flat; r.elves.append(q)
	r._grow_roots(q, 0.1); ck("nearest trap first, she stands still", a.vines != null and b.vines == null and q.cast > 0.0); at0 = q.s; r._run_wave(0.1); ck("casts", q.s == at0)
	r._grow_roots(q, 5.0); ck("takes her time", b.vines == null); r._grow_roots(q, 2.0); r._grow_roots(q, 9.0); ck("then the next, not the far one", b.vines != null and c.vines == null)
	a.reload = 0.0; r.set_process(false); r._process(0.01); ck("overgrown trap is still", a.ammo == 50 and r.rocks.is_empty()); r.shoot(b); ck("no bolt either", b.ammo == 50)
	r.elves.append(e); SaveGame.write(m, "user://t_b2.dat"); var d = SaveGame.read("user://t_b2.dat"); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://t_b2.dat"))
	# dwarves chop
	r.elves.clear(); r.queue = []; r.timer = 1e6; for x in m.dwarves: x.meal_t = 1e6; x.fare = 2
	for x in range(a.rect.position.x, a.rect.end.x): w.occupied[Vector2i(x, h.end.y - 1)] = a
	var secs := 0.0
	while (a.vines or b.vines) and secs < 60.0: m._update_colony(0.05); secs += 0.05; for x in m.dwarves: x._process(0.05)
	ck("dwarves chop them free (%.0f s)" % secs, a.vines == null and b.vines == null)
	# saved
	load("res://src/main.gd").next_start = {"load": d}; var m2 = load("res://scenes/main.tscn").instantiate(); root.add_child(m2); var r2 = m2.raid
	print("way ", [r2.bosses, r.bosses, r2.boss_due, r.boss_due, m2.world.buildings.map(func(b): return [b.type, b.vines]), r2.elves.map(func(x): return [x.kind, x.high, x.resting]), m2.depth()])
	ck("saved", r2.bosses == r.bosses and r2.boss_due == r.boss_due and m2.world.buildings[0].vines != null and m2.world.buildings[2].vines == null and r2.elves[2].high == 2.0 and r2.elves[2].resting and m2.depth() == 3)
	# old saves
	d["raid"].erase("bosses"); d["raid"]["wave"] = 10; for x in d["dwarves"]: x["tier"] = 0
	d["world"]["buildings"] = []; for x in d["dwarves"]: x["home"] = -1
	for t: Array in [[0, 0, "bulwark"], [1, 1, "rider"], [2, 2, "witch"], [3, 3, "rider"]]:
		d["dwarves"][0]["tier"] = t[0]; d["pick_queue"] = []
		load("res://src/main.gd").next_start = {"load": d.duplicate(true)}; var m3 = load("res://scenes/main.tscn").instantiate(); root.add_child(m3)
		ck("old save with pick %d: next is the %s" % [t[0], t[2]], m3.depth() == t[1] and m3.raid.next_boss() == t[2] and m3.raid.boss_due == 15); m3.free()
	return true
