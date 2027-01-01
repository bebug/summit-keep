class_name SmokeView
extends Node2D
## Smoke of a gas blast in the tunnels. It spreads from the blast, hangs there and clears from the edge inwards.

const SPREADS := 0.07  ## seconds from one cell to the next
const CLEARS := 3.0  ## seconds it takes to get thin
const TINTS := [Color(0.60, 0.55, 0.52), Color(0.74, 0.70, 0.64), Color(0.50, 0.46, 0.46)]

var main: Node
var drawn := false


func _process(_dt: float) -> void:
	if drawn or not main.smokes.is_empty():
		queue_redraw()


func _draw() -> void:
	drawn = false
	var cs := float(World.CELL)
	for s: Dictionary in main.smokes:
		if not s["blown"]:
			continue
		var gone: float = World.SMOKE_TIME - s["t"]
		for i: int in s["cells"]:
			var far: float = s["cells"][i]
			var thick := clampf((gone - far * SPREADS) * 2.5, 0.0, 1.0) * clampf((s["t"] + 1.0 - far * 0.12) / CLEARS, 0.0, 1.0)
			if thick <= 0.0:
				continue
			drawn = true
			var own := fposmod(i * 0.618, 1.0)
			var sway := Vector2(sin(gone * 0.8 + own * 40.0) * 4.0, cos(gone * 0.6 + own * 60.0) * 2.5)
			var at := Vector2((i % World.W + 0.5) * cs, (i / World.W + 0.5) * cs) + sway
			var tint: Color = TINTS[int(own * 30.0) % 3]
			Art.put_glow(self, at, 19.0 + 7.0 * own, Color(tint, 0.95 * thick))
			if own < 0.4:  # a few curls in it
				Art.put(self, "smoke", at, Color(tint.lightened(0.12), 0.24 * thick), 1.6 + 2.4 * own + 0.05 * gone)
