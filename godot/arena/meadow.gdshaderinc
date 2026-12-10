// Shared by the ground and the grass tufts so the tufts match the ground under them.
uniform vec3 meadow_lit : source_color = vec3(0.54, 0.68, 0.38);   // own palette: warm sage, not lime
uniform vec3 meadow_green : source_color = vec3(0.29, 0.50, 0.35);
uniform vec3 meadow_sheen : source_color = vec3(0.74, 0.80, 0.52);
uniform vec3 meadow_rich : source_color = vec3(0.22, 0.42, 0.30);
uniform sampler2D island_rho : repeat_enable, filter_linear; // rim radius per angle, in ellipse units
uniform vec2 island_center = vec2(36.0, 24.0);
uniform vec2 island_radii = vec2(31.0, 20.5);
const vec2 WIND = vec2(0.9438, 0.3304);

// Approximate signed distance (m) to the movement boundary, 1 m inside the organic rim.
float edge_sdf(vec2 p) {
	vec2 q = (p - island_center) / island_radii;
	float rr = max(length(q), 1e-4);
	float rb = texture(island_rho, vec2(atan(q.y, q.x) / 6.2831853 + 0.5, 0.5)).r;
	return (rr - rb) * length(q / rr * island_radii) + 1.0;
}

float wind_wave(vec2 p, float t) {
	float ph = dot(p, WIND) * 0.7 - t * 1.1 + fbm(p * 0.22) * 5.0;
	return smoothstep(0.45, 1.0, sin(ph) * 0.5 + 0.5);
}

vec3 meadow_color(vec2 p, float t) {
	float big = fbm(p * 0.16);
	vec3 c = mix(meadow_green, meadow_lit, 0.25 + 0.55 * smoothstep(0.30, 0.72, big));
	float edge = smoothstep(-2.5, -0.2, edge_sdf(p));
	c = mix(c, meadow_rich, edge * 0.5);
	return mix(c, meadow_sheen, wind_wave(p, t) * mix(0.22, 0.3, edge));
}
