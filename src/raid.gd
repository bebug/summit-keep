class_name Raid
extends Node2D
## The elves: path up the mountain, waves, and the shots of the traps.

const FIRST_CALM := 510.0  ## seconds until the first wave
const CALM := 240.0  ## between the end of a wave and the next one
const CALM_FIRST := 110.0  ## the same after the first wave. It grows to CALM
const CALM_FULL := 9  ## after this wave
const CALM_MORE := 30.0  ## on top of each of the growing ones, but never more than the full calm
const MUSTER := 15.0  ## crews go to their weapons this long before a wave
const SPAWN_GAP := 2.2  ## seconds for each elf, if the packs came without hurry
const PACK_GAP := 0.4  ## seconds between two elves of a pack
const PACK_REST := 0.6  ## so much of the time between two packs is left
const PACK := [3, 8]  ## elves in a pack, in the first wave and at most
const PACK_STEP := 0.85  ## cells from one to the next
const PACK_SLACK := 0.25  ## so far from their place nobody cares
const PACK_HASTE := 1.25  ## who has fallen behind hurries
const HIDDEN := 2.0  ## cells beyond the edge of the view where the elves appear
const TRAP_ROOM := 12.0  ## they start at least this far before the first trap
const RUSH_GAP := 1.1
const CLIMB := 0.55  ## speed factor on a wall
const SIEGE_TIME := 6.0  ## in this time an elf at the gate does damage once. A boss who comes for the first time leaves afterwards
const KEEP_HP := 100.0
const KEEP_HP_STAGE := 50.0
const SNOW_EVERY := 4  ## snow falls before and during every fourth wave
const SNOW_FROM := 12  ## the first of them. By then the clan has iron and coal for a kitchen
const STORM_FROM := 6  ## first wave with a thunderstorm, then as often as snow and halfway between
const STORM_LEAD := 75.0  ## the rain sets in this long before the wave
const STRIKE_GAP := [6.0, 12.0]  ## seconds between two strokes of lightning
const STRIKE_DAMAGE := 34.0  ## for elves of the first wave, it grows like their health
const STRIKE_REACH := 1.8  ## cells around that get half of it
const SMITE_DAMAGE := 104.0  ## lightning the player buys: a good hit fells everybody but captains and bosses, and warriors around
const SMITE_BOSS := 1.0 / 6.0  ## share of its health a boss loses to a stroke at most, twice that if it is perfect
const SMITE_REACH := 3.0
const SMITE_PRICE := 0.35  ## gold for the first one, per strength of the wave: about half of its loot
const SMITE_LEAST := 5.0
const SMITE_BEAT := 1.1  ## seconds in which the ring closes in on the elf and opens again
const SMITE_PERFECT := 0.16  ## so close to the elf, as a share of the whole way, it does twice the damage
const SMITE_GOOD := 0.42  ## and so close 1.5 times
const SMITE_MORE := 1.5  ## every further one in the same wave costs this many times more
const RAIN_IN := 0.25  ## water per second through the opening of a single trap, see _rain_in()
const GUSH := 0.25  ## seconds from one gush to the next; single drops would dry up at once
const LOOT_GOLD := 2  ## loot points for one gold
const HORN_GOLD := 20.0  ## before the first wave, one gold for this many seconds of calm given up
const HORN_MORE := 0.15  ## every wave adds this share, on top of the growing toughness of the elves

## Kinds of waves: from which wave on, the share of each kind of elf, and what helps against it.
const THEMES := {
	"mixed": {"name": "Raiding party", "first": 1, "mix": {"scout": 0.42, "warrior": 0.34, "druid": 0.12, "dancer": 0.12, "ironclad": 0.14}, "hint": "A bit of everything."},
	"rush": {"name": "Scout rush", "first": 4, "mix": {"scout": 1.0}, "hint": "Many weak elves close together. Rocks, boulders and blasts hit several at once."},
	"shields": {"name": "Shield wall", "first": 4, "mix": {"warrior": 0.85, "scout": 0.15}, "hint": "Tough elves in a row. Boulders, trapdoors and bolts wear them down."},
	"circle": {"name": "Druid circle", "kind": "druid", "mix": {"druid": 0.4, "warrior": 0.4, "scout": 0.2}, "hint": "They heal each other. Burn them in pitch or blow them up together."},
	"dance": {"name": "Blade dance", "kind": "dancer", "mix": {"dancer": 0.75, "scout": 0.25}, "hint": "Fast, and they leap over rocks and trapdoors. In pitch they stick and cannot leap. Bolts and crystal hit them anywhere."},
	"iron": {"name": "Iron column", "kind": "ironclad", "mix": {"ironclad": 0.7, "warrior": 0.3}, "hint": "Only powder, fire, steam, crystal and trapdoors get through the armour."},
	"assault": {"name": "Great assault", "first": 999, "force": 1.5, "mix": {"scout": 0.3, "warrior": 0.3, "druid": 0.12, "dancer": 0.12, "ironclad": 0.16, "captain": 0.25}, "hint": "Much stronger than the waves before. Fill every trap."},
	"last": {"name": "Last assault", "first": 999, "force": 1.8, "mix": {"scout": 0.25, "warrior": 0.3, "druid": 0.12, "dancer": 0.12, "ironclad": 0.2, "captain": 0.3}, "hint": "Everything the elves have. Beat it, and the mountain is yours."},
}
const ASSAULT_EVERY := 5
const BOSS_FIRST := 10  ## wave of the first boss. The next ones lead the great assaults after it
const BOSS_REST := 2  ## at least so many waves without a boss lie between two of them, the king included
const BOSS_BACK := BOSS_REST + 1  ## who gets away at the gate comes again so many waves later, and then stays. All that follow wait as long
const BOSS_AGAIN := 2.0  ## health of the bosses once all of them were beaten
const BOSS_FORCE := 0.8  ## of their other elves
const BOSSES := ["bulwark", "rider", "witch"]  ## in this order. Each drops the plans for the next better pick
const TRAP_NEAR := 14.0  ## cells from a trap within which a boss goes at its own pace, and the king strikes the ground
const BOSS_LEAD := 3.0  ## elsewhere a boss stays so many cells ahead of all who set out after it
const BOSS_HURRY := 1.25  ## times as fast as the quickest of them, if they have come closer
const FLY_HIGH := 3.4  ## cells the eagle flies above the path
const FLY_LOW := 1.2  ## where rock hangs over the path
const FLY_TIME := 8.0
const DIVE_FROM := 0.45  ## from this part of the way on the eagle swoops at the keep whenever it takes off
const DIVE_PACE := 14.0  ## cells per second
const DIVE_HARM := 0.24  ## of what the rider does at the gate, with every swoop
const REST_TIME := 5.0  ## with the way down
const ROOT_REACH := 13.0  ## the witch lets roots grow over traps this far ahead of her
const ROOT_EVERY := 6.0
const ROOT_CAST := 1.4
const HAMMER_FIRST := 6.0  ## seconds until the king strikes the ground for the first time
const HAMMER_EVERY := 12.0
const HAMMER_TIME := 1.5  ## for one blow
const HAMMER_HIT := 0.60  ## share of it until the hammer is down
const HAMMER_WAY := 2.2  ## cells ahead of him
const CRUSH_REACH := 2.6
const QUAKE_REACH := 14.0  ## dwarves this close to the blow run away
const FEAR_TIME := 14.0
const KNEE_WAIT := 1.8  ## from the fall of the king to the first lightning
const KNEE_GAP := 0.5  ## between two strokes. More often would flicker
const KNEE_STROKES := 8  ## about so many are enough for all elves, several fall at once if need be
const KNEE_REST := 1.2  ## after the last one
const KNEE_RISE := 1.8
const KNEE_HP := 0.3  ## share of his health when he is up again
const FURY_SPEED := 2.2  ## times as fast as before: he runs
const FURY_FIRST := 0.2  ## he strikes as soon as he is up, and nothing hurts him before
const FURY_EVERY := 9.0  ## seconds between two blows, each of them costs a trap
const LAST_CALM := 300.0  ## to prepare for the last assault
const HARDER := 1.2  ## times the health and the blows of every elf, without more loot
const FRAIL := 0.85  ## times the health alone, of every elf and boss
const TOUGHER := 1.10  ## health of the elves, per wave
const HARDY := 2.0  ## times the health for the elves of the early waves, without more loot. Bosses have their own
const HARDY_TO := 10  ## the last wave with all of it
const HARDY_GONE := 20  ## it fades until this wave, slowly enough that no wave is weaker than the one before
const MOST_FORCE := 118.0  ## of a wave. Beyond it the elves become tougher, not more
const MENACE_FROM := 16  ## after this wave they also hit harder each time

## The humans of the keep. Every expansion brings another archer and every second one a guard.
const MAX_ARCHERS := 4
const ARCHER_X := [-25.0, -11.0, 3.0, 17.0]  ## gaps in the battlements, from the middle of the keep
const ARCHER_Y := -86.0
const ARCHER_RANGE := 12.0
const ARCHER_TIME := 2.2
const ARROW_DAMAGE := 7.5
const ARROW_SPEED := 20.0
const GUARD_REACH := 7.0  ## guards meet elves this close to the gate
const FRONT := 6.0  ## elves this close to the gate stand in front of the keep
const QUEUE_GAP := 1.15  ## between two elves at the gate, times their size
const DOOR := 2.75  ## way from the gate to the door

const CRUST := 4  ## longest way from a trap through the crust, in cells
const CRIT := 2.0  ## a critical hit does so many times the damage
const BOLT_RANGE := 10.0
const BOLT_DAMAGE := 13.0
const BOLT_SPEED := 26.0
const ROCKS := 5
const ROCK_DAMAGE := 9.0
const ROCK_RELOAD := 5.0
const ROCK_REACH := 16.0  ## cells a rock rolls at most
const ROCK_WAIT := 9.0  ## fires when an elf is this close below the opening
const ROCK_DROP := 4.0  ## needed descent over the last 7 cells of path

