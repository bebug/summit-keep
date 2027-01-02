![Summit Keep: a castle on a mountain full of dwarves](docs/images/title.jpg)

# Summit Keep

A clan of dwarves lives inside a mountain. On the summit stands the keep of their human friends, and wave after wave of elves climbs up to take it. You dig into the mountain, build workshops in its caves and set traps behind the rock, right beside the path the elves have to take.

Every mountain is generated anew. The game is in English, runs in the browser and on Windows, and is played with mouse and keyboard or with a controller.

**Contents:** [Start the game](#start-the-game) · [Goal](#goal) · [Your first minutes](#your-first-minutes) · [Digging](#digging) · [Buildings](#buildings) · [Dwarves](#dwarves) · [Defence](#defence) · [Elves](#elves) · [Bosses](#bosses) · [The keep](#the-keep) · [Weather](#weather) · [Saving](#saving) · [Controls](#controls)

## Start the game

**[Play it in your browser](https://bebug.github.io/summit-keep/)**, nothing to install. It is made for a computer with a mouse or a controller. The first visit loads about 45 MB. Your mountains are kept in this browser, and they are gone when you clear its data.

It also runs from its source with [Godot 4.8](https://godotengine.org/download), a little faster and with the echo of the caves:

1. Download or clone this repository.
2. Open Godot, choose **Import** and pick the file `project.godot`.
3. Press **F5** in the editor to play.

To make a Windows program out of it, see [Build and run](docs/DEVELOPMENT.md#build-and-run).

## Goal

Expand the keep three times, then survive the **last assault** and beat the **Fallen king** who leads it. After that the mountain is yours, and you can play on for as long as you like.

You lose when the keep has no health left.

## Your first minutes

![The start: seven dwarves in a cave below the keep](docs/images/start.jpg)

You start with seven dwarves, 20 stone, 20 food and 10 beams. The first elves arrive after eight and a half minutes.

1. **Dig.** Drag a rectangle over the rock with the left mouse button. The dwarves do the rest, ladders and planks included. Dig rooms of 3 × 2 cells: most buildings fit into those.
2. **Feed the clan.** Press **B** to open the build menu and place a **mushroom farm** (4 × 2 cells). A **storage** raises the limit for every good, and a **quarry** keeps stone coming.
3. **Set a trap.** Dig a room of 2 × 2 cells right behind the outer crust, beside a steep part of the path. Build a **rockfall** there. It needs nothing but stone.
4. **Look for coal and iron.** Build a **mine** on each vein, then an **iron smelter** and a **forge**. The forge makes bolts for your first **bolt thrower**.
5. **Grow.** Each **house** has three beds. New dwarves move in by themselves when there is enough food.

Stuck? Point at anything on the screen. Goods, buildings, elves and the next wave all explain themselves.

## Digging

![A grown colony, dug down into the granite](docs/images/colony.jpg)

You never control a dwarf directly. You mark what should be dug, and the nearest free dwarf sees to it.

The outer crust of the mountain cannot be dug, so the elves never get in. Further inside, each kind of rock needs its own pick:

| Rock | Pick | What you find there |
|---|---|---|
| Soil, limestone | Stone, from the start | Coal, iron ore |
| Granite | Iron | Copper ore, wolfram ore, gold, sulphur |
| Basalt | Steel | Crystal, gold, sulphur |
| Deep stone | Crystal | More of the treasures of the depths |

The forge makes better picks, one for each dwarf you order it for. The green tag on its button in the build menu shows how many are ordered and not handed out yet. If a dwarf with a good pick works in a building where it is of no use, one with a worse pick soon takes over, so that the good one can dig. It can only do so once you have won the plans from a [boss](#bosses). Blocks of harder rock also lie in the softer layers. Dig around them and come back later.

**Veins** are large deposits. A mine on a vein never runs out.

**Watch the rock for signs.** Your dwarves stop when they notice one, and you decide whether to break through with a click on a single cell.

- **Drops of water:** a flood. It runs down into your tunnels and drives everybody out until it has seeped away. Dig a drain first.
- **Yellow-green haze:** gas. It explodes three seconds after the breakthrough and breaks even hard rock. Dwarves close by are knocked out, buildings have to be rebuilt. Smoke then bars the tunnels around it for half a minute; the dwarves who ran away wait there and go on afterwards.
- **Masonry:** an old hall. Inside are goods or a hermit who joins you, and in most of them the plan for a new trap.

## Buildings

![The build menu shows who supplies whom](docs/images/build.jpg)

A building needs a dug room with a floor of rock or wood. The build menu shows who supplies whom, and the numbers at the lines say how many suppliers keep one workplace busy. New buildings appear in it as you beat the bosses.

Workplaces only run with a dwarf. A new one usually takes one by itself. If a bubble shows that somebody is missing, click the building and choose **Assign**.

**Living**

| Building | Cost | What it does |
|---|---|---|
| Storage | 10 stone | Raises the limit of every good by 60 |
| House | 30 stone, each one dearer than the last; from the third on gold, too | Three beds; a new dwarf costs 8 food |
| Mushroom farm | 15 stone | 4 food per harvest |
| Kitchen | 20 stone, 1 iron | 2 food + 1 coal → 3 warm meals |
| Brewery | 6 beams, 4 blocks, 2 iron | 2 food + 1 wood → 2 beer; each level lets every dwarf carry more |

**Production**

| Building | Cost | What it does |
|---|---|---|
| Quarry | 10 stone | Stone without end; has to stand on solid rock |
| Mine | 15 stone | Digs an uncovered vein without end |
| Giant mushrooms | 15 stone | 4 wood per harvest; needs 3 × 3 cells |
| Sawmill | 20 stone | 2 wood → 2 beams |
| Stonecutter | 15 stone, 4 beams | 2 stone → 1 block or 1 boulder |
| Iron smelter | 25 stone | 2 iron ore + 1 coal → 1 iron |
| Workshop | 6 beams, 4 blocks | 2 beams + 2 iron → 1 gear or 16 bolts |
| Forge | 20 stone | Picks, and 8 bolts from 1 iron + 1 coal |
| Copper smelter ¹ | 25 stone | 2 copper ore + 1 coal → 1 copper |
| Coppersmith ¹ | 20 stone, 4 beams | 2 copper → 2 pipes |
| Steelworks ¹ | 6 blocks, 4 iron | 2 iron + 1 wolfram ore + 1 coal → 1 steel |
| Pitch cooker ¹ | 20 stone, 4 beams | 2 wood + 1 coal → 2 pitch |
| Powder mill ² | 4 beams, 4 blocks | 2 sulphur + 1 coal → 2 powder |

¹ once the Bulwark is beaten, ² once the Eagle rider is beaten

**Upgrade what you have.** Every building except the house can be raised level by level, without end. Select it and press **U**, or **Shift + U** for up to ten levels at once. Work goes on meanwhile.

## Dwarves

- **Food.** Dwarves eat by themselves. Without food nobody starves, but hungry dwarves are slow. Smiths, mechanics, powder makers and those who dig in basalt need warm meals to work at full speed; in deep stone they want beer as well.
- **Work.** An assigned dwarf stays at the workplace. Free dwarves dig, build and carry, so always keep a few of them.
- **Stars.** Dwarves at weapons learn from the damage they do and earn up to three stars. Each star gives a 5 % chance of a hit with twice the damage. The stars stay when they move to another weapon.

## Defence

![Elves on the path, and the traps behind the rock](docs/images/raid.jpg)

Traps stand inside the mountain and strike through the crust. Each needs a room of 2 × 2 cells close behind it. The preview shows the opening and the reach before you build.

| Trap | Cost | Ammunition | What it does |
|---|---|---|---|
| Rockfall | 15 stone | Stone | Rocks tumble down a steep part of the path |
| Bolt thrower | 10 stone, 2 iron | Bolts | Shoots at single elves up to 10 cells away; needs free sight |
| Rolling boulder ³ | 10 stone, 4 beams, 1 gear | Boulders | Hits every elf on its way down; belongs at the top of a long slope |
| Trapdoor ³ | 6 beams, 2 gears | None | Drops up to 4 elves onto spikes and holds them there, the others walk across; needs level ground above |
| Pitch spout ³ | 10 stone, 4 beams, 2 pipes | Pitch | Slows everybody who walks in it, holds blade dancers fast, and it can burn |
| Steam vent ³ | 4 blocks, 4 pipes | Coal | Scalds all elves close by, armour or not |
| Blast chamber ³ | 4 blocks, 4 iron | Powder | Blows up everything within 3 cells and lights pitch |
| Crystal beam ³ | 3 steel, 2 gears, 3 crystal | Crystal | Burns one elf after the other up to 12 cells away and lights pitch |

³ needs a plan from an old hall: rolling boulder and trapdoor in limestone, steam vent and pitch spout in granite, blast chamber and crystal beam in basalt. The guards of the keep tell you where to look.

Most traps are weapons with a **crew** of one dwarf. The crew helps elsewhere between the waves and goes to its post shortly before the next one. Trapdoor and crystal beam work without one. Ammunition is brought by free dwarves.

**Lightning.** During a wave you can strike elves under the open sky yourself, for gold. Press **L** and click an elf. A ring closes in on it: click again when the ring lies right on the elf, and the stroke does twice the damage. This works in a pause, too. The game reminds you of it when the keep takes damage for the first time.

**The horn** calls the next wave early and pays you gold for the time you give up.

## Elves

The first pauses between the waves are short, the very first about three minutes. They grow until wave 8, then you have four minutes and more. Elves march in packs, the slow and tough ones in front. A bolt thrower has to take them one by one, while rocks, boulders and blasts hit several at once. The box at the top left tells you early what is coming. Point at it for numbers and advice. Every fifth wave is a great assault. If a boss got away, the later ones move back.

| Elf | Good to know |
|---|---|
| Scout | Quick and weak |
| Warrior | Tough, in every larger wave |
| Druid | Heals the elves nearby; catch them together with pitch and fire |
| Blade dancer | Fast, leaps over rocks, boulders and trapdoors. In pitch they stick and cannot leap, so everything hits them; bolts and crystal always do |
| Ironclad | Armour halves the harm of bolts, arrows and rocks; use powder, fire, steam, crystal or trapdoors |
| Captain | Armoured, leads great assaults from wave 10 on |

Beaten elves leave gold on the path. You get it when the wave is over.

## Bosses

![Bulwark, Eagle rider, Root witch and Fallen king](docs/images/bosses.jpg)

The first three bosses come with waves 10, 15 and 20. Each one you beat leaves the plans for the next pick. A boss who reaches the gate alive is thrown out and gets away with the plans, but comes back three waves later. Nobody will throw that boss out a second time.

<details>
<summary><b>How to beat them</b> (spoilers)</summary>

![The Bulwark and the shield that stops everything](docs/images/bulwark.jpg)

- **Bulwark** (plans for the iron pick). The shield stops everything that comes from the front. Hit the Bulwark from behind with traps further down the path, or while the boss climbs a wall, fights a guard or hacks at the gate. Trapdoors help, and burning pitch creeps under the shield.
- **Eagle rider** (plans for the steel pick). In the air only bolts, crystal, arrows and lightning reach her. Now and then she lands to rest, and then everything does. From about halfway up she swoops at the keep after each rest.
- **Root witch** (plans for the crystal pick). She lets roots grow over one trap after another, and dwarves have to chop them free. Spread your traps over the whole path and keep some dwarves free.
- **Fallen king** (last assault). Close to your traps he strikes the ground with his hammer, which frightens dwarves away from their weapons, so have others ready to take over. Beaten once, he gets up again and runs for the gate, and now every blow destroys a trap. Lightning does him only half the harm.

Once the first three are beaten they come back, twice as tough.

</details>

## The keep

The keep starts with 100 health. Its archers and guards help against elves who get close, but they cannot hold it alone. An elf who reaches the gate hacks at it until the elf falls or the keep does. Repairs need a dwarf and cost 10 stone for 25 health. The larger the keep, the more they cost, up to 30 stone and 8 blocks, and stronger walls raise that further.

The flag at the top left shows what the next expansion needs:

| Expansion | Cost | Wave to beat first |
|---|---|---|
| Guarded keep | 40 stone, 10 gold, 10 meals | 3 |
| Golden keep | 20 blocks, 8 steel, 40 gold, 10 beer | 10 |
| Summit Keep | 40 blocks, 20 steel, 80 gold, 15 crystal | 15 |

Each one brings 50 more health, more archers and guards, more storage and two beds. It also draws stronger kinds of elves. After the Summit Keep comes the last assault, at least three waves after the boss before it. You have five minutes to get ready for it, so fill every trap. The goal box tells you the wave.

## Weather

![A thunderstorm: rain runs into the tunnels](docs/images/storm.jpg)

- **Thunderstorm,** first with wave 6. Lightning strikes elves on the path, but rain runs in through the openings of your traps. Dig a shaft beside each trap so that the water can drain, or the crew has to leave.
- **Snow,** first with wave 12. Nobody works without a warm meal, not even the crews of the weapons. Have a kitchen and a stock of meals before it falls.

## Saving

There are five places for five mountains. The game saves by itself every two minutes, at the start of every wave and when you quit. **F5** saves by hand.

## Controls

| Mouse and keyboard | Action |
|---|---|
| Left drag | Mark a rectangle to dig or cancel |
| Left click | Select a building; in build mode: build |
| Shift + click | Keep building the same thing |
| Right click, Esc | Back to digging; Esc again opens the menu |
| E / B / X | Dig / build / cancel |
| L | Lightning |
| R | Repair the keep |
| U | Upgrade the selected building, with Shift up to ten levels |
| Right or middle drag, WASD, arrows | Move the view |
| Mouse wheel | Zoom |
| Space, 1, 2, 3 | Pause, speed 1× / 2× / 4× |
| F5 | Save |
| F11, Alt + Enter | Full screen |
| M | Sound on and off |

Use the cancel tool with a click on a finished building to remove it. You get half of its cost back.

<details>
<summary><b>Controller</b></summary>

| Input | Action |
|---|---|
| Left stick | Pointer; press it to repair the keep |
| Right stick | Move the view; press it to change the speed |
| D-pad | One cell further, or to the next button |
| A | Choose; hold and drag to mark |
| B | Back |
| X / Y | Cancel tool / build menu |
| LB | Lightning; in the build menu: previous part |
| RB | Hold: like Shift; in the build menu: next part |
| LT / RT | Zoom |
| View / Menu | Pause / menu |

</details>

Volume, full screen and less motion are in the menu under **Settings**.

## About

Summit Keep is made with Godot. The title picture, the name on it, the four boss portraits and the music were made with AI tools. The other pictures and all sound effects are generated by the scripts in [tools](tools).

Curious how it works inside? See the [development notes](docs/DEVELOPMENT.md) and the [design](DESIGN.md).
