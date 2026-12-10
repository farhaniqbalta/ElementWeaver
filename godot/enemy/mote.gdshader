// Enemy 02 · death motes: soft starlight dots that rise and drift with the killing push.
// One quad per mote, pooled. INSTANCE_CUSTOM = (seed, start time, push angle, live flag).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;

uniform float now;
uniform float life = 1.0;

varying float v_a;

float mh(float x) {
	return fract(sin(x * 91.3458) * 47453.5453);
}

void vertex() {
	float s = INSTANCE_CUSTOM.x;
	float age = (now - INSTANCE_CUSTOM.y) / life;
	float diameter = length(MODEL_MATRIX[0].xyz);
	vec3 push = vec3(cos(INSTANCE_CUSTOM.z), 0.0, sin(INSTANCE_CUSTOM.z));
	float a = mh(s) * TAU;
	vec3 out_dir = vec3(cos(a), 0.0, sin(a));
	float e = 1.0 - pow(1.0 - clamp(age, 0.0, 1.0), 2.0);
	vec3 off = (out_dir * (0.15 + 0.35 * mh(s + 1.0)) + push * 0.45) * e + vec3(0.0, 0.25 + mh(s + 2.0) * 0.3 + e * (0.5 + 0.7 * mh(s + 3.0)), 0.0);
	vec3 world = MODEL_MATRIX[3].xyz + off * diameter;
	float size = diameter * (0.05 + 0.05 * mh(s + 4.0)) * (1.0 - age * 0.6);
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz + vec3(VERTEX.xy * size, 0.0);
	v_a = (1.0 - smoothstep(0.6, 1.0, age)) * smoothstep(0.0, 0.08, age);
	if (INSTANCE_CUSTOM.w < 0.5 || age >= 1.0 || age < 0.0) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = mix(vec3(1.0), COLOR.rgb, 0.35);
	ALPHA = (1.0 - smoothstep(0.2, 1.0, r)) * v_a;
}
