shader_type canvas_item;
render_mode unshaded, blend_disabled;
// One-shot bake of the island's static fields (see meadow.gdshaderinc) into a half-float target:
// the same maths the shaders ran per pixel before, so the picture does not change.
#define MEADOW_BAKE
#include "res://arena/noise.gdshaderinc"
#include "res://arena/meadow.gdshaderinc"
uniform vec4 rect = vec4(-20.0, -20.0, 112.0, 88.0); // metres covered: x, z, width, depth

void fragment() {
	COLOR = vec4(meadow_fields(rect.xy + UV * rect.zw), 1.0);
}
