class_name Hud
extends CanvasLayer
## Painted UI: goods and small boxes top left, tools at the bottom, cell info bottom-left.

const INK := Color(0.16, 0.11, 0.08)
## What the mountain gives first, then what is made of it.
const RES_ORDER := ["stone", "wood", "coal", "iron_ore", "copper_ore", "wolfram", "sulphur", "gold", "crystal", "food", "meals", "beer",
	"blocks", "beams", "iron", "copper", "steel", "pipes", "gears", "boulders", "bolts", "pitch", "powder"]
const RES_COLUMNS := 8
const CHIP_COLUMNS := 12  ## goods per line while only pictures and numbers show
const SOON := 30.0  ## seconds before a wave in which its time turns red
const RES_LABEL := {"stone": "Stone", "coal": "Coal", "iron_ore": "Iron ore", "iron": "Iron", "gold": "Gold", "crystal": "Crystal", "food": "Food", "bolts": "Bolts",
	"wood": "Wood", "beams": "Beams", "blocks": "Blocks", "boulders": "Boulders", "gears": "Gears", "sulphur": "Sulphur", "pitch": "Pitch", "powder": "Powder", "meals": "Meals", "beer": "Beer", "copper_ore": "Copper ore", "wolfram": "Wolfram", "copper": "Copper", "steel": "Steel", "pipes": "Pipes"}
const RES_TIP := {"copper_ore": "\nOnly in the granite. The copper smelter makes copper of it, for pipes.", "wolfram": "\nOnly in the granite. The steelworks need it.", "steel": "\nFor steel and crystal picks, the keep and strong traps.",
	"food": "\nHungry dwarves eat it raw. A new dwarf moves in when enough is left.", "meals": "\nWarm meals from the kitchen. Smiths, mechanics, powder makers and\ndiggers in basalt work at half speed without them.\nWhile snow falls, nobody works without one.", "beer": "\nGoes with a warm meal. Makes dwarves 15 % quicker and is needed\nto dig deep stone at full speed."}
const RES_COL := {"stone": Color(0.62, 0.58, 0.52), "coal": Color(0.15, 0.14, 0.15), "iron_ore": Color(0.90, 0.42, 0.16), "iron": Color(0.62, 0.68, 0.76), "gold": Color(0.95, 0.76, 0.2), "crystal": Color(0.35, 0.85, 0.95), "food": Color(0.45, 0.65, 0.3), "bolts": Color(0.75, 0.55, 0.35),
	"wood": Color(0.66, 0.44, 0.26), "beams": Color(0.80, 0.56, 0.30), "blocks": Color(0.74, 0.71, 0.68), "boulders": Color(0.60, 0.56, 0.58), "gears": Color(0.85, 0.65, 0.25), "sulphur": Color(0.80, 0.82, 0.22), "pitch": Color(0.24, 0.18, 0.26), "powder": Color(0.77, 0.23, 0.19), "meals": Color(0.90, 0.60, 0.30), "beer": Color(0.95, 0.80, 0.42), "copper_ore": Color(0.20, 0.62, 0.48), "wolfram": Color(0.52, 0.44, 0.68), "copper": Color(0.86, 0.48, 0.26), "steel": Color(0.36, 0.52, 0.80), "pipes": Color(0.92, 0.58, 0.36)}
const FULL := Color(0.72, 0.26, 0.06)  ## no room for more

var main: Node
var theme: Theme
var keep_btn: PriceButton
var wave_label: Label
var hp_label: Label
var horn_btn: Button
var repair_btn: PriceButton
var over: Control  ## holds the opened boxes
var chip_board: StyleBox
var glow_board: StyleBox
var goods_box: Fold
var wave_box: Fold
var keep_box: Fold
var clan_box: Fold
var goal_panel: Fold
var chip_labels := {}
var wave_chip: Label
var hp_bar: Control
var alert: TextureRect
var goal_chip: Label
var goal_text: Control
var goal_title: Label
var goal_row: HBoxContainer
var goal_labels := {}  ## goods, or "wave" -> Label
var goal_level := 0  ## stage the row shows
var goal_btn: Button
var bolts_btn: Button
var make_btn: Button
var refill_btn: Button
var flash_t := 0.0
var smite_btn: PriceButton
var place_back: Button
var flash_text := ""
var res_labels := {}
var shown := {}  ## numbers of the goods as they are written. They run after the true ones
var last := Time.get_ticks_msec()
var info: Label
const INFO_SIZE := Vector2(540, 104)  ## room for four lines
var status: Label
var tool_btns := {}
var speed_btns := []
var build_row: PanelContainer
var build_btns := {}
var pick_btns := []  ## one per pick, iron to crystal
var tree: BuildTree
var build_scroll: ScrollContainer
var part_btns: Array[Button] = []  ## one for each part of the tree
var part_keys: Array[Label] = []  ## the shoulders of a controller beside them
var glide: Tween
var filler: Control  ## pushes the lower boxes down while the build menu is closed
var place_bar: PanelContainer  ## shown instead of the tree while a building waits for its place
var place_label: Label
var work_panel: PanelContainer
var work_label: Label
var work_btn: Button
var up_btn: PriceButton


static func good_text(k: String, n: float) -> String:
	var word: String = RES_LABEL[k].to_lower()
	return "%s %s" % [Num.short(n), word.trim_suffix("s") if n == 1 else word]


