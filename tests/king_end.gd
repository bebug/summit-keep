extends SceneTree
var m; var n := 0; var e; var t := 0.0; var most := 0.0; var strokes := 0; var last := 0; var gap := 99.0; var lt := -9.0; var first := -1.0; var wet0; var ph := 0; var hp1 := 0.0; var am := 0; var over := false; var was := 0.0; var had := []; var at0 := 0; var keepb := 0; var aim; var stone; var blows := 0; var every := true
func ck(x, ok): print("ok   " if ok else "FAIL ", x)
func traps(): return m.world.buildings.filter(func(b): return b.built and b.exit_s >= 0.0)
func _initialize():
	seed(3); load("res://src/main.gd").next_start = {"load": SaveGame.read(OS.get_cmdline_user_args()[0])}
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func _process(dt) -> bool:
	n += 1; var r = m.raid
	if n == 3:
		m.menu.visible = false; r.elves.clear(); r.queue = []; m.keep_level = 4; r.call_last_assault(); r.start_wave(); r.spawn_t = 9999.0; r.wave = 11; r.keep_hp = 5000.0
		ck("no storm before", not r.storming()); ck("others wait", r.queue.size() > 20)
		e = Elf.new("king"); var s = r.length - 14.0
		while not r.on_wall(s): s -= 0.25
		e.s = s; r.elves.append(e)
		for k in 30: var o = Elf.new(["warrior", "captain", "scout", "druid"][k % 4], 50.0); o.s = r.length - 26.0 + k * 0.7; r.elves.append(o)
		r.elves[5].pit = 2.0; e.pit = 1.0; e.hp = 0.0
	if n == 4:
		ck("kneels instead of falling, on firm ground, out of the pit", r.elves.has(e) and e.fury == 1 and not r.on_wall(e.s) and e.pit == 0.0)
		ck("nobody follows", r.queue.is_empty()); ck("storm", r.storming()); print("  ", m.hud.flash_text)
		var h = e.hp; r._hit(e, 500.0, "storm"); r._burn(e, 500.0, "fire"); r._lightning(e, 100.0, 0.5)
		ck("nothing hurts him", e.hp == h); ck("no lightning for gold: " + r.smite_error(e), r.smite_error(e).contains("knees"))
		var b = m.world.buildings.filter(func(x): return x.exit_s >= 0.0)[0]; var old = b.exit_s; b.exit_s = e.s + 1.0; var keepers = r.elves; r.elves = [e] as Array[Elf]
		ck("traps save their ammunition", not r._elf_below(b, 9.0) and r.target(b) == null); b.exit_s = old; r.elves = keepers
	if n > 4 and ph == 0:
		t += dt; most = maxf(most, m.storm.dark)
		if n == 60: SaveGame.write(m, "user://t_k2.dat"); var d = SaveGame.read("user://t_k2.dat"); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://t_k2.dat")); var a = d.raid.elves.filter(func(x): return x[0] == "king")[0]; ck("saved on his knees", a[10] == 1 and a[11] > 0.5)
		if m.storm.strokes.size() > last or (m.storm.flash == 1.0 and t - lt > 0.2):
			if first < 0.0: first = t
			else: gap = minf(gap, t - lt)
			lt = t; strokes += 1
		last = m.storm.strokes.size()
		if e.rise > 0.0 and am == 0: am = 1; ck("all others gone after %.1f s, %d strokes, shortest gap %.2f" % [t, strokes, gap], r.elves.size() == 1 and strokes <= 9 and gap > 0.4 and t < 9.0); ck("sky is dark", most == 1.0)
		if e.fury == 2: ph = 1; hp1 = e.hp; ck("up after %.1f s with 30%% of his health" % t, absf(e.hp / e.max_hp - 0.3) < 0.02 and r.elves.size() == 1); last = n; lt = e.s; e.cast = 0.0
	if ph == 1:
		if not over and n == last + 60: r._hit(e, 10.0); ck("nothing hurts him before the first blow", is_equal_approx(e.hp, hp1) and r.smite_error(e).begins_with("The lightning obeys")); had = traps()
		if not over and n == last + 115: ck("strikes at once and takes a trap", traps().size() == had.size() - 1); lt = e.s
		if not over and n == last + 235: ck("runs: %.1f cells in 2 s" % (e.s - lt), e.s > lt + 1.2)
		if not over and n == last + 236: r._hit(e, 10.0); ck("can be hurt again", e.hp < hp1); ck("still storms, still one wave", r.storming() and not r.calm())
		if not over and n == last + 240: r.guards.clear(); r.guards.assign([]); e.hp = 1e5; e.max_hp = 1e5
		if n > last + 245 and not over:
			if e.cast > 0.0 and was <= 0.0:
				had = traps(); at0 = n; keepb = m.world.buildings.filter(func(b): return b.exit_s < 0.0).size(); aim = r.ground(e.s + 2.2)
				if had.size() > 0: had.sort_custom(func(a, b): return a.exit.distance_to(aim) < b.exit.distance_to(aim)); had[0].level = 3; m.selected = had[0]
				stone = m.res["stone"]
			was = e.cast
			if at0 > 0 and n == at0 + 85:
				blows += 1; var now = traps()
				if blows == 1: ck("a blow costs the nearest trap: " + had[0].type, now.size() == had.size() - 1 and not now.has(had[0]) and m.selected == null and not m.world.occupied.values().has(had[0]))
				if blows == 1: ck("no other building", m.world.buildings.filter(func(b): return b.exit_s < 0.0).size() == keepb); ck("nobody works there any more", m.dwarves.all(func(d): return d.home != had[0] and d.site != had[0] and d.supply != had[0]))
				if blows > 1 and had.size() > 0: every = every and now.size() == had.size() - 1
			if at0 > 0 and n == at0 + 900:  # he would have struck again long ago
				ck("one trap per blow, %d blows, and none without a trap close by" % blows, every and not r.trap_near(r.at(e.s))); over = true; last = n - 130; e.hp = 0.0; r.queue = []
			if not over: return false
		if over and n == last + 140: ck("time to see him fall", r.last_stand == 2 and not m.menu.visible and m.win_t > 6.0 and m.fireworks.left > 20.0); m.win_t = 3.0
		if over and n == last + 340: ck("second defeat is the end, mountain won", r.elves.is_empty() and r.last_stand == 2 and m.menu.visible and not r.storming()); return true
	if n > 6500: print("FAIL time ph ", ph, " elves ", r.elves.size()); return true
	return false
