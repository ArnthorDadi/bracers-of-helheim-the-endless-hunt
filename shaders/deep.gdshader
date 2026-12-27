shader_type canvas_item;
// What lies around the rooms of a map: thick paint stirred slowly round the middle of the screen, dark but for its
// ridges, and here and there a pair of eyes in it that watches the pointer. It stays where it is when he walks.

// The screen and the pointer on it, in pixels.
uniform vec2 screen = vec2(1280.0, 720.0);
uniform vec2 pointer = vec2(640.0, 360.0);
// The two paints, and the dark they are stirred into.
uniform vec3 low : source_color = vec3(0.3, 0.08, 0.5);
uniform vec3 high : source_color = vec3(0.04, 0.4, 0.38);
uniform vec3 dark : source_color = vec3(0.03, 0.02, 0.06);
// How fast it turns. 0 holds it still.
uniform float pace = 1.0;
// The pairs of eyes in sight: where on the screen, how big, and how far open. Nothing is there where they are shut.
uniform vec4 eyes[8];

const float BLOCK = 4.0;
// How far round the paint is wound from the rim to the middle.
const float WOUND = 3.4;

void fragment() {
	// In blocks, as all else is drawn.
	vec2 at = (floor(UV * screen / BLOCK) + 0.5) * BLOCK;
	float time = TIME * pace;

	// Wound round the middle, tighter the closer in, and all of it turning.
	vec2 p = (at - screen * 0.5) / length(screen);
	float far = length(p);
	float angle = atan(p.y, p.x) + WOUND * exp(-far * 2.6) * 2.0 + time * 0.05;
	p = vec2(cos(angle), sin(angle)) * far * 9.0;

	// Stirred: each pass pushes the paint along by where the last one left it.
	vec2 drift = vec2(p.x + p.y);
	for (int i = 0; i < 5; i++) {
		drift += sin(max(p.x, p.y)) + p;
		p += 0.5 * vec2(cos(5.1 + 0.35 * drift.y + time * 0.16), sin(drift.x - time * 0.14));
		p -= cos(p.x + p.y) - sin(p.x * 0.7 - p.y);
	}

	// Near 0 is the one paint, near 2 the other, and the dark lies between and around them.
	float paint = clamp(length(p) * 0.115, 0.0, 2.0);
	float first = max(0.0, 1.0 - 2.1 * abs(1.0 - paint));
	float second = max(0.0, 1.0 - 2.1 * paint);
	float rest = 1.0 - min(1.0, first + second);
	vec3 color = low * first + high * second + dark * rest;
	// Wet where it lies thickest.
	color += (low * smoothstep(0.75, 1.0, first) + high * smoothstep(0.75, 1.0, second)) * 0.35;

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
			color += (high + 0.06) * 0.6 * lids * exp(-length(eye) / (big * 1.6));
			color = mix(color, mix(mix(vec3(0.72, 0.92, 0.9), high * 2.0, 0.2), low * 0.12, pupil), white);
		}
	}
	COLOR = vec4(color, 1.0);
}
