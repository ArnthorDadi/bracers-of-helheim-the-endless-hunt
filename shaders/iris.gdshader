shader_type canvas_item;
// Darkness with a round hole in it, for travelling from map to map.

// All in pixels.
uniform vec2 size = vec2(1280.0, 720.0);
uniform vec2 middle = vec2(640.0, 360.0);
uniform float radius = 0.0;
uniform vec4 dark : source_color = vec4(0.02, 0.03, 0.05, 1.0);
uniform vec4 rim : source_color = vec4(0.45, 0.85, 1.0, 1.0);

void fragment() {
	float beyond = distance(UV * size, middle) - radius;
	// Glows like the portal at the edge. Gone when the hole has closed.
	float glow = exp(-max(beyond, 0.0) / 14.0) * smoothstep(0.0, 60.0, radius);
	COLOR = vec4(mix(dark.rgb, rim.rgb, glow * 0.8), smoothstep(-3.0, 3.0, beyond));
}
