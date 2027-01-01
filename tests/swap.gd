extends SceneTree
# who has a good pick does not stay at a workplace that has no use for it
var m; var n := 0
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize(): seed(4); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func dig(r):
	for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x): if m.world.get_c(x,y) != 7: m.world.dig(x,y)
func put(t, r, d): var b = m.world.place(t, r); b.built = true; b.worker = d; d.set_home(b); return b
func step(secs): for k in int(secs / 0.05): m._update_colony(0.05)
func _process(_d):
	n += 1
	if n < 3: return false
	m.set_process(false); m.raid.set_process(false); m.raid.timer = 1e6; m.world.marked.clear(); m.res.food = 0
	var h = m.world.hall; var x = h.position.x; var y = h.end.y + 2
	dig(Rect2i(x+4, h.end.y, 1, 7)); dig(Rect2i(x-3, y, 20, 4))
	var D = m.dwarves
	for d in D: d.set_process(false); d.tier = 2
	var saw = put("sawmill", Rect2i(x-3, y+2, 3, 2), D[0]); var quarry = put("quarry", Rect2i(x+1, y+2, 3, 2), D[1]); var gun = put("rockfall", Rect2i(x+5, y+2, 2, 2), D[2])
	step(25); ck("nobody with a worse pick, nobody moves", saw.worker == D[0] and quarry.worker == D[1] and gun.worker == D[2])
	m._spawn_dwarf(); var new = D[-1]; new.set_process(false); new.dealt = 1e9; step(21); ck("not one with stars", new.stars() > 0 and saw.worker == D[0]); new.dealt = 0.0
	m.swap_t = m.SWAP_EVERY; step(9); ck("not before 10 seconds", saw.worker == D[0])
	step(2); ck("the new one takes over", saw.worker == new and new.home == saw and D[0].home == null)
	ck("mine, quarry and weapon keep theirs", quarry.worker == D[1] and gun.worker == D[2])
	m._spawn_dwarf(); D[-1].set_process(false); step(21); ck("no swap for an equal pick", saw.worker == new)
	var all = true
	for d in D: if d.home and d.home.worker != d: all = false
	ck("everybody knows their place", all and D.filter(func(d): return d.home != null).size() == 3)
	return true
