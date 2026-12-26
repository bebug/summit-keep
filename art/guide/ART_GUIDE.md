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
| ore | Transparent, four quarters of 512 px: coal, iron / gold, crystal. Each covers one cell. The game mirrors them |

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
| storage, house, smelter, forge | 448 x 320 | Finished rooms, fires out. Flames, smoke and glow come from the game |
| farm | 576 x 320 | Empty beds, mushrooms are placed by the game |
| niche | 448 x 320 | Empty hollow, used while building |
| frame_room, frame_house, frame_smelter, frame_farm | as the room | Stone frame around the opening, separate layer. **Paint in light grey**, the game tints it like the rock |
| rubble | 384 x 64 | Heap at building sites. **Light grey**, tinted |
| mushroom_red, mushroom_blue | 192 x 192 | Fully grown, the game scales them |
| flame | 768 x 256 | Four animation frames side by side |
| smoke | 192 x 192 | One puff |
| keep | 864 x 1088 | Tower on the summit, without flag |
| flag | 640 x 384 | Pole side on the left, the game makes it wave |
| ladder | 256 x 256 | One cell, repeats **top to bottom** |
| plank, lamp, vacancy | 352 x 96, 160 x 224, 288 x 352 | Bridge, lantern, "nobody works here" bubble |

## Dwarf: `art/sprites/dwarf/`, 448 x 448 each

A puppet from ten parts. All share the same canvas: stack them as layers and the parts fit together.
The dwarf faces right; the game mirrors, tints and moves the parts.

Stacking order, back to front: leg_back, leg_front, tunic, belt, head, beard, pickaxe or hammer, sleeve, hand.

| Part | Note |
|---|---|
| tunic, sleeve, beard | **Paint in light grey**, every dwarf gets their own colours |
| sleeve, hand, pickaxe, hammer | Turn around the shoulder at x 224, y 246 |
| leg_back, leg_front | Turn around the hip at x 194 / 251, y 317. Paint a little beyond the joint so that no gap opens |

## Painting templates again

`python tools/make_art.py [name ...]` repaints templates (needs numpy). Files that were painted
over by hand are recognised and kept; `--force` overwrites them.
