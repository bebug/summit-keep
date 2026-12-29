shader_type canvas_item;
render_mode unshaded;
// Oil-painted terrain: painted tiles per rock type, soft light on the edges, lamp light.
// Data texture: r = rock type, g = ore, b = dig mark + 2 * sign of a pocket, a = seen.

#include "res://shaders/rock.gdshaderinc"

uniform float px_per_cell = 16.0;
uniform sampler2DArray art : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D light_tex : filter_linear, repeat_disable;
uniform sampler2D fire_tex : filter_linear, repeat_disable;
uniform vec2 cam = vec2(120.0, 20.0);  // middle of the screen, in cells

uniform float storm = 0.0;  // 1 = thunderstorm, the outside lies in the dark
uniform float flash = 0.0;  // light of a stroke of lightning
uniform float snow = 0.0;  // 0 = green grass, 1 = everything white

const float DEPTH = 0.045;  // how much slower the back wall of a tunnel moves
const float DEPTH_MAX = 0.75;  // cells of floor or side wall that can be seen at most

// Where the line of sight through p meets the back wall. Seen a little from above.
vec2 sunk(vec2 p) {
	vec2 v = (p - cam) * DEPTH + vec2(0.0, 0.34);
	return p + v / (1.0 + length(v) / DEPTH_MAX);
}

// Open sky at this point, with the same smooth outline as the rock.
bool sky_at(sampler2D tx, vec2 c) {
	vec2 g = floor(c - 0.5);
	vec2 f = c - 0.5 - g;
	vec4 a = vec4(float(C(tx, g + 0.5).r == 0), float(C(tx, g + vec2(1.5, 0.5)).r == 0), float(C(tx, g + vec2(0.5, 1.5)).r == 0), float(C(tx, g + 1.5).r == 0));
	return mix(mix(a.x, a.y, f.x), mix(a.z, a.w, f.x), f.y) > 0.5;
}

const int GRASS = 8;
const int ORE = 9;
const vec3 VEIN[8] = { vec3(0.0), vec3(0.10, 0.09, 0.13), vec3(0.62, 0.27, 0.13), vec3(0.95, 0.66, 0.16), vec3(0.22, 0.68, 0.80), vec3(0.56, 0.78, 0.12), vec3(0.10, 0.50, 0.36), vec3(0.42, 0.36, 0.58) };

// Lumps of one ore cell, mirrored at random.
vec4 lumps(sampler2DArray tx, int kind, vec2 q, vec2 dx, vec2 dy) {
	vec2 cp = floor(q);
	vec2 f = q - cp;
	if (h21(cp + 3.0) > 0.5) f.x = 1.0 - f.x;
	if (h21(cp + 5.0) > 0.5 && kind != 4) f.y = 1.0 - f.y;
	int own = kind;
	if (kind == 5 || kind == 6) kind = 3;  // painted like gold: sulphur pale and greenish, copper ore malachite
	if (kind == 7) kind = 2;  // painted like iron ore: wolfram ore, violet and shiny
	vec2 quarter = vec2(float((kind - 1) % 2), float((kind - 1) / 2));
	vec4 c = textureGrad(tx, vec3((quarter + clamp(f, 0.01, 0.99)) * 0.5, float(ORE)), dx * 0.5, dy * 0.5);
	if (own == 5) c.rgb = vec3(0.80, 1.06, 0.26) * dot(c.rgb, vec3(0.4, 0.5, 0.1)) * 1.1;
	if (own == 6) c.rgb = vec3(0.10, 0.88, 0.62) * pow(dot(c.rgb, vec3(0.4, 0.5, 0.1)), 1.3) * 1.15;
	if (own == 7) c.rgb = vec3(0.62, 0.48, 1.0) * dot(c.rgb, vec3(0.5, 0.6, 0.2)) * 1.25;
	return c;
}

