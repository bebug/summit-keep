extends SceneTree
const Main2 := preload("res://src/main.gd")
var m; var n := 0
func ck(name, ok): print(("ok   " if ok else "FAIL ") + name)
func _initialize():
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func _process(_d):
	n += 1
	if n < 3: return false
	var w = m.world; var h = w.hall; var fy = h.end.y-1
	m.res.stone = 60
	m.build_type = "house"
	m.hover = Vector2i(h.position.x+6, fy-1); ck("needs floor", m.build_error(m.ghost_rect()) == "Needs a floor of rock or wood")
	m.hover = Vector2i(5,5); ck("needs chamber", m.build_error(m.ghost_rect()).begins_with("Needs a dug"))
	m.hover = Vector2i(h.position.x+6, fy); w.set_mark(m.hover.x, fy+1, true)
	ck("place", m.try_build() and m.res.stone == 30); ck("mark under site gone", w.marked.is_empty())
	w.set_mark(m.hover.x, fy+1, true); ck("no digging under", w.marked.is_empty())
	ck("overlap", m.build_error(m.ghost_rect()) == "Another building is in the way")
	var b = w.buildings[0]
	m.set_mode("cancel"); m.drag_from = Vector2i(h.position.x, fy); m.drag_to = h.end; m._apply_rect()
	ck("drag cancels site, full refund", w.buildings.is_empty() and m.res.stone == 60 and w.occupied.is_empty())
	m.build_type = "house"; m.try_build(); b = w.buildings[0]; m.finish_site(b, m.dwarves[0]); ck("beds", m.beds() == 10)
	m.drag_from = Vector2i(h.position.x, fy); m.drag_to = h.end; m._apply_rect(); ck("drag keeps finished", w.buildings.size() == 1)
	m.res.food = 10; m._update_colony(0.1); ck("no newcomer with 10 food", m.dwarves.size() == 7); m.res.food = 11; m._update_colony(0.1); ck("dwarf moves in", m.dwarves.size() == 8 and m.res.food == 3); m.res.food = 0
	m.drag_from = b.rect.position; m.drag_to = b.rect.position; m._apply_rect(); ck("click demolishes, half back", w.buildings.is_empty() and m.res.stone == 45)
	m.add_gain({"stone": 30}, Vector2.ZERO); ck("cap", m.res.stone == 60)
	m.res.stone = 60; m.build_type = "smelter"; ck("smelter placed", m.try_build()); b = w.buildings[0]
	m.assign_worker(b); ck("no worker on a site", b.worker == null)
	m.finish_site(b, m.dwarves[0]); ck("takes a dwarf by itself", b.worker != null); m.release_worker(b); m.res.iron_ore = 10; m.res.coal = 5
	for d in m.dwarves: d._process(0.1)
	ck("idle without worker", not m.dwarves.any(func(d): return d.site == b))
	var near = m.dwarves[0]
	for d in m.dwarves: if absi(d.cellp.x-b.work_spot().x) < absi(near.cellp.x-b.work_spot().x): near = d
	m.assign_worker(b); ck("nearest assigned", b.worker != null and absi(b.worker.cellp.x-b.work_spot().x) == absi(near.cellp.x-b.work_spot().x))
	for k in 900: b.worker._process(0.05)
	ck("smelts repeatedly", m.res.iron + b.out.get("iron",0) + b.worker.pack.get("iron",0) >= 3)
	var who = b.worker; m.release_worker(b); ck("released", b.worker == null and who.home == null)
	for k in 40: who._process(0.05)
	ck("stops", who.site == null and (who.state == 0 or who.strolling))
	m.assign_worker(b); who = b.worker; m.demolish(b); ck("demolish frees worker", who.home == null and w.buildings.is_empty())
	for d in m.dwarves: d.home = Building.new("farm", Rect2i(0,0,1,1))
	m.try_build(); b = w.buildings[0]; m.finish_site(b, m.dwarves[0]); m.assign_worker(b); ck("no free dwarf", b.worker == null)
	for d in m.dwarves: d.home = null
	m.demolish(b)
	m.build_type = "house"; m.res.stone = 5; ck("cost", m.build_error(m.ghost_rect()) == "Needs 30 stone")
	m.res.stone = 60; var lx = h.position.x+6
	w.add_fit(Vector2i(lx, fy-1), 1); w.add_fit(Vector2i(lx, fy-2), 1); ck("ladder is no obstacle", m.build_error(m.ghost_rect()) == ""); m.try_build(); ck("shaft ladder stays", w.has_fit(Vector2i(lx, fy-1), 1)); m.demolish(w.buildings[-1]); m.res.stone = 60
	ck("no order without forge", not m.can_order_pick(1))
	# floor
	m.res = {"stone": 60, "coal": 0, "iron_ore": 0, "iron": 0, "gold": 0, "crystal": 0, "food": 0, "bolts": 0, "wood": 0, "beams": 60, "blocks": 0, "gears": 0, "boulders": 0, "sulphur": 0, "pitch": 0, "powder": 0, "meals": 0, "beer": 0}
	for d in m.dwarves: d.pack = {}
	for y in range(fy-2, fy+1): for x in range(h.position.x, h.end.x): w.fit[w.idx(x,y)] &= 4
	var L = h.position.x
	while w.get_c(L, fy) != 7: L += 1
	for y in range(fy+1, fy+5): for x in range(L+1, L+8): w.set_mark(x,y,true); w.dig(x,y)
	ck("floating floor refused", w.floor_cells(Vector2i(L+3,fy+2), Vector2i(L+5,fy+2)).is_empty())
	var cells = w.floor_cells(Vector2i(L,fy+2), Vector2i(L+5,fy+2)); ck("floor from the wall", cells.size() == 5)
	w.order_floor(cells); var turns := 0
	while not w.marked.is_empty() and turns < 6000:
		turns += 1; m._update_colony(0.05)
		for d in m.dwarves: d._process(0.05)
	ck("dwarves lay the floor (%d turns)" % turns, cells.all(func(c): return w.has_fit(c, 8)))
	ck("no plank left on it", not cells.any(func(c): return w.has_fit(c+Vector2i.UP, 2)))
	m.build_type = "house"; m.hover = Vector2i(L+3, fy+1); ck("house stands on wood", m.build_error(m.ghost_rect()) == "")
	m.try_build(); b = w.buildings[-1]; ck("floor under house stays", not w.remove_floor(Vector2i(L+3,fy+2)))
	m.demolish(b); ck("free floor can go", w.remove_floor(Vector2i(L+3,fy+2)))
	# veins
	var hidden := 0; var v := Vector2i(-1,-1)
	for i in w.vein.size():
		if w.vein[i] == 3:
			hidden += 1
			if v.x < 0 and w.vein[i+1] == 3 and w.vein[i+2] == 3 and w.vein[i+w.W] == 3: v = Vector2i(i%w.W, i/w.W)
	m.hover = v; ck("info keeps the vein secret", not m._cell_info(v).contains("vein"))
	w.seen[w.idx(v.x,v.y)] = 1; w._px(v.x,v.y); ck("not even in the picture", w.img.get_pixelv(v).g8 == w.ore[w.idx(v.x,v.y)])
	m.res.stone = 60; m.build_type = "mine"
	for y in 2: for x in 3: w.dig(v.x+x, v.y+y)
	ck("visible once dug", w.img.get_pixelv(v).g8 == 3 and m._cell_info(v).begins_with("Gold vein"))
	m.hover = Vector2i(v.x+1, v.y+1); ck("mine fits: "+m.build_error(m.ghost_rect()), m.try_build()); b = w.buildings[-1]; m.finish_site(b, null)
	var left = 100; var got := 0; var dw = m.dwarves[0]; dw.pack = {}; b.worker = dw; dw.home = b
	while got < 100: m.finish_site(b, dw); got += 1
	ck("mine gives exactly its amount (%d)" % left, b.out.get("gold",0) == left and b.worker == dw and b.needs_worker())
	m.demolish(b); m.hover = Vector2i(v.x+1, v.y+1); m.res.stone = 60; ck("the vein is still there", m.build_error(m.ghost_rect()) == "")
	# keep
	m.res.gold = 10; m.res.stone = 60; m.res.meals = 10; m.raid.wave = 3; m.order_keep(); ck("keep ordered", w.keep_site != null and m.res.gold == 0 and not m.can_order_keep())
	m.finish_site(w.keep_site, null); ck("keep stage 2", m.keep_level == 2 and m.cap() == 90 and m.beds() == 9)
	m.add_gain({"stone": 200}, Vector2.ZERO); ck("storage fills up to the limit", m.res.stone == 90)
	# save
	m.build_type = "storage"; m.hover = Vector2i(L+3, fy-0); m.res.stone = 60
	w.set_mark(L+2, fy+7, true); dw.pack = {"coal": 3}
	ck("write", SaveGame.write(m, "user://test_save.dat")); var d = SaveGame.read("user://test_save.dat"); ck("read", not d.is_empty())
	m.res.merge({"copper_ore": 0, "wolfram": 0, "copper": 0, "steel": 0, "pipes": 0}); Main2.next_start = {"load": d}
	var m2 = load("res://scenes/main.tscn").instantiate(); root.add_child(m2); var w2 = m2.world
	ck("same world", World.SAVED.all(func(k): return w.get(k) == w2.get(k)) and w.img.get_data() == w2.img.get_data() and w.light_img.get_data() == w2.light_img.get_data())
	print("diff ", m2.res.keys().filter(func(k): return m2.res[k] != m.res.get(k)).map(func(k): return [k, m2.res[k], m.res.get(k)]), m.res.keys().filter(func(k): return not m2.res.has(k)), m2.keep_level, [m2.dwarves.size(), m.dwarves.size()], m2.dwarves[0].pack, [w2.marked.keys(), w.marked.keys()])
	ck("same colony", m2.res == m.res and m2.keep_level == 2 and m2.dwarves.size() == m.dwarves.size() and m2.dwarves[0].pack == {"coal": 3} and w2.marked.keys() == w.marked.keys())
	ck("same paths", range(200).all(func(k): var p = Vector2i(randi()%240, randi()%140); return w.astar.is_point_solid(p) == w2.astar.is_point_solid(p)))
	var f = FileAccess.open("user://test_save.dat", FileAccess.WRITE); f.store_string("broken"); f.close(); ck("broken file refused", SaveGame.read("user://test_save.dat").is_empty())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_save.dat"))
	return true
