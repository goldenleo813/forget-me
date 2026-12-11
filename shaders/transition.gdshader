shader_type canvas_item;
// A pixel-diamond wipe for going into and out of fights.
uniform float progress = 0.0;
uniform vec4 color : source_color = vec4(0.09, 0.07, 0.14, 1.0);
uniform vec2 screen = vec2(640.0, 360.0);
void fragment() {
	vec2 p = UV * screen;
	vec2 cell = fract(p / 20.0) - 0.5;
	float d = abs(cell.x) + abs(cell.y);
	float sweep = progress * 2.2 - (UV.x * 0.7 + UV.y * 0.5);
	COLOR = vec4(color.rgb, step(d, sweep));
}
