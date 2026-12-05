// Air 05 wind body: one grid mesh (UV.x along the flow, UV.y across it) bent into a sweep bank, a dome or a gale column,
// shaded as layered silk veils: flow-stretched streaks, porous holes that grow as it disperses, denser where seen edge-on.
// Every motion is driven by uniforms from stage.gd (no TIME), so seek(t) is deterministic.
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform int shape = 0;            // 0 sweep, 1 dome, 2 gale
uniform float life = -1.0;        // seconds since release (negative while gathering)
uniform float gather = 0.35;      // seconds of gathering before release
uniform float span = 0.8;         // seconds from release until fully gone
uniform float clock = 0.0;        // absolute seconds, for flow scroll
uniform float seed = 0.0;
uniform float scale = 1.0;        // layer offset: radius / thickness multiplier
uniform float opacity = 0.5;
uniform float sharp = 0.0;        // 0 soft veil .. 1 thin streamlines
uniform float speed = 1.0;        // flow speed multiplier for this layer
uniform vec3 tint = vec3(0.84, 0.87, 0.9);
uniform float haze = 0.0;         // >0: this layer only bends what is behind it (pressure distortion), by this many UV units
uniform sampler2D screen : hint_screen_texture, filter_linear;

varying vec2 flow;                // streak-space coordinates
varying float fade;               // shape-level alpha (reveal, ends, dispersal)
varying float erode;              // hole threshold, 0 solid .. 1 gone


float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float s = 0.0, a = 0.5;
	for (int i = 0; i < 4; i++) { s += a * vnoise(p); p = p * 2.03 + vec2(17.3, 9.1); a *= 0.5; }
	return s;
}
float out_cubic(float x) { x = clamp(x, 0.0, 1.0); return 1.0 - pow(1.0 - x, 3.0); }
float out_quart(float x) { x = clamp(x, 0.0, 1.0); return 1.0 - pow(1.0 - x, 4.0); }

float built() { return clamp((life + gather) / gather, 0.0, 1.0); }   // 0..1 during gathering
float aged() { return clamp(life / span, 0.0, 1.0); }                // 0..1 after release

// A01: open crescent bank that grows along the palm's arc, then rolls forward and peels apart.
vec3 sweep(vec2 uv) {
	float g = built(), p = aged();
	float u = uv.x, v = uv.y;
	float a = mix(1.25, -1.0, u);                                     // right side round to front-left
	float body = pow(sin(PI * clamp(u, 0.0, 1.0)), 0.6) * (0.55 + 0.45 * u);
	float wob = fbm(vec2(u * 3.0 + seed, clock * 0.9)) - 0.5;
	float r = mix(0.7, 1.35, g) + 1.0 * out_cubic(p) + wob * 0.35;
	float w = (v - 0.5) * 1.9 * body * scale * mix(0.5, 1.0, g);
	float lip = smoothstep(0.35, 1.0, v);
	float roll = sin(v * 5.0 - clock * 9.0 * speed + u * 8.0 + seed) * 0.07 * body;
	vec3 dir = vec3(cos(a), 0.0, sin(a));
	vec3 pos = dir * (r + w) + vec3(1.7 * out_cubic(p), 0.0, 0.0);
	pos.y = 0.25 + 0.38 * lip * lip * body * scale + roll + 0.25 * (1.0 - g) + p * p * (0.5 * v + 0.2 * wob);
	pos += dir * p * p * (v - 0.3) * 0.8;                              // trailing currents separate outward
	return pos;
}

// A02: compact circulating ball at the torso that opens into a ground-hugging hemisphere, then thins and breaks outward.
vec3 dome(vec2 uv) {
	float g = built(), p = aged();
	float a = uv.x * 2.0 * PI;
	float k = out_quart(p / 0.35);                                     // expansion
	float e = mix(mix(-0.5 * PI, 0.5 * PI, uv.y), uv.y * 0.47 * PI, k);
	float lump = 0.09 * sin(a * 3.0 + clock * 2.2 * speed + seed) * sin(e * 2.5 + clock * 1.6 + seed)
		+ 0.12 * (fbm(vec2(a * 1.3 + seed, e * 2.0 - clock * 0.8)) - 0.5);
	float R = mix(mix(0.2, 0.5, g), 2.05, k) * scale * (1.0 + lump) + 0.45 * p * p;
	R *= 1.0 + 0.16 * pow(1.0 - uv.y, 4.0) * k;                         // skirt flares at the floor
	vec3 c = vec3(0.0, mix(0.95, 0.0, k), 0.0);
	return c + vec3(cos(a) * cos(e) * R, sin(e) * R * mix(1.0, 0.82, k), sin(a) * cos(e) * R);
}

