extends SceneTree
# music: title, calm and raid, going on after a wave, breaks, levels
var M: Music
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func secs(s): await create_timer(s, true, false, true).timeout
func now(): return M.player.stream.resource_path.get_file().get_basename() if M.player else ""
func _initialize(): play()
func play():
	await process_frame
	for k in ["title", "calm", "raid"]: ck("there is a piece: " + k, Music.find("res://music").has(k))
	Music.want(root, "title"); M = Music.me; await secs(0.5); ck("title plays", now() == "title" and M.player.playing)
	Music.want(root, "calm"); await secs(2.0); ck("calm plays, softer", now() == "calm" and absf(M.player.volume_linear - db_to_linear(Music.LEVEL["calm"])) < 0.01)
	M.player.seek(60.0); await secs(0.4); var p = M.player
	Music.want(root, "raid"); await secs(0.4); ck("raid plays, calm fades", now() == "raid" and is_instance_valid(p) and p.volume_linear < 0.6)
	await secs(3.0); ck("calm is gone, raid at its level", not is_instance_valid(p) and absf(M.player.volume_linear - db_to_linear(Music.LEVEL["raid"])) < 0.01)
	M.player.seek(M.player.stream.get_length() - 0.3); await secs(1.2); ck("raid again without a break", now() == "raid" and M.player.get_playback_position() < 2.0)
	Music.want(root, "calm"); await secs(0.4); var at = M.player.get_playback_position(); ck("calm goes on at %.1f" % at, now() == "calm" and at > 60.0 and at < 62.0)
	M.player.seek(M.player.stream.get_length() - 0.3); await secs(1.2); ck("then a break of %.0f s" % M.rest_t, M.player == null and M.rest_t > 4.0)
	Music.want(root, "raid"); await secs(0.2); Music.want(root, "calm"); await secs(0.4); ck("after its end it begins anew", now() == "calm" and M.player.get_playback_position() < 2.0)
	M.player.seek(M.player.stream.get_length() - 5.0); await secs(0.3); Music.want(root, "raid"); await secs(0.2); Music.want(root, "calm"); await secs(0.4); ck("so close to its end, too", M.player.get_playback_position() < 2.0)
	quit()
