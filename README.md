# Summit Keep (working title)

2D side-view colony builder with tower-defense elements, planned for **Steam** (Windows first).
A dwarf clan holds a keep on a mountain summit. Ever stronger hordes of **elves** climb the
mountain. The player digs into the mountain, builds production chains and places traps from
the inside. Focus: **building and exploration**, defense follows from where you dig.

- Engine: **Godot 4.8**, GDScript, Compatibility renderer (OpenGL 3)
- Input: **mouse** (+ keyboard shortcuts), landscape 1920x1080
- Style: oil painting. All pictures are PNG files in `art/`, made to be repainted by an artist: see [art/guide/ART_GUIDE.md](art/guide/ART_GUIDE.md)
- Missions: 30+ minutes, saveable (planned)

Full game design: [DESIGN.md](DESIGN.md)

## Core rules

- **Fixed mountain shape.** The outer crust (mantle, 2 cells) cannot be dug, so the elves always have a path to the summit. Elves cannot destroy traps.
- **Indirect control.** The player designates; dwarves dig, haul and build.
- **Traps from the inside.** A trap can only be built on a tunnel cell directly behind the mantle next to the elf path. The position decides the trap type:
  - path below (cave roof, overhang): rockfall, stalactites
  - path to the side (climbing wall): pitch, lava fountain, bolt thrower
  - path below a slope: rolling boulders
  - path above: trapdoor, spikes
- **Spoil is ammo.** Dug stone feeds rockfall and boulder traps.
- **Rock layers** need time and a pick tier: soil, limestone (stone pick), granite (iron), basalt (steel), deep stone (crystal).
- **Resources by depth:** coal, iron ore, gold veins, crystal. Unexplored rock is fogged.
- **Rooms:** buildings sit in dug chambers (house, mushroom farm, smelter, forge, storage).
- **Waves** with calm phases. A horn calls the next wave early for a bonus.

## Mission ideas

1. One flank (tutorial), one cave, two climbing walls
2. Summit with two flanks
3. Pass cave the horde must cross
4. Volcano: lava pockets, little stone
5. Ice peak: slippery paths, frost elves

Each mission caps the tech level.

## Status

| Milestone | Content | State |
|---|---|---|
| M1 | Terrain generation, hand-drawn rendering, camera, dig orders, dwarves, HUD, Windows export | done |
| M2 | Rooms and buildings, economy chain, better picks | done |
| M2b | Save/load | next |
| M3 | Elves, waves, path, embrasure traps, keep HP, win/lose | open |
| M4 | Mission select, two-flank map, balance, sound, Steam integration (GodotSteam) | open |

### What M1 contains
- Mountain 240x140 cells (16 px), left flank walkable, two vertical climbing walls, a cave the path runs through, keep on the summit.
- Mantle and soil band from a distance-to-air BFS, strata by noise, ores by depth.
- 5 dwarves pick the nearest reachable order (AStarGrid2D through tunnels) and dig; dig time per rock type and pick tier.
- Fog of war reveals around dug cells.
- Dwarves climb only on ladders and cross pits only on planks. They build both on the way, free of charge, and prefer existing ones.
- Lamps go up every few cells while digging and light the tunnel around them.
- Parchment HUD: resources, cell info, dig/cancel tools, game speed.

### What M2 contains
- Build menu with five buildings. Each needs a dug chamber with solid floor and costs stone, paid when placed. A dwarf then builds it.

| Building | Cells | Stone | Effect |
|---|---|---|---|
| Storage | 3x2 | 10 | Raises the limit per resource (60) by 60 |
| House | 3x2 | 20 | Two beds; a new dwarf moves in for 8 food |
| Mushroom farm | 4x2 | 15 | 4 food per harvest |
| Smelter | 3x2 | 25 | 2 iron ore + 1 coal = 1 iron |
| Forge | 3x2 | 20 | Makes iron, steel and crystal picks, ordered in the build menu |

- Every task goes to the dwarf who can be there first by walking distance; construction comes before digging.
- Farm, smelter and forge run only with an assigned dwarf: click the building, then "Assign". That dwarf stops digging. A bubble marks buildings nobody runs.
- The generator guarantees enough reachable ore for every next pick.
- Cancel tool: removes sites (full refund); a direct click also removes finished buildings (half refund).

Not yet verified: frame rate on a real GPU, mouse feel.

## Controls

| Input | Action |
|---|---|
| Left drag | Mark rectangle (dig / cancel) |
| Click a building | Select it, assign or release its dwarf |
| E / B / X | Tool: dig / build / cancel |
| Esc | Back to digging |
| Right or middle drag, WASD, arrows | Pan |
| Mouse wheel | Zoom |
| Space, 1, 2, 3 | Pause, speed 1x / 2x / 4x |

## Project layout

```
project.godot          Godot project (main scene scenes/main.tscn)
scenes/main.tscn       Root node with src/main.gd
src/main.gd            Game root: layers, camera, input, test hooks
src/world.gd           Cell grid, generation, ores, fog, pathfinding, digging
src/tunnel_path.gd     Pathfinding cost: prefers existing ladders and planks
src/art.gd             Loads the painted pictures, area of each in game units
src/building.gd        Building types, costs and state
src/buildings_view.gd  Draws buildings and the placement preview
src/dispatcher.gd      Hands tasks to the nearest dwarf
src/dwarf.gd           Worker AI, puppet built from painted parts
src/fittings.gd        Ladders, planks and lamps
src/overlay.gd         Keep, selection, particles, popups
src/hud.gd             Parchment UI
shaders/terrain.gdshader  Blends the painted rock tiles, from the data texture (r=rock, g=ore, b=mark, a=seen)
shaders/sky.gdshader      Painted sky, clouds and ridges with parallax
shaders/paper.gdshader    Canvas weave and vignette overlay
art/                      All pictures (terrain, sky, sprites)
tools/make_art.py         Paints the pictures; needs Python with numpy
export_presets.cfg     Windows Desktop export (embedded pck)
DESIGN.md              Design notes
```

## Build and run

```sh
godot --path .                                   # run
godot --headless --path . --import               # first import (class names)
godot --headless --path . --export-release "Windows Desktop" build/SummitKeep.exe
```

Headless test with screenshot (needs a display, e.g. Xvfb on :99):

```sh
DISPLAY=:99 godot --path . --rendering-driver opengl3 --resolution 1920x1080 -- \
  --shot=/tmp/s.png --frames=400 --zoom=2 --auto --speed=4 --cam=170,32
```

User args: `--seed=N`, `--zoom=F`, `--cam=x,y` (cells), `--auto` (scripted dig orders), `--speed=F`, `--shot=path --frames=N`.

## Conventions

- Code, UI and docs in English.
- Small commits, author `Heather <heather@hermes.local>`.
- Build output in `build/` is not committed.
- All names, characters and art are original.
