shader_type canvas_item;
render_mode unshaded;
// Light of lamps and fires on dwarves, buildings and fittings. The side that faces the light gets a warm rim.

uniform vec2 grid = vec2(240.0, 140.0);
uniform float cell_px = 16.0;
uniform sampler2D light_tex : filter_linear, repeat_disable;
uniform sampler2D fire_tex : filter_linear, repeat_disable;
uniform float grey = 0.0;  // 1: no colour left, for what should step back

const float RIM = 1.1;  // width in world units

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float shine(vec2 at) {
	vec2 uv = at / (grid * cell_px);
	return texture(light_tex, uv).r + texture(fire_tex, uv).r;
}

void fragment() {
	vec2 uv = world / (grid * cell_px);
	float lamp = texture(light_tex, uv).r;
	float fire = texture(fire_tex, uv).r * (0.88 + 0.12 * sin(TIME * 9.0 + sin(TIME * 5.3) * 2.0));
	vec3 light = mix(vec3(0.70, 0.67, 0.84), vec3(1.12, 1.05, 0.94), lamp) + vec3(0.26, 0.10, -0.03) * fire;
	// towards the brighter side
	float reach = cell_px * 1.2;
	vec2 to = vec2(shine(world + vec2(reach, 0.0)) - shine(world - vec2(reach, 0.0)),
		shine(world + vec2(0.0, reach)) - shine(world - vec2(0.0, reach)));
	float strong = smoothstep(0.02, 0.25, length(to));
	vec2 dir = to / max(length(to), 0.001) * RIM;
	// one step in the world, as a step in the picture; holds for turned and mirrored parts too
	vec2 step_uv = dFdx(UV) / dFdx(world.x) * dir.x + dFdy(UV) / dFdy(world.y) * dir.y;
	float rim = COLOR.a * (1.0 - texture(TEXTURE, UV + step_uv).a) * strong;
	COLOR.rgb *= light;
	COLOR.rgb += COLOR.rgb * vec3(0.95, 0.62, 0.28) * rim * clamp(lamp + fire, 0.0, 1.2);
	COLOR.rgb = mix(COLOR.rgb, vec3(dot(COLOR.rgb, vec3(0.30, 0.59, 0.11)) * 0.62), grey);
}
