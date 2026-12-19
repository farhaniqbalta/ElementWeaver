// Air 06's noise (copied unchanged from lab/spikes/air-06-living-current-kit/noise.gdshaderinc), for wind.gdshader.
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return 0.57 * noise(p) + 0.29 * noise(p * 2.1 + 5.3) + 0.14 * noise(p * 4.3 + 11.7); }