static func cost_text(cost: Dictionary) -> String:
	return ", ".join(cost.keys().map(func(k: String): return good_text(k, cost[k])))


static func icon(name: String) -> Texture2D:
	return load("res://art/ui/%s.png" % name)


## The nugget that is dragged along a slider.
static func _knob() -> Texture2D:
	var img := icon("gold").get_image()
	if img.is_compressed():
		img.decompress()
	img.resize(38, 38, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(img)


## Painted board, stretched between its corners.
## Picture of a pick without its handle.
static func pick_head(tier: int) -> AtlasTexture:
	var head := AtlasTexture.new()
	head.atlas = Art.tex("dwarf/" + Dwarf.PICK_PIC[tier])
	head.region = Rect2(Vector2(head.atlas.get_size()) * Vector2(0.04, 0.14), Vector2(head.atlas.get_size()) * Vector2(0.92, 0.5))
	return head


func _board(name: String, pad: float, tint := Color.WHITE) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = icon(name)
	sb.set_texture_margin_all(14)
	sb.set_content_margin_all(pad)
	sb.modulate_color = tint
	return sb


func setup(m: Node) -> void:
	main = m
	layer = 60
	var th := Theme.new()
	theme = th
	th.default_font_size = 19
	th.set_stylebox("panel", "PanelContainer", _board("panel", 17))
	chip_board = _board("panel", 11)
	glow_board = _board("button_on", 11)
	th.set_stylebox("normal", "Button", _board("button", 9))
	th.set_stylebox("hover", "Button", _board("button_hover", 9))
	th.set_stylebox("pressed", "Button", _board("button_on", 9))
	th.set_stylebox("hover_pressed", "Button", _board("button_on", 9, Color(1.1, 1.08, 1.0)))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_stylebox("disabled", "Button", _board("button", 9, Color(0.86, 0.84, 0.84, 0.85)))
	th.set_stylebox("panel", "TooltipPanel", _board("panel", 10))
	for k in ["slider", "grabber_area", "grabber_area_highlight"]:
		var bar := StyleBoxFlat.new()
		bar.bg_color = Color(INK, 0.35) if k == "slider" else Color("d9822b")
		bar.set_corner_radius_all(5)
		bar.content_margin_top = 5
		bar.content_margin_bottom = 5
		th.set_stylebox(k, "HSlider", bar)
	for k in ["grabber", "grabber_highlight", "grabber_disabled"]:
		th.set_icon(k, "HSlider", _knob())
	for k in ["scroll", "scroll_focus", "grabber", "grabber_highlight", "grabber_pressed"]:
		var bar := StyleBoxFlat.new()
		bar.bg_color = Color(INK, 0.22) if k.begins_with("scroll") else Color("d9822b") if k == "grabber" else Color("f0a045")
		bar.set_corner_radius_all(9)
		bar.content_margin_left = 9
		bar.content_margin_right = 9
		th.set_stylebox(k, "VScrollBar", bar)
	th.set_color("font_color", "TooltipLabel", INK)
	th.set_constant("icon_max_width", "Button", 42)
	th.set_color("font_disabled_color", "Button", Color(INK, 0.5))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		th.set_color(k, "Button", INK)
	th.set_color("font_color", "Label", INK)

	var root := MarginContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = th
	for s in ["left", "right", "top", "bottom"]:
		root.add_theme_constant_override("margin_" + s, 14)
	add_child(root)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(col)

	# opened boxes lie over everything else here
	over = Control.new()
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.theme = th
	add_child(over)

	# goods in the corner, below them the chips that open into boxes
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)
	_add_goods_box(top)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(sp)
	var mb := Button.new()
	mb.icon = icon("menu")
	Keys.bind(mb, "tooltip_text", "Menu: save, load, new mountain  {menu}")
	mb.focus_mode = Control.FOCUS_NONE
	mb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mb.pressed.connect(func(): main.menu.show_pause())
	top.add_child(mb)
	_add_wave_box(col)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	col.add_child(row)
	_add_keep_box(row)
	_add_clan_box(row)
	_add_goal_box(row)

	var mid := Control.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filler = mid
	col.add_child(mid)

	_add_build_row(col)
	_add_work_panel(col)

	# bottom bar
	var bot := HBoxContainer.new()
	bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bot)
	var ip := PanelContainer.new()
	bot.add_child(ip)
	info = Label.new()
	info.text = ""
	# always the same size, so that nothing beside or above it moves with the text
	info.custom_minimum_size = INFO_SIZE
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 18)
	ip.add_child(info)
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot.add_child(sp2)
	var tp := PanelContainer.new()
	tp.size_flags_vertical = Control.SIZE_SHRINK_END
	bot.add_child(tp)
	var th2 := HBoxContainer.new()
	th2.add_theme_constant_override("separation", 8)
	tp.add_child(th2)
	var grp := ButtonGroup.new()
	for t in [["dig", "Dig  {dig}"], ["build", "Build  {build}"], ["cancel", "Cancel  {cancel}"]]:
		var b := Button.new()
		Keys.bind(b, "text", t[1])
		b.toggle_mode = true
		b.button_group = grp
		b.icon = icon(t[0])
		b.custom_minimum_size = Vector2(150, 52)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(main.set_mode.bind(t[0]))
		th2.add_child(b)
		tool_btns[t[0]] = b
	tool_btns["dig"].button_pressed = true
	var sep := VSeparator.new()
	th2.add_child(sep)
	var sgrp := ButtonGroup.new()
	for s in [[0.0, "pause", "Pause  {pause}"], [1.0, "play", "Normal speed  {speed1}"], [2.0, "fast", "Double speed  {speed2}"], [4.0, "fastest", "Four times the speed  {speed4}"]]:
		var b := Button.new()
		b.icon = icon(s[1])
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Keys.bind(b, "tooltip_text", s[2])
		b.toggle_mode = true
		b.button_group = sgrp
		b.custom_minimum_size = Vector2(62, 52)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(main.set_speed.bind(s[0]))
		th2.add_child(b)
		speed_btns.append([s[0], b])
	speed_btns[1][1].button_pressed = true
	var sp3 := Control.new()
	sp3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp3.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot.add_child(sp3)


