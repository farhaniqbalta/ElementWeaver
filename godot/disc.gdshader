// Upright pawns anchored to the projected collision plane, one quad per actor.
shader_type canvas_item;
render_mode skip_vertex_transform;

varying vec2 facing;

void vertex() {
	vec2 ground = MODEL_MATRIX[3].xy;
	// The ground projection preserves horizontal scale. Read the diameter from its x row.
	float diameter = length(vec2(MODEL_MATRIX[0].x, MODEL_MATRIX[1].x));
	facing = normalize(MODEL_MATRIX[0].xy * vec2(1.0, 2.0));
	VERTEX = ground + vec2((UV.x - 0.5) * 1.24, UV.y * 1.55 - 1.23) * diameter;
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 1.24, UV.y * 1.55 - 1.23);
	vec2 footprint = p * vec2(1.0, 2.0);
	float shadow = 1.0 - smoothstep(0.37, 0.53, length(footprint));
	float body = length((p - vec2(0.0, -0.34)) / vec2(0.38, 0.43));
	float head = length((p - vec2(0.0, -0.76)) / vec2(0.265, 0.29));
	float shape = min(head, body);
	float pawn = 1.0 - smoothstep(0.94, 1.02, shape);
	vec3 rgb = COLOR.rgb;
	vec2 lit_point = head < body ? vec2(-0.09, -0.88) : vec2(-0.12, -0.51);
	float light = 1.0 - smoothstep(0.0, 0.49, distance(p, lit_point));
	vec3 painted = mix(rgb * (0.65 + 0.44 * light), vec3(1.0), light * 0.32);
	painted *= mix(1.0, 0.45, smoothstep(0.85, 1.01, shape));
	float mark = 1.0 - smoothstep(0.04, 0.12, distance(footprint, facing * 0.43));
	vec3 base = mix(vec3(0.025, 0.041, 0.058), rgb * 1.2, mark);
	float alpha = max(pawn, max(shadow * 0.59, mark));
	COLOR = vec4(mix(base, painted, pawn), COLOR.a * alpha);
}