const ROCK_START := 3.0  ## speed
const ROCK_FAR := 6.0  ## a place where rocks roll less than this is useless
const ROLL_START := 4.0
const ROLL_FAR := 14.0
const ROLL_DAMAGE := 24.0
const ROLL_RELOAD := 12.0
const ROLL_REACH := 34.0
const ROLL_WAIT := 14.0
const ROLL_DROP := 7.0  ## needed descent over the last 16 cells of path
const PIT_REACH := 0.7  ## a trapdoor takes elves this close to its middle
const PIT_DAMAGE := 40.0
const PIT_OPEN := 4.0  ## seconds a trapdoor stays open
const PIT_ROOM := 4  ## elves that fit in. The others walk across
const PIT_TIME := 3.0  ## to climb out again
const PIT_SLOPE := 0.25  ## steepest path a trapdoor fits into

const PITCH_WAIT := 6.0  ## the spout pours when an elf is this close below it
const PITCH_LONG := 7.0  ## cells of path that one load covers
const PITCH_TIME := 14.0
const PITCH_SLOW := 0.4
const PITCH_STUCK := 0.15  ## the same for light feet: blade dancers stick in it and cannot leap
const PITCH_RELOAD := 16.0
const FIRE_TIME := 6.0
const FIRE_DAMAGE := 5.0  ## per second
const STEAM_WAIT := 2.4  ## the vent opens when an elf is this close
const STEAM_REACH := 3.0
const STEAM_TIME := 3.0
const STEAM_RELOAD := 11.0  ## from one opening to the next
const STEAM_DAMAGE := 9.0  ## per second
const BLAST_WAIT := 1.8
const BLAST_REACH := 3.0
const BLAST_DAMAGE := 45.0
const BLAST_RELOAD := 15.0
const PRISM_RANGE := 12.0
const PRISM_DAMAGE := 9.0  ## per second
const PRISM_TIME := 6.0  ## seconds that one crystal lasts
const HEAL_REACH := 4.0
const HEAL := 3.0  ## per second and druid
const LEAP := 0.7
## Damage that goes through armour.
const CRY := {"bulwark": "cry_bulwark", "rider": "cry_rider", "witch": "laugh_witch"}  ## voices of the bosses
const PIERCING := ["storm", "fire", "blast", "beam", "fall", "steam"]

var world: World
var main: Node
var pts := PackedVector2Array()  ## path in cells, feet position
var dist := PackedFloat32Array()  ## way from the start to each point
var length := 0.0
var beside := {}  ## open cell next to the path -> way
var elves: Array[Elf] = []
var queue: Array = []  ## kinds still to come in this wave
var wave := 0
var theme := "mixed"  ## of the wave on its way
var next_theme := "mixed"
var next_wave: Array = []  ## kinds of the next wave, known in advance
var next_for := 0  ## number of the wave these are for
var last_stand := 0  ## 1: the last assault comes next, 2: it is beaten
var rank := 0  ## how often the finished keep was reinforced
var fate := randi()  ## decides the order of the themes
var timer := FIRST_CALM
var pack_no := 0  ## the pack that is coming out now: number, size, how many are still missing, pause after it
var pack_size := 0
var pack_left := 0
var pack_rest := 0.0
var keep_hp := KEEP_HP
var spawn_t := 0.0
var loot := 0  ## left behind by beaten elves, brought in after the wave
var rocks := []
var bolts := []
var pools := []  ## pitch on the path, each: from (above), to (below), time left, burning
var booms := []
var flames: Particles  ## on burning pitch
var blasts := BlastView.new(self)
var guards: Array[Guard] = []
var archers := []  ## each: reload time and aim
var anim := 0.0
var strike_t := 0.0
var gush_t := 0.0
var bosses := 0  ## beaten so far
var boss_due := BOSS_FIRST  ## wave of the next boss
var last_boss := -BOSS_BACK  ## the last wave that had one
var boss_back := false  ## that boss got away once. This time nobody throws them out
var drops := []  ## plans that a beaten boss leaves: place and age
var smites := 0  ## bought in this wave
var stormed := false  ## the rain has set in


func setup(m: Node, w: World) -> void:
	flames = Particles.new(m)
	add_child(flames)
	add_child(blasts)
	main = m
	world = w
	var gate := world.peak_x - World.KEEP_HALF
	pts.append(Vector2(0.5, world.floor_row[0]))
	for x in range(1, gate + 1):
		var a: int = world.floor_row[x - 1]
		var b: int = world.floor_row[x]
		if a - b > 2:
			pts.append(Vector2(x - 0.35, a))
			pts.append(Vector2(x - 0.35, b))
		elif b - a > 2:  # down the back of a lower peak
			pts.append(Vector2(x + 0.35, a))
			pts.append(Vector2(x + 0.35, b))
		pts.append(Vector2(x + 0.5, b))
	dist.append(0.0)
	for k in range(1, pts.size()):
		dist.append(dist[k - 1] + pts[k].distance_to(pts[k - 1]))
	length = dist[-1]
	var s := 0.0
	while s < length:
		var p := at(s) - Vector2(0, 0.5)
		for side in [0, -1]:
			beside.get_or_add(Vector2i(floori(p.x) + side, floori(p.y)), s)
			beside.get_or_add(Vector2i(floori(p.x) + side, floori(p.y) - 1), s)
		s += 0.25


func _segment(s: float) -> int:
	return clampi(dist.bsearch(s), 1, pts.size() - 1)


func at(s: float) -> Vector2:
	var k := _segment(s)
	return pts[k - 1].lerp(pts[k], clampf((s - dist[k - 1]) / maxf(dist[k] - dist[k - 1], 0.001), 0.0, 1.0))


## A wall the elves climb down.
func leads_down(s: float) -> bool:
	var k := _segment(s)
	return pts[k].y > pts[k - 1].y


func on_wall(s: float) -> bool:
	var k := _segment(s)
	return pts[k].x == pts[k - 1].x


# --- waves

func max_hp() -> float:
	return (KEEP_HP + KEEP_HP_STAGE * (main.keep_level - 1)) * might()


## Reinforced walls: health of the keep, and damage of archers and guards.
func might() -> float:
	return Num.grow(Building.POWER, rank + 1)


static func toughness(n: int) -> float:
	return Num.grow(TOUGHER, n) * maxf(1.0, strength(n) / MOST_FORCE)


static func hardiness(n: int) -> float:
	return lerpf(HARDY, 1.0, clampf(float(n - HARDY_TO) / (HARDY_GONE - HARDY_TO), 0.0, 1.0))


## Factor on the harm that the elves of this wave do.
func menace() -> float:
	return HARDER * Num.grow(TOUGHER, maxi(wave - MENACE_FROM, 0) + 1)


func calm() -> bool:
	return elves.is_empty() and queue.is_empty()


## Snow sets in when the wave before is over and lasts until this one is beaten.
func snowing() -> bool:
	return snows_at(wave + 1 if calm() else wave)


static func snows_at(n: int) -> bool:
	return n >= SNOW_FROM and n % SNOW_EVERY == 0


static func storms_at(n: int) -> bool:
	return n >= STORM_FROM and (n - STORM_FROM) % SNOW_EVERY == 0


## The next wave, or the one on its way, comes with a thunderstorm.
func storm_near() -> bool:
	return storms_at(wave + 1 if calm() else wave)


## The king has been brought to his knees, and the sky has turned on the elves.
func wrath() -> bool:
	return elves.any(func(e: Elf): return e.fury > 0)


func storming() -> bool:
	return wrath() or storm_near() and (not calm() or timer < STORM_LEAD)


func _run_storm(dt: float) -> void:
	if storming() != stormed:
		stormed = not stormed
		strike_t = 3.0
		if stormed and not wrath():
			main.storm_begins()
	if not stormed or not storm_near():
		return
	_rain_in(dt)
	strike_t -= dt
	if strike_t <= 0.0:
		strike_t = randf_range(STRIKE_GAP[0], STRIKE_GAP[1])
		_strike()


## Rain runs in through the openings of the traps. Every further one adds less than the one before.
func _rain_in(dt: float) -> void:
	var open := world.buildings.filter(func(b: Building): return b.built and b.exit_s >= 0.0)
	gush_t -= dt
	var much := 0.0
	if gush_t <= 0.0:
		gush_t += GUSH
		much = RAIN_IN * GUSH / pow(maxf(open.size(), 1.0), 0.33)
	for b: Building in open:
		world.rain_in(Vector2i(b.exit.floor()).clamp(b.rect.position, b.rect.end - Vector2i.ONE), much)


## Lightning strikes an elf under the open sky. Iron draws it.
func _strike() -> void:
	var hat := []
	for e in elves:
		if e.hp > 0.0 and e.pit <= 0.0 and _under_sky(e.s):
			for k in (3 if Elf.KINDS[e.kind].has("armour") else 1):
				hat.append(e)
	if hat.is_empty():
		main.storm.glimmer()
		main.sound.ui("thunder_far")
		return
	_lightning(hat.pick_random(), STRIKE_DAMAGE, STRIKE_REACH)


## Hits this elf with all of it and those around with half. `factor` tells how well the player has aimed.
func _lightning(struck: Elf, damage: float, reach: float, factor := 1.0) -> void:
	var p := spot(struck)
	main.storm.strike((p - Vector2(0, 1.4)) * World.CELL)
	main.sound.at_cell("thunder", p)
	for e in elves:
		var way := spot(e).distance_to(p)
		if e.pit <= 0.0 and (e == struck or way < reach):
			var n := damage * factor * toughness(wave)
			var kind: Dictionary = Elf.KINDS[e.kind]
			if kind.has("boss"):
				n = minf(n, e.max_hp * SMITE_BOSS * factor / kind.get("storm", 1.0))
			n *= 1.0 if e == struck else 0.5
			if _hit(e, n, "storm"):
				e.untold += n


## Gold for the next stroke of lightning. Before a wave it is the price of the first one in it.
func smite_price() -> int:
	var n := wave + 1 if calm() else wave
	return roundi(maxf(SMITE_PRICE * minf(strength(n), MOST_FORCE) * toughness(n), SMITE_LEAST) * pow(SMITE_MORE, 0 if calm() else smites))


