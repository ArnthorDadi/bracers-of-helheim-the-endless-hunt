shader_type canvas_item;
render_mode unshaded;
// The sheets of the title's picture (GatePicture): coloured card with a marker run over it, each piece its own way,
// lit cold from the gate, warm from the two fire bowls and for a moment by lightning. What gives light itself is
// painted with `lit` at 0. Black is a thrown shadow and is left as it is.

// The middle of the top edge of the picture, and how tall it is, on the canvas.
uniform vec2 middle = vec2(640.0, 0.0);
uniform float tall = 720.0;
uniform float lit = 1.0;
uniform float glow = 0.5;
uniform float fires = 1.0;
uniform float flash = 0.0;
// Specks of every grey, smoothed between: the marker and the fibres are this, pulled long.
uniform sampler2D specks : repeat_enable, filter_linear;

const vec3 COLD = vec3(0.42, 0.93, 1.0);
const vec3 WARM = vec3(1.0, 0.6, 0.25);

varying vec2 place;
// On the picture, in its heights: x from the middle, y from the top.
varying vec2 at;
varying flat vec2 way;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	// Fixed to the sheet, so the strokes go with it when it slides.
	place = VERTEX;
	at = ((MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy - middle) / tall;
	float turn = 0.45 + 0.7 * hash(floor(COLOR.rg * 997.0) * 0.37 + COLOR.b * 31.0);
	way = vec2(cos(turn), sin(turn));
}

void fragment() {
	if (COLOR.r + COLOR.g + COLOR.b > 0.004) {
		vec2 along = vec2(dot(place, way), dot(place, vec2(-way.y, way.x)));
		float stroke = textureLod(specks, along * vec2(0.028, 0.42) / 128.0, 0.0).r;
		float fibre = smoothstep(0.8, 0.95, textureLod(specks, (along.yx * vec2(0.09, 0.9) + 40.5) / 128.0, 0.0).r);
		COLOR.rgb *= 1.0 + (0.34 * (stroke - 0.5) + 0.14 * fibre) * mix(0.4, 1.0, lit);
		vec2 gate = vec2(at.x, (at.y - 0.52) * 0.85);
		vec2 bowl = vec2(abs(at.x) - 0.45, at.y - 0.55);
		vec3 light = vec3(0.5) + COLD * glow * 1.35 * exp(-length(gate) * 3.0);
		light += WARM * fires * 1.5 * exp(-length(bowl) * 7.5);
		light += vec3(0.8, 0.95, 1.1) * flash * 1.6 * smoothstep(0.75, 0.05, at.y);
		// Dark towards the edges of the picture.
		light *= 1.0 - 0.35 * smoothstep(0.45, 1.0, length(vec2(at.x * 0.8, at.y - 0.5)));
		COLOR.rgb *= mix(vec3(1.0), light, lit);
	}
}
