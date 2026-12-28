shader_type canvas_item;
// What the rooms of a map lie on: dark paint stirred into whirls, and the paint lies in layers like cut paper, each with a
// pale edge. It is part of the map: it stays where it is under the rooms as the view goes over them. Drawn small, a
// pixel for each block of it, and laid out large by deep_eyes.gdshader.

// Where the sheet begins on the map, in pixels, and how many blocks it has.
uniform vec2 begins = vec2(0.0);
uniform vec2 blocks = vec2(320.0, 180.0);
// The two paints, and the dark they are stirred into.
uniform vec3 low : source_color = vec3(0.3, 0.08, 0.5);
uniform vec3 high : source_color = vec3(0.04, 0.4, 0.38);
uniform vec3 dark : source_color = vec3(0.03, 0.02, 0.06);
// How fast it moves. 0 holds it still.
uniform float pace = 1.0;

const float BLOCK = 4.0;
// How far round a whirl is wound in its middle, and how far apart the whirls are.
const float WOUND = 5.2;
const float APART = 860.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Turns p round the middle of its own square of a grid, most in the middle and not at all at the rim.
vec2 whirl(vec2 p, float size, float time) {
	vec2 cell = floor(p / size);
	vec2 middle = (cell + 0.5) * size;
	vec2 off = p - middle;
	float near = max(0.0, 1.0 - length(off) / (size * 0.5));
	float lot = hash(cell + size);
	float angle = (lot < 0.5 ? -1.0 : 1.0) * near * near * (WOUND + 1.1 * sin(time * 0.35 + lot * 30.0));
	return middle + mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * off;
}

// Which paint lies at a place on the map: near -1 the one, near 1 the other.
float stirred(vec2 at, float time) {
	// Whirls everywhere, a second set of them between the first.
	vec2 p = whirl(at, APART, time);
	p = whirl(p + APART * 0.5, APART, time) - APART * 0.5;
	p /= 300.0;
	// Folded in on itself a few times.
	for (float i = 1.0; i < 5.0; i++) {
		p += vec2(sin(p.y * 1.3 + time * 0.13 + i * 1.9), cos(p.x * 1.2 - time * 0.11 + i * 2.7)) * 0.75 / sqrt(i);
	}
	return sin(p.x * 1.4 + time * 0.09) * cos(p.y * 1.4 - time * 0.07);
}

void fragment() {
	vec2 at = begins + (floor(UV * blocks) + 0.5) * BLOCK;
	float time = TIME * pace;
	float turn = stirred(at, time);
	// Near -1 is the one paint, near 1 the other, and the dark lies between them.
	float first = smoothstep(0.12, 0.75, -turn);
	float second = smoothstep(0.12, 0.75, turn);
	// In layers: each is lit towards its edge, and the edge is cut pale.
	float rings = turn * 4.5 + time * 0.12;
	float depth = fract(rings);
	vec3 paint = low * first + high * second;
	vec3 color = mix(dark, paint, clamp(first + second, 0.0, 1.0)) * (0.5 + 0.6 * depth);
	// Its own edge, where one can be. An edge is never thinner than a block, or it would break into dots, and where the
	// layers lie too close to tell apart there is none. `steep` is how many of them one block spans.
	if (depth > 0.4) {
		float steep = 4.5 * max(abs(stirred(at + vec2(BLOCK, 0.0), time) - turn), abs(stirred(at + vec2(0.0, BLOCK), time) - turn));
		vec3 edge = mix(low, high, smoothstep(-0.35, 0.35, turn));
		color += edge * step(1.0 - clamp(steep * 1.15, 0.07, 0.6), depth) * (1.0 - smoothstep(0.2, 0.5, steep)) * (0.35 + 0.55 * max(first, second));
	}
	COLOR = vec4(color, 1.0);
}
