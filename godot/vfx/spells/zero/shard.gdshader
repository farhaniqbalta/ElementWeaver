// Ice 01 · one piece of the frozen screen as it breaks away: a Voronoi cell of glass.gdshaderinc carried, spun and
// grown toward the camera by the stage. COLOR.rg is where this point of the pane was (screen UV), COLOR.b the light
// it catches as it turns, COLOR.a its fade. It shows the frost and the world it froze over, as the whole pane did,
// with bright cut edges.
shader_type canvas_item;
render_mode unshaded;
#include "res://vfx/spells/zero/glass.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float cold = 0.0;
varying vec4 was;

void vertex() {
	was = COLOR;
}

void fragment() {
	vec2 uv = was.rg;
	float fd = frost_density(uv);
	vec3 col = texture(screen, clamp(uv, vec2(0.001), vec2(0.999))).rgb;
	float lum = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, vec3(lum) * vec3(0.74, 0.9, 1.18) + vec3(0.03, 0.06, 0.1), 0.8 * cold);
	col = pane(col, uv, fd);
	float e = cell_border(uv).x;
	col = mix(col, vec3(0.97, 0.99, 1.0), (1.0 - smoothstep(0.0, 0.006, e)) * 0.9);
	col += vec3(0.6, 0.85, 1.0) * was.b * (0.25 + 0.5 * (1.0 - smoothstep(0.0, 0.05, e)));
	COLOR = vec4(col, was.a);
}
