shader_type canvas_item;
render_mode blend_mul;
// Canvas weave, a warm varnish and a vignette multiplied over the scene.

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
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = FRAGCOORD.xy;
	// threads of the canvas, going over and under each other
	vec2 th = p / 3.0;
	float over = mod(floor(th.x) + floor(th.y), 2.0);
	float thread = mix(abs(fract(th.x) - 0.5), abs(fract(th.y) - 0.5), over);
	float g = 1.0 - thread * 0.05 + (vn(p * 0.02) - 0.5) * 0.05;
	float vig = 1.0 - 0.36 * pow(clamp(length(UV - 0.5) * 1.35, 0.0, 1.0), 2.4);
	COLOR = vec4(vec3(g * vig) * vec3(1.0, 0.975, 0.93), 1.0);
}
