shader_type canvas_item;
#include "res://shaders/noise.gdshaderinc"
uniform float strength = 0.55;
uniform vec2 screen = vec2(640.0, 360.0);
void fragment() {
	vec2 p = floor(UV * screen);
	vec2 d = (UV - 0.5) * vec2(1.0, 0.75);
	float a = smoothstep(0.25, 0.75, length(d)) * strength;
	a = floor(a * 6.0 + bayer4(p)) / 6.0;
	COLOR = vec4(0.09, 0.07, 0.14, a);
}
