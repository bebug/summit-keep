class_name Sound
extends Node
## Plays the effects of the game. The rest of the game only says what happened and where:
## `at("anvil", position)` for the world, `ui("click")` for the hand of the player.
## Files are sound/<name>_<take>.wav, made by tools/make_sound.py.

const SETTINGS := "user://settings.cfg"
const BUSES := ["Master", "Effects", "Ambience", "Music"]
const START := {"Master": 0.9, "Effects": 0.8, "Ambience": 0.7, "Music": 0.6}
const VOICES := 24  ## at the same time in the world
const VARY := 0.06  ## pitch of each note differs by this much
const GAP := 70  ## ms before the same effect may sound again
const FADE_WAY := 0.6  ## effects fade out within this part of the screen beyond its edge
const FAR_LEVEL := 0.35  ## what is left of FAR effects wherever the camera is
## Must never be missed, so these are heard from everywhere.
const FAR := ["boom", "siege", "flood", "gas", "chest", "vein", "hatch", "hello", "bonk", "thunder", "hammer", "boss_dies", "cry_bulwark", "cry_rider", "laugh_witch"]
## Longer or shorter breaks for effects that many cause at once. They keep a busy colony from rattling.
const GAPS := {"pick_soil": 90, "pick_stone": 90, "pick_hard": 100, "crumble": 110, "hammer_wood": 100, "anvil": 260, "chisel": 200,
	"saw": 330, "stir": 420, "grind": 430, "ratchet": 300, "drop": 160, "munch": 500, "cheers": 900, "hit": 60, "siege": 520,
	"clash": 220, "arrow": 80, "puff": 90, "leap": 150, "boom": 200, "deny": 250, "mark": 60, "done": 300, "level": 300, "quench": 6000,
	"elf_dies": 170, "cry_bulwark": 4000, "cry_rider": 4000, "laugh_witch": 8000}
## Louder or softer than the file, in dB.
const TRIM := {"rocks": -9.0, "roll": -9.0, "quench": -7.0, "anvil": -4.0, "chisel": -4.0, "ratchet": -3.0, "drop": -3.0, "munch": -3.0, "pick_hard": -2.0, "arrow": -2.0}
## What is heard at a workplace whenever the tool comes down.
const WORK := {"forge": "anvil", "steelworks": "quench", "coppersmith": "anvil", "sawmill": "saw", "stonecutter": "chisel", "quarry": "pick_stone",
	"mine": "pick_hard", "grove": "chop", "farm": "dig_bed", "kitchen": "stir", "brewery": "stir", "pitch": "stir", "powder": "grind",
	"workshop": "ratchet", "trapdoor": "ratchet", "smelter": "quench", "copper_smelter": "quench"}
## Everyday work stays in the background: softer, only from close by, and no two blows alike.
const LABOUR := ["pick_soil", "pick_stone", "pick_hard", "crumble", "hammer_wood", "drop", "anvil", "saw", "chisel", "chop", "dig_bed", "ratchet", "stir", "grind", "quench"]
const LABOUR_LEVEL := 0.35  ## the loudest blow
const LABOUR_WAY := 20.0  ## cells from the middle of the screen until nothing is left
const LABOUR_VARY := 0.13  ## pitch
const DRIP := [4.0, 11.0]  ## seconds between two drops of water, where nothing goes on
const DRIP_WAY := 11.0  ## cells around the middle of the screen without workplace or work
const WIND := 0.3  ## at its loudest, right on a peak
const WIND_WAY := 14.0  ## cells to the side of a peak until it is still
const LOOPS := ["wind", "fire", "water", "steam", "beam"]

static var takes := {}  ## name -> streams, kept when a new mountain starts
static var levels := {}  ## bus -> 0 to 1, what the player has set
static var muted := false

var main: Node
var voices: Array[AudioStreamPlayer2D] = []
var flat: AudioStreamPlayer
var loops := {}  ## name -> player
var goal := {}  ## name -> loudness it moves to
var next := {}  ## name -> time from which it may sound again, in ms
var look_t := 0.0
var drip: AudioStreamPlayer
var drip_t := 6.0
var noise_at := -99999  ## when any effect was last clearly heard, in ms
var under := 0.0  ## part of the screen that lies under ground
var peaks: Array[Vector2i] = []


func setup(m: Node) -> void:
	main = m
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_buses()
	if takes.is_empty():
		_load_takes()
	for k in VOICES:
		var p := AudioStreamPlayer2D.new()
		p.max_distance = 1e6  # only for the side it comes from, the loudness is set in at()
		p.bus = "Cave"
		add_child(p)
		voices.append(p)
	flat = AudioStreamPlayer.new()
	flat.bus = "Effects"
	var many := AudioStreamPolyphonic.new()
	many.polyphony = 12
	flat.stream = many
	add_child(flat)
	flat.play()
	drip = AudioStreamPlayer.new()
	drip.bus = "Ambience"
	add_child(drip)
	for name: String in LOOPS:
		var p := AudioStreamPlayer.new()
		p.bus = "Ambience"
		p.volume_linear = 0.0
		if takes.has("loop_" + name):
			p.stream = takes["loop_" + name][0]
		add_child(p)
		loops[name] = p
		goal[name] = 0.0
	get_tree().node_added.connect(_listen)


