// Ice 01 · the floor freezing over: a sheet of ice races out from the caster's palms (`front`, metres from `origin`)
// with a ragged edge and frost fingers running ahead of it and a bright rim where it is forming. Behind it the floor
// is glassy pale ice cut into plates by white cracks, feathered with frost, glinting, with a band of light sweeping
// across it (`sheen`). At the shatter the cracks burst open (`burst`), then a wave of snow rolls out from the crowd
// (`snow_at`, out to `snow_r` metres) and buries everything in soft white drifts, glittering, until it melts away
// in patches (`thaw`).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://vfx/fusion/srgb.gdshaderinc"
uniform mat4 to_fx = mat4(1.0); // game: world -> the effect's frame (+X toward the crowd), as the lab's world
uniform vec2 origin = vec2(0.0);
uniform float front = 0.0;
uniform float sheen = -100.0;
uniform float burst = 0.0;
uniform vec2 snow_at = vec2(0.0); // from origin
uniform float snow_r = 0.0;
uniform float thaw = 0.0; // the snow melting away in patches (0..1)
uniform float clock = 0.0;
varying vec3 world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 hash2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { s += vnoise(p) * a; p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; } return s / 0.96875; }
// distance to the nearest border between ice plates
float plates(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	float d1 = 9.0, d2 = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		float d = length(g + hash2(i + g) * 0.85 - f);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	return d2 - d1;
}

void vertex() {
	world = (to_fx * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; // game: in the effect's frame
}

void fragment() {
	vec2 q = world.xz - origin;
	float r = length(q);
	float ang = atan(q.y, q.x);
	// the ragged edge, with frost fingers running ahead of it
	float wob = fbm(vec2(ang * 5.0, r * 0.12));
	float finger = pow(1.0 - abs(2.0 * vnoise(vec2(ang * 22.0, 0.5)) - 1.0), 6.0);
	float edge = front * (0.88 + 0.22 * wob) + finger * min(front * 0.14, 1.4);
	float inside = 1.0 - smoothstep(edge - 0.3, edge, r);
	float rim = exp(-pow((r - edge + 0.12) / 0.22, 2.0)) * step(0.01, front);
	// the ice: plates, cracks, frost feathers, glints
	float crack = 1.0 - smoothstep(0.0, 0.045 + 0.08 * burst, plates(world.xz * 1.15));
	float fine = 1.0 - smoothstep(0.0, 0.03, plates(world.xz * 3.1 + 5.0));
	float ridge = 1.0 - abs(2.0 * fbm(world.xz * 2.4) - 1.0);
	float feather = pow(ridge, 5.0);
	float fog = fbm(world.xz * 0.6 + 3.0);
	vec3 col = mix(vec3(0.34, 0.56, 0.82), vec3(0.62, 0.84, 1.0), fog);
	col = mix(col, vec3(0.92, 0.97, 1.0), clamp(feather * 0.7 + crack * 0.85 + fine * 0.25, 0.0, 1.0));
	float near = exp(-r / 1.6); // thick white frost round the palms
	col = mix(col, vec3(0.95, 0.98, 1.0), near * 0.7);
	vec2 cell = floor(world.xz * 26.0);
	float glint = step(0.992, hash(cell)) * (0.55 + 0.45 * sin(clock * 5.0 + hash(cell + 3.0) * 40.0));
	float band = exp(-pow((world.x + 0.3 * world.z - sheen) / 1.1, 2.0));
	col += vec3(0.8, 0.94, 1.0) * (band * (0.35 + 0.6 * feather) + glint * 1.6);
	col += vec3(0.85, 0.96, 1.0) * crack * burst * 1.5;
	col += vec3(0.8, 0.95, 1.0) * rim * 1.1;
	float a = inside * (0.58 + 0.22 * feather + 0.2 * crack + 0.25 * near) + rim * 0.8;
	a = clamp(a, 0.0, 1.0) * (1.0 - smoothstep(28.0, 40.0, r));
	// snow: soft white drifts with blue hollows and glitter, a bright powder rim on its wave
	vec2 sq = q - snow_at;
	float sr = length(sq);
	float sedge = snow_r * (0.88 + 0.24 * fbm(vec2(atan(sq.y, sq.x) * 4.0, 0.0) + 7.0));
	float snowy = (1.0 - smoothstep(sedge - 1.2, sedge, sr)) * step(0.01, snow_r);
	float drift = fbm(world.xz * 0.35 + 11.0);
	float grain = fbm(world.xz * 3.5 + 2.0);
	vec3 sc = mix(vec3(0.74, 0.83, 0.96), vec3(1.0), smoothstep(0.2, 0.75, drift * 0.8 + grain * 0.3));
	vec2 sp = floor(world.xz * 38.0);
	sc += vec3(0.9, 0.97, 1.0) * step(0.993, hash(sp + 9.0)) * (0.5 + 0.5 * sin(clock * 4.0 + hash(sp + 1.0) * 30.0));
	sc += vec3(0.8, 0.92, 1.0) * exp(-pow((sr - sedge + 0.6) / 0.7, 2.0)) * 0.6 * step(0.01, snow_r) * (1.0 - smoothstep(40.0, 70.0, snow_r));
	col = mix(col, sc, snowy);
	a = mix(a, 1.0, snowy); // the whole plane, which reaches past the far ground, to the horizon
	// the thaw: thin patches melt first, then the drifts, back to the bare floor (the ice under it is gone too)
	float keep = smoothstep(thaw * 1.25 - 0.12, thaw * 1.25, drift * 0.75 + grain * 0.3);
	col = mix(col, col * vec3(0.8, 0.86, 0.95), (1.0 - smoothstep(thaw * 1.25, thaw * 1.25 + 0.1, drift * 0.75 + grain * 0.3)) * snowy * step(0.001, thaw));
	a *= mix(1.0, keep, snowy * step(0.001, thaw));
	ALBEDO = to_linear(col); // game: the lab's sRGB colour, for the Mobile renderer
	ALPHA = a;
}
