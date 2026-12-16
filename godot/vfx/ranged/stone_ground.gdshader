// Earth 21's ground (lab orbiting-stones/ground.gdshader), one mark per quad instead of one floor plane:
// a flying stone's blob shadow, a cracked scar, and a burst's shockwave ring. UV spans 2 * half units.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

instance uniform float half_size = 1.0; // units
instance uniform vec2 shadow = vec2(0.0); // radius, strength
instance uniform vec2 torn = vec2(0.0); // scar radius, strength
instance uniform vec2 wave = vec2(-1.0, 0.1); // age in ticks (< 0 off), splash radius
instance uniform float seed = 0.0;

float hash(vec2 q) {
	vec3 r = fract(vec3(q.xyx) * 0.1031);
	r += dot(r, r.yzx + 33.33);
	return fract((r.x + r.y) * r.z);
}

float vnoise(vec2 q) {
	vec2 i = floor(q), f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 q) {
	return vnoise(q) * 0.5 + vnoise(q * 2.03 + 17.0) * 0.3 + vnoise(q * 4.1 + 43.0) * 0.2;
}

// A torn-up patch of ground with cracks running out of it: returns (patch, crack).
vec2 scar(vec2 q, float r, float s) {
	float d = length(q) / r;
	float n = fbm(q * 7.0 + s * 13.0);
	float patch = 1.0 - smoothstep(0.7, 0.95, d + (n - 0.5) * 0.45);
	float a = atan(q.y, q.x) / 6.2832 * 7.0 + s * 3.7 + 0.35 * (fbm(q * 5.0 + s) - 0.5) * d;
	float k = fract(a);
	float off = min(k, 1.0 - k) * 0.8976 * length(q);
	float reach = 1.35 + 0.6 * hash(vec2(floor(a), s));
	float crack = (1.0 - smoothstep(0.006, 0.016, off)) * (1.0 - smoothstep(reach - 0.3, reach, d)) * step(0.5, d);
	return vec2(patch, crack);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * half_size;
	vec3 col = vec3(0.149, 0.137, 0.122); // #26231f
	float alpha = 0.0;
	if (shadow.y > 0.0) {
		alpha = (1.0 - smoothstep(0.3, 1.0, length(p) / shadow.x)) * shadow.y;
	}
	if (torn.y > 0.0) {
		vec2 m = scar(p, torn.x, seed);
		float rim = smoothstep(0.55, 0.95, length(p) / torn.x) * m.x; // lighter broken lip round the hole
		col = mix(col, vec3(0.10, 0.09, 0.08), m.x * (1.0 - rim) * torn.y);
		alpha = max(alpha, max(m.x * 0.78, m.y * 0.9) * torn.y);
	}
	if (wave.x >= 0.0 && wave.x < 22.0) { // out to the splash radius in about 6 ticks, dark cracks behind it
		float k = 1.0 - pow(1.0 - clamp(wave.x / 6.0, 0.0, 1.0), 2.0);
		float d = length(p) + (fbm(p * 6.0 + seed) - 0.5) * 0.08;
		float r = wave.y * (0.25 + 0.75 * k);
		float band = (1.0 - smoothstep(0.0, 0.05 + 0.04 * k, abs(d - r))) * (1.0 - smoothstep(6.0, 22.0, wave.x));
		col = mix(col, vec3(0.74, 0.58, 0.41), band * 0.85);
		alpha = max(alpha, band * 0.75);
		vec2 m = scar(p, wave.y * 0.9, seed + 20.0);
		alpha = max(alpha, m.y * 0.6 * step(length(p), r) * (1.0 - smoothstep(10.0, 22.0, wave.x)));
	}
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 0.95);
}
