shader_type canvas_item;
render_mode unshaded;
// Oil-painted water in the tunnels. Its edge is the painted edge of the rock, its top a smooth line.
// TEXTURE is the data texture of the terrain.

#include "res://shaders/rock.gdshaderinc"

uniform sampler2DArray art : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D light_tex : filter_linear, repeat_disable;
uniform sampler2D fire_tex : filter_linear, repeat_disable;
uniform sampler2D water_tex : filter_nearest, repeat_disable;  // r = filling, g = falling

const int WATER = 10;  // layer
const float WET = 0.012;
const float SHEET = 0.24;  // height of the surface seen from above, in cells
const float DRY = 1000.0;
const int REACH = 8;  // rows the surface is followed

vec2 wet(sampler2D tx, ivec2 c) {
	return texelFetch(tx, clamp(c, ivec2(0), ivec2(grid) - 1), 0).rg;
}

// Height of the water in this column as seen from row r. Follows the water up to its top, or down
// to the next water or ground, so that all rows agree. Rock takes the height of the water above or
// below it, because the painted edge reaches a little into the cells of the rock.
float surface(sampler2D rock, sampler2D tx, int x, int r) {
	bool stone = solid(C(rock, vec2(float(x), float(r)) + 0.5).r);
	if (stone) {
		if (wet(tx, ivec2(x, r - 1)).r > WET) r -= 1;
		else return wet(tx, ivec2(x, r + 1)).r > 0.97 ? float(r) : DRY;
	}
	float here = wet(tx, ivec2(x, r)).r;
	if (here > WET) {
		for (int k = 0; k < REACH; k++) {
			float over = wet(tx, ivec2(x, r - 1)).r;
			if (over <= WET) break;
			here = over;
			r -= 1;
		}
		return float(r + 1) - here;
	}
	for (int k = 0; k < REACH; k++) {
		r += 1;
		if (solid(C(rock, vec2(float(x), float(r)) + 0.5).r)) return float(r);
		here = wet(tx, ivec2(x, r)).r;
		if (here > WET) return float(r + 1) - here;
	}
	return float(r);
}

// Water in this column at row r or right below, -1 for bare rock.
float filling(sampler2D rock, sampler2D tx, int x, int r) {
	vec2 here = wet(tx, ivec2(x, r));
	vec2 under = wet(tx, ivec2(x, r + 1));
	if (solid(C(rock, vec2(float(x), float(r)) + 0.5).r)) {
		float near = max(wet(tx, ivec2(x, r - 1)).r, under.r);
		return near > WET ? near : -1.0;
	}
	return max(max(here.r, under.r), max(here.g, under.g));
}

// Falling water in a cell. Its top bends down from the edge it runs over.
float falling(sampler2D tx, ivec2 c, vec2 p) {
	float g = wet(tx, c).g;
	vec2 over = wet(tx, c - ivec2(0, 1));
	if (g < WET || over.g > WET || over.r > 0.5) return g;
	float x = clamp(p.x - float(c.x), 0.0, 1.0);
	bool from_left = max(wet(tx, c - ivec2(1, 0)).r, wet(tx, c - ivec2(1, 1)).r) > WET;
	float way = from_left ? x : 1.0 - x;
	return g * smoothstep(-0.12, 0.16, p.y - float(c.y) - way * way * 0.9);
}

