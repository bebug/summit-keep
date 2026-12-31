extends SceneTree
var m
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func traps(n):
	# trap chambers just behind the crust, joined to the hall by a level corridor
	var w = m.world; var h = w.hall; var out = []
	for y in range(h.end.y + 1, h.end.y + 60, 5):
		for x in range(3, w.peak_x):
			var r = Rect2i(x, y, 2, 2)
			if out.size() < n and range(4).all(func(k): return w.get_c(x + k % 2, y + k / 2) >= World.SOIL) and m.raid.trap_exit(r, "thrower")["s"] >= 0.0:
				for yy in range(y, y + 2): for xx in range(x, w.peak_x + 2): if w.get_c(xx, yy) >= World.SOIL and w.get_c(xx, yy) <= World.DEEP: w._open(Vector2i(xx, yy))
				var b = w.place("thrower", r); b.built = true; m.raid.set_exit(b); out.append(b); break
	for y in range(h.end.y, out[-1].rect.end.y): for x in [w.peak_x, w.peak_x + 1]: if w.get_c(x, y) >= World.SOIL and w.get_c(x, y) <= World.DEEP: w._open(Vector2i(x, y))
	return out
func _initialize(): seed(5); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func _process(_d):
	var w = m.world; var r = m.raid; m.set_process(false); r.set_process(false); for d in m.dwarves: d.set_process(false)
	var n = int(m.args.get("traps", "1"))
	ck("waves %s" % [range(1, 23).filter(func(k): return Raid.storms_at(k))], range(1, 23).filter(func(k): return Raid.storms_at(k)) == [6, 10, 14, 18, 22] and range(1, 99).all(func(k): return not (Raid.storms_at(k) and Raid.snows_at(k))))
	r.wave = 5; r.timer = 200.0; ck("near, but no rain yet", r.storm_near() and not r.storming()); m.wave_over(0); ck("told", "thunderstorm" in m.hud.flash_text)
	var bs = traps(n); ck("%d traps" % n, bs.size() == n)
	if m.args.has("drain"):  # a narrow shaft right behind every chamber, with a floor of wood
		for b in bs:
			for y in range(b.rect.end.y, b.rect.end.y + 9):
				var c = Vector2i(b.rect.end.x, y)
				if w.get_c(c.x, y) >= World.SOIL and w.get_c(c.x, y) <= World.DEEP: w._open(c)
			w.add_fit(Vector2i(b.rect.end.x, b.rect.end.y), World.BEAM)
	for k in 100: r._run_storm(0.05); w.flow(0.05)
	ck("dry before", w.water.is_empty() and not r.stormed); r.timer = 70.0
	var t0 = Time.get_ticks_msec()
	for q in 9:
		for k in 400: r._run_storm(0.05); w.flow(0.05)
		print("    %3d s: water %.1f, wet cells %d, dwarves avoid %d, flooded crews %d of %d" % [(q + 1) * 20, w.water.values().reduce(func(a, b): return a + b, 0.0), w.water.size(), w.soaked.size(), bs.filter(func(b): return m.flooded(b)).size(), n])
	print("    ms per second of rain: %.2f" % ((Time.get_ticks_msec() - t0) / 180.0))
	ck("it rained in", w.water.size() > 5)
	r.wave = 6; r.timer = 200.0; r._run_storm(0.05); ck("over", not r.stormed)
	var t = 0; while not w.soaked.is_empty() and t < 900: t += 1; for k in 20: w.flow(0.05)
	print("    dry again after %d s" % t)
	# lightning
	r.wave = 5; r.timer = 0.0; r.start_wave(); r.queue = []; var top = r.length - 6.0
	for k in 8: var e = Elf.new("scout" if k < 4 else "ironclad", Raid.toughness(6)); e.s = top - k * 5.0; r.elves.append(e)
	r._strike(); var hurt = r.elves.filter(func(e): return e.hp < e.max_hp); ck("one is struck", hurt.size() >= 1 and hurt[0].max_hp - hurt[0].hp > 15.0 and m.storm.strokes.size() == 1 and m.storm.flash == 1.0)
	var iron = 0; for k in 200: for e in r.elves: e.hp = e.max_hp
	for k in 300:
		for e in r.elves: e.hp = e.max_hp
		r._strike(); if r.elves[4].hp < r.elves[4].max_hp or r.elves[5].hp < r.elves[5].max_hp or r.elves[6].hp < r.elves[6].max_hp or r.elves[7].hp < r.elves[7].max_hp: iron += 1
	ck("iron draws it: %d of 300" % iron, iron > 190 and iron < 260)
	var caves = w.backdrop.keys(); var under = range(0, int(r.length)).filter(func(s): return w.backdrop.has(Vector2i((r.at(float(s)) - Vector2(0, 0.5)).floor())))
	ck("not in the cave (%d places)" % under.size(), under.all(func(s): return not r._under_sky(float(s))) and r._under_sky(top))
	r.elves.clear(); r._strike(); ck("nobody there", true)
	return true
