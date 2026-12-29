shader_type canvas_item;
render_mode unshaded;
// Fir trees. Each picture holds the tree twice: green on the left, under snow on the right.
// The colour a tree is drawn with is no colour: r = its own beat in the wind, g = how far away it stands.

#include "res://shaders/rock.gdshaderinc"

uniform float snow = 0.0;  // 0 = green, 1 = white
uniform float storm = 0.0;  // 1 = thunderstorm: dark and windy
uniform float flash = 0.0;  // light of a stroke of lightning
varying flat vec2 own;
varying vec2 at;  // in cells

void vertex() {
	own = COLOR.rg;
	at = VERTEX / 16.0;
}

void fragment() {
	float up = 1.0 - UV.y;
	float beat = own.r * 40.0;
	// the whole tree bends, and its branches bob one after the other
	float gust = sin(TIME * 0.8 + beat) + 0.5 * sin(TIME * 1.9 + beat * 1.7);
	float bob = sin(TIME * 2.6 + UV.y * 38.0 + UV.x * 21.0 + beat);
	float side = up * up * gust * mix(0.0035, 0.010, storm) + up * bob * mix(0.0008, 0.0022, storm);
	vec2 uv = vec2(UV.x + side, UV.y + 0.4 * bob * up * mix(0.0008, 0.0020, storm));
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	vec4 c = textureGrad(TEXTURE, uv, dx, dy);
	if (snow > 0.0) {
		float lies = smoothstep(0.0, 0.3, snow * 1.3 - fbm(at * 1.6) * 1.0);
		c = mix(c, textureGrad(TEXTURE, uv + vec2(0.5, 0.0), dx, dy), lies);
	}
	c.a *= step(0.002, uv.x) * step(uv.x, 0.498);
	c.rgb = mix(c.rgb, mix(vec3(0.50, 0.66, 0.74), vec3(0.74, 0.79, 0.88), snow), own.g);
	c.rgb *= mix(vec3(1.0), vec3(0.62, 0.68, 0.82), storm) * (1.0 + 0.7 * flash);
	COLOR = c;
}
