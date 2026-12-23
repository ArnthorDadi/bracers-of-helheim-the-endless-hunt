shader_type canvas_item;
// A band of light that runs up the arm when another bracer is put on.

uniform vec4 shine : source_color = vec4(1.0);
// Where the band is, from 0 at the bottom to 1 at the top.
uniform float place = -1.0;
uniform vec2 size = vec2(1.0);

varying vec2 local;

void vertex() {
	local = VERTEX / size;
}

void fragment() {
	float slant = 1.0 - local.y - (0.5 - local.x) * 0.06;
	float band = 1.0 - smoothstep(0.0, 0.13, abs(slant - place));
	COLOR.rgb += shine.rgb * band * 0.75;
}