## The elf that lightning would strike at this place, in cells.
func smite_target(p: Vector2) -> Elf:
	var best: Elf = null
	var near := SMITE_REACH
	for e in elves:
		var way := (spot(e) - Vector2(0, 0.8)).distance_to(p)
		if e.hp > 0.0 and e.pit <= 0.0 and way < near and _under_sky(e.s):
			best = e
			near = way
	return best


## What keeps the player from striking this elf, or "".
func smite_error(e: Elf) -> String:
	if e == null or not elves.has(e) or e.hp <= 0.0 or e.pit > 0.0 or not _under_sky(e.s):
		return "No elf under the open sky here"
	if e.fury == 1:
		return "He is on his knees, and the sky has other plans"
	if e.rise > 0.0:
		return "The lightning obeys him. Wait until he has struck"
	if shielded(e):
		return "The shield turns it away. Wait until they climb"
	var cost := {"gold": smite_price()}
	return "" if main.can_afford(cost) else "Needs " + main.cost_text(cost)


## How far the ring is open, 1 to 0 and back. It is fastest where it meets the elf, which makes that moment hard to catch.
static func smite_ring(secs: float) -> float:
	return absf(cos(PI * secs / SMITE_BEAT))


static func smite_factor(ring: float) -> float:
	return 2.0 if ring <= SMITE_PERFECT else 1.5 if ring <= SMITE_GOOD else 1.0


## Lightning for gold.
func smite(e: Elf, factor := 1.0) -> void:
	main._pay({"gold": smite_price()})
	smites += 1
	main.impact(spot(e), 0.35 + 0.3 * (factor - 1.0), 60 + int(60.0 * (factor - 1.0)))
	_lightning(e, SMITE_DAMAGE, SMITE_REACH, factor)


func _under_sky(s: float) -> bool:
	var c := Vector2i((at(s) - Vector2(0, 0.5)).floor())
	while c.y >= 0:
		if world.get_c(c.x, c.y) != World.AIR or world.backdrop.has(c):
			return false
		c.y -= 1
	return true


## No elves for a while: the crews of the weapons may do other work.
func quiet() -> bool:
	return calm() and timer > MUSTER


## Special elves come once the keep is worth it to them, or a few waves later anyway.
static func comes(kind: String, n: int, stage: int) -> bool:
	var first: int = Elf.KINDS[kind].get("first", 3 if kind == "warrior" else 1)
	return n >= first and (stage >= Elf.KINDS[kind].get("stage", 1) or n >= first + 4)


static func strength(n: int) -> float:
	return 2.0 + 1.5 * n + 0.36 * n * n


## Kind of the boss of this wave, or "".
func boss_of(n: int) -> String:
	if last_stand == 1 and n >= king_wave():
		return "king"
	return next_boss() if n >= boss_due else ""


## The wave of the king, if he has been called. He keeps his distance from the boss before him, and a boss
## who is announced for an earlier wave or the same one goes first.
func king_wave() -> int:
	var n := maxi(wave + 1, last_boss + BOSS_BACK)
	return boss_due + BOSS_BACK if boss_due > wave and boss_due <= n else n


func next_boss() -> String:
	return BOSSES[bosses % BOSSES.size()]


## The first great assault after wave `n`. They are counted from the wave of the next boss: a boss who gets
## away and comes back later puts off all others as well.
func assault_after(n: int) -> int:
	return n + 1 + posmod(boss_due - n - 1, ASSAULT_EVERY)


func _boss_falls(e: Elf) -> void:
	bosses += 1
	boss_back = false
	boss_due = wave + ASSAULT_EVERY
	if bosses <= BOSSES.size():
		drops.append({"p": spot(e), "t": 0.0})
	main.boss_beaten(e)


## Nobody leaves the gate alive: beat them, or the keep falls. Only a boss does, on the first visit.
func stays(e: Elf) -> bool:
	return boss_back or not BOSSES.has(e.kind)


func _boss_leaves(e: Elf) -> void:
	boss_due = wave + BOSS_BACK
	boss_back = true
	main.boss_away(e)


## "Great assault", with its boss.
static func wave_name(what: String, kinds: Array) -> String:
	for kind: String in Elf.KINDS:
		if Elf.KINDS[kind].has("boss") and kinds.has(kind):
			return "%s with %s" % [THEMES[what]["name"], Elf.a(kind)]
	return THEMES[what]["name"]


static func wave_kinds(n: int, what := "mixed", stage := 4, boss := "") -> Array:
	var mix: Dictionary = THEMES[what]["mix"]
	var kinds := mix.keys().filter(func(k: String): return comes(k, n, stage))
	var sum: float = kinds.reduce(func(a: float, k: String): return a + mix[k], 0.0)
	var force: float = minf(strength(n), MOST_FORCE) * THEMES[what].get("force", 1.0) * (BOSS_FORCE if boss != "" else 1.0)
	var out := []
	for kind: String in kinds:
		var count := maxi(1, roundi(force * mix[kind] / sum / Elf.PRICE[kind]))
		for k in count:
			out.insert((k + 1) * out.size() / (count + 1), kind)
	if boss != "":
		out.insert(out.size() / 2 if boss == "king" else out.size() * 2 / 3, boss)
	return out


func call_last_assault() -> void:
	last_stand = 1
	if calm() and king_wave() == wave + 1:
		timer = LAST_CALM
		_plan_wave()


## Waves that are over.
func beaten() -> int:
	return wave if calm() else wave - 1


func _choose_theme(n: int) -> String:
	if boss_of(n) == "king":
		return "last"
	if n == assault_after(n - 1) or boss_of(n) != "":
		return "assault"
	var may := THEMES.keys().filter(func(k: String):
		return k != theme and (comes(THEMES[k]["kind"], n, main.keep_level) if THEMES[k].has("kind") else n >= THEMES[k]["first"]))
	return may[posmod(hash([fate, n]), may.size())] if not may.is_empty() else "mixed"


## Decides what comes next, so that the player can get ready for it.
func _plan_wave() -> void:
	next_for = wave + 1
	next_theme = _choose_theme(next_for)
	next_wave = wave_kinds(next_for, next_theme, main.keep_level, boss_of(next_for))


## "8 scouts, 3 warriors"
static func crowd_text(kinds: Array) -> String:
	var parts := []
	for kind: String in Elf.KINDS:
		var n := kinds.count(kind)
		if n > 0:
			parts.append("%d %s%s" % [n, Elf.KINDS[kind]["name"].to_lower(), "s" if n > 1 else ""])
	return ", ".join(parts)


## Elf close to this cell, for the info box.
func elf_at(c: Vector2i) -> Elf:
	for e in elves:
		if (spot(e) - Vector2(0, 0.8)).distance_to(Vector2(c) + Vector2(0.5, 0.5)) < 1.1:
			return e
	return null


func start_wave() -> void:
	if next_for != wave + 1:
		_plan_wave()
	wave += 1
	theme = next_theme
	queue = next_wave
	next_wave = []
	spawn_t = 0.0
	pack_left = 0
	if queue.any(func(k: String): return k == "king" or BOSSES.has(k)):
		last_boss = wave
	if queue.has("king"):
		boss_due = maxi(boss_due, wave + BOSS_BACK)
	smites = 0
	for b in world.buildings:
		b.dealt_wave = 0.0
	main.wave_started()


## What the horn pays now. The harder the wave it calls, the more.
func horn_gold() -> int:
	return int(maxf(timer, 0.0) / HORN_GOLD * toughness(wave + 1) * (1.0 + HORN_MORE * wave))


## Calls the next wave early. The time given up is paid in gold.
func sound_horn() -> void:
	if not calm():
		return
	var gold := horn_gold()
	if gold > 0:
		var had: int = main.res["gold"]
		main.add_gain({"gold": gold}, Vector2(world.depot()) * World.CELL)
		main.loot_view.send(main.hud.horn_spots(), main.res["gold"] - had)
	main.sound.ui("horn")
	start_wave()


func hurt_keep(n: float) -> void:
	if keep_hp <= 0.0:
		return
	keep_hp = maxf(keep_hp - n, 0.0)
	if keep_hp <= 0.0:
		main.keep_lost()
	else:
		main.keep_hurt()


func _process(dt: float) -> void:
	anim += dt
	if calm() and next_for != wave + 1:
		_plan_wave()
	_move_guards(dt)
	_run_archers(dt)
	if keep_hp > 0.0:
		if calm():
			timer -= dt
			if timer <= 0.0:
				start_wave()
		else:
			_run_wave(dt)
	_run_storm(dt)
	for b: Building in world.buildings:
		if b.vines:
			b.vines.grown = minf(b.vines.grown + dt / ROOT_CAST, 1.0)
			b.reload = maxf(b.reload - dt, 0.0)
			b.beam_at = null
		elif b.type == "rockfall" and manned(b):
			_load(b, dt)
			if b.reload <= 0.0 and b.ammo >= b.shot() and _elf_below(b, ROCK_WAIT):
				_drop_rocks(b)
		elif b.type == "roller" and manned(b):
			_load(b, dt)
			if b.reload <= 0.0 and b.ammo >= b.shot() and _elf_below(b, ROLL_WAIT):
				_roll(b)
		elif b.type == "trapdoor" and b.built:
			b.reload = maxf(b.reload - dt, 0.0)
			_run_trapdoor(b)
		elif b.type == "spout" and manned(b):
			_load(b, dt)
			if b.reload <= 0.0 and b.ammo >= b.shot() and _elf_below(b, PITCH_WAIT):
				_pour(b)
		elif b.type == "blast" and manned(b):
			_load(b, dt)
			if b.reload <= 0.0 and b.ammo >= b.shot() and elves.any(func(e: Elf): return not e.aloft() and at(e.s).distance_to(at(b.exit_s)) < BLAST_WAIT and not proof(e)):
				_blow_up(b)
		elif b.type == "steam" and b.built:
			_run_steam(b, dt)
		elif b.type == "prism" and b.built:
			_shine(b, dt)
	_run_pitch(dt)
	_move_rocks(dt)
	_move_bolts(dt)
	flames.burn(pools, _fire_spots, dt)
	main.dust.run(dt)
	for p in booms:
		p["t"] += dt
	for p in drops:
		p["t"] += dt
	drops = drops.filter(func(p): return p["t"] < 7.0)
	booms = booms.filter(func(p): return p["t"] < BlastView.LASTS)
	blasts.queue_redraw()
	queue_redraw()


