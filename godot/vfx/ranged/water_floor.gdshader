// Water 20 (lab water-20-ranged-combo/floor_fx.gdshader) floor layer, in world units: a soft shadow under the head, a splash ring and a wet puddle with a foam lace edge.
// Vec4 uniforms are (x, z, radius, strength) in world units.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

#include "res://vfx/water/noise.gdshaderinc"

uniform vec4 shadow;
uniform vec4 ring;
uniform vec4 puddle;
uniform float flow = 0.0;
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float n = fbm(vec3(at * 4.0, flow * 0.01));
	float sd = length(at - shadow.xy) / shadow.z;
	float shade = shadow.w * (1.0 - smoothstep(0.2, 1.0, sd));
	float pd = length((at - puddle.xy) * vec2(0.8, 1.0)) / max(puddle.z, 0.001) + (n - 0.5) * 0.5;
	float wet = puddle.w * (1.0 - smoothstep(0.9, 1.0, pd));
	float lace = puddle.w * (1.0 - smoothstep(0.0, 0.06, abs(pd - 0.92))) * step(0.45, n);
	float rd = abs(length(at - ring.xy) - ring.z) + (n - 0.5) * 0.06;
	float rim = ring.w * (1.0 - smoothstep(0.0, 0.05, rd));
	vec3 col = vec3(0.01, 0.03, 0.10);
	float alpha = shade;
	col = mix(col, vec3(0.02, 0.22, 0.42), wet);
	alpha = max(alpha, wet * 0.7);
	col = mix(col, vec3(0.75, 0.95, 0.98), max(lace, rim));
	alpha = max(alpha, max(lace, rim) * 0.9);
	ALBEDO = col;
	ALPHA = alpha;
}
