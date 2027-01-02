class_name Building
extends RefCounted
## One building in a dug chamber: construction site first, workplace once built.

const TYPES := {
	"storage": {"name": "Storage", "size": Vector2i(3, 2), "cost": {"stone": 10}, "time": 5.0,
		"tip": "Raises the limit of every resource by 60, and by more with each level."},
	"house": {"name": "House", "size": Vector2i(3, 2), "cost": {"stone": 30}, "time": 8.0,
		"tip": "Three beds. A new dwarf moves in for 8 food.\nEvery house you have makes the next one dearer. From the third on they cost gold, too."},
	"quarry": {"name": "Quarry", "size": Vector2i(3, 2), "cost": {"stone": 10}, "time": 6.0,
		"tip": "An assigned dwarf breaks 2 stone at a time and never runs out.\nMust stand on solid rock."},
	"farm": {"name": "Mushroom farm", "size": Vector2i(4, 2), "cost": {"stone": 15}, "time": 6.0,
		"tip": "An assigned dwarf grows 4 food per harvest."},
	"kitchen": {"name": "Kitchen", "size": Vector2i(3, 2), "cost": {"stone": 20, "iron": 1}, "time": 8.0,
		"tip": "An assigned dwarf cooks 2 food over 1 coal into 3 warm meals.\nSmiths, mechanics, powder makers and diggers in basalt need them to work at full speed.\nWhile snow falls, nobody works without a warm meal except the cook."},
	"brewery": {"name": "Brewery", "size": Vector2i(3, 2), "cost": {"beams": 6, "blocks": 4, "iron": 2}, "time": 10.0,
		"tip": "An assigned dwarf brews 2 food and 1 wood into 2 beer.\nA dwarf who has beer with a warm meal is quicker, and only then digs deep stone at full speed.\nEach level of the best brewery lets every dwarf carry more."},
	"mine": {"name": "Mine", "size": Vector2i(3, 2), "cost": {"stone": 15}, "time": 8.0,
		"tip": "Stands on an uncovered vein. An assigned dwarf mines it, and it never runs out."},
	"grove": {"name": "Giant mushrooms", "size": Vector2i(3, 3), "cost": {"stone": 15}, "time": 8.0,
		"tip": "An assigned dwarf grows giant mushrooms and fells 4 wood per harvest."},
	"sawmill": {"name": "Sawmill", "size": Vector2i(3, 2), "cost": {"stone": 20}, "time": 8.0,
		"tip": "An assigned dwarf saws 2 wood into 2 beams, for wooden floors, traps and workshops."},
	"stonecutter": {"name": "Stonecutter", "size": Vector2i(3, 2), "cost": {"stone": 15, "beams": 4}, "time": 8.0,
		"tip": "An assigned dwarf cuts 2 stone into a block or a boulder.\nAlways leaves 20 stone in the storage."},
	"workshop": {"name": "Workshop", "size": Vector2i(3, 2), "cost": {"beams": 6, "blocks": 4}, "time": 10.0,
		"tip": "An assigned dwarf turns 2 beams and 2 iron into a gear or into 16 bolts.\nAlways leaves 10 iron in the storage."},
	"pitch": {"name": "Pitch cooker", "size": Vector2i(3, 2), "cost": {"stone": 20, "beams": 4}, "time": 10.0,
		"tip": "An assigned dwarf boils 2 wood over 1 coal into 2 pitch."},
	"powder": {"name": "Powder mill", "size": Vector2i(3, 2), "cost": {"beams": 4, "blocks": 4}, "time": 10.0,
		"tip": "An assigned dwarf grinds 2 sulphur and 1 coal into 2 powder."},
	"smelter": {"name": "Iron smelter", "size": Vector2i(3, 2), "cost": {"stone": 25}, "time": 10.0,
		"tip": "An assigned dwarf turns 2 iron ore and 1 coal into 1 iron."},
	"copper_smelter": {"name": "Copper smelter", "size": Vector2i(3, 2), "cost": {"stone": 25}, "time": 10.0,
		"tip": "An assigned dwarf turns 2 copper ore and 1 coal into 1 copper.\nCopper ore lies in the granite."},
	"steelworks": {"name": "Steelworks", "size": Vector2i(3, 2), "cost": {"blocks": 6, "iron": 4}, "time": 12.0,
		"tip": "An assigned dwarf melts 2 iron and 1 wolfram ore over 1 coal into 1 steel.\nWolfram ore lies in the granite. Always leaves 10 iron in the storage."},
	"coppersmith": {"name": "Coppersmith", "size": Vector2i(3, 2), "cost": {"stone": 20, "beams": 4}, "time": 10.0,
		"tip": "An assigned dwarf bends 2 copper into 2 pipes, for steam and pitch."},
	"forge": {"name": "Forge", "size": Vector2i(3, 2), "cost": {"stone": 20}, "time": 10.0,
		"tip": "An assigned dwarf makes better picks, one for each dwarf you order it for. Makes simple bolts in between."},
	"rockfall": {"name": "Rockfall", "size": Vector2i(2, 2), "cost": {"stone": 15}, "time": 8.0,
		"tip": "Drops 2 stone on elves who climb or walk uphill below it. Needs an assigned dwarf during a wave.\nMust touch the outer crust beside a steep part of the path. Dwarves refill it from the storage."},
	"thrower": {"name": "Bolt thrower", "size": Vector2i(2, 2), "cost": {"stone": 10, "iron": 2}, "time": 10.0,
		"tip": "An assigned dwarf shoots at elves up to 10 cells away and helps elsewhere between the waves.\nMust touch the outer crust beside the path. Needs bolts from the forge."},
	"roller": {"name": "Rolling boulder", "size": Vector2i(2, 2), "cost": {"stone": 10, "beams": 4, "gears": 1}, "time": 10.0,
		"tip": "Sends one big boulder down the path. It hits every elf on its way. Needs an assigned dwarf during a wave.\nMust touch the outer crust at the top of a long slope. Needs boulders from the stonecutter."},
	"trapdoor": {"name": "Trapdoor", "size": Vector2i(2, 2), "cost": {"beams": 6, "gears": 2}, "time": 10.0,
		"tip": "Opens under the elves and drops up to 4 of them onto spikes, the others walk across. Needs no ammunition, a dwarf winds it up again.\nMust stand right below the path, with only the outer crust between."},
	"spout": {"name": "Pitch spout", "size": Vector2i(2, 2), "cost": {"stone": 10, "beams": 4, "pipes": 2}, "time": 10.0,
		"tip": "Pours pitch over the path below. Elves in it are slow, and a blast or a crystal beam sets it on fire. Needs an assigned dwarf during a wave.\nMust touch the outer crust beside the path. Needs pitch."},
	"steam": {"name": "Steam vent", "size": Vector2i(2, 2), "cost": {"blocks": 4, "pipes": 4}, "time": 10.0,
		"tip": "Scalds every elf within 3 cells of its opening for 3 seconds, armour or not. Needs an assigned dwarf during a wave.\nMust touch the outer crust beside the path. Burns coal."},
	"blast": {"name": "Blast chamber", "size": Vector2i(2, 2), "cost": {"blocks": 4, "iron": 4}, "time": 10.0,
		"tip": "Blows up everything within 3 cells of its opening, armour or not. Lights pitch. Needs an assigned dwarf during a wave.\nMust touch the outer crust beside the path. Needs powder."},
	"prism": {"name": "Crystal beam", "size": Vector2i(2, 2), "cost": {"steel": 3, "gears": 2, "crystal": 3}, "time": 12.0,
		"tip": "Burns the first elf in sight, up to 12 cells away, armour or not. Lights pitch. Works on its own, nobody but the clan knows how.\nMust touch the outer crust beside the path. One crystal lasts 6 seconds."},
	"repair": {"name": "Repairs", "size": Vector2i(1, 1), "cost": {"stone": 10}, "time": 6.0, "tip": ""},
	"upgrade": {"name": "Upgrade", "size": Vector2i(1, 1), "cost": {}, "time": 6.0, "tip": ""},
	"roots": {"name": "Roots", "size": Vector2i(1, 1), "cost": {}, "time": 10.0, "tip": ""},
	"reinforce": {"name": "Stronger walls", "size": Vector2i(1, 1), "cost": {"blocks": 40, "steel": 20, "gold": 60}, "time": 20.0, "tip": ""},
	"keep": {"name": "Keep", "size": Vector2i(1, 1), "cost": {}, "time": 30.0, "tip": ""},
}
## Upgrades have no end. Every level costs this much more than the one before.
const DEARER := 1.5
const NO_UPGRADE := ["house", "repair", "keep", "upgrade", "reinforce", "roots"]
const HOUSE_DEARER := 1.25  ## every house the clan has makes the next one so much dearer
const HOUSE_GOLD := 5.0  ## for the third house, from then on it grows like the stone
const POWER := 1.4  ## damage of a trap per level
const HUNGRIER := 1.2  ## ammunition per shot and level
const ROOMIER := 1.6  ## storage per level; more than DEARER, so that the next level always fits in
const DEFENCE := ["rockfall", "thrower", "roller", "trapdoor", "spout", "steam", "blast", "prism"]
## Weapons that only work while the assigned dwarf stands at them. The trapdoor just has to be wound up,
## and how the crystal beam aims by itself is a secret of the clan.
const CREWED := ["rockfall", "thrower", "roller", "spout", "steam", "blast"]
## Traps the clan has to find the plans for, in old halls: tier of the pick for the rock where they turn up.
const PLANS := {"roller": 0, "trapdoor": 0, "steam": 1, "spout": 1, "blast": 2, "prism": 2}
## Buildings whose goods lie deeper: how many bosses have to be beaten before anybody thinks of them.
## Each boss drops the plans for the next pick, and with it the clan gets one kind of rock deeper.
const DEPTH := {"copper_smelter": 1, "steelworks": 1, "coppersmith": 1, "pitch": 1, "spout": 1, "steam": 1, "powder": 2, "blast": 2, "prism": 2}
## What a trap shoots with: goods, room for how many, use per shot.
const AMMO := {"rockfall": {"res": "stone", "cap": 16, "shot": 2}, "thrower": {"res": "bolts", "cap": 24, "shot": 1}, "roller": {"res": "boulders", "cap": 4, "shot": 1},
	"spout": {"res": "pitch", "cap": 12, "shot": 3}, "steam": {"res": "coal", "cap": 12, "shot": 2}, "blast": {"res": "powder", "cap": 8, "shot": 2}, "prism": {"res": "crystal", "cap": 6, "shot": 1}}
