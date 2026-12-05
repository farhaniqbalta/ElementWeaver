// Fire 15 shared flame-tongue shape. A camera-facing quad stretched along its world motion:
// transform basis x = motion direction * length, basis y length = width.
// INSTANCE_CUSTOM: r life 0..1, g heat 0..1, b seed, a unused. COLOR.a opacity.
varying vec4 cust;
varying float opacity;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float s = 0.0, a = 0.5;
	for (int i = 0; i < 4; i++) { s += vnoise(p) * a; p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; }
	return s / 0.9375;
}

void tongue_vertex(mat4 model, mat4 view, mat4 proj, vec3 vtx, out vec4 pos) {
	vec3 ax = model[0].xyz;
	float len = length(ax), wid = length(model[1].xyz);
	vec4 center = view * vec4(model[3].xyz, 1.0);
	vec2 d = (view * vec4(ax, 0.0)).xy;
	// motion straight at the camera: fall back to screen-up so it never collapses
	d = length(d) > 1e-4 * len ? normalize(d) : vec2(0.0, 1.0);
	float fore = clamp(length((view * vec4(ax, 0.0)).xy) / max(len, 1e-4), 0.35, 1.0);
	vec2 off = d * vtx.x * len * fore + vec2(-d.y, d.x) * vtx.y * wid;
	pos = proj * (center + vec4(off, 0.0, 0.0));
}

// density of one tongue: rounded head at +u, ragged streaks trailing back to -u, flowing backward over time
float tongue_density(vec2 uv01, float time, float life, float seed) {
	float u = uv01.x * 2.0 - 1.0;   // -1 tail .. +1 head
	float v = uv01.y * 2.0 - 1.0;
	float t = time * 2.2 + seed * 31.0;
	float streak = fbm(vec2(u * 1.3 + t, v * 3.2 + seed * 7.0));
	float roll = fbm(vec2(u * 2.6 + t * 1.6, v * 2.0 - t * 0.5 + seed));
	// width tapers toward the tail, with noise biting tongues out of it
	float half_w = mix(0.25, 0.95, smoothstep(-1.0, 0.45, u)) * (0.75 + 0.5 * streak);
	float head = 1.0 - smoothstep(0.55, 1.0, u + 0.25 * (roll - 0.5));
	float tail = smoothstep(-1.0, -0.2, u + 0.6 * (streak - 0.5));
	float across = 1.0 - smoothstep(0.0, half_w, abs(v));
	// strong internal contrast: hot rolling cells and cooler folds survive the overlap of many tongues
	float cells = fbm(vec2(u * 3.4 + t * 1.2, v * 3.4 + seed * 3.0) + 1.5 * vec2(roll, streak));
	float d = across * head * tail * (0.2 + 1.5 * cells * cells) * (0.6 + 0.6 * roll);
	// burning out: thin parts go first, so it breaks into separate licks
	float thr = life * life * 0.75;
	return smoothstep(thr, thr + 0.25, d);
}
