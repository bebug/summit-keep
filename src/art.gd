class_name Art
extends RefCounted
## Painted pictures from res://art. A picture may be repainted at any resolution:
## what counts here is the area it covers in game units (16 units = 1 cell).

const DIR := "res://art/sprites/"
## Order must match the layer numbers in terrain.gdshader.
const TERRAIN := ["mantle", "soil", "limestone", "granite", "basalt", "deep", "tunnel", "cave", "grass", "ore", "water"]
const TERRAIN_SIZE := 1024

const ROOM := Rect2(-28, -36, 56, 40)
const WIDE_ROOM := Rect2(-36, -36, 72, 40)
const TALL_ROOM := Rect2(-28, -52, 56, 56)
const DWARF := Rect2(-14, -24, 28, 28)
const ELF := Rect2(-14, -32, 32, 36)
const TRAP := Rect2(-20, -36, 40, 40)
const FLAME_FRAMES := 4
## Area of each picture around its anchor point.
const AREA := {
	"storage": ROOM, "house": ROOM, "smelter": ROOM, "forge": ROOM, "niche": ROOM,
	"frame_room": ROOM, "frame_forge": ROOM, "frame_house": ROOM, "frame_smelter": ROOM,
	"sawmill": ROOM, "quarry": ROOM, "stonecutter": ROOM, "pitch": ROOM, "powder": ROOM, "steelworks": ROOM, "coppersmith": ROOM, "copper_smelter": ROOM, "kitchen": ROOM, "brewery": ROOM, "hungry": Rect2(-8, -17, 16, 18), "workshop": ROOM,
	"grove": TALL_ROOM, "frame_grove": TALL_ROOM, "giant": Rect2(-12, -38, 24, 40),
	"rockfall": TRAP, "thrower": TRAP, "roller": TRAP, "trapdoor": TRAP, "spout": TRAP, "steam": TRAP, "blast": TRAP, "prism": TRAP,
	"plan": Rect2(-9, -9, 18, 18),
	"hatch": Rect2(-14, -4, 28, 10), "hatch_open": Rect2(-14, -4, 28, 20), "embrasure": Rect2(-10, -10, 20, 20),
	"boulder": Rect2(-6, -6, 12, 12), "bolt": Rect2(-10, -3, 20, 6), "arrow": Rect2(-7, -2, 14, 4),
	"mine": ROOM, "crates": Rect2(-15, -18, 30, 20),
	"beam": Rect2(0, -1, 16, 8), "brace": Rect2(-1, -1, 14, 14),
	"farm": WIDE_ROOM, "frame_farm": WIDE_ROOM,
	"footing": Rect2(-10, -2, 20, 10), "footing_end": Rect2(-12, -2, 24, 20),
	"rubble": Rect2(-24, -7, 48, 8),
	"mushroom_red": Rect2(-6, -11, 12, 12), "mushroom_blue": Rect2(-6, -11, 12, 12),
	"flame": Rect2(-6, -15, 12, 16), "smoke": Rect2(-6, -6, 12, 12),
	"keep": Rect2(-54, -128, 108, 136), "keep_2": Rect2(-54, -128, 108, 136), "keep_3": Rect2(-54, -128, 108, 136), "keep_4": Rect2(-54, -128, 108, 136),
	"flag": Rect2(-1, -12, 40, 24),
	"ladder": Rect2(0, 0, 16, 16), "plank": Rect2(-3, -2, 22, 6),
	"lamp": Rect2(-5, -6, 10, 14), "vacancy": Rect2(-9, -9, 18, 22),
}

static var _cache := {}
## Style sample: "" for the usual pictures, else a folder in art/trial. F6 switches.
static var style := ""
static var marks := {}  ## where hat and tool of the sample dwarf sit, see tools/trial.py
static var _trial := {}
const TRIAL := "res://art/trial/"
const TRIAL_ROOMS := ["forge", "frame_forge"]
const TRIAL_ROW := {"walk": [0, 0], "swing": [5, 0], "stand": [10, 0], "climb": [10, 4]}  ## first row and column of each action


