shader_type canvas_item;
// Title backdrop: the gate of Helheim, ajar. One light, straight ahead; everything else is dark stone.
// p is measured in screen heights: x from the centre, y from the top.

uniform vec2 size = vec2(427.0, 240.0);
uniform vec2 drift = vec2(0.0);
// How far the doors stand open, 0 to 1.
uniform float open = 0.3;
// How far the light has taken the screen as he walks in, 0 to 1.
uniform float flood = 0.0;
// What the screen floods to: white light, or dark when screen effects are turned down.
uniform vec3 flood_color = vec3(0.93, 1.0, 1.0);
// How brightly the two fire bowls burn, 0 to 1. They are lit first.
uniform float fires = 1.0;
// How far the shade has risen in the light behind the doors, 0 to 1.
uniform float shade = 0.0;
// Where he stands, in the same measure as p.
uniform vec2 him = vec2(0.0, 0.8);
// Extra light in the cut marks round the doorway, 0 to 1.
uniform float marks = 0.0;
// How deep he has been: that many marks up each side of the doorway stay lit.
uniform float depth = 1.0;
// Lightning in the sky over the wall, 0 to 1, and where along it the bolt comes down.
uniform float flash = 0.0;
uniform float bolt_x = 0.3;
// Where the pointer is, in the same measure as p. Everything with eyes watches it.
uniform vec2 pointer = vec2(0.0, 0.5);
// How many of the eyes in the dark are open, 0 to 1.
uniform float watchers = 1.0;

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