## The build tree in a scroll box, with buttons above it that jump to its parts. Shown in build
## mode until a building is chosen.
func _add_build_row(col: VBoxContainer) -> void:
	build_row = PanelContainer.new()
	build_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	build_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	build_row.visible = false
	col.add_child(build_row)
	Bounce.door(build_row, Vector2(0.5, 1.0), 0.93)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	build_row.add_child(rows)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	rows.add_child(row)
	build_scroll = ScrollContainer.new()
	_add_part_key(row, Keys.LB)
	for part: String in BuildTree.PARTS:
		var b := _build_button(row, part)
		b.toggle_mode = true
		part_btns.append(b)
		b.custom_minimum_size = Vector2(170, 46)
		b.add_theme_font_size_override("font_size", 19)
		b.pressed.connect(func(): _jump(tree.part_y(part)))
	_add_part_key(row, Keys.RB)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)
	var shut := _build_button(row, "")
	Keys.bind(shut, "text", "Close  {build}")
	shut.custom_minimum_size = Vector2(130, 46)
	shut.add_theme_font_size_override("font_size", 19)
	shut.pressed.connect(func(): main.set_mode("dig"))
	rows.add_child(HSeparator.new())
	build_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	build_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	build_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	build_scroll.scroll_vertical_custom_step = 90.0
	rows.add_child(build_scroll)
	tree = BuildTree.new()
	var pad := MarginContainer.new()  # keeps the boxes clear of the scroll bar
	pad.add_theme_constant_override("margin_right", 14)
	pad.mouse_filter = Control.MOUSE_FILTER_PASS
	tree.mouse_filter = Control.MOUSE_FILTER_PASS
	pad.add_child(tree)
	build_scroll.add_child(pad)
	tree.setup(main, self)
	var fl := PriceButton.new()
	fl.focus_mode = Control.FOCUS_NONE
	fl.icon = Art.tex("beam")
	Keys.bind(fl, "tooltip_text", "{drag} across a dug chamber. It carries buildings and dwarves.\nMust touch rock or another floor on one side.")
	_add_type_button(fl, "floor")
	tree.add_living("floor", fl, 0, 0)
	var k := 1
	for type in ["storage", "house", "farm", "kitchen", "brewery"]:
		tree.add_living(type, type_button(type), k % 4, k / 4)
		k += 1
	keep_btn = PriceButton.new()
	keep_btn.focus_mode = Control.FOCUS_NONE
	keep_btn.pressed.connect(func(): if main.keep_level < Building.KEEP.size(): main.order_keep() else: main.reinforce())
	tree.add_living("keep", keep_btn, 2, 1)
	# picks hang below the forge
	for n in [1, 2, 3]:
		var b := PriceButton.new()
		b.card = true
		b.expand_icon = true
		b.focus_mode = Control.FOCUS_NONE
		b.icon = pick_head(n)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 17)
		b.add_theme_constant_override("icon_max_width", 56)
		b.position = tree.boxes["forge"].position + Vector2(0, BuildTree.BOX.y + 4 + (n - 1) * BuildTree.PICK_STEP)
		b.pressed.connect(main.order_pick.bind(n))
		tree.add_child(b)
		b.set_deferred("size", BuildTree.PICK)
		pick_btns.append(b)
	place_bar = PanelContainer.new()
	place_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	place_bar.visible = false
	col.add_child(place_bar)
	Bounce.door(place_bar, Vector2(0.5, 1.0))
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 14)
	place_bar.add_child(bar)
	place_label = Label.new()
	bar.add_child(place_label)
	var back := _build_button(bar, "")
	Keys.bind(back, "text", "Other building  {build}")
	back.custom_minimum_size.y = 46
	back.pressed.connect(main.set_mode.bind("build"))
	place_back = back


func _picture(name: String, size: float) -> TextureRect:
	var p := TextureRect.new()
	p.texture = icon(name)
	p.custom_minimum_size = Vector2(size, size)
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Adds a chip with a picture. Returns the row in it, for what stands beside the picture.
func _chip(fold: Fold, pic: String) -> HBoxContainer:
	fold.chip.add_theme_stylebox_override("panel", chip_board)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	fold.chip.add_child(row)
	if pic != "":
		row.add_child(_picture(pic, 30))
	return row


