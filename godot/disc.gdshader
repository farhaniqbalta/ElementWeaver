// Upright pawns anchored to the projected collision plane, one quad per actor.
shader_type canvas_item;
render_mode skip_vertex_transform;

uniform sampler2D cover_bounds : filter_nearest, repeat_disable;
uniform int cover_count;
uniform vec2 ground_axis;
uniform vec2 cover_heights;
uniform int lifted = -1; // the instance in the air (a jump)
uniform float lift;
uniform int hidden_body = -1; // the instance whose body is drawn by the 3D character: only its shadow and facing mark stay

varying vec2 facing;
varying vec2 view_position;
varying flat float pawn_depth;
varying vec2 local; // quad position in pawn diameters, from the feet on the ground
varying flat float rise; // how far the body is above the ground, in diameters
varying flat float body_hidden;

void vertex() {
	vec2 ground = MODEL_MATRIX[3].xy;
	// The ground projection preserves horizontal scale. Read the diameter from its x row.
	float diameter = length(vec2(MODEL_MATRIX[0].x, MODEL_MATRIX[1].x));
	facing = normalize(MODEL_MATRIX[0].xy * vec2(1.0, 2.0));
	rise = INSTANCE_ID == lifted ? lift / diameter : 0.0;
	body_hidden = INSTANCE_ID == hidden_body ? 1.0 : 0.0;
	// Only the top edge moves up: the shadow and facing mark stay on the ground.
	local = vec2((UV.x - 0.5) * 1.24, UV.y * 1.55 - 1.23 - rise * (1.0 - UV.y));
	VERTEX = ground + local * diameter;
	view_position = VERTEX;
	pawn_depth = ground.y;
}

// Intersect this view column with each ground footprint along (+x, +y).
// Its projected silhouette extends from the back edge minus height to the front edge.
bool behind_cover(float depth) {
	float column = view_position.x / ground_axis.x;
	vec2 ray = vec2(column, -column) * 0.5;
	float depth_scale = 2.0 * ground_axis.y;
	for (int i = 0; i < cover_count; i++) {
		vec4 bounds = texelFetch(cover_bounds, ivec2(i, 0), 0);
		float back;
		float front;
		float height;
		if (bounds.w < 0.0) {
			float radius = bounds.z;
			float lateral = view_position.x - ground_axis.x * (bounds.x - bounds.y);
			if (abs(lateral) >= radius) {
				continue;
			}
			float center = ground_axis.y * (bounds.x + bounds.y);
			float half_depth = sqrt(radius * radius - lateral * lateral) * (ground_axis.y / ground_axis.x);
			back = center - half_depth;
			front = center + half_depth;
			height = cover_heights.y;
		} else {
			vec2 lo = bounds.xy - ray;
			vec2 hi = bounds.zw - ray;
			back = max(lo.x, lo.y) * depth_scale;
			front = min(hi.x, hi.y) * depth_scale;
			height = cover_heights.x;
		}
		if (back <= front && depth < front && view_position.y >= back - height && view_position.y <= front) {
			return true;
		}
	}
	return false;
}

void fragment() {
	vec2 footprint = local * vec2(1.0, 2.0);
	vec2 p = local + vec2(0.0, rise); // the body's own frame
	float shadow = 1.0 - smoothstep(0.37, 0.53, length(footprint));
	float body = length((p - vec2(0.0, -0.34)) / vec2(0.38, 0.43));
	float head = length((p - vec2(0.0, -0.76)) / vec2(0.265, 0.29));
	float shape = min(head, body);
	float pawn = body_hidden > 0.5 ? 0.0 : 1.0 - smoothstep(0.94, 1.02, shape);
	vec3 rgb = COLOR.rgb;
	vec2 lit_point = head < body ? vec2(-0.09, -0.88) : vec2(-0.12, -0.51);
	float light = 1.0 - smoothstep(0.0, 0.49, distance(p, lit_point));
	vec3 painted = mix(rgb * (0.65 + 0.44 * light), vec3(1.0), light * 0.32);
	painted *= mix(1.0, 0.45, smoothstep(0.85, 1.01, shape));
	float mark = 1.0 - smoothstep(0.04, 0.12, distance(footprint, facing * 0.43));
	vec3 base = mix(vec3(0.025, 0.041, 0.058), rgb * 1.2, mark);
	float alpha = max(pawn, max(shadow * 0.59, mark));
	float depth = pawn > 0.0 ? pawn_depth : view_position.y;
	if (alpha <= 0.0 || behind_cover(depth)) {
		discard;
	}
	COLOR = vec4(mix(base, painted, pawn), COLOR.a * alpha);
}
