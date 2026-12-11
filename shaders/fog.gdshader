shader_type canvas_item;
// The town's fog, drawn over the whole screen. Thick fog closes in around you; it drifts with the wind,
// is anchored to the world (not the screen), and is dithered into a few flat steps like the rest of the art.
#include "res://shaders/noise.gdshaderinc"

uniform float density = 0.5;
uniform vec2 cam_pos;                 // world position of the screen's top-left pixel
uniform vec2 focus = vec2(320.0, 180.0);
uniform vec2 screen = vec2(640.0, 360.0);
uniform vec4 fog_color : source_color = vec4(0.76, 0.78, 0.8, 1.0);

void fragment() {
	vec2 p = floor(UV * screen);
	vec2 w = p + floor(cam_pos);
	float n = fbm(w * 0.011 + vec2(TIME * 0.035, TIME * 0.012));
	float n2 = fbm(w * 0.028 - vec2(TIME * 0.06, -TIME * 0.02));
	float clear_r = mix(170.0, 52.0, density);
	float near = smoothstep(clear_r * 0.35, clear_r, distance(p, focus));
	float a = density * (0.25 + 0.75 * near) * (0.55 + 0.55 * n + 0.25 * n2);
	a = clamp(a, 0.0, 0.96);
	a = floor(a * 7.0 + bayer4(p)) / 7.0;
	COLOR = vec4(fog_color.rgb * (0.94 + 0.12 * n2), a);
}
