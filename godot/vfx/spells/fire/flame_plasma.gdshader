// Fire 23: Fire 18 C (solar plasma), with TIME replaced by a clock uniform. Fire 18's header follows.
// Fire 18 · C · Solar plasma (artifact fire-18-plasma). Flame density pass on the Fire 15 tongue quads:
// the body is filled with hot granulation cells split by cooler lanes, flow-warped and drifting tail-ward, with
// thin bright filaments running along the motion near the outline. A "Sunforge" sun-surface look inside the flame.
// Texture: textures/plasma.png (R granulation, G filaments along the flow, B/A warp vectors, 0.5 = none).
// Output as Fire 15: R density, G density * heat, coloured by composite.gdshader.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;
#include "res://vfx/fire/tongue.gdshaderinc"
#include "res://vfx/spells/fire/tex_tongue.gdshaderinc"

uniform float clock = 0.0; // seconds, set per tick in place of TIME
uniform sampler2D plasma_tex : filter_linear_mipmap, repeat_enable;
uniform float gain = 0.05;
uniform float density_mul = 1.4;  // matches the procedural body mass
uniform float flow = 0.8;          // drift speed, head to tail
uniform float cell_scale = 0.45;   // granulation cells per tongue (higher = smaller cells)
uniform float cell_contrast = 1.5; // hot cell centres vs cool lanes
uniform float filament = 0.7;      // strength of the bright filaments
uniform float warp = 0.35;         // flow distortion of cells and filaments

void vertex() {
	cust = INSTANCE_CUSTOM;
	opacity = COLOR.a;
	tongue_vertex(MODEL_MATRIX, VIEW_MATRIX, PROJECTION_MATRIX, VERTEX, POSITION);
}

void fragment() {
	float u = UV.x * 2.0 - 1.0;
	float v = UV.y * 2.0 - 1.0;
	float t = clock * flow + cust.b * 13.0;
	vec2 base = vec2(UV.x * 0.5 + t * 0.12 + cust.b * 4.7, UV.y * 0.4 + cust.b * 1.9);
	vec4 w = texture(plasma_tex, base * 0.5 + vec2(t * 0.03, 0.0));
	vec2 wv = (w.ba - 0.5) * warp;
	vec2 pc = base * cell_scale * 1.3 + wv;
	float cells = mix(texture(plasma_tex, pc).r, texture(plasma_tex, pc * 1.9 + vec2(0.31, t * 0.04)).r, 0.25);
	float fil = texture(plasma_tex, vec2(UV.x * 0.45 + t * 0.3, UV.y * 0.8) + wv * 1.5 + cust.b * 3.0).g;
	float sh = tongue_shape(u + wv.x * 0.8, v + wv.y);
	float body = smoothstep(0.04, 0.4, sh);
	float rim = smoothstep(0.0, 0.2, sh) * (1.0 - 0.6 * body);
	float d = body * (0.2 + cell_contrast * cells * cells) + filament * fil * rim;
	d = burn_out(d, cust.r) * d;
	d *= density_mul * opacity * gain;
	ALBEDO = vec3(d, d * cust.g, 0.0);
	ALPHA = 1.0;
}
