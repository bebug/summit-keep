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
	"keep": {"name": "Keep", "size": Vector2i(1, 1), "cost": {}, "time": 30.0, "tip": ""},
}
const ORDER := ["storage", "house", "farm", "mine", "smelter", "forge"]

const SMELT_IN := {"iron_ore": 2, "coal": 1}
## Seconds per batch. Buildings listed here need an assigned dwarf.
const WORK_TIME := {"mine": 4.0, "smelter": 5.0, "farm": 20.0, "forge": 12.0}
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
var stock := 0  ## smelter: batches of ore and coal waiting at the furnace
var kind := 0  ## mine: ore kind of the vein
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


## Load with which the worker sets off for the storage.
func trip() -> int:
	return HARVEST if type == "farm" else Dwarf.CARRY


## Floor cell where the worker stands.
func work_spot() -> Vector2i:
	return Vector2i(rect.position.x + rect.size.x / 2, rect.end.y - 1)


func to_save() -> Dictionary:
	return {"type": type, "rect": rect, "built": built, "progress": progress, "stock": stock, "kind": kind, "spent": spent}


static func from_save(d: Dictionary) -> Building:
	var b := Building.new(d["type"], d["rect"])
	for k in ["built", "progress", "stock", "kind", "spent"]:
		b.set(k, d[k])
	return b
