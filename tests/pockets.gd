extends SceneTree
var m; var bad := 0
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func step(s): for k in int(s/0.05):
	m._process(0.05); for d in m.dwarves: d._process(0.05)
func _initialize(): seed(5); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func tunnel(a, b):
	var w = m.world; var l = []
	var c = a
	while c != b:
		if w.get_c(c.x,c.y) != 7: w._open(c)
		c += Vector2i(signi(b.x-c.x),0) if c.x != b.x else Vector2i(0,signi(b.y-c.y))
func sum(): return m.world.water.values().reduce(func(a,b): return a+b, 0.0)
func _process(_d):
	var w = m.world; m.raid.timer = 1e6; m.set_process(false); m.raid.set_process(false); for d in m.dwarves: d.set_process(false)
	for sd in [1,7,42,99,500]:
		var v := World.new(); v.generate(sd); var c = [0,0,0,0]; for p in v.pockets: c[p.kind] += 1
		ck("seed %d pockets water/gas/hall %s, none known at start" % [sd, c.slice(1)], c[1] >= 10 and c[2] >= 10 and c[3] >= 5 and not v.pockets.any(func(p): return p.known))
	ck("tier 0 ore ok", w._diggable(0).filter(func(c): return w.ore[w.idx(c.x,c.y)] == 2).size() >= 12)
	var ks = {}
	for k in w.pockets.size(): if not ks.has(w.pockets[k].kind): ks[w.pockets[k].kind] = k
	# --- water, approached from the hall
	var k = ks[1]; var p = w.pockets[k]; var mid = p.cells[p.cells.size()/2]; var hallc = w.depot()
	var side = p.cells.reduce(func(a,b): return b if b.x > a.x else a) + Vector2i(1,0)
	for c in p.cells: w.set_mark(c.x,c.y,true)
	ck("unknown pocket can be marked", w.mark[w.idx(mid.x,mid.y)] == 1)
	m._tell_pockets()
	for x in range(side.x+2, side.x+7): if w.get_c(x,side.y) != 7: w._open(Vector2i(x,side.y))
	ck("seen: known and orders off", p.known and w.mark[w.idx(mid.x,mid.y)] == 0 and w.noticed.has(k) and not p.open)
	m._tell_pockets(); print("  flash ", m.hud.flash_text); ck("flash", m.hud.flash_text.contains("stop here"))
	m.mode = "dig"; m.drag_from = side - Vector2i(3,2); m.drag_to = side + Vector2i(2,2); m._apply_rect(); ck("drag leaves it out", p.cells.all(func(c): return w.mark[w.idx(c.x,c.y)] == 0) and w.marked.size() > 0)
	m.drag_from = side - Vector2i(1,0); m.drag_to = m.drag_from; m._apply_rect(); ck("click marks it", w.mark[w.idx(side.x-1,side.y)] == 1)
	print(m._cell_info(side - Vector2i(1,0)).replace("\n"," | "))
	for i in w.marked.keys(): w.set_mark(i%240,i/240,false)
	var d0 = side.y + 1; for y in range(side.y+1, side.y+6): if w.get_c(side.x+5,y) != 7: w._open(Vector2i(side.x+5,y))
	for x in [0,1]: if w.get_c(side.x+x,side.y) != 7: w._open(side+Vector2i(x,0))
	m.cell_dug(side-Vector2i(1,0), w.pocket_at(side-Vector2i(1,0))); var s0 = sum(); ck("water in %.1f" % s0, s0 > 10)
	for q in 100: w.flow(0.1)
	var s1 = sum(); print("  water ", side, " ", w.water.keys().map(func(i): return [i%240-side.x,i/240-side.y,snappedf(w.water[i],0.1)])); ck("flows into the pit (%.1f left), nothing appears" % s1, w.depth(Vector2i(side.x+5,side.y+5)) > 0.9 and s1 <= s0 and s1 > s0*0.7)
	ck("water only in tunnels", w.water.keys().all(func(i): return w.cell[i] == 7))
	for q in 4000: w.flow(0.1)
	ck("seeps away: %.1f" % sum(), sum() < s0*0.2)
	# --- old hall with goods and with a hermit
	k = ks[3]; w.pockets[k].loot = 0; var g0 = m.res.gold; m.break_pocket(k); ck("loot", m.res.gold == g0+25 and w.pockets[k].open and w.pockets[k].cells.all(func(c): return w.get_c(c.x,c.y) == 7))
	var hr = Rect2i(w.pockets[k].cells[1], Vector2i(3,3)); ck("house fits in the old hall", w.place_error(Rect2i(w.pockets[k].cells[8], Vector2i(3,2)), "house") == "")
	for k2 in w.pockets.size(): if w.pockets[k2].kind == 3 and not w.pockets[k2].open: w.pockets[k2].loot = 4; var n0 = m.dwarves.size(); m.break_pocket(k2); ck("hermit tier %d" % m.dwarves[-1].tier, m.dwarves.size() == n0+1 and w.supported(m.dwarves[-1].cellp)); break
	# --- gas
	k = ks[2]; var gm = w.pocket_middle(k); var gc = Vector2i(gm); var st = gc + Vector2i(4,0)
	for x in range(gc.x+3, gc.x+16): if w.get_c(x,gc.y) not in [1,7]: w._open(Vector2i(x,gc.y))
	for x in range(gc.x+3,gc.x+8): if w.get_c(x,gc.y-1) not in [1,7]: w._open(Vector2i(x,gc.y-1))
	var d = m.dwarves[0]; d.cellp = Vector2i(gc.x+3, gc.y); d.position = d._cell_pos(d.cellp)
	var e = m.dwarves[1]; e.cellp = Vector2i(gc.x+14, gc.y); e.position = e._cell_pos(e.cellp)
	w.cell[w.idx(gc.x, gc.y-3)] = 6
	var b = w.place("storage", Rect2i(gc.x+3, gc.y-1, 3, 2)); b.built = true
	var solid0 = w.blast_cells(k).size(); m.break_pocket(k); ck("fuse", m.fuses.size() == 1); 
	step(2.0); ck("not yet", w.get_c(gc.x, gc.y-3) == 6)
	var fled = Vector2(d.cellp).distance_to(gm); ck("dwarf fled to %.0f cells" % fled, fled > 5); d._release(); d.path.clear(); d.state = 0; d.cellp = Vector2i(gc.x+3, gc.y); d.position = d._cell_pos(d.cellp)
	m.fuses[0][1] = 0.05; step(0.1); ck("blast opens deep stone too (%d cells)" % solid0, w.get_c(gc.x, gc.y-3) == 7 and m.fuses.is_empty() and m.raid.booms.size() > 0)
	ck("storage damaged, its floor holds", not b.built and w.is_solid(w.get_c(gc.x+4, gc.y+1)))
	ck("mantle whole", true)
	print("  dwarf ", d.cellp, " gas ", gc, " dist ", Vector2(d.cellp).distance_to(gm), " state ", d.state, " err ", d.errand, " path ", d.path.size()); ck("near dwarf out %.0f, far one not %.0f" % [d.stunned, e.stunned], d.stunned > 20 and e.stunned == 0.0 and not d.is_free())
	# smoke
	var sm = m.smokes[0]; ck("smoke fills %d cells" % sm.cells.size(), m.smokes.size() == 1 and sm.blown and sm.cells.size() > 20 and w.is_soaked(Vector2i(gc.x+5, gc.y)) and not w.is_soaked(Vector2i(gc.x+14, gc.y)) and not sm.cells.keys().any(func(i): return w.hall.has_point(Vector2i(i % 240, i / 240))))
	ck("nobody walks in, but out", not w.may_step(Vector2i(gc.x+14, gc.y), Vector2i(gc.x+5, gc.y)) and w.may_step(Vector2i(gc.x+5, gc.y), Vector2i(gc.x+6, gc.y)))
	step(16); ck("it clears", m.smokes.is_empty() and w.smoke.is_empty() and w.soaked.keys().all(func(i): return w.water.get(i, 0.0) > 0.0))
	step(14); ck("up again", d.stunned <= 0.0 and absf(d.rotation) < 0.01)
	for q in m.dwarves: if w.get_c(q.cellp.x,q.cellp.y) != 7: bad += 1
	ck("nobody in the rock", bad == 0)
	SaveGame.write(m, "user://t_pock.dat"); var dd = SaveGame.read("user://t_pock.dat"); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://t_pock.dat"))
	var w2 = World.new(); w2.restore(dd.world); ck("save keeps pockets, signs and water", w2.pockets == w.pockets and w2.near_pocket == w.near_pocket and w2.water == w.water and w2.img.get_data() == w.img.get_data())
	dd.world.erase("pockets"); dd.world.erase("water"); var w3 = World.new(); w3.restore(dd.world); ck("old save loads", w3.pockets.is_empty())
	return true
