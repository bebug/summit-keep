shader_type canvas_item;
render_mode unshaded;
// One small cloud of dust or smoke in thick paint. See particles.gd for what the colour means.

#include "res://shaders/brush.gdshaderinc"

varying flat vec3 state;

void vertex() {
	state = COLOR.rgb;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float age = state.r;
	float seed = state.g * 83.0;
	float turn = state.g * 6.28 + length(p) * 1.5;
	float hairs = bristles(p, turn, seed);
	float lumps = noise(p * 2.3 + seed) * 0.6 + noise(p * 5.0 + seed + age * 1.5) * 0.4 - 0.5;
	float inside = 0.86 - length(p) + lumps * 0.75 + hairs * 0.09;  // 0 at the edge
	inside -= age * age * 0.85;  // it breaks up from the edge
	float light = clamp(0.55 - dot(p, vec2(0.35, 0.60)) + lumps * 0.7 + hairs * 0.16, 0.0, 1.0);
	vec3 pale = mix(vec3(0.45, 0.39, 0.40), vec3(0.88, 0.82, 0.73), light);
	vec3 dark = mix(vec3(0.16, 0.13, 0.15), vec3(0.36, 0.31, 0.32), light);
	float thin = mix(0.34, 0.88, state.b);
	COLOR = vec4(mix(dark, pale, state.b), smoothstep(0.0, mix(0.55, 0.2, state.b), inside) * thin * (1.0 - smoothstep(0.55, 1.0, age)));
}
