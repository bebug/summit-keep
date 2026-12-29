class_name Num
extends RefCounted
## Growth of levels without end, and short text for the big numbers that come with it.

const UNITS := ["", "k", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]
const MOST := 1e15  ## no factor grows beyond this, so that amounts still fit into an int


## 950, 1.2k, 34.5M, 120T
static func short(n: float) -> String:
	var k := 0
	var v := absf(n)
	while v >= 999.5 and k < UNITS.size() - 1:
		v /= 1000.0
		k += 1
	if v >= 999.5:
		return "%.1fe%d" % [n / pow(10.0, floorf(log(absf(n)) / log(10.0))), floori(log(absf(n)) / log(10.0))]
	var text := "%d" % roundi(v) if k == 0 or v >= 99.95 else ("%.1f" % v).trim_suffix(".0")
	return ("-" if n < 0.0 else "") + text + UNITS[k]


static func grow(base: float, level: int) -> float:
	return minf(pow(base, level - 1), MOST)


## 4 -> "IV"
static func roman(n: int) -> String:
	var out := ""
	for e in [[1000, "M"], [900, "CM"], [500, "D"], [400, "CD"], [100, "C"], [90, "XC"], [50, "L"], [40, "XL"], [10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while n >= e[0]:
			out += e[1]
			n -= e[0]
	return out


## How many times the goods of level 1 a workplace of this level turns over: 1, 2, 3 ... 8, 11, 15, 20 ...
static func times(level: int) -> int:
	return maxi(level, roundi(grow(1.35, level)))
