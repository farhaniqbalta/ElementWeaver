// Cracked ground: a dark dented crater with a lip of pushed-up dirt, and thick jagged cracks that branch
// as they run out, dark at the edges with a glowing seam inside that cools off. Put it on a horizontal
// PlaneMesh a few cm above the floor (1-particle layer, local_coords; no depth fade, it lies on geometry),
// or set `billboard` and use a QuadMesh for a camera-facing crack star (a hit in mid-air, a cast's release).
// The particle angle turns it and seeds the cracks. Looping: amount = 2, set fade_in.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://vfx/earth/spikes/common.gdshaderinc"

uniform vec4 hot : source_color = vec4(0.45, 0.92, 0.5, 1.0); // the glowing seam
uniform vec4 edge : source_color = vec4(0.16, 0.09, 0.06, 1.0); // the crack itself
uniform vec4 dirt : source_color = vec4(0.5, 0.38, 0.27, 0.9); // the crater's lip; alpha = how solid
uniform float count = 9.0; // main cracks
uniform float width = 0.05; // crack width at the centre, in quad half-widths
uniform float crater = 0.22; // crater radius, in quad half-widths (0 = none)
uniform float spread : hint_range(0.0, 1.0) = 0.15; // fraction of the lifetime the cracks need to run out
uniform float ease = 2.5; // higher = faster start, slower finish
uniform float glow_until : hint_range(0.0, 1.0) = 0.6; // fraction where the seams have cooled to dark
uniform float fade_from : hint_range(0.0, 1.0) = 0.6;
uniform float fade_to : hint_range(0.0, 1.0) = 1.0; // gone by this fraction of the lifetime
uniform float fade_in : hint_range(0.0, 0.5) = 0.0; // fades in over this fraction (looping layers cross-fade)
uniform float delay : hint_range(0.0, 0.9) = 0.0; // stays hidden for this fraction of the lifetime
uniform bool billboard = false;
uniform float toward_camera = 0.0; // billboard: drawn this far (m) nearer the camera (a crack across the front of a body)

varying float age;
varying flat float seed;
varying float turn;

void vertex() {
	age = FX_AGE;
	seed = floor(INSTANCE_CUSTOM.x * 10.0);
	turn = INSTANCE_CUSTOM.x;
	if (billboard) {
		FX_BILLBOARD_ROT(0.0)
		MODELVIEW_MATRIX[3].z += toward_camera;
	}
}

// One set of jagged radial cracks: returns (crack 0..1, seam 0..1).
vec2 cracks(vec2 p, float r, float n_cracks, float w0, float reach, float s) {
	float n = fract(atan(p.y, p.x) / TAU + turn / TAU) * n_cracks;
	float id = floor(n);
	float h1 = fx_hash(vec2(mod(id, n_cracks), 3.0 + s));
	float h2 = fx_hash(vec2(mod(id, n_cracks), 11.0 + s));
	float wobble = (fx_noise(vec2(r * 7.0, id * 5.0 + s)) - 0.5) * 0.8 + (fx_noise(vec2(r * 23.0, id * 3.0 + s)) - 0.5) * 0.25;
	float lateral = abs(fract(n) - 0.5 + wobble * smoothstep(0.0, 0.25, r)) * TAU / n_cracks * r;
	float len = mix(0.55, 0.97, h1) * reach;
	float w = w0 * mix(0.7, 1.2, h2) * clamp(1.0 - r / max(len, 0.001), 0.0, 1.0);
	float c = (1.0 - smoothstep(w * 0.75, w, lateral)) * step(r, len);
	float seam = (1.0 - smoothstep(w * 0.2, w * 0.4, lateral)) * step(r, len);
	return vec2(c, seam);
}

void fragment() {
	float t = clamp((age - delay) / (1.0 - delay), 0.0, 1.0);
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float reach = spread > 0.0 ? 1.0 - pow(1.0 - clamp(t / spread, 0.0, 1.0), ease) : 1.0;
	vec2 big = cracks(p, r, count, width, reach, seed);
	vec2 twig = cracks(p, r, count * 2.0, width * 0.55, reach * 0.8, seed + 31.0) * step(crater * 1.3 + 0.12, r); // branches further out
	float crack = max(big.x, twig.x);
	float seam = max(big.y, twig.y * 0.7);
	float lip_r = crater * mix(0.6, 1.0, clamp(t * 8.0, 0.0, 1.0)) * (1.0 + (fx_noise(p * 6.0 + seed) - 0.5) * 0.35);
	float hole = (1.0 - smoothstep(lip_r * 0.72, lip_r * 0.8, r)) * step(0.001, crater);
	float lip = (1.0 - smoothstep(lip_r * 0.98, lip_r * 1.1, r)) * (1.0 - hole) * step(0.001, crater);
	float heat = 1.0 - smoothstep(glow_until * 0.4, glow_until, t);
	vec3 col = mix(dirt.rgb, edge.rgb, max(hole, crack));
	col = mix(col, hot.rgb, max(seam * step(lip_r * 0.75, r), hole * (1.0 - smoothstep(0.0, lip_r * 0.6, r)) * 0.8) * heat);
	float a = max(max(crack, hole), lip * dirt.a);
	a *= step(delay, age) * (1.0 - smoothstep(fade_from, max(fade_to, fade_from + 0.001), t));
	if (fade_in > 0.0) {
		a *= smoothstep(0.0, fade_in, t);
	}
	if (billboard) {
		a *= FX_SOFT;
	}
	ALBEDO = col;
	ALPHA = a;
}