## Where the elves appear: just outside of what can be seen of the mountain so far.
## The more the colony digs, the further down they start.
func start_s() -> float:
	var sight: Rect2 = main.view_area()
	var seen := Rect2(sight.position / World.CELL, sight.size / World.CELL)
	var s := 0.0
	while s < length and not seen.has_point(at(s) - Vector2(0, 0.5)):
		s += 0.25
	for b: Building in world.buildings:
		if b.exit_s >= 0.0:
			s = minf(s, b.exit_s - TRAP_ROOM + HIDDEN)
	return clampf(s - HIDDEN, 0.0, length)


## Seconds from the end of this wave to the next one. In the beginning there is little to do in between.
func calm_after(n: int) -> float:
	var full := CALM + _way_spared()
	return minf(full, full * lerpf(CALM_FIRST / CALM, 1.0, clampf((n - 1.0) / (CALM_FULL - 1.0), 0.0, 1.0)) + CALM_MORE)


## Seconds a scout would need up to where the elves appear. The calm gets them, so that waves
## follow each other no faster while the colony is small.
func _way_spared() -> float:
	var sum := 0.0
	var s := 0.0
	var to := start_s()
	while s < to:
		sum += 0.25 / (Elf.KINDS["scout"]["speed"] * (CLIMB if on_wall(s) else 1.0))
		s += 0.25
	return sum


## The next elves that march together: the slow and tough ones in front. Blade dancers wait for nobody, so they
## only go with each other, and a boss goes alone.
func _form_pack() -> void:
	var most := clampi(PACK[0] + wave / 3, PACK[0], PACK[1])
	var kinds := []
	for kind: String in queue.slice(0, most):
		if Elf.KINDS[kind].has("boss"):
			break
		kinds.append(kind)
	if kinds.is_empty():
		kinds = [queue[0]]
	var rest := queue.slice(kinds.size())
	var quick := kinds.filter(func(k: String): return k == "dancer")
	var others := kinds.filter(func(k: String): return k != "dancer")
	others.sort_custom(func(a: String, b: String): return Elf.KINDS[a]["speed"] < Elf.KINDS[b]["speed"])
	pack_size = quick.size() if not quick.is_empty() else others.size()
	queue = quick + others + rest
	pack_left = pack_size
	pack_no += 1
	pack_rest = maxf(((RUSH_GAP if theme == "rush" else SPAWN_GAP) * pack_size - PACK_GAP * (pack_size - 1)) * PACK_REST, PACK_GAP)


## How fast everybody in a pack walks: nobody runs away from the last one, and who is behind hurries.
## Elves in a pit or in a fight do not count, the others go on without them.
func _march() -> void:
	var last := {}  # pack -> where the front would be if all stood like its last elf
	var slow := {}
	for e in elves:
		if e.pack >= 0 and e.hp > 0.0 and e.pit <= 0.0 and not e.held and e.s < length:
			var front := e.s + e.place * PACK_STEP
			last[e.pack] = minf(last.get(e.pack, INF), front)
			slow[e.pack] = minf(slow.get(e.pack, INF), Elf.KINDS[e.kind]["speed"])
	for e in elves:
		e.stride = Elf.KINDS[e.kind]["speed"] * e.pace
		if last.has(e.pack):
			var ahead: float = e.s + e.place * PACK_STEP - last[e.pack]
			# the whole pack goes a little faster than its slowest would alone, and who is too far ahead waits
			var together: float = slow[e.pack] * PACK_HASTE
			e.stride = together * e.pace * clampf(1.0 - (ahead - PACK_SLACK) * 0.8, 0.35, 1.0)
	_keep_lead(slow)


## Bosses are slow. On a long way up everybody would pass them, and they would reach the traps last and alone.
## So where there are no traps they keep ahead of those who set out after them. Blade dancers wait for nobody.
func _keep_lead(slow: Dictionary) -> void:
	for k in elves.size():
		var boss := elves[k]
		if not Elf.KINDS[boss.kind].has("boss") or boss.fury > 0 or boss.s > length - TRAP_NEAR or trap_near(at(boss.s)):
			continue
		var pace := 0.0
		for e: Elf in elves.slice(k + 1):  # they stand in the order in which they set out
			if e.kind != "dancer" and e.hp > 0.0 and e.pit <= 0.0 and not Elf.KINDS[e.kind].has("boss") and e.s > boss.s - BOSS_LEAD:
				pace = maxf(pace, slow[e.pack] * PACK_HASTE if slow.has(e.pack) else Elf.KINDS[e.kind]["speed"])
		boss.stride = maxf(boss.stride, pace * BOSS_HURRY * boss.pace)


## True if the opening of a trap is close to this place.
func trap_near(p: Vector2) -> bool:
	return world.buildings.any(func(b: Building): return b.built and b.exit_s >= 0.0 and b.exit.distance_to(p) < TRAP_NEAR)


func _run_wave(dt: float) -> void:
	spawn_t -= dt
	if spawn_t <= 0.0 and not queue.is_empty():
		if pack_left <= 0:
			_form_pack()
		pack_left -= 1
		spawn_t = PACK_GAP if pack_left > 0 else pack_rest
		var kind: String = queue.pop_front()
		var elf := Elf.new(kind, toughness(wave) * (BOSS_AGAIN if BOSSES.has(kind) and bosses >= BOSSES.size() else 1.0), HARDER * FRAIL * (1.0 if BOSSES.has(kind) or kind == "king" else hardiness(wave)))
		elf.s = start_s()
		if pack_size > 1:
			elf.pack = pack_no
			elf.place = pack_size - 1 - pack_left
		elves.append(elf)
		if CRY.has(kind):
			main.sound.ui(CRY[kind])
	_march()
	for e in elves:
		e.anim += dt
		e.hurt -= dt
		_tell_damage(e, dt)
		e.leap = maxf(e.leap - dt, 0.0)
		if e.kind == "druid" and e.hp > 0.0 and e.pit <= 0.0:
			_heal_others(e, dt)
		if e.fury == 1:
			_on_knees(e, dt)
			continue
		if e.pit > 0.0:
			e.pit -= dt
			if e.pit <= 0.0:
				e.s += PIT_REACH + 0.2  # out on the far side
			continue
		if Elf.KINDS[e.kind].has("wings"):
			_fly(e, dt)
		elif Elf.KINDS[e.kind].has("roots"):
			_grow_roots(e, dt)
		elif Elf.KINDS[e.kind].has("hammer"):
			_swing(e, dt)
		if e.held or e.resting or e.dive > 0.0 or e.cast > 0.0:
			continue
		if e.s < length:
			e.s = minf(e.s + e.stride * (FURY_SPEED if e.fury == 2 else 1.0) * (CLIMB if on_wall(e.s) and not e.aloft() else 1.0) * _drag(e) * dt, length)
		else:
			hurt_keep(Elf.KINDS[e.kind]["power"] * menace() * dt / SIEGE_TIME)
			if stays(e) and e.siege == 0.0 and BOSSES.has(e.kind):
				main.boss_stays(e)
			if e.siege == 0.0 and CRY.has(e.kind):
				main.sound.at_cell(CRY[e.kind], spot(e))
			e.siege = 0.1 if stays(e) else e.siege + dt
			main.sound.at_cell("siege", at(e.s))
	var left: Array[Elf] = []
	for e in elves:
		if e.kind == "king" and e.hp <= 0.0 and e.fury == 0:
			_to_knees(e)
		if e.hp <= 0.0 or e.siege >= SIEGE_TIME:
			main.dust.dust(spot(e), 1.6 if BOSSES.has(e.kind) else 1.0)
			if BOSSES.has(e.kind):
				if e.hp <= 0.0:
					main.impact(spot(e), 0.7, 170)
					_boss_falls(e)
				else:
					_boss_leaves(e)
			elif e.kind == "king":
				booms.append({"p": spot(e) - Vector2(0, 1.0), "t": 0.0})
				main.storm.strike((spot(e) - Vector2(0, 1.4)) * World.CELL)
				main.sound.at_cell("thunder", spot(e), 1.3)
				main.impact(spot(e), 1.0, 220)
				main.king_beaten()
			if e.hp <= 0.0:
				main.sound.at_cell("puff", at(e.s))
				main.sound.at_cell("boss_dies" if Elf.KINDS[e.kind].has("boss") else "elf_dies", spot(e))
				loot += roundi(Elf.KINDS[e.kind]["loot"] * e.strength)
				main.loot_view.drop(spot(e), e.s, 10 if Elf.KINDS[e.kind].has("boss") else clampi(1 + Elf.KINDS[e.kind]["loot"] / 5, 1, 4))
				_tell_damage(e, 9.0)
		else:
			left.append(e)
	elves = left
	_line_up(dt)
	if calm() and keep_hp > 0.0:
		timer = calm_after(wave)
		var gold := loot / LOOT_GOLD
		loot = 0
		var won := theme == "last" and last_stand == 1
		if won:
			last_stand = 2
		elif boss_of(wave + 1) == "king":
			timer = LAST_CALM + _way_spared()
		_plan_wave()
		main.wave_over(gold)
		if won:
			main.mountain_won()


## They hack at the gate one behind the other, in front the one the guards pick. When it falls, the others
## move up. Only where they stand changes, not how they fight.
func _line_up(dt: float) -> void:
	var room := 0.0
	var before := 0.0  # half the room of the one in front
	for e in elves:
		if e.s < length:
			continue
		var half: float = QUEUE_GAP * Elf.KINDS[e.kind].get("size", 1.0) / 2.0
		if before > 0.0:
			room += before + half
		before = half
		e.back = move_toward(e.back, minf(room, FRONT - 1.0), dt * 2.0)


# --- bosses