void fragment() {
	vec2 p = UV * grid;
	vec2 px = dFdx(p);
	vec2 py = dFdy(p);
	ivec2 cp = ivec2(floor(p));
	vec2 any_wet = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) any_wet = max(any_wet, wet(water_tex, cp + ivec2(x, y)));
	}
	if (max(any_wet.x, any_wet.y) < WET) discard;

	// the same outline as the rock
	float dab;
	vec2 w;
	vec2 q = frayed(art, p, px, py, dab, w);
	vec2 g0 = floor(q - 0.5);
	vec2 fq = q - 0.5 - g0;
	float s00 = float(solid(C(TEXTURE, g0 + 0.5).r));
	float s10 = float(solid(C(TEXTURE, g0 + vec2(1.5, 0.5)).r));
	float s01 = float(solid(C(TEXTURE, g0 + vec2(0.5, 1.5)).r));
	float s11 = float(solid(C(TEXTURE, g0 + 1.5).r));
	float sol = mix(mix(s00, s10, fq.x), mix(s01, s11, fq.x), fq.y);
	float room = 1.0 - smoothstep(0.5, 0.5 + max(fwidth(sol), 0.001) * 1.5, sol);

	// top of the water between the two nearest columns
	int x0 = int(floor(p.x - 0.5));
	float fx = p.x - 0.5 - float(x0);
	float a = surface(TEXTURE, water_tex, x0, cp.y);
	float b = surface(TEXTURE, water_tex, x0 + 1, cp.y);
	if (a == DRY) a = b;
	if (b == DRY) b = a;
	float la = filling(TEXTURE, water_tex, x0, cp.y);
	float lb = filling(TEXTURE, water_tex, x0 + 1, cp.y);
	if (la < 0.0) la = lb;
	if (lb < 0.0) lb = la;
	// the water does not climb to dry ground above it
	if (la <= WET && a < b) a = b;
	if (lb <= WET && b < a) b = a;
	float top = mix(a, b, smoothstep(0.0, 1.0, fx));
	float full = max(mix(la, lb, fx), 0.0);
	// 1 over water, 0 half a cell beside it: here the pool ends
	float pool = mix(smoothstep(0.0, 0.06, la), smoothstep(0.0, 0.06, lb), fx);
	float calm = smoothstep(0.0, 0.3, full);  // a thin film has no waves
	top += (sin(p.x * 2.1 + TIME * 1.5) * 0.030 + sin(p.x * 4.9 - TIME * 2.2) * 0.016 + dab * 0.10) * calm;
	float under = p.y - top;  // cells below the surface
	float aa = max(fwidth(p.y), 0.001);
	float body = smoothstep(-aa, aa, under) * smoothstep(0.03, 0.16, pool);
	float back = clamp(-under / SHEET, 0.0, 1.0);
	float sheet = smoothstep(-SHEET * calm - aa * 2.0, -SHEET * calm, under + dab * 0.06) * (1.0 - body) * calm;
	// the far shore is narrower than the near one, with round corners
	float shore = mix(0.24, 0.60, back * back) + dab * 0.12;
	sheet *= smoothstep(shore - 0.03, shore + 0.03, pool);

	// falling water: as wide as it is strong, up to the wall of the shaft
	float f0 = falling(water_tex, ivec2(x0, cp.y), p + w * 0.3);
	float f1 = falling(water_tex, ivec2(x0 + 1, cp.y), p + w * 0.3);
	if (solid(C(TEXTURE, vec2(float(x0), float(cp.y)) + 0.5).r)) f0 = f1 * 0.55;
	if (solid(C(TEXTURE, vec2(float(x0 + 1), float(cp.y)) + 0.5).r)) f1 = f0 * 0.55;
	float strands = vn(vec2(p.x * 7.0, p.y * 0.9 - TIME * 9.0)) - 0.5;
	float pour = mix(f0, f1, fx);
	float fall = smoothstep(0.30, 0.44, pour + strands * 0.26 + dab * 0.12) * (1.0 - body);

	// calm water: two slowly drifting layers of strokes, darker with depth
	vec2 drift = vec2(TIME * 0.22, sin(TIME * 0.5 + p.x * 0.4) * 0.06);
	vec3 calm_a = painted(art, WATER, p * 1.5 + drift, px * 1.5, py * 1.5);
	vec3 calm_b = painted(art, WATER, p * 1.1 - drift * 0.7 + 5.3, px * 1.1, py * 1.1);
	vec3 deep = mix(calm_a, calm_b, 0.45);
	deep *= mix(vec3(1.10, 1.08, 1.02), vec3(0.74, 0.78, 0.90), smoothstep(0.0, 2.6, under));
	float shine = smoothstep(0.17, 0.02, under + dab * 0.20 - 0.02) * calm;
	deep = mix(deep, vec3(0.80, 0.95, 0.92), shine * 0.70);
	vec3 above = mix(calm_b, vec3(0.62, 0.86, 0.88), 0.42);
	// falling water: long strokes, light where it breaks up
	vec2 run = vec2(p.y * 0.55 - TIME * 5.0, p.x * 2.0);
	vec3 rush = painted(art, WATER, run, vec2(px.y * 0.55, px.x * 2.0), vec2(py.y * 0.55, py.x * 2.0));
	rush = mix(rush * 1.15, vec3(0.86, 0.96, 0.96), 0.22 + 0.45 * smoothstep(0.05, 0.4, strands));
	// foam where it lands
	float above_g = max(pour, mix(wet(water_tex, ivec2(x0, cp.y - 1)).g, wet(water_tex, ivec2(x0 + 1, cp.y - 1)).g, fx));
	float foam = smoothstep(0.5, 0.0, abs(under - 0.08)) * smoothstep(0.25, 0.7, above_g);
	foam *= smoothstep(0.30, 0.62, vn(p * vec2(5.0, 7.0) + vec2(sin(TIME * 3.0), -TIME * 2.5)) + dab * 0.4 + 0.1);

	vec3 col = deep;
	float alpha = body * mix(0.74, 0.88, smoothstep(0.0, 2.0, under));
	col = mix(col, above, sheet);
	alpha = max(alpha, sheet * 0.62);
	col = mix(col, rush, fall);
	alpha = max(alpha, fall * 0.80);
	col = mix(col, vec3(0.92, 0.98, 0.96), foam * 0.85);
	alpha = max(alpha, foam * 0.9* step(0.1, pool));

	float lit = texture(light_tex, q / grid).r;
	float fire = texture(fire_tex, q / grid).r;
	col *= mix(vec3(0.58, 0.60, 0.76), vec3(1.16, 1.08, 0.96), lit);
	col += col * vec3(0.55, 0.26, 0.04) * fire;
	// the shore lies in the shadow of the rock
	col *= 1.0 - 0.45 * smoothstep(0.12, 0.5, sol);
	COLOR = vec4(col, alpha * room);
}
