extends SceneTree
# no arguments: the game starts as for a player
var m; var n := 0; var o := OS.get_environment("OUTD"); var c0 := 0.0
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize(): m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func shot(f): await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(o + f)
func intro(): return m.get_children().filter(func(c): return c is Intro)
func key(k): var e := InputEventKey.new(); e.keycode = k; e.pressed = true; Input.parse_input_event(e)
var step := 0; var i2; var ms := 0; var shots := {0.45: "i1.png", 0.9: "i2.png", 2.2: "i3.png"}
func _process(_d) -> bool:
	n += 1
	if n == 5: ck("intro first, game does not run", intro().size() == 1 and not m.playing and m.speed == 0.0); c0 = m.clock; ms = Time.get_ticks_msec()
	if n < 6: return false
	if step == 0:
		for t in shots.keys(): if intro().size() and intro()[0].t > t: shot(shots[t]); shots.erase(t)
		if intro().is_empty() or n > 3000: ck("then the title, after %.1f s" % ((Time.get_ticks_msec() - ms) / 1000.0), intro().is_empty() and m.menu.visible and m.menu.on_title and m.menu.scene.visible and m.menu.scene.texture != null); key(KEY_ESCAPE); key(KEY_SPACE); step = n
		return false
	var k = n - step
	if k == 5: ck("title cannot be closed by a key", m.menu.visible and not m.playing); shot("t.png")
	if k == 8: m.menu.show_settings(m.menu.show_start)
	if k == 12: shot("ts.png")
	if k == 15: var i = Intro.new(); m.add_child(i); i.setup(m); i.last = Time.get_ticks_msec(); ms = i.last; key(KEY_SPACE)
	if k > 15 and (intro().is_empty() or k > 900): ck("a key skips it, %.1f s" % ((Time.get_ticks_msec() - ms) / 1000.0), intro().is_empty() and Time.get_ticks_msec() - ms < 1500); ck("no autosave from the title, clock stands", m.clock == c0); return true
	return false
