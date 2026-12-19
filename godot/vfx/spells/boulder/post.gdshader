// Earth 24 · drawn over the whole frame (Water 23's post.gdshader, from Air 12's lens.gdshader, with a green vein wash
// for Earth): the world dims and drains while the move holds its breath, anime speed lines round a focus, colour split,
// a white flash and impact frames (the frame cut to inverted black and white). Screen units are fractions of the
// frame's height.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 centre = vec2(0.5); // the focus, screen UV
uniform float aspect = 1.3333;
uniform float dark = 0.0; // the world dims and drains
uniform float tint = 0.0; // a green wash, the colour of the veins
uniform float lines = 0.0; // speed lines
uniform float clear = 0.25; // the radius the speed lines leave clear round the focus
uniform float seed = 0.0; // changes the speed lines (per few ticks)
uniform float split = 0.0; // colour split
uniform float flash = 0.0;
uniform float impact = 0.0; // 1 shows the inverted impact frame
uniform float vignette = 0.0;

float h1(float x) {
	return fract(sin(x * 127.1 + seed * 311.7) * 43758.5453);
}

void fragment() {
	vec2 d = (SCREEN_UV - centre) * vec2(aspect, 1.0);
	float r = length(d);
	vec2 dir = d / max(r, 1e-5) / vec2(aspect, 1.0);
	float sp = split * (0.3 + r);
	vec3 col = vec3(texture(screen, SCREEN_UV + dir * sp).r, texture(screen, SCREEN_UV).g, texture(screen, SCREEN_UV - dir * sp).b);
	float lum = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, vec3(lum) * vec3(0.9, 0.86, 0.8), dark * 0.75);
	col *= 1.0 - dark * 0.45;
	col = mix(col, col * vec3(0.8, 1.08, 0.82) + vec3(0.0, 0.05, 0.02), tint);
	// speed lines: thin wedges round the focus, clear near it, flickering per seed
	float ang = atan(d.y, d.x) / 6.2831853 + 0.5;
	float cells = 150.0;
	float id = floor(ang * cells);
	float fr = fract(ang * cells);
	float on = step(0.66, h1(id));
	float wid = 0.06 + 0.2 * h1(id + 17.0);
	float wedge = 1.0 - smoothstep(wid * 0.5, wid * 0.5 + 0.05, abs(fr - 0.5));
	float start = clear * (0.8 + 0.7 * h1(id + 5.0));
	float ln = on * wedge * smoothstep(start, start + 0.18, r);
	col = mix(col, vec3(1.0, 0.97, 0.9), ln * lines);
	col *= 1.0 - vignette * smoothstep(0.35, 0.95, r);
	col = mix(col, vec3(1.0), flash);
	float ink = 1.0 - smoothstep(0.18, 0.32, dot(col, vec3(0.3, 0.59, 0.11)));
	col = mix(col, vec3(ink), impact);
	COLOR = vec4(col, 1.0);
}
