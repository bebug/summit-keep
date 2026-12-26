shader_type canvas_item;
render_mode blend_mul;
// Paper grain, fibres and vignette multiplied over the scene.

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = FRAGCOORD.xy;
	float g = 0.955 + 0.045 * vn(p * 0.012) + (h21(p) - 0.5) * 0.04;
	g -= 0.03 * smoothstep(0.7, 0.9, vn(vec2(p.x * 0.004, p.y * 0.08)));
	float vig = 1.0 - 0.32 * pow(clamp(length(UV - 0.5) * 1.35, 0.0, 1.0), 2.4);
	COLOR = vec4(vec3(g * vig) * vec3(1.0, 0.975, 0.93), 1.0);
}
