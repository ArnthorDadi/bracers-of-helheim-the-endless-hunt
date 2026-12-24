shader_type canvas_item;
// PROTOTYPE title backdrop: the gate of Helheim, ajar. One light, straight ahead; everything else is dark stone.
// p is measured in screen heights: x from the centre, y from the top.

uniform vec2 size = vec2(427.0, 240.0);
uniform vec2 drift = vec2(0.0);
// How far the doors stand open, 0 to 1.
uniform float open = 0.3;
// White-out as he walks in, 0 to 1.
uniform float flood = 0.0;

const float FLOOR = 0.68;
const float TOP = 0.185;
const float W = 0.235;
const vec3 COLD = vec3(0.42, 0.93, 1.0);
const vec3 WARM = vec3(1.0, 0.62, 0.25);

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

float fbm(vec2 p) {
	float sum = 0.0;
	float weight = 0.5;
	for (int i = 0; i < 4; i++) {
		sum += noise(p) * weight;
		p = p * 2.03 + 17.1;
		weight *= 0.5;
	}
	return sum;
}

// The underside of the arch at x: pointed, like a keel.
float arch(float x, float half_width) {
	float t = clamp(abs(x) / half_width, 0.0, 1.0);
	return TOP + 0.2 * t * t;
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * size.x / size.y, UV.y);
	float gap = W * mix(0.02, 0.6, open);
	float glow = 0.25 + 0.75 * open;
	vec2 w = p + drift * 0.012;

	// The wall: big courses of stone, each block its own shade.
	float course = floor(w.y * 11.0);
	vec2 block = vec2(w.x * 5.0 + mod(course, 2.0) * 0.5, w.y * 11.0);
	vec2 in_block = fract(block);
	vec3 color = mix(vec3(0.012, 0.02, 0.036), vec3(0.036, 0.056, 0.08), fbm(w * vec2(9.0, 14.0)));
	color *= 0.7 + 0.5 * hash(floor(block));
	color *= 1.0 - 0.5 * max(step(in_block.x, 0.04), step(in_block.y, 0.09));
	// The top of every block catches a little of the light, less the further from the gate.
	float reach = exp(-length(vec2(w.x, (w.y - 0.45) * 0.8)) * 2.6);
	color += COLD * 0.16 * glow * reach * step(0.09, in_block.y) * step(in_block.y, 0.2);
	color *= 0.35 + 1.5 * reach;

	bool inside = abs(w.x) < W && w.y > arch(w.x, W) && w.y < FLOOR;
	float frame_width = W + 0.045;
	bool frame = !inside && abs(w.x) < frame_width && w.y > arch(w.x, frame_width) - 0.05 && w.y < FLOOR;
	if (frame) {
		// Dressed stone round the doorway, with a row of cut marks that glow.
		color = mix(vec3(0.03, 0.048, 0.07), vec3(0.06, 0.09, 0.12), noise(w * vec2(30.0, 50.0)));
		float edge = min(W + 0.045 - abs(w.x), abs(w.x) - W);
		float around = w.y * 26.0;
		float mark = step(0.55, hash(vec2(floor(around), sign(w.x)))) * step(abs(fract(around) - 0.5), 0.22) * step(abs(abs(w.x) - W - 0.022), 0.007);
		color += COLD * mark * step(arch(w.x, W) + 0.06, w.y) * (0.25 + 0.5 * glow) * (0.8 + 0.2 * sin(TIME * 1.7 + floor(around)));
		// The inner lip is lit straight from the gap.
		color += COLD * glow * 0.55 * step(abs(w.x), W + 0.008) * step(arch(w.x, W), w.y);
		color += COLD * glow * 0.3 * step(w.y, arch(w.x, W) + 0.004) * step(abs(w.x), W);
		color *= 0.8 + 0.2 * step(0.01, edge);
	}
	if (inside) {
		if (abs(w.x) > gap) {
			// A door: planks, three iron bands with studs, and runes burnt into the wood.
			float from_gap = abs(w.x) - gap;
			float plank = fract(w.x * 34.0);
			color = mix(vec3(0.018, 0.026, 0.04), vec3(0.036, 0.05, 0.068), noise(vec2(w.x * 34.0, w.y * 5.0)));
			color *= 1.0 - 0.45 * step(plank, 0.1);
			float band = step(abs(fract(w.y * 6.2 + 0.35) - 0.5), 0.085);
			color = mix(color, vec3(0.05, 0.07, 0.092), band);
			color += vec3(0.1, 0.14, 0.17) * band * step(length(fract(vec2(w.x * 22.0, w.y * 6.2 + 0.35)) - 0.5), 0.16);
			vec2 cell = floor(vec2(w.x * 26.0, w.y * 15.0));
			vec2 in_cell = fract(vec2(w.x * 26.0, w.y * 15.0)) - 0.5;
			float rune = step(0.8, hash(cell)) * (1.0 - band) * step(abs(in_cell.x + in_cell.y * (hash(cell + 3.0) - 0.5)), 0.1) * step(abs(in_cell.y), 0.34);
			color += COLD * rune * (0.12 + 0.3 * glow) * (0.7 + 0.3 * sin(TIME * 1.3 + hash(cell) * 40.0));
			// Light leaks round the edge of the door and dies across its face.
			color += COLD * glow * (0.5 * exp(-from_gap * 55.0) + step(from_gap, 0.006));
		} else {
			// What is behind them: only light, and mist going up through it.
			float mist = fbm(vec2(w.x * 16.0, w.y * 4.0 + TIME * 0.22));
			float core = 1.0 - abs(w.x) / max(gap, 0.001);
			color = mix(COLD * 0.75, vec3(0.94, 1.0, 1.0), 0.35 + 0.65 * core * (0.6 + 0.4 * mist));
			color *= 0.8 + 0.2 * smoothstep(TOP, FLOOR, w.y);
		}
	}

	// A fire bowl on a post at each side: the only warm thing here.
	vec2 bowl = vec2(abs(w.x) - 0.47, w.y);
	if (abs(bowl.x) < 0.012 && bowl.y > 0.52 && bowl.y < FLOOR) {
		color = vec3(0.03, 0.04, 0.055) + WARM * 0.12 * step(bowl.x * sign(w.x), -0.004);
	}
	if (abs(bowl.x) < 0.034 - (0.52 - bowl.y) * -0.6 && bowl.y > 0.495 && bowl.y < 0.52) {
		color = vec3(0.04, 0.05, 0.065) + WARM * 0.25 * step(bowl.y, 0.502);
	}
	float lick = noise(vec2(bowl.x * 60.0 + sign(w.x) * 9.0, bowl.y * 30.0 + TIME * 3.0));
	float flame = (0.495 - bowl.y) / (0.05 + 0.035 * lick);
	if (flame > 0.0 && flame < 1.0 && abs(bowl.x) < 0.024 * (1.0 - flame)) {
		color = mix(vec3(1.0, 0.9, 0.55), WARM, flame);
	}
	color += WARM * 0.2 * exp(-length(vec2(bowl.x, (bowl.y - 0.47) * 0.8)) * 15.0) * (0.85 + 0.15 * sin(TIME * 9.0 + sign(w.x)));

	if (p.y > FLOOR) {
		// The causeway to the gate, wider the nearer it comes, and nothing on either side of it.
		float near = (p.y - FLOOR) / (1.0 - FLOOR);
		float half_width = W + 0.06 + near * 0.62;
		vec2 g = vec2((p.x + drift.x * 0.02 * near) / half_width, 1.0 / (near + 0.11));
		if (abs(g.x) < 1.0) {
			vec2 slab = vec2(g.x * 3.0 + mod(floor(g.y * 1.7), 2.0) * 0.5, g.y * 1.7);
			color = mix(vec3(0.016, 0.026, 0.042), vec3(0.04, 0.06, 0.082), hash(floor(slab)));
			color *= 1.0 - 0.5 * max(step(fract(slab.x), 0.05), step(fract(slab.y), 0.1));
			// Light from the gap lies on the stones in a widening band, bright where it starts.
			float band = (gap + 0.012) / (W + 0.06) + near * 0.16;
			float lit = smoothstep(band, band * 0.55, abs(g.x)) * (1.0 - near * 0.5);
			color += COLD * glow * lit * (0.34 + 0.2 * hash(floor(slab))) * (1.0 - 0.6 * step(fract(slab.y), 0.1));
			color += COLD * glow * 0.2 * exp(-near * 9.0);
			color += WARM * 0.05 * smoothstep(0.5, 1.0, abs(g.x)) * exp(-near * 5.0);
			// Its two edges, worn pale.
			color += vec3(0.07, 0.11, 0.14) * step(0.965, abs(g.x));
		} else {
			float fall = fbm(vec2(p.x * 3.0 - TIME * 0.03 * sign(p.x), p.y * 9.0 + TIME * 0.05));
			color = mix(vec3(0.004, 0.007, 0.016), COLD * 0.11 * glow, fall * smoothstep(1.0, 1.9, abs(g.x)) * (0.3 + 0.7 * near));
		}
	}

	// The air between him and the gate: a haze in front of the gap, and beams out of it.
	vec2 from_gate = vec2(p.x, p.y - 0.47);
	float haze = exp(-length(from_gate * vec2(1.5, 0.95)) * 3.4);
	float beam = fbm(vec2(atan(from_gate.x, from_gate.y + 0.75) * 22.0, TIME * 0.12));
	color += COLD * glow * open * haze * (0.22 + 0.5 * beam);

	// Two pillars close to the eye, black against it all, with the light on their inner edges.
	float side = abs(p.x + drift.x * 0.06);
	float pillar = 0.79 - 0.045 * (step(p.y, 0.06) + step(0.92, p.y));
	if (side > pillar) {
		color = vec3(0.004, 0.007, 0.014);
		color += COLD * glow * (0.3 * step(side, pillar + 0.006) + 0.07 * step(side, pillar + 0.028));
	}

	for (int i = 0; i < 3; i++) {
		// Ash, drawn in towards the gate and up.
		float n = float(i);
		float scale = 22.0 - n * 5.0;
		vec2 fall = (p + drift * (0.02 + n * 0.02)) * scale;
		fall += vec2(sin(TIME * 0.4 + p.y * 4.0 + n) * 0.5, TIME * (0.7 + n * 0.35));
		vec2 cell = floor(fall);
		vec2 spot = vec2(hash(cell + n * 31.0), hash(cell + n * 17.0 + 5.0)) * 0.7 + 0.15;
		float speck = step(length(fract(fall) - spot), 0.04 + n * 0.012) * step(0.72, hash(cell + 9.0 + n));
		color = mix(color, mix(COLD, vec3(1.0), 0.4), speck * (0.2 + n * 0.14) * (0.4 + 0.6 * glow));
	}

	color *= 1.0 - 0.55 * dot(UV - 0.5, UV - 0.5) * 2.0;
	// Dark under the name at the top and the rows at the bottom.
	color *= mix(0.5, 1.0, smoothstep(0.0, 0.2, p.y)) * mix(1.0, 0.55, smoothstep(0.82, 1.0, p.y));
	COLOR = vec4(mix(color, vec3(0.93, 1.0, 1.0), flood), 1.0);
}
