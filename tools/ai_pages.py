"""What goes on which template for the picture AI, and what the AI is told about it. Used by ai_sheet.py.

Every page holds one or more pictures of the game in a grid. How a result comes back:
  outline  the shape of the picture stays, only the colours are taken (rooms, boards, stone frames)
  object   the new shape is used, moved and scaled to the place of the old one
  figure   like object, but never stretched
  tile     a whole square that repeats, made seamless
  strip    a band of sky that repeats sideways"""

PAGES = {}


def page(name, mode, cells, says, cols=1, rows=1, size=(1536, 1024), rules=""):
    """cells: (picture, what it shows) or (picture, what it shows, frame of a sheet)."""
    PAGES[name] = {"mode": mode, "cells": cells, "says": says, "cols": cols, "rows": rows, "size": size, "rules": rules}


# --- rooms, one to a page

ARCHED = "Keep the outline of the room exactly. No stone frame around it: the game adds one. No figures."
ROOMS = {
    "forge": "cosy dwarf smithy. Masonry hearth with hood and glowing coals on the left, bellows, anvil on a tree stump, tool rack, water barrel. No flames above the coals",
    "smelter": "iron smelter: a low vaulted furnace mouth with a chimney of masonry on top, a bed of dark coals inside, a small stack of iron bars outside on the right. The fire is out",
    "copper_smelter": "copper smelter: a round furnace with a riveted copper hood and a copper chimney, dark coals inside, green copper ore on the left and copper bars on the right. The fire is out",
    "steelworks": "steelworks: a tall red brick furnace with iron bands on the left, a casting trough with glowing steel, chains and hooks from the ceiling, blue-grey steel bars",
    "coppersmith": "coppersmith's workshop: copper coils and discs on the wall, bent pipes, a workbench with a half-rolled pipe, a stack of copper pipes",
    "sawmill": "sawmill: a bench with a big round saw blade and a log on it, a pile of cut logs with pale ends",
    "stonecutter": "stonecutter's workshop: a rough boulder with a chisel stuck in it, hammers on a rack, neat stacks of squared pale blocks",
    "workshop": "mechanic's workshop: brass and steel gear wheels on the wall, a workbench with vice and tools, a small drawer",
    "quarry": "small quarry: steps of pale grey rock with wedges driven in, a wooden pallet with broken stone",
    "pitch": "pitch kitchen: a big iron cauldron on chains under a wooden frame, firewood below it, two small barrels. The fire is out",
    "powder": "powder mill: a millstone with wooden crank, a heap of yellow sulphur, small red powder kegs with a white mark",
    "kitchen": "kitchen: a stone stove with a big copper pot and a ladle, a string of dried mushrooms, a table with bowls. The fire is out",
    "brewery": "brewery: a copper still with a bent neck on the left, three big barrels stacked on the right",
    "storage": "storeroom: a shelf with pumpkins, sacks and a crate, below it wooden crates and a barrel lying on its side",
    "niche": "empty hollow, only rough rounded rock at the back and a worn floor. Used while a room is being built",
}
for name, says in ROOMS.items():
    page(name, "outline", [("sprites/%s" % name, says)], "%s, in a hollow in the rock, seen straight from the side" % says, rules=ARCHED)
page("farm", "outline", [("sprites/farm", "mushroom farm")], "mushroom farm in a wide hollow of damp blue-green rock: two long wooden beds with dark soil, one above the other. The beds are empty, the game plants the mushrooms", rules=ARCHED)
page("grove", "outline", [("sprites/grove", "grove")], "tall cave of blue-green rock for giant mushrooms: mossy floor, a chopping block with an axe at the bottom. No mushrooms, the game adds them", rules=ARCHED)
page("house", "object", [("sprites/house", "dwarf house")], "front of a dwarf house: round-arched wooden door in a stone surround, a round lit window with flower box on each side, a stone lintel with carved runes above. Between these parts there is nothing but background", rules="Keep the free space between door, windows and lintel in the background colour.")
page("mine", "object", [("sprites/mine", "mine")], "timber frame of a mine entrance: two posts with rope bindings, a heavy beam on top, rails at the bottom and a cart full of stone on the right. The inside of the frame is empty", rules="The inside of the frame stays in the background colour, ore shines through there.")

