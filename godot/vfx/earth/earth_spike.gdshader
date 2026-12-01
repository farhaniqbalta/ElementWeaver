// Jagged stone spike for a CylinderMesh (top_radius = bottom_radius, radial_segments = 6, rings = 3, no caps):
// the shader tapers it to a crooked point, knocks every vertex in or out so the sides are rough rock, not a
// clean crystal, and shades the facets in three earth tones with darker strata bands and glowing cracks
// that run up from the foot (glow.a). Lit from above, so it reads the same from every side. Opaque.
// The spike stands on the particle's origin and points along its +Y (aim many-particle layers like
// ice_spike.gdshader: particle_flag_align_y, a tiny velocity, no gravity). It thrusts up out of the ground,
// holds, then crumbles from the tip down and sinks a little.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec4 light : source_color = vec4(0.74, 0.58, 0.41, 1.0);
uniform vec4 mid : source_color = vec4(0.47, 0.34, 0.24, 1.0);
uniform vec4 dark : source_color = vec4(0.24, 0.17, 0.12, 1.0);
uniform vec4 glow : source_color = vec4(0.45, 0.92, 0.5, 1.0); // cracks; alpha = strength
uniform float glow_until : hint_range(0.0, 1.0) = 0.6; // fraction of the lifetime where the cracks have cooled off
uniform float height = 1.0; // the mesh's height
uniform float base : hint_range(0.0, 1.5) = 1.0; // width at the foot against the mesh radius
uniform float taper = 1.5; // above 1 it stays wide longer, then comes to a point (1 = a straight cone)
uniform float jag : hint_range(0.0, 0.6) = 0.35; // how rough the sides are
uniform float bend : hint_range(0.0, 0.5) = 0.12; // how crooked, in mesh radii per row
uniform float strata = 7.0; // dark bands along its height (0 = none)
uniform float erupt : hint_range(0.0, 1.0) = 0.1; // fraction of the lifetime it needs to thrust up (0 = full size at once)
uniform float crumble_from : hint_range(0.0, 1.0) = 0.7; // fraction where it starts to break up (1 = never)
uniform float chunks = 7.0; // pieces along its height when it crumbles
uniform float delay : hint_range(0.0, 0.9) = 0.0; // stays hidden for this fraction of the lifetime

varying float t;
varying float along;
varying flat float seed;
varying vec3 pos;
varying float ground_y; // the game layer has no floor to hide buried rock

float hash3(vec3 c) {
	return fract(sin(dot(c, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void vertex() {
	float age = clamp(INSTANCE_CUSTOM.y / max(INSTANCE_CUSTOM.w, 0.001), 0.0, 1.0);
	t = clamp((age - delay) / (1.0 - delay), 0.0, 1.0);
	seed = floor(INSTANCE_CUSTOM.x * 37.0);
	along = clamp(VERTEX.y / height + 0.5, 0.0, 1.0); // 0 foot, 1 tip
	float row = floor(along * 8.0 + 0.5);
	float side = floor((atan(VERTEX.z, VERTEX.x) / TAU + 0.5) * 6.0 + 0.5);
	side = mod(side, 6.0); // the seam's two copies get the same knock
	float knock = 1.0 + (hash3(vec3(row, side, seed)) - 0.5) * 2.0 * jag * step(along, 0.99);
	float width = mix(base, 0.0, pow(along, taper)) * knock;
	vec2 lean = (vec2(hash3(vec3(row, 7.0, seed)), hash3(vec3(row, 9.0, seed))) - 0.5) * bend * 2.0 * along;
	float k = erupt > 0.0 ? clamp(t / erupt, 0.0, 1.0) : 1.0;
	float up = (1.0 - pow(1.0 - k, 3.0)) * step(delay, age);
	float shown = step(delay, age); // nothing at all before its delay (not a flat glowing disc)
	float burn = clamp((t - crumble_from) / max(1.0 - crumble_from, 0.001), 0.0, 1.0);
	pos = vec3(VERTEX.x * width + lean.x * 0.25, along * height, VERTEX.z * width + lean.y * 0.25);
	VERTEX = vec3(pos.x * mix(0.6, 1.0, up), pos.y * up - burn * 0.25 * height, pos.z * mix(0.6, 1.0, up)) * shown;
	ground_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	if (ground_y < 0.0) {
		discard;
	}
	float burn = clamp((t - crumble_from) / max(1.0 - crumble_from, 0.001), 0.0, 1.0);
	if (burn > 0.0 && hash3(floor(pos * chunks / height) + 0.5 + seed) * 0.6 + (1.0 - along) * 0.7 < burn * 1.4) {
		discard; // crumbles in chunks, the tip first
	}
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); // facet normal, view space
	n = n.z < 0.0 ? -n : n;
	float d = dot(n, normalize((VIEW_MATRIX * vec4(-0.4, 0.8, 0.45, 0.0)).xyz)) + (along - 0.5) * 0.15;
	vec3 col = d > 0.55 ? light.rgb : (d > 0.0 ? mid.rgb : dark.rgb);
	float band = strata > 0.0 ? step(0.72, fract(along * strata + hash3(vec3(floor(along * strata), seed, 3.0)) * 0.3)) : 0.0;
	col = mix(col, col * 0.62, band);
	float w = fract(pos.x * 9.0 + pos.z * 7.0 + sin(along * 23.0 + seed) * 0.6); // wandering seams up the sides
	float crack = (1.0 - smoothstep(0.03, 0.07, abs(w - 0.5))) * (1.0 - smoothstep(0.25, 0.75, along));
	float hot = glow.a * (1.0 - smoothstep(glow_until * 0.5, glow_until, t));
	col = mix(col, glow.rgb, crack * hot);
	col = mix(col, glow.rgb, step(t, 0.018) * step(0.0001, erupt) * 0.35); // one hot frame as it breaks out
	ALBEDO = col;
}
