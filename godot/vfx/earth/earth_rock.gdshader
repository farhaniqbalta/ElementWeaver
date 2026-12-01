// Faceted rock for a low-poly SphereMesh (radial_segments = 6, rings = 3): each rock gets its own lumpy
// shape (its vertices are pushed in and out by a per-particle seed), flat facets in three earth tones lit
// from above (lit ochre tops, brown sides, dark umber underneath), so it reads the same from every side and
// in every renderer, on dark and on light ground. Opaque.
// glow.a > 0 adds glowing veins (a spell rock) that cool off by glow_until; flash > 0 starts it all glow.
// It tumbles round its own axis (spin turns a second, plus the particle angle), pops in over `grow`, then
// shrinks away from shrink_from, or breaks up in pieces from crumble_from.
// Seed: give the particles anim_offset_min = 0.0, anim_offset_max = 1.0 (INSTANCE_CUSTOM.z), or every rock has the same shape.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec4 light : source_color = vec4(0.74, 0.58, 0.41, 1.0);
uniform vec4 mid : source_color = vec4(0.47, 0.34, 0.24, 1.0);
uniform vec4 dark : source_color = vec4(0.24, 0.17, 0.12, 1.0);
uniform vec4 glow : source_color = vec4(0.45, 0.92, 0.5, 0.0); // vein colour; alpha = strength (0 = plain rock)
uniform float glow_until : hint_range(0.0, 2.0) = 1.0; // fraction of the lifetime where the veins have cooled off (2 = never: the boulder)
uniform float flash : hint_range(0.0, 1.0) = 0.0; // all glow colour for this fraction of the lifetime
uniform float lumpy : hint_range(0.0, 0.8) = 0.45; // how far the vertices are pushed in and out
uniform vec3 stretch = vec3(1.0, 0.8, 1.0); // the rock's proportions (shards: tall y; crust plates: flat y)
uniform float spin = 0.6; // tumbling, turns per second (each rock its own way round)
uniform float grow : hint_range(0.0, 1.0) = 0.0; // fraction of the lifetime it needs to pop in (0 = full size at once)
uniform float shrink_from : hint_range(0.0, 1.0) = 0.8; // fraction of the lifetime where it starts to shrink away (1 = never)
uniform float shrink_to : hint_range(0.0, 1.0) = 1.0; // and is gone
uniform float crumble_from : hint_range(0.0, 1.0) = 1.0; // fraction where it starts to break up in pieces instead (1 = never)
uniform float chunks = 14.0; // pieces per metre when it crumbles
uniform float delay : hint_range(0.0, 0.9) = 0.0; // stays hidden for this fraction of the lifetime
uniform bool upright = false; // turn only round the rock's own Y (crust plates keep their flat side out)
// Slabs of ground heaving (flat plates with upright on): each tips up round its own level axis by up to `tilt` radians
// and lifts `rise` m, easing up over tilt_up of the lifetime, then drops back flat by tilt_back (0 = it stays up).
uniform float tilt = 0.0;
uniform float rise = 0.0;
uniform float tilt_up : hint_range(0.0, 1.0) = 0.1;
uniform float tilt_back : hint_range(0.0, 1.0) = 0.0;

varying float t;
varying flat float seed;
varying vec3 pos;
varying float ground_y; // the game layer has no floor to hide buried rock