## Goods: only pictures and numbers, with their names when it is open.
func _add_goods_box(row: Container) -> void:
	goods_box = Fold.new("goods", over)
	row.add_child(goods_box)
	var line := GridContainer.new()
	line.columns = CHIP_COLUMNS
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("h_separation", 14)
	line.add_theme_constant_override("v_separation", 0)
	goods_box.chip.add_theme_stylebox_override("panel", chip_board)
	goods_box.chip.add_child(line)
	var grid := GridContainer.new()
	grid.columns = RES_COLUMNS
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 2)
	goods_box.full.add_child(grid)
	for k in RES_ORDER:
		for whole in [false, true]:
			var pair := HBoxContainer.new()
			pair.mouse_filter = Control.MOUSE_FILTER_PASS if whole else Control.MOUSE_FILTER_IGNORE
			pair.visible = false
			pair.add_theme_constant_override("separation", 4)
			pair.add_child(_picture(k, 30 if whole else 28))
			var l := Label.new()
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pair.add_child(l)
			(grid if whole else line).add_child(pair)
			(res_labels if whole else chip_labels)[k] = l


## The next wave: only the time until it comes, or how many elves are left.
func _add_wave_box(col: Container) -> void:
	wave_box = Fold.new("wave", over)
	col.add_child(wave_box)
	wave_chip = Label.new()
	wave_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chip(wave_box, "horn").add_child(wave_chip)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation", 12)
	wave_box.full.add_child(row)
	wave_label = Label.new()
	wave_label.custom_minimum_size.x = 210
	wave_label.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(wave_label)
	horn_btn = _build_button(row, "")
	horn_btn.icon = icon("horn")
	horn_btn.custom_minimum_size = Vector2(140, 52)
	horn_btn.pressed.connect(main.horn_or_look)
	smite_btn = PriceButton.new()
	smite_btn.focus_mode = Control.FOCUS_NONE
	smite_btn.toggle_mode = true
	smite_btn.icon = icon("lightning")
	smite_btn.custom_minimum_size = Vector2(166, 52)
	Keys.bind(smite_btn, "tooltip_text", "Lightning for gold  {smite}\n{Clickon} an elf under the open sky, then once more when the ring meets it: up to twice the damage.\nIt fells all but captains and bosses, and hits those around with half its might.\nA boss loses a third of its health at most, and only if the moment is perfect.\nEvery wave raises the price, and so does every further stroke in the same wave.")
	smite_btn.pressed.connect(main.aim_smite)
	row.add_child(smite_btn)


## Health of the keep. The chip shows a bar once it is damaged.
func _add_keep_box(line: Container) -> void:
	keep_box = Fold.new("keep", over)
	line.add_child(keep_box)
	hp_bar = Control.new()
	hp_bar.custom_minimum_size = Vector2(70, 14)
	hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bar.draw.connect(func():
		hp_bar.draw_rect(Rect2(Vector2.ZERO, hp_bar.size), INK)
		hp_bar.draw_rect(Rect2(2, 2, (hp_bar.size.x - 4.0) * clampf(main.raid.keep_hp / main.raid.max_hp(), 0.0, 1.0), hp_bar.size.y - 4.0), Color(0.88, 0.28, 0.2)))
	_chip(keep_box, "heart").add_child(hp_bar)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation", 12)
	keep_box.full.add_child(row)
	row.add_child(_picture("heart", 30))
	hp_label = Label.new()
	hp_label.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(hp_label)
	repair_btn = _build_button(row, "Repair\n10 stone")
	repair_btn.tooltip_text = "A dwarf repairs %d points of the keep." % Building.REPAIR_HP
	repair_btn.custom_minimum_size = Vector2(100, 52)
	repair_btn.pressed.connect(main.order_repair)


## What the dwarves do. The chip warns when they lack something.
func _add_clan_box(line: Container) -> void:
	clan_box = Fold.new("clan", over)
	line.add_child(clan_box)
	alert = _picture("alert", 26)
	alert.visible = false
	_chip(clan_box, "dwarf").add_child(alert)
	status = Label.new()
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clan_box.full.add_child(status)


## What the next stage of the keep needs. The chip counts what is there, and glows when it can be built.
func _add_goal_box(line: Container) -> void:
	goal_panel = Fold.new("goal", over)
	line.add_child(goal_panel)
	goal_chip = Label.new()
	goal_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chip(goal_panel, "goal").add_child(goal_chip)
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 12)
	goal_panel.full.add_child(box)
	var text := VBoxContainer.new()
	text.mouse_filter = Control.MOUSE_FILTER_PASS
	text.add_theme_constant_override("separation", 2)
	box.add_child(text)
	goal_text = text
	goal_title = Label.new()
	text.add_child(goal_title)
	goal_row = HBoxContainer.new()
	goal_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_row.add_theme_constant_override("separation", 10)
	text.add_child(goal_row)
	goal_btn = _build_button(box, "Build it")
	goal_btn.custom_minimum_size = Vector2(90, 52)
	goal_btn.pressed.connect(main.order_keep)


