shader_type canvas_item;
render_mode unshaded;
// Falling snow in front of the open sky. It stops at the ground and never falls inside the mountain.

#include "res://shaders/rock.gdshaderinc"

uniform sampler2D ground : filter_nearest, repeat_disable;  // data texture of the terrain, r = rock type
uniform float cover = 0.0;  // 0 = none, 1 = thick
varying vec2 at;  // in cells

void vertex() {
	at = VERTEX / 16.0;
}

// One sheet of flakes, one flake at most per square of it.
float sheet(vec2 p, float n, float square, float fall, float size, float px) {
	p.x += sin(TIME * 0.35 + n * 2.0 + p.y * 0.12) * 0.7 + TIME * (0.35 + n * 0.12);
	p.y -= TIME * fall;
	p /= square;
	vec2 g = floor(p);
	vec2 seed = g + n * 37.0;
	if (h21(seed + 0.5) > 0.35 + 0.45 * cover) return 0.0;
	vec2 mid = vec2(0.25) + 0.5 * vec2(h21(seed + 11.0), h21(seed + 23.0));
	mid.x += 0.12 * sin(TIME * 1.3 + h21(seed) * 6.28);
	float r = size * (0.6 + 0.7 * h21(seed + 5.0));
	float shown = max(r, px * 0.9);  // never thinner than the screen can show
	float d = length((fract(p) - mid) * square * vec2(1.0, 0.86));
	return smoothstep(shown + px * 0.5, shown * 0.35, d) * min(r * r / (shown * shown) + 0.25, 1.0);
}

void fragment() {
	if (at.x >= 0.0 && at.y >= 0.0 && at.x < grid.x && at.y < grid.y && C(ground, at).r != 0) discard;
	float px = fwidth(at.x);
	float a = sheet(at, 1.0, 1.1, 1.6, 0.045, px) * 0.6;
	a = max(a, sheet(at, 2.0, 1.9, 2.3, 0.085, px) * 0.8);
	a = max(a, sheet(at, 3.0, 3.4, 3.2, 0.14, px) * 0.95);
	COLOR = vec4(0.97, 0.98, 1.0, a * smoothstep(0.0, 0.5, cover));
}
