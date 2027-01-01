extends SceneTree
# the first harm to the keep stops the game and explains lightning, once per mountain; and how much health elves have
var m; var n := 0; var t0 := 0
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize(): seed(5); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func press(text): for b in m.menu.box.get_children(): if b is Button and b.text == text: b.pressed.emit()
func _process(_d) -> bool:
	n += 1; var r = m.raid
	if n < 3: return false
	if n == 3:
		m.set_process(false); r.set_process(false); m.menu.visible = false; r.wave = 1; r.timer = 1e6; r.spawn_t = 0.0; r.queue = ["scout", "scout"]; m.set_speed(2.0)
		r._run_wave(0.01); ck("a scout of the first wave: 20 x 2 x 1.2 x 0.85", is_equal_approx(r.elves[0].max_hp, 40.8))
		r.wave = 30; r.queue = ["king"]; r.spawn_t = 0.0; r.pack_left = 0; r._run_wave(0.01); ck("the king, too", is_equal_approx(r.elves[-1].max_hp, 280.0 * Raid.toughness(30) * 1.2 * 0.85)); r.wave = 1; r.elves.pop_back()
		m.pages = false; r.hurt_keep(1.0); ck("not in scripted games", not m.menu.visible and m.tips.is_empty())
		m.pages = true; r.hurt_keep(1.0); ck("the game stops and explains", m.menu.visible and m.speed == 0.0 and m.menu.title.text == "The elves strike at the keep!"); t0 = Time.get_ticks_msec()
		press("Aim lightning"); ck("not closed by a hasty click", m.menu.visible and m.mode != "smite")
	if n == 3 or Time.get_ticks_msec() - t0 < 700: return false
	press("Aim lightning"); ck("aims, the game goes on as fast as before", not m.menu.visible and m.mode == "smite" and m.speed == 2.0)
	ck("the gate is in view", m.view_rect().has_point(r.at(r.length) * World.CELL))
	r.hurt_keep(1.0); ck("only once", not m.menu.visible)
	SaveGame.write(m, "user://t_tip.dat"); var d = SaveGame.read("user://t_tip.dat"); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://t_tip.dat")); ck("saved", d["tips"] == ["lightning"])
	m.tips = []; r.hurt_keep(1e9); ck("no tip when the keep falls", m.menu.title.text == "The keep has fallen" and m.tips.is_empty()); return true