func _refresh_goal() -> void:
	var level: int = main.keep_level
	var site: Building = main.keep_work()
	goal_panel.visible = (level < Building.KEEP.size() or main.raid.last_stand == 1) and not build_row.visible
	goal_row.visible = level < Building.KEEP.size() and site == null
	goal_btn.visible = goal_row.visible and main.can_order_keep()
	goal_panel.glow(goal_btn.visible, glow_board, chip_board)
	if level >= Building.KEEP.size():
		goal_title.text = "Goal %d of %d: Beat the last assault, wave %d" % [level, level, main.raid.king_wave() if main.raid.calm() or main.raid.theme != "last" else main.raid.wave]
		goal_text.tooltip_text = ""
		goal_chip.text = ""
		return
	var next: Dictionary = Building.KEEP[level]
	goal_title.text = "Goal %d of %d: %s%s" % [level, Building.KEEP.size(), next["name"], "" if goal_row.visible else ", under construction"]
	goal_text.tooltip_text = "Needs %s, and wave %d beaten.\n%s%d more storage per resource, %d more beds, more humans in the keep.\n%s" % [main.cost_text(next["cost"]), next["wave"],
		next["how"] + "\n" if next.has("how") else "", main.KEEP_CAP, main.KEEP_BEDS, next["draws"]]
	if goal_level != level:
		goal_level = level
		goal_labels.clear()
		for c in goal_row.get_children():
			c.queue_free()
		for k: String in next["cost"].keys() + ["wave"]:
			var ic := _picture("horn" if k == "wave" else k, 24)
			var pair := HBoxContainer.new()
			pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pair.add_theme_constant_override("separation", 3)
			pair.add_child(ic)
			var l := Label.new()
			l.add_theme_font_size_override("font_size", 16)
			pair.add_child(l)
			goal_row.add_child(pair)
			goal_labels[k] = l
	var done := 0
	for k: String in goal_labels:
		var need: int = next["wave"] if k == "wave" else next["cost"][k]
		var have: int = main.raid.beaten() if k == "wave" else main.res[k]
		done += int(have >= need)
		goal_labels[k].text = ("Beat wave %d" % need) if k == "wave" else "%s/%s" % [Num.short(mini(have, need)), Num.short(need)]
		goal_labels[k].add_theme_color_override("font_color", BuildTree.GOOD if have >= need else INK)
	goal_chip.text = "%d/%d" % [done, goal_labels.size()] if goal_row.visible else ""


static func good_elves(n: int) -> String:
	return "%d %s left" % [n, "elf" if n == 1 else "elves"]


func _refresh_defence() -> void:
	var raid: Raid = main.raid
	hp_label.text = "Keep %s/%s" % [Num.short(ceilf(raid.keep_hp)), Num.short(raid.max_hp())]
	hp_label.tooltip_text = "Humans live in the keep: %d archers and %d guards.\nThey fight elves who come close. Each expansion brings more." % [raid.archer_count(), raid.guard_count()]
	repair_btn.visible = raid.keep_hp < raid.max_hp()
	hp_bar.visible = repair_btn.visible
	hp_bar.queue_redraw()
	wave_chip.text = "%d:%02d" % [int(raid.timer) / 60, int(raid.timer) % 60] if raid.calm() else good_elves(raid.elves.size() + raid.queue.size())
	wave_chip.add_theme_color_override("font_color", FULL if not raid.calm() or raid.timer < SOON else INK)
	smite_btn.disabled = raid.calm()
	smite_btn.price("Lightning", {"gold": raid.smite_price()}, main.res)
	repair_btn.disabled = not main.can_repair()
	if main.repairing():
		repair_btn.plain(Keys.say("Repair  {repair}\ndwarves are at work"))
	else:
		repair_btn.price(Keys.say("Repair  {repair}"), main.repair_cost(), main.res)
	if raid.calm():
		var what: Dictionary = Raid.THEMES[raid.next_theme]
		wave_label.text = "%s\nWave %d in %d:%02d" % [what["name"], raid.wave + 1, int(raid.timer) / 60, int(raid.timer) % 60]
		wave_label.tooltip_text = "%s\n%s" % [Raid.crowd_text(raid.next_wave), what["hint"]]
		var boss := raid.boss_of(raid.wave + 1)
		if boss != "":
			wave_label.tooltip_text += "\n%s." % Elf.KINDS[boss]["hint"]
			if raid.boss_back and boss != "king":
				wave_label.tooltip_text += "\nThis time they stay at the gate until they are beaten, or the keep falls."
		else:
			var name_: String = Elf.KINDS[raid.next_boss()]["name"]
			wave_label.tooltip_text += "\nThe %s comes with wave %d%s." % [name_, raid.boss_due, ", and has the plans for the %s" % World.PICK_NAME[raid.bosses + 1].to_lower() if raid.bosses < Raid.BOSSES.size() else ""]
		var assault := raid.assault_after(raid.wave)
		if assault > raid.wave + 1:
			wave_label.tooltip_text += "\nThe next great assault is wave %d." % assault
		if raid.snowing():
			wave_label.tooltip_text += "\nSnow falls until this wave is beaten. Nobody works without a warm meal."
		elif Raid.snows_at(raid.wave + 2):
			wave_label.tooltip_text += "\nSnow comes after this wave. Store warm meals."
		if raid.storm_near():
			wave_label.tooltip_text += "\nIt comes with a thunderstorm: lightning strikes elves, rain runs in through the openings of the traps."
		horn_btn.text = "Call them\n+%s gold" % Num.short(raid.horn_gold())
		horn_btn.tooltip_text = "Sounds the horn: the next wave comes now. The sooner, the more gold.\nEvery wave the horn pays better."
	else:
		wave_label.text = "%s\nWave %d, %s" % [Raid.THEMES[raid.theme]["name"], raid.wave, good_elves(raid.elves.size() + raid.queue.size())]
		wave_label.tooltip_text = Raid.THEMES[raid.theme]["hint"]
		horn_btn.text = "Show\nthe elves"
		horn_btn.tooltip_text = "Moves the view to the first elf."


