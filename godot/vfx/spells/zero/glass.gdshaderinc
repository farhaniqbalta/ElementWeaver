// Ice 01 · the frozen screen: the pane of ice the frame freezes into, shared by post.gdshader (the pane whole) and
// shard.gdshader (its pieces). Frost ferns creep in from the edges of the frame (`frost`), a light glaze of frost
// covers it all (`glaze`) and a glint sweeps across it (`sheen`). The cracks run out from `crack_at` along the
// borders between the Voronoi cells of `sites` (screen UV), the same cells the pane breaks into, out to `crack`
// (frame heights). Screen lengths are in frame heights; x is scaled by `aspect`.
uniform vec2 sites[36];
uniform float frost = 0.0;
uniform float glaze = 0.0;
uniform float sheen = -3.0;
uniform float crack = 0.0;
uniform vec2 crack_at = vec2(0.5);
uniform float aspect = 1.3333;

float g_hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float g_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	return mix(mix(g_hash(i), g_hash(i + vec2(1, 0)), u.x), mix(g_hash(i + vec2(0, 1)), g_hash(i + vec2(1, 1)), u.x), u.y);
}
float g_fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { s += g_noise(p) * a; p = p * 2.07 + vec2(3.1, 1.3); a *= 0.5; } return s / 0.96875; }

// how thick the frost is on the pane at uv (0..1)
float frost_density(vec2 uv) {
	vec2 p = uv * vec2(aspect, 1.0);
	float edge = min(min(uv.x, 1.0 - uv.x) * aspect, min(uv.y, 1.0 - uv.y));
	float n = g_fbm(p * 2.6);
	float reach = frost * 0.16 * (0.55 + 0.9 * n);
	float r1 = 1.0 - abs(2.0 * g_fbm(p * 6.0 + 3.1) - 1.0);
	float r2 = 1.0 - abs(2.0 * g_fbm(p * 17.0 + 7.7) - 1.0);
	float r3 = 1.0 - abs(2.0 * g_fbm(p * 41.0 + 1.9) - 1.0);
	float fern = pow(r1, 4.0) * 0.6 + pow(r2, 6.0) * 0.5 + pow(r3, 8.0) * 0.35;
	float cover = 1.0 - smoothstep(reach * 0.55, reach, edge);
	float thick = 1.0 - smoothstep(0.0, reach * 0.45 + 1e-4, edge);
	float d = cover * (0.25 + 0.75 * fern) + thick * 0.35;
	// fern fingers reaching in past the cover
	d = max(d, (1.0 - smoothstep(reach, reach * 1.5 + 0.02, edge)) * pow(r1, 8.0) * 0.9 * step(0.001, frost));
	d += glaze * (0.08 + 0.35 * pow(r2, 6.0));
	return clamp(d, 0.0, 1.0);
}

// distance (frame heights) from uv to the nearest border of its Voronoi cell, and the cell
vec2 cell_border(vec2 uv) {
	vec2 k = vec2(aspect, 1.0);
	vec2 p = uv * k;
	int best = 0;
	float bd = 1e9;
	for (int i = 0; i < 36; i++) {
		vec2 s = sites[i] * k;
		float dd = dot(p - s, p - s);
		if (dd < bd) { bd = dd; best = i; }
	}
	vec2 sb = sites[best] * k;
	float border = 1e9;
	for (int j = 0; j < 36; j++) {
		if (j == best) continue;
		vec2 s = sites[j] * k;
		border = min(border, dot((sb + s) * 0.5 - p, normalize(s - sb)));
	}
	return vec2(border, float(best));
}

// the cracks at uv: x how much line, y how far along they have just run (bright at their tips)
vec2 cracks(vec2 uv) {
	if (crack <= 0.0) return vec2(0.0);
	vec2 k = vec2(aspect, 1.0);
	float dist = length((uv - crack_at) * k);
	float jag = (g_noise(uv * k * 90.0) - 0.5) * 0.004 + (g_noise(uv * k * 23.0) - 0.5) * 0.006;
	vec2 cb = cell_border(uv);
	float w = 0.0018 + 0.0022 * g_noise(uv * k * 31.0);
	float line = 1.0 - smoothstep(w * 0.3, w, abs(cb.x + jag));
	// hairline cracks branching off the main ones
	float hair = (1.0 - smoothstep(0.0, 0.0016, abs(g_fbm(uv * k * 12.0 + cb.y) - 0.5))) * (1.0 - smoothstep(0.0, 0.07, cb.x)) * 0.65;
	// a spider web of rings round the point of impact
	float web = (1.0 - smoothstep(0.0, 0.0022, abs(fract(dist * 22.0 + g_noise(uv * k * 9.0) * 0.6) - 0.5) / 22.0))
			* (1.0 - smoothstep(0.04, 0.16, dist)) * step(0.5, g_noise(vec2(atan(uv.y - crack_at.y, (uv.x - crack_at.x) * aspect) * 4.0, dist * 30.0)));
	float reveal = 1.0 - smoothstep(crack - 0.03, crack, dist + jag * 4.0);
	float tip = exp(-pow((dist - crack) / 0.05, 2.0));
	return vec2(max(max(line, hair), web) * reveal, tip);
}

// the pane over the world colour `col` at uv: the frost, the glaze, the glint, the cracks
vec3 pane(vec3 col, vec2 uv, float d) {
	vec2 p = uv * vec2(aspect, 1.0);
	col = mix(col, col * vec3(0.8, 0.92, 1.05) + vec3(0.06, 0.1, 0.16), clamp(glaze * 1.4, 0.0, 1.0)); // seen through ice
	// frost is either there, white and crystalline, or the pane is clear: no grey haze between
	float a = smoothstep(0.2, 0.55, d);
	vec3 white = mix(vec3(0.66, 0.84, 1.0), vec3(0.96, 0.99, 1.0), smoothstep(0.45, 0.85, d));
	col = mix(col, white, a * 0.94);
	float band = exp(-pow((p.x * 0.7 + p.y * 0.7 - sheen) / 0.08, 2.0));
	col += vec3(0.7, 0.88, 1.0) * band * (0.18 + 0.5 * d) * step(0.001, glaze);
	vec2 c = cracks(uv);
	col = mix(col, vec3(0.97, 0.99, 1.0), clamp(c.x * (0.85 + 0.8 * c.y), 0.0, 1.0));
	return col;
}
