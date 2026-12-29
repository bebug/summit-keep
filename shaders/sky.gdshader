shader_type canvas_item;
// Painted sky, clouds and three ridges with parallax. Screen-space ColorRect.
// Every picture repeats sideways and is anchored to the height of the mountain.

const float STROKES = 420.0;  // size of the tile, in world units
const float STRONG = 0.9;

uniform vec2 cam = vec2(0.0);
uniform float zoom = 1.0;
uniform float storm = 0.0;  // 1 = thunderstorm: dark clouds
uniform float flash = 0.0;  // light of a stroke of lightning
uniform float snow = 0.0;  // 1 = snowfall: dull light, white ridges
uniform vec2 screen = vec2(1920.0, 1080.0);
uniform sampler2D sky_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D stroke_tex : filter_linear_mipmap, repeat_enable;  // fine strokes, grey in the middle
uniform sampler2D cloud_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D far_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mid_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D near_tex : source_color, filter_linear_mipmap, repeat_enable;

// Reads a picture softly when it is shown larger than it is, so that its pixels do not show.
vec4 soft(sampler2D tx, vec2 uv) {
	vec2 size = vec2(textureSize(tx, 0));
	vec2 p = uv * size - 0.5;
	if (length(dFdx(p)) > 0.8) {
		return texture(tx, uv);
	}
	vec2 f = fract(p);
	p -= f;
	vec2 a = (1.0 - f) * (1.0 - f) * (1.0 - f) / 6.0;
	vec2 b = (4.0 - 6.0 * f * f + 3.0 * f * f * f) / 6.0;
	vec2 d = f * f * f / 6.0;
	vec2 c = 1.0 - a - b - d;
	vec2 g = a + b;
	vec2 lo = (p - 0.5 + b / g) / size;
	vec2 hi = (p + 1.5 + d / (c + d)) / size;
	return mix(mix(textureLod(tx, hi, 0.0), textureLod(tx, vec2(lo.x, hi.y), 0.0), g.x),
		mix(textureLod(tx, vec2(hi.x, lo.y), 0.0), textureLod(tx, lo, 0.0), g.x), g.y);
}

// Light and dark of the brush at this place of a layer, in world units. Two directions take turns, so that the tile does not show.
float brush(vec2 p) {
	float a = texture(stroke_tex, p / STROKES).r;
	float b = texture(stroke_tex, vec2(p.y, -p.x) / (STROKES * 1.23) + 0.37).r;
	float turn = sin(p.x * 0.0061 + 1.7 * sin(p.y * 0.0047)) + sin(p.y * 0.0083 - p.x * 0.0029);
	return 1.0 + (mix(a, b, smoothstep(-0.35, 0.35, turn)) - 0.5) * STRONG * mix(0.3, 1.0, smoothstep(0.8, 3.2, zoom));  // from afar they would look like wool
}

// par: how much of the camera movement the layer follows. top, size: in world units.
vec4 layer(sampler2D tx, vec2 off, float par, float drift, float top, vec2 size) {
	vec2 uv = vec2((cam.x * par + off.x + drift) / size.x, (cam.y + off.y - top) / size.y);
	vec4 c = soft(tx, vec2(uv.x, clamp(uv.y, 0.004, 0.99)));
	c.rgb *= brush(uv * size);
	return uv.y < 0.0 ? vec4(0.0) : c;
}

// Snow on a ridge: its light parts turn white.
vec3 winter(vec3 c, float far) {
	float l = dot(c, vec3(0.3, 0.5, 0.2));
	return mix(c, mix(vec3(0.42, 0.49, 0.66), vec3(0.95, 0.97, 1.0), smoothstep(0.12, 0.62, l + far)), snow * 0.85);
}

void fragment() {
	vec2 off = (UV - 0.5) * screen / zoom;
	// mirrored above the top edge of the picture
	float hy = clamp(abs(cam.y + off.y) / 2240.0, 0.004, 0.996);
	vec3 col = soft(sky_tex, vec2((cam.x * 0.08 + off.x) / 2400.0, hy)).rgb;
	col *= brush(vec2(cam.x * 0.08 + off.x, cam.y + off.y));
	// sun
	float sd = length(vec2(cam.x * 0.92 + off.x, cam.y + off.y) - vec2(3300.0, 330.0));
	col += vec3(1.0, 0.72, 0.38) * 0.42 * exp(-sd / 420.0);
	col = mix(col, vec3(1.0, 0.95, 0.78), smoothstep(105.0, 80.0, sd) * 0.95);
	vec4 c = layer(cloud_tex, off, 0.18, TIME * 5.0, -40.0, vec2(2600.0, 975.0));
	col = mix(col, c.rgb, c.a * (hy * 2240.0 > 930.0 ? 0.0 : 0.95));
	col = mix(col, mix(vec3(dot(col, vec3(0.3, 0.5, 0.2))), vec3(0.72, 0.78, 0.88), 0.6), snow * 0.72);
	vec3 haze = mix(vec3(0.96, 0.80, 0.66), vec3(0.80, 0.85, 0.93), snow);
	c = layer(far_tex, off, 0.25, 0.0, 820.0, vec2(2800.0, 1050.0));
	col = mix(col, mix(winter(c.rgb, 0.1), haze, 0.38), c.a);
	c = layer(mid_tex, off, 0.40, 900.0, 1130.0, vec2(2500.0, 940.0));
	col = mix(col, mix(winter(c.rgb, 0.05), haze, 0.20), c.a);
	c = layer(near_tex, off, 0.60, 400.0, 1500.0, vec2(2100.0, 790.0));
	col = mix(col, mix(winter(c.rgb, 0.0), haze, 0.08), c.a);
	col = mix(col, mix(vec3(dot(col, vec3(0.3, 0.5, 0.2))), col, 0.35) * vec3(0.36, 0.42, 0.56), storm);
	col += (col * 0.9 + vec3(0.10, 0.12, 0.17)) * flash * (0.25 + 0.4 * storm);
	COLOR = vec4(col, 1.0);
}
