shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// One tongue of fire or one spark in thick paint. See particles.gd for what the colour means.

#include "res://shaders/brush.gdshaderinc"

varying flat vec3 state;

void vertex() {
	state = COLOR.rgb;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float age = state.r;
	if (state.b > 0.5) {
		float a = smoothstep(1.0, 0.5, length(p)) * (1.0 - age * age);
		COLOR = vec4(mix(vec3(1.0, 0.86, 0.42), vec3(1.0, 0.36, 0.08), age) * a, a * 0.6);
	} else {
		float seed = state.g * 83.0;
		float up = 0.5 - p.y * 0.5;  // 0 at the foot, 1 at the tip
		p.x += (noise(vec2(up * 2.5 - age * 3.0, seed)) - 0.5) * up * 1.1;  // it licks to the sides
		float wide = mix(0.62, 0.06, pow(up, 1.3)) * smoothstep(0.0, 0.22, up);
		float hairs = bristles(p, 1.57 + p.x * 0.8, seed);
		float inside = (wide - abs(p.x)) * 1.9 + hairs * 0.13 - age * age * 0.75;
		float heat = clamp(inside * 1.25 + (1.0 - up) * 0.30 - age * 0.45 + hairs * 0.10 + 0.22, 0.0, 1.0);
		vec3 c = mix(vec3(0.55, 0.10, 0.04), vec3(0.93, 0.27, 0.05), smoothstep(0.05, 0.30, heat));
		c = mix(c, vec3(1.0, 0.58, 0.12), smoothstep(0.28, 0.55, heat));
		c = mix(c, vec3(1.0, 0.90, 0.48), smoothstep(0.55, 0.90, heat));
		float a = smoothstep(0.0, 0.14, inside) * smoothstep(0.0, 0.12, age + 0.05);
		COLOR = vec4(c * a, a * 0.88);
	}
}
