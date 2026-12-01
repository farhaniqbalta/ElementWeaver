// Draws the layer's high-precision 3D picture over the 2D game. That picture is linear and
// premultiplied; the game's 2D canvas expects sRGB.
shader_type canvas_item;
render_mode blend_premul_alpha;

vec3 to_srgb(vec3 c) {
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float a = clamp(c.a, 0.0, 1.0);
	// Encode the straight colour, then premultiply again. Additive light has no alpha of its own.
	vec3 straight = a > 0.001 ? c.rgb / a : c.rgb;
	COLOR = vec4(to_srgb(clamp(straight, 0.0, 1.0)) * (a > 0.001 ? a : 1.0), a);
}
