extends SceneTree
# plays with a controller: args save, out dir
var m; var out
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func shot(f): await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(out + f)
func wait(n): for i in n: await process_frame
func btn(b, p): var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = p; Input.parse_input_event(e)
func tap(b): btn(b, true); await wait(3); btn(b, false); await wait(3)
func mouse(rel): var e := InputEventMouseMotion.new(); e.relative = Vector2(rel, 0); e.position = Vector2(300, 300); Input.parse_input_event(e); await wait(3)
func cell_at(c): return m.get_canvas_transform() * ((Vector2(c) + Vector2(0.5, 0.5)) * 16.0)
func go(p): m.pad.on = null; m.pad.at = p; m.pad.run(0.01, Vector2.ZERO, Vector2.ZERO, 0.0); await wait(3)
func _initialize():
	Fold.remember = false
	out = OS.get_cmdline_user_args()[1]
	load("res://src/main.gd").next_start = {"load": SaveGame.read(OS.get_cmdline_user_args()[0])}
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	play()
func play():
	await wait(5)
	var p = m.pad
	m.menu.visible = false; m.set_speed(1.0); m.playing = true
	ck("mouse first", not Keys.pad and m.hud.tool_btns["build"].text == "Build  [B]")
	await tap(JOY_BUTTON_A)
	ck("A wakes only", Keys.pad and not p.down and m.world.marked.size() >= 0 and Input.mouse_mode == Input.MOUSE_MODE_HIDDEN)
	ck("symbols", m.hud.tool_btns["build"].text == "Build  " + Keys.Y)
	await wait(20); shot("p_world.png"); await wait(2)
	# tree
	var before = p.at
	await tap(JOY_BUTTON_Y)
	ck("tree opens, first button chosen", m.hud.build_row.visible and p.on is Button)
	var first = p.on
	await tap(JOY_BUTTON_DPAD_RIGHT)
	ck("cross to the next", p.on != first and p.on.position.y == first.position.y and p.on.position.x > first.position.x)
	await wait(60); shot("p_tree.png"); await wait(2)
	ck("hovered and with a tooltip", root.gui_get_hovered_control() == p.on)
	await tap(JOY_BUTTON_RIGHT_SHOULDER); var y1 = p.on.position.y
	ck("shoulder: next part", y1 > first.position.y and m.hud.build_scroll.get_global_rect().intersects(p.on.get_global_rect()))
	await tap(JOY_BUTTON_LEFT_SHOULDER); ck("and back", p.on.position.y < y1)
	var seen := {}
	for i in 30: await tap(JOY_BUTTON_DPAD_DOWN); seen[p.on] = true; if i < 9: print("   ", p.on.text.replace("\n", " / "), p.on.global_position)
	ck("down through the tree: %d" % seen.size(), seen.size() > 4)
	for i in 40: await tap(JOY_BUTTON_DPAD_UP)
	await wait(30); ck("up stays with the buildings, title in sight", m.hud.tree.is_ancestor_of(p.on) and p.on.position.y == first.position.y and m.hud.build_scroll.scroll_vertical == 0)
	var strayed := false
	for x in 4:
		for i in 9: await tap(JOY_BUTTON_DPAD_DOWN)
		if x > 0: await tap(JOY_BUTTON_DPAD_RIGHT)
		m.hud.build_scroll.scroll_vertical += 60
		for i in 9:
			var y0 = p.on.position.y; await tap(JOY_BUTTON_DPAD_UP)
			if not m.hud.tree.is_ancestor_of(p.on) or p.on.position.y > y0: strayed = true
	ck("never on the head line", not strayed)
	p.on = null; p.at = m.hud.part_btns[1].get_global_rect().get_center(); await tap(JOY_BUTTON_DPAD_UP); ck("not even from there", p.on == null or m.hud.tree.is_ancestor_of(p.on))
	m.hud.build_scroll.scroll_vertical = 0; p.choose(first); await wait(3)
	var lit = func(): return m.hud.part_btns.map(func(b): return b.button_pressed)
	ck("Living lit", lit.call() == [true, false, false]); await tap(JOY_BUTTON_RIGHT_SHOULDER); ck("Production lit", lit.call() == [false, true, false]); await wait(20); shot("p_tree2.png"); await wait(2)
	await tap(JOY_BUTTON_RIGHT_SHOULDER); ck("Traps lit", lit.call() == [false, false, true]); await tap(JOY_BUTTON_RIGHT_SHOULDER); ck("stays at the end", lit.call() == [false, false, true] and m.hud.tree.is_ancestor_of(p.on))
	ck("shoulders shown", m.hud.part_keys.all(func(l): return l.visible))
	m.hud.build_scroll.scroll_vertical = 0
	# choose a storage and place it, twice with the shoulder
	m.res["stone"] = 5000; m.res["beams"] = 500; m.res["wood"] = 500; m.res["blocks"] = 500
	p.choose(m.hud.build_btns["storage"]); await wait(3)
	await tap(JOY_BUTTON_A)
	ck("A chooses", m.build_type == "storage" and not m.hud.build_row.visible)
	ck("pointer is back", p.at.distance_to(before) < 1.0)
	await wait(10); shot("p_place.png"); await wait(2)
	await tap(JOY_BUTTON_B); ck("B: dig", m.mode == "dig")
	# mark a rectangle in the rock with A held and the cross
	var w = m.world; var c = null
	for y in range(w.dug.position.y, w.dug.end.y + 6):
		for x in range(w.dug.position.x, w.dug.end.x + 6):
			if c != null: break
			var good := true
			for a in 3: for b in 2:
				var t = w.get_c(x + a, y + b)
				if not w.is_solid(t) or t == World.MANTLE or w.marked.has(w.idx(x + a, y + b)) or w.pocket_at(Vector2i(x + a, y + b)) >= 0: good = false
			if good and Rect2(200, 330, root.get_visible_rect().size.x - 400, 400).has_point(cell_at(Vector2i(x, y))): c = Vector2i(x, y)
	ck("place to dig %s" % [c], c != null)
	var n0 = w.marked.size()
	await go(cell_at(c)); ck("pointer on the cell", m.mouse_cell() == c)
	btn(JOY_BUTTON_A, true); await wait(3)
	await tap(JOY_BUTTON_DPAD_RIGHT); await tap(JOY_BUTTON_DPAD_RIGHT); await tap(JOY_BUTTON_DPAD_DOWN)
	shot("p_drag.png"); await wait(2)
	btn(JOY_BUTTON_A, false); await wait(3)
	ck("3 x 2 marked: %d" % (w.marked.size() - n0), w.marked.size() - n0 >= 5)
	await tap(JOY_BUTTON_X); ck("X: cancel", m.mode == "cancel")
	n0 = w.marked.size(); await go(cell_at(c)); btn(JOY_BUTTON_A, true); await wait(2); await tap(JOY_BUTTON_DPAD_RIGHT)
	await tap(JOY_BUTTON_B); btn(JOY_BUTTON_A, false); await wait(3)
	ck("B drops a drag", w.marked.size() >= n0 - 1 and m.drag_from.x < 0)
	await tap(JOY_BUTTON_X); ck("X again: dig", m.mode == "dig")
	# select a building, go to its panel, order a level
	var hit = null
	for b in w.buildings: if b.built and b.can_upgrade() and b.needs_worker(): hit = b; break
	m.cam.position = Vector2(hit.rect.get_center()) * 16.0; await wait(3)
	await go(cell_at(hit.rect.position)); await tap(JOY_BUTTON_A)
	ck("building chosen", m.selected == hit); await wait(8)
	await tap(JOY_BUTTON_DPAD_DOWN); ck("cross into its panel", p.on and m.hud.work_panel.is_ancestor_of(p.on))
	await wait(45); shot("p_panel.png"); await wait(2)
	await tap(JOY_BUTTON_B); ck("B leaves it", m.selected == null and p.on == null and m.mouse_cell() == hit.rect.position)
	# time, zoom, view
	await tap(JOY_BUTTON_BACK); ck("view: pause", m.speed == 0.0)
	var at0 = p.at; p.run(0.05, Vector2(1, 0), Vector2.ZERO, 0.0); ck("pointer moves in the pause", p.at.x > at0.x + 20)
	await tap(JOY_BUTTON_BACK); ck("goes on", m.speed == 1.0)
	await tap(JOY_BUTTON_RIGHT_STICK); ck("twice the speed", m.speed == 2.0); await tap(JOY_BUTTON_RIGHT_STICK); await tap(JOY_BUTTON_RIGHT_STICK); ck("around", m.speed == 1.0)
	m.world.keep_site = null; m.keep_later = null; m.raid.keep_hp = m.raid.max_hp(); await tap(JOY_BUTTON_LEFT_STICK); ck("nothing to repair", not m.repairing() and m.hud.flash_text == "The keep is whole")
	m.raid.keep_hp = 20.0; var had = m.res.stone; m.res.stone = 0; await tap(JOY_BUTTON_LEFT_STICK); ck("repair too dear", not m.repairing() and m.hud.flash_text.begins_with("Repairs need")); m.res.stone = maxi(had, 100)
	await tap(JOY_BUTTON_LEFT_STICK); ck("left stick repairs", m.repairing()); m.hud._refresh_defence(); m.world.keep_site = null; m.raid.keep_hp = m.raid.max_hp()
	var z = m.cam.zoom.x; p.run(0.05, Vector2.ZERO, Vector2.ZERO, 1.0); ck("trigger zooms", m.cam.zoom.x > z)
	var cx = m.cam.position; p.run(0.05, Vector2.ZERO, Vector2(-1, 0), 0.0); p.run(0.05, Vector2.ZERO, Vector2(-1, 0), 0.0); ck("right stick moves the view", m.cam.position != cx)
	# chip opens under the pointer, the cross goes into it
	await go(m.hud.wave_box.chip.get_global_rect().get_center()); await wait(20)
	ck("chip opens", m.hud.wave_box.full.visible)
	await tap(JOY_BUTTON_DPAD_RIGHT); ck("cross to the horn", p.on == m.hud.horn_btn); await wait(45); shot("p_wave.png"); await wait(2)
	await go(Vector2(900, 500))
	# menu
	await tap(JOY_BUTTON_START); ck("menu", m.menu.visible and p.on is Button and p.on.text == "Resume")
	await wait(4); shot("p_menu.png"); await wait(2)
	for i in 9:
		if p.on.text != "Controls": await tap(JOY_BUTTON_DPAD_DOWN)
	ck("down to controls", p.on.text == "Controls"); await tap(JOY_BUTTON_A); ck("page", m.menu.title.text == "Controls"); await wait(4); shot("p_controls.png"); await wait(2)
	await mouse(20); ck("mouse takes over", not Keys.pad and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and m.hud.tool_btns["build"].text == "Build  [B]"); await wait(3); shot("p_controls2.png"); await wait(2)
	await tap(JOY_BUTTON_B); ck("B: back to the menu", m.menu.visible and m.menu.title.text == "Summit Keep")
	m.menu.show_settings(m.menu.show_pause); await wait(5)
	var v = Sound.levels["Master"]; await tap(JOY_BUTTON_DPAD_LEFT); ck("volume %.2f to %.2f" % [v, Sound.levels["Master"]], Sound.levels["Master"] < v); await tap(JOY_BUTTON_DPAD_RIGHT)
	await tap(JOY_BUTTON_DPAD_DOWN); ck("next slider", p.on is Slider); shot("p_sound.png"); await wait(2)
	Sound.set_level("Master", v)
	m.menu.show_pause(); await wait(4); await tap(JOY_BUTTON_START); ck("start closes", not m.menu.visible)
	# lightning
	m.raid.timer = 0.0; for i in 4000:
		await process_frame
		if m.raid.elves.any(func(e): return m.raid.smite_error(e) == ""): break
	if m.menu.visible: m.menu.ready_at = 0; m.menu.close()
	m.set_speed(1.0); m.res["gold"] = 1000; await wait(4)
	m.selected = null; m.set_mode("dig"); await tap(JOY_BUTTON_LEFT_SHOULDER); ck("shoulder: lightning", m.mode == "smite")
	for d in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
		if m.raid.smite_target(m.mouse_place()) == null: await tap(d)
	ck("cross finds an elf", m.raid.smite_target(m.mouse_place()) != null)
	await tap(JOY_BUTTON_A); ck("picked", m.smite_elf != null); shot("p_smite.png"); await create_timer(0.35, true, false, true).timeout
	var g = m.res["gold"]; await tap(JOY_BUTTON_A); ck("struck", m.res["gold"] < g)
	Input.joy_connection_changed.emit(0, false); await wait(3); ck("unplugged: menu, mouse", m.menu.visible and not Keys.pad)
	quit()