## Every button of the game clicks.
func _listen(n: Node) -> void:
	if n is BaseButton:
		n.pressed.connect(ui.bind("click"))


static func _load_takes() -> void:
	for file in ResourceLoader.list_directory("res://sound"):
		if file.ends_with(".wav"):
			var name := file.get_basename().rsplit("_", true, 1)[0]
			if not takes.has(name):
				takes[name] = []
			takes[name].append(load("res://sound/" + file))


# --- volume

static func _make_buses() -> void:
	if AudioServer.get_bus_index("Effects") >= 0:
		return
	for name: String in ["Effects", "Ambience", "Music", "Cave"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, name)
	# the world sounds through the tunnels
	var room := AudioEffectReverb.new()
	room.room_size = 0.55
	room.damping = 0.6
	room.wet = 0.16
	room.dry = 0.95
	room.hipass = 0.15
	var cave := AudioServer.get_bus_index("Cave")
	AudioServer.set_bus_send(cave, "Effects")
	AudioServer.add_bus_effect(cave, room)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	var f := ConfigFile.new()
	f.load(SETTINGS)
	for name: String in BUSES:
		levels[name] = clampf(float(f.get_value("sound", name.to_lower(), START[name])), 0.0, 1.0)
	muted = bool(f.get_value("sound", "muted", false))
	_apply()


static func _apply() -> void:
	for name: String in BUSES:
		# squared: a slider at half sounds half as loud
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(name), levels[name] ** 2)
	AudioServer.set_bus_mute(0, muted)


static func set_level(bus: String, n: float) -> void:
	levels[bus] = clampf(n, 0.0, 1.0)
	_apply()


static func set_muted(on: bool) -> void:
	muted = on
	_apply()
	store()


static func store() -> void:
	var f := ConfigFile.new()
	f.load(SETTINGS)
	for name: String in BUSES:
		f.set_value("sound", name.to_lower(), levels[name])
	f.set_value("sound", "muted", muted)
	f.save(SETTINGS)


# --- effects

## False while the same effect has only just started. The clock is real time, so a faster game does not rattle.
func _may(name: String) -> bool:
	var now := Time.get_ticks_msec()
	if not takes.has(name) or now < next.get(name, 0):
		return false
	next[name] = now + int(GAPS.get(name, GAP) * randf_range(0.7, 1.8))  # an even gap would sound like a beat
	return true


## How well the camera hears this place, 0 to 1. Closer up is louder.
func _heard(pos: Vector2) -> float:
	var r: Rect2 = main.view_rect()
	var off := pos.distance_to(pos.clamp(r.position, r.end)) / (r.size.x * FADE_WAY)
	return maxf(1.0 - off, 0.0) ** 2 * clampf(sqrt(main.cam.zoom.x / 2.0), 0.45, 1.15)


## The same for everyday work. It fades from the middle of the screen, and the more the further out the camera is.
func _heard_labour(pos: Vector2) -> float:
	var way: float = pos.distance_to(main.cam.position) / (LABOUR_WAY * World.CELL)
	return maxf(1.0 - way, 0.0) ** 1.5 * clampf(main.cam.zoom.x / 3.0, 0.2, 1.0) * LABOUR_LEVEL


## Something happens in the world, `pos` in pixels.
func at(name: String, pos: Vector2, gain := 1.0) -> void:
	if main.cam == null:
		return
	var labour := name in LABOUR
	if labour:
		gain *= _heard_labour(pos) * randf_range(0.4, 1.0)
	else:
		gain *= maxf(_heard(pos), FAR_LEVEL if name in FAR else 0.0)
	if gain < 0.01 or not _may(name):
		return
	for p in voices:
		if not p.playing:
			p.stream = takes[name].pick_random()
			p.position = pos
			p.pitch_scale = 1.0 + randf_range(-1.0, 1.0) * (LABOUR_VARY if labour else VARY)
			p.volume_db = linear_to_db(gain) + TRIM.get(name, 0.0)
			p.play()
			if gain > 0.03:
				noise_at = Time.get_ticks_msec()
			return


## The same for a cell or a place on the elf path.
func at_cell(name: String, c: Vector2, gain := 1.0) -> void:
	at(name, c * World.CELL, gain)


## Not in the world: buttons, news and signals.
func ui(name: String, gain := 1.0) -> void:
	if _may(name):
		var play := flat.get_stream_playback() as AudioStreamPlaybackPolyphonic
		if play:
			noise_at = Time.get_ticks_msec()
			play.play_stream(takes[name].pick_random(), 0.0, linear_to_db(gain))


## A tool hits this rock.
func strike(rock: int, pos: Vector2) -> void:
	at("pick_soil" if rock == World.SOIL else ("hammer_wood" if rock == World.TUNNEL else ("pick_stone" if rock <= World.GRANITE else "pick_hard")), pos)


