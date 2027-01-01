class_name Music
extends Node
## Plays the pieces in res://music. Which one fits is told by the start of the file name:
## title, calm, raid, victory or defeat, for example calm.ogg, calm_2.ogg, raid_storm.mp3.
## Missing kinds are replaced (see INSTEAD), and without any file it stays silent.
## The node hangs at the root, so that a piece goes on when a new mountain starts.

const INSTEAD := {"title": "calm", "raid": "calm", "victory": "calm", "defeat": "calm", "calm": ""}
const FADE := 2.5  ## seconds from one piece to the next
const REST := {"calm": [6.0, 20.0], "title": [3.0, 5.0]}  ## silence between two pieces of this kind
const LEVEL := {"calm": -5.0, "raid": -1.5}  ## dB. The calm pieces play for hours below the sounds of the work
const LAST := 20.0  ## a piece with fewer seconds left does not go on, but begins anew

static var me: Music

var pieces := {}  ## kind -> paths
var ready_made: Array[AudioStream] = []  ## keeps the unpacked pieces in a browser
var kind := ""
var player: AudioStreamPlayer
var before := ""  ## path of the last piece, not played twice in a row
var rest_t := 0.0
var calm_path := ""  ## piece that a raid broke off, and where
var calm_at := 0.0


## Changes to pieces of this kind. Asking for what already plays does nothing.
static func want(root: Node, what: String) -> void:
	if not is_instance_valid(me):
		me = Music.new()
		me.name = "Music"
		me.process_mode = Node.PROCESS_MODE_ALWAYS
		me.pieces = find("res://music")
		if View.web():  # a browser unpacks a whole piece before it plays. Better while the game loads than in a raid
			for paths: Array in me.pieces.values():
				for path: String in paths:
					me.ready_made.append(load(path))
					AudioServer.register_stream_as_sample(me.ready_made[-1])
		root.add_child.call_deferred(me)
	me.change(what)


static func find(folder: String) -> Dictionary:
	var out := {}
	for file in ResourceLoader.list_directory(folder):
		if file.get_extension().to_lower() in ["ogg", "mp3", "wav"]:
			for k: String in INSTEAD:
				if file.to_lower().begins_with(k):
					if not out.has(k):
						out[k] = []
					out[k].append(folder.path_join(file))
	return out


func change(what: String) -> void:
	while what != "" and not pieces.has(what):
		what = INSTEAD.get(what, "")
	if what == kind:
		return
	if player:
		var old := player
		if kind == "calm" and old.get_playback_position() < old.stream.get_length() - LAST:
			calm_path = before
			calm_at = old.get_playback_position()
		player = null
		create_tween().set_ignore_time_scale().tween_property(old, "volume_linear", 0.0, FADE).finished.connect(old.queue_free)
	kind = what
	rest_t = 0.0


func _process(dt: float) -> void:
	if kind == "" or player:
		return
	rest_t -= dt / Engine.time_scale if Engine.time_scale > 0.0 else 1.0 / 60.0
	if rest_t <= 0.0:
		_next()


func _next() -> void:
	var may: Array = pieces[kind].filter(func(p: String): return p != before)
	before = (may if not may.is_empty() else pieces[kind]).pick_random()
	var from := 0.0
	if kind == "calm" and calm_path != "":  # goes on after the raid
		before = calm_path
		from = calm_at
		calm_path = ""
	player = AudioStreamPlayer.new()
	player.stream = load(before)
	player.bus = "Music"
	player.volume_linear = 0.0
	add_child(player)
	player.play(from)
	player.finished.connect(_over.bind(player))
	create_tween().set_ignore_time_scale().tween_property(player, "volume_linear", db_to_linear(LEVEL.get(kind, 0.0)), FADE * 0.5)


func _over(p: AudioStreamPlayer) -> void:
	p.queue_free()
	if p == player:
		player = null
		rest_t = randf_range(REST[kind][0], REST[kind][1]) if REST.has(kind) else 0.0
