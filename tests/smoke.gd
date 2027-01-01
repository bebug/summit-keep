extends SceneTree
# full baskets, and who goes on digging after a gas blast
var m; var w
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func step(s): for k in int(s * 20): m._process(0.05); for d in m.dwarves: d._process(0.05)
func _initialize(): seed(5); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func put(d, c): d._release(); d.path.clear(); d.pack = {}; d.state = 0; d.cellp = c; d.position = d._cell_pos(c); d.meal_t = 9999.0
func _process(_d):
	w = m.world; m.set_process(false); m.raid.set_process(false); m.raid.timer = 1e6; m.pages = false
	for d in m.dwarves: d.set_process(false)
	# a long tunnel away from the hall, rock in front of it
	var y = w.hall.end.y + 24; var x0 = w.peak_x - 12; var x1 = w.peak_x + 12
	for x in range(x0, x1 + 1): if w.get_c(x, y) != World.TUNNEL: w._open(Vector2i(x, y))
	for yy in range(w.hall.end.y - 1, y + 1): if w.get_c(w.peak_x, yy) != World.TUNNEL: w._open(Vector2i(w.peak_x, yy))
	for d in m.dwarves: put(d, w.depot())
	# baskets
	var dig = m.dwarves[0]; var br = w.place("brewery", Rect2i(w.hall.position.x, w.hall.end.y - 2, 3, 2)); br.built = true; br.level = 3
	ck("carries %d" % dig.room(), dig.room() == 24); for d in m.dwarves.slice(1): d.stunned = 1e6
	put(dig, Vector2i(x0, y)); var row = range(1, 15).map(func(k): return Vector2i(x0 - k, y)).filter(func(c): return w.can_mark(c.x, c.y))
	for c in row: w.cell[w.idx(c.x, c.y)] = World.GRANITE - 1; w.vein[w.idx(c.x, c.y)] = 0; w.set_mark(c.x, c.y, true)
	var most = 0; var home_early = false
	for k in 4000:
		step(0.05); most = maxi(most, dig.load_size()); home_early = home_early or (dig.hauling and not w.marked.is_empty())
	ck("digs on beyond 8 units: %d of %d cells" % [most, row.size()], row.size() > 12 and most >= row.size() and not home_early)
	# gas at the other end
	var k = -1
	for q in w.pockets.size(): if w.pockets[q].kind == World.GAS and not w.pockets[q].open: k = q
	var mid = w.pocket_middle(k); var g = Vector2i(mid); var dir = 1 if g.x < w.peak_x else -1
	var far = g.x + dir * 30
	for x in range(mini(g.x, far), maxi(g.x, far) + 1): if w.get_c(x, g.y) != World.TUNNEL and w.can_mark(x, g.y): w._open(Vector2i(x, g.y))
	var near = m.dwarves[0]; var other = m.dwarves[1]; other.stunned = 0.0
	put(near, Vector2i(g.x + dir * 4, g.y)); put(other, Vector2i(far, g.y)); near.pack = {"stone": 3}; w.marked.clear(); w.claimed.clear()
	m.break_pocket(k); ck("runs away", near.errand == "flee" and not near.waits_for.is_empty())
	var c = Vector2i(g.x + dir * 5, g.y + 1)
	if w.get_c(c.x, c.y) == World.TUNNEL: c.y += 1
	w.cell[w.idx(c.x, c.y)] = World.SOIL; w.set_mark(c.x, c.y, true); step(3.5)
	var s = m.smokes[0]; ck("order in the smoke, out of reach for both", s.blown and w.marked.has(w.idx(c.x, c.y)) and near.job < 0 and other.job < 0)
	step(6.0); ck("waits at the edge, out of the smoke, with the basket", near.waits() and near.state == Dwarf.IDLE and not w.is_soaked(near.cellp) and not near.hauling and near.load_size() == 3)
	var took = null; var t = 0.0
	while took == null and t < 30.0:
		step(0.05); t += 0.05; took = w.claimed.get(w.idx(c.x, c.y))
	ck("smoke gone after %.0f s" % t, m.smokes.is_empty()); ck("the one who ran away goes on", took == near)
	step(20.0); ck("done", not w.marked.has(w.idx(c.x, c.y)))
	return true
