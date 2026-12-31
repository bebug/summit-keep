extends SceneTree
var m
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func step(s): for k in int(s/0.05):
	m._process(0.05); for d in m.dwarves: d._process(0.05)
func _initialize(): seed(5); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func _process(_d):
	var w = m.world; m.raid.timer = 1e6; m.set_process(false); m.raid.set_process(false); for d in m.dwarves: d.set_process(false)
	ck("start 20 food, fare 1", m.res.food == 20 and m.dwarves.all(func(d): return d.fare == 1)); m.keep_level = 1
	step(230); ck("all ate raw once: %d food left" % m.res.food, m.res.food <= 13 and m.dwarves.all(func(d): return d.fare == 1))
	m.res.food = 0; step(300); ck("hungry without food", m.dwarves.all(func(d): return d.fare == 0 and is_equal_approx(d.effort(1), 0.5))); m.hud.refresh(m.res,"",""); 
	m.res.meals = 5; m.res.beer = 2; step(40); var f = m.dwarves.map(func(d): return d.fare); ck("5 meals 2 beer: %s" % [f], f.count(3) == 2 and f.count(2) == 3 and f.count(0) == 2 and m.res.meals == 0 and m.res.beer == 0)
	for d in m.dwarves: d.meal_t = 1e6
	var d3 = m.dwarves.filter(func(d): return d.fare == 3)[0]; var d2 = m.dwarves.filter(func(d): return d.fare == 2)[0]
	ck("effort", is_equal_approx(d3.effort(3), 1.15) and d2.effort(3) == 0.5 and d2.effort(2) == 1.0)
	# kitchen and brewery run
	var L = w.hall.position.x; var y0 = w.hall.end.y
	for y in range(y0-2,y0): for x in range(L-8,L): if w.get_c(x,y) not in [1,7]: w._open(Vector2i(x,y))
	var y = y0-1; var pl = []
	for x in range(L+0, L+10): if pl.size() < 2 and w.place_error(Rect2i(x,y-1,3,2),"kitchen") == "": pl.append(w.place(["kitchen","brewery"][pl.size()], Rect2i(x,y-1,3,2)))
	ck("two placed", pl.size() == 2)
	for b in pl: b.built = true; m.assign_worker(b)
	ck("workers", pl.all(func(b): return b.worker != null))
	m.res.food = 40; m.res.coal = 20; m.res.wood = 20; for d in m.dwarves: d.meal_t = 1e6
	step(240); print("  ", m.res, pl.map(func(b): return [b.type,b.stock,b.out])); ck("meals %d beer %d" % [m.res.meals, m.res.beer], m.res.meals >= 9 and m.res.beer >= 4 and m.res.food >= 8)
	print(m._building_info(pl[0]).replace("\n"," | ")); print(m._dwarf_info(pl[1].worker).replace("\n"," | ")); print(m._dwarf_info(m.dwarves[0]).replace("\n"," | "))
	SaveGame.write(m, "user://t_fare.dat"); var dd = SaveGame.read("user://t_fare.dat"); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://t_fare.dat"))
	ck("saved", dd.dwarves.map(func(d): return d.fare) == m.dwarves.map(func(d): return d.fare))
	return true
