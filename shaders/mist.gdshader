shader_type canvas_item;
// Thin mist that drifts over the floor. It stays put in the world while the camera moves.

uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec4 tint : source_color = vec4(0.62, 0.72, 0.85, 1.0);
uniform float strength = 0.3;
// In seconds. Counted by the game, so it stops with it.
uniform float time = 0.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	// Half as high as wide, like everything on the floor.
	vec2 at = world * vec2(1.0, 2.0) / 1500.0;
	float slow = texture(noise, at + vec2(time * 0.006, time * 0.003)).r;
	float fast = texture(noise, at * 2.3 - vec2(time * 0.011, time * 0.004)).r;
	COLOR = vec4(tint.rgb, smoothstep(0.42, 0.85, slow * 0.6 + fast * 0.4) * strength);
}
