// Lightning 06 · a magic circle, one for each charge level: a double outer ring, a band of runes, a hexagram and an inner
// ring with spokes, drawn in Lightning 01's white and lemon, additive. A quad 2 × 2 (UV -1..1 across the circle) set
// across the throw. Instance custom data: x spin (radians), y strength, z how far it has traced in (0..1, round from the
// top), w heat (pushes it toward white).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://vfx/fusion/srgb.gdshaderinc"

uniform vec3 core_col = vec3(1.0, 1.0, 0.97);
uniform vec3 halo_col = vec3(1.0, 0.95, 0.45);
varying vec4 data;

void vertex() {
	data = INSTANCE_CUSTOM;
}

float hash(float n) { return fract(sin(n * 12.9898 + 4.1414) * 43758.5453); }

// a line of half-width w at distance d, sharp, with a soft glow round it
vec2 stroke(float d, float w, float px) {
	float line = 1.0 - smoothstep(w, w + px * 1.5, abs(d));
	float glow = exp(-abs(d) / (w * 4.0 + 0.012));
	return vec2(line, glow);
}

// distance to the sides of a regular polygon with n sides inscribed in a circle of radius R
float polygon(vec2 p, float n, float R) {
	float a = atan(p.y, p.x);
	float seg = 6.2831853 / n;
	float k = mod(a + seg * 0.5, seg) - seg * 0.5;
	return length(p) * cos(k) - R * cos(3.14159265 / n);
}

mat2 rot(float a) { return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))); }

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float px = fwidth(uv.x) + 1e-4;
	float r = length(uv);
	if (r > 1.05) discard;
	float spin = data.x;
	float strength = data.y;
	float reveal = data.z;
	// the trace: round from the top, clockwise
	float around = fract(atan(uv.x, uv.y) / 6.2831853 + 1.0);
	float traced = smoothstep(reveal, reveal - 0.02, around) * step(0.001, reveal);
	vec2 acc = vec2(0.0);
	// the double outer ring
	acc += stroke(r - 0.95, 0.018, px) * traced;
	acc += stroke(r - 0.88, 0.008, px) * traced;
	// the band of runes between 0.72 and 0.85, turning with the spin
	vec2 q = rot(spin) * uv;
	float aq = fract(atan(q.y, q.x) / 6.2831853 + 1.0);
	float cells = 28.0;
	float cell = floor(aq * cells);
	float u = fract(aq * cells) - 0.5; // across the rune
	float v = (r - 0.785) / 0.05; // up the rune, -1..1
	float h = hash(cell + 3.0);
	float rune = 0.0;
	if (abs(v) < 1.0 && abs(u) < 0.36) {
		rune = max(rune, (1.0 - smoothstep(0.06, 0.12, abs(u))) * step(0.25, h)); // a stem
		rune = max(rune, (1.0 - smoothstep(0.1, 0.2, abs(v - 0.8))) * step(0.5, fract(h * 7.0)) * step(abs(u), 0.3)); // a top bar
		rune = max(rune, (1.0 - smoothstep(0.1, 0.2, abs(v + 0.8))) * step(0.5, fract(h * 13.0)) * step(abs(u), 0.3)); // a foot
		rune = max(rune, (1.0 - smoothstep(0.06, 0.13, abs(u - v * 0.3))) * step(0.6, fract(h * 29.0))); // a slash
		rune *= step(0.12, fract(h * 3.7)); // a few gaps
	}
	acc += vec2(rune, rune * 0.6) * traced * smoothstep(0.0, 0.25, reveal);
	acc += stroke(r - 0.7, 0.007, px) * traced;
	// the hexagram, turning the other way
	vec2 s = rot(-spin * 1.6) * uv;
	float tri = min(abs(polygon(s, 3.0, 0.68)), abs(polygon(rot(3.14159265 / 3.0) * s, 3.0, 0.68)));
	acc += stroke(tri, 0.008, px) * smoothstep(0.35, 0.8, reveal) * step(r, 0.7);
	// the inner ring and its spokes
	acc += stroke(r - 0.3, 0.012, px) * smoothstep(0.6, 1.0, reveal);
	vec2 w = rot(spin * 2.2) * uv;
	float aw = atan(w.y, w.x);
	float spoke = abs(sin(aw * 4.0)) * r;
	acc += stroke(spoke, 0.006, px) * step(r, 0.3) * step(0.08, r) * smoothstep(0.75, 1.0, reveal);
	// a faint fill, brighter at the centre
	float fill = (1.0 - smoothstep(0.0, 0.95, r)) * 0.08 * traced;
	float heat = clamp(data.w, 0.0, 1.0);
	vec3 col = mix(halo_col, core_col, clamp(acc.x * (0.5 + 0.5 * heat), 0.0, 1.0));
	// game (as M6.4f's fusion glow): the overlay is transparent, so alpha follows the light (its dark parts add none,
	// a box otherwise) and the colour is divided by it so blend_add (x alpha) adds the same light; the lab's colours are
	// sRGB as written in Compatibility, so their hues go through to_linear for the Mobile renderer (the falloffs stay as drawn).
	vec3 light = (to_linear(col) * acc.x * 1.1 + to_linear(halo_col) * (acc.y * 0.35 + fill)) * strength;
	float a = clamp(max(light.r, max(light.g, light.b)), 0.0, 1.0);
	ALBEDO = light / max(a, 0.001);
	ALPHA = a;
}
