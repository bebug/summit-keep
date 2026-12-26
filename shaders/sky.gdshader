shader_type canvas_item;
// Painted sky, clouds and three ridges with parallax. Screen-space ColorRect.
// Every picture repeats sideways and is anchored to the height of the mountain.

uniform vec2 cam = vec2(0.0);
uniform float zoom = 1.0;
uniform vec2 screen = vec2(1920.0, 1080.0);
uniform sampler2D sky_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cloud_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D far_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mid_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D near_tex : source_color, filter_linear_mipmap, repeat_enable;

// par: how much of the camera movement the layer follows. top, size: in world units.
vec4 layer(sampler2D tx, vec2 off, float par, float drift, float top, vec2 size) {
	vec2 uv = vec2((cam.x * par + off.x + drift) / size.x, (cam.y + off.y - top) / size.y);
	vec4 c = texture(tx, vec2(uv.x, clamp(uv.y, 0.004, 0.99)));
	return uv.y < 0.0 ? vec4(0.0) : c;
}

void fragment() {
	vec2 off = (UV - 0.5) * screen / zoom;
	// mirrored above the top edge of the picture
	float hy = clamp(abs(cam.y + off.y) / 2240.0, 0.004, 0.996);
	vec3 col = texture(sky_tex, vec2((cam.x * 0.08 + off.x) / 2400.0, hy)).rgb;
	// sun
	float sd = length(vec2(cam.x * 0.92 + off.x, cam.y + off.y) - vec2(3300.0, 330.0));
	col += vec3(1.0, 0.72, 0.38) * 0.42 * exp(-sd / 420.0);
	col = mix(col, vec3(1.0, 0.95, 0.78), smoothstep(105.0, 80.0, sd) * 0.95);
	vec4 c = layer(cloud_tex, off, 0.18, TIME * 5.0, -40.0, vec2(2600.0, 975.0));
	col = mix(col, c.rgb, c.a * (hy * 2240.0 > 930.0 ? 0.0 : 0.95));
	vec3 haze = vec3(0.96, 0.80, 0.66);
	c = layer(far_tex, off, 0.25, 0.0, 820.0, vec2(2800.0, 1050.0));
	col = mix(col, mix(c.rgb, haze, 0.38), c.a);
	c = layer(mid_tex, off, 0.40, 900.0, 1130.0, vec2(2500.0, 940.0));
	col = mix(col, mix(c.rgb, haze, 0.20), c.a);
	c = layer(near_tex, off, 0.60, 400.0, 1500.0, vec2(2100.0, 790.0));
	col = mix(col, mix(c.rgb, haze, 0.08), c.a);
	COLOR = vec4(col, 1.0);
}
