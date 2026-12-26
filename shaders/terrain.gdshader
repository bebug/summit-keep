shader_type canvas_item;
render_mode unshaded;
// Hand-drawn terrain: domain-warped cells, ink outlines, watercolor wash, hatching.
// Data texture: r = rock type, g = ore, b = dig mark, a = seen.

uniform vec2 grid = vec2(240.0, 140.0);
uniform float px_per_cell = 16.0;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x),
		mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += a * vn(p);
		p = p * 2.03 + 3.1;
		a *= 0.5;
	}
	return s;
}

ivec4 C(sampler2D tx, vec2 c) {
	ivec2 ic = clamp(ivec2(floor(c)), ivec2(0), ivec2(grid) - 1);
	return ivec4(round(texelFetch(tx, ic, 0) * 255.0));
}

bool solid(int t) {
	return t >= 1 && t <= 6;
}

vec3 rock_col(int t) {
	if (t == 1) return vec3(0.55, 0.53, 0.48);
	if (t == 2) return vec3(0.58, 0.43, 0.28);
	if (t == 3) return vec3(0.84, 0.76, 0.58);
	if (t == 4) return vec3(0.66, 0.57, 0.57);
	if (t == 5) return vec3(0.36, 0.40, 0.47);
	return vec3(0.30, 0.23, 0.35);
}

vec3 ore_col(int o) {
	if (o == 1) return vec3(0.10, 0.09, 0.10);
	if (o == 2) return vec3(0.74, 0.38, 0.19);
	if (o == 3) return vec3(1.00, 0.80, 0.22);
	return vec3(0.45, 0.95, 1.00);
}

void fragment() {
	vec3 ink = vec3(0.11, 0.08, 0.07);
	vec2 p = UV * grid;
	vec2 w = vec2(fbm(p * 1.1), fbm(p * 1.1 + 17.3)) - 0.5;
	vec2 q = p + w * 0.36;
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
	vec2 q2 = p + w * 0.7 - 0.5;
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
	float edge_a = 1.0 - smoothstep(0.7, 1.6, abs(sol - 0.5) / fw);
	vec4 col = vec4(0.0);
	if (t == 7) {
		float ao = 0.0;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785;
			if (solid(C(TEXTURE, q + vec2(cos(a), sin(a)) * 0.6).r)) ao += 0.125;
		}
		vec3 base = vec3(0.33, 0.24, 0.17) * (0.78 + 0.4 * fbm(p * 1.7));
		vec2 b = p * vec2(1.5, 3.0);
		b.x += floor(b.y) * 0.5;
		float br = smoothstep(0.0, 0.07, fract(b.x)) * smoothstep(0.0, 0.1, fract(b.y));
		base *= 0.86 + 0.14 * br;
		base *= 1.0 - ao * 0.55;
		// floor line where solid below
		if (solid(C(TEXTURE, q + vec2(0.0, 0.62)).r)) base *= 0.9;
		col = vec4(base, 1.0);
	} else if (so) {
		vec3 base = rock_col(t);
		float wc = fbm(p * 0.45);
		base *= 0.8 + 0.4 * wc;
		if (t == 4) base = mix(base, vec3(0.88, 0.74, 0.72), step(0.88, h21(floor(p * 5.0))) * 0.55);
		if (t == 5) base *= 0.92 + 0.08 * step(0.5, fract(p.x * 0.5 + vn(p * 0.7) * 1.5));
		if (t == 3) base *= 0.94 + 0.06 * smoothstep(0.4, 0.6, fract(p.y * 0.8 + vn(p * 0.4) * 0.8));
		float hatch = smoothstep(0.5, 0.58, fract((p.x + p.y) * 2.4 + fbm(p * 3.0) * 0.7));
		base *= 1.0 - hatch * 0.11 * (1.25 - wc);
		// strata line between different rock layers
		int tb = C(TEXTURE, q + vec2(0.0, 0.09)).r;
		int tr = C(TEXTURE, q + vec2(0.09, 0.0)).r;
		if ((solid(tb) && tb != t) || (solid(tr) && tr != t)) base = mix(base, ink, 0.35);
		// grass and moss on the outer crust
		if (t == 1) {
			float gl = 0.35 + 0.3 * vn(vec2(p.x * 7.0, 0.0));
			if (C(TEXTURE, q - vec2(0.0, gl)).r == 0) base = mix(vec3(0.38, 0.55, 0.24), vec3(0.55, 0.68, 0.3), vn(p * 4.0));
		}
		if (seen && c.g > 0) {
			vec2 cp = floor(q);
			vec2 f = q - cp;
			float m = 0.0;
			float rim = 0.0;
			float gl2 = 0.0;
			for (int k = 0; k < 3; k++) {
				vec2 ctr = vec2(h21(cp + float(k) * 7.1), h21(cp + float(k) * 3.7 + 11.0)) * 0.56 + 0.22;
				float rad = 0.12 + 0.08 * h21(cp + float(k) * 1.3);
				float d = length(f - ctr) - rad;
				m = max(m, 1.0 - smoothstep(-0.02, 0.0, d));
				rim = max(rim, 1.0 - smoothstep(0.0, 0.06, abs(d)));
				gl2 = max(gl2, 1.0 - smoothstep(0.0, 0.05, length(f - ctr + vec2(rad * 0.4))));
			}
			vec3 oc = ore_col(c.g);
			base = mix(base, oc, m);
			if (c.g >= 3) base += gl2 * m * 0.5 * (0.6 + 0.4 * sin(TIME * 3.0 + cp.x));
			base = mix(base, ink, rim * 0.75);
		}
		if (t != 1) {
			float xh = max(smoothstep(0.55, 0.62, fract((p.x + p.y) * 2.4)), smoothstep(0.55, 0.62, fract((p.x - p.y) * 2.4)));
			float lum = dot(base, vec3(0.33));
			base = mix(base, mix(vec3(lum), base, 0.35) * 0.5 * (1.0 - xh * 0.3), fogv);
		}
		if (c.b == 1) {
			float st = step(0.5, fract((p.x - p.y) * 1.2 - TIME * 0.4));
			base = mix(base, vec3(1.0, 0.78, 0.25), 0.14 + 0.26 * st);
		}
		col = vec4(base, 1.0);
	}
	if (edge_a > 0.0) col = vec4(mix(col.a > 0.0 ? col.rgb : ink, ink, edge_a), max(col.a, edge_a));
	if (col.a > 0.0) col.rgb += (h21(FRAGCOORD.xy) - 0.5) * 0.035;
	COLOR = col;
}
