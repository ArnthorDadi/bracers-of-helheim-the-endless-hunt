shader_type canvas_item;
render_mode blend_mul, unshaded;
// PROTOTYPE (Paper.on): the grain of the page, laid over the world and fixed to it, so it does not swim
// when the camera moves.

uniform float strength = 0.22;
// How much darker the corners of the screen are than its middle: the eye is drawn to him. In this
// shader, which already covers the screen, so it costs no pass of its own.
uniform float vignette = 0.3;
varying vec2 place;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	// Fine grain, soft blotches, and fibres that run mostly one way.
	float fine = hash(floor(place / 2.0));
	float blotch = noise(place / 90.0) * 0.6 + noise(place / 23.0) * 0.4;
	float fibre = smoothstep(0.78, 1.0, noise(vec2(place.x / 46.0 + place.y / 300.0, place.y / 3.0)));
	float dark = strength * (0.45 * fine + 0.75 * blotch) + 0.1 * fibre * strength;
	float corner = smoothstep(0.38, 0.78, distance(SCREEN_UV, vec2(0.5)));
	COLOR = vec4(vec3((1.0 - dark) * (1.0 - vignette * corner)), 1.0);
}
