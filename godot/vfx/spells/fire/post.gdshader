// Fire 23 · drawn over the whole frame (after the fire), from Air 12's lens.gdshader: the sky burning and the world
// darkening as the meteor comes; impact frames (the frame cut to inverted black and white), a hot flash, then a ring of
// refraction racing out from the impact with split colour at its front, and heat shimmer over the crater. Screen units
// are fractions of the frame's height; the stage feeds them each tick from meteor_fx.gd post().
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 centre = vec2(0.5); // the impact, screen UV
uniform float aspect = 1.3333;
uniform float dark = 0.0;
uniform float sky = 0.0; // red cast from the top of the frame
uniform float ring = 0.0;
uniform float ring_amp = 0.0;
uniform float split = 0.0;
uniform float flash = 0.0;
uniform float impact = 0.0;
uniform float shimmer = 0.0;
uniform float shimmer_r = 0.2;
uniform float clock = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

vec3 look(vec2 at) {
	return texture(screen, clamp(at, vec2(0.001), vec2(0.999))).rgb;
}

void fragment() {
	vec2 d = (SCREEN_UV - centre) * vec2(aspect, 1.0);
	float r = max(length(d), 1e-5);
	vec2 dir = d / r;
	vec2 back = dir / vec2(aspect, 1.0);
	float band = exp(-pow((r - ring) / 0.035, 2.0));
	float rs = r - ring_amp * band;
	// heat shimmer rising over the crater
	vec2 wob = (vec2(vnoise(SCREEN_UV * vec2(40.0, 24.0) + vec2(0.0, clock * 3.0)), vnoise(SCREEN_UV * vec2(30.0, 20.0) + vec2(5.0, clock * 2.4))) - 0.5)
			* shimmer * exp(-pow(r / shimmer_r, 2.0));
	float sp = split * (0.3 + band);
	vec2 at = centre + back * rs + wob;
	vec3 col = vec3(look(centre + back * rs * (1.0 + sp) + wob).r, look(at).g, look(centre + back * rs * (1.0 - sp) + wob).b);
	// the world darkens toward the edges and the sky burns
	float lum = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, vec3(lum) * vec3(1.0, 0.8, 0.7), dark * 0.4);
	vec2 edge = SCREEN_UV - 0.5;
	col *= 1.0 - dark * (0.2 + 0.55 * smoothstep(0.2, 0.75, length(edge * vec2(aspect, 1.0))));
	col += vec3(0.55, 0.12, 0.03) * sky * pow(1.0 - SCREEN_UV.y, 2.2);
	// the impact
	col += vec3(1.0, 0.8, 0.55) * band * ring_amp * 5.0;
	col = mix(col, vec3(1.0, 0.94, 0.82), flash);
	float ink = 1.0 - smoothstep(0.2, 0.36, dot(col, vec3(0.3, 0.59, 0.11)));
	col = mix(col, vec3(ink), impact);
	COLOR = vec4(col, 1.0);
}
