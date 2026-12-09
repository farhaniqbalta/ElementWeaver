// Shared by the cloud beds: a scrolling cumulus heightfield, its shading and a soft depth fade.
// Needs noise.gdshaderinc and meadow.gdshaderinc (edge_sdf, for clouds gathering at the cliffs).
group_uniforms shape;
// One field, domed once: the slow terms (masses, banks, cliffs) only lower the threshold the cellular
// lobes must clear, so every visible bump is a rounded dome with a crease to its neighbours.
uniform sampler2D cloud_noise : filter_linear_mipmap, repeat_enable;
uniform float scale = 0.008;           // 1 / metres per noise tile: larger domes when smaller
uniform float mass_scale = 0.33;       // big masses relative to the domes
uniform float mass_weight : hint_range(0.0, 0.5) = 0.15;
uniform float bank_scale = 0.5;        // banks relative to the domes: larger formations and gaps when smaller
uniform float coverage : hint_range(0.0, 1.0) = 0.47;  // bank threshold: lower = more sky covered
uniform float bank_edge : hint_range(0.01, 0.4) = 0.15;
uniform float bank_weight : hint_range(0.0, 0.6) = 0.3;
uniform float hug_weight : hint_range(0.0, 0.8) = 0.6; // domes crowd in and grow at the cliffs
uniform float hug_width = 16.0;        // metres beyond the rim
uniform float cut : hint_range(0.5, 1.5) = 0.95;       // higher = fewer, smaller domes
uniform float dome_height : hint_range(0.2, 1.0) = 0.9; // keep peaks under ~0.95 of the bed
uniform float detail_scale = 0.045;
uniform float detail_strength = 0.08;
uniform float normal_strength = 1.6;
uniform float softness_blur : hint_range(0.0, 4.0) = 1.2; // mip bias: rounds the creases between lobes
group_uniforms motion;
uniform vec2 wind = vec2(0.0016, 0.0007); // noise tiles per second
uniform float evolve = 0.0012;            // second layer drifting against the first
group_uniforms colour;
uniform vec3 highlight_color : source_color = vec3(1.0, 0.975, 0.94);
uniform vec3 body_color : source_color = vec3(0.94, 0.95, 0.98);
uniform vec3 shadow_color : source_color = vec3(0.70, 0.76, 0.92);
uniform vec3 deep_color : source_color = vec3(0.47, 0.60, 0.84);
uniform float depth_tint : hint_range(0.0, 1.0) = 0.75;
uniform float rim_light : hint_range(0.0, 1.0) = 0.6;
uniform vec3 sun_dir = vec3(-0.6, 0.78, -0.12);
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
uniform bool depth_fade = true;
uniform float fade_distance = 1.5;    // metres: soft contact with cliffs
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

// Cloud-top height in 0..1.
float cloud_top(vec2 p, float t) {
	vec2 uv = p * scale + wind * t;
	float lobes = mix(textureLod(cloud_noise, uv, softness_blur).r, textureLod(cloud_noise, uv * 0.71 + vec2(0.37, 0.71) + vec2(evolve * t), softness_blur).r, 0.35);
	float mass = textureLod(cloud_noise, uv * mass_scale + vec2(0.21, 0.63) + vec2(evolve * t), softness_blur).r;
	float bank = smoothstep(coverage - bank_edge, coverage + bank_edge, texture(cloud_noise, uv * bank_scale + vec2(evolve * t * 0.5)).g);
	float d = texture(cloud_noise, p * detail_scale + wind * t * 1.6).b;
	float hug = 1.0 - smoothstep(0.0, hug_width, edge_sdf(p) - 1.0);
	float field = lobes + mass * mass_weight + bank * bank_weight + hug * hug_weight + (d - 0.5) * detail_strength;
	return dome_height * (sqrt(max(field - cut, 0.0) + 0.012) - 0.11); // finite rim slope: no torn, streaky edges
}

vec3 cloud_shade(vec3 n, float level, float below_top, float edge) {
	float lit = dot(n, normalize(sun_dir));
	vec3 c = mix(shadow_color, body_color, smoothstep(-0.25, 0.35, lit));
	c = mix(c, highlight_color, smoothstep(0.4, 0.85, lit) * 0.9);
	c = mix(c, deep_color, clamp(below_top * depth_tint + (1.0 - level) * depth_tint * 0.5, 0.0, 0.85));
	return mix(c, highlight_color, edge * rim_light);
}

float soft_fade(vec2 screen_uv, vec3 vertex, mat4 inv_proj) {
	if (!depth_fade) {
		return 1.0;
	}
	float d = texture(depth_tex, screen_uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(screen_uv, d) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(screen_uv * 2.0 - 1.0, d);
#endif
	vec4 v = inv_proj * vec4(ndc, 1.0);
	v.xyz /= v.w;
	return clamp((vertex.z - v.z) / fade_distance, 0.0, 1.0);
}
