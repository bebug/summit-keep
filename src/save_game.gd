class_name SaveGame
extends RefCounted
## Reads and writes saved games. One file holds the whole mountain. Every mountain has a place of its own
## with two files: what the player saved, and what the game saved by itself.

const VERSION := 1
const PLACES := 5
const OLD_MANUAL := "user://save.dat"  ## from the time when there was only one place
const OLD_AUTO := "user://autosave.dat"


static func manual(place: int) -> String:
	return "user://save_%d.dat" % place


static func auto(place: int) -> String:
	return "user://auto_%d.dat" % place


static func place_of(path: String) -> int:
	return int(path.get_file().get_basename().get_slice("_", 1))


## The files of this place, the latest first.
static func files(place: int) -> Array:
	var out := [auto(place), manual(place)].filter(FileAccess.file_exists)
	out.sort_custom(func(a: String, b: String): return FileAccess.get_modified_time(a) > FileAccess.get_modified_time(b))
	return out


static func taken() -> Array:
	return range(1, PLACES + 1).filter(func(p: int): return not files(p).is_empty())


## The first empty place, or 0.
static func free_place() -> int:
	for p in range(1, PLACES + 1):
		if files(p).is_empty():
			return p
	return 0


static func clear(place: int) -> void:
	for path: String in files(place):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## Gives the files from the time with a single place a new one each, or a common one if they hold the same mountain.
static func adopt() -> void:
	var old := [OLD_MANUAL, OLD_AUTO].filter(FileAccess.file_exists)
	if old.is_empty():
		return
	var same: bool = old.size() == 2 and _mountain(OLD_MANUAL) == _mountain(OLD_AUTO)
	var place := 0
	for path: String in old:
		if place == 0 or not same:
			place = free_place()
		if place == 0:
			return  # stays where it is until there is room
		var to := manual(place) if path == OLD_MANUAL else auto(place)
		DirAccess.rename_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(to))


## Tells mountains apart.
static func _mountain(path: String) -> Variant:
	return read(path).get("raid", {}).get("fate")


## "Wave 10, 22 dwarves"
static func about(path: String) -> String:
	var d := read(path)
	if d.is_empty():
		return "Cannot be read"
	return "Wave %d, %d dwarves" % [d["raid"]["wave"], d["dwarves"].size()]


static func write(main: Node, path: String) -> bool:
	var world: World = main.world
	var data := {
		"version": VERSION, "size": Vector2i(World.W, World.H), "world": world.to_save(),
		"dwarves": main.dwarves.map(func(d: Dwarf): return d.to_save()),
		"workers": world.buildings.map(func(b: Building): return main.dwarves.find(b.worker)),
		"raid": main.raid.to_save(), "keep_type": world.keep_site.type if world.keep_site else "",
		"keep_progress": world.keep_site.progress if world.keep_site else -1.0,
		"later_type": main.keep_later.type if main.keep_later else "", "later_progress": main.keep_later.progress if main.keep_later else 0.0,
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
	for p: int in taken():
		var path: String = files(p)[0]
		if best == "" or FileAccess.get_modified_time(path) > FileAccess.get_modified_time(best):
			best = path
	return best
