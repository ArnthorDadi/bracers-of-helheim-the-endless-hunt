shader_type canvas_item;
// A band of light that runs along the arm when another bracer is put on.

uniform vec4 shine : source_color = vec4(1.0);
// Where the band is, from 0 at the left end to 1 at the right.
uniform float place = -1.0;
uniform vec2 size = vec2(1.0);

varying vec2 local;

void vertex() {
	local = VERTEX / size;
}

void fragment() {
	float slant = local.x - (0.5 - local.y) * 0.08;
	float band = 1.0 - smoothstep(0.0, 0.13, abs(slant - place));
	COLOR.rgb += shine.rgb * band * 0.75;
}
