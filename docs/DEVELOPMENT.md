# Summit Keep: development notes

How the game works inside, what has been built and why. How to play it stands in the [README](../README.md), the ideas behind it in [DESIGN.md](../DESIGN.md).

- Engine: **Godot 4.8**, GDScript, Compatibility renderer (OpenGL 3; on Windows through ANGLE, because the Mesa driver of Snapdragon PCs drops textures under load)
- Input: **mouse** (+ keyboard shortcuts) or **controller** (shown as Xbox), landscape 1920x1080
- Style: oil painting. All pictures are PNG files in `art/`, painted by the scripts in `tools/`
- One endless game on a generated mountain, saveable. English only, no levels of difficulty: the waves get harder by themselves

## Core rules

- **Generated mountain.** Every new mountain has its own outline, with up to two lower peaks in the way of the elves and up to two behind the keep. Its crust (mantle, 2 cells) cannot be dug, also not below and at the sides, so the elves always have a path to the summit. Elves cannot destroy traps, only the last boss can.
- **Indirect control.** The player designates; dwarves dig, haul and build.
- **Traps from the inside.** A trap can only be built on a tunnel cell directly behind the mantle next to the elf path. The position decides the trap type:
  - path below (cave roof, overhang): rockfall, stalactites
  - path to the side (climbing wall): pitch, lava fountain, bolt thrower
  - path below a slope: rolling boulders
  - path above: trapdoor, spikes
- **Spoil is ammo.** Dug stone feeds rockfall and boulder traps.
- **Rock layers** need time and a pick tier: soil, limestone (stone pick), granite (iron), basalt (steel), deep stone (crystal).
- **Hard blocks.** Blocks of the next harder rock lie in every softer layer, often with a rich vein inside. There is always a way around, but not every room or trap site is free from the start.
- **Resources by depth:** coal and iron ore on top, copper and wolfram ore only in the granite, gold, sulphur and crystal further down. Unexplored rock is fogged.
- **Rooms:** buildings sit in dug chambers (house, mushroom farm, smelter, forge, storage).
- **Waves** with calm phases. A horn calls the next wave early for a bonus. The elves appear just outside of what can be seen of the mountain so far.

## Status

| Milestone | Content | State |
|---|---|---|
| M1 | Terrain generation, hand-drawn rendering, camera, dig orders, dwarves, HUD, Windows export | done |
| M2 | Rooms and buildings, economy chain, better picks | done |
| M2b | Save/load, veins and mines, wooden floors, hauling, expansion of the keep, painted UI | done |
| M3a | Elves, waves, keep hit points, defeat, rockfall and bolt thrower | done |
| M3b | Mushroom wood, sawmill, stonecutter, workshop; rolling boulder and trapdoor | done |
| M3c | Carriers, quarry, one pick per dwarf, looks per profession, build tree; pitch, powder and crystal traps, special elves | done |
| M3d | Hard blocks, announced waves, water, gas and old halls, fare, stages of the keep | done |
| M3e | Generated mountains with several peaks, endless levels for buildings and traps, damage numbers | done |
| M3f | Copper and steel from the granite, plans for traps in old halls | done |
| M4 | Balance with real players, sound, controller, bosses and last assault | done but for playtests |
| 1.0 | Tested Windows build, Steam (store page, achievements, cloud saves) | open |

### What M1 contains
- Mountain 240x140 cells (16 px), left flank walkable, vertical climbing walls, a cave the path runs through where there is room for one, keep on the summit.
- Mantle and soil band from a distance-to-air BFS, strata by noise, ores by depth.
- 7 dwarves pick the nearest reachable order (AStarGrid2D through tunnels) and dig; dig time per rock type and pick tier.
- Fog of war reveals around dug cells.
- Dwarves climb only on ladders and cross pits only on planks. They build both on the way, free of charge, and prefer existing ones.
- Lamps go up every few cells while digging and light the tunnel around them.
- HUD: resources, cell info, dig/cancel tools, game speed. The top left shows only pictures and numbers; the chips for goods, wave, keep, dwarves and goal open into boxes under the mouse (`src/fold.gd`), and a click pins a box open. Goods appear once they have been in store or a building handles them.

### What M2 contains
- Seven basic buildings. Each needs a dug chamber with a floor of rock or wood and costs stone, paid when placed. A dwarf then builds it.

| Building | Cells | Stone | Effect |
|---|---|---|---|
| Storage | 3x2 | 10 | Raises the limit per resource (60) by 60 |
| House | 3x2 | 30 | Three beds; a new dwarf moves in for 8 food. Each costs 25 % more than the one before, from the third on also gold (`Building.price`) |
| Mushroom farm | 4x2 | 15 | 4 food per harvest |
| Quarry | 3x2 | 10 | 2 stone per batch, never runs out. Needs solid rock below |
| Mine | 3x2 | 15 | Stands on an uncovered vein and never runs out |
| Iron smelter | 3x2 | 25 | 2 iron ore + 1 coal = 1 iron |
| Copper smelter | 3x2 | 25 | 2 copper ore + 1 coal = 1 copper |
| Forge | 3x2 | 20 | Makes iron, steel and crystal picks, one per order and dwarf |

- Every task goes to the dwarf who can be there first by walking distance; construction comes before digging.
- Workplaces run only with an assigned dwarf. A finished one takes a dwarf by itself while more than three are free; otherwise click it, then "Assign". That dwarf stops digging and helps out only while the workplace has nothing to do. A bubble marks buildings nobody runs.
- The generator guarantees enough reachable ore for every next pick.
- Cancel tool: removes sites (full refund); a direct click also removes finished buildings (half refund).

