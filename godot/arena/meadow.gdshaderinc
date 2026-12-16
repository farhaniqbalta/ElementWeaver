// Shared by the ground and the grass tufts so the tufts match the ground under them.
// The island's static fields (distance to the movement boundary and the two slow fbm layers) are
// baked once at load by meadow_bake.gdshader into `meadow_field`; the other shaders sample it
// instead of recomputing an atan and two 4-octave fbm per pixel, per grass vertex and per cloud
// march step. The bake includes this file with MEADOW_BAKE defined and gets the exact maths.
uniform vec3 meadow_lit : source_color = vec3(0.54, 0.68, 0.38);   // own palette: warm sage, not lime
uniform vec3 meadow_green : source_color = vec3(0.29, 0.50, 0.35);
uniform vec3 meadow_sheen : source_color = vec3(0.74, 0.80, 0.52);
uniform vec3 meadow_rich : source_color = vec3(0.22, 0.42, 0.30);
const vec2 WIND = vec2(0.9438, 0.3304);

#ifdef MEADOW_BAKE
uniform sampler2D island_rho : repeat_enable, filter_linear; // rim radius per angle, in ellipse units
uniform vec2 island_center = vec2(36.0, 24.0);
uniform vec2 island_radii = vec2(31.0, 20.5);

// Approximate signed distance (m) to the movement boundary, 1 m inside the organic rim.
float edge_sdf(vec2 p) {
	vec2 q = (p - island_center) / island_radii;
	float rr = max(length(q), 1e-4);
	float rb = texture(island_rho, vec2(atan(q.y, q.x) / 6.2831853 + 0.5, 0.5)).r;
	return (rr - rb) * length(q / rr * island_radii) + 1.0;
}

// r: edge_sdf, g: the meadow's broad colour fbm, b: the wind phase fbm.
vec3 meadow_fields(vec2 p) {
	return vec3(edge_sdf(p), fbm(p * 0.16), fbm(p * 0.22));
}
#else
uniform sampler2D meadow_field : filter_linear, repeat_disable; // set by arena_stage.gd
uniform vec4 meadow_field_rect = vec4(-20.0, -20.0, 112.0, 88.0); // metres: x, z, width, depth (arena_stage.gd FIELD_RECT)

// Clamped to the edge texels by hand: the clouds sample far outside the rect (where the edge's
// distance, over 20 m, already means no cliff hug), and a viewport texture's sampler may repeat.
vec3 meadow_fields(vec2 p) {
	vec2 half_texel = 0.5 / vec2(textureSize(meadow_field, 0));
	vec2 uv = clamp((p - meadow_field_rect.xy) / meadow_field_rect.zw, half_texel, 1.0 - half_texel);
	return textureLod(meadow_field, uv, 0.0).rgb;
}

float edge_sdf(vec2 p) {
	return meadow_fields(p).r;
}
#endif

float wind_wave_at(vec2 p, float phase_fbm, float t) {
	float ph = dot(p, WIND) * 0.7 - t * 1.1 + phase_fbm * 5.0;
	return smoothstep(0.45, 1.0, sin(ph) * 0.5 + 0.5);
}

// f: meadow_fields(p), so a caller that also needs edge_sdf fetches once.
vec3 meadow_color_at(vec2 p, vec3 f, float t) {
	vec3 c = mix(meadow_green, meadow_lit, 0.25 + 0.55 * smoothstep(0.30, 0.72, f.g));
	float edge = smoothstep(-2.5, -0.2, f.r);
	c = mix(c, meadow_rich, edge * 0.5);
	return mix(c, meadow_sheen, wind_wave_at(p, f.b, t) * mix(0.22, 0.3, edge));
}
