// Fire 23: copied unchanged from Fire 19.
// Fire 19 (copied from Fire 18) shared helpers for the textured density shaders. Same tongue frame as tongue.gdshaderinc:
// u -1 tail .. +1 head (the tongue's motion), v -1 .. +1 across. Texture flow runs from head to tail.

// Smooth teardrop: 1 along the spine, 0 at the outline. Rounded head at +u, narrowing tail at -u.
float tongue_shape(float u, float v) {
	float half_w = mix(0.22, 0.95, smoothstep(-1.0, 0.4, u));
	float across = 1.0 - smoothstep(0.0, half_w, abs(v));
	float head = 1.0 - smoothstep(0.45, 1.0, u);
	float tail = smoothstep(-1.0, -0.15, u);
	return across * head * tail;
}

// Fire 15's burn-out, kept for the textured sets: thin parts go first as life runs 0..1, so a tongue breaks into licks.
float burn_out(float d, float life) {
	float thr = life * life * 0.75;
	return smoothstep(thr, thr + 0.25, d);
}
