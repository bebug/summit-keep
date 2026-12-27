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
| frame_room, frame_house, frame_smelter, frame_farm, frame_grove | as the room | Stone frame around the opening with its shadow on the room, separate layer. The room reaches 14 px behind the stones. **Paint in light grey**, the game tints it like the rock |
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

## Dwarf: `art/sprites/dwarf/`

Whole bodies, facing right; the game mirrors and tints them.

| File | Size | What |
|---|---|---|
| body | 1792 x 3360 | 8 columns, 16 rows of 224 x 210. Every 4 rows are the layers of the same pictures: whole body, coat, beard, hands. Rows of pictures: walk; swing; stand (4) and climb (4); stir (4) and drink (4) |
| body_apron | 1792 x 4200 | The same with an apron, 5 layers: the apron comes last |
| hat_... | 308 x 336 | One per profession, named after the workplace; hat_digger for the others. The middle of the head is at x 140, y 241. **Paint the metal of hat_digger in light grey**, it is tinted by the pick |
| pickaxe_0, pickaxe, pickaxe_2, pickaxe_3, hammer, axe, hoe, saw, tongs, wrench, ladle, mug | 280 x 280 | Point up, held at x 140, y 224 |
| basket, load | 392 x 392 | On the back. **Paint load in light grey**, it is tinted by the goods |

Coat, beard and apron are **light grey** in all layers. The layers must fit exactly over the whole body, so change them together. `marks.json` holds the place of hat and tool in every picture.

## Elves and humans: `art/sprites/elf/`, `art/sprites/human/`

Finished pictures in full colour, 240 x 240 each, 8 in a row, facing right. The feet stand at x 96, y 216.

| File | Size | What |
|---|---|---|
| scout, warrior, druid, dancer, ironclad, captain | 1920 x 720 | 8 steps, 6 pictures of a blow, 4 of climbing |
| guard | 1920 x 480 | 8 steps, 6 pictures of a blow |
| archer | 1920 x 240 | 5 ways to aim, from upwards to downwards. The lower half is hidden behind the battlements |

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
