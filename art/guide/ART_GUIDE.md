# Art guide for repainting

Every picture in the game is a PNG in `art/`. The current ones are painted by a script as
templates. Paint over them, save under the same name, start the game: done. No code changes.

`overview.png` shows all sprites, `ingame.png` shows them in place.

## Rules

1. **Keep file name, proportions and position.** The object must stay where it is on its canvas.
2. **Higher resolution is welcome** for sprites and sky: 2x or 4x, same proportions. Terrain tiles are always scaled to 1024 x 1024.
3. **Save as PNG**, sRGB, 8 bit. Sprites need a transparent background, no drop shadow on the ground.
4. **Light comes from the upper left.** Lights warm, shadows cool violet, never pure black.
5. **No ink outlines.** Forms come from light and colour, with visible brush strokes.
6. **Read it small.** One cell is 32 px on screen at normal zoom, 80 px at most.
7. **Original work only.** Rayman Legends is a reference for the painterly feel, not for characters or motifs.

## Terrain: `art/terrain/`, 1024 x 1024

One tile covers 16 x 16 cells and **must repeat seamlessly on all four sides**.

| File | What |
|---|---|
| mantle | Outer crust, weathered with moss |
| soil, limestone, granite, basalt, deep | Rock layers from top to bottom, clearly different in hue |
| tunnel | Back wall of dug tunnels. Keep contrast low, dwarves stand in front of it |
| cave | Back wall of the open cave |
| grass | Turf on the crust, only a thin strip is visible |
| water | Long calm strokes, blue and teal. Drifts slowly in standing water, runs down in falls |
| ore | Transparent, four quarters of 512 px: coal, iron / gold, crystal. Each covers one cell. The game mirrors them and tints the gold for sulphur and copper ore and the iron for wolfram ore |

## Sky: `art/sky/`

All repeat **left to right**. Clouds and ridges are transparent.

| File | Size | What |
|---|---|---|
| sky | 1024 x 1024 | Gradient from summit (top) to valley (bottom) |
| clouds | 2048 x 768 | Drift slowly |
| ridge_far, ridge_mid, ridge_near | 2048 x 768 | Mountain chains, back to front. The game adds haze. Fill the bottom edge completely |

## Buildings: `art/sprites/`

Hollows cut into the rock. The floor line is 32 px above the bottom edge; nothing below it.

| File | Size | What |
|---|---|---|
| storage, house, smelter, copper_smelter, forge, sawmill, stonecutter, workshop, quarry, pitch, powder, kitchen, brewery, steelworks, coppersmith | 448 x 320 | Finished rooms, fires out. Flames, smoke and glow come from the game |
| farm | 576 x 320 | Empty beds, mushrooms are placed by the game |
| grove | 448 x 448 | Cave for giant mushrooms with chopping block, mushrooms are placed by the game |
| giant | 288 x 480 | Fully grown giant mushroom, the game scales it from the foot of the stem |
| niche | 448 x 320 | Empty hollow, used while building |
| frame_room, frame_house, frame_smelter, frame_farm, frame_grove | as the room | Stone frame around the opening, separate layer. **Paint in light grey**, the game tints it like the rock |
| mine | 448 x 320 | Timber frame with cart. **Leave the back transparent**, the vein shows through |
| crates | 360 x 240 | Drop-off point in the hall |
| rubble | 384 x 64 | Heap at building sites. **Light grey**, tinted |
| mushroom_red, mushroom_blue | 192 x 192 | Fully grown, the game scales them |
| flame | 768 x 256 | Four animation frames side by side |
| smoke | 192 x 192 | One puff |
| keep | 864 x 1088 | Tower on the summit, without flag |
| keep_2, keep_3, keep_4 | 864 x 1088 | The three expansions: second turret, golden roof, gold and crystal. Keep walls, door and windows in the same place |
| flag | 640 x 384 | Pole side on the left, the game makes it wave |
| ladder | 256 x 256 | One cell, repeats **top to bottom** |
| beam | 256 x 128 | Wooden floor, one cell, repeats **left to right**. Dwarves walk on its upper edge |
| brace | 224 x 224 | Slanted support at the end of a floor, rock on the left. The game mirrors it |
| rockfall, thrower, roller, spout, steam, blast, prism | 320 x 320 | Traps, 2 x 2 cells, floor line 32 px above the bottom edge. They aim to the left |
| trapdoor | 320 x 320 | Winch below the hatch, 2 x 2 cells, same floor line |
| hatch, hatch_open | 448 x 160, 448 x 320 | The hatch in the path, closed and open. The ground is 64 px below the top edge |
| embrasure | 320 x 320 | Opening in the crust, centred |
| boulder | 192 x 192 | One falling rock, centred, the game turns it. Also drawn at twice the size as the rolling boulder |
| arrow | 224 x 64 | Points to the right, centred, the game turns it |
| bolt | 320 x 96 | Points to the right, centred, the game turns it |
| plank, lamp, vacancy | 352 x 96, 160 x 224, 288 x 352 | Bridge, lantern, "nobody works here" bubble |
| footing, footing_end | 320 x 160, 384 x 320 | Foundation per cell, and the pier where the rock ends beside a building. Light grey, tinted like the rock |
| plan | 144 x 144 | Old building plan. Marks halls on the map and traps whose plan is missing |
| hungry | 128 x 144 | Thought bubble over hungry dwarves, its tip at the bottom middle |