## Button for a building: picture, name and price. Choosing it closes the tree.
func type_button(type: String) -> PriceButton:
	var b := PriceButton.new()
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 15)
	b.icon = Art.tex(type)
	b.tooltip_text = _type_tip(type)
	_add_type_button(b, type)
	return b


func _type_tip(type: String) -> String:
	var def: Dictionary = Building.TYPES[type]
	var tip := "%s\nChamber: %d x %d cells" % [def["tip"], def["size"].x, def["size"].y]
	if Building.AMMO.has(type):
		var good: String = Building.AMMO[type]["res"]
		var from := BuildTree.PLACE.keys().filter(func(k: String): return BuildTree.rate_out(k, good) > 0.0).map(func(k: String): return Building.TYPES[k]["name"])
		tip += "\nAmmunition: %s, from: %s" % [RES_LABEL[good].to_lower(), ", ".join(from)]
	return tip


func _add_part_key(row: Container, key: String) -> void:
	var l := Label.new()
	l.text = key
	l.add_theme_font_size_override("font_size", 26)
	row.add_child(l)
	part_keys.append(l)


## Lights the button of the part that is on the screen, or that the controller is in.
func _show_part() -> void:
	var y := build_scroll.scroll_vertical + 40.0
	var bar := build_scroll.get_v_scroll_bar()
	if main.pad and main.pad.on and tree.is_ancestor_of(main.pad.on):
		y = main.pad.on.position.y
	elif bar.max_value > bar.page and bar.value >= bar.max_value - bar.page - 1.0:
		y = INF
	var now := 0
	for k in BuildTree.PARTS.size():
		if y >= tree.part_y(BuildTree.PARTS[k]):
			now = k
	for k in part_btns.size():
		part_btns[k].set_pressed_no_signal(k == now)
	for l in part_keys:
		l.visible = Keys.pad