// A03: roughly constant-width column from the palm with a drifting axis and a rounded tip; detaches and breaks from the caster end.
vec3 gale(vec2 uv) {
	float g = built();
	float lf = max(life, 0.0);
	float head = 0.6 + mix(0.25 * g, 5.6 * out_cubic(lf / 0.38), step(0.0, life)) + max(lf - 0.38, 0.0) * 1.6;
	float tail = 0.6 + max(lf - 0.3, 0.0) * 6.0;
	tail = min(tail, head - 0.05);
	float x = mix(tail, head, uv.x);
	float len = head - tail;
	float s = clamp((uv.x - 1.0) * len / 0.55 + 1.0, 0.0, 1.0);         // last 0.55 m round off into the tip
	float r = mix(0.18, 0.5, max(g, step(0.0, life))) * scale;
	r *= 1.0 + 0.14 * sin(x * 2.3 - clock * 11.0 * speed + uv.y * 6.28 + seed) + 0.16 * (fbm(vec2(x * 0.8 - clock * 3.0, seed)) - 0.5)
		+ 0.22 * (fbm(vec2(x * 2.6 - clock * 6.0 * speed, uv.y * 5.0 + seed)) - 0.5)    // torn, re-forming edges
		+ 0.2 * sin(x * 1.6 - clock * 7.0 + seed);                                         // sections swell and pinch as they travel
	r *= sqrt(max(1.0 - s * s, 0.0)) * mix(0.82, 1.0, smoothstep(0.0, 0.5, x - tail + 0.2));
	float ph = uv.y * 2.0 * PI + x * 1.2 * speed;
	vec3 axis = vec3(x, 1.0 + 0.2 * sin(x * 1.4 - clock * 5.0 + seed) * smoothstep(0.6, 2.0, x),
		0.32 * sin(x * 0.9 - clock * 3.7 + seed * 0.5) * smoothstep(0.6, 2.5, x));
	return axis + vec3(0.0, cos(ph) * r, sin(ph) * r);
}

vec3 place(vec2 uv) {
	if (shape == 0) return sweep(uv);
	if (shape == 1) return dome(uv);
	return gale(uv);
}

void vertex() {
	vec2 uv = UV;
	vec3 pos = place(uv);
	vec3 du = place(uv + vec2(0.004, 0.0)) - pos;
	vec3 dv = place(uv + vec2(0.0, 0.004)) - pos;
	NORMAL = normalize(cross(du, dv) + vec3(1e-5));
	VERTEX = pos;
	float g = built(), p = aged();
	float t = clock * speed;
	if (shape == 0) {
		flow = vec2(uv.x * 5.0 - t * 2.2, uv.y * 0.9);   // few bands across, so the bank reads as one body, not stacked crescents
		fade = smoothstep(g + 0.02, g - 0.2, uv.x) * smoothstep(0.0, 0.18, uv.y) * smoothstep(1.0, 0.8, uv.y) * smoothstep(0.0, 0.08, uv.x) * smoothstep(1.0, 0.88, uv.x);
		erode = smoothstep(0.25, 1.0, p) * (0.75 + 0.35 * (1.0 - uv.y));
	} else if (shape == 1) {
		flow = vec2(uv.x * 7.0 - t * 0.9 + uv.y * 2.5, uv.y * 3.0 - t * 0.6);
		fade = smoothstep(0.0, 0.05, uv.y) * smoothstep(1.0, 0.85, uv.y);
		erode = smoothstep(0.3, 1.0, p) * (0.7 + 0.5 * uv.y);           // crown opens first
	} else {
		float lf = max(life, 0.0);
		flow = vec2(uv.x * 7.0 - t * 4.0, uv.y * 3.0 + uv.x * 2.0 - t * 2.6);
		float fray = 0.12 + 0.18 * fbm(vec2(uv.y * 6.0 + seed, clock * 2.0)) + 0.25 * smoothstep(0.3, 0.7, lf);
		fade = smoothstep(0.0, fray, uv.x) * smoothstep(1.0, 0.97, uv.x);
		erode = smoothstep(0.35, 1.0, p) * (0.6 + 0.6 * (1.0 - uv.x)) + smoothstep(0.3, 0.6, lf) * 0.35 * (1.0 - smoothstep(0.0, 0.35, uv.x));
	}
	fade *= smoothstep(0.0, 0.25, g) * (1.0 - smoothstep(0.85, 1.0, p));
}

void fragment() {
	vec2 warp = vec2(fbm(flow * 0.6 + seed), fbm(flow * 0.6 + seed + 7.7)) - 0.5;
	float streak = fbm(vec2(flow.x * 0.7 + warp.x * 1.6, flow.y * 5.0 + warp.y * 1.2));
	float lo = mix(0.22, 0.52, sharp), hi = mix(0.62, 0.6, sharp);
	float dens = smoothstep(lo, hi, streak);
	float holes = fbm(flow * vec2(1.1, 3.0) + seed * 3.1 + 40.0);
	float keep = smoothstep(erode * 0.85, erode * 0.85 + 0.22, holes);
	float edge_on = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float rim = mix(0.75, 1.0, pow(edge_on, 1.3));
	float a = opacity * dens * keep * fade * rim;
	vec3 shadow = tint * vec3(0.62, 0.66, 0.72);
	vec3 col = mix(shadow, tint, smoothstep(0.35, 0.8, streak));
	col = mix(col, vec3(0.97, 0.98, 1.0), smoothstep(0.7, 0.9, streak) * (0.5 + 0.5 * sharp));
	col += vec3(-0.02, 0.0, 0.03) * edge_on;                           // faint cool pearl at grazing angles
	if (haze > 0.0) {
		float m = smoothstep(0.3, 0.7, streak) * keep * fade * pow(edge_on, 0.7);
		ALBEDO = texture(screen, SCREEN_UV + warp * haze * m).rgb;
		ALPHA = m;
	} else {
		ALBEDO = col;
		ALPHA = clamp(a, 0.0, 1.0);
	}
}
