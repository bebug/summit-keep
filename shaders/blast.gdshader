shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Explosion in thick paint. One square per blast, its colour carries the state:
// r = how far it has burnt, 0..1, g = a number of its own, so that no two look alike.

const float DABS = 34.0;  // strokes across the square
const float SPARKS = 22.0;  // directions in which sparks may fly

varying flat vec2 state;

void vertex() {
	state = COLOR.rg;
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float clouds(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 7.3) * 0.29 + noise(p * 4.3 + 3.1) * 0.16;
}

// Dabs of paint: xy = where the dab at p took its colour from, z = a number of its own.
// The dabs run into each other a little, as wet paint does.
vec3 dab(vec2 p) {
	vec2 g = p * DABS * 0.5;
	vec2 cell = floor(g);
	vec3 sum = vec3(0.0);
	float all = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			vec2 m = c + 0.5 + 0.8 * (vec2(hash(c + state.y * 91.0), hash(c + 17.0)) - 0.5);
			vec2 d = g - m;
			float turn = hash(c + 31.0) * 1.6 + atan(m.y, m.x) + 0.6;
			vec2 along = vec2(cos(turn), sin(turn));
			float far = length(vec2(dot(d, along) * 0.65, dot(d, vec2(-along.y, along.x)) * 1.2));
			float w = exp(-far * 9.0);
			sum += vec3(m / (DABS * 0.5), hash(c + 5.0)) * w;
			all += w;
		}
	}
	return sum / all;
}

vec3 burning(float heat) {
	vec3 c = mix(vec3(0.34, 0.07, 0.05), vec3(0.86, 0.22, 0.05), smoothstep(0.05, 0.35, heat));
	c = mix(c, vec3(1.0, 0.56, 0.10), smoothstep(0.30, 0.58, heat));
	c = mix(c, vec3(1.0, 0.86, 0.38), smoothstep(0.55, 0.80, heat));
	return mix(c, vec3(1.0, 0.98, 0.86), smoothstep(0.80, 1.0, heat));
}

void fragment() {
	float u = state.x;
	float seed = state.y * 57.0;
	vec2 p = UV * 2.0 - 1.0;

	// the cloud, looked at once per dab of paint
	vec3 d = dab(p);
	vec2 q = mix(p, d.xy, 0.75);
	float grown = 1.0 - exp(-u * 11.0);
	vec2 c = q + vec2(0.0, 0.30 * u * u + 0.10 * u);  // smoke rises
	float r = length(c);
	vec2 dir = c / max(r, 0.001);
	float lumps = mix(clouds(dir * 1.9 + vec2(seed, -grown * 1.5)), clouds(c * 3.0 + seed), 0.55);
	float fine = clouds(c * 5.5 + vec2(seed * 1.7, u * 2.0));
	float size = 0.66 * grown * (0.62 + 0.75 * lumps);
	float body = smoothstep(0.0, 0.16, size - r + (fine - 0.5) * 0.34);
	body *= smoothstep(0.0, 0.25, fine + 0.72 - 1.35 * smoothstep(0.30, 1.0, u));  // torn apart in the end
	float heat = 1.25 - 1.0 * r / max(size, 0.05) + (fine - 0.5) * 0.9 - u * 2.1 + 0.25 * exp(-u * 14.0);
	heat += (d.z - 0.5) * 0.22;
	// light from the upper left on the smoke, embers glow through it
	float lit = clamp(0.5 - dot(dir, normalize(vec2(0.6, 0.8))) * r * 0.9 + (fine - 0.5) * 1.1, 0.0, 1.0);
	vec3 smoke = mix(vec3(0.17, 0.12, 0.19), vec3(0.72, 0.62, 0.56), lit);
	vec3 col = mix(smoke, burning(clamp(heat, 0.0, 1.0)), smoothstep(0.02, 0.20, heat));
	// bristles: fine furrows across the way outwards
	float hair = noise(vec2(dot(p, vec2(0.8, 0.6)) * 26.0, dot(p, vec2(-0.6, 0.8)) * 120.0) + d.z * 40.0);
	col *= 0.93 + (d.z - 0.5) * 0.26 + (hair - 0.5) * 0.22;
	float a = body * mix(0.96, 0.62, smoothstep(0.3, 1.0, u));

	// flash and glow only add light
	float far = length(p);
	float edge = 1.0 - smoothstep(0.80, 1.0, far);
	vec3 light = vec3(1.0, 0.62, 0.24) * exp(-far * 3.2) * 0.85 * exp(-u * 6.0);
	light += vec3(1.0, 0.95, 0.80) * exp(-far * far * 14.0) * 1.3 * exp(-u * 26.0);
	float front = 0.95 * (1.0 - exp(-u * 9.0));
	light += vec3(1.0, 0.85, 0.62) * exp(-pow((far - front) * 26.0, 2.0)) * 0.55 * exp(-u * 11.0);

	// sparks: short strokes that fly outwards and drop
	vec2 s = p - vec2(0.0, 0.55 * u * u);
	float turn = (atan(s.y, s.x) / TAU + 0.5) * SPARKS;
	float lane = floor(turn);
	float own = hash(vec2(lane, seed));
	float way = (0.45 + 0.55 * own) * (1.0 - exp(-u * 5.0));
	float side = (fract(turn) - 0.5) / SPARKS * TAU * length(s);
	float spark = smoothstep(0.016, 0.004, abs(side)) * smoothstep(0.07 * (1.0 - u) + 0.01, 0.0, abs(length(s) - way));
	spark *= step(0.35, hash(vec2(lane, seed + 9.0))) * (1.0 - smoothstep(0.35, 0.75, u));
	light += burning(0.95 - u) * spark * 1.4;

	COLOR = vec4((col * a + light) * edge, a * edge);
}
