shader_type canvas_item;
// The paper look for things that are drawn, not sprites (Paper.flat): whatever is painted solid becomes one
// flat colour, and what is painted thin (a shadow on the ground, a glow) is left out. Copies of a thing
// painted so, a little to each side behind it, are its pale cut edge.

uniform vec4 edge : source_color = vec4(0.93, 0.89, 0.78, 1.0);

void fragment() {
	COLOR = vec4(edge.rgb, step(0.9, COLOR.a));
}
