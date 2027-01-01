extends SceneTree
const Main2 := preload("res://src/main.gd")
var m; var n := 0
func ck(name, ok): print(("ok   " if ok else "FAIL ") + name)
func _initialize(): seed(6); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func run(secs):
	for k in int(secs/0.05): m.raid._process(0.05)
func elf(kind, s): var e := Elf.new(kind); e.pace = 1.0; e.s = s; m.raid.elves.append(e); return e
func trap(t, lo, hi):
	var w = m.world; var c := 0; var got = null
	for y in w.H-2: for x in w.peak_x:
		var r := Rect2i(x,y,2,2)
		if w.can_mark(x,y) and w.can_mark(x+1,y) and w.can_mark(x,y+1) and w.can_mark(x+1,y+1) and m.raid.trap_error(t, r) == "":
			c += 1; var s = m.raid.trap_exit(r,t)["s"]
			if got == null and s > lo and s < hi: got = r
	print("   places ", t, " ", c); ck("places for " + t, c > 20 and got != null)
	var b = Building.new(t, got); b.built = true; w.buildings.append(b); m.raid.set_exit(b); if b.type in Building.CREWED: man(b)
	return b
func clear(): m.raid.elves.clear(); m.raid.queue = ["scout"]; m.raid.spawn_t = 1e9; m.raid.pools.clear(); m.world.buildings.clear()
func _process(_d):
	n += 1
	if n < 3: return false
	m.set_process(false); var R = m.raid; R.set_process(false); var w = m.world; R.wave = 1; clear()
	# waves
	for k in range(1,14): var a = Raid.wave_kinds(k); print("   wave ", k, " ", Elf.KINDS.keys().map(func(q): return a.count(q)))
	ck("specials come late", not Raid.wave_kinds(4).has("druid") and Raid.wave_kinds(5).has("druid") and Raid.wave_kinds(6).has("dancer") and Raid.wave_kinds(7).has("ironclad"))
	# pitch slows and burns
	var sp = trap("spout", 200, 230); sp.ammo = 12; var a = elf("scout", sp.exit_s - 4.0); var b = elf("scout", 20.0); run(0.1)
	ck("pours", R.pools.size() == 1 and sp.ammo == 9); var s0 = a.s; run(1.0); var slow = a.s - s0; var s1 = b.s; run(1.0); print("   slow %.2f normal %.2f" % [slow, b.s - s1]); ck("slower in pitch", slow < 1.2)
	R._light(R.at(sp.exit_s), 1.0); ck("burns", R.pools[0].fire); var hp = a.hp; run(1.0); ck("fire hurts", a.hp < hp - 4 and b.hp == 20.0); run(8); ck("burnt out", R.pools.is_empty())
	# blast
	clear(); var bl = trap("blast", 100, 230); bl.ammo = 8; var i1 = elf("ironclad", bl.exit_s); var far = elf("scout", bl.exit_s - 9.0); R.pools.append({"from": bl.exit_s, "to": bl.exit_s-5, "t": 9.0, "fire": false}); run(0.05)
	ck("blast through armour (%.0f)" % i1.hp, i1.hp <= 46 and bl.ammo == 6 and far.hp == 20); ck("blast lights pitch", R.pools[0].fire)
	# armour
	var i2 = elf("ironclad", 20.0); R._hit(i2, 20.0); ck("armour halves bolts", i2.hp == 80.0)
	# crystal
	clear(); var pr = trap("prism", 100, 230); pr.ammo = 2; var wa = elf("warrior", pr.exit_s - 1.0); wa.held = false; R.pools.append({"from": pr.exit_s+3, "to": pr.exit_s-5, "t": 9.0, "fire": false}); run(2.0)
	print("   beam hp %.1f ammo %d" % [wa.hp, pr.ammo]); ck("beam burns and lights pitch", wa.hp < 36 and pr.ammo == 1); R.elves.clear(); run(0.1); ck("beam off", pr.beam_at == null)
	R.pools.clear(); pr.ammo = 0; pr.reload = 0; wa = elf("warrior", pr.exit_s - 1.0); run(0.5); ck("no crystal, no beam", wa.hp == 50.0)
	# druid
	clear(); var dr = elf("druid", 40.0); var h1 = elf("warrior", 41.0); var h2 = elf("warrior", 60.0); h1.hp = 20; h2.hp = 20; dr.hp = 10; run(2.0)
	ck("druid heals neighbours only", absf(h1.hp - 26) < 0.4 and h2.hp == 20 and dr.hp == 10)
	# dancer
	clear(); var tr = trap("trapdoor", 60, 250); tr.ammo = 1; var da = elf("dancer", tr.exit_s - 1.0); run(1.2); ck("dancer leaps over the hatch", da.hp == 30 and tr.ammo == 1 and da.s > tr.exit_s + 0.7)
	R.rocks.append({"s": da.s + 4, "from": da.s + 4, "v": 6.0, "wait": 0.0, "hits": [], "size": 2.1, "spin": 0.0, "big": true}); run(1.0); ck("and over the boulder", da.hp == 30)
	var foot = da.s; R.pools = [{"from": foot + 1.0, "to": foot - 6.0, "t": 99.0, "fire": false}]; da.leap = 0.0; run(1.0); ck("sticks in pitch (%.2f cells)" % (da.s - foot), da.s - foot > 0.1 and da.s - foot < 0.8)
	da.hp = 1000.0; R.rocks = [{"s": da.s + 4, "from": da.s + 4, "v": 6.0, "wait": 0.0, "hits": [], "size": 2.1, "spin": 0.0, "big": true, "power": 1.0, "by": null}]; run(1.0); ck("and the boulder hits", da.hp < 1000.0 and da.leap == 0.0)
	da.s = tr.exit_s; da.hp = 1000.0; R.rocks.clear(); tr.ammo = 1; R.pools = [{"from": da.s + 1.0, "to": da.s - 6.0, "t": 99.0, "fire": false}]; run(0.1); ck("and the trapdoor takes them", da.pit > 0.0 and tr.ammo == 0); da.pit = 0.0; R.pools.clear()
	ck("info", m._cell_info(Vector2i(R.at(da.s) - Vector2(0, 0.8))).begins_with("Blade dancer"))
	# only four fit into the trapdoor
	R.elves.clear(); tr.ammo = 1; tr.reload = 0.0; var crowd = range(7).map(func(k): var e = elf("warrior", tr.exit_s - 0.3 - k * 0.2); e.hp = 500.0; e.held = false; return e); run(1.5)
	ck("four fall in, three walk across", crowd.filter(func(e): return e.pit > 0.0).size() == 4 and crowd.filter(func(e): return e.pit <= 0.0 and e.hp == 500.0 and e.s > tr.exit_s).size() == 3)
	R.elves.clear(); run(4.0); tr.ammo = 1; var next_ = elf("warrior", tr.exit_s - 0.2); run(0.5); ck("wound up it takes elves again", next_.pit > 0.0 and tr.caught == 1); R.elves.clear()
	# sulphur in new and old games
	var cells = w.vein.count(5); ck("sulphur veins (%d cells)" % cells, cells > 40)
	R.pools = [{"from": 50.0, "to": 44.0, "t": 5.0, "fire": true}]; m.world.buildings.clear()
	SaveGame.write(m, "user://t_spec.dat"); var d = SaveGame.read("user://t_spec.dat"); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://t_spec.dat"))
	Main2.next_start = {"load": d.duplicate(true)}; var m2 = load("res://scenes/main.tscn").instantiate(); root.add_child(m2); ck("pools saved", m2.raid.pools.size() == R.pools.size() and m2.raid.pools.map(func(p): return [p.from,p.to,p.t,p.fire]) == R.pools.map(func(p): return [p.from,p.to,p.t,p.fire]) and m2.world.vein == w.vein)
	for k in ["sulphur","pitch","powder"]: d.res.erase(k)
	d.raid.erase("pools"); for i in d.world.vein.size(): if d.world.vein[i] == 5: d.world.vein[i] = 0
	var before = d.world.vein.duplicate(); Main2.next_start = {"load": d}; var m3 = load("res://scenes/main.tscn").instantiate(); root.add_child(m3); var same := true
	for i in before.size(): if before[i] > 0 and m3.world.vein[i] != before[i]: same = false
	ck("old save gets sulphur (%d cells), the rest stays" % m3.world.vein.count(5), m3.world.vein.count(5) > 40 and same and m3.res.pitch == 0)
	return true

func man(b):
	var d = Dwarf.new(); d.world = m.world; d.game = m; d.cellp = b.work_spot(); d.fare = 2; b.worker = d