static func next_style() -> String:
	var all := ["", "cast"]
	if FileAccess.file_exists(TRIAL + "ai/dwarf.png") or FileAccess.file_exists(TRIAL + "ai/forge.png"):
		all.append("ai")
	if not FileAccess.file_exists(TRIAL + "cast/dwarf.json"):
		all = [""]
	style = all[(all.find(style) + 1) % all.size()]
	_trial.clear()  # reads the files again, so that changes show at once
	if style != "":
		marks = JSON.parse_string(FileAccess.get_file_as_string(TRIAL + "cast/dwarf.json"))
	return {"": "the usual pictures", "cast": "sample, cast in one piece", "ai": "sample from the picture AI"}[style]


## Picture of the sample. What a style lacks comes from the first one.
static func trial_tex(name: String) -> Texture2D:
	if not _trial.has(name):
		var path := TRIAL + style + "/" + name + ".png"
		if not FileAccess.file_exists(path):
			path = TRIAL + "cast/" + name + ".png"
		var im := Image.load_from_file(ProjectSettings.globalize_path(path))
		im.fix_alpha_edges()
		im.generate_mipmaps()
		_trial[name] = ImageTexture.create_from_image(im)
	return _trial[name]


static var _glow: GradientTexture2D
static var _dot: GradientTexture2D


static func tex(name: String) -> Texture2D:
	if style != "" and TRIAL_ROOMS.has(name):
		return trial_tex(name)
	if not _cache.has(name):
		_cache[name] = load(DIR + name + ".png")
	return _cache[name]


## Draws a picture with its anchor at `at`.
static func put(on: CanvasItem, name: String, at := Vector2.ZERO, tint := Color.WHITE, size := 1.0) -> void:
	var r: Rect2 = AREA[name]
	on.draw_texture_rect(tex(name), Rect2(at + r.position * size, r.size * size), false, tint)


static func put_dwarf_part(on: CanvasItem, name: String, tint := Color.WHITE) -> void:
	on.draw_texture_rect(tex("dwarf/" + name), DWARF, false, tint)


static func put_elf_part(on: CanvasItem, name: String, tint := Color.WHITE) -> void:
	on.draw_texture_rect(tex("elf/" + name), ELF, false, tint)


static func put_human_part(on: CanvasItem, name: String, tint := Color.WHITE) -> void:
	on.draw_texture_rect(tex("human/" + name), ELF, false, tint)


static func put_flame(on: CanvasItem, at: Vector2, size: float, time: float) -> void:
	var t := tex("flame")
	var w := t.get_width() / float(FLAME_FRAMES)
	var r: Rect2 = AREA["flame"]
	var k := int(time * 9.0) % FLAME_FRAMES
	on.draw_texture_rect_region(t, Rect2(at + r.position * size, r.size * size), Rect2(k * w, 0, w, t.get_height()))


## Soft round light.
static func put_glow(on: CanvasItem, at: Vector2, radius: float, col: Color) -> void:
	if _glow == null:
		_glow = GradientTexture2D.new()
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 128
		_glow.height = 128
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])
		_glow.gradient = g
	on.draw_texture_rect(_glow, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, col)


## Small filled circle. A picture, because draw_circle() builds a mesh for every single one.
static func put_dot(on: CanvasItem, at: Vector2, radius: float, col: Color) -> void:
	if _dot == null:
		_dot = GradientTexture2D.new()
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		_dot.width = 32
		_dot.height = 32
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.84, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
		_dot.gradient = g
	radius *= 1.08  # the soft rim
	on.draw_texture_rect(_dot, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, col)


static func terrain_array() -> Texture2DArray:
	var images: Array[Image] = []
	for name: String in TERRAIN:
		var im: Image = (load("res://art/terrain/%s.png" % name) as Texture2D).get_image()
		if im.is_compressed():
			im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		if im.get_size() != Vector2i(TERRAIN_SIZE, TERRAIN_SIZE):
			im.clear_mipmaps()
			im.resize(TERRAIN_SIZE, TERRAIN_SIZE, Image.INTERPOLATE_LANCZOS)
		im.generate_mipmaps()
		images.append(im)
	var arr := Texture2DArray.new()
	arr.create_from_images(images)
	return arr


## Text in the world. Written large and drawn small, so that it stays sharp when the view is close.
static func put_text(on: CanvasItem, at: Vector2, text: String, col: Color, size: int) -> void:
	var font := ThemeDB.fallback_font
	on.draw_set_transform(at, 0.0, Vector2(0.25, 0.25))
	on.draw_string_outline(font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size * 4, 14, Color(0.10, 0.06, 0.05, col.a))
	on.draw_string(font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size * 4, col)
	on.draw_set_transform(Vector2.ZERO)
