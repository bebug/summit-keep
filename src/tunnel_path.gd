class_name TunnelPath
extends AStarGrid2D
## Tunnel pathfinding that prefers existing ladders and planks over building new ones.

const BUILD_COST := 8.0
const BLOCK_COST := 60.0  ## a ladder or plank in front of a building: last resort

const WATER_COST := 2000.0  ## any dry way is better

var world_ref: WeakRef


func _compute_cost(from: Vector2i, to: Vector2i) -> float:
	var world: World = world_ref.get_ref()
	var wet := WATER_COST if not world.soaked.is_empty() and world.is_soaked(to) else 0.0
	if not world.step_needs_fit(from, to):
		return 1.0 + wet
	return wet + (BLOCK_COST if world.occupied.has(from) or world.occupied.has(to) else BUILD_COST)
