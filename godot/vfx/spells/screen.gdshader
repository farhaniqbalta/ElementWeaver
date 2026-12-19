// M6.5b · the spells drawn over the whole frame, under the HUD: Air 12's lens.gdshader (Void) and Lightning 06's
// post.gdshader (the javelin), from the lab at 8101e31, in one pass. Each draws as in the lab while the other's
// numbers are at rest (spell_effect.gd NEUTRAL). Screen units are fractions of the frame's height.
//   lens: the void's disc with a thin pale rim, the world bent round it (a lens ring) and pinched in toward it,
//       dimmed and drained while it draws; the thunderclap's refraction ring with split colour at its front;
//   post: the world dims, drains and takes a lemon wash round a focus; speed lines; a vignette;
//   both: a white flash and impact frames (the frame cut to inverted black and white).
// main hides the rect while every number is at rest, so the pass costs nothing between spells.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float aspect = 1.3333;
// lens (Air 12)
uniform vec2 centre = vec2(0.5); // the void's heart, screen UV
uniform float core = 0.0; // the disc's radius
uniform float lens = 0.0; // the lens ring's radius (Einstein radius)
uniform float pinch = 0.0; // how far the surroundings are drawn in (0 to about 0.5)
uniform float reach = 0.3; // over what distance
uniform float dark = 0.0; // the world dims and drains
uniform float rim = 0.0;
uniform float heat = 0.0; // light gathered at the heart in the crush
uniform float ring = 0.0; // the thunderclap ring's radius
uniform float ring_amp = 0.0;
uniform float split = 0.0; // colour split
// post (Lightning 06)
uniform vec2 focus = vec2(0.5); // screen UV
uniform float p_dark = 0.0;
uniform float tint = 0.0; // a cool lemon wash, the colour of the bolts' halo
uniform float lines = 0.0; // speed lines
uniform float clear = 0.25; // the radius the speed lines leave clear round the focus
uniform float seed = 0.0; // changes the speed lines (per few ticks)
uniform float p_split = 0.0;
uniform float vignette = 0.0;
// both
uniform float flash = 0.0;
uniform float impact = 0.0; // 1 shows the inverted impact frame

float h1(float x) {
	return fract(sin(x * 127.1 + seed * 311.7) * 43758.5453);
}

vec3 look(vec2 at) {
	return texture(screen, clamp(at, vec2(0.001), vec2(0.999))).rgb;
}

void fragment() {
	// lens: where the picture at r comes from
	vec2 d = (SCREEN_UV - centre) * vec2(aspect, 1.0);
	float r = max(length(d), 1e-5);
	vec2 dir = d / r;
	float rs = r * (1.0 + pinch * exp(-pow(r / reach, 2.0)));
	rs -= lens * lens / r * smoothstep(core * 0.8, core * 1.2 + 1e-5, r);
	vec2 inside = min(SCREEN_UV, 1.0 - SCREEN_UV);
	rs = mix(r, rs, smoothstep(0.0, 0.12, min(inside.x, inside.y)));
	float band = exp(-pow((r - ring) / 0.035, 2.0));
	rs -= ring_amp * band;
	float sp = split * (0.4 + band) + 0.004 * pinch;
	vec2 back = dir / vec2(aspect, 1.0);
	// post: its colour split, along the focus's direction
	vec2 dp = (SCREEN_UV - focus) * vec2(aspect, 1.0);
	float rp = length(dp);
	vec2 dirp = dp / max(rp, 1e-5) / vec2(aspect, 1.0);
	vec2 psp = dirp * p_split * (0.3 + rp);
	vec3 col = vec3(look(centre + back * rs * (1.0 + sp) + psp).r, look(centre + back * rs).g, look(centre + back * rs * (1.0 - sp) - psp).b);
	// lens: dimmed and drained toward the void, the disc of nothing, its rim, the light in it, the ring
	float lum = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, vec3(lum) * vec3(0.78, 0.84, 1.0), dark * 0.7);
	col *= 1.0 - dark * (0.25 + 0.4 * smoothstep(0.15, 0.9, r));
	float hole = core > 0.0 ? 1.0 - smoothstep(core * 0.93, core * 1.02, r) : 0.0;
	col = mix(col, vec3(0.0, 0.004, 0.02), hole);
	col += vec3(0.75, 0.93, 1.0) * rim * exp(-pow((r - core) / max(core * 0.05, 0.002), 2.0));
	col += vec3(0.6, 0.85, 1.0) * rim * 0.35 * exp(-max(r - core, 0.0) / 0.03) * (1.0 - hole);
	col += vec3(0.85, 0.95, 1.0) * heat * exp(-r / max(0.02 + 0.08 * heat, 0.001));
	col += vec3(0.8, 0.93, 1.0) * band * ring_amp * 6.0;
	// post: dims, drains, the lemon wash, speed lines, the vignette
	lum = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, vec3(lum) * vec3(0.9, 0.86, 0.8), p_dark * 0.75);
	col *= 1.0 - p_dark * 0.45;
	col = mix(col, col * vec3(1.06, 1.04, 0.84) + vec3(0.05, 0.05, 0.0), tint);
	float ang = atan(dp.y, dp.x) / 6.2831853 + 0.5;
	float cells = 150.0;
	float id = floor(ang * cells);
	float fr = fract(ang * cells);
	float on = step(0.66, h1(id));
	float wid = 0.06 + 0.2 * h1(id + 17.0);
	float wedge = 1.0 - smoothstep(wid * 0.5, wid * 0.5 + 0.05, abs(fr - 0.5));
	float start = clear * (0.8 + 0.7 * h1(id + 5.0));
	float ln = on * wedge * smoothstep(start, start + 0.18, rp);
	col = mix(col, vec3(1.0, 0.97, 0.9), ln * lines);
	col *= 1.0 - vignette * smoothstep(0.35, 0.95, rp);
	// both
	col = mix(col, vec3(1.0), flash);
	float ink = 1.0 - smoothstep(0.18, 0.32, dot(col, vec3(0.3, 0.59, 0.11)));
	col = mix(col, vec3(ink), impact);
	COLOR = vec4(col, 1.0);
}
