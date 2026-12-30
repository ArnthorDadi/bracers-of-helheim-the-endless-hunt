shader_type canvas_item;
render_mode unshaded;
// A collectable card lying in space (DealtCard): its paper, the ground behind its picture, and its tilt.
// `face` holds only what is printed on it, words and picture. All that is behind the print is made here, so the card
// can tilt and shine without its words being drawn again.
//
// The ground tells its rank. Common and rare: the thing's own colour. Epic: a night with clouds, at two depths.
// Legendary: the same night with cosmos foil on it. Three sheets of shapes, and the deeper a sheet, the further it
// slides as the card tilts; the tilt picks each shape's one colour; specks flash at one tilt only.
//
// What kind of thing it is shows in which game its card seems to come from (`suit`), the oldest first: an artifact
// is an old woodcut card, stained, with an arched window; a rise is a sports card on white stock, its picture
// printed in dots; a rune is from a game of spells, black-bordered, its frame of stone; a side weapon is new, on cold white
// stock with a corner struck off, its picture run nearly to the edge and cut on a slant. The plates and words of each are printed on `face` (DealtCard).
// The rarer, the more paper, whatever the game: a sheet under the card for each step above common, fanned out, a
// gem for each, and one more cut of its sign in the ground.
// And how it was kept shows on any of them (`kept`): badly, it is frayed, torn, folded, stained and faded; well, it
// lies in a clear case with its grade on a label.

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
// 0 a rise, 1 a rune, 2 an artifact, 3 a side weapon.
uniform int suit = 0;
// 0 to 1 and a little over: how far the sheets under it are fanned out.
uniform float fan = 1.0;
// How wide its rim is, whether a line of ink runs inside it, how far the scissors slipped, where its gems sit.
uniform float rim = 8.0;
uniform float lined = 1.0;
uniform float rough = 1.0;
uniform vec2 gems = vec2(116.0, 48.0);
// How it was kept: 0 badly, 1 as cards are, 2 in a clear case with its grade on a label.
uniform int kept = 1;
// `face` reaches this far above the card: the case's label is printed there.
uniform float label = 46.0;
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

float rounded(vec2 q, float r) {
	return length(max(q + r, 0.0)) + min(max(q.x, q.y) + r, 0.0) - r;
}

// Below 0 on the card, as its game cuts them.
float cut_of(vec2 p) {
	vec2 q = abs(p - size * 0.5) - size * 0.5 + 2.0;
	if (suit == 0) {
		return max(q.x, q.y);
	}
	if (suit == 1) {
		return rounded(q, 10.0);
	}
	if (suit == 2) {
		return rounded(q, 6.0);
	}
	// A corner struck off, as new cards are.
	return max(rounded(q, 15.0), (p.x - size.x - p.y + 28.0) * 0.7071);
}

// Below 0 on the paper. The scissors went a little off.
float outside(vec2 p) {
	float slip = (noise(p * 0.07 + cut) - 0.5) * 3.6 + (noise(p * 0.3 + cut) - 0.5) * 1.2;
	float d = cut_of(p);
	if (kept == 0 && fan > 0.01) {
		// Badly kept: frayed, a corner torn off and a bite out of one side. Which, is the card's own.
		slip = slip * 2.0 + (noise(p * 0.9 + cut) - 0.5) * 1.6;
		vec2 m = fract(cut * 0.5) < 0.5 ? p : vec2(size.x - p.x, p.y);
		d = max(d, (m.x + m.y - size.x - size.y + 34.0 + 5.0 * noise(p * 0.2 + cut)) * 0.7071);
		d = max(d, 9.0 - length((m - vec2(0.0, size.y * (0.3 + 0.3 * fract(cut * 0.37)))) * vec2(1.0, 0.55)));
	}
	return d + slip * rough;
}

// Below 0 in the clear case about a card that was kept well.
float case_of(vec2 p) {
	vec2 q = abs(p - size * 0.5 + vec2(0.0, (label - 9.0) * 0.5)) - size * 0.5 - vec2(9.0, (label + 9.0) * 0.5);
	return rounded(q, 7.0);
}

