extends SceneTree
var m
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func step(s): for k in int(s/0.05):
	m._process(0.05); m.snow._process(0.05); for d in m.dwarves: d._process(0.05)
func busy(): return m.dwarves.filter(func(d): return d._at_work()).size()
func open(x0, x1, y0, y1): for y in range(y0, y1): for x in range(x0, x1): if m.world.get_c(x,y) not in [1,7]: m.world._open(Vector2i(x,y))
func spot(type, size):
	var h = m.world.hall
	for y in range(h.position.y, h.end.y + 3): for x in range(h.position.x - 9, h.end.x + 4):
		var r = Rect2i(x, y, size.x, size.y)
		if m.world.place_error(r, type) == "": return r
	return Rect2i()
func _initialize(): seed(5); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func _process(_d):
	var w = m.world; var r = m.raid; r.timer = 1e6; m.set_process(false); r.set_process(false); m.snow.set_process(false); for d in m.dwarves: d.set_process(false)
	var snows = range(0, 21).filter(func(n): r.wave = n; return r.snowing()); ck("calm before waves 12, 16, 20: after %s" % [snows], snows == [11, 15, 19])
	r.wave = 12; r.queue = ["scout"]; ck("during wave 12", r.snowing()); r.wave = 13; ck("not during wave 13", not r.snowing()); r.queue = []
	r.wave = 10; m.wave_over(0); ck("warned a wave ahead", "Snow comes after wave 11" in m.hud.flash_text)
	var h = w.hall; open(h.position.x - 8, h.position.x, h.end.y - 2, h.end.y)
	for x in range(h.position.x, h.position.x + 14): for y in range(h.end.y, h.end.y + 3): w.set_mark(x, y, true)
	step(6); ck("work before the snow: %d" % busy(), busy() >= 4 and m.snow.cover == 0.0)
	r.wave = 11; m.wave_over(0); ck("told", "Snow is falling" in m.hud.flash_text); step(1); ck("all stop", busy() == 0 and m.dwarves.all(func(d): return d.cold() and d.state != Dwarf.WORK))
	var marks = w.marked.size(); print("    marks ", marks); var food = m.res.food; step(60); ck("nothing dug, no raw food eaten", w.marked.size() == marks and m.res.food == food and m.snow.cover == 1.0)
	# somebody builds a kitchen, the cook works, everybody gets warm
	var k = w.place("kitchen", spot("kitchen", Vector2i(3, 2))); marks = w.marked.size(); step(60); ck("kitchen is built in the cold", k.built); ck("nothing else done", w.marked.size() == marks)
	if k.worker == null: m.assign_worker(k)
	m.res.food = 8; m.res.coal = 6; step(120); print("   ", m.res.food, " food ", m.res.meals, " meals, fares ", m.dwarves.map(func(d): return d.fare))
	ck("the cook uses the last food", m.res.food < 2 and k.worker.fare == 2); ck("warm dwarves dig again", w.marked.size() < marks and m.dwarves.filter(func(d): return d.fare >= 2).size() >= 5)
	m.hud.refresh(m.res, "", ""); ck("info", "Stands still" not in m._building_info(k))
	# meals run out: they get cold again
	m.res.meals = 0; m.res.food = 0; m.res.coal = 0; for d in m.dwarves: d.meal_t = -59.0
	step(3); ck("cold again", busy() == 0 and "Too cold" in m._dwarf_info(m.dwarves.filter(func(d): return d != k.worker)[0]))
	for x in range(h.position.x, h.position.x + 14): for y in range(h.end.y + 3, h.end.y + 6): w.set_mark(x, y, true)
	marks = w.marked.size()
	m.res.food = 30; k.built = false; r.wave = 12; step(40);
	print("    after: food ", m.res.food, " marks ", w.marked.size(), " ", m.dwarves.map(func(d): return [d.state, d.fare, snapped(d.meal_t, 1.0), d.errand, d.job, d.strolling, d.pack])); ck("after the snow raw food does, cover thaws %.1f" % m.snow.cover, w.marked.size() < marks - 10 and m.snow.cover == 0.0 and m.res.food < 30)
	# loaded in the middle of winter
	r.wave = 15; SaveGame.write(m, "user://t_snow.dat"); var d = SaveGame.read("user://t_snow.dat"); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://t_snow.dat")); r.wave = 0; r.restore(d.raid); ck("snow is in the saved game", r.snowing())
	return true