const ARM_TIME := 6.0  ## to wind up a trapdoor
const BOLT_COST := {"iron": 1, "coal": 1}
const BOLT_BATCH := 8
const BOLT_STOCK := 48  ## the forge stops here, to leave iron for other things
const REPAIR_HP := 25.0
const REPAIR_COST := [{"stone": 10}, {"stone": 20}, {"stone": 25, "blocks": 4}, {"stone": 30, "blocks": 8}]  ## for every stage of the keep

## Workplaces that turn goods into others. The worker fetches the input from a storage.
const RECIPES := {
	"smelter": [{"in": {"iron_ore": 2, "coal": 1}, "out": {"iron": 1}}],
	"copper_smelter": [{"in": {"copper_ore": 2, "coal": 1}, "out": {"copper": 1}}],
	"steelworks": [{"in": {"iron": 2, "wolfram": 1, "coal": 1}, "out": {"steel": 1}}],
	"coppersmith": [{"in": {"copper": 2}, "out": {"pipes": 2}}],
	"sawmill": [{"in": {"wood": 2}, "out": {"beams": 2}}],
	"stonecutter": [{"in": {"stone": 2}, "out": {"blocks": 1}}, {"in": {"stone": 2}, "out": {"boulders": 1}}],
	"pitch": [{"in": {"wood": 2, "coal": 1}, "out": {"pitch": 2}}],
	"kitchen": [{"in": {"food": 2, "coal": 1}, "out": {"meals": 3}}],
	"brewery": [{"in": {"food": 2, "wood": 1}, "out": {"beer": 2}}],
	"powder": [{"in": {"sulphur": 2, "coal": 1}, "out": {"powder": 2}}],
	"workshop": [{"in": {"beams": 2, "iron": 2}, "out": {"gears": 1}}, {"in": {"beams": 2, "iron": 2}, "out": {"bolts": 16}}],
}
## Workplaces that need no input and never run out.
const GROWS := {"farm": {"food": 4}, "grove": {"wood": 4}, "quarry": {"stone": 2}}
## Production stops at this much in store, below the general limit.
const STOCK := {"beams": 60, "blocks": 48, "boulders": 8, "gears": 8, "copper": 16, "steel": 40, "pipes": 16, "bolts": BOLT_STOCK, "pitch": 24, "powder": 24, "meals": 40, "beer": 40}
## Recipes leave this much in store for other uses.
const RESERVE := {"stone": 20, "iron": 10, "food": 8}
## The fare that crafts need, see Dwarf.FARE. The others are content with raw mushrooms.
const FARE := {"forge": 2, "steelworks": 2, "workshop": 2, "powder": 2}
## Room that one unit takes in the basket, if not 1.
const WEIGHT := {"boulders": 2}
## Seconds per batch. Buildings listed here need an assigned dwarf. Together with the recipes
## these give the balance of the build tree: about two suppliers for each consumer.
const WORK_TIME := {"mine": 10.0, "quarry": 10.0, "smelter": 5.0, "copper_smelter": 5.0, "steelworks": 10.0, "coppersmith": 10.0, "farm": 20.0, "forge": 10.0, "thrower": 1.1, "rockfall": 1.0, "roller": 1.0, "spout": 1.0, "steam": 1.0, "blast": 1.0,
	"grove": 20.0, "sawmill": 5.0, "stonecutter": 5.0, "workshop": 5.0, "pitch": 5.0, "powder": 5.0, "kitchen": 15.0, "brewery": 15.0}