## Dwarf: `art/sprites/dwarf/`, 448 x 448 each

A puppet built from layers. All share the same canvas: stack them as layers and the parts fit together.
The dwarf faces right; the game mirrors, tints and moves the parts.

Stacking order, back to front: leg_back, leg_front, load, basket, tunic, apron, belt, head, hat, beard, tool, sleeve, hand.

| Part | Note |
|---|---|
| tunic, sleeve, beard | **Paint in light grey**, every dwarf gets their own colours |
| head | Bare head, a hat always covers its top |
| hat_digger | **Paint the metal in light grey**, tinted by the pick: leather, iron, steel, crystal |
| hat_mine, hat_quarry, hat_farm, hat_grove, hat_sawmill, hat_stonecutter, hat_smelter, hat_copper_smelter, hat_forge, hat_workshop, hat_thrower, hat_pitch, hat_powder, hat_kitchen, hat_brewery, hat_steelworks, hat_coppersmith | One per profession, named after the workplace. Must be recognisable at 32 px |
| apron | Over the tunic. **Paint in light grey**, tinted by the profession |
| pickaxe_0, pickaxe, pickaxe_2, pickaxe_3 | Stone, iron, steel and crystal pick |
| axe, hoe, saw, tongs, wrench, ladle, mug | Other tools, held at x 309, y 246 |
| basket, load | On the back when the dwarf carries something. **Paint load in light grey**, it is tinted by the goods |
| sleeve, hand, all tools | Turn around the shoulder at x 224, y 246 |
| leg_back, leg_front | Turn around the hip at x 194 / 251, y 317. Paint a little beyond the joint so that no gap opens |

## Elf: `art/sprites/elf/`, 448 x 504 each

Works like the dwarf, facing right.

Stacking order, back to front: leg (used twice), body, head, helmet, spear, arm, shield. Scouts wear no helmet and no shield.
Druids: hood, staff. Blade dancers: band, two blades. Ironclads: visor, spear, tower.

| Part | Note |
|---|---|
| body, arm | **Paint in light grey**, tinted by the kind of elf |
| arm, spear, staff, blade | Turn around the shoulder at x 196, y 216. The hand holds the spear at x 283 |
| leg | Turns around the hip at x 196, y 322 |

## Human: `art/sprites/human/`, 448 x 504 each

Guards and archers of the keep, same canvas and same rules as the elf.

Stacking order, back to front: leg (used twice), body, head, sword, arm. Archers: body, head, arm, bow; their lower half is hidden behind the battlements.

| Part | Note |
|---|---|
| body, arm | **Paint in light grey**, the game colours them red |
| arm, sword, bow | Turn around the shoulder at x 196, y 218. The hand is at x 284 |
| leg | Turns around the hip at x 196, y 329 |

## User interface: `art/ui/`

| File | Size | What |
|---|---|---|
| panel | 384 x 160 | Background of all boxes. **Keep this exact size**: the game stretches it between its corners (14 px) |
| button, button_hover, button_on | 192 x 80 | Normal, mouse over, active. **Keep this exact size**, same corners. Dark text must stay readable |
| stone, coal, iron_ore, iron, gold, crystal, food, bolts, wood, beams, blocks, boulders, gears, sulphur, pitch, powder, meals, beer, copper_ore, wolfram, copper, steel, pipes | 128 x 128 | Resource icons, shown at 30 px |
| heart | 128 x 128 | Hit points of the keep, shown at 30 px |
| dig, build, cancel, menu, horn | 128 x 128 | Tool icons, shown at 42 px |

## Painting templates again

`python tools/make_art.py [name ...]` repaints templates (needs numpy). Files that were painted
over by hand are recognised and kept; `--force` overwrites them.