float hash3(vec3 c) {
	return fract(sin(dot(c, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

float noise3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(hash3(i + vec3(0.0, 1.0, 0.0)), hash3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
			mix(mix(hash3(i + vec3(0.0, 0.0, 1.0)), hash3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(hash3(i + vec3(0.0, 1.0, 1.0)), hash3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}

void vertex() {
	float age = clamp(INSTANCE_CUSTOM.y / max(INSTANCE_CUSTOM.w, 0.001), 0.0, 1.0);
	t = clamp((age - delay) / (1.0 - delay), 0.0, 1.0);
	seed = floor(INSTANCE_CUSTOM.z * 997.0);
	vec3 dir = normalize(VERTEX + vec3(0.0, 0.00001, 0.0));
	float bump = hash3(floor(dir * 5.0 + 0.5) + seed); // same for the duplicate vertices on the mesh's seams
	vec3 shape = stretch * mix(vec3(0.75, 0.7, 0.75), vec3(1.2, 1.1, 1.2), vec3(hash3(vec3(seed, 1.0, 0.0)), hash3(vec3(seed, 2.0, 0.0)), hash3(vec3(seed, 3.0, 0.0))));
	pos = VERTEX * (1.0 - lumpy * 0.6 + lumpy * bump) * shape;
	vec3 axis = upright ? vec3(0.0, 1.0, 0.0) : normalize(vec3(hash3(vec3(seed, 4.0, 0.0)), hash3(vec3(seed, 5.0, 0.0)), hash3(vec3(seed, 6.0, 0.0))) - 0.5 + vec3(0.0, 0.0, 0.001));
	float a = INSTANCE_CUSTOM.x + seed + TIME * spin * TAU * (hash3(vec3(seed, 7.0, 0.0)) < 0.5 ? -1.0 : 1.0);
	vec3 v = pos * cos(a) + cross(axis, pos) * sin(a) + axis * dot(axis, pos) * (1.0 - cos(a)); // turned round the axis
	if (tilt > 0.0 || rise > 0.0) {
		float heave = 1.0 - pow(1.0 - clamp(t / max(tilt_up, 0.001), 0.0, 1.0), 3.0);
		float back = tilt_back > tilt_up ? clamp((t - tilt_up) / (tilt_back - tilt_up), 0.0, 1.0) : 0.0;
		heave *= 1.0 - back * back; // drops back like a weight
		float b = tilt * heave * mix(0.6, 1.0, hash3(vec3(seed, 10.0, 0.0)));
		float h = hash3(vec3(seed, 11.0, 0.0)) * TAU;
		vec3 ax = vec3(cos(h), 0.0, sin(h));
		v = v * cos(b) + cross(ax, v) * sin(b) + ax * dot(ax, v) * (1.0 - cos(b));
		v.y += rise * heave;
	}
	float k = grow > 0.0 ? clamp(t / grow, 0.0, 1.0) : 1.0;
	float size = (1.0 - pow(1.0 - k, 3.0)) * (1.0 - smoothstep(shrink_from, max(shrink_to, shrink_from + 0.001), t)) * step(delay, age);
	VERTEX = v * size;
	ground_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	if (ground_y < 0.0) {
		discard;
	}
	float burn = clamp((t - crumble_from) / max(1.0 - crumble_from, 0.001), 0.0, 1.0);
	if (burn > 0.0 && hash3(floor(pos * chunks) + 0.5 + seed) < burn * 1.2) {
		discard; // breaks up in pieces
	}
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); // facet normal, view space
	n = n.z < 0.0 ? -n : n;
	float d = dot(n, normalize((VIEW_MATRIX * vec4(-0.35, 1.0, 0.25, 0.0)).xyz)) + (hash3(vec3(seed, 8.0, 0.0)) - 0.5) * 0.2;
	vec3 col = d > 0.55 ? light.rgb : (d > 0.0 ? mid.rgb : dark.rgb);
	col *= mix(0.86, 1.08, hash3(vec3(seed, 9.0, 0.0))); // no two rocks quite the same colour
	float vn = noise3(pos * 22.0 + seed);
	float vein = 1.0 - smoothstep(0.035, 0.07, abs(vn - 0.5));
	float hot = glow.a * (1.0 - smoothstep(glow_until * 0.5, glow_until, t));
	col = mix(col, mix(glow.rgb, vec3(0.86, 1.0, 0.88), 1.0 - smoothstep(0.0, 0.035, abs(vn - 0.5))), vein * hot);
	ALBEDO = mix(col, glow.rgb, step(t, flash) * step(0.0001, flash));
}
