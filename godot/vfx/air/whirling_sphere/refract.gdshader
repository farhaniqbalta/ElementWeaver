// Restrained pressure distortion along the broad veils.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

#include "noise.gdshaderinc"
#include "path.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength = 0.0;

void vertex() {
	vec3 normal;
	VERTEX = ribbon(UV, COLOR, UV2.y, UV2.x, normal);
}

void fragment() {
	float u = UV.x * 4.0 - age * 9.0 + UV2.y * 17.0;
	vec2 wobble = vec2(fbm(vec2(u, UV.y * 3.0)), fbm(vec2(u + 7.0, UV.y * 3.0 + 3.0))) - 0.5;
	float fall = sin(PI * UV.x) * (1.0 - abs(UV.y * 2.0 - 1.0));
	ALBEDO = texture(screen, clamp(SCREEN_UV + wobble * 0.05 * strength, vec2(0.001), vec2(0.999))).rgb;
	ALPHA = UV2.x * clamp(fall * strength * 2.0, 0.0, 1.0);
}
