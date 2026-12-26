# SUMMIT KEEP (working title)

2D side-view colony builder / defense for Steam (Windows first). Godot 4.8, GDScript,
Compatibility renderer. Mouse controls. Landscape. Missions 30+ min, saveable.

## Pitch
A dwarf clan lives in a mountain. Allied humans hold the keep on its summit. Ever stronger hordes of elves climb
the mountain to take it. The player never controls units directly: he designates
digging, buildings, traps and research; dwarves do the work. Focus: building and
exploration. Defense comes from what you dig towards.

## Core rules
- **Fixed mountain shape.** The outer crust ("mantle", 2 cells) is indestructible, so
  the elves always have a path to the summit. Elves cannot destroy traps.
- **Interior only.** Dwarves start in the keep hall below the summit and dig inward/down.
  The interior is never connected to the outside path.
- **Traps from the inside ("embrasures").** A trap can only be built on a tunnel cell
  that sits directly behind the mantle next to the elf path. "What you reach, you defend."
  The relative position defines the trap type:
  - path below (cave roof / overhang): rockfall, stalactites
  - path to the side (vertical wall the elves climb): pitch, lava fountain, bolt thrower
  - path below a slope: rolling boulders
  - path above (floor): trapdoor/spikes (later)
- **Spoil is ammo.** Dug stone feeds rockfall/boulder traps; dwarves haul it.
- **Rock layers** need time and pick tier: soil, limestone (stone pick), granite (iron
  pick), basalt (steel pick), deep stone (crystal pick).
- **Resources by depth:** coal (shallow), iron (granite+), gold veins (basalt+),
  crystal (deep). Mines on veins (later), unexplored interior is fogged.
- **Rooms:** buildings sit in dug chambers of a given size (house, mushroom farm,
  smelter, forge, storage).
- **Waves** with calm phases; a horn calls the next wave early for a bonus.

## Missions (ideas)
1. One flank (tutorial) with one cave and two climbing walls
2. Summit with two flanks
3. Pass cave the horde must cross
4. Volcano: lava pockets, little stone
5. Ice peak: slippery paths, frost elves
Each mission caps the tech level.

## Milestones
- M1 terrain, rendering, camera, dig designation, dwarves  <- current
- M2 rooms/buildings, economy chain, pick research, save/load
- M3 elves, waves, path, embrasure traps, keep HP, win/lose (first part done, see README)
- M4 mission select, 2-flank map, balance, sound, Windows export