const TRIP := 3  ## batches a dwarf brings at once
const OUT_CAP := 16  ## work stops when so many goods lie at the workplace
const MINE_YIELD := [0, 2, 2, 1, 1, 2, 2, 1]  ## units per batch, by ore kind
## Price of one pick for one dwarf: iron, steel, crystal.
const PICK_COST := [{}, {"iron": 2, "stone": 2}, {"steel": 2, "coal": 1}, {"steel": 2, "crystal": 2}]
## Stages of the keep: price, the wave that has to be beaten first, and whom the new splendour draws.
## After the last one the elves make their last assault. Beating it completes the mountain.
const KEEP := [
	{"name": "Stone keep", "cost": {}},
	{"name": "Guarded keep", "cost": {"stone": 40, "gold": 10, "meals": 10}, "wave": 3, "draws": "Druids and blade dancers have heard of it."},
	{"name": "Golden keep", "cost": {"blocks": 20, "steel": 8, "gold": 40, "beer": 10}, "wave": 10, "draws": "Ironclads and captains want its gold.",
		"how": "Steel takes wolfram ore from the granite. That needs the iron pick, and the Bulwark has the plans for it."},
	{"name": "Summit Keep", "cost": {"blocks": 40, "steel": 20, "gold": 80, "crystal": 15}, "wave": 15, "draws": "The elves gather for a last assault.",
		"how": "Crystal lies in the basalt. That needs the steel pick, and the Eagle rider has the plans for it."}]

