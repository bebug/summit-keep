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
	"smelter": {"name": "Smelter", "size": Vector2i(3, 2), "cost": {"stone": 25}, "time": 10.0,
		"tip": "An assigned dwarf turns 2 iron ore and 1 coal into 1 iron."},
	"forge": {"name": "Forge", "size": Vector2i(3, 2), "cost": {"stone": 20}, "time": 10.0,
		"tip": "An assigned dwarf makes better picks for harder rock."},
}
const ORDER := ["storage", "house", "farm", "smelter", "forge"]

const SMELT_IN := {"iron_ore": 2, "coal": 1}
## Seconds per batch. Buildings listed here need an assigned dwarf.
const WORK_TIME := {"smelter": 5.0, "farm": 20.0, "forge": 12.0}
const HARVEST := 4
## Price of the next pick, by current pick tier.
const PICK_COST := [{"iron": 5, "stone": 10}, {"iron": 10, "coal": 10}, {"iron": 10, "crystal": 4}]

var type := ""
var rect := Rect2i()
var built := false
var progress := 0.0  ## seconds of work done on the site or the current batch
var loaded := false  ## smelter: ore and coal are already in the furnace
var builder: Dwarf  ## who is putting it up right now
var worker: Dwarf  ## who is assigned to run it


func _init(t: String, r: Rect2i) -> void:
	type = t
	rect = r


func title() -> String:
	return TYPES[type]["name"]


func needs_worker() -> bool:
	return built and WORK_TIME.has(type)


func work_need() -> float:
	return WORK_TIME.get(type, 1.0) if built else TYPES[type]["time"]


## Floor cell where the worker stands.
func work_spot() -> Vector2i:
	return Vector2i(rect.position.x + rect.size.x / 2, rect.end.y - 1)