### What M2b contains
- **Veins.** Up to 67 large deposits (coal, iron, gold, crystal, sulphur, copper, wolfram) lie hidden in the rock. They show on the back wall once their cells are dug; a few loose lumps around them are the only hint. The first vein of each kind is within reach of the pick that needs it. For coal and iron this is checked at the end (`_ensure_veins`), also when a game is loaded: without them nobody can get ready for the first boss, who has the plans for the iron pick.
- **Mines.** A mine covers 3x2 cells of an uncovered vein, at least two of them with ore. It never runs out and gives 2 coal, iron ore, copper ore or sulphur, or 1 gold, crystal or wolfram ore, every 10 seconds. Better picks make the miner faster.
- **Wooden floors.** Drag one across a chamber; it has to touch rock or another floor. It carries dwarves and buildings and costs 1 beam per cell, paid when ordered. Cancelling an order or removing a floor gives the beam back. A new game starts with 10 beams.
- **Hauling.** Dwarves carry what they dig in a basket (8 units, more with a better brewery) to the hall or the nearest storage. Goods count once they are delivered.
- **Keep.** Three expansions, the goals of a game. Each adds 30 storage per resource and 2 beds, and draws new kinds of elves. The box behind the flag shows what is missing.

| Stage | Cost | Wave to beat first |
|---|---|---|
| Guarded keep | 40 stone, 10 gold, 10 meals | 3 |
| Golden keep | 20 blocks, 8 steel, 40 gold, 10 beer | 10 |
| Summit Keep | 40 blocks, 20 steel, 80 gold, 15 crystal | 15 |

  After the Summit Keep the elves gather for 5 minutes and make their last assault. Between any two bosses lie at least two waves without one (`Raid.BOSS_REST`), so it waits if another boss has just been there or is announced first (`Raid.king_wave`). The **Fallen king** comes in the middle of it. Beating it completes the mountain with fireworks over the keep (`src/fireworks.gd`); you can keep playing.
- **Saved games.** Five places, one for each mountain, with a manual save and an autosave each (`save_1.dat`, `auto_1.dat` in `user://`). The game saves by itself every 2 minutes, when a wave starts, on quitting and before the player goes to another mountain. If all places are taken, a new mountain asks which one to delete. Files from the time with a single place (`save.dat`, `autosave.dat`) get a place of their own at the first start. `SaveGame.VERSION` has to go up when the format changes; older files are then refused.