# --- keep

KEEP = "a sturdy dwarf keep on a mountain top, seen straight from the front: square tower of blue-grey stone with battlements and round-arched door"
SAME = "Walls, door and windows have the same place in all four keep pictures. No flag, the game adds it. The lower edge is level."
for k, more in enumerate(["one small turret with a red roof on the right, ivy, lit windows", "a turret with a red roof on each side, red banners, ivy, lit windows", "a golden roof on the tower, red roofs on both turrets, red banners, golden trim, ivy", "golden roofs everywhere, red banners, golden trim, ivy, a big blue crystal above the door and small ones at the foot"]):
    n = "keep" if k == 0 else "keep_%d" % (k + 1)
    page(n, "object", [("sprites/" + n, "the keep")], "%s, %s" % (KEEP, more), size=(1024, 1536), rules=SAME)

# --- traps and small things

page("traps", "object", [
    ("sprites/rockfall", "plank hopper with riveted iron straps, full of angular rocks, a chute to the left"), ("sprites/thrower", "heavy ballista on a wooden trestle, upright bow of layered steel lashed with rope, windlass at the back, aiming left"),
    ("sprites/roller", "sloping rails of beams with one huge cracked boulder, held by a bar on a chain, brass gear with a crank"), ("sprites/trapdoor", "frame of beams with a rope drum, two pulleys, gears with a crank and a hanging stone as counterweight"),
    ("sprites/spout", "tilted iron cauldron full of black pitch over a bowl of glowing coals, a long gutter to the left drips"), ("sprites/steam", "copper boiler with brass bands on a brick hearth with a fire, pressure gauge, red valve wheel, a pipe to a big horn on the left"),
    ("sprites/blast", "bronze mortar with a wide mouth to the left on a wooden sledge, red powder kegs behind it with a burning fuse"), ("sprites/prism", "big cut blue crystal in two brass rings on a stone plinth, a round lens on an arm to the left")],
    "eight traps of the dwarves, each a small machine of wood, iron and brass", 4, 2, rules="All of them aim to the left.")
page("path", "object", [
    ("sprites/hatch", "closed trapdoor of planks between two stone blocks, with iron straps and a brass ring, a flat strip"), ("sprites/hatch_open", "the same trapdoor open: both halves hang down into a dark pit with iron spikes"),
    ("sprites/embrasure", "ring of dressed grey stones with an iron rim around a dark hole"), ("sprites/crates", "stack of wooden crates and a barrel"),
    ("sprites/boulder", "one angular grey boulder"), ("sprites/lamp", "iron lantern with warm light")],
    "six things from the tunnels and the mountain path", 3, 2)
page("wood", "object", [
    ("sprites/ladder", "piece of a wooden ladder with rope bindings, seen from the front. Its rails run out at the top and at the bottom"), ("sprites/beam", "piece of a wooden floor of planks, with short supports below. It runs out on the left and on the right"),
    ("sprites/brace", "slanted wooden support from lower left to upper right"), ("sprites/plank", "one long plank with two nails"),
    ("sprites/bolt", "heavy crossbow bolt with red feathers, pointing right"), ("sprites/arrow", "light arrow with white feathers, pointing right")],
    "six things of wood", 3, 2, rules="Ladder and floor are repeated by the game: their cut ends must match each other.")
