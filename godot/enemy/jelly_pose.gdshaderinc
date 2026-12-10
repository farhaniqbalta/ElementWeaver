// Enemy 02 · per-instance pose, shared by the body and its contact shadow. Local frame: pawn
// diameters, feet at y = 0, faces +Z. INSTANCE_CUSTOM = (seed, speed px/s, hit code, hit age s);
// hit code = profile (1 standard, 2 strong) + push angle / TAU on the ground, 0 = no reaction.

uniform float clock; // stage seconds (slow motion and recording stay deterministic)
uniform float hop_height : hint_range(0.0, 0.5) = 0.2; // diameters
uniform float squash_strength : hint_range(0.0, 2.0) = 1.0;
uniform float breath_seconds = 1.7;
// Hit springs by profile (index 0 unused): a = flash seconds, flash strength, deform, deform
// frequency (rad/s); b = deform damping (1/s), recoil (diameters), recoil frequency (1/s).
uniform vec4 juice_a[3];
uniform vec4 juice_b[3];

// lift (diameters), scale (x/z, y), wobble skew; push dir (local), deform, flash, recoil.
void jelly_pose(vec4 custom, mat4 model, out float lift, out vec2 scale, out float skew,
		out vec3 dir, out float deform, out float flash, out float recoil) {
	float ph0 = fract(custom.x * 0.618034);
	float t = clock;
	float breath = sin(TAU * (t / breath_seconds + ph0));
	float sy = 1.0 + 0.045 * breath * squash_strength;
	skew = 0.035 * sin(t * 2.6 + ph0 * 40.0) * squash_strength;
	// Moving: anticipation crouch, stretched flight, squashed landing that wobbles out.
	float moving = smoothstep(25.0, 90.0, custom.y);
	float ph = fract(t * mix(2.1, 2.8, smoothstep(90.0, 300.0, custom.y)) + ph0);
	float h = 0.0;
	float hs;
	if (ph < 0.16) {
		hs = 1.0 - 0.24 * sin(PI * 0.5 * ph / 0.16);
	} else if (ph < 0.76) {
		float u = (ph - 0.16) / 0.6;
		h = 4.0 * u * (1.0 - u);
		hs = 1.0 + (u < 0.5 ? 0.2 * (1.0 - 2.0 * u) : 0.12 * (2.0 * u - 1.0));
	} else {
		float u = (ph - 0.76) / 0.24;
		hs = 1.0 - 0.26 * exp(-3.5 * u) * cos(9.0 * u);
	}
	sy = mix(sy, 1.0 + (hs - 1.0) * squash_strength, moving);
	lift = h * moving * hop_height;
	scale = vec2(inversesqrt(sy), sy); // keeps the volume
	skew *= 1.0 - moving;
	dir = vec3(0.0, 0.0, 1.0);
	deform = 0.0;
	flash = 0.0;
	recoil = 0.0;
	if (custom.z >= 1.0) {
		int k = int(floor(custom.z));
		vec4 a = juice_a[k];
		vec4 b = juice_b[k];
		float age = custom.w;
		float ang = fract(custom.z) * TAU;
		// Ground push into the local frame (the basis is a rotation times a uniform scale).
		dir = normalize(transpose(mat3(model)) * vec3(cos(ang), 0.0, sin(ang)));
		dir = normalize(vec3(dir.x, 0.0, dir.z));
		flash = a.y * pow(clamp(1.0 - age / max(a.x, 0.001), 0.0, 1.0), 2.0);
		deform = a.z * exp(-b.x * age) * cos(a.w * age) * squash_strength;
		recoil = b.y * age * b.z * exp(1.0 - age * b.z); // peaks at 1 / frequency
	}
}

// Belly height the hit squash pivots about.
const float JELLY_BELLY = 0.3;

vec3 jelly_apply(vec3 v, float lift, vec2 scale, float skew, vec3 dir, float deform, float recoil) {
	v.xz *= scale.x;
	v.y *= scale.y;
	v.x += skew * v.y;
	vec3 cen = vec3(0.0, JELLY_BELLY * scale.y, 0.0);
	vec3 rel = v - cen;
	float along = dot(rel, dir);
	float s = clamp(1.0 - deform, 0.6, 1.6); // squash along the push, widen across
	// Across the push it spreads only a little and dips: from 30 degrees up a deep footprint
	// reads as a tall egg, so the contact pose stays low.
	vec3 across = (rel - dir * along) * vec3(pow(s, -0.3), pow(s, 0.2), pow(s, -0.3));
	rel = dir * (along * s) + across;
	v = cen + rel;
	v += dir * (v.y * deform * 0.5 + recoil); // the top leans away from the hit
	v.y += lift;
	return v;
}