### What M3a contains
- **Waves.** The first one comes after 8.5 minutes. The pause after a wave grows from 140 seconds to 4 minutes after wave 8, plus the same share of the way that the elves are spared (`Raid.calm_after`). Elves come in packs of 3 to 8 (`Raid._form_pack`) and stay together (`_march`): slow kinds walk in front, nobody runs ahead of the last one, blade dancers only go with each other and bosses alone. The time between two packs grows with their size and is 60 % of what one elf every 2.2 seconds would need (`Raid.PACK_REST`). Each is larger and tougher. Up to wave 10 the elves have twice their health (`Raid.HARDY`), without dropping more gold; that fades until wave 20. Scouts are quick, warriors join from wave 3, special elves later or once the keep has been expanded. The horn calls the next wave at once and pays 1 gold per 20 seconds given up, and more with every wave (five times as much at wave 10). From wave 17 on the elves no longer become more. Instead they get tougher and hit harder with every wave, without end.
- **Strength.** `Raid.HARDER` raises health and blows of every elf and boss by 20 %, without more loot. `Raid.FRAIL` then takes 15 % of the health from all of them.
- **Themes.** Every wave has a theme: raiding party, scout rush, shield wall, druid circle, blade dance, iron column. It shows beside the time as soon as the wave before is over; point at it for the numbers and what helps. Every fifth wave is a great assault (later if a boss got away, see below), from wave 10 on with captains. Themes are data in `Raid.THEMES`.
- **Bosses.** Waves 10, 15 and 20 bring one each if none gets away, in the order of `Raid.BOSSES`: Bulwark, Eagle rider, Root witch. A beaten boss drops the plans for the next pick: iron, steel, crystal. Without them the forge cannot make it, so nobody digs deeper before. A boss who is thrown out at the gate instead gets away with the plans and leads another great assault three waves later (`Raid.BOSS_BACK`). That time nobody throws the boss out (`Raid.stays`): it hacks at the gate until it is beaten or the keep falls. Everything after that moves back by the same three waves, bosses and great assaults alike (`Raid.assault_after`): if the Bulwark gets away in wave 10, it comes back in 13, the Eagle rider in 18 and the Root witch in 23. Once all three are beaten they start over with twice the health (`Raid.BOSS_AGAIN`), without plans. The time of the next boss shows in the tooltip of the wave.
- **What lies deeper stays hidden.** Buildings that need the treasures of a deeper rock do not even show in the build menu until the boss before it is beaten (`Building.DEPTH`). Bulwark: copper smelter, steelworks, coppersmith, pitch cooker, pitch spout, steam vent. Eagle rider: powder mill, blast chamber, crystal beam. The plans of the traps still have to be found in the old halls. Deep stone has no buildings of its own yet.
- **Bosses lead.** They are slower than all others, so on a long way everybody would pass them and they would reach the traps last and alone. Where no trap is within 14 cells they hurry as much as it takes to stay 3 cells ahead of those who set out after them (`Raid._keep_lead`); blade dancers still pass. Near traps they go at their own pace.
- **Bulwark.** Almost as high as two cells, with a shield as high as a grown elf. Nothing gets through it from the front: neither traps further up the way, nor keep or lightning. Only burning pitch creeps under it. Who strikes from behind hits (traps the boss has passed), and so does everybody while the boss climbs a wall or out of a trapdoor, fights a guard or hacks at the gate (`Raid.shielded`). Traps, dwarves and archers shoot at it as at any other elf, even if the shield stops it: then sparks fly and "Blocked" shows. Only the king on his knee is spared (`Raid.proof`). A boulder ends at the shield, so it also covers the elves behind. At the gate the Bulwark does 45 damage. Lightning hits it while it climbs.
- **Eagle rider.** Flies above the path (`Elf.aloft`). Rocks, boulders, trapdoors, pitch, fire, steam, blasts and the guards do not reach her; bolts, crystal, arrows and lightning do. After 8 seconds in the air she looks for a level place near a trap or the gate, rests there for 5 seconds, and everything hits her. From 45% of the way on she swoops at the keep after every rest (`Raid._dive`), claws a piece out of it and flies back to the path. At the gate she comes down for good.
- **Root witch.** Every 6 seconds she stops and lets roots grow over the nearest trap up to 13 cells ahead. An overgrown trap stands still until a dwarf has chopped it free, which takes 10 seconds and the way there. The crew of a weapon does it on its own.
- **Keep.** 100 hit points, 50 more per expansion. An elf at the gate hacks at it until the elf falls or the keep does (`Raid.stays`). Only a boss on the first visit leaves after 6 seconds, with the plans. Repairs cost 10 stone for 25 points, more with every stage and every reinforcement (`main.repair_cost`), and need a dwarf. One repair and one expansion can be ordered together; the repair goes first (`main.keep_later`). At 0 the game is lost; an autosave is made at the start of every wave, none during it.
- **Fallen king.** Leads the last assault. Every 12 seconds he stops and brings his hammer down on the ground (`Raid._swing`, not while he climbs, and only within 14 cells of a trap, `Raid.TRAP_NEAR`). That crushes all elves within 2.6 cells of the blow. Every dwarf within 14 cells (`Raid.QUAKE_REACH`) drops everything, runs away and does not dare to work for 14 seconds; at a weapon the nearest free dwarf without fear takes over for good, stars or not (`main._relieve_crews`). Nobody can throw him out at the gate: he hacks at it until he or the keep falls. His first defeat only brings him to his knees (`Raid._to_knees`): nothing can hurt him there, a storm gathers without flooding the traps, the rest of the wave stays away, and lightning fells every other elf. Then he gets up with 30% of his health, strikes at once (until then nothing hurts him) and runs at the keep, more than twice as fast. Now he strikes every 9 seconds if a trap is near, and each blow calls lightning on the trap closest to it (`Raid._strike_trap`): it is gone with its levels and ammunition and has to be built anew. Lightning, bought or not, does him only half the harm. Beaten again he is gone for good. If nobody is free, the weapon stays silent until its crew dares to come back. Measured on a mountain with 7 traps and 42 dwarves whose player does nothing: at trap level 8 the keep falls, at 9 it is close, at 10 it holds.
- **Humans.** They live in the keep and fight elves who come close. Archers on the battlements shoot 12 cells far (2 at first, 4 at most). Guards with swords meet elves up to 7 cells before the gate and hold them up (1 at first, 3 at most); a wounded guard goes inside to heal. Every expansion brings more of them. Alone they do not hold the keep for long.
- **Tip.** The first harm to the keep stops the game and explains lightning (`main.keep_hurt`, `GameMenu.show_lightning`), once per mountain (`main.tips`, saved). "Aim lightning" leads straight to the gate.
- **Lightning for gold.** While elves attack, the player may strike them down like a god: the button beside the wave or L, then a click on an elf under the open sky. A ring closes in on it and opens again (`Raid.smite_ring`, fastest where they meet), and a second click strikes: twice the damage when the ring lies on the elf, 1.5 times when it is close, by the clock on the wall even in a pause. A stroke does 104 damage, growing with the health of the elves, and half of it within 3 cells. It fells everybody but captains and bosses. A boss loses at most a sixth of its health, a quarter or a third with a better aim (`Raid.SMITE_BOSS`), also to the lightning of a thunderstorm. The price rises with every wave, to about half of what the wave leaves as loot, and by half with every further stroke in the same wave (`Raid.smite_price`). It works in a pause, too.
- **Loot.** Beaten elves leave gold, paid after the wave (scout 1/2, warrior 3/2).
- **Traps** need a 2x2 chamber with only the crust (at most 3 cells) between it and the path. The preview shows opening and reach.

| Trap | Cost | Ammunition | Effect |
|---|---|---|---|
| Rockfall | 15 stone | 2 stone per drop, holds 16 | 5 rocks roll down the path, each hits up to two elves for 9. Only beside steep parts. Needs a crew |
| Bolt thrower | 10 stone, 2 iron | 1 bolt per shot, holds 24 | 13 damage to the elf closest to the keep, 10 cells reach, needs free sight. Needs a crew |

