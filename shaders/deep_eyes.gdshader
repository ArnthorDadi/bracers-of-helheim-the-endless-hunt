shader_type canvas_item;
// The background of a map laid out large, and the pairs of eyes in it that watch the hunter. Plain white
// with a black dot, cut from paper by hand.

// What shaders/deep.gdshader drew, a pixel for each block.
uniform sampler2D paint : filter_nearest;
// Where the sheet begins on the map, and the hunter on the map, in pixels.
uniform vec2 begins = vec2(0.0);
uniform vec2 hunter = vec2(0.0);
// The pairs in sight: where on the map, how big, and how far open. Nothing is there where they are shut.
uniform vec4 eyes[8];
// How far the patch over the left eye of each has come out, 0 for all but Odin.
uniform float patches[8];

varying vec2 place;

// The white of an eye, the black of it, the ring in the black, and the patch.
const vec3 WHITE = vec3(0.93, 0.92, 0.88);
const vec3 BLACK = vec3(0.02, 0.02, 0.035);
const vec3 RING = vec3(0.2, 0.2, 0.24);
const vec3 PATCH = vec3(0.075, 0.07, 0.085);

void vertex() {
	place = VERTEX + begins;
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Pixels from here to the edge of a round piece, below 0 on it. Cut by hand: in `sides` straight snips from `turn` on.
// `flatter` presses it down.
float cut(vec2 at, float size, float flatter, float sides, float turn) {
	vec2 round_at = at * vec2(1.0, flatter);
	float far = max(length(round_at), 0.001);
	float snip = TAU / sides;
	float along = mod(atan(round_at.y, round_at.x) + turn, snip) - snip * 0.5;
	float edge = size * cos(snip * 0.5) / cos(along);
	return (far - edge) * far / max(length(round_at * vec2(1.0, flatter)), 0.001);
}

float on(float gap) {
	return clamp(0.5 - gap, 0.0, 1.0);
}

void fragment() {
	vec3 color = texture(paint, UV).rgb;
	// The strokes of a marker, as on the walls.
	float marker = 0.9 + 0.2 * noise(vec2(dot(place, vec2(0.8, 0.6)) * 0.03, dot(place, vec2(-0.6, 0.8)) * 0.4));
	for (int i = 0; i < 8; i++) {
		vec2 middle = eyes[i].xy;
		float big = eyes[i].z;
		float lids = eyes[i].w;
		float patch_out = patches[i];
		if (max(lids, patch_out) < 0.05 || distance(place, middle) > big * 4.0) {
			continue;
		}
		vec2 toward = hunter - middle;
		vec2 gaze = toward / max(length(toward), 0.001) * big * 0.5 * smoothstep(0.0, 60.0, length(toward));
		for (float k = patch_out > 0.0 ? 1.0 : 0.0; k < 2.0; k++) {
			if (lids < 0.05) {
				break;
			}
			vec2 eye = place - middle - vec2((k - 0.5) * big * 2.9, 0.0);
			float turn = hash(floor(middle) + k) * TAU;
			float flatter = 1.2 / lids;
			// The shadow it throws on the dark, the white, and the black dot with a thin ring in it.
			color *= 1.0 - 0.55 * on(cut(eye - vec2(3.0, 5.0), big, flatter, 10.0, turn));
			float white = on(cut(eye, big, flatter, 10.0, turn));
			color = mix(color, WHITE * marker, white);
			float dot_gap = length(eye - gaze) - big * 0.5;
			color = mix(color, BLACK, white * on(dot_gap));
			color = mix(color, RING, white * on(abs(dot_gap + big * 0.2) - 0.7));
		}
		if (patch_out > 0.05) {
			// A round piece where his left eye was, on a thin cord that is lost in the dark on both sides, as around a head.
			vec2 at = (place - middle + vec2(big * 1.45, 0.0)) / vec2(1.0, patch_out);
			float turn = hash(floor(middle)) * TAU;
			vec2 side = vec2(0.894, -0.447);
			float cord = abs(dot(at, vec2(-side.y, side.x))) - big * 0.08;
			color = mix(color, WHITE * 0.75, on(cord) * smoothstep(big * 2.7, big * 1.2, abs(dot(at, side))));
			color *= 1.0 - 0.55 * on(cut(at - vec2(3.0, 5.0), big * 1.1, 1.0, 10.0, turn));
			float leather = cut(at, big * 1.1, 1.0, 10.0, turn);
			color = mix(color, WHITE * 0.8 * marker, on(leather - 1.8));
			color = mix(color, PATCH * marker, on(leather));
		}
	}
	COLOR = vec4(color, 1.0);
}
