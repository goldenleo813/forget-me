shader_type canvas_item;
// Dark harbour water: slow glints that move, posterised to a few colours.
#include "res://shaders/noise.gdshaderinc"
uniform vec4 deep : source_color = vec4(0.2, 0.28, 0.35, 1.0);
uniform vec4 mid : source_color = vec4(0.26, 0.36, 0.43, 1.0);
uniform vec4 glint : source_color = vec4(0.62, 0.72, 0.76, 1.0);
varying vec2 world;
void vertex() { world = VERTEX; }
void fragment() {
	vec2 p = floor(world);
	float n = fbm(p * vec2(0.02, 0.05) + vec2(TIME * 0.05, 0.0));
	vec3 c = mix(deep.rgb, mid.rgb, step(0.5, n + (bayer4(p) - 0.5) * 0.15));
	float wave = sin(p.x * 0.21 + TIME * 1.3 + sin(p.y * 0.35) * 2.5) * sin(p.y * 0.9 - TIME * 0.7 + n * 6.0);
	if (wave > 0.93) c = glint.rgb;
	else if (wave > 0.8) c = mix(c, glint.rgb, 0.35);
	COLOR = vec4(c, 1.0);
}