## Where the elf is. The eagle takes the shortest way over ledges and dips.
func spot(e: Elf) -> Vector2:
	if e.high <= 0.0:
		return at(e.s - e.back)
	var way := (at(maxf(e.s - 3.0, 0.0)) + at(e.s) + at(minf(e.s + 3.0, length))) / 3.0
	var p := at(e.s).lerp(way, minf(e.high, 1.0)) - Vector2(0, e.high)
	if e.dive <= 0.0:
		return p
	# in a high bow to the towers and back
	var goal := _keep_foot() + Vector2(-2.2, -2.6)
	var top := Vector2(lerpf(p.x, goal.x, 0.55), minf(p.y, goal.y) - 7.0)
	var u := smoothstep(0.0, 1.0, e.dive if e.dive < 1.0 else 2.0 - e.dive)
	return p.lerp(top, u).lerp(top.lerp(goal, u), u)


## Flies for a while, rests for a while, and comes down for good at the gate.
func _fly(e: Elf, dt: float) -> void:
	if e.dive > 0.0:
		_dive(e, dt)
		return
	e.turn_t -= dt
	if e.resting and e.turn_t <= 0.0:
		e.resting = false
		e.turn_t = FLY_TIME
		if e.s > length * DIVE_FROM:
			e.dive = 0.001
			main.sound.at_cell("leap", at(e.s))
			main.sound.at_cell("cry_rider", spot(e))
			main.overlay.add_pop(at(e.s) * World.CELL + Vector2(-40, -70), "It swoops at the keep!", Color(1.0, 0.55, 0.45), 2.0)
	elif not e.resting and e.turn_t <= 0.0 and e.s < length - GUARD_REACH and (e.s > length - TRAP_NEAR or trap_near(at(e.s))) and not on_wall(e.s) and absf(at(e.s + 0.7).y - at(e.s - 0.7).y) < 1.0 and _under_sky(e.s):
		e.resting = true
		e.turn_t = REST_TIME
		main.sound.at_cell("leap", at(e.s))
		main.overlay.add_pop(at(e.s) * World.CELL + Vector2(-20, -70), "It lands!", Color(1.0, 0.85, 0.3), 2.0)
	var goal := FLY_HIGH if _under_sky(e.s) else FLY_LOW
	if e.resting or e.s >= length - 1.5:
		goal = 0.0
	e.high = move_toward(e.high, goal, dt * 4.0)


## To the keep, a blow with the claws, and back to the path. Only bolts, arrows and lightning can stop it.
func _dive(e: Elf, dt: float) -> void:
	e.high = move_toward(e.high, FLY_HIGH, dt * 4.0)
	var before := e.dive
	e.dive += dt * DIVE_PACE / maxf(at(e.s).distance_to(_keep_foot()) + 6.0, 20.0)
	if before < 1.0 and e.dive >= 1.0:
		var harm: float = Elf.KINDS[e.kind]["power"] * DIVE_HARM * menace()
		var p := spot(e)
		main.overlay.add_pop(p * World.CELL + Vector2(-10, -40), "-%s keep" % Num.short(ceilf(harm)), Color(1.0, 0.45, 0.35), 2.5)
		main.sound.at_cell("siege", p, 1.2)
		main.dust.dust(p, 1.4)
		main.spawn_chips(p * World.CELL, World.LIME, 12)
		main.shake = maxf(main.shake, 0.4)
		hurt_keep(harm)
	elif e.dive >= 2.0:
		e.dive = 0.0


func _grow_roots(e: Elf, dt: float) -> void:
	e.cast = maxf(e.cast - dt, 0.0)
	e.turn_t -= dt
	if e.turn_t > 0.0 or e.held:
		return
	var best: Building = null
	for b: Building in world.buildings:
		if b.built and b.vines == null and b.exit_s > e.s - 1.0 and b.exit_s < e.s + ROOT_REACH and (best == null or b.exit_s < best.exit_s):
			best = b
	if best:
		best.overgrow()
		e.cast = ROOT_CAST
		e.turn_t = ROOT_EVERY
		main.sound.at_cell("hatch", at(best.exit_s))
		main.sound.at_cell("laugh_witch", spot(e))
		main.overlay.add_pop(best.exit * World.CELL + Vector2(-24, -24), "Overgrown!", Color(0.92, 0.6, 1.0), 2.5)


## Now and then the king stops and brings his hammer down on the ground. Without a trap close by there is nobody
## to frighten and nothing to destroy, so he walks on.
func _swing(e: Elf, dt: float) -> void:
	if e.cast > 0.0:
		var hit := HAMMER_TIME * (1.0 - HAMMER_HIT)
		var before := e.cast
		e.cast = maxf(e.cast - dt, 0.0)
		if before > hit and e.cast <= hit:
			_quake(e)
		return
	e.turn_t -= dt
	if e.turn_t <= 0.0 and not on_wall(e.s):
		if not trap_near(at(e.s)):
			e.rise = 0.0  # up again and without a blow: from now on he can be hurt
			return
		e.cast = HAMMER_TIME
		e.turn_t = FURY_EVERY if e.fury == 2 else HAMMER_EVERY


## Crushes the elves in front of him, and the mountain trembles.
func _quake(king: Elf) -> void:
	var s := king.s - king.back + HAMMER_WAY
	var p := ground(s) if not on_wall(minf(s, length)) else spot(king) + Vector2(1.5, 0.0)  # at the foot of a wall
	for e in elves:
		if e != king and e.hp > 0.0 and not e.aloft() and spot(e).distance_to(p) < CRUSH_REACH:
			e.hp = 0.0
			main.overlay.add_pop(spot(e) * World.CELL + Vector2(-16, -34), "Crushed!", Color(1.0, 0.7, 0.4), 1.6)
	for k in range(-4, 5):
		main.dust.dust(ground(s + k * 0.8), 1.25, signf(k), 0.05 * absi(k))
	main.quake(p)
	if king.fury == 2:
		king.rise = 0.0  # from now on he can be hurt
		_strike_trap(p)


## The storm obeys him now: lightning destroys the trap closest to the blow.
func _strike_trap(p: Vector2) -> void:
	var best: Building = null
	for b: Building in world.buildings:
		if b.built and b.exit_s >= 0.0 and (best == null or b.exit.distance_to(p) < best.exit.distance_to(p)):
			best = b
	if best:
		main.storm.strike(best.exit * World.CELL)
		main.sound.at_cell("thunder", best.exit)
		booms.append({"p": best.exit, "t": 0.0})
		main.trap_lost(best)


## The first defeat of the king. Nobody follows him any more.
func _to_knees(e: Elf) -> void:
	e.fury = 1
	e.hp = e.max_hp * 0.01
	e.cast = 0.0
	e.turn_t = KNEE_WAIT
	if e.pit > 0.0:
		e.pit = 0.0
		e.s = minf(e.s + PIT_REACH + 0.2, length)
	while on_wall(e.s) and e.s < length:  # on the ledge above
		e.s = minf(e.s + 0.25, length)
	queue = []
	main.king_kneels()


## Lightning fells all other elves. Then he gets up.
func _on_knees(e: Elf, dt: float) -> void:
	e.down += dt
	e.turn_t -= dt
	if e.rise > 0.0:
		e.rise += dt
		e.hp = e.max_hp * lerpf(0.01, KNEE_HP, clampf(e.rise / KNEE_RISE, 0.0, 1.0))
		if e.rise >= KNEE_RISE:
			e.fury = 2
			e.turn_t = FURY_FIRST
			main.king_rises(e)
		return
	if e.turn_t > 0.0:
		return
	var others := elves.filter(func(o: Elf): return o != e and o.hp > 0.0)
	if others.is_empty():
		e.rise = dt
		return
	others.shuffle()
	var left := maxi(KNEE_STROKES - roundi((e.down - KNEE_WAIT) / KNEE_GAP), 1)
	for o: Elf in others.slice(0, ceili(others.size() / float(left))):
		main.storm.strike((spot(o) - Vector2(0, 1.0)) * World.CELL)
		o.hp = 0.0
	main.sound.at_cell("thunder", spot(others[0]))
	e.turn_t = KNEE_GAP if elves.any(func(o: Elf): return o != e and o.hp > 0.0) else KNEE_REST


# --- humans of the keep

func archer_count() -> int:
	return mini(1 + main.keep_level, MAX_ARCHERS)


func guard_count() -> int:
	return 1 + main.keep_level / 2


## Place on the path, or on the level ground between gate and door.
func ground(s: float) -> Vector2:
	return at(s) + Vector2(maxf(s - length, 0.0), 0.0)


func _keep_foot() -> Vector2:
	return Vector2(world.peak_x + 0.5, world.floor_row[world.peak_x])


func _run_archers(dt: float) -> void:
	while archers.size() < archer_count():
		archers.append({"t": randf() * ARCHER_TIME, "aim": 2.6})
	for k in archers.size():
		var a: Dictionary = archers[k]
		a["t"] -= dt
		if elves.is_empty():
			continue
		var from := _keep_foot() + Vector2(ARCHER_X[k], ARCHER_Y - 13.0) / World.CELL
		var best: Elf = null
		for e in elves:
			if e.hp > 0.0 and (best == null or e.s > best.s) and from.distance_to(spot(e)) < ARCHER_RANGE and not proof(e):
				best = e
		if best:
			a["aim"] = (spot(best) - Vector2(0, 0.7) - from).angle()
			if a["t"] <= 0.0:
				a["t"] = ARCHER_TIME * randf_range(0.9, 1.1)
				bolts.append({"p": from, "at": best, "pic": "arrow", "damage": ARROW_DAMAGE * might(), "speed": ARROW_SPEED})
				main.sound.at_cell("arrow", from)


