class_name Building
extends RefCounted
## One building in a dug chamber: construction site first, workplace once built.

const TYPES := {
	"storage": {"name": "Storage", "size": Vector2i(3, 2), "cost": {"stone": 10}, "time": 5.0,
		"tip": "Raises the limit of every resource by 60."},
	"house": {"name": "House", "size": Vector2i(3, 2), "cost": {"stone": 20}, "time": 8.0,
		"tip": "Two beds. A new dwarf moves in for 8 food."},
	"farm": {"name": "Mushroom farm", "size": Vector2i(4, 2), "cost": {"stone": 15}, "time": 6.0,
		"tip": "An assigned dwarf grows 4 food per harvest."},
	"mine": {"name": "Mine", "size": Vector2i(3, 2), "cost": {"stone": 15}, "time": 8.0,
		"tip": "Stands on an uncovered vein. An assigned dwarf mines it until it is empty."},
	"smelter": {"name": "Smelter", "size": Vector2i(3, 2), "cost": {"stone": 25}, "time": 10.0,
		"tip": "An assigned dwarf turns 2 iron ore and 1 coal into 1 iron."},
	"forge": {"name": "Forge", "size": Vector2i(3, 2), "cost": {"stone": 20}, "time": 10.0,
		"tip": "An assigned dwarf makes better picks for harder rock."},
	"rockfall": {"name": "Rockfall", "size": Vector2i(2, 2), "cost": {"stone": 15}, "time": 8.0,
		"tip": "Drops 2 stone on elves who climb or walk uphill below it. Works on its own.\nMust touch the outer crust beside a steep part of the path. Dwarves refill it from the storage."},
	"thrower": {"name": "Bolt thrower", "size": Vector2i(2, 2), "cost": {"stone": 10, "iron": 2}, "time": 10.0,
		"tip": "An assigned dwarf shoots at elves up to 10 cells away and helps elsewhere between the waves.\nMust touch the outer crust beside the path. Needs bolts from the forge."},
	"repair": {"name": "Repairs", "size": Vector2i(1, 1), "cost": {"stone": 10}, "time": 6.0, "tip": ""},
	"keep": {"name": "Keep", "size": Vector2i(1, 1), "cost": {}, "time": 30.0, "tip": ""},
}
const ORDER := ["storage", "house", "farm", "mine", "smelter", "forge"]
const DEFENCE := ["rockfall", "thrower"]
## What a trap shoots with: goods, room for how many, use per shot.
const AMMO := {"rockfall": {"res": "stone", "cap": 16, "shot": 2}, "thrower": {"res": "bolts", "cap": 24, "shot": 1}}
const BOLT_COST := {"iron": 1, "coal": 1}
const BOLT_BATCH := 8
const BOLT_STOCK := 48  ## the forge stops here, to leave iron for other things
const REPAIR_HP := 25.0

const SMELT_IN := {"iron_ore": 2, "coal": 1}
## Seconds per batch. Buildings listed here need an assigned dwarf.
const WORK_TIME := {"mine": 4.0, "smelter": 5.0, "farm": 20.0, "forge": 12.0, "thrower": 1.1}
const HARVEST := 4
const SMELT_TRIP := 3  ## batches the smelter dwarf fetches at once
const MINE_YIELD := [0, 2, 2, 1, 1]  ## units per batch, by ore kind
## Price of the next pick, by current pick tier.
const PICK_COST := [{"iron": 5, "stone": 10}, {"iron": 10, "coal": 10}, {"iron": 10, "crystal": 4}]
## Stages of the keep. Reaching the last one completes the mountain.
const KEEP := [
	{"name": "Stone keep", "cost": {}},
	{"name": "Guarded keep", "cost": {"stone": 40, "gold": 10}},
	{"name": "Golden keep", "cost": {"stone": 60, "iron": 10, "gold": 40}},
	{"name": "Summit Keep", "cost": {"stone": 100, "iron": 25, "gold": 80, "crystal": 15}}]

var type := ""
var rect := Rect2i()
var built := false
var progress := 0.0  ## seconds of work done on the site or the current batch
var stock := 0  ## smelter: batches of ore and coal waiting; forge: 1 while bolts are in the making
var kind := 0  ## mine: ore kind of the vein
var ammo := 0
var reload := 0.0
var exit := Vector2.ZERO  ## opening in the crust, in cells
var exit_s := -1.0  ## where on the elf path it is
var supplier: Dwarf  ## who is fetching ammunition
var refill := true  ## trap: dwarves bring ammunition
var bolts_on := false  ## forge: make bolts while no pick is ordered
var spent := false  ## mine: the vein is empty
var builder: Dwarf  ## who is putting it up right now
var worker: Dwarf  ## who is assigned to run it


func _init(t: String, r: Rect2i) -> void:
	type = t
	rect = r


func title() -> String:
	return TYPES[type]["name"]


func needs_worker() -> bool:
	return built and WORK_TIME.has(type) and not spent


func work_need() -> float:
	return WORK_TIME.get(type, 1.0) if built else TYPES[type]["time"]


func ammo_room() -> int:
	return AMMO[type]["cap"] - ammo if built and AMMO.has(type) else 0


## Load with which the worker sets off for the storage.
func trip() -> int:
	return HARVEST if type == "farm" else Dwarf.CARRY


## Goods the worker carries away from here.
func makes() -> String:
	match type:
		"farm": return "food"
		"mine": return World.ORE_KEY[kind]
		"smelter": return "iron"
		"forge": return "bolts"
	return ""


## Floor cell where the worker stands.
func work_spot() -> Vector2i:
	return Vector2i(rect.position.x + rect.size.x / 2, rect.end.y - 1)


func to_save() -> Dictionary:
	return {"type": type, "rect": rect, "built": built, "progress": progress, "stock": stock, "kind": kind, "spent": spent, "ammo": ammo, "refill": refill, "bolts_on": bolts_on}


static func from_save(d: Dictionary) -> Building:
	var b := Building.new(d["type"], d["rect"])
	for k in ["built", "progress", "stock", "kind", "spent", "ammo", "refill", "bolts_on"]:
		b.set(k, d.get(k, b.get(k)))
	return b