// 1 on the card this far in from its rim.
float within(vec2 p, float inset) {
	return smoothstep(0.6, -0.6, cut_of(p) + inset - 2.0);
}

float in_box(vec2 p, vec4 box, float grown) {
	vec2 q = abs(p - box.xy - box.zw * 0.5) - box.zw * 0.5 - grown;
	return smoothstep(0.6, -0.6, max(q.x, q.y));
}

// Below 0 in the picture's window: rounded, square, arched, or run to the edge with a slanted foot.
float hole(vec2 p) {
	vec2 half = window.zw * 0.5;
	vec2 r = p - window.xy - half;
	vec2 q = abs(r) - half;
	if (suit == 0) {
		return rounded(q, 9.0);
	}
	if (suit == 1) {
		return max(q.x, q.y);
	}
	if (suit == 2) {
		float arch = half.x * 0.62;
		float top = arch - half.y;
		return r.y < top ? (length(vec2(r.x / half.x, (r.y - top) / arch)) - 1.0) * arch : max(q.x, q.y);
	}
	return max(q.x, max(-r.y - half.y, r.y - half.y + 26.0 * (r.x / half.x * 0.5 + 0.5)));
}

float in_hole(vec2 p, float grown) {
	return smoothstep(0.6, -0.6, hole(p) - grown);
}

float band(float x, float wide) {
	return smoothstep(wide + 0.04, wide, abs(fract(x) - 0.5));
}

// The sign of its kind, cut from paper, about the window's middle: rising marks, a ring of stones, the rays of a
// treasure, crossed blades.
float sign_of(vec2 r, float scale) {
	if (suit == 0) {
		return band((r.y + abs(r.x) * 0.55) / (34.0 * scale), 0.15);
	}
	if (suit == 1) {
		return band(length(r) / (30.0 * scale), 0.15);
	}
	if (suit == 2) {
		return band(atan(r.y, r.x) / 6.283 * 12.0 + scale, 0.2) * smoothstep(16.0, 26.0, length(r));
	}
	float blade = 8.0 * scale;
	return smoothstep(blade + 1.0, blade, min(abs(r.x + r.y), abs(r.x - r.y)) * 0.7071);
}

vec4 printed(vec2 p) {
	vec2 uv = (p + vec2(0.0, label)) / (size + vec2(0.0, label));
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return vec4(0.0);
	}
	return textureLod(face, uv, 0.0);
}

