shader_type canvas_item;
// Where fights happen: a rainy street at night, deep in the fog. Rooftops loom through it, the wet road
// mirrors the sky, and the rain slants down. The memory you face tints the whole scene.
#include "res://shaders/noise.gdshaderinc"
uniform vec4 tint : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform vec2 screen = vec2(640.0, 360.0);
uniform float horizon = 262.0;

vec3 sky(vec2 p) {
	float y = p.y / horizon;
	vec3 c = mix(vec3(0.09, 0.08, 0.14), vec3(0.33, 0.34, 0.42), y * y);
	float n = fbm(p * vec2(0.008, 0.02) + vec2(TIME * 0.03, 0.0));
	c = mix(c, vec3(0.55, 0.56, 0.62), smoothstep(0.45, 0.9, n) * 0.45 * y);
	// Rooftops and a chimney or two, dark shapes in the fog near the horizon.
	float col = floor(p.x / 22.0);
	float roof = horizon - 30.0 - hash(vec2(col, 5.0)) * 46.0;
	if (mod(p.x, 22.0) < 3.0 && hash(vec2(col, 9.0)) > 0.6) roof -= 10.0;
	if (p.y > roof) c = mix(c, vec3(0.16, 0.15, 0.22), 0.55 * (1.0 - smoothstep(horizon - 90.0, horizon, roof)) + 0.25);
	// A lit window here and there.
	vec2 cell = floor(vec2(p.x / 6.0, p.y / 8.0));
	if (p.y > roof + 6.0 && hash(cell) > 0.965 && mod(p.x, 6.0) < 3.0 && mod(p.y, 8.0) < 4.0) c = mix(c, vec3(1.0, 0.85, 0.55), 0.55);
	return mix(c, tint.rgb * 0.6, 0.1);
}

void fragment() {
	vec2 p = floor(UV * screen);
	vec3 c;
	if (p.y < horizon) {
		c = sky(p);
	} else {
		// The wet street: a darkened, rippling mirror of the sky.
		float d = p.y - horizon;
		float ripple = sin(p.y * 0.9 - TIME * 3.0) * 1.5 * (d / 98.0);
		c = sky(vec2(p.x + ripple, horizon - d * 1.6)) * 0.55;
		c = mix(c, vec3(0.08, 0.07, 0.12), smoothstep(0.0, 98.0, d) * 0.6);
		if (mod(p.y - horizon, 7.0) < 1.0 && hash(vec2(floor(p.x / 18.0), floor(p.y / 7.0))) > 0.7) c += 0.03;
	}
	// Fog over everything, thickest at the horizon.
	float fogn = fbm(p * vec2(0.01, 0.025) + vec2(TIME * 0.05, 0.0));
	float f = clamp(fogn * 0.7 + smoothstep(70.0, 0.0, abs(p.y - horizon)) * 0.5, 0.0, 1.0) * 0.55;
	f = floor(f * 6.0 + bayer4(p)) / 6.0;
	c = mix(c, vec3(0.6, 0.62, 0.68) + tint.rgb * 0.06, f);
	// Rain, slanting a little.
	float rx = p.x + p.y * 0.3;
	float lane = floor(rx / 4.0);
	float speed = 260.0 + hash(vec2(lane, 1.0)) * 140.0;
	float y = mod(p.y + TIME * speed + hash(vec2(lane, 2.0)) * 500.0, 110.0 + hash(vec2(lane, 4.0)) * 80.0);
	if (hash(vec2(lane, 3.0)) > 0.45 && y < 7.0 && mod(rx, 4.0) < 1.0) c = mix(c, vec3(0.78, 0.82, 0.9), 0.4);
	COLOR = vec4(c, 1.0);
}
