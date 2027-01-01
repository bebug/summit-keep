extends SceneTree
const Main2 := preload("res://src/main.gd")
var m; var n := 0
func ck(name, ok): print(("ok   " if ok else "FAIL ") + name)
func _initialize():
	seed(5); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func step(secs, dt := 0.05):
	for k in int(secs/dt):
		m._update_colony(dt); m.raid._process(dt)
		for d in m.dwarves: d._process(dt)
func dig_box(r):
	for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x):
		if m.world.get_c(x,y) >= 2 and m.world.get_c(x,y) <= 6: m.world.dig(x,y)
func diggable(r):
	for y in range(r.position.y, r.end.y+1): for x in range(r.position.x, r.end.x):
		var t = m.world.get_c(x,y)
		if t < 2 or t > 6: return false
	return true
func _process(_d):
	n += 1
	if n < 3: return false
	m.set_process(false); m.raid.set_process(false)
	var w = m.world; var R = m.raid
	print("path length ", R.length, " gate ", R.at(R.length))
	# where can traps stand?
	var spots := {"rockfall": [], "thrower": []}
	for y in range(8, 135): for x in range(4, 190):
		var r := Rect2i(x,y,2,2)
		if not diggable(r): continue
		for t in spots: if R.trap_error(t, r) == "": spots[t].append([R.trap_exit(r)["s"], r])
	for t in spots:
		spots[t].sort_custom(func(a,b): return a[0] < b[0]); var bins := {}
		for q in spots[t]: var k = int(q[0]/20)*20; bins[k] = bins.get(k,0)+1
		print(t, " spots ", spots[t].size(), " by way ", bins)
	# rockfall near the top
	var L = w.hall.position.x; var fy = w.hall.end.y-1
	dig_box(Rect2i(L-16, fy-1+2, 17, 2)); dig_box(Rect2i(L-3, fy, 5, 3))
	var best = null
	for q in spots["rockfall"]: if q[1].position.y == fy+1: best = q; break
	print("chosen ", best); 
	m.res.stone = 60; m.res.iron = 10; m.res.coal = 10
	var rr = best[1]; m.build_type = "rockfall"; m.hover = rr.position + Vector2i(1,1); ck("rockfall allowed: "+m.build_error(m.ghost_rect()), m.try_build())
	m.hover = Vector2i(L+5, fy); ck("not in the hall", m.build_error(m.ghost_rect()) == "Must touch the outer crust beside the path")
	step(60); var tr = w.buildings[0]; ck("built and filled by dwarves: %d" % tr.ammo, tr.built and tr.ammo >= 9)
	ck("stone was taken from the storage: %d" % m.res.stone, m.res.stone + tr.ammo <= 60-15)
	R.timer = 10.0; step(9); ck("crew at the rockfall", tr.worker != null and R.manned(tr)); R.timer = 5000.0
	# one elf
	for k in 4: var e = Elf.new("scout"); e.s = tr.exit_s - 6.0 - k; R.elves.append(e)
	step(0.1); ck("rocks fall", R.rocks.size() == 5 and true); step(4); print("  hp left ", R.elves.map(func(e): return e.hp)); ck("elves hit", R.elves.size() < 4 or R.elves.any(func(e): return e.hp < 20))
	R.elves.clear()
	# thrower
	var tb = null
	for q in spots["thrower"]: if q[1].position.y in [fy+1,fy+2,fy+3,fy+4] and not q[1].grow(1).intersects(rr): tb = q[1]; break
	if tb == null: tb = Rect2i(rr.position + Vector2i(2,0), Vector2i(2,2))
	print("tb ",tb); dig_box(Rect2i(tb.position, Vector2i(L+2-tb.position.x, 2))); dig_box(Rect2i(L, fy, 2, 8)); m.build_type = "thrower"; m.res.iron = 10; m.hover = tb.position + Vector2i(1,1); ck("thrower: "+m.build_error(m.ghost_rect()), m.try_build()); var th = w.buildings[-1]
	step(40); R.timer = 5000.0; m.assign_worker(th); ck("crew free in calm", th.worker and not th.worker.at_post()); m.res.bolts = 20; step(40); ck("bolts delivered: %d" % th.ammo, th.ammo >= 16 and m.res.bolts == 20 - th.ammo)
	R.timer = 10.0; step(9); ck("crew at the thrower before the wave", th.worker.at_post() and th.worker.cellp == th.work_spot()); R.timer = 5000.0; var e2 = Elf.new("scout"); e2.s = th.exit_s - 7.0; R.elves.append(e2); var a0 = th.ammo; tr.ammo = 0; tr.reload = 99; print("  exit ", th.exit, th.exit_s, " who ", th.worker.cellp if th.worker else null, " spot ", th.work_spot()); for k in 16: step(0.5); print("   s ", snappedf(e2.s,0.1), " sees ", R.target(th) != null, " st ", th.worker.state if th.worker else null, " ammo ", th.ammo)
	step(0.1); ck("bolt thrower kills a scout", R.elves.is_empty() and th.ammo < a0); print("  used ", a0-th.ammo)
	# forge
	m.build_type = "forge"; m.res.stone = 60; m.hover = Vector2i(L+8, fy); ck("forge: "+m.build_error(m.ghost_rect()), m.try_build()); var f = w.buildings[-1]; step(40); m.assign_worker(f); m.res.bolts = 0; m.res.iron = 3; m.res.coal = 3
	ck("bolts on by default", f.bolts_on); f.bolts_on = false; step(20); ck("no bolts while off", m.res.iron == 3); f.bolts_on = true; step(75); print("  bolts ", m.res.bolts, " in traps ", th.ammo, " iron ", m.res.iron); ck("forge makes bolts", m.res.iron < 3 and m.res.bolts + th.ammo > 10)
	# keep
	R.keep_hp = 50; m.res.stone = 10; m.order_repair(); step(30); ck("repair", R.keep_hp == 75 and w.keep_site == null)
	# save
	R.wave = 3; R.start_wave(); step(6); SaveGame.write(m, "user://t_def.dat"); var d = SaveGame.read("user://t_def.dat"); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://t_def.dat"))
	Main2.next_start = {"load": d}; var m2 = load("res://scenes/main.tscn").instantiate(); root.add_child(m2)
	ck("raid saved", m2.raid.wave == 4 and m2.raid.elves.size() == R.elves.size() and m2.raid.queue == R.queue and m2.world.buildings[0].exit_s == tr.exit_s and m2.world.buildings[0].ammo == tr.ammo)
	d.erase("raid"); d.erase("keep_type"); d["res"].erase("bolts"); for b in d["world"]["buildings"]: b.erase("ammo"); b.erase("bolts_on")
	Main2.next_start = {"load": d}; var m3 = load("res://scenes/main.tscn").instantiate(); root.add_child(m3); ck("old save still loads", m3.raid.wave == 0 and m3.res.bolts == 0 and m3.dwarves.size() == m.dwarves.size())
	# defeat
	R.hurt_keep(999); ck("defeat", m.menu.visible and m.menu.title.text == "The keep has fallen" and not m.playing)
	print("waves: ", range(1,9).map(func(k): var a = Raid.wave_kinds(k); return [a.count("scout"), a.count("warrior")]))
	return true
