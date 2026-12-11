shader_type canvas_item;
// The fight's backdrop: the fog, close up, tinted by the memory you're facing.
#include "res://shaders/noise.gdshaderinc"
uniform vec4 tint : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform vec2 screen = vec2(640.0, 360.0);
void fragment() {
	vec2 p = floor(UV * screen);
	float horizon = 0.52;
	vec3 sky = mix(vec3(0.78, 0.8, 0.83), vec3(0.55, 0.58, 0.64), UV.y / horizon);
	vec3 ground = mix(vec3(0.46, 0.47, 0.5), vec3(0.32, 0.31, 0.36), (UV.y - horizon) / (1.0 - horizon));
	vec3 c = UV.y < horizon ? sky : ground;
	float n = fbm(p * vec2(0.012, 0.03) + vec2(TIME * 0.05, 0.0));
	float band = smoothstep(0.15, 0.0, abs(UV.y - horizon)) * 0.6;
	float f = clamp(n * 0.8 + band, 0.0, 1.0);
	f = floor(f * 5.0 + bayer4(p)) / 5.0;
	c = mix(c, vec3(0.86, 0.87, 0.89), f * 0.7);
	c = mix(c, tint.rgb, 0.12);
	// Streaks of mist drift past.
	float row = floor(p.y / 4.0);
	float s = vnoise(vec2(p.x * 0.006 - TIME * (0.3 + hash(vec2(row)) * 0.4), row * 7.0));
	if (s > 0.9 && hash(vec2(row, 3.0)) > 0.6) c = mix(c, vec3(0.93), 0.3);
	COLOR = vec4(c, 1.0);
}
