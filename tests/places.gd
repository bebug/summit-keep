extends SceneTree
# places for saved games, and full screen. No arguments: with some the game does not save by itself
var m; var a; const Main2 := preload("res://src/main.gd")
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func wait(n): for i in n: await process_frame
func shot(f): await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(a[2] + f)
func texts(): return m.menu.box.get_children().filter(func(c): return c is Button).map(func(b): return b.text)
func press(t):
	for b in m.menu.box.get_children():
		if b is Button and b.text.contains(t): b.pressed.emit(); return
	ck("button " + t + " in " + str(texts()), false)
func put(from, to): var f := FileAccess.open(to, FileAccess.WRITE); f.store_buffer(FileAccess.get_file_as_bytes(from)); f.close()
func there(p): return FileAccess.file_exists(p)
func start(what): # as the game does after a reload
	if m: m.queue_free(); await wait(2)
	Main2.next_start = what; Intro.seen = true; m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); current_scene = m; await wait(3)
func fresh(): await wait(4); m = current_scene; await wait(3)
func empty(): for p in range(1, 6): SaveGame.clear(p)
func _initialize(): a = [OS.get_environment("SAVES") + "wave10.dat", OS.get_environment("SAVES") + "wave14.dat", OS.get_environment("OUTD")]; play()
func play():
	await wait(1); m = null
	if not OS.get_user_data_dir().replace("\\", "/").contains("summit-keep-tests"): print("FAIL not in the folder of a player"); quit(); return
	empty()
	# old files: two mountains get two places
	put(a[0], SaveGame.OLD_MANUAL); put(a[1], SaveGame.OLD_AUTO); SaveGame.adopt()
	ck("two mountains, two places", SaveGame.taken() == [1, 2] and there("user://save_1.dat") and there("user://auto_2.dat") and not there(SaveGame.OLD_MANUAL) and not there(SaveGame.OLD_AUTO))
	ck("nothing changed", FileAccess.get_file_as_bytes("user://save_1.dat") == FileAccess.get_file_as_bytes(a[0]) and FileAccess.get_file_as_bytes("user://auto_2.dat") == FileAccess.get_file_as_bytes(a[1]))
	empty(); put(a[0], SaveGame.OLD_MANUAL); put(a[0], SaveGame.OLD_AUTO); SaveGame.adopt(); ck("one mountain, one place", SaveGame.taken() == [1] and SaveGame.files(1).size() == 2)
	for p in range(2, 6): put(a[1], SaveGame.manual(p))
	put(a[0], SaveGame.OLD_MANUAL); SaveGame.adopt(); ck("no room: old file stays", there(SaveGame.OLD_MANUAL)); DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.OLD_MANUAL)); empty()
	# title
	await start({}); ck("title without saved games", not texts().any(func(t): return t.begins_with("Load") or t.begins_with("Continue")))
	press("New mountain"); await fresh(); ck("new mountain in place 1, no file yet", m.playing and m.place == 1 and SaveGame.taken().is_empty())
	m.menu.visible = false; m.clock = 111.0; ck("saves by hand", m.save_game() and SaveGame.files(1) == ["user://save_1.dat"]); m.save_game(true); ck("and by itself", SaveGame.files(1).size() == 2)
	# a second one from the menu
	m.res["stone"] = 77; m.menu.show_pause(); ck("menu %s" % [texts()], texts().has("Load game")); await wait(20); await shot("pl_pause.png")
	press("New mountain"); press("Start"); await fresh(); ck("second in place 2", m.place == 2 and m.clock < 5.0)
	ck("first was saved before", SaveGame.read(SaveGame.auto(1))["res"]["stone"] == 77)
	m.res["stone"] = 88; m.menu.show_pause(); press("Load game"); await wait(1); ck("list %s" % [texts()], texts().size() == 2 and texts()[0].begins_with("1.  Wave 0, ")); press("1."); ck("both files %s" % [texts()], texts().size() == 4)
	press("Load autosave"); await fresh(); ck("back in the first", m.place == 1 and m.res["stone"] == 77); ck("second was saved", SaveGame.read(SaveGame.auto(2))["res"]["stone"] == 88)
	# loading an earlier state of the same mountain must not overwrite anything
	m.save_game(); m.res["stone"] = 5; m.menu.show_pause(); press("Load game"); press("1."); press("Load game"); await fresh(); ck("same mountain: goes back", m.place == 1 and m.res["stone"] == 77 and SaveGame.read(SaveGame.auto(1))["res"]["stone"] == 77)
	# full
	for p in [3, 4, 5]: put(a[p % 2], SaveGame.auto(p))
	m.menu.show_pause(); press("New mountain"); press("Start"); await wait(1); ck("all taken %s" % [texts()], m.menu.title.text.begins_with("No room") and texts().size() == 6); await wait(20); await shot("pl_full.png")
	press("4."); ck("asks", m.menu.title.text == "Delete mountain 4?" and there(SaveGame.auto(4))); press("Back"); ck("no: nothing lost", SaveGame.taken().size() == 5)
	press("4."); press("Delete it"); await fresh(); ck("takes place 4", m.place == 4 and not there(SaveGame.auto(4)) and SaveGame.taken().size() == 4)
	# delete, broken file
	m.menu.show_pause(); press("Load game"); press("3."); press("Delete"); press("Delete it"); ck("deleted, back in the list", m.menu.title.text == "Load game" and not SaveGame.taken().has(3))
	var f := FileAccess.open(SaveGame.auto(3), FileAccess.WRITE); f.store_string("broken"); f.close(); m.menu.show_places(m.menu.show_pause); ck("broken one shows", texts().any(func(t): return t.begins_with("3.  Cannot be read"))); await wait(20); await shot("pl_list.png")
	press("3."); press("Load autosave"); await wait(2); ck("stays here, says why", m.place == 4 and m.menu.note.text.contains("cannot be read"))
	# defeat
	m.menu.close(); m.save_game(true); m.keep_lost(); ck("defeat %s" % [texts()], texts()[0].begins_with("Load autosave") and texts().has("Other mountains")); var t4 = FileAccess.get_file_as_bytes(SaveGame.auto(4))
	press("New mountain"); await wait(4); ck("a lost keep is not saved", FileAccess.get_file_as_bytes(SaveGame.auto(4)) == t4)
	empty()
	# full screen
	await start({}); var small = root.size; ck("starts in a window here", not View.full and root.mode == Window.MODE_WINDOWED)
	m.menu.show_settings(m.menu.show_start); await wait(20); await shot("pl_settings.png"); press("Full screen"); await wait(20); ck("full screen", View.full and root.mode == Window.MODE_FULLSCREEN and texts().has("Full screen: on"))
	View.full = false; View.setup(); ck("kept for the next time", View.full)
	var e := InputEventKey.new(); e.keycode = KEY_F11; e.pressed = true; Input.parse_input_event(e); await wait(20)
	ck("F11: window, button tells", not View.full and root.mode == Window.MODE_WINDOWED and texts().has("Full screen: off"))
	var desk = DisplayServer.screen_get_usable_rect(root.current_screen); ck("fits on the desktop %s, %s" % [root.size, desk], desk.encloses(Rect2i(root.position, root.size)))
	quit()
