extends SceneTree
var m; var n := 0; var a; var kinds := ["bulwark", "rider", "witch"]; var k := -1; var step := 0; var wait := 0; var at := 0
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize():
	a = OS.get_cmdline_user_args(); load("res://src/main.gd").next_start = {"load": SaveGame.read(a[0])}
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func shot(f): await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(a[1] + f)
func crossed(x) -> bool: return x.get_children().any(func(c): return (c is TextureRect and c.material != null) or crossed(c))
func key(c): var e := InputEventKey.new(); e.keycode = c; e.pressed = true; Input.parse_input_event(e)
func texts(x) -> String:
	var s := ""
	for c in x.get_children(): s += (c.text + "\n" if c is Label or c is Button else "") + texts(c)
	return s
func _process(_d) -> bool:
	n += 1; var r = m.raid
	if n < 4: m.menu.visible = false; return false
	if n == 4: m.pages = false; r.wave = 5; r.boss_due = 6; r.bosses = 0; r.elves.clear(); r.queue = []; r.next_for = 0; r.start_wave(); ck("no page in scripted games", not m.menu.visible); m.pages = true; r.elves.clear(); r.queue = []; r.wave = 5; r.theme = "mixed"; k = 0; step = 0; return false
	if n < at: return false
	var kind = kinds[k % 3]
	match step:
		0:
			m.set_speed(2.0); r.elves.clear(); r.queue = []; r.boss_due = r.wave + 1; r.next_for = 0; r.bosses = k; r.start_wave()
			ck("%s speaks, game stands: %s" % [kind, m.menu.title.text], m.menu.visible and m.speed == 0.0 and texts(m.menu.box).contains(BossTalk.comes(kind, k >= 3).left(20))); m.menu.close(); ck("cannot be clicked away by chance", m.menu.visible); at = n + 45; step = 1
		1:
			shot("b%d_1.png" % k); at = n + 3; step = 2
		2: key(KEY_SPACE); at = n + 3; step = 3
		3:
			ck("goes on as fast as before", not m.menu.visible and m.speed == 2.0)
			var e = Elf.new(kind); e.s = 20.0; e.hp = 0.0 if k != 4 else 100.0; r.elves.clear(); r.elves.append(e); r.queue = []
			if k == 4: e.siege = 99.0
			at = n + 2; step = 4; wait = 0
		4:
			wait += 1
			if m.menu.visible or wait > 400:
				var t = texts(m.menu.box); ck("%s after the wave: %s" % [kind, m.menu.title.text], m.menu.visible and r.calm() and (t.contains("got away") if k == 4 else t.contains("beaten")))
				if k < 3: ck("tells of the pick and buildings", t.contains(World.PICK_NAME[k + 1]) and (t.contains("New to build") or Building.DEPTH.values().count(k + 1) == 0))
				ck("grey and crossed out only when beaten", crossed(m.menu.box) == (k != 4))
				ck("plans are known", r.bosses == k + (0 if k == 4 else 1)); print(t); at = n + 45; step = 5
		5: shot("b%d_2.png" % k); at = n + 3; step = 6
		6:
			m.menu.close(); ck("closed", not m.menu.visible and m.tale.is_empty()); k += 1; step = 0
			if k == 5: step = 7
		7: m.menu.show_boss("king", "Wave 15: the Fallen king", BossTalk.comes("king", false), Elf.KINDS["king"]["hint"], "Let them come!"); at = n + 40; step = 8
		8: shot("k1.png"); at = n + 3; step = 9
		9: m.menu.ready_at = 0; m.menu.show_win(); at = n + 5; step = 10
		10: shot("k2.png"); at = n + 3; step = 11
		11: return true
	return false
