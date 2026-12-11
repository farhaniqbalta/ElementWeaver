// Hero 02 · robe cloth: matte felt with soft vertical folds, a glowing hem band in the element
// colour, a small clasp gem at the neck and, for concept A, the hood's face: a starry void with
// two glowing eyes. UV from props.gd sweep() (x around, 0 = front; y hem .. tip).
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_disabled;

uniform vec3 cloth = vec3(0.88, 0.84, 0.74);
uniform vec3 element = vec3(1.0, 0.5, 0.12);
uniform float hem_low = 0.025;
uniform float hem_high = 0.065;
uniform float clasp_h = 0.565; // clasp height along the sweep, 0 = none
uniform bool face = true;
uniform float face_y = 1.1; // local y of the face centre
uniform vec2 face_size = vec2(0.19, 0.15);
uniform float self_glow = 0.0; // a faint glow of the cloth itself, keeps a light robe light under the bluish light

varying vec3 lp;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	lp = VERTEX;
}

void fragment() {
	float around = UV.x;
	float front = 1.0 - min(around, 1.0 - around) * 2.0; // 1 front .. 0 back
	// Folds: soft vertical shading that fades out towards the shoulders.
	float fold = sin(around * TAU * 6.0 + 0.4) * (1.0 - smoothstep(0.1, 0.5, UV.y));
	vec3 col = cloth * (1.0 + 0.07 * fold);
	col *= mix(0.78, 1.0, smoothstep(0.0, 0.25, UV.y)); // darker towards the hem
	float glow = 0.0;
	// Hem band in the element colour, a thin gold-ish edge either side.
	float band = smoothstep(hem_low - 0.004, hem_low, UV.y) * (1.0 - smoothstep(hem_high, hem_high + 0.004, UV.y));
	col = mix(col, element, band);
	glow = max(glow, band * 0.9);
	// Clasp: a small round gem at the neck front.
	if (clasp_h > 0.0) {
		vec2 cq = vec2(min(around, 1.0 - around) * 30.0, (UV.y - clasp_h) * 30.0);
		float gem = 1.0 - smoothstep(0.85, 1.0, length(cq));
		col = mix(col, mix(element, vec3(1.0), 0.35), gem);
		glow = max(glow, gem * 1.2);
	}
	// Face: a starry void inside the hood with two glowing eyes; a cloth rim around it.
	float void_m = 0.0;
	float eyes = 0.0;
	if (face && lp.z > 0.0) {
		vec2 q = vec2(lp.x / face_size.x, (lp.y - face_y) / face_size.y);
		float r = length(q);
		float rim = smoothstep(0.85, 1.0, r) * (1.0 - smoothstep(1.0, 1.35, r));
		col *= 1.0 - 0.35 * rim; // the hood edge folds inward
		void_m = 1.0 - smoothstep(0.93, 1.0, r);
		vec2 cell = floor(q * 9.0);
		vec2 fq = fract(q * 9.0) - 0.5;
		float star = step(0.82, h21(cell)) * (1.0 - smoothstep(0.04, 0.14, length(fq)));
		vec3 deep = mix(vec3(0.02, 0.02, 0.06), element * 0.12, 0.6 + 0.4 * q.y);
		for (int i = 0; i < 2; i++) {
			float sgn = i == 0 ? -1.0 : 1.0;
			vec2 e = (q - vec2(0.38 * sgn, 0.04)) / vec2(0.19, 0.3);
			eyes = max(eyes, 1.0 - smoothstep(0.8, 1.0, length(e)));
		}
		col = mix(col, deep + vec3(star * 0.8), void_m);
		col = mix(col, mix(element, vec3(1.0), 0.55), eyes * void_m);
		glow = max(glow, eyes * void_m * 1.3 + star * void_m * 0.4);
	}
	ALBEDO = col;
	ROUGHNESS = mix(0.88, 0.2, max(void_m, band));
	SPECULAR = mix(0.25, 0.5, void_m);
	EMISSION = mix(element, vec3(1.0), 0.25) * glow * 0.9 + col * self_glow * (1.0 - void_m);
}
