// Depth stand-in for something the 2D world draws under the raised VFX layer (a pawn, map cover).
// Drawn first among see-through effects: it zeroes colour and alpha already drawn behind it (solid
// effects) and writes depth so later effects behind it are rejected. The layer is left clear there,
// so the 2D drawing under the layer shows through. Heights are in view px / 64: a rise on screen
// is taller in 3D by 1 / (the camera's up axis . world up), so stand-ins match the 2D drawing.
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_always, cull_disabled, shadows_disabled, skip_vertex_transform;

uniform bool pawn = false; // a pawn's upright silhouette (disc.gdshader) instead of the mesh
uniform bool masked = false; // the 3D character: its render's alpha is the silhouette, the quad its bounds
uniform sampler2D mask : filter_linear, hint_default_transparent;
varying vec2 shape_point;

void vertex() {
	float rise = 1.0 / max(INV_VIEW_MATRIX[1].y, 0.05);
	vec4 world;
	if (pawn) {
		// The instance carries the foot (origin) and the diameter (scale), as disc.gdshader's quad;
		// its y scale sets the height (equal to the diameter for a pawn).
		float diameter = length(MODEL_MATRIX[0].xyz);
		float height = length(MODEL_MATRIX[1].xyz);
		shape_point = vec2((UV.x - 0.5) * 1.24, UV.y * 1.55 - 1.23);
		vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
		world = vec4(MODEL_MATRIX[3].xyz + right * shape_point.x * diameter + vec3(0.0, -shape_point.y * height * rise, 0.0), 1.0);
	} else {
		world = MODEL_MATRIX * vec4(VERTEX, 1.0);
		world.y *= rise;
	}
	VERTEX = (VIEW_MATRIX * world).xyz;
}

void fragment() {
	if (masked) {
		if (texture(mask, SCREEN_UV).a < 0.02) { // its soft edges too
			discard;
		}
	} else if (pawn) {
		float body = length((shape_point - vec2(0.0, -0.34)) / vec2(0.38, 0.43));
		float head = length((shape_point - vec2(0.0, -0.76)) / vec2(0.265, 0.29));
		if (min(head, body) > 1.0) {
			discard;
		}
	}
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
