shader_type canvas_item;
// The wall of fog across the street: churning, nearly solid, soft at its edges. `open` thins it away.
#include "res://shaders/noise.gdshaderinc"
uniform float open = 0.0;
uniform vec2 size = vec2(192.0, 48.0);
varying vec2 world;
void vertex() { world = VERTEX; }
void fragment() {
	vec2 p = floor(UV * size);
	float n = fbm(p * 0.05 + vec2(TIME * 0.25, TIME * 0.08));
	float edge = smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.65, UV.y) * smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x);
	float a = edge * (0.7 + 0.5 * n) * (1.0 - open);
	a = clamp(a, 0.0, 0.97);
	a = floor(a * 6.0 + bayer4(p)) / 6.0;
	COLOR = vec4(vec3(0.82, 0.84, 0.86) * (0.92 + 0.12 * n), a);
}
