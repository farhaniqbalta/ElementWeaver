// Water 22's floor layer, from Water 20's (Water 19 look A): a soft shadow under the ball, the gather area soaked dark and
// patchy while it charges with pale ripples running in toward the caster, wet puddles with a foam lace edge and faint
// pale current lines (the spots drops lift off and the sheet the ring wave leaves), and a foam ring at the wave's foot. Vec4 uniforms are (x, z, radius, strength) in the
// caster's frame.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

#include "noise.gdshaderinc"

uniform vec3 origin;
uniform vec4 shadow;
uniform vec4 soak;
uniform vec4 ring;
uniform vec4 puddles[12];
uniform float flow = 0.0;
varying vec2 at;

void vertex() {
	at = VERTEX.xz + origin.xz;
}

void fragment() {
	float n = fbm(vec3(at * 4.0, flow * 0.01));
	float n2 = fbm(vec3(at * 7.0 + 3.0, flow * 0.015));
	float sd = length(at - shadow.xy) / max(shadow.z, 0.001);
	float alpha = shadow.w * (1.0 - smoothstep(0.2, 1.0, sd));
	float kr = length(at - soak.xy);
	float kd = kr / max(soak.z, 0.001) + (n - 0.5) * 0.4;
	float inside = soak.w * (1.0 - smoothstep(0.7, 1.0, kd));
	alpha = max(alpha, inside * 0.45);
	// the water drawn in: broken pale ripples that run toward the caster
	float rip = fract(kr * 2.4 + flow * 0.04 + n * 0.5);
	float ripple = inside * (1.0 - smoothstep(0.0, 0.07, abs(rip - 0.5))) * step(0.45, n) * smoothstep(0.1, 0.3, kd);
	float wet = inside * 0.3;
	float lace = 0.0;
	for (int i = 0; i < 12; i++) {
		vec4 p = puddles[i];
		if (p.w <= 0.0) {
			continue;
		}
		float pd = length(at - p.xy) / max(p.z, 0.001) + (n - 0.5) * 0.5;
		wet = max(wet, p.w * (1.0 - smoothstep(0.9, 1.0, pd)));
		lace = max(lace, p.w * (1.0 - smoothstep(0.0, 0.07, abs(pd - 0.92))) * step(0.45, n));
	}
	float line = (1.0 - smoothstep(0.0, 0.035, abs(n2 - 0.5))) * wet;
	float rd = abs(length(at - ring.xy) - ring.z) + (n - 0.5) * 0.08;
	float rim = ring.w * (1.0 - smoothstep(0.0, 0.06, rd)) * step(0.35, n);
	vec3 col = vec3(0.01, 0.03, 0.10);
	col = mix(col, vec3(0.02, 0.22, 0.42), wet);
	alpha = max(alpha, wet * 0.75);
	col = mix(col, vec3(0.36, 0.78, 0.86), line * 0.55);
	col = mix(col, vec3(0.55, 0.85, 0.92), ripple * 0.7);
	alpha = max(alpha, ripple * 0.6);
	col = mix(col, vec3(0.75, 0.95, 0.98), max(lace, rim));
	alpha = max(alpha, max(lace, rim) * 0.9);
	ALBEDO = col;
	ALPHA = alpha;
}
