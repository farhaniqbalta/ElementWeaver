// The storm's ragged, drifting edge (M6.1d, looks only; the hit circle stays round): a radius
// factor about 0.85..1.15 by direction, shared by the cloud and its shadow. Needs noise.gdshaderinc.
float storm_lump(vec2 at, float flow) {
	vec2 dir = at / max(length(at), 0.001);
	return 1.0 + clamp((fbm(vec3(dir * 2.2, flow * 0.004)) - 0.5) * 0.7, -0.15, 0.15);
}
