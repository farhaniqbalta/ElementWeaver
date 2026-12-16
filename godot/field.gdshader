// Placeholder phenomena look (presentation only), drawn as one MultiMesh.
// INSTANCE_CUSTOM: x = pattern kind (0 hot jagged edge, 1 wet ripple, 2 steam puffs,
// 3 ground line: rupture / seam band, 4 rainstorm, 5 cyclone, 6 solid shot), y = lifetime fade,
// z = drawing (moving under Draw).
shader_type canvas_item;

varying vec4 custom;

void vertex() {
	custom = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 p = UV - 0.5;
	float kind = custom.x;
	float fade = custom.y;
	float alpha = 0.14;
	float edge = 0.0;
	if (kind > 2.5 && kind < 3.5) {
		// Ground line (quad = length x width): bright long edges, moving cracks, end taper.
		float across = abs(p.y) * 2.0; // 0 on the axis, 1 at the long edges
		float along = abs(p.x) * 2.0;
		edge = smoothstep(0.82, 1.0, across) + 0.6 * smoothstep(0.92, 1.0, along);
		float cracks = step(0.86, fract(UV.x * 9.0 + 0.35 * sin(UV.y * 12.0) + TIME * 0.4));
		alpha = 0.22 + 0.25 * cracks * (1.0 - across);
		alpha *= smoothstep(1.0, 0.9, along);
	} else {
		float d = length(p) * 2.0; // 0 at centre, 1 at the edge
		if (d > 1.0) {
			discard;
		}
		float a = atan(p.y, p.x);
		if (kind > 5.5) {
			// Solid shot (M6.4e): a filled disc with a bright rim, readable on the meadow.
			alpha = 0.75;
			edge = smoothstep(0.7, 0.95, d);
		} else if (kind < 0.5) {
			// Hot: flickering jagged edge.
			float r = 0.93 + 0.05 * sin(a * 7.0 + TIME * 9.0);
			if (d > r + 0.03) {
				discard;
			}
			edge = smoothstep(0.035, 0.0, abs(d - r));
		} else if (kind < 1.5) {
			// Wet: edge plus an expanding inner ripple.
			float ripple = 0.4 + 0.3 * fract(TIME);
			edge = max(smoothstep(0.03, 0.0, abs(d - 0.96)), 0.5 * smoothstep(0.025, 0.0, abs(d - ripple)));
		} else if (kind < 3.5) {
			// Steam: edge plus drifting puffs.
			edge = smoothstep(0.03, 0.0, abs(d - 0.96));
			vec2 q = p * 2.0;
			float puffs = 0.0;
			for (int k = 0; k < 6; k++) {
				float ang = 6.2831853 * float(k) / 6.0 + TIME * 0.6;
				puffs = max(puffs, smoothstep(0.24, 0.18, length(q - 0.55 * vec2(cos(ang), sin(ang)))));
			}
			alpha += 0.14 * puffs;
		} else if (kind < 4.5) {
			// Rainstorm: falling streaks and expanding ripples, kept faint over enemies.
			edge = smoothstep(0.012, 0.0, abs(d - 0.98));
			vec2 cell = vec2(floor(p.x * 28.0), p.y * 7.0 - TIME * 5.0);
			float drop = fract(sin(cell.x * 78.233) * 43758.5453 + floor(cell.y) * 0.37);
			float streak = step(0.8, drop) * smoothstep(0.5, 1.0, fract(cell.y));
			float ripple = smoothstep(0.012, 0.0, abs(d - fract(TIME * 0.7)));
			alpha = 0.07 + 0.22 * streak + 0.12 * ripple;
		} else {
			// Cyclone: rotating spiral arcs.
			edge = smoothstep(0.015, 0.0, abs(d - 0.97));
			float arm = step(0.78, fract((a + d * 5.0 - TIME * 4.0) / 6.2831853 * 4.0));
			alpha = 0.05 + 0.22 * arm * smoothstep(0.1, 0.5, d);
		}
	}
	alpha += custom.z * 0.06; // a moving (drawn) field reads slightly brighter
	COLOR = vec4(COLOR.rgb, (alpha + 0.65 * edge) * fade * COLOR.a); // style alpha 0 hides a kind
}
