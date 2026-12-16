// Soft contact with the cliffs for the slices and plane beds: reads the depth texture, which on
// the Mobile renderer costs a depth copy and a split render pass (the relief bed avoids it).
uniform bool depth_fade = true;
uniform float fade_distance = 1.5;    // metres: soft contact with cliffs
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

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