# --- what goes on all the time

func _process(dt: float) -> void:
	var rdt := dt / Engine.time_scale if Engine.time_scale > 0.0 else 1.0 / 60.0
	look_t -= rdt
	if look_t <= 0.0 and main.cam:
		look_t = 0.12
		_look_round()
	_run_drip(rdt)
	for name: String in loops:
		var p: AudioStreamPlayer = loops[name]
		var now := move_toward(p.volume_linear, goal[name], rdt * 1.6)
		p.volume_linear = now
		if now > 0.001 and not p.playing and p.stream:
			p.play(randf() * p.stream.get_length())
		elif now <= 0.001 and p.playing:
			p.stop()


## Drops fall in lonely places only. Any other sound silences them at once and for a while.
func _run_drip(rdt: float) -> void:
	drip_t -= rdt
	if drip.playing or drip_t <= 0.0:
		if not _lonely():
			drip_t = maxf(drip_t, randf_range(1.0, 3.0))
			drip.volume_linear = move_toward(drip.volume_linear, 0.0, rdt * 12.0)
			if drip.volume_linear <= 0.0:
				drip.stop()
		elif drip_t <= 0.0:
			drip_t = randf_range(DRIP[0], DRIP[1])
			drip.stream = takes["drip"].pick_random()
			drip.pitch_scale = randf_range(0.85, 1.15)
			drip.volume_linear = randf_range(0.6, 1.0)
			drip.play()


## Under ground, and nothing goes on around the middle of the screen. Who just walks by does not matter.
func _lonely() -> bool:
	if main.cam == null or main.speed == 0.0 or under < 0.5 or maxf(goal["fire"], goal["water"]) > 0.15:
		return false
	if Time.get_ticks_msec() - noise_at < 2000:
		return false
	var mid: Vector2 = main.cam.position
	var way := DRIP_WAY * World.CELL
	return not main.dwarves.any(func(d: Dwarf): return d.state == Dwarf.WORK and mid.distance_to(d.position) < way) \
			and not main.world.buildings.any(func(b: Building): return mid.distance_to(Vector2(b.rect.get_center()) * World.CELL) < way)


## Tops of the mountain: higher than all around them.
func _find_peaks() -> void:
	var row: PackedInt32Array = main.world.floor_row
	for x in World.W:
		var from := maxi(x - 10, 0)
		var near := row.slice(from, x + 11)
		var top := row[x]
		for r in near:
			top = mini(top, r)
		if row[x] == top and near.find(top) + from == x and maxi(near[0], near[-1]) - top >= 6:
			peaks.append(Vector2i(x, top))


## Wind blows only while the camera looks at a peak or the sky above it.
func _wind() -> float:
	if peaks.is_empty():
		_find_peaks()
	var mid: Vector2 = main.cam.position / World.CELL
	var out := 0.0
	for p in peaks:
		out = maxf(out, (1.0 - absf(mid.x - p.x) / WIND_WAY) * clampf((p.y + 2.0 - mid.y) / 4.0, 0.0, 1.0))
	return out * WIND


func _look_round() -> void:
	var world: World = main.world
	var raid: Raid = main.raid
	var r: Rect2 = main.view_rect()
	var open := 0
	for y in 5:
		for x in 7:
			var c := Vector2i(((r.position + r.size * Vector2((x + 0.5) / 7.0, (y + 0.5) / 5.0)) / World.CELL).floor())
			if c.y < 0 or (world.get_c(c.x, c.y) == World.AIR and not world.backdrop.has(c)):
				open += 1
	under = 1.0 - open / 35.0
	goal["wind"] = _wind()
	var still: float = 0.35 if main.speed == 0.0 else 1.0  # paused
	var fire := 0.0
	for c in world.fires:
		fire = maxf(fire, _heard_labour(Vector2(c) * World.CELL) / LABOUR_LEVEL)
	var fight: float = 0.0 if main.speed == 0.0 else 1.0  # weapons are silent while one thinks
	for p in raid.pools:
		if p["fire"] and fight > 0.0:
			fire = maxf(fire, 1.5 * _heard(raid.at(p["from"]) * World.CELL))
	goal["fire"] = fire * still
	var wet := 0.0
	for i: int in world.falls:
		wet = maxf(wet, world.falls[i] * _heard(Vector2(i % World.W, i / World.W) * World.CELL))
	goal["water"] = minf(wet, 1.0) * still * (0.2 if raid.storming() else 1.0)  # it would rush for minutes
	var steam := 0.0
	var beam := 0.0
	for b in world.buildings:
		if b.type == "steam" and raid.steaming(b):
			steam = maxf(steam, _heard(raid.at(b.exit_s) * World.CELL))
		elif b.type == "prism" and b.beam_at:
			beam = maxf(beam, _heard(raid.at(b.exit_s) * World.CELL))
	goal["steam"] = steam * fight
	goal["beam"] = beam * fight
