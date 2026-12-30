shader_type canvas_item;
// The background of a map laid out large, and the pairs of eyes in it that watch the pointer. Drawn as all else is: flat
// shapes with an ink line around them, cut from paper with a pale edge.

// What shaders/deep.gdshader drew, a pixel for each block.
uniform sampler2D paint : filter_nearest;
// Where the sheet begins on the map, and the pointer on the map, in pixels.
uniform vec2 begins = vec2(0.0);
uniform vec2 pointer = vec2(0.0);
uniform vec3 low : source_color = vec3(0.3, 0.08, 0.5);
uniform vec3 high : source_color = vec3(0.04, 0.4, 0.38);
// The pairs in sight: where on the map, how big, and how far open. Nothing is there where they are shut.
uniform vec4 eyes[8];
// How far the patch over the left eye of each has come out, 0 for all but Odin.
uniform float patches[8];

varying vec2 place;

// The cut edge of the paper (Paper.EDGE), the ink, and the eye itself.
const vec3 EDGE = vec3(0.93, 0.89, 0.78);
const vec3 INK = vec3(0.03, 0.03, 0.06);
const vec3 WHITE = vec3(0.6, 0.86, 0.83);
const vec3 LEATHER = vec3(0.27, 0.15, 0.1);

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
		vec2 toward = pointer - middle;
		vec2 gaze = toward / max(length(toward), 0.001) * big * 0.5 * smoothstep(0.0, 60.0, length(toward));
		for (float k = patch_out > 0.0 ? 1.0 : 0.0; k < 2.0; k++) {
			if (lids < 0.05) {
				break;
			}
			vec2 eye = place - middle - vec2((k - 0.5) * big * 2.9, 0.0);
			float turn = hash(floor(middle) + k) * TAU;
			float flatter = 1.7 / lids;
			// The shadow it throws on the dark, its pale edge, the ink line, and the eye.
			color *= 1.0 - 0.55 * on(cut(eye - vec2(4.0, 6.0), big + 4.0, flatter, 8.0, turn));
			float shape = cut(eye, big, flatter, 8.0, turn);
			color = mix(color, EDGE * 0.85, on(shape - 4.0));
			color = mix(color, INK, on(shape - 2.2));
			float white = on(shape);
			color = mix(color, mix(WHITE, high * 2.0, 0.2) * marker, white);
			color = mix(color, INK, white * on(cut(eye - gaze, big * 0.46, 1.0, 7.0, turn)));
		}
		if (patch_out > 0.05) {
			vec2 at = place - middle + vec2(big * 1.45, 0.0);
			// The band lies in a bow over both his eyes, and the patch hangs from it, flat on top and round below.
			vec2 bow = place - middle - vec2(0.0, big * 3.18);
			float strap = max(abs(length(bow) - big * 4.5) - big * 0.1, abs(bow.x) - big * 3.0 * patch_out);
			float leather = max(cut(at + vec2(0.0, big * 0.12), big * 1.2, 1.0 / patch_out, 9.0, 0.35), -at.y - big * 0.95);
			float both = min(strap, leather);
			color *= 1.0 - 0.55 * smoothstep(12.0, 2.0, both);
			color = mix(color, EDGE * 0.85, on(both - 4.0));
			color = mix(color, INK, on(both - 2.2));
			color = mix(color, LEATHER * 0.8 * marker, on(strap));
			color = mix(color, INK, on(leather - 2.2));
			color = mix(color, LEATHER * marker, on(leather));
			// Stitches along its rim.
			float stitch = step(0.5, fract(atan(at.y, at.x) / TAU * 16.0));
			color = mix(color, EDGE * 0.6, stitch * on(abs(leather + big * 0.2) - 0.8));
		}
	}
	COLOR = vec4(color, 1.0);
}