// Distance to a line whose thickness goes from r1 to r2.
float limb(vec2 p, vec2 a, vec2 b, float r1, float r2) {
	float t = clamp(dot(p - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
	return length(p - mix(a, b, t)) - mix(r1, r2, t);
}

vec2 horn_point(float t) {
	vec2 a = mix(vec2(0.065, -0.06), vec2(0.27, -0.03), t);
	return mix(a, mix(vec2(0.27, -0.03), vec2(0.2, -0.29), t), t);
}

// Below zero inside the horned shade: skull, jaw, neck, shoulders and horns.
float shade_distance(vec2 p) {
	vec2 q = vec2(abs(p.x), p.y);
	float skull = length(q * vec2(1.0, 0.8)) - 0.098;
	float jaw = max(q.x * 0.9 + (p.y - 0.06) * 0.45 - 0.062, abs(p.y - 0.09) - 0.09);
	float neck = limb(q, vec2(0.0, 0.12), vec2(0.0, 0.22), 0.04, 0.085);
	float back = length((q - vec2(0.0, 0.43)) * vec2(0.62, 1.0)) - 0.29;
	float horn = 1.0;
	for (int i = 0; i < 8; i++) {
		float t = float(i) / 8.0;
		float u = t + 0.125;
		horn = min(horn, limb(q, horn_point(t), horn_point(u), mix(0.036, 0.004, t), mix(0.036, 0.004, u)));
	}
	return min(min(skull, jaw), min(min(neck, back), horn));
}

// How big each pair of eyes in the dark is, 0 smallest to 1 biggest, nearest the causeway first in each row.
const float LEFT_SIZES[6] = float[6](0.45, 1.0, 0.1, 0.75, 0.25, 0.6);
const float RIGHT_SIZES[6] = float[6](0.85, 0.2, 0.55, 0.05, 1.0, 0.4);

// The underside of the arch at x: pointed, like a keel.
float arch(float x, float half_width) {
	float t = clamp(abs(x) / half_width, 0.0, 1.0);
	return TOP + 0.2 * t * t;
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * size.x / size.y, UV.y);
	// Where the pillars at the sides stand. On a screen less wide than it was drawn for they come in with its
	// edges, and the eyes in the dark come in with them, a little smaller.
	float screen_half = size.x / size.y * 0.5;
	float pillar_at = min(0.86, screen_half - 0.0289);
	float narrowed = clamp(screen_half / (16.0 / 9.0 * 0.5), 0.7, 1.0);
	float gap = W * mix(0.02, 0.6, open);
	float glow = 0.25 + 0.75 * open;
	vec2 w = p + drift * 0.012;

	// The wall: big courses of stone, each block its own shade.
	float course = floor(w.y * 11.0);
	vec2 block = vec2(w.x * 5.0 + mod(course, 2.0) * 0.5, w.y * 11.0);
	vec2 in_block = fract(block);
	vec3 color = mix(vec3(0.03, 0.045, 0.07), vec3(0.075, 0.105, 0.14), fbm(w * vec2(9.0, 14.0)));
	color *= 0.7 + 0.5 * hash(floor(block));
	color *= 1.0 - 0.5 * max(step(in_block.x, 0.04), step(in_block.y, 0.09));
	// The top of every block catches a little of the light, less the further from the gate.
	float reach = exp(-length(vec2(w.x, (w.y - 0.45) * 0.8)) * 2.6);
	color += COLD * 0.16 * glow * reach * step(0.09, in_block.y) * step(in_block.y, 0.2);
	color *= 0.62 + 1.3 * reach;

	// Over the top of the wall, the storm: cloud, northern lights and lightning.
	float merlon = step(fract(w.x * 7.0 + 0.25), 0.55);
	float skyline = 0.158 - 0.034 * merlon;
	if (w.y < skyline) {
		vec2 high = vec2(w.x + drift.x * 0.03, w.y);
		float cloud = fbm(vec2(high.x * 2.2 + TIME * 0.025, high.y * 9.0 - TIME * 0.01));
		color = mix(vec3(0.02, 0.04, 0.09), vec3(0.11, 0.2, 0.28), cloud * cloud);
		float curtain = fbm(vec2(high.x * 3.0 + TIME * 0.05, 1.0)) * smoothstep(0.16, 0.0, high.y);
		color += vec3(0.06, 0.5, 0.42) * curtain * (0.55 + 0.3 * sin(high.x * 40.0 + fbm(vec2(high.x * 6.0, TIME * 0.2)) * 8.0));
		color += vec3(0.6, 0.8, 1.0) * flash * (0.5 + 1.2 * cloud) * exp(-abs(high.x - bolt_x) * 1.4);
		// Mountains stand behind the wall, two ranges, snow on the nearer one. They climb away from the middle,
		// where the name is.
		for (int range = 0; range < 2; range++) {
			float r = float(range);
			vec2 far = vec2(w.x + drift.x * (0.012 + r * 0.01), w.y);
			float lift = 0.015 + 0.085 * smoothstep(0.15, 0.85, abs(far.x)) - r * 0.018;
			float peak = 0.165 - lift - (0.05 - r * 0.012) * (noise(vec2(far.x * (4.0 + r * 3.0) + r * 9.0, 1.0)) + 0.35 * noise(vec2(far.x * 19.0, 2.0 + r)));
			if (far.y > peak) {
				float under = far.y - peak;
				vec3 rock = mix(vec3(0.05, 0.09, 0.14), vec3(0.022, 0.036, 0.06), r);
				float cap = step(under, 0.022 + 0.02 * noise(vec2(far.x * 40.0, 7.0))) * (0.45 + 0.55 * r);
				float lit = step(0.5, noise(vec2(far.x * 30.0 + under * 60.0, 3.0)));
				color = mix(rock, vec3(0.42, 0.56, 0.66) * (0.55 + 0.45 * lit), cap);
				color *= 1.0 + 3.0 * flash * exp(-abs(far.x - bolt_x) * 1.2);
			}
		}
		// The bolt itself, forked and crooked, only while the flash is young.
		float crook = (noise(vec2(high.y * 55.0, bolt_x * 31.0)) - 0.5) * 0.09;
		float fork = (noise(vec2(high.y * 70.0, bolt_x * 17.0 + 4.0)) - 0.5) * 0.16 + 0.06 * high.y / 0.158;
		float strike = step(abs(high.x - bolt_x - crook), 0.008) + 0.6 * step(abs(high.x - bolt_x - fork), 0.005) * step(0.05, high.y);
		color = mix(color, vec3(0.9, 0.97, 1.0), clamp(strike, 0.0, 1.0) * smoothstep(0.12, 0.3, flash));
	} else if (w.y < skyline + 0.007) {
		// Snow lies along the top of the wall.
		color = vec3(0.3, 0.42, 0.5) * (0.45 + 1.4 * flash + 0.5 * glow * reach);
	} else if (w.y < 0.158) {
		// The teeth of the wall stand black against the sky, and the lightning picks them out.
		color *= 0.6 + 2.5 * flash;
	}
	// Lightning falls down the face of the wall and dies before the ground.
	color *= 1.0 + 4.5 * flash * smoothstep(0.66, 0.12, w.y);
	color += vec3(0.14, 0.2, 0.27) * flash * smoothstep(0.62, 0.12, w.y);

	// What hangs on the wall. Lit cold from the gate and warm from the bowls.
	float ax = abs(w.x);
	float by_fire = fires * exp(-length(vec2(ax - 0.47, (w.y - 0.42) * 0.7)) * 5.5);
	vec3 wall_light = vec3(0.55) + COLD * glow * reach * 1.6 + WARM * by_fire * 1.5;

	// A ledge runs the length of it, with ice hanging underneath.
	if (w.y > 0.158 && w.y < 0.18) {
		color = mix(vec3(0.03, 0.045, 0.062), vec3(0.055, 0.08, 0.1), noise(w * vec2(40.0, 90.0))) * wall_light;
		color += COLD * 0.1 * glow * reach * step(w.y, 0.162);
	}
	color *= 1.0 - 0.45 * step(0.18, w.y) * step(w.y, 0.192);
	float column = floor(w.x * 90.0);
	float ice = 0.18 + 0.05 * pow(hash(vec2(column, 4.0)), 3.0) * (1.0 - abs(fract(w.x * 90.0) - 0.5) * 2.0);
	if (w.y > 0.18 && w.y < ice && hash(vec2(column, 9.0)) > 0.35) {
		color = mix(color, vec3(0.3, 0.5, 0.58) * (0.25 + glow * reach + by_fire), 0.7);
	}

	// Two torn banners to a side, the horned head of the hunt on each.
	for (int i = 0; i < 2; i++) {
		float at = i == 0 ? 0.365 : 0.61;
		float bottom = i == 0 ? 0.53 : 0.47;
		float hang = w.y - 0.185;
		vec2 cloth = vec2(ax - at + sin(TIME * 0.7 + w.y * 7.0 + float(i) * 2.0) * 0.012 * hang, w.y);
		float torn = bottom - abs(cloth.x) * 0.9 + 0.03 * noise(vec2(cloth.x * 90.0 + float(i) * 7.0, 3.0));
		if (abs(cloth.x) < 0.038 && hang > 0.0 && cloth.y < torn) {
			float fold = 0.75 + 0.25 * sin(cloth.x * 170.0 + sin(w.y * 9.0) * 1.5);
			vec3 dyed = mix(vec3(0.2, 0.035, 0.04), vec3(0.11, 0.02, 0.035), noise(cloth * vec2(60.0, 30.0)));
			dyed *= 1.0 - 0.5 * step(0.032, abs(cloth.x));
			// Only the horned head, cut off at the neck, with a line under it.
			float head = step(shade_distance((cloth - vec2(0.0, 0.28)) / 0.105), 0.0) * step(cloth.y, 0.299);
			head = max(head, step(abs(cloth.y - 0.318), 0.003) * step(abs(cloth.x), 0.02));
			dyed = mix(dyed, vec3(0.34, 0.36, 0.34), head);
			// Holes worn through it.
			float hole = step(0.74, noise(cloth * vec2(70.0, 45.0) + float(i) * 11.0)) * smoothstep(0.3, bottom, cloth.y);
			color = mix(dyed * fold * wall_light * 1.5, color * 0.6, hole);
		}
		// The rod it hangs from.
		if (abs(ax - at) < 0.047 && abs(w.y - 0.187) < 0.004) {
			color = vec3(0.07, 0.09, 0.11) * wall_light * 1.4;
		}
	}

	// A niche over each fire, and a skull keeping watch from it.
	vec2 niche = vec2(ax - 0.47, w.y - 0.3);
	if (abs(niche.x) < 0.034 && niche.y < 0.05 && niche.y > -0.05 + niche.x * niche.x * 22.0) {
		color = vec3(0.006, 0.009, 0.016) + WARM * 0.05 * fires * smoothstep(0.0, 0.05, niche.y);
		vec2 bone = niche - vec2(0.0, 0.022);
		float skull = min(length(bone * vec2(1.0, 1.15)) - 0.017, max(abs(bone.x) - 0.01, abs(bone.y - 0.018) - 0.01));
		if (skull < 0.0) {
			color = vec3(0.3, 0.31, 0.28) * (0.35 + 0.9 * fires) * (0.8 + 0.2 * step(bone.x * sign(w.x), 0.0));
			float socket = step(length(vec2(abs(bone.x) - 0.007, bone.y - 0.002)), 0.0042);
			color = mix(color, COLD * (0.35 + 0.65 * glow), socket);
			color *= 1.0 - 0.7 * step(abs(fract(bone.x * 160.0) - 0.5), 0.2) * step(0.016, bone.y);
		}
		// The sill.
		color = mix(color, vec3(0.06, 0.08, 0.1) * wall_light, step(0.044, niche.y));
	}

	// Chains down the far ends of the wall, each with an iron ring.
	float chain_x = ax - 0.725 + sin(TIME * 0.5 + sign(w.x)) * 0.004 * w.y;
	if (w.y > 0.18 && w.y < 0.4) {
		float link = fract(w.y * 42.0);
		float width = link < 0.5 ? 0.0045 : 0.0018;
		if (abs(chain_x) < width) {
			color = vec3(0.05, 0.065, 0.08) * wall_light * 1.6;
		}
	}
	float ring = abs(length(vec2(chain_x, w.y - 0.425)) - 0.022);
	if (ring < 0.004) {
		color = vec3(0.06, 0.075, 0.09) * wall_light * 1.6;
	}

	// The foot of the wall: one course of bigger, paler stone.
	if (w.y > FLOOR - 0.045 && w.y < FLOOR) {
		float foot = fract(w.x * 3.2 + 0.25);
		color = mix(vec3(0.03, 0.044, 0.06), vec3(0.05, 0.07, 0.09), hash(vec2(floor(w.x * 3.2 + 0.25), 2.0))) * wall_light;
		color *= 1.0 - 0.5 * max(step(foot, 0.03), step(w.y, FLOOR - 0.04));
	}

	bool inside = abs(w.x) < W && w.y > arch(w.x, W) && w.y < FLOOR;
	float frame_width = W + 0.045;
	bool frame = !inside && abs(w.x) < frame_width && w.y > arch(w.x, frame_width) - 0.05 && w.y < FLOOR;
	if (frame) {
		// Dressed stone round the doorway, with a row of cut marks that glow.
		color = mix(vec3(0.05, 0.075, 0.1), vec3(0.09, 0.13, 0.165), noise(w * vec2(30.0, 50.0)));
		float edge = min(W + 0.045 - abs(w.x), abs(w.x) - W);
		float around = w.y * 26.0;
		float mark = step(floor(FLOOR * 26.0) - floor(around), depth - 0.5) * step(abs(fract(around) - 0.5), 0.22) * step(abs(abs(w.x) - W - 0.022), 0.007);
		float cut = step(abs(fract(around) - 0.5), 0.22) * step(abs(abs(w.x) - W - 0.022), 0.007) * step(arch(w.x, W) + 0.06, w.y);
		// The ones not yet earned are only grooves.
		color *= 1.0 - 0.45 * cut * (1.0 - mark);
		color += mix(COLD, vec3(1.0), 0.25) * mark * step(arch(w.x, W) + 0.06, w.y) * (0.55 + 0.45 * glow) * (0.8 + 0.2 * sin(TIME * 1.7 + floor(around)));
		// Every mark lights, from the ground up, when asked.
		color += mix(COLD, vec3(1.0), 0.3) * cut * step(1.0 - marks, (FLOOR - w.y) / (FLOOR - TOP) * 0.999 + 0.001) * step(0.001, marks);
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
			color = mix(vec3(0.03, 0.042, 0.06), vec3(0.06, 0.08, 0.105), noise(vec2(w.x * 34.0, w.y * 5.0)));
			color *= 1.0 - 0.45 * step(plank, 0.1);
			float band = step(abs(fract(w.y * 6.2 + 0.35) - 0.5), 0.085);
			color = mix(color, vec3(0.08, 0.105, 0.135), band);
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
			// Far inside, something with horns stands up out of the mist and looks back.
			// It breathes.
			vec2 s = (w - vec2(0.0, FLOOR - 0.2 * shade + 0.06 + sin(TIME * 1.1) * 0.004)) / 0.36;
			float inside_shade = step(shade_distance(s), 0.0);
			float veil = smoothstep(0.05, 0.5, s.y) * 0.8;
			color = mix(color, mix(vec3(0.03, 0.12, 0.17), color, 0.25 + veil * 0.6), inside_shade * shade);
			// Its eyes follow the pointer, and now and then it blinks.
			vec2 look = clamp((pointer - vec2(0.0, FLOOR - 0.2 * shade + 0.06)) * 0.09, vec2(-0.02, -0.01), vec2(0.02, 0.012));
			vec2 e = vec2(abs(s.x - look.x) - 0.041, s.y - 0.012 - look.y);
			e.y *= 1.0 + 30.0 * step(0.985, fract(TIME * 0.23));
			e.y += e.x * 0.42;
			color = mix(color, vec3(1.0), step(length(e * vec2(1.0, 2.6)), 0.021) * shade * inside_shade);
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
	flame /= max(fires, 0.001);
	if (fires > 0.02 && flame > 0.0 && flame < 1.0 && abs(bowl.x) < 0.024 * (1.0 - flame)) {
		color = mix(vec3(1.0, 0.9, 0.55), WARM, flame);
	}
	color += WARM * 0.2 * fires * exp(-length(vec2(bowl.x, (bowl.y - 0.47) * 0.8)) * 15.0) * (0.85 + 0.15 * sin(TIME * 9.0 + sign(w.x)));

	// Sparks go up off each fire and die.
	for (int i = 0; i < 2; i++) {
		float n = float(i);
		vec2 air = vec2(bowl.x * (70.0 - n * 20.0) + sin(TIME * 1.3 + bowl.y * 30.0 + n * 3.0) * 0.6, bowl.y * 26.0 + TIME * (2.2 + n));
		vec2 cell = floor(air);
		float born = hash(cell + n * 17.0 + sign(w.x) * 5.0);
		float rise = clamp((0.47 - bowl.y) / 0.13, 0.0, 1.0);
		float spark = step(0.93, born) * step(length(fract(air) - 0.5), 0.2) * step(abs(bowl.x), 0.015 + rise * 0.03) * step(bowl.y, 0.47) * (1.0 - rise);
		color += vec3(1.0, 0.6, 0.2) * spark * fires * 1.4;
	}

	if (p.y > FLOOR) {
		// The causeway to the gate, wider the nearer it comes, and nothing on either side of it.
		float near = (p.y - FLOOR) / (1.0 - FLOOR);
		float half_width = W + 0.06 + near * 0.62;
		vec2 g = vec2((p.x + drift.x * 0.02 * near) / half_width, 1.0 / (near + 0.11));
		if (abs(g.x) < 1.0) {
			vec2 slab = vec2(g.x * 3.0 + mod(floor(g.y * 1.7), 2.0) * 0.5, g.y * 1.7);
			color = mix(vec3(0.035, 0.052, 0.075), vec3(0.07, 0.1, 0.13), hash(floor(slab)));
			color *= 1.0 - 0.5 * max(step(fract(slab.x), 0.05), step(fract(slab.y), 0.1));
			// Light from the gap lies on the stones in a widening band, bright where it starts.
			float band = (gap + 0.012) / (W + 0.06) + near * 0.16;
			float lit = smoothstep(band, band * 0.55, abs(g.x)) * (1.0 - near * 0.5);
			color += COLD * glow * lit * (0.34 + 0.2 * hash(floor(slab))) * (1.0 - 0.6 * step(fract(slab.y), 0.1));
			color += COLD * glow * 0.2 * exp(-near * 9.0);
			color += WARM * 0.05 * fires * smoothstep(0.5, 1.0, abs(g.x)) * exp(-near * 5.0);
			// His shadow, thrown long towards you by the light he faces.
			vec2 behind = p - him;
			float spread = 0.016 + behind.y * 0.34;
			float cast = step(0.0, behind.y) * smoothstep(spread, spread * 0.55, abs(behind.x)) * (1.0 - smoothstep(0.0, 0.3, behind.y) * 0.55);
			color *= 1.0 - 0.8 * cast * glow * open;
			// Its two edges, worn pale.
			color += vec3(0.07, 0.11, 0.14) * step(0.965, abs(g.x));
		} else {
			float fall = fbm(vec2(p.x * 3.0 - TIME * 0.03 * sign(p.x), p.y * 9.0 + TIME * 0.05));
			color = mix(vec3(0.004, 0.007, 0.016), COLD * 0.11 * glow, fall * smoothstep(1.0, 1.9, abs(g.x)) * (0.3 + 0.7 * near));
		}
	}

	// Eyes open in the dark either side of the causeway, and every one of them watches the pointer.
	for (int i = 0; i < 12; i++) {
		float n = float(i);
		float flank = mod(n, 2.0) * 2.0 - 1.0;
		// Six to a side in three rows: three, two and one, as the causeway leaves less and less dark beside it.
		float one = floor(n / 2.0);
		float row = one < 3.0 ? 0.0 : (one < 5.0 ? 1.0 : 2.0);
		float slot = one - (row < 0.5 ? 0.0 : (row < 1.5 ? 3.0 : 5.0));
		float slots = row < 0.5 ? 3.0 : (row < 1.5 ? 2.0 : 1.0);
		// Every one its own size.
		// A dealt hand of sizes rather than a roll, so each side is sure to have big, middling and small.
		float dealt = flank < 0.0 ? LEFT_SIZES[int(one)] : RIGHT_SIZES[int(one)];
		float big = mix(0.007, 0.021, dealt) * narrowed * (0.93 + 0.07 * sin(TIME * 0.7 + n * 1.9));
		float ey = 0.724 + row * 0.05 + (hash(vec2(n, 1.0)) - 0.5) * 0.01;
		// A row is laid out as one, from where its lowest pair could be, so all its pairs agree on their places.
		// Never on the stones: every pair stays clear of the causeway's edge at the row's lowest point.
		float edge = W + 0.06 + (0.724 + row * 0.05 + 0.025 - FLOOR) / (1.0 - FLOOR) * 0.62;
		float nearest = edge + 0.03 + 0.05;
		// The widest pair, its own stray step, and how far the pointer pushes the pillar inwards.
		float clear = 0.0515 * narrowed + 0.04;
		// Only as many pairs in a row as there is room for with a gap between them. A row with no room for
		// even one between the stones and the pillar stays shut.
		float furthest = max(pillar_at - clear, nearest);
		float fit = clamp(floor((furthest - nearest) / (0.112 * narrowed)) + 1.0, 1.0, slots);
		float room = step(slot, fit - 0.5) * step(nearest, pillar_at - clear);
		float along = fit > 1.5 ? slot / (fit - 1.0) : 0.5;
		vec2 middle = vec2(flank * (mix(nearest, furthest, along) + (hash(vec2(n, 2.0)) - 0.5) * 0.02), ey);
		float open_now = room * step(n / 12.0, watchers - 0.01) * step(fract(TIME * (0.11 + hash(vec2(n, 3.0)) * 0.08) + hash(vec2(n, 4.0))), 0.95);
		vec2 toward = pointer - middle;
		vec2 gaze = toward / max(length(toward), 0.001) * big * 0.5 * smoothstep(0.0, 0.08, length(toward));
		for (int k = 0; k < 2; k++) {
			vec2 eye = p - middle - vec2((float(k) - 0.5) * big * 2.9, 0.0);
			float white = step(length(eye * vec2(1.0, 1.7)), big);
			float pupil = step(length(eye - gaze), big * 0.42);
			color += COLD * 0.12 * open_now * exp(-length(eye) * 55.0);
			color = mix(color, mix(vec3(0.75, 1.0, 0.98), vec3(0.0, 0.02, 0.04), pupil), white * open_now);
		}
	}

	// Mist lies on the stones and creeps out from under the doors.
	float low = smoothstep(FLOOR - 0.03, FLOOR + 0.02, p.y) * (1.0 - smoothstep(FLOOR + 0.02, FLOOR + 0.2, p.y));
	float creep = fbm(vec2(p.x * 5.0 + TIME * 0.07, p.y * 22.0 - TIME * 0.05)) * fbm(vec2(p.x * 2.0 - TIME * 0.04, 3.0));
	color += COLD * (0.15 + 0.5 * glow) * low * creep * 3.0 * exp(-abs(p.x) * 1.4);

	// The air between him and the gate: a haze in front of the gap, and beams out of it.
	vec2 from_gate = vec2(p.x, p.y - 0.47);
	float haze = exp(-length(from_gate * vec2(1.5, 0.95)) * 3.4);
	float beam = fbm(vec2(atan(from_gate.x, from_gate.y + 0.75) * 22.0, TIME * 0.12));
	color += COLD * glow * open * haze * (0.22 + 0.5 * beam);

	// Two pillars close to the eye, black against it all, with the light on their inner edges.
	float side = abs(p.x + drift.x * 0.06);
	float pillar = pillar_at - 0.045 * (step(p.y, 0.06) + step(0.92, p.y));
	if (side > pillar) {
		color = vec3(0.004, 0.007, 0.014) + vec3(0.05, 0.07, 0.1) * flash;
		color += COLD * glow * (0.3 * step(side, pillar + 0.006) + 0.07 * step(side, pillar + 0.028));
	}

	for (int i = 0; i < 4; i++) {
		// Snow blown in over the wall, slanting down on the wind, nearer flakes bigger and faster.
		float n = float(i);
		float scale = 26.0 - n * 5.0;
		vec2 fall = (p + drift * (0.02 + n * 0.02)) * scale;
		fall += vec2(-TIME * (0.5 + n * 0.3) + sin(TIME * 0.5 + p.y * 5.0 + n * 2.0) * 0.4, -TIME * (1.1 + n * 0.55));
		vec2 cell = floor(fall);
		vec2 spot = vec2(hash(cell + n * 31.0), hash(cell + n * 17.0 + 5.0)) * 0.7 + 0.15;
		float flake = step(length(fract(fall) - spot), 0.045 + n * 0.012) * step(0.6, hash(cell + 9.0 + n));
		color = mix(color, vec3(0.85, 0.95, 1.0), flake * (0.22 + n * 0.12) * (0.55 + 0.45 * glow + 1.2 * flash));
	}

	color *= 1.0 - 0.38 * dot(UV - 0.5, UV - 0.5) * 2.0;
	// Dark under the name at the top and the rows at the bottom.
	color *= mix(0.8, 1.0, smoothstep(0.0, 0.2, p.y)) * mix(1.0, 0.7, smoothstep(0.82, 1.0, p.y));
	COLOR = vec4(mix(color, flood_color, flood), 1.0);
}
