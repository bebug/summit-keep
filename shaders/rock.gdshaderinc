// Shared by the rock and the water, so that both have exactly the same outline.

uniform vec2 grid = vec2(240.0, 140.0);

const float TILE = 16.0;  // cells per painted tile

// Integer hash: float hashes tear at lattice borders on GPUs that reorder float math.
float h21(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p * 8.0 + 0.5))) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n >> 8u) / 16777216.0;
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

// Rock types 1..8 use the layers 0..7.
vec3 painted(sampler2DArray tx, int layer, vec2 p, vec2 dx, vec2 dy) {
	return textureGrad(tx, vec3(p / TILE, float(layer)), dx / TILE, dy / TILE).rgb;
}

// Brush marks fray every outline: where to look up the rock for the point p.
vec2 frayed(sampler2DArray art, vec2 p, vec2 px, vec2 py, out float dab, out vec2 w) {
	dab = dot(painted(art, 0, p * 2.3, px * 2.3, py * 2.3), vec3(0.33)) - 0.5;
	w = vec2(fbm(p * 1.1), fbm(p * 1.1 + 17.3)) - 0.5;
	return p + w * 0.36 + dab * 0.16;
}
