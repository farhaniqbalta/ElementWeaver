// Ice 01 · drawn over the whole frame, from Fire 24's post.gdshader: the world draining of warmth into cold blue
// (`cold`) and darkening at the edges, the frame freezing into a pane of ice (glass.gdshaderinc: frost creeping in
// from the edges, the glaze, the glint, the cracks), frosted glass blurring what is behind thick frost, the impact
// frames (the frame cut to inverted black and white), the flash, and the refraction ring with split colour racing
// out from the shatter. `pane` is 1 while the pane is whole; once it breaks shard.gdshader draws the pieces.
shader_type canvas_item;
render_mode unshaded;
#include "res://vfx/spells/zero/glass.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 centre = vec2(0.5); // where the ring starts, screen UV
uniform float cold = 0.0;
uniform float dark = 0.0;
uniform float ring = 0.0;
uniform float ring_amp = 0.0;
uniform float split = 0.0;
uniform float flash = 0.0;
uniform float impact = 0.0;
uniform float pane_on = 0.0;
uniform float clock = 0.0;

vec3 look(vec2 at) {
	return texture(screen, clamp(at, vec2(0.001), vec2(0.999))).rgb;
}

vec3 chill(vec3 col, float k) {
	float lum = dot(col, vec3(0.3, 0.59, 0.11));
	vec3 iced = vec3(lum) * vec3(0.74, 0.9, 1.18) + vec3(0.015, 0.035, 0.07);
	return mix(col, iced, k * 0.8);
}

void fragment() {
	vec2 k = vec2(aspect, 1.0);
	vec2 d = (SCREEN_UV - centre) * k;
	float r = max(length(d), 1e-5);
	vec2 back = d / r / k;
	float band = exp(-pow((r - ring) / 0.035, 2.0));
	float rs = r - ring_amp * band;
	float sp = split * (0.3 + band);
	vec2 at = centre + back * rs;
	float fd = pane_on > 0.5 ? frost_density(SCREEN_UV) : 0.0;
	// a crack bends the light passing through it
	vec2 cr = pane_on > 0.5 ? cracks(SCREEN_UV) : vec2(0.0);
	at += vec2(0.003, -0.002) * cr.x;
	vec3 col = vec3(look(centre + back * rs * (1.0 + sp)).r, look(at).g, look(centre + back * rs * (1.0 - sp)).b);
	// frosted glass scatters what is behind it
	if (fd > 0.05) {
		vec3 blur = vec3(0.0);
		for (int i = 0; i < 6; i++) {
			float a = float(i) * 1.047 + g_hash(SCREEN_UV * 400.0) * 6.28;
			blur += look(at + vec2(cos(a), sin(a)) / k * 0.012 * fd);
		}
		col = mix(col, blur / 6.0, smoothstep(0.2, 0.5, fd));
	}
	col = chill(col, cold);
	vec2 edge = SCREEN_UV - 0.5;
	col *= 1.0 - dark * (0.15 + 0.6 * smoothstep(0.25, 0.8, length(edge * k)));
	if (pane_on > 0.5) {
		col = pane(col, SCREEN_UV, fd);
	}
	col += vec3(0.7, 0.9, 1.0) * band * ring_amp * 5.0;
	col = mix(col, vec3(0.88, 0.96, 1.0), flash);
	float ink = 1.0 - smoothstep(0.2, 0.36, dot(col, vec3(0.3, 0.59, 0.11)));
	col = mix(col, vec3(ink), impact);
	COLOR = vec4(col, 1.0);
}
