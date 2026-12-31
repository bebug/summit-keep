extends SceneTree
# the walks that are kept for handing out work: always the same as a fresh search, also after digging and in water
var m; var w; var n := 0
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize(): Main2.next_start = {"load": SaveGame.read(OS.get_environment("SAVES") + "wave14.dat")}; m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
const Main2 = preload("res://src/main.gd")
func plain(from: Vector2i) -> Dictionary: # step by step, by the rule itself
	var time := {from: 0.0}; var queue := [from]; var head := 0
	while head < queue.size():
		var c = queue[head]; head += 1
		for dir in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP]:
			if not time.has(c + dir) and w.may_step(c, c + dir): time[c + dir] = time[c] + (Dwarf.STEP_TIME if dir.y == 0 else Dwarf.CLIMB_TIME); queue.append(c + dir)
	return time
func same() -> int: # how many cells the walks of ten dwarves reach, -1 if one is wrong
	var sum := 0
	for d in m.dwarves.slice(0, 10):
		var a = plain(d.cellp); var b = w.walk(d.cellp); var k := 0
		if a.size() != b.time.size(): return -1
		for c in a: # in the same order, too
			if b.rank[w.idx(c.x, c.y)] != k or b.time[k] != a[c]: return -1
			k += 1
		sum += k
	return sum
func _process(_d) -> bool:
	n += 1
	if n < 3: return false
	w = m.world; m.set_process(false); w.water.clear(); w._soak(); var s = same(); ck("same as a fresh search, %d cells" % s, s > 1000)
	var from = m.dwarves[0].cellp; ck("kept", is_same(w.walk(from), w.walk(from)))
	var free := []
	for i in World.W * World.H:
		if w.cell[i] != World.TUNNEL and w.cell[i] != 0 and free.size() < 12 and w.walk(from).rank[i - 1] >= 0: free.append(i)
	for i in free: w.dig(i % World.W, i / World.W)
	var after = same(); ck("after digging %d cells, %d" % [free.size(), after], free.size() == 12 and after > s and w.walk(from).rank[free[0]] >= 0)
	var way = w.walk(from); var mid := -1
	for i in World.W * World.H: if way.rank[i] == way.time.size() / 2: mid = i
	for i in [mid, mid - 1, mid + 1]: if w.cell[i] == World.TUNNEL: w.water[i] = 1.0
	w._soak(); var wet = same(); ck("in water, %d" % wet, w.soaked.size() > 0 and wet > 0 and wet < after and w.walk(from).rank[mid] < 0)
	w.water.clear(); w._soak(); ck("dry again", same() == after)
	return true