void fragment() {
	vec3 umber = vec3(0.13, 0.08, 0.11);
	vec2 p = UV * grid;
	vec2 px = dFdx(p);
	vec2 py = dFdy(p);
	float dab;
	vec2 w;
	vec2 q = frayed(art, p, px, py, dab, w);
	// bilinear solidity over the 4 nearest cell centres -> smooth outlines instead of stairs
	vec2 g0 = floor(q - 0.5);
	vec2 fq = q - 0.5 - g0;
	ivec4 c00 = C(TEXTURE, g0 + 0.5);
	ivec4 c10 = C(TEXTURE, g0 + vec2(1.5, 0.5));
	ivec4 c01 = C(TEXTURE, g0 + vec2(0.5, 1.5));
	ivec4 c11 = C(TEXTURE, g0 + 1.5);
	float s00 = solid(c00.r) ? 1.0 : 0.0;
	float s10 = solid(c10.r) ? 1.0 : 0.0;
	float s01 = solid(c01.r) ? 1.0 : 0.0;
	float s11 = solid(c11.r) ? 1.0 : 0.0;
	float sol = mix(mix(s00, s10, fq.x), mix(s01, s11, fq.x), fq.y);
	bool so = sol > 0.5;
	// pick the rock type with the largest bilinear weight on our side -> smooth layer borders
	vec2 q2 = p + w * 1.1 + dab * 0.5 - 0.5;
	vec2 g2 = floor(q2);
	vec2 f2 = q2 - g2;
	ivec4 cs[4] = { C(TEXTURE, g2 + 0.5), C(TEXTURE, g2 + vec2(1.5, 0.5)), C(TEXTURE, g2 + vec2(0.5, 1.5)), C(TEXTURE, g2 + 1.5) };
	float wt[4] = { (1.0 - f2.x) * (1.0 - f2.y), f2.x * (1.0 - f2.y), (1.0 - f2.x) * f2.y, f2.x * f2.y };
	ivec4 c = C(TEXTURE, q);
	float best = -1.0;
	for (int i = 0; i < 4; i++) {
		if (solid(cs[i].r) != so) continue;
		float sum = 0.0;
		for (int j = 0; j < 4; j++) {
			if (cs[j].r == cs[i].r) sum += wt[j];
		}
		sum += wt[i] * 0.01;
		if (sum > best) { best = sum; c = cs[i]; }
	}
	if (best < 0.0) {
		ivec4 cq[4] = { c00, c10, c01, c11 };
		for (int i = 0; i < 4; i++) {
			if (solid(cq[i].r) == so) { c = cq[i]; break; }
		}
	}
	int t = c.r;
	float fogv = 1.0 - mix(mix(float(c00.a > 0), float(c10.a > 0), fq.x), mix(float(c01.a > 0), float(c11.a > 0), fq.x), fq.y);
	fogv = smoothstep(0.35, 0.65, fogv + (fbm(p * 2.0) - 0.5) * 0.4);
	bool seen = fogv < 0.5;
	float fw = max(fwidth(sol), 1e-5);
	float edge_a = 1.0 - smoothstep(0.4, 1.5, abs(sol - 0.5) / fw);
	// which way the nearest outline faces: 1 = towards the light (upper left), -1 = away
	vec2 slope = vec2(mix(s10 - s00, s11 - s01, fq.y), mix(s01 - s00, s11 - s10, fq.x));
	float facing = dot(slope / max(length(slope), 0.001), normalize(vec2(0.5, 0.85)));
	float wash = 0.86 + 0.28 * fbm(p * 0.13);  // hides the repetition of the tiles
	// lamp light, one value per cell, with a slow flicker
	float lit = texture(light_tex, q / grid).r;
	lit *= 0.94 + 0.06 * sin(TIME * 5.0 + vn(p * 0.15) * 20.0);
	float fire = texture(fire_tex, q / grid).r * (0.86 + 0.14 * sin(TIME * 9.0 + sin(TIME * 5.3 + p.x * 0.2) * 2.0));
	vec4 col = vec4(0.0);
	// cave wall against open sky: decide by bilinear weight for a smooth outline
	vec4 bil = vec4((1.0 - fq.x) * (1.0 - fq.y), fq.x * (1.0 - fq.y), (1.0 - fq.x) * fq.y, fq.x * fq.y);
	vec4 bw = bil * vec4(float(c00.r == 8), float(c10.r == 8), float(c01.r == 8), float(c11.r == 8));
	float w_wall = dot(bw, vec4(1.0));
	float w_sky = dot(bil, vec4(float(c00.r == 0), float(c10.r == 0), float(c01.r == 0), float(c11.r == 0)));
	if (!so && w_wall + w_sky > 0.0 && w_wall > 0.0) t = w_wall > w_sky ? 8 : 0;
	if (t == 8) {
		// rock wall behind the cave path, darker towards the middle of the cave
		float dark = dot(bw, vec4(ivec4(c00.g, c10.g, c01.g, c11.g))) / 255.0 / max(w_wall, 0.01);
		vec3 stone = painted(art, 7, p, px, py) * wash;
		vec3 base = stone * mix(vec3(0.92, 0.88, 0.95), vec3(0.22, 0.20, 0.34), dark);
		float ao = 0.0;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785;
			if (solid(C(TEXTURE, q + vec2(cos(a), sin(a)) * 0.8).r)) ao += 0.125;
		}
		base *= 1.0 - ao * 0.55;
		// stalactites and stalagmites
		float sx = p.x * 1.4;
		float tip = 1.0 - abs(fract(sx) - 0.5) * 2.0;
		float r1 = h21(vec2(floor(sx), 5.0));
		float r2 = h21(vec2(floor(sx), 9.0));
		float down = tip * step(0.35, r1) * (0.5 + 1.5 * r1);
		float up = tip * step(0.6, r2) * 0.8 * r2;
		if (solid(C(TEXTURE, q - vec2(0.0, down)).r) || solid(C(TEXTURE, q + vec2(0.0, up)).r)) {
			bool inner = solid(C(TEXTURE, q - vec2(0.0, max(down - 0.16, 0.0))).r) || solid(C(TEXTURE, q + vec2(0.0, max(up - 0.16, 0.0))).r);
			vec3 spike = stone * mix(vec3(1.15, 1.08, 1.0), vec3(0.52, 0.46, 0.62), dark) * (1.25 - 0.6 * fract(sx));
			base = inner ? spike : umber * 1.6;
		}
		base = mix(umber, base, smoothstep(0.0, 0.22, w_wall - w_sky));
		col = vec4(base, 1.0);
	} else if (t == 7) {
		// hewn back wall, sunk behind the rock around it
		vec2 deep = sunk(p);
		vec3 base = painted(art, 6, deep, px, py) * wash * 0.78;
		// uncovered vein: a band of ore in the wall with lumps sticking out
		ivec4 vc = C(TEXTURE, q);
		ivec4 around[4] = { c00, c10, c01, c11 };
		float w_vein = 0.0;
		int kind = 0;
		for (int i = 0; i < 4; i++) {
			if (around[i].r == 7 && around[i].g > 0) { w_vein += bil[i]; kind = around[i].g; }
		}
		if (kind > 0) {
			float streak = smoothstep(0.35, 0.6, fbm(vec2(p.x * 0.7 + p.y * 0.9, p.y * 2.6 - p.x * 1.2)) + dab * 0.5);
			float band = smoothstep(0.42, 0.56, w_vein + dab * 0.3);
			base = mix(base, VEIN[kind] * (0.55 + dot(base, vec3(0.8))), band * (0.35 + 0.5 * streak));
			if (vc.r == 7 && vc.g > 0) {
				vec4 lump = lumps(art, vc.g, q, px, py);
				float glint = vc.g == 3 || vc.g == 4 ? 1.1 + 0.18 * sin(TIME * 2.2 + floor(q.x) * 1.7 + floor(q.y)) : 1.0;
				base = mix(base, base * 0.5, smoothstep(0.0, 0.6, lump.a));
				base = mix(base, lump.rgb * glint, lump.a);
			}
		}
		// floor, ceiling and sides of the tunnel between its mouth and the back wall
		vec2 qd = deep + w * 0.36 + dab * 0.16;
		vec2 gd = floor(qd - 0.5);
		vec2 fd = qd - 0.5 - gd;
		float d00 = float(solid(C(TEXTURE, gd + 0.5).r));
		float d10 = float(solid(C(TEXTURE, gd + vec2(1.5, 0.5)).r));
		float d01 = float(solid(C(TEXTURE, gd + vec2(0.5, 1.5)).r));
		float d11 = float(solid(C(TEXTURE, gd + 1.5).r));
		float sol_d = mix(mix(d00, d10, fd.x), mix(d01, d11, fd.x), fd.y);
		vec2 slope_d = vec2(mix(d10 - d00, d11 - d01, fd.y), mix(d01 - d00, d11 - d10, fd.x));
		slope_d /= max(length(slope_d), 0.001);
		float side = smoothstep(0.47, 0.53, sol_d);
		// the back wall is darkest in the corners
		base *= 1.0 - 0.62 * smoothstep(0.0, 0.5, sol_d) * (1.0 - side);
		if (side > 0.0) {
			float front = smoothstep(0.0, 0.5, sol);
			float up = max(slope_d.y, 0.0);  // 1 = floor
			vec3 cut = painted(art, 6, p * 1.3 + 5.0, px * 1.3, py * 1.3) * wash;
			cut *= mix(0.42, 1.35, up) * (0.72 + 0.4 * front);
			base = mix(base, cut, side);
		}
		base *= mix(vec3(0.50, 0.46, 0.66), vec3(2.0, 1.55, 1.05), lit);
		base += base * vec3(0.62, 0.34, 0.08) * fire;
		col = vec4(base, 1.0);
	} else if (so) {
		vec3 base = painted(art, t - 1, p, px, py) * wash;
		float gleam = 1.0;
		if (t == 1) {
			// hoar frost on the moss
			float moss = smoothstep(0.0, 0.10, base.g - max(base.r, base.b * 1.05)) * snow;
			base = mix(base, dot(base, vec3(0.35, 0.5, 0.15)) * vec3(1.22, 1.32, 1.52), moss * 0.85);
			float gl = 0.30 + 0.38 * vn(vec2(p.x * 6.0, 0.0)) + dab * 0.3;
			if (sky_at(TEXTURE, q - vec2(0.0, gl))) {
				float top = float(sky_at(TEXTURE, q - vec2(0.0, gl * 0.45)));
				gleam = 0.2;
				base = painted(art, GRASS, p, px, py) * mix(vec3(0.62, 0.68, 0.72), vec3(1.02, 1.0, 0.92), top);
				if (snow > 0.0) {
					// it stays lying in patches first, on the lit upper side of the turf before the rest
					float lies = smoothstep(0.0, 0.25, snow * 1.5 - 0.25 - fbm(p * 0.9) * 0.75 - (1.0 - top) * 0.22);
					float blade = dot(base, vec3(0.35, 0.5, 0.15));
					vec3 white = mix(vec3(0.52, 0.60, 0.80), vec3(0.98, 0.99, 1.0), clamp(0.25 + blade * 1.0 + top * 0.45, 0.0, 1.0));
					base = mix(base, white, lies);
				}
			} else if (sky_at(TEXTURE, q - vec2(0.0, gl + 0.22))) {
				base *= vec3(0.72, 0.70, 0.80);  // shadow under the turf
			}
		}
		int hint = c.b >> 1;
		if (seen && hint == 1) {
			// damp rock with drops running down
			float run = smoothstep(0.62, 0.9, vn(vec2(p.x * 5.0, p.y * 1.1 - TIME * 0.7)));
			base = base * vec3(0.42, 0.62, 0.86) + run * vec3(0.16, 0.30, 0.38);
		} else if (seen && hint == 2) {
			// yellow-green haze from the cracks
			float haze = smoothstep(0.35, 0.8, vn(p * 1.5 + vec2(TIME * 0.2, TIME * 0.45)));
			base = mix(base * vec3(0.88, 0.94, 0.66), vec3(0.50, 0.58, 0.24), 0.08 + 0.40 * haze);
		} else if (seen && hint == 3) {
			// dressed stones
			vec2 br = vec2(p.x + 0.5 * mod(floor(p.y * 2.0), 2.0), p.y * 2.0) + dab * 0.22 + w * 0.10;
			vec2 joint = min(fract(br), 1.0 - fract(br)) * vec2(1.0, 0.5);
			base = mix(base, vec3(dot(base, vec3(0.36))) * vec3(1.12, 1.06, 0.96), 0.55);
			base *= mix(0.60, 1.06, smoothstep(0.02, 0.12, min(joint.x, joint.y)));
		}
		if (seen && c.g > 0) {
			vec2 cp = floor(q);
			vec4 lump = lumps(art, c.g, q, px, py);
			base = mix(base, base * 0.55, smoothstep(0.0, 0.6, lump.a));
			base = mix(base, lump.rgb * (c.g >= 3 ? 1.12 + 0.12 * sin(TIME * 2.5 + cp.x * 1.7) : 1.0), lump.a);
		}
		// light catches the upper edges, the undersides fall into cool shadow
		float rim = smoothstep(0.98, 0.52, sol);
		base += base * vec3(0.55, 0.45, 0.25) * rim * gleam * max(facing, 0.0);
		base *= mix(vec3(1.0), vec3(0.50, 0.46, 0.66), rim * max(-facing, 0.0));
		if (t == 1) base *= mix(vec3(1.0), vec3(0.62, 0.68, 0.82), storm) * (1.0 + 0.7 * flash);
		if (t != 1) {
			float lum = dot(base, vec3(0.33));
			base = mix(base, mix(vec3(lum), base, 0.45) * vec3(0.42, 0.37, 0.52), fogv);
			base *= mix(vec3(0.86, 0.84, 0.94), vec3(1.35, 1.18, 0.92), lit * (1.0 - fogv));
			base += base * vec3(0.42, 0.22, 0.04) * fire * (1.0 - fogv);
			// edges that face a lamp or a fire
			vec2 e = vec2(1.2, 0.0);
			vec2 to = vec2(texture(light_tex, (q + e.xy) / grid).r + texture(fire_tex, (q + e.xy) / grid).r - texture(light_tex, (q - e.xy) / grid).r - texture(fire_tex, (q - e.xy) / grid).r,
				texture(light_tex, (q + e.yx) / grid).r + texture(fire_tex, (q + e.yx) / grid).r - texture(light_tex, (q - e.yx) / grid).r - texture(fire_tex, (q - e.yx) / grid).r);
			float hit = max(dot(-slope / max(length(slope), 0.001), to / max(length(to), 0.05)), 0.0);
			base += base * vec3(0.75, 0.50, 0.22) * rim * hit * clamp(lit + fire, 0.0, 1.0) * (1.0 - fogv);
		}
		if ((c.b & 1) == 1) {
			float st = smoothstep(0.35, 0.65, abs(fract((p.x - p.y) * 1.0 - TIME * 0.3 + dab * 0.8) - 0.5) * 2.0);
			base = mix(base, vec3(1.0, 0.74, 0.25), 0.16 + 0.34 * st);
		}
		col = vec4(base, 1.0);
	}
	// dark, thin paint in the outlines instead of ink
	if (edge_a > 0.0) col = vec4(mix(col.a > 0.0 ? col.rgb : umber, umber + col.rgb * 0.22, edge_a * 0.8), max(col.a, edge_a));
	COLOR = col;
}
