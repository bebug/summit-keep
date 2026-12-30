// Noise and brush strokes shared by dust and flames.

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

// Hairs of a brush pulled in this direction, -1 to 1.
float bristles(vec2 p, float turn, float seed) {
	vec2 along = vec2(cos(turn), sin(turn));
	vec2 q = vec2(dot(p, along) * 1.6, dot(p, vec2(-along.y, along.x)) * 9.0);
	return noise(q + seed) * 2.0 - 1.0;
}
