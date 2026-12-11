shader_type canvas_item;
// Fog rolls in from the edges and swallows the screen; then it clears on the other side.
#include "res://shaders/noise.gdshaderinc"
uniform float progress = 0.0;
uniform vec2 screen = vec2(640.0, 360.0);
void fragment() {
	vec2 p = floor(UV * screen / 2.0);
	float n = fbm(p * 0.05 + vec2(TIME * 0.4, 0.0));
	float r = length((UV - 0.5) * vec2(1.4, 1.0));
	float v = r * 0.8 + n * 0.55;
	float edge = 1.35 - progress * 1.6;
	float a = step(edge, v + (bayer4(p) - 0.5) * 0.12);
	vec3 c = vec3(0.8, 0.82, 0.86) * (0.92 + 0.12 * n);
	COLOR = vec4(c, a);
}