var type := ""
var rect := Rect2i()
var built := false
var progress := 0.0  ## seconds of work done on the site or the current batch
var stock := 0  ## batches of input waiting; forge: 1 while bolts are in the making
var batch := 0  ## recipe the waiting input is for
var make := -1  ## recipe the player wants, -1 for all in turn
var out := {}  ## finished goods that wait for a dwarf to carry them away
var porter: Dwarf  ## who is coming for them
var pick := 0  ## forge: tier of the pick in the making
var picks := []  ## forge: finished picks
var kind := 0  ## mine: ore kind of the vein
var ammo := 0  ## trapdoor: 1 while it is wound up
var reload := 0.0
var caught := 0  ## trapdoor: elves it has taken since it opened
var exit := Vector2.ZERO  ## opening in the crust, in cells
var exit_s := -1.0  ## where on the elf path it is
var supplier: Dwarf  ## who is fetching ammunition or input
var refill := true  ## trap: dwarves bring ammunition
var bolts_on := true  ## forge: make bolts while no pick is ordered
var level := 1
var ordered := 0  ## levels that are paid for
var works: Building  ## the upgrade in progress
var vines: Building  ## trap: roots of the witch over its opening, until a dwarf has chopped them
var grown := 0.0  ## roots: how far they have spread, 0 to 1
var target: Building  ## upgrade: what gets better; roots: the trap below
var dealt := 0.0  ## trap: damage done in all
var dealt_wave := 0.0  ## and in this wave
var lucky := false  ## steam vent: the present cloud does critical damage
var beam_at: Elf  ## crystal beam: who it burns right now
var builder: Dwarf  ## who is putting it up right now
var worker: Dwarf  ## who is assigned to run it
var landed := -10000  ## ms on the clock on the wall when it was finished, for the picture
var shone := -10000  ## and when it rose by a level


func _init(t: String, r: Rect2i) -> void:
	type = t
	rect = r


func title() -> String:
	return TYPES[type]["name"] + (", level %d" % level if level > 1 else "")


func needs_worker() -> bool:
	return built and WORK_TIME.has(type)


func work_need() -> float:
	if built and type == "trapdoor":
		return ARM_TIME
	return WORK_TIME.get(type, 1.0) if built else TYPES[type]["time"]


func can_upgrade() -> bool:
	return built and not NO_UPGRADE.has(type)


## Price of a new one, if the clan has so many already.
static func price(kind_: String, have: int) -> Dictionary:
	var out: Dictionary = TYPES[kind_]["cost"].duplicate()
	if kind_ == "house":
		for k: String in out:
			out[k] = ceili(out[k] * pow(HOUSE_DEARER, have))
		if have >= 2:
			out["gold"] = ceili(HOUSE_GOLD * pow(HOUSE_DEARER, have - 2))
	return out