func _move_guards(dt: float) -> void:
	while guards.size() < guard_count():
		var g := Guard.new()
		g.s = length + DOOR
		guards.append(g)
	for e in elves:
		e.held = false
	var taken := {}
	for k in guards.size():
		var g := guards[k]
		g.anim += dt
		g.hurt -= dt
		g.fighting = false
		g.foe = null
		var goal := length + 0.6 + 0.9 * k
		if g.resting:
			goal = length + DOOR
			if g.s >= goal - 0.05:  # as close as they walk
				g.hp = minf(g.hp + Guard.HEAL * dt, Guard.HP)
				g.resting = g.hp < Guard.HP
		else:
			for e in elves:
				if e.hp > 0.0 and e.fury != 1 and not e.aloft() and e.s > length - GUARD_REACH and not taken.has(e) and (g.foe == null or e.s > g.foe.s):
					g.foe = e
			if g.foe:
				taken[g.foe] = true
				goal = g.foe.s + 0.8 + 0.5 * k  # side by side at the gate
				if absf(g.s - g.foe.s) < 1.2 + 0.5 * k:
					_duel(g, dt)
			elif g.hp < Guard.HP and calm():
				g.resting = true
		g.walking = absf(g.s - goal) > 0.05
		if g.walking:
			g.facing = 1 if goal > g.s and not g.fighting else -1
			g.s = move_toward(g.s, goal, Guard.SPEED * dt)
		else:
			g.facing = -1


func _duel(g: Guard, dt: float) -> void:
	g.fighting = true
	g.foe.held = true
	g.hit_t += dt
	if g.hit_t >= Guard.HIT_TIME:
		g.hit_t = 0.0
		_hit(g.foe, Guard.HIT * might())
		main.sound.at_cell("clash", at(g.foe.s))
		g.hurt = 0.2
	g.hp -= Elf.KINDS[g.foe.kind]["power"] * 0.5 * dt * menace() / might()
	if g.hp <= 0.0:
		g.hp = 0.0
		g.resting = true
		g.fighting = false


## Saved games from before the picks had to be won: what the clan can do already counts as won.
## Who has every pick still meets the two new bosses first.
func bosses_from(depth: int) -> void:
	bosses = depth if depth < BOSSES.size() else depth + 1
	boss_due = (wave / ASSAULT_EVERY + 1) * ASSAULT_EVERY
	next_for = 0


## In front of everything: the plans of a beaten boss.
func draw_drops(on: CanvasItem) -> void:
	for p in drops:
		var u: float = p["t"]
		var a := clampf(7.0 - u, 0.0, 1.0)
		var q: Vector2 = p["p"] * World.CELL + Vector2(0, -14.0 - 26.0 * (1.0 - exp(-u * 1.5)) + sin(u * 3.0) * 2.0)
		Art.put_glow(on, q, 46.0 + 4.0 * sin(u * 5.0), Color(1.0, 0.8, 0.4, 0.7 * a))
		Art.put(on, "plan", q, Color(1, 1, 1, a), 1.8)


## Called by the overlay, which draws the keep.
func draw_archers(on: CanvasItem) -> void:
	var foot := _keep_foot() * World.CELL
	for k in archers.size():
		Guard.draw_archer(on, foot + Vector2(ARCHER_X[k], ARCHER_Y), archers[k]["aim"] if not elves.is_empty() else 2.6, anim + k)


## Those at the gate, or the keep would hide them.
func draw_front(on: CanvasItem) -> void:
	for e in elves:
		if (e.dive > 0.0 or _in_front(e.s)):
			_draw_elf(on, e)


func draw_guards(on: CanvasItem) -> void:
	for g in guards:
		if not (g.resting and g.s >= length + DOOR):
			g.draw(on, ground(g.s) * World.CELL)


# --- traps

## The assigned dwarf stands at the weapon and can use it.
func manned(b: Building) -> bool:
	var d := b.worker
	return b.built and d != null and d.cellp == b.work_spot() and d.state in [Dwarf.IDLE, Dwarf.WORK] and d.stunned <= 0.0 and d.afraid <= 0.0 and not d.cold() and not main.flooded(b)


## Hungry dwarves load at half speed.
func _load(b: Building, dt: float) -> void:
	b.reload -= dt * minf(b.worker.effort(1), 1.0)


## Whether this shot is a critical one: the more stars the crew has, the more often.
func _luck(b: Building) -> bool:
	return b != null and b.worker != null and randf() < b.worker.stars() * Dwarf.LUCK


## Way of the path point the trap opens to, or -1. Only the outer crust may lie between.
func trap_exit(r: Rect2i, type := "") -> Dictionary:
	if type == "trapdoor":
		return _hatch_spot(r)
	var best := {"s": -1.0}
	var ways := [Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(1, 0), Vector2i(1, -1)]
	if type not in ["roller", "spout"]:
		ways.append(Vector2i(0, -1))
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			for dir: Vector2i in ways:
				var c := Vector2i(x, y)
				for k in CRUST:
					c += dir
					var t := world.get_c(c.x, c.y)
					if t == World.AIR:
						if k > 0 and beside.has(c) and (best["s"] < 0.0 or k < best["way"]):
							best = {"s": beside[c], "cell": c - dir, "way": k}
						break
					if t != World.MANTLE:
						break
	return best


## Place for a trapdoor in the path right above the chamber.
func _hatch_spot(r: Rect2i) -> Dictionary:
	for x in range(r.position.x, r.end.x):
		var c := Vector2i(x, r.position.y)
		for k in CRUST:
			c.y -= 1
			var t := world.get_c(c.x, c.y)
			if t == World.AIR:
				if k > 0 and beside.has(c):
					# the way at the middle of this cell
					var s: float = beside[c]
					while at(s).x < x + 0.5 and s < length:
						s += 0.05
					if not on_wall(s) and absf(at(s + 0.7).y - at(s - 0.7).y) <= PIT_SLOPE and absf(at(s).y - c.y - 1) < 1.1:
						return {"s": s, "cell": c + Vector2i.DOWN, "way": k}
				break
			if t != World.MANTLE:
				break
	return {"s": -1.0}


func trap_error(type: String, r: Rect2i) -> String:
	var e := trap_exit(r, type)
	if e["s"] < 0.0 and type == "trapdoor":
		return "Must be right below a level part of the path"
	if e["s"] < 0.0:
		return "Must touch the outer crust beside the path"
	if type == "rockfall" and (at(maxf(e["s"] - 7.0, 0.0)).y - at(e["s"]).y < ROCK_DROP or _roll_way(e["s"], false) < ROCK_FAR):
		return "The path below is too flat for falling rock"
	if type == "roller" and (at(maxf(e["s"] - 16.0, 0.0)).y - at(e["s"]).y < ROLL_DROP or _roll_way(e["s"], true) < ROLL_FAR):
		return "Needs a longer slope below it"
	if type == "trapdoor" and world.buildings.any(func(b: Building): return b.type == type and absf(b.exit_s - e["s"]) < 2.0):
		return "Too close to another trapdoor"
	return ""


func set_exit(b: Building) -> void:
	var e := trap_exit(b.rect, b.type)
	if e["s"] >= 0.0:
		b.exit_s = e["s"]
		b.exit = Vector2(e["cell"]) + Vector2(0.5, 0.5)


func _elf_below(b: Building, way: float) -> bool:
	return elves.any(func(e: Elf): return not e.aloft() and e.fury != 1 and e.s < b.exit_s and e.s > b.exit_s - way and not proof(e))


## Opens under the first elf who steps on it. Others follow while it is open, until it is full.
## Who sits in it is held fast, and everything else still hits them.
func _run_trapdoor(b: Building) -> void:
	if b.ammo == 0 and b.reload <= 0.0:
		return
	for e in elves:
		if b.ammo == 0 and b.caught >= PIT_ROOM:
			return
		if e.pit <= 0.0 and e.hp > 0.0 and e.fury != 1 and not e.aloft() and absf(e.s - b.exit_s) < PIT_REACH:
			if _can_leap(e):
				_jump(e)
				continue
			if b.ammo > 0:
				b.ammo = 0
				b.progress = 0.0
				b.reload = PIT_OPEN
				b.caught = 0
				main.sound.at_cell("hatch", at(b.exit_s))
			b.caught += 1
			e.pit = PIT_TIME
			e.s = b.exit_s
			_hit(e, PIT_DAMAGE * b.power(), "fall", b)


## Blade dancers get out of the way, but not with their feet in pitch. Who is in the air already stays there.
func _can_leap(e: Elf) -> bool:
	return Elf.KINDS[e.kind].has("leaps") and (e.leap > 0.0 or not in_pitch(e.s))


func _jump(e: Elf) -> void:
	if e.leap <= 0.0:
		e.leap = LEAP
		main.sound.at_cell("leap", at(e.s))


func _heal_others(d: Elf, dt: float) -> void:
	for e in elves:
		if e != d and e.hp > 0.0 and e.hp < e.max_hp and absf(e.s - d.s) < HEAL_REACH:
			e.hp = minf(e.hp + HEAL * d.strength * dt, e.max_hp)


## Factor on the speed of an elf in pitch.
func _drag(e: Elf) -> float:
	if e.aloft() or not in_pitch(e.s):
		return 1.0
	return PITCH_STUCK if Elf.KINDS[e.kind].has("leaps") else PITCH_SLOW


func in_pitch(s: float) -> bool:
	return pools.any(func(p: Dictionary): return s <= p["from"] and s >= p["to"])


func _pour(b: Building) -> void:
	b.ammo -= b.shot()
	b.reload = PITCH_RELOAD
	main.sound.at_cell("pour", at(b.exit_s))
	var crit := _luck(b)
	pools.append({"from": b.exit_s + 0.6, "to": maxf(b.exit_s - PITCH_LONG, 0.0), "t": PITCH_TIME, "fire": false, "power": b.power() * (CRIT if crit else 1.0), "crit": crit, "by": b})


## Sets the pitch within `reach` cells of this place on fire.
func _light(p: Vector2, reach: float) -> void:
	for q in pools:
		if q["fire"]:
			continue
		var s: float = q["to"]
		while s <= q["from"]:
			if at(s).distance_to(p) < reach:
				q["fire"] = true
				q["t"] = FIRE_TIME
				main.sound.at_cell("ignite", at(s))
				break
			s += 0.5


func _run_pitch(dt: float) -> void:
	for p in pools:
		p["t"] -= dt
		if p["fire"]:
			for e in elves:
				if not e.aloft() and e.s <= p["from"] and e.s >= p["to"]:
					if _burn(e, FIRE_DAMAGE * p.get("power", 1.0) * dt, "fire", p.get("by")) and p.get("crit", false):
						e.crit = true
	pools = pools.filter(func(p): return p["t"] > 0.0)


