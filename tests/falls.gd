extends SceneTree
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize():
	var w = World.new(); w.generate(7); var x = w.hall.position.x + 7; var y = w.hall.end.y
	for k in 20: w._open(Vector2i(x, y + k))
	for k in range(-2, 3): w._open(Vector2i(x + k, y + 19))
	w.water[w.idx(x, y - 1)] = 1.5; w.flow(0.05)
	ck("at the bottom after one step", w.depth(Vector2i(x, y + 19)) > 0.9)
	ck("nothing hangs in the shaft", range(0, 17).all(func(k): return w.depth(Vector2i(x, y + k)) == 0.0))
	ck("nothing lost on the way", absf(w.water.values().reduce(func(a, b): return a + b, 0.0) - 1.5) < 0.01); ck("fall is shown", w.falls.size() >= 17)
	for k in 200:
		w.flow(0.05)
		for i in w.water: if w._room(i + 240): ck("hangs in the air", false)
	ck("fall over, water stays", w.falls.is_empty() and w.water.size() == 5); quit()
