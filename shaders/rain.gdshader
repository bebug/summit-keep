shader_type canvas_item;
render_mode unshaded;
// Rain in front of the open sky. It stops at the ground and never falls inside the mountain.

#include "res://shaders/rock.gdshaderinc"

uniform sampler2D ground : filter_nearest, repeat_disable;  // data texture of the terrain, r = rock type
uniform float strong = 0.0;  // 0 = none, 1 = pouring
uniform float flash = 0.0;  // lightning lights up the drops
varying vec2 at;  // in cells

void vertex() {
	at = VERTEX / 16.0;
}

// One sheet of drops, one streak at most per box of it.
float sheet(vec2 p, float n, vec2 box, float fall, float wide, float px) {
	p.x += p.y * 0.16;  // the wind drives it to the left
	p.y -= TIME * fall;
	p.x += n * 7.3;
	float row = floor(p.x / box.x);
	p.y += h21(vec2(row, n)) * box.y;  // no two columns alike
	vec2 g = vec2(row, floor(p.y / box.y));
	if (h21(g + n * 31.0) > 0.25 + 0.55 * strong) return 0.0;
	vec2 f = vec2(p.x / box.x - row, p.y / box.y - g.y);
	float mid = 0.2 + 0.6 * h21(g + 13.0);
	float w = max(wide, px * 0.7);
	float len = 0.35 + 0.35 * h21(g + 5.0);
	float along = smoothstep(0.0, 0.8, f.y / len) * smoothstep(1.0, 0.92, f.y / len);  // thin tail above, thick below
	return smoothstep(w, w * 0.25, abs(f.x - mid) * box.x) * along * min(wide / w + 0.3, 1.0);
}

void fragment() {
	if (at.x >= 0.0 && at.y >= 0.0 && at.x < grid.x && at.y < grid.y && C(ground, at).r != 0) discard;
	float px = fwidth(at.x);
	float a = sheet(at, 1.0, vec2(0.7, 3.2), 24.0, 0.022, px) * 0.35;
	a = max(a, sheet(at, 2.0, vec2(1.3, 4.6), 31.0, 0.035, px) * 0.5);
	a = max(a, sheet(at, 3.0, vec2(2.6, 6.5), 40.0, 0.055, px) * 0.65);
	COLOR = vec4(mix(vec3(0.70, 0.80, 0.92), vec3(1.0), flash), a * smoothstep(0.0, 0.6, strong));
}
