// Placeholder horde instance look (presentation only): a disc with a darker rim and a
// white notch toward the actor's facing (+x in the instance's rotated local space).
shader_type canvas_item;

void fragment() {
	vec2 p = UV - 0.5;
	float d = length(p);
	if (d > 0.5) {
		discard;
	}
	float notch = step(0.2, p.x) * step(abs(p.y), 0.07);
	vec3 rgb = COLOR.rgb * mix(0.55, 1.0, smoothstep(0.5, 0.38, d));
	COLOR = vec4(mix(rgb, vec3(1.0), notch * 0.85), COLOR.a * smoothstep(0.5, 0.45, d));
}