func _blow_up(b: Building) -> void:
	b.ammo -= b.shot()
	b.reload = BLAST_RELOAD
	var c := at(b.exit_s)
	booms.append({"p": c, "t": 0.0})
	main.sound.at_cell("boom", c)
	main.impact(c, 0.35, 45)
	main.spawn_chips(c * World.CELL + Vector2(0, -8), World.MANTLE, 14)
	for e in elves:
		var way := at(e.s).distance_to(c)
		if way < BLAST_REACH and not e.aloft():
			_hit(e, BLAST_DAMAGE * b.power() * clampf(remap(way, 1.5, BLAST_REACH, 1.0, 0.4), 0.4, 1.0), "blast", b)
	_light(c, BLAST_REACH)


func steaming(b: Building) -> bool:
	return b.type == "steam" and b.reload > STEAM_RELOAD - STEAM_TIME


func _run_steam(b: Building, dt: float) -> void:
	if steaming(b):
		b.reload -= dt
	elif manned(b):
		_load(b, dt)
	if b.reload <= 0.0 and manned(b) and b.ammo >= b.shot() and elves.any(func(e: Elf): return not e.aloft() and at(e.s).distance_to(at(b.exit_s)) < STEAM_WAIT and not proof(e)):
		b.ammo -= b.shot()
		b.reload = STEAM_RELOAD
		b.lucky = _luck(b)
	if steaming(b):
		var c := at(b.exit_s)
		for e in elves:
			if not e.aloft() and at(e.s).distance_to(c) < STEAM_REACH:
				if _burn(e, STEAM_DAMAGE * b.power() * (CRIT if b.lucky else 1.0) * dt, "steam", b) and b.lucky:
					e.crit = true


## The beam stays on the first elf in sight. `reload` counts down the crystal in use.
func _shine(b: Building, dt: float) -> void:
	b.beam_at = target(b, PRISM_RANGE) if not elves.is_empty() and (b.ammo >= b.shot() or b.reload > 0.0) else null
	if b.beam_at == null:
		return
	if b.reload <= 0.0:
		b.ammo -= b.shot()
		b.reload = PRISM_TIME
	b.reload -= dt
	_burn(b.beam_at, PRISM_DAMAGE * b.power() * dt, "beam", b)
	_light(spot(b.beam_at), 1.0)


func _roll(b: Building) -> void:
	b.ammo -= b.shot()
	b.reload = ROLL_RELOAD
	main.sound.at_cell("roll", at(b.exit_s))
	rocks.append({"s": b.exit_s, "from": b.exit_s, "v": ROLL_START, "wait": 0.0, "hits": [], "size": 2.1, "spin": 0.0, "big": true, "power": b.power(), "by": b})


func _drop_rocks(b: Building) -> void:
	b.ammo -= b.shot()
	b.reload = ROCK_RELOAD
	main.sound.at_cell("rocks", at(b.exit_s))
	for k in ROCKS:
		rocks.append({"s": b.exit_s, "from": b.exit_s, "v": ROCK_START, "wait": k * 0.22, "hits": [], "size": randf_range(0.8, 1.15), "spin": randf() * TAU, "power": b.power(), "by": b})


func _roll_speed(v: float, s: float, big: bool, dt: float) -> float:
	var steep := (at(maxf(s - 0.5, 0.0)).y - at(s).y) / 0.5
	return clampf(v + (16.0 * steep - (2.0 if big else 4.0)) * dt, 0.0, 14.0)


## How far a rock gets that starts here. A ledge or a dip in the way stops it.
func _roll_way(from: float, big: bool) -> float:
	var s := from
	var v := ROLL_START if big else ROCK_START
	while v > 0.2 and s > 0.0 and from - s < ROCK_REACH:
		v = _roll_speed(v, s, big, 0.05)
		s -= v * 0.05
	return from - s


func _move_rocks(dt: float) -> void:
	for r in rocks:
		if r["wait"] > 0.0:
			r["wait"] -= dt
			continue
		var big: bool = r.has("big")
		r["v"] = _roll_speed(r["v"], r["s"], big, dt)
		var before: float = r["s"]
		r["s"] -= r["v"] * dt
		r["spin"] -= r["v"] * dt * (1.3 if big else 2.5)
		for e in elves:
			if not e.aloft() and e.s <= before + 0.3 and e.s >= r["s"] - 0.3 and (big or r["hits"].size() < 2) and not r["hits"].has(e):
				if _can_leap(e):
					_jump(e)
					continue
				r["hits"].append(e)
				var through := _hit(e, (ROLL_DAMAGE if big else ROCK_DAMAGE) * r["power"], "", r["by"])
				if big:
					r["v"] *= 0.8 if through else 0.0  # who walks behind the shield is safe
					if not through:
						break
	rocks = rocks.filter(func(r): return r["wait"] > 0.0 or (r["v"] > 0.2 and r["s"] > 0.0 and r["from"] - r["s"] < (ROLL_REACH if r.has("big") else ROCK_REACH) and (r.has("big") or r["hits"].size() < 2)))


## The king on his knee: nothing hurts him, so nobody wastes a shot. At a shield everybody shoots all the same.
func proof(e: Elf) -> bool:
	return e.fury == 1 or e.rise > 0.0


## Whether the great shield of a boss stops what comes from this place on the way. Without one it comes from the keep or the sky.
## Who climbs a wall or out of a trapdoor has no hand free for it, nor who fights a guard or hacks at the gate. The back is always bare.
func shielded(e: Elf, from := INF) -> bool:
	return proof(e) or (Elf.KINDS[e.kind].has("shield") and from > e.s and e.s < length and not e.held and e.pit <= 0.0 and not on_wall(e.s))


## Traps keep count of the health they take. `by` is null for the humans of the keep. False if a shield stops it.
func _burn(e: Elf, n: float, how: String, by: Building = null) -> bool:
	if proof(e) or how != "fire" and shielded(e, by.exit_s if by else INF):  # burning pitch creeps under a shield
		if not proof(e) and e.tell_t <= 0.0:
			e.tell_t = 1.2
			main.overlay.add_pop(at(e.s) * World.CELL + Vector2(-14, -64), "Blocked", Color(0.75, 0.92, 1.0))
			_ward_off(e)
		return false
	n *= Elf.KINDS[e.kind].get(how, 1.0) if how in PIERCING else Elf.KINDS[e.kind].get("armour", 1.0)
	if by:
		var took := clampf(n, 0.0, maxf(e.hp, 0.0))
		by.dealt += took
		by.dealt_wave += took
		if by.worker:
			main.learn(by.worker, took)
		e.untold += n
	e.hp -= n
	e.hurt = 0.25
	return true


## Sparks fly off the shield.
func _ward_off(e: Elf) -> void:
	main.overlay.add_sparks(at(e.s) * World.CELL + Vector2(12, -20), 12, 150.0)


## Shows the damage of the last moments as one number above the elf.
func _tell_damage(e: Elf, dt: float) -> void:
	e.tell_t -= dt
	if e.untold >= 0.5 and e.tell_t <= 0.0:
		e.tell_t = 0.32
		main.show_damage(spot(e) * World.CELL + Vector2(randf_range(-3.0, 3.0), -26.0), e.untold, e.untold / e.max_hp, e.crit)
		e.crit = false
		e.untold = 0.0


func _hit(e: Elf, n: float, how := "", by: Building = null) -> bool:
	if e.fury == 1:
		return false
	var crit := _luck(by)
	if not _burn(e, n * (CRIT if crit else 1.0), how, by):
		main.sound.at_cell("clash", at(e.s))
		main.spawn_chips(at(e.s) * World.CELL + Vector2(12, -18), World.LIME, 5)
		if not proof(e):
			_ward_off(e)
		return false
	if crit:
		e.crit = true
		e.tell_t = 0.0
	main.sound.at_cell("hit", spot(e))
	main.spawn_chips(spot(e) * World.CELL + Vector2(0, -10), World.LIME, 4)
	return true


## The elf closest to the keep that the bolt thrower can see.
func target(b: Building, reach := BOLT_RANGE) -> Elf:
	var eye := at(b.exit_s) - Vector2(0, 1.6)  # in front of the opening, clear of the slope
	var best: Elf = null
	for e in elves:
		if e.hp > 0.0 and (best == null or e.s > best.s) and not proof(e) and _sees(eye, spot(e) - Vector2(0, 1.1), reach):
			best = e
	return best


func _sees(from: Vector2, to: Vector2, reach: float) -> bool:
	var way := from.distance_to(to)
	if way > reach:
		return false
	var step := 0.4
	while step < way - 0.6:
		var p := from.move_toward(to, step)
		if world.is_solid(world.get_c(floori(p.x), floori(p.y))):
			return false
		step += 0.4
	return true


func shoot(b: Building) -> void:
	var e := target(b)
	if e and b.ammo >= b.shot() and b.vines == null:
		b.ammo -= b.shot()
		bolts.append({"p": b.exit, "at": e, "pic": "bolt", "damage": BOLT_DAMAGE * b.power(), "by": b, "speed": BOLT_SPEED})
		main.sound.at_cell("bolt", b.exit)


func _move_bolts(dt: float) -> void:
	var left := []
	for b in bolts:
		var goal := spot(b["at"]) - Vector2(0, 0.7)
		b["dir"] = (goal - b["p"]).angle()
		b["p"] = b["p"].move_toward(goal, b["speed"] * dt)
		if b["p"].distance_to(goal) < 0.05:
			if b["at"].hp > 0.0:
				_hit(b["at"], b["damage"], "", b.get("by"))
		else:
			left.append(b)
	bolts = left


# --- drawing and saving

