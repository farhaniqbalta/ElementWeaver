// M6.4f: the lab draws in Compatibility, where a shader's colour is written as it is; the game renders Mobile,
// which takes it as linear and encodes it to sRGB, washing the lab's colours out. The fusion shaders pass their
// hard-coded colours through this, so the game shows what the owner approved.
vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}