## Lets the build menu glide to one of its parts.
func _jump(y: float) -> void:
	if glide:
		glide.kill()
	glide = create_tween().set_ignore_time_scale()  # also while the game is paused
	glide.tween_property(build_scroll, "scroll_vertical", int(y), 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _add_type_button(b: Button, type: String) -> void:
	b.pressed.connect(func():
		main.build_type = type
		show_mode("build"))
	build_btns[type] = b


## Short message in the info box.
func flash(text: String, secs := 4.0) -> void:
	flash_text = text
	flash_t = Time.get_ticks_msec() + secs * 1000.0


## Shown for the selected building: who works there, and a button to change that.
func _add_work_panel(col: VBoxContainer) -> void:
	work_panel = PanelContainer.new()
	work_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	work_panel.visible = false
	col.add_child(work_panel)
	Bounce.door(work_panel, Vector2(0.0, 1.0))
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	work_panel.add_child(box)
	work_label = Label.new()
	work_label.custom_minimum_size.x = 210
	box.add_child(work_label)
	work_btn = _build_button(box, "")
	work_btn.pressed.connect(_on_work_btn)
	up_btn = _build_button(box, "")
	up_btn.pressed.connect(func(): main.order_levels(main.selected, 10 if main.many() else 1))
	refill_btn = _build_button(box, "")
	refill_btn.tooltip_text = "Whether dwarves bring ammunition here or wind up the trapdoor.\nSwitch it off to save goods or work for something else."
	refill_btn.pressed.connect(func(): main.selected.refill = not main.selected.refill)
	make_btn = _build_button(box, "")
	Keys.bind(make_btn, "tooltip_text", "{Click} to choose the product. With \"all\" the dwarf makes what is scarcest.")
	make_btn.pressed.connect(_on_make_btn)
	bolts_btn = _build_button(box, "")
	bolts_btn.icon = icon("bolts")
	bolts_btn.tooltip_text = "%s make %d bolts. Stops at %d in store. Ordered picks come first." % [main.cost_text(Building.BOLT_COST), Building.BOLT_BATCH, Building.BOLT_STOCK]
	bolts_btn.pressed.connect(func(): main.selected.bolts_on = not main.selected.bolts_on)


func _on_make_btn() -> void:
	var b: Building = main.selected
	if b:
		b.make = b.make + 1 if b.make + 1 < Building.RECIPES[b.type].size() else -1


func _on_work_btn() -> void:
	var b: Building = main.selected
	if b and b.worker:
		main.release_worker(b)
	elif b:
		main.assign_worker(b)


func _refresh_work_panel() -> void:
	var b: Building = main.selected
	work_panel.visible = b != null
	if b == null:
		return
	work_btn.visible = b.needs_worker()
	up_btn.visible = b.can_upgrade()
	if up_btn.visible:
		_refresh_up_btn(b)
	refill_btn.visible = b.built and Building.DEFENCE.has(b.type)
	var what := "Wind up" if b.type == "trapdoor" else "Refill"
	refill_btn.text = what + (": on" if b.refill else ": off")
	make_btn.visible = b.built and Building.RECIPES.has(b.type) and Building.RECIPES[b.type].size() > 1
	if make_btn.visible:
		var outs: Array = Building.RECIPES[b.type].map(func(r: Dictionary): return r["out"].keys()[0])
		make_btn.text = "Makes: all" if b.make < 0 else "Makes only\n%s" % RES_LABEL[outs[b.make]].to_lower()
		make_btn.icon = null if b.make < 0 else icon(outs[b.make])
	bolts_btn.visible = b.built and b.type == "forge"
	bolts_btn.text = "Bolts: on" if b.bolts_on else "Bolts: off"
	var who := "No workers needed"
	if not b.built:
		who = "Under construction"
	elif b.needs_worker():
		who = "Worker: " + (b.worker.dname if b.worker else "none")
		if b.worker and b.type in Building.CREWED:
			var n := b.worker.stars()
			who += "\n%s, %d %% critical" % [main._stars_text(n), roundi(n * Dwarf.LUCK * 100.0)] if n > 0 else "\nNo star yet"
	work_label.text = b.title() + "\n" + who
	work_btn.text = "Send away" if b.worker else "Assign\nbest dwarf" if b.type in Building.CREWED else "Assign\nnearest dwarf"


## Says which goods can never be enough, because no more of them is made or kept.
func _too_small(cost: Dictionary) -> String:
	var tip := ""
	for k: String in cost:
		if cost[k] > main.stock_limit(k):
			tip += "\nThe storages are too small for %s %s. Upgrade one." % [Num.short(cost[k]), RES_LABEL[k].to_lower()]
	return tip


func _refresh_up_btn(b: Building) -> void:
	var next := b.level + b.ordered + 1
	var cost := Building.upgrade_cost(b.type, next - 1)
	up_btn.price(Keys.say("Level %d  {level}" % next), cost, main.res)
	up_btn.disabled = not main.can_upgrade(b)
	var tip := ""
	if Building.DEFENCE.has(b.type):
		tip = "Damage x%s instead of x%s" % [Num.short(Num.grow(Building.POWER, next)) if next > 8 else "%.1f" % Num.grow(Building.POWER, next), Num.short(b.power()) if b.level > 8 else "%.1f" % b.power()]
	elif b.type == "storage":
		tip = "Holds %s of each good instead of %s" % [Num.short(main.STORAGE_CAP * Num.grow(Building.ROOMIER, next)), Num.short(main.STORAGE_CAP * Num.grow(Building.ROOMIER, b.level))]
	else:
		tip = "Turns over %s times the goods of level 1, now %s" % [Num.short(Num.times(next)), Num.short(b.times())]
	if b.type == "brewery":
		tip += "\nIf it is the best brewery, every dwarf carries up to %s, now %s" % [Num.short(Dwarf.CARRY * Num.times(next)), Num.short(Dwarf.CARRY * main.carry())]
	tip += _too_small(cost)
	if b.ordered > 0:
		tip += "\n%d ordered, a dwarf does the work." % b.ordered
	up_btn.tooltip_text = tip + Keys.say("\n{more} to order up to 10 levels.")


func _build_button(row: Container, text: String) -> PriceButton:
	var b := PriceButton.new()
	b.text = text
	b.custom_minimum_size = Vector2(120, 66)
	b.add_theme_font_size_override("font_size", 16)
	b.focus_mode = Control.FOCUS_NONE
	row.add_child(b)
	return b


func _refresh_build_row() -> void:
	tree.arrange(main.depth())
	for type: String in build_btns:
		if type == "floor":
			build_btns[type].price("Wood floor", {"beams": 1}, main.res, " per cell")
			build_btns[type].modulate.a = 1.0 if main.can_afford({"beams": 1}) else 0.8
			continue
		var def: Dictionary = Building.TYPES[type]
		var n: int = main.count_built(type)
		build_btns[type].icon = Art.tex(type if main.knows(type) else "plan")
		if not main.knows(type):
			build_btns[type].plain("%s\nplan is missing" % def["name"])
			build_btns[type].tooltip_text = "The plan for this trap hangs in one of the old halls in the rock.\nLook for old masonry. The guards of the keep know some, too."
			build_btns[type].disabled = true
			build_btns[type].modulate.a = 0.75
			continue
		build_btns[type].disabled = false
		build_btns[type].tooltip_text = _type_tip(type)
		build_btns[type].price(def["name"] + ("  (%d)" % n if n > 0 else ""), main.price_of(type), main.res)
		build_btns[type].modulate.a = 1.0 if main.can_afford(main.price_of(type)) else 0.8
	for k in 3:
		pick_btns[k].visible = k <= main.depth()  # the next one shows who has its plans
		if k == main.depth():
			pick_btns[k].on_way = 0
			pick_btns[k].plain("Beat the " + main.plans_with(k + 1))
			pick_btns[k].tooltip_text = "%s: the %s has the plans and comes with wave %d.\nIt digs harder rock, and shows what can be built with the treasures in there." % [World.PICK_NAME[k + 1], main.plans_with(k + 1), main.raid.boss_due]
			pick_btns[k].disabled = true
			continue
		var have: int = main.dwarves.filter(func(d: Dwarf): return d.tier >= k + 1).size()
		pick_btns[k].price("%s  %d/%d" % [World.PICK_NAME[k + 1], have, main.dwarves.size()], Building.PICK_COST[k + 1], main.res)
		var on_way: int = main.picks_coming(k + 1)
		pick_btns[k].on_way = on_way
		var tip := "Orders one for one dwarf, who digs and mines faster with it. Diggers get theirs first."
		if on_way > 0:
			tip += "\n%d ordered and on the way." % on_way
		if main.count_built("forge") == 0:
			tip = "Build a forge first."
		elif main.pick_tier < k:
			tip = "First one dwarf needs the pick before it."
		pick_btns[k].tooltip_text = tip
		pick_btns[k].disabled = not main.can_order_pick(k + 1)
	var level: int = main.keep_level
	keep_btn.icon = Art.tex("keep" if level == 1 else "keep_%d" % level)
	# set only once: a button that is off for a moment forgets that it is being pressed
	keep_btn.disabled = not (main.can_order_keep() or main.can_reinforce())
	if level >= Building.KEEP.size():
		if main.keep_work() == null:
			keep_btn.price("Reinforce keep", main.reinforce_cost(), main.res)
		else:
			keep_btn.plain("Reinforce keep\ndwarves are at work")
		keep_btn.tooltip_text = "%s more health for the keep and more damage for its archers and guards.\nCan be done again and again. Now: level %d" % ["40 %", main.raid.rank + 1] + _too_small(main.reinforce_cost())
	elif main.keep_work():
		keep_btn.plain("%s\nunder construction" % Building.KEEP[level]["name"])
	else:
		var first := "" if main.raid.beaten() >= Building.KEEP[level]["wave"] else "  (wave %d)" % Building.KEEP[level]["wave"]
		keep_btn.price(Building.KEEP[level]["name"] + first, Building.KEEP[level]["cost"], main.res)
		keep_btn.tooltip_text = "Next stage of the keep: %d more storage per resource, %d more beds.\nWave %d has to be beaten first. %s%s" % [main.KEEP_CAP, main.KEEP_BEDS, Building.KEEP[level]["wave"], Building.KEEP[level]["draws"], "\n" + Building.KEEP[level]["how"] if Building.KEEP[level].has("how") else ""]


func show_mode(m: String) -> void:
	build_row.visible = m == "build" and main.build_type == ""
	filler.visible = not build_row.visible
	_refresh_goal()  # makes room for the menu
	smite_btn.set_pressed_no_signal(m == "smite")
	place_bar.visible = m == "smite" or (m == "build" and main.build_type != "")
	place_back.visible = m == "build"
	if m == "smite":
		place_label.text = Keys.say("{again} when the ring meets the elf:\nthe closer, the harder the stroke, up to twice." if main.smite_elf
			else "Lightning: {click} an elf under the open sky.\n{stop} to stop.")
	elif place_bar.visible:
		var type: String = main.build_type
		place_label.text = Keys.say("%s\n{Clickon} its place. {more} to build several.") % ("Wood floor: " + Keys.say("{drag}").to_lower() if type == "floor" else Building.TYPES[type]["name"] + ", " + main.cost_text(main.price_of(type)))
	for k: String in tool_btns:
		if k == m and not tool_btns[k].button_pressed:
			Bounce.hop(tool_btns[k])
		tool_btns[k].set_pressed_no_signal(k == m)


func show_speed(s: float) -> void:
	for e in speed_btns:
		if is_equal_approx(e[0], s) and not e[1].button_pressed:
			e[1].button_pressed = true


## Gold that still flies here does not count yet.
func _true_number(k: String) -> int:
	return maxi(main.res[k] - (main.loot_view.held if k == "gold" else 0), 0)


func _write(k: String) -> void:
	res_labels[k].text = "%s %s" % [RES_LABEL[k], Num.short(roundf(shown[k]))]
	chip_labels[k].text = Num.short(roundf(shown[k]))


## The numbers of the goods count up and down instead of jumping, by the clock on the wall.
func _process(_dt: float) -> void:
	var now := Time.get_ticks_msec()
	var dt := minf((now - last) / 1000.0, 0.1)
	last = now
	if build_row.visible:
		_show_part()
	for k: String in shown:
		var to := float(_true_number(k))
		if shown[k] == to:
			continue
		shown[k] = to if Bounce.calm else move_toward(shown[k], to, maxf(absf(to - shown[k]) * (1.0 - exp(-9.0 * dt)), 12.0 * dt))
		_write(k)


## Picture of the gold among the goods, on the screen. INF if it cannot be seen.
func gold_place() -> Vector2:
	var pair := _gold_pair()
	return pair.get_child(0).get_global_rect().get_center() if pair.is_visible_in_tree() else Vector2.INF


func _gold_pair() -> Control:
	return (res_labels if goods_box.full.visible else chip_labels)["gold"].get_parent()


func gold_came() -> void:
	Bounce.nudge(_gold_pair())


## Where the gold for the horn sets out.
func horn_spots() -> PackedVector2Array:
	var from: Control = horn_btn if horn_btn.is_visible_in_tree() else wave_box.chip
	var out := PackedVector2Array()
	for k in 6:
		out.append(from.get_global_rect().get_center())
	return out


## `warn` puts a red mark on the chip of the dwarves.
func refresh(res: Dictionary, st: String, inf: String, warn := false) -> void:
	alert.visible = warn
	for k in res_labels:
		if not shown.has(k):
			shown[k] = float(_true_number(k))
			_write(k)
		for l: Label in [res_labels[k], chip_labels[k]]:
			l.add_theme_color_override("font_color", FULL if res[k] >= main.cap() else INK)
			l.get_parent().visible = main.goods_met.has(k)
		res_labels[k].get_parent().tooltip_text = "%s of %s. Storages raise the limit.%s" % [Num.short(res[k]), Num.short(main.cap()), RES_TIP.get(k, "")]
	status.text = st
	info.text = flash_text if Time.get_ticks_msec() < flash_t else inf
	_refresh_work_panel()
	_refresh_defence()
	_refresh_goal()
	if build_row.visible:
		_refresh_build_row()