func _draw() -> void:
	var cs := float(World.CELL)
	for b: Building in world.buildings:
		if b.type == "trapdoor" and b.exit_s >= 0.0:
			draw_hatch(self, b.exit_s, b.reload > 0.0, Color.WHITE if b.built else Color(1, 1, 1, 0.5))
		elif b.exit_s >= 0.0:
			Art.put(self, "embrasure", b.exit * cs, Color.WHITE if b.built else Color(1, 1, 1, 0.5))
		if b.vines:
			draw_set_transform(at(b.exit_s) * cs if b.type == "trapdoor" else b.exit * cs, 0.0, Vector2(1.5, 0.7) if b.type == "trapdoor" else Vector2.ONE)
			Art.put(self, "roots", Vector2.ZERO, Color.WHITE, b.vines.grown)
			draw_set_transform(Vector2.ZERO)
	for p in pools:
		_draw_pitch(p)
	for e in elves:
		if not (e.dive > 0.0 or _in_front(e.s)):
			_draw_elf(self, e)
	for p in pools:
		_draw_fire_light(p)
	for b: Building in world.buildings:
		if b.beam_at and calm():
			b.beam_at = null
		if b.beam_at:
			_draw_beam(b)
		if steaming(b):
			_draw_steam(b)
	for r in rocks:
		if r["wait"] <= 0.0:
			var gone: float = r["from"] - r["s"]
			var p: Vector2 = at(r["s"]) * cs + (Vector2(0, -10.0 - absf(sin(gone * 0.7)) * 2.5) if r.has("big") else Vector2(0, -4.5 - absf(sin(gone * 1.3 + r["size"] * 9.0)) * 5.0))
			draw_set_transform(p, r["spin"], Vector2.ONE * r["size"])
			Art.put(self, "boulder")
	for b in bolts:
		if b.has("dir"):
			draw_set_transform(b["p"] * cs, b["dir"])
			Art.put(self, b["pic"])
	draw_set_transform(Vector2.ZERO)


func _in_front(s: float) -> bool:
	return s > length - FRONT


func _draw_elf(on: CanvasItem, e: Elf) -> void:
	var cs := float(World.CELL)
	var deep := 13.0 * clampf(minf((PIT_TIME - e.pit) * 5.0, e.pit * 2.0), 0.0, 1.0) if e.pit > 0.0 else -15.0 * sin(e.leap / LEAP * PI)
	if e.high > 0.3 and e.dive <= 0.0:  # shadow on the path
		on.draw_set_transform(at(e.s) * cs, 0.0, Vector2(1.0, 0.25))
		on.draw_circle(Vector2.ZERO, 13.0, Color(0.1, 0.06, 0.12, 0.35))
		on.draw_set_transform(Vector2.ZERO)
	e.draw(on, spot(e) * cs + Vector2(0, deep), on_wall(e.s - e.back) or (e.pit > 0.0 and e.pit < 1.0), e.pit <= 0.0 and leads_down(e.s - e.back))


## Lower end of a pool: fresh pitch still runs down.
func _pool_end(p: Dictionary) -> float:
	var age: float = PITCH_TIME - p["t"] if not p["fire"] else 9.0
	return lerpf(p["from"], p["to"], clampf(age / 1.2, 0.05, 1.0))


## Where the flames stand, in pixels.
func _fire_spots(p: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	var s := _pool_end(p)
	while s < p["from"]:
		out.append(at(s) * World.CELL + Vector2(0, -3))
		s += 0.25
	return out


## The flames themselves are particles.
func _draw_fire_light(p: Dictionary) -> void:
	if not p["fire"]:
		return
	var s := _pool_end(p)
	while s < p["from"]:
		var a := 0.24 + 0.06 * sin(anim * 9.0 + s * 2.3)
		Art.put_glow(self, at(s) * World.CELL + Vector2(0, -6), 24.0, Color(1.0, 0.5, 0.15, a * clampf(p["t"], 0.0, 1.0)))
		s += 0.7


## Behind the elves.
func _draw_pitch(p: Dictionary) -> void:
	var cs := float(World.CELL)
	var pts2 := PackedVector2Array()
	var s := _pool_end(p)
	while s < p["from"]:
		pts2.append(at(s) * cs + Vector2(0, -0.5))
		s += 0.35
	if pts2.size() < 2:
		return
	var a := clampf(p["t"], 0.0, 1.0)
	for k in pts2.size() - 1:
		draw_line(pts2[k], pts2[k + 1], Color(0.09, 0.06, 0.10, a), 6.5)
	for k in pts2.size():
		Art.put_dot(self, pts2[k], 3.4 + sin(k * 1.9) * 1.1, Color(0.09, 0.06, 0.10, a))
	for k in range(1, pts2.size(), 3):
		Art.put_dot(self, pts2[k] + Vector2(-1, -2.0), 0.9, Color(0.55, 0.50, 0.66, a * 0.8))


func _draw_beam(b: Building) -> void:
	var from := b.exit * World.CELL
	var to := (spot(b.beam_at) - Vector2(0, 0.8)) * World.CELL
	var w := 1.0 + 0.2 * sin(anim * 31.0)
	draw_line(from, to, Color(0.3, 0.85, 1.0, 0.25), 9.0 * w)
	draw_line(from, to, Color(0.5, 0.95, 1.0, 0.65), 4.0 * w)
	draw_line(from, to, Color(1.0, 1.0, 1.0, 0.95), 1.5)
	for end: Array in [[from, 1.0], [to, 1.25]]:  # bright light over the cut edges of the lines
		var r: float = end[1] * (0.9 + 0.1 * w)
		Art.put_glow(self, end[0], 26.0 * r, Color(0.35, 0.85, 1.0, 0.75))
		Art.put_glow(self, end[0], 14.0 * r, Color(0.75, 1.0, 1.0, 1.0))
		Art.put_glow(self, end[0], 10.0 * r, Color.WHITE)
		Art.put_glow(self, end[0], 7.0 * r, Color.WHITE)


## White clouds that shoot out of the vent and spread over the path.
func _draw_steam(b: Building) -> void:
	var from := b.exit * World.CELL
	var to := (at(b.exit_s) - Vector2(0, 0.9)) * World.CELL
	var ends := clampf((b.reload - STEAM_RELOAD + STEAM_TIME) * 2.0, 0.0, 1.0)
	for k in 12:
		var u := fmod(anim * 1.6 + k / 12.0, 1.0)
		var side := Vector2.from_angle(k * 2.4) * STEAM_REACH * World.CELL * 0.9 * u
		Art.put(self, "smoke", from.lerp(to, minf(u * 2.0, 1.0)) + side, Color(1.35, 1.4, 1.45, 0.9 * (1.0 - u) * ends), 0.7 + 3.0 * u)


## The hatch lies along the path.
func draw_hatch(on: CanvasItem, s: float, open: bool, tint: Color) -> void:
	on.draw_set_transform(at(s) * World.CELL, (at(s + 0.6) - at(s - 0.6)).angle())
	Art.put(on, "hatch_open" if open else "hatch", Vector2.ZERO, tint)
	on.draw_set_transform(Vector2.ZERO)


func to_save() -> Dictionary:
	var wet := pools.map(func(p: Dictionary):
		var q := p.duplicate()
		q["by"] = world.buildings.find(p.get("by"))
		return q)
	return {"bosses": bosses, "boss_due": boss_due, "last_boss": last_boss, "boss_back": boss_back, "smites": smites, "rank": rank, "theme": theme, "next_theme": next_theme, "next_wave": next_wave.duplicate(), "next_for": next_for, "fate": fate, "last_stand": last_stand, "wave": wave, "timer": timer, "keep_hp": keep_hp, "loot": loot, "pack": [pack_no, pack_size, pack_left, pack_rest], "guards": guards.map(func(g: Guard): return [g.s, g.hp, g.resting]), "queue": queue.duplicate(), "pools": wet,
		"elves": elves.map(func(e: Elf): return [e.kind, e.s, e.hp, e.max_hp, e.siege, e.pit, e.high, e.resting, e.turn_t, e.cast, e.fury, e.down, e.rise, e.dive, e.strength, e.pack, e.place])}


func restore(d: Dictionary) -> void:
	for k in ["theme", "next_theme", "next_wave", "next_for", "fate", "last_stand", "rank", "smites", "bosses", "boss_due", "boss_back"]:
		set(k, d.get(k, get(k)))
	if bosses == 0 and not d.has("boss_back"):  # saved when the first boss still came with wave 5
		boss_due = maxi(boss_due, BOSS_FIRST)
		next_for = 0
	last_boss = d.get("last_boss", boss_due - (BOSS_BACK if boss_back else ASSAULT_EVERY) if bosses > 0 or boss_back else -BOSS_BACK)
	wave = d["wave"]
	timer = d["timer"]
	keep_hp = d["keep_hp"]
	queue = d["queue"]
	loot = d["loot"]
	var pack: Array = d.get("pack", [0, 0, 0, 0.0])
	pack_no = pack[0]
	pack_size = pack[1]
	pack_left = pack[2]
	pack_rest = pack[3]
	pools = d.get("pools", [])
	for p: Dictionary in pools:
		var n: int = p.get("by", -1)
		p["by"] = world.buildings[n] if n >= 0 else null
	if last_stand == 1 and queue.is_empty() and d["elves"].is_empty() and next_wave.has("king") != (boss_of(wave + 1) == "king"):
		next_for = 0  # saved before there was a king, or when he came right after another boss: plan it again
	for a: Array in d.get("guards", []):
		var g := Guard.new()
		g.s = a[0]
		g.hp = a[1]
		g.resting = a[2]
		guards.append(g)
	for a: Array in d["elves"]:
		var e := Elf.new(a[0])
		e.s = a[1]
		e.hp = a[2]
		e.max_hp = a[3]
		e.strength = a[14] if a.size() > 14 else e.max_hp / Elf.KINDS[e.kind]["hp"]
		e.siege = a[4]
		e.pit = a[5] if a.size() > 5 else 0.0
		if a.size() > 9:
			e.high = a[6]
			e.resting = a[7]
			e.turn_t = a[8]
			e.cast = a[9]
		if a.size() > 12:
			e.fury = a[10]
			e.down = a[11]
			e.rise = a[12]
		if a.size() > 13:
			e.dive = a[13]
		if a.size() > 16:
			e.pack = a[15]
			e.place = a[16]
		elves.append(e)
