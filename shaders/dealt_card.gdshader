shader_type canvas_item;
render_mode unshaded;
// A collectable card lying in space (DealtCard): its paper, the ground behind its picture, and its tilt.
// `face` holds only what is printed on it, words and picture. All that is behind the print is made here, so the card
// can tilt and shine without its words being drawn again.
//
// The ground tells its rank. Common and rare: the thing's own colour. Epic: a night with clouds, at two depths.
// Legendary: the same night with cosmos foil on it. Three sheets of shapes, and the deeper a sheet, the further it
// slides as the card tilts; the tilt picks each shape's one colour; specks flash at one tilt only.

uniform sampler2D face : filter_linear;
uniform vec2 size = vec2(232.0, 340.0);
// The picture's window in the card: its corner and its size.
uniform vec4 window = vec4(14.0, 48.0, 204.0, 132.0);
uniform vec3 page : source_color = vec3(0.93, 0.89, 0.78);
uniform vec3 ink : source_color = vec3(0.09, 0.08, 0.11);
uniform vec3 tint : source_color = vec3(0.5);
uniform vec3 edge : source_color = vec3(0.93, 0.89, 0.78);
uniform vec3 mark : source_color = vec3(1.0, 0.76, 0.4);
uniform vec3 night : source_color = vec3(0.09, 0.07, 0.2);
uniform int rank = 0;
// How far it leans, -1 to 1 each way, and the same for the foil, which also stirs on its own.
uniform vec2 tilt = vec2(0.0);
uniform vec2 shine = vec2(0.0);
// 0 to 1: raised from the table, wearing the mark, struck by light, stepped back.
uniform float lift = 0.0;
uniform float marked = 0.0;
uniform float flash = 0.0;
uniform float dim = 0.0;
// How far it is turned about its upright, in radians: half a turn and its back is seen.
uniform float spin = 0.0;
// 0 to 1: what is in it shines out through its edge, in the colour of its rank.
uniform float charge = 0.0;
uniform vec3 aura : source_color = vec3(1.0);
// Which piece of paper it is: no two are cut alike.
uniform float cut = 0.0;

const float LEAN = 0.34;
const float EYE = 760.0;
const float RIM = 8.0;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

