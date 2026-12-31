extends SceneTree
# springs: boxes, buttons, numbers, less motion. Never writes settings
var m; var a
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize():
	a = OS.get_cmdline_user_args(); Fold.remember = false
	load("res://src/main.gd").next_start = {"load": SaveGame.read(a[0])}
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); play()
func img(): await RenderingServer.frame_post_draw; return root.get_texture().get_image()
func shot(f): (await img()).save_png(a[1] + f)
func fr(n): for i in n: await process_frame
func secs(s): var t = Time.get_ticks_msec(); while Time.get_ticks_msec() - t < s * 1000: await process_frame
func diff(x, y, r: Rect2i) -> float:
	var d := 0.0; var n := 0
	for yy in range(r.position.y, r.end.y, 9):
		for xx in range(r.position.x, r.end.x, 9): d += absf(x.get_pixel(xx, yy).r - y.get_pixel(xx, yy).r); n += 1
	return d / n
func mouse(p, press = null):
	var e = InputEventMouseMotion.new() if press == null else InputEventMouseButton.new()
	e.position = p; e.global_position = p
	if press != null: e.button_index = 1; e.pressed = press
	root.push_input(e, true)
func play():
	Bounce.calm = false; await fr(5); m.set_speed(0.0); await secs(0.4)
	var bare = await img()
	# menu
	m.menu.show_pause(); var most := 0.0; var least := 9.0; var t = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 400: await process_frame; most = maxf(most, m.menu.mid.offset_transform_scale.x); least = minf(least, m.menu.mid.offset_transform_scale.x)
	ck("menu springs while paused: %.2f to %.2f" % [least, most], least < 0.98 and most > 1.005 and m.menu.mid.offset_transform_scale == Vector2.ONE and m.menu.mid.modulate.a == 1.0)
	await shot("sp_menu.png"); var full = await img(); var mid = Rect2i(root.size / 2 - Vector2i(150, 150), Vector2i(300, 300))
	m.menu.close(); ck("closed at once for the game", not m.menu.visible and m.speed > 0.0); m.set_speed(0.0); await fr(1)
	if m.menu.mid.has_meta("spring"): m.menu.mid.get_meta("spring").pause()
	var gh = await img(); print("  ghost differs from bare by ", diff(gh, bare, mid), " full by ", diff(full, bare, mid)); ck("its picture is still seen", m.menu.mid.has_meta("ghost") and diff(gh, bare, mid) > 0.02)
	m.menu.mid.get_meta("spring").play(); await secs(0.3); var end = await img(); ck("and then gone: %.4f" % diff(end, bare, mid), not m.menu.mid.has_meta("ghost") and diff(end, bare, mid) < 0.02)
	# shown again while it closes, with a line that was hidden meanwhile
	m.menu.show_pause("Words"); await secs(0.3); m.menu.close(); await fr(2); m.menu.show_pause(); await secs(0.35); m.set_speed(0.0)
	ck("same picture when opened during closing: %.4f" % diff(await img(), full, mid), diff(await img(), full, mid) < 0.02); m.menu.close(); m.set_speed(0.0); await secs(0.3)
	# build tree
	m.set_mode("build"); await secs(0.35); await shot("sp_tree.png"); ck("tree stands", m.hud.build_row.offset_transform_scale == Vector2.ONE)
	var y0 = m.hud.build_scroll.scroll_vertical; m.hud._jump(600.0); await secs(0.4); ck("glides while paused", m.hud.build_scroll.scroll_vertical > y0 + 300)
	var b = m.hud.build_btns["house"]; m.hud._jump(0.0); await secs(0.4)
	mouse(b.get_global_rect().get_center()); await secs(0.2); var r0 = b.get_global_rect(); ck("grows under the mouse: %.3f, same place" % b.offset_transform_scale.x, b.offset_transform_scale.x > 1.01 and b.get_global_rect() == r0); await shot("sp_hover.png")
	mouse(b.get_global_rect().get_center(), true); await secs(0.1); ck("gives way: %.3f" % b.offset_transform_scale.x, b.offset_transform_scale.x < 0.97)
	mouse(b.get_global_rect().get_center(), false); await fr(1); ck("click counts at once", m.build_type == "house" and not m.hud.build_row.visible); await fr(2); await shot("sp_go.png"); await secs(0.4)
	ck("rest again", b.offset_transform_scale == Vector2.ONE and m.hud.place_bar.offset_transform_scale == Vector2.ONE); m.set_mode("dig"); 
	most = 0.0; t = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 300: await process_frame; most = maxf(most, m.hud.tool_btns["dig"].offset_transform_scale.x)
	ck("chosen by key: hops to %.2f" % most, most > 1.05 and m.hud.tool_btns["dig"].offset_transform_scale == Vector2.ONE)
	# numbers
	m.hud.visible = false; var r = m.raid; r.elves.clear(); r.queue = []; var p = r.at(r.length - 9.0) * 16.0
	m.cam.zoom = Vector2.ONE * 4.0; m.cam.position = p; var o = m.overlay; o.hits.clear(); o.sparks.clear()
	for k in 5: m.show_damage(p + Vector2(0, -26), [12, 7, 85, 9, 340][k], [0.05, 0.02, 0.3, 0.03, 0.7][k]); m.cam.position = p; await secs(0.1)
	m.cam.position = p; print("  cam ", m.cam.position, " p ", p, " n ", o.hits.map(func(h): return h.p)); await shot("sp_num.png"); ck("both ways, sizes %s" % [o.hits.map(func(h): return h.s)], o.hits.any(func(h): return h.v.x < 0) and o.hits.any(func(h): return h.v.x > 0) and o.hits[4].s > o.hits[1].s and o.sparks.size() > 10)
	await secs(1.1); ck("all gone", o.hits.is_empty() and o.sparks.is_empty())
	# less motion
	Bounce.calm = true; m.hud.visible = true; m.menu.show_settings(m.menu.show_pause); await fr(1); ck("less motion: stands at once", m.menu.mid.offset_transform_scale == Vector2.ONE and m.menu.mid.modulate.a == 1.0); await fr(3); await shot("sp_set.png")
	m.menu.close(); await fr(2); ck("no picture left", not m.menu.mid.has_meta("ghost")); m.shake = 1.0; m.show_damage(p, 5.0, 0.5); await fr(2); ck("no shaking, numbers rise", m.cam.offset == Vector2.ZERO and o.hits[0].v.x == 0.0 and o.sparks.is_empty())
	Bounce.calm = false; quit()
