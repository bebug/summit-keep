shader_type canvas_item;
// Picture of a beaten boss: the colours are gone, and somebody has crossed out both eyes with a wide brush.

uniform vec2 eyes[2];  // in parts of the picture
uniform float reach = 0.045;  // from the middle of a cross to the end of a stroke
uniform float done = 1.0;  // 0: as it was, 1: grey and crossed out
uniform vec3 paint : source_color = vec3(0.66, 0.05, 0.04);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// One pull of the brush from a to b. x: how much paint lies here, y: light and dark of the bristles
vec2 stroke(vec2 p, vec2 a, vec2 b, float wide, float drawn, float seed, float soft) {
	vec2 way = b - a;
	float len = length(way);
	vec2 dir = way / len;
	float t = dot(p - a, dir) / len;
	float across = dot(p - a, vec2(-dir.y, dir.x)) / wide;
	across += 0.45 * sin(t * 3.1) - 0.2 + (noise(vec2(t * 5.0, seed)) - 0.5) * 0.35;  // no hand draws a straight line
	float body = mix(1.0, 0.62, smoothstep(0.1, 1.1, t)) * (0.88 + 0.24 * noise(vec2(t * 9.0, seed + 4.0)));
	float hair = noise(vec2(across * 7.0 + seed * 9.0, t * 2.5));  // the bristles run along the stroke
	float fine = noise(vec2(across * 15.0 + seed * 5.0, t * 4.0));
	float from = -0.06 + 0.10 * hair;
	float to = drawn * (0.94 + 0.16 * hair);  // and let go one after the other
	float s = soft / wide;
	float on = smoothstep(body + s, body - s, abs(across)) * smoothstep(from - soft / len, from + soft / len, t) * smoothstep(to + soft / len, to - soft / len, t);
	float dry = smoothstep(0.45, 1.05, t) * 0.75 + smoothstep(0.6, 1.0, abs(across) / body) * 0.25;
	on *= smoothstep(dry - 0.28, dry + 0.05, mix(hair, fine, 0.45) + 0.16);
	return vec2(on, mix(hair, fine, 0.5));
}

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	float grey = dot(c, vec3(0.299, 0.587, 0.114));
	grey = mix(grey, smoothstep(0.0, 1.0, grey), 0.35);
	c = mix(c, vec3(grey), smoothstep(0.0, 0.3, done));
	float soft = fwidth(UV.x) * 0.8;
	for (int k = 0; k < 4; k++) {
		vec2 mid = eyes[k / 2];
		float seed = float(k) * 3.7 + 1.0;
		float side = k % 2 == 0 ? 1.0 : -1.0;
		vec2 arm = vec2(side * (0.66 + 0.1 * hash(vec2(seed, 1.0))), 1.0) * reach;
		float drawn = clamp((done - 0.3 - 0.175 * float(k)) / 0.15, 0.0, 1.0);
		if (drawn > 0.0) {
			vec2 s = stroke(UV, mid - arm, mid + arm, reach * 0.25, drawn, seed, soft);
			c = mix(c, paint * (0.72 + 0.6 * s.y), s.x * 0.96);
		}
	}
	COLOR.rgb = c;
}