vec3 dice(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

vec3 hue(float h) {
	return clamp(abs(fract(h + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dice(i).x, dice(i + vec2(1.0, 0.0)).x, f.x), mix(dice(i + vec2(0.0, 1.0)).x, dice(i + vec2(1.0, 1.0)).x, f.x), f.y);
}

float clouds(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 17.0) * 0.3 + noise(p * 4.3 + 5.0) * 0.15;
}

// Where on the card's own plane the eye looks through this point of the screen.
vec2 under(vec2 q) {
	float ax = tilt.y * LEAN;
	float ay = -tilt.x * LEAN + spin;
	vec3 u = vec3(cos(ay), 0.0, -sin(ay));
	vec3 v = vec3(sin(ax) * sin(ay), cos(ax), sin(ax) * cos(ay));
	vec3 n = cross(u, v);
	vec3 ray = vec3(q, EYE);
	float far = EYE * n.z / dot(n, ray);
	// Edge on, or behind the eye: nothing of it is seen.
	if (abs(n.z) < 0.02 || far <= 0.0) {
		return vec2(100000.0);
	}
	vec3 hit = vec3(0.0, 0.0, -EYE) + ray * far;
	return vec2(dot(hit, u), dot(hit, v));
}

// Below 0 on the paper. The scissors went a little off.
float outside(vec2 p) {
	vec2 q = abs(p - size * 0.5) - size * 0.5 + 2.0;
	float slip = (noise(p * 0.07 + cut) - 0.5) * 3.6 + (noise(p * 0.3 + cut) - 0.5) * 1.2;
	return max(q.x, q.y) + slip;
}

float in_box(vec2 p, vec4 box, float grown) {
	vec2 q = abs(p - box.xy - box.zw * 0.5) - box.zw * 0.5 - grown;
	return smoothstep(0.6, -0.6, max(q.x, q.y));
}

vec4 printed(vec2 p) {
	vec2 uv = p / size;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return vec4(0.0);
	}
	return textureLod(face, uv, 0.0);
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

vec3 sheet(vec2 p, float cell, float slide, float seed, float glare) {
	p += shine * slide;
	vec2 id = floor(p / cell);
	vec3 a = dice(id + seed);
	vec3 b = dice(id + seed + 71.7);
	if (a.x > 0.72) {
		return vec3(0.0);
	}
	float r = cell * mix(0.1, 0.34, b.x * b.x);
	vec2 q = p - (id + 0.5) * cell - (a.yz - 0.5) * (cell - 2.0 * r) * 0.9;
	vec3 colour = mix(vec3(1.0), hue(b.z + dot(shine, vec2(0.55, 0.4)) + dot(id, vec2(0.031, 0.047))), 0.72);
	// Each faces its own way a little, so they do not all light at once.
	float facing = 0.5 + 0.5 * cos(6.283 * (a.y + dot(shine, vec2(cos(b.z * 6.283), sin(b.z * 6.283))) * 0.8));
	return colour * shape(q, b.y, r) * (0.14 + glare * (0.35 + 0.85 * facing));
}

vec3 ground(vec2 p) {
	vec2 middle = window.xy + window.zw * (0.5 + shine * vec2(0.42, 0.38));
	float far = length((p - middle) / window.z);
	float glare = exp(-far * far * 5.0);
	if (rank < 2) {
		return tint * (0.16 + 0.05 * float(rank)) + tint * glare * (0.16 + 0.14 * float(rank)) + night * 0.3;
	}
	vec3 made = mix(night, night * 2.4 + 0.05, glare);
	float deep = clouds((p + shine * 40.0) * 0.022 + cut);
	float near = clouds((p + shine * 16.0) * 0.034 + cut + 40.0);
	made += vec3(0.30, 0.10, 0.52) * smoothstep(0.42, 0.85, deep) * (0.7 + glare);
	made += vec3(0.05, 0.26, 0.42) * smoothstep(0.48, 0.9, near) * (0.7 + glare);
	if (rank < 3) {
		return made;
	}
	made += sheet(p, 19.0, 46.0, 9.0 + cut, glare) * 0.45;
	made += sheet(p, 32.0, 24.0, 23.0 + cut, glare) * 0.68;
	made += sheet(p, 50.0, 9.0, 51.0 + cut, glare) * 0.88;
	vec2 cell = floor(p / 7.0);
	vec3 r = dice(cell + 5.0 + cut);
	vec3 t = dice(cell + 91.0);
	float spark = pow(max(0.0, cos(6.283 * (r.z + dot(shine, t.xy - 0.5) * 3.5))), 26.0) * step(r.x, 0.5);
	vec2 q = abs(p - (cell + 0.25 + 0.5 * t.yz) * 7.0);
	made += spark * (smoothstep(1.3, 0.3, length(q)) + smoothstep(4.5, 0.0, max(q.x, q.y)) * smoothstep(0.9, 0.2, min(q.x, q.y)));
	return made;
}

float triangle(vec2 p, float r) {
	p.y = -p.y;
	return max(abs(p.x) * 0.866 + p.y * 0.5, -p.y) - r * 0.5;
}

// The back every card shares: night-blue paper, a lattice, and three locked triangles that glow when it is charged.
vec3 back(vec2 p) {
	vec2 q = p - size * 0.5;
	vec3 blue = night * 1.7 + 0.03;
	vec2 cell = abs(fract(vec2(p.x + p.y, p.x - p.y) / 22.0) - 0.5);
	vec3 made = mix(blue, blue * 1.7, smoothstep(0.44, 0.49, max(cell.x, cell.y)));
	float round_it = length(q) - 58.0;
	made = mix(made, blue * 0.55, smoothstep(1.0, -1.0, round_it));
	vec3 gold = mix(mark * 0.8, mix(aura, vec3(1.0), 0.45), charge);
	made = mix(made, gold, smoothstep(2.0, 0.8, abs(round_it)));
	float knot = min(abs(triangle(q - vec2(0.0, -15.0), 24.0)), min(abs(triangle(q - vec2(-14.0, 9.0), 24.0)), abs(triangle(q - vec2(14.0, 9.0), 24.0))));
	made = mix(made, gold, smoothstep(2.6, 1.4, knot));
	made += aura * charge * (exp(-knot * 0.16) * 0.55 + exp(-dot(q, q) / 5200.0) * 0.5);
	vec4 frame = vec4(vec2(16.0), size - 32.0);
	made = mix(made, gold, in_box(p, frame, 0.0) - in_box(p, frame, -2.0));
	return made;
}

void fragment() {
	vec2 q = (at - size * 0.5) / (1.0 + 0.05 * lift);
	vec2 p = under(q) + size * 0.5;
	float paper = smoothstep(0.7, -0.7, outside(p));

	bool turned = cos(-tilt.x * LEAN + spin) < 0.0;
	vec4 print = turned ? vec4(0.0) : printed(p);
	// The paper: its rim, a line of ink inside it, and the page the words stand on.
	vec3 rim = edge;
	if (rank == 3) {
		rim = mix(page, hue(p.x * 0.0035 + p.y * 0.0026 + shine.x * 0.6 + shine.y * 0.4) * 0.6 + 0.5, 0.7);
	}
	vec4 inner = vec4(vec2(RIM), size - 2.0 * RIM);
	float wobble = (noise(p * 0.12 + cut + 9.0) - 0.5) * 1.6;
	vec3 made = mix(rim, ink, in_box(p, inner, wobble));
	made = mix(made, page, in_box(p, inner, wobble - 2.2));
	made = mix(made, ink, in_box(p, window, 2.2 + wobble));
	float open = turned ? 0.0 : in_box(p, window, wobble);
	if (turned) {
		made = mix(mix(page, aura, charge * 0.8), ink, in_box(p, inner, wobble));
		made = mix(made, back(p), in_box(p, inner, wobble - 2.2));
	}
	if (open > 0.0) {
		vec3 behind = ground(p);
		// What is in the window is a cut-out of its own: a pale edge around it and a shadow on the ground.
		float shade = printed(p - vec2(4.0, 5.0) - shine * 3.0).a;
		float around = 0.0;
		for (int i = 0; i < 8; i++) {
			float turn = float(i) * 0.7854;
			around = max(around, printed(p + vec2(cos(turn), sin(turn)) * 2.6).a);
		}
		behind = mix(behind, behind * 0.3, shade);
		behind = mix(behind, page, smoothstep(0.3, 0.8, around));
		made = mix(made, behind, open);
	}
	made = made * (1.0 - print.a) + print.rgb;
	// The surface of card, and light that runs over it as it turns.
	made *= 0.96 + 0.07 * noise(p * vec2(0.9, 0.35) + cut);
	float band = dot(p / size - 0.5, vec2(0.8, 0.6)) - dot(shine, vec2(0.7, 0.5));
	made += vec3(0.16) * exp(-band * band * 26.0) * marked;
	made = mix(made, vec3(1.0), flash * 0.8);
	made *= 1.0 - 0.32 * dim;

	// Under it: the mark around its edge, and its shadow, longer the higher it is held.
	float thrown = smoothstep(4.0, -4.0, outside(under(q - vec2(7.0, 9.0) * (0.7 + lift)) + size * 0.5)) * 0.5;
	float glow = smoothstep(5.2, 4.0, outside(p)) * marked;
	vec4 below = vec4(mix(vec3(0.0), mark, glow), max(thrown, glow));
	float off = outside(p);
	float halo = off < 1000.0 ? exp(-max(off, 0.0) * 0.075) * charge * 0.9 : 0.0;
	below = vec4(mix(below.rgb, mix(aura, vec3(1.0), halo * 0.4), max(halo - glow, 0.0)), max(below.a, halo));
	COLOR = vec4(mix(below.rgb, made, paper), mix(below.a, 1.0, paper));
}