- **Crews.** Every weapon needs an assigned dwarf (`Building.CREWED`): rockfall, bolt thrower, rolling boulder, pitch spout, steam vent, blast chamber. It loads and fires only while they stand at it (`Raid.manned`), not when they are cold, scared, knocked out or flooded, and it loads at half speed when they are hungry. 15 seconds before a wave the crews go to their posts and eat before that; between the waves they help elsewhere. The trapdoor only has to be wound up, and the crystal beam aims by itself, a secret of the clan. A finished weapon takes a free dwarf at once. Weapons in older saved games get their crews when the game is loaded.
- **Stars.** A dwarf learns from the damage done at weapons: one star at 500, two at 4000, three at 20000 (`Dwarf.STARS`). The stars show beside the dwarf and stay when they move to another weapon. Each star gives a 5% chance of a critical hit with twice the damage (`Dwarf.LUCK`, `Raid.CRIT`); pitch and steam decide it for the whole pool or cloud. Weapons take the free dwarf with the most stars, other workplaces the one with the fewest (`Dispatcher.nearest_free`).
- **Ammunition.** Dwarves bring full baskets (8) from the hall or storage. "Refill" on a trap switches that off to save goods. Bolts come from the forge, in between the picks: 1 iron + 1 coal = 8 bolts, stops at 48. Click it to switch them off.
### What M3b contains
- **Crafts.** Four more workplaces, each run by an assigned dwarf.

| Building | Cells | Cost | Effect |
|---|---|---|---|
| Giant mushrooms | 3x3 | 15 stone | 4 wood per harvest |
| Sawmill | 3x2 | 20 stone | 2 wood = 2 beams |
| Stonecutter | 3x2 | 15 stone, 4 beams | 2 stone = 1 block or 1 boulder. Leaves 20 stone in store |
| Workshop | 3x2 | 6 beams, 4 blocks | 2 beams + 2 iron = 1 gear or 16 bolts. Leaves 10 iron in store |

- **Products.** Stonecutter and workshop make whatever is scarcest. Click the building to fix one product. Production stops at 60 beams, 48 blocks, 8 boulders, 8 gears and 48 bolts. Recipes are data in `Building.RECIPES`.
- **Two more traps**, also in 2x2 chambers behind the crust:

| Trap | Cost | Ammunition | Effect |
|---|---|---|---|
| Rolling boulder | 10 stone, 4 beams, 1 gear | 1 boulder per shot, holds 4 | Rolls up to 34 cells down the path and hits every elf on its way for 24. Only at the top of a long slope |
| Trapdoor | 6 beams, 2 gears | none, a dwarf winds it up again | Takes up to 4 elves within 4 seconds (`Raid.PIT_ROOM`), the others walk across; who falls in takes 40 damage and is held for 3 seconds, while all other traps still hit them. Only right below a level part of the path |

- The forge still makes bolts from iron and coal, for the time before the workshop. The workshop gets more out of the iron.
- Saved games from before M3b load and get 10 beams.

### What M3c contains
- **Carriers.** Craftsmen stay at their place. Finished goods pile up beside it, and free dwarves carry them to a storage and bring new input. While there is something to dig, at most half of the free dwarves carry. If nobody comes, the craftsman goes.
- **Off duty.** Dwarves without a task stroll to houses, farms and storages and have a drink. They take new orders at once.
- **One pick per dwarf.** The plans for each kind come from a boss, see M3a. Every order at the forge makes one pick (iron: 2 iron, 2 stone; steel: 2 steel, 1 coal; crystal: 2 steel, 2 crystal). Diggers fetch theirs first. Each tier makes its owner 25 % faster at digging and mining, and only they can dig the harder rock. Pick and helmet show the tier. Every 10 seconds (real time, `main._free_good_picks`) up to three workplaces swap a dwarf with a good pick for a free one with a worse pick. Mines and quarries, which gain from the pick, and weapons are left alone.
- **Professions.** Every profession has its own hat, tool and clothes (`Dwarf.JOBS`).
- **Springs.** Boxes spring open and shrink away, buttons grow under the pointer, give way when pressed and hop when chosen (`src/bounce.gd`). `Bounce.door(box)` is all a new box needs; buttons get it by themselves. Only the picture moves (`offset_transform`), so places, clicks and the controller are not affected, and a closing box takes no more clicks. Settings has "Less motion", which stops all this, the shaking of the view and the flying gold.
- **Weight.** Lightning called by the player, blast chambers and falling bosses shake the view and all but stop the game for 0.05 to 0.2 seconds (`main.impact`; only if they are in view, and never in headless runs). Finished buildings settle on the floor in a puff of dust, a new level makes them shine. Beaten elves drop nuggets that lie on the path until the wave is paid, then they fly to the gold among the goods, whose numbers count up (`src/loot_view.gd`).
- **Build tree.** The build menu scrolls and has three parts: living, production, traps. Production shows who supplies whom; the mouse on a building frames everything that belongs to it, traps too. The number at a line says how many suppliers keep one consumer busy, usually two. It turns green or red once the consumer stands, depending on whether the running workplaces make enough.
- **Where is it already?** With a building in hand, all other kinds turn grey, and those of the same kind keep their colours and get a golden frame.
- **New chains**, 3x2 cells each:

| Building | Cost | Effect |
|---|---|---|
| Pitch cooker | 20 stone, 4 beams | 2 wood + 1 coal = 2 pitch |
| Powder mill | 4 beams, 4 blocks | 2 sulphur + 1 coal = 2 powder |

- **New traps**, in 2x2 chambers behind the crust:

