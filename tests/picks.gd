extends SceneTree
const Main2 := preload("res://src/main.gd")
var m; var n := 0
func ck(name, ok): print(("ok   " if ok else "FAIL ") + name)
func _initialize(): seed(4); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func dig(r):
	for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x): if m.world.get_c(x,y) != 7: m.world.dig(x,y)
func step(secs):
	for k in int(secs/0.05):
		m._update_colony(0.05)
		for d in m.dwarves: d._process(0.05)
func total(k):
	var s = m.res[k]
	for b in m.world.buildings: s += b.out.get(k,0)
	for d in m.dwarves: s += d.pack.get(k,0)
	return s
func _process(_d):
	n += 1
	if n < 3: return false
	m.set_process(false); m.raid.set_process(false); m.raid.timer = 1e6; m.raid.bosses = 3
	var w = m.world; var h = w.hall; var x = h.position.x; var y = h.end.y+2
	dig(Rect2i(x+4, h.end.y, 1, 7)); dig(Rect2i(x-3, y, 20, 4))
	for g in m.res: m.res[g] = 40
	m.res.food = 0
	var f = w.place("forge", Rect2i(x, y+2, 3, 2)); f.built = true
	ck("seven dwarves with stone picks", m.dwarves.size() == 7 and m.dwarves.all(func(d): return d.tier == 0))
	ck("steel needs iron first", m.can_order_pick(1) and not m.can_order_pick(2))
	m.order_pick(1); m.order_pick(1); ck("two paid", m.res.iron == 36 and m.res.stone == 36 and m.pick_queue == [1,1] and m.picks_missing(1) == 5)
	m.hud._refresh_build_row(); ck("the button shows how many are ordered", m.picks_coming(1) == 2 and m.hud.pick_btns[0].on_way == 2 and m.hud.pick_btns[1].on_way == 0)
	step(5); ck("no smith, no pick", m.pick_tier == 0)
	m.assign_worker(f); var smith = f.worker; for q in m.dwarves: q.meal_t = 1e6; q.fare = 2
	step(50)
	var have = m.dwarves.filter(func(d): return d.tier == 1); ck("exactly two have iron (%d), the smith not" % have.size(), have.size() == 2 and not have.has(smith) and f.picks.is_empty() and m.picks_coming(1) == 0)
	ck("they dig faster", is_equal_approx(have[0].dig_speed(), 1.25) and is_equal_approx(smith.dig_speed(), 1.0))
	for k in 20: m.order_pick(1)
	ck("not more than dwarves", m.pick_queue.size() == 5); step(140); ck("everybody has iron", m.dwarves.all(func(d): return d.tier == 1) and not m.can_order_pick(1))
	# harder rock only by the one who has the pick
	m.order_pick(2); step(40); var st = m.dwarves.filter(func(d): return d.tier == 2); ck("one steel", st.size() == 1)
	var hard = Vector2i(-1,-1)
	for yy in range(y+4, 100): if hard.x < 0 and w.PICK_TIER[w.get_c(x+6,yy)] == 2: hard = Vector2i(x+6,yy)
	if hard.x > 0:
		dig(Rect2i(x+6, y+4, 1, hard.y-y-4)); w.set_mark(hard.x, hard.y, true); w._px(hard.x, hard.y); var c := {}
		for k in 1600:
			step(0.05)
			for d in m.dwarves: if d.job >= 0: c[d] = true
			if w.marked.is_empty(): break
		ck("only the steel pick digs basalt (%s)" % hard, c.keys() == st and w.marked.is_empty())
	# order survives demolishing
	m.order_pick(2); for k in 400: step(0.05); if f.pick == 2: break
	ck("in the making", f.pick == 2); m.demolish(f); ck("order kept", m.pick_queue == [2]); m.pick_queue.clear()
	# carriers
	for d in m.dwarves: m.dwarves[0].pack = {}
	for g in m.res: m.res[g] = 40
	m.res.food = 0; m.res.beams = 0
	var saw = w.place("sawmill", Rect2i(x, y+2, 3, 2)); saw.built = true; m.assign_worker(saw); var q = saw.worker; var left := 0.0; var t := 0.0; var others := {}
	var wood = total("wood") + 0
	for k in 2400:
		step(0.05); t += 0.05
		if t > 10 and m.has_work(saw) and q.cellp != saw.work_spot(): left += 0.05
		if saw.supplier: others[saw.supplier] = 1
		if saw.porter: others[saw.porter] = 1
	print("   away %.1fs of 110, helpers %d, beams %d out %s res %s" % [left, others.size(), total("beams"), saw.out, m.res])
	ck("sawyer stays, others carry", left < 5.0 and not others.has(q) and others.size() >= 1 and total("beams") >= 20)
	ck("nothing lost", (total("wood") + saw.stock*2)*1 + total("beams") >= 38 and (total("wood")+saw.stock*2) + total("beams") <= 40)
	# off duty dwarves react at once
	m.release_worker(saw); m.res.wood = 0; w.buildings.erase(saw); step(30); var walk := 0
	for k in 400: step(0.05); walk += m.dwarves.filter(func(d): return d.strolling).size()
	ck("off duty dwarves walk (%.1f at once)" % (walk/400.0), walk/400.0 > 1.0)
	var fly := 0
	for k in 60:
		for o in 200:
			step(0.05)
			if m.dwarves.any(func(d): return d.strolling): break
		var r = Vector2i(x-4-k%2, y+k%3); if w.can_mark(r.x,r.y): w.set_mark(r.x, r.y, true)
		step(0.4)
		for d in m.dwarves: if w.get_c(d.cellp.x,d.cellp.y) != 7: fly += 1
	step(40); ck("orders taken from a stroll, nobody in the rock", fly == 0 and w.marked.is_empty())
	# save
	m.pick_queue = [2]; m.dwarves[2].tier = 3; SaveGame.write(m, "user://t_pick.dat"); var s = SaveGame.read("user://t_pick.dat"); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://t_pick.dat"))
	Main2.next_start = {"load": s.duplicate(true)}; var m2 = load("res://scenes/main.tscn").instantiate(); root.add_child(m2)
	ck("picks saved", m2.pick_queue == [2] and m2.dwarves.map(func(d): return d.tier) == m.dwarves.map(func(d): return d.tier))
	s.erase("pick_queue"); s["pick_tier"] = 1; s["pick_ordered"] = true; for d in s["dwarves"]: d.erase("tier")
	s["world"].erase("rich_factor"); for b in s["world"]["buildings"]: b.erase("out"); b.erase("picks"); b.erase("pick")
	Main2.next_start = {"load": s}; var m3 = load("res://scenes/main.tscn").instantiate(); root.add_child(m3)
	ck("old save: everybody keeps the pick, order goes on", m3.dwarves.all(func(d): return d.tier == 1) and m3.pick_queue == [2])
	var i = w.vein.find(3); ck("old veins still there", m3.world.vein[i] == 3)
	return true