page("signs", "object", [
    ("sprites/vacancy", "round cream-coloured speech bubble with a red exclamation mark, its tip pointing down"), ("sprites/hungry", "cream-coloured thought bubble with an empty brown bowl"),
    ("sprites/plan", "old scroll with a blue drawing and red knobs"), ("sprites/flag", "red pennant with a golden border and a golden hammer, pole side on the left"),
    ("sprites/dwarf/basket", "woven back basket"), ("sprites/dwarf/load", "small heap of rough lumps in **plain light grey**, no colour")],
    "six small signs and things", 3, 2, rules="Clear shapes, they are shown very small.")
page("mushrooms", "object", [
    ("sprites/mushroom_red", "red mushroom with white dots"), ("sprites/mushroom_blue", "glowing blue mushroom"), ("sprites/giant", "very tall mushroom with an orange-brown cap and white dots, its stem is thick like a tree")],
    "three mushrooms, each standing upright", 3, 1)
page("effects", "object", [("sprites/flame", "flame, picture %d of 4" % (k + 1), k) for k in range(4)] + [("sprites/smoke", "one puff of pale grey smoke")],
     "four pictures of the same small fire, one after the other, and a puff of smoke", 3, 2, rules="The four flames belong to one animation: same size, same foot, only the tips move.")

# --- stone that the game tints

GREY = "**Everything is plain light grey stone, without any colour of its own**: the game tints it like the rock around it. Keep every outline exactly, also the free space inside the arches."
page("frames_1", "outline", [("sprites/frame_room", "wide arch"), ("sprites/frame_house", "small arch of a door"), ("sprites/frame_smelter", "narrow arch"), ("sprites/frame_farm", "very wide arch")],
     "four arches of hewn stones", 2, 2, rules=GREY)
page("frames_2", "outline", [("sprites/frame_grove", "tall arch"), ("sprites/rubble", "low heap of broken stone, a flat strip"), ("sprites/footing", "foundation: a level slab on short piers"), ("sprites/footing_end", "stepped pier that carries the end of a slab")],
     "an arch, a heap of rubble and two pieces of a foundation, all of hewn stone", 2, 2, rules=GREY)
TINTED = ["sprites/frame_room", "sprites/frame_house", "sprites/frame_smelter", "sprites/frame_farm", "sprites/frame_grove", "sprites/rubble", "sprites/footing", "sprites/footing_end", "sprites/dwarf/load"]
PART_TINTED = ["sprites/dwarf/hat_digger"]  # only what is grey in the template

# --- dwarf: hats and tools. The bodies have pages of their own in ai_sheet.py.

HATS = {"digger": "miner's helmet with a brass band and lamp. Its metal is **plain light grey**", "mine": "yellow helmet with a candle on it", "quarry": "pale linen cap with a tail at the neck", "farm": "broad straw hat with a red band",
        "grove": "green woodcutter's hat with a red feather", "sawmill": "floppy brown cap with a yellow pencil", "stonecutter": "folded white paper hat", "smelter": "leather cap with orange goggles and a neck flap", "copper_smelter": "green cap with pale goggles and a neck flap",
        "forge": "brown cap with a bobble and a red headband knotted at the back", "workshop": "blue cap with a brass gear", "thrower": "steel helmet with brass rim and red crest", "pitch": "black hood that falls over the neck", "powder": "singed purple top hat with a yellow band", "kitchen": "tall white chef's hat",
        "brewery": "green hat with a yellow hop cone", "steelworks": "dark cap with neck flap and a blue face shield pushed up", "coppersmith": "hammered copper hat with a green feather"}
