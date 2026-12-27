shader_type canvas_item;
// What lies around the rooms of a map: a dark that turns slowly in itself, in layers like cut paper, and here and there
// a pair of eyes in it that watches the pointer. It stays darker than any floor, so a room is never lost in it.

// The screen, the pointer on it, and how far the dark has slid under the camera, all in pixels.
uniform vec2 screen = vec2(1280.0, 720.0);
uniform vec2 pointer = vec2(640.0, 360.0);
uniform vec2 slid = vec2(0.0);
// Two colours it turns between.
uniform vec3 low : source_color = vec3(0.1, 0.03, 0.2);
uniform vec3 high : source_color = vec3(0.02, 0.2, 0.2);
// How fast it turns. 0 holds it still.
uniform float pace = 1.0;
// The pairs of eyes in sight: where on the screen, how big, and how far open. Nothing is there where they are shut.
uniform vec4 eyes[8];

const float BLOCK = 4.0;

void fragment() {
	// In blocks, as all else is drawn.
	vec2 at = (floor(UV * screen / BLOCK) + 0.5) * BLOCK;
	vec2 there = at + slid;
	float time = TIME * pace * 0.11;

	// Folded in on itself a few times: rings that never close.
	vec2 p = there / 260.0;
	for (float i = 1.0; i < 5.0; i++) {
		p += vec2(sin(p.y * 1.3 + time * 1.7 + i * 1.9), cos(p.x * 1.2 - time * 1.3 + i * 2.7)) * 0.75 / sqrt(i);
	}
	float turn = sin(p.x * 1.4 + time) * cos(p.y * 1.4 - time * 0.7);
	float rings = turn * 4.5 + time * 1.5;
	float layer = floor(rings);
	float depth = fract(rings);
	// Each layer has its own colour, and a pale edge where it is cut.
	float mixed = 0.5 + 0.5 * sin(layer * 1.7 + time);
	vec3 color = mix(low, high, mixed) * (0.35 + 0.65 * depth);
	color += mix(high, low, mixed) * 0.55 * step(0.9, depth);

	// The eyes, in finer blocks than the dark, or their pupils would be lost.
	at = (floor(UV * screen / 2.0) + 0.5) * 2.0;
	for (int i = 0; i < 8; i++) {
		vec2 middle = eyes[i].xy;
		float big = eyes[i].z;
		float lids = eyes[i].w;
		if (lids < 0.05 || distance(at, middle) > big * 9.0) {
			continue;
		}
		vec2 toward = pointer - middle;
		vec2 gaze = toward / max(length(toward), 0.001) * big * 0.5 * smoothstep(0.0, 60.0, length(toward));
		for (float k = 0.0; k < 2.0; k++) {
			vec2 eye = at - middle - vec2((k - 0.5) * big * 2.9, 0.0);
			float white = step(length(eye * vec2(1.0, 1.7 / lids)), big);
			float pupil = step(length(eye - gaze), big * 0.44);
			color += (high + 0.06) * 0.9 * lids * exp(-length(eye) / (big * 1.6));
			color = mix(color, mix(mix(vec3(0.72, 0.92, 0.9), high * 3.0, 0.25), low * 0.12, pupil), white);
		}
	}
	COLOR = vec4(color, 1.0);
}
