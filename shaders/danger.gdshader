shader_type canvas_item;
// Red screen edges. The middle always stays clear, so nothing in the fight is hidden.

uniform float strength = 0.0;

void fragment() {
	vec2 from_middle = abs(UV - 0.5) * 2.0;
	float edge = smoothstep(0.85, 1.42, length(from_middle));
	COLOR = vec4(0.75, 0.03, 0.05, edge * strength * 0.75);
}