| Trap | Cost | Ammunition | Effect |
|---|---|---|---|
| Pitch spout | 10 stone, 4 beams, 2 pipes | 3 pitch per load, holds 12 | Covers 7 cells of path for 14 seconds. Elves in it walk at 40 % speed |
| Blast chamber | 4 blocks, 4 iron | 2 powder per shot, holds 8 | 45 damage within 3 cells, less at the edge |
| Crystal beam | 3 steel, 2 gears, 3 crystal | 1 crystal per 6 seconds, holds 6 | 9 damage per second to the elf closest to the keep, 12 cells reach, needs free sight |

- **Fire.** A blast or a crystal beam lights pitch. It burns for 6 seconds and does 5 damage per second to everybody in it.
- **Special elves.** Druids (from wave 5) heal the elves around them. Blade dancers (wave 6) are fast and leap over rocks, boulders and trapdoors. In pitch they walk at 15 % speed and cannot leap (`Raid._can_leap`). Ironclads (wave 7) take half damage from bolts, arrows, swords and rocks, full damage from powder, fire, steam, crystal and trapdoors. Point at an elf to read this in the game.
- Saved games from before M3c load: every dwarf keeps the pick the colony had, sulphur is added to undug rock.

### What M3d contains
- **Pockets in the rock.** Water, gas and old halls lie hidden in every layer. The rock two cells around them shows it: drops, yellow-green haze or masonry. When the dwarves see such a sign for the first time, they call off the orders there. Dragging leaves the pocket out; a click on a single cell breaks through.
  - Water floods the tunnels below. Dwarves leave the water at once and do not enter it again until it is gone. They go round it if they can. Flooded workplaces stand still. It falls to the ground at once, spreads out and seeps away within some minutes, so a drain helps.
  - Gas blows up 3 seconds after the breakthrough. It breaks every rock within 3.6 cells, however hard, knocks dwarves out for 25 seconds and turns buildings back into sites. Rock that carries a building holds.
  - Its smoke fills the tunnels up to 10 cells around the blast for 30 seconds (`World.smoke_cells`, drawn by `src/smoke_view.gd`). Like water it lets dwarves out but not in, from the breakthrough on. Free dwarves who ran away wait nearby (`Dwarf.waits`) and only take work within 10 seconds of way until it is gone, so nobody from far away takes over theirs.
  - Old halls are ready rooms of 7 x 3 cells with goods left behind, or with a hermit who joins the clan and brings the pick for the rock around the hall, if the clan has the plans for it. Most also hold a plan, see M3f.

- **Fare.** Every dwarf eats about every 200 seconds at the nearest storage: a warm meal if there is one, with beer if there is any, otherwise raw mushrooms. Without food they get hungry, walk slowly and work at half speed. Nobody starves.
- **Snow.** Snow falls before and during every fourth wave from wave 12 on (`Raid.snows_at`), so rain is the first bad weather, announced one wave ahead. The grass turns white, and nobody works without a warm meal; a bubble with a meal shows who waits. Crews of weapons are no exception. Even in the cold cooks cook, and everybody builds a kitchen or fetches meals from it. Raw mushrooms are kept for the pot, and nobody moves in.
- **Thunderstorm.** Comes with waves 6, 10, 14 and so on (`Raid.storms_at`), later halfway between the snow. The rain sets in 75 seconds before the wave and lasts until it is beaten. Every 6 to 12 seconds lightning strikes an elf under the open sky, most likely one in armour; elves close by get half of it. In return rain runs in through the opening of every trap (`Raid.RAIN_IN`). Dead ends fill up and drive the crews of weapons from their posts; a shaft beside the trap drains it until the shaft itself is full.

| Building | Cost | Effect |
|---|---|---|
| Kitchen | 20 stone, 1 iron | 2 food + 1 coal = 3 meals |
| Brewery | 6 beams, 4 blocks, 2 iron | 2 food + 1 wood = 2 beer |

  - Smiths, mechanics, powder makers and diggers in basalt need warm meals, diggers in deep stone also beer. Otherwise they work at half speed. Beer makes everything 15 % quicker.
  - A new game starts with 20 food. New dwarves move in when there is enough food for the others too.

- **Depth and light.** Tunnels have a floor, sides and a back wall that moves slower than the front. Fires in forge, smelter, kitchen and pitch cooker light the rock around them. Every building stands on a stone foundation.
- Numbers are constants at the top of `src/raid.gd`, `src/elf.gd` and `src/building.gd`.

Not yet verified: mouse feel, balance with real players (only with a scripted one).

### What M3e contains
- **Generated mountains.** The seed decides the place and height of the summit, walls, ledges, the cave and the other peaks. Elves walk over the peaks in front of the keep; traps can be built on both sides of them. The map ends in the same hard crust as the mountain outside, at the bottom and at the sides.
- **Levels without end.** Every building except the house can be upgraded again and again: click it and use the button or `U`, with Shift for up to ten levels. A dwarf does the work while the building goes on running. Each level costs half as much again as the one before.

| What | Effect of a level |
|---|---|
| Workplaces | Turn over 2, 3, 4 ... times the goods at once, from level 9 on about 35 % more per level |
| Storage | Holds 60 % more; the limits for crafted goods follow the best storage |
| Traps | 40 % more damage. Use about 20 % more ammunition per shot and hold more of it |
| Brewery | Besides more beer: every dwarf carries more, 8 units times the factor of the best brewery. Large workplaces depend on it |
| Finished Summit Keep | "Reinforce keep" in the build menu: 40 % more health, and more damage for archers and guards |

