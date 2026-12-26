class_name SaveGame
extends RefCounted
## Reads and writes saved games. One file holds the whole mountain.

const VERSION := 1
const MANUAL := "user://save.dat"
const AUTO := "user://autosave.dat"


static func write(main: Node, path: String) -> bool:
	var world: World = main.world
	var data := {
		"version": VERSION, "size": Vector2i(World.W, World.H), "world": world.to_save(),
		"dwarves": main.dwarves.map(func(d: Dwarf): return d.to_save()),
		"workers": world.buildings.map(func(b: Building): return main.dwarves.find(b.worker)),
		"raid": main.raid.to_save(), "keep_type": world.keep_site.type if world.keep_site else "",
		"keep_progress": world.keep_site.progress if world.keep_site else -1.0,
		"cam": main.cam.position, "zoom": main.cam.zoom.x}
	for k: String in main.SAVED:
		data[k] = main.get(k)
	# write next to the old file first, so that a crash never leaves half a save
	var tmp := path + ".tmp"
	var f := FileAccess.open_compressed(tmp, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return false
	f.store_var(data)
	var ok := f.get_error() == OK
	f.close()
	return ok and DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)) == OK


## The saved game, or {} if there is none or it does not fit this version.
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return {}
	var d: Variant = f.get_var()
	if not d is Dictionary or d.get("version") != VERSION or d.get("size") != Vector2i(World.W, World.H):
		return {}
	return d


## "26 Dec, 20:15", or "" without a file.
static func when(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var bias: int = Time.get_time_zone_from_system()["bias"] * 60
	var t := Time.get_datetime_dict_from_unix_time(FileAccess.get_modified_time(path) + bias)
	var month: String = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][t["month"] - 1]
	return "%d %s, %02d:%02d" % [t["day"], month, t["hour"], t["minute"]]


static func newest() -> String:
	var best := ""
	for p in [MANUAL, AUTO]:
		if FileAccess.file_exists(p) and (best == "" or FileAccess.get_modified_time(p) > FileAccess.get_modified_time(best)):
			best = p
	return best
