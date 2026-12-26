shader_type canvas_item;
// Painted sky with parallax ridges, clouds and a soft sun. Screen-space ColorRect.

uniform vec2 cam = vec2(0.0);
uniform float zoom = 1.0;
uniform vec2 screen = vec2(1920.0, 1080.0);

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
float fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 5; i++) {
		s += a * vn(p);
		p = p * 2.02 + 1.7;
		a *= 0.5;
	}
	return s;
}

void fragment() {
	vec2 sp = UV * screen;
	// world position of this pixel, then parallax
	vec2 wp = cam + (sp - screen * 0.5) / zoom;
	float hy = clamp(wp.y / 2240.0, 0.0, 1.0);
	vec3 top = vec3(0.55, 0.70, 0.82);
	vec3 hor = vec3(0.97, 0.88, 0.72);
	vec3 col = mix(top, hor, smoothstep(0.0, 0.75, hy));
	// sun
	vec2 sunp = vec2(3300.0, 260.0);
	vec2 sv = (cam * 0.92 + (sp - screen * 0.5) / zoom) - sunp;
	float sd = length(sv);
	col = mix(col, vec3(1.0, 0.95, 0.8), smoothstep(120.0, 70.0, sd) * 0.9);
	col += vec3(1.0, 0.8, 0.5) * 0.18 * exp(-sd / 500.0);
	// clouds (watercolor blobs)
	vec2 cp = (cam * 0.8 + (sp - screen * 0.5) / zoom) / vec2(420.0, 140.0);
	cp.x += TIME * 0.01;
	float cl = fbm(cp);
	float cm = smoothstep(0.55, 0.62, cl) * smoothstep(1300.0, 300.0, wp.y);
	col = mix(col, vec3(1.0, 0.98, 0.94), cm * 0.75);
	col = mix(col, vec3(0.45, 0.4, 0.4), (smoothstep(0.55, 0.57, cl) - smoothstep(0.57, 0.6, cl)) * 0.25 * smoothstep(1300.0, 300.0, wp.y));
	// distant ridges, three layers
	for (int k = 0; k < 3; k++) {
		float par = 0.25 + 0.2 * float(k);
		vec2 rp = cam * par + (sp - screen * 0.5) / zoom;
		float x = rp.x / (700.0 - float(k) * 150.0) + float(k) * 13.0;
		float ridge = 1250.0 - float(k) * -180.0 - (fbm(vec2(x, float(k))) - 0.5) * 900.0 - abs(sin(x * 0.7)) * 220.0;
		float yy = rp.y + (cam.y * (1.0 - par));
		vec3 rc = mix(vec3(0.62, 0.68, 0.78), vec3(0.42, 0.47, 0.56), float(k) / 2.0);
		rc *= 0.92 + 0.12 * fbm(vec2(x * 6.0, yy * 0.01));
		if (yy > ridge) {
			col = mix(col, rc, 0.85);
			if (yy < ridge + 2.0 / zoom * 1.5) col = mix(col, vec3(0.2, 0.18, 0.2), 0.5);
			// snow caps
			if (yy < ridge + 60.0 && ridge < 1000.0 - float(k) * -180.0) col = mix(col, vec3(0.95, 0.95, 0.97), 0.6 * smoothstep(ridge + 60.0, ridge + 20.0, yy));
		}
	}
	COLOR = vec4(col, 1.0);
}