hats = [("sprites/dwarf/hat_" + k, v) for k, v in HATS.items()]
ON_HEAD = "Only the hats, no heads and no faces: each one is put on the head of a dwarf who looks to the right. Keep their width and their lower edge exactly, or they will not fit."
page("hats_1", "object", hats[:9], "nine hats of dwarves, one for each profession, seen from the side, front to the right", 3, 3, rules=ON_HEAD)
page("hats_2", "object", hats[9:], "nine hats of dwarves, one for each profession, seen from the side, front to the right", 3, 3, rules=ON_HEAD)
page("tools", "object", [("sprites/dwarf/" + k, v) for k, v in [
    ("pickaxe_0", "pick of rough stone, tied to the handle"), ("pickaxe", "pick of dark iron"), ("pickaxe_2", "pick of bright blue steel"), ("pickaxe_3", "pick of glowing blue crystal"),
    ("hammer", "smith's hammer"), ("axe", "woodcutter's axe"), ("hoe", "hoe"), ("saw", "hand saw"), ("tongs", "long smith's tongs"), ("wrench", "wrench"), ("ladle", "ladle"), ("mug", "wooden beer mug with foam")]],
    "twelve tools", 4, 3, rules="Every tool stands upright and keeps its length and the place of its handle, the dwarf holds it there.")

# --- elves and humans

FOLK = {
    "elf/scout": "slim wood elf scout in a green coat and cape, small green hat with a red feather, long brown hair, light spear", "elf/warrior": "elf warrior in pale steel armour with an orange crest, green cape, spear and oval green shield with golden rim",
    "elf/druid": "elf druid in a long green hooded robe with small antlers, wooden staff with a glowing green ball", "elf/dancer": "nimble elf blade dancer in dark red, long black hair, yellow headband, a curved blade in each hand",
    "elf/ironclad": "heavily armoured elf in blue-grey steel with closed helmet and blue plume, spear and tall blue shield", "elf/captain": "elf captain in golden armour with closed helmet, red plume and red cloak, spear and tall red shield with golden rim",
    "human/guard": "bearded human guard in a long red coat and boots, broad-brimmed iron hat, sword"}
ONE = "All of them are the same person with the same clothes, colours and proportions, facing right; only the pose differs. Feet, hands and weapon keep their place. No ground and no shadow below them."
for rel, says in FOLK.items():
    n = rel.split("/")[1]
    f = "sprites/" + rel
    page(n + "_walk", "figure", [(f, "step %d" % (k + 1), k) for k in range(8)], "the same figure eight times, walking: " + says, 4, 2, rules=ONE)
    page(n + "_act", "figure", [(f, "blow %d" % (k + 1), 8 + k) for k in range(6)], "the same figure six times, the pictures of one blow in order: " + says, 3, 2, rules=ONE)
    if n != "guard":
        page(n + "_climb", "figure", [(f, "climbing %d" % (k + 1), 14 + k) for k in range(4)], "the same figure four times, climbing up a wall, hands and feet in turn. The weapon is put away: " + says, 2, 2, rules=ONE)
page("archer", "figure", [("sprites/human/archer", "aim %d" % (k + 1), k) for k in range(5)], "the same human archer of the keep five times, in a long red coat with brown beard and broad-brimmed iron hat, drawing a longbow, aiming from upwards to downwards", 3, 2, rules=ONE)

# --- user interface

ICONS = {"stone": "grey stones", "coal": "black coal", "iron_ore": "rust-red ore", "copper_ore": "three lumps of green copper ore", "wolfram": "violet ore", "sulphur": "yellow-green sulphur", "gold": "gold nuggets", "crystal": "light blue crystals",
         "wood": "logs", "beams": "sawn beams", "blocks": "squared stone blocks", "boulders": "one round boulder", "iron": "grey iron bars", "copper": "copper bars", "steel": "blue steel bars", "pipes": "copper pipes",
         "gears": "brass gears", "bolts": "crossbow bolts", "pitch": "barrel of black pitch", "powder": "red powder keg", "food": "red mushroom", "meals": "steaming bowl", "beer": "beer mug with foam", "heart": "red heart"}