## Price of the step from this level to the next.
static func upgrade_cost(kind_: String, from: int) -> Dictionary:
	var trap := DEFENCE.has(kind_)
	var f := Num.grow(DEARER, from)
	var out := {}
	for k: String in TYPES[kind_]["cost"]:
		out[k] = ceili(TYPES[kind_]["cost"][k] * (2.0 if trap else 3.0) * f)
	if from >= 3 and not out.has("beams"):
		out["beams"] = ceili(2.0 * f)
	if from >= 3 and not kind_ in ["storage", "sawmill", "grove"]:
		out["iron"] = out.get("iron", 0) + ceili(f)
	if trap and from >= 4:
		out["gold"] = ceili(2.0 * Num.grow(DEARER, from - 2))
	if trap and from >= 5:
		out["steel"] = out.get("steel", 0) + ceili(Num.grow(DEARER, from - 4))
	return out


## Batches a workplace makes at once.
func times() -> int:
	return Num.times(level)


## Factor on the damage of a trap.
func power() -> float:
	return Num.grow(POWER, level)


func _use() -> int:
	return maxi(1, roundi(Num.grow(HUNGRIER, level)))


func shot() -> int:
	return AMMO[type]["shot"] * _use()


func ammo_cap() -> int:
	return AMMO[type]["cap"] * _use()


func out_cap() -> int:
	return OUT_CAP * times()


func ammo_room() -> int:
	return ammo_cap() - ammo if built and AMMO.has(type) else 0


## Units of ammunition a dwarf brings at once.
func basket(carry := 1) -> int:
	return mini(Dwarf.CARRY * carry / WEIGHT.get(AMMO[type]["res"], 1), ammo_cap() / 2)


## True if a dwarf has to wind up the trapdoor.
func slack() -> bool:
	return type == "trapdoor" and built and ammo == 0 and reload <= 0.0


## Room that the goods take in a basket.
static func weight(goods: Dictionary) -> int:
	var n := 0
	for k in goods:
		n += goods[k] * WEIGHT.get(k, 1)
	return n


func put_out(goods: Dictionary, n := 1) -> void:
	for k in goods:
		out[k] = out.get(k, 0) + goods[k] * n


## Goods the worker carries away from here.
func makes() -> String:
	if GROWS.has(type):
		return GROWS[type].keys()[0]
	if RECIPES.has(type):
		return RECIPES[type][batch]["out"].keys()[0]
	match type:
		"mine": return World.ORE_KEY[kind]
		"forge": return "bolts"
	return ""


## Floor cell where the worker stands.
func work_spot() -> Vector2i:
	return Vector2i(rect.position.x + rect.size.x / 2, rect.end.y - 1)


## The next level that is paid for becomes a building site at the workplace.
func start_works() -> void:
	works = Building.new("upgrade", Rect2i(work_spot(), Vector2i.ONE))
	works.target = self


func overgrow() -> void:
	vines = Building.new("roots", Rect2i(work_spot(), Vector2i.ONE))
	vines.target = self


func to_save() -> Dictionary:
	return {"type": type, "rect": rect, "built": built, "progress": progress, "stock": stock, "batch": batch, "out": out.duplicate(), "pick": pick, "picks": picks.duplicate(), "make": make, "reload": reload, "kind": kind, "level": level, "ordered": ordered, "dealt": dealt, "dealt_wave": dealt_wave, "works": works.progress if works else -1.0, "vines": vines.progress if vines else -1.0, "ammo": ammo, "caught": caught, "refill": refill, "bolts_on": bolts_on}


## Older saved games had one smelter for both metals.
func _split_smelter() -> void:
	if make == 1:
		type = "copper_smelter"
	elif batch == 1 and stock > 0:
		put_out({"copper_ore": 2, "coal": 1}, stock)
		stock = 0
	batch = 0
	make = -1


static func from_save(d: Dictionary) -> Building:
	var b := Building.new(d["type"], d["rect"])
	for k in ["built", "progress", "stock", "batch", "out", "pick", "picks", "make", "reload", "kind", "level", "ordered", "dealt", "dealt_wave", "ammo", "caught", "refill", "bolts_on"]:
		b.set(k, d.get(k, b.get(k)))
	if b.type == "smelter":
		b._split_smelter()
	if d.get("vines", -1.0) >= 0.0:
		b.overgrow()
		b.vines.progress = d["vines"]
		b.vines.grown = 1.0
	if b.ordered > 0:
		b.start_works()
		b.works.progress = maxf(d["works"], 0.0)
	return b