- **Damage.** Numbers fly off the elves and show what traps do to them; the larger the part of the health, the larger the number. Each trap shows the damage it has done in all; the info box adds the last wave. Large numbers are written as 1.2k, 3.4M, 5B, 6T, 7Qa and so on.
- **Place of rocks.** Rockfall and rolling boulder can only be built where the rocks really roll down. Ledges and dips stop them.
- Older saved games load. Their mountain keeps its shape, empty mines work again, and the lowest rows turn into crust.

### What M3f contains
- **Treasures of the granite.** Copper ore (green) and wolfram ore (violet) lie only in the granite layer, up to seven veins each. Steel needs wolfram, so the way to steel picks and to the last two stages of the keep leads through the granite.

| Building | Cost | Effect |
|---|---|---|
| Steelworks | 6 blocks, 4 iron | 2 iron + 1 wolfram ore + 1 coal = 1 steel. Leaves 10 iron in store, needs warm meals. While steel is scarcer than gears and bolts, the workshop leaves the iron to it |
| Coppersmith | 20 stone, 4 beams | 2 copper = 2 pipes |
| Steam vent (trap) | 4 blocks, 4 pipes | 2 coal per shot, holds 12. Scalds every elf within 3 cells for 3 seconds, 9 damage per second, armour or not |

- **Uses.** Steel: steel and crystal picks, Golden keep, Summit Keep and its reinforcement, crystal beam, traps from level 6 on. Copper becomes pipes: steam vent and pitch spout. Each metal has its own smelter; copper stops at 16 to save coal. In older saved games a smelter becomes the iron smelter, or the copper smelter if it was set to copper only.
- **Plans.** At the start the clan can only build rockfall and bolt thrower. The plans for the other six traps hang in old halls: rolling boulder and trapdoor in limestone, steam vent and pitch spout in granite, blast chamber and crystal beam in basalt (`Building.PLANS`). Every layer has more halls than it needs or just as many, about ten in all; deeper ones make up for plans that were missed above. After a wave the guards of the keep tell of one, in rock the picks can dig, unless another known one is still waiting. A scroll marks known halls with a plan on the map; an arrow at the edge of the screen points to those out of sight.
- Older saved games load. What their picks and buildings show counts as won from the bosses; whoever has every pick meets the Eagle rider next. They know every plan, and copper and wolfram ore are added to undug granite.

### Pictures
- `python tools/make_art.py [--force] [name ...]` paints everything. Figures, signs and the arches of the rooms are cast (`tools/cast.py`): all shapes melt into one relief, which gets its light and its brush strokes as a whole.
- Rooms (`tools/rooms.py`) reach a little behind the stones of their arch, and the arch throws its shadow into them. That keeps hearths and shelves behind the frame.
- Figures (`tools/figures.py`) are whole painted bodies, one picture per step. Dwarves have layers for coat, beard, apron and hands, cut out of the same painting and tinted by the game; hat and tool are separate, `art/sprites/dwarf/marks.json` says where they sit. Elves and humans are finished pictures with clothes and weapon. Elves (`tools/elves.py`) and humans (`tools/humans.py`, the same skeleton, short and broad) are built in three dimensions like the traps: one skeleton with a pose per picture, `LOOKS` gives each kind its cloth, armour, headgear and weapon, seen almost from the side. The eagle has a build of its own and carries the same skeleton at two thirds. The last boss (`tools/king.py`) stands on that skeleton, too, and has 32 pictures: 8 steps, 6 of the hammer, 4 of climbing, 6 on his knee and up again, 8 of a run.
- The buildings (`tools/halls.py`, `tools/workshops.py`, `tools/homes.py`) and the keep (`tools/castle.py`) are built and painted like the traps. Goods (`tools/goods.py`), hats and tools (`tools/hats.py`) and loose things in the tunnels (`tools/props.py`) are made the same way. Each building has one big thing in a strong colour of its own, such as the green casks of the brewery or the purple pitch, so that they can be told apart from afar. The game adds flames, smoke and steam, so hearth, stove and pot have to stay where they are.
- Traps, their hatch, opening and shots (`tools/traps.py`) are built from parts in three dimensions: beams, irons, ropes, gears, kettles, rocks. `tools/model.py` works out light, shadow, grain and rust for every pixel and paints the whole with strokes along the grain. `BRIGHT` lifts them off the dark wall of a cave.
- Fir trees (`tools/trees.py`) grow in three dimensions, trunk, whorls, twigs and needles. The light is worked out for every needle, then each is painted as one stroke, from back to front. A picture holds the tree twice: left green, right under snow. Where they stand follows from the outline of the mountain, so saved games get them too; they are only for the eye and wood still comes from the giant mushrooms.

#### Pictures of the pages

The pictures in `art/pages` are made with a picture AI, which Steam wants to be told: `title` (16:9, 1920x1080 or larger; without the name of the game; open sky on the left, where name and menu stand, the castle on the right, and the edges are cut on other screens) and `boss_bulwark`, `boss_rider`, `boss_witch`, `boss_king` (square, 768x768 or larger, shown at 460 pixels). The name itself, `art/logo/logo.png`, is cut out of `tools/logo_source.png` by `python tools/cut_logo.py`, which turns the painted checkerboard into real transparency. The game takes png before webp before jpg, so they can be replaced without any change to the code. When a wave with a boss begins, the game stops and the boss speaks to the player; after the wave come the last words with the new pick and buildings, or mockery if the boss got away. Games started with arguments (tests) skip these pages.

