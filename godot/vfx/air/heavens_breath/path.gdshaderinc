// Where a current strand is. One ribbon mesh, six moves: 0 Wind Sweep, 1 Air Dome, 2 Spiral Gale (Air 04),
// 3 Wandering Cyclone, 4 Carry, 5 Tempest (added in Air 06),
// 6 Heaven's Breath torrent (added in Air 07; moves 0-5 unchanged from Air 06).
// Move space: +X is the aim, Y up, origin at the caster's feet. `age` is seconds from release, negative while gathering.
uniform int move = 0;
uniform float age = 0.0;
uniform float width = 0.1;
uniform float gather = 1.0;      // 0 = coiled at the palm, 1 = released into its form
uniform float breakup = 0.0;     // 0 = coherent, 1 = fully torn into separate currents
uniform vec3 palm = vec3(0.6, 0.85, 0.0);
uniform vec3 center = vec3(0.0);   // cyclone base or storm eye, from the stage
uniform vec3 trail[16];            // carry: the target's recent path, oldest first, trail[15] = now

uniform float reach = 3.4;          // torrent: length of the formed body along the aim
uniform float steer = 0.0;          // torrent: radians the far end lags behind the aim while steering

vec3 trail_at(float s) {
	float f = clamp(s, 0.0, 1.0) * 15.0;
	int i = min(int(f), 14);
	return mix(trail[i], trail[i + 1], f - float(i));
}

float ease_out(float x) { float u = 1.0 - clamp(x, 0.0, 1.0); return 1.0 - u * u * u; }
float gale_head() { return 0.8 + 5.2 * (1.0 - exp(-max(age, 0.0) * 8.0)) + max(age, 0.0) * 1.6; }
float gale_tail() { return 0.5 + max(age - 0.3, 0.0) * 8.5; }

