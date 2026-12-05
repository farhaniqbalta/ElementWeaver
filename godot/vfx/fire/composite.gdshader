// Fire 15 composite: colours the accumulated flame density with one fire ramp, so overlapping
// tongues merge into a single body: translucent dark red at thin edges, gold body, white only at the core.
shader_type canvas_item;
render_mode blend_premul_alpha;

uniform float edge_lo = 0.04;      // density where fire starts to show
uniform float edge_hi = 0.09;      // density where it is fully opaque
uniform float core_at = 0.62;      // density for white-hot core
uniform float wobble = 0.004;      // heat shimmer distortion, screen fraction
uniform float licks = 0.03;        // edge licking distortion, screen fraction
uniform float glow = 0.6;         // strength of the soft glow around the white-hot core only
uniform float glow_from = 0.5;     // density where the core starts to glow
uniform vec3 glow_tint = vec3(1.0, 0.62, 0.26);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

vec3 ramp(float t) {
	vec3 c = mix(vec3(0.3, 0.04, 0.02), vec3(0.78, 0.17, 0.04), smoothstep(0.0, 0.25, t));
	c = mix(c, vec3(0.98, 0.42, 0.08), smoothstep(0.2, 0.45, t));
	c = mix(c, vec3(1.0, 0.66, 0.2), smoothstep(0.42, 0.68, t));
	c = mix(c, vec3(1.0, 0.86, 0.5), smoothstep(0.66, 0.88, t));
	return mix(c, vec3(1.0, 0.98, 0.9), smoothstep(0.88, 1.0, t));
}

void fragment() {
	vec2 q = UV * vec2(32.0, 18.0);
	vec2 off = vec2(vnoise(q + vec2(0.0, TIME * 3.0)), vnoise(q + vec2(7.3, -TIME * 2.6))) - 0.5;
	// thin fire licks: the edge is pulled by upward-scrolling noise, the dense core barely moves
	float D0 = texture(TEXTURE, UV).r;
	vec2 lq = UV * vec2(48.0, 20.0) + vec2(0.0, TIME * 4.0);
	vec2 lick = vec2(vnoise(lq) - 0.5, vnoise(lq * 1.7 + 3.1)) * vec2(0.6, 1.0);
	float edgy = 1.0 - smoothstep(0.05, 0.4, D0);
	vec4 a = texture(TEXTURE, UV + off * wobble + lick * licks * edgy);
	float D = a.r;
	float H = a.g / max(a.r, 1e-4);
	float T = smoothstep(edge_lo, core_at, D) * mix(0.55, 1.0, H);
	float alpha = smoothstep(edge_lo, edge_hi, D);
	// core glow: blur only the hottest density over two rings of taps, so the halo comes from the core, not the edges
	vec2 px = TEXTURE_PIXEL_SIZE;
	float g1 = 0.0, g2 = 0.0;
	for (int i = 0; i < 12; i++) {
		float an = float(i) * 0.5236 + 0.26;
		vec2 dir = vec2(cos(an), sin(an));
		g1 += smoothstep(glow_from, 0.9, texture(TEXTURE, UV + dir * px * 22.0).r);
		g2 += smoothstep(glow_from, 0.9, texture(TEXTURE, UV + dir * px * 60.0).r);
	}
	float core = smoothstep(glow_from, 0.9, D);
	float halo = (core * 0.5 + g1 / 12.0 * 0.6 + g2 / 12.0 * 0.4) * glow;
	COLOR = vec4(ramp(T) * alpha + glow_tint * halo * (1.0 - 0.6 * alpha), alpha);
}