### Sound
- Elves cry out when they fall. The bosses have voices (`Raid.CRY`): the Bulwark roars and beats the shield, the eagle screams, the witch laughs. They sound when the boss comes, at the gate, when the eagle swoops and when the witch overgrows a trap.
- `python tools/make_sound.py [--force] [name ...]` makes every effect from sine waves and noise, into `sound/<name>_<take>.wav`. Files replaced by hand are kept. More takes (`_4`, `_5`) are found on their own.
- `src/sound.gd` plays them: louder when closer, from the side where it happens, with the echo of the tunnels. A few (blast, blows on the gate, water, gas) are heard from everywhere. Gaps in real time (`GAPS`) keep a busy colony at speed 4x from rattling. Everyday work (`LABOUR`) is much softer and only heard near the middle of the screen; every blow of a dwarf has its own pace, so that no beat arises.
- Fire, water, steam and crystal beam are loops that follow what the screen shows. Wind blows only while the camera is at a peak. Drops of water fall under ground where nobody works and nothing else is heard (`_lonely`).
- Music goes into `music/`, see `music/README.md`. Volumes are in the menu under Settings and are kept in `user://settings.cfg`.

## Controls

| Input | Action |
|---|---|
| Left drag | Mark rectangle (dig / cancel) |
| Left click in build mode | Build, then back to digging. Hold Shift to keep building. On rock or sky: just back to digging |
| Right click | Back to digging |
| Click a building | Select it: assign or release its dwarf, product, bolts, refill |
| E / B / X | Tool: dig / build / cancel. B again closes the build tree |
| L | Aim lightning at the elves, one click picks an elf, a second one strikes; L again, right click or Esc stops |
| R | Order a repair of the keep (`main.call_repair`) |
| Esc | Back to digging; again: menu |
| U | Order the next level of the selected building, with Shift up to ten |
| F5 | Save |
| F11, Alt+Enter | Full screen or window (`src/view.gd`); also in the settings. A finished game starts on the full screen, one run from the project in a window |
| M | Sound off and on |
| Right or middle drag, WASD, arrows | Pan. At every zoom, at most 20 cells beyond the tunnels can be seen to the left, right and below (`FAR_SIGHT`) |
| Mouse wheel | Zoom; the more is dug, the further out |
| Space, 1, 2, 3 | Pause and go on at the speed before, speed 1x / 2x / 4x |

### Controller

| Input | Action |
|---|---|
| Left stick | Pointer; at the edge of the screen it pushes the view. Pressed: order a repair of the keep |
| Cross | One cell further; in menus and boxes to the next button, in the build tree to the next building; from a chosen building into its panel; while aiming lightning to the next elf |
| A | Left mouse button: choose, hold and drag to mark |
| B | Back: to digging, or one page back in the menu. During a drag: mark nothing |
| X / Y | Cancel tool / build tree |
| LB | Lightning; in the build tree the part before (Living, Production, Traps) |
| RB | Held: like Shift; in the build tree the next part |
| LT / RT | Zoom |
| Right stick | Pan, scrolls the build tree; pressed: speed 1x / 2x / 4x |
| View / Menu | Pause and go on / menu |

- `src/pad.gd` moves a pointer that sends mouse events (device `HAND`), so new boxes and tools work with a controller without further code. Every visible `Button` and `Slider` can be reached with the cross, except the head line of the build tree: there the cross only goes from building to building, and LB and RB choose the part.
- `src/keys.gd` holds all key names. Texts say `{build}` or `{Click}`; `Keys.say` puts in the key or the symbol, `Keys.bind` also writes the text again when the player changes between mouse and controller. The page Controls in the menu comes from `Keys.LIST`.
- The symbols are a colour font, `art/ui/keys.ttf`, made by `python tools/make_keys.py`. They are always those of an Xbox controller.
- A controller that is unplugged during the game opens the menu. It is ignored while the window is in the background.

## Project layout