// What glass throws back: two bars of light, a broad one and a thin one beside it, lying aslant and sliding as it
// turns, and a paler sky towards its top.
vec3 glass_light(vec2 p, float streak) {
	float broad = smoothstep(0.16, 0.1, abs(streak + 0.08));
	float thin = smoothstep(0.035, 0.015, abs(streak - 0.2));
	float sky = smoothstep(size.y, -label, p.y) * 0.05;
	return vec3(0.9, 0.96, 1.0) * (broad * 0.18 + thin * 0.26 + sky);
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
	vec2 mid = p - window.xy - window.zw * 0.5;
	if (rank < 2) {
		vec3 plain = tint * (0.16 + 0.05 * float(rank)) + tint * glare * (0.16 + 0.14 * float(rank)) + night * 0.3;
		if (suit == 0) {
			// Printed in dots, larger towards the top.
			vec2 grid = vec2(mid.x + mid.y, mid.x - mid.y) / 9.0;
			float wide = mix(0.12, 0.5, clamp(0.5 - mid.y / window.w, 0.0, 1.0));
			plain = mix(tint * 0.5, tint * 0.8 + 0.1, smoothstep(wide + 0.06, wide - 0.06, length(fract(grid) - 0.5)));
		} else if (suit == 2) {
			// Cut in wood: lines of ink, closer in the shade.
			float lines = band((p.y + sin(p.x * 0.06 + cut) * 2.5) / 5.0, 0.16 + 0.12 * glare);
			plain = mix(page * 0.3, page * 0.62, lines) + tint * 0.07;
		} else if (suit == 3) {
			float across = (mid.x / window.z + mid.y / window.w) * 0.5 + 0.5;
			plain = mix(tint * 0.5, tint * 0.14 + night * 0.4, across) + tint * glare * 0.2;
			plain += tint * 0.14 * band((mid.x + mid.y * 0.6) / 46.0 + shine.x * 0.2, 0.06);
		}
		return plain + tint * 0.2 * sign_of(mid - shine * 12.0, 1.0) * float(rank);
	}
	vec3 made = mix(night, night * 2.4 + 0.05, glare);
	float deep = clouds((p + shine * 40.0) * 0.022 + cut);
	float near = clouds((p + shine * 16.0) * 0.034 + cut + 40.0);
	made += vec3(0.30, 0.10, 0.52) * smoothstep(0.42, 0.85, deep) * (0.7 + glare);
	made += vec3(0.05, 0.26, 0.42) * smoothstep(0.48, 0.9, near) * (0.7 + glare);
	made += vec3(0.20, 0.10, 0.34) * sign_of(mid - shine * 26.0, 1.35) * (0.5 + glare);
	made += vec3(0.05, 0.17, 0.26) * sign_of(mid - shine * 9.0, 0.8) * (0.5 + glare);
	if (rank < 3) {
		return made;
	}
	made += hue(dot(mid, vec2(0.004, 0.003)) + dot(shine, vec2(0.6, 0.4))) * 0.2 * sign_of(mid - shine * 40.0, 1.9) * (0.4 + glare);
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
	float open = turned ? 0.0 : in_hole(p, 0.0);
	// The picture keeps to its window, however that is cut.
	vec2 boxed = abs(p - window.xy - window.zw * 0.5) - window.zw * 0.5;
	if (max(boxed.x, boxed.y) < -1.0) {
		print *= open;
	}
	// The paper: its rim, a line of ink inside it, and the page the words stand on.
	vec3 edging = edge;
	if (rank == 3) {
		edging = mix(page, hue(p.x * 0.0035 + p.y * 0.0026 + shine.x * 0.6 + shine.y * 0.4) * 0.6 + 0.5, 0.7);
	}
	float wobble = (noise(p * 0.12 + cut + 9.0) - 0.5) * 1.6 * min(rough, 1.6);
	vec3 stock = page;
	if (suit == 1) {
		stock = page * (0.72 + 0.6 * clouds(p * 0.045 + cut));
	} else if (suit == 2) {
		// Old: stained, and darker towards its edge.
		stock = page * (1.0 - 0.2 * smoothstep(0.45, 0.8, clouds(p * 0.03 + cut))) * (1.0 - 0.22 * smoothstep(-36.0, -4.0, cut_of(p)));
	}
	vec3 made = mix(edging, ink, within(p, rim - wobble) * lined);
	made = mix(made, stock, within(p, rim + 2.2 * lined - wobble));
	made = mix(made, ink, in_hole(p, 2.2 + wobble));
	if (turned) {
		made = mix(mix(vec3(0.93, 0.89, 0.78), aura, charge * 0.8), ink, within(p, rim - wobble));
		made = mix(made, back(p), within(p, rim + 2.2 - wobble));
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
	// A gem for each step above common, over all that is printed.
	if (!turned) {
		for (int i = 0; i < rank; i++) {
			vec2 d = abs(p - gems - vec2((float(i) - float(rank - 1) * 0.5) * 15.0, 0.0));
			float gem = d.x + d.y * 0.8;
			vec3 stone = rank == 3 ? mix(aura, hue(float(i) * 0.13 + shine.x * 0.6 + shine.y * 0.4), 0.3) : aura;
			made = mix(made, ink, smoothstep(8.2, 7.2, gem) * min(fan, 1.0));
			made = mix(made, stone * (0.75 + 0.5 * smoothstep(3.0, 0.0, d.x + d.y + shine.x * 3.0)), smoothstep(5.6, 4.6, gem) * min(fan, 1.0));
		}
	}
	// The surface of card, and light that runs over it as it turns.
	made *= 0.96 + 0.07 * noise(p * vec2(0.9, 0.35) + cut);
	float streak = dot(p / size - 0.5, vec2(0.8, 0.6)) - dot(shine, vec2(0.7, 0.5));
	if (kept == 0 && !turned) {
		// Faded, stained, folded twice and rubbed white along its edges.
		made = mix(made, vec3(dot(made, vec3(0.3, 0.6, 0.1))) * 0.9 + 0.08, 0.38);
		made *= mix(vec3(1.0), vec3(0.72, 0.6, 0.42), smoothstep(0.52, 0.75, clouds(p * 0.021 + cut * 1.7)) * 0.75);
		for (int i = 0; i < 2; i++) {
			float lean = 0.5 + fract(cut * (0.13 + 0.21 * float(i))) * 2.2;
			vec2 across = vec2(cos(lean), sin(lean));
			float fold = dot(p - size * vec2(0.5, 0.35 + 0.3 * float(i)), across) + (noise(p * 0.05 + cut + float(i)) - 0.5) * 5.0;
			made = mix(made, vec3(0.95, 0.93, 0.88), smoothstep(1.3, 0.2, abs(fold)) * 0.75);
			made *= 1.0 - 0.2 * smoothstep(7.0, 0.0, fold) * step(0.0, fold);
		}
		// Its picture most of all: washed out, its ink rubbed off in patches, scratched across.
		float pictured = in_hole(p, 0.0);
		made = mix(made, vec3(dot(made, vec3(0.3, 0.6, 0.1))) * 0.6 + vec3(0.3, 0.28, 0.24), 0.55 * pictured);
		made = mix(made, vec3(0.8, 0.76, 0.68), smoothstep(0.5, 0.72, noise(p * 0.09 + cut * 5.0)) * 0.75 * pictured);
		for (int i = 0; i < 4; i++) {
			float lean = fract(cut * (0.31 + 0.17 * float(i))) * 3.1;
			float scratch = dot(p - size * vec2(0.5, 0.3), vec2(cos(lean), sin(lean))) + (noise(p * 0.03 + cut + 3.0 * float(i)) - 0.5) * 26.0 - 40.0 + 26.0 * float(i);
			made = mix(made, vec3(0.9, 0.88, 0.82), smoothstep(0.9, 0.2, abs(scratch)) * 0.6 * pictured);
		}
		float rubbed = smoothstep(-9.0, -1.0, cut_of(p)) * smoothstep(0.45, 0.7, noise(p * 0.22 + cut));
		rubbed = max(rubbed, smoothstep(0.86, 0.95, noise(p * 0.4 + cut * 3.0)) * 0.5);
		made = mix(made, vec3(0.9, 0.87, 0.8), rubbed * 0.6);
	}
	if (kept == 2) {
		// Behind glass: a little cold, the room's light lying over it in bars that move as it turns.
		made = mix(made, vec3(0.78, 0.88, 1.0), 0.07);
		made += glass_light(p, streak);
	}
	made += vec3(0.16) * exp(-streak * streak * 26.0) * marked;
	if (suit == 3 && !turned) {
		// New cards shine in colours once they are rare; the rarer, the more.
		made += hue(streak * 1.3 + p.y * 0.002) * exp(-streak * streak * 9.0) * 0.045 * float(rank);
	}
	made = mix(made, vec3(1.0), flash * 0.8);
	made *= 1.0 - 0.32 * dim;

	// Under it: the mark around its edge, and its shadow, longer the higher it is held.
	float thrown = smoothstep(4.0, -4.0, outside(under(q - vec2(7.0, 9.0) * (0.7 + lift)) + size * 0.5)) * 0.5;
	float glow = smoothstep(5.2, 4.0, outside(p)) * marked;
	vec4 below = vec4(vec3(0.0), thrown);
	// A sheet under it for each step above common, the deepest first: each turned a little further and slid a little
	// more by the tilt. Face down they are hidden: it must not show what it is.
	// In a case they lie close: there is little room.
	float spread = kept == 2 ? fan * 0.3 : fan;
	if (fan > 0.01) {
		for (int k = rank; k >= 1; k--) {
			float deep = float(k);
			float turn = (k == 2 ? -1.0 : 1.0) * 0.04 * deep * spread + tilt.x * 0.01 * deep * spread;
			vec2 c = p - size * 0.5 - (vec2(3.0, 4.0) * deep * (k == 2 ? vec2(-1.0, 1.0) : vec2(1.0)) + shine * 5.0 * deep) * spread;
			vec2 on_it = vec2(c.x * cos(turn) + c.y * sin(turn), c.y * cos(turn) - c.x * sin(turn)) + size * 0.5;
			float off_it = cut_of(on_it) + (noise(on_it * 0.07 + cut + 17.0 * deep) - 0.5) * 3.6 * rough;
			vec3 sheet_of = k == 1 ? aura * 0.9 : k == 2 ? mix(aura, night, 0.5) : hue(on_it.x * 0.004 + on_it.y * 0.003 + shine.x * 0.6 + shine.y * 0.4) * 0.6 + 0.4;
			sheet_of *= 0.92 + 0.1 * noise(on_it * vec2(0.9, 0.35) + deep * 31.0);
			sheet_of = mix(sheet_of * 0.55, sheet_of, smoothstep(-0.2, -2.4, off_it));
			below = mix(below, vec4(sheet_of * (1.0 - 0.32 * dim), 1.0), smoothstep(0.7, -0.7, off_it) * min(fan * 3.0, 1.0));
		}
	}
	if (kept == 2 && fan > 0.01) {
		// The case: clear, its edge catching the light, and the label printed on `face` above the card.
		float cased = case_of(p);
		float seen = min(fan * 3.0, 1.0);
		float glass = smoothstep(0.7, -0.7, cased);
		// Its shadow on the table.
		float cast = smoothstep(5.0, -5.0, case_of(under(q - vec2(8.0, 10.0) * (0.7 + lift)) + size * 0.5)) * 0.45 * seen;
		below = vec4(below.rgb, max(below.a, cast));
		vec3 lit = glass_light(p, streak);
		vec4 clear = vec4(vec3(0.5, 0.62, 0.76) + lit * 2.2, 0.26 + lit.g * 1.6);
		// A thick ground edge: lit from the upper left, dark where it turns away, a bright line on its outer rim.
		vec2 away = normalize(p - size * 0.5 + vec2(0.0, (label - 9.0) * 0.5));
		float facing = 0.5 + 0.5 * dot(away, normalize(vec2(-0.7, -0.7) + shine * 0.8));
		float bevel = smoothstep(-8.0, -6.5, cased);
		clear = mix(clear, vec4(mix(vec3(0.25, 0.33, 0.45), vec3(0.95, 0.98, 1.0), facing * facing), 0.85), bevel);
		clear = mix(clear, vec4(vec3(1.0), 1.0), smoothstep(1.3, 0.5, abs(cased + 1.2)) * (0.45 + 0.55 * facing));
		clear = mix(clear, vec4(vec3(0.12, 0.17, 0.26), 0.8), smoothstep(1.1, 0.4, abs(cased + 8.2)));
		// A glint in the corner the light comes from.
		vec2 corner = abs(p - (vec2(-4.0, -label + 6.0) + shine * 5.0));
		clear = mix(clear, vec4(1.0), smoothstep(7.0, 0.0, corner.x + corner.y + 2.5 * sqrt(corner.x * corner.y)) * 0.9);
		below = vec4(mix(below.rgb, clear.rgb, clear.a * glass * seen), max(below.a, clear.a * glass * seen));
		vec4 stuck = printed(p) * step(p.y, 0.0) * glass * seen;
		below = vec4(below.rgb * (1.0 - stuck.a) + stuck.rgb * (1.0 - 0.32 * dim) + lit * stuck.a, max(below.a, stuck.a));
	}
	below = mix(below, vec4(mark, 1.0), glow);
	float off = outside(p);
	float halo = off < 1000.0 ? exp(-max(off, 0.0) * 0.075) * charge * 0.9 : 0.0;
	below = vec4(mix(below.rgb, mix(aura, vec3(1.0), halo * 0.4), max(halo - glow, 0.0)), max(below.a, halo));
	COLOR = vec4(mix(below.rgb, made, paper), mix(below.a, 1.0, paper));
}
