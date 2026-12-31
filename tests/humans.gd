extends SceneTree
const M := preload("res://src/main.gd")
var m; var n := 0
func ck(name, ok): print(("ok   " if ok else "FAIL ") + name)
func _initialize(): seed(2); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func run(secs):
	for k in int(secs/0.05): m.raid._process(0.05)
func inside():
	m._keep_view_inside(); var h = m.get_viewport_rect().size*0.5/m.cam.zoom.x; var a = m.view_area(); var p = m.cam.position
	return p.x-h.x >= -0.01 and p.x+h.x <= a.end.x+0.01 and p.y-h.y >= a.position.y-0.01 and p.y+h.y <= a.end.y+0.01
func _process(_d):
	n += 1
	if n < 3: return false
	var R = m.raid; m.set_process(false); R.set_process(false)
	var all := true
	for z in [0.01, 0.3, 0.5, 1.0, 5.0]: for p in [Vector2(-9999,-9999), Vector2(9999,9999), Vector2(-9999,9999), Vector2(9999,-9999)]: m.cam.zoom = Vector2.ONE*z; m.cam.position = p; all = all and inside()
	ck("view stays inside at every corner and zoom", all)
	for k in 60: m._zoom_at(1/1.12, Vector2(10, 10)); m._keep_view_inside()
	ck("zoom out stops at %.3f" % m.cam.zoom.x, is_equal_approx(m.cam.zoom.x, m._min_zoom()))
	run(1); ck("2 archers, 1 guard", R.archers.size() == 2 and R.guards.size() == 1)
	var e = Elf.new("scout"); e.s = 60; R.elves.append(e); run(4); ck("far elf untouched", e.hp == e.max_hp and not R.guards[0].fighting)
	e.s = R.length - 9; run(12); ck("near scout beaten, keep whole", R.elves.is_empty() and R.keep_hp == 100.0)
	for k in 6: var w = Elf.new("warrior"); w.s = R.length - 6 - k; R.elves.append(w)
	var low := 60.0; var rest := false
	for k in 60: run(0.5); low = minf(low, R.guards[0].hp); rest = rest or R.guards[0].resting
	ck("guard gets wounded and rests (low %.0f), keep %.0f" % [low, R.keep_hp], rest and low == 0.0 and R.keep_hp < 100)
	R.elves.clear(); R.queue.clear(); var sv = R.to_save(); ck("guards saved", sv["guards"].size() == 1 and sv["guards"][0][1] == R.guards[0].hp)
	R.timer = 9999; run(45); ck("guard healed and back at the gate", R.guards[0].hp == 60.0 and absf(R.guards[0].s - R.length - 0.6) < 0.1)
	m.keep_level = 4; run(0.1); ck("full keep: 4 archers, 3 guards", R.archers.size() == 4 and R.guards.size() == 3)
	# stone is not carried around
	var d = m.dwarves[0]; var w2 = m.world; var L = w2.hall.position.x; var fy = w2.hall.end.y-1
	d.pack = {"stone": 3}; m._start_keep_site("repair"); d.cellp = w2.depot(); d.position = d._cell_pos(d.cellp); var s0 = m.res.stone; m.set_process(false)
	d.take(w2.keep_site); for k in 10: d._process(0.05)
	ck("builder at the hall drops stone first", d.pack.is_empty() and m.res.stone == s0+3 and d.state == 2)
	var f = Building.new("farm", Rect2i(L+1, fy-1, 4, 2)); f.built = true; w2.buildings.append(f)
	var d2 = m.dwarves[1]; d2.pack = {"stone": 3}; f.worker = d2; d2.set_home(f); for k in 500: d2._process(0.05)
	ck("assigned dwarf drops stone, then works", not d2.pack.has("stone") and m.res.stone == s0+6)
	var d3 = m.dwarves[2]; d3.pack = {"stone": 1}; for k in 200: d3._process(0.05)
	ck("idle dwarf drops stone", d3.pack.is_empty() and m.res.stone == s0+7)
	return true
