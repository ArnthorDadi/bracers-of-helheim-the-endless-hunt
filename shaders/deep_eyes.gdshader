shader_type canvas_item;
// The background of a map laid out large, and the pairs of eyes in it that watch the pointer.

// What shaders/deep.gdshader drew, a pixel for each block.
uniform sampler2D paint : filter_nearest;
// Where the sheet begins on the map, and the pointer on the map, in pixels.
uniform vec2 begins = vec2(0.0);
uniform vec2 pointer = vec2(0.0);
uniform vec3 low : source_color = vec3(0.3, 0.08, 0.5);
uniform vec3 high : source_color = vec3(0.04, 0.4, 0.38);
// The pairs in sight: where on the map, how big, and how far open. Nothing is there where they are shut.
uniform vec4 eyes[8];

varying vec2 place;

void vertex() {
	place = VERTEX + begins;
}

void fragment() {
	vec3 color = texture(paint, UV).rgb;
	// The eyes, in finer blocks than the dark, or their pupils would be lost.
	vec2 at = (floor(place / 2.0) + 0.5) * 2.0;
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
