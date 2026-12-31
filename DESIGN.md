# SUMMIT KEEP (working title)

2D side-view colony builder / defense for Steam (Windows first). Godot 4.8, GDScript,
Compatibility renderer. Mouse, keyboard or controller. Landscape. One endless game, saveable.
State and milestones: see docs/DEVELOPMENT.md.

## Pitch
A dwarf clan lives in a mountain. Allied humans hold the keep on its summit. Ever stronger hordes of elves climb
the mountain to take it. The player never controls units directly: he designates
digging, buildings, traps and research; dwarves do the work. Focus: building and
exploration. Defense comes from what you dig towards.

## Core rules
- **Generated mountain, fixed while playing.** The outer crust ("mantle", 2 cells) is indestructible, so
  the elves always have a path to the summit. Elves cannot destroy traps.
- **Interior only.** Dwarves start in the keep hall below the summit and dig inward/down.
  The interior is never connected to the outside path.
- **Traps from the inside ("embrasures").** A trap can only be built on a tunnel cell
  that sits directly behind the mantle next to the elf path. "What you reach, you defend."
  The relative position defines the trap type:
  - path below (cave roof / overhang): rockfall, stalactites
  - path to the side (vertical wall the elves climb): pitch, lava fountain, bolt thrower
  - path below a slope: rolling boulders
  - path above (floor): trapdoor with spikes
- **Spoil is ammo.** Dug stone feeds rockfall/boulder traps; dwarves haul it.
- **Rock layers** need time and pick tier: soil, limestone (stone pick), granite (iron
  pick), basalt (steel pick), deep stone (crystal pick).
- **Resources by depth:** coal and iron (shallow), copper and wolfram (granite only), gold and
  sulphur (granite+), crystal (basalt+). Mines on veins, unexplored interior is fogged.
- **Rooms:** buildings sit in dug chambers of a given size (house, mushroom farm,
  smelter, forge, storage).
- **Waves** with calm phases; a horn calls the next wave early for a bonus.

## What keeps the game interesting (M3d)
Something is always scarce, and every solution opens the next bottleneck. A challenge is a
choice between two ways, never just more waiting.
1. **Hard blocks** in every soft layer bar rooms and trap sites until the next pick. Many hold a vein.
2. **Announced waves** with a theme, so that production can be changed in time. Every fifth is a great assault.
3. **Trouble and finds in the rock.** Water, gas and old halls show in the rock before anybody breaks
   through. Dwarves stop there; the player decides. Gas also blasts hard rock open.
4. **Fare.** Raw mushrooms, warm meals, beer. Crafts and deep digging need the better fare to run at full speed.
5. **Stages of the keep** each ask for a new good and a beaten wave, and each draws new kinds of elves.
   After the last stage comes the last assault.
6. **Levels without end.** Buildings, traps and elves grow exponentially. Prices grow faster than output, so choosing
   what to upgrade matters. The brewery sets how much dwarves carry and with that how far everything else pays off.

7. **Every layer has a reason.** Limestone feeds the iron pick, granite the steel pick and copper, basalt crystal and
   powder. A pick always needs a good from the rock that the pick before it opened.
8. **Plans in old halls.** Most traps have to be found first, which draws the player down and sideways into the rock.
   The guards give hints, so that luck never blocks the way.
