extends SceneTree
var m
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
var entered := 0
func step(s): for k in int(s / 0.05):
	m._process(0.05)
	for d in m.dwarves:
		var was = m.world.is_soaked(d.cellp); var bc = d.cellp; var bs = [d.state, d.job, d.errand, d.step_ready, d.path.slice(0, 2)]; if d.path.size() and m.world.may_step(d.cellp, d.path[0]): d.set_meta("ok", d.path[0])
		d._process(0.05)
		if not was and m.world.is_soaked(d.cellp) and d.state != 3 and bs[0] != 3: entered += 1; print("   in: ", bc, " -> ", d.cellp, " ", bs, " depth ", m.world.depth(d.cellp), " was dry when stepping ", d.get_meta("ok", null) == d.cellp)
func _initialize(): seed(5); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func op(x, y, a, b):
	for j in range(y, y + b): for i in range(x, x + a): if m.world.get_c(i, j) != 7: m.world._open(Vector2i(i, j))
func _process(_d):
	var w = m.world; m.raid.timer = 1e6; m.set_process(false); m.raid.set_process(false); for d in m.dwarves: d.set_process(false); d.meal_t = 1e6
	var L = w.hall.position.x; var y = w.hall.end.y
	op(L + 5, y, 1, 9); op(L - 3, y + 6, 16, 3)          # lower gallery
	op(L + 11, y, 1, 6)                                    # second way down
	var b = w.place("storage", Rect2i(L - 2, y + 7, 3, 2)); b.built = true
	var k = w.place("kitchen", Rect2i(L + 8, y + 7, 3, 2)); k.built = true; m.assign_worker(k); m.res.food = 60; m.res.coal = 60; m.res.stone = 20
	step(30); ck("cook works below", k.worker.cellp == k.work_spot())
	for q in 3: m.dwarves[q].path.clear(); m.dwarves[q]._release(); m.dwarves[q].state = 0; m.dwarves[q].cellp = Vector2i(L + 2 + q, y + 8); m.dwarves[q].position = m.dwarves[q]._cell_pos(m.dwarves[q].cellp)
	w.cell[w.idx(L+13,y+8)] = 2; w.cell[w.idx(L+13,y+7)] = 2; w.set_mark(L + 13, y + 8, true); w.set_mark(L + 13, y + 7, true)
	for x in range(L - 3, L + 13): w.water[w.idx(x, y + 8)] = 1.0; w.water[w.idx(x, y + 7)] = 0.3
	step(1); entered = 0; step(14)
	var inw = m.dwarves.filter(func(d): return w.is_soaked(d.cellp))
	ck("all out of the water after 15 s (%d left) %s" % [inw.size(), inw.map(func(d): return [d.cellp - Vector2i(L, y), d.state, d.errand])], inw.is_empty())
	ck("cook has left, workplace is flooded", m.flooded(k) and not w.is_soaked(k.worker.cellp)); print("   ", m._building_info(k).replace("\n", " | "))
	entered = 0; step(60); ck("nobody goes back in for a minute (%d), still wet: %s" % [entered, m.flooded(k)], entered == 0 and m.flooded(k)); pass
	ck("others keep walking about", m.dwarves.all(func(d): return w.get_c(d.cellp.x, d.cellp.y) == 7))
	var t = 0; while not w.soaked.is_empty() and t < 400: step(5); t += 5
	ck("dry after %d s" % (t + 75), w.soaked.is_empty()); step(60); print("   marks ", w.marked.keys().map(func(i): return [w.cell[i], World.PICK_TIER[w.cell[i]], m.pick_tier]), " cook at ", k.worker.cellp - k.work_spot(), " stock ", k.stock, " out ", k.out, " supplier ", k.supplier, " res ", m.res.food, " ", m.res.coal, " state ", k.worker.state, " pack ", k.worker.pack, " post ", k.worker.at_post()); ck("back at work, order done, %d meals" % m.res.meals, w.marked.is_empty() and k.worker.cellp == k.work_spot()); ck("never entered (%d)" % entered, entered == 0)
	# a pool in the way of one of two shafts
	w.water[w.idx(L + 6, y + 8)] = 1.0; w._soak(); var d = m.dwarves[1]; d._release(); d.path.clear(); d.state = 0; d.cellp = Vector2i(L + 4, y + 8); d.position = d._cell_pos(d.cellp)
	var there = Vector2i(L + 7, y + 8); ck("finds a way round over the shafts", d._go(there) and not d.path.has(Vector2i(L + 6, y + 8)) and d.path[-1] == there)
	for q in range(6, 9): w.water[w.idx(L + 6, y + q)] = 1.0
	w._soak(); w.fit_version += 1; d.path.clear(); d.state = 0; ck("way round goes through the hall", d._go(there) and d.path.any(func(c): return c.y < y))
	for q in 9: w.water[w.idx(L + 11, y + q)] = 1.0
	w._soak(); d.path.clear(); d.state = 0; ck("no dry way, no walk", not d._go(there))
	return true