// r = per-strand randoms; s = 0..1 along the strand.
vec3 strand(float s, vec4 r, float e, out vec3 normal) {
	vec3 p;
	if (move == 0) {
		// the head of the bank follows the palm from the caster's right (+z) across to the left, then escapes forward
		float travel = 1.25 * (1.0 - exp(-max(age, 0.0) * 4.5));
		float head = mix(1.55, -1.2, ease_out((age + 0.05) / 0.19));
		float th = min(head + (1.0 - s) * (1.4 + 1.5 * r.x) + (r.z - 0.5) * 0.35, 1.75 + r.z * 0.2);
		float bulge = sin(PI * clamp(s * 0.9 + 0.05, 0.0, 1.0));
		float roll = s * 8.0 - age * 22.0 + r.w * TAU;
		float rad = 1.5 + travel + (r.y - 0.4) * 1.0 * bulge + 0.4 * bulge + 0.17 * cos(roll) * bulge * r.x;
		float y = 0.14 + r.w * r.w * 1.3 * bulge + 0.16 * sin(roll) * bulge * r.x + (1.0 - r.y) * 0.25 * bulge;
		rad *= mix(0.6, 1.0, smoothstep(0.0, 0.5, s) + age * 2.0 * step(0.0, age));
		p = vec3(cos(th) * rad + travel * 0.7, y, sin(th) * rad);
		normal = normalize(vec3(cos(th), 1.1 - r.w * 1.3, sin(th)));
	} else if (move == 1) {
		float radius = mix(0.5, 2.3, ease_out(age / 0.18)) + max(age - 0.18, 0.0) * 1.5;
		float az = r.x * TAU + age * (4.0 + 3.0 * r.w) + (s - 0.5) * (1.4 + 1.8 * r.y);
		float lat = asin(r.z * 0.97) + 0.14 * sin(az * 2.0 + r.w * TAU + age * 7.0) + (e - 0.5) * (s - 0.5) * 0.45;
		if (e > 0.9) lat = 0.03 + 0.05 * r.z; // the ground footprint
		else if (e > 0.62) { // currents pouring from the crown to the ground draw the hemisphere and its outward push
			lat = mix(1.28, 0.03, fract(s * 0.9 + r.z * 0.1));
			az = r.x * TAU + s * (1.1 + r.y) + age * 5.0 + 0.2 * sin(s * 7.0 + r.w * TAU - age * 12.0);
		}
		lat = clamp(abs(lat), 0.02, 1.3);
		normal = vec3(cos(lat) * cos(az), sin(lat), cos(lat) * sin(az));
		float swell = 1.0 + 0.1 * sin(az * 3.0 + lat * 4.0 - age * 13.0 + r.w * TAU) - 0.13 * e * e;
		p = normal * radius * swell;
		p.y = p.y * 1.02 + 0.06;
	} else if (move == 6) {
		// broad forward torrent fanning from the palms to the far edge of the hit arc; layered sheets, continuous flow
		float L = reach * (0.78 + 0.22 * r.x);
		float x = mix(palm.x, L, s);
		float k = clamp(x / 3.4, 0.0, 1.0);
		float wave = 0.1 * sin(x * 2.3 - age * 9.0 + r.w * TAU) * s;
		float z = (r.y * 2.0 - 1.0) * 1.45 * pow(k, 0.8) + wave;
		float y = mix(palm.y, 0.08 + r.z * (0.3 + 1.1 * k) * (1.0 - 0.35 * abs(r.y * 2.0 - 1.0)), smoothstep(0.0, 0.55, s)) + 0.6 * wave * r.z;
		if (e > 0.84) y = mix(palm.y, 0.04 + 0.08 * r.z, smoothstep(0.0, 0.35, s)); // ground-hugging wash
		normal = normalize(vec3(-0.15, 0.6 + 0.6 * (1.0 - r.z), z * 0.9 + (r.z - 0.5)));
		p = vec3(x + breakup * 0.9 * k, y, z);
		float b = -steer * k * k;
		p.xz = vec2(p.x * cos(b) - p.z * sin(b), p.x * sin(b) + p.z * cos(b));
	} else if (move == 3) {
		// dust-devil column: upward helical flow, swaying axis, turbulent skirt at the ground
		float H = 2.5;
		float y = mix(r.z * 0.2 * H, H * (0.7 + 0.3 * r.x), s);
		float rad = (0.3 + 0.1 * y + 0.07 * y * y) * (0.55 + 0.6 * r.y) * (1.0 + 0.16 * sin(y * 3.0 - age * 9.0 + r.w * TAU));
		float a = r.w * TAU + age * (8.0 + 3.0 * r.x) + y * (1.2 + r.x) + s * 3.0;
		if (e > 0.8) {
			y = 0.04 + 0.3 * s * s * r.y;
			rad = 0.45 + 0.55 * r.x + 0.25 * sin(s * 9.0 + r.w * 7.0 - age * 6.0);
			a = r.w * TAU + s * (2.5 + 2.0 * r.y) + age * (6.0 + 2.0 * r.x);
		}
		rad *= 1.0 + breakup * 1.3; // widens and weakens at expiry
		vec3 sway = vec3(0.3 * sin(y * 1.2 - age * 2.6), 0.0, 0.3 * cos(y * 0.9 - age * 2.1 + 1.0)) * (y / H);
		normal = vec3(cos(a), 0.0, sin(a));
		p = center + sway + vec3(cos(a) * rad, y, sin(a) * rad);
	} else if (move == 4) {
		if (e < 0.22) { // brief guiding current from palm to target
			vec3 tgt = trail[15];
			vec3 bend = normalize(cross(tgt - palm + vec3(1e-4), vec3(0.0, 1.0, 0.0)));
			vec3 mid = mix(palm, tgt, 0.5) + vec3(0.0, 0.35, 0.0) + bend * 0.7 * (r.x - 0.3);
			vec3 b = mix(mix(palm, mid, s), mix(mid, tgt, s), s);
			float a = r.w * TAU + s * 14.0 - age * 20.0;
			normal = normalize(vec3(0.0, cos(a), sin(a)));
			p = b + normal * 0.12 * (0.5 + r.y) * sin(PI * s);
		} else { // wrap that follows the target's real path, so the turn is visible
			float q = mix(r.z * 0.55, 1.0, s);
			vec3 t = trail_at(q + 0.03) - trail_at(q - 0.03);
			t = length(t) > 1e-4 ? normalize(t) : vec3(1.0, 0.0, 0.0);
			vec3 b1 = normalize(cross(t, vec3(0.0, 1.0, 0.0)) + vec3(1e-4));
			vec3 b2 = cross(b1, t);
			float a = r.w * TAU + q * (9.0 + 6.0 * r.x) - age * 16.0;
			normal = b1 * cos(a) + b2 * sin(a);
			p = trail_at(q) + normal * 0.36 * (0.3 + 0.7 * q) * (0.7 + 0.5 * r.y);
		}
	} else if (move == 5) {
		// broad low spiral: lower main bands, soft upper bands, ground turbulence; inner bands turn faster
		float R = 4.2 * mix(0.22, 1.0, ease_out(max(age, 0.0) / 1.3));
		bool upper = r.z > 0.78;
		float rr = upper ? mix(0.75 + 0.25 * r.x, 0.3 + 0.2 * r.y, s) : mix(0.6 + 0.4 * r.x, 0.1 + 0.1 * r.y, s);
		float spin = (0.9 + 0.7 * (1.0 - rr)) * (upper ? 0.6 : 1.0);
		float arm = (floor(r.w * 4.0) + 0.35 * fract(r.w * 4.0)) * TAU / 4.0;
		float a = arm + s * (3.4 + 1.0 * r.y) + age * spin;
		float rad = R * rr * (1.0 + 0.09 * sin(a * 3.0 - age * 1.4 + r.y * TAU));
		float y = upper ? 0.95 + 0.45 * r.y : 0.12 + 0.4 * r.y * (1.0 - 0.6 * s);
		if (e > 0.86) {
			y = 0.04;
			rad = R * (0.2 + 0.75 * r.x) * (1.0 + 0.15 * sin(s * 11.0 + r.w * 5.0));
			a = r.w * TAU + s * (0.8 + r.y) + age * spin * 1.3;
		}
		normal = normalize(vec3(cos(a) * 0.35, 1.0, sin(a) * 0.35));
		p = center + vec3(cos(a) * rad, y, sin(a) * rad);
	} else {
		float head = gale_head();
		float x = mix(min(gale_tail(), head - 0.3), head, s);
		float ang = r.w * TAU + x * (0.7 + 1.5 * r.x) + 1.2 * sin(x * 1.7 + r.y * TAU - age * 8.0) - age * 17.0;
		float breathe = 1.0 + 0.17 * sin(x * 2.4 - age * 13.0) + 0.09 * sin(x * 5.1 - age * 21.0 + 2.0);
		float cap = clamp((head - x) / 1.1, 0.0, 1.0);
		float tip = sqrt(max(cap * (2.0 - cap), 0.0));
		float origin = mix(0.65, 1.0, smoothstep(0.0, 0.35, x - gale_tail()));
		float rad = 0.7 * (0.3 + 0.7 * sqrt(r.y)) * breathe * tip * origin;
		if (e > 0.82) { // strands that curl over the rounded leading face
			x = head - 0.15 - 0.75 * r.x * s;
			ang = r.w * TAU + s * 5.5 - age * 19.0;
			rad = 0.72 * sqrt(clamp((head - x) / 0.75, 0.05, 1.0)) * (0.65 + 0.35 * r.y);
		}
		float loose = smoothstep(0.0, 1.3, x - 0.55);
		vec3 axis = vec3(x, 0.86 + 0.11 * sin(x * 2.1 - age * 9.0 + 1.5) * loose, 0.14 * sin(x * 1.55 - age * 11.0) * loose);
		normal = vec3(0.0, sin(ang), cos(ang));
		p = axis + normal * rad;
	}
	// gathering: a small tight coil at the palm (the dome gathers by its own radius instead)
	if (move == 0 || move == 2 || move == 3 || move == 6) {
		float a = r.x * TAU + s * 5.0 + age * 24.0;
		vec3 coil = palm + vec3(cos(a) * 0.2, (r.y - 0.5) * 0.45 + 0.08 * sin(a), sin(a) * 0.2) * (0.5 + r.z);
		p = mix(coil, p, gather);
	}
	// dispersal: each strand leaves on its own curl instead of the whole body fading
	float loosen = breakup * breakup;
	p += loosen * (normal * (0.15 + 0.55 * r.z) + 0.4 * vec3(
		sin(p.z * 2.3 + r.w * 9.0 + age * 6.0), 0.4 + sin(p.x * 1.9 + r.x * 7.0), sin(p.x * 2.7 + r.y * 8.0 - age * 5.0)));
	return p;
}

// Offsets the two ribbon edges so the strip lies on the body's surface.
vec3 ribbon(vec2 uv, vec4 r, float e, float kind, out vec3 normal) {
	vec3 n2;
	vec3 p = strand(uv.x, r, e, normal);
	vec3 tangent = strand(uv.x + 0.01, r, e, n2) - strand(uv.x - 0.01, r, e, n2);
	vec3 side = cross(normal, tangent);
	side = length(side) > 1e-5 ? normalize(side) : vec3(0.0, 1.0, 0.0);
	float taper = pow(max(sin(PI * clamp(uv.x, 0.02, 0.98)), 0.0), 0.7);
	float w = width * mix(1.0, move == 1 ? 7.0 : 5.5, kind) * (0.5 + r.z) * taper * mix(0.4, 1.0, gather) * (1.0 - 0.4 * breakup);
	if (move == 1) w *= 1.0 - 0.85 * normal.y * normal.y; // wide strips would starburst over the dome's crown
	return p + side * (uv.y - 0.5) * w;
}
