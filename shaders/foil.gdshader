shader_type canvas_item;
render_mode unshaded;
// Cosmos foil, for the named dead (Draugr._light_rim): three sheets of shapes under the print. The deeper a sheet, the
// further it slides as the card tilts, and the tilt picks each shape's one colour. Specks flash at one tilt only.
// He tilts as he walks: the tilt is where he stands, so one material serves them all.

// Pixels of his picture to one of the foil's.
uniform float grain = 0.75;
uniform vec3 night : source_color = vec3(0.09, 0.07, 0.2);

varying vec2 at;
varying flat vec2 tilt;

void vertex() {
	at = VERTEX;
	vec2 stands = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	tilt = stands / vec2(420.0, 300.0) + vec2(sin(TIME * 0.9), cos(TIME * 0.7)) * 0.12;
}

vec3 dice(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

vec3 hue(float h) {
	return clamp(abs(fract(h + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}

// A disc, a ring, a star or a cross.
float shape(vec2 p, float kind, float r) {
	float d = length(p);
	if (kind < 0.42) {
		return smoothstep(r, r - 1.2, d);
	}
	if (kind < 0.66) {
		return smoothstep(1.9, 0.9, abs(d - r * 0.85));
	}
	vec2 a = abs(p);
	if (kind < 0.86) {
		return smoothstep(0.0, 1.0, r * 1.25 - (a.x + a.y + 3.2 * sqrt(a.x * a.y)));
	}
	return smoothstep(1.0, 0.0, max(min(a.x, a.y) - r * 0.22, max(a.x, a.y) - r));
}

vec3 sheet(vec2 p, float cell, float slide, float seed) {
	p += tilt * slide;
	vec2 id = floor(p / cell);
	vec3 a = dice(id + seed);
	vec3 b = dice(id + seed + 71.7);
	if (a.x > 0.72) {
		return vec3(0.0);
	}
	float r = cell * mix(0.1, 0.34, b.x * b.x);
	vec2 q = p - (id + 0.5) * cell - (a.yz - 0.5) * (cell - 2.0 * r) * 0.9;
	vec3 colour = mix(vec3(1.0), hue(b.z + dot(tilt, vec2(0.55, 0.4))), 0.72);
	// Each faces its own way a little, so they do not all light at once.
	float facing = 0.5 + 0.5 * cos(6.283 * (a.y + dot(tilt, vec2(cos(b.z * 6.283), sin(b.z * 6.283))) * 0.8));
	return colour * shape(q, b.y, r) * (0.45 + 0.8 * facing);
}

void fragment() {
	vec4 own = COLOR;
	vec2 p = at / grain;
	vec3 made = own.rgb * 0.7 + night * 0.4;
	made += sheet(p, 21.0, 46.0, 9.0) * 0.42;
	made += sheet(p, 36.0, 24.0, 23.0) * 0.6;
	made += sheet(p, 58.0, 9.0, 51.0) * 0.75;
	vec2 cell = floor(p / 7.0);
	vec3 r = dice(cell + 5.0);
	vec3 t = dice(cell + 91.0);
	float flash = pow(max(0.0, cos(6.283 * (r.z + dot(tilt, t.xy - 0.5) * 3.5))), 26.0) * step(r.x, 0.5);
	made += flash * smoothstep(2.2, 0.4, length(p - (cell + 0.25 + 0.5 * t.yz) * 7.0));
	// Never on the ink: it holds him together.
	float ink = smoothstep(0.1, 0.2, dot(own.rgb, vec3(0.3, 0.59, 0.11)));
	COLOR = vec4(mix(own.rgb, made, ink), own.a);
}
