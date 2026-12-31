extends SceneTree
var m
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize(): seed(5); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func _process(_d):
	var r = m.raid; var w = m.world; m.set_process(false); r.set_process(false)
	ck("snow %s" % [range(1, 25).filter(func(k): return Raid.snows_at(k))], range(1, 25).filter(func(k): return Raid.snows_at(k)) == [12, 16, 20, 24])
	ck("rain first", range(1, 25).filter(func(k): return Raid.storms_at(k))[0] == 6)
	ck("no boss before wave 10", range(1, 10).all(func(k): return r.boss_of(k) == "") and r.boss_of(10) == "bulwark")
	# houses
	for g in m.res: m.res[g] = 60
	var h = w.hall; var p0 = m.price_of("house").stone; var had = m.res.stone
	m._pay(m.price_of("house")); var a = w.place("house", Rect2i(h.position.x, h.end.y - 2, 3, 2)); var p1 = m.price_of("house").stone
	ck("prices %d %d" % [p0, p1], p0 == 20 and p1 == 24 and m.price_of("farm").stone == 15)
	m.demolish(a); ck("site: all back", m.res.stone == had and m.price_of("house").stone == 20)
	print("     ", range(0, 16).map(func(k): return Building.price("house", k).stone)); ck("types untouched", Building.TYPES.house.cost.stone == 20)
	m.set_mode("build"); m.build_type = "house"; m.hud.show_mode("build"); ck("label " + m.hud.place_label.text.split("\n")[0], "20" in m.hud.place_label.text)
	# first visit leaves, second stays
	r.wave = 10; var e = Elf.new("bulwark"); e.s = r.length; e.siege = 5.99; r.keep_hp = 1e6; r.elves = [e] as Array[Elf]; r._run_wave(0.05)
	ck("away, back in 13: " + m.hud.flash_text.split("\n")[1], r.elves.is_empty() and r.boss_back and r.boss_due == 13 and r.boss_of(12) == "")
	var d = r.to_save(); r.boss_back = false; r.restore(d); ck("saved", r.boss_back and r.boss_due == 13); r.elves.clear()
	r.wave = 13; r.timer = 99.0; e = Elf.new("bulwark"); e.s = r.length - 5.0; r.elves = [e] as Array[Elf]
	ck("shield on the way", r.shielded(e)); e.held = true; ck("bare in a fight", not r.shielded(e)); e.held = false
	e.s = r.length; r.keep_hp = 1e6; for k in 400: r._run_wave(0.05)
	ck("stays 20 s, hurts the keep", r.elves.size() == 1 and r.keep_hp < 1e6 - 100.0); ck("told: " + m.hud.flash_text.split("\n")[0], "will not leave" in m.hud.flash_text)
	ck("lightning reaches", not r.shielded(e) and r.smite_error(e) in ["", "Needs " + m.cost_text({"gold": r.smite_price()})] )
	var hp = e.hp; r._lightning(e, 30.0, 3.0); ck("and hurts", e.hp < hp); e.hp = 0.0; r._run_wave(0.01)
	ck("beaten, rider in %d" % r.boss_due, r.bosses == 1 and not r.boss_back and r.boss_due == 18 and r.next_boss() == "rider")
	var old = d.duplicate(); old.erase("boss_back"); old.bosses = 0; old.boss_due = 9; r.elves.clear(); r.bosses = 0; r.boss_back = false; r.restore(old); ck("old save: boss in wave 10", r.boss_due == 10 and not r.boss_back)
	for k in ["bulwark", "rider", "witch"]: ck(k + " has a word for it", BossTalk.comes(k, false, true) != BossTalk.comes(k, false))
	return true