```
project.godot          Godot project (main scene scenes/main.tscn)
scenes/main.tscn       Root node with src/main.gd
src/main.gd            Game root: layers, camera, input, test hooks
src/pad.gd             Controller: pointer, cross, buttons
src/keys.gd            Names and symbols of the keys in all texts
src/world.gd           Cell grid, generation, ores, fog, pathfinding, digging
src/tunnel_path.gd     Pathfinding cost: prefers existing ladders and planks
src/art.gd             Loads the painted pictures, area of each in game units
src/sound.gd           Effects, ambience and volumes
src/music.gd           Picks and fades the pieces in music/
src/num.gd             Growth of levels, short text for big numbers
src/building.gd        Building types, costs and state
src/buildings_view.gd  Draws buildings and the placement preview
src/raid.gd            Elf path, waves, keep hit points, shots of the traps
src/elf.gd             One elf on the path
src/guard.gd           Humans of the keep: guards and archers
src/dispatcher.gd      Hands tasks to the nearest dwarf. The ways come from World.walk(), which keeps them until a cell is dug or the water moves (way_version)
src/dwarf.gd           Worker AI, and how dwarves are drawn
src/water_view.gd      Hands the water in the tunnels to its shader
src/particles.gd       Dust clouds, and flames, smoke and sparks on burning pitch: Godot moves them, shaders paint them
src/blast_view.gd      Hands the explosions to their shader
src/snow_view.gd       Falling snow, and how much of it lies on the mountain
src/storm_view.gd      Dark sky, rain and lightning
src/smoke_view.gd      Smoke of a gas blast in the tunnels
src/fireworks.gd       Fireworks when the last assault is beaten
src/firs.gd            Where the fir trees stand
src/fittings.gd        Ladders, planks, wooden floors and lamps
src/overlay.gd         Keep, selection, particles, popups
src/hud.gd             Painted UI: resources, tools, panels
src/loot_view.gd       Gold on the path, and its flight to the store
src/bounce.gd          Springs of boxes and buttons, and "Less motion"
src/fold.gd            Chip that opens into a box under the mouse
src/build_tree.gd      Build menu: buildings as a tree of suppliers and consumers
src/menu.gd            Title, pause, victory and defeat menu, pages of the bosses
src/boss_talk.gd       What the bosses say before and after their wave
src/intro.gd           Logo of the maker when the game starts, any key skips it
src/save_game.gd       Reads and writes saved games
shaders/terrain.gdshader  Blends the painted rock tiles, from the data texture (r=rock, g=ore, b=mark and pocket sign, a=seen)
shaders/lit.gdshader   Light of lamps and fires on dwarves, buildings and fittings
shaders/water.gdshader Painted water with the same outline as the rock
shaders/blast.gdshader Explosions: flash, fireball, smoke, shock wave and sparks
shaders/dust.gdshader  One cloud of dust or smoke
shaders/flames.gdshader One tongue of fire or one spark
shaders/brush.gdshaderinc Noise and brush strokes shared by the two
shaders/beaten.gdshader Picture of a beaten boss: grey, both eyes crossed out with a brush (places: `GameMenu.EYES`)
shaders/snow.gdshader  Falling snow in front of the open sky
shaders/rain.gdshader  Rain in front of the open sky
shaders/fir.gdshader   Fir trees: wind, snow, storm light
shaders/rock.gdshaderinc Outline and noise shared by rock and water
shaders/sky.gdshader      Painted sky, clouds and ridges with parallax, fine strokes from a tile
shaders/paper.gdshader    Varnish and vignette overlay
art/                      All pictures (terrain, sky, sprites, ui, pages, logo)
tools/make_art.py         Paints the pictures; needs Python with numpy. Uses paint.py, cast.py, rooms.py, figures.py, elves.py, king.py, humans.py, trees.py, model.py, traps.py, halls.py, workshops.py, homes.py, castle.py, goods.py, hats.py, props.py
sound/                    All effects
music/                    The music
tools/make_sound.py       Makes the effects; needs Python with numpy
tests/                    Tests, see below
export_presets.cfg     Windows Desktop export (embedded pck)
DESIGN.md              Design notes
docs/                  These notes, and the pictures of the README
```

## Build and run

```sh
godot --path .                                   # run
godot --headless --path . --import               # first import (class names)
godot --headless --path . --export-release "Windows Desktop" build/SummitKeep.exe
```

The export needs the export templates of the same Godot version (in the editor: Editor, Manage Export Templates). The result is a single file for 64-bit Windows that needs nothing else. It is not signed, so Windows warns when it comes from the internet. Arguments for the game come after `--`. The icon `art/icon.png` is made from the finished keep by `tools/make_icon.gd`.

### In the browser

The preset `Web` makes a page out of the game: `godot --headless --path . --export-release Web build/web/index.html`. It has to come from a server, for example `python -m http.server --directory build/web`. The workflow `.github/workflows/pages.yml` builds it and puts it on GitHub Pages, started by hand under Actions.

- It runs without threads, because GitHub Pages does not send the headers they need.
- `View.web()` tells the game where it is: no "Quit", no full screen at the start, and a save when the player turns to another window.
- Browsers play finished samples. So the pieces of music are unpacked while the game loads (`Music.want`), which would otherwise stop a raid for up to a second, and the effects on the buses (echo of the tunnels, limiter) are missing.
- Most of the time goes into drawing, 10 to 13 ms for 800 draw calls on the PC of the developer. All scripts together take 2 to 5 ms.
- Large pictures are imported with `compress/mode=1` and a quality of 0.92. That took the game data from 85 to 34 MB. New large pictures should get the same setting.

### Tests

```sh
python tests/run.py            # all, about two minutes
python tests/run.py king pace  # only these
```

Each test is a script that plays a part of the game and prints `ok` or `FAIL` for every check; `tests/run.py` knows how many checks have to pass. It needs Python and Godot, whose program file is taken from the environment variable `GODOT` or the path. Some tests open a window for a while. They start from the saved games in `tests/saves` and never touch those of the player. `tests/measure_wave.gd` is no test: it plays one wave of a saved game and tells how the keep and the traps did, for balancing.

Test with screenshot (needs a display, e.g. Xvfb on :99):

```sh
DISPLAY=:99 godot --path . --rendering-driver opengl3 --resolution 1920x1080 -- \
  --shot=/tmp/s.png --frames=400 --zoom=2 --auto --speed=4 --cam=170,32
```

User args: `--seed=N`, `--zoom=F`, `--cam=x,y` (cells, also lifts the limits of the view), `--auto` (scripted dig orders), `--speed=F`, `--shot=path --frames=N`.

## Conventions

- Code, UI and docs in English.
- Small commits.
- Every change passes `tests/run.py` before it is committed.
- Build output in `build/` is not committed.
- All names, characters and art are original.
