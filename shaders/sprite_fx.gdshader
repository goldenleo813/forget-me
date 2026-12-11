shader_type canvas_item;
// Flash a sprite white when it's hit, and dissolve it from the bottom up when it fades.
#include "res://shaders/noise.gdshaderinc"
uniform float flash = 0.0;
uniform float dissolve = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	c.rgb = mix(c.rgb, vec3(1.0), flash);
	float n = hash(floor(UV * 64.0));
	float cut = dissolve * 1.3 - (1.0 - UV.y) * 0.3;
	if (n < cut) c.a = 0.0;
	COLOR = c * COLOR;
}
