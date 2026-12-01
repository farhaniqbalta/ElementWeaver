shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// One palette band of every flame in the scene. Band materials are ordered by render priority,
// so crossed ribbons and cards merge into one body instead of stacking as separate pictures.
// Vertex colour: r = how torn apart, g = noise seed, a = opacity.
uniform vec4 tint : source_color = vec4(1.0);
uniform float threshold = 0.5;
uniform float clock = 0.0;
uniform float warp = 0.016;
uniform sampler2D heat_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear;

varying vec3 place;

void vertex() {
	place = VERTEX * 64.0; // lab px
}

void fragment() {
	vec2 at = vec2(place.x + place.y * 0.4, place.z - place.y);
	float n1 = texture(noise_tex, at / 330.0 + vec2(-clock * 0.55, COLOR.g + clock * 0.2)).r;
	float n2 = texture(noise_tex, at / 210.0 + vec2(COLOR.g * 3.0, clock * 0.8)).r;
	float heat = texture(heat_tex, UV + (vec2(n1, n2) - 0.5) * warp * vec2(0.35, 1.0)).r;
	float holes = texture(noise_tex, at / 170.0 + vec2(COLOR.g, clock * 0.35)).r;
	heat -= COLOR.r * (0.2 + 1.5 * smoothstep(0.3, 0.7, holes));
	float soft = max(fwidth(heat) * 0.75, 0.004);
	ALBEDO = tint.rgb;
	ALPHA = tint.a * COLOR.a * smoothstep(threshold - soft, threshold + soft, heat);
}
