extends SceneTree
# elves come in packs and stay together; pauses, prices and walls that lead down
var m
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize(): seed(5); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func _process(_d):
	var r = m.raid; m.set_process(false); r.set_process(false); m.pages = false
	var calm = range(1, 12).map(func(n): return r.calm_after(n)); print("     pauses ", calm.map(func(x): return int(x)))
	ck("short pauses first, then longer, never shrinking", calm[0] < calm[10] * 0.5 and range(10).all(func(k): return calm[k + 1] >= calm[k]) and calm[8] == calm[10])
	r.wave = 9; r.theme = "mixed"; r.queue = ["scout", "ironclad", "dancer", "warrior", "scout", "warrior", "dancer", "bulwark", "scout", "scout"]; r.pack_left = 0; r.spawn_t = 0.0
	var all = r.queue.duplicate(); var seen = {}; var t = 0.0
	while not r.queue.is_empty() and t < 60.0:
		r._run_wave(0.05); t += 0.05
		for e in r.elves: e.hp = e.max_hp; seen[e] = true
	var packs = {}
	for e in seen: packs.get_or_add(e.pack if e.pack >= 0 else e, []).append(e)
	var kinds = packs.values().map(func(p): return p.map(func(e): return e.kind)); print("     ", kinds, " in %.1f s" % t)
	var came = seen.keys().map(func(e): return e.kind); came.sort(); all.sort(); ck("nobody is lost", came == all)
	ck("dancers only with each other, the boss alone", ["bulwark"] in kinds and kinds.all(func(k): return not k.has("dancer") or k.count("dancer") == k.size()))
	ck("slow ones in front", kinds.any(func(k): return k.size() >= 4 and k[0] == "ironclad" and k[-1] == "scout"))
	# a pack stays together, also when one of them was in a pit
	r.elves.clear(); r.queue = ["ironclad", "scout", "warrior", "scout"]; r.pack_left = 0; r.spawn_t = 0.0
	for k in 300: r._run_wave(0.05)
	var gaps = range(3).map(func(k): return snappedf(r.elves[k].s - r.elves[k + 1].s, 0.1)); ck("one behind the other %s" % [gaps], gaps.all(func(g): return g > 0.3 and g < 2.0))
	var far = r.elves[0].s - 20.0  # back to the foot of the mountain
	for e in r.elves: e.s -= far
	var was = r.elves[2].s; r.elves[2].pit = 3.0
	for k in 40: r._run_wave(0.05)
	ck("the others do not wait at the pit", r.elves[0].s > was + 2.0)
	for k in 500: r._run_wave(0.05)
	print("     length %.0f, " % r.length, r.elves.map(func(e): return [e.kind, snappedf(e.s, 0.1), snappedf(e.hp, 1.0), snappedf(e.siege, 0.1)]))
	ck("and they find together again", r.elves.size() == 4 and absf(r.elves[0].s - r.elves[3].s) < 5.0 and absf(r.elves[2].s - r.elves[1].s) < 2.5)
	var saved = r.to_save(); r.elves.clear(); r.restore(saved); ck("saved with their pack", r.elves.size() == 4 and r.elves[3].pack == r.elves[0].pack and r.elves[0].pack >= 0 and r.elves[3].place == 3)
	# walls
	var ok := true; var n := 0; var s := 0.5
	while s < r.length - 1.0:
		if r.on_wall(s): n += 1; ok = ok and r.leads_down(s) == (r.at(s + 0.1).y > r.at(s - 0.1).y)
		s += 0.5
	ck("knows which walls lead down (%d places)" % n, ok and n > 0)
	# prices
	ck("repairs cost more for a larger keep", range(1, 5).map(func(k): m.keep_level = k; return m.repair_cost()["stone"]) == [10, 20, 25, 30] and m.repair_cost()["blocks"] == 8)
	r.rank = 2; ck("and for stronger walls: %s" % m.repair_cost(), m.repair_cost()["stone"] > 30)
	print("     houses ", range(12).map(func(k): return Building.price("house", k)))
	ck("gold from the third house on", not Building.price("house", 1).has("gold") and Building.price("house", 2)["gold"] == 5 and Building.price("house", 8)["gold"] > 15)
	return true
