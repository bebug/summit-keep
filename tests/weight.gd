extends SceneTree
var m; var a
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize():
	a = OS.get_cmdline_user_args(); Fold.remember = false
	load("res://src/main.gd").next_start = {"load": SaveGame.read(a[0])}
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); play()
func shot(f): await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(a[1] + f)
func fr(n): for i in n: await process_frame
func secs(s): var t = Time.get_ticks_msec(); while Time.get_ticks_msec() - t < s * 1000: await process_frame
func look(p, z): m.cam.zoom = Vector2.ONE * z; m.cam.position = p * 16.0; await fr(2)
func play():
	Bounce.calm = false; await fr(10); var r = m.raid; var h = m.hud
	ck("numbers right from the start", int(h.shown["gold"]) == m.res["gold"]); r.elves.clear(); r.queue = ["scout"]; r.spawn_t = 9999.0; r.wave = 11
	# blow
	m.set_speed(2.0); var s = r.length - 9.0; var e = Elf.new("captain"); e.s = s; e.hp = 1e5; e.max_hp = 1e5; e.pace = 0.01; r.elves.append(e)
	await look(r.at(s), 2.4); m.res["gold"] = 5000; await secs(1.2)
	r.smite(e, 2.0); ck("stands still", Engine.time_scale < 0.1 and m.speed == 2.0); var t = Time.get_ticks_msec(); await fr(1); var most := 0.0
	while m.still_to > 0: await process_frame
	ck("for %d ms, then as fast as before" % (Time.get_ticks_msec() - t), Time.get_ticks_msec() - t in range(80, 260) and Engine.time_scale == 2.0)
	for i in 12: await process_frame; most = maxf(most, m.cam.offset.length())
	ck("shakes by %.1f" % (most * m.cam.zoom.x), most > 0.2)
	var late = Time.get_ticks_msec() + 5 >= m.still_next # a slow computer: the break is over, so it may stand still again
	m.impact(r.at(s), 0.3, 60); ck("not twice in a row", late or Engine.time_scale == 2.0); await secs(0.6)
	m.impact(r.at(s), 0.3, 200); m.set_speed(0.0); await fr(3); ck("pause wins", Engine.time_scale == 0.0 and m.still_to == 0); m.set_speed(1.0); await secs(0.6)
	m.impact(Vector2(-200, 0), 1.0, 60); ck("nothing out of sight", Engine.time_scale == 1.0)
	# loot
	r.elves.clear()
	for k in 5: var x = Elf.new(["scout", "warrior", "ironclad", "warrior", "captain"][k]); x.s = s - k * 3.0; x.hp = 0.0; r.elves.append(x)
	r.queue = ["scout"]; await look(r.at(s - 5.0), 2.4); await secs(0.7); var ly = m.loot_view.lying
	ck("%d nuggets lie on the path" % ly.size(), ly.size() >= 8 and ly.all(func(c): return absf(c.to.x / 16.0 - r.at(s - 6.0).x) < 14.0)); await shot("w_lie.png")
	m.res["gold"] = 100; await secs(1.0); ck("counted down", h.shown["gold"] == 100.0)
	r.loot = 200; m.pages = false; var z = Elf.new("scout"); z.s = s; z.hp = 0.0; r.elves.append(z); r.queue = []; while not r.calm(): await process_frame
	await fr(2); var now = m.res["gold"]; ck("paid at once: %d, shown %d" % [now, h.shown["gold"]], now >= 200 and h.shown["gold"] < 110.0); m.set_speed(0.0); await secs(0.5); await shot("w_fly.png")
	await secs(1.6); ck("shown %d in the end, also in the pause" % h.shown["gold"], h.shown["gold"] == m.res["gold"] and m.loot_view.held == 0 and m.loot_view.lying.is_empty() and m.loot_view.flying.is_empty())
	m.set_speed(1.0); now = m.res["gold"]; r.sound_horn(); await fr(2); ck("horn: gold flies from the button", m.res["gold"] > now and m.loot_view.flying.size() == 6); await secs(0.4); await shot("w_horn.png"); await secs(1.5); ck("arrived", h.shown["gold"] == m.res["gold"])
	# buildings
	r.elves.clear(); r.queue = ["scout"]; r.spawn_t = 9999.0; var b = m.world.buildings.filter(func(x): return x.type in ["kitchen", "sawmill", "storage"])[0]
	await look(Vector2(b.rect.get_center()), 4.0); b.built = false; await fr(3); m.finish_site(b, m.dwarves[0]); ck("finished", b.built and Time.get_ticks_msec() - b.landed < 50)
	for k in 3: b.landed = Time.get_ticks_msec() - [20, 150, 260][k]; await shot("w_land%d.png" % k)
	await secs(0.6); var up = Building.new("upgrade", b.rect); up.target = b; b.ordered = 1; var lv = b.level; m.finish_site(up, m.dwarves[0]); ck("next level", b.level == lv + 1); await secs(0.08); await shot("w_up.png"); await secs(0.8); await shot("w_rest.png")
	# less motion
	Bounce.calm = true; m.impact(m.cam.position / 16.0, 1.0, 100); m.loot_view.drop(r.at(s), s, 5); m.loot_view.pay(50); await fr(2)
	ck("less motion", Engine.time_scale == 1.0 and m.cam.offset == Vector2.ZERO and m.loot_view.lying.is_empty() and m.loot_view.held == 0); Bounce.calm = false; quit()
