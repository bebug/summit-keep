extends SceneTree
var m
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func step(s): for k in int(s / 0.05):
	m._process(0.05); m.raid._process(0.05)
	for d in m.dwarves: d._process(0.05)
func _initialize(): seed(5); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func op(x, y, a, b):
	for j in range(y, y + b): for i in range(x, x + a): if m.world.get_c(i, j) != 7: m.world._open(Vector2i(i, j))
func quiet(): m.set_process(false); m.raid.set_process(false); m.raid.timer = 1e7; for d in m.dwarves: d.set_process(false); d.meal_t = 1e7
func fill(n): for k in m.res: m.res[k] = n
func _process(_d):
	ck("numbers", [0,7,999,1000,1234,15600,999499,1e6,2.5e9,1.2e12,3e15].map(Num.short) == ["0","7","999","1k","1.2k","15.6k","999k","1M","2.5B","1.2T","3Qa"]); print(Num.short(999.6), " ", Num.short(99960), " ", Num.short(1e40), " ", Num.short(999999))
	ck("times", range(1,13).map(Num.times) == [1,2,3,4,5,6,7,8,11,15,20,27])
	var w = m.world; quiet(); var L = w.hall.position.x; var y = w.hall.end.y
	op(L + 5, y, 1, 6); op(L - 4, y + 4, 22, 2); for x in range(L-4,L+18): w.vein[w.idx(x,y+5)] = 1
	var pl = func(t, x): var z = Building.TYPES[t].size; op(x,y+6-z.y,z.x,z.y); var b = w.place(t, Rect2i(x, y+6-z.y, z.x, z.y)); b.built = true; return b
	var st = pl.call("storage", L-4); var mi = pl.call("mine", L-1); var sm = pl.call("smelter", L+7); var br = pl.call("brewery", L+10); var ho = pl.call("house", L+13)
	ck("house has no levels", not ho.can_upgrade())
	fill(0); ck("needs goods", not m.upgrade(st))
	m.res.stone = 100; var c0 = Building.upgrade_cost("storage", 1); ck("price %s" % [c0], c0 == {"stone": 30})
	ck("paid", m.upgrade(st) and m.res.stone == 70 and st.level == 1 and st.works != null); step(30); ck("done by a dwarf, cap %d" % m.cap(), st.level == 2 and st.works == null and m.cap() == 60 + 96)
	# several at once, saved and loaded
	fill(100); m.upgrade(br); m.upgrade(br); ck("two ordered", br.ordered == 2); var sv = Building.from_save(br.to_save()); ck("saved upgrade", sv.ordered == 2 and sv.works != null and sv.works.target == sv)
	step(60); ck("level 3 brewery, carry %d" % m.carry(), br.level == 3 and br.ordered == 0 and m.carry() == 3)
	# mine never empty, output grows
	fill(0); mi.level = 5; m.assign_worker(mi); st.level = 14; var t0 = m.clock; step(600); ck("mine 5 dug %d in 10 min, vein still there" % m.res.coal, m.res.coal > 250 and w.vein_in(mi.rect).cells > 0 and mi.worker != null)
	# recipe at high level
	m.release_worker(mi); fill(3000); sm.level = 10; sm.make = 0; br.level = 10; m.assign_worker(sm); var i0 = m.res.iron; step(120); ck("smelter 10: %d iron, %d ore used, carry %d" % [m.res.iron - i0, 3000 - m.res.iron_ore, m.carry()], m.res.iron - i0 > 200)
	var used = 3000 - m.res.iron_ore; ck("books balance", used == 2 * (m.res.iron - i0 + sm.stock + sm.out.get("iron", 0) + 0) or used >= 2 * (m.res.iron - i0))
	# demolish gives half back
	fill(0); var back = 0; st.level = 3; m.demolish(st); ck("refund %d" % m.res.stone, m.res.stone == 5 + 15 + 22)
	# traps
	var raid = m.raid; var found = {}
	for t in ["thrower", "blast", "prism", "rockfall", "roller", "trapdoor", "spout"]:
		for yy in range(8, 125):
			for x in range(4, w.peak_x): if not found.has(t) and w.get_c(x,yy) >= 2 and w.get_c(x,yy) < 7 and w.get_c(x+1,yy+1) >= 2 and w.get_c(x+1,yy+1) < 7 and not found.values().any(func(b): return b.rect.grow(1).intersects(Rect2i(x,yy,2,2))) and raid.trap_error(t, Rect2i(x,yy,2,2)) == "":
				op(x,yy,2,2); var b = w.place(t, Rect2i(x,yy,2,2)); b.built = true; raid.set_exit(b); found[t] = b; if t in Building.CREWED: man(b)
	ck("all traps placed %d" % found.size(), found.size() == 7)
	for lv in [1, 12]:
		var ln = []
		for t in found:
			var b = found[t]; b.level = lv; b.dealt = 0.0; b.reload = 0.0; b.ammo = 1 if t == "trapdoor" else b.ammo_cap(); raid.elves.clear(); raid.queue = ["scout"]; raid.pools.clear(); raid.rocks.clear(); raid.bolts.clear(); raid.spawn_t = 1e9; raid.archers = range(raid.archer_count()).map(func(_k): return {"t": 1e9, "aim": 0.0}); raid.wave = 1
			var e = Elf.new("warrior", 1e6); e.s = b.exit_s - (0.0 if t in ["trapdoor","blast"] else 3.0); raid.elves.append(e); var a0 = b.ammo
			for q in found.values(): if q != b: q.ammo = 0
			for k in 120:
				if t == "thrower" and k % 22 == 0: raid.shoot(b)
				raid._process(0.05)
				if t == "spout" and raid.pools.size() and not raid.pools[0].fire: raid._light(raid.at(e.s), 5.0)
			ln.append("%s %s (-%d)" % [t, Num.short(b.dealt), a0-b.ammo]); if b.dealt <= 0 or absf(b.dealt - (e.max_hp - e.hp)) > e.max_hp * 1e-6 + 12: print("FAIL dealt ", t, " ", b.dealt, " vs ", e.max_hp - e.hp)
		print("  level ", lv, ": ", ", ".join(ln))
	print(m._building_info(found.thrower).replace("\n", " | "))
	# save with pools
	raid.pools = [{"from": 5.0, "to": 2.0, "t": 3.0, "fire": true, "power": 2.0, "by": found.spout}]
	var d = raid.to_save(); ck("pool saved by number", d.pools[0].by == w.buildings.find(found.spout) and raid.pools[0].by == found.spout)
	raid.elves.clear(); raid.queue.clear(); raid.guards.clear(); raid.restore(d); ck("pool back", raid.pools[0].by == found.spout)
	# keep
	raid.elves.clear(); m.keep_level = 4; fill(5000); raid.keep_hp = 250.0; m.reinforce(); step(60); ck("reinforced %d hp %s" % [raid.rank, raid.max_hp()], raid.rank == 1 and is_equal_approx(raid.max_hp(), 350) and is_equal_approx(raid.keep_hp, 350))
	ck("early elves twice as hardy, later ones as ever", Raid.hardiness(1) == 2.0 and Raid.hardiness(10) == 2.0 and Raid.hardiness(20) == 1.0 and Raid.hardiness(99) == 1.0)
	ck("no wave weaker than the one before", range(1, 40).all(func(n): return Raid.hardiness(n + 1) * Raid.toughness(n + 1) >= Raid.hardiness(n) * Raid.toughness(n)))
	raid.elves.clear(); raid.wave = 5; raid.queue = ["warrior"]; raid.spawn_t = 0.0; raid._run_wave(0.01); var early = raid.elves[0]
	ck("health %.0f, loot as before" % early.max_hp, is_equal_approx(early.max_hp, 120.0 * Raid.toughness(5)) and early.strength == Raid.toughness(5))
	var kept = raid.to_save()["elves"][0]; ck("strength is saved", kept[14] == early.strength and kept[3] == early.max_hp); raid.elves.clear()
	for n in [1, 5, 10, 15, 20, 30, 50, 100, 200, 300]: print("  wave %d: %d elves, warrior %s hp" % [n, Raid.wave_kinds(n).size(), Num.short(50 * Raid.toughness(n))])
	m.hud.refresh(m.res, "", ""); m.selected = found.prism; m.hud.refresh(m.res, "", ""); print(m.hud.up_btn.text.replace("\n", " | "), " // ", m.hud.up_btn.tooltip_text.replace("\n", " | "))
	return true

func man(b):
	var d = Dwarf.new(); d.world = m.world; d.game = m; d.cellp = b.work_spot(); d.fare = 2; b.worker = d
