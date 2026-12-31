extends SceneTree
var m; var n := 0
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize(): seed(5); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func op(x, y, a, b):
	for j in range(y, y + b): for i in range(x, x + a): if m.world.get_c(i, j) != 7: m.world._open(Vector2i(i, j))
func mk(t, x, y):
	var z = Building.TYPES[t].size; op(x, y - z.y, z.x, z.y); var b = m.world.place(t, Rect2i(x, y - z.y, z.x, z.y)); b.built = true; return b
var st; var cs; var sm; var fo; var vent
func _process(_d):
	n += 1; var w = m.world
	if n == 2:
		m.raid.timer = 1e6; m.set_speed(6.0)
		ck("two traps known at the start", Building.DEFENCE.filter(func(t): return m.knows(t)) == ["rockfall", "thrower"])
		for k in m.res: m.res[k] = 30
		m.build_type = "roller"; ck("others need a plan", m.build_error(Rect2i(100, 60, 2, 2)).begins_with("The plan"))
		ck("steel pick needs steel", Building.PICK_COST[2].has("steel") and not Building.PICK_COST[2].has("iron"))
		var hx = w.hall.position.x; var y = w.hall.end.y + 6
		op(hx + 3, w.hall.end.y, 1, 6); op(hx - 8, y - 2, 26, 2)
		sm = mk("copper_smelter", hx - 8, y); st = mk("steelworks", hx - 4, y); cs = mk("coppersmith", hx, y); fo = mk("forge", hx + 5, y); mk("storage", hx + 9, y); mk("storage", hx + 13, y)
		m.res.stone = 60
		for b in [sm, st, cs]: m.assign_worker(b)
		m.res.copper = 0; m.res.steel = 0; m.res.pipes = 0
	if n == 1500:
		print(m.res); ck("steel made", m.res.steel > 0); ck("copper made", m.res.copper + m.res.pipes > 0); ck("pipes made", m.res.pipes > 0); ck("wolfram used", m.res.wolfram < 30)
		m.pick_tier = 0; ck("no steel pick before the iron pick", not m.can_order_pick(2)); m.pick_tier = 1; m.res.steel = 0; ck("no steel, no steel pick", not m.can_order_pick(2)); m.res.steel = 9; m.raid.bosses = 2; ck("steel pick with steel", m.can_order_pick(2))
		# guards tell of halls: only those in reach
		ck("a hall is told of", m._hear_of_hall()); var k = w.pockets.find(w.pockets.filter(func(p): return p.kind == 3 and p.known)[0]); ck("in rock we can dig", w.pockets[k].tier <= 1)
		ck("only one at a time", not m._hear_of_hall())
		var i = w.idx(int(w.pocket_middle(k).x), int(w.pocket_middle(k).y)); ck("hall is shown", w.seen[i] == 1)
		m.break_pocket(k); ck("a plan is found", m.plans.size() == 1); print(m.plans, m.hud.flash_text)
		ck("plan fits the depth", Building.PLANS[m.plans[0]] <= w.pockets[k].tier)
		var keep = SaveGame.write(m, "user://test_plans.dat"); var d = SaveGame.read("user://test_plans.dat"); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_plans.dat"))
		ck("plans are saved", keep and d.plans == m.plans)
		for q in w.pockets.size(): if w.pockets[q].kind == 3: m.break_pocket(q)
		print(m.plans); ck("all plans in the halls", m.plans.size() == 6 and m.plans.all(func(t): return m.plans.count(t) == 1)); ck("nothing more to tell", not m._hear_of_hall())
		# steam vent
		for xx in range(w.peak_x - 8, 60, -1): for yy in range(8, 100):
			if vent == null and m.raid.trap_error("steam", Rect2i(xx,yy,2,2)) == "" and w.get_c(xx,yy) in range(2,7) and w.get_c(xx+1,yy+1) in range(2,7): op(xx,yy,2,2); vent = w.place("steam", Rect2i(xx,yy,2,2)); vent.built = true; m.raid.set_exit(vent); vent.ammo = 12; man(vent)
		m.set_speed(1.0); m.raid.wave = 7; m.raid.spawn_t = 1e6; m.raid.queue = ["scout"]
		for q in 3: var e = Elf.new("ironclad", 30.0); e.s = vent.exit_s - 1.5 + q * 0.3; m.raid.elves.append(e)
	if n == 1560: ck("vent blows", m.raid.steaming(vent) and vent.ammo <= 10)
	if n == 1800: print(vent.dealt, " ammo ", vent.ammo); ck("scalds through armour", vent.dealt > 30.0); ck("stops again", not m.raid.steaming(vent) or vent.ammo < 10)
	return n > 1800

func man(b):
	var d = Dwarf.new(); d.world = m.world; d.game = m; d.cellp = b.work_spot(); d.fare = 2; b.worker = d
