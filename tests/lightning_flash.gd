extends SceneTree
# strokes every 0.1 s of real time: how often does the sky light up?
var m; var t0 := 0; var lit := 0; var was := 0.0; var next := 0; var n := 0
func _initialize(): m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func _process(_d) -> bool:
	n += 1
	if n < 5: return false
	var now := Time.get_ticks_msec()
	if t0 == 0: t0 = now
	if now >= next: next = now + 100; m.storm.strike(Vector2(500, 500))
	if m.storm.flash > was + 0.3: lit += 1
	was = m.storm.flash
	if now - t0 > 4000: print("ok   " if lit <= 11 and lit >= 8 else "FAIL ", "lit up ", lit, " times in 4 s"); return true
	return false
