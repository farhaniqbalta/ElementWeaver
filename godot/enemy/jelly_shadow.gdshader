// Enemy 02 · contact shadow: a flat quad under each body from the same instance buffer, so it
// stretches with the recoil and shrinks and fades while the body is in the air.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://enemy/jelly_pose.gdshaderinc"

varying flat float v_lift;

void vertex() {
	float lift;
	vec2 scale;
	float skew;
	vec3 dir;
	float deform;
	float flash;
	float recoil;
	jelly_pose(INSTANCE_CUSTOM, MODEL_MATRIX, lift, scale, skew, dir, deform, flash, recoil);
	v_lift = lift;
	VERTEX.xz *= scale.x;
	VERTEX += dir * recoil;
	VERTEX.y = 0.004;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0; // 0 centre .. 1 quad edge (0.7 diameters)
	float shrink = 1.0 - 1.4 * v_lift;
	float soft = 1.0 - smoothstep(0.35 * shrink, 0.95 * shrink, r);
	float tight = 1.0 - smoothstep(0.5 * shrink, 0.72 * shrink, r);
	ALBEDO = vec3(0.04, 0.05, 0.03);
	ALPHA = (soft * 0.28 + tight * 0.32) * (1.0 - 1.5 * v_lift);
}