SMALL = "They are shown only 30 pixels wide: few, big, clear shapes, strong colours, every one easy to tell from the others."
page("icons", "object", [("ui/" + k, v) for k, v in ICONS.items()], "24 icons for the goods of a dwarf colony", 6, 4, rules=SMALL)
page("icons_tools", "object", [("ui/dig", "pickaxe"), ("ui/build", "hammer"), ("ui/cancel", "red cross"), ("ui/menu", "three wooden bars"), ("ui/horn", "ivory blowing horn with golden bands")], "five icons for buttons", 3, 2, rules=SMALL)
page("boards", "outline", [("ui/panel", "light parchment board in a thin wooden frame"), ("ui/button", "light wooden button"), ("ui/button_hover", "the same button, a little brighter"), ("ui/button_on", "the same button in glowing orange")],
     "a board and three buttons for the menu, empty", 2, 2, rules="Empty, without text. Even surfaces with little contrast, dark text is written on them. The game stretches the middle, so ornaments belong only into the corners.")

# --- terrain and sky

REPEAT = "It fills the whole picture edge to edge, seen straight from the front, evenly lit. No single striking spots, no objects, no border: the picture is repeated side by side many times."
for k, says in {"mantle": "weathered outer crust of a mountain, grey rock with moss", "soil": "warm orange-brown earth with big cracked clods and a few small stones", "limestone": "warm cream-coloured limestone in flat layered stones", "granite": "mauve and rose-grey granite in big blocks with pale speckles",
                "basalt": "blue basalt in tall narrow columns", "deep": "deep purple rock with thin turquoise veins in the cracks", "tunnel": "back wall of a dug tunnel, dark red-brown rock with **low contrast**, dwarves stand in front of it",
                "cave": "back wall of an open cave, tall grey-violet rocks with **low contrast**", "grass": "alpine turf seen from above, dabs of fresh and dark green", "water": "calm water in long level strokes of blue and teal"}.items():
    page("terrain_" + k, "tile", [("terrain/" + k, says)], says, size=(1024, 1024), rules=REPEAT)
page("terrain_ore", "object", [("terrain/ore", "black coal lumps", 0), ("terrain/ore", "rusty iron ore lumps", 1), ("terrain/ore", "gold nuggets", 2), ("terrain/ore", "light blue crystals", 3)],
     "four groups of ore lumps that stick out of rock", 2, 2, size=(1024, 1024), rules="Only the lumps, no rock around them.")
WIDE = "The left and the right edge must fit together, the picture is repeated sideways."
page("sky", "strip", [("sky/sky", "the sky")], "sky over mountains, from blue at the top over turquoise and pale yellow to warm orange and rose at the bottom, without clouds, sun or land", size=(1024, 1024), rules=WIDE)
page("clouds", "strip", [("sky/clouds", "clouds")], "loose big clouds, lit warm from the upper left, violet below", rules=WIDE)
for k, says in {"ridge_far": "distant range of steep snowy peaks, blue-grey in the shadow, fading into pale haze below", "ridge_mid": "nearer range of steep snowy peaks, blue-grey in the shadow, fading into pale haze below", "ridge_near": "near range of dark blue-green slopes, fading into haze below"}.items():
    page(k, "strip", [("sky/" + k, says)], says + ", only its silhouette with light and shadow. Below the crest the land fills the band completely", rules=WIDE)

# --- order in which it pays most to work through them

ORDER = [("Dwarves", ["dwarf_walk", "dwarf_swing", "dwarf_other", "dwarf_work", "hats_1", "hats_2", "tools"]),
         ("Rooms", [*ROOMS, "farm", "grove", "house", "mine", "frames_1", "frames_2"]),
         ("Keep", ["keep", "keep_2", "keep_3", "keep_4"]),
         ("Elves and humans", [n for n in PAGES if n.endswith(("_walk", "_act", "_climb"))] + ["archer"]),
         ("Traps and things", ["traps", "path", "wood", "signs", "mushrooms", "effects"]),
         ("Rock and sky", [n for n in PAGES if n.startswith("terrain_")] + ["sky", "clouds", "ridge_far", "ridge_mid", "ridge_near"]),
         ("Menus", ["icons", "icons_tools", "boards"])]
